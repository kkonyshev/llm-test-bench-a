#!/usr/bin/env python3
"""Open WebUI background tasks (title, tags, search queries, follow-ups) on real chats, with Open WebUI's own default
templates (open_webui/config.py, v0.13.5), rendered the way Open WebUI renders {{MESSAGES:END:n}} ("ROLE: content").
gen   : run one model on every (chat, task); record raw output, JSON validity (Open WebUI cuts from the first '{' to the
        last '}' and json-loads it), schema validity and latency.        -> <out>/owui-<label>.jsonl
judge3 = judge2 + resume and retry on connection errors. judge : DeepSeek scores the outputs of all labels for each (chat, task) at once, shuffled and anonymised, 1-5.
                                                                          -> <out>/owui-judge.jsonl
Chats come from a private file and never leave this host. Usage:
  owui_tasks.py gen   URL LABEL CHATS.json OUTDIR [--n 120]
  owui_tasks.py judge URL CHATS.json OUTDIR LABEL1,LABEL2,...  [--n 120]"""
import json, os, random, re, sys, time, urllib.request, concurrent.futures as cf

KEY = open(os.environ["KEY_FILE"]).readline().strip()
T = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "owui_templates.json")))
TASKS = {"title": ("DEFAULT_TITLE_GENERATION_PROMPT_TEMPLATE", "title", str),
         "tags": ("DEFAULT_TAGS_GENERATION_PROMPT_TEMPLATE", "tags", list),
         "queries": ("DEFAULT_QUERY_GENERATION_PROMPT_TEMPLATE", "queries", list),
         "follow_ups": ("DEFAULT_FOLLOW_UP_GENERATION_PROMPT_TEMPLATE", "follow_ups", list)}
CAP = 4000   # characters per message in the rendered history (very long code answers are cut; the same for every model)


def chat(url, model, prompt, max_tokens=512, extra=None):
    body = {"model": model, "messages": [{"role": "user", "content": prompt}], "max_tokens": max_tokens, "temperature": 0}
    body.update(extra or {})
    body.update(json.loads(os.environ.get("OWUI_EXTRA", "{}")))   # e.g. {"reasoning_effort": "none"}: what Open WebUI sends for tasks
    r = urllib.request.Request(url + "/v1/chat/completions", json.dumps(body).encode(),
                               {"Content-Type": "application/json", "Authorization": "Bearer " + KEY})
    t0 = time.time()
    j = json.load(urllib.request.urlopen(r, timeout=1800))
    return j["choices"][0]["message"].get("content") or "", time.time() - t0, j.get("usage", {})


def model_id(url):
    r = urllib.request.Request(url + "/v1/models", headers={"Authorization": "Bearer " + KEY})
    return json.load(urllib.request.urlopen(r, timeout=60))["data"][0]["id"]


def render(tpl, messages):
    def repl(m):
        n = int(m.group(1))
        return "\n".join("%s: %s" % (x["role"].upper(), x["content"][:CAP]) for x in messages[-n:])
    s = re.sub(r"\{\{MESSAGES:END:(\d+)\}\}", repl, tpl)
    return s.replace("{{CURRENT_DATE}}", "2026-12-07")


def parse(text, key, typ):
    a, b = text.find("{"), text.rfind("}")
    try:
        j = json.loads(text[a:b + 1]) if a >= 0 and b > a else None
    except ValueError:
        j = None
    ok_json = isinstance(j, dict)
    ok_schema = ok_json and isinstance(j.get(key), typ) and (typ is str or all(isinstance(x, str) for x in j[key]))
    return ok_json, ok_schema, (j.get(key) if ok_schema else None)


def gen(url, label, chats, out, n):
    mid = model_id(url)
    jobs = [(c, t) for c in chats[:n] for t in TASKS]

    def one(ct):
        c, t = ct
        tpl, key, typ = TASKS[t]
        text, dt, usage = chat(url, mid, render(T[tpl], c["messages"]))
        ok_json, ok_schema, val = parse(text, key, typ)
        return {"chat": c["id"], "task": t, "label": label, "raw": text, "value": val, "json_ok": ok_json,
                "schema_ok": ok_schema, "latency_s": round(dt, 3), "completion_tokens": usage.get("completion_tokens")}
    with cf.ThreadPoolExecutor(1) as ex, open(os.path.join(out, "owui-%s.jsonl" % label), "w") as f:   # one at a time: latency as a user sees it
        for i, r in enumerate(ex.map(one, jobs)):
            f.write(json.dumps(r, ensure_ascii=False) + "\n")
            if i % 40 == 0:
                print("%s %d/%d" % (label, i, len(jobs)), flush=True)


JUDGE = """You are grading the output of a small "task model" that Open WebUI uses in the background.
Task: {task_desc}
Here is the chat it was given:
<chat>
{history}
</chat>
Candidate outputs (raw text exactly as the model returned it):
{cands}
Score every candidate from 1 to 5: 5 = correct format and as useful as it could be; 4 = good, minor issues;
3 = usable but clearly weaker (vague, wrong language, too long); 2 = mostly wrong or unusable; 1 = broken format or nonsense.
Invalid JSON or a missing key is at most 1. Reply with JSON only: {{"scores": {{"A": n, "B": n, ...}}}}"""
DESC = {"title": "a 2-4 word title for the chat as JSON {\"title\": ...}, in the chat's language, no emojis",
        "tags": "1-3 broad + 1-3 specific topic tags as JSON {\"tags\": [...]}, in the chat's language",
        "queries": "1-3 useful web search queries as JSON {\"queries\": [...]} (empty list only if no search can help)",
        "follow_ups": "3-5 natural next messages from the user as JSON {\"follow_ups\": [...]}"}


def owui_cut(raw):
    a, b = raw.find("{"), raw.rfind("}")
    return raw[a:b + 1] if a >= 0 and b > a else raw


def judge(url, chats, out, labels, n):
    mid = model_id(url)
    res = {l: {(r["chat"], r["task"]): r for r in map(json.loads, open(os.path.join(out, "owui-%s.jsonl" % l)))} for l in labels}
    rows = []
    jobs = [(c, t) for c in chats[:n] for t in TASKS]

    def one(ct):
        c, t = ct
        order = labels[:]
        random.Random(hash((c["id"], t)) & 0xffffffff).shuffle(order)
        letters = "ABCDEFGH"[:len(order)]
        cands = "\n".join("%s:\n%s\n" % (L, owui_cut(res[l][(c["id"], t)]["raw"])[:1500]) for L, l in zip(letters, order))
        hist = "\n".join("%s: %s" % (x["role"].upper(), x["content"][:CAP]) for x in c["messages"][-6:])
        for attempt in range(60):   # judge3: wait out a DeepSeek restart (up to ~1 h)
            try:
                text, dt, _ = chat(url, mid, JUDGE.format(task_desc=DESC[t], history=hist, cands=cands), max_tokens=8192)
                break
            except Exception as e:
                print("judge retry %d: %s" % (attempt, e), flush=True); time.sleep(60)
        else:
            return {"chat": c["id"], "task": t, "scores": None, "judge_raw": "no answer after retries"}
        a, b = text.rfind("{\"scores\""), text.rfind("}")
        try:
            s = json.loads(text[a:b + 1])["scores"] if a >= 0 else json.loads(text[text.find("{"):b + 1])["scores"]
            return {"chat": c["id"], "task": t, "scores": {l: s.get(L) for L, l in zip(letters, order)}}
        except Exception:
            return {"chat": c["id"], "task": t, "scores": None, "judge_raw": text[-300:]}
    fn = os.path.join(out, os.environ.get("JUDGE_OUT", "owui-judge.jsonl"))
    done = [r for r in map(json.loads, open(fn))] if os.path.exists(fn) else []
    done = [r for r in done if r.get("scores")]          # judge3: resume, keep parsed rows, redo the rest
    have = {(r["chat"], r["task"]) for r in done}
    jobs = [(c, t) for c, t in jobs if (c["id"], t) not in have]
    print("judge resume: %d done, %d to go" % (len(done), len(jobs)), flush=True)
    with open(fn, "w") as f:
        for r in done:
            f.write(json.dumps(r) + "\n")
    with cf.ThreadPoolExecutor(1) as ex, open(fn, "a") as f:
        for i, r in enumerate(ex.map(one, jobs)):
            f.flush()
            f.write(json.dumps(r) + "\n")
            if i % 20 == 0:
                print("judge %d/%d" % (i, len(jobs)), flush=True)


if __name__ == "__main__":
    a = sys.argv[1:]
    n = int(a[a.index("--n") + 1]) if "--n" in a else 120
    if a[0] == "gen":
        gen(a[1].rstrip("/"), a[2], json.load(open(a[3])), a[4], n)
    else:
        judge(a[1].rstrip("/"), json.load(open(a[2])), a[3], a[4].split(","), n)
