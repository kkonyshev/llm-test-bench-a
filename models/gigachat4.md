# GigaChat4-37B-A4B

[← все модели](README.md) · [главная](../README.md) · [ссылки на Hugging Face](links.md)

## Что это

- Сбер, MoE 37B / 4B активных, режим размышлений (`reasoning` в шаблоне); **Q4_K_M** ([`ai-sage/GigaChat4-37B-A4B-GGUF`](https://huggingface.co/ai-sage/GigaChat4-37B-A4B-GGUF), 23 ГБ; токенизатор и шаблон — из [`ai-sage/GigaChat4-37B-A4B`](https://huggingface.co/ai-sage/GigaChat4-37B-A4B))
  в llama.cpp (Docker-образ `gigachat4-llamacpp` на P620).

## Качество

| Тест | t 1.0, top_p 0.95 | t 0 |
|---|---|---|
| [Aider-90](../methods/aider.md): 2-я / 1-я попытка | **28,9 %** / 6,7 % | 23,3 % / 6,7 % |
| Aider: медиана времени на задачу | 1,1 мин | 1,1 мин |
| Зацикливания | вдвое меньше | — |

**Остальные тесты** (без размышлений — `reasoning: false` с официальным шаблоном, жадная генерация, 4 запроса × 48K,
RTX 5090 целиком; MGSM-ru — с нашим пересчётом):

| Тест | Q4_K_M |
|---|---|
| [GSM8K](../methods/lm-eval.md#gsm8k) | 89,3 % |
| [IFEval](../methods/lm-eval.md#ifeval): запросы строго / инструкции | **86,7 / 92,8 %** — лучший результат из всех |
| [MGSM-ru](../methods/lm-eval.md#mgsm-ru) | 82,4 % |
| [MMLU-Pro](../methods/lm-eval.md#mmlu-pro) | 67,1 % |
| [RULER](../methods/lm-eval.md#ruler) поиск 4K / 16K | 100 / 100 % |
| RULER вопросы по тексту 4K / 16K | 76 / 73 % |
| RULER variable tracking / common words 16K | 100 / 100 % |
| [Open WebUI](../methods/openwebui-tasks.md): валидный JSON | 99,8 % |

## Скорость

| Режим | Карта | Движок | Генерация · промпт ~2K / 8K / 32K |
|---|---|---|---|
| t 1.0, под нагрузкой Aider | RTX 5090, целиком | llama.cpp | **251,6** · 5 124 / 6 198 / 5 721 |
| t 0, под нагрузкой Aider | RTX 5090, целиком | llama.cpp | 263,9 · 5 078 / 6 183 / 5 696 |
| 16 слоёв экспертов на CPU, 48K | RTX PRO 2000 | llama.cpp | **57,1** (54,7 / 50,9 после ~6K / ~23K) · 577 / 643 / 581 |

## Выводы

1. **Лучше всех следует инструкциям** (IFEval 87 / 93 %), длинный контекст без провалов (RULER 16K: поиск, variable
   tracking и common words — 100 %), JSON для Open WebUI 99,8 %. Математика хорошая (GSM8K 89 %), знания средние (MMLU-Pro 67 %).
2. **Для правки кода не подходит** (23–29 % в Aider), склонна к зацикливанию; t 1.0 лучше t 0 (+5,6 п.п., вдвое меньше зацикливаний).
3. **Самая быстрая генерация** из протестированных: ~250–265 ток/с на 5090; на RTX PRO 2000 с выгрузкой — ~51–57 ток/с,
   быстрее Qwen3.6 и Qwen4 в той же конфигурации (всего 4B активных параметров).
4. Хороший кандидат для чата, работы с документами и служебных задач на русском; не для агентного кода.

## Данные

- Aider: [`studies/subagent-eval-dec2026/results/gigachat-polyglot90.md`](../studies/subagent-eval-dec2026/results/gigachat-polyglot90.md)
- lm-eval: `studies/quant-eval-pro2000-dec2026/results/lm-eval/gigachat/`; скорость PRO 2000 — [`speed-pro2000.txt`](../studies/quant-eval-pro2000-dec2026/results/speed-pro2000.txt)
- Первая попытка lm-eval упала: lm-eval не смог загрузить токенизатор из-за `config.json` в его папке; повтор — с одним токенизатором.
