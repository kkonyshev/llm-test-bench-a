"""single_ctx.py: single-stream speed vs prompt length (non-streamed; reads the server's own `timings` if present).
Reports prompt read speed (tok/s), decode tok/s, and speculative-decoding acceptance (draft_n_accepted / draft_n).
Each prompt starts with a unique number so the prefix cache is not reused. Reasoning off (reasoning_effort=none).
Usage: python3 single_ctx.py URL MODEL OUT.json [LENS=100,1000,8000,16000,30000] [REPS=3] [MAXTOK=512]"""
import json, sys, time, random, http.client, urllib.parse

URL, MODEL, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
LENS = [int(x) for x in (sys.argv[4] if len(sys.argv) > 4 else "100,1000,8000,16000,30000").split(",")]
REPS = int(sys.argv[5]) if len(sys.argv) > 5 else 3
MAXTOK = int(sys.argv[6]) if len(sys.argv) > 6 else 512
u = urllib.parse.urlparse(URL)
WORDS = ("the river city market morning light winter story engine table window garden letter music road field "
         "doctor village paper stone bridge harbor forest teacher kitchen station museum mountain island").split()

def prompt(n_tok, seed):
    rnd = random.Random(seed)
    body = " ".join(rnd.choice(WORDS) for _ in range(int(n_tok / 1.07)))
    return f"Request {seed}-{rnd.randint(0, 10**9)}. Text:\n{body}\n\nWrite a long, detailed story inspired by the text above."

out = []
for L in LENS:
    for rep in range(REPS):
        msg = {"model": MODEL, "messages": [{"role": "user", "content": prompt(L, 7000 + 10 * L + rep)}],
               "max_tokens": MAXTOK, "stream": False, "reasoning_effort": "none", "temperature": 0.7}
        t0 = time.time()
        c = http.client.HTTPConnection(u.hostname, u.port or 80, timeout=1800)
        c.request("POST", "/v1/chat/completions", json.dumps(msg), {"Content-Type": "application/json"})
        j = json.loads(c.getresponse().read()); wall = time.time() - t0
        t = j.get("timings") or {}; us = j.get("usage") or {}
        row = {"len": L, "rep": rep, "wall": wall, "prompt_tokens": us.get("prompt_tokens"),
               "completion_tokens": us.get("completion_tokens"), "pp": t.get("prompt_per_second"),
               "tg": t.get("predicted_per_second"), "draft_n": t.get("draft_n"), "draft_acc": t.get("draft_n_accepted"),
               "finish": (j.get("choices") or [{}])[0].get("finish_reason"), "timings": t}
        out.append(row); json.dump(out, open(OUT, "w"), indent=1)
        acc = (row["draft_acc"] / row["draft_n"]) if row["draft_n"] else None
        print(f"len {L:>6} (prompt {row['prompt_tokens']:>6}) rep {rep}: prompt {row['pp'] or 0:8.0f} tok/s  "
              f"decode {row['tg'] or 0:6.1f} tok/s  gen {row['completion_tokens']} ({row['finish']})  "
              f"draft acc {acc if acc is None else round(acc, 2)}  wall {wall:5.1f} s", flush=True)
