#!/bin/sh
# Start the verified Greenlight Alby Hub. Idempotent: exits 0 if already up.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
PORT="${PORT:-8080}"

if curl -sf -o /dev/null --max-time 2 "http://127.0.0.1:${PORT}/"; then
  exit 0
fi

cd "$ROOT"
sha256sum -c SHA256SUMS

export LD_LIBRARY_PATH="$ROOT/bin${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export WORK_DIR="${WORK_DIR:-$ROOT/data}"
export PORT
export NETWORK="${NETWORK:-bitcoin}"
export LOG_LEVEL="${LOG_LEVEL:-4}"
export LOG_TO_FILE="${LOG_TO_FILE:-true}"
export GREENLIGHT_ENABLED=true
export GREENLIGHT_GLCLI_PATH="$ROOT/bin/glcli"
export GREENLIGHT_GLCLI_SHA256=a0609c34b03c04ca0308625d4dd779a100fe41d26dd2c2ae9eba9f12309ed6fb
export GL_NOBODY_CRT="$ROOT/secrets/client.crt"
export GL_NOBODY_KEY="$ROOT/secrets/client-key.pem"

mkdir -p "$WORK_DIR"
# Echo listens on :PORT, which is all interfaces.
nohup "$ROOT/bin/alby-hub" >> "$WORK_DIR/hub.log" 2>&1 &
echo $! > "$WORK_DIR/hub.pid"

i=0
while [ "$i" -lt 30 ]; do
  if curl -sf -o /dev/null --max-time 2 "http://127.0.0.1:${PORT}/"; then
    exit 0
  fi
  i=$((i + 1))
  sleep 1
done
echo "hub did not answer on port ${PORT}" >&2
tail -40 "$WORK_DIR/hub.log" >&2 || true
exit 1
