#!/usr/bin/env python3
"""Summary for the Inkling and BerryLM runs (numbers only, no chat text) -> results/summary-inkling-berry.{json,md}."""
import glob, json, os, re, statistics as st, subprocess
os.chdir("/data/apps/quant-eval")
V = [("inkorig", "Inkling-2-Mini original NVFP4+MXFP8 (vLLM 0.35, RTX 5090)", "inkling-orig-card-5090"),
     ("inkling", "Inkling-2-Mini SQ-15 (Strata 0.2.26, PRO 2000)", "inkling-sq15-card-pro2000"),
     ("inkgguf", "Inkling-2-Mini NVFP4 GGUF (llama.cpp, PRO 2000)", "inkling-gguf-card-pro2000"),
     ("berryq4", "BerryLM-OS Q4_K_M (llama.cpp PR #30234)", "berry-q4-card-pro2000"),
     ("berryq6", "BerryLM-OS Q6_K (llama.cpp PR #30234, RTX 5090)", "berry-q6-card-5090")]
newest = lambda p: (sorted(glob.glob(p, recursive=True), key=os.path.getmtime) or [None])[-1]
NUM = re.compile(r"-?\d[\d\s,]*(?:\.\d+)?")
norm = lambda x: re.sub(r"[\s,]", "", x).rstrip(".").removesuffix(".0")
def ans(t):
    t = t.replace("**", ""); i = t.rfind("Ответ"); n = NUM.findall(t[i:] if i >= 0 else t) or NUM.findall(t)
    return norm(n[0] if i >= 0 and n else (n[-1] if n else ""))
S = {}
for v, name, aid in V:
    s = S[v] = {"name": name}
    for suite, task, metric in [("gsm8k", "gsm8k", "exact_match,flexible-extract"), ("ifeval", "ifeval", "prompt_level_strict_acc,none"),
                                ("ifeval", "ifeval", "inst_level_loose_acc,none"), ("mmlu_pro", "mmlu_pro", "exact_match,custom-extract")]:
        f = newest("results/lm-eval/%s/%s/**/results_*.json" % (v, suite))
        if f: s["%s:%s" % (task, metric.split(",")[0])] = json.load(open(f))["results"][task][metric]
    f = newest("results/lm-eval/%s/mgsm_ru/**/samples_*.jsonl" % v)
    if f:
        rs = [json.loads(l) for l in open(f)]; rs = [r for r in rs if r.get("filter") == "flexible-extract"] or rs
        s["mgsm_ru"] = sum(ans(r["resps"][0][0]) == norm(str(r["target"])) for r in rs) / len(rs)
    f = newest("results/lm-eval/%s/ruler/**/results_*.json" % v)
    if f:
        R = json.load(open(f))["results"]
        for L in ("4096", "16384"):
            x = {t: r.get(L + ",none") for t, r in R.items() if isinstance(r.get(L + ",none"), (int, float))}
            if x:
                s["ruler_%s_niah" % L] = st.mean(y for t, y in x.items() if t.startswith("niah"))
                s["ruler_%s_qa" % L] = st.mean(y for t, y in x.items() if "qa" in t)
                s["ruler_%s_vt" % L] = x.get("ruler_vt"); s["ruler_%s_cwe" % L] = x.get("ruler_cwe")
    try:
        rs = [json.loads(l) for l in open("private/owui-%s.jsonl" % v)]
        s["owui_schema_ok"] = sum(r["schema_ok"] for r in rs) / len(rs)
    except FileNotFoundError: pass
    out = subprocess.run(["sh", "-c", "cd ~/bench/subagent-eval-dec2026 && python3 aider/score.py \"$HOME/bench/aider-bench/aider/tmp.benchmarks/*--polyglot-90-%s\"" % aid],
                         stdout=subprocess.PIPE, universal_newlines=True).stdout
    m = re.search(r"(\d+)/90\s+pass1 (\d+).*pass2 (\d+).*well-formed (\d+)%", out)
    if m: s.update(aider_done=int(m.group(1)), aider_pass1=int(m.group(2)) / 90, aider_pass2=int(m.group(3)) / 90, aider_wellformed=int(m.group(4)) / 100)
json.dump(S, open("results/summary-inkling-berry.json", "w"), indent=1)
p = lambda x: ("%.1f %%" % (100 * x)).replace(".", ",") if isinstance(x, (int, float)) else "—"
rows = [("GSM8K", lambda s: p(s.get("gsm8k:exact_match"))), ("IFEval: запросы строго", lambda s: p(s.get("ifeval:prompt_level_strict_acc"))),
        ("IFEval: инструкции", lambda s: p(s.get("ifeval:inst_level_loose_acc"))), ("MGSM-ru", lambda s: p(s.get("mgsm_ru"))),
        ("MMLU-Pro (1 400)", lambda s: p(s.get("mmlu_pro:exact_match"))),
        ("RULER поиск 4K / 16K", lambda s: p(s.get("ruler_4096_niah")) + " / " + p(s.get("ruler_16384_niah"))),
        ("RULER вопросы по тексту 4K / 16K", lambda s: p(s.get("ruler_4096_qa")) + " / " + p(s.get("ruler_16384_qa"))),
        ("RULER variable tracking 4K / 16K", lambda s: p(s.get("ruler_4096_vt")) + " / " + p(s.get("ruler_16384_vt"))),
        ("RULER common words 4K / 16K", lambda s: p(s.get("ruler_4096_cwe")) + " / " + p(s.get("ruler_16384_cwe"))),
        ("Aider-90: со 2-й / с 1-й попытки", lambda s: p(s.get("aider_pass2")) + " / " + p(s.get("aider_pass1"))),
        ("Aider: правки без ошибок формата", lambda s: p(s.get("aider_wellformed"))),
        ("Open WebUI: валидный JSON", lambda s: p(s.get("owui_schema_ok")))]
with open("results/summary-inkling-berry.md", "w") as f:
    f.write("| | " + " | ".join(S[v]["name"] for v, _, _ in V) + " |\n|---|" + "---|" * len(V) + "\n")
    for n, fn in rows: f.write("| %s | %s |\n" % (n, " | ".join(fn(S[v]) for v, _, _ in V)))
print(open("results/summary-inkling-berry.md").read())
