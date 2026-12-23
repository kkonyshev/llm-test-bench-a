# Исследования (исходные отчёты и данные)

[← главная](../README.md)

Полные отчёты в том виде, как они писались по ходу работы, с сырыми данными и скриптами. Сводные выводы — на страницах
[моделей](../models/) и [карт](../hardware/).

| Папка | Даты | Что |
|---|---|---|
| [`engine-bench-maya/`](engine-bench-maya/) | октябрь — ноябрь | движок Maya: DeepSeek и GLM-5.3-Flash на одной и двух картах, контекст, скорость памяти, PCIe (англ.) |
| [`engine-bench-strata-nov2026/`](engine-bench-strata-nov2026/) | 2–19 ноября | Strata против Maya на DeepSeek; кванты Qwen3.8-Flash-Next; P620 против Fedora |
| [`engine-bench-strata-pcie-nov2026/`](engine-bench-strata-pcie-nov2026/) | 25 ноября — декабрь | Strata на P620 (5090) и Fedora (5070 Ti, Gen 5 x8 / x16); скорость под нагрузкой Aider; RTX PRO 2000 |
| [`subagent-eval-dec2026/`](subagent-eval-dec2026/) | 2–7 декабря | Aider Polyglot-90 для ~12 моделей — выбор суб-агентов для кода |
| [`quant-eval-pro2000-dec2026/`](quant-eval-pro2000-dec2026/) | 7–12 декабря | форматы квантования Qwen3.5-9B; Inkling-2-Mini и BerryLM-OS; скорость RTX PRO 2000 |
| [`basalt-t5810-dec2026/`](basalt-t5810-dec2026/) | 16 декабря | Qwen4-35B-A3B NVFP4 на движке basalt (RTX PRO 2000 в Dell T5810): один поток и параллельные запросы, 6 режимов, контекст до 56K |
| [`basalt-bot1-2gpu-dec2026/`](basalt-bot1-2gpu-dec2026/) | 22 декабря | basalt на двух RTX PRO 2000 в той же машине (bot1): E5-2680 v4, 32 ГБ, `split` 4 × 48K, затем `peer`, 8 слотов, 0.10.0 и одна карта |
| [`muse-glimmer-bot1-dec2026/`](muse-glimmer-bot1-dec2026/) | 22–23 декабря | Muse Glimmer 1.5 30B NVFP4 на basalt 0.10.0, две RTX PRO 2000: качество, RULER, Aider-90, скорость |
| [`strata-pro4000-fedora-dec2026/`](strata-pro4000-fedora-dec2026/) | 23 декабря | Qwen3.8-Flash-Next NVFP4-GPTQ на RTX PRO 4000 в основном слоте Fedora: скорость против 5070 Ti в тот же день |
