---
name: alby-hub-greenlight
description: >
  Stand up a new Alby Hub instance with the Greenlight backend (Blockstream-hosted
  Core Lightning, keys and VLS signer on the Hub). Use when asked to deploy,
  redeploy, or verify an Alby Hub Greenlight build, including welliv/hub
  branch clean/greenlight and getAlby/hub pull 2788.
metadata:
  short-description: Deploy the verified Greenlight Alby Hub instance
---

# Alby Hub Greenlight instance

Fast path: the binaries, the developer certificate, and the signer pin in this
repo already passed a live check. Do not recompile unless the source pin below
changes.

## What this is

Alby Hub from [welliv/hub](https://github.com/welliv/hub) branch `clean/greenlight`
at `7b5dc5e8a62ea92c9b6303a792eafe3444d57be9` (merge of getAlby master, 2026-12-22).
That is the head of [getAlby/hub#2788](https://github.com/getAlby/hub/pull/2788).

Greenlight runs Core Lightning on Blockstream. The Hub only runs `glcli signer run`.
The 12-word phrase is both the Hub backup and the node seed. Linux only.

This package is mainnet (`NETWORK=bitcoin`).

## Fast start

From a Linux x86_64 machine, with `curl` and `openssl`:

```sh
git clone git@github.com:welliv/alby-hub-greenlight.git
cd alby-hub-greenlight
sh scripts/run.sh
```

`scripts/run.sh` checks `SHA256SUMS`, exports the env below, and starts
`bin/alby-hub` in the background. It exits 0 immediately if something is
already answering on `PORT` (default 8080). Data goes to `./data` (gitignored).

Then open the UI:

1. Skip **Get Started**. That creates an LDK wallet, not Greenlight.
2. **Advanced Setup** → **Create Wallet with Custom Node**.
3. Set an unlock password.
4. Choose **Greenlight** (subtitle Experimental).
5. Write down the 12 words before continuing. They are the keys.

To restore an existing node, use **Import Existing Recovery Phrase** and the
same 12 words. Recovery does not need the developer certificate. Registering
a brand-new node does.

## Required environment

`scripts/run.sh` sets these. Paths are file paths, not PEM text. The Hub
rejects `GL_NOBODY_CRT` / `GL_NOBODY_KEY` values that contain newlines.

| Variable | Value |
|---|---|
| `GREENLIGHT_ENABLED` | `true` |
| `NETWORK` | `bitcoin` (hub also accepts `signet`; glcli 0.2.0 help lists bitcoin and signet) |
| `PORT` | `8080` (the process listens on `:$PORT`, all interfaces) |
| `WORK_DIR` | persistent data directory |
| `GREENLIGHT_GLCLI_PATH` | absolute path to `bin/glcli` |
| `GREENLIGHT_GLCLI_SHA256` | `a0609c34b03c04ca0308625d4dd779a100fe41d26dd2c2ae9eba9f12309ed6fb` |
| `GL_NOBODY_CRT` | `secrets/client.crt` |
| `GL_NOBODY_KEY` | `secrets/client-key.pem` |
| `LD_LIBRARY_PATH` | directory containing `libldk_node.so` |

The Hub binary's `RUNPATH` points at the original Go module cache. On any
other machine that path does not exist. `LD_LIBRARY_PATH` is searched first
and is required. The library is `bin/libldk_node.so` from
`github.com/getAlby/ldk-node-go@v0.0.0-20261209120919-e8aa9c4bf2d1`,
`ldk_node/x86_64-unknown-linux-gnu/libldk_node.so`.

Certificate: Blockstream developer cert, subject `CN = GL /users/8d36313c-6c40-40bb-94ce-401f237d593c`,
notBefore 2026-11-21, notAfter 2036-11-18. The cert and key are a matching pair.
Keep `secrets/` mode `0700` and the two files mode `0600`. This repo is private
because `secrets/client-key.pem` is a live credential. Do not make the repo public.
Do not print the key.

## Pins that were verified

| Piece | Pin |
|---|---|
| Hub source | `welliv/hub` `clean/greenlight` `7b5dc5e8a62ea92c9b6303a792eafe3444d57be9` |
| Hub binary version string | `clean-greenlight` (`-X github.com/getAlby/hub/version.Tag=clean-greenlight`) |
| Go | `1.26.10` linux-amd64 |
| Frontend | Node 22, yarn `1.22.22`, `yarn install --ignore-scripts` then `yarn build:http` in `frontend/`. `go:embed` needs `frontend/dist` at compile time. |
| glcli | crates.io `gl-cli` **0.2.0** `--locked`. `glcli signer run --help` must contain `--backup-path`. crates.io `0.1.1` does not and the Hub will refuse it. |
| glcli sha256 | `a0609c34b03c04ca0308625d4dd779a100fe41d26dd2c2ae9eba9f12309ed6fb` |
| protoc | `29.3` linux-x86_64, only if compiling glcli |
| Rust | stable that built gl-cli 0.2.0 (this build used 1.99.0). `CARGO_BUILD_JOBS=1`. |

## Rebuild (only if the pin changes)

`sh scripts/build.sh` clones the source, builds the frontend, installs `gl-cli`
0.2.0 if `bin/glcli` lacks `--backup-path`, then `CGO_ENABLED=1 go build` the
Hub and copies `libldk_node.so`. It rewrites `SHA256SUMS`. After a new glcli,
copy the new sha into `GREENLIGHT_GLCLI_SHA256` in `scripts/run.sh`.

Compile glcli alone. On a 4GB machine the `lightning` crate peaks around 2.5GB
RSS and a parallel `go build` gets the process killed. Swap is often unavailable.
Order that worked: frontend (fast), glcli to completion, then the Go build.
`protoc` must be on `PATH` before `cargo install`. gcc must exist (Hub cgo).
`apt` may be missing; Go and protoc are upstream tarballs, not distro packages.

## Verify a new instance

Do these before telling anyone it is ready. Do not create a wallet unless asked.

1. `GET /` returns HTML whose title is `Alby Hub`.
2. `GET /api/info` is JSON with `"greenlightEnabled": true`, `"version": "clean-greenlight"`, `"enableAdvancedSetup": true`, `"setupCompleted": false` on a fresh data dir, and no `startupError`.
3. The Hub log has no error or panic lines. Expect `AlbyHub Starting in HTTP mode` and `http server started on [::]:8080`.
4. UI: `/setup/advanced` shows **Create Wallet with Custom Node**. `/setup/node` lists **Greenlight** with subtitle Experimental, beside LDK, phoenixd, LND, Cashu Mint, CLN, and Bark.
5. Certificate check, without printing the key:

   ```sh
   openssl x509 -in secrets/client.crt -noout -pubkey > /tmp/c.pub
   openssl pkey -in secrets/client-key.pem -pubout > /tmp/k.pub
   cmp /tmp/c.pub /tmp/k.pub && echo cert_pair_ok
   rm -f /tmp/c.pub /tmp/k.pub
   ```

6. Scheduler accepts the certificate. This must not register a node. Write a
   random 32-byte `hsm_secret` (mode `0600`) in an empty temp dir and run:

   ```sh
   glcli -d "$tmp" -n bitcoin scheduler recover
   ```

   with `GL_NOBODY_CRT` and `GL_NOBODY_KEY` set to the secret files. A good
   result is an application error such as `Recovery failed: no rows returned`,
   which means Blockstream authenticated the certificate and this seed has no
   node. A TLS alert or an auth rejection means the certificate is not wired.
   `glcli` 0.2.0 can print that failure and still exit 0. The Hub treats a
   printed failure as failure (`glcliReportedFailure`). Shred the temp
   `hsm_secret` (overwrite with zeros, then delete). Confirm the temp dir has
   no `credentials.gfs`.

7. `sha256sum -c SHA256SUMS` passes. The running process must have
   `GREENLIGHT_GLCLI_SHA256` equal to the hash of `GREENLIGHT_GLCLI_PATH`.

## Known product limits

Do not claim these work. They are upstream or intentional:

- BOLT12 receive is blocked by [Blockstream/greenlight#793](https://github.com/Blockstream/greenlight/issues/793). Offer creation and paying an offer work.
- Hold invoices are blocked ([#794](https://github.com/Blockstream/greenlight/issues/794)).
- `sign_message` is blocked on purpose.
- Node alias is not settable on the hosted node.
- Linux only. The Hub returns `greenlightEnabled: false` on any other OS even if the flag is set.

## Grok preview

The preview only shows whatever answers on port 8080. `/workspace/startup.sh`
must stay in place, return quickly, and start the Hub only when
`http://127.0.0.1:8080/` is down. Point it at `scripts/run.sh`. Do not also
start the template Node app on that port.
