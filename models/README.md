# Модели

[← главная](../README.md) · [ссылки на все модели и варианты (Hugging Face)](links.md)

| Модель | Тип | Варианты | Главное |
|---|---|---|---|
| [Qwen3.8-Flash-Next](qwen3.8-flash-next.md) | MoE ~125B, с подкачкой | NVFP4-GPTQ, IQ3_S (+ скорость NVFP4-NVIDIA, UD-Q4, Q8) | лучший суб-агент для кода: 92–93 % в Aider |
| [DeepSeek V4.1 Flash](deepseek-v4.1-flash.md) | MoE, эксперты в RAM | IST-DAS 2.25 бит | главный агент: 90 %, только на P620 |
| [Hy4-Flash](hy4-flash.md) | MoE 220B, эксперты на CPU | SQ-128 | 74 %, ~10 ток/с — не замена DeepSeek |
| [Qwen3.6-35B-A3B](qwen3.6-35b-a3b.md) | MoE 35B/3B | Q8_0 | лучшая по знаниям (MMLU-Pro 77 %) вместе с Qwen4; 70 % в Aider |
| [Qwen4-35B-A3B](qwen4-35b-a3b.md) | MoE 35B/3B | Q4_K_M, Balanced, Compact | MMLU-Pro 78 %, GSM8K 90 %; в коде 63–67 %; Compact сильно хуже |
| [Muse Glimmer 1.5](muse-glimmer-1.5.md) | плотная 30B | NVFP4 (basalt) | Aider 78 %, GSM8K 97 %, MMLU-Pro 80 %; на двух PRO 2000 около 26 ток/с; размышления не выключаются |
| [Inkling-2-Mini](inkling-2-mini.md) | MoE, выпущена в NVFP4 | оригинал, NVFP4 GGUF, SQ-15, SQ-10, UD-Q4_K_XL | 62–64 % в Aider; SQ-15 теряет в коде, SQ-10 — везде |
| [BerryLM-OS](berrylm-os.md) | MoE 18,3B/3,2B, русский | Q6_K, Q4_K_M | лучшая по знаниям и математике, самая быстрая на PRO 2000, слаба в коде |
| [Qwen3.5-9B](qwen3.5-9b.md) | плотная 9B | BF16, Q8_0, Q4_K_M, NVFP4 W4A16 / W4A4 | исследование форматов: Q4 = BF16, NVFP4 −1…4 п.п. |
| [GigaChat4-37B-A4B](gigachat4.md) | MoE 37B/4B | Q4_K_M | лучшая в инструкциях (IFEval 87/93 %), самая быстрая генерация; в коде 23–29 % |
| [Ornith-1.5-9B](ornith-1.5-9b.md) | плотная 9B (архитектура Qwen3.5) | Q8_0, Q4_K_M, NVFP4 | слабее Qwen3.5-9B (MMLU-Pro 64 %, Aider 27–34 %); Q4 = Q8; NVFP4 портит длинный код |
| [Nemotron-Nano-9B-v2](nemotron-nano-9b-v2.md) | гибрид Mamba-2, 9B | Q8_0, Q4_K_M | инструкции и русская математика на уровне лучших; знания 52 %, код 3–4 % |
| [Qwen3.8-27B](qwen3.8-27b.md) | плотная 27B | UD-IQ4_XS | лучший плотный агент: 72 % в Aider, BFCL 87,5 %; на 16 ГБ впритык, 18 ток/с |
| [Gemma-4-12B](gemma-4-12b.md) | плотная 12B | QAT Q4_0 | лучшая в инструкциях (IFEval 89 / 94 %), MMLU-Pro 75 %; код 43 % |
| [gpt-oss-20b](gpt-oss-20b.md) | MoE 21B/3,6B, MXFP4 | MXFP4 (low / high) | самая быстрая на PRO 2000 (91 ток/с); знания 47–51 %, код 40 %; high в llama.cpp ненадёжен |
| [Gemma-4-E4B](gemma-4-e4b.md) | ~4B (E4B, PLE) | Q8_0, Q4_K_M, QAT Q4_0 | самая быстрая на PRO 2000 (промпт ~6 000 ток/с), JSON 100 % — служебная модель; код 11–18 % |

