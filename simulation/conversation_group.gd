class_name ConversationGroup
extends RefCounted
## Phase 5G G2a-2 group conversations: the player plus up to three NPCs, on the
## existing slice (ConversationSlice state, owner-only ConversationMemory,
## StrategyProfile channels, G2a-1 deception detection and recall horizon).
## State lives at slice.state.group (absent = no group, so 1:1 play and saves
## are untouched). All functions are static over the slice, so there is no
## reference cycle and nothing outside slice.state needs saving.
##
## Rules (D-G2A2-1..6, docs/phase5g/G2A2_NOTES.md):
## - Every NPC participant evaluates every statement from its own state only;
##   reactions for a beat are all computed before any is applied (no cascade).
## - Hearing is physical: participants hear the group; a non-member hears only
##   the lines of speakers within earshot while it is in earshot; a visual
##   observer learns only that the group met (who), never content.
## - A joiner starts at the current event seq: no history.
## - Each hearer weighs a claim independently (trust in the speaker, own
##   knowledge, awareness against the speaker's deception skill). A statement
##   heard by many carries one `origin` tag, so it counts once as support.
## - No event carries reasons, scores, memory ids or truth markers.
## Extension points (not built in G2a): `npc_only` groups and alliance kinds
## reuse `_beat`, `_hear` and the event shape; see G2A2_NOTES.md.

const MAX_NPCS := 3
const EVENT_CAP := 80
const ARCHIVE_CAP := 4
const KEYS := ["chat", "praise", "doubt", "ask_view", "claim_seen", "offer_yes", "offer_no"]
const SUBJECT_KEYS := ["praise", "doubt", "ask_view", "claim_seen"]
const PLAYER_LINES := {
    "chat":"How's everyone holding up?",
    "praise":"I think {subject} has been solid for us.",
    "doubt":"I'm not sure we can count on {subject}.",
    "ask_view":"What does everyone make of {subject}?",
    "claim_seen":"I saw {subject} having a quiet strategy talk earlier.",
    "offer_yes":"Yeah, let's work together.",
    "offer_no":"I'd rather keep my options open for now.",
}
const PLAYER_LINES_YOU := {
    "praise":"I think you've been solid for us.",
    "doubt":"I'm not sure we can count on you.",
    "ask_view":"How do you think you're doing out here?",
    "claim_seen":"I saw you having a quiet strategy talk earlier.",
}
const FOLLOW_ON_MAX := 3
const REQUEST_TICKS := 20  # live camp: how often nearby people may ask to join
const OVERHEARD_PERCENT := 70
const LINES := {
    "fo_agree":["I'm with you on that.", "Same as you, really.", "You're not wrong."],
    "fo_reference":["Like {name} said, {subject}'s alright.", "{name} said it already: {subject}'s been fine."],
    "fo_reference_neg":["Like {name} said, I'd be careful with {subject}.", "{name} has a point about {subject}."],
    "fo_challenge":["Really? {subject}'s been straight with me.", "I don't see it. {subject}'s been fine with me."],
    "fo_challenge_neg":["Really? I wouldn't trust {subject} that far.", "Come on, {subject} isn't that great."],
    "fo_challenge_neg_you":["Really? I wouldn't trust you that far.", "Come on, you're not that great."],
    "fo_challenge_you":["Really? You've been straight with me.", "I don't see it. You've been fine with me."],
    "fo_inconsistency_you":["That's not what you told me before.", "Wait, you said the opposite the other day."],
    "fo_defend":["Hold on, {subject}'s been fine with me.", "That's harsh on {subject}."],
    "fo_defend_self":["That's not fair. I've done my share.", "You've got me wrong there."],
    "fo_question":["Where did you see that?", "When was this?"],
    "fo_clarify":["I'm just going by what I've seen.", "That's honestly how it looks to me."],
    "fo_callback":["You said something like that the other day too.", "That fits what you told me before."],
    "fo_inconsistency":["That's not what you told me before about {subject}.", "Wait, you said the opposite about {subject} the other day."],
    "fo_private":["Can I grab you for a word later? Just us.", "Find me after this? I'd rather talk alone."],
    "fo_change":["Anyway, how's everyone doing for water?", "Let's talk about something else. Long day."],
    "fo_hold":["I'll keep my thoughts to myself on that.", "I'd rather not say."],
    "agree_warm":["Yeah, I'd go along with that.", "Same here, honestly.", "Count me in on that.", "Yeah, that sounds right to me."],
    "agree_flat":["Fair enough.", "I can see that.", "I won't argue with that.", "Okay, that makes sense."],
    "agree_self":["Thanks. I'm trying.", "Appreciate that."],
    "disagree":["I don't really see it that way.", "Hm. That's not my read.", "I'm not so sure about that.", "That doesn't match what I've seen."],
    "disagree_hard":["No, I don't buy that at all.", "Come on, that's not fair."],
    "disagree_self":["That's not fair on me.", "Hold on, I've pulled my weight."],
    "deny_seen":["That's not true. I wasn't talking strategy with anyone.", "That didn't happen."],
    "uncertain":["Hard to say.", "I haven't made up my mind.", "I'd need to think about it.", "Not sure yet."],
    "view_good":["{subject}? I trust them, so far.", "I get on fine with {subject}.", "I've got no complaints about {subject}.", "{subject}'s been straight with me."],
    "view_doubt":["I keep my distance from {subject} a bit.", "{subject} worries me a little.", "I'm not sure about {subject}.", "I'd keep an eye on {subject}."],
    "view_unsure":["I don't know {subject} well enough yet.", "No strong feelings about {subject}.", "Still making up my mind on {subject}.", "I can't say much about {subject}."],
    "chat_good":["Hanging in there.", "Better now, thanks.", "Not bad, all things considered.", "Holding up fine."],
    "chat_low":["Tired. Long day.", "Could be better.", "Running on empty, honestly.", "It's been a rough one."],
    "press":["Where was this?", "When exactly?", "Who else was there?", "How do you know?"],
    "heard_too":["I heard something like that too.", "That fits what I heard."],
    "follow_npc":["You really think so?", "Really? Why?", "What makes you say that?", "Is that so?"],
    "interject_good":["For what it's worth, {subject} has been good to me.", "{subject}'s been decent with me."],
    "interject_doubt":["Careful with {subject}, though.", "I'd watch {subject}."],
    "npc_praise":["{subject} has been solid lately.", "I've got time for {subject}."],
    "npc_doubt":["I'm wary of {subject}, to be honest.", "Something about {subject} bothers me."],
    "npc_claim":["I saw {subject} off talking strategy earlier.", "{subject} was having a quiet word with someone earlier."],
    "npc_offer":["You've been carrying a lot around camp. We'd work well together.", "You work hard. We should team up on the chores."],
    "npc_news":["Heads up: I saw {subject} and {other} together earlier.", "Just so you all know, {subject} and {other} were off together earlier."],
    "offer_ok":["Good. We'll make it work.", "Great."],
    "offer_meh":["Fair enough. Offer stands.", "No worries."],
    "join_request":["Mind if I join you?", "Room for one more?"],
    "join_yes":["Sure, come sit.", "Pull up a spot."],
    "join":["Thanks.", "Hey, everyone.", "Mind if I sit?", "Evening, all."],
    "declined":["Ah, okay. Another time.", "No problem."],
    "invite_no":["Maybe later.", "I'm good for now, thanks."],
    "leave":["I'm going to get back to it.", "I'll catch you all later.", "I should get going.", "Catch you later."],
    "leave_upset":["I've got things to do.", "I'm done here."],
    "silence":["{npc} stays quiet.", "{npc} says nothing."],
}

# ------------------------------------------------------------------ state

static func active(slice: ConversationSlice) -> bool:
    return slice.state.has("group") and not (slice.state.group as Dictionary).is_empty()

static func members(slice: ConversationSlice) -> Array:
    return (slice.state.group.members as Array).duplicate() if active(slice) else []

static func npcs(slice: ConversationSlice) -> Array:
    return members(slice).filter(func(id: String) -> bool: return id != slice.player())

## Engaged contestants are unavailable for other initiatives (sim.slice_engaged).
static func engaged(slice: ConversationSlice, id: String) -> bool:
    return active(slice) and id in slice.state.group.members

static func _roll(slice: ConversationSlice, key: String) -> int:
    return SocialExchange.roll(str(slice.sim.rng.seed), "g2a2:%d:%s" % [int(slice.state.group.get("id", 0)) if active(slice) else 0, key])

## Seeded variant pick. With a speaker, the pick skips that speaker's last
## variant of the family (deterministic, saved with the group), so nobody
## repeats a line back to back. Decisions never depend on which variant.
static func _pick(slice: ConversationSlice, family: String, key: String, slots: Dictionary = {}, who := "") -> String:
    var list: Array = LINES[family]
    var index := _roll(slice, family + ":" + key) % list.size()
    if not who.is_empty() and active(slice):
        var last: Dictionary = slice.state.group.get("last", {})
        var mark := who + "|" + family
        if list.size() > 1 and int(last.get(mark, -1)) == index: index = (index + 1) % list.size()
        last[mark] = index
        slice.state.group["last"] = last
    return ConversationSliceLines.render(str(list[index]), slots)

## Every emitted line must be fully expanded plain text (no markup, no tokens).
static func clean(text: String) -> bool:
    return not (text.contains("[") or text.contains("]") or text.contains("{") or text.contains("}"))

static func _ch(slice: ConversationSlice, id: String, channel: String) -> int:
    return int(StrategyProfile.of(slice.sim, id).ch.get(channel, 0))

static func _edge(slice: ConversationSlice, a: String, b: String, i: int) -> int:
    var edges: Dictionary = slice.sim.social_state.owners[a].edges
    return int(edges[b].scores[i]) if edges.has(b) else 500

static func _tribemates(slice: ConversationSlice, of: String) -> Array:
    var out: Array = []
    for id: String in slice.sim.roster:
        var r: Dictionary = slice.sim.roster[id]
        if id != of and r.status == "active" and r.tribe == slice.sim.roster[of].tribe: out.append(id)
    out.sort()
    return out

# ------------------------------------------------------------------ forming

## Turns the live 1:1 into a group (the 1:1 exchange closes with by="group",
## which is never a walk-out). The 1:1 partner keeps its join time 0.
static func _form(slice: ConversationSlice) -> bool:
    if active(slice): return true
    if not slice.active(): return false
    var me := slice.player()
    var npc: String = slice.state.live.npc
    slice.state.seq = int(slice.state.seq) + 1
    var gid := int(slice.state.seq)
    slice._finish_close("group", "formed")
    slice.state["group"] = {"id":gid, "seq":0, "members":[me, npc], "joined":{me:0, npc:0}, "events":[], "requests":[], "asked":{}, "address":"", "speaker":"",
        "nearby":{}, "privacy":"private", "idle":{npc:0}, "seen_by":{}, "offer":{}, "opened_tick":slice.sim.tick, "opened_day":slice.sim.day(), "beats":0}
    _perceive(slice)
    return true

static func _event(slice: ConversationSlice, kind: String, speaker: String, to: String, text: String, about := "", reply_to := 0, note := "") -> Dictionary:
    var g: Dictionary = slice.state.group
    g.seq = int(g.seq) + 1
    # Pacing hint (deterministic): `update` is the command that produced the
    # event, `beat` its order inside that update, `delay_ms` a suggested pause
    # before showing it (0 for the player's own line).
    g.order = int(g.get("order", 0)) + 1
    var delay := 0 if speaker == slice.player() else 300 if kind == "silence" else 400 if kind in ["join_request", "join", "leave", "declined"] else mini(2200, 450 + 18 * text.length())
    var e := {"seq":int(g.seq), "kind":kind, "speaker":speaker, "name":slice.name_of(speaker), "to":to, "text":text, "about":about, "reply_to":reply_to, "update":int(g.get("update", 0)), "beat":int(g.order), "delay_ms":delay, "tick":slice.sim.tick}
    if not note.is_empty(): e["privacy_note"] = note
    (g.events as Array).append(e)
    if (g.events as Array).size() > EVENT_CAP: g.events = (g.events as Array).slice((g.events as Array).size() - EVENT_CAP)
    if kind not in ["join_request", "join", "leave", "declined", "silence"]: g.speaker = speaker
    slice.line_log.append({"speaker":speaker, "name":slice.name_of(speaker), "text":text, "move":"group_" + kind, "act":kind, "origin":"group", "exchange":int(g.id), "to":to})
    slice.group_event.emit(_public_event(e))
    return e

static func _public_event(e: Dictionary) -> Dictionary:
    var out := e.duplicate()
    out.erase("tick")
    return out

# ------------------------------------------------------------------ perception

## Physical perception of non-members, recomputed on every arrival, departure
## and beat. Overhearer: within earshot of any member. Observer: can see the
## group but not hear it. Records an observer's "seen_group" once (no content).
static func _perceive(slice: ConversationSlice) -> void:
    var g: Dictionary = slice.state.group
    var sim := slice.sim
    var nearby := {}
    var me := slice.player()
    var location: String = sim.roster[me].location
    for id: String in _tribemates(slice, me):
        if id in g.members: continue
        var role := ""
        for m: String in g.members:
            if _hears(slice, id, m): role = "overhearer"; break
            if role.is_empty() and _sees(slice, id, m): role = "observer"
        if role.is_empty(): continue
        nearby[id] = role
        # Hearing one speaker does not reveal silent or occluded members.
        # Keep the visual receipt separate from statement-specific hearing.
        var visible: Array=(g.members as Array).filter(func(m: String)->bool:return _sees(slice,id,m))
        if visible.size()>=2 and not g.seen_by.has(id):
            g.seen_by[id] = true
            var who: Array = visible; who.sort()
            ConversationMemory.remember(slice.state.memory, id, {"kind":"observation", "class":"observation", "channel":"firsthand", "counterparty":me, "subject":"", "witnesses":who,
                "place":location, "day":sim.day(), "tick":sim.tick, "sig":2, "prop":{"pred":"seen_group_talking", "args":who, "group":int(g.id)}})
    g.nearby = nearby
    g.privacy = "overheard" if nearby.values().has("overhearer") else "observed" if not nearby.is_empty() else "private"

static func _hears(slice: ConversationSlice, owner: String, speaker: String) -> bool:
    var sim := slice.sim
    if sim.roster[owner].location != sim.roster[speaker].location: return false
    if sim.dynamics_observer.is_valid(): return bool(sim.dynamics_observer.call(owner, speaker, sim.roster[owner].location, "hearing"))
    return sim._direct_presence(owner, speaker)

static func _sees(slice: ConversationSlice, owner: String, other: String) -> bool:
    var sim := slice.sim
    if sim.roster[owner].location != sim.roster[other].location or not sim.dynamics_observer.is_valid(): return false
    return bool(sim.dynamics_observer.call(owner, other, sim.roster[owner].location, "sight" if slice.island_mode else "group_sight"))

# ------------------------------------------------------------------ view

static func view(slice: ConversationSlice) -> Dictionary:
    if not active(slice): return {}
    var g: Dictionary = slice.state.group
    var me := slice.player()
    var parts: Array = []
    for id: String in g.members: parts.append({"id":id, "name":slice.name_of(id), "role":"self" if id == me else "participant"})
    var near: Array = []
    var ids: Array = g.nearby.keys(); ids.sort()
    for id: String in ids: near.append({"id":id, "name":slice.name_of(id), "role":str(g.nearby[id])})
    var since := int(g.joined.get(me, 0))
    var events: Array = (g.events as Array).filter(func(e: Dictionary) -> bool: return int(e.seq) > since).map(func(e: Dictionary) -> Dictionary: return _public_event(e))
    return {"active":true, "id":int(g.id), "participants":parts, "nearby":near, "privacy":str(g.privacy), "speaker":str(g.speaker), "address":str(g.address),
        "events":events, "lull":bool(g.get("lull", false)), "join_requests":(g.requests as Array).map(func(id: String) -> Dictionary: return {"id":id, "name":slice.name_of(id)}), "actions":actions(slice)}

static func actions(slice: ConversationSlice) -> Array:
    var out: Array = []
    var me := slice.player()
    var in_group := active(slice)
    if not in_group and not slice.active(): return out
    var talking: Array = npcs(slice) if in_group else [str(slice.state.live.npc)]
    if in_group:
        var g: Dictionary = slice.state.group
        # Public display names only (the same names the roster shows).
        var named: Array = _tribemates(slice, me).map(func(id: String) -> Dictionary: return {"id":id, "name":slice.name_of(id)})
        var address: Array = [""] + talking
        for key: String in ["chat", "praise", "doubt", "ask_view", "claim_seen"]:
            out.append({"action":"say", "key":key, "label":ConversationSliceLines.render(PLAYER_LINES[key], {"subject":"…"}), "subjects":named if key in SUBJECT_KEYS else [], "address":address})
        if not (g.offer as Dictionary).is_empty():
            for key: String in ["offer_yes", "offer_no"]: out.append({"action":"say", "key":key, "label":PLAYER_LINES[key], "subjects":[], "address":[str(g.offer.from)]})
        for id: String in g.requests: out.append({"action":"answer_join", "id":id, "name":slice.name_of(id)})
    if talking.size() < MAX_NPCS:
        for id: String in _invitable(slice): out.append({"action":"invite", "id":id, "name":slice.name_of(id)})
    if in_group and not bool(slice.state.group.get("lull", false)) and npcs(slice).size() >= 1: out.append({"action":"listen", "label":"Listen"})
    if in_group: out.append({"action":"leave"})
    return out

static func _invitable(slice: ConversationSlice) -> Array:
    var me := slice.player()
    var out: Array = []
    for id: String in _tribemates(slice, me):
        if engaged(slice, id) or slice.sim.roster[id].controller != "ai": continue
        if slice.active() and id == str(slice.state.live.npc): continue
        if SocialInitiative.available(slice.sim, id) and SocialInitiative.sees(slice.sim, me, id, true): out.append(id)
    return out

# ------------------------------------------------------------------ commands

## Engine command `talk.group` (receipt-guarded by the slice). ops: invite,
## say, answer_join, leave.
static func command(slice: ConversationSlice, request: Dictionary) -> Dictionary:
    if active(slice) and slice.island_mode: sync_presence(slice)
    var op := str(request.get("op", ""))
    if active(slice):
        slice.state.group.update = int(slice.state.group.get("update", 0)) + 1
        slice.state.group.order = 0
    var result: Dictionary
    match op:
        "invite": result = invite(slice, str(request.get("who", "")))
        "say": result = say(slice, str(request.get("key", "")), str(request.get("to", "")), str(request.get("subject", "")))
        "answer_join": result = answer_join(slice, str(request.get("who", "")), bool(request.get("accept", false)))
        "leave": result = leave(slice)
        "listen": result = listen(slice)
        _: result = {"ok":false, "reason":"unknown_op"}
    if result.ok or str(result.get("reason", "")) == "declined": slice.group_changed.emit(view(slice))
    return result

static func invite(slice: ConversationSlice, id: String) -> Dictionary:
    if not active(slice) and not slice.active(): return {"ok":false, "reason":"no_conversation"}
    # Only player-observable reasons: not_present (not here / out of reach),
    # busy (visibly occupied or the group is full), declined (said no).
    var me := slice.player()
    if not slice.sim.roster.has(id) or id == me or not id in _tribemates(slice, me) or not SocialInitiative.sees(slice.sim, me, id, true): return {"ok":false, "reason":"not_present"}
    if not id in _invitable(slice) or npcs(slice).size() >= MAX_NPCS: return {"ok":false, "reason":"busy"}
    var was_group := active(slice)
    _form(slice)
    if not was_group:
        slice.state.group.update = 1
        slice.state.group.order = 0
    var will := _join_will(slice, id)
    if will < -80:
        _event(slice, "declined", id, slice.player(), _pick(slice, "invite_no", id + ":" + str(slice.state.group.seq), {}, id))
        slice.state.group.asked[id] = true
        return {"ok":false, "reason":"declined"}
    _join(slice, id)
    return {"ok":true, "reason":"", "joined":true}

static func answer_join(slice: ConversationSlice, id: String, accept: bool) -> Dictionary:
    if not active(slice) or not id in slice.state.group.requests: return {"ok":false, "reason":"no_request"}
    if accept and not SocialInitiative.sees(slice.sim,slice.player(),id,true):
        slice.state.group.requests.erase(id)
        return {"ok":false,"reason":"not_present"}
    slice.state.group.requests.erase(id)
    if not accept or npcs(slice).size() >= MAX_NPCS or not SocialInitiative.available(slice.sim, id):
        _event(slice, "declined", id, "", _pick(slice, "declined", id, {}, id))
        return {"ok":true, "reason":"", "joined":false}
    _event(slice, "statement", slice.player(), id, _pick(slice, "join_yes", id, {}, slice.player()))
    _join(slice, id)
    return {"ok":true, "reason":"", "joined":true}

static func _join(slice: ConversationSlice, id: String) -> void:
    var g: Dictionary = slice.state.group
    _event(slice, "join", id, "", _pick(slice, "join", id, {}, id))
    (g.members as Array).append(id)
    _hold(slice, id)
    g.joined[id] = int(g.seq)  # no history: only events after this seq
    g.idle[id] = 0
    g.nearby.erase(id)
    _perceive(slice)

## Willingness of `id` to join, from its own attributes and relationships only.
static func _join_will(slice: ConversationSlice, id: String) -> int:
    var me := slice.player()
    var others: Array = members(slice) if active(slice) else [me, str(slice.state.live.npc)]
    var aff := 0
    for m: String in others: aff += _edge(slice, id, m, 0) - 500
    var will := aff / maxi(1, others.size()) + _ch(slice, id, "rapport") / 2 + _ch(slice, id, "access") / 4
    var p := StrategyProfile.of(slice.sim, id)
    var suspects: Dictionary = StrategyAppraisal.build(slice.state, slice.sim, id, p).suspects
    for m: String in others:
        if suspects.has(m): will -= 150
    # Player-targeted approaches (G2a-1 rows): a plan that can run in company
    # draws the NPC in; one that needs privacy keeps it away (it waits).
    var row := _player_row(slice, id)
    if not row.is_empty():
        var privacy := str(StrategyDecision.plan(slice.sim, id, row).privacy)
        will += 120 if privacy in ["public", "any"] else -200
    return will

static func _player_row(slice: ConversationSlice, id: String) -> Dictionary:
    for row: Dictionary in ConversationObjectives.open_rows(slice.state, id):
        if str(row.recipient) == slice.player() and str(row.get("approach", "standard")) != "standard": return row
    return {}

## A joiner stops its camp activity where it stands; the sim then holds every
## member in place while the group lasts (SeasonSimulation: slice_engaged).
static func _hold(slice: ConversationSlice, id: String) -> void:
    var loc: String = str(slice.sim.roster[id].location)
    if slice.sim.camps.has(loc) and slice.sim.camps[loc].people.has(id): slice.sim.camps[loc].interrupt(id, slice.sim.tick)

## Live camp (physical island sessions), called on every physical sync:
## a member no longer in direct presence of the player leaves; the player
## walking away from every member leaves the group; and nearby contestants may
## ask to join in real time, with the same perception and willingness as
## during beats. Returns true when the group changed.
static func sync_presence(slice: ConversationSlice) -> bool:
    if not active(slice): return false
    var g: Dictionary = slice.state.group
    var me := slice.player()
    var before := int(g.seq)
    var present: Array = npcs(slice).filter(func(id: String) -> bool: return not slice.sim.unavailable.has(me) and not slice.sim.unavailable.has(id) and slice.sim._direct_presence(me, id))
    if present.is_empty():
        _event(slice, "leave", me, "", "")
        _close(slice, "walked_away")
        return true
    for id: String in npcs(slice):
        if id in present: continue
        _event(slice, "leave", id, "", _pick(slice, "leave", "%d:%s" % [int(g.seq), id], {}, id))
        (g.members as Array).erase(id)
        g.joined.erase(id)
        g.idle.erase(id)
        if str((g.offer as Dictionary).get("from", "")) == id: g.offer = {}
    if slice.sim.tick >= int(g.get("req_tick", 0)) + REQUEST_TICKS:
        g["req_tick"] = slice.sim.tick
        _perceive(slice)
        _requests(slice)
    return int(g.seq) != before

static func leave(slice: ConversationSlice) -> Dictionary:
    if not active(slice): return {"ok":false, "reason":"no_group"}
    var me := slice.player()
    _event(slice, "leave", me, "", "")
    for id: String in npcs(slice): slice.state.group.idle.erase(id)
    _close(slice, "player_left")
    return {"ok":true, "reason":"", "closed":"player_left"}

static func _close(slice: ConversationSlice, reason: String) -> void:
    var g: Dictionary = slice.state.group
    if not slice.state.has("group_archive"): slice.state["group_archive"] = []
    var archive: Array = slice.state.group_archive
    archive.append({"id":int(g.id), "reason":reason, "members":(g.members as Array).duplicate(), "events":(g.events as Array).duplicate(true), "day":int(g.opened_day)})
    if archive.size() > ARCHIVE_CAP: slice.state.group_archive = archive.slice(archive.size() - ARCHIVE_CAP)
    # Pending player-targeted offers that were never answered stay open rows.
    slice.state.group = {}

# ------------------------------------------------------------------ beats

static func say(slice: ConversationSlice, key: String, to: String, subject: String) -> Dictionary:
    if not active(slice):
        if not slice.active(): return {"ok":false, "reason":"no_conversation"}
        return {"ok":false, "reason":"no_group"}
    var g: Dictionary = slice.state.group
    var me := slice.player()
    if not key in KEYS: return {"ok":false, "reason":"not_offered"}
    if key.begins_with("offer_") and (g.offer as Dictionary).is_empty(): return {"ok":false, "reason":"not_offered"}
    if not to.is_empty() and not to in npcs(slice): return {"ok":false, "reason":"invalid_address"}
    if key in SUBJECT_KEYS and not subject in _tribemates(slice, me): return {"ok":false, "reason":"invalid_subject"}
    if not key in SUBJECT_KEYS and not subject.is_empty(): return {"ok":false, "reason":"invalid_subject"}
    if key.begins_with("offer_"): to = str(g.offer.from)
    g.address = to
    var stmt := {"key":key, "speaker":me, "to":to, "subject":subject, "truth":_truth(slice, me, key, subject)}
    _beat(slice, stmt)
    return {"ok":true, "reason":""}

## Whether a claim is true by the speaker's OWN knowledge (host truth only;
## never shown). claim_seen is true only when the speaker holds a recent
## firsthand sighting of the subject.
static func _truth(slice: ConversationSlice, speaker: String, key: String, subject: String) -> String:
    if key == "claim_seen":
        slice.observe_owned_sightings(speaker)
        for row: Dictionary in ConversationMemory.recall(slice.state.memory, speaker, {"kinds":["observation"]}, slice.sim.day()):
            if row.channel == "firsthand" and row.prop.get("pred", "") == "seen_together" and subject in row.prop.get("args", []) and slice.sim.day() - int(row.day) <= 3: return "sincere"
        return "false"
    if key in ["praise", "doubt"] and speaker != slice.player():
        return "sincere"
    return "n/a"

## One beat: the statement, every listener's independent reaction (computed
## before any is applied), hearing and memory, NPC follow-ups and initiative,
## then joins and leaves.
static func _beat(slice: ConversationSlice, stmt: Dictionary) -> void:
    var g: Dictionary = slice.state.group
    var sim := slice.sim
    var speaker: String = stmt.speaker
    _perceive(slice)  # positions may have changed since the last beat
    var text := _statement_text(slice, stmt)
    var kind := "question" if stmt.key in ["chat", "ask_view"] else "statement"
    var e := _event(slice, kind, speaker, str(stmt.to), text, str(stmt.subject))
    _set_topic(slice, stmt, int(e.seq))
    _mark(slice, int(e.seq), _stmt_pol(stmt), stmt.key == "claim_seen")
    if str(stmt.truth) != "n/a": slice.host_truth({"speaker":speaker, "listener":"group:%d" % int(g.id), "pred":str(stmt.key), "about":str(stmt.subject), "stance":str(stmt.truth)})
    var origin := "g%d:%d" % [int(g.id), int(e.seq)]
    stmt["origin"] = origin
    var heard := _hear(slice, stmt, e, origin)
    # Independent evaluation: every listener, from its own state, before any
    # reaction is applied or heard (no agreement cascade).
    var listeners: Array = npcs(slice).filter(func(id: String) -> bool: return id != speaker)
    listeners.sort_custom(func(a: String, b: String) -> bool: return _roll(slice, "order:%d:%s" % [int(e.seq), a]) < _roll(slice, "order:%d:%s" % [int(e.seq), b]))
    var reactions: Array = []
    for id: String in listeners: reactions.append(react(slice, id, stmt, int(e.seq)))
    for r: Dictionary in reactions:
        g.idle[r.id] = 0 if (r.kind != "silence" or str(stmt.to) == r.id) else int(g.idle.get(r.id, 0)) + 1
        if r.kind == "silence" and str(stmt.to) != r.id and not (str(stmt.to).is_empty() and kind == "question"): continue
        var re := _event(slice, r.kind, r.id, speaker if r.kind != "interjection" else "", r.text, str(stmt.subject), int(e.seq))
        _apply(slice, r, stmt, origin, int(heard.get(r.id, 0)))
        _hear_reaction(slice, r, re)
        _mark(slice, int(re.seq), _reaction_pol(r, stmt), false)
    g.beats = int(g.beats) + 1
    if speaker == slice.player():
        # NPC-to-NPC follow-on (at most FOLLOW_ON_MAX lines this player turn);
        # when the floor is quiet, one NPC may raise something of its own.
        if follow_on(slice) == 0: _npc_initiative(slice, int(e.seq))
        _requests(slice)
        _leaves(slice, stmt)
    _perceive(slice)
    if npcs(slice).is_empty(): _close(slice, "everyone_left")

static func _statement_text(slice: ConversationSlice, stmt: Dictionary) -> String:
    var slots := {"subject":slice.name_of(str(stmt.subject)), "other":slice.name_of(str(stmt.get("other", "")))}
    if stmt.speaker == slice.player():
        # Never name someone to their face: second person for the addressee.
        if not str(stmt.subject).is_empty() and str(stmt.subject) == str(stmt.to) and PLAYER_LINES_YOU.has(stmt.key): return PLAYER_LINES_YOU[stmt.key]
        return ConversationSliceLines.render(PLAYER_LINES[stmt.key], slots)
    var family: String = {"praise":"npc_praise", "doubt":"npc_doubt", "claim_seen":"npc_claim", "offer":"npc_offer", "news":"npc_news"}[stmt.key]
    return _pick(slice, family, "%s:%s:%d" % [stmt.speaker, stmt.subject, int(slice.state.group.seq)], slots, str(stmt.speaker))

## One listener's own reaction. Reads only the listener's attributes,
## relationships, owner-only memory, appraisal and style channels.
static func react(slice: ConversationSlice, id: String, stmt: Dictionary, seq: int) -> Dictionary:
    var sim := slice.sim
    var speaker: String = stmt.speaker
    var subject: String = str(stmt.subject)
    var addressed: bool = str(stmt.to) == id
    var k := "%d:%s" % [seq, id]
    var slots := {"subject":slice.name_of(subject), "npc":slice.name_of(id)}
    var out := {"id":id, "kind":"silence", "text":_pick(slice, "silence", k, slots, id), "credence":0, "detected":false}
    # Speaking up unaddressed depends on the listener's initiative (leader).
    var voice := 60 + _ch(slice, id, "initiative") / 2 + _ch(slice, id, "rapport") / 4 + (40 if str(stmt.to).is_empty() else 0)
    var p := StrategyProfile.of(sim, id)
    match str(stmt.key):
        "chat":
            var mood := _edge(slice, id, speaker, 0)
            if addressed or mood >= 520 or voice >= 70:
                out.kind = "statement"  # small talk: never agreement or commitment
                out.text = _pick(slice, "chat_good" if mood >= 500 else "chat_low", k, {}, id)
        "praise", "doubt":
            var praise: bool = stmt.key == "praise"
            if id == subject:
                out.kind = "agree" if praise else "disagree"
                out.text = _pick(slice, "agree_self" if praise else "disagree_self", k, {}, id)
                return out
            # Own read of the subject: trust edge, own suspicions and threats.
            var appraisal := StrategyAppraisal.build(slice.state, sim, id, p)
            var view := _edge(slice, id, subject, 1) - 500
            if appraisal.suspects.has(subject): view -= 200
            if StrategyAppraisal.threat(appraisal, subject) > 0: view -= 120
            if subject in appraisal.allies: view += 150
            var sign := view if praise else -view
            var strong := absi(view) >= 120 - _ch(slice, id, "confrontation") / 2
            if sign >= 60 and (addressed or strong or voice >= 75):
                out.kind = "agree"
                out.text = _pick(slice, "agree_warm" if _ch(slice, id, "rapport") >= 0 else "agree_flat", k, {}, id)
            elif sign <= -60 and (addressed or strong):
                out.kind = "disagree" if addressed else "interjection"
                out.text = _pick(slice, "disagree_hard" if _ch(slice, id, "confrontation") >= 30 else "disagree", k, {}, id) if addressed else _pick(slice, "interject_good" if praise == false else "interject_doubt", k, slots, id)
            elif addressed:
                out.kind = "uncertain"
                out.text = _pick(slice, "uncertain", k, {}, id)
        "ask_view":
            if id == subject:
                if addressed: out.kind = "uncertain"; out.text = _pick(slice, "uncertain", k, {}, id)
                return out
            if not (addressed or voice >= 70): return out
            # Candour in company: the least-trusted hearer sets the bar
            # (StrategyDecision.stance per hearer, owner knowledge only).
            var stance := "sincere"
            for h: String in members(slice) + _overhearers(slice, id):
                if h == id: continue
                var s := str(StrategyDecision.stance(sim, id, subject, h, slice.state.memory).stance)
                if s == "false": stance = "false"
                elif s == "withheld" and stance == "sincere": stance = "withheld"
            var trust := _edge(slice, id, subject, 1)
            if stance == "withheld":
                out.kind = "uncertain"; out.text = _pick(slice, "uncertain", k, {}, id)
            elif stance == "false":
                # Hides a real view behind a warm word (host truth: false).
                out.kind = "statement"; out.text = _pick(slice, "view_good", k, slots, id); out["pred"] = "says_trusts"; out["false"] = true
            else:
                var pred := "says_trusts" if trust >= 550 else "says_distrusts" if trust <= 450 else ""
                out.kind = "statement" if not pred.is_empty() else "uncertain"
                out.text = _pick(slice, "view_good" if pred == "says_trusts" else "view_doubt" if pred == "says_distrusts" else "view_unsure", k, slots, id)
                out["pred"] = pred
        "claim_seen", "news":
            # The subject knows the truth about itself.
            if id == subject:
                if str(stmt.truth) == "false":
                    out.kind = "disagree"; out.text = _pick(slice, "deny_seen", k, {}, id)
                return out
            var c := credence(slice, id, stmt)
            out.credence = int(c.credence)
            out.detected = bool(c.detected)
            if c.detected:
                out.kind = "follow_up"; out.text = _pick(slice, "press", k, {}, id)
            elif bool(c.corroborated):
                out.kind = "agree"; out.text = _pick(slice, "heard_too", k, {}, id)
            elif int(c.credence) >= 550 and (addressed or voice >= 75):
                out.kind = "agree"; out.text = _pick(slice, "agree_flat", k, {}, id)
            elif addressed or int(c.credence) < 350:
                out.kind = "uncertain"; out.text = _pick(slice, "uncertain", k, {}, id)
        "offer":
            pass
        "offer_yes", "offer_no":
            if addressed:
                out.kind = "agree"
                out.text = _pick(slice, "offer_ok" if stmt.key == "offer_yes" else "offer_meh", k, {}, id)
    return out

## Independent credibility of a claim for one listener: trust in the
## speaker, suspicion (paratend, interpretation only), prior support from
## DISTINCT origins, and detection of a false claim by the listener's
## awareness against the speaker's deception skill (G2a-1 rule).
static func credence(slice: ConversationSlice, id: String, stmt: Dictionary) -> Dictionary:
    var speaker: String = stmt.speaker
    var subject: String = str(stmt.subject)
    var c := _edge(slice, id, speaker, 1) - maxi(0, _ch(slice, id, "suspicion")) * 2
    var support := corroboration(slice.state.memory, id, _claim_pred(stmt), subject, str(stmt.get("origin", "")))
    var corroborated := support > 0
    if corroborated: c += 150
    var detected := false
    if str(stmt.truth) == "false" and not corroborated:
        var spot := _ch(slice, id, "accuracy") - _ch(slice, speaker, "deceit_skill")
        detected = spot > 0
        if detected: c = mini(c, 250)
    return {"credence":clampi(c, 0, 1000), "detected":detected, "corroborated":corroborated, "support":support}

static func _claim_pred(stmt: Dictionary) -> String:
    return "seen_together" if stmt.key == "news" else "seen_scheming"

## Number of DISTINCT origins supporting (pred about subject) in the owner's
## own memory. Many hearers of one statement share one origin, so a relay of
## that same statement never adds support (no false corroboration).
static func corroboration(memory: Dictionary, owner: String, pred: String, subject: String, exclude_origin: String) -> int:
    ConversationMemory.ensure(memory)
    var origins := {}
    for row: Dictionary in memory.ring.get(owner, []) + memory.ledger.get(owner, []):
        if str(row.prop.get("pred", "")) != pred or not subject in row.prop.get("args", []): continue
        var origin := str(row.prop.get("origin", "own:%d" % int(row.id) if row.channel == "firsthand" else "src:" + str(row.get("source", ""))))
        if origin == exclude_origin: continue
        origins[origin] = true
    return origins.size()

static func _overhearers(slice: ConversationSlice, speaker: String) -> Array:
    var out: Array = []
    for id: String in slice.state.group.nearby:
        if str(slice.state.group.nearby[id]) == "overhearer" and _hears(slice, id, speaker): out.append(id)
    return out

## Memory for everyone who actually heard a statement: participants (and the
## speaker as own_statement) plus non-members in earshot of THIS speaker now.
## One origin tag per statement.
static func _hear(slice: ConversationSlice, stmt: Dictionary, e: Dictionary, origin: String) -> Dictionary:
    var speaker: String = stmt.speaker
    var subject: String = str(stmt.subject)
    var heard := {}
    if subject.is_empty() and stmt.key != "offer": return heard
    var pred := ""
    match str(stmt.key):
        "praise": pred = "says_trusts"
        "doubt": pred = "says_distrusts"
        "claim_seen": pred = "seen_scheming"
        "news": pred = "seen_together"
        "ask_view": pred = "asked_view"
        "offer": pred = "offered_teamwork"
        _: return heard
    var args: Array = [speaker, subject] if pred in ["says_trusts", "says_distrusts", "asked_view"] else [subject] if pred == "seen_scheming" else [subject, str(stmt.get("other", ""))] if pred == "news" or pred == "seen_together" else [speaker, str(stmt.to)]
    var hearers: Array = members(slice).filter(func(id: String) -> bool: return id != speaker)
    var over := _overhearers(slice, speaker)
    _remember(slice, speaker, {"kind":"opinion", "channel":"own_statement", "counterparty":str(stmt.to) if not str(stmt.to).is_empty() else speaker, "subject":subject, "sig":3, "prop":{"pred":"said_" + pred, "args":args, "origin":origin, "group":int(slice.state.group.id)}})
    for id: String in hearers + over:
        var overheard: bool = id in over
        var conf := clampi(_edge(slice, id, speaker, 1), 100, 700)
        if pred in ["seen_scheming", "seen_together"] and id != speaker:
            conf = int(credence(slice, id, stmt).credence) if id != subject else 0
            conf = clampi(conf, 1, 700)
        # Overheard weighs less than direct participation for the same
        # listener, source and claim (ordering-preserving, D-G2A2-7).
        if overheard: conf = overheard_weight(conf)
        var rec := {"kind":"opinion" if pred != "seen_together" else "observation", "channel":"told", "source":speaker, "chain":[speaker], "counterparty":speaker, "subject":subject, "confidence":conf, "sig":3,
            "prop":{"pred":pred, "args":args, "origin":origin, "group":int(slice.state.group.id), "heard_as":"overheard" if overheard else "participant"}}
        if pred == "offered_teamwork": rec.kind = "disclosure_strategic"
        var rid := _remember(slice, id, rec)
        heard[id] = rid
        if rid > 0 and pred in ["says_trusts", "says_distrusts"]:
            ConversationObjectives.assess_source(slice.state.memory, id, rid, slice.sim.day())
            ConversationObjectives.interpret(slice.state.memory, id, rid, slice.sim.day(), int(StrategyProfile.of(slice.sim, id).horizon))
    return heard

## What hearers learn from a reaction line: only that this person agreed,
## disagreed or stated a view (their own view as a told claim for views).
static func _hear_reaction(slice: ConversationSlice, r: Dictionary, re: Dictionary) -> void:
    if not r.has("pred") or str(r.pred).is_empty(): return
    var origin := "g%d:%d" % [int(slice.state.group.id), int(re.seq)]
    var stmt := {"key":"praise" if r.pred == "says_trusts" else "doubt", "speaker":r.id, "to":"", "subject":str(re.about), "truth":"false" if r.get("false", false) else "sincere"}
    slice.host_truth({"speaker":r.id, "listener":"group:%d" % int(slice.state.group.id), "pred":str(r.pred), "about":str(re.about), "stance":stmt.truth})
    var heard := _hear(slice, stmt, re, origin)
    if r.get("false", false):
        # Each other hearer independently: awareness against deception skill.
        for id: String in members(slice) + _overhearers(slice, r.id):
            if id == r.id or id == slice.player(): continue
            var spot := _ch(slice, id, "accuracy") - _ch(slice, r.id, "deceit_skill")
            if spot > 0 and int(heard.get(id, 0)) > 0: ConversationMemory.believe(slice.state.memory, id, {"subject":r.id, "prov":"interpretation", "support":[int(heard[id])], "confidence":clampi(200 + spot * 3, 200, 600), "day":slice.sim.day(), "prop":{"pred":"possible_false_view", "args":[r.id, str(re.about)], "group":int(slice.state.group.id)}})

static func _remember(slice: ConversationSlice, owner: String, rec: Dictionary) -> int:
    var sim := slice.sim
    var full := {"day":sim.day(), "tick":sim.tick, "place":str(sim.roster[owner].location), "source":"", "chain":[], "witnesses":[], "confidential":false, "text_ref":"g%d" % int(slice.state.group.id)}
    full.merge(rec, true)
    return ConversationMemory.remember(slice.state.memory, owner, full)

## Effects of a reaction through existing mechanics only: a detected false
## claim becomes the listener's own suspicion of the speaker (G2a-1
## possible_pretext); a criticised participant's edge to the critic cools
## and a praised one's warms (engine participant memory, receipt-keyed).
static func _apply(slice: ConversationSlice, r: Dictionary, stmt: Dictionary, origin: String, heard_id: int) -> void:
    var sim := slice.sim
    var speaker: String = stmt.speaker
    var subject: String = str(stmt.subject)
    if bool(r.detected) and heard_id > 0:
        ConversationMemory.believe(slice.state.memory, r.id, {"subject":speaker, "prov":"interpretation", "support":[heard_id], "confidence":300, "day":sim.day(), "prop":{"pred":"possible_pretext", "args":[speaker, subject], "origin":origin}})
    if r.id == subject and stmt.key in ["praise", "doubt"]:
        var delta: Array = [3, 0, 0, 0] if stmt.key == "praise" else [-4, -2, 0, 2]
        sim._remember(r.id, speaker, 5, sim._talk_key("g2a2:%s:%s" % [origin, r.id]), sim.tick, sim.day(), sim.roster[r.id].location, "participant", 0, "", 0, "check_in", 0, delta)
    if stmt.key in ["offer_yes", "offer_no"] and r.id == str(stmt.to):
        _resolve_offer(slice, stmt.key == "offer_yes", origin)

# ------------------------------------------------------------------ NPC turns

## After a player beat, at most one NPC takes the floor, chosen by its own
## initiative. It may run a player-targeted approach that can happen in
## company (useful_partner offer, open news), or voice its own view of an
## absent tribemate when its candour allows (or a false one when its honesty
## and deception skill allow). Approaches that need privacy wait.
static func _npc_initiative(slice: ConversationSlice, seq: int) -> void:
    var g: Dictionary = slice.state.group
    var best := ""
    var best_score := -100000
    for id: String in npcs(slice):
        var row := _player_row(slice, id)
        if not row.is_empty() and str(StrategyDecision.plan(slice.sim, id, row).privacy) == "seek":
            slice._approach_gate(id, slice.player(), row)  # waits for privacy (or gives up)
        var score := _ch(slice, id, "initiative") + _roll(slice, "floor:%d:%s" % [seq, id]) % 60
        if score > best_score: best = id; best_score = score
    if best.is_empty() or best_score < 50: return
    var row := _player_row(slice, best)
    if not row.is_empty():
        var approach := str(row.approach)
        if approach == "useful_partner" and (g.offer as Dictionary).is_empty() and StrategyDecision.premise_changed(slice.state, slice.sim, best, row).is_empty():
            g.offer = {"from":best, "row":int(row.id)}
            ConversationObjectives.set_status(slice.state, slice.sim, row, "pursuing", "group_offer")
            _beat(slice, {"key":"offer", "speaker":best, "to":slice.player(), "subject":"", "truth":"n/a"})
            return
        if approach == "open" and StrategyDecision.premise_changed(slice.state, slice.sim, best, row).is_empty():
            var ev: Array = row.get("evidence", [])
            var seen: Dictionary = slice.state.memory._index.get(best, {}).get("rows", {}).get(int(ev[0]) if not ev.is_empty() else 0, {})
            if not seen.is_empty() and seen.prop.get("pred", "") == "seen_together":
                var args: Array = seen.prop.args
                ConversationObjectives.set_status(slice.state, slice.sim, row, "resolved", "approach_group_news")
                _beat(slice, {"key":"news", "speaker":best, "to":"", "subject":str(args[0]), "other":str(args[1]), "truth":"sincere"})
                return
    # Own view of an absent tribemate.
    var p := StrategyProfile.of(slice.sim, best)
    var appraisal := StrategyAppraisal.build(slice.state, slice.sim, best, p)
    var subject := ""
    for id: String in _tribemates(slice, best):
        if id in members(slice): continue
        if StrategyAppraisal.threat(appraisal, id) > 0 or appraisal.suspects.has(id) or id in appraisal.allies: subject = id; break
    if subject.is_empty(): return
    var stance := "sincere"
    for h: String in members(slice) + _overhearers(slice, best):
        if h == best: continue
        var s := str(StrategyDecision.stance(slice.sim, best, subject, h, slice.state.memory).stance)
        if s == "false": stance = "false"
        elif s == "withheld" and stance == "sincere": stance = "withheld"
    if stance == "withheld": return
    var likes: bool = subject in appraisal.allies
    var key := "praise" if likes else "doubt"
    var truth := "sincere"
    if stance == "false" and not likes:
        # Hides a real doubt behind a planted claim about the rival.
        key = "claim_seen"
        truth = "false"
        for row2: Dictionary in ConversationMemory.recall(slice.state.memory, best, {"kinds":["observation"]}, slice.sim.day()):
            if row2.channel == "firsthand" and subject in row2.prop.get("args", []) and row2.prop.get("pred", "") == "seen_together": truth = "sincere"; break
    _beat(slice, {"key":key, "speaker":best, "to":"", "subject":subject, "truth":truth})

static func _resolve_offer(slice: ConversationSlice, accept: bool, origin: String) -> void:
    var g: Dictionary = slice.state.group
    var offer: Dictionary = g.offer
    if offer.is_empty(): return
    var from := str(offer.from)
    for row: Dictionary in ConversationObjectives.open_rows(slice.state, from):
        if int(row.id) == int(offer.row):
            var done := ConversationObjectives.set_status(slice.state, slice.sim, row, "resolved", "approach_" + ("accepted" if accept else "declined"))
            done["outcome"] = "accepted" if accept else "declined"
            if accept: done["follow_up"] = {"kind":"check_back", "due":slice.sim.day() + 1}
    _remember(slice, from, {"kind":"opinion", "channel":"told", "source":slice.player(), "chain":[slice.player()], "counterparty":slice.player(), "subject":slice.player(), "confidence":500, "sig":3,
        "prop":{"pred":"answered_teamwork", "args":[slice.player(), from, "yes" if accept else "no"], "origin":origin, "group":int(g.id)}})
    g.offer = {}

## Nearby NPCs may ask to join, each from its own willingness; at most one
## new request per beat, never one already asked or declined this group.
static func _requests(slice: ConversationSlice) -> void:
    var g: Dictionary = slice.state.group
    if npcs(slice).size() + (g.requests as Array).size() >= MAX_NPCS: return
    var best := ""
    var best_will := 150
    for id: String in g.nearby:
        if g.asked.has(id) or id in g.requests or slice.sim.roster[id].controller != "ai" or not SocialInitiative.available(slice.sim, id): continue
        if not npcs(slice).any(func(m: String) -> bool: return SocialInitiative.sees(slice.sim, id, m, true)) and not SocialInitiative.sees(slice.sim, id, slice.player(), true): continue
        var will := _join_will(slice, id) + _roll(slice, "join:%d:%s" % [int(g.seq), id]) % 40
        if will > best_will: best = id; best_will = will
    if best.is_empty(): return
    g.asked[best] = true
    (g.requests as Array).append(best)
    _event(slice, "join_request", best, "", _pick(slice, "join_request", best, {}, best))

## Each NPC decides independently whether to stay: physical availability,
## being criticised (resilience and confrontation), and boredom (rapport).
static func _leaves(slice: ConversationSlice, stmt: Dictionary) -> void:
    var g: Dictionary = slice.state.group
    for id: String in npcs(slice):
        var why := ""
        if not slice.sim._practical_safe(id) or not SocialInitiative.sees(slice.sim, id, slice.player(), true): why = "leave"
        elif stmt.key == "doubt" and str(stmt.subject) == id and _ch(slice, id, "resilience") < 0 and _ch(slice, id, "confrontation") < 20: why = "leave_upset"
        elif int(g.idle.get(id, 0)) >= 2 + (_ch(slice, id, "rapport") + 100) / 50: why = "leave"
        if why.is_empty(): continue
        _event(slice, "leave", id, "", _pick(slice, why, "%d:%s" % [int(g.seq), id], {}, id))
        (g.members as Array).erase(id)
        g.joined.erase(id)
        g.idle.erase(id)
        if str((g.offer as Dictionary).get("from", "")) == id: g.offer = {}


# ------------------------------------------------------------------ closeout: follow-on, listen, privacy

## Ordering-preserving discount for overheard evidence: for the same listener,
## source and claim, overheard < direct (strictly, for any positive weight).
static func overheard_weight(direct: int) -> int:
    return mini(direct - 1, direct * OVERHEARD_PERCENT / 100) if direct > 0 else 0

static func _stmt_pol(stmt: Dictionary) -> int:
    return 1 if stmt.key == "praise" else -1 if stmt.key in ["doubt", "claim_seen"] else 0

static func _reaction_pol(r: Dictionary, stmt: Dictionary) -> int:
    var p := _stmt_pol(stmt)
    if r.has("pred"): return 1 if r.pred == "says_trusts" else -1 if r.pred == "says_distrusts" else 0
    if r.kind == "agree": return p
    if r.kind in ["disagree", "interjection"]: return -p
    return 0

static func _mark(slice: ConversationSlice, seq: int, pol: int, claim: bool) -> void:
    var g: Dictionary = slice.state.group
    if not g.has("pol"): g["pol"] = {}
    if pol != 0: g.pol[str(seq)] = pol
    if claim: g.pol["c" + str(seq)] = 1

## A new statement opens a topic with full interest; small talk opens a
## light one. Interest decays deterministically with every follow-on line.
static func _set_topic(slice: ConversationSlice, stmt: Dictionary, seq: int) -> void:
    var g: Dictionary = slice.state.group
    var same: bool = str(g.get("topic", {}).get("subject", "#")) == str(stmt.subject) and not str(stmt.subject).is_empty()
    var interest := 40 if str(stmt.subject).is_empty() else 100
    if same: interest = maxi(int(g.topic.interest), 60)  # an old subject is less novel
    g.topic = {"subject":str(stmt.subject), "seq":seq, "interest":interest, "kinds":{}}
    g.lull = false

## Player action: stay quiet and let the discussion develop one round.
static func listen(slice: ConversationSlice) -> Dictionary:
    if not active(slice): return {"ok":false, "reason":"no_group"}
    if bool(slice.state.group.get("lull", false)): return {"ok":false, "reason":"not_offered"}
    var lines := follow_on(slice)
    _leaves(slice, {"key":"listen", "subject":""})
    _perceive(slice)
    if npcs(slice).is_empty(): _close(slice, "everyone_left")
    return {"ok":true, "reason":"", "lines":lines}

## One bounded round of NPC-to-NPC lines on the current topic. Every NPC's
## candidate is computed from the same snapshot of what has been said (its own
## view, relationships, memory and channels), before any is emitted: no
## cascade inside a round. At most FOLLOW_ON_MAX lines, one per NPC. Returns
## the number of lines; 0 (or interest gone) marks a lull.
static func follow_on(slice: ConversationSlice) -> int:
    if not active(slice): return 0
    var g: Dictionary = slice.state.group
    var topic: Dictionary = g.get("topic", {})
    if topic.is_empty() or int(topic.interest) <= 0:
        g.lull = true
        return 0
    var lines: Array = (g.events as Array).filter(func(e: Dictionary) -> bool: return int(e.seq) >= int(topic.seq) and not str(e.text).is_empty())
    var cands: Array = []
    for m: String in npcs(slice):
        var c := _candidate(slice, m, lines, topic)
        if not c.is_empty(): cands.append(c)
    cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.score) > int(b.score) or int(a.score) == int(b.score) and _roll(slice, "fo:%d:%s" % [int(g.seq), a.id]) < _roll(slice, "fo:%d:%s" % [int(g.seq), b.id]))
    var n := 0
    for c: Dictionary in cands:
        if n >= FOLLOW_ON_MAX: break
        var repeats := int(topic.kinds.get(c.kind, 0))
        if int(c.score) - repeats * 60 + int(topic.interest) < 160: continue
        topic.kinds[c.kind] = repeats + 1
        _emit_follow(slice, c)
        n += 1
    topic.interest = int(topic.interest) - 20 - 25 * n
    if n == 0 or int(topic.interest) <= 0: g.lull = true
    return n

static func _view(slice: ConversationSlice, id: String, subject: String) -> int:
    if subject.is_empty() or not slice.sim.roster.has(subject): return 0
    var appraisal := StrategyAppraisal.build(slice.state, slice.sim, id, StrategyProfile.of(slice.sim, id))
    var view := _edge(slice, id, subject, 1) - 500
    if appraisal.suspects.has(subject): view -= 200
    if StrategyAppraisal.threat(appraisal, subject) > 0: view -= 120
    if subject in appraisal.allies: view += 150
    return view

## The single best follow-on for NPC `m`, or {} (stay quiet).
static func _candidate(slice: ConversationSlice, m: String, lines: Array, topic: Dictionary) -> Dictionary:
    var g: Dictionary = slice.state.group
    var me := slice.player()
    var subject: String = str(topic.subject)
    var done: Dictionary = g.get("done", {})
    var spoke := lines.any(func(e: Dictionary) -> bool: return e.speaker == m and int(e.seq) > int(topic.seq))
    var base := _ch(slice, m, "initiative") / 2 + _ch(slice, m, "rapport") / 4
    # Privacy-seeking (existing approach plans and stance): a private word.
    var row := _player_row(slice, m)
    if not row.is_empty() and str(StrategyDecision.plan(slice.sim, m, row).privacy) == "seek" and not done.has("private:" + m):
        return {"id":m, "kind":"private_request", "fam":"fo_private", "to":me, "score":250 + base, "note":"wants_private_word", "mark":"private:" + m}
    # Answer a question or challenge put to me in this discussion.
    for e: Dictionary in lines:
        if str(e.to) == m and e.kind in ["question", "challenge", "follow_up"] and e.speaker != me and not done.has("clar:%d" % int(e.seq)):
            return {"id":m, "kind":"clarify", "fam":"fo_clarify", "to":str(e.speaker), "score":400, "reply":int(e.seq), "mark":"clar:%d" % int(e.seq)}
    if subject.is_empty(): return {}
    # Candour in company (per hearer, owner knowledge only): if m would hold
    # back on this subject it withholds, or changes the subject once.
    var stance := "sincere"
    for h: String in members(slice) + _overhearers(slice, m):
        if h == m: continue
        if str(StrategyDecision.stance(slice.sim, m, subject, h, slice.state.memory).stance) == "withheld": stance = "withheld"
    var view := _view(slice, m, subject)
    # Memory: a genuine earlier-conversation report about the subject from
    # someone present -> callback, or an inconsistency put to that person.
    var current_ref := "g%d" % int(g.id)
    var spoken := {}
    for e: Dictionary in lines:
        if g.pol.has(str(int(e.seq))) and e.speaker != m: spoken[str(e.speaker)] = [int(g.pol[str(int(e.seq))]), int(e.seq)]
    for row2: Dictionary in slice.state.memory.ring.get(m, []) + slice.state.memory.ledger.get(m, []):
        var pred := str(row2.prop.get("pred", ""))
        if row2.channel != "told" or not pred in ["says_trusts", "says_distrusts"] or str(row2.text_ref) == current_ref: continue
        var args: Array = row2.prop.get("args", [])
        if args.size() < 2 or str(args[1]) != subject: continue
        var who := str(args[0])
        if not spoken.has(who) or done.has("mem:%s:%s" % [m, who]): continue
        var earlier := 1 if pred == "says_trusts" else -1
        var now: int = spoken[who][0]
        if earlier != now:
            return {"id":m, "kind":"inconsistency", "fam":"fo_inconsistency", "to":who, "score":360, "reply":spoken[who][1], "mark":"mem:%s:%s" % [m, who]}
        return {"id":m, "kind":"callback", "fam":"fo_callback", "to":who, "score":330, "reply":spoken[who][1], "mark":"mem:%s:%s" % [m, who]}
    if stance == "withheld" and not spoke:
        if int(topic.interest) <= 70 and _ch(slice, m, "initiative") >= 0 and not done.has("change:" + m):
            return {"id":m, "kind":"change_subject", "fam":"fo_change", "to":"", "score":180 + base, "note":"changes_subject", "mark":"change:" + m}
        return {"id":m, "kind":"silence", "fam":"fo_hold", "to":"", "score":120 + base, "note":"holding_back", "mark":"hold:%s:%d" % [m, int(topic.seq)]} if not done.has("hold:%s:%d" % [m, int(topic.seq)]) else {}
    # Respond to the latest opinionated line by another NPC.
    var latest := {}
    var earlier_same := {}
    for e: Dictionary in lines:
        if e.speaker == m or e.speaker == me or not g.pol.has(str(int(e.seq))): continue
        latest = e
    # An NPC that already reacted may still answer a later line by another NPC,
    # but never twice to the same line.
    if latest.is_empty() or lines.any(func(e: Dictionary) -> bool: return e.speaker == m and int(e.seq) > int(latest.seq)): return {}
    var pol := int(g.pol[str(int(latest.seq))])
    for e: Dictionary in lines:
        if e.speaker != m and e.speaker != latest.speaker and int(e.seq) < int(latest.seq) and int(g.pol.get(str(int(e.seq)), 0)) == pol: earlier_same = e
    var reply := int(latest.seq)
    var to := str(latest.speaker)
    var conf := _ch(slice, m, "confrontation")
    if subject == m and pol < 0:
        return {"id":m, "kind":"defend", "fam":"fo_defend_self", "to":to, "score":300, "reply":reply, "pol":1}
    if g.pol.has("c" + str(reply)) and _ch(slice, m, "inquiry") >= 10:
        return {"id":m, "kind":"question", "fam":"fo_question", "to":to, "score":200 + _ch(slice, m, "inquiry"), "reply":reply}
    if pol < 0 and view >= 60:
        return {"id":m, "kind":"defend", "fam":"fo_defend", "to":to, "score":view + conf / 2 + base, "reply":reply, "pol":1}
    if pol > 0 and view <= -60 and conf >= -20:
        return {"id":m, "kind":"challenge", "fam":"fo_challenge_neg", "to":to, "score":-view + conf / 2 + base, "reply":reply, "pol":-1}
    if pol < 0 and view <= -60 or pol > 0 and view >= 60:
        if not earlier_same.is_empty():
            return {"id":m, "kind":"reference", "fam":"fo_reference" if pol > 0 else "fo_reference_neg", "to":"", "score":absi(view) / 2 + base, "reply":int(earlier_same.seq), "pol":pol, "name":str(earlier_same.speaker)}
        return {"id":m, "kind":"agree", "fam":"fo_agree", "to":to, "score":absi(view) / 2 + base, "reply":reply, "pol":pol}
    return {}

static func _emit_follow(slice: ConversationSlice, c: Dictionary) -> void:
    var g: Dictionary = slice.state.group
    var subject: String = str(g.topic.subject)
    if c.has("mark"):
        if not g.has("done"): g["done"] = {}
        g.done[c.mark] = true
    # Never name someone to their face: a line addressed to the subject uses
    # its second-person family.
    var fam := str(c.fam)
    if subject == str(c.to) and LINES.has(fam + "_you"): fam += "_you"
    var slots := {"subject":slice.name_of(subject), "name":slice.name_of(str(c.get("name", "")))}
    var text := _pick(slice, fam, "%d:%s" % [int(g.seq), c.id], slots, str(c.id))
    var e := _event(slice, str(c.kind), str(c.id), str(c.to), text, subject, int(c.get("reply", 0)), str(c.get("note", "")))
    g.idle[c.id] = 0
    var pol := int(c.get("pol", 0))
    if pol != 0:
        _mark(slice, int(e.seq), pol, false)
        var stmt := {"key":"praise" if pol > 0 else "doubt", "speaker":str(c.id), "to":str(c.to), "subject":subject, "truth":"sincere"}
        _hear(slice, stmt, e, "g%d:%d" % [int(g.id), int(e.seq)])
    if c.kind == "change_subject":
        g.topic = {"subject":"", "seq":int(e.seq), "interest":30, "kinds":{}}
