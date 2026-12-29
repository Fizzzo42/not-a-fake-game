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

## Testing & CI

```bash
cd ci && npm ci && npx playwright install chromium
npm test
```

Requires Godot 4.7 on `PATH` (or set `GODOT`). `npm test` runs static project and Worker checks, compiles every GDScript, runs the headless gameplay tests, exports the web build and smoke-tests it in headless Chromium on desktop and mobile. The Godot engine version is pinned in `ci/install_godot.py` and upgraded manually.

GitHub Actions (`.github/workflows/ci.yml`) runs these checks on every push to `main` and every pull request. No secrets are needed. Dependabot (`.github/dependabot.yml`) checks for updates monthly, groups minor and patch updates into one PR and keeps major updates separate.
