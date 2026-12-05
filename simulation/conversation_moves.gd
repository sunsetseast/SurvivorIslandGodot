class_name ConversationMoves
extends RefCounted
## Phase 5E.1 M2 (slice ruleset 10) player move rows. Data only. Extends the
## 5E catalog schema with label_key/min_met/sensitivity/subject_kind/expects/
## category/weight; the v9 ConversationCatalog rows are not edited.
## label: first-person line the player actually says (never an intent id).
## tone: shared by the label and the delivered line (wording rule 1).

const MET := ["unmet", "introduced", "acquainted", "familiar"]
## Stable category ids and display order (2025 organisation, Idols omitted).
const CATEGORIES := [
    {"id":"connect", "label":"Connect"},
    {"id":"camp", "label":"Camp"},
    {"id":"read", "label":"Read the Game"},
    {"id":"person", "label":"Talk About Someone"},
    {"id":"move", "label":"Make a Move"},
    {"id":"relationships", "label":"Relationships"},
    {"id":"earlier", "label":"Earlier"},
]
## act: ask|tell|offer|answer|react. subject_kind: none|third|listener|memory|event.
## once: offered at most once per pair. reply: NPC reaction family (ConversationSliceLines).
const ROWS := {
    "answer_trust":{"category":"relationships","act":"tell","min_met":"unmet","max_met":"familiar","sensitivity":2,"subject_kind":"third","weight":90,"never_primary":true,"labels":["I feel I can trust {subject}, so far."],"tone":"direct","agenda_fit":[]},
    "answer_distrust":{"category":"relationships","act":"tell","min_met":"unmet","max_met":"familiar","sensitivity":2,"subject_kind":"third","weight":90,"never_primary":true,"labels":["Honestly? I don't trust {subject}."],"tone":"guarded","agenda_fit":[]},
    "like_not_trust":{"category":"relationships","act":"tell","min_met":"unmet","max_met":"familiar","sensitivity":2,"subject_kind":"third","weight":90,"never_primary":true,"labels":["I like {subject}, but I wouldn't trust them with my game."],"tone":"direct","agenda_fit":[]},
    "trust_changing":{"category":"relationships","act":"tell","min_met":"unmet","max_met":"familiar","sensitivity":2,"subject_kind":"third","weight":90,"never_primary":true,"labels":["I trusted {subject} more at the start. Less now."],"tone":"serious","agenda_fit":[]},
    "bluff_trust":{"category":"move","act":"tell","min_met":"unmet","max_met":"familiar","sensitivity":2,"subject_kind":"third","weight":90,"never_primary":true,"labels":["Bluff: say you trust {subject}"],"spoken":["I feel I can trust {subject}, so far."],"tone":"direct","agenda_fit":[]},
    "stir_conflict":{"category":"move","act":"tell","min_met":"unmet","max_met":"familiar","sensitivity":2,"subject_kind":"third","weight":140,"tone":"guarded","labels":["Stir conflict: suggest {subject} wants them isolated."],"spoken":["I get the feeling {subject} would rather you didn't get too close to the others."],"reply":"stir_reaction","agenda_fit":[]},
    "request_confidentiality":{"category":"relationships","act":"ask","min_met":"unmet","max_met":"familiar","sensitivity":2,"subject_kind":"none","weight":180,"tone":"guarded","labels":["Can we keep what I say between us?"],"reply":"confidential_agreed","agenda_fit":[]},
    "ask_source":{"category":"read","act":"ask","min_met":"unmet","max_met":"familiar","sensitivity":0,"subject_kind":"none","weight":160,"tone":"direct","labels":["How did you hear about that?"],"reply":"source_own","agenda_fit":[]},
    "introduce_self": {"category":"connect", "act":"tell", "min_met":"unmet", "max_met":"unmet", "sensitivity":0, "subject_kind":"none", "weight":420, "once":true, "tone":"warm",
        "labels":["Hi, I'm {player}.", "I don't think we've properly met. I'm {player}."], "reply":"reply_intro", "agenda_fit":["get_acquainted"]},
    "ask_settling_in": {"category":"connect", "act":"ask", "min_met":"unmet", "max_met":"introduced", "sensitivity":0, "subject_kind":"none", "weight":360, "once":true, "tone":"warm",
        "labels":["How are you settling in?", "How are you finding it out here so far?"], "reply":"reply_settling", "agenda_fit":["get_acquainted"]},
    "get_to_know": {"category":"connect", "act":"ask", "min_met":"unmet", "max_met":"familiar", "sensitivity":0, "subject_kind":"none", "weight":300, "tone":"warm",
        "labels":["Tell me a bit about yourself.", "So what's your story?"], "reply":"reply_about_self", "agenda_fit":["get_acquainted"]},
    "offer_help": {"category":"camp", "act":"offer", "min_met":"unmet", "max_met":"familiar", "sensitivity":0, "subject_kind":"none", "weight":320, "tone":"warm",
        "labels":["Want a hand with anything around camp?", "If you need help with something, I'm free."], "reply":"reply_offer_help", "agenda_fit":[]},
    "ask_camp": {"category":"camp", "act":"ask", "min_met":"unmet", "max_met":"familiar", "sensitivity":0, "subject_kind":"none", "weight":240, "tone":"direct",
        "labels":["What still needs doing around camp?", "What do you think camp needs most right now?"], "reply":"reply_camp", "agenda_fit":[]},
    "check_in": {"category":"connect", "act":"ask", "min_met":"introduced", "max_met":"familiar", "sensitivity":0, "subject_kind":"none", "weight":300, "tone":"warm",
        "labels":["How are you holding up?", "You doing okay today?"], "reply":"reply_check_in", "agenda_fit":["check_in"]},
    "joke": {"category":"connect", "act":"tell", "min_met":"introduced", "max_met":"familiar", "sensitivity":0, "subject_kind":"none", "weight":220, "tone":"playful",
        "labels":["At least the view is nice, right?", "Rice again tonight. I'm told it's a delicacy."], "reply":"reply_joke", "agenda_fit":[]},
    "share_why_here": {"category":"connect", "act":"tell", "min_met":"introduced", "max_met":"familiar", "sensitivity":1, "subject_kind":"none", "weight":240, "once":true, "tone":"serious",
        "labels":["Honestly, I'm out here for my family.", "Can I tell you why I'm really here? It's for my family."], "reply":"reply_disclosure", "agenda_fit":["check_in"]},
    "ask_about_person": {"category":"read", "act":"ask", "min_met":"unmet", "max_met":"familiar", "sensitivity":1, "subject_kind":"third", "weight":260, "tone":"direct",
        "labels":["What do you make of {subject}?", "How do you read {subject} so far?"], "reply":"reply_their_view", "agenda_fit":["probe_trust_map"]},
    "share_observation": {"category":"person", "act":"tell", "min_met":"introduced", "max_met":"familiar", "sensitivity":1, "subject_kind":"memory", "weight":250, "tone":"direct",
        "labels":["I saw {subject} {evidence}.", "I noticed {subject} {evidence}."], "reply":"reply_observation", "agenda_fit":["probe_trust_map"]},
    "trust_you": {"category":"relationships", "act":"tell", "min_met":"unmet", "max_met":"familiar", "sensitivity":2, "subject_kind":"listener", "weight":200, "intimate":true, "tone":"serious",
        "labels":["I trust you, you know.", "For what it's worth, you're someone I trust."], "reply":"reply_trust_you", "agenda_fit":["probe_trust_map"]},
    "strategy_probe_early": {"category":"move", "act":"ask", "min_met":"unmet", "max_met":"familiar", "sensitivity":3, "subject_kind":"none", "weight":150, "never_primary":true, "privacy":"aside", "tone":"serious",
        "labels":["If we lose the first challenge, who do you think goes?", "Between us, who are you thinking about if we go to Tribal?"], "reply":"reply_strategy", "agenda_fit":[]},
    "recall_meeting": {"category":"earlier", "act":"tell", "min_met":"introduced", "max_met":"familiar", "sensitivity":0, "subject_kind":"event", "weight":200, "tone":"warm",
        "labels":["Good to see you again. We met {when}."], "reply":"reply_recall", "needs_record":"intro", "agenda_fit":[]},
    "recall_disclosure": {"category":"earlier", "act":"tell", "min_met":"introduced", "max_met":"familiar", "sensitivity":1, "subject_kind":"event", "weight":200, "tone":"serious",
        "labels":["About what I told you {when}, about my family..."], "reply":"reply_recall_disclosure", "needs_record":"disclosure_personal", "agenda_fit":["check_in"]},
}
## Direct responses to an open NPC expectation (respond-first set).
const RESPONSES := {
    "clarify_claim":[
        {"key":"opinion_changed","act":"answer","subject_kind":"none","tone":"serious","labels":["My view has changed since we last talked."],"status":"answered"},
        {"key":"correct_record","act":"answer","subject_kind":"none","tone":"direct","labels":["I got that wrong earlier. I stand by what I said most recently."],"status":"answered"},
        {"key":"decline","act":"answer","subject_kind":"none","tone":"guarded","labels":["I'd rather not explain that right now."],"status":"declined"},
        {"key":"unsure","act":"answer","subject_kind":"none","tone":"guarded","labels":["I'm still working out what I think."],"status":"answered"}],
    "practical_request":[
        {"key":"agree_request","act":"answer","subject_kind":"none","tone":"warm","labels":["Yes, I'll help if I can."],"status":"answered"},
        {"key":"decline_request","act":"answer","subject_kind":"none","tone":"guarded","labels":["I can't help with that right now."],"status":"declined"},
        {"key":"defer_request","act":"answer","subject_kind":"none","tone":"guarded","labels":["Can we leave that until later?"],"status":"superseded"},
    ],
    "trust_who": [
        {"key":"answer_trust", "act":"answer", "subject_kind":"third", "tone":"direct", "labels":["Honestly? {subject}.", "{subject}, so far."], "status":"answered"},
        {"key":"trust_listener", "act":"answer", "subject_kind":"listener", "tone":"warm", "labels":["I trust you."], "status":"answered"},
        {"key":"unsure", "act":"answer", "subject_kind":"none", "tone":"guarded", "labels":["I'm not sure yet. It's early."], "status":"answered"},
        {"key":"ask_why", "act":"ask", "subject_kind":"none", "tone":"guarded", "labels":["Why do you ask?"], "status":"superseded"},
        {"key":"decline", "act":"answer", "subject_kind":"none", "tone":"guarded", "labels":["I'd rather not say."], "status":"declined"},
        {"key":"answer_distrust", "act":"answer", "subject_kind":"third", "tone":"guarded", "labels":["Honestly? I don't trust {subject}."], "status":"answered", "stance":"sincere"},
        {"key":"like_not_trust", "act":"answer", "subject_kind":"third", "tone":"direct", "labels":["I like {subject}, but I wouldn't trust them with my game."], "status":"answered", "stance":"sincere"},
        {"key":"trust_changing", "act":"answer", "subject_kind":"third", "tone":"serious", "labels":["I trusted {subject} more at the start. Less now."], "status":"answered", "stance":"sincere"},
        {"key":"bluff_trust", "act":"answer", "subject_kind":"third", "tone":"direct", "labels":["Bluff: say you trust {subject}"], "spoken":["Honestly? {subject}.", "{subject}, so far."], "status":"answered", "stance":"false"},
    ],
    "trust_reason": [
        {"key":"give_reason", "act":"answer", "subject_kind":"memory", "tone":"direct", "labels":["{subject} {evidence}."], "status":"answered"},
        {"key":"feeling", "act":"answer", "subject_kind":"none", "tone":"warm", "labels":["Just a feeling."], "status":"answered"},
        {"key":"ask_back_view", "act":"ask", "subject_kind":"none", "tone":"direct", "labels":["Why, do you not?"], "status":"superseded"},
        {"key":"drop_it", "act":"answer", "subject_kind":"none", "tone":"guarded", "labels":["Let's drop it."], "status":"declined"},
    ],
    "how_settling": [
        {"key":"settling_rough", "act":"answer", "subject_kind":"none", "tone":"serious", "labels":["Rough, but I'm managing."], "status":"answered"},
        {"key":"settling_good", "act":"answer", "subject_kind":"none", "tone":"warm", "labels":["Better than I expected, honestly."], "status":"answered"},
        {"key":"settling_ask_back", "act":"ask", "subject_kind":"none", "tone":"warm", "labels":["Still figuring it out. How about you?"], "status":"answered"},
        {"key":"settling_later", "act":"answer", "subject_kind":"none", "tone":"guarded", "labels":["Ask me again tomorrow."], "status":"declined"},
    ],
    "confirm_observation": [
        {"key":"confirm_seen","act":"answer","subject_kind":"none","tone":"direct","labels":["Yes, that's what I saw myself."],"status":"answered"},
        {"key":"qualify_seen","act":"answer","subject_kind":"none","tone":"guarded","labels":["That's how it looked to me. I can't speak to their motives."],"status":"answered"},
        {"key":"drop_it","act":"answer","subject_kind":"none","tone":"guarded","labels":["We don't need to read too much into it."],"status":"declined"},
    ],
    "guarded_motive": [
        {"key":"explain_caution", "act":"answer", "subject_kind":"none", "tone":"guarded", "labels":["I want to understand what you're asking before I share anything."], "status":"answered"},
        {"key":"decline", "act":"answer", "subject_kind":"none", "tone":"guarded", "labels":["I'd rather leave it there."], "status":"declined"},
        {"key":"unsure", "act":"answer", "subject_kind":"none", "tone":"guarded", "labels":["I'm still deciding what I'm comfortable sharing."], "status":"answered"},
    ],
    "strategy_target": [
        {"key":"strategy_preference", "act":"answer", "subject_kind":"third", "tone":"serious", "labels":["I'd be worried about {subject} if we lost."], "status":"answered"},
        {"key":"strategy_unsure", "act":"answer", "subject_kind":"none", "tone":"guarded", "labels":["I haven't chosen anyone. I want to see how we work together."], "status":"answered"},
        {"key":"decline", "act":"answer", "subject_kind":"none", "tone":"guarded", "labels":["I'd rather keep that to myself for now."], "status":"declined"},
    ],
    "personal_check": [
        {"key":"personal_steady", "act":"answer", "subject_kind":"none", "tone":"warm", "labels":["I'm missing them, but remembering why I'm here helps."], "status":"answered"},
        {"key":"personal_hard", "act":"answer", "subject_kind":"none", "tone":"serious", "labels":["It's been harder than I expected. It helps that you remembered."], "status":"answered"},
        {"key":"decline", "act":"answer", "subject_kind":"none", "tone":"guarded", "labels":["Thank you for asking. I'd rather keep that private today."], "status":"declined"},
    ],
    "preclose": [
        {"key":"accept_close", "act":"react", "subject_kind":"none", "tone":"warm", "labels":["Good talking to you.", "Yeah, talk later."], "status":"answered", "closes":true},
        {"key":"one_more", "act":"ask", "subject_kind":"none", "tone":"warm", "labels":["Before you go, how are you holding up?"], "status":"superseded", "reopens":"check_in"},
    ],
}
## Always available, no consequence (free set).
const FREE := [
    {"key":"change_subject", "act":"tell", "labels":["Anyway, different subject."], "status":"superseded"},
    {"key":"say_nothing", "act":"react", "labels":["(Say nothing.)"], "status":"lapsed"},
    {"key":"leave", "act":"react", "labels":["I should get going."], "status":"lapsed", "closes":true},
]

static func met_rank(state: String) -> int:
    return MET.find(state)

static func category_label(id: String) -> String:
    for row: Dictionary in CATEGORIES:
        if row.id == id: return row.label
    return id
