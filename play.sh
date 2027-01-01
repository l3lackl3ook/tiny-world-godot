#!/usr/bin/env bash
# Starts the game. Set GODOT to the full path of Godot 4.7 if it is not found.
cd "$(dirname "$0")" || exit 1
for found in "$GODOT" Godot.app/Contents/MacOS/Godot ./Godot_v4.7*win64.exe "$HOME"/Desktop/Godot_v4.7*win64.exe "$(command -v godot4)" "$(command -v godot)"; do
  [ -f "$found" ] || continue
  [ -d .godot/imported ] || "$found" --headless --path . --import
  exec "$found" --path .
done
echo "Godot 4.7 was not found. Set GODOT to its full path and try again." >&2
exit 1
