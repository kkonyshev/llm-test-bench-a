# gpt-oss-20b

[← все модели](README.md) · [главная](../README.md) · [ссылки на Hugging Face](links.md)

## Что это

- OpenAI, MoE 21B (3,6B активных), веса экспертов в MXFP4, уровни рассуждений low / medium / high — выключить нельзя
  ([`openai/gpt-oss-20b`](https://huggingface.co/openai/gpt-oss-20b)).
- GGUF: [`ggml-org/gpt-oss-20b-GGUF`](https://huggingface.co/ggml-org/gpt-oss-20b-GGUF) — MXFP4 (12,1 ГБ), llama.cpp b12986.

## Качество

lm-eval и Open WebUI — на RTX PRO 2000 (4 × 32K), **reasoning low**, жадная генерация; MGSM-ru — с нашим пересчётом.
Повтор на **reasoning high** — на RTX PRO 2000 (4 × 32K), t 1.0, top_p 1.0 (рекомендация OpenAI), ответ до 16K,
стоп-слова lm-eval применяются только к финальному ответу ([почему](../methods/pitfalls.md)).
Aider — на RTX 5090, reasoning high, t 1.0, top_p 1.0. BFCL — reasoning low, на PRO 2000.

| Тест | low | high ¹ |
|---|---|---|
| [Aider-90](../methods/aider.md): 2-я / 1-я попытка | — | **40,0 %** / 11,1 % |
| Aider: правки без ошибок формата | — | 81 % |
| [BFCL](../methods/lm-eval.md#bfcl) non-live | 41,2 % ² | — |
| [GSM8K](../methods/lm-eval.md#gsm8k) | 86,1 % | **93,8 %** |
| [IFEval](../methods/lm-eval.md#ifeval): запросы строго / инструкции | 72,3 / 82,9 % | **88,4 / 90,5 %** |
| [MGSM-ru](../methods/lm-eval.md#mgsm-ru) | **81,6 %** | 80,4 % |
| [MMLU-Pro](../methods/lm-eval.md#mmlu-pro) | 47,2 % | **52,4 %** ¹ |
| [RULER](../methods/lm-eval.md#ruler) поиск / вопросы 16K | 88 / 62 % | — |
| [Open WebUI](../methods/openwebui-tasks.md): валидный JSON | 99,4 % | — |
| Open WebUI: оценка судьи (1–5) | 3,36 | — |

¹ первые прогоны high (5070 Ti, 14.12) дали много пустых ответов — GSM8K 21,5 %, MGSM-ru 71 %, MMLU-Pro 11 % (51,4 %);
причина — llama.cpp применяет стоп-слова lm-eval (`Question:`, `Задача:`) и к рассуждениям, где gpt-oss цитирует условие.
С прокси [`stop_proxy.py`](../studies/quant-eval-pro2000-dec2026/scripts/stop_proxy.py) пустых почти нет (MGSM-ru 0 из 250, GSM8K 2 из 1 319).
Старые цифры — `results/lm-eval/gptossh/`, новые — `results/lm-eval/gptossh-fix/`. MMLU-Pro high — 48 пустых из 1 400 (3,4 %; упор в лимит ответа 16K).

² **0 % в категориях parallel и parallel multiple** (несколько вызовов за ход) — модель через llama.cpp выдаёт один вызов.
Одиночные вызовы — нормально: simple Python 92,3, multiple 89,5, irrelevance 70,8.

## Скорость (целиком, 48K, 1 запрос)

| Вариант, карта | VRAM | Генерация: короткий · после ~6K · после ~23K | Промпт 2K / 8K / 32K |
|---|---|---|---|
| MXFP4, RTX PRO 2000 | 12,5 ГБ | **91,3** · 81,0 · 75,2 | 3 621 / 3 992 / 3 178 |
| MXFP4, RTX 5090 | 12,9 ГБ | **340,8** · 316,9 · 295,9 | 11 884 / 16 250 / 11 535 |

Самая быстрая модель на PRO 2000: 3,6B активных + MXFP4; промпт ~4 000 ток/с (у GGUF-моделей 9B — 1 700–2 500).
Ускорение от FP4-ядер Blackwell здесь отдельно не проверялось.

## Выводы

1. **Очень быстрая, но слабая в знаниях** (MMLU-Pro 47–51 %) и в вызове нескольких функций за ход.
2. В коде (Aider 40 %, high) — на уровне Gemma-4-12B, ниже Inkling и Qwen3.8-27B.
3. **Reasoning high заметно сильнее low** в математике и инструкциях (GSM8K 94 против 86 %, IFEval 88 против 72 % —
   на уровне лучших моделей), но в 4–5 раз медленнее на задачу (IFEval — ~30 с на запрос на PRO 2000). В знаниях high почти не помогает (MMLU-Pro 52 против 47 %). Пустые ответы
   прежних прогонов — из-за стоп-слов в llama.cpp, не из-за модели.
4. Как служебная модель Open WebUI — уступает Qwen3.5-9B и BerryLM (судья 3,36 против 3,7–3,8).

## Данные

- lm-eval: `studies/quant-eval-pro2000-dec2026/results/lm-eval/{gptoss,gptossh-fix}/` (старый прогон high — `gptossh/`); BFCL: `results/bfcl-fc/gptoss/`
- Aider: `studies/quant-eval-pro2000-dec2026/results/aider/*gptoss*`
