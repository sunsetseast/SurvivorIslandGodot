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

const FORMAT := 1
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

## Builds the season for `scenario_value` and applies its setup. False on error.
func start(scenario_value: Dictionary) -> bool:
    scenario = scenario_value.duplicate(true)
    trace.clear()
    transcript.clear()
    error = ""
    _previous = []
    _exchange = ""
    _separated.clear()
    var seed_value := int(scenario.get("seed", 42))
    var cast := ConversationLabFixture.catalog()
    if not cast.available:
        return _fail("fixture catalog unavailable")
    var config := ConversationLabFixture.configuration(cast, seed_value, int(scenario.get("tribes", 2)))
    if config.is_empty():
        return _fail("fixture configuration invalid")
    sim = SeasonSimulation.new("1".repeat(32), ("%032x" % seed_value).right(32), seed_value)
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
    var view := sim.conversation_view(sim.player_id)
    match entry.op:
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
            for pair: String in [_id(step.get("a", "player")) + "|" + _id(step.get("b", "partner")), _id(step.get("b", "partner")) + "|" + _id(step.get("a", "player"))]:
                if entry.op == "separate": _separated[pair] = true
                else: _separated.erase(pair)
            result = {"ok":true}
        _:
            result = {"ok":false, "reason":"unknown_op"}
    entry["ok"] = bool(result.get("ok", false))
    entry["reason"] = str(result.get("reason", ""))
    entry["event"] = result.get("event", {})
    if result.has("ticks"): entry["ticks"] = result.ticks
    entry["tick"] = sim.tick
    entry["day"] = sim.day()
    entry["lines"] = _collect_lines(entry)
    entry["view"] = _view_summary(sim.conversation_view(sim.player_id))
    entry["state"] = _state_delta()
    trace.append(entry)
    return entry

## Full report: identical scenario + engine => identical `hash`.
func report() -> Dictionary:
    var body := {"format":FORMAT, "scenario":scenario.get("id", ""), "title":scenario.get("title", ""),
        "placeholder":bool(scenario.get("placeholder", false)), "error":error,
        "roles":_role_table(), "trace":trace.duplicate(true), "transcript":transcript.duplicate(true),
        "ruleset":sim.ruleset_version if sim != null else 0}
    body["metrics"] = ConversationLabMetrics.compute(body)
    body["expectations"] = ConversationLabMetrics.expectations(body, scenario.get("expect", []))
    body["hash"] = JSON.stringify(body, "", true).sha256_text()
    return body

## Releases the season (the presence observer refers back to this Lab).
func close() -> void:
    if sim != null: sim.dynamics_observer = Callable()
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
        sim.advance_locations([location])
        count += 1
    return count

func _pick_intent(view_value: Dictionary, wanted: String) -> String:
    var choices_value: Array = view_value.get("choices", [])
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
    for line: Dictionary in lines:
        line["step"] = entry.index
        transcript.append(line)
    return lines

func _line(row: Dictionary) -> Dictionary:
    var speaker := str(row.get("speaker", ""))
    return {"speaker":speaker, "role":names.get(speaker, ""), "name":str(sim.roster[speaker].name) if sim.roster.has(speaker) else "",
        "intent":str(row.get("intent", "")), "response":str(row.get("response", "")), "text":str(row.get("text", ""))}

func _view_summary(view_value: Dictionary) -> Dictionary:
    var summary := {"active":bool(view_value.get("active", false))}
    if summary.active:
        summary.merge({"with":names.get(str(view_value.with), str(view_value.with)), "step":int(view_value.step), "beats_left":int(view_value.beats_left),
            "follow_ups":view_value.get("follow_ups", []).duplicate(), "options":view_value.get("options", {}).keys(),
            "request":view_value.get("request", {}).duplicate(true), "agreement":view_value.get("agreement", {}).duplicate(true)})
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
