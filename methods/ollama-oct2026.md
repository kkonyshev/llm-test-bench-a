# Октябрьские тесты (Ollama) — архив

[← методика](README.md) · [архив](../archive/2026-10-ollama/)

Другая методика и движок (Ollama 0.40, RTX 5090 + 5070 Ti в Fedora, ~30 моделей); с текущими тестами напрямую не сравниваются.
Пока не гоняются.

- **Код** ([`coding-benchmark/`](../archive/2026-10-ollama/coding-benchmark/)): модель по
  [спецификации](../archive/2026-10-ollama/coding-benchmark/spec.md) пишет REST API таск-трекера одним файлом;
  результат проверяют **23 автотеста** pytest. Метрика — прошедшие тесты, время.
- **Рассуждение** ([`reasoning-benchmark/`](../archive/2026-10-ollama/reasoning-benchmark/)): **12 своих задач**
  ([список](../archive/2026-10-ollama/reasoning-benchmark/puzzles.md)) — математика, логика, вопросы с подвохом;
  точное совпадение ответа.
- **Агентная задача** ([`prism-runner/`](../archive/2026-10-ollama/prism-runner/)): в Open WebUI с терминалом модель
  должна собрать, сохранить и проверить игру на Three.js в одном файле; время, токены, поведение с инструментами, работает ли игра.

Итоги: [`CHAMPIONS.md`](../archive/2026-10-ollama/CHAMPIONS.md), полностью — [`RESULTS.md`](../archive/2026-10-ollama/RESULTS.md),
эффективность — [`EFFICIENCY.md`](../archive/2026-10-ollama/EFFICIENCY.md).
