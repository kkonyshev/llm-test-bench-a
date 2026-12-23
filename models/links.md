# Ссылки на модели (Hugging Face)

[← все модели](README.md) · [главная](../README.md)

Все модели декабрьских тестов. Для каждого варианта — репозиторий, из которого скачаны веса; если несколько вариантов из
одного репозитория, ссылка повторяется. Строка **«оригинал»** — карточка исходной модели с описанием (веса оттуда в тестах
не использовались, кроме Inkling-2-Mini, которая выпущена сразу в NVFP4 + MXFP8). Источники сверены с именами скачанных
файлов; все ссылки проверены 13.12.2026 (новые — 15.12, Muse Glimmer — 23.12). Модели октябрьских тестов брались из библиотеки Ollama — см. [архив](../archive/2026-10-ollama/).

| Модель | Вариант | Карточка |
|---|---|---|
| [**Qwen3.8-Flash-Next**](qwen3.8-flash-next.md) | оригинал | [Qwen/Qwen3.8-Flash-Next](https://huggingface.co/Qwen/Qwen3.8-Flash-Next) |
| | NVFP4-GPTQ (Strata) | [Maximilian228/Qwen3.8-Flash-Next-NVFP4-GPTQ-Strata](https://huggingface.co/Maximilian228/Qwen3.8-Flash-Next-NVFP4-GPTQ-Strata) |
| | IQ3_S (GSQ-RCO) | [ISTA-DASLab/Qwen3.8-Flash-Next-GSQ-RCO-GGUF](https://huggingface.co/ISTA-DASLab/Qwen3.8-Flash-Next-GSQ-RCO-GGUF) |
| | NVFP4 от NVIDIA | [nvidia/Qwen3.8-Flash-Next-NVFP4](https://huggingface.co/nvidia/Qwen3.8-Flash-Next-NVFP4) |
| | NVFP4 от NVIDIA, сборка для Strata | [Maximilian228/Qwen3.8-Flash-Next-NVIDIA-NVFP4-Strata](https://huggingface.co/Maximilian228/Qwen3.8-Flash-Next-NVIDIA-NVFP4-Strata) |
| | UD-Q4_K_XL | [unsloth/Qwen3.8-Flash-Next-GGUF](https://huggingface.co/unsloth/Qwen3.8-Flash-Next-GGUF) |
| | Q8_0 | [unsloth/Qwen3.8-Flash-Next-GGUF](https://huggingface.co/unsloth/Qwen3.8-Flash-Next-GGUF) |
| [**DeepSeek V4.1 Flash**](deepseek-v4.1-flash.md) | оригинал | [deepseek-ai/DeepSeek-V4.1-Flash-1017](https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1017) |
| | IST-DAS 2.25 бит (GSQ-RCO IQ2_XS) | [ISTA-DASLab/DeepSeek-V4.1-Flash-1017-GSQ-RCO-GGUF](https://huggingface.co/ISTA-DASLab/DeepSeek-V4.1-Flash-1017-GSQ-RCO-GGUF) |
| [**Hy4-Flash**](hy4-flash.md) (Tencent) | оригинал | [tencent/Hy4-flash](https://huggingface.co/tencent/Hy4-flash) |
| | SQ-128 (Strata) | [strata-engine/Hy4-Flash-Strata](https://huggingface.co/strata-engine/Hy4-Flash-Strata) |
| [**Qwen3.6-35B-A3B**](qwen3.6-35b-a3b.md) | оригинал | [Qwen/Qwen3.6-35B-A3B](https://huggingface.co/Qwen/Qwen3.6-35B-A3B) |
| | Q8_0 (+ MTP) | [unsloth/Qwen3.6-35B-A3B-MTP-GGUF](https://huggingface.co/unsloth/Qwen3.6-35B-A3B-MTP-GGUF) |
| [**Qwen4-35B-A3B**](qwen4-35b-a3b.md) | оригинал | [Qwen/Qwen4-35B-A3B](https://huggingface.co/Qwen/Qwen4-35B-A3B) |
| | Q4_K_M (+ MTP) | [ggml-org/Qwen4-35B-A3B-GGUF](https://huggingface.co/ggml-org/Qwen4-35B-A3B-GGUF) |
| | Balanced (Strata) | [strata-engine/Qwen4-35B-A3B-Strata](https://huggingface.co/strata-engine/Qwen4-35B-A3B-Strata) |
| | Compact (Strata) | [strata-engine/Qwen4-35B-A3B-Strata](https://huggingface.co/strata-engine/Qwen4-35B-A3B-Strata) |
| | NVFP4 (basalt) | [jesdga/Qwen4-35B-A3B-Basalt](https://huggingface.co/jesdga/Qwen4-35B-A3B-Basalt) · движок [jesdga95/basalt](https://github.com/jesdga95/basalt) |
| [**Muse Glimmer 1.5 30B**](muse-glimmer-1.5.md) | оригинал | [meta-models/Muse-Glimmer-1.5-30B](https://huggingface.co/meta-models/Muse-Glimmer-1.5-30B) |
| | NVFP4 (basalt) | [jesdga/Muse-Glimmer-1.5-Basalt](https://huggingface.co/jesdga/Muse-Glimmer-1.5-Basalt) · движок [jesdga95/basalt](https://github.com/jesdga95/basalt) |
| [**Inkling-2-Mini**](inkling-2-mini.md) | оригинал (NVFP4 + MXFP8) — тестировался | [thinkingmachines/Inkling-2-Mini](https://huggingface.co/thinkingmachines/Inkling-2-Mini) |
| | NVFP4 GGUF | [WhiskyAKM/Inkling-2-Mini-NVFP4-GGUF](https://huggingface.co/WhiskyAKM/Inkling-2-Mini-NVFP4-GGUF) |
| | SQ-15 (Strata) | [strata-engine/Inkling-2-Mini-Strata](https://huggingface.co/strata-engine/Inkling-2-Mini-Strata) |
| | SQ-10 (Strata) | [strata-engine/Inkling-2-Mini-Strata](https://huggingface.co/strata-engine/Inkling-2-Mini-Strata) |
| | UD-Q4_K_XL | [unsloth/Inkling-2-Mini-GGUF](https://huggingface.co/unsloth/Inkling-2-Mini-GGUF) |
| [**BerryLM-OS**](berrylm-os.md) | оригинал | [rwb-ai/BerryLM-OS](https://huggingface.co/rwb-ai/BerryLM-OS) |
| | Q6_K | [rwb-ai/BerryLM-OS-GGUF](https://huggingface.co/rwb-ai/BerryLM-OS-GGUF) |
| | Q4_K_M | [rwb-ai/BerryLM-OS-GGUF](https://huggingface.co/rwb-ai/BerryLM-OS-GGUF) |
| [**Qwen3.5-9B**](qwen3.5-9b.md) | оригинал | [Qwen/Qwen3.5-9B](https://huggingface.co/Qwen/Qwen3.5-9B) |
| | BF16 | [unsloth/Qwen3.5-9B-GGUF](https://huggingface.co/unsloth/Qwen3.5-9B-GGUF) |
| | Q8_0 | [unsloth/Qwen3.5-9B-GGUF](https://huggingface.co/unsloth/Qwen3.5-9B-GGUF) |
| | Q4_K_M | [unsloth/Qwen3.5-9B-GGUF](https://huggingface.co/unsloth/Qwen3.5-9B-GGUF) |
| | NVFP4 W4A4 | [AxionML/Qwen3.5-9B-NVFP4](https://huggingface.co/AxionML/Qwen3.5-9B-NVFP4) |
| | NVFP4 W4A16 (та же сборка, FP4 только в весах) | [AxionML/Qwen3.5-9B-NVFP4](https://huggingface.co/AxionML/Qwen3.5-9B-NVFP4) |
| [**GigaChat4-37B-A4B**](gigachat4.md) | оригинал | [ai-sage/GigaChat4-37B-A4B](https://huggingface.co/ai-sage/GigaChat4-37B-A4B) |
| | Q4_K_M | [ai-sage/GigaChat4-37B-A4B-GGUF](https://huggingface.co/ai-sage/GigaChat4-37B-A4B-GGUF) |
| [**Ornith-1.5-9B**](ornith-1.5-9b.md) | оригинал | [ornith-ai/Ornith-1.5-9B](https://huggingface.co/ornith-ai/Ornith-1.5-9B) |
| | Q8_0 | [ornith-ai/Ornith-1.5-9B-GGUF](https://huggingface.co/ornith-ai/Ornith-1.5-9B-GGUF) |
| | Q4_K_M | [ornith-ai/Ornith-1.5-9B-GGUF](https://huggingface.co/ornith-ai/Ornith-1.5-9B-GGUF) |
| | NVFP4 | [ornith-ai/Ornith-1.5-9B-NVFP4](https://huggingface.co/ornith-ai/Ornith-1.5-9B-NVFP4) |
| [**Nemotron-Nano-9B-v2**](nemotron-nano-9b-v2.md) | оригинал | [nvidia/NVIDIA-Nemotron-Nano-9B-v2](https://huggingface.co/nvidia/NVIDIA-Nemotron-Nano-9B-v2) |
| | Q8_0 | [bartowski/nvidia_NVIDIA-Nemotron-Nano-9B-v2-GGUF](https://huggingface.co/bartowski/nvidia_NVIDIA-Nemotron-Nano-9B-v2-GGUF) |
| | Q4_K_M | [bartowski/nvidia_NVIDIA-Nemotron-Nano-9B-v2-GGUF](https://huggingface.co/bartowski/nvidia_NVIDIA-Nemotron-Nano-9B-v2-GGUF) |
| [**Qwen3.8-27B**](qwen3.8-27b.md) | оригинал | [Qwen/Qwen3.8-27B](https://huggingface.co/Qwen/Qwen3.8-27B) |
| | UD-IQ4_XS | [unsloth/Qwen3.8-27B-GGUF](https://huggingface.co/unsloth/Qwen3.8-27B-GGUF) |
| | NVFP4 (не тестировалась: 22 ГБ) | [nvidia/Qwen3.8-27B-NVFP4](https://huggingface.co/nvidia/Qwen3.8-27B-NVFP4) |
| [**Gemma-4-12B**](gemma-4-12b.md) | оригинал | [google/gemma-4-12B-it](https://huggingface.co/google/gemma-4-12B-it) |
| | QAT Q4_0 (Google) | [google/gemma-4-12B-it-qat-q4_0-gguf](https://huggingface.co/google/gemma-4-12B-it-qat-q4_0-gguf) |
| [**gpt-oss-20b**](gpt-oss-20b.md) (OpenAI) | оригинал (MXFP4) | [openai/gpt-oss-20b](https://huggingface.co/openai/gpt-oss-20b) |
| | MXFP4 GGUF | [ggml-org/gpt-oss-20b-GGUF](https://huggingface.co/ggml-org/gpt-oss-20b-GGUF) |
| [**Gemma-4-E4B**](gemma-4-e4b.md) | оригинал | [google/gemma-4-E4B-it](https://huggingface.co/google/gemma-4-E4B-it) |
| | Q8_0 | [unsloth/gemma-4-E4B-it-GGUF](https://huggingface.co/unsloth/gemma-4-E4B-it-GGUF) |
| | Q4_K_M | [unsloth/gemma-4-E4B-it-GGUF](https://huggingface.co/unsloth/gemma-4-E4B-it-GGUF) |
| | QAT Q4_0 (Google) | [google/gemma-4-E4B-it-qat-q4_0-gguf](https://huggingface.co/google/gemma-4-E4B-it-qat-q4_0-gguf) |
