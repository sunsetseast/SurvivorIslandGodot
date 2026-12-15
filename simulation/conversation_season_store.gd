class_name ConversationSeasonStore
extends RefCounted
## Phase 5E.1 M3 experimental v10 season store (isolated; never a v8/v9 slot,
## never cloud-synced). One archive per generation = the existing checksummed
## M2 envelope (engine snapshot + slice with every memory tier). Writes are
## generation-safe: write gen N, read back and verify, then switch a
## checksummed manifest; gen N-1 stays recoverable. Load never falls back
## silently: a damaged or missing active generation is reported with the
## verified alternatives, and only an explicit recover() loads one.
## On Godot Web, user:// is persisted in IndexedDB (IDBFS), so the same code
## path serves Web and native (see docs/phase5e1/M3_PERSISTENCE.md).
const ROOT := "user://conversation-m4"
const MANIFEST := "manifest.json"
const EXPORT_FORMAT := "survivor-conversation-m3-export"

static func _path(root: String, gen: int) -> String: return root + "/gen-%d.json" % gen

static func _read(path: String) -> String:
    return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""

static func _write(path: String, text: String) -> bool:
    var file := FileAccess.open(path, FileAccess.WRITE)
    if file == null: return false
    file.store_string(text)
    file.close()
    return _read(path) == text

## Summary used for completeness checks: record counts and the id high-water.
static func census(raw: String) -> Dictionary:
    var parser := JSON.new()
    if parser.parse(raw) != OK or parser.data is not Dictionary or parser.data.get("payload") is not String: return {}
    if str(parser.data.payload).sha256_text() != str(parser.data.get("sha256", "")): return {}
    if parser.parse(parser.data.payload) != OK or parser.data is not Dictionary: return {}
    var idol_value: Variant=parser.data.get("physical_idols",{})
    var state_value: Variant=parser.data.get("slice")
    if state_value is not Dictionary:return {}
    var memory: Variant = state_value.get("memory")
    if memory is not Dictionary: return {}
    var counts := {"seq":int(memory.get("seq", 0))}
    if not idol_value.is_empty():counts.physical_items=idol_value.get("items",{}).size()
    for lane: String in ["ledger", "ring", "digests", "beliefs"]:
        var n := 0
        var rows: Variant=memory.get(lane,{})
        if rows is not Dictionary:return {}
        for owner: Variant in rows:
            if owner is not String or rows[owner] is not Array:return {}
            n+=rows[owner].size()
        counts[lane] = n
    if parser.data.has("physical_observations"):
        var total:=0
        var observations: Variant=parser.data.physical_observations
        if observations is not Dictionary or observations.get("owners") is not Dictionary:return {}
        for owner: Variant in observations.owners:
            if owner is not String or observations.owners[owner] is not Dictionary:return {}
            total+=observations.owners[owner].size()
        counts["physical_locations"]=total
    var state: Dictionary=parser.data.slice
    if state.has("group"):
        if state.group is not Dictionary or state.group.get("members",[]) is not Array or state.group.get("events",[]) is not Array:return {}
        counts["group_members"]=state.group.get("members",[]).size()
        counts["group_events"]=state.group.get("events",[]).size()
    if state.has("group_archive"):
        if state.group_archive is not Array:return {}
        for row: Variant in state.group_archive:
            if row is not Dictionary or row.get("events") is not Array:return {}
        counts["group_archives"]=state.group_archive.size()
        var total_events:=0
        for row: Dictionary in state.group_archive:total_events+=row.events.size()
        counts["group_archive_events"]=total_events
    return counts

static func manifest(root := ROOT) -> Dictionary:
    var raw := _read(root + "/" + MANIFEST)
    if raw.is_empty(): return {"state":"none"}
    var parser := JSON.new()
    if parser.parse(raw) != OK or parser.data is not Dictionary or parser.data.get("body") is not String or str(parser.data.body).sha256_text() != str(parser.data.get("sha256", "")):
        return {"state":"corrupt_manifest"}
    if parser.parse(parser.data.body) != OK or parser.data is not Dictionary or parser.data.get("format") != "survivor-m3-manifest": return {"state":"corrupt_manifest"}
    var body: Dictionary = parser.data
    body["state"] = "ok"
    return body

## Generation-safe write. Returns {ok, gen, bytes} or {ok:false, reason}.
static func write(raw: String, root := ROOT, recovered_parent := 0) -> Dictionary:
    var counts := census(raw)
    if counts.is_empty(): return {"ok":false, "reason":"archive_invalid"}
    if raw.length() > ConversationSliceSave.MAX_BYTES: return {"ok":false, "reason":"supported_size_exceeded"}
    DirAccess.make_dir_recursive_absolute(root)
    var old := manifest(root)
    var last := 0
    if old.state == "ok": last = int(old.active)
    else:
        for name: String in DirAccess.get_files_at(root):
            if name.begins_with("gen-"): last = maxi(last, int(name.trim_prefix("gen-").trim_suffix(".json")))
    # Explicit recovery must retain the chosen verified checkpoint, not the
    # damaged head it is replacing. Ordinary writes keep their existing parent.
    var parent := int(old.active) if old.state == "ok" else 0
    var parent_entry: Dictionary = old.get("files", {}).get(str(parent), {}) if old.state == "ok" else {}
    if recovered_parent > 0:
        var recovered := recover(recovered_parent, root)
        if not recovered.ok: return {"ok":false, "reason":"recovery_parent_invalid"}
        parent = recovered_parent
        last = maxi(last, parent)
        parent_entry = {"sha256":recovered.raw.sha256_text(), "bytes":recovered.raw.length(), "counts":census(recovered.raw)}
    var gen := last + 1
    if not _write(_path(root, gen), raw) or census(_read(_path(root, gen))) != counts: return {"ok":false, "reason":"verify_failed"}
    var entries := {str(gen):{"sha256":raw.sha256_text(), "bytes":raw.length(), "counts":counts}}
    if parent > 0 and not parent_entry.is_empty(): entries[str(parent)] = parent_entry
    var body := JSON.stringify({"format":"survivor-m3-manifest", "version":1, "active":gen, "previous":parent, "files":entries}, "", true)
    var text := JSON.stringify({"body":body, "sha256":body.sha256_text()})
    if not _write(root + "/" + MANIFEST + ".next", text): return {"ok":false, "reason":"manifest_write_failed"}
    if DirAccess.rename_absolute(root + "/" + MANIFEST + ".next", root + "/" + MANIFEST) != OK: return {"ok":false, "reason":"manifest_activate_failed"}
    for name: String in DirAccess.get_files_at(root):
        if name.begins_with("gen-") and not entries.has(name.trim_prefix("gen-").trim_suffix(".json")): DirAccess.remove_absolute(root + "/" + name)
    return {"ok":true, "gen":gen, "bytes":raw.length(), "counts":counts}

static func _verify(root: String, gen: int, entry: Dictionary) -> String:
    var raw := _read(_path(root, gen))
    if raw.is_empty(): return "missing"
    if raw.sha256_text() != str(entry.get("sha256", "")) or raw.length() != int(entry.get("bytes", -1)): return "corrupt"
    var counts := census(raw)
    var expected: Dictionary = entry.get("counts", {})
    for key: String in expected:
        if int(counts.get(key, -1)) != int(expected[key]): return "incomplete"
    return ""

## Loads the active generation or reports exactly what is wrong.
## {ok, raw, gen} | {ok:false, reason, recovery:[{gen, state}]}
static func load(root := ROOT) -> Dictionary:
    var m := manifest(root)
    if m.state == "none": return {"ok":false, "reason":"none", "recovery":[]}
    if m.state != "ok": return {"ok":false, "reason":m.state, "recovery":_scan(root)}
    var problem := _verify(root, int(m.active), m.files.get(str(int(m.active)), {}))
    if problem.is_empty(): return {"ok":true, "raw":_read(_path(root, int(m.active))), "gen":int(m.active)}
    var recovery: Array = []
    if int(m.previous) > 0 and m.files.has(str(int(m.previous))):
        recovery.append({"gen":int(m.previous), "state":"verified" if _verify(root, int(m.previous), m.files[str(int(m.previous))]).is_empty() else "damaged"})
    return {"ok":false, "reason":problem, "recovery":recovery}

## Manifest lost: offer generations whose own checksum envelope is intact.
static func _scan(root: String) -> Array:
    var found: Array = []
    for name: String in DirAccess.get_files_at(root):
        if not name.begins_with("gen-"): continue
        var gen := int(name.trim_prefix("gen-").trim_suffix(".json"))
        found.append({"gen":gen, "state":"unverified_manifest" if not census(_read(_path(root, gen))).is_empty() else "damaged"})
    found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.gen) > int(b.gen))
    return found

## Explicit, player-chosen recovery of one listed generation. The caller
## decodes it (full validation) and the next save becomes a new generation.
static func recover(gen: int, root := ROOT) -> Dictionary:
    var raw := _read(_path(root, gen))
    if census(raw).is_empty(): return {"ok":false, "reason":"damaged"}
    return {"ok":true, "raw":raw, "gen":gen}

## Complete private export: the whole archive (engine + every memory tier).
static func export_text(raw: String) -> String:
    return JSON.stringify({"format":EXPORT_FORMAT, "version":1, "archive":raw, "sha256":raw.sha256_text(), "counts":census(raw)})

## Import verifies the envelope, counts and full decode before writing a new
## generation; the current generation stays as the recoverable previous one.
static func import_text(text: String, root := ROOT) -> Dictionary:
    var parser := JSON.new()
    if parser.parse(text) != OK or parser.data is not Dictionary or parser.data.get("format") != EXPORT_FORMAT or parser.data.get("archive") is not String: return {"ok":false, "reason":"not_an_export"}
    var raw: String = parser.data.archive
    if raw.sha256_text() != str(parser.data.get("sha256", "")): return {"ok":false, "reason":"corrupt"}
    var counts := census(raw)
    for key: String in parser.data.get("counts", {}):
        if int(counts.get(key, -1)) != int(parser.data.counts[key]): return {"ok":false, "reason":"incomplete"}
    var decoded := ConversationSliceSave.decode(raw)
    if not decoded.ok: return {"ok":false, "reason":str(decoded.reason)}
    decoded.session.close()
    return write(raw, root)
