#!/usr/bin/env python3
"""Recompute token agreement of every saved variant against another reference (e.g. BF16) from the saved top-K files.
All variants were teacher-forced on the same token ids (results/agreement/reference.jsonl), so their top-K files
(topk-<label>.json, the Q8 one is topk-reference-self.json) can be compared pairwise without running any model again.
Usage: rebase_agreement.py REF_LABEL label1 label2 ...      (label 'q8' means topk-reference-self.json)
Writes results/agreement/vs-<REF_LABEL>.jsonl"""
import json, math, os, sys
D = "results/agreement"
F = lambda l: os.path.join(D, "topk-reference-self.json" if l == "q8" else "topk-%s.json" % l)
FLOOR = math.log(1e-6)


def compare(R, C):
    top1 = kl = nll = 0.0
    n = 0
    for k, rt in R.items():
        ct = C.get(k) or {}
        if not rt or not ct:
            continue
        n += 1
        rb = max(rt, key=rt.get)
        top1 += rb == max(ct, key=ct.get)
        zr = math.log(sum(math.exp(v) for v in rt.values()))
        cs = {t: ct.get(t, FLOOR) for t in rt}
        zc = math.log(sum(math.exp(v) for v in cs.values()))
        kl += sum(math.exp(rt[t] - zr) * ((rt[t] - zr) - (cs[t] - zc)) for t in rt)
        nll -= ct.get(rb, FLOOR)
    return {"positions": n, "top1_agreement": round(top1 / n, 4), "kl_topk": round(kl / n, 5),
            "ppl_of_reference_choice": round(math.exp(nll / n), 4)}


ref = sys.argv[1]
R = json.load(open(F(ref)))
with open(os.path.join(D, "vs-%s.jsonl" % ref), "w") as out:
    for l in sys.argv[2:]:
        s = dict(reference=ref, label=l, **compare(R, json.load(open(F(l)))))
        print(json.dumps(s))
        out.write(json.dumps(s) + "\n")
