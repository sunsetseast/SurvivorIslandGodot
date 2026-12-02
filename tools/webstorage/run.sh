#!/usr/bin/env bash
# Real-browser storage evidence (Phase 5E). Free and local: Godot web template +
# Playwright Chromium installed under /workspace. Not part of CI.
#   GODOT_BIN=... XDG_DATA_HOME=... (templates) bash tools/webstorage/run.sh WORKDIR
set -euo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
work="${1:?work dir}"
rm -rf "$work/project" "$work/site"; mkdir -p "$work/project/application/selection" "$work/project/marooning" "$work/site"
cd "$repo"
cp marooning/session.gd marooning/race.gd marooning/scramble.gd marooning/supply_catalog.gd "$work/project/marooning/"
cp -R simulation persistence multiplayer "$work/project/"
cp application/selection/catalog.gd application/selection/setup.gd application/selection/season_configuration.gd "$work/project/application/selection/"
cp tests/exchange_storage_test.gd tests/opening_fixture.gd tools/webstorage/web_storage_probe.gd "$work/project/"
# res:// is a read-only pack on the web; the synthetic test cast goes to user://
# in this staged copy only.
sed -i 's#res://private_cast#user://private_cast#g' "$work/project/application/selection/catalog.gd" "$work/project/opening_fixture.gd"
# Web export needs a main scene; the probe itself is the SceneTree main loop.
printf '[gd_scene format=3]\n\n[node name="Probe" type="Node"]\n' > "$work/project/probe.tscn"
printf 'config_version=5\n[application]\nconfig/name="Web Storage Probe"\nrun/main_scene="res://probe.tscn"\nrun/main_loop_type="WebStorageProbe"\n' > "$work/project/project.godot"
sed -e 's|^export_path=.*|export_path=""|' export_presets.cfg | awk '/^\[preset.1\]/{exit} {print}' > "$work/project/export_presets.cfg"
"$GODOT_BIN" --headless --path "$work/project" --editor --import --quit >/dev/null 2>&1 || true
"$GODOT_BIN" --headless --path "$work/project" --export-release Web "$work/site/index.html"
cd "$work"
[ -d node_modules/playwright ] || npm install --silent playwright@1 >/dev/null
PLAYWRIGHT_BROWSERS_PATH="$work/browsers" npx playwright install chromium >/dev/null
(cd site && python3 -m http.server 8765 >/dev/null 2>&1) & server=$!
trap 'kill $server 2>/dev/null || true' EXIT
sleep 1
cp "$repo/tools/webstorage/run.mjs" "$work/run.mjs"
PLAYWRIGHT_BROWSERS_PATH="$work/browsers" node "$work/run.mjs" http://127.0.0.1:8765/index.html
