# Gemma-4-12B

[← все модели](README.md) · [главная](../README.md) · [ссылки на Hugging Face](links.md)

## Что это

- Google, плотная 12B, режим размышлений ([`google/gemma-4-12B-it`](https://huggingface.co/google/gemma-4-12B-it)).
- QAT Q4_0 от Google: [`google/gemma-4-12B-it-qat-q4_0-gguf`](https://huggingface.co/google/gemma-4-12B-it-qat-q4_0-gguf) — 7,0 ГБ, llama.cpp b12986.
- Шаблон из GGUF не выключает размышления — использован официальный шаблон Google (как у [Gemma-4-E4B](gemma-4-e4b.md)).

## Качество

lm-eval и Open WebUI — на RTX PRO 2000 (4 × 48K), без размышлений, жадная генерация; MGSM-ru — с нашим пересчётом.
Aider — на RTX 5090, с размышлениями, t 1.0, top_p 0.95, top_k 64 (по карточке). BFCL — без размышлений, на PRO 2000.

| Тест | QAT Q4_0 | для сравнения: Gemma-4-E4B QAT | Qwen3.5-9B Q4_K_M |
|---|---|---|---|
| [Aider-90](../methods/aider.md): 2-я / 1-я попытка | **43,3 %** / 12,2 % | 17,8 % | 26,7 % / 12,2 % |
| Aider: правки без ошибок формата | 90 % | — | 90 % |
| [BFCL](../methods/lm-eval.md#bfcl) non-live | 81,1 % | 84,6 % | 85,6 % |
| [GSM8K](../methods/lm-eval.md#gsm8k) | 88,0 % | 77,5 % | 86,5 % |
| [IFEval](../methods/lm-eval.md#ifeval): запросы строго / инструкции | **89,1 / 94,2 %** | 84,1 % | 83,4 % |
| [MGSM-ru](../methods/lm-eval.md#mgsm-ru) | 84,8 % | 78,8 % | 84,8 % |
| [MMLU-Pro](../methods/lm-eval.md#mmlu-pro) | 74,6 % | 63,4 % | 71,9 % |
| [RULER](../methods/lm-eval.md#ruler) поиск / вопросы 16K | 100 / 64 % | 100 / 65 % | 100 / 70 % |
| [Open WebUI](../methods/openwebui-tasks.md): валидный JSON | 100 % | 100 % | 100 % |
| Open WebUI: оценка судьи (1–5), JSON вырезан как в Open WebUI | 3,73 | 3,57 | 3,81 |

## Скорость (RTX PRO 2000, целиком, 48K, 1 запрос)

| Вариант | VRAM | Генерация: короткий · после ~6K · после ~23K | Промпт 2K / 8K / 32K |
|---|---|---|---|
| QAT Q4_0 | 8,3 ГБ | 35,9 · 33,5 · 32,3 | 1 066 / 1 333 / 1 228 |

## Выводы

1. **Лучшая в инструкциях** из всех проверенных (IFEval 89 / 94 %), сильная в знаниях для 12B (MMLU-Pro 75 %).
2. **В коде — средне:** 43 % в Aider; лучше gpt-oss (40 %) и всех 9B, но заметно ниже Inkling (64 %) и Qwen3.8-27B (72 %).
3. Медленная для своего размера: 36 ток/с (Qwen3.5-9B Q4 — 49), промпт ~1 300 ток/с.
4. Занимает всего 8 ГБ — помещается на PRO 2000 вместе с другой маленькой моделью.

## Данные

- lm-eval: `studies/quant-eval-pro2000-dec2026/results/lm-eval/g12qat/`; BFCL: `results/bfcl-fc/g12qat/`
- Aider: `studies/quant-eval-pro2000-dec2026/results/aider/*g12qat*`
