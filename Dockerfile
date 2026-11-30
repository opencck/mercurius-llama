# Local models of the owner: llama.cpp's llama-server behind the OpenAI API (Chat Completions with tools), on this host.
# The model (a GGUF file) is downloaded once to /models; the API answers only with the key LLAMA_TOKEN.
# A module of the Mercurius agent: https://github.com/opencck/mercurius
# The version of llama.cpp is pinned: a newer one is taken with a check (BRIEF.md, «Обновление llama.cpp»).
FROM ghcr.io/ggml-org/llama.cpp:server-b12855
COPY --chmod=755 start.sh /start.sh
RUN useradd --system --uid 10070 --home /models llama && mkdir -p /models && chown llama /models
USER llama
EXPOSE 8080
VOLUME /models
# 503 while the model loads; the first start downloads it, so the start period covers a few gigabytes
HEALTHCHECK --interval=30s --timeout=5s --start-period=1800s --retries=3 \
    CMD ["curl", "-fs", "http://127.0.0.1:8080/health"]
ENTRYPOINT ["/start.sh"]
