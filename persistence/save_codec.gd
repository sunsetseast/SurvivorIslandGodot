class_name SaveCodec
extends RefCounted

const SCHEMA := 2
const GAME_VERSION := "0.3.0"
const LEGACY_MAX_BYTES := 1_000_000
# Preserve every formerly valid v4 record while adding bounded v5 world state.
const V5_MAX_BYTES := 1_250_000
const MAX_BYTES := 1_500_000
const V7_MAX_BYTES := 2_500_000
const V8_MAX_BYTES := 2_750_000
# Phase 5E: v1-v8 caps stay exact; only v9 saves may use the larger cap (OD3).
const V9_MAX_BYTES := 3_250_000
const MAX_REVISION := 4_000_000_000

static func encode(state: Dictionary, revision: int, stamp: int) -> String:
    var payload := JSON.stringify({"schema": SCHEMA, "game_version": GAME_VERSION,
        "save_revision": revision, "timestamp": stamp, "state": state}, "", state.get("ruleset") == SurvivorSeasonConfiguration.RULESET, true)
    return JSON.stringify({"payload": payload, "sha256": payload.sha256_text()})

static func decode(raw: String, fixture_catalog: SurvivorContestantCatalog = null) -> Dictionary:
    var bad := {"status": "corrupt"}
    if raw.is_empty() or raw.length() > V9_MAX_BYTES:
        return bad
    var wrapper: Variant = _parse(raw)
    if wrapper is not Dictionary or wrapper.get("payload") is not String:
        return bad
    var payload: String = wrapper.payload
    if wrapper.get("sha256") != payload.sha256_text():
        return bad
    var envelope: Variant = _parse(payload)
    if envelope is not Dictionary or not GameStateData.integer(envelope.get("schema"), 1, MAX_REVISION):
        return bad
    if envelope.schema > SCHEMA:
        return {"status": "unsupported"}
    var state: Variant = envelope.get("state")
    if state is not Dictionary or not GameStateData.integer(envelope.get("save_revision"), 1, MAX_REVISION) \
            or not GameStateData.integer(envelope.get("timestamp"), 1, 4_102_444_800) \
            or envelope.get("game_version") is not String:
        return bad
    # JSON numbers decode as float: compare with ==/!= (Array membership is type-strict).
    var rv: Variant = state.get("ruleset_version")
    if rv != 9 and raw.length()>V8_MAX_BYTES: return bad
    if rv != 8 and rv != 9 and raw.length()>V7_MAX_BYTES: return bad
    if rv != 7 and rv != 8 and rv != 9 and raw.length() > MAX_BYTES: return bad
    if rv == 5 and raw.length() > V5_MAX_BYTES: return bad
    if rv != 5 and rv != 6 and rv != 7 and rv != 8 and rv != 9 and raw.length() > LEGACY_MAX_BYTES: return bad
    if state.get("ruleset") not in [SeasonSimulation.RULESET, SurvivorSeasonConfiguration.RULESET] or (rv != 1 and (state.get("ruleset") != SurvivorSeasonConfiguration.RULESET or (rv != 2 and rv != 3 and rv != 4 and rv != 5 and rv != 6 and rv != 7 and rv != 8 and rv != 9))):
        return {"status": "unsupported"}
    if envelope.schema == 1:
        # V1 stored camera/body pose without the dive flag.
        if state.get("pose") is Dictionary and not state.pose.is_empty():
            state.pose["underwater"] = false
        envelope.schema = SCHEMA
    if state.get("ruleset") == SurvivorSeasonConfiguration.RULESET:
        state = SurvivorContestantCatalog._integers(state)
        if state.get("configuration") is Dictionary and state.configuration.get("catalog") is String:
            state.configuration.catalog = SurvivorSeasonConfiguration.migrate_fingerprint(
                state.configuration.catalog, fixture_catalog if fixture_catalog != null else SurvivorContestantCatalog.new())
        envelope.state = state
    if not _valid_state(state,fixture_catalog):
        return bad
    envelope["status"] = "valid"
    return envelope

static func _valid_state(state: Dictionary, fixture_catalog: SurvivorContestantCatalog = null) -> bool:
    if state.get("ruleset_version",1)<7 and state.has("social_state"): return false
    if state.get("ruleset_version",1)<8 and state.has("tribal_dynamics"): return false
    if state.get("ruleset_version",1)<9 and state.has("social_exchange"): return false
    var tick: Variant = state.get("tick")
    if not GameStateData.identity(state.get("season_id")) or not GameStateData.identity(state.get("player_id")) \
            or not GameStateData.int64_text(state.get("seed")) or not GameStateData.int64_text(state.get("rng_state")) \
            or not GameStateData.integer(tick, 0, SeasonSimulation.MAX_TICK) \
            or not GameStateData.integer(state.get("revision"), tick, MAX_REVISION):
        return false
    if state.get("ruleset") == SurvivorSeasonConfiguration.RULESET:
        return _valid_configurable(state,fixture_catalog)
    if state.get("controlled") != SeasonCatalog.CONTROLLED or state.get("phase") != "camp" \
            or state.get("day") != floori(float(tick) / SeasonSimulation.TICKS_PER_DAY) + 1 \
            or state.get("tribes") != SeasonCatalog.TRIBES:
        return false
    # The technical ruleset fixes membership. A swap/merge ruleset will validate
    # allowed membership and participation transitions against its own catalog.
    var roster := SeasonCatalog.roster(state.player_id)
    if state.get("roster") != roster:
        return false
    if state.get("pose") != {} and not GameStateData.pose(state.get("pose")):
        return false
    var world: Variant = state.get("world")
    if world is not Dictionary or world.size() != SeasonCatalog.LOCATIONS.size():
        return false
    for location: String in SeasonCatalog.LOCATIONS:
        if not _valid_camp(world.get(location), roster, location, int(tick)):
            return false
    return true

static func _valid_camp(camp: Variant, roster: Dictionary, location: String, tick: int, living := false) -> bool:
    if camp is not Dictionary or not GameStateData.integer(camp.get("arrivals"), 0, MAX_REVISION):
        return false
    var objects: Variant = camp.get("objects")
    if objects is not Dictionary or objects.get("fire") is not Dictionary or objects.fire.get("lit") is not bool:
        return false
    var people: Variant = camp.get("people")
    if people is not Dictionary or people.size() != roster.values().filter(func(p: Dictionary) -> bool: return p.location == location).size():
        return false
    var claimed := {}
    for id: String in roster:
        if roster[id].location != location:
            continue
        var person: Variant = people.get(id)
        if person is not Dictionary or not GameStateData.integer(person.get("deadline"), 0, tick + (600 if living else 112)):
            return false
        if living:
            if person.has("remaining") and not GameStateData.integer(person.remaining, 1, 480): return false
            for key: String in ["site", "last_activity"]:
                if person.has(key) and not CampSimulation.ACTIVITIES.has(person[key]): return false
        var stage: Variant = person.get("stage")
        var activity: Variant = person.get("activity")
        if not stage in ["waiting", "travel", "occupied"] or activity is not String:
            return false
        if stage == "waiting":
            if not activity.is_empty():
                return false
        elif (roster[id].controller == "human" and not living) or not CampSimulation.ACTIVITIES.has(activity) or int(claimed.get(activity, 0)) >= (int(LivingCampRules.CAPACITY.get(activity, 1)) if living else 1):
            return false
        else:
            claimed[activity] = int(claimed.get(activity, 0)) + 1
        var journal: Variant = person.get("journal")
        if journal is not Array or journal.size() > CampSimulation.MAX_RECORDS:
            return false
        var receipts := {}
        for record: Variant in journal:
            if record is not Dictionary or not GameStateData.identity(record.get("id")) \
                    or not GameStateData.integer(record.get("tick"), 0, tick) \
                    or record.get("with") == id or not people.has(record.get("with")) \
                    or not CampSimulation.TOPICS.has(record.get("topic")) or record.get("reply") is not String \
                    or record.reply.length() > 512 or receipts.has(record.id):
                return false
            receipts[record.id] = true
    return true

static func _parse(text: String) -> Variant:
    var parser := JSON.new()
    return parser.data if parser.parse(text) == OK else null

static func _valid_configurable(state: Dictionary, fixture_catalog: SurvivorContestantCatalog = null) -> bool:
    if state.ruleset_version < 7 and state.has("social_state"): return false
    var config: Variant = state.get("configuration")
    if config is not Dictionary or config.get("tribes") is not Array or not GameStateData.integer(config.get("selected"), 1, 18) or config.get("information") not in SurvivorNewSeasonSetup.INFORMATION_MODES or config.get("seed") != state.seed:
        return false
    var catalog := fixture_catalog if fixture_catalog != null else SurvivorContestantCatalog.new()
    if config.get("catalog") != SurvivorSeasonConfiguration.fingerprint(catalog):
        return false
    var setup := SurvivorNewSeasonSetup.new()
    setup.selected_id = int(config.selected)
    setup.information_mode = config.information
    var division := SurvivorSeasonConfiguration.new()
    division.count = config.tribes.size()
    division.method = str(config.get("method", ""))
    division.tribes = config.tribes
    division.seed_value = int(config.seed)
    if not division.validate(catalog, setup.selected_id) or division.configuration(catalog, setup) != config:
        return false
    var roster := SurvivorSeasonConfiguration.roster_for(config, catalog, state.player_id)
    if state.get("roster") != roster or state.get("controlled") != str(setup.selected_id) or state.get("phase") != "camp" or state.get("day") != (LivingCampRules.calendar(int(state.get("calendar_seconds", 0))).day if state.ruleset_version >= 3 else floori(float(state.tick) / SeasonSimulation.TICKS_PER_DAY) + 1):
        return false
    var locations := {}
    for tribe: Dictionary in config.tribes:
        locations[tribe.id] = tribe.location
    if state.get("tribes") != locations or state.get("world") is not Dictionary or state.world.size() != locations.size() or state.get("pose") != {} and not GameStateData.pose(state.get("pose")):
        return false
    for location: String in locations.values():
        if not _valid_camp(state.world.get(location), roster, location, int(state.tick), state.ruleset_version >= 3):
            return false
    if state.ruleset_version in [2, 3, 4, 5, 6, 7, 8, 9]:
        if not SurvivorOpeningHandoff.valid(state, config, state.ruleset_version >= 3):
            return false
        for camp: Dictionary in state.world.values():
            if camp.objects.keys().size() != 2 or camp.objects.get("shelter") is not Dictionary \
                    or camp.objects.fire.size() != 2 or camp.objects.shelter.size() != 1 \
                    or not GameStateData.integer(camp.objects.fire.get("construction_level"), 0, 3) \
                    or not GameStateData.integer(camp.objects.shelter.get("construction_level"), 0, 4) \
                    or camp.objects.fire.lit and camp.objects.fire.construction_level == 0:
                return false
            if state.tick == 0 and camp.objects != {"fire":{"lit":false, "construction_level":0}, "shelter":{"construction_level":0}}:
                return false
        if state.ruleset_version >= 3:
            if not GameStateData.integer(state.get("calendar_seconds"), 0, 40_000_000_000) or not CampResources.valid(state.get("tribal_inventory"), locations, state.get("transaction_state"), state.ruleset_version >= 4, state.ruleset_version >= 5):
                return false
            var conditions: Variant = state.get("conditions")
            if conditions is not Dictionary or conditions.size() != roster.size(): return false
            for id: String in roster:
                if conditions.get(id) is not Dictionary or conditions[id].size() != 4: return false
                for key: String in ["nutrition", "hydration", "energy", "health"]:
                    if not GameStateData.integer(conditions[id].get(key), 0, LivingCampRules.MAXIMUM): return false
        if state.ruleset_version >= 4:
            if not CampResources.valid_runtime(state.tribal_inventory, state.season_id, state.ruleset_version >= 5) or not PersonalWater.valid(state.get("water_state"), roster, state.tribal_inventory, state.world, int(state.tick), int(state.day)): return false
        if state.ruleset_version >= 5:
            for actor: String in state.get("gathering_state", {}).get("actions", {}):
                if not roster.has(actor) or state.world[roster[actor].location].people[actor].stage != "waiting" or state.water_state.reservations.has(actor): return false
        if state.ruleset_version >= 6:
            if not state.get("gathering_state",{}).has("harvesting"): return false
            for r: Dictionary in state.water_state.reservations.values():
                if state.tribal_inventory[r.tribe][r.instance].type=="machete": return false
        if state.ruleset_version == 5 and state.get("gathering_state",{}).has("harvesting"): return false
        if state.ruleset_version >= 5 and not CampGathering.valid(state.get("gathering_state"), roster, state.tribal_inventory, int(state.day), int(state.tick)): return false
        if state.ruleset_version>=5 and state.pose.get("underwater",false) and CampGathering.held(state.gathering_state,state.controlled)!="": return false
    elif state.has("inventory_version") or state.has("tribal_inventory") or state.has("opening_history") or state.has("initialization"):
        return false
    if state.ruleset_version >= 7:
        var cursors := {"harvest":state.get("gathering_state",{}).get("harvesting",{}).get("sequence",-1),"delivery":state.get("gathering_state",{}).get("sequence",-1),"water":state.get("water_state",{}).get("completion",-1)}
        var topics: Dictionary=SocialExchange.topics() if state.ruleset_version>=9 else CampSimulation.TOPICS
        if not SocialState.valid(state.get("social_state"),state.get("roster",{}),int(state.tick),int(state.day),cursors,state.get("gathering_state",{}).get("harvesting",{}).get("sources",{}),topics): return false
    if state.ruleset_version>=8:
        if not TribalDynamics.valid(state.get("tribal_dynamics"),roster,int(state.tick),int(state.day),state.gathering_state.harvesting.sources): return false
        for record: Dictionary in state.tribal_dynamics.agreements.values():
            if record.status!="fulfilled": continue
            var parts: PackedStringArray=record.outcome.split(":")
            if int(parts[1])>int(state.social_state.cursors[parts[0]]): return false
            var events: Array=state.gathering_state.events if parts[0]=="delivery" else state.water_state.events
            var found := false
            for event: Dictionary in events:
                if int(event.id)!=int(parts[1]): continue
                found=true
                var worker: String=event.transporter if parts[0]=="delivery" else event.actor
                if worker!=record.helper or int(event.tick)!=int(record.outcome_tick): return false
            # Older evicted references remain bounded by the durable source cursor.
            # Within the retained range an absent reference is not a real outcome.
            if not found and not events.is_empty() and int(parts[1])>=int(events[0].id): return false
    if state.ruleset_version>=9 and (not SocialExchange.valid(state.get("social_exchange"),roster,int(state.tick),int(state.day)) or not SocialExchange.valid_topics(state.social_state,roster)): return false
    return true
