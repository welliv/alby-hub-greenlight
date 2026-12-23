# Alby Hub with Greenlight: Greenlight Release Candidate 5

**Alby Hub with an experimental [Blockstream Greenlight](https://blockstream.com/lightning/greenlight) backend.** The Core Lightning node runs on Blockstream's infrastructure, while the signer and the spending keys stay on your own Hub.

This is a test build for invited testers. The code is in draft PR [getAlby/hub#2788](https://github.com/getAlby/hub/pull/2788), branch [`clean/greenlight`](https://github.com/welliv/hub/tree/clean/greenlight) of welliv/hub, commit [`763a9ed`](https://github.com/welliv/hub/commit/763a9ed6d9b184197758b985edc4c12d91799e9e), based on Alby Hub v1.24.11. This repo holds the ready-to-run Linux binaries, the Greenlight developer certificate, and this guide.

> Experimental software. It has been tested on mainnet with real funds, but start with small amounts.
>
> This repo is private and includes a Greenlight developer certificate. Please don't share the repo or the files in `secrets/` with anyone else.

## Who it's for

Greenlight developers and Alby Hub users on **Linux x86_64** who are comfortable running a program from the terminal and want to test a hosted Core Lightning node while keeping control of the keys.

## What you need

- Access to this private repo (you are invited as a collaborator).
- Linux x86_64, with `curl` and `git`.
- Nothing else. The Greenlight developer certificate (`secrets/`) and `glcli`, Greenlight's command-line tool that runs the local signer (`bin/glcli`, gl-cli 0.2.0), are included.

## Run it

```sh
git clone git@github.com:welliv/alby-hub-greenlight.git
cd alby-hub-greenlight
sh scripts/run.sh
```

`scripts/run.sh` checks the files against `SHA256SUMS`, turns the Greenlight backend on (`GREENLIGHT_ENABLED=true`), points it at the included certificate and `glcli`, and starts the Hub in the background on port 8080 (mainnet by default). If something already answers on that port, it does nothing.

Then open <http://localhost:8080> and create the wallet:

1. Click **Advanced Setup**, not **Get Started**. **Get Started** creates an LDK wallet.
2. Click **Create Wallet with Custom Node** and set an unlock password.
3. Choose **Greenlight** (marked *Experimental*).
4. Write down the 12 words. They are both the Hub backup and the Greenlight node seed.
5. Finish setup. The Hub registers the node on Blockstream and starts the signer.

To restore an existing wallet, choose **Import Existing Recovery Phrase** instead and enter the same 12 words.

**Where data goes:** `./data` inside the cloned folder (wallet database, Greenlight signer data, and `hub.log`). To stop the Hub: `kill $(cat data/hub.pid)`.

**Optional settings:** `PORT` (default `8080`), `WORK_DIR` (default `./data`), `NETWORK` (default `bitcoin`). To use your own developer certificate instead of the included one, set `GL_NOBODY_CRT` and `GL_NOBODY_KEY` to the paths of your `client.crt` and `client-key.pem`. The Hub listens on all network interfaces, so keep it on your own machine or behind a firewall.

## What to test

- [ ] Setup with a new Greenlight wallet, and the 12 words shown
- [ ] Restart the Hub, unlock, and check the node comes back
- [ ] Restore from the 12 words on a fresh `WORK_DIR`
- [ ] Receive a BOLT11 payment
- [ ] Send a BOLT11 payment
- [ ] Keysend
- [ ] Receive your first payment with no channel yet (JIT/LSPS2 channel)
- [ ] Create a BOLT12 offer
- [ ] Pay a BOLT12 offer (`lno1...`) from the Send screen
- [ ] A payment from a sub-wallet, or from an app connected over NWC
- [ ] Anything confusing in setup or in the wording of errors

## Known limitations

- **BOLT12 receive** does not work yet. It is blocked upstream by [Blockstream/greenlight#793](https://github.com/Blockstream/greenlight/issues/793). Creating offers and paying offers work.
- **Hold invoices** are not supported ([Blockstream/greenlight#794](https://github.com/Blockstream/greenlight/issues/794)).
- **Sign Message** is not supported. The Greenlight signer blocks it by design.
- BOLT12 offer payments accept `lno1` offers only. Raw `lni1` invoices and NWC BOLT12 methods are not included, and created offers have no fixed amount.
- The node alias cannot be changed.
- Linux only, and these binaries are x86_64 only.
- If a BOLT12 payment times out with an unknown result, the screen shows **Payment Failed**. The payment stays pending in the background until the Hub learns the final result from the node, and paying the same offer again is refused while it is pending.

## Feedback

Please [open an issue here](https://github.com/welliv/alby-hub-greenlight/issues) or comment on [PR #2788](https://github.com/getAlby/hub/pull/2788). Tell us what you did, what you expected, and what happened. Please don't post seeds, certificates, invoices, or connection strings.

More detail on the design is in the [project document](https://github.com/welliv/hub/blob/clean/greenlight/docs/greenlight/GREENLIGHT_PROJECT.md).

## Build from source

```sh
git clone --branch clean/greenlight https://github.com/welliv/hub.git
cd hub
( cd frontend && yarn install --ignore-scripts && yarn build:http )
go build -tags netgo -ldflags "-X 'github.com/getAlby/hub/version.Tag=v1.24.11-greenlight.rc5'" -o alby-hub cmd/http/main.go
```

The Hub needs `libldk_node.so` at runtime. If it is not found, set `LD_LIBRARY_PATH` to the folder that contains it (`bin/` in this repo).

## Checksums

```
6e971eacd933426c5c545e5a2ac4bd025138b230e80982092a830c25e8b25fcd  bin/alby-hub
a0609c34b03c04ca0308625d4dd779a100fe41d26dd2c2ae9eba9f12309ed6fb  bin/glcli
eaead843661ca5fca9829f05a0696d836c22927c05dcc2dc0def1507b0f99307  bin/libldk_node.so
b7ddc8c53e15029e5b91a31af0f64432d22742ddf0c4689c15f966dde8ae49c1  secrets/client.crt
8c287987a06ac33f76fd3fbc297422ec74bb5be6f4facae8855fd0ccb5ddc352  secrets/client-key.pem
```
