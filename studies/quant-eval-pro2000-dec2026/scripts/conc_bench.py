#!/usr/bin/env python3
# Concurrency test: N parallel requests (1/2/4/8) against one llama-server with 8 slots.
# Each request has a distinct prompt (no shared prefix cache) and a fixed output length (ignore_eos).
import json, sys, time, threading, urllib.request, random

URL = sys.argv[1]           # e.g. http://127.0.0.1:8089
KEY = open(sys.argv[2]).readline().strip()
OUT = sys.argv[3]
GEN = 256
random.seed(1)
WORDS = "river stone market engine signal garden window copper winter planet ladder violin harbor forest pencil meadow".split()

def prompt(i, n_words):
    body = " ".join(random.choice(WORDS) for _ in range(n_words))
    return f"Request {i} {random.random()}. Here is a list of words: {body}\n\nWrite a long story that uses these words."

def call(p, res, k):
    d = json.dumps({"model": "x", "messages": [{"role": "user", "content": p}], "max_tokens": GEN,
                    "temperature": 0.7, "ignore_eos": True}).encode()
    rq = urllib.request.Request(URL + "/v1/chat/completions", d,
                                {"Authorization": "Bearer " + KEY, "Content-Type": "application/json"})
    t0 = time.time()
    r = json.load(urllib.request.urlopen(rq, timeout=900))
    t = r.get("timings", {})
    res[k] = dict(wall=time.time() - t0, gen=r["usage"]["completion_tokens"], prompt=r["usage"]["prompt_tokens"],
                  pp=t.get("prompt_per_second"), tg=t.get("predicted_per_second"), ttft=(t.get("prompt_ms") or 0) / 1000)

rows = []
call(prompt(0, 50), {}, 0)  # warm-up
for label, nw in [("short", 150), ("long", 1500)]:
    for n in (1, 2, 4, 8):
        for rep in range(2):
            res = {}
            th = [threading.Thread(target=call, args=(prompt(k, nw), res, k)) for k in range(n)]
            t0 = time.time(); [x.start() for x in th]; [x.join() for x in th]; wall = time.time() - t0
            v = list(res.values())
            row = dict(prompt=label, n=n, rep=rep, wall=round(wall, 1), prompt_tok=round(sum(x["prompt"] for x in v) / n),
                       agg_tg=round(sum(x["gen"] for x in v) / wall, 1),
                       per_req_tg=round(sum(x["tg"] for x in v) / n, 1),
                       ttft_max=round(max(x["ttft"] for x in v), 2))
            rows.append(row); print(json.dumps(row), flush=True)
json.dump(rows, open(OUT, "w"), indent=1)
