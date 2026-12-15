#!/usr/bin/env bash
# Build a separate unpublished diagnostic artifact from an already verified Tonsai stage.
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT_BIN:-${XDG_BIN_HOME:-$HOME/.local/bin}/godot-4.7.2}"
test "$("$godot" --version)" = "4.7.2.stable.official.ed1daf0bf"
test -f build/tonsai-project/tonsai/generated/navigation.res
stage="$PWD/build/idol-fixture-project"
output="$PWD/build/idol-fixture"
test ! -e "$stage"
mkdir -p "$stage" "$output"
tar -C build/tonsai-project --exclude=./private_cast --exclude=./private_brand --exclude=./.godot -cf - . | tar -C "$stage" -xf -
# Never inherit private catalogs/branding into a diagnostic artifact.
test ! -d "$stage/private_cast"
test ! -d "$stage/private_brand"
mkdir -p "$stage/diagnostics"
python3 - "$stage" <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1])
helper=Path('tests/opening_fixture.gd').read_text().replace('class_name OpeningFixture','class_name IdolFixtureSetup')
(p/'diagnostics/idol_fixture_setup.gd').write_text(helper)
launcher=Path('tests/idol_fixture_play.gd').read_text().replace('extends SceneTree','extends Node').replace('func _initialize()', 'func _ready()').replace('OpeningFixture','IdolFixtureSetup').replace('root.add_child(camp)','get_tree().root.add_child(camp)')
# Export fixture catalog is synthetic and built offline; Web resources are read-only.
start=launcher.index('    var cast:=')
end=launcher.index('    var config:=',start)
launcher=launcher[:start]+'    var cast:=SurvivorContestantCatalog.new("res://diagnostics/idol_cast.json")\n'+launcher[end:]
launcher=launcher.replace('    if generated:DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)\n','')
(p/'diagnostics/idol_fixture_play.gd').write_text(launcher)
(p/'diagnostics/idol_fixture.tscn').write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://diagnostics/idol_fixture_play.gd" id="1"]\n[node name="IdolFixture" type="Node"]\nscript = ExtResource("1")\n')
project=p/'project.godot'
project.write_text(project.read_text().replace('res://application/game_app.tscn','res://diagnostics/idol_fixture.tscn'))
# Explicitly include synthetic JSON, preserving the existing export allowlist.
presets=p/'export_presets.cfg'
presets.write_text(presets.read_text().replace('include_filter="','include_filter="diagnostics/idol_cast.json,',1))
(p/'diagnostics/make_cast.gd').write_text('extends SceneTree\nfunc _initialize() -> void:\n    IdolFixtureSetup.catalog()\n    DirAccess.rename_absolute(SurvivorContestantCatalog.PRIVATE_PATH,"res://diagnostics/idol_cast.json")\n    DirAccess.remove_absolute("res://private_cast")\n    quit()\n')
PY
"$godot" --headless --path "$stage" --editor --import --quit
"$godot" --headless --path "$stage" --script res://diagnostics/make_cast.gd
"$godot" --headless --path "$stage" --export-release Web "$output/index.html"
python3 tools/conversation_m2/patch_durable_sync.py "$output/index.js"
