#!/usr/bin/env bash
# Prepare a Cloudflare deploy bundle from ../build/web (run ../export-web.sh first).
set -euo pipefail; cd "$(dirname "$0")"
rm -rf public b64 && mkdir public
cp -r ../build/web/* public/ && rm -f public/index.wasm public/index.wasm.br public/index.wasm.gz
uv run ./compress.py ../build/web/index.wasm
cp ../build/web/index.wasm.br ../build/web/index.wasm.gz public/
python3 make_deploy.py "$(date +%s)"   # salted hashes -> fresh upload with correct content types
ls -l public
