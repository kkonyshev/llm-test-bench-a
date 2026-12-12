# syntax=docker/dockerfile:1
#
# llama.cpp + Qwen4-35B-A3B with CUDA, built from scratch (same layout as gigachat4-server).
#
# Qwen4 (`qwen4_moe`: 256 experts, per-layer n-gram (PLE) table, MTP sidecar) is in llama.cpp since
# PR #33626 (merged 2026-12-03). We pin a release tag that contains it instead of tracking master.
#
# The model weights are NOT baked into this image: the GGUF files are mounted read-only at runtime
# (MODEL_DIR in .env).

ARG CUDA_VERSION=13.1.0
ARG BASE_OS=ubuntu24.04

# ---------------------------------------------------------------------------
# Stage 1 — build
# ---------------------------------------------------------------------------
FROM nvidia/cuda:${CUDA_VERSION}-devel-${BASE_OS} AS builder

# BerryLM support: ggml-org/llama.cpp PR #30234 (not merged), head commit of 2026-11-19
ARG LLAMA_CPP_REPO=https://github.com/itwastony/llama.cpp.git
# first release tags with qwen4_moe: b12977+ (PR #33626, merge 74e7f446)
ARG LLAMA_CPP_TAG=661b5da1774e4f568724b324fb75a2d1c9427809
# 120 = Blackwell (RTX 5090). cmake auto-promotes it to 120a.
ARG CUDA_ARCH=120
ARG BUILD_PARALLEL=8

RUN apt-get update && apt-get install -y --no-install-recommends \
        git ca-certificates cmake build-essential libcurl4-openssl-dev \
    && rm -rf /var/lib/apt/lists/*

# A build container has no real driver: link against the CUDA stub as libcuda.so(.1), exactly as in
# gigachat4-server (see its Dockerfile for the two link failures this avoids). The real libcuda.so.1
# is injected at runtime by nvidia-container-toolkit.
RUN STUB=/usr/local/cuda/lib64/stubs/libcuda.so; \
    ln -sf "$STUB" /usr/local/cuda/lib64/libcuda.so; \
    ln -sf "$STUB" /usr/lib/x86_64-linux-gnu/libcuda.so; \
    ln -sf "$STUB" /usr/lib/x86_64-linux-gnu/libcuda.so.1; \
    ldconfig

WORKDIR /src
RUN git clone --filter=blob:none ${LLAMA_CPP_REPO} llama.cpp \
    && cd llama.cpp && git checkout ${LLAMA_CPP_TAG} && git log --oneline -1

WORKDIR /src/llama.cpp
RUN cmake -S . -B build \
        -DCMAKE_BUILD_TYPE=Release \
        -DGGML_CUDA=ON \
        -DCMAKE_CUDA_ARCHITECTURES=${CUDA_ARCH} \
        -DLLAMA_CURL=ON \
        -DLLAMA_USE_PREBUILT_UI=OFF \
    && cmake --build build --config Release --parallel ${BUILD_PARALLEL} \
        --target llama-server
# collect cuBLAS wherever this CUDA image keeps it (the lib64 path moved in newer 13.1 images)
RUN mkdir -p /out/cublas && find / -xdev \( -name 'libcublas.so.13*' -o -name 'libcublasLt.so.13*' \) -exec cp -a {} /out/cublas/ \; \
    && ls -la /out/cublas && test -n "$(ls /out/cublas)"

# ---------------------------------------------------------------------------
# Stage 2 — runtime (slim; no toolchain, no sources)
# ---------------------------------------------------------------------------
FROM nvidia/cuda:${CUDA_VERSION}-runtime-${BASE_OS} AS runtime

RUN apt-get update && apt-get install -y --no-install-recommends \
        libgomp1 libcurl4 zlib1g libzstd1 ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*

COPY --from=builder /src/llama.cpp/build/bin/ /opt/llama/
# the -runtime CUDA image has cudart but not cuBLAS, which ggml-cuda needs
COPY --from=builder /out/cublas/ /usr/local/lib/

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh && ldconfig

ENV LD_LIBRARY_PATH=/opt/llama:/usr/local/lib
ENV MODEL_DIR=/models \
    PORT=8080

# Fail the build, not the container, if a library is missing (libcuda.so.1 comes from the driver at runtime).
RUN test -x /opt/llama/llama-server; \
    missing=$(ldd /opt/llama/llama-server | awk '/not found/{print $1}' | grep -v '^libcuda\.so' || true); \
    if [ -n "$missing" ]; then echo "ERROR: unresolved libraries: $missing" >&2; exit 1; fi; \
    echo "runtime libs OK"

EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=10s --start-period=300s --retries=3 \
    CMD curl -fsS "http://127.0.0.1:${PORT}/health" || exit 1

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
