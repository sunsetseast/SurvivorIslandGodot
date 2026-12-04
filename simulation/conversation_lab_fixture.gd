class_name ConversationLabFixture
extends RefCounted
## Phase 5E.1 Conversation Laboratory: synthetic contestants only (OWNER D6).
## Role-named fixtures with neutral ratings; never reads the private cast and
## never acts as a cast fallback. The catalog file lives in the Lab's own
## user:// folder, apart from every save namespace.

const DIRECTORY := "user://conversation-lab"
const CATALOG_PATH := DIRECTORY + "/fixture-catalog.json"
const CAST_SIZE := 18
const NEUTRAL := 5
## Catalog validation needs a portrait path; nothing exists or is loaded there.
const PORTRAIT := "res://private_cast/portraits/lab-synthetic.webp"

## Synthetic catalog entries: "Castaway 01".."Castaway 18", every rating NEUTRAL.
static func entries() -> Array:
    var result: Array = []
    for index in CAST_SIZE:
        var attributes := {}
        var totals := {}
        for group: String in SurvivorContestantCatalog.GROUPS:
            for key: String in SurvivorContestantCatalog.GROUPS[group]:
                attributes[key] = NEUTRAL
            if group in ["Physical", "Mental", "Social"]:
                totals[group] = NEUTRAL * SurvivorContestantCatalog.GROUPS[group].size()
        var defaults := {}
        for key: String in SurvivorContestantCatalog.DEFAULT_FIELDS:
            match SurvivorContestantCatalog.DEFAULT_FIELDS[key]:
                TYPE_INT: defaults[key] = 0
                TYPE_BOOL: defaults[key] = true
                TYPE_ARRAY: defaults[key] = []
                _: defaults[key] = null
        result.append({"id":index + 1, "name":"Castaway %02d" % (index + 1),
            "gender":"male" if index % 2 == 0 else "female", "trait":["Physical", "Mental", "Social"][index / 6],
            "style":"Synthetic", "original_season":"Lab", "appearance_season":"Lab", "attributes":attributes,
            "totals":totals, "defaults":defaults, "portrait_path":PORTRAIT, "model_path":""})
    return result

static func catalog() -> SurvivorContestantCatalog:
    DirAccess.make_dir_recursive_absolute(DIRECTORY)
    var file := FileAccess.open(CATALOG_PATH, FileAccess.WRITE)
    if file == null:
        return SurvivorContestantCatalog.new(CATALOG_PATH)
    file.store_string(JSON.stringify({"version":1, "entries":entries()}))
    file.close()
    return SurvivorContestantCatalog.new(CATALOG_PATH)

static func configuration(cast: SurvivorContestantCatalog, seed_value: int, tribes: int, selected := 1) -> Dictionary:
    var setup := SurvivorNewSeasonSetup.new()
    setup.selected_id = selected
    var division := SurvivorSeasonConfiguration.new()
    division.seed_value = seed_value
    division.count = tribes
    division.assign(cast)
    return division.configuration(cast, setup)

## A completed synthetic marooning result (no player marooning, no physics):
## every own-tribe member arrived, nothing loaded, reward unclaimed. Goes
## through the real SurvivorOpeningHandoff validation.
static func opening(config_value: Dictionary, cast: SurvivorContestantCatalog) -> Dictionary:
    var roster := {}
    var stations := {}
    var paths := {}
    var anchors: Array[Vector3] = []
    for index in 50:
        anchors.append(Vector3(index, 2, 0))
    var own := ""
    for tribe: Dictionary in config_value.tribes:
        stations[tribe.id] = Vector3.ZERO
        paths[tribe.id] = {"raft_id":tribe.id, "raft_mount":Vector3.ZERO, "heading":0,
            "destination":Vector3(0, 0, 180), "shore_center":Vector3(0, 0, 172),
            "stop_position":Vector3(0, 0, 158), "route_id":tribe.id + "-shore"}
        for member: Variant in tribe.members:
            roster[int(member)] = {"tribe":tribe.id, "position":Vector3.ZERO, "attributes":cast.get_by_id(int(member)).attributes}
        if int(config_value.selected) in tribe.members:
            own = tribe.id
    var session := MarooningSession.new()
    session.configure(config_value, roster, anchors, stations, [], paths, Vector3(0, 0, 100))
    session.ready()
    session.start(false)
    session.elapsed = 170.0
    session.scramble.advance_to(session.elapsed)
    session.race.elapsed = session.elapsed
    session.race.reward.merge({"status":"unclaimed", "location":"unclaimed", "time":150.0}, true)
    session.sync_cargo()
    for member: Variant in config_value.tribes.filter(func(t: Dictionary) -> bool: return t.id == own)[0].members:
        session.race.actors[int(member)].arrived = true
        session.race.actors[int(member)]["arrival_time"] = 170.0
    var raft: Dictionary = session.race.rafts[own]
    raft.arrived = true
    raft.arrival_time = 160.0
    raft.launch_time = 60.0
    raft.launch_reason = "collection_closed"
    raft.state = "regrouped"
    raft.cargo_location = "shore"
    for id: String in raft.cargo_ids:
        raft.delivered_ids[id] = true
    session.race.phase = MarooningRace.Phase.ARRIVAL_COMPLETE
    session.state = MarooningSession.State.COMPLETE
    return SurvivorOpeningHandoff.build(session.result(), config_value, cast)
