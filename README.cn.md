[English](README.md) | [Русский](README.ru.md) | **中文**

# mercurius-llama

> 本文由模型翻译，尚未经人工审校；如有出入，以英文版为准。

在本机运行的本地语言模型：[llama.cpp](https://github.com/ggml-org/llama.cpp) 的 `llama-server`，提供 OpenAI API
（支持工具调用的 Chat Completions），请求不会离开服务器。它是 [Mercurius](https://github.com/opencck/mercurius)
的可选服务，也可以单独供任何 OpenAI API 客户端使用。

## API

除 `/health` 外，所有路径都需要 `Authorization: Bearer <LLAMA_TOKEN>`——即 `llama-server` 的路径：

| 路径 | 响应 |
|---|---|
| `GET /health` | 模型加载完成后返回 `200`，加载中返回 `503` |
| `POST /v1/chat/completions` | OpenAI API，支持流式和工具（`--jinja`：由模型的聊天模板解析工具调用） |
| `GET /v1/models` | 已加载的模型及其名称 |

## 设置

| 变量 | 默认值 | 含义 |
|---|---|---|
| `LLAMA_TOKEN` | —（必填，至少 16 个字符） | API 密钥；没有它服务不会启动 |
| `LLAMA_MODEL_URL` | Qwen3-4B-Instruct-2507，Q4_K_M（2.5 GB） | `.gguf` 文件的 `https` 地址，只下载一次到 `/models` |
| `LLAMA_MODEL_SHA256` | 默认模型的 sha256 | 下载后校验；留空——不校验 |
| `LLAMA_ALIAS` | 去掉 `.gguf` 的文件名 | API 中的模型名称 |
| `LLAMA_CTX` | `8192` | 上下文窗口（token）；内存随之增长 |
| `LLAMA_THREADS` | `4` | CPU 线程数 |
| `LLAMA_PARALLEL` | `1` | 同时处理的请求数 |

## 运行

```bash
docker build -t mercurius-llama .
docker run -d -e LLAMA_TOKEN=$(openssl rand -hex 24) -v ./models:/models -p 127.0.0.1:8080:8080 mercurius-llama
```

在 Mercurius 中它是 compose 配置 `llama`（默认关闭）：把 `llama` 加入 `COMPOSE_PROFILES` 并设置 `LLAMA_TOKEN`，
智能体就会有提供商 `llamacpp:`（不按调用计费，只占用服务器内存）。

镜像仅使用 CPU。Q4 量化的 4B 模型在默认窗口下约需 3.5 GB 内存；更大的模型、更宽的窗口或更多并发请求需要更多内存。

## 开发

`sh tests/test_start.sh` 用替身服务器检查启动脚本；CI 还会运行 `shellcheck`。

## 许可证

MIT
