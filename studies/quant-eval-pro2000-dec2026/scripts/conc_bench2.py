#!/usr/bin/env python3
# Concurrency test for any OpenAI-compatible server (vLLM or llama.cpp): N parallel streamed requests (1/2/4/8),
# distinct prompts, fixed output length (ignore_eos). Same prompts and output length as conc_bench.py.
# Per request: TTFT = first content token; decode speed = (tokens - 1) / (end - first token).
# Usage: conc_bench2.py URL KEY_FILE OUT.json MODEL
import json, sys, time, threading, urllib.request, random

URL, KEY, OUT, MODEL = sys.argv[1], open(sys.argv[2]).readline().strip(), sys.argv[3], sys.argv[4]
GEN = 256
random.seed(1)
WORDS = "river stone market engine signal garden window copper winter planet ladder violin harbor forest pencil meadow".split()

def prompt(i, n_words):
    body = " ".join(random.choice(WORDS) for _ in range(n_words))
    return f"Request {i} {random.random()}. Here is a list of words: {body}\n\nWrite a long story that uses these words."

def call(p, res, k):
    d = json.dumps({"model": MODEL, "messages": [{"role": "user", "content": p}], "max_tokens": GEN, "temperature": 0.7,
                    "ignore_eos": True, "stream": True, "stream_options": {"include_usage": True}}).encode()
    rq = urllib.request.Request(URL + "/v1/chat/completions", d, {"Authorization": "Bearer " + KEY, "Content-Type": "application/json"})
    t0 = time.time(); first = None; usage = {}
    with urllib.request.urlopen(rq, timeout=900) as r:
        for line in r:
            line = line.decode().strip()
            if not line.startswith("data:") or line == "data: [DONE]": continue
            j = json.loads(line[5:])
            if j.get("usage"): usage = j["usage"]
            for c in j.get("choices") or []:
                dl = c.get("delta") or {}
                if first is None and (dl.get("content") or dl.get("reasoning_content") or dl.get("reasoning")): first = time.time()
    end = time.time(); gen = usage.get("completion_tokens", GEN)
    res[k] = dict(wall=end - t0, gen=gen, prompt=usage.get("prompt_tokens", 0), ttft=(first or end) - t0,
                  tg=(gen - 1) / max(end - (first or t0), 1e-6))

rows = []
call(prompt(0, 50), {}, 0)  # warm-up
for label, nw in [("short", 150), ("long", 1500)]:
    for n in (1, 2, 4, 8):
        for rep in range(2):
            res = {}
            th = [threading.Thread(target=call, args=(prompt(k, nw), res, k)) for k in range(n)]
            t0 = time.time(); [x.start() for x in th]; [x.join() for x in th]; wall = time.time() - t0
            v = list(res.values())
            row = dict(prompt=label, n=n, rep=rep, wall=round(wall, 1), prompt_tok=round(sum(x["prompt"] for x in v) / max(len(v), 1)),
                       agg_tg=round(sum(x["gen"] for x in v) / wall, 1), per_req_tg=round(sum(x["tg"] for x in v) / max(len(v), 1), 1),
                       ttft_max=round(max(x["ttft"] for x in v), 2), ok=len(v))
            rows.append(row); print(json.dumps(row), flush=True)
json.dump(rows, open(OUT, "w"), indent=1)
