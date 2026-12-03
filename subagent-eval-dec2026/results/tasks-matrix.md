# Aider Polyglot-90: задача × модель

Коды: **1** — решено с 1-й попытки, **2** — со 2-й (после вывода упавших тестов), **x** — не решено, **.** — ещё не прогонялось. В скобках — минуты на задачу.

## Итог

| Прогон | Прогнано | С 1-й | Со 2-й | Минут на задачу (медиана) |
|---|---|---|---|---|
| Qwen3.8-Flash-Next NVFP4-GPTQ, t0 | 90 | 46 (51 %) | 84 (93 %) | 2.5 |
| GigaChat4-37B-A4B Q4_K_M, t0 | 90 | 6 (7 %) | 21 (23 %) | 1.1 |
| GigaChat4-37B-A4B Q4_K_M, t1.0 p0.95 | 90 | 6 (7 %) | 26 (29 %) | 1.1 |
| DeepSeek-V4.1-Flash IST-DAS 2.25bpw, t1.0 p0.95 | 90 | 38 (42 %) | 81 (90 %) | 3.3 |
| Qwen3.8-Flash-Next NVFP4-GPTQ, карточка | 90 | 47 (52 %) | 83 (92 %) | 4.0 |
| DeepSeek-V4.1-Flash IST-DAS 2.25bpw, t1.0 p0.95-256k | 1 | 1 (100 %) | 1 (100 %) | 33.4 |

## По задачам

| Язык | Задача | Qwen3.8-Flash-Next NVFP4-GPTQ, t0 | GigaChat4-37B-A4B Q4_K_M, t0 | GigaChat4-37B-A4B Q4_K_M, t1.0 p0.95 | DeepSeek-V4.1-Flash IST-DAS 2.25bpw, t1.0 p0.95 | Qwen3.8-Flash-Next NVFP4-GPTQ, карточка | DeepSeek-V4.1-Flash IST-DAS 2.25bpw, t1.0 p0.95-256k |
|---|---|---|---|---|---|---|---|
| cpp | all-your-base | x (25) | x (4) | x (0) | x (72) | x (31) | . |
| cpp | circular-buffer | 1 (21) | x (2) | x (1) | 2 (56) | 1 (21) | . |
| cpp | clock | 1 (13) | x (2) | x (1) | 2 (47) | 2 (29) | 1 (33) |
| cpp | crypto-square | 2 (32) | x (3) | x (1) | 1 (21) | 2 (23) | . |
| cpp | diamond | 2 (26) | x (0) | x (0) | 1 (18) | 1 (12) | . |
| cpp | dnd-character | 1 (1) | x (1) | x (0) | x (17) | 2 (11) | . |
| cpp | parallel-letter-frequency | 2 (24) | x (2) | x (2) | x (22) | x (40) | . |
| cpp | perfect-numbers | 1 (3) | x (0) | x (0) | 2 (5) | 1 (9) | . |
| cpp | phone-number | 2 (25) | x (2) | x (1) | 2 (19) | 2 (17) | . |
| cpp | queen-attack | 2 (30) | x (2) | x (2) | 1 (14) | 2 (37) | . |
| cpp | robot-name | 2 (17) | x (3) | x (0) | x (46) | 2 (34) | . |
| cpp | spiral-matrix | 2 (28) | x (0) | x (3) | 2 (33) | 2 (24) | . |
| cpp | sublist | 2 (17) | x (1) | x (4) | 2 (25) | 2 (29) | . |
| cpp | yacht | 2 (27) | x (1) | x (1) | 1 (43) | 2 (36) | . |
| cpp | zebra-puzzle | 1 (10) | x (3) | 1 (3) | 1 (23) | 1 (14) | . |
| go | bowling | 1 (4) | x (2) | x (1) | 2 (6) | 1 (6) | . |
| go | crypto-square | 1 (1) | x (1) | x (0) | 1 (4) | 1 (1) | . |
| go | dominoes | 1 (2) | x (2) | 2 (1) | 1 (1) | 1 (5) | . |
| go | hexadecimal | x (1) | x (1) | x (0) | x (11) | x (11) | . |
| go | kindergarten-garden | 1 (4) | x (1) | x (1) | 2 (3) | 1 (4) | . |
| go | ledger | 1 (4) | x (1) | 1 (1) | 1 (11) | 1 (5) | . |
| go | matrix | 2 (1) | x (0) | x (1) | 2 (2) | 2 (2) | . |
| go | paasio | 2 (3) | x (0) | x (1) | 2 (2) | 1 (2) | . |
| go | pig-latin | 1 (1) | 1 (1) | 2 (1) | 1 (3) | 1 (2) | . |
| go | pov | 1 (2) | 1 (2) | x (3) | 1 (1) | 1 (6) | . |
| go | trinary | x (1) | x (0) | x (1) | x (4) | 2 (3) | . |
| go | variable-length-quantity | 1 (1) | 2 (2) | 2 (2) | 1 (2) | 1 (3) | . |
| go | word-search | 2 (2) | x (0) | x (0) | 2 (3) | 2 (6) | . |
| go | wordy | 1 (4) | x (1) | 2 (3) | 1 (2) | 1 (2) | . |
| go | zebra-puzzle | 1 (2) | x (2) | x (2) | 2 (4) | 1 (4) | . |
| java | change | 1 (3) | x (1) | x (0) | 2 (1) | 1 (2) | . |
| java | circular-buffer | x (2) | x (1) | x (1) | 2 (2) | x (4) | . |
| java | dominoes | 1 (3) | x (2) | x (2) | 1 (2) | x (6) | . |
| java | food-chain | 2 (2) | x (1) | 2 (1) | 2 (3) | 2 (3) | . |
| java | kindergarten-garden | 1 (1) | x (0) | x (1) | 2 (2) | 1 (2) | . |
| java | phone-number | 2 (7) | x (1) | x (0) | 2 (2) | 2 (3) | . |
| java | poker | 1 (4) | x (2) | x (1) | 1 (3) | 1 (3) | . |
| java | pythagorean-triplet | 1 (2) | 2 (2) | x (3) | 1 (2) | 1 (3) | . |
| java | react | 1 (3) | x (4) | x (2) | 1 (6) | 1 (6) | . |
| java | satellite | x (1) | x (0) | x (0) | x (2) | x (5) | . |
| java | series | 2 (1) | x (0) | x (0) | 2 (1) | 2 (1) | . |
| java | simple-linked-list | 1 (2) | 2 (0) | x (1) | 2 (2) | 2 (5) | . |
| java | transpose | 1 (1) | x (1) | x (4) | 1 (3) | 1 (1) | . |
| java | two-bucket | 1 (2) | x (3) | x (2) | 1 (4) | 1 (11) | . |
| java | wordy | 2 (8) | x (1) | x (1) | 2 (3) | 2 (5) | . |
| javascript | bottle-song | 2 (1) | 2 (1) | x (2) | 2 (2) | 2 (4) | . |
| javascript | bowling | 2 (9) | x (2) | x (2) | 2 (5) | 2 (8) | . |
| javascript | grade-school | 2 (2) | x (0) | x (0) | 2 (1) | 2 (2) | . |
| javascript | house | 2 (1) | x (1) | x (1) | 2 (3) | 2 (2) | . |
| javascript | ledger | 1 (3) | x (1) | 1 (2) | 1 (3) | 1 (5) | . |
| javascript | list-ops | 2 (8) | x (2) | x (2) | 2 (4) | 2 (11) | . |
| javascript | parallel-letter-frequency | 1 (5) | 2 (1) | 2 (0) | 2 (2) | 1 (5) | . |
| javascript | phone-number | 2 (1) | 2 (0) | x (1) | 2 (2) | 2 (2) | . |
| javascript | poker | 1 (1) | x (1) | x (1) | 1 (2) | 1 (2) | . |
| javascript | rational-numbers | 2 (6) | x (1) | x (1) | 2 (3) | 2 (6) | . |
| javascript | rectangles | 1 (1) | x (3) | x (2) | 1 (2) | 1 (2) | . |
| javascript | state-of-tic-tac-toe | 2 (4) | x (4) | x (3) | 2 (3) | 2 (6) | . |
| javascript | triangle | 1 (1) | 2 (0) | 2 (1) | 2 (1) | 1 (1) | . |
| javascript | twelve-days | 2 (1) | x (1) | x (1) | 2 (2) | 2 (2) | . |
| javascript | zebra-puzzle | 1 (2) | x (1) | x (1) | 1 (4) | 1 (3) | . |
| python | affine-cipher | 2 (1) | 2 (1) | 2 (2) | 1 (2) | 1 (1) | . |
| python | bottle-song | 1 (0) | x (1) | 2 (1) | 2 (1) | 1 (1) | . |
| python | connect | 1 (4) | 2 (2) | 2 (1) | 1 (2) | 1 (4) | . |
| python | dominoes | 2 (2) | x (0) | 1 (1) | 1 (4) | 2 (3) | . |
| python | forth | 2 (4) | x (2) | x (3) | 2 (5) | 2 (5) | . |
| python | grep | 2 (2) | x (1) | 2 (0) | 2 (4) | 2 (2) | . |
| python | list-ops | 2 (5) | x (2) | 2 (1) | 2 (1) | 2 (2) | . |
| python | pig-latin | 1 (1) | 1 (1) | 2 (2) | 1 (4) | 1 (4) | . |
| python | proverb | 2 (0) | x (0) | 2 (0) | 1 (1) | 2 (1) | . |
| python | react | 2 (6) | x (3) | x (1) | 2 (6) | 2 (7) | . |
| python | sgf-parsing | 1 (6) | x (4) | x (3) | 2 (5) | 1 (6) | . |
| python | tree-building | 2 (2) | x (1) | 2 (1) | 2 (3) | 2 (4) | . |
| python | two-bucket | 1 (6) | 2 (1) | 2 (1) | 1 (5) | 1 (6) | . |
| python | zebra-puzzle | 1 (2) | 2 (1) | 2 (2) | 2 (6) | 1 (3) | . |
| python | zipper | 1 (1) | 2 (2) | x (2) | 2 (3) | 1 (5) | . |
| rust | alphametics | 2 (7) | x (1) | x (1) | x (14) | 2 (7) | . |
| rust | decimal | 2 (11) | x (3) | x (3) | 1 (9) | 1 (5) | . |
| rust | doubly-linked-list | 2 (12) | x (6) | x (2) | 1 (9) | x (31) | . |
| rust | gigasecond | 1 (0) | 1 (0) | x (0) | 1 (0) | 1 (1) | . |
| rust | grep | 1 (2) | 1 (1) | x (1) | 1 (2) | 1 (2) | . |
| rust | macros | 1 (0) | 2 (0) | 2 (0) | 2 (1) | 2 (2) | . |
| rust | parallel-letter-frequency | 1 (2) | x (0) | x (1) | 1 (1) | 1 (2) | . |
| rust | pig-latin | 1 (1) | 2 (2) | 1 (1) | 1 (4) | 1 (2) | . |
| rust | poker | 1 (2) | x (2) | x (3) | 2 (7) | 1 (3) | . |
| rust | react | 2 (10) | x (4) | x (5) | 2 (10) | 2 (16) | . |
| rust | simple-cipher | 2 (5) | 2 (1) | x (1) | 1 (3) | 1 (4) | . |
| rust | variable-length-quantity | 1 (2) | x (1) | 2 (1) | 1 (2) | 1 (1) | . |
| rust | word-count | 1 (4) | x (1) | 1 (1) | 1 (1) | 1 (1) | . |
| rust | wordy | 1 (4) | 1 (1) | 2 (1) | 1 (3) | 1 (4) | . |
| rust | xorcism | x (8) | x (3) | x (1) | x (9) | 1 (6) | . |
