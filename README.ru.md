[English](README.md) | **Русский** | [中文](README.cn.md)

# mercurius-llama

Локальные языковые модели на самой машине: `llama-server` из [llama.cpp](https://github.com/ggml-org/llama.cpp) за
API OpenAI (Chat Completions с вызовами инструментов), так что ни один запрос не уходит с сервера. Необязательный
сервис [Меркурия](https://github.com/opencck/mercurius); годится и отдельно — любому клиенту API OpenAI.

## API

Все адреса, кроме `/health`, требуют `Authorization: Bearer <LLAMA_TOKEN>` — это адреса `llama-server`:

| Адрес | Ответ |
|---|---|
| `GET /health` | `200`, когда модель загружена, `503`, пока грузится |
| `POST /v1/chat/completions` | API OpenAI, поток и инструменты (`--jinja`: шаблон чата модели разбирает вызовы инструментов) |
| `GET /v1/models` | загруженная модель под своим именем |

## Настройки

| Переменная | По умолчанию | Что значит |
|---|---|---|
| `LLAMA_TOKEN` | — (обязательна, от 16 символов) | Токен доступа; без него сервис не запускается |
| `LLAMA_MODEL_URL` | Qwen3-4B-Instruct-2507, Q4_K_M (2,5 ГБ) | Адрес `https` файла `.gguf`, скачивается один раз в `/models` |
| `LLAMA_MODEL_SHA256` | sha256 модели по умолчанию | Сверяется после скачивания; пусто — не сверяется |
| `LLAMA_ALIAS` | имя файла без `.gguf` | Имя модели в API |
| `LLAMA_CTX` | `8192` | Окно в токенах; память растёт вместе с ним |
| `LLAMA_THREADS` | `4` | Потоки процессора |
| `LLAMA_PARALLEL` | `1` | Сколько запросов одновременно |

## Запуск

```bash
docker build -t mercurius-llama .
docker run -d -e LLAMA_TOKEN=$(openssl rand -hex 24) -v ./models:/models -p 127.0.0.1:8080:8080 mercurius-llama
```

В Меркурии это профиль compose `llama` (по умолчанию выключен): добавить `llama` в `COMPOSE_PROFILES` и задать
`LLAMA_TOKEN`; у агента появится провайдер `llamacpp:` (за вызов не платится — только память сервера).

Образ работает на процессоре. Модели 4B в Q4 с окном по умолчанию нужно около 3,5 ГБ памяти; модели больше, окну
шире или большему числу одновременных запросов — больше.

## Разработка

`sh tests/test_start.sh` проверяет скрипт запуска с подставным сервером; CI запускает ещё `shellcheck`.

## Лицензия

MIT
