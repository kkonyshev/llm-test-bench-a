# Inkling-2-Mini

[← все модели](README.md) · [главная](../README.md) · [ссылки на Hugging Face](links.md)

## Что это

- Разработчик: **thinkingmachines** — [`thinkingmachines/Inkling-2-Mini`](https://huggingface.co/thinkingmachines/Inkling-2-Mini).
- MoE-модель с режимом размышлений (уровень задаётся `reasoning_effort`, по умолчанию 0,9), архитектура `Inkling2Loop`.
- **Выпущена сразу в 4-битном виде**: эксперты в **NVFP4**, остальные слои в **MXFP8**, один чекпоинт ~20 ГБ
  (*«distributed as a single checkpoint of about 20GB, in mixed NVFP4 and MXFP8 precisions»*). BF16-версии нет —
  поэтому **эталон — сам оригинал**, а все остальные варианты — его пересжатия.
- Поддержка: vLLM ≥ 0.35 (`Inkling2LoopForConditionalGeneration`), llama.cpp (`inkling2_loop`), Strata (свои сборки).

## Варианты, которые тестировали

| Вариант | Файл | Размер | Движок | Где гоняли качество | Контекст в тестах |
|---|---|---|---|---|---|
| **Оригинал** NVFP4 + MXFP8 | `thinkingmachines/Inkling-2-Mini` | 20,2 ГБ | vLLM 0.35.0, `--reasoning-parser inkling` | RTX 5090 (P620) | 48K |
| **NVFP4 GGUF** («pure NVFP4») | [`WhiskyAKM/Inkling-2-Mini-NVFP4-GGUF`](https://huggingface.co/WhiskyAKM/Inkling-2-Mini-NVFP4-GGUF) `inkling-2-mini-nvfp4.gguf` | 15,1 ГБ | llama.cpp b12986 | RTX PRO 2000 | **32K** (48K не помещается) |
| **SQ-15** (формат Strata) | [`strata-engine/Inkling-2-Mini-Strata`](https://huggingface.co/strata-engine/Inkling-2-Mini-Strata) `Inkling-2-Mini-SQ-15.strata` | 14,3 ГБ | Strata 0.2.26 | RTX PRO 2000 | 48K |
| **SQ-10** (формат Strata) | то же, `Inkling-2-Mini-SQ-10.strata` | 10,5 ГБ | Strata 0.2.26 | RTX 5090 (`--gpu 0`) | 48K |
| UD-Q4_K_XL | [`unsloth/Inkling-2-Mini-GGUF`](https://huggingface.co/unsloth/Inkling-2-Mini-GGUF) | 17,6 ГБ | Strata 0.2.x (ноябрь) / llama.cpp | RTX 5070 Ti (только Aider, ноябрь) | 32K |

## Качество

Тесты — [`methods/`](../methods/). lm-eval и задачи Open WebUI — без размышлений; Aider — с размышлениями (по умолчанию модели).

| Тест | Оригинал | NVFP4 GGUF | SQ-15 | SQ-10 | UD-Q4_K_XL |
|---|---|---|---|---|
| [Aider-90](../methods/aider.md): со 2-й / с 1-й попытки | 62,2 % / 23,3 % | **64,4 %** / 25,6 % | 53,3 % / 21,1 % | 35,6 % / 13,3 % | 51,1 % / 15,6 % |
| Aider: правки без ошибок формата | 100 % | 99 % | 99 % | 93 % | — |
| [GSM8K](../methods/lm-eval.md#gsm8k) (1 319) | **92,0 %** | 90,0 % | **92,0 %** | 84,5 % | — |
| [IFEval](../methods/lm-eval.md#ifeval): запросы строго / инструкции | **71,0 %** / 82,9 % | 65,4 % / 80,9 % | 69,1 % / 81,3 % | 64,5 % / 79,3 % | — |
| [MGSM-ru](../methods/lm-eval.md#mgsm-ru) (250) | 84,8 % | 72,0 % ² | **85,2 %** | 84,0 % | — |
| [MMLU-Pro](../methods/lm-eval.md#mmlu-pro) (1 400) | 68,1 % | **69,6 %** | 68,5 % | 62,4 % | — |
| [RULER](../methods/lm-eval.md#ruler) поиск 4K / 16K | 100 / 100 % | 100 / 100 % | 100 / 100 % | 100 / 100 % | — |
| RULER вопросы по тексту 4K / 16K | 77 / 70 % | 77 / 73 % | 76 / 71 % | 77 / 70 % | — |
| RULER variable tracking 4K / 16K | **100 / 100 %** | 100 / 100 % | **17 / 3 %** | **0 / 0 %** ⁴ | — |
| RULER common words 4K / 16K | 100 / 99 % | 100 / 98 % | 40 / 59 % | 90 / 98 % ⁴ | — |
| [Open WebUI](../methods/openwebui-tasks.md): валидный JSON | 99,2 % | 96,9 % | 99,6 % | 99,6 % | — |
| [BFCL](../methods/lm-eval.md#bfcl) non-live (стандартный вызов инструментов) | 79,8 % | 77,9 % ⁵ | — | **81,2 %** | 77,6 % ⁶ |

⁵ llama.cpp, встроенный шаблон модели с `reasoning_effort: none`, 32K × 4, 2 слоя экспертов на CPU; Java / JavaScript simple — 27 / 40 %.
⁶ llama.cpp, 32K × 4, 8 слоёв экспертов на CPU, встроенный шаблон с `reasoning_effort: none`. С нашим шаблоном
`inkling-nothink.jinja` было 53,2 % — этот шаблон ломает разбор вызовов в llama.cpp; для инструментов его не использовать.
⁴ Strata, как и vLLM без прокси, закрывает заготовку ответа RULER — variable tracking у Strata-сборок занижен движком; сравнивать SQ-10 и SQ-15 можно между собой, но не с оригиналом и GGUF.

## Скорость

Генерация, ток/с (короткий промпт · после ~6K · после ~23K токенов) и промпт 2K / 8K / 32K, ток/с; по одному запросу.

| Вариант | Карта | Движок | Конфигурация | VRAM | Генерация | Промпт 2K / 8K / 32K |
|---|---|---|---|---|---|---|
| NVFP4 GGUF | RTX PRO 2000 | llama.cpp b12986 | целиком, 32K | 15,8 ГБ | **56,2** · 50,7 · 45,5 | 1 193 / 1 248 / — |
| NVFP4 GGUF | RTX PRO 2000 | llama.cpp b12986 | 48K, 2 слоя экспертов на CPU | 15,4 ГБ | 54,3 · 49,0 · 43,8 | 992 / 1 035 / 793 |
| NVFP4 GGUF | RTX PRO 2000 | llama.cpp b12986 | 48K, 6 слоёв на CPU | 13,5 ГБ | 49,8 · 46,5 · 42,2 | 738 / 769 / 631 |
| UD-Q4_K_XL | RTX PRO 2000 | llama.cpp b12986 | 48K, 6 слоёв на CPU (меньше не влезает) | 15,8 ГБ | 43,7 · 40,2 · 37,4 | 714 / 751 / 619 |
| SQ-15 | RTX PRO 2000 | Strata 0.2.26 | целиком, 4 × 48K, кэш контекста частично в RAM | 14,4 ГБ | 35,5 | 1 314 / 1 245 / 974 |
| SQ-10 | RTX PRO 2000 | Strata 0.2.26 | целиком, 1 × 48K | 12,7 ГБ | 40,4 · 38,7 · 36,0 | 1 470 / 1 374 / 1 052 |
| UD-Q4_K_XL | RTX 5070 Ti, Gen 5 x16 | Strata 0.2.x (ноябрь) | подкачка экспертов | ~15 ГБ | 83,9 | 1 722 / 1 820 / — |
| UD-Q4_K_XL | RTX 5070 Ti, «Gen 5 x8» | Strata 0.2.x (ноябрь) | подкачка экспертов | ~15 ГБ | 70,4 | 1 123 / 1 208 / — |
| UD-Q4_K_XL | RTX 5090 | Strata 0.2.x (ноябрь) | целиком | 23,7 ГБ | 195,7 | 4 151 / 6 452 / — |
| Оригинал | RTX 5090 | vLLM 0.35 | целиком, 4 × 48K | ~28 ГБ | ~80 ³ | 1 564 / 5 262 / 9 326 |

Под нагрузкой Aider (медиана генерации по ответам с размышлениями): NVFP4 GGUF — 50,6 ток/с, SQ-15 — 29,2 ток/с
(обе на PRO 2000); время на задачу: оригинал на 5090 — 70 с, SQ-15 — 157 с, NVFP4 GGUF — 326 с (больше размышляет и
решает больше задач).

**Несколько запросов одновременно** (NVFP4 GGUF, llama.cpp, 8 слотов × 4K, 4 слоя экспертов на CPU — иначе 8 слотов не помещаются):
суммарно 48 → 72 → 57–91 → 110 ток/с при 1 / 2 / 4 / 8 запросах с коротким промптом и 33 → 44 → 39–50 → 53 с промптом ~1 900;
при 8 длинных запросах первый токен ждут до 21 с. Для нескольких пользователей эта модель на PRO 2000 не подходит
([сравнение](../hardware/rtx-pro-2000.md#одновременные-запросы)).

## Выводы

1. **Пересжатие в SQ-15 (Strata) бьёт по коду и по «перечислительным» задачам.** На простых тестах SQ-15 не отличается
   от оригинала (GSM8K, MMLU-Pro, MGSM-ru — ±2 п.п.), но в **Aider −9 п.п.** (53 % против 62 %), а в RULER
   **variable tracking и common words падают до 3–59 %** — там, где нужно точно отследить или перечислить много
   элементов из длинного текста. У оригинала и NVFP4 GGUF эти задачи — 98–100 %.
2. **NVFP4 GGUF — лучший вариант для RTX PRO 2000**: в коде на уровне оригинала (64 % против 62 %, хотя контекст
   меньше — 32K), генерация 56 ток/с против 35 у SQ-15. Ограничение — 15 ГБ весов оставляют место только для одного
   запроса с контекстом 32K.
3. **FP4-ядра Blackwell в llama.cpp промпт Inkling не ускоряют**: при одинаковой выгрузке (6 слоёв на CPU) NVFP4 и
   UD-Q4_K_XL читают промпт одинаково (738 против 714 ток/с). Ядра `mma … kind::mxf4nvf4` в llama.cpp есть, но у MoE
   с небольшими порциями токенов на эксперта упор не в умножения. Выигрыш NVFP4 — меньший файл: +14 % генерации и
   то, что он вообще влезает в 16 ГБ.
4. **SQ-10 (10,5 ГБ) теряет уже везде**: Aider 36 % (−17 п.п. к SQ-15, −27 к оригиналу), GSM8K −7,5 п.п., MMLU-Pro −6 п.п.
   При этом на PRO 2000 он медленнее NVFP4 GGUF (40 против 54–56 ток/с). Брать его смысла нет; если не помещается NVFP4 GGUF —
   лучше другая модель (Gemma-4-E4B, Qwen3.5-9B, BerryLM).
5. **По сравнению с другими моделями** Inkling — середина: в коде ниже Qwen3.8-Flash-Next и DeepSeek (88–93 %), выше
   Qwen4 и BerryLM; по знаниям (MMLU-Pro 68–70 %) и следованию инструкциям (IFEval 65–71 %) — ниже Qwen3.5-9B и BerryLM.
   Сильная сторона — математика (GSM8K 90–92 %).

## Оговорки

- **Как выключались размышления** (для lm-eval и Open WebUI) — в каждом движке по-своему, чтобы модель отвечала сразу:
  - Strata — `reasoning_effort: none`;
  - vLLM — прокси [`nothink_proxy.py`](../studies/quant-eval-pro2000-dec2026/scripts/nothink_proxy.py): дописывает
    пустой ответ модели и просит vLLM его продолжить (у vLLM `reasoning_effort: none` даёт «уровень 0», модель всё равно
    коротко размышляет);
  - llama.cpp — шаблон [`inkling-nothink.jinja`](../studies/quant-eval-pro2000-dec2026/scripts/inkling-nothink.jinja),
    сразу открывающий ответ.
- **MGSM-ru у NVFP4 GGUF (72 %) занижен** этим способом: в ~19 % ответов модель всё равно начинает рассуждать в тексте
  ответа и не доходит до строки «Ответ». Это артефакт прогона, а не модели.
- **RULER оригинала** первый раз считался неверно (прокси закрывал заданное начало ответа вместо продолжения) и
  перезапущен; в таблице — повтор.
- **Контекст в Aider**: у NVFP4 GGUF 32K, у остальных 48K; задачи с промптом длиннее контекста засчитываются как
  нерешённые (у оригинала 1, у SQ-15 2, у GGUF 0).
- Генерация в Aider случайная (t ≈ 1), один прогон на 90 задачах — разброс ±5 п.п.

## Данные

- Сводка: [`studies/quant-eval-pro2000-dec2026/results/summary-inkling-berry.md`](../studies/quant-eval-pro2000-dec2026/results/summary-inkling-berry.md)
- lm-eval: `studies/quant-eval-pro2000-dec2026/results/lm-eval/{inkorig,inkling,inkgguf}/`
- Aider по задачам: `studies/quant-eval-pro2000-dec2026/results/aider/` и (UD-Q4_K_XL) [`studies/subagent-eval-dec2026/results/`](../studies/subagent-eval-dec2026/results/)
- Скорость: [`studies/quant-eval-pro2000-dec2026/results/speed-pro2000.txt`](../studies/quant-eval-pro2000-dec2026/results/speed-pro2000.txt), ноябрь — [`studies/engine-bench-strata-pcie-nov2026/`](../studies/engine-bench-strata-pcie-nov2026/)
