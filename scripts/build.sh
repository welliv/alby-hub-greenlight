#!/bin/sh
# Rebuild from source. Slow. Use the committed binaries unless they must change.
# Do not run this beside another heavy compile on a 4GB machine.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
SRC="${SRC:-$ROOT/src/hub}"
TAG="${TAG:-clean-greenlight}"
GLCLI_VERSION="${GLCLI_VERSION:-0.2.0}"

if ! command -v go >/dev/null 2>&1 || ! go version | grep -q 'go1.26.10'; then
  echo "installing Go 1.26.10"
  curl -fsSL -o /tmp/go.tgz https://go.dev/dl/go1.26.10.linux-amd64.tar.gz
  rm -rf /usr/local/go
  tar -C /usr/local -xzf /tmp/go.tgz
  rm -f /tmp/go.tgz
fi
export PATH="/usr/local/go/bin:$PATH"

if ! command -v protoc >/dev/null 2>&1; then
  echo "installing protoc 29.3 (needed to compile glcli)"
  curl -fsSL -o /tmp/protoc.zip https://github.com/protocolbuffers/protobuf/releases/download/v29.3/protoc-29.3-linux-x86_64.zip
  unzip -o /tmp/protoc.zip -d /usr/local
  rm -f /tmp/protoc.zip
fi

if [ ! -d "$SRC/.git" ]; then
  git clone --branch clean/greenlight https://github.com/welliv/hub.git "$SRC"
fi
git -C "$SRC" fetch --depth 1 origin 7b5dc5e8a62ea92c9b6303a792eafe3444d57be9
git -C "$SRC" checkout --detach 7b5dc5e8a62ea92c9b6303a792eafe3444d57be9

if ! command -v yarn >/dev/null 2>&1; then
  corepack enable
  corepack prepare yarn@1.22.22 --activate
fi
( cd "$SRC/frontend" && yarn install --ignore-scripts --network-timeout 300000 && yarn build:http )

# glcli before the Hub, one job. crates.io 0.1.1 is too old: it lacks signer run --backup-path.
if ! "$ROOT/bin/glcli" signer run --help 2>&1 | grep -q -- '--backup-path'; then
  command -v cargo >/dev/null 2>&1 || { echo "rustup/cargo required to build glcli"; exit 1; }
  CARGO_BUILD_JOBS=1 cargo install gl-cli --version "$GLCLI_VERSION" --locked --jobs 1 --root "$ROOT/.cargo-glcli"
  mkdir -p "$ROOT/bin"
  cp -a "$ROOT/.cargo-glcli/bin/glcli" "$ROOT/bin/glcli"
  chmod 755 "$ROOT/bin/glcli"
fi

( cd "$SRC" && CGO_ENABLED=1 go build -p 2 -ldflags="-X github.com/getAlby/hub/version.Tag=${TAG}" -o "$ROOT/bin/alby-hub" ./cmd/http )
MOD=$(cd "$SRC" && go list -m -f '{{.Dir}}' github.com/getAlby/ldk-node-go)
cp -a "$MOD/ldk_node/x86_64-unknown-linux-gnu/libldk_node.so" "$ROOT/bin/libldk_node.so"
chmod 755 "$ROOT/bin/alby-hub"

cd "$ROOT"
sha256sum bin/alby-hub bin/glcli bin/libldk_node.so secrets/client.crt secrets/client-key.pem > SHA256SUMS
echo "rebuilt. pin GREENLIGHT_GLCLI_SHA256 to the glcli line in SHA256SUMS and update scripts/run.sh"
