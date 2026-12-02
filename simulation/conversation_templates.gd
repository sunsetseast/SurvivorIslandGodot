class_name ConversationTemplates
extends RefCounted
## Provisional v9 dialogue templates (OD11): keyed by intent, response, then
## conversational style or relationship band. Never keyed by contestant identity.
## Slots are filled only from the speaker's owned facts or public names.
## Content may be extended by design through this file; the schema is fixed below.

const STYLES := ["warm", "direct", "reserved", "playful", "steady"]
const BANDS := ["close", "friendly", "acquainted", "stranger", "guarded", "tense"]
const SLOTS := ["{subject}", "{need}", "{role}", "{mood}", "{other}", "{level}"]
const MAX_LINE := 120

const LINES := {
    "check_in": {
        "engage": {"default":["Holding up. Thanks for asking.", "Better now that the fire's going."], "warm":["Honestly? Better for you asking. How about you?"], "direct":["Fine. Tired, but fine."], "reserved":["I'm managing."], "playful":["Still alive, still sandy. Can't complain."], "close":["Better now. It's good to talk to you."]},
        "brief": {"default":["I'm fine.", "Okay, I guess."], "guarded":["Fine."]},
    },
    "get_to_know": {
        "engage": {"default":["Back home I'm the one who fixes everything. Out here, same job.", "I came here to prove I can last. What about you?"], "warm":["I've got people at home I'm doing this for. You?"], "direct":["I'm here to play hard. That's the short version."], "playful":["Long story. Short version: I like a challenge."]},
        "brief": {"default":["Not much to tell yet.", "Maybe another time."]},
        "deflect": {"default":["Let's save the life stories for later.", "Ask me again when we've eaten."]},
    },
    "joke": {
        "engage": {"default":["Ha. Okay, that one got me.", "You're going to keep morale up out here."], "playful":["Ha! Keep those coming."]},
        "flat": {"default":["...Right.", "Not really the moment."], "reserved":["Hm."]},
    },
    "encourage": {
        "engage": {"default":["Thanks. I needed that.", "That actually helps. Thank you."], "warm":["You have no idea how much that helps."]},
        "brief": {"default":["Thanks.", "Appreciate it."]},
    },
    "thank_for_help": {
        "engage": {"default":["Of course. We all need water.", "Anytime. Glad you noticed."], "warm":["That means a lot. Happy to help."], "direct":["Someone had to do it."]},
        "brief": {"default":["Sure.", "No problem."]},
    },
    "compliment_work": {
        "engage": {"default":["Thanks. Someone had to haul it.", "Appreciate that. It was heavy going."], "playful":["Finally, someone noticed my talents."]},
        "brief": {"default":["Thanks.", "Just doing my part."]},
    },
    "spend_time": {
        "engage": {"default":["Sure, grab the other end.", "Yeah, work's easier with company."]},
        "busy": {"default":["Not now, I've got to sort myself out first."]},
        "decline": {"default":["I'd rather work on my own for a bit."]},
    },
    "camp": {
        "engage": {"default":["Camp feels like it's settling in.", "People are finding their rhythm."], "direct":["Could be better. Could be worse."]},
        "brief": {"default":["It's camp.", "Hard to say yet."]},
    },
    "water": {
        "engage": {"default":["The well's up the freshwater trail.", "Follow the trail inland. The well's at the end."]},
        "brief": {"default":["Up the trail."]},
    },
    "what_needs_doing": {
        "engage": {"default":["We're low on {need}, from what I can see.", "Looks like we could use {need}."], "direct":["{need}. We need {need}."]},
        "brief": {"default":["Things look covered right now.", "Nothing urgent that I can see."]},
    },
    "practical_request": {
        "engage": {"default":["Yes, I'll try to help with that."]},
        "decline": {"default":["No thanks, I'll choose my own work."]},
        "busy": {"default":["Busy right now."]},
    },
    "camp_mood": {
        "engage": {"default":["Feels {mood} to me.", "From what I've seen, things are {mood}."], "reserved":["Hard to read. Maybe {mood}."]},
        "brief": {"default":["Too early to tell."]},
        "deflect": {"default":["I try not to read too much into it."]},
    },
    "read_person:helping": {
        "engage": {"default":["I've seen {subject} {role}.", "From what I've seen, {subject} has been {role}."], "close":["Honestly? {subject} has been {role}."]},
        "brief": {"default":["Haven't seen much from {subject} yet.", "Not sure. I haven't really seen."]},
        "withhold": {"default":["I'd rather not say.", "That's not mine to judge."]},
        "deflect": {"default":["Why don't you ask {subject}?", "Let's talk about something else."]},
    },
    "read_person:close_with": {
        "engage": {"default":["I've seen {subject} talking with {other} a lot.", "{subject} seems to spend time with {other}."]},
        "brief": {"default":["Haven't noticed {subject} with anyone in particular."]},
        "withhold": {"default":["I don't keep track of that."]},
        "deflect": {"default":["People talk to everyone out here."]},
    },
    "read_person:trust": {
        "engage": {"default":["{level}", "Honestly? {level}"]},
        "brief": {"default":["Too early to tell.", "Not sure yet."]},
        "withhold": {"default":["I'd rather keep that to myself."]},
        "deflect": {"default":["Trust is a big word this early."]},
    },
    "share_observation": {
        "engage": {"default":["Good to know. Thanks for telling me.", "Huh. I didn't know that."]},
        "brief": {"default":["Okay.", "If you say so."]},
    },
    "ask_source": {
        "engage": {"default":["I saw it myself.", "Nobody told me. I was there."]},
        "brief": {"default":["Just something I noticed."]},
        "withhold": {"default":["I'd rather not say where I heard it."]},
        "deflect": {"default":["Does it matter?"]},
    },
    "keep_between_us": {
        "engage": {"default":["Of course. Between us.", "You have my word on that."]},
        "hedge": {"default":["I'll try, but I can't promise."]},
        "decline": {"default":["Don't tell me anything you don't want repeated."]},
    },
    "_wrap": {
        "leave": {"default":["I should get back to the fire.", "I need to get some water. Talk later."]},
    },
    "_repeat": {
        "brief": {"default":["We covered that earlier.", "Like I said before."]},
    },
    "share_heard": {"engage": {"default":["Interesting."]}, "brief": {"default":["Okay."]}},
    "play_style": {"engage": {"default":["Carefully."]}, "withhold": {"default":["Too early to say."]}},
    "if_we_lose": {"engage": {"default":["Let's not lose."]}, "withhold": {"default":["Too early to say."]}},
    "pitch": {"engage": {"default":["I'm listening."]}, "decline": {"default":["Not yet."]}, "withhold": {"default":["I'd rather not get into that."]}},
    "clear_the_air": {"engage": {"default":["Okay."]}, "decline": {"default":["Not now."]}, "withhold": {"default":["I'd rather leave it."]}},
}

static func has_line(intent: String, response: String) -> bool:
    return not LINES.get(intent, {}).get(response, {}).get("default", []).is_empty()

## Deterministic choice: band first, then style, then default; variant by hash.
static func pick(intent: String, response: String, style: String, band: String, roll: int) -> Dictionary:
    var family: Dictionary = LINES.get(intent, {}).get(response, {})
    var key := "default"
    if family.has(band): key = band
    elif family.has(style): key = style
    var lines: Array = family.get(key, [])
    if lines.is_empty(): return {}
    return {"intent":intent, "response":response, "set":key, "variant":absi(roll) % lines.size()}

static func render(line: Dictionary, params: Dictionary) -> String:
    var text: String = LINES[line.intent][line.response][line.set][int(line.variant)]
    for slot: String in params:
        text = text.replace("{" + slot + "}", str(params[slot]))
    return text

## Template validator: schema, no identity keys, bounded length, known slots.
static func errors() -> Array[String]:
    var result: Array[String] = []
    for intent: String in ConversationCatalog.INTENTS:
        for response: String in ConversationCatalog.INTENTS[intent].responses:
            if not has_line(intent, response): result.append(intent + "." + response + ": reachable response has no line")
        if ConversationCatalog.INTENTS[intent].subject == "person" and not has_line(intent, "withhold"): result.append(intent + ": prying needs a withhold line")
    for intent: String in LINES:
        if not intent.begins_with("_") and not ConversationCatalog.INTENTS.has(intent): result.append(intent + ": unknown intent")
        for response: String in LINES[intent]:
            if response not in ConversationCatalog.RESPONSES: result.append(intent + ": unknown response " + response)
            var family: Dictionary = LINES[intent][response]
            if not family.has("default"): result.append(intent + "." + response + ": no default")
            for key: String in family:
                if key != "default" and key not in STYLES and key not in BANDS: result.append(intent + "." + response + ": key is not a style or band: " + key)
                for line: Variant in family[key]:
                    var text := str(line)
                    if text.length() > MAX_LINE or text.is_empty(): result.append(intent + "." + response + ": line length")
                    var stripped := text
                    for slot: String in SLOTS: stripped = stripped.replace(slot, "")
                    if stripped.contains("{") or stripped.contains("}"): result.append(intent + "." + response + ": unknown slot")
    return result
