"""Aggregate DeepSeek judge scores (1-5) per model and task from owui-judge-g1..g4 (numbers only, no chat text).
The anchor q4 is in every group; we also report each model's score minus q4's score on the same (chat, task) items."""
import json, glob, collections, statistics as st
by = collections.defaultdict(list); byt = collections.defaultdict(lambda: collections.defaultdict(list))
diff = collections.defaultdict(list); n_null = 0; groups = collections.defaultdict(set)
for f in sorted(glob.glob("private/owui-judge-g[1-4].jsonl")):
    g = f.split("-")[-1].split(".")[0]
    for line in open(f):
        r = json.loads(line); s = r.get("scores")
        if not s: n_null += 1; continue
        a = s.get("q4")
        for m, v in s.items():
            if not isinstance(v, (int, float)): continue
            groups[m].add(g)
            if m == "q4": by["q4@" + g].append(v)
            else:
                by[m].append(v); byt[m][r["task"]].append(v)
                if isinstance(a, (int, float)): diff[m].append(v - a)
print("unparsed rows:", n_null)
print("%-10s %5s %6s %6s | %-6s %-6s %-6s %-6s | %s" % ("model", "n", "mean", "vs q4", "title", "tags", "query", "follow", "groups"))
rows = []
for m, v in by.items():
    if m.startswith("q4@"): continue
    t = byt[m]
    rows.append((st.mean(v), m, len(v), st.mean(diff[m]) if diff[m] else float("nan"),
                 [st.mean(t[k]) if t[k] else float("nan") for k in ("title", "tags", "queries", "follow_ups")], sorted(groups[m])))
for mean, m, n, d, ts, gs in sorted(rows, reverse=True):
    print("%-10s %5d %6.2f %+6.2f | %s | %s" % (m, n, mean, d, " ".join("%5.2f " % x for x in ts), ",".join(gs)))
for k in sorted(k for k in by if k.startswith("q4@")):
    print("%-10s %5d %6.2f   (anchor)" % (k, len(by[k]), st.mean(by[k])))
