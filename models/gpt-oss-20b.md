# gpt-oss-20b

[← все модели](README.md) · [главная](../README.md) · [ссылки на Hugging Face](links.md)

## Что это

- OpenAI, MoE 21B (3,6B активных), веса экспертов в MXFP4, уровни рассуждений low / medium / high — выключить нельзя
  ([`openai/gpt-oss-20b`](https://huggingface.co/openai/gpt-oss-20b)).
- GGUF: [`ggml-org/gpt-oss-20b-GGUF`](https://huggingface.co/ggml-org/gpt-oss-20b-GGUF) — MXFP4 (12,1 ГБ), llama.cpp b12986.

## Качество

lm-eval и Open WebUI — на RTX PRO 2000 (4 × 32K), **reasoning low**, жадная генерация; MGSM-ru — с нашим пересчётом.
Повтор на **reasoning high** — на RTX 5070 Ti (4 × 32K), t 1.0, top_p 1.0 (рекомендация OpenAI).
Aider — на RTX 5090, reasoning high, t 1.0, top_p 1.0. BFCL — reasoning low, на PRO 2000.

| Тест | low | high ¹ |
|---|---|---|
| [Aider-90](../methods/aider.md): 2-я / 1-я попытка | — | **40,0 %** / 11,1 % |
| Aider: правки без ошибок формата | — | 81 % |
| [BFCL](../methods/lm-eval.md#bfcl) non-live | 41,2 % ² | — |
| [GSM8K](../methods/lm-eval.md#gsm8k) | **86,1 %** | 72,7 % ¹ |
| [IFEval](../methods/lm-eval.md#ifeval): запросы строго / инструкции | 72,3 / 82,9 % | **87,1 / 90,2 %** |
| [MGSM-ru](../methods/lm-eval.md#mgsm-ru) | **81,6 %** | 26,0 % ¹ |
| [MMLU-Pro](../methods/lm-eval.md#mmlu-pro) | 47,2 % | 51,4 % ¹ |
| [RULER](../methods/lm-eval.md#ruler) поиск / вопросы 16K | 88 / 62 % | — |
| [Open WebUI](../methods/openwebui-tasks.md): валидный JSON | 99,4 % | — |
| Open WebUI: оценка судьи (1–5) | 3,36 | — |

¹ **ненадёжно:** в режиме high модель часто возвращает пустой ответ — GSM8K 21,5 %, MGSM-ru 71 %, MMLU-Pro 11 %,
IFEval 5 % пустых (в лимит 16K упёрлись лишь 34 запроса GSM8K). Среди непустых ответов high сильнее low
(GSM8K ~93 %, MMLU-Pro ~58 %). Вероятно, финальный ответ не выделяется из формата gpt-oss (harmony) в llama.cpp — для
проверки нужен vLLM. Первый прогон high с жадной генерацией зацикливался в рассуждениях (80 % пустых) и отброшен.

² **0 % в категориях parallel и parallel multiple** (несколько вызовов за ход) — модель через llama.cpp выдаёт один вызов.
Одиночные вызовы — нормально: simple Python 92,3, multiple 89,5, irrelevance 70,8.

## Скорость (RTX PRO 2000, целиком, 48K, 1 запрос)

| Вариант | VRAM | Генерация: короткий · после ~6K · после ~23K | Промпт 2K / 8K / 32K |
|---|---|---|---|
| MXFP4 | 12,5 ГБ | **91,3** · 81,0 · 75,2 | 3 621 / 3 992 / 3 178 |

Самая быстрая модель на PRO 2000: 3,6B активных + MXFP4; промпт ~4 000 ток/с (у GGUF-моделей 9B — 1 700–2 500).
Ускорение от FP4-ядер Blackwell здесь отдельно не проверялось.

## Выводы

1. **Очень быстрая, но слабая в знаниях** (MMLU-Pro 47–51 %) и в вызове нескольких функций за ход.
2. В коде (Aider 40 %, high) — на уровне Gemma-4-12B, ниже Inkling и Qwen3.8-27B.
3. **Режим high в llama.cpp ненадёжен** (пустые ответы). В Aider пустых ответов нет — сбой проявляется в формате lm-eval.
4. Как служебная модель Open WebUI — уступает Qwen3.5-9B и BerryLM (судья 3,36 против 3,7–3,8).

## Данные

- lm-eval: `studies/quant-eval-pro2000-dec2026/results/lm-eval/{gptoss,gptossh}/`; BFCL: `results/bfcl-fc/gptoss/`
- Aider: `studies/quant-eval-pro2000-dec2026/results/aider/*gptoss*`
