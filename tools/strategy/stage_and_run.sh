#!/usr/bin/env bash
# Run one headless Godot script against the simulation sources of a source tree.
# usage: stage_and_run.sh <source-root> <script.gd> [ENV=VALUE ...]
# The script is copied from this repository (tools/strategy/ or tests/); the
# simulation sources come from <source-root>, so the same measurement can run on
# a baseline checkout and on this branch. Synthetic fixtures only.
set -euo pipefail
src="$(cd "$1" && pwd)"; script="$2"; shift 2
here="$(cd "$(dirname "$0")/../.." && pwd)"
godot="${GODOT_BIN:-$HOME/.local/bin/godot-4.7.2}"
stage="$(mktemp -d)"; trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/marooning" "$stage/application/selection" "$stage/tonsai/conversation" "$stage/application/presentation/fonts" "$stage/application/lab" "$stage/application/conversation_m2" "$stage/docs/phase5e1"
cd "$src"
cp marooning/session.gd marooning/race.gd marooning/scramble.gd marooning/supply_catalog.gd "$stage/marooning/"
cp -R simulation persistence multiplayer "$stage/"
cp application/selection/catalog.gd application/selection/setup.gd application/selection/season_configuration.gd "$stage/application/selection/"
cp tonsai/conversation/*.gd "$stage/tonsai/conversation/"
cp application/presentation/island_theme.gd "$stage/application/presentation/"
cp application/lab/*.gd "$stage/application/lab/"; cp application/conversation_m2/*.gd "$stage/application/conversation_m2/"
cp application/presentation/fonts/NotoSans-Regular.ttf application/presentation/fonts/NotoSerifDisplay-Regular.ttf "$stage/application/presentation/fonts/"
cp docs/phase5e1/baseline_cedc8f9.json "$stage/docs/phase5e1/"
cp "$here/$script" "$stage/"
printf 'config_version=5\n[application]\nconfig/name="Survivor Strategy Tool"\n[editor]\nimport/use_multiple_threads=false\n' > "$stage/project.godot"
"$godot" --headless --path "$stage" --editor --import --quit >/dev/null 2>&1
env "$@" "$godot" --headless --path "$stage" --script "res://$(basename "$script")" 2>&1
