#!/usr/bin/env bash
# Web export (single-threaded -> no COOP/COEP headers needed). This project never uses the paid GDAI addon;
# the build fails if "gdai" shows up anywhere in the output.
set -euo pipefail
cd /workspace/not-a-fake-game/project
mkdir -p ../build/web && rm -f ../build/web/*
godot --headless --path . --export-release "Web" ../build/web/index.html 2>&1 | grep -E "ERROR|error" | grep -v "^$" || true
ls -la ../build/web
if grep -rqai "gdai" ../build/web; then echo "ERROR: GDAI addon leaked into build"; exit 1; else echo "OK: no GDAI in build"; fi
