class_name ConversationCatalog
extends RefCounted
## Data registry of conversation intents (SPEC §2.3, §2.4). Rows are data, not
## code paths: a later phase adds rows, opportunity kinds and resolvers, and
## flips `enabled_in`. Disabled rows are never offered and never resolve.

const CATEGORIES := ["connect", "camp_work", "read", "about", "relationships", "game", "idols"]
const RESPONSES := ["engage", "brief", "flat", "withhold", "deflect", "hedge", "decline", "busy", "leave"]
const SUBJECT_KINDS := ["none", "person", "owned_memory", "owned_claim", "camp_topic", "need", "exchange"]
## Opportunity kinds are produced only from the speaker's owned evidence or public camp state.
const OPPORTUNITIES := ["always", "shared_activity", "witnessed_help", "witnessed_work", "known_person", "firsthand_observation", "told_claim", "exchange_content", "public_need"]
const PHASES := ["day1_arrival", "camp_life", "pre_immunity", "post_immunity_losing", "post_immunity_safe", "tribal_day", "merge"]
const LIVE_PHASES := ["day1_arrival", "camp_life"]
const RESOLVERS := ["connect", "joke", "grounded", "camp", "need", "practical", "read", "share", "source", "secrecy"]
const EXITS := ["end", "topic"]
const TRUTH_MODES := ["sincere", "withheld"] # fabricated/bluff/cover are reserved for 5G
const PRIVACY := ["open", "aside"] # walk is reserved
const ENABLED := 9
const DISABLED := 0
const Z := [0, 0, 0, 0]

## effects: response -> [listener->speaker, speaker->listener]; absent response = none.
## retention: default significance class; per-response overrides in `retain`.
const INTENTS := {
    "check_in": {"category":"connect", "act":"ask", "subject":"none", "requires":"always", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"open", "resolver":"connect", "family":"connect",
        "responses":["engage", "brief"], "effects":{"engage":[[3,0,0,8],[2,0,0,8]], "brief":[[1,0,0,4],[1,0,0,4]]}, "retention":0, "follow_ups":["get_to_know", "joke", "camp_mood"]},
    "get_to_know": {"category":"connect", "act":"ask", "subject":"none", "requires":"always", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"open", "resolver":"connect", "family":"connect",
        "responses":["engage", "brief", "deflect"], "effects":{"engage":[[6,2,0,12],[4,1,0,10]], "brief":[[3,1,0,6],[2,0,0,5]]}, "retention":1, "follow_ups":["check_in", "joke", "spend_time"]},
    "joke": {"category":"connect", "act":"tell", "subject":"none", "requires":"always", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"open", "resolver":"joke", "family":"connect",
        "responses":["engage", "flat"], "effects":{"engage":[[5,0,0,6],[2,0,0,4]], "flat":[[-3,0,0,4],[0,0,0,4]]}, "retention":0, "retain":{"flat":6}, "follow_ups":["check_in", "get_to_know"]},
    "encourage": {"category":"connect", "act":"tell", "subject":"none", "requires":"always", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"open", "resolver":"connect", "family":"connect",
        "responses":["engage", "brief"], "effects":{"engage":[[5,3,0,6],[2,0,0,4]], "brief":[[2,1,0,3],[1,0,0,2]]}, "retention":1, "follow_ups":["check_in", "what_needs_doing"]},
    "thank_for_help": {"category":"connect", "act":"tell", "subject":"owned_memory", "requires":"witnessed_help", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"open", "resolver":"grounded", "family":"grounded",
        "responses":["engage", "brief"], "effects":{"engage":[[6,4,0,4],Z], "brief":[[3,2,0,2],Z]}, "retention":3, "follow_ups":["check_in", "what_needs_doing"]},
    "compliment_work": {"category":"connect", "act":"tell", "subject":"owned_memory", "requires":"witnessed_work", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"open", "resolver":"grounded", "family":"grounded",
        "responses":["engage", "brief"], "effects":{"engage":[[6,2,0,4],Z], "brief":[[3,1,0,2],Z]}, "retention":1, "follow_ups":["check_in", "spend_time"]},
    "spend_time": {"category":"connect", "act":"offer", "subject":"none", "requires":"shared_activity", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"open", "resolver":"connect", "family":"connect",
        "responses":["engage", "busy", "decline"], "effects":{"engage":[[3,0,0,10],[3,0,0,10]]}, "retention":1, "retain":{"decline":4}, "follow_ups":["check_in", "get_to_know", "joke"]},
    "camp": {"category":"camp_work", "act":"ask", "subject":"none", "requires":"always", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"open", "resolver":"camp", "family":"camp",
        "responses":["engage", "brief"], "effects":{"engage":[[2,0,0,6],[2,0,0,6]], "brief":[[1,0,0,3],[1,0,0,3]]}, "retention":0, "follow_ups":["what_needs_doing", "camp_mood"]},
    "water": {"category":"camp_work", "act":"ask", "subject":"none", "requires":"always", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"open", "resolver":"camp", "family":"camp",
        "responses":["engage", "brief"], "effects":{"engage":[[2,0,0,6],[2,0,0,6]], "brief":[[1,0,0,3],[1,0,0,3]]}, "retention":0, "follow_ups":["what_needs_doing", "practical_request"]},
    "what_needs_doing": {"category":"camp_work", "act":"ask", "subject":"none", "requires":"always", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"open", "resolver":"need", "family":"camp",
        "responses":["engage", "brief"], "effects":{"engage":[[2,0,0,6],[2,0,0,6]], "brief":[[1,0,0,3],[1,0,0,3]]}, "retention":0, "follow_ups":["practical_request", "camp"]},
    "practical_request": {"category":"camp_work", "act":"request", "subject":"need", "requires":"public_need", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"open", "resolver":"practical", "family":"practical",
        "responses":["engage", "decline", "busy"], "effects":{}, "retention":4, "follow_ups":["check_in", "what_needs_doing"]},
    "camp_mood": {"category":"read", "act":"ask", "subject":"none", "requires":"always", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"open", "resolver":"read", "family":"read",
        "responses":["engage", "brief", "deflect"], "effects":{"engage":[[0,2,0,4],[2,1,0,4]], "brief":[[0,1,0,2],[1,0,0,2]]}, "retention":0, "follow_ups":["read_person:helping", "check_in"]},
    "read_person:helping": {"category":"read", "act":"ask", "subject":"person", "requires":"known_person", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"open", "resolver":"read", "family":"read",
        "responses":["engage", "brief", "withhold", "deflect"], "effects":{"engage":[[0,2,0,4],[2,1,0,4]], "brief":[[0,1,0,2],[1,0,0,2]]}, "retention":2, "retain":{"withhold":4, "deflect":4}, "follow_ups":["read_person:close_with", "read_person:trust", "share_observation"]},
    "read_person:close_with": {"category":"read", "act":"ask", "subject":"person", "requires":"known_person", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"aside", "resolver":"read", "family":"read",
        "responses":["engage", "brief", "withhold", "deflect"], "effects":{"engage":[[0,2,0,4],[2,1,0,4]], "brief":[[0,1,0,2],[1,0,0,2]]}, "retention":2, "retain":{"withhold":4, "deflect":4}, "follow_ups":["read_person:helping", "read_person:trust"]},
    "read_person:trust": {"category":"read", "act":"ask", "subject":"person", "requires":"known_person", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"aside", "resolver":"read", "family":"read",
        "responses":["engage", "brief", "withhold", "deflect"], "effects":{"engage":[[0,2,0,4],[2,1,0,4]], "brief":[[0,1,0,2],[1,0,0,2]]}, "retention":2, "retain":{"withhold":4, "deflect":4}, "follow_ups":["read_person:helping", "keep_between_us", "check_in"]},
    "share_observation": {"category":"about", "act":"tell", "subject":"owned_memory", "requires":"firsthand_observation", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"aside", "resolver":"share", "family":"share",
        "responses":["engage", "brief"], "effects":{"engage":[[2,3,0,4],Z], "brief":[[0,0,0,2],Z]}, "retention":2, "follow_ups":["keep_between_us", "read_person:helping"]},
    "ask_source": {"category":"about", "act":"ask", "subject":"owned_claim", "requires":"told_claim", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"aside", "resolver":"source", "family":"read",
        "responses":["engage", "brief", "withhold", "deflect"], "effects":{"engage":[[0,1,0,3],[1,1,0,3]], "brief":[[0,0,0,2],[0,0,0,2]]}, "retention":2, "retain":{"withhold":4, "deflect":4}, "follow_ups":["read_person:helping", "check_in"]},
    "keep_between_us": {"category":"relationships", "act":"request", "subject":"exchange", "requires":"exchange_content", "enabled_in":ENABLED, "phases":LIVE_PHASES, "privacy":"aside", "resolver":"secrecy", "family":"relationship",
        "responses":["engage", "hedge", "decline"], "effects":{"engage":[[2,4,0,2],Z], "hedge":[[1,1,0,2],Z]}, "retention":5, "follow_ups":["check_in", "camp"]},
    # Reserved rows (SPEC §2.3 ○ and §10). Present as data so later phases only flip enabled_in.
    "share_heard": {"category":"about", "act":"tell", "subject":"owned_claim", "requires":"told_claim", "enabled_in":DISABLED, "phases":LIVE_PHASES, "privacy":"aside", "resolver":"share", "family":"share",
        "responses":["engage", "brief"], "effects":{}, "retention":2, "follow_ups":["check_in"]},
    "play_style": {"category":"game", "act":"ask", "subject":"none", "requires":"always", "enabled_in":DISABLED, "phases":LIVE_PHASES, "privacy":"aside", "resolver":"read", "family":"game",
        "responses":["engage", "withhold"], "effects":{}, "retention":2, "follow_ups":["check_in"]},
    "if_we_lose": {"category":"game", "act":"ask", "subject":"none", "requires":"always", "enabled_in":DISABLED, "phases":LIVE_PHASES, "privacy":"aside", "resolver":"read", "family":"game",
        "responses":["engage", "withhold"], "effects":{}, "retention":2, "follow_ups":["check_in"]},
    "pitch": {"category":"game", "act":"propose", "subject":"person", "requires":"known_person", "enabled_in":DISABLED, "phases":["post_immunity_losing"], "privacy":"aside", "resolver":"read", "family":"game",
        "responses":["engage", "decline"], "effects":{}, "retention":4, "follow_ups":["check_in"]},
    "clear_the_air": {"category":"relationships", "act":"tell", "subject":"person", "requires":"known_person", "enabled_in":DISABLED, "phases":LIVE_PHASES, "privacy":"aside", "resolver":"connect", "family":"relationship",
        "responses":["engage", "decline"], "effects":{}, "retention":4, "follow_ups":["check_in"]},
}

static func enabled(id: String, ruleset: int, phase: String) -> bool:
    var row: Dictionary = INTENTS.get(id, {})
    return not row.is_empty() and int(row.enabled_in) != DISABLED and ruleset >= int(row.enabled_in) and phase in row.phases

static func live_ids(ruleset: int, phase: String) -> Array[String]:
    var result: Array[String] = []
    for id: String in INTENTS:
        if enabled(id, ruleset, phase): result.append(id)
    return result

## Retention class for a resolved beat (AUDIT §14.3).
static func retention(id: String, response: String) -> int:
    var row: Dictionary = INTENTS[id]
    if response == "leave": return 4
    if response in ["decline", "withhold", "deflect"] and not row.get("retain", {}).has(response): return maxi(4, int(row.retention))
    return int(row.get("retain", {}).get(response, row.retention))

## Registry validator (CM1, CM8): every live row is complete and reachable.
static func errors() -> Array[String]:
    var result: Array[String] = []
    var reached := {}
    for id: String in INTENTS:
        var row: Dictionary = INTENTS[id]
        for key: String in ["category", "act", "subject", "requires", "enabled_in", "phases", "privacy", "resolver", "family", "responses", "effects", "retention", "follow_ups"]:
            if not row.has(key): result.append(id + ": missing " + key)
        if not result.is_empty() and result.back().begins_with(id + ":"): continue
        if row.category not in CATEGORIES: result.append(id + ": unknown category")
        if row.subject not in SUBJECT_KINDS: result.append(id + ": unknown subject kind")
        if row.requires not in OPPORTUNITIES: result.append(id + ": unknown opportunity")
        if row.resolver not in RESOLVERS: result.append(id + ": missing resolver")
        if row.privacy not in PRIVACY: result.append(id + ": unknown privacy")
        if not GameStateData.integer(row.retention, 0, 6): result.append(id + ": bad retention")
        for phase: Variant in row.phases:
            if phase not in PHASES: result.append(id + ": unknown phase")
        if int(row.enabled_in) == DISABLED: continue
        reached[row.category] = true
        if (row.phases as Array).filter(func(p: String) -> bool: return p in LIVE_PHASES).is_empty(): result.append(id + ": unreachable in every live phase")
        if row.responses.is_empty(): result.append(id + ": no listener response")
        for response: Variant in row.responses:
            if response not in RESPONSES: result.append(id + ": invalid response " + str(response))
            if not ConversationTemplates.has_line(id, str(response)): result.append(id + ": no template for " + str(response))
        for response: Variant in row.effects:
            if response not in row.responses: result.append(id + ": effect for unreachable response")
            var pair: Array = row.effects[response]
            if pair.size() != 2 or pair[0].size() != 4 or pair[1].size() != 4: result.append(id + ": malformed effect")
        if row.follow_ups.is_empty(): result.append(id + ": no follow-up")
        for next: Variant in row.follow_ups:
            if not INTENTS.has(next) or int(INTENTS[next].enabled_in) == DISABLED: result.append(id + ": invalid transition to " + str(next))
        if not ConversationTemplates.has_line(id, "leave") and not ConversationTemplates.has_line("_wrap", "leave"): result.append(id + ": no exit line")
    for category: String in ["connect", "camp_work", "read", "about", "relationships"]:
        if not reached.has(category): result.append(category + ": no live intent")
    return result
