#!/bin/bash
# usage: ./shot.sh <scenario> [level] [WxH]  -> screenshots-share/*.png
cd /workspace/not-a-fake-game/project
DISPLAY=:9 timeout 200 godot --path . --rendering-driver opengl3 --resolution ${3:-720x1280} res://tests/shot.tscn -- /workspace/not-a-fake-game/screenshots-share "$1" "${2:-3}" 2>&1 | grep -E "saved|RESULT|SCRIPT ERROR|ERROR: [^R]|at: .*gd" | grep -v "leaked\|never freed" | head -30
