class_name ConversationLabScenarios
extends RefCounted
## Phase 5E.1 M1 scenario registry. Scenarios are plain data (same shape as
## JSON), so specification scenarios are added as rows or loaded with
## `from_json`. Every row below is a GENERIC PLACEHOLDER until the owner-complaint
## scenario set replaces it ("placeholder": true is reported in every result).
##
## Shape: id, title, placeholder, description, seed, tribes,
##   cast:  {role: {name, attributes:{rating:1..10}}}
##   setup: [{op: meet|meet_all|edge|memory|advance, ...}]
##   steps: [{op: begin|act|answer_request|answer_invitation|end|advance|
##            wait_invitation|separate|rejoin, ...}]
##   expect: [{metric, op, value} | {transcript_contains}]
## Roles: player, partner, third .. ninth (own tribe, roster order), rival0...
## act.intent may be "@first" or "@follow_up"; act.subject may be a role or "@first".

const PLACEHOLDERS := [
    {"id":"placeholder.small_talk", "title":"Placeholder: small talk to the beat limit", "placeholder":true,
        "description":"Player opens with a met tribemate and keeps taking the first follow-up.",
        "seed":42, "tribes":2, "setup":[{"op":"meet_all"}],
        "steps":[{"op":"begin", "with":"partner"}, {"op":"act", "intent":"check_in"}, {"op":"act", "intent":"@follow_up"},
            {"op":"act", "intent":"@follow_up"}, {"op":"act", "intent":"@follow_up"}, {"op":"act", "intent":"@follow_up"},
            {"op":"act", "intent":"@follow_up"}, {"op":"act", "intent":"@first"}],
        "expect":[{"metric":"slot_leaks", "op":"==", "value":0}]},
    {"id":"placeholder.third_party", "title":"Placeholder: ask about a third castaway", "placeholder":true,
        "description":"Player asks the partner how far they trust another tribemate, then ends the talk.",
        "seed":42, "tribes":2, "setup":[{"op":"meet_all"}],
        "steps":[{"op":"begin", "with":"partner"}, {"op":"act", "intent":"check_in"},
            {"op":"act", "intent":"read_person:trust", "subject":"third"}, {"op":"end"}]},
    {"id":"placeholder.recall", "title":"Placeholder: remembered help, met again later", "placeholder":true,
        "description":"Partner remembers a water run; they talk, part, and talk again the next day (recall callback).",
        "seed":42, "tribes":2,
        "setup":[{"op":"meet_all"}, {"op":"memory", "owner":"player", "subject":"partner", "kind":3, "key":"water:lab"},
            {"op":"memory", "owner":"partner", "subject":"player", "kind":3, "key":"water:lab"}],
        "steps":[{"op":"begin", "with":"partner"}, {"op":"act", "intent":"thank_for_help", "subject":"@first"}, {"op":"end"},
            {"op":"advance", "ticks":2400}, {"op":"begin", "with":"partner"}, {"op":"act", "intent":"@first"}, {"op":"end"}]},
    {"id":"placeholder.personality_contrast", "title":"Placeholder: warm vs guarded partner", "placeholder":true,
        "description":"Same opener to a high-likeability partner and a low-likeability, high-paranoia one.",
        "seed":42, "tribes":2,
        "cast":{"partner":{"name":"Warm Fixture", "attributes":{"likeability":9, "connections":9, "paratend":2}},
            "third":{"name":"Guarded Fixture", "attributes":{"likeability":2, "connections":2, "paratend":9}}},
        "setup":[{"op":"meet_all"}],
        "steps":[{"op":"begin", "with":"partner"}, {"op":"act", "intent":"get_to_know"}, {"op":"act", "intent":"joke"}, {"op":"end"},
            {"op":"begin", "with":"third"}, {"op":"act", "intent":"get_to_know"}, {"op":"act", "intent":"joke"}, {"op":"end"}]},
    {"id":"placeholder.walk_away", "title":"Placeholder: separation mid-talk", "placeholder":true,
        "description":"The pair loses direct presence mid-conversation; the next move closes it as left.",
        "seed":42, "tribes":2, "setup":[{"op":"meet_all"}],
        "steps":[{"op":"begin", "with":"partner"}, {"op":"act", "intent":"check_in"}, {"op":"separate", "a":"player", "b":"partner"},
            {"op":"act", "intent":"@first"}, {"op":"rejoin", "a":"player", "b":"partner"}]},
    {"id":"placeholder.npc_approach", "title":"Placeholder: wait for an NPC approach", "placeholder":true,
        "description":"Time passes until a tribemate approaches the player (bounded), who accepts.",
        "seed":42, "tribes":2, "setup":[{"op":"meet_all"}],
        "steps":[{"op":"wait_invitation", "max_ticks":2400}, {"op":"answer_invitation", "answer":"accept"}, {"op":"act", "intent":"@first"}, {"op":"end"}]},
]

static func all() -> Array:
    return PLACEHOLDERS.duplicate(true)

static func ids() -> Array:
    return all().map(func(s: Dictionary) -> String: return s.id)

static func find(id: String) -> Dictionary:
    for row: Dictionary in all():
        if row.id == id: return row
    return {}

## A scenario (or {"scenarios":[...]}) from JSON text; [] when malformed.
static func from_json(text: String) -> Array:
    var parser := JSON.new()
    if parser.parse(text) != OK: return []
    var parsed: Variant = parser.data
    var rows: Array = []
    if parsed is Dictionary and parsed.has("scenarios") and parsed.scenarios is Array: rows = parsed.scenarios
    elif parsed is Dictionary: rows = [parsed]
    elif parsed is Array: rows = parsed
    return rows.filter(func(r: Variant) -> bool: return r is Dictionary and r.get("id") is String and r.get("steps") is Array)

## Runs one scenario on a fresh Lab and returns its report.
static func run(scenario: Dictionary) -> Dictionary:
    var lab := ConversationLab.new()
    lab.start(scenario)
    var report := lab.run_all()
    lab.close()
    return report
