#!/usr/bin/env python3
"""Task-by-model matrix for the Aider Polyglot-90 runs: which model solved which task, on which try, and how long it took.
Usage: compare_tasks.py RAW_DIR [OUT_PREFIX]
RAW_DIR holds the runs' result folders (<date>--polyglot-90-<run>/ with <lang>/exercises/practice/<task>/.aider.results.json);
the newest folder of each run name is used. Writes OUT_PREFIX.csv (one row per task) and OUT_PREFIX.md (summary + matrix).
Cell codes: 1 = solved on the 1st try, 2 = solved on the 2nd try (after seeing the failing tests), x = not solved, . = not run yet."""
import csv, glob, json, os, sys
from collections import OrderedDict

# model and quantization for each profile (the run name adds the sampling: t0 = Aider's temperature 0)
QUANT = {"qwen-gptq": "Qwen3.8-Flash-Next NVFP4-GPTQ", "qwen-iq3": "Qwen3.8-Flash-Next IQ3_S", "qwen36": "Qwen3.6-35B-A3B Q8_0",
         "inkling": "Inkling-2-Mini UD-Q4_K_XL", "gigachat": "GigaChat4-37B-A4B Q4_K_M",
         "deepseek": "DeepSeek-V4.1-Flash IST-DAS 2.25bpw", "hy4": "Hy4-Flash SQ-128 (Strata)",
         "qwen4": "Qwen4-35B-A3B .strata Balanced + PLE Q8 (Strata, RTX 5070 Ti)", "qwen4-llama": "Qwen4-35B-A3B Q4_K_M + MTP (llama.cpp)",
         "qwen4-strata": "Qwen4-35B-A3B .strata Balanced + PLE Q8 + MTP (Strata, RTX 5090)",
         "qwen4-compact": "Qwen4-35B-A3B .strata Compact + PLE Q8 + MTP (Strata, RTX PRO 2000), остановлен на 31/90"}


def label(run):
    prof = max((p for p in QUANT if run == p or run.startswith(p + "-")), key=len, default=None)
    if not prof:
        return run
    rest = run[len(prof) + 1:] or "t0"
    # "card" = Strata applied the model card's sampling (MODEL_CARD_SAMPLING in its server); write the actual values
    card = {"qwen-gptq": "t 1.0, top_p 0.95, top_k 20", "qwen-iq3": "t 1.0, top_p 0.95, top_k 20",
            "qwen36": "t 1.0, top_p 0.95, top_k 20, presence 1.5", "inkling": "t ≈ 1.0 (умолчание Strata)",
            "qwen4": "t 1.0, top_p 0.95, top_k 20 (карточка), effort high, остановлен на 10/90",
            "qwen4-llama": "t 1.0, top_p 0.95, top_k 20, min_p 0",
            "qwen4-strata": "t 1.0, top_p 0.95, top_k 20 (карточка), effort high",
            "qwen4-compact": "t 1.0, top_p 0.95, top_k 20 (карточка), effort high",
            "hy4": "t 0.9, top_p 1.0 (карточка)"}
    rest = rest.replace("card", card.get(prof, "card")).replace("t1.0-p0.95", "t 1.0, top_p 0.95")
    rest = rest.replace("-256k", ", лимит ответа 256K (только задачи, упёршиеся в 32K)")
    if rest == "t0":
        rest = "t 0"
    return "%s, %s" % (QUANT[prof], rest)


raw = sys.argv[1]
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(raw, "..", "tasks-matrix")
runs = OrderedDict()
for d in sorted(glob.glob(os.path.join(raw, "*--polyglot-90-*"))):
    runs[d.split("--polyglot-90-", 1)[1]] = d          # sorted by date: the newest folder of a run name wins
tasks, res = set(), {}
subset = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "aider", "SUBSET-polyglot-90.txt")
if os.path.exists(subset):
    tasks.update(l.strip() for l in open(subset) if l.strip() and not l.startswith("#"))
for run, d in runs.items():
    for f in glob.glob(os.path.join(d, "*", "exercises", "practice", "*", ".aider.results.json")):
        rel = os.path.relpath(f, d).split(os.sep)
        key = "%s/%s" % (rel[0], rel[3])
        tasks.add(key)
        r = json.load(open(f))
        t = r.get("tests_outcomes") or []
        code = "1" if t and t[0] else "2" if t and t[-1] else "x"
        res[(key, run)] = dict(code=code, s=round(r.get("duration", 0)), out=r.get("completion_tokens") or 0,
                               inp=r.get("prompt_tokens") or 0,
                               malformed=r.get("num_malformed_responses", 0), loops=r.get("num_exhausted_context_windows", 0))
tasks = sorted(tasks)
names = list(runs)
with open(out + ".csv", "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["language", "task"] + [h for n in names for h in (label(n) + " result", label(n) + " seconds",
                                                                  label(n) + " prompt tokens", label(n) + " output tokens")])
    for k in tasks:
        row = k.split("/", 1)
        for n in names:
            x = res.get((k, n))
            row += [x["code"], x["s"], x["inp"], x["out"]] if x else [".", "", "", ""]
        w.writerow(row)
lines = ["# Aider Polyglot-90: задача × модель", "",
         "Коды: **1** — решено с 1-й попытки, **2** — со 2-й (после вывода упавших тестов), **x** — не решено, **.** — ещё не прогонялось. "
         "В скобках — минуты на задачу и тысячи токенов прочитано / сгенерировано.", "", "## Итог", "",
         "Токены — на одну задачу (обе попытки): **прочитано** — промпты, которые модель прочитала (включая повторы и кэш), "
         "**сгенерировано** — её вывод вместе с размышлениями. «На решённую» — все токены прогона, делённые на число решённых задач.", "",
         "| Прогон | Прогнано | С 1-й | Со 2-й | Минут на задачу (медиана) | Прочитано на задачу (медиана) | Сгенерировано на задачу (медиана) | Прочитано / сгенерировано на решённую |",
         "|---|---|---|---|---|---|---|---|"]
for n in names:
    xs = [res[(k, n)] for k in tasks if (k, n) in res]
    if not xs:
        continue
    p1 = sum(1 for x in xs if x["code"] == "1"); p2 = sum(1 for x in xs if x["code"] in "12")
    mid = lambda k: sorted(x[k] for x in xs)[len(xs) // 2]
    med = mid("s") / 60.0
    per = lambda k: "%.0fK" % (sum(x[k] for x in xs) / max(p2, 1) / 1000.0)
    lines.append("| %s | %d | %d (%.0f %%) | %d (%.0f %%) | %.1f | %.1fK | %.1fK | %s / %s |" % (
        label(n), len(xs), p1, 100.0 * p1 / len(xs), p2, 100.0 * p2 / len(xs), med, mid("inp") / 1000.0, mid("out") / 1000.0,
        per("inp"), per("out")))
lines += ["", "## По задачам", "", "| Язык | Задача | " + " | ".join(label(n) for n in names) + " |", "|---|---|" + "---|" * len(names)]
for k in tasks:
    lang, task = k.split("/", 1)
    cells = []
    for n in names:
        x = res.get((k, n))
        cells.append("." if not x else "%s (%.0f мин, %.0fK/%.0fK)" % (x["code"], x["s"] / 60.0, x["inp"] / 1000.0, x["out"] / 1000.0))
    lines.append("| %s | %s | %s |" % (lang, task, " | ".join(cells)))
open(out + ".md", "w").write("\n".join(lines) + "\n")
# ---- per language: solved / run, minutes and tokens per task (and per solved task) ----
LANGS = sorted({k.split("/", 1)[0] for k in tasks})
LANG_NAMES = {"cpp": "C++", "go": "Go", "java": "Java", "javascript": "JavaScript", "python": "Python", "rust": "Rust"}
lang_lines = ["# Aider Polyglot-90: по языкам", "",
              "Для каждого прогона и языка: решено со 2-й (с 1-й) из прогнанных; медиана минут на задачу; "
              "медиана токенов на задачу (прочитано / сгенерировано); токены на одну решённую задачу (все токены языка / решённые).", ""]
lang_csv = [["run", "language", "run_tasks", "pass1", "pass2", "median_min", "median_read", "median_gen", "read_per_solved", "gen_per_solved"]]
order = sorted(names, key=lambda n: -sum(1 for k in tasks if (k, n) in res and res[(k, n)]["code"] in "12"))
for lang in LANGS:
    lang_lines += ["## " + LANG_NAMES.get(lang, lang), "",
                   "| Модель, квантование, генерация | Решено со 2-й (с 1-й) | Медиана, мин/задача | Токенов на задачу (медиана): прочитано / сгенерировано | На решённую: прочитано / сгенерировано |",
                   "|---|---|---|---|---|"]
    for n in order:
        xs = [res[(k, n)] for k in tasks if k.startswith(lang + "/") and (k, n) in res]
        if not xs:
            continue
        p1 = sum(1 for x in xs if x["code"] == "1"); p2 = sum(1 for x in xs if x["code"] in "12")
        md = lambda key: sorted(x[key] for x in xs)[len(xs) // 2]
        per = lambda key: (sum(x[key] for x in xs) / p2 / 1000.0) if p2 else None
        lang_lines.append("| %s | **%d / %d** (%d) | %.1f | %.1fK / %.1fK | %s |" % (
            label(n), p2, len(xs), p1, md("s") / 60.0, md("inp") / 1000.0, md("out") / 1000.0,
            "%.0fK / %.0fK" % (per("inp"), per("out")) if p2 else "— (не решено)"))
        lang_csv.append([label(n), lang, len(xs), p1, p2, round(md("s") / 60.0, 2), md("inp"), md("out"),
                         round(per("inp") * 1000) if p2 else "", round(per("out") * 1000) if p2 else ""])
    lang_lines.append("")
# overview: solved per language, one row per run
full = [n for n in order if sum(1 for k in tasks if (k, n) in res) == len(tasks)]
part = [n for n in order if n not in full]
solved = lambda n, l: sum(1 for k in tasks if k.startswith(l + "/") and (k, n) in res and res[(k, n)]["code"] in "12")
ran = lambda n, l: sum(1 for k in tasks if k.startswith(l + "/") and (k, n) in res)
best = {l: max([solved(n, l) for n in full] or [0]) for l in LANGS}
def cell(n, l):
    if not ran(n, l):
        return "—"
    c = "%d/%d" % (solved(n, l), ran(n, l))
    return "**%s**" % c if n in full and solved(n, l) == best[l] else c
overview = ["## Сводка: решено со 2-й попытки по языкам", "",
            "Полные прогоны (90 задач, по 15 на язык); жирным — лучший результат по языку. Ниже — частичные прогоны.", "",
            "| Модель, квантование, генерация | " + " | ".join(LANG_NAMES.get(l, l) for l in LANGS) + " | Всего |", "|---|" + "---|" * (len(LANGS) + 1)]
overview += ["| %s | %s | **%d** |" % (label(n), " | ".join(cell(n, l) for l in LANGS),
                                      sum(solved(n, l) for l in LANGS)) for n in full]
if part:
    overview += ["", "Частичные прогоны:", "", "| Модель, квантование, генерация | " + " | ".join(LANG_NAMES.get(l, l) for l in LANGS) + " | Всего |",
                 "|---|" + "---|" * (len(LANGS) + 1)]
    overview += ["| %s | %s | %d из %d |" % (label(n), " | ".join(cell(n, l) for l in LANGS),
                                           sum(solved(n, l) for l in LANGS), sum(ran(n, l) for l in LANGS)) for n in part]
lang_lines[4:4] = overview + [""]
lang_out = os.path.join(os.path.dirname(out), "by-language")
open(lang_out + ".md", "w").write("\n".join(lang_lines) + "\n")
with open(lang_out + ".csv", "w", newline="") as f:
    csv.writer(f).writerows(lang_csv)

print("%d tasks x %d runs -> %s.csv, %s.md" % (len(tasks), len(names), out, out))
