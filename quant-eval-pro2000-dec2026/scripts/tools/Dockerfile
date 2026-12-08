# Eval tools for the quantization study. lm-evaluation-harness (numpy 2) and BFCL (pins numpy 1) live in separate envs.
FROM python:3.12-slim
RUN apt-get update && apt-get install -y --no-install-recommends git build-essential && rm -rf /var/lib/apt/lists/*
RUN pip install --no-cache-dir torch==2.9.1 --index-url https://download.pytorch.org/whl/cpu
RUN pip install --no-cache-dir "lm-eval[api,ifeval,ruler,math]" langdetect immutabledict nltk wonderwords tiktoken "numpy>=2"
RUN python -m venv /opt/bfcl && /opt/bfcl/bin/pip install --no-cache-dir torch --index-url https://download.pytorch.org/whl/cpu && /opt/bfcl/bin/pip install --no-cache-dir bfcl-eval
WORKDIR /work
