#!/bin/sh
# Checks of start.sh with a stand-in llama-server and curl: what it refuses, what it downloads, what it runs.
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/bin" "$WORK/models"
# the stand-in server prints the arguments it got; the stand-in curl writes a small file
cat > "$WORK/bin/server" <<'EOF'
#!/bin/sh
echo "server $*"
EOF
cat > "$WORK/bin/curl" <<'EOF'
#!/bin/sh
while [ $# -gt 0 ]; do
    if [ "$1" = "-o" ]; then printf 'gguf' > "$2"; fi
    shift
done
EOF
chmod +x "$WORK/bin/server" "$WORK/bin/curl"
GGUF_SHA="$(printf 'gguf' | sha256sum | cut -d' ' -f1)"
export PATH="$WORK/bin:$PATH" LLAMA_SERVER="$WORK/bin/server" LLAMA_MODELS_DIR="$WORK/models"

failures=0
check() {
    name="$1"; expect="$2"; shift 2
    out="$(env "$@" sh "$ROOT/start.sh" 2>&1 || true)"
    if printf '%s' "$out" | grep -q -- "$expect"; then
        echo "ok — $name"
    else
        echo "FAIL — $name: expected «$expect», got: $out"
        failures=$((failures + 1))
    fi
}

check "no token" "LLAMA_TOKEN of at least 16" LLAMA_TOKEN=short
check "plain http" "https address of a .gguf" LLAMA_TOKEN=0123456789abcdef LLAMA_MODEL_URL=http://x.example/m.gguf
check "not a gguf" "https address of a .gguf" LLAMA_TOKEN=0123456789abcdef LLAMA_MODEL_URL=https://x.example/m.bin
check "a strange file name" "may hold only" "LLAMA_TOKEN=0123456789abcdef" "LLAMA_MODEL_URL=https://x.example/a;b.gguf"
check "a word for a number" "positive numbers" LLAMA_TOKEN=0123456789abcdef LLAMA_CTX=big
check "a wrong sha256" "the sha256 of the model is" LLAMA_TOKEN=0123456789abcdef LLAMA_MODEL_URL=https://x.example/bad.gguf LLAMA_MODEL_SHA256=0000000000000000000000000000000000000000000000000000000000000000
[ ! -e "$WORK/models/bad.gguf" ] || { echo "FAIL — a model of a wrong sha256 stayed"; failures=$((failures + 1)); }
check "a good model" "--api-key 0123456789abcdef --model $WORK/models/m.gguf --alias m --ctx-size 8192" LLAMA_TOKEN=0123456789abcdef LLAMA_MODEL_URL=https://x.example/m.gguf LLAMA_MODEL_SHA256="$GGUF_SHA"
check "tools are parsed" "--jinja" LLAMA_TOKEN=0123456789abcdef LLAMA_MODEL_URL=https://x.example/m.gguf LLAMA_MODEL_SHA256=
check "the downloaded model is kept" "server" LLAMA_TOKEN=0123456789abcdef LLAMA_MODEL_URL=https://x.example/m.gguf LLAMA_MODEL_SHA256=deadbeef

[ "$failures" -eq 0 ] || { echo "$failures failed"; exit 1; }
echo "all passed"
