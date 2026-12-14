# Hy4-Flash (Tencent)

[← все модели](README.md) · [главная](../README.md) · [ссылки на Hugging Face](links.md)

## Что это

- Tencent Hy4-Flash ([`tencent/Hy4-flash`](https://huggingface.co/tencent/Hy4-flash)), большая MoE (220B / 12B активных); сборка Strata **SQ-128** —
  [`strata-engine/Hy4-Flash-Strata`](https://huggingface.co/strata-engine/Hy4-Flash-Strata) `Hy4-Flash-SQ-128.strata`, 170 ГБ, из них таблица Engram 67 ГБ.
- ~102 ГБ экспертов считает **процессор**; кэш разговоров на диске (до 16 ГБ).
- Проверяли как возможную замену DeepSeek.

## Качество

| Тест | SQ-128 |
|---|---|
| [Aider-90](../methods/aider.md): 2-я / 1-я попытка (t 0.9, top_p 1.0) | **74,4 %** / 36,7 % |
| Aider: медиана токенов на задачу (прочитано / сгенерировано) | 7,2K / 7,2K — думает экономно, как DeepSeek |
| Aider: медиана времени на задачу | 15,6 мин (90 задач за ~36 ч) |
| По языкам: C++ / Go / Java / JS / Python / Rust | 10 / 12 / 11 / 10 / 13 / 11 из 15 |

## Скорость

| Машина, карта | Движок | Генерация · промпт 2K / 8K / 32K / 124K |
|---|---|---|
| Fedora, RTX 5070 Ti (9800X3D) | Strata | **12,6** · 354 / 397 / 409 / 309 |
| P620, RTX 5090 (3995WX) | Strata | 10,6 · 345 / **748 / 867 / 919** |
| Fedora, под нагрузкой Aider | Strata | 9,9 (часами у теплового лимита процессора) · промпт ~190–290 |

## Выводы

1. **Как замена DeepSeek не подходит**: качество ниже (74 % против 90 %), генерация в ~5 раз медленнее.
2. **Скорость определяет процессор**: быстрые ядра Zen 5 дают чуть лучшую генерацию, 64 ядра Zen 2 — вдвое быстрее длинный промпт.
3. Видеокарта почти не важна (эксперты на CPU); шина тоже.

## Данные

[`studies/subagent-eval-dec2026/results/`](../studies/subagent-eval-dec2026/results/), [`studies/engine-bench-strata-pcie-nov2026/`](../studies/engine-bench-strata-pcie-nov2026/)
