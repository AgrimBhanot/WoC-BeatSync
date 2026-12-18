#!/usr/bin/env bash
# Sets up the beat analyzer for the game (macOS / Linux). Run once: ./setup.sh
set -e
cd "$(dirname "$0")"
[ -d .venv ] || python3 -m venv .venv
.venv/bin/python -m pip install --upgrade pip
.venv/bin/python -m pip install -r requirements.txt
echo "Done. Optional, better beat tracking: .venv/bin/python -m pip install -r requirements-neural.txt"
