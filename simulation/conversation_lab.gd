class_name ConversationLab
extends RefCounted
## Phase 5E.1 M1 Conversation Laboratory. Drives the REAL Phase 5E engine
## (SeasonSimulation talk.* commands, SocialExchange, SocialInitiative,
## ConversationTemplates/Lines, ConversationTuning) on synthetic fixtures.
## Read-only: it issues the same commands the camp UI issues and reads public
## state; it adds no season-RNG draws (the engine's own draws are unchanged), so
## a scenario replays identically. Nothing here is saved to any slot.
##
## Owner-only gate (modeled on V9_TEST_PATHWAY): a preview build flag written
## by ci/build-tonsai.sh (SURVIVOR_CONVERSATION_LAB=1) AND ?convlab=1 on the web.

const FORMAT := 2
const ENGINE_COMMIT := "cedc8f96e25514c905f2e447b2ddd4712733cfd9"
const HARNESS_VERSION := "5E.1-M1-1"
const SETTING := "survivor_phase5e_lab/conversation_lab"
const QUERY := "convlab"
const MAX_STEP_TICKS := 4800
const PRESENT := "direct"

static func enabled(build_flag: bool, web: bool, query_value: String) -> bool:
    return build_flag and web and query_value == "1"

var scenario: Dictionary = {}
var sim: SeasonSimulation
var roles: Dictionary = {}      # role -> contestant id
var names: Dictionary = {}      # contestant id -> role
var trace: Array = []
var transcript: Array = []
var error := ""
var _separated: Dictionary = {} # "a|b" -> true while the pair cannot see each other
var _previous: Array = []
var _exchange := ""
var _sequence := 0
var _edges: Dictionary = {}
var _memory_sizes: Dictionary = {}
var _claim_sizes: Dictionary = {}
var observations: Array = []
var _command_log: Array = []
var _event_cursor := 0
var _physical := true
var _player_proxy := false
var _proxy_rng := RandomNumberGenerator.new()
## Phase 5E.1 M2: experimental slice (ruleset 10) on the same real season.
var slice: ConversationSlice
var _slice_cursor := 0

## Builds the season for `scenario_value` and applies its setup. False on error.
func start(scenario_value: Dictionary) -> bool:
    scenario = scenario_value.duplicate(true)
    trace.clear()
    observations.clear()
    _command_log.clear()
    _sequence = 0
    _event_cursor = 0
    _physical = true
    _player_proxy = false
    transcript.clear()
    error = ""
    _previous = []
    _exchange = ""
    _separated.clear()
    slice = null
    _slice_cursor = 0
    var seed_value := int(scenario.get("seed", 42))
    var cast := ConversationLabFixture.catalog()
    if not cast.available:
        return _fail("fixture catalog unavailable")
    var config := ConversationLabFixture.configuration(cast, seed_value, int(scenario.get("tribes", 2)), int(scenario.get("selected_player",1)))
    if config.is_empty():
        return _fail("fixture configuration invalid")
    sim = ConversationLabSimulation.new("1".repeat(32), ("%032x" % seed_value).right(32), seed_value)
    sim.configure(config, cast)
    _assign_roles()
    for role: String in scenario.get("cast", {}):
        if not roles.has(role):
            return _fail("unknown cast role " + role)
        var person: Dictionary = sim.roster[roles[role]]
        var spec: Dictionary = scenario.cast[role]
        if spec.has("name"): person.name = str(spec.name)
        for key: String in spec.get("attributes", {}):
            if not person.attributes.has(key):
                return _fail("unknown attribute " + key)
            person.attributes[key] = clampi(int(spec.attributes[key]), 1, 10)
    if not sim.initialize_opening(ConversationLabFixture.opening(config, cast), ConversationTuning.RULESET_VERSION):
        return _fail("opening rejected")
    var location: String = sim.roster[player()].location
    sim.social_physical_locations = [location]
    sim.dynamics_observer = func(a: String, b: String, _l: String, _m: String) -> bool: return not _separated.has(a + "|" + b)
    _snapshot_state()
    for step: Dictionary in scenario.get("setup", []):
        if not _setup(step):
            return false
    _snapshot_state()
    return true

func player() -> String:
    return sim.contestant_for(sim.player_id)

## Runs every scripted step. Returns the report (trace, transcript, metrics, hash).
func run_all() -> Dictionary:
    if error.is_empty():
        for step: Dictionary in scenario.get("steps", []):
            apply(step)
            if not error.is_empty(): break
    return report()

## One step (scripted or interactive); appends one trace entry and returns it.
func apply(step: Dictionary) -> Dictionary:
    var entry := {"index":trace.size(), "op":str(step.get("op", "")), "step":step.duplicate(true)}
    var result := {}
    var view := sim.conversation_view(sim.player_id).duplicate(true)
    entry["opportunities"] = sim.opportunities(player(),str(view.get("with",_id("partner")))).duplicate(true)
    entry["expected_subjects"] = _owners().filter(func(id: String) -> bool: return id != player() and id != str(view.get("with",_id("partner"))) and sim.roster[id].status == "active")
    match entry.op:
        "inspect":
            var owner := _id(step.get("owner","player"))
            var snapshot := {"projection_audit":_projection_audit(),"label":step.get("label","probe"),"tick":sim.tick,"day":sim.day(),"owner":owner,"view":sim.conversation_view(sim.player_id).duplicate(true),"social_bytes":JSON.stringify(sim.social_exchange).to_utf8_buffer().size(),"history":sim.social_exchange.history.get(owner,[]).duplicate(true),"expectations":sim.social_exchange.expectations.get(owner,[]).duplicate(true),"claims":sim.social_exchange.claims.get(owner,[]).duplicate(true),"projection":SocialExchange.projection(sim.social_exchange,owner),"profile":sim._profiles[owner].duplicate(true),"attributes":sim.roster[owner].attributes.duplicate(true),"opportunities":sim.opportunities(owner,player() if owner != player() else _id("partner")),"social_memories":SocialState.projection(sim.social_state,owner),"presence_context":{"physical":_physical,"player_anchor":sim._social_occupied_anchor(player()),"player_available":SocialInitiative.available(sim,player()),"own_routes":sim.gathering_state.routes.keys().filter(func(id: String) -> bool: return _owners().has(id))}}
            if step.get("include_sightings",false): snapshot["sightings"] = sim.social_exchange.sightings.get(owner,[]).duplicate(true)
            observations.append(snapshot)
            result = {"ok":true}
        "fixture":
            result = {"ok":_setup(step.fixture)}
        "forced_approach":
            var npc := _id(step.get("from","partner"))
            var target := _id(step.get("to","player"))
            var observer := sim as ConversationLabSimulation
            observer.lab_context = "forced_fixture"
            var subject := _id(step.get("subject",""))
            if step.get("motive","") == "share_news" and subject.is_empty():
                for memory: Dictionary in sim.social_state.owners[npc].memories:
                    if int(memory.kind) <= 4 and memory.subject != target and memory.subject != npc:
                        subject = str(memory.id)
                        break
            sim.social_exchange.intentions[npc] = {"m":step.get("motive","bond"),"to":target,"st":"seek","ev":"lab:"+str(_sequence),"s":subject,"at":sim.tick,"n":0,"r":-1,"day":sim.day()}
            result = {"ok":sim._intention_try(npc)}
            observer.lab_context = "scheduled"
        "restore_probe":
            var before := JSON.stringify(canonical(sim.snapshot()),"",true)
            var catalog := ConversationLabFixture.catalog()
            var envelope := SaveCodec.decode(SaveCodec.encode(sim.snapshot(),maxi(1,sim.revision),1),catalog)
            var restored := SeasonSimulation.restore(envelope.state,true,9,catalog) if envelope.get("status","") == "valid" else null
            var same := restored != null and before==JSON.stringify(canonical(restored.snapshot()),"",true)
            observations.append({"label":"restore","tick":sim.tick,"codec_status":envelope.get("status","unknown"),"snapshot_equal":same,"live_before":sim._live.size(),"live_after":restored._live.size() if restored != null else -1})
            var differences: Array = []
            if restored != null:
                var original := sim.snapshot()
                var loaded := restored.snapshot()
                for key: String in original:
                    if JSON.stringify(canonical(original[key]),"",true) != JSON.stringify(canonical(loaded.get(key)),"",true): differences.append(key)
                observations.back()["social_equal"] = JSON.stringify(canonical(original.social_exchange),"",true) == JSON.stringify(canonical(loaded.social_exchange),"",true)
            observations.back()["different_fields"] = differences
            observations.back()["continuation"] = _continuity(restored) if scenario.get("id","") == "L15" and restored != null else "Not executed: probe must not mutate the measured live season. Transient live talks are intentionally released on restore."
            result = {"ok":same}
        "begin":
            result = _send({"kind":"talk.begin", "target":_id(step.get("with", "partner")), "privacy":str(step.get("privacy", "open"))})
        "act":
            if not view.get("active", false):
                result = {"ok":false, "reason":"no_conversation"}
            else:
                var intent := _pick_intent(view, str(step.get("intent", "@first")))
                var subject := _pick_subject(view, intent, str(step.get("subject", "")))
                entry["chosen"] = {"intent":intent, "subject":subject, "subject_role":names.get(subject, "")}
                result = _send({"kind":"talk.act", "target":view.with, "exchange":view.exchange, "step":view.step, "intent":intent, "subject":subject})
        "answer_request":
            result = _send({"kind":"talk.request", "target":view.get("with", ""), "exchange":view.get("exchange", ""), "answer":str(step.get("answer", "agree"))})
        "answer_invitation":
            var invitation: Dictionary = view.get("invitation", {})
            result = _send({"kind":"talk.answer", "target":invitation.get("from", ""), "token":invitation.get("token", ""), "answer":str(step.get("answer", "accept"))})
        "end":
            result = _send({"kind":"talk.end", "target":view.get("with", _id(step.get("with", "partner")))})
        "advance":
            result = {"ok":true, "ticks":_advance(int(step.get("ticks", 1)), "")}
        "wait_invitation":
            var waited := _advance(int(step.get("max_ticks", 400)), "invitation")
            result = {"ok":sim.conversation_view(sim.player_id).has("invitation"), "ticks":waited}
        "separate", "rejoin":
            if entry.op == "separate" and step.get("evidence","") == "player":
                sim.gathering_state.positions[player()] = [100.0,0.0,0.0]
            for pair: String in [_id(step.get("a", "player")) + "|" + _id(step.get("b", "partner")), _id(step.get("b", "partner")) + "|" + _id(step.get("a", "player"))]:
                if entry.op == "separate": _separated[pair] = true
                else: _separated.erase(pair)
            result = {"ok":true}
        "slice_begin":
            var npc := _id(step.get("with", "partner"))
            result = _send({"kind":"talk.begin", "target":npc, "privacy":str(step.get("privacy", "open"))})
            if result.get("ok", false) and not _slice().open(npc, "player", "", str(step.get("privacy", "open"))): result = {"ok":false, "reason":"slice_open_failed"}
        "slice_approach":
            # Real initiative path: held intention -> _intention_try -> consent card -> talk.answer.
            var npc := _id(step.get("from", "partner"))
            var motive := str(step.get("motive", "bond"))
            sim.social_exchange.intentions[npc] = {"m":motive, "to":player(), "st":"seek", "ev":"lab:" + str(_sequence), "s":"", "at":sim.tick, "n":0, "r":-1, "day":sim.day()}
            var invited := sim._intention_try(npc)
            var card: Dictionary = sim.conversation_view(sim.player_id).get("invitation", {})
            result = {"ok":false, "reason":"no_invitation"} if not invited or card.is_empty() else _send({"kind":"talk.answer", "target":card.from, "token":card.token, "answer":"accept"})
            if result.get("ok", false) and not _slice().open(npc, "npc", motive, "aside"): result = {"ok":false, "reason":"slice_open_failed"}
        "choose":
            var key := str(step.get("key", ""))
            if key.contains(":@"): key = key.get_slice(":@", 0) + ":" + _id(key.get_slice(":@", 1))
            if key.begins_with("@"):
                var sel := _slice().selection()
                var pool: Array = sel.get("primary", [])
                key = str(pool[clampi(int(key.substr(1)), 0, pool.size() - 1)].key) if not pool.is_empty() else ""
            entry["chosen"] = {"key":key, "subject":_id(step.get("subject", "")) if not str(step.get("subject", "")).is_empty() else ""}
            result = _send({"kind":"talk.choose", "target":_slice().state.live.npc,"key":key,"subject":entry.chosen.subject,"exchange":_slice().state.live.id,"step":_slice().state.live.beats})
        "play_until_close":
            # Harness loop (not a gameplay cap): take primary[policy] until the
            # exchange closes; reaching `max` is reported as an engine gap.
            var count := 0
            result = {"ok":true, "reason":""}
            while _slice().active() and count < int(step.get("max", 40)):
                var sel := _slice().selection()
                var pool: Array = sel.get("primary", [])
                if pool.is_empty(): pool = sel.get("free", [])
                var index := int(step.get("index", 0)) % pool.size()
                result = _slice().choose(str(pool[index].key))
                count += 1
            if _slice().active(): _slice().gaps.append({"reason":"harness_bound", "exchange":int(_slice().state.live.id), "tick":sim.tick})
            result["choices"] = count
        "slice_leave":
            result = _slice().leave()
        _:
            result = {"ok":false, "reason":"unknown_op"}
    return _finish(entry,result,view)

func _slice() -> ConversationSlice:
    if slice == null: slice = ConversationSlice.new(sim)
    return slice

## Same report as apply(), with frame yields only between simulation ticks.
## Presentation can pause long observation windows without changing simulation.
var paused := false
func apply_timed(step: Dictionary, tree: SceneTree) -> Dictionary:
    if step.get("op","") not in ["advance","wait_invitation"]: return apply(step)
    var entry := {"index":trace.size(),"op":str(step.op),"step":step.duplicate(true)}
    var view := sim.conversation_view(sim.player_id).duplicate(true)
    entry["opportunities"] = sim.opportunities(player(),str(view.get("with",_id("partner")))).duplicate(true)
    entry["expected_subjects"] = _owners().filter(func(id: String) -> bool: return id != player() and id != str(view.get("with",_id("partner"))) and sim.roster[id].status == "active")
    var waiting: bool = step.op == "wait_invitation"
    var limit := clampi(int(step.get("max_ticks",400) if waiting else step.get("ticks",1)),0,MAX_STEP_TICKS)
    var count := 0
    while count < limit and sim != null:
        if paused:
            await tree.process_frame
            continue
        if waiting and sim.conversation_view(sim.player_id).has("invitation"): break
        count += _advance(mini(16,limit-count),"invitation" if waiting else "")
        await tree.process_frame
    if sim == null: return {}
    return _finish(entry,{"ok":sim.conversation_view(sim.player_id).has("invitation") if waiting else true,"ticks":count},view)

func _finish(entry: Dictionary, result: Dictionary, view: Dictionary) -> Dictionary:
    entry["before"] = _view_summary(view)
    entry["commands"] = _command_log.duplicate(true)
    _command_log.clear()
    entry["engine_events"] = (sim as ConversationLabSimulation).lab_events.slice(_event_cursor).duplicate(true)
    entry["ok"] = bool(result.get("ok", false))
    entry["reason"] = str(result.get("reason", ""))
    entry["event"] = result.get("event", {})
    if result.has("ticks"): entry["ticks"] = result.ticks
    entry["tick"] = sim.tick
    entry["day"] = sim.day()
    entry["lines"] = _collect_lines(entry)
    if slice != null:
        entry["slice"] = {"selection":slice.selection(), "gaps":slice.gaps.duplicate(true), "closed":result.get("closed", "")}
        for line: Dictionary in slice.line_log.slice(_slice_cursor):
            var row := {"step":entry.index, "speaker":str(line.speaker), "role":names.get(str(line.speaker), ""), "name":str(line.name), "intent":str(line.move), "response":"slice", "text":str(line.text)}
            entry.lines.append(row)
            transcript.append(row)
        _slice_cursor = slice.line_log.size()
    entry["view"] = _view_summary(sim.conversation_view(sim.player_id))
    entry["state"] = _state_delta()
    if scenario.get("id","") == "L11":
        entry["owner_projections"] = {}
        for owner: String in _owners(): entry.owner_projections[names[owner]] = SocialExchange.projection(sim.social_exchange,owner)
    _event_cursor = (sim as ConversationLabSimulation).lab_events.size()
    trace.append(entry)
    return entry

## Full report: identical scenario + engine => identical `hash`.
func report() -> Dictionary:
    var body := {"format":FORMAT, "scenario":scenario.get("id", ""), "title":scenario.get("title", ""),
        "placeholder":bool(scenario.get("placeholder", false)), "error":error,
        "roles":_role_table(), "trace":trace.duplicate(true), "transcript":transcript.duplicate(true),
        "ruleset":sim.ruleset_version if sim != null else 0,"engine_commit":ENGINE_COMMIT,"harness_version":HARNESS_VERSION,"definition":scenario.duplicate(true),"observations":observations.duplicate(true),"engine_events":(sim as ConversationLabSimulation).lab_events.duplicate(true) if sim is ConversationLabSimulation else []}
    body["metrics"] = ConversationLabMetrics.compute(body)
    body["assessment"] = ConversationLabAssessment.compute(body)
    body["expectations"] = ConversationLabMetrics.expectations(body, scenario.get("expect", []))
    body["hash"] = JSON.stringify(canonical(body), "", true).sha256_text()
    return body

## Releases the season (the presence observer refers back to this Lab).
func close() -> void:
    if sim != null: sim.dynamics_observer = Callable()
    slice = null
    sim = null

## Interactive helper for the shell: the engine's own choices right now.
func choices() -> Array:
    return sim.conversation_view(sim.player_id).get("choices", [])

func view() -> Dictionary:
    return sim.conversation_view(sim.player_id)

# ------------------------------------------------------------------ internals

func _fail(message: String) -> bool:
    error = message
    return false

func _assign_roles() -> void:
    roles.clear()
    names.clear()
    var me := player()
    roles["player"] = me
    var mates: Array = []
    var rivals: Array = []
    for id: String in sim.roster:
        if id == me: continue
        if sim.roster[id].tribe == sim.roster[me].tribe: mates.append(id)
        else: rivals.append(id)
    var labels := ["partner", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth"]
    for i in mates.size():
        roles[labels[i] if i < labels.size() else "mate%d" % i] = mates[i]
    for i in rivals.size():
        roles["rival%d" % i] = rivals[i]
    for role: String in roles:
        names[roles[role]] = role

func _role_table() -> Dictionary:
    var table := {}
    for role: String in roles:
        var id: String = roles[role]
        table[role] = {"id":id, "name":str(sim.roster[id].name), "tribe":str(sim.roster[id].tribe)}
    return table

func _id(value: Variant) -> String:
    var text := str(value)
    return roles.get(text, text)

func _send(request: Dictionary) -> Dictionary:
    _sequence += 1
    request["actor"] = player()
    request["id"] = ("lab:%s:%d" % [scenario.get("id", ""), _sequence]).md5_text()
    var target: Variant = request.get("target")
    _command_log.append(request.duplicate(true))
    return sim.command(sim.player_id, request, {"target":target, "location":sim.roster[player()].location, "distance":1.0, "accessible":true})

func _advance(ticks: int, until: String) -> int:
    var location: String = sim.roster[player()].location
    var count := 0
    for i in clampi(ticks, 0, MAX_STEP_TICKS):
        if until == "invitation" and sim.conversation_view(sim.player_id).has("invitation"): break
        # The idle player drinks from the canteen like a real player would, so
        # thirst alone never removes them from NPC initiative (_practical_safe).
        var me := player()
        if int(sim.conditions[me].hydration) <= 75 * LivingCampRules.SCALE and not sim.camps[location].conversations.has(me): sim.drink_canteen(me)
        var physical: Array[String] = []
        if _physical: physical.append(location)
        if _player_proxy:
            # Reuse the established initiative-report human proxy. Only the
            # synthetic player's input is automated, on its OWN explicit RNG.
            var camp: CampSimulation = sim.camps[location]
            if camp.people[me].stage != "occupied" and not camp.conversations.has(me) and not sim.social_exchange.invitations.has(me):
                var previous: Dictionary = camp.people[me].duplicate(true)
                var profile: Dictionary = sim._profiles[me].duplicate()
                profile["water_available"] = false
                camp.schedule(me,sim.tick,false,_proxy_rng,sim.conditions[me],profile)
                if previous != camp.people[me]:
                    (sim as ConversationLabSimulation).lab_events.append({"kind":"player_proxy_input","tick":sim.tick,"activity":str(camp.people[me].activity),"stage":str(camp.people[me].stage)})
        sim.advance_locations(physical)
        count += 1
    return count

func _pick_intent(view_value: Dictionary, wanted: String) -> String:
    var choices_value: Array = view_value.get("choices", [])
    if wanted == "@keyed":
        return str(choices_value[SocialExchange.roll(str(scenario.seed),str(_sequence))%choices_value.size()].intent) if not choices_value.is_empty() else ""
    if wanted == "@follow_up":
        for choice: Dictionary in choices_value:
            if choice.follow_up: return choice.intent
        wanted = "@first"
    if wanted == "@first":
        return str(choices_value[0].intent) if not choices_value.is_empty() else ""
    return wanted

func _pick_subject(view_value: Dictionary, intent: String, wanted: String) -> String:
    var offered: Array = view_value.get("options", {}).get(intent, [])
    if wanted == "@first": return str(offered[0]) if not offered.is_empty() else ""
    return _id(wanted) if not wanted.is_empty() else ""

## Every beat is captured as it happens: the engine keeps only the last 12
## transcript rows, so each step takes the rows after the longest overlap with
## the previous capture (cap-safe), never the transcript at the end.
func _collect_lines(entry: Dictionary) -> Array:
    var view_value := sim.conversation_view(sim.player_id)
    var lines: Array = []
    var active: bool = view_value.get("active", false)
    var live: Array = view_value.get("transcript", []) if active else []
    if active and str(view_value.exchange) != _exchange:
        _exchange = str(view_value.exchange)
        _previous = []
    var overlap := mini(_previous.size(), live.size())
    while overlap > 0 and _previous.slice(_previous.size() - overlap) != live.slice(0, overlap):
        overlap -= 1
    for i in range(overlap, live.size()):
        lines.append(_line(live[i]))
    _previous = live.duplicate(true)
    # A closing reply exists only on the event once the live record is gone.
    var event: Dictionary = entry.get("event", {})
    if not active and str(event.get("type", "")) in ["conversation_closed", "conversation_beat"] and not str(event.get("reply", "")).is_empty() \
            and not lines.any(func(l: Dictionary) -> bool: return l.text == str(event.reply)):
        lines.append({"speaker":str(event.with), "role":names.get(str(event.with), ""), "name":str(sim.roster[str(event.with)].name) if sim.roster.has(str(event.with)) else "",
            "intent":str(event.get("intent", "_close")), "response":str(event.get("response", "")), "text":str(event.reply)})
    if not active:
        _exchange = ""
        _previous = []
    for observed: Dictionary in (sim as ConversationLabSimulation).lab_events.slice(_event_cursor):
        if observed.kind == "resolved_move" and observed.speaker != player() and observed.listener != player() and not str(observed.result.get("text","")).is_empty():
            lines.append({"speaker":observed.listener,"role":names.get(observed.listener,""),"name":sim.roster[observed.listener].name,"intent":observed.result.intent,"response":observed.result.response,"text":observed.result.text,"npc_to_npc":true,"listener":observed.speaker})
    for line: Dictionary in lines:
        line["step"] = entry.index
        transcript.append(line)
    return lines

func _line(row: Dictionary) -> Dictionary:
    var speaker := str(row.get("speaker", ""))
    return {"speaker":speaker, "listener":player() if speaker != player() else str(sim.conversation_view(sim.player_id).get("with","")), "role":names.get(speaker, ""), "name":str(sim.roster[speaker].name) if sim.roster.has(speaker) else "",
        "intent":str(row.get("intent", "")), "response":str(row.get("response", "")), "text":str(row.get("text", ""))}

func _view_summary(view_value: Dictionary) -> Dictionary:
    var summary := {"active":bool(view_value.get("active", false))}
    if summary.active:
        summary.merge({"with":names.get(str(view_value.with), str(view_value.with)), "step":int(view_value.step), "beats_left":int(view_value.beats_left),
            "follow_ups":view_value.get("follow_ups", []).duplicate(), "options":view_value.get("options", {}).keys(),
            "choices":view_value.get("choices",[]).duplicate(true),"option_subjects":view_value.get("options",{}).duplicate(true),"request":view_value.get("request", {}).duplicate(true), "agreement":view_value.get("agreement", {}).duplicate(true)})
    for key: String in ["closed", "invitation", "invitation_closed"]:
        if view_value.has(key): summary[key] = view_value[key].duplicate(true)
    return summary

## Tribe-local owners whose state the inspector shows (player's tribe).
func _owners() -> Array:
    var tribe: String = sim.roster[player()].tribe
    return sim.roster.keys().filter(func(id: String) -> bool: return sim.roster[id].tribe == tribe)

func _snapshot_state() -> void:
    _edges.clear()
    for owner: String in _owners():
        _memory_sizes[owner] = int(sim.social_state.owners[owner].sequence) if sim.social_state.owners[owner].has("sequence") else sim.social_state.owners[owner].memories.size()
        _claim_sizes[owner] = sim.social_exchange.claims.get(owner, []).size()
        for subject: String in sim.social_state.owners[owner].edges:
            _edges[owner + ">" + subject] = sim.social_state.owners[owner].edges[subject].scores.duplicate()

## Relationship deltas, new memory records, new claims and NPC intentions since
## the previous step (owner-local views; the Lab inspector is owner-only).
func _state_delta() -> Dictionary:
    var deltas := {}
    var memories := {}
    var claims := {}
    var intentions := {}
    for owner: String in _owners():
        var bucket: Dictionary = sim.social_state.owners[owner]
        for subject: String in bucket.edges:
            var now: Array = bucket.edges[subject].scores
            var before: Array = _edges.get(owner + ">" + subject, [0, 0, 0, 0])
            var change: Array = []
            var moved := false
            for i in now.size():
                change.append(int(now[i]) - int(before[i]))
                moved = moved or change[i] != 0
            if moved: deltas[names.get(owner, owner) + ">" + names.get(subject, subject)] = change
        var size: int = int(bucket.sequence) if bucket.has("sequence") else bucket.memories.size()
        var fresh: int = size - int(_memory_sizes.get(owner, size))
        if fresh > 0:
            var rows := SocialState.projection(sim.social_state, owner)
            memories[names.get(owner, owner)] = rows.slice(maxi(0, rows.size() - fresh))
        var owned: Array = sim.social_exchange.claims.get(owner, [])
        if owned.size() > int(_claim_sizes.get(owner, 0)):
            claims[names.get(owner, owner)] = SocialExchange.projection(sim.social_exchange, owner).claims.slice(int(_claim_sizes.get(owner, 0)))
        if sim.social_exchange.intentions.has(owner):
            intentions[names.get(owner, owner)] = sim.social_exchange.intentions[owner].duplicate(true)
    _snapshot_state()
    return {"relationship_deltas":deltas, "new_memories":memories, "new_claims":claims, "intentions":intentions}

func _setup(step: Dictionary) -> bool:
    var op := str(step.get("op", ""))
    match op:
        "player_proxy":
            _player_proxy = bool(step.get("enabled",true))
            _proxy_rng.seed = int(step.get("seed",9042))
        "unavailable":
            sim.unavailable[_id(step.get("owner","player"))] = str(step.get("reason","elsewhere"))
        "scheduling":
            _physical = step.get("mode", "physical") != "abstract"
            sim.social_physical_locations.clear()
            if step.get("mode", "physical") != "abstract": sim.social_physical_locations.append(sim.roster[player()].location)
        "activity":
            var owner := _id(step.get("owner","player"))
            var camp: CampSimulation = sim.camps[sim.roster[owner].location]
            camp.interrupt(owner,sim.tick)
            camp.start(owner,str(step.get("activity","fire")),sim.tick,sim.rng)
        "status":
            sim.roster[_id(step.owner)].status = step.value
        "position":
            sim.gathering_state.positions[_id(step.get("owner","player"))] = step.get("value",[0.0,0.0,0.0])
        "need":
            sim.water_state.canteens[_id(step.get("owner","partner"))] = 0
            sim._tick_memo.clear()
            sim._tick_memo_at = -1
        "ready":
            # Explicit test condition, never used by the autonomous scheduling
            # scenarios unless declared: an idle, rested, empty-handed pair.
            for role: String in step.get("roles",["player","partner"]):
                var id := _id(role)
                sim.camps[sim.roster[id].location].interrupt(id,sim.tick)
                sim.gathering_state.routes.erase(id)
                sim.gathering_state.actions.erase(id)
                sim.water_state.reservations.erase(id)
                sim.unavailable.erase(id)
                sim.conditions[id] = {"energy":LivingCampRules.MAXIMUM,"hydration":LivingCampRules.MAXIMUM,"nutrition":LivingCampRules.MAXIMUM,"health":LivingCampRules.MAXIMUM}
        "profile":
            var id := _id(step.get("owner","partner"))
            for key: String in step.get("values",{}): sim._profiles[id][key] = step.values[key]
        "pressure":
            # Controlled same-owner capacity stress through the actual retention
            # API. Seeded rows are labelled, not presented as lived conversations.
            var owner := _id(step.get("owner","partner"))
            for i in int(step.get("count",8)):
                var before := sim.social_exchange.duplicate(true)
                var row := {"id":SocialExchange.issue(sim.social_exchange),"x":SocialExchange.issue(sim.social_exchange),"speaker":player(),"tick":sim.tick,"day":sim.day(),"sig":int(step.get("sig",5))}
                SocialExchange.keep(sim.social_exchange,"expectations",owner,row)
                var history := {"id":SocialExchange.issue(sim.social_exchange),"x":row.x,"with":player(),"speaker":player(),"intent":"check_in","response":"engage","about":"","line":"","tick":sim.tick,"day":sim.day(),"sig":int(step.get("sig",5))}
                SocialExchange.keep(sim.social_exchange,"history",owner,history)
                (sim as ConversationLabSimulation).lab_events.append({"kind":"capacity_fixture","owner":owner,"tick":sim.tick,"evictions":ConversationLabSimulation._removed(before,sim.social_exchange)})
        "meet":
            var a := _id(step.get("a", "player"))
            var b := _id(step.get("b", "partner"))
            TribalDynamics.first(sim.tribal_dynamics, sim.social_state, a, b, "encounter", sim.tick, sim.day(), "physical")
            TribalDynamics.first(sim.tribal_dynamics, sim.social_state, b, a, "encounter", sim.tick, sim.day(), "physical")
        "meet_all":
            for a: String in _owners():
                for b: String in _owners():
                    if a != b: TribalDynamics.first(sim.tribal_dynamics, sim.social_state, a, b, "encounter", sim.tick, sim.day(), "physical")
        "edge":
            var owner := _id(step.get("owner", "partner"))
            var subject := _id(step.get("subject", "player"))
            var scores: Array = step.get("scores", [])
            if scores.size() != 4: return _fail("edge needs 4 scores")
            for i in 4: sim.social_state.owners[owner].edges[subject].scores[i] = int(scores[i])
        "memory":
            # Real engine write path (SocialState via SeasonSimulation._remember).
            var owner := _id(step.get("owner", "player"))
            sim._remember(owner, _id(step.get("subject", "partner")), int(step.get("kind", 3)), str(step.get("key", "lab:%d" % trace.size())),
                sim.tick, sim.day(), sim.roster[owner].location, str(step.get("mode", "physical")), int(step.get("amount", 0)), "", 0, "", int(step.get("resources", 0)))
        "advance":
            _advance(int(step.get("ticks", 1)), "")
        _:
            return _fail("unknown setup op " + op)
    return true

## Field/scope audit only, not a semantic truth detector.
func _projection_audit() -> Dictionary:
    var foreign := 0
    var views: Array = [sim.conversation_view(sim.player_id)]
    var claims := 0
    for owner: String in _owners():
        var projected := SocialExchange.projection(sim.social_exchange,owner)
        views.append(projected)
        var ids: Array = sim.social_exchange.claims[owner].map(func(r: Dictionary) -> int: return int(r.id))
        for row: Dictionary in projected.claims:
            claims += 1
            if not ids.has(int(row.id)): foreign += 1
    return {"views":views.size(),"claims":claims,"foreign_claim_ids":foreign,"forbidden_fields":_forbidden(views)}
static func _forbidden(value: Variant) -> int:
    var total := 0
    if value is Dictionary:
        for key: Variant in value:
            if key in ["origin","chain","confidence","truth","is_lie","player_belief"]: total += 1
            total += _forbidden(value[key])
    elif value is Array:
        for row: Variant in value: total += _forbidden(row)
    return total

## JSON parsers return floating-point numbers for integral JSON literals.
## Canonicalize representation only; never change measured authoritative state.
static func canonical(value: Variant) -> Variant:
    if value is float and is_finite(value) and value == floor(value) and absf(value) < 9007199254740992.0: return int(value)
    if value is Dictionary:
        var result := {}
        for key: Variant in value: result[key] = canonical(value[key])
        return result
    if value is Array:
        var result: Array = []
        for row: Variant in value: result.append(canonical(row))
        return result
    return value

## Reconstruct an uninterrupted control by replay, then continue that control
## and the real decoded restore with identical commands. Neither fork mutates
## the owner's measured season. Prior probes themselves have no game effects.
func _continuity(restored: SeasonSimulation) -> Dictionary:
    var control := ConversationLab.new()
    control.start(scenario)
    for prior: Dictionary in trace:
        if prior.op == "restore_probe": continue
        control.apply(prior.step)
    var source := control.sim
    var control_matches := JSON.stringify(canonical(source.snapshot()),"",true)==JSON.stringify(canonical(sim.snapshot()),"",true)
    var current := source.conversation_view(source.player_id)
    var target := str(current.get("with",_id("partner")))
    var request := {"kind":"talk.begin","actor":player(),"target":target,"privacy":"open","id":("lab:continuity:"+str(trace.size())).md5_text()}
    if current.has("invitation"):
        request = {"kind":"talk.answer","actor":player(),"target":current.invitation.from,"token":current.invitation.token,"answer":"accept","id":request.id}
    elif current.get("active",false):
        var intent := control._pick_intent(current,"@first")
        request = {"kind":"talk.act","actor":player(),"target":current.with,"exchange":current.exchange,"step":current.step,"intent":intent,"subject":control._pick_subject(current,intent,"@first"),"id":request.id}
    restored.dynamics_observer = source.dynamics_observer
    restored.social_physical_locations.assign(source.social_physical_locations)
    var observation := {"target":request.target,"location":source.roster[player()].location,"distance":1.0,"accessible":true}
    var uninterrupted := source.command(source.player_id,request,observation)
    var reloaded := restored.command(restored.player_id,request,observation)
    var physical: Array[String] = []
    if _physical: physical.append(source.roster[player()].location)
    for i in 16:
        source.advance_locations(physical)
        restored.advance_locations(physical)
    var result := {"control_snapshot_equal_before":control_matches,"command":request,"uninterrupted_reply":uninterrupted,"reloaded_reply":reloaded,
        "events_equal":JSON.stringify(canonical(uninterrupted),"",true)==JSON.stringify(canonical(reloaded),"",true),
        "state_equal_after_16_ticks":JSON.stringify(canonical(source.snapshot()),"",true)==JSON.stringify(canonical(restored.snapshot()),"",true),
        "method":"Uninterrupted control reconstructed from fixed inputs; prior read-only probes skipped. Restored fork uses real SaveCodec. Live dialogue release is reported as a continuity limitation, never hidden."}
    restored.dynamics_observer = Callable()
    control.close()
    return result
