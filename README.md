# Alby Hub Greenlight

Private deploy kit for one verified Greenlight build of Alby Hub.

**Read [SKILL.md](SKILL.md) before starting a new instance.** It is the runbook:
pins, environment, the setup clicks that avoid the LDK path, and the checks
that were already passed.

```sh
sh scripts/run.sh
```

`secrets/client-key.pem` is a live Blockstream developer key. This repo stays private.

Source pin: [welliv/hub@7b5dc5e8](https://github.com/welliv/hub/tree/7b5dc5e8a62ea92c9b6303a792eafe3444d57be9) (`clean/greenlight`), which is [getAlby/hub#2788](https://github.com/getAlby/hub/pull/2788).

Mainnet. **Get Started** creates LDK. Use **Advanced Setup → Create Wallet with Custom Node → Greenlight**, and write down the 12 words.
