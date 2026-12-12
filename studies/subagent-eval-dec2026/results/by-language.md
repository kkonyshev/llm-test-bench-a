# Aider Polyglot-90: по языкам

Для каждого прогона и языка: решено со 2-й (с 1-й) из прогнанных; медиана минут на задачу; медиана токенов на задачу (прочитано / сгенерировано); токены на одну решённую задачу (все токены языка / решённые).

## Сводка: решено со 2-й попытки по языкам

Полные прогоны (90 задач, по 15 на язык); жирным — лучший результат по языку. Ниже — частичные прогоны.

| Модель, квантование, генерация | C++ | Go | Java | JavaScript | Python | Rust | Всего |
|---|---|---|---|---|---|---|---|
| Qwen3.8-Flash-Next NVFP4-GPTQ, t 0 | **14/15** | 13/15 | 13/15 | **15/15** | **15/15** | 14/15 | **84** |
| Qwen3.8-Flash-Next NVFP4-GPTQ, t 1.0, top_p 0.95, top_k 20 | 13/15 | **14/15** | 12/15 | **15/15** | **15/15** | 14/15 | **83** |
| DeepSeek-V4.1-Flash IST-DAS 2.25bpw, t 1.0, top_p 0.95 | 11/15 | 13/15 | **14/15** | **15/15** | **15/15** | 13/15 | **81** |
| Qwen3.8-Flash-Next IQ3_S, t 1.0, top_p 0.95, top_k 20 | 12/15 | 13/15 | 12/15 | 13/15 | 14/15 | **15/15** | **79** |
| Hy4-Flash SQ-128 (Strata), t 0.9, top_p 1.0 (карточка) | 10/15 | 12/15 | 11/15 | 10/15 | 13/15 | 11/15 | **67** |
| Qwen3.6-35B-A3B Q8_0, t 1.0, top_p 0.95, top_k 20, presence 1.5 | 12/15 | 9/15 | 10/15 | 13/15 | 10/15 | 9/15 | **63** |
| Qwen4-35B-A3B Q4_K_M + MTP (llama.cpp), t 1.0, top_p 0.95, top_k 20, min_p 0 | 9/15 | 10/15 | 10/15 | 12/15 | 10/15 | 9/15 | **60** |
| Qwen4-35B-A3B .strata Balanced + PLE Q8 + MTP (Strata, RTX 5090), t 1.0, top_p 0.95, top_k 20 (карточка), effort high | 10/15 | 9/15 | 9/15 | 10/15 | 12/15 | 7/15 | **57** |
| Inkling-2-Mini UD-Q4_K_XL, t ≈ 1.0 (умолчание Strata) | 5/15 | 8/15 | 8/15 | 7/15 | 11/15 | 7/15 | **46** |
| GigaChat4-37B-A4B Q4_K_M, t 1.0, top_p 0.95 | 1/15 | 5/15 | 1/15 | 3/15 | 11/15 | 5/15 | **26** |
| GigaChat4-37B-A4B Q4_K_M, t 0 | 0/15 | 3/15 | 2/15 | 4/15 | 6/15 | 6/15 | **21** |

Частичные прогоны:

| Модель, квантование, генерация | C++ | Go | Java | JavaScript | Python | Rust | Всего |
|---|---|---|---|---|---|---|---|
| Qwen4-35B-A3B .strata Compact + PLE Q8 + MTP (Strata, RTX PRO 2000), остановлен на 31/90, t 1.0, top_p 0.95, top_k 20 (карточка), effort high | 4/8 | 1/4 | 1/5 | 1/4 | 3/6 | 1/4 | 11 из 31 |
| Qwen4-35B-A3B .strata Balanced + PLE Q8 (Strata, RTX 5070 Ti), t 1.0, top_p 0.95, top_k 20 (карточка), effort high, остановлен на 10/90 | — | 2/3 | 2/3 | 1/2 | — | 1/2 | 6 из 10 |
| DeepSeek-V4.1-Flash IST-DAS 2.25bpw, t 1.0, top_p 0.95, лимит ответа 256K (только задачи, упёршиеся в 32K) | 1/1 | — | — | — | — | — | 1 из 1 |

## C++

| Модель, квантование, генерация | Решено со 2-й (с 1-й) | Медиана, мин/задача | Токенов на задачу (медиана): прочитано / сгенерировано | На решённую: прочитано / сгенерировано |
|---|---|---|---|---|
| Qwen3.8-Flash-Next NVFP4-GPTQ, t 0 | **14 / 15** (5) | 23.9 | 43.9K / 104.0K | 92K / 102K |
| Qwen3.8-Flash-Next NVFP4-GPTQ, t 1.0, top_p 0.95, top_k 20 | **13 / 15** (4) | 24.1 | 40.7K / 89.5K | 105K / 109K |
| DeepSeek-V4.1-Flash IST-DAS 2.25bpw, t 1.0, top_p 0.95 | **11 / 15** (5) | 23.4 | 26.3K / 58.7K | 145K / 92K |
| Qwen3.8-Flash-Next IQ3_S, t 1.0, top_p 0.95, top_k 20 | **12 / 15** (3) | 19.8 | 49.1K / 99.7K | 80K / 126K |
| Hy4-Flash SQ-128 (Strata), t 0.9, top_p 1.0 (карточка) | **10 / 15** (7) | 37.6 | 14.1K / 18.4K | 98K / 33K |
| Qwen3.6-35B-A3B Q8_0, t 1.0, top_p 0.95, top_k 20, presence 1.5 | **12 / 15** (4) | 12.0 | 19.3K / 24.0K | 31K / 37K |
| Qwen4-35B-A3B Q4_K_M + MTP (llama.cpp), t 1.0, top_p 0.95, top_k 20, min_p 0 | **9 / 15** (4) | 1.0 | 15.4K / 10.3K | 31K / 19K |
| Qwen4-35B-A3B .strata Balanced + PLE Q8 + MTP (Strata, RTX 5090), t 1.0, top_p 0.95, top_k 20 (карточка), effort high | **10 / 15** (4) | 0.9 | 17.6K / 10.8K | 34K / 18K |
| Inkling-2-Mini UD-Q4_K_XL, t ≈ 1.0 (умолчание Strata) | **5 / 15** (0) | 1.4 | 23.8K / 3.2K | 74K / 12K |
| GigaChat4-37B-A4B Q4_K_M, t 1.0, top_p 0.95 | **1 / 15** (1) | 0.9 | 13.4K / 12.3K | 326K / 250K |
| GigaChat4-37B-A4B Q4_K_M, t 0 | **0 / 15** (0) | 1.9 | 19.7K / 17.5K | — (не решено) |
| Qwen4-35B-A3B .strata Compact + PLE Q8 + MTP (Strata, RTX PRO 2000), остановлен на 31/90, t 1.0, top_p 0.95, top_k 20 (карточка), effort high | **4 / 8** (0) | 2.6 | 24.4K / 9.7K | 54K / 48K |
| DeepSeek-V4.1-Flash IST-DAS 2.25bpw, t 1.0, top_p 0.95, лимит ответа 256K (только задачи, упёршиеся в 32K) | **1 / 1** (1) | 33.4 | 13.9K / 102.2K | 14K / 102K |

## Go

| Модель, квантование, генерация | Решено со 2-й (с 1-й) | Медиана, мин/задача | Токенов на задачу (медиана): прочитано / сгенерировано | На решённую: прочитано / сгенерировано |
|---|---|---|---|---|
| Qwen3.8-Flash-Next NVFP4-GPTQ, t 0 | **13 / 15** (10) | 2.1 | 2.8K / 9.3K | 5K / 12K |
| Qwen3.8-Flash-Next NVFP4-GPTQ, t 1.0, top_p 0.95, top_k 20 | **14 / 15** (11) | 3.5 | 2.8K / 14.7K | 4K / 18K |
| DeepSeek-V4.1-Flash IST-DAS 2.25bpw, t 1.0, top_p 0.95 | **13 / 15** (7) | 3.0 | 4.9K / 5.6K | 6K / 10K |
| Qwen3.8-Flash-Next IQ3_S, t 1.0, top_p 0.95, top_k 20 | **13 / 15** (11) | 2.6 | 2.8K / 13.2K | 4K / 17K |
| Hy4-Flash SQ-128 (Strata), t 0.9, top_p 1.0 (карточка) | **12 / 15** (6) | 11.7 | 5.3K / 6.8K | 7K / 8K |
| Qwen3.6-35B-A3B Q8_0, t 1.0, top_p 0.95, top_k 20, presence 1.5 | **9 / 15** (4) | 5.5 | 6.1K / 11.9K | 11K / 26K |
| Qwen4-35B-A3B Q4_K_M + MTP (llama.cpp), t 1.0, top_p 0.95, top_k 20, min_p 0 | **10 / 15** (4) | 0.7 | 7.1K / 8.4K | 11K / 18K |
| Qwen4-35B-A3B .strata Balanced + PLE Q8 + MTP (Strata, RTX 5090), t 1.0, top_p 0.95, top_k 20 (карточка), effort high | **9 / 15** (4) | 0.9 | 6.5K / 12.0K | 11K / 21K |
| Inkling-2-Mini UD-Q4_K_XL, t ≈ 1.0 (умолчание Strata) | **8 / 15** (4) | 0.8 | 6.5K / 2.7K | 16K / 8K |
| GigaChat4-37B-A4B Q4_K_M, t 1.0, top_p 0.95 | **5 / 15** (1) | 1.0 | 6.2K / 10.9K | 20K / 45K |
| GigaChat4-37B-A4B Q4_K_M, t 0 | **3 / 15** (2) | 0.9 | 5.5K / 9.2K | 27K / 69K |
| Qwen4-35B-A3B .strata Compact + PLE Q8 + MTP (Strata, RTX PRO 2000), остановлен на 31/90, t 1.0, top_p 0.95, top_k 20 (карточка), effort high | **1 / 4** (0) | 10.3 | 9.3K / 34.7K | 40K / 125K |
| Qwen4-35B-A3B .strata Balanced + PLE Q8 (Strata, RTX 5070 Ti), t 1.0, top_p 0.95, top_k 20 (карточка), effort high, остановлен на 10/90 | **2 / 3** (1) | 4.0 | 2.6K / 6.6K | 6K / 9K |

## Java

| Модель, квантование, генерация | Решено со 2-й (с 1-й) | Медиана, мин/задача | Токенов на задачу (медиана): прочитано / сгенерировано | На решённую: прочитано / сгенерировано |
|---|---|---|---|---|
| Qwen3.8-Flash-Next NVFP4-GPTQ, t 0 | **13 / 15** (9) | 2.4 | 2.7K / 10.5K | 9K / 17K |
| Qwen3.8-Flash-Next NVFP4-GPTQ, t 1.0, top_p 0.95, top_k 20 | **12 / 15** (7) | 3.4 | 6.3K / 15.2K | 11K / 21K |
| DeepSeek-V4.1-Flash IST-DAS 2.25bpw, t 1.0, top_p 0.95 | **14 / 15** (6) | 2.4 | 6.2K / 4.3K | 11K / 6K |
| Qwen3.8-Flash-Next IQ3_S, t 1.0, top_p 0.95, top_k 20 | **12 / 15** (7) | 3.4 | 6.1K / 16.2K | 11K / 20K |
| Hy4-Flash SQ-128 (Strata), t 0.9, top_p 1.0 (карточка) | **11 / 15** (6) | 15.5 | 5.8K / 7.2K | 14K / 12K |
| Qwen3.6-35B-A3B Q8_0, t 1.0, top_p 0.95, top_k 20, presence 1.5 | **10 / 15** (5) | 4.3 | 6.4K / 9.4K | 14K / 16K |
| Qwen4-35B-A3B Q4_K_M + MTP (llama.cpp), t 1.0, top_p 0.95, top_k 20, min_p 0 | **10 / 15** (4) | 0.5 | 8.5K / 4.7K | 16K / 12K |
| Qwen4-35B-A3B .strata Balanced + PLE Q8 + MTP (Strata, RTX 5090), t 1.0, top_p 0.95, top_k 20 (карточка), effort high | **9 / 15** (1) | 0.6 | 8.4K / 7.1K | 24K / 19K |
| Inkling-2-Mini UD-Q4_K_XL, t ≈ 1.0 (умолчание Strata) | **8 / 15** (2) | 0.9 | 7.7K / 2.9K | 20K / 6K |
| GigaChat4-37B-A4B Q4_K_M, t 1.0, top_p 0.95 | **1 / 15** (0) | 1.2 | 7.9K / 11.8K | 129K / 199K |
| GigaChat4-37B-A4B Q4_K_M, t 0 | **2 / 15** (0) | 1.0 | 7.1K / 11.9K | 68K / 141K |
| Qwen4-35B-A3B .strata Compact + PLE Q8 + MTP (Strata, RTX PRO 2000), остановлен на 31/90, t 1.0, top_p 0.95, top_k 20 (карточка), effort high | **1 / 5** (0) | 0.8 | 7.0K / 3.0K | 40K / 42K |
| Qwen4-35B-A3B .strata Balanced + PLE Q8 (Strata, RTX 5070 Ti), t 1.0, top_p 0.95, top_k 20 (карточка), effort high, остановлен на 10/90 | **2 / 3** (0) | 3.2 | 12.4K / 3.6K | 15K / 23K |

## JavaScript

| Модель, квантование, генерация | Решено со 2-й (с 1-й) | Медиана, мин/задача | Токенов на задачу (медиана): прочитано / сгенерировано | На решённую: прочитано / сгенерировано |
|---|---|---|---|---|
| Qwen3.8-Flash-Next NVFP4-GPTQ, t 0 | **15 / 15** (6) | 1.5 | 6.2K / 6.0K | 7K / 14K |
| Qwen3.8-Flash-Next NVFP4-GPTQ, t 1.0, top_p 0.95, top_k 20 | **15 / 15** (6) | 3.0 | 6.3K / 12.9K | 7K / 16K |
| DeepSeek-V4.1-Flash IST-DAS 2.25bpw, t 1.0, top_p 0.95 | **15 / 15** (4) | 2.2 | 7.6K / 4.4K | 7K / 6K |
| Qwen3.8-Flash-Next IQ3_S, t 1.0, top_p 0.95, top_k 20 | **13 / 15** (6) | 2.6 | 7.8K / 14.6K | 8K / 22K |
| Hy4-Flash SQ-128 (Strata), t 0.9, top_p 1.0 (карточка) | **10 / 15** (1) | 13.7 | 7.5K / 5.6K | 12K / 10K |
| Qwen3.6-35B-A3B Q8_0, t 1.0, top_p 0.95, top_k 20, presence 1.5 | **13 / 15** (6) | 4.0 | 7.5K / 8.5K | 8K / 12K |
| Qwen4-35B-A3B Q4_K_M + MTP (llama.cpp), t 1.0, top_p 0.95, top_k 20, min_p 0 | **12 / 15** (4) | 1.1 | 8.6K / 12.8K | 10K / 17K |
| Qwen4-35B-A3B .strata Balanced + PLE Q8 + MTP (Strata, RTX 5090), t 1.0, top_p 0.95, top_k 20 (карточка), effort high | **10 / 15** (3) | 1.1 | 9.2K / 15.4K | 14K / 20K |
| Inkling-2-Mini UD-Q4_K_XL, t ≈ 1.0 (умолчание Strata) | **7 / 15** (2) | 0.8 | 8.3K / 2.7K | 22K / 8K |
| GigaChat4-37B-A4B Q4_K_M, t 1.0, top_p 0.95 | **3 / 15** (1) | 1.0 | 7.7K / 11.6K | 41K / 66K |
| GigaChat4-37B-A4B Q4_K_M, t 0 | **4 / 15** (0) | 0.7 | 8.2K / 9.7K | 32K / 66K |
| Qwen4-35B-A3B .strata Compact + PLE Q8 + MTP (Strata, RTX PRO 2000), остановлен на 31/90, t 1.0, top_p 0.95, top_k 20 (карточка), effort high | **1 / 4** (1) | 9.7 | 21.7K / 44.3K | 110K / 120K |
| Qwen4-35B-A3B .strata Balanced + PLE Q8 (Strata, RTX 5070 Ti), t 1.0, top_p 0.95, top_k 20 (карточка), effort high, остановлен на 10/90 | **1 / 2** (1) | 12.1 | 10.3K / 17.8K | 13K / 33K |

## Python

| Модель, квантование, генерация | Решено со 2-й (с 1-й) | Медиана, мин/задача | Токенов на задачу (медиана): прочитано / сгенерировано | На решённую: прочитано / сгенерировано |
|---|---|---|---|---|
| Qwen3.8-Flash-Next NVFP4-GPTQ, t 0 | **15 / 15** (7) | 2.2 | 6.3K / 9.4K | 6K / 13K |
| Qwen3.8-Flash-Next NVFP4-GPTQ, t 1.0, top_p 0.95, top_k 20 | **15 / 15** (8) | 3.8 | 3.5K / 15.9K | 6K / 14K |
| DeepSeek-V4.1-Flash IST-DAS 2.25bpw, t 1.0, top_p 0.95 | **15 / 15** (6) | 3.5 | 6.2K / 8.5K | 6K / 8K |
| Qwen3.8-Flash-Next IQ3_S, t 1.0, top_p 0.95, top_k 20 | **14 / 15** (5) | 3.4 | 6.8K / 16.8K | 7K / 18K |
| Hy4-Flash SQ-128 (Strata), t 0.9, top_p 1.0 (карточка) | **13 / 15** (6) | 10.5 | 6.1K / 3.7K | 7K / 6K |
| Qwen3.6-35B-A3B Q8_0, t 1.0, top_p 0.95, top_k 20, presence 1.5 | **10 / 15** (7) | 3.5 | 6.2K / 8.2K | 10K / 16K |
| Qwen4-35B-A3B Q4_K_M + MTP (llama.cpp), t 1.0, top_p 0.95, top_k 20, min_p 0 | **10 / 15** (3) | 1.0 | 8.7K / 10.5K | 14K / 18K |
| Qwen4-35B-A3B .strata Balanced + PLE Q8 + MTP (Strata, RTX 5090), t 1.0, top_p 0.95, top_k 20 (карточка), effort high | **12 / 15** (2) | 0.9 | 8.6K / 12.4K | 12K / 20K |
| Inkling-2-Mini UD-Q4_K_XL, t ≈ 1.0 (умолчание Strata) | **11 / 15** (2) | 1.0 | 9.4K / 3.5K | 14K / 5K |
| GigaChat4-37B-A4B Q4_K_M, t 1.0, top_p 0.95 | **11 / 15** (1) | 1.5 | 7.8K / 19.2K | 17K / 27K |
| GigaChat4-37B-A4B Q4_K_M, t 0 | **6 / 15** (1) | 1.3 | 7.9K / 12.3K | 33K / 46K |
| Qwen4-35B-A3B .strata Compact + PLE Q8 + MTP (Strata, RTX PRO 2000), остановлен на 31/90, t 1.0, top_p 0.95, top_k 20 (карточка), effort high | **3 / 6** (0) | 9.6 | 10.4K / 31.7K | 22K / 62K |

## Rust

| Модель, квантование, генерация | Решено со 2-й (с 1-й) | Медиана, мин/задача | Токенов на задачу (медиана): прочитано / сгенерировано | На решённую: прочитано / сгенерировано |
|---|---|---|---|---|
| Qwen3.8-Flash-Next NVFP4-GPTQ, t 0 | **14 / 15** (9) | 3.8 | 2.8K / 25.0K | 6K / 24K |
| Qwen3.8-Flash-Next NVFP4-GPTQ, t 1.0, top_p 0.95, top_k 20 | **14 / 15** (11) | 2.6 | 2.8K / 12.1K | 9K / 26K |
| DeepSeek-V4.1-Flash IST-DAS 2.25bpw, t 1.0, top_p 0.95 | **13 / 15** (10) | 3.4 | 3.0K / 9.8K | 6K / 16K |
| Qwen3.8-Flash-Next IQ3_S, t 1.0, top_p 0.95, top_k 20 | **15 / 15** (9) | 3.0 | 5.7K / 15.5K | 7K / 19K |
| Hy4-Flash SQ-128 (Strata), t 0.9, top_p 1.0 (карточка) | **11 / 15** (7) | 14.4 | 7.1K / 5.4K | 12K / 16K |
| Qwen3.6-35B-A3B Q8_0, t 1.0, top_p 0.95, top_k 20, presence 1.5 | **9 / 15** (4) | 5.0 | 6.9K / 10.4K | 13K / 24K |
| Qwen4-35B-A3B Q4_K_M + MTP (llama.cpp), t 1.0, top_p 0.95, top_k 20, min_p 0 | **9 / 15** (6) | 1.0 | 6.1K / 10.6K | 11K / 20K |
| Qwen4-35B-A3B .strata Balanced + PLE Q8 + MTP (Strata, RTX 5090), t 1.0, top_p 0.95, top_k 20 (карточка), effort high | **7 / 15** (5) | 0.9 | 7.6K / 11.2K | 17K / 30K |
| Inkling-2-Mini UD-Q4_K_XL, t ≈ 1.0 (умолчание Strata) | **7 / 15** (4) | 1.1 | 7.4K / 4.2K | 16K / 9K |
| GigaChat4-37B-A4B Q4_K_M, t 1.0, top_p 0.95 | **5 / 15** (2) | 1.1 | 6.8K / 16.6K | 51K / 53K |
| GigaChat4-37B-A4B Q4_K_M, t 0 | **6 / 15** (3) | 1.2 | 6.3K / 11.0K | 29K / 29K |
| Qwen4-35B-A3B .strata Compact + PLE Q8 + MTP (Strata, RTX PRO 2000), остановлен на 31/90, t 1.0, top_p 0.95, top_k 20 (карточка), effort high | **1 / 4** (0) | 8.1 | 12.9K / 27.1K | 54K / 122K |
| Qwen4-35B-A3B .strata Balanced + PLE Q8 (Strata, RTX 5070 Ti), t 1.0, top_p 0.95, top_k 20 (карточка), effort high, остановлен на 10/90 | **1 / 2** (0) | 16.4 | 9.7K / 25.5K | 18K / 38K |

