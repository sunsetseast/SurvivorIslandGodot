class_name ConversationIslandSave
extends LocalSaveProvider
## Separate M5 season envelopes; the proven M3 generation store owns files.
## Private catalog remains staged, never copied into a save or public build.
const SETTING := "survivor_phase5e/island_v10"
const ROOT := "user://conversation-consolidation-v10"
const ENVELOPE_VERSION := 2
var catalog: SurvivorContestantCatalog
var live_session: LocalGameSession

func _init(data_store: LocalDataStore, cast: SurvivorContestantCatalog) -> void:
    super(data_store)
    catalog=cast

static func enabled(build: bool, web: bool, flag: String) -> bool:
    return build and web and flag=="1"

func root_for(slot: int) -> String:
    return ROOT+"/"+store.storage_prefix.sha256_text().left(24)+"/slot-"+str(slot)

static func encode(sim: SeasonSimulation, slice: ConversationSlice, poses: Dictionary = {}, observations: Dictionary = {}, idols: Dictionary = {}) -> String:
    var payload := {"format":"survivor-island-v10","version":ENVELOPE_VERSION,"strategy":ConversationCompatibility.stamp(sim),"ruleset":10,"engine":SaveCodec.encode(sim.snapshot(),maxi(1,sim.revision),maxi(1,int(Time.get_unix_time_from_system()))),"slice":slice.to_dict(),"command_receipts":sim._receipts.duplicate(true),"live":sim._live.duplicate(true),"origins":sim._talk_origin.duplicate(true),"anchors":sim._talk_anchor.duplicate(true),"poses":poses.duplicate(true)}
    if not observations.is_empty(): payload["physical_observations"]=observations.duplicate(true)
    if not idols.is_empty():
        payload.version=4 if int(idols.get("version",0))==2 else 3
        payload["physical_idols"]=idols.duplicate(true)
    var text := JSON.stringify(payload,"",true)
    return JSON.stringify({"payload":text,"sha256":text.sha256_text()})

func decode(raw: String, allow_legacy := false) -> Dictionary:
    if raw.length()>ConversationSliceSave.MAX_BYTES:return {"ok":false,"reason":"supported_size_exceeded"}
    var parser:=JSON.new()
    if parser.parse(raw)!=OK or parser.data is not Dictionary:return {"ok":false,"reason":"json"}
    var outer: Dictionary=parser.data
    if outer.get("payload") is not String or outer.payload.sha256_text()!=outer.get("sha256"):return {"ok":false,"reason":"checksum"}
    if parser.parse(outer.payload)!=OK or parser.data is not Dictionary:return {"ok":false,"reason":"payload"}
    var data: Dictionary=ConversationLab.canonical(parser.data)
    if data.get("format")!="survivor-island-v10" or data.get("ruleset")!=10 or data.get("version") not in [1,ENVELOPE_VERSION,3,4]:return {"ok":false,"reason":"wrong_format"}
    if data.version==1 and not allow_legacy:return {"ok":false,"reason":"legacy_import_required"}
    var engine:=SaveCodec.decode(str(data.get("engine","")),catalog)
    if engine.get("status")!="valid" or int(engine.state.ruleset_version)!=9:return {"ok":false,"reason":"engine"}
    if data.has("physical_observations") and not PhysicalObjectObservations.valid(data.physical_observations,engine.state):return {"ok":false,"reason":"physical_observations"}
    if data.version in [3,4] and (not data.has("physical_idols") or not PhysicalIdols.valid(data.physical_idols,engine.state.roster) or int(data.physical_idols.get("version",0))!=(2 if data.version==4 else 1)):return {"ok":false,"reason":"physical_idols"}
    if data.version not in [3,4] and data.has("physical_idols"):return {"ok":false,"reason":"idol_version"}
    if data.version>=ENVELOPE_VERSION or data.has("strategy"):
        var fence:=ConversationCompatibility.validate_anchor(data.get("strategy"),hash(JSON.stringify(StrategyProfile.roster_anchor(engine.state.roster))))
        if not fence.is_empty():return {"ok":false,"reason":fence}
    var state: Variant=data.get("slice")
    if state is not Dictionary or state.get("ruleset")!=10 or state.get("format")!=1 or state.get("memory") is not Dictionary or state.get("archive") is not Array or state.get("live") is not Dictionary or state.get("receipts") is not Dictionary:return {"ok":false,"reason":"conversation"}
    for lane: String in ["ledger","ring"]:
        if state.memory.get(lane) is not Dictionary:return {"ok":false,"reason":"memory"}
        for owner: String in state.memory[lane]:
            if not engine.state.roster.has(owner) or state.memory[lane][owner] is not Array:return {"ok":false,"reason":"memory_owner"}
            for row: Variant in state.memory[lane][owner]:
                if row is not Dictionary or row.get("owner")!=owner or row.get("kind") not in ConversationMemory.KINDS or row.get("channel") not in ConversationMemory.CHANNELS or row.get("visibility")!="owner" or row.get("prop") is not Dictionary:return {"ok":false,"reason":"memory_record"}
    var group_problem:=ConversationCompatibility.validate_groups(state,engine.state)
    if not group_problem.is_empty():return {"ok":false,"reason":group_problem}
    var problem:=ConversationMemory.validate(state.memory)
    if not problem.is_empty():return {"ok":false,"reason":problem}
    if data.get("command_receipts",{}) is not Dictionary:return {"ok":false,"reason":"receipts"}
    for field: String in ["live","origins","anchors","poses"]:
        if data.get(field) is not Dictionary:return {"ok":false,"reason":"presence"}
    for id: String in data.poses:
        var pose: Variant=data.poses[id]
        if pose is not Dictionary or not engine.state.roster.has(id) or engine.state.roster[id].controller!="ai" or not CampGathering.point(pose.get("position",[])) or not GameStateData.number(pose.get("heading"),-1000000000,1000000000):return {"ok":false,"reason":"pose"}
    if not state.live.is_empty():
        var me: String=engine.state.controlled
        var npc: String=str(state.live.get("npc",""))
        if state.live.get("player")!=me or not engine.state.roster.has(npc) or engine.state.roster[npc].controller!="ai" or state.live.get("history") is not Array or state.live.get("expectations") is not Array or data.live.get(me,{}).get("partner")!=npc:return {"ok":false,"reason":"live"}
    return {"ok":true,"data":data,"engine":engine}

func restore(raw: String, allow_legacy := false) -> Dictionary:
    var decoded:=decode(raw,allow_legacy)
    if not decoded.ok:return decoded
    var data: Dictionary=decoded.data
    var sim:=SeasonSimulation.restore(decoded.engine.state,false,9,catalog)
    var host:=LocalGameSession.new(sim,sim.player_id)
    host.enable_island_conversations(data.slice)
    if data.has("physical_idols"):host.physical_idols=PhysicalIdols.new(host,data.physical_idols)
    host.island_poses=data.poses
    host.island_object_observations=data.get("physical_observations",{"version":1,"owners":{}}).duplicate(true)
    sim._receipts=data.get("command_receipts",{}).duplicate(true)
    sim._live=data.live.duplicate(true)
    sim._talk_origin=data.origins.duplicate(true)
    for origin: Dictionary in sim._talk_origin.values():
        if origin.get("p") is Array:origin.p=origin.p.map(func(n: Variant)->float:return float(n))
    sim._talk_anchor=data.anchors.duplicate(true)
    if host.island_slice.active():
        var live: Dictionary=host.island_slice.state.live
        sim.camps[sim.roster[live.player].location].conversations[live.player]=live.npc
    return {"ok":true,"session":host}

func inspect(slot: int) -> Dictionary:
    if slot<1 or slot>SLOTS:return {"status":"invalid_slot"}
    var loaded:=ConversationSeasonStore.load(root_for(slot))
    if not loaded.ok:return {"status":"empty" if loaded.reason=="none" else "corrupt","reason":loaded.reason,"recovery":loaded.recovery,"fingerprint":JSON.stringify(ConversationSeasonStore.manifest(root_for(slot))).sha256_text()}
    var decoded:=decode(loaded.raw)
    if not decoded.ok:return {"status":"corrupt","reason":decoded.reason,"fingerprint":loaded.raw.sha256_text()}
    var result: Dictionary=decoded.engine
    result.merge({"status":"valid","raw":loaded.raw,"save_revision":int(loaded.gen),"recovered":false,"fingerprint":loaded.raw.sha256_text()},true)
    return result

func write(slot: int, state: Dictionary, expected_revision: int) -> Dictionary:
    var previous:=inspect(slot)
    if previous.status not in ["valid","empty"] or int(previous.get("save_revision",0))!=expected_revision:return {"status":"conflict"}
    var sim: SeasonSimulation
    var slice: ConversationSlice
    var poses: Dictionary={}
    if live_session!=null:
        if live_session.island_slice==null or live_session.checkpoint()!=state:return {"status":"conflict"}
        sim=live_session._simulation;slice=live_session.island_slice;poses=live_session.island_poses
    else:
        if previous.status!="empty":return {"status":"session_required"}
        sim=SeasonSimulation.restore(state,false,9,catalog)
        slice=ConversationSlice.new(sim)
    var raw:=encode(sim,slice,poses,live_session.island_object_observations if live_session!=null else {},live_session.physical_idols.state if live_session!=null and live_session.physical_idols!=null else {})
    if sim!= (live_session._simulation if live_session!=null else null):
        sim.slice_command=Callable();sim.slice_view=Callable();sim.slice_objectives=Callable();slice.sim=null
    var checked:=decode(raw)
    if not checked.ok:return {"status":"invalid","reason":checked.reason}
    var result:=ConversationSeasonStore.write(raw,root_for(slot))
    return {"status":"valid","save_revision":result.gen} if result.ok else {"status":result.reason}

func erase(slot: int) -> bool:
    if slot<1 or slot>SLOTS:return false
    if not DirAccess.dir_exists_absolute(root_for(slot)):return true
    for file: String in DirAccess.get_files_at(root_for(slot)):
        if DirAccess.remove_absolute(root_for(slot)+"/"+file)!=OK:return false
    return true

func recover_slot(slot: int, generation: int) -> Dictionary:
    var result:=ConversationSeasonStore.recover(generation,root_for(slot))
    if not result.ok:return result
    return restore(result.raw)

## Explicit backup import to an empty M5 slot only. Rebind just the local guest
## principal; contestant identities and every genuinely existing record survive.
func import_archive(text: String, slot: int, principal: String) -> Dictionary:
    if inspect(slot).status!="empty":return {"ok":false,"reason":"choose_empty_slot"}
    var parser:=JSON.new()
    if parser.parse(text)!=OK or parser.data is not Dictionary:return {"ok":false,"reason":"not_an_export"}
    var value: Dictionary=parser.data
    if value.get("format")!=ConversationSeasonStore.EXPORT_FORMAT or value.get("archive") is not String or value.archive.sha256_text()!=value.get("sha256"):return {"ok":false,"reason":"corrupt_export"}
    if ConversationSeasonStore.census(value.archive)!=ConversationLab.canonical(value.get("counts",{})):return {"ok":false,"reason":"incomplete_export"}
    var loaded:=restore(value.archive,true)
    if not loaded.ok:return loaded
    var host: LocalGameSession=loaded.session
    var controlled:=host._simulation.contestant_for(host._simulation.player_id)
    host._simulation.player_id=principal
    host._simulation.roster[controlled].owner=principal
    host._principal=principal
    var raw:=encode(host._simulation,host.island_slice,host.island_poses,host.island_object_observations,host.physical_idols.state if host.physical_idols!=null else {})
    host.close_island_conversations()
    var checked:=decode(raw)
    if not checked.ok:return checked
    return ConversationSeasonStore.write(raw,root_for(slot))
