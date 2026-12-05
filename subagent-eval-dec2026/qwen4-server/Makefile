# Qwen4-35B-A3B in llama.cpp (Docker). `make help` lists the targets; settings live in .env (`make env`).
SHELL := /bin/sh
COMPOSE := docker compose
-include .env
export

.PHONY: help env check build flags up down restart logs status test bench clean

help:          ## this list
	@grep -hE '^[a-z]+:.*## ' Makefile | awk -F':.*## ' '{printf "  make %-8s %s\n", $$1, $$2}'

env:           ## create .env from .env.example (keeps an existing one)
	@[ -f .env ] && echo ".env exists" || { cp .env.example .env && echo "created .env — review it"; }

check:         ## preflight: docker + GPU runtime, model files, key file, port, disk
	@command -v docker >/dev/null || { echo "docker missing"; exit 1; }
	@docker info --format '{{json .Runtimes}}' | grep -q nvidia && echo "nvidia runtime: ok" || echo "WARNING: no nvidia runtime in docker info (CDI may still work)"
	@[ -f "$(MODEL_DIR)/$(MODEL_FILE)" ] && echo "model: ok" || { echo "model missing: $(MODEL_DIR)/$(MODEL_FILE)"; exit 1; }
	@[ -z "$(MTP_FILE)" ] || [ -f "$(MODEL_DIR)/$(MTP_FILE)" ] && echo "mtp sidecar: ok" || echo "WARNING: MTP sidecar missing"
	@[ -s "$(API_KEY_FILE)" ] && echo "api key file: ok" || { echo "api key file missing: $(API_KEY_FILE)"; exit 1; }
	@! ss -ltn 2>/dev/null | grep -q ":$(HOST_PORT) " && echo "port $(HOST_PORT): free" || echo "WARNING: port $(HOST_PORT) is in use (DeepSeek or GigaChat running?)"
	@df -h "$(MODEL_DIR)" | tail -1

build:         ## build the image (llama.cpp $(LLAMA_CPP_TAG), CUDA arch $(CUDA_ARCH))
	$(COMPOSE) build

flags:         ## show this build's MTP / speculative-decoding options
	@docker run --rm --gpus all --entrypoint /opt/llama/llama-server qwen4-llamacpp:$(LLAMA_CPP_TAG) --help 2>&1 | grep -iE "mtp|draft|spec|nextn" || true

up: check      ## start the container (detached)
	$(COMPOSE) up -d
	@echo "loading… follow with: make logs"

down:          ## stop and remove the container
	$(COMPOSE) down

restart: down up ## restart with the current .env

logs:          ## follow the server log
	$(COMPOSE) logs -f --tail=100

status:        ## container state, health and GPU memory
	@docker ps -a --filter name=^qwen4$$ --format '{{.Names}}  {{.Status}}'
	@nvidia-smi --query-gpu=memory.used,memory.total,temperature.gpu --format=csv,noheader

test:          ## one short chat request through the API (key from API_KEY_FILE)
	@python3 -c "import json,urllib.request; k=open('$(API_KEY_FILE)').readline().strip(); \
r=urllib.request.Request('http://127.0.0.1:$(HOST_PORT)/v1/chat/completions', data=json.dumps({'model':'$(MODEL_ALIAS)','messages':[{'role':'user','content':'Write a Python one-liner that reverses a string.'}],'max_tokens':1024}).encode(), headers={'Content-Type':'application/json','Authorization':'Bearer '+k}); \
d=json.load(urllib.request.urlopen(r, timeout=600)); m=d['choices'][0]['message']; t=d.get('timings',{}); \
print(m.get('content','')[:400]); print('--- prompt %s tok, %s tok/s; answer %s tok, %s tok/s' % (t.get('prompt_n'), round(t.get('prompt_per_second',0)), t.get('predicted_n'), round(t.get('predicted_per_second',0))))"

clean:         ## remove the image (models and .env stay)
	-docker image rm qwen4-llamacpp:$(LLAMA_CPP_TAG)
