#!/bin/sh
# Prefer the local modern runtime over macOS's obsolete system Tk 8.5.
cd "$(dirname "$0")" || exit 1
SIM_PYTHON="$HOME/.cache/codex-runtimes/codex-primary-runtime/dependencies/python/bin/python3"
if [ ! -x "$SIM_PYTHON" ]; then
    SIM_PYTHON=$(command -v python3) || exit 1
fi
if ! "$SIM_PYTHON" -c 'import tkinter; raise SystemExit(tkinter.TkVersion < 8.6)'; then
    echo 'This simulator needs Python with Tk 8.6 or later. The older macOS Tk 8.5 can freeze.'
    printf 'Press Return to close: '
    read -r SIM_REPLY
    exit 1
fi
exec "$SIM_PYTHON" game_simulator_gui_v4.py
