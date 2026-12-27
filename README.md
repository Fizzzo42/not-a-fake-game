# Not A Fake Game

A juicy gate-runner browser game inspired by the fake mobile-game ads: cute 3D characters, choice gates that change the outcome, bosses, upgrades and a city-hub menu.

**Live:** https://not-a-fake-game.coolsolutions.ch · Part of the AI projects on [CoolSolutions.ch](https://coolsolutions.ch) · This repository is the source of truth.

## Setup & Secrets

No secrets, environment variables or databases are needed. The only Worker binding is `ASSETS` (Static Assets). Deploying needs a Cloudflare account (`npx wrangler login`).

## Build & deploy

Needs Godot 4.7.2 with web export templates (on PATH as `godot`) and [uv](https://docs.astral.sh/uv/).

```bash
./export-web.sh                 # Godot web export
bash deploy/prepare.sh          # deploy/public + precompressed wasm
cd deploy && npx wrangler deploy
```
