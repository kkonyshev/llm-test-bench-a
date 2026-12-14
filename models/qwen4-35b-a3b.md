# Qwen4-35B-A3B

[← все модели](README.md) · [главная](../README.md) · [ссылки на Hugging Face](links.md)

## Что это

- Qwen, MoE 35B / 3B активных, вышла 4 декабря 2026; в тот же день — поддержка в llama.cpp (`qwen4_moe`, b12986) и Strata 0.2.26
  (движок `strata-q4-lite`). Таблица PLE (n-gram) хранится в оперативной памяти, черновая модель MTP.
- Strata-сборки: **Compact 11,5 ГБ, Balanced 22,6 ГБ, Ultra 28,1 ГБ** ([`strata-engine/Qwen4-35B-A3B-Strata`](https://huggingface.co/strata-engine/Qwen4-35B-A3B-Strata)).
- GGUF: [`ggml-org/Qwen4-35B-A3B-GGUF`](https://huggingface.co/ggml-org/Qwen4-35B-A3B-GGUF) Q4_K_M (33 ГБ в трёх частях) + MTP Q8_0.

## Качество

| Вариант | Движок | Карта | [Aider-90](../methods/aider.md): 2-я / 1-я попытка |
|---|---|---|---|
| **Q4_K_M + MTP** | llama.cpp b12986 | RTX 5090 | **66,7 %** / 27,8 % |
| Balanced + PLE Q8 + MTP | Strata 0.2.26 | RTX 5090 | 63,3 % / 21,1 % |
| Balanced + PLE Q8 | Strata 0.2.26 | RTX 5070 Ti | 60 % / 20 % (остановлен на 10/90) |
| Compact + PLE Q8 + MTP | Strata 0.2.26 | RTX PRO 2000 | 35,5 % / 3,2 % (остановлен на 31/90) |

На одних и тех же 31 задаче: Compact — 11 решённых, Balanced — 21, Q4_K_M в llama.cpp — 22.

**Q4_K_M, остальные тесты** (без размышлений, жадная генерация, 4 запроса × 48K, llama.cpp b12986 на RTX 5090;
MGSM-ru — с нашим пересчётом):

| Тест | Q4_K_M | для сравнения: Qwen3.6 Q8 |
|---|---|---|
| [GSM8K](../methods/lm-eval.md#gsm8k) | **90,1 %** | 87,8 % |
| [IFEval](../methods/lm-eval.md#ifeval): запросы строго / инструкции | 79,3 / 88,7 % | **83,4 / 91,7 %** |
| [MGSM-ru](../methods/lm-eval.md#mgsm-ru) | 83,6 % | **86,4 %** |
| [MMLU-Pro](../methods/lm-eval.md#mmlu-pro) | **77,9 %** | 77,4 % |
| [RULER](../methods/lm-eval.md#ruler) поиск 4K / 16K | 99 / 99 % | 100 / 100 % |
| RULER вопросы по тексту 4K / 16K | **79 / 76 %** | 75 / 75 % |
| RULER variable tracking / common words 16K | 100 / **100 %** | 100 / 80 % |
| [Open WebUI](../methods/openwebui-tasks.md): валидный JSON | 98,8 % | **100 %** |

## Скорость

| Вариант | Карта | Движок | Генерация · промпт 2K / 8K / 32K / 124K |
|---|---|---|---|
| Compact | RTX PRO 2000 | Strata 0.2.26 | **90,2** · 1 457 / 1 468 / 1 455 / 1 375 (целиком) |
| Q4_K_M, 16 слоёв экспертов на CPU, 48K | RTX PRO 2000 | llama.cpp b12986 | 40,6 ¹ · 577 / 907 / 1 141 / — |
| Balanced † | RTX 5090 | Strata 0.2.26 | **243,9** · 3 068 / 3 083 / 3 051 / — (целиком) |
| Q4_K_M + MTP † | RTX 5090 | llama.cpp b12986 | 209,9 · **5 343 / 7 155 / 7 851** / — (целиком) |
| Balanced † | RTX 5070 Ti | Strata 0.2.26 | 32,6 · 601 / 582 / — / — (не помещается) |
| Compact † | RTX PRO 2000 | Strata 0.2.26 | 78,7 |

† медиана под нагрузкой Aider. ¹ после промпта ~6K / ~23K — 44,9 / 45,4 ток/с. Первый замер на коротком промпте дал 23,4 ток/с; повтор 13.12 на
прогретой модели — 40,6: первый был испорчен холодной загрузкой весов по сети.

## Выводы

1. **По знаниям — на уровне лучших** (MMLU-Pro 78 %, вместе с Qwen3.6), лучшая математика среди 35B (GSM8K 90 %) и самый
   ровный длинный контекст (все задачи RULER 16K ≥ 99 %, кроме вопросов по тексту — 76 %, лучший результат).
2. **Инструкции слабее, чем у Qwen3.6** (IFEval 79 / 89 % против 83 / 92 %), JSON чуть менее стабилен.
3. **В коде — уровень Qwen3.6 (63–67 %)**, заметно ниже Qwen3.8-Flash-Next (88–93 %).
4. **Compact (11,5 ГБ) резко хуже Balanced** — вдвое меньше решённых задач; как суб-агент для кода не годится. Для Qwen4
   нужна сборка Balanced или Q4_K_M и карта от 24 ГБ; на 16 ГБ Q4_K_M с выгрузкой даёт ~41–45 ток/с.
5. **На 5090 очень быстрая** (~210–245 ток/с). Strata генерирует на 16 % быстрее llama.cpp, llama.cpp читает промпт в 1,7–2,6 раза быстрее.

## Данные

- Aider: [`studies/subagent-eval-dec2026/results/`](../studies/subagent-eval-dec2026/results/), llama.cpp Docker — [`studies/subagent-eval-dec2026/qwen4-server/`](../studies/subagent-eval-dec2026/qwen4-server/)
- lm-eval: `studies/quant-eval-pro2000-dec2026/results/lm-eval/qwen4/`; скорость PRO 2000 — [`speed-pro2000.txt`](../studies/quant-eval-pro2000-dec2026/results/speed-pro2000.txt)
