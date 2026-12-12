class_name ConversationSliceSave
extends RefCounted
## Checksummed v10 envelope (M2; M3 adds memory tiers and a consistency check). The existing engine snapshot is still checked
## by SaveCodec. The slice ledger and transient exchange are separate; normal
## v8/v9 formats, slots and migration do not change. M3 generations: ConversationSeasonStore.
const MAX_BYTES := 16*1024*1024
## Phase 5G build stamp and version fence (G1 closeout, D-F53). Envelope
## version 2 carries {"strategy":{"build":STRATEGY_BUILD,"anchor":hash}}. A
## build before the fence only accepts version 1, so it refuses a version-2
## save instead of silently advancing strategic state it does not know. This
## build still reads version 1 saves (no strategy stamp, treated as build 0)
## and refuses a save stamped by a newer strategy build (downgrade protection).
## The engine snapshot (SaveCodec, v8/v9) is unchanged.
const ENVELOPE_VERSION := 2
const STRATEGY_BUILD := 1

static func encode(session: ConversationSliceSession) -> String:
    var sim := session.lab.sim
    var payload := {"version":ENVELOPE_VERSION,"strategy":{"build":STRATEGY_BUILD,"anchor":StrategyProfile.anchor_hash(sim)},"ruleset":10,"engine":SaveCodec.encode(sim.snapshot(),maxi(1,sim.revision),maxi(1,sim.tick)),"slice":session.slice.to_dict(),
        "live":sim._live.duplicate(true),"origins":sim._talk_origin.duplicate(true),"sequence":session.sequence,"selected":session.selected,"demo":session.demo,
        "catalog":session.catalog.all(),"definition":session.lab.scenario.duplicate(true),"roles":session.lab.roles.duplicate(true)}
    var text := JSON.stringify(payload,"",true)
    return JSON.stringify({"payload":text,"sha256":text.sha256_text()})

static func decode(raw: String) -> Dictionary:
    if raw.length()>MAX_BYTES: return {"ok":false,"reason":"supported_slice_size_exceeded"}
    var parser := JSON.new()
    if parser.parse(raw)!=OK: return {"ok":false,"reason":"json"}
    var outer: Variant = parser.data
    if outer is not Dictionary or outer.get("payload") is not String or outer.get("sha256") is not String or outer.payload.sha256_text()!=outer.sha256: return {"ok":false,"reason":"checksum"}
    if parser.parse(outer.payload)!=OK: return {"ok":false,"reason":"payload_json"}
    var value: Variant = parser.data
    if value is not Dictionary or (value.get("version")!=1 and value.get("version")!=ENVELOPE_VERSION) or value.get("ruleset")!=10 or value.get("slice") is not Dictionary: return {"ok":false,"reason":"schema"}
    var stamp: Variant = value.get("strategy", {})
    if value.version == ENVELOPE_VERSION and (stamp is not Dictionary or not GameStateData.integer(stamp.get("build"), 1, 1000000)): return {"ok":false,"reason":"strategy_stamp"}
    if value.version == ENVELOPE_VERSION and int(stamp.build) > STRATEGY_BUILD: return {"ok":false,"reason":"newer_strategy_build"}
    var data: Dictionary = ConversationLab.canonical(value)
    if data.get("catalog") is not Array or data.catalog.size()!=18: return {"ok":false,"reason":"fixture_catalog"}
    for entry: Variant in data.catalog:
        if entry is not Dictionary or entry.get("model_path")!="" or entry.get("portrait_path")!=ConversationLabFixture.PORTRAIT or entry.get("original_season")!="Lab": return {"ok":false,"reason":"synthetic_only"}
    var catalog := ConversationSliceSession.fixture_catalog(data.catalog)
    if not catalog.available: return {"ok":false,"reason":"fixture_catalog"}
    var envelope := SaveCodec.decode(str(data.get("engine","")),catalog)
    if envelope.get("status")!="valid": return {"ok":false,"reason":"engine_validation"}
    var sim := SeasonSimulation.restore(envelope.state,false,9,catalog)
    StrategyProfile.freeze(sim)
    if value.version == ENVELOPE_VERSION and (not stamp.has("anchor") or (stamp.anchor is not int and stamp.anchor is not float) or int(stamp.anchor) != StrategyProfile.anchor_hash(sim)): return {"ok":false,"reason":"strategy_anchor"}
    var state: Dictionary = data.slice
    if state.get("ruleset")!=10 or state.get("format")!=1 or state.get("memory") is not Dictionary or state.get("archive") is not Array or state.get("live") is not Dictionary or state.get("receipts") is not Dictionary: return {"ok":false,"reason":"slice_schema"}
    for lane: String in ["ledger","ring"]:
        if state.memory.get(lane) is not Dictionary: return {"ok":false,"reason":"memory_schema"}
        for owner: String in state.memory[lane]:
            if not sim.roster.has(owner) or state.memory[lane][owner] is not Array: return {"ok":false,"reason":"memory_owner"}
            for row: Variant in state.memory[lane][owner]:
                if row is not Dictionary or row.get("owner")!=owner or row.get("kind") not in ConversationMemory.KINDS or row.get("channel") not in ConversationMemory.CHANNELS or row.get("visibility")!="owner" or row.get("prop") is not Dictionary: return {"ok":false,"reason":"memory_record"}
    # G2a-2: an optional group (absent in older saves).
    var group: Variant = state.get("group", {})
    if group is not Dictionary or (not group.is_empty() and (group.get("members") is not Array or group.get("events") is not Array or group.members.any(func(m: Variant) -> bool: return not sim.roster.has(str(m))))): return {"ok":false,"reason":"group_schema"}
    var consistency := ConversationMemory.validate(state.memory)
    if not consistency.is_empty(): return {"ok":false,"reason":consistency}
    if not state.live.is_empty():
        var me := sim.contestant_for(sim.player_id)
        var npc: String = str(state.live.get("npc",""))
        if state.live.get("player")!=me or not sim.roster.has(npc) or sim.roster[npc].controller!="ai" or state.live.get("history") is not Array or state.live.get("expectations") is not Array or data.get("live") is not Dictionary or not data.live.has(me) or data.live[me].get("partner")!=npc: return {"ok":false,"reason":"live_schema"}
        sim.camps[sim.roster[me].location].conversations[me] = npc
        sim._live[me] = data.live[me].duplicate(true)
        sim._talk_origin = data.origins.duplicate(true)
    var session := ConversationSliceSession.new()
    session.catalog = catalog
    session.lab = ConversationLab.new()
    session.lab.sim = sim
    session.lab.scenario = data.definition
    session.lab.roles = data.roles
    session.slice = ConversationSlice.new(sim,state)
    session.selected = data.selected
    session.demo = data.demo
    session.sequence = data.sequence
    session.attach_presence()
    return {"ok":true,"session":session}

const SLOT := "survivor-conversation-m2-slot-1"
static func store(raw: String) -> String:
    if raw.length()>MAX_BYTES: return "This scene is too large for the supported M2 save. Nothing was discarded."
    if OS.has_feature("web"):
        return str(JavaScriptBridge.eval("(()=>{try{localStorage.setItem("+JSON.stringify(SLOT)+","+JSON.stringify(raw)+");return ''}catch(e){return 'This browser could not store the conversation. Your previous save is unchanged.'}})()"))
    DirAccess.make_dir_recursive_absolute("user://conversation-m2")
    var file := FileAccess.open("user://conversation-m2/session.json",FileAccess.WRITE)
    if file==null: return "The conversation could not be saved."
    file.store_string(raw)
    return ""

static func load_slot() -> String:
    if OS.has_feature("web"): return str(JavaScriptBridge.eval("(()=>{try{return localStorage.getItem("+JSON.stringify(SLOT)+")||''}catch(e){return ''}})()"))
    return FileAccess.get_file_as_string("user://conversation-m2/session.json") if FileAccess.file_exists("user://conversation-m2/session.json") else ""
