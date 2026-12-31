#!/bin/sh
# Start Alby Hub with the Greenlight backend (Greenlight Release Candidate 5).
# Idempotent: exits 0 if something already answers on PORT.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
PORT="${PORT:-8080}"

# Developer certificate: the included one, unless GL_NOBODY_CRT/KEY are set.
GL_NOBODY_CRT="${GL_NOBODY_CRT:-$ROOT/secrets/client.crt}"
GL_NOBODY_KEY="${GL_NOBODY_KEY:-$ROOT/secrets/client-key.pem}"
for f in "$GL_NOBODY_CRT" "$GL_NOBODY_KEY"; do
  if [ ! -r "$f" ]; then
    echo "cannot read developer certificate file: $f" >&2
    echo "creating a new node needs it; restoring an existing node does not" >&2
  fi
done

if curl -sf -o /dev/null --max-time 2 "http://127.0.0.1:${PORT}/"; then
  echo "something already answers on port ${PORT}; not starting"
  exit 0
fi

cd "$ROOT"
sha256sum -c SHA256SUMS

export LD_LIBRARY_PATH="$ROOT/bin${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
legacy=
if [ -f "$ROOT/data/nwc.db" ] || [ -f "$ROOT/data/hub.pid" ] || [ -f "$ROOT/data/hub.log" ] || [ -d "$ROOT/data/greenlight" ]; then
  legacy=mainnet
  if [ -f "$ROOT/data/greenlight/backup.json" ] && grep -Eq '"network"[[:space:]]*:[[:space:]]*"testnet3?"' "$ROOT/data/greenlight/backup.json"; then
    legacy=testnet
  fi
fi
default=${legacy:-testnet}
if [ -n "${NETWORK:-}" ]; then
  choice=$NETWORK
else
  printf 'Network? [testnet/mainnet] (default: %s) ' "$default"
  choice=
  IFS= read -r choice || true
  choice=${choice:-$default}
fi
case "$choice" in
  testnet|testnet3)
    dir=testnet
    export NETWORK=testnet
    export MEMPOOL_API="${MEMPOOL_API:-https://mempool.space/testnet/api}"
    export ESPLORA_SERVER="${ESPLORA_SERVER:-https://mempool.space/testnet/api}"
    ;;
  mainnet|bitcoin)
    dir=mainnet
    export NETWORK=bitcoin
    ;;
  *)
    echo "invalid network: $choice (use testnet or mainnet)" >&2
    exit 1
    ;;
esac

if [ -z "${WORK_DIR:-}" ]; then
  WORK_DIR="$ROOT/data/$dir"
  if [ -n "$legacy" ]; then
    if [ "$legacy" = "$dir" ]; then
      WORK_DIR="$ROOT/data"
      echo "Using existing $legacy data in $ROOT/data"
    else
      echo "Existing data remains in $ROOT/data (previous network: $legacy); $dir uses $WORK_DIR. Set WORK_DIR=$ROOT/data to open the old data with this network." >&2
    fi
  fi
fi
export WORK_DIR
export PORT
export LOG_TO_FILE="${LOG_TO_FILE:-true}"
export GREENLIGHT_ENABLED=true
export GREENLIGHT_GLCLI_PATH="$ROOT/bin/glcli"
export GREENLIGHT_GLCLI_SHA256=a0609c34b03c04ca0308625d4dd779a100fe41d26dd2c2ae9eba9f12309ed6fb
export GL_NOBODY_CRT GL_NOBODY_KEY

mkdir -p "$WORK_DIR"
nohup "$ROOT/bin/alby-hub" >> "$WORK_DIR/hub.log" 2>&1 &
echo $! > "$WORK_DIR/hub.pid"

i=0
while [ "$i" -lt 30 ]; do
  if curl -sf -o /dev/null --max-time 2 "http://127.0.0.1:${PORT}/"; then
    echo "Alby Hub is running: http://localhost:${PORT}/  (log: $WORK_DIR/hub.log)"
    exit 0
  fi
  i=$((i + 1))
  sleep 1
done
echo "hub did not answer on port ${PORT}" >&2
tail -40 "$WORK_DIR/hub.log" >&2 || true
exit 1
