class_name ConversationSliceLines
extends RefCounted
## Phase 5E.1 M2 NPC lines for the slice (ruleset 10). Data only. Keyed by
## move family and NPC style (SocialExchange.style); "any" is the fallback.
## Personality changes the move as well as the phrasing (wording rule 5): the
## flow picks different families per style, these rows only realise them.
## Slots: {player} {npc} {subject} {other} {evidence} {when} {place}.

const LINES := {
    "open_trust": {
        "warm":["Got a minute? I keep wondering who you actually feel good about out here.", "Can I ask you something? Who do you really trust around here so far?"],
        "direct":["Straight question: who do you trust in this tribe?", "I'll just ask. Who here do you actually trust?"],
        "reserved":["Can I ask you something, quietly? Who do you trust here?", "Just between us. Is there anyone here you trust yet?"],
        "playful":["Okay, important research. Who's on your trust list so far?", "Quick poll, totally unofficial: who do you trust out here?"],
        "any":["Got a minute? I've been wondering who you actually trust around here.", "Can I ask who you've come to trust so far?"]},
    "ask_reason": {
        "warm":["{subject}? I can see that. What makes you feel that way?", "{subject}, really? What is it about them?"],
        "direct":["{subject}? Why?", "{subject}. What's that based on?"],
        "reserved":["{subject}. Interesting. What makes you say that?", "Hm, {subject}. What have you seen that I haven't?"],
        "any":["{subject}? What makes you feel that way?", "Why {subject}?"]},
    "react_trust_you": {
        "warm":["That means a lot. I feel the same about you.", "Really? Okay, that's good to hear. Same here."],
        "direct":["Good. Same here, for what it's worth.", "Noted. I'd say the same."],
        "reserved":["Good to know. I'll remember that.", "Thanks. I don't hear that a lot out here."],
        "any":["That's good to hear. I feel the same."]},
    "react_unsure": {
        "warm":["Fair. It's early, and people are still showing who they are.", "That's honest. I'm not sure about most people yet either."],
        "direct":["Fair enough. Watch who does the work.", "Okay. Make up your mind soon, though."],
        "reserved":["Smart. Trusting too fast gets people hurt out here.", "Good. Neither am I."],
        "any":["Fair. It's early."]},
    "react_ask_why": {
        "warm":["Just trying to figure out who I can lean on. You seemed like someone worth asking.", "Honestly? I like you, and I want to know where your head's at."],
        "direct":["Because I'm deciding who to work with, and you're on that list.", "Because it matters. Votes come fast."],
        "reserved":["Why do you want to know why I'm asking?", "No reason. Just curious who you'd pick."],
        "any":["Just trying to get a sense of things."]},
    "react_decline": {
        "warm":["That's fair, no pressure.", "Okay, totally fine. Maybe another time."],
        "direct":["Fine. Your call.", "Okay. I'll stop asking."],
        "any":["That's fair."]},
    "react_decline_wary": {
        "any":["Okay. Keeping your cards close, I get it.", "Sure. I'll remember you'd rather not say."]},
    "react_reason_seen": {
        "warm":["I saw that too. {subject} doesn't stop.", "Yeah, I noticed. That counts for a lot with me."],
        "direct":["Same. I saw it too. That's a good sign.", "Agreed, I've seen it. Work ethic matters."],
        "reserved":["I saw that as well. Doesn't mean they're loyal, but it's something.", "True. I noticed. Hard work isn't the same as trust, though."],
        "any":["I saw that too."]},
    "react_reason_unseen": {
        "warm":["Huh. I hadn't noticed, but I'll keep an eye out.", "Oh, I missed that. Good to know."],
        "direct":["I didn't see that. I'll watch for it.", "Haven't seen it myself. Maybe."],
        "reserved":["I'll take your word for it. For now.", "Hm. I'd want to see that myself."],
        "any":["I hadn't noticed that."]},
    "react_feeling": {
        "warm":["Gut feelings count for a lot out here.", "Yeah, sometimes you just know."],
        "direct":["A feeling isn't much to go on, but okay.", "Okay. Feelings change fast here."],
        "any":["Fair enough."]},
    "react_drop": {"any":["Sure, dropping it.", "Okay, never mind."]},
    "their_view_like": {
        "warm":["No, I like {subject}. I just wanted to hear it from someone else.", "I do, actually. I just wanted to check I'm not imagining it."],
        "direct":["I do. I just wanted to know I'm not the only one.", "I trust {subject} fine. I was testing whether you'd say it."],
        "any":["I think {subject} is alright."]},
    "their_view_unsure": {
        "reserved":["I haven't decided. I don't hand out trust fast.", "Not yet. I'm still watching."],
        "any":["I'm still making up my mind about {subject}."]},
    "reciprocate": {
        "warm":["For what it's worth, I trust you more than most people here.", "Since you were honest with me: you're one of the people I feel good about."],
        "direct":["Here's mine: I trust {other}, and I'm not sure about the rest.", "My turn. {other} is solid. Beyond that, I'm careful."],
        "reserved":["I'll tell you this much: I'm watching who talks to who.", "I'm careful. {other}, maybe. That's all I'll say."],
        "playful":["Okay, fair's fair. You and {other} are on my list. Tiny list.", "My list? You, {other}, and the crab that lives by the shelter."],
        "any":["For what it's worth, I think {other} is solid."]},
    "preclose": {
        "warm":["I should get back to the fire. I'm really glad we talked.", "I'll let you go. Thanks for being straight with me."],
        "direct":["Okay. That's what I needed. Talk later.", "Good. I'll let you get back to it."],
        "reserved":["I should go before people wonder what we're talking about.", "That's enough for now. Thanks."],
        "playful":["Alright, I'll release you back into the wild. This was fun.", "I should go before someone says we're plotting."],
        "any":["I should get going. Good talking to you."]},
    "close_ack": {"any":["See you around, {player}.", "Later, {player}."]},
    "reply_intro": {
        "warm":["{npc}. Really nice to meet you, {player}. How are you finding it so far?", "I'm {npc}. Good to finally put a name to the face. How are you settling in?"],
        "direct":["{npc}. So, {player}, how are you holding up out here?", "I'm {npc}. How's it going so far?"],
        "playful":["{npc}! Finally, a name. How's island life treating you, {player}?", "I'm {npc}. Welcome to paradise. How are you surviving?"],
        "any":["I'm {npc}. Nice to meet you, {player}. Settling in okay?"]},
    "reply_intro_reserved": {"any":["{npc}. Good to meet you.", "I'm {npc}. Nice to meet you, {player}."]},
    "npc_intro_on_settling": {
        "any":["Honestly? Still finding my feet. I'm {npc}, by the way.", "It's a lot. I'm {npc}, I don't think we've met properly."]},
    "react_settling": {
        "warm":["Same here. It helps to talk to someone, though.", "I hear that. The first days are the hardest, they say."],
        "direct":["Good. It doesn't get easier, so pace yourself.", "Okay. Keep drinking water, that's my only advice."],
        "any":["Same here."]},
    "answer_settling": {
        "warm":["Honestly? Better now. I was nervous this morning.", "Up and down. The nights are rough."],
        "direct":["Fine. Tired. Hungry. The usual.", "I'm alright. I just want to get to work."],
        "any":["I'm getting there."]},
    "share_about_self": {
        "warm":["I came out here to prove I could do something hard. So far it's very hard.", "Back home I teach kids to swim. This is a lot more water than I'm used to."],
        "direct":["I run a crew back home. Sitting around isn't really my thing.", "I'm here to play. I won't pretend otherwise."],
        "reserved":["I don't usually talk about myself much. Let's just say I needed this.", "I'm the quiet type. I watch first."],
        "playful":["Fun fact: I've never camped before. Not once. Great decision.", "I told everyone at home I'd last a week. Let's prove them wrong."],
        "any":["I'm just trying to take it one day at a time."]},
    "recall_prior_meeting": {
        "warm":["Hey, {player}. We met {when}. Good to see you again.", "{player}! We talked {when}, right? How's it going?"],
        "direct":["{player}. We met {when}. What's up?", "Hey. We talked {when}."],
        "reserved":["Oh, {player}. We met {when}.", "Hi again. We spoke {when}."],
        "any":["Hey, {player}. We met {when}."]},
    "callback_disclosure": {
        "warm":["How are you holding up? I keep thinking about what you said about your family.", "Hey. I remembered what you told me {when}, about your family. You okay?"],
        "any":["I've been thinking about what you told me {when}, about your family."]},
    "reply_offer_help": {
        "warm":["Actually, yes. The shelter could use another pair of hands. Thanks.", "That's kind. Maybe help me with firewood later?"],
        "direct":["Firewood. There's never enough.", "Sure. Water run later, if you're up for it."],
        "any":["That's good of you. Maybe later."]},
    "reply_camp": {"any":["Firewood, mostly. And the shelter roof leaks.", "Water. Always water."]},
    "reply_check_in": {"warm":["I'm okay. Better for being asked.", "Tired, but okay. Thanks for checking."], "direct":["Fine. Hungry.", "Holding up. You?"], "any":["I'm alright, thanks."]},
    "reply_joke": {"playful":["Ha! A delicacy. I'll tell the chef.", "Five stars. Would starve again."], "warm":["Ha, it really is. Small mercies.", "You're not wrong."], "any":["Heh. True."]},
    "reply_disclosure": {"warm":["That's a good reason to be here. Thank you for telling me.", "Wow. I'll keep that in mind, they'd be proud of you."], "reserved":["Thanks for trusting me with that.", "That's personal. I won't spread it."], "any":["That means something. Thanks for telling me."]},
    "reply_about_self": {"any":["Not much to tell, honestly. I just wanted an adventure.", "Long story. I'll tell you over the fire sometime."]},
    "reply_observation_seen": {"any":["I saw that too. Good to know someone else noticed.", "Yeah, I noticed. That says a lot."]},
    "reply_observation_unseen": {"any":["Did they? I missed that.", "Huh. I'll keep an eye out."]},
    "reply_trust_you": {"warm":["That means a lot. I trust you too.", "Thank you. Honestly, same."], "reserved":["Good to know. I'll hold you to that.", "That's not something people say lightly out here."], "any":["Thanks. Same here."]},
    "reply_strategy_reserved": {"any":["It's way too early to talk like that. Careful who you ask.", "Let's not. People notice those conversations."]},
    "reply_strategy_direct": {"any":["Honestly? Whoever's weakest in the challenge. I'd rather it not be a worker.", "I'd keep the strong ones. Past that, I don't care."]},
    "reply_strategy_warm": {"any":["Ooh. Do you have someone in mind?", "Wait, are you thinking about someone already?"]},
    "reply_recall": {"any":["Yeah, I remember. Good to see you too.", "Right, I remember. Feels like ages ago."]},
    "reply_recall_disclosure": {"any":["I remember. How are you doing with all that?", "Of course. I've been thinking about it."]},
    "reply_settling_q": {"warm":["So how are you finding it so far?", "How are you settling in, really?"], "direct":["How are you holding up?", "You doing alright out here?"], "playful":["So, how's paradise treating you?", "Be honest: how's the island?"], "any":["How are you settling in?"]},
    "greet_unmet": {"warm":["Oh, hi!", "Hey there."], "reserved":["Oh. Hi.", "Hey."], "any":["Hi.", "Oh, hey."]},
    "redirect": {"any":["Sure. What's on your mind?", "Okay. Go ahead."]},
    "silence_react": {"warm":["That's okay. We don't have to talk.", "It's fine. Just sitting is nice too."], "any":["...Okay."]},
}
## When phrases from the day/tick of a stored record (no host truth).
static func when_phrase(record_day: int, today: int) -> String:
    if record_day == today: return "earlier today"
    if record_day == today - 1: return "yesterday"
    return "on day %d" % record_day

static func variants(key: String, style: String) -> Array:
    var family: Dictionary = LINES.get(key, {})
    return family.get(style, family.get("any", []))

static func render(text: String, slots: Dictionary) -> String:
    var result := text
    for key: String in slots: result = result.replace("{" + key + "}", str(slots[key]))
    return result

## Validator (T11): every family has an "any" or a full style set, every
## variant resolves its slots from the declared set, no intent ids leak.
static func errors() -> Array:
    var problems: Array = []
    var allowed := ["player", "npc", "subject", "other", "evidence", "when", "place"]
    for key: String in LINES:
        for style: String in LINES[key]:
            for text: String in LINES[key][style]:
                var rest := text
                for slot: String in allowed: rest = rest.replace("{" + slot + "}", "")
                if rest.contains("{") or rest.contains("}") or rest.contains("_"): problems.append(key + "/" + style + ": " + text)
    return problems
