#!/usr/bin/env python3
"""Collect every quant-eval result into results/summary.json and results/summary.md (no chat text, only numbers)."""
import csv, glob, json, os, re, statistics as st
os.chdir("/data/apps/quant-eval")
V = ["bf16", "q8", "q4", "w4a16", "nvfp4"]
NAME = {"bf16": "BF16 (llama.cpp, RTX 5090)", "q8": "Q8_0 (llama.cpp)", "q4": "Q4_K_M (llama.cpp)", "w4a16": "NVFP4 W4A16 (vLLM, Marlin)", "nvfp4": "NVFP4 W4A4 (vLLM, ModelOpt)"}
S = {v: {} for v in V}


def newest(pattern):
    f = sorted(glob.glob(pattern, recursive=True), key=os.path.getmtime)
    return f[-1] if f else None


for v in V:
    s = S[v]
    t = open("results/speed-%s.txt" % v).read()
    s["decode_tps"] = float(re.search(r"decode mean ([\d.]+)", t).group(1))
    s["prefill"] = {k: float(x) for k, x in re.findall(r"(\d+)=([\d.]+)", t)}
    for suite, task, metric in [("gsm8k", "gsm8k", "exact_match,flexible-extract"), ("ifeval", "ifeval", "prompt_level_strict_acc,none"),
                                ("ifeval", "ifeval", "inst_level_loose_acc,none"), ("mmlu_pro", "mmlu_pro", "exact_match,custom-extract")]:
        f = newest("results/lm-eval/%s/%s/**/results_*.json" % (v, suite))
        if f:
            s["%s:%s" % (task, metric.split(",")[0])] = json.load(open(f))["results"][task][metric]
    # MGSM-ru: markdown-aware rescoring of the 2048-token run (the newest samples)
    f = newest("results/lm-eval/%s/mgsm_ru/**/samples_*.jsonl" % v)
    if f:
        NUM = re.compile(r"-?\d[\d\s,]*(?:\.\d+)?")
        norm = lambda x: re.sub(r"[\s,]", "", x).rstrip(".").removesuffix(".0")
        def ans(t):
            t = t.replace("**", ""); i = t.rfind("Ответ"); n = NUM.findall(t[i:] if i >= 0 else t) or NUM.findall(t)
            return norm(n[0] if i >= 0 and n else (n[-1] if n else ""))
        rs = [json.loads(l) for l in open(f)]
        rs = [r for r in rs if r.get("filter") == "flexible-extract"] or rs
        s["mgsm_ru"] = sum(ans(r["resps"][0][0]) == norm(str(r["target"])) for r in rs) / len(rs)
    # RULER by length: mean over the 12 tasks; NIAH (7 retrieval tasks) and QA (2) separately
    f = newest("results/lm-eval/%s/ruler/**/results_*.json" % v)
    if f:
        R = json.load(open(f))["results"]
        for L in ("4096", "16384", "32768"):
            vals = {t: r.get("%s,none" % L) for t, r in R.items() if isinstance(r.get("%s,none" % L), (int, float))}
            if vals:
                s["ruler_%s_all" % L] = st.mean(vals.values())
                s["ruler_%s_qa" % L] = st.mean(x for t, x in vals.items() if "qa" in t)
                s["ruler_%s_niah" % L] = st.mean(x for t, x in vals.items() if t.startswith("niah"))
    f = newest("results/bfcl/%s/score/**/data_non_live.csv" % v)
    if f:
        row = list(csv.DictReader(open(f)))[0]
        s["bfcl_non_live"] = float(row["Non-Live Overall Acc"].rstrip("%")) / 100
        s["bfcl_irrelevance"] = float(row["Irrelevance Detection"].rstrip("%")) / 100
    # Open WebUI tasks
    rs = [json.loads(l) for l in open("private/owui-%s.jsonl" % v)]
    s["owui_schema_ok"] = sum(r["schema_ok"] for r in rs) / len(rs)
    for task in ("title", "tags", "queries", "follow_ups"):
        lat = sorted(r["latency_s"] for r in rs if r["task"] == task)
        s["owui_%s_lat_med" % task] = st.median(lat)
        s["owui_%s_lat_p90" % task] = lat[int(0.9 * len(lat))]
for r in map(json.loads, open("results/agreement/vs-bf16.jsonl")):   # token agreement against the BF16 reference
    if r["label"] in S:
        S[r["label"]].update({"top1_agreement": r["top1_agreement"], "kl_topk": r["kl_topk"]})
S["bf16"].update({"top1_agreement": 1.0, "kl_topk": 0.0})
J = [json.loads(l) for l in open("private/owui-judge.jsonl")]
for v in V:
    for task in ("title", "tags", "queries", "follow_ups", None):
        sc = [j["scores"][v] for j in J if j["scores"] and (task is None or j["task"] == task) and isinstance(j["scores"].get(v), (int, float))]
        S[v]["judge_%s" % (task or "all")] = st.mean(sc)
# pairwise: how often each variant scored below Q8 on the same item
for v in ("q8", "q4", "w4a16", "nvfp4"):
    pairs = [(j["scores"]["bf16"], j["scores"][v]) for j in J if j["scores"] and isinstance(j["scores"].get("bf16"), (int, float)) and isinstance(j["scores"].get(v), (int, float))]
    S[v]["judge_worse_than_bf16"] = sum(b < a for a, b in pairs) / len(pairs)
    S[v]["judge_better_than_bf16"] = sum(b > a for a, b in pairs) / len(pairs)
json.dump(S, open("results/summary.json", "w"), indent=1)
p = lambda x: "%.1f %%" % (100 * x) if isinstance(x, float) else "—"
rows = [("Скорость генерации, ток/с", lambda s: "%.1f" % s["decode_tps"]),
        ("Промпт 2K / 8K / 32K, ток/с", lambda s: " / ".join("%.0f" % s["prefill"].get(k, 0) for k in ("2048", "8192", "32768"))),
        ("Совпадение первого токена с BF16", lambda s: p(s["top1_agreement"])),
        ("KL-расхождение с BF16 (top-20)", lambda s: "%.3f" % s["kl_topk"]),
        ("GSM8K (1 319)", lambda s: p(s.get("gsm8k:exact_match"))),
        ("IFEval: запросы строго / инструкции", lambda s: p(s.get("ifeval:prompt_level_strict_acc")) + " / " + p(s.get("ifeval:inst_level_loose_acc"))),
        ("MGSM-ru (250)", lambda s: p(s.get("mgsm_ru"))),
        ("MMLU-Pro (1 400)", lambda s: p(s.get("mmlu_pro:exact_match"))),
        ("RULER 4K / 16K / 32K (среднее 12 задач)", lambda s: " / ".join(p(s.get("ruler_%s_all" % L)) for L in ("4096", "16384", "32768"))),
        ("RULER вопросы по тексту 4K / 16K / 32K", lambda s: " / ".join(p(s.get("ruler_%s_qa" % L)) for L in ("4096", "16384", "32768"))),
        ("BFCL non-live (вызов функций)", lambda s: p(s.get("bfcl_non_live"))),
        ("Open WebUI: валидный JSON", lambda s: p(s["owui_schema_ok"])),
        ("Open WebUI: оценка DeepSeek 1–5 (все задачи)", lambda s: "%.2f" % s["judge_all"]),
        ("Open WebUI: заголовок / теги / запросы / вопросы", lambda s: " / ".join("%.2f" % s["judge_%s" % t] for t in ("title", "tags", "queries", "follow_ups"))),
        ("Open WebUI: заголовок, медиана / p90, с", lambda s: "%.2f / %.2f" % (s["owui_title_lat_med"], s["owui_title_lat_p90"]))]
with open("results/summary.md", "w") as f:
    f.write("| | " + " | ".join(NAME[v] for v in V) + " |\n|---|" + "---|" * len(V) + "\n")
    for name, fn in rows:
        f.write("| %s | %s |\n" % (name, " | ".join(fn(S[v]) for v in V)))
    f.write("\n")
    for v in ("q8", "q4", "w4a16", "nvfp4"):
        f.write("Оценка DeepSeek, %s против BF16 на тех же чатах: хуже в %s, лучше в %s случаев.\n" % (
            NAME[v], p(S[v]["judge_worse_than_bf16"]), p(S[v]["judge_better_than_bf16"])))
print(open("results/summary.md").read())
