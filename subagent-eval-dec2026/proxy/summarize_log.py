#!/usr/bin/env python3
"""Per-tag summary of the proxy log: requests, tokens, time split into prompt reading and generation, speeds.
Usage: summarize_log.py [logs/requests.jsonl] [TAG-substring]"""
import json, os, sys
from collections import OrderedDict

path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "logs", "requests.jsonl")
want = sys.argv[2] if len(sys.argv) > 2 else ""
tags = OrderedDict()
for line in open(path):
    try:
        r = json.loads(line)
    except ValueError:
        continue
    if want not in r.get("tag", ""):
        continue
    t = tags.setdefault(r["tag"], {"n": 0, "err": 0, "prompt": 0, "cached": 0, "completion": 0, "ttft": 0.0, "total": 0.0,
                                    "first": r["ts"], "last": r["ts"]})
    t["n"] += 1
    t["err"] += 1 if (r.get("status") != 200 or r.get("error")) else 0
    for k in ("prompt", "cached", "completion"):
        t[k] += r.get(k) or 0
    if r.get("prompt_ms") is not None and r.get("gen_ms") is not None:  # exact split from the server's timings
        t["ttft"] += r["prompt_ms"] / 1000.0
        t["total"] += (r["prompt_ms"] + r["gen_ms"]) / 1000.0
    else:
        t["ttft"] += r.get("ttft_s") or 0
        t["total"] += r.get("total_s") or 0
    t["reasoning"] = t.get("reasoning", 0) + (r.get("reasoning") or 0)
    t["last"] = r["ts"]
print("%-34s %5s %4s %11s %7s %10s %7s %8s %8s %9s %9s" % ("tag", "req", "err", "prompt tok", "cached", "output tok",
      "think", "read h", "gen h", "read t/s", "gen t/s"))
for tag, t in tags.items():
    gen = t["total"] - t["ttft"]
    fresh = t["prompt"] - t["cached"]
    print("%-34s %5d %4d %11d %6.0f%% %10d %6.0f%% %8.2f %8.2f %9.0f %9.1f" % (
        tag[:34], t["n"], t["err"], t["prompt"], 100.0 * t["cached"] / t["prompt"] if t["prompt"] else 0, t["completion"],
        100.0 * t.get("reasoning", 0) / t["completion"] if t["completion"] else 0,
        t["ttft"] / 3600, gen / 3600, fresh / t["ttft"] if t["ttft"] else 0, t["completion"] / gen if gen else 0))
