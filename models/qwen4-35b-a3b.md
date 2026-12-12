# Qwen4-35B-A3B

[← все модели](README.md) · [главная](../README.md)

## Что это

- Qwen, MoE 35B / 3B активных, вышла 4 декабря 2026; в тот же день — поддержка в llama.cpp (`qwen4_moe`, b12986) и Strata 0.2.26
  (движок `strata-q4-lite`). Таблица PLE (n-gram) хранится в оперативной памяти, черновая модель MTP.
- Strata-сборки: **Compact 11,5 ГБ, Balanced 22,6 ГБ, Ultra 28,1 ГБ** ([`strata-engine/Qwen4-35B-A3B-Strata`](https://huggingface.co/strata-engine/Qwen4-35B-A3B-Strata)).

## Варианты и качество

| Вариант | Движок | Карта | [Aider-90](../methods/aider.md): 2-я / 1-я попытка |
|---|---|---|---|
| **Q4_K_M + MTP** ([`ggml-org/Qwen4-35B-A3B-GGUF`](https://huggingface.co/ggml-org/Qwen4-35B-A3B-GGUF)) | llama.cpp b12986 | RTX 5090 | **66,7 %** / 27,8 % |
| Balanced + PLE Q8 + MTP | Strata 0.2.26 | RTX 5090 | 63,3 % / 21,1 % |
| Balanced + PLE Q8 | Strata 0.2.26 | RTX 5070 Ti | 60 % / 20 % (остановлен на 10/90) |
| Compact + PLE Q8 + MTP | Strata 0.2.26 | RTX PRO 2000 | 35,5 % / 3,2 % (остановлен на 31/90) |

На одних и тех же 31 задаче: Compact — 11 решённых, Balanced — 21, Q4_K_M в llama.cpp — 22.

## Скорость

| Вариант | Карта | Движок | Генерация · промпт 2K / 8K / 32K / 124K |
|---|---|---|---|
| Compact | RTX PRO 2000 | Strata 0.2.26 | **90,2** · 1 457 / 1 468 / 1 455 / 1 375 (целиком) |
| Balanced † | RTX 5090 | Strata 0.2.26 | **243,9** · 3 068 / 3 083 / 3 051 / — (целиком) |
| Q4_K_M + MTP † | RTX 5090 | llama.cpp b12986 | 209,9 · **5 343 / 7 155 / 7 851** / — (целиком) |
| Balanced † | RTX 5070 Ti | Strata 0.2.26 | 32,6 · 601 / 582 / — / — (не помещается) |
| Compact † | RTX PRO 2000 | Strata 0.2.26 | 78,7 |

† медиана под нагрузкой Aider.

## Выводы

1. **В коде — уровень Qwen3.6 (63–67 %)**, заметно ниже Qwen3.8-Flash-Next (88–93 %).
2. **Compact (11,5 ГБ) резко хуже Balanced** — вдвое меньше решённых задач; как суб-агент для кода не годится. Для Qwen4
   нужна сборка Balanced и карта от 24 ГБ.
3. **На 5090 очень быстрая** (~210–245 ток/с). Strata генерирует на 16 % быстрее llama.cpp, llama.cpp читает промпт в 1,7–2,6 раза быстрее.
4. На 16-гигабайтных картах Balanced не помещается (33 ток/с на 5070 Ti).

## Данные

[`studies/subagent-eval-dec2026/results/`](../studies/subagent-eval-dec2026/results/), llama.cpp Docker — [`studies/subagent-eval-dec2026/qwen4-server/`](../studies/subagent-eval-dec2026/qwen4-server/)
