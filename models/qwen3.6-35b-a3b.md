# Qwen3.6-35B-A3B

[← все модели](README.md) · [главная](../README.md) · [ссылки на Hugging Face](links.md)

## Что это

- Qwen, MoE 35B / 3B активных (256 экспертов, 8 на токен), «младший брат» Qwen3.8-Flash-Next с тем же токенизатором.
- Тестировали **Q8_0** ([`unsloth/Qwen3.6-35B-A3B-MTP-GGUF`](https://huggingface.co/unsloth/Qwen3.6-35B-A3B-MTP-GGUF), ~38 ГБ):
  Aider — в Strata (`strata-q36`), остальные тесты — в llama.cpp b12986.

## Качество

| Тест | Q8_0 |
|---|---|
| [Aider-90](../methods/aider.md): 2-я / 1-я попытка (t 1.0, top_p 0.95, top_k 20, presence 1.5) | **70,0 %** / 33,3 % |
| Aider: медиана времени на задачу (5070 Ti) | 5,5 мин |
| Стандартные проверки Strata | 11/12 (в задаче на извлечение ответ не был строгим JSON) |
| [GSM8K](../methods/lm-eval.md#gsm8k) | 87,8 % |
| [IFEval](../methods/lm-eval.md#ifeval): запросы строго / инструкции | 83,4 / 91,7 % |
| [MGSM-ru](../methods/lm-eval.md#mgsm-ru) | **86,4 %** |
| [MMLU-Pro](../methods/lm-eval.md#mmlu-pro) | **77,4 %** |
| [RULER](../methods/lm-eval.md#ruler) поиск 4K / 16K | 100 / 100 % |
| RULER вопросы по тексту 4K / 16K | 75 / 75 % |
| RULER variable tracking / common words 16K | 100 / 80 % |
| [Open WebUI](../methods/openwebui-tasks.md): валидный JSON | **100 %** |

lm-eval и Open WebUI — без размышлений, жадная генерация, 4 запроса × 48K, llama.cpp b12986 на RTX 5090 (10 слоёв экспертов
на процессоре: Q8 в 32 ГБ не помещается); MGSM-ru — с нашим пересчётом ответов.

## Скорость

| Карта | Движок | Генерация · промпт 2K / 8K / 32K / 124K |
|---|---|---|
| RTX 5090 (P620), целиком | Strata | **202,3** · 1 271 / 1 505 / 1 542 / 1 339 |
| RTX 5090 (Fedora, 18 ноября), целиком, 32K | Strata | 134,3 · 4 819 / 5 708 / 5 354 / — |
| RTX 5070 Ti, Gen 5 x16, с подкачкой | Strata | 53,6 · 3 044 / 3 064 / 2 909 / 1 287 |
| RTX 5070 Ti, под нагрузкой Aider | Strata | 48,7 |
| RTX PRO 2000, 28 слоёв экспертов на CPU, 48K | llama.cpp b12986 | 47,0 (45,5 / 44,5 после ~6K / ~23K) · 371 / 388 / 381 / — |

## Выводы

1. **Лучшая по знаниям из протестированных** (MMLU-Pro 77 %, наравне с Qwen4) и сильная во всём остальном: инструкции 92 %,
   русская математика 86 %, длинный контекст без провалов, JSON 100 %. Хороший универсальный чат-ассистент.
2. **Заметно слабее Qwen3.8-Flash-Next в коде** (70 % против 88–93 %) и вдвое медленнее на 5070 Ti: Q8 не помещается
   в 16 ГБ, часть экспертов на CPU, 5 тепловых пауз за прогон.
3. Без кэша разговоров (движок `strata-q36`); одна задача Aider не влезла в контекст 128K.
4. На 5090 целиком — очень быстрая (~200 ток/с).
5. **На RTX PRO 2000** с выгрузкой экспертов генерация держится ~45 ток/с даже на длинном контексте, но промпт читается
   медленно (~380 ток/с): 28 слоёв на процессоре, а веса для чтения промпта идут по шине x8.

## Данные

- Aider: [`studies/subagent-eval-dec2026/results/`](../studies/subagent-eval-dec2026/results/); скорость Strata — [`studies/engine-bench-strata-pcie-nov2026/`](../studies/engine-bench-strata-pcie-nov2026/)
- lm-eval: `studies/quant-eval-pro2000-dec2026/results/lm-eval/qwen36/`; скорость PRO 2000 — [`speed-pro2000.txt`](../studies/quant-eval-pro2000-dec2026/results/speed-pro2000.txt); скрипты — [`eval_gaps.sh`](../studies/quant-eval-pro2000-dec2026/scripts/eval_gaps.sh), [`speed_pro2000_moe.sh`](../studies/quant-eval-pro2000-dec2026/scripts/speed_pro2000_moe.sh)
