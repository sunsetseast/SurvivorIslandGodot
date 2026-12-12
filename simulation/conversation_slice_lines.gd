class_name ConversationSliceLines
extends RefCounted
## Phase 5E.1 M2 NPC lines for the slice (ruleset 10). Data only. Keyed by
## move family and NPC style (SocialExchange.style); "any" is the fallback.
## Personality changes the move as well as the phrasing (wording rule 5): the
## flow picks different families per style, these rows only realise them.
## Slots: {player} {npc} {subject} {other} {evidence} {when} {place}.

const LINES := {
"cite_conflicting":{"any":["You've described your trust in {subject} differently. Has your view changed?","I'm hearing different things from you about {subject}. How should I understand that?"]},"claim_changed":{"any":["Fair enough. People can change their minds. I'll keep the timing in mind.","I understand that your view has moved on. I'm still making up my own mind."]},"claim_corrected":{"any":["Thanks for correcting that. I'll remember both what you said and the correction.","All right. That helps explain the difference, though I'll stay cautious."]},"npc_intro":{"any":["I'm {npc}. Good to have a moment to get acquainted.","I don't think we've properly talked. I'm {npc}."]},"npc_bond":{"any":["I wanted to get to know you a little better.","We've been busy. Good to have a moment to talk."]},"npc_trust_question":{"any":["Who do you feel you can trust so far?","Is there anyone you feel comfortable trusting here?"]},"npc_trust_guarded":{"any":["I'm still working that out. I'd rather keep it to myself for now.","I don't want to name anybody right now."]},"npc_trust_answer":{"any":["I feel I can trust {subject}, so far. It's still my own read.","{subject} is someone I feel comfortable with, though things can change."]},"npc_bond_reply":{"any": ["Good to talk. We're still figuring each other out.", "I'm glad we have a moment. Let's see how we get on."]},"source_own":{"any": ["That's my own read. I could be wrong.", "I'm describing how it looks to me, rather than quoting anyone."]},"source_named":{"any": ["{source} told me. I haven't independently checked it.", "I heard it from {source}; that's a report, not something I witnessed."]},"source_protected":{"any": ["I can't name them. You're right to weigh that when you consider the story.", "I'd rather protect their confidence. I understand if that leaves you uncertain."]},"stir_reaction":{"any": ["That's a serious suggestion. I'll make up my own mind about {subject}.", "I'll keep it in mind, but I don't want to turn on {subject} on somebody else's say-so."]},"confidential_declined":{"any":["I can listen, but I can't promise to keep everything to myself.","I don't want to promise confidentiality when I might need to act on what I hear."]},"confidential_agreed":{"any": ["I'll treat what you share here as confidential.", "We can keep this conversation private."]},
    "ask_reason_noncommittal": {"any":["{subject}, huh. What have you seen?","{subject}. Interesting. What makes you say that?"]},
    "reciprocate_withheld": {"any":["I'm keeping my own read quiet for now.","Still working that out, honestly."]},
    "probe_pair": {"any":["How are you getting on with {other}?","You and {other} seem to get along. How's that going?"]},
    "cite_vague_you": {"any":["Someone mentioned seeing you with {other} at the {place}. What was that about?","Someone said you and {other} were talking at the {place}. Should I be worried?"]},
    "cite_vague_pair": {"any":["Someone mentioned {subject} and {other} off together at the {place}. Have you noticed that?","Someone mentioned {subject} and {other} talking quietly at the {place}. Does that match what you have seen?"]},
    "react_distrust": {"any":["You don't trust {subject}? That's worth knowing. I'll keep my eyes open.","Huh. I hadn't heard anyone say that about {subject} yet."]},
    "react_like_not_trust": {"any":["Liking someone and trusting them aren't the same thing out here. Fair.","That's a careful line to draw with {subject}. I get it."]},
    "react_trust_changing": {"any":["Something change with {subject}? You don't have to say what.","Less now. Okay. I'll remember that."]},
    "npc_share_seen": {"any":["I saw {subject} and {other} talking at the {place}.","I noticed {subject} and {other} together at the {place}. I don't know what they discussed."]},
    "npc_withhold_seen": {"any":["Nothing worth mentioning today.","Quiet day. Nothing to report."]},
    "npc_receive": {"any":["Huh. Good to know.","Interesting. Thanks for telling me."]},
    # Phase 5G G2a-1 approach families (NPC-to-NPC). The speaker never says why.
    "npc_confront": {"any":["I've heard you have doubts about me. I'd rather hear it from you.","Word is you're not sure about me. Is that fair?"]},
    "npc_confront_admit": {"any":["I've had some doubts. Nothing personal.","Honestly? I'm not sure about you yet."]},
    "npc_confront_deny": {"any":["That's not how I feel about you.","I don't know where that came from. We're fine."]},
    "npc_ask_about": {"any":["How do you read {subject} lately?","What do you make of {subject} these days?"]},
    "npc_ask_pretext": {"any":["{subject} was saying good things about you earlier. How do you read them?","{subject} seems to like you. What do you make of them?"]},
    "npc_probe_other": {"any":["How are you getting on with {other}?","You and {other} seem to get along. How's that going?"]},
    "npc_other_good": {"any":["{other}? I feel good about them, so far.","I trust {other}, for what it's worth."]},
    "npc_other_doubt": {"any":["{other}? I'm not sure about them, to be honest.","I keep my distance from {other} a bit."]},
    "npc_other_unsure": {"any":["{other}? Hard to say yet.","I haven't made up my mind about {other}."]},
    "npc_partner_praise": {"any":["You've been carrying a lot around camp. We'd work well together.","I've seen how much you get done. We should team up on the work."]},
    "npc_partner_accept": {"any":["I'd like that. Let's keep at it.","Sounds good. We work well together."]},
    "npc_partner_maybe": {"any":["Maybe. Let's see how the next few days go.","Could be. I'm keeping my options open."]},
    "npc_share_confidential": {"any":["Between us: I saw {subject} and {other} together at the {place}.","Keep this to yourself, but {subject} and {other} were talking at the {place}."]},
    "cite_seen_you": {"any":["I saw you and {other} at the {place} {when}. What was that about?","You and {other} looked deep in it at the {place} {when}. Anything I should know?"]},
    "cite_seen_pair": {"any":["I saw {subject} and {other} together at the {place} {when}. What do you make of that?","{subject} and {other} keep ending up together. I noticed it at the {place} {when}. What's your read?"]},
    "cite_told_you": {"any":["{source} mentioned seeing you with {other} at the {place}. What was that about?","I heard from {source} that you and {other} were talking at the {place}. Should I be worried?"]},
    "cite_told_pair": {"any":["{source} says {subject} and {other} were off together at the {place}. Have you noticed that?","I heard {subject} and {other} were talking quietly at the {place}. Does that match what you've seen?"]},
    "reciprocate_you": {"warm":["For what it's worth, I trust you more than most people here.","Since you were honest with me: you're one of the people I feel good about."],
        "any":["For what it's worth, you're one of the people I feel good about here.","I'll say it plainly: I trust you more than most."]},
    "reciprocate_early": {"any":["I'd like to get to know you better.","I don't have a list yet. I'd like to get to know you better, though."]},
    "ask_reason_agree": {"warm":["{subject}? Me too, actually. What made you notice?"],"direct":["{subject}. Same here. What's yours based on?"],"reserved":["{subject}. I'd lean the same way. What have you seen?"],
        "any":["{subject}? I feel similarly. What makes you say that?"]},
    "ask_reason_unknown": {"warm":["I haven't seen much of {subject} myself yet. What makes you feel that way?"],"direct":["I don't know {subject} well enough to agree yet. Why them?"],
        "reserved":["I don't know {subject} well enough to say. What have you seen?"],"any":["I haven't seen much of {subject} myself. What makes you say that?"]},
    "answer_settling_night": {"warm":["Up and down. The nights are rough.","Better in the daytime. The nights are rough."],"direct":["Tired. Last night was cold.","Fine. I didn't sleep much."],
        "any":["I'm getting there. Sleeping out here takes some getting used to."]},
    "share_light": {"any":["Short version: I wanted to see if I could do this. The long version can wait until we know each other a bit.","I'll tell you the real story once we've spent more time together. For now, I'm just glad to be here."]},
    "strategy_deflect": {"any":["Let's get the shelter up first. The rest can wait.","Shelter first. Then we can talk about everything else."]},
    "open_practical":{"any":["Could you help me with {need} when you have a moment?","I could use a hand with {need}. Are you free to help?"]},
    "practical_agreed":{"any":["Thanks. Let's see how it goes; we can check back when it's done.","I appreciate the offer. Let me know how you get on."]},
    "practical_unable":{"any":["It looks like that won't work right now. No need to promise something you can't do.","Never mind for now. We can try again when it makes sense."]},
    "private_story_later":{"any":["I'd rather keep a little of home to myself until we've talked more. Nothing against you.","That's a longer conversation than I'm ready for right now. We can get to know each other a bit at a time."]},
    "privacy_pause":{"any":["There are people close by now. I'd rather keep the personal part of this between us.","Let's leave the sensitive details for somewhere quieter. We can talk about camp for now."]},
    "open_trust": {
        "warm": [
            "Got a minute? I keep wondering who you actually feel good about out here.",
            "Can I ask you something? Who do you really trust around here so far?"
        ],
        "direct": [
            "Straight question: who do you trust in this tribe?",
            "I'll just ask. Who here do you actually trust?"
        ],
        "reserved": [
            "Can I ask you something, quietly? Who do you trust here?",
            "Just between us. Is there anyone here you trust yet?"
        ],
        "playful": [
            "Okay, important research. Who's on your trust list so far?",
            "Quick poll, totally unofficial: who do you trust out here?"
        ],
        "any": [
            "Got a minute? I've been wondering who you actually trust around here.",
            "Can I ask who you've come to trust so far?"
        ]
    },
    "ask_reason": {
        "warm": [
            "{subject}? I can see that. What makes you feel that way?",
            "{subject}, really? What is it about them?"
        ],
        "direct": [
            "{subject}? Why?",
            "{subject}. What's that based on?"
        ],
        "reserved": [
            "{subject}. Interesting. What makes you say that?",
            "Hm, {subject}. What have you seen that I haven't?"
        ],
        "any": [
            "{subject}? What makes you feel that way?",
            "Why {subject}?"
        ]
    },
    "react_trust_you": {
        "warm": [
            "That means a lot. I feel the same about you.",
            "Really? Okay, that's good to hear. Same here."
        ],
        "direct": [
            "Good. Same here, for what it's worth.",
            "Noted. I'd say the same."
        ],
        "reserved": [
            "Good to know. I'll remember that.",
            "Thanks. I don't hear that a lot out here."
        ],
        "any": [
            "That's good to hear. I feel the same.",
            "Hearing that changes how I think about working with you. I feel good about it too."
        ]
    },
    "react_unsure": {
        "warm": [
            "Fair. It's early, and people are still showing who they are.",
            "That's honest. I'm not sure about most people yet either."
        ],
        "direct": [
            "Fair enough. Watch who does the work.",
            "Okay. Make up your mind soon, though."
        ],
        "reserved": [
            "Smart. Trusting too fast gets people hurt out here.",
            "Good. Neither am I."
        ],
        "any": [
            "Fair. It's early.",
            "You don't owe anyone a definite answer before you've made up your mind."
        ]
    },
    "react_ask_why": {
        "warm": [
            "Just trying to figure out who I can lean on. You seemed like someone worth asking.",
            "Honestly? I like you, and I want to know where your head's at."
        ],
        "direct": [
            "Because I'm deciding who to work with, and you're on that list.",
            "Because it matters. Votes come fast."
        ],
        "reserved": [
            "Why do you want to know why I'm asking?",
            "No reason. Just curious who you'd pick."
        ],
        "any": [
            "Just trying to get a sense of things.",
            "I'm thinking about who I can rely on, and I wanted your perspective rather than guessing."
        ]
    },
    "react_decline": {
        "warm": [
            "That's fair, no pressure.",
            "Okay, totally fine. Maybe another time."
        ],
        "direct": [
            "Fine. Your call.",
            "Okay. I'll stop asking."
        ],
        "any": [
            "That's fair.",
            "We can leave that private. There's plenty else to talk about."
        ]
    },
    "react_decline_wary": {
        "any": [
            "Okay. Keeping your cards close, I get it.",
            "Sure. I'll remember you'd rather not say."
        ]
    },
    "react_reason_seen": {
        "warm": [
            "I saw that too. {subject} doesn't stop.",
            "Yeah, I noticed. That counts for a lot with me."
        ],
        "direct": [
            "Same. I saw it too. That's a good sign.",
            "Agreed, I've seen it. Work ethic matters."
        ],
        "reserved": [
            "I saw that as well. Doesn't mean they're loyal, but it's something.",
            "True. I noticed. Hard work isn't the same as trust, though."
        ],
        "any": [
            "I saw that too.",
            "What you noticed fits the work I saw as well. It gives us something concrete to go on."
        ]
    },
    "react_reason_unseen": {
        "warm": [
            "Huh. I hadn't noticed, but I'll keep an eye out.",
            "Oh, I missed that. Good to know."
        ],
        "direct": [
            "I didn't see that. I'll watch for it.",
            "Haven't seen it myself. Maybe."
        ],
        "reserved": [
            "I'll take your word for it. For now.",
            "Hm. I'd want to see that myself."
        ],
        "any": [
            "I hadn't noticed that.",
            "I can't confirm it myself, but I understand why that matters to you."
        ]
    },
    "react_feeling": {
        "warm": [
            "Gut feelings count for a lot out here.",
            "Yeah, sometimes you just know."
        ],
        "direct": [
            "A feeling isn't much to go on, but okay.",
            "Okay. Feelings change fast here."
        ],
        "any": [
            "Fair enough.",
            "I won't treat a feeling as proof, but it's part of getting to know people."
        ]
    },
    "react_drop": {
        "any": [
            "Sure, dropping it.",
            "Okay, never mind."
        ]
    },
    "their_view_like": {
        "warm": [
            "No, I like {subject}. I just wanted to hear it from someone else.",
            "I do, actually. I just wanted to check I'm not imagining it."
        ],
        "direct": [
            "I do. I just wanted to know I'm not the only one.",
            "I trust {subject} fine. I was testing whether you'd say it."
        ],
        "any": [
            "I think {subject} is alright.",
            "There are things I like about {subject}. I want to see whether that holds up over time."
        ]
    },
    "their_view_unsure": {
        "reserved": [
            "I haven't decided. I don't hand out trust fast.",
            "Not yet. I'm still watching."
        ],
        "any": [
            "I'm still making up my mind about {subject}.",
            "I do not have enough of my own experience with {subject} to give you a confident answer."
        ]
    },
    "reciprocate": {
        "warm": [
            "For what it's worth, I feel good about {other}.",
            "Since you were honest with me: {other} is someone I feel good about."
        ],
        "direct": [
            "Here's mine: I trust {other}, and I'm not sure about the rest.",
            "My turn. {other} is solid. Beyond that, I'm careful."
        ],
        "reserved": [
            "I'll tell you this much: I'm watching who talks to who.",
            "I'm careful. {other}, maybe. That's all I'll say."
        ],
        "playful": [
            "Okay, fair's fair. {other} is on my list. Tiny list.",
            "My list? {other}, and the crab that lives by the shelter."
        ],
        "any": [
            "For what it's worth, I think {other} is solid.",
            "My own read is that {other} is worth getting to know. That isn't a promise about the game."
        ]
    },
    "preclose": {
        "warm": [
            "I should let you get back to your day. I'm glad we had this time.",
            "I'll catch you later. Thanks for talking that through with me."
        ],
        "direct": [
            "That's what I wanted to understand. Let's leave it there for now.",
            "I have enough to think about. Talk later."
        ],
        "reserved": [
            "I'd like a little time to think. We can pick this up later.",
            "That's enough for me for now. Thanks for hearing me out."
        ],
        "any": [
            "I should get going. Good talking to you.",
            "Let's pick this up another time; I have a few things to think about."
        ]
    },
    "close_ack": {
        "any": [
            "See you around, {player}.",
            "Later, {player}."
        ]
    },
    "reply_intro": {
        "warm": [
            "{npc}. Really nice to meet you, {player}. How are you finding it so far?",
            "I'm {npc}. Good to finally put a name to the face. How are you settling in?"
        ],
        "direct": [
            "{npc}. So, {player}, how are you holding up out here?",
            "I'm {npc}. How's it going so far?"
        ],
        "playful": [
            "{npc}! Finally, a name. How's island life treating you, {player}?",
            "I'm {npc}. Welcome to paradise. How are you surviving?"
        ],
        "any": [
            "I'm {npc}. Nice to meet you, {player}. Settling in okay?",
            "Good to meet you, {player}. I'm {npc}. How are you settling in?"
        ]
    },
    "reply_intro_reserved": {
        "any": [
            "{npc}. Good to meet you.",
            "I'm {npc}. Nice to meet you, {player}."
        ]
    },
    "npc_intro_on_settling": {
        "any": [
            "Honestly? Still finding my feet. I'm {npc}, by the way.",
            "It's a lot. I'm {npc}, I don't think we've met properly."
        ]
    },
    "react_settling": {
        "warm": [
            "Same here. It helps to talk to someone, though.",
            "I hear that. The first days are the hardest, they say."
        ],
        "direct": [
            "Good. It doesn't get easier, so pace yourself.",
            "Okay. Keep drinking water, that's my only advice."
        ],
        "any": [
            "Same here.",
            "It takes a while to get used to this. Having someone listen helps."
        ]
    },
    "answer_settling": {
        "warm": [
            "Honestly? Better now. I was nervous this morning.",
            "Up and down. Today's been a lot."
        ],
        "direct": [
            "Fine. Tired. Hungry. The usual.",
            "I'm alright. I just want to get to work."
        ],
        "any": [
            "I'm getting there.",
            "I thought I was prepared, but the ordinary things take more effort here."
        ]
    },
    "share_about_self": {
        "warm": [
            "I came out here to prove I could do something hard. So far it's very hard.",
            "Back home I teach kids to swim. This is a lot more water than I'm used to."
        ],
        "direct": [
            "I run a crew back home. Sitting around isn't really my thing.",
            "I'm here to play. I won't pretend otherwise."
        ],
        "reserved": [
            "I don't usually talk about myself much. Let's just say I needed this.",
            "I'm the quiet type. I watch first."
        ],
        "playful": [
            "Fun fact: I've never camped before. Not once. Great decision.",
            "I told everyone at home I'd last a week. Let's prove them wrong."
        ],
        "any": [
            "I'm just trying to take it one day at a time.",
            "I wanted a challenge that would make me pay attention to how I treat people."
        ]
    },
    "recall_prior_meeting": {
        "warm": [
            "Hey, {player}. We met {when}. Good to see you again.",
            "{player}! We talked {when}, right? How's it going?"
        ],
        "direct": [
            "{player}. We met {when}. What's up?",
            "Hey. We talked {when}."
        ],
        "reserved": [
            "Oh, {player}. We met {when}.",
            "Hi again. We spoke {when}."
        ],
        "any": [
            "Hey, {player}. We met {when}.",
            "{player}, I remember our conversation {when}. It's nice to have a familiar face."
        ]
    },
    "callback_disclosure": {
        "warm": [
            "How are you holding up? I keep thinking about what you said about your family.",
            "Hey. I remembered what you told me {when}, about your family. You okay?"
        ],
        "any": [
            "I've been thinking about what you told me {when}, about your family.",
            "You told me {when} that your family was why you came. How are you feeling about that today?"
        ]
    },
    "reply_offer_help": {
        "warm": [
            "Actually, yes. The shelter could use another pair of hands. Thanks.",
            "That's kind. Maybe help me with firewood later?"
        ],
        "direct": [
            "Firewood. There's never enough.",
            "Sure. Water run later, if you're up for it."
        ],
        "any": [
            "That's good of you. Maybe later.",
            "Thanks for offering. I'd rather look at what we need than send you on a pointless job."
        ]
    },
    "reply_camp": {
        "any": [
            "Firewood, mostly. And the shelter roof leaks.",
            "Water. Always water."
        ]
    },
    "reply_check_in": {
        "warm": [
            "I'm okay. Better for being asked.",
            "Tired, but okay. Thanks for checking."
        ],
        "direct": [
            "Fine. Hungry.",
            "Holding up. You?"
        ],
        "any": [
            "I'm alright, thanks.",
            "It's an adjustment. Taking it one part of the day at a time helps."
        ]
    },
    "reply_joke": {
        "playful": [
            "Ha! A delicacy. I'll tell the chef.",
            "Five stars. Would starve again."
        ],
        "warm": [
            "Ha, it really is. Small mercies.",
            "You're not wrong."
        ],
        "any": [
            "Heh. True.",
            "Well, we did volunteer for this. I am choosing to remember that as a good decision."
        ]
    },
    "reply_disclosure": {
        "warm": [
            "That's a good reason to be here. Thank you for telling me.",
            "Wow. I'll keep that in mind, they'd be proud of you."
        ],
        "reserved": [
            "Thanks for trusting me with that.",
            "That's personal. I won't spread it."
        ],
        "any": [
            "That means something. Thanks for telling me.",
            "That's something worth holding onto on a hard day. I'm glad you shared it with me."
        ]
    },
    "reply_about_self": {
        "any": [
            "Not much to tell, honestly. I just wanted an adventure.",
            "Long story. I'll tell you over the fire sometime."
        ]
    },
    "reply_observation_seen": {
        "any": [
            "I saw that too. Good to know someone else noticed.",
            "Yeah, I noticed. That says a lot."
        ]
    },
    "reply_observation_unseen": {
        "any": [
            "Did they? I missed that.",
            "Huh. I'll keep an eye out."
        ]
    },
    "reply_trust_you": {
        "warm": [
            "That means a lot. I trust you too.",
            "Thank you. Honestly, same."
        ],
        "reserved": [
            "Good to know. I'll hold you to that.",
            "That's not something people say lightly out here."
        ],
        "any": [
            "Thanks. Same here.",
            "I appreciate hearing it. I feel that we have something we can build on."
        ]
    },
    "reply_strategy_reserved": {
        "any": [
            "It's way too early to talk like that. Careful who you ask.",
            "Let's not. People notice those conversations."
        ]
    },
    "reply_strategy_direct": {
        "any": [
            "Honestly? Whoever's weakest in the challenge. I'd rather it not be a worker.",
            "I'd keep the strong ones. Past that, I don't care."
        ]
    },
    "reply_strategy_warm": {
        "any": [
            "Ooh. Do you have someone in mind?",
            "Wait, are you thinking about someone already?"
        ]
    },
    "reply_recall": {
        "any": [
            "Yeah, I remember. Good to see you too.",
            "Right, I remember. Feels like ages ago."
        ]
    },
    "reply_recall_disclosure": {
        "any": [
            "I remember. How are you doing with all that?",
            "Of course. I've been thinking about it."
        ]
    },
    "reply_settling_q": {
        "warm": [
            "So how are you finding it so far?",
            "How are you settling in, really?"
        ],
        "direct": [
            "How are you holding up?",
            "You doing alright out here?"
        ],
        "playful": [
            "So, how's paradise treating you?",
            "Be honest: how's the island?"
        ],
        "any": [
            "How are you settling in?",
            "What has being out here been like for you so far?"
        ]
    },
    "greet_unmet": {
        "warm": [
            "Oh, hi!",
            "Hey there."
        ],
        "reserved": [
            "Oh. Hi.",
            "Hey."
        ],
        "any": [
            "Hi.",
            "Oh, hey."
        ]
    },
    "redirect": {
        "any": [
            "Sure. What's on your mind?",
            "Okay. Go ahead."
        ]
    },
    "silence_react": {
        "warm": [
            "That's okay. We don't have to talk.",
            "It's fine. Just sitting is nice too."
        ],
        "any": [
            "...Okay.",
            "We don't have to fill every quiet moment. I'll give you some space."
        ]
    },
    "ack_trust_seen": {
        "any": [
            "I have noticed {subject} helping around camp too.",
            "There are things I respect about {subject}, especially the work I have seen."
        ]
    },
    "ack_trust_unknown": {
        "any": [
            "I haven't seen much of {subject} myself. I'm trying to separate first impressions from what people actually do.",
            "I don't know {subject} well enough to agree yet. It's useful to hear how you see them."
        ]
    },
    "trust_cautious": {
        "any": [
            "I appreciate you telling me. I'm still taking my time with trust; I don't want to promise more than I mean.",
            "It's good to be open about it. I'm watching how people treat each other before I decide where I stand."
        ]
    },
    "guarded_view_question": {
        "any": [
            "Fair, I asked first. I'm still reading people, {subject} included.",
            "That's fair, since I asked you first. Honestly, I'm still reading people. {subject} too."
        ]
    },
    "caution_ack": {
        "any": [
            "I can respect being careful. I don't have a settled answer either.",
            "That's fair. I'd rather we said what we mean than traded names just to have an answer."
        ]
    },
    "strategy_consider": {
        "any": [
            "{subject} is your concern, then. I want to watch how we all do before I make any promises.",
            "I'll think about what you said about {subject}. A conversation isn't a decision, though."
        ]
    },
    "strategy_patient": {
        "any": [
            "Same here. How people react under pressure will tell us more than a list of names today.",
            "We can keep an eye on things without deciding someone's fate this morning."
        ]
    },
    "personal_support": {
        "any": [
            "I'm glad you told me. You don't have to carry that on your own out here.",
            "That makes sense. We can talk about home when it helps, and leave it alone when it doesn't."
        ]
    },
    "personal_story": {
        "any": [
            "For me, {story}. It felt different saying yes at home than it does actually being here.",
            "The honest answer is that {story}. That's what I keep coming back to when this feels difficult."
        ]
    },
    "known_story": {
        "any": [
            "You know why I came out here. Today I'm trying to put that into practice rather than just talk about it.",
            "I've told you the big reason already. I'm still figuring out what that means day to day."
        ]
    },
    "camp_needs": {
        "any": [
            "We could use {need}. That's something useful to focus on while everyone finds their feet.",
            "Looking at what we have, {need} would help. I haven't made a plan for who should do it."
        ]
    },
    "camp_ready": {
        "any": [
            "Nothing jumps out as urgent from what I can see. I'll let you know if that changes.",
            "We seem covered for the moment. It helps to have someone willing to pitch in."
        ]
    },
    "greet_known": {
        "any": [
            "Hey, {player}. Good to see you.",
            "{player}, hi. I've got a moment."
        ]
    }
}
const RHETORICAL := ["greet_known","reply_strategy_direct","react_trust_you","reciprocate","answer_settling"]
const QUESTIONS := {"redirect":"choose_topic","react_distrust":"trust_reason","react_trust_changing":"trust_reason","cite_conflicting":"clarify_claim","ask_reason_noncommittal":"trust_reason","probe_pair":"confirm_observation","cite_vague_you":"confirm_observation","cite_vague_pair":"confirm_observation","cite_seen_you":"confirm_observation","cite_seen_pair":"confirm_observation","cite_told_you":"confirm_observation","cite_told_pair":"confirm_observation","ask_reason_agree":"trust_reason","ask_reason_unknown":"trust_reason","open_practical":"practical_request","reply_observation_unseen":"confirm_observation","open_trust": "trust_who", "ask_reason": "trust_reason", "react_ask_why": "guarded_motive", "guarded_view_question": "guarded_motive", "reply_intro": "how_settling", "reply_settling_q": "how_settling", "recall_prior_meeting": "how_settling", "callback_disclosure": "personal_check", "reply_check_in": "how_settling", "reply_recall_disclosure": "personal_check", "reply_strategy_warm": "strategy_target"}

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
    var allowed := ["player", "npc", "subject", "other", "evidence", "when", "place", "story", "need", "source"]
    for key: String in LINES:
        var variants: Dictionary={}
        for family: Array in LINES[key].values():
            for text: String in family:variants[text]=true
        if variants.size()<2:problems.append(key+": fewer than two distinct authored variants")
        for style: String in LINES[key]:
            for text: String in LINES[key][style]:
                var rest := text
                for slot: String in allowed: rest = rest.replace("{" + slot + "}", "")
                if rest.contains("{") or rest.contains("}") or rest.contains("_"): problems.append(key + "/" + style + ": " + text)
    return problems
