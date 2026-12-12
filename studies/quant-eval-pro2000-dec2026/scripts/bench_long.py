#!/usr/bin/env python3
"""Decode speed at long context on a llama.cpp server: a fresh ~N-token prompt (random words, nothing cached), then 256
generated tokens with ignore_eos; reports the server's own timings (prompt and generation tok/s).
Usage: KEY_FILE=... bench_long.py URL LABEL [N1 N2 ...]   (default 8000 30000)"""
import json, os, random, sys, urllib.request
url, label = sys.argv[1].rstrip("/"), sys.argv[2]
ns = [int(x) for x in sys.argv[3:]] or [8000, 30000]
key = open(os.environ["KEY_FILE"]).readline().strip()
words = "river stone cloud market engine silver window garden letter shadow orange planet music bridge winter forest".split()
for n in ns:
    rnd = random.Random(n * 7919 + random.randint(0, 10 ** 6))
    text = " ".join(rnd.choice(words) for _ in range(int(n * 0.75)))
    body = {"model": "x", "messages": [{"role": "user", "content": "%d. %s\nContinue the story above." % (rnd.randint(0, 10 ** 9), text)}],
            "max_tokens": 256, "temperature": 0, "ignore_eos": True}
    r = urllib.request.Request(url + "/v1/chat/completions", json.dumps(body).encode(),
                               {"Content-Type": "application/json", "Authorization": "Bearer " + key})
    try:
        j = json.load(urllib.request.urlopen(r, timeout=3600))
        t = j.get("timings", {})
        print("%s long n=%d: prompt %d tok %.0f tok/s, decode %d tok %.1f tok/s" % (
            label, n, t.get("prompt_n", 0), t.get("prompt_per_second", 0), t.get("predicted_n", 0), t.get("predicted_per_second", 0)))
    except Exception as e:
        print("%s long n=%d: ERROR %s" % (label, n, str(e)[:200]))
