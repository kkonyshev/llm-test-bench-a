> **Архив (октябрь 2026, Ollama).** Актуальные тесты — на [главной странице](../../README.md). Тесты отсюда пока не гоняются.

# Local LLM Bench

A small, self-contained harness for comparing local (Ollama-served) LLMs on
two axes: **coding ability** (build a small REST API to spec, graded by a
fixed pytest suite) and **general reasoning** (12 self-authored logic/math
puzzles, graded by exact-answer matching). Built to let you compare the
*same* models under the *same* tests across different hardware.

## What's in here

```
local-llm-bench/
├── README.md               (this file)
├── HARDWARE.md             (spec of the machine the baseline was measured on)
├── MODELS.md               (exact HF repo/file/size for every model tested)
├── RESULTS.md              (full results, per-model bugs found, methodology notes)
├── setup.sh                (one-time: installs deps, creates shared venv)
├── pull_and_build.sh       (download a GGUF from HF + register it in Ollama)
├── run_detached.sh         (run a benchmark, resilient to session kills)
├── coding-benchmark/
│   ├── spec.md             (the exact task given to the model)
│   ├── test_tasks.py       (23 pytest cases graded against the model's output)
│   └── run_bench.sh        (calls Ollama, extracts code, runs pytest)
└── reasoning-benchmark/
    ├── puzzles.md          (12 puzzles given to the model, answer format spec)
    ├── grade.py            (extracts + grades each puzzle answer)
    └── run_bench.sh        (calls Ollama, runs the grader)
```

## Beyond the two benchmarks

- [`prism-runner/`](prism-runner/): a long **agentic** task. Ten local models each get one prompt
  in Open WebUI with a terminal attached and must build, save and verify a single-file Three.js
  game. Recorded: wall time, tokens, resources, tool behaviour, and whether the game actually runs.
- [`engine-bench-maya/`](../../studies/engine-bench-maya/): Project Maya's built-in benchmark for
  DeepSeek-V4.1-Flash and GLM-5.3-Flash on one or two GPUs, at several context sizes and RAM
  speeds, plus the PCIe finding.
- [`engine-bench-strata-nov2026/`](../../studies/engine-bench-strata-nov2026/): the same speed and reasoning test on
  Strata and Maya for DeepSeek-V4.1-Flash (5090, 5070 Ti, both), and Qwen3.8-Flash-Next quants in Strata
  (NVFP4 GPTQ, NVFP4-NVIDIA, IQ3_S), with Strata's standard benchmark reports.
- [`engine-bench-strata-pcie-nov2026/`](../../studies/engine-bench-strata-pcie-nov2026/): the same Strata engines on the
  Lenovo P620 (RTX 5090, PCIe 4.0 x16, 8-channel DDR4) and on Fedora's RTX 5070 Ti at Gen5 x8 vs Gen5 x16:
  Qwen3.8-Flash-Next (NVFP4 GPTQ, IQ3_S), Qwen3.6-35B-A3B, Inkling-2-Mini, Hy4-Flash and DeepSeek-V4.1-Flash,
  with CPU/GPU temperatures, power, RAM and disk read speed (Russian).
- [`quant-eval-pro2000-dec2026/`](../../studies/quant-eval-pro2000-dec2026/): Qwen3.5-9B as BF16, Q8_0, Q4_K_M (llama.cpp), NVFP4 W4A16 and W4A4
  (vLLM) on an RTX PRO 2000 16 GB: token agreement with BF16, GSM8K, IFEval, MGSM-ru, MMLU-Pro,
  RULER 4K-32K, BFCL and Open WebUI background tasks judged by DeepSeek, plus speed (Russian); plus Inkling-2-Mini (original NVFP4/MXFP8, Strata SQ-15, NVFP4 GGUF) and BerryLM-OS (Q4_K_M, Q6_K) with PRO 2000 speed in fit and 48K configs.
- `HARDWARE.md` also has estimates for the planned Lenovo P620 (Threadripper PRO 3995WX,
  8-channel DDR4).

## Quick start (reproducing on new hardware)

```bash
cd local-llm-bench
./setup.sh                                     # installs hf CLI + python venv

# Pull + register a model in Ollama (repeat per model — see MODELS.md)
./pull_and_build.sh unsloth/Qwen3-Coder-30B-A3B-Instruct-GGUF \
    Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf qwen3-coder-30b-a3b

# Run both benchmarks against it
./run_detached.sh coding-benchmark qwen3-coder-30b-a3b
./run_detached.sh reasoning-benchmark qwen3-coder-30b-a3b
```

Each run prints a live token count, then a final summary (timing + pass
count) to the terminal, and writes everything to
`<benchmark-dir>/runs/<model-tag>/`:

| File | Contents |
|---|---|
| `response.md` | The model's raw output |
| `main.py` (coding only) | The extracted code that was actually tested |
| `timing.json` | Load/prompt/eval duration, tokens generated, tokens/sec |
| `pytest_result.txt` (coding) / `grade_result.txt` (reasoning) | Full test/grading output |
| `wall_clock.txt` | Total wall-clock time for the run |
| `ollama_ps_before.txt` / `ollama_ps_after.txt` | Memory footprint while loaded (`ollama ps`) |

## Checking results

```bash
# Coding: pass/fail count is at the bottom of pytest_result.txt
tail -5 coding-benchmark/runs/<model-tag>/pytest_result.txt

# Reasoning: per-question PASS/FAIL + total is in grade_result.txt
cat reasoning-benchmark/runs/<model-tag>/grade_result.txt

# Speed/timing for either
cat coding-benchmark/runs/<model-tag>/timing.json
```

To compare against the baseline, fill in the same tables from `RESULTS.md`
with your new hardware's numbers — the model list and grading are fixed,
so scores and tok/s are directly comparable (see `HARDWARE.md` for what to
expect to differ vs. not).

## Adding a new model to the comparison

1. Find a GGUF quant on Hugging Face sized to your available memory (see
   the sizing snippet in `MODELS.md`).
2. `./pull_and_build.sh <repo> <file> <tag>`
3. `./run_detached.sh coding-benchmark <tag>`
4. `./run_detached.sh reasoning-benchmark <tag>`
5. Add a row to your results table.

## Before you trust a "kill" or timeout

If a run dies unexpectedly, check `ollama ps` — if the model is still
listed as loaded/generating, the underlying inference didn't fail, only the
watching process did. `run_detached.sh` already runs the actual benchmark
fully detached from the calling shell for this reason; if it still dies,
check the model's own log/response first before assuming it's a model
problem (see the methodology notes at the bottom of `RESULTS.md` for the
specific issues hit while building this).
