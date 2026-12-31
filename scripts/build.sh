#!/bin/sh
# Rebuild bin/alby-hub from the latest commit on welliv/hub, branch clean/greenlight.
# Set COMMIT=<sha> to build a specific commit instead.
# Needs Go, Node with yarn, gcc, and git.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
SRC="${SRC:-$ROOT/src/hub}"
COMMIT="${COMMIT:-}"
TAG="${TAG:-v1.24.11-greenlight.rc6}"

if [ ! -d "$SRC/.git" ]; then
  git clone --branch clean/greenlight https://github.com/welliv/hub.git "$SRC"
fi
git -C "$SRC" fetch origin clean/greenlight
[ -n "$COMMIT" ] || COMMIT=$(git -C "$SRC" rev-parse origin/clean/greenlight)
git -C "$SRC" checkout --detach "$COMMIT"

( cd "$SRC/frontend" && yarn install --ignore-scripts --network-timeout 300000 && yarn build:http )
( cd "$SRC" && CGO_ENABLED=1 go build -tags netgo -ldflags "-X 'github.com/getAlby/hub/version.Tag=${TAG}'" -o "$ROOT/bin/alby-hub" cmd/http/main.go )

MOD=$(cd "$SRC" && go list -m -f '{{.Dir}}' github.com/getAlby/ldk-node-go)
cp -a "$MOD/ldk_node/x86_64-unknown-linux-gnu/libldk_node.so" "$ROOT/bin/libldk_node.so"
chmod 755 "$ROOT/bin/alby-hub"

# glcli is not rebuilt here. To build it: cargo install --git https://github.com/Blockstream/greenlight gl-cli --locked
# If glcli changes, update GREENLIGHT_GLCLI_SHA256 in scripts/run.sh.

cd "$ROOT"
sha256sum bin/alby-hub bin/glcli bin/libldk_node.so secrets/client.crt secrets/client-key.pem > SHA256SUMS
echo "rebuilt bin/alby-hub from $COMMIT"
