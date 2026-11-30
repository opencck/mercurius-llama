#!/bin/sh
# The start of the service: the model is downloaded once into /models (checked by its sha256 when given), then
# llama-server answers the OpenAI API with the key LLAMA_TOKEN. Nothing starts without the token.
# A module of the Mercurius agent: https://github.com/opencck/mercurius
set -eu

SERVER="${LLAMA_SERVER:-/app/llama-server}"
MODELS="${LLAMA_MODELS_DIR:-/models}"
URL="${LLAMA_MODEL_URL:-https://huggingface.co/unsloth/Qwen3-4B-Instruct-2507-GGUF/resolve/main/Qwen3-4B-Instruct-2507-Q4_K_M.gguf}"
SHA="${LLAMA_MODEL_SHA256-3605803b982cb64aead44f6c1b2ae36e3acdb41d8e46c8a94c6533bc4c67e597}"
CTX="${LLAMA_CTX:-8192}"
THREADS="${LLAMA_THREADS:-4}"
PARALLEL="${LLAMA_PARALLEL:-1}"

fail() {
    echo "llama: $*" >&2
    exit 1
}

TOKEN="${LLAMA_TOKEN:-}"
[ "${#TOKEN}" -ge 16 ] || fail "LLAMA_TOKEN of at least 16 characters is needed: the API is not open without it"

# The address must be HTTPS and name a .gguf file: the name of the file comes from it.
case "$URL" in
    https://*.gguf) ;;
    *) fail "LLAMA_MODEL_URL must be an https address of a .gguf file" ;;
esac
FILE="$(basename "$URL")"
case "$FILE" in
    *[!A-Za-z0-9._-]*) fail "the file name of LLAMA_MODEL_URL may hold only letters, digits, dots, dashes and underscores" ;;
esac
for n in "$CTX" "$THREADS" "$PARALLEL"; do
    case "$n" in
        ''|*[!0-9]*) fail "LLAMA_CTX, LLAMA_THREADS and LLAMA_PARALLEL are positive numbers" ;;
    esac
done
case "$SHA" in
    ''|[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]*) ;;
    *) fail "LLAMA_MODEL_SHA256 is 64 hex digits or empty" ;;
esac

MODEL="$MODELS/$FILE"
if [ ! -s "$MODEL" ]; then
    echo "llama: downloading $FILE"
    TMP="$MODEL.part"
    curl -fL --retry 3 --proto '=https' --max-filesize 64000000000 -o "$TMP" "$URL" || fail "the model was not downloaded"
    if [ -n "$SHA" ]; then
        GOT="$(sha256sum "$TMP" | cut -d' ' -f1)"
        if [ "$GOT" != "$SHA" ]; then
            rm -f "$TMP"
            fail "the sha256 of the model is $GOT, not $SHA"
        fi
    fi
    mv "$TMP" "$MODEL"
fi

ALIAS="${LLAMA_ALIAS:-$(basename "$FILE" .gguf)}"
# --jinja applies the chat template of the model, which parses tool calls
exec "$SERVER" --host 0.0.0.0 --port 8080 --api-key "$TOKEN" --model "$MODEL" --alias "$ALIAS" \
    --ctx-size "$CTX" --threads "$THREADS" --parallel "$PARALLEL" --jinja --no-webui
