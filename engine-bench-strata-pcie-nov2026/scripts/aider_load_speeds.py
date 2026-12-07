#!/usr/bin/env python3
"""Speeds under real load: per-request server timings logged by the proxy during the Aider Polyglot-90 runs
(../subagent-eval-dec2026/logs/requests*.jsonl). Generation = median of decode_tps over replies of >= 256 tokens;
prompt = median of prefill_tps (server prompt_ms), bucketed by the tokens actually read (prompt minus cache hits).
Writes data/aider-load/speeds.csv and prints a Markdown table."""
import csv, json, os, statistics as st, sys

HERE = os.path.dirname(os.path.abspath(__file__))
LOGS = os.path.join(HERE, "..", "..", "subagent-eval-dec2026", "logs")
OUT = os.path.join(HERE, "..", "data", "aider-load", "speeds.csv")
RUNS = [  # tag, log, model, engine, machine, sampling
    ("qwen-gptq", "requests.jsonl", "Qwen3.8-Flash-Next NVFP4-GPTQ", "Strata 0.1.66-0.1.69", "Fedora 5070 Ti Gen5 x16", "t 0"),
    ("qwen-gptq-card", "requests.jsonl", "Qwen3.8-Flash-Next NVFP4-GPTQ", "Strata 0.1.66-0.1.69", "Fedora 5070 Ti Gen5 x16", "t 1.0 top_p 0.95 top_k 20"),
    ("qwen-iq3-card", "requests.jsonl", "Qwen3.8-Flash-Next IQ3_S", "Strata 0.1.66-0.1.69", "Fedora 5070 Ti Gen5 x16", "t 1.0 top_p 0.95 top_k 20"),
    ("qwen36-card", "requests.jsonl", "Qwen3.6-35B-A3B Q8_0", "Strata strata-q36", "Fedora 5070 Ti Gen5 x16", "card + presence 1.5"),
    ("inkling-card", "requests.jsonl", "Inkling-2-Mini UD-Q4_K_XL", "Strata shapes", "Fedora 5070 Ti Gen5 x16", "t ~1.0"),
    ("hy4-card", "requests.jsonl", "Hy4-Flash SQ-128", "Strata shapes", "Fedora 5070 Ti Gen5 x16", "t 0.9 top_p 1.0"),
    ("qwen4-card", "requests.jsonl", "Qwen4-35B-A3B .strata Balanced + PLE Q8", "Strata 0.2.26 (q4-lite 0.1.74)", "Fedora 5070 Ti Gen5 x16", "t 1.0 top_p 0.95 top_k 20, effort high"),
    ("deepseek-t1.0-p0.95", "requests-p620.jsonl", "DeepSeek V4.1 Flash IST-DAS-2.25bpw", "Strata 0.2.8 + dsv41 0.1.56", "P620 5090 Gen4 x16", "t 1.0 top_p 0.95"),
    ("qwen4-strata-card", "requests-p620.jsonl", "Qwen4-35B-A3B .strata Balanced + PLE Q8 + MTP", "Strata 0.2.26 (q4-lite 0.1.74)", "P620 5090 Gen4 x16", "t 1.0 top_p 0.95 top_k 20, effort high"),
    ("qwen4-compact-card", "requests-p620.jsonl", "Qwen4-35B-A3B .strata Compact + PLE Q8 + MTP", "Strata 0.2.26 (q4-lite 0.1.75)", "P620 RTX PRO 2000 Gen4 x8", "t 1.0 top_p 0.95 top_k 20, effort high"),
    ("qwen4-llama-card", "requests-p620.jsonl", "Qwen4-35B-A3B Q4_K_M + MTP", "llama.cpp b12986", "P620 5090 Gen4 x16", "t 1.0 top_p 0.95 top_k 20"),
    ("gigachat-t1.0-p0.95", "requests-p620.jsonl", "GigaChat4-37B-A4B Q4_K_M", "llama.cpp (Docker)", "P620 5090 Gen4 x16", "t 1.0 top_p 0.95"),
    ("gigachat", "requests-p620.jsonl", "GigaChat4-37B-A4B Q4_K_M", "llama.cpp (Docker)", "P620 5090 Gen4 x16", "t 0"),
]
BUCKETS = [("2K", 1000, 4000), ("8K", 4000, 16000), ("32K", 16000, 64000), ("64K+", 64000, 10 ** 9)]
med = lambda v: round(st.median(v)) if len(v) >= 3 else None


def main():
    rows = []
    for tag, log, model, engine, machine, sampling in RUNS:
        rs = []
        for line in open(os.path.join(LOGS, log)):
            r = json.loads(line)
            if r.get("tag") == "aider-polyglot-" + tag and r.get("status") == 200:
                rs.append(r)
        dec = sorted(r["decode_tps"] for r in rs if r.get("decode_tps") and (r.get("completion") or 0) >= 256)
        dn, dok = sum(r.get("draft_n") or 0 for r in rs), sum(r.get("draft_ok") or 0 for r in rs)
        row = {"run": tag, "model": model, "engine": engine, "machine": machine, "sampling": sampling,
               "requests": len(rs), "decode_median": round(st.median(dec), 1),
               "decode_p25": round(dec[len(dec) // 4], 1), "decode_p75": round(dec[3 * len(dec) // 4], 1),
               "draft_accept_pct": round(100.0 * dok / dn) if dn else ""}
        for name, lo, hi in BUCKETS:
            v = [r["prefill_tps"] for r in rs if r.get("prefill_tps") and r.get("prompt_ms") is not None
                 and lo <= r.get("prompt", 0) - (r.get("cached") or 0) < hi]
            row["prefill_" + name] = med(v) if med(v) is not None else ""
            row["n_" + name] = len(v)
        rows.append(row)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)
    fmt = lambda x: "{:,}".format(x).replace(",", " ") if x != "" else "—"
    for r in rows:
        print("| %s | %s | %s | %s | %d | **%s** (%s–%s) | %s | %s |" % (
            r["model"], r["engine"], r["machine"], r["sampling"], r["requests"], r["decode_median"], r["decode_p25"],
            r["decode_p75"], (str(r["draft_accept_pct"]) + " %") if r["draft_accept_pct"] != "" else "—",
            " / ".join(fmt(r["prefill_" + b[0]]) for b in BUCKETS)))


if __name__ == "__main__":
    sys.exit(main())
