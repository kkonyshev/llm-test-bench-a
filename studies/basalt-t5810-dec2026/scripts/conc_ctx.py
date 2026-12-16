"""conc_ctx.py: parallel requests vs prompt length for an OpenAI-compatible server (streamed).
For each prompt length (tokens, approx.) and each N, sends N requests at once; each prompt starts with a unique
number so the prefix cache cannot reuse another request. Per request: TTFT, decode tok/s = (tokens-1)/(end-first token).
Usage: python3 conc_ctx.py URL MODEL OUT.json [LENS=1000,8000,16000,30000] [NS=1,2,4,8] [MAXTOK=256]
Key (optional): env KEY_FILE. Reasoning off via reasoning_effort=none."""
import json, os, sys, time, threading, random, http.client, urllib.parse

URL, MODEL, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
LENS = [int(x) for x in (sys.argv[4] if len(sys.argv) > 4 else "1000,8000,16000,30000").split(",")]
NS = [int(x) for x in (sys.argv[5] if len(sys.argv) > 5 else "1,2,4,8").split(",")]
MAXTOK = int(sys.argv[6]) if len(sys.argv) > 6 else 256
KEY = open(os.environ["KEY_FILE"]).read().strip() if os.environ.get("KEY_FILE") else None
u = urllib.parse.urlparse(URL)
WORDS = ("the river city market morning light winter story engine table window garden letter music road field "
         "doctor village paper stone bridge harbor forest teacher kitchen station museum mountain island").split()

def prompt(n_tok, seed):
    rnd = random.Random(seed)
    # ~1.07 tokens per word (measured) for this vocabulary; measured prompt sizes come back in usage
    body = " ".join(rnd.choice(WORDS) for _ in range(int(n_tok / 1.07)))
    return f"Request {seed}-{rnd.randint(0, 10**9)}. Text:\n{body}\n\nWrite a long, detailed story inspired by the text above."

def one(n_tok, seed, res):
    msg = {"model": MODEL, "messages": [{"role": "user", "content": prompt(n_tok, seed)}], "max_tokens": MAXTOK,
           "stream": True, "stream_options": {"include_usage": True}, "reasoning_effort": "none", "temperature": 0.7}
    h = {"Content-Type": "application/json"}
    if KEY: h["Authorization"] = "Bearer " + KEY
    t0 = time.time(); first = None; n = 0; usage = None; err = None
    try:
        c = http.client.HTTPConnection(u.hostname, u.port or 80, timeout=1800)
        c.request("POST", "/v1/chat/completions", json.dumps(msg), h)
        r = c.getresponse()
        if r.status != 200:
            err = f"HTTP {r.status}: {r.read()[:300]!r}"
        else:
            for line in r:
                line = line.strip()
                if not line.startswith(b"data:"): continue
                d = line[5:].strip()
                if d == b"[DONE]": break
                j = json.loads(d)
                if j.get("usage"): usage = j["usage"]
                for ch in j.get("choices") or []:
                    dl = ch.get("delta") or {}
                    if dl.get("content") or dl.get("reasoning_content"):
                        n += 1
                        if first is None: first = time.time()
    except Exception as e:
        err = repr(e)
    end = time.time()
    toks = (usage or {}).get("completion_tokens", n)
    res.append({"ttft": (first - t0) if first else None, "total": end - t0, "tokens": toks, "chunks": n,
                "prompt_tokens": (usage or {}).get("prompt_tokens"), "start": t0, "first": first, "end": end,
                "tg": (toks - 1) / (end - first) if first and end > first and toks > 1 else None, "err": err})

out = []
for L in LENS:
    for N in NS:
        res = []; th = [threading.Thread(target=one, args=(L, 1000 * N + i + L, res)) for i in range(N)]
        t0 = time.time(); [t.start() for t in th]; [t.join() for t in th]; wall = time.time() - t0
        ok = [r for r in res if not r["err"] and r["tokens"]]
        tot = sum(r["tokens"] for r in ok)
        row = {"len": L, "n": N, "ok": len(ok), "wall": wall, "agg_tps": tot / wall if wall else None,
               "prompt_tokens": max([r["prompt_tokens"] or 0 for r in ok] or [0]),
               "tg_mean": sum(r["tg"] for r in ok if r["tg"]) / max(1, sum(1 for r in ok if r["tg"])),
               "ttft_min": min([r["ttft"] for r in ok if r["ttft"]] or [0]),
               "ttft_max": max([r["ttft"] for r in ok if r["ttft"]] or [0]),
               "errors": [r["err"] for r in res if r["err"]], "req": res}
        out.append(row)
        print(f"len {L:>6} (prompt {row['prompt_tokens']:>6}) n={N}: ok {len(ok)}/{N}  total {row['agg_tps']:6.1f} tok/s  "
              f"per req {row['tg_mean']:5.1f}  TTFT {row['ttft_min']:5.1f}-{row['ttft_max']:5.1f} s  wall {wall:6.1f} s"
              + (f"  ERR {row['errors'][0][:120]}" if row["errors"] else ""), flush=True)
        json.dump(out, open(OUT, "w"), indent=1)
