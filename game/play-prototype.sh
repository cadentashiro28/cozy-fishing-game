#!/usr/bin/env bash
# Opens the game. Set GODOT to use a different Godot program.
exec "${GODOT:-$HOME/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64}" --path "$(dirname "$(readlink -f "$0")")" "$@"
