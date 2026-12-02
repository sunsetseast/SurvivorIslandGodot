class_name ConversationLines
extends RefCounted
## Phase 5E dialogue content (design-owned data; schema in TEMPLATE_CONTRACT.md).
## Pure data: no functions, no identity keys. Validated by
## ConversationTemplates.errors(), which CI runs through exchange_state_test.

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
    # M2 (CM10): an NPC acknowledging an earlier exchange; {topic} is an option label.
    "_recall": {
        "engage": {"default":["Last time you asked me: {topic}. Still thinking about it."]},
    },
    # M2 (CC8): the end of a bounded spend_time span.
    "_span_end": {
        "engage": {"default":["Good work. I'll take it from here."]},
    },
    "share_heard": {"engage": {"default":["Interesting."]}, "brief": {"default":["Okay."]}},
    "play_style": {"engage": {"default":["Carefully."]}, "withhold": {"default":["Too early to say."]}},
    "if_we_lose": {"engage": {"default":["Let's not lose."]}, "withhold": {"default":["Too early to say."]}},
    "pitch": {"engage": {"default":["I'm listening."]}, "decline": {"default":["Not yet."]}, "withhold": {"default":["I'd rather not get into that."]}},
    "clear_the_air": {"engage": {"default":["Okay."]}, "decline": {"default":["Not now."]}, "withhold": {"default":["I'd rather leave it."]}},
}

## Player-facing option labels, one per live or reserved intent. "{subject}" is
## filled by the engine from the player's own facts (a public name or an owned
## memory description), never from hidden state.
const OPTION_LABELS := {
    "check_in": "Check in", "get_to_know": "Get to know them", "joke": "Make a joke", "encourage": "Encourage",
    "thank_for_help": "Thank them for {subject}", "compliment_work": "Compliment their {subject}", "spend_time": "Work alongside",
    "camp": "How's camp?", "water": "Where's the water?", "what_needs_doing": "What needs doing?", "practical_request": "Ask for help with {subject}",
    "camp_mood": "How's the mood?", "read_person:helping": "Has {subject} been pulling their weight?",
    "read_person:close_with": "Who's {subject} close with?", "read_person:trust": "Do you trust {subject}?",
    "share_observation": "Tell them about {subject}", "ask_source": "Where did you hear that about {subject}?", "keep_between_us": "Keep this between us",
    "share_heard": "Pass on what you heard about {subject}", "play_style": "How are you playing this?", "if_we_lose": "If we lose...",
    "pitch": "Pitch working together", "clear_the_air": "Clear the air",
}
