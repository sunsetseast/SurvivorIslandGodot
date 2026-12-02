class_name SocialExchange
extends RefCounted
## Phase 5E v9 conversation state and resolver. Pure and scene-free: no RNG,
## clocks or UI. Opinions change only through SocialState/TribalDynamics in the
## host; this module owns exchanges, beat history, attributed claims, sightings,
## secrecy expectations and per-pair budgets. Every record is owner-scoped.

const VERSION := 1
const KEYS := ["version", "initialized_tick", "issued", "exchanges", "history", "claims", "sightings", "expectations", "intentions", "recent", "invitations", "budgets"]
const OWNED := ["history", "claims", "sightings", "expectations"]
## Open, versioned enumerations (SPEC §10.1): later phases extend them additively.
const CLAIM_KINDS := ["work_seen", "help_seen", "assessment", "trust_read", "seen_talking"]
const STATUSES := ["open"]
const HISTORY_FIELDS := 11
const CLAIM_FIELDS := 14
const SIGHTING_FIELDS := 8
const EXPECTATION_FIELDS := 6
const BUDGET_FIELDS := 5
const LIMIT := 4_000_000_000

## SocialState topic allowlist for v9 kind-5 memories: v1-v8 topics plus intents.
static func topics() -> Dictionary:
    var result: Dictionary = CampSimulation.TOPICS.duplicate()
    for intent: String in ConversationCatalog.INTENTS: result[intent] = true
    result["_prying"] = true
    # M3 approach answers on the NPC's edge (CC7): once per pair per day.
    result["_rebuff"] = true
    result["_deferred"] = true
    result["_walkout"] = true
    return result

static func initial(roster: Dictionary, tick: int) -> Dictionary:
    var s := {"version":VERSION, "initialized_tick":tick, "issued":0, "exchanges":{}, "history":{}, "claims":{}, "sightings":{}, "expectations":{}, "intentions":{}, "recent":{}, "invitations":{}, "budgets":{}}
    for owner: String in roster:
        for key: String in OWNED: s[key][owner] = []
    return s

static func issue(s: Dictionary) -> int:
    if int(s.issued) >= LIMIT: return 0
    s.issued = int(s.issued) + 1
    return int(s.issued)

## Stateless keyed hash (AUDIT §3.1): never consumes the season RNG.
static func roll(seed_text: String, key: String) -> int:
    return (seed_text + ":" + key).sha256_text().left(7).hex_to_int()

static func bound(list: String) -> int:
    match list:
        "history": return ConversationTuning.HISTORY
        "claims": return ConversationTuning.CLAIMS
        "sightings": return ConversationTuning.SIGHTINGS
        "recent": return ConversationTuning.RECENT
    return ConversationTuning.EXPECTATIONS

## Significance-aware retention (SPEC §7.6, MEM1): evict the lowest class, then
## the oldest within it. Order of the remaining rows is preserved.
static func keep(s: Dictionary, list: String, owner: String, row: Dictionary) -> void:
    var rows: Array = s[list][owner]
    rows.append(row)
    if rows.size() <= bound(list): return
    var victim := 0
    for index in rows.size():
        if int(rows[index].sig) < int(rows[victim].sig): victim = index
    rows.remove_at(victim)

static func budget(s: Dictionary, owner: String, subject: String, day: int) -> Dictionary:
    var key := owner + ":" + subject
    var row: Dictionary = s.budgets.get(key, {})
    if row.is_empty() or int(row.day) != day:
        row = {"day":day, "connect":0, "reads":0, "hearsay":[0, 0, 0, 0], "intents":{}}
        s.budgets[key] = row
    return row

## Daily pruning: budgets from earlier days carry no information.
static func expire(s: Dictionary, day: int) -> void:
    for key: String in s.budgets.keys():
        if int(s.budgets[key].day) != day: s.budgets.erase(key)

## Owner-scoped projection: no confidence numbers, origins or hidden values.
static func projection(s: Dictionary, owner: String, partner := "") -> Dictionary:
    var history: Array = []
    for row: Dictionary in s.history.get(owner, []):
        if partner.is_empty() or row.with == partner:
            history.append({"id":row.id, "with":row.with, "speaker":row.speaker, "intent":row.intent, "response":row.response, "about":row.about, "tick":row.tick, "day":row.day})
    var claims: Array = []
    for row: Dictionary in s.claims.get(owner, []):
        claims.append({"id":row.id, "source":row.speaker, "subject":row.subject, "kind":row.kind, "detail":row.detail, "other":row.other, "day":row.day, "tellers":row.tellers.size()})
    var sightings: Array = []
    for row: Dictionary in s.sightings.get(owner, []):
        sightings.append({"id":row.id, "a":row.a, "b":row.b, "privacy":row.privacy, "count":row.count, "day":row.day})
    var expectations: Array = []
    for row: Dictionary in s.expectations.get(owner, []):
        expectations.append({"id":row.id, "speaker":row.speaker, "day":row.day})
    return {"history":history, "claims":claims, "sightings":sightings, "expectations":expectations}

# ---------------------------------------------------------------- resolver ---

static func band(view: Dictionary) -> String:
    var scores: Array = view.edge
    if not view.knows: return "stranger"
    if view.negative_today or int(scores[1]) <= 400: return "guarded"
    if int(scores[0]) <= 350: return "tense"
    if int(scores[0]) >= 750 and int(scores[1]) >= 650 and int(scores[3]) >= 500: return "close"
    if int(scores[0]) >= 600 and int(scores[3]) >= 300: return "friendly"
    return "acquainted"

## Conversational style from catalog attributes only (OD11; never identity).
static func style(ratings: Dictionary) -> String:
    var best := "steady"
    var top := 0.69
    for pair: Array in [["aggression", "direct"], ["paratend", "reserved"], ["likeability", "warm"], ["connections", "playful"]]:
        var value := float(ratings.get(pair[0], .5))
        if value > top:
            top = value
            best = pair[1]
    return best

static func willingness(view: Dictionary, row: Dictionary, jitter: int) -> int:
    var scores: Array = view.edge
    var w := 250 + int(scores[0]) / 5 + int(scores[1]) / 5 + int(scores[3]) / 10 + roundi(float(view.ratings.get("social", .5)) * 200)
    if view.knows: w += 100
    w -= {"read":150, "share":50, "relationship":100, "game":200}.get(row.family, 0)
    if row.privacy == "aside" and view.privacy == "open": w -= 100
    if view.low: w -= 200
    return w + jitter % 100

static func _scaled(vector: Array, percent: int) -> Array:
    var result: Array = []
    for v: Variant in vector: result.append(int(v) * percent / 100)
    return result

## Resolve one beat from the listener's owned view plus the speaker's offered
## payload. Returns semantic ids only; the host applies effects atomically.
static func resolve(view: Dictionary, intent: String, roll_value: int) -> Dictionary:
    var row: Dictionary = ConversationCatalog.INTENTS[intent]
    var w := willingness(view, row, roll_value)
    var listener_style := style(view.ratings)
    var relationship := band(view)
    var response := "engage"
    var params := {}
    var claim := {}
    var prying := false
    var line_intent := intent
    if view.urgent:
        # Condition-aware wrap: the listener names their own visible need.
        return _result("_wrap_need", "leave", [ConversationCatalog.Z, ConversationCatalog.Z], listener_style, relationship, roll_value, {"condition":view.get("condition", "")}, {}, false, 4)
    if int(view.beats) >= ConversationTuning.MAX_PLAYER_BEATS:
        return _result("_wrap", "leave", [ConversationCatalog.Z, ConversationCatalog.Z], listener_style, relationship, roll_value, {}, {}, false, 4)
    if view.repeat:
        return _result("_repeat", "brief", [ConversationCatalog.Z, ConversationCatalog.Z], listener_style, relationship, roll_value, {}, {}, false, 0)
    match row.resolver:
        "connect":
            if intent == "spend_time":
                response = "engage" if w >= 450 else "decline" if float(view.ratings.get("paratend", .5)) >= .7 else "busy"
            elif intent == "get_to_know" and w < 300: response = "deflect"
            else: response = "engage" if w >= 400 else "brief"
        "joke":
            var lands := roundi(float(view.speaker_social) * 400) + (100 if relationship in ["close", "friendly"] else 0) - (100 if view.low else 0) + roll_value % 400
            response = "engage" if lands >= 450 else "flat"
        "grounded", "camp":
            response = "engage" if w >= 350 else "brief"
        "need":
            response = "engage" if not view.needs.is_empty() else "brief"
            if response == "engage": params["need"] = view.needs[roll_value % view.needs.size()]
        "read":
            # Only person-reads count toward prying; asking about the camp mood never does.
            prying = intent != "camp_mood" and (int(view.reads) >= ConversationTuning.PRYING_PER_EXCHANGE or int(view.daily_reads) >= ConversationTuning.PRYING_PER_DAY)
            if prying:
                response = "withhold"
            elif intent == "camp_mood":
                response = "engage" if w >= 400 else "deflect" if float(view.ratings.get("paratend", .5)) >= .7 else "brief"
                params["mood"] = "busy and productive" if int(view.today_evidence) >= 3 else "steady" if int(view.today_evidence) >= 1 else "quiet"
            else:
                var guarded: bool = relationship in ["stranger", "guarded", "tense"]
                var closed_up: bool = w < 350 or intent == "read_person:trust" and (guarded and w < 550)
                if closed_up:
                    response = "withhold" if float(view.ratings.get("honesty", .5)) >= .6 else "deflect"
                elif not view.about.knows:
                    response = "brief"
                elif intent == "read_person:helping":
                    var roles: Array = view.about.roles
                    if roles.is_empty(): response = "brief"
                    else:
                        params["role"] = {"active_worker":"working hard", "material_provider":"hauling materials", "water_helper":"bringing water", "practical_organizer":"organising work"}[roles[0]]
                        claim = {"kind":"assessment", "detail":_role_bits(roles), "other":"", "confidence":800 if relationship == "close" else 600}
                elif intent == "read_person:close_with":
                    if str(view.about.other).is_empty(): response = "brief"
                    else:
                        params["other"] = view.about.other
                        claim = {"kind":"seen_talking", "detail":0, "other":view.about.other, "confidence":600}
                else:
                    var trust := int(view.about.trust)
                    var level := 2 if trust >= 600 else 0 if trust <= 400 else 1
                    params["level"] = ["I'd be careful there.", "Not sure yet.", "I haven't seen a reason not to."][level]
                    claim = {"kind":"trust_read", "detail":level, "other":"", "confidence":600}
        "share":
            response = "engage" if int(view.edge[1]) >= 400 and view.relevant else "brief"
        "source":
            prying = view.source_withheld
            if prying: response = "withhold"
            else: response = "engage" if w >= 450 else "withhold" if float(view.ratings.get("honesty", .5)) < .6 else "deflect"
            if response == "engage" and not str(view.about.get("source", "")).is_empty():
                # Relayed knowledge: name the teller only as the asker may know them.
                line_intent = "_source_relayed"
                params["source"] = view.about.source
        "secrecy":
            response = "engage" if w >= 450 and float(view.ratings.get("honesty", .5)) >= .5 else "hedge" if w >= 350 else "decline"
    var pair: Array = row.effects.get(response, [ConversationCatalog.Z, ConversationCatalog.Z])
    var listener_delta: Array = pair[0].duplicate()
    var speaker_delta: Array = pair[1].duplicate()
    if prying:
        # Bounded signed delta, character-aware ±20 % (SPEC §3.1, OD7).
        var amplify := 100 + roundi((float(view.ratings.get("paratend", .5)) + float(view.ratings.get("awareness", .5)) - 1.0) * 20)
        listener_delta = _scaled([-4, -6, 0, 0], clampi(amplify, 80, 120))
        speaker_delta = ConversationCatalog.Z.duplicate()
    elif row.resolver == "grounded" or intent == "encourage":
        var percent := 125 if relationship == "close" else 75 if relationship == "stranger" else 100
        if intent == "encourage" and view.low: percent += 50
        for i in 4:
            if int(listener_delta[i]) > 0: listener_delta[i] = int(listener_delta[i]) * percent / 100
    var retention := 6 if prying else ConversationCatalog.retention(intent, response)
    return _result(line_intent, response, [listener_delta, speaker_delta], listener_style, relationship, roll_value, params, claim, prying, retention)

static func _role_bits(roles: Array) -> int:
    var bits := 0
    for role: Variant in roles:
        bits |= 1 << ["active_worker", "material_provider", "water_helper", "practical_organizer"].find(role)
    return bits

static func _result(intent: String, response: String, effects: Array, listener_style: String, relationship: String, roll_value: int, params: Dictionary, claim: Dictionary, prying: bool, retention: int) -> Dictionary:
    return {"intent":intent, "response":response, "effects":effects, "line":ConversationTemplates.pick(intent, response, listener_style, relationship, roll_value), "params":params, "claim":claim, "prying":prying, "retention":retention}

# --------------------------------------------------------------- validation ---

static func _id(value: Variant, issued: int) -> bool:
    return GameStateData.integer(value, 1, issued)

static func _when(row: Dictionary, s: Dictionary, tick: int, day: int) -> bool:
    return GameStateData.integer(row.get("tick"), int(s.initialized_tick), tick) and GameStateData.integer(row.get("day"), 1, day)

static func _same_tribe(roster: Dictionary, a: Variant, b: Variant) -> bool:
    return a is String and b is String and roster.has(a) and roster.has(b) and a != b and roster[a].tribe == roster[b].tribe

static func valid(s: Variant, roster: Dictionary, tick: int, day: int) -> bool:
    if s is not Dictionary or s.size() != KEYS.size(): return false
    for key: String in KEYS:
        if not s.has(key): return false
    if s.version != VERSION or not GameStateData.integer(s.initialized_tick, 0, tick) or not GameStateData.integer(s.issued, 0, LIMIT): return false
    var issued := int(s.issued)
    for key: String in ["exchanges", "intentions", "recent", "invitations", "budgets"] + OWNED:
        if s[key] is not Dictionary: return false
    # Live human exchanges are transient and NPC↔NPC exchanges resolve atomically
    # at one tick (M3), so `exchanges` stays empty. Intentions (one per NPC),
    # recent initiations (ring per NPC) and invitations (one per human, OD6) persist.
    if not s.exchanges.is_empty(): return false
    if s.intentions.size() > roster.size() or s.recent.size() > roster.size() or s.invitations.size() > roster.size(): return false
    for owner: Variant in s.intentions:
        if not SocialInitiative.valid_intention(s.intentions[owner], str(owner), roster, tick, day): return false
    for owner: Variant in s.invitations:
        if not SocialInitiative.valid_invitation(s.invitations[owner], str(owner), roster, issued, tick, day): return false
    for owner: Variant in s.recent:
        var ring: Variant = s.recent[owner]
        if not roster.has(owner) or ring is not Array or ring.is_empty() or ring.size() > ConversationTuning.RECENT: return false
        var last := 0
        for row: Variant in ring:
            if not SocialInitiative.valid_recent(row, str(owner), roster, issued, tick, day) or int(row.id) <= last: return false
            last = int(row.id)
    for key: String in OWNED:
        if s[key].size() != roster.size(): return false
        for owner: String in roster:
            var rows: Variant = s[key].get(owner)
            if rows is not Array or rows.size() > bound(key): return false
            var previous := 0
            for row: Variant in rows:
                if row is not Dictionary or not _id(row.get("id"), issued) or int(row.id) <= previous or not _when(row, s, tick, day): return false
                previous = int(row.id)
                if not _valid_row(key, row, owner, roster, issued): return false
    if s.budgets.size() > roster.size() * roster.size(): return false
    for key: String in s.budgets:
        var parts := key.split(":")
        var b: Variant = s.budgets[key]
        if parts.size() != 2 or not _same_tribe(roster, parts[0], parts[1]) or b is not Dictionary or b.size() != BUDGET_FIELDS: return false
        if not GameStateData.integer(b.get("day"), 1, day) or not GameStateData.integer(b.get("connect"), 0, 1000) or not GameStateData.integer(b.get("reads"), 0, 1000): return false
        if b.get("hearsay") is not Array or b.hearsay.size() != 4 or b.get("intents") is not Dictionary or b.intents.size() > ConversationCatalog.INTENTS.size(): return false
        for i in 4:
            if not GameStateData.integer(b.hearsay[i], 0, int(ConversationTuning.HEARSAY_CAP[i])): return false
        for intent: Variant in b.intents:
            # Only subject-less intents are tracked for once-per-day repeats.
            if not ConversationCatalog.INTENTS.has(intent) or ConversationCatalog.INTENTS[intent].subject != "none" or b.intents[intent] != true: return false
    return true

## v9 conversation topics only arise between tribemates; other edges keep the
## v8 topic set. Keeps the save bound tight (OD3).
static func valid_topics(social: Dictionary, roster: Dictionary) -> bool:
    for owner: String in social.get("owners", {}):
        for subject: String in social.owners[owner].get("edges", {}):
            if _same_tribe(roster, owner, subject): continue
            for topic: Variant in social.owners[owner].edges[subject].get("topics", {}):
                if not CampSimulation.TOPICS.has(topic): return false
    return true

static func _valid_row(key: String, row: Dictionary, owner: String, roster: Dictionary, issued: int) -> bool:
    if not GameStateData.integer(row.get("sig"), 0, 6): return false
    match key:
        "history":
            if row.size() != HISTORY_FIELDS or not _same_tribe(roster, owner, row.get("with")) or not _id(row.get("x"), issued): return false
            if row.get("speaker") not in [owner, row.with]: return false
            var intent: Variant = row.get("intent")
            if intent is not String or not (ConversationCatalog.INTENTS.has(intent) or intent in ["_wrap", "_wrap_need", "_repeat", "_source_relayed"]): return false
            if row.get("response") not in ConversationCatalog.RESPONSES: return false
            var about: Variant = row.get("about")
            return about is String and (about.is_empty() or roster.has(about)) and row.get("line") is String and row.line.length() <= 24
        "claims":
            if row.size() != CLAIM_FIELDS or row.get("kind") not in CLAIM_KINDS or not _same_tribe(roster, owner, row.get("speaker")) or not roster.has(row.get("subject")) or row.subject == owner: return false
            if roster[row.subject].tribe != roster[owner].tribe: return false
            if row.get("origin") is not String or row.origin.is_empty() or row.origin.length() > 96: return false
            if not GameStateData.integer(row.get("hop"), 1, ConversationTuning.CHAIN) or not GameStateData.integer(row.get("confidence"), 0, 1000) or not GameStateData.integer(row.get("detail"), 0, 1023): return false
            if row.get("other") is not String or not (row.other.is_empty() or roster.has(row.other)): return false
            if row.get("chain") is not Array or row.chain.size() != int(row.hop) or row.chain.back() != row.speaker: return false
            if row.get("tellers") is not Array or row.tellers.is_empty() or row.tellers.size() > ConversationTuning.CHAIN or row.tellers[0] != row.speaker: return false
            var seen := {}
            for teller: Variant in row.tellers:
                if not _same_tribe(roster, owner, teller) or seen.has(teller): return false
                seen[teller] = true
            for link: Variant in row.chain:
                if not roster.has(link) or link == owner: return false
            return true
        "sightings":
            return row.size() == SIGHTING_FIELDS and _same_tribe(roster, owner, row.get("a")) and _same_tribe(roster, owner, row.get("b")) and row.a != row.b and row.get("privacy") in ConversationCatalog.PRIVACY and GameStateData.integer(row.get("count"), 1, 1000)
        "expectations":
            return row.size() == EXPECTATION_FIELDS and _same_tribe(roster, owner, row.get("speaker")) and _id(row.get("x"), issued)
    return false

## Local monotonic guard (AUDIT §5.4): ids never reused or rolled back.
static func monotonic(old: Dictionary, next: Variant) -> bool:
    if next is not Dictionary or next.get("initialized_tick") != old.initialized_tick or int(next.get("issued", -1)) < int(old.issued): return false
    for key: String in OWNED:
        for owner: String in old[key]:
            var a: Array = old[key][owner]
            var b: Variant = next.get(key, {}).get(owner)
            if b is not Array: return false
            var a_max := 0 if a.is_empty() else int(a.back().id)
            # Rings only grow by appending newer ids; the newest id never regresses.
            if not a.is_empty() and (b.is_empty() or int(b.back().id) < a_max): return false
    return true
