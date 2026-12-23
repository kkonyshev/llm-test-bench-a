# Qwen3.8-Flash-Next

[← все модели](README.md) · [главная](../README.md) · [ссылки на Hugging Face](links.md)

## Что это

- Qwen, большая MoE (~125B параметров всего), режим размышлений, контекст до 512K
  ([`Qwen/Qwen3.8-Flash-Next`](https://huggingface.co/Qwen/Qwen3.8-Flash-Next)).
- В 16–32 ГБ целиком не помещается: Strata держит горячих экспертов в кэше на видеокарте, остальные — в оперативной памяти
  и подкачивает по PCIe. С MTP или черновой моделью DFlash2 для ускорения генерации.
- **Рабочая модель суб-агентов** на Fedora (с 23 декабря RTX PRO 4000, раньше RTX 5070 Ti), сборка NVFP4-GPTQ.

## Варианты, которые тестировали

| Вариант | Файл | Размер | Движок | Где |
|---|---|---|---|---|
| **NVFP4-GPTQ** | [`Maximilian228/Qwen3.8-Flash-Next-NVFP4-GPTQ-Strata`](https://huggingface.co/Maximilian228/Qwen3.8-Flash-Next-NVFP4-GPTQ-Strata) — эксперты пересжаты из BF16 методом GPTQ | 75 ГБ (120 ГБ с таблицей PLE) | Strata | Fedora 5070 Ti / PRO 4000, P620 5090 / PRO 2000 |
| **IQ3_S** (GSQ-RCO) | Qwen3.8-Flash-Next-GSQ-RCO-IQ3_S | 78 ГБ | Strata | Fedora 5070 Ti, P620 5090 / PRO 2000 |
| NVFP4-NVIDIA | [`nvidia/Qwen3.8-Flash-Next-NVFP4`](https://huggingface.co/nvidia/Qwen3.8-Flash-Next-NVFP4) (простое округление), для Strata — `Maximilian228/…-NVIDIA-NVFP4-Strata` | 71 ГБ | Strata | только скорость (ноябрь) |
| UD-Q4_K_XL | `unsloth` | 104–111 ГБ | Strata | только скорость; в Strata 0.1.66 падает |
| Q8_0 | `unsloth` | 188 ГБ | Strata | только скорость (эталон качества по замеру Strata) |

Не тестировали: `nvidia/Qwen3.8-Flash-Next-FP4-Local` (NVFP4, дообученный под FP4 — QAD; Strata называет его NVFP4-QAD,
нужно ~210 ГБ места на диске).

## Качество

| Тест | NVFP4-GPTQ | IQ3_S |
|---|---|---|
| [Aider-90](../methods/aider.md): со 2-й / с 1-й попытки, t 0 | **93,3 %** / 51,1 % | — |
| Aider-90, генерация по карточке (t 1.0, top_p 0.95, top_k 20) | 92,2 % / 52,2 % | 87,8 % / 45,6 % |
| Aider: медиана токенов на задачу (прочитано / сгенерировано) | 5,9K / 12–17K | 6,4K / 16,7K |
| Aider: медиана времени на задачу (5070 Ti) | 2,5–4,0 мин | 3,4 мин |
| [GSM8K](../methods/lm-eval.md#gsm8k) | **92,0 %** | не планируется |
| [IFEval](../methods/lm-eval.md#ifeval): запросы строго / инструкции | 83,0 / 91,0 % | — |
| [MGSM-ru](../methods/lm-eval.md#mgsm-ru) (наш пересчёт) | 86,4 % | — |
| [MMLU-Pro](../methods/lm-eval.md#mmlu-pro) | **81,6 %** — лучший из всех | — |
| [RULER](../methods/lm-eval.md#ruler) поиск / вопросы 4K · 16K | 98 / 78 % · 94 / 71 % | — |
| [BFCL](../methods/lm-eval.md#bfcl) non-live: всего · parallel · parallel multiple · irrelevance | 84,3 % · 92,0 · 78,5 · 75,0 | — |
| [Open WebUI](../methods/openwebui-tasks.md): валидный JSON · оценка судьи | 100 % · 4,03 (из лучших) | — |

Замер Strata против Q8_0 (4 995 позиций): **NVFP4-GPTQ — совпадение главного токена 92,1 %, KL 0,070**;
UD-Q4_K_XL — 93,1 % / 0,056; **IQ3_S — 87,7 % / 0,144** ([`docs/NVFP4.md`](https://github.com/Niko1221/Strata)).
Собственные 12 проверок Strata все варианты проходят 12/12.

## Скорость

Генерация · промпт 2K / 8K / 32K / ~124K, ток/с, `bench.py`, по одному запросу, **с подкачкой экспертов** на всех картах.

| Вариант | Карта | Движок | Генерация · промпт 2K / 8K / 32K / 124K |
|---|---|---|---|
| NVFP4-GPTQ | RTX 5090 (P620) | Strata 0.2.x | 112,4 · 813 / 3 042 / 7 159 / **8 174** |
| NVFP4-GPTQ | RTX 5070 Ti, Gen 5 x16 | Strata 0.2.x | 82,3 · 2 096 / 4 231 / 4 281 / 4 008 |
| NVFP4-GPTQ | RTX 5070 Ti, Gen 5 x16, 23.12 | Strata 0.1.73 | 83,1 · 2 063 / 4 233 / 4 230 / 3 996 |
| NVFP4-GPTQ | RTX PRO 4000, Gen 5 x16, 23.12 | Strata 0.1.73 | 80,7 · 2 156 / 3 512 / 3 926 / 3 851 |
| NVFP4-GPTQ | RTX 5070 Ti, «x8» | Strata 0.2.x | 78,0 · 1 856 / 2 826 / 2 811 / 2 685 |
| NVFP4-GPTQ | RTX PRO 2000 | Strata 0.2.26 + MTP | 61,6 · 1 008 / 1 466 / 1 517 / 1 513 |
| IQ3_S | RTX 5090 (P620) | Strata 0.2.x | **210,6** · 3 073 / 5 756 / 7 603 / — |
| IQ3_S | RTX 5070 Ti, Gen 5 x16 | Strata 0.2.x | 87,6 · 2 381 / 4 063 / 4 318 / — |
| IQ3_S | RTX 5070 Ti, «x8» | Strata 0.2.x | 74,7 · 978 / 2 293 / 3 678 / — |
| IQ3_S | RTX PRO 2000 | Strata 0.2.26 + DFlash2 | 83,1 · 1 060 / 1 418 / 1 478 / — |
| IQ3_S | 5090 + 5070 Ti (Fedora, 2 ноября) | Strata 0.2.x | **203,9** · — / 4 526 / 6 609 / — |
| NVFP4-NVIDIA | RTX 5090 (Fedora, 2 ноября) | Strata 0.2.x | 107,9 · — / 3 507 / 3 599 / — |
| UD-Q4_K_XL | RTX 5090 (Fedora, 18 ноября) | Strata, 32K | 102,1 · 1 283 / 5 895 / **8 715** / — |
| Q8_0 | RTX 5070 Ti (P620, 18 ноября) | Strata, 32K | 56,1 · 931 / 1 585 / 2 185 / — |

У IQ3_S нет замера на ~124K: профиль IQ3_S ограничен контекстом 64K.

**Под нагрузкой Aider** (5070 Ti, медиана, с размышлениями): NVFP4-GPTQ — 76,3 ток/с при t 0 и 69,7 при t 1.0 (MTP
принимается реже: 81 % против 66 %), промпт 8K / 32K ~3 150 / 3 900; IQ3_S — 86,5, промпт ~3 650 / 4 140.

## Выводы

1. **Лучший суб-агент для кода из протестированных**: NVFP4-GPTQ — 92–93 % в Aider, на уровне главной модели DeepSeek (90 %),
   чаще всех решает с первой попытки (~52 %), быстрее DeepSeek, контекст 512K и кэш разговоров.
2. **IQ3_S отстаёт на ~4–5 п.п.** (88 %) при сопоставимой скорости на задачу; самый быстрый вариант (меньше файл — больше
   экспертов в кэше), но вдвое дальше от оригинала по замеру Strata и с контекстом 64K.
3. **Температура почти не влияет на итог** (93 % при t 0 против 92 % при t 1.0), но при t 1.0 модель думает длиннее и
   генерирует медленнее.
4. **Промпт упирается в шину, а не в формат**: NVFP4 на 8K–32K не быстрее IQ3_S ни на одной карте; длинный промпт (124K)
   на 5090 у NVFP4 самый быстрый — 8 174 ток/с.
5. **Бюджет размышлений Strata = 75 % от `max_tokens`**: при 32K размышления обрезаются на ~24,6K (9–17 % ответов) — тот же
   режим, что у Claude Code.

## Оговорки

- lm-eval, задачи Open WebUI и BFCL для NVFP4-GPTQ — против рабочей службы Strata на Fedora (без размышлений: `reasoning_effort: none`
  через прокси; lm-eval 4 запроса × 32K, BFCL — служба с 1 слотом). Для IQ3_S не планируются — служба работает на GPTQ, переключать её ради теста не стали (см. [пробелы](../README.md#пробелы-и-почему)).
- Скорость ноября и декабря — разные версии движка Strata (0.1.55–0.1.66 и 0.1.73); сравнивать с осторожностью.
  Замер PRO 4000 23.12 сравнивать с прогоном 5070 Ti того же дня на engine 0.1.73, не с ноябрьской строкой.
  Подробно: [`studies/strata-pro4000-fedora-dec2026/`](../studies/strata-pro4000-fedora-dec2026/).
- NVFP4-GPTQ и NVIDIA на 5090 в Fedora и в P620 менялись местами по скорости (NVIDIA +11–17 % в Fedora, GPTQ +30 % в P620).

## Данные

- Aider: [`studies/subagent-eval-dec2026/results/`](../studies/subagent-eval-dec2026/results/) (SUMMARY, tasks-matrix, by-language)
- Скорость: [`studies/engine-bench-strata-pcie-nov2026/`](../studies/engine-bench-strata-pcie-nov2026/), [`studies/engine-bench-strata-nov2026/`](../studies/engine-bench-strata-nov2026/), [`studies/strata-pro4000-fedora-dec2026/`](../studies/strata-pro4000-fedora-dec2026/)
- Октябрь (Ollama/Strata, свой тест на код и рассуждение): IQ3_S в Strata — 23/23 и 12/12, [`CHAMPIONS.md`](../archive/2026-10-ollama/CHAMPIONS.md)
