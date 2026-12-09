**English** | [Русский](README.ru.md) | [中文](README.cn.md)

# mercurius-llama

Local language models on the machine itself: [llama.cpp](https://github.com/ggml-org/llama.cpp)'s `llama-server`
behind the OpenAI API (Chat Completions with tool calls), so no request leaves the host. It is an optional service of
[Mercurius](https://github.com/opencck/mercurius) and can be used on its own by any client of the OpenAI API.

## API

Every route except `/health` needs `Authorization: Bearer <LLAMA_TOKEN>` — the routes of `llama-server`:

| Route | Answer |
|---|---|
| `GET /health` | `200` once the model is loaded, `503` while it loads |
| `POST /v1/chat/completions` | the OpenAI API, streaming and tools (`--jinja`: the chat template of the model parses tool calls) |
| `GET /v1/models` | the loaded model under its alias |

## Settings

| Variable | Default | Meaning |
|---|---|---|
| `LLAMA_TOKEN` | — (required, 16+ characters) | The key of the API; the service does not start without it |
| `LLAMA_MODEL_URL` | Qwen3-4B-Instruct-2507, Q4_K_M (2.5 GB) | An `https` address of a `.gguf` file, downloaded once into `/models` |
| `LLAMA_MODEL_SHA256` | the sha256 of the default model | Checked after the download; empty — not checked |
| `LLAMA_ALIAS` | the file name without `.gguf` | The name of the model in the API |
| `LLAMA_CTX` | `8192` | The window in tokens; memory grows with it |
| `LLAMA_THREADS` | `4` | CPU threads |
| `LLAMA_PARALLEL` | `1` | Requests served at once |

## Run

```bash
docker build -t mercurius-llama .
docker run -d -e LLAMA_TOKEN=$(openssl rand -hex 24) -v ./models:/models -p 127.0.0.1:8080:8080 mercurius-llama
```

In Mercurius it is the compose profile `llama` (off by default): add `llama` to `COMPOSE_PROFILES` and set
`LLAMA_TOKEN`; the agent then has the provider `llamacpp:` (paid by nothing but the memory of the host).

The image is CPU-only. A 4B model at Q4 needs about 3.5 GB of memory with the default window; a bigger model, a
bigger window or more parallel requests need more.

## Development

`sh tests/test_start.sh` checks the start script with a stand-in server; CI also runs `shellcheck`.

## License

MIT
