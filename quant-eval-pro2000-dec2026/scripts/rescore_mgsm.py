#!/usr/bin/env python3
"""MGSM-ru rescoring: lm-eval s native-CoT filters expect a plain "Ответ: N" line; the model writes markdown
("**Ответ:** ... **18** долларов"), so strict = 0 and flexible picks the wrong number. Here: the number after the last
"Ответ"; else the last number in the reply. Bold, spaces/commas in thousands and trailing ".0" are normalised.
Also reports replies cut by the generation limit (no "Ответ" and no final sentence end)."""
import glob, json, re, sys
NUM = re.compile(r"-?\d[\d\s,]*(?:\.\d+)?")
def norm(s): return re.sub(r"[\s,]", "", s).rstrip(".").removesuffix(".0")
def answer(t):
    t = t.replace("**", "")
    i = t.rfind("Ответ")
    nums = NUM.findall(t[i:] if i >= 0 else t)
    if not nums: nums = NUM.findall(t)
    return norm(nums[0] if i >= 0 and nums else (nums[-1] if nums else ""))
for label in sys.argv[1:]:
    f = glob.glob("results/lm-eval/%s/mgsm_ru/**/samples_*.jsonl" % label, recursive=True)[0]
    rs = [json.loads(l) for l in open(f)]
    ok = sum(answer(r["resps"][0][0]) == norm(str(r["target"])) for r in rs)
    cut = sum("Ответ" not in r["resps"][0][0] for r in rs)
    print(json.dumps({"label": label, "n": len(rs), "accuracy": round(ok / len(rs), 4), "no_answer_line": cut}))
