#!/usr/bin/env python3
"""Token-level agreement of a quantized model with a reference (Q8_0), through the server API only, so llama.cpp and vLLM
are measured the same way.

ref   : the reference server greedily continues N prompts (raw text, no chat template) and records, for every position of its
        own continuation, the top-K next-token log-probabilities. Saved to <out>/reference.jsonl (token ids + top-K).
cand  : the candidate server is teacher-forced on exactly the same token ids (prompt + reference continuation, one request per
        position, max_tokens=1, top-K logprobs) and compared with the reference at each position:
          top1   = the candidate's most likely token equals the reference's
          kl     = KL(ref || cand) over the reference's top-K tokens (both renormalised over that set; missing -> floor)
          nll    = -log p_cand(token the reference chose), averaged -> perplexity of the reference text under the candidate
Both servers are hit at /v1/completions with a token-id prompt (llama.cpp and vLLM accept that) and logprobs=K.
Usage: token_agreement.py ref  URL OUTDIR [--n 64] [--len 128]
       token_agreement.py cand URL OUTDIR LABEL
Key: from the file in $KEY_FILE (never printed)."""
import json, math, os, sys, urllib.request, concurrent.futures as cf

K = 20
KEY = open(os.environ["KEY_FILE"]).readline().strip() if os.environ.get("KEY_FILE") else "none"


def post(url, body):
    r = urllib.request.Request(url + "/v1/completions", json.dumps(body).encode(),
                               {"Content-Type": "application/json", "Authorization": "Bearer " + KEY})
    return json.load(urllib.request.urlopen(r, timeout=600))


def model(url):
    r = urllib.request.Request(url + "/v1/models", headers={"Authorization": "Bearer " + KEY})
    return json.load(urllib.request.urlopen(r, timeout=60))["data"][0]["id"]


def tokenize(url, text):
    # llama.cpp: /tokenize ; vLLM: /tokenize  (both accept {"prompt"|"content"})
    for path, body, key in (("/tokenize", {"content": text}, "tokens"), ("/tokenize", {"prompt": text, "model": model(url)}, "tokens")):
        try:
            r = urllib.request.Request(url + path, json.dumps(body).encode(), {"Content-Type": "application/json", "Authorization": "Bearer " + KEY})
            return json.load(urllib.request.urlopen(r, timeout=60))[key]
        except Exception:
            continue
    raise RuntimeError("no /tokenize")


def top(choice):
    """{token_text: logprob} of the next-token alternatives, engine-independent (llama.cpp and vLLM both fill top_logprobs)."""
    lp = choice.get("logprobs") or {}
    tl = lp.get("top_logprobs") or []
    if tl:
        return tl[0]
    cont = lp.get("content") or []          # llama.cpp newer format
    if cont:
        return {t["token"]: t["logprob"] for t in cont[0].get("top_logprobs", [])}
    return {}


PROMPTS = [  # varied raw-text openings: prose, code, maths, Russian, lists, dialogue
    "The history of the printing press begins", "def merge_sorted(a, b):\n    \"\"\"Merge two sorted lists.\"\"\"\n",
    "Theorem. Every bounded monotone sequence of real numbers", "Москва — столица России, крупнейший по численности",
    "Ingredients:\n- 2 cups flour\n", "Q: Why is the sky blue?\nA:", "In 1969, the Apollo 11 mission",
    "SELECT customer_id, SUM(amount)\nFROM orders\n", "Photosynthesis is the process by which", "Dear hiring manager,\n\nI am writing",
    "Квантовая механика описывает поведение", "#include <stdio.h>\n\nint main(void) {\n", "The three laws of thermodynamics are",
    "To install the package, run", "Once upon a time, in a small village", "Rust's ownership model guarantees",
    "The French Revolution of 1789", "Машинное обучение — это раздел", "Step 1: Preheat the oven to", "The derivative of sin(x) is",
    "function debounce(fn, ms) {\n", "Mount Everest, the highest mountain", "Ваш заказ №", "The main causes of inflation are",
    "In linear algebra, an eigenvector", "git rebase is used to", "Climate change refers to", "Шахматы — настольная логическая игра",
    "The mitochondria is", "HTTP status code 404 means", "A haiku about autumn:\n", "The capital of Australia is",
]


def ref(url, out, n=64, length=128):
    os.makedirs(out, exist_ok=True)
    prompts = (PROMPTS * ((n + len(PROMPTS) - 1) // len(PROMPTS)))[:n]
    rows = []
    for i, p in enumerate(prompts):
        ids = tokenize(url, p)
        cont = []
        r = post(url, {"model": model(url), "prompt": ids, "max_tokens": length, "temperature": 0, "logprobs": K})
        text_tokens = (r["choices"][0].get("logprobs") or {}).get("tokens") or []
        # the reference continuation as ids: tokenize prompt+text and take what follows the prompt ids
        lpc = (r["choices"][0].get("logprobs") or {}).get("content") or []
        if lpc and all("id" in c for c in lpc):          # llama.cpp gives the generated token ids directly
            cont = [c["id"] for c in lpc]
        else:
            full = tokenize(url, p + r["choices"][0]["text"])
            cont = full[len(ids):]
        rows.append({"i": i, "prompt_ids": ids, "cont_ids": cont[:length]})
        print("ref %d/%d: %d tokens" % (i + 1, n, len(cont)), flush=True)
    with open(os.path.join(out, "reference.jsonl"), "w") as f:
        for r in rows:
            f.write(json.dumps(r) + "\n")
    cand(url, out, "reference-self")      # the reference's own top-K at each position (teacher-forced, same path as candidates)


def score_one(url, mid, ids):
    r = post(url, {"model": mid, "prompt": ids, "max_tokens": 1, "temperature": 0, "logprobs": K})
    return top(r["choices"][0])


def cand(url, out, label):
    rows = [json.loads(l) for l in open(os.path.join(out, "reference.jsonl"))]
    mid = model(url)
    jobs = []
    for r in rows:
        ids = r["prompt_ids"]
        for j in range(len(r["cont_ids"])):
            jobs.append((r["i"], j, ids + r["cont_ids"][:j]))
    res = {}
    with cf.ThreadPoolExecutor(4) as ex:
        for (i, j, _), t in zip(jobs, ex.map(lambda x: score_one(url, mid, x[2]), jobs)):
            res["%d:%d" % (i, j)] = t
    with open(os.path.join(out, "topk-%s.json" % label), "w") as f:
        json.dump(res, f)
    if label != "reference-self":
        compare(out, label)


def compare(out, label):
    R = json.load(open(os.path.join(out, "topk-reference-self.json")))
    C = json.load(open(os.path.join(out, "topk-%s.json" % label)))
    top1 = kl = nll = 0.0
    n = 0
    floor = math.log(1e-6)
    for k, rt in R.items():
        ct = C.get(k) or {}
        if not rt or not ct:
            continue
        n += 1
        rb, cb = max(rt, key=rt.get), max(ct, key=ct.get)
        top1 += rb == cb
        zr = math.log(sum(math.exp(v) for v in rt.values()))
        cs = {t: ct.get(t, floor) for t in rt}
        zc = math.log(sum(math.exp(v) for v in cs.values()))
        kl += sum(math.exp(rt[t] - zr) * ((rt[t] - zr) - (cs[t] - zc)) for t in rt)
        nll -= ct.get(rb, floor)
    s = {"label": label, "positions": n, "top1_agreement": round(top1 / n, 4), "kl_topk": round(kl / n, 5),
         "ppl_of_reference_text": round(math.exp(nll / n), 4)}
    print(json.dumps(s))
    with open(os.path.join(out, "summary.jsonl"), "a") as f:
        f.write(json.dumps(s) + "\n")


if __name__ == "__main__":
    mode, url, out = sys.argv[1], sys.argv[2].rstrip("/"), sys.argv[3]
    if mode == "ref":
        a = sys.argv[4:]
        n = int(a[a.index("--n") + 1]) if "--n" in a else 64
        length = int(a[a.index("--len") + 1]) if "--len" in a else 128
        ref(url, out, n, length)
    else:
        cand(url, out, sys.argv[4])
