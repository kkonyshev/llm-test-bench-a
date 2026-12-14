# Ornith-1.5-9B

[← все модели](README.md) · [главная](../README.md) · [ссылки на Hugging Face](links.md)

## Что это

- **ornith-ai**, плотная 9B на архитектуре Qwen3.5 (`Qwen3_5ForConditionalGeneration`: гибридное внимание, мультимодальная),
  режим размышлений ([`ornith-ai/Ornith-1.5-9B`](https://huggingface.co/ornith-ai/Ornith-1.5-9B)).
- Того же размера и устройства, что [Qwen3.5-9B](qwen3.5-9b.md), поэтому сравнивается в первую очередь с ней.

## Варианты, которые тестировали

| Вариант | Файл | Размер | Движок | Где |
|---|---|---|---|---|
| **Q8_0** (эталон) | [`ornith-ai/Ornith-1.5-9B-GGUF`](https://huggingface.co/ornith-ai/Ornith-1.5-9B-GGUF) `Ornith-1.5-9B-Q8_0.gguf` | 9,8 ГБ | llama.cpp b12986 | качество — RTX 5090, скорость — PRO 2000 |
| **Q4_K_M** | то же, `Ornith-1.5-9B-Q4_K_M.gguf` | 5,8 ГБ | llama.cpp b12986 | то же |
| **NVFP4** | [`ornith-ai/Ornith-1.5-9B-NVFP4`](https://huggingface.co/ornith-ai/Ornith-1.5-9B-NVFP4) (ModelOpt; часть слоёв — FP8-активации) | 8,8 ГБ | vLLM 0.35 | то же |

## Качество

Без размышлений, жадная генерация (Aider — с размышлениями, контекст 48K). MGSM-ru — с нашим пересчётом ответов.

| Тест | Q8_0 | Q4_K_M | NVFP4 | для сравнения: Qwen3.5-9B Q8_0 |
|---|---|---|---|---|
| [Совпадение с Q8_0](../methods/token-agreement.md): первый токен / KL | 100 % / 0 | 96,2 % / 0,026 | 93,5 % / 0,048 | — |
| [GSM8K](../methods/lm-eval.md#gsm8k) | 84,9 % | **85,7 %** | 84,7 % | 85,1 % |
| [IFEval](../methods/lm-eval.md#ifeval): запросы строго / инструкции | 69,3 / 82,3 % | 66,2 / 80,1 % | 66,2 / 80,1 % | 84,1 / 91,7 % |
| [MGSM-ru](../methods/lm-eval.md#mgsm-ru) | 75,6 % | 76,4 % | 78,4 % | 84,4 % |
| [MMLU-Pro](../methods/lm-eval.md#mmlu-pro) | 64,1 % | 64,1 % | 62,9 % | 72,0 % |
| [RULER](../methods/lm-eval.md#ruler) поиск 4K / 16K | 100 / 100 % | 99,9 / 100 % | 100 / 99,9 % ¹ | 100 / 100 % |
| RULER вопросы по тексту 4K / 16K | 74 / 73 % | 72 / 72 % | 74 / 73 % ¹ | 78 / 71 % |
| RULER variable tracking / common words 16K | 100 / 98 % | 100 / 99 % | 100 / 99 % ¹ | — |
| [Aider-90](../methods/aider.md): со 2-й / с 1-й попытки | 26,7 % / 8,9 % | **34,4 %** / 15,6 % | 11,1 % / 5,6 % ² | — |
| Aider: правки без ошибок формата | 92 % | 94 % | **46 %** ² | — |
| [Open WebUI](../methods/openwebui-tasks.md): валидный JSON | 94,2 % | 94,8 % | 98,8 % | 100 % |

¹ через [`prefix_proxy.py`](../studies/quant-eval-pro2000-dec2026/scripts/prefix_proxy.py): vLLM без него закрывает
заготовку ответа RULER («The special magic number … is»), и variable tracking / common words падают до 1–23 % — эффект
движка, а не модели (та же история была с Inkling, см. [подводные камни](../methods/pitfalls.md)).
² в длинном коде появляются испорченные слова (например, `private int payload otherBucket;`), модель сама пишет, что
«исправляет испорченные токены»; см. выводы.

## Скорость (RTX PRO 2000, целиком, контекст 48K)

Генерация, ток/с: короткий промпт · после ~6K · после ~23K. Промпт 2K / 8K / 32K, ток/с. По одному запросу.

| Вариант | Движок | VRAM | Генерация | Промпт 2K / 8K / 32K |
|---|---|---|---|---|
| Q8_0 | llama.cpp b12986 | 10,0 ГБ | 30,8 · 30,0 · 28,3 | 2 236 / 2 559 / 2 408 |
| **Q4_K_M** | llama.cpp b12986 | 6,7 ГБ | **48,7** · 47,1 · 43,0 | 2 113 / 2 380 / 2 224 |
| NVFP4 | vLLM 0.35 | 13,8 ГБ ³ | 47,8 | **3 549 / 3 414 / 2 992** |

³ vLLM заранее занимает 90 % памяти карты; сама модель меньше.

## Выводы

1. **Заметно слабее Qwen3.5-9B** при той же архитектуре и размере: MMLU-Pro −8 п.п., IFEval −9…12 п.п., MGSM-ru −6…9 п.п.,
   JSON для Open WebUI 94–99 % против 100 %. Математика (GSM8K) и длинный контекст (RULER) — на уровне.
2. **В коде слабая**: Aider 27–34 %, с первой попытки — 9–16 %.
3. **Q4_K_M = Q8_0** по всем тестам (разница в пределах погрешности; в Aider Q4 даже выше — разброс на 90 задачах ±5 п.п.),
   совпадение токенов 96 % — как у Qwen3.5-9B. **Если брать Ornith — то Q4_K_M.**
4. **NVFP4-сборка портит длинную генерацию**: на коротких ответах (lm-eval) она почти не отличается от Q8 (−1 п.п.),
   но в Aider половина правок ломается из-за испорченных слов, и решено лишь 11 %. Это дефект этой NVFP4-сборки или
   ядер vLLM для смешанных FP4/FP8-слоёв — не модели; проверить в llama.cpp пока не успели.
5. **Скорость — как у Qwen3.5-9B**: Q4_K_M ~49 ток/с на PRO 2000. NVFP4 читает промпт в ~1,4 раза быстрее GGUF, но не
   в 3–4 раза, как NVFP4 W4A4 у Qwen3.5-9B: в этой сборке часть слоёв с FP8-активациями.

## Данные

- Сводка: [`summary-ornith.md`](../studies/quant-eval-pro2000-dec2026/results/summary-ornith.md) ([json](../studies/quant-eval-pro2000-dec2026/results/summary-ornith.json))
- lm-eval: `studies/quant-eval-pro2000-dec2026/results/lm-eval/{ornq8,ornq4,ornnv}/`; совпадение токенов — [`agreement-ornith/summary.jsonl`](../studies/quant-eval-pro2000-dec2026/results/agreement-ornith/summary.jsonl)
- Aider по задачам: `studies/quant-eval-pro2000-dec2026/results/aider/*ornq8*`, `*ornq4*`, `*ornnv*`
- Скорость: [`speed-pro2000.txt`](../studies/quant-eval-pro2000-dec2026/results/speed-pro2000.txt)
- Скрипты: [`eval_pair.sh`](../studies/quant-eval-pro2000-dec2026/scripts/eval_pair.sh) (качество на 5090 и скорость на PRO 2000 параллельно), [`aggregate_ornith.py`](../studies/quant-eval-pro2000-dec2026/scripts/aggregate_ornith.py), [`prefix_proxy.py`](../studies/quant-eval-pro2000-dec2026/scripts/prefix_proxy.py)
