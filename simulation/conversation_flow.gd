class_name ConversationFlow
extends RefCounted
## Phase 5E.1 M2 expectations, NPC agendas, continuation and closure (contract
## §4). Static and deterministic. Expectations are soft (never a gate); there
## is no beat cap: a conversation closes when a speaker's continuation utility
## falls below the threshold (preclose) or someone leaves.

const AGENDAS := {
    "probe_trust_map": ["ask_trust", "ask_reason", "reciprocate", "preclose"],
    "get_acquainted": ["intro", "ask_settling", "share_self", "preclose"],
    "check_in": ["callback", "share_self", "preclose"],
    "verify_observation": ["cite_evidence", "ask_reason", "preclose"],
}
const CONTINUE_THRESHOLD := 2
const WARY_PARANOIA := 7

## Agenda for an exchange from the opening motive or the met-state.
static func agenda_for(motive: String, met: String, has_subjects: bool) -> String:
    if motive == "bond" and has_subjects: return "probe_trust_map"
    if motive == "get_acquainted" or met == "unmet": return "get_acquainted"
    return "check_in"

## U = remaining*3 + warmth + new_info - fatigue - urgency - discomfort (§4.3).
static func utility(slice: ConversationSlice) -> int:
    var live: Dictionary = slice.state.live
    var remaining := 0
    for goal: Dictionary in live.agenda.goals:
        if not goal.done and goal.id != "preclose": remaining += 1
    var warmth := 2 if slice.band() in ["close", "friendly"] else 1 if slice.band() == "acquainted" else 0
    var condition: Dictionary = slice.sim.conditions[live.npc]
    var urgent := 4 if int(condition.energy) < 25 * LivingCampRules.SCALE or int(condition.hydration) < 25 * LivingCampRules.SCALE else 0
    var social := clampi(roundi(float(slice.sim._profiles[live.npc].social) * 3), 0, 3)
    return remaining * 3 + warmth + social + int(live.new_info) - int(live.beats) / 2 - urgent - int(live.discomfort)

static func mark(live: Dictionary, goal_id: String) -> void:
    for goal: Dictionary in live.agenda.goals:
        if goal.id == goal_id: goal.done = true

static func next_goal(live: Dictionary) -> String:
    for goal: Dictionary in live.agenda.goals:
        if not goal.done: return str(goal.id)
    return ""

## NPC reaction to the player's move plus at most one own agenda move
## (react/share/reciprocate/ask/preclose). Returns a closing reason or "".
static func npc_turn(slice: ConversationSlice, move: String, subject: String, option: Dictionary) -> String:
    var live: Dictionary = slice.state.live
    var style := slice.npc_style()
    var asked := false
    if live.closing and move not in ["accept_close","one_more","leave"]:
        if move in ["change_subject","say_nothing"] and utility(slice)<CONTINUE_THRESHOLD:
            slice.say("close_ack",{},"close")
            return "natural_close"
        live.closing=false
    match move:
        "opinion_changed","correct_record":
            slice.say("claim_changed" if move=="opinion_changed" else "claim_corrected",{},"react")
            mark(live,"ask_reason")
        "ask_source":
            var ids: Array=live.get("evidence",[])
            var record: Dictionary=slice.state.memory._index.get(live.npc,{}).get("rows",{}).get(int(ids[0]) if not ids.is_empty() else 0,{})
            if record.get("channel","")=="told":
                var guard:=int(ConversationObjectives.profile(slice.sim,live.npc).guard)
                var trust:=int(slice.sim.social_state.owners[live.npc].edges[live.player].scores[1])
                var protect:=bool(record.get("confidential",false)) or not slice.private_enough() or guard>=3 and trust<650
                slice.say("source_protected" if protect else "source_named",{"source":slice.name_of(str(record.get("source","")))},"share")
                if not protect:slice.remember(live.player,"observation",live.npc,3,{"pred":"reported_source","args":[str(record.source)],"report":int(record.id)},"told",str(record.source))
            else:slice.say("source_own",{},"share")
        "stir_conflict":slice.say("stir_reaction",{"subject":slice.name_of(subject)},"react")
        "request_confidentiality":slice.say("confidential_agreed" if bool(live.get("confidential",false)) else "confidential_declined",{},"react")
        "agree_request", "decline_request", "defer_request":
            var outcome: String=live.get("practical_outcome",{}).get("outcome","")
            slice.say("practical_agreed" if outcome=="agreed" else "react_decline" if outcome in ["declined","deferred"] else "practical_unable",{},"react")
        "answer_distrust", "like_not_trust", "trust_changing":
            # Distinct intentions: distrust, liking without strategic trust, and
            # changing confidence each get their own reaction and memory.
            live.topic["subject"] = subject
            slice.say({"answer_distrust":"react_distrust", "like_not_trust":"react_like_not_trust", "trust_changing":"react_trust_changing"}[move], {"subject":slice.name_of(subject)}, "react")
            asked=not slice.open_expectation().is_empty()
            mark(live, "ask_reason")
        "answer_trust", "bluff_trust":
            # A bluff sounds exactly like a sincere answer to the listener.
            live.topic["subject"] = subject
            # One reaction beat, from the NPC's own state (same in every branch).
            var view := slice.npc_view_of(subject)
            # Oracle M4 #1: an NPC that would not disclose does not echo agreement.
            if view == "trusts" and npc_stance(slice.sim, str(live.npc), subject) != "sincere": view = "noncommittal"
            slice.say({"trusts":"ask_reason_agree", "seen":"ask_reason", "unknown":"ask_reason_unknown", "noncommittal":"ask_reason_noncommittal"}[view], {"subject":slice.name_of(subject)}, "ask_reason")
            slice.expect("trust_reason", subject)
            mark(live, "ask_reason")
            asked = true
        "trust_listener":
            slice.say("react_trust_you" if int(slice.sim.social_state.owners[live.npc].edges[live.player].scores[1])>550 else "trust_cautious", {}, "react")
            mark(live, "ask_reason")
        "unsure":
            slice.say("react_unsure", {}, "react")
            mark(live, "ask_reason")
        "ask_why":
            slice.say("react_ask_why", {}, "react")
            slice.expect("guarded_motive" if style=="reserved" else "trust_who", "")
            asked = true
        "decline":
            if int(LivingCampRules.rating(slice.sim.roster[live.npc].attributes, "paratend") * 10) >= WARY_PARANOIA:
                slice.say("react_decline_wary", {}, "react")
                slice.remember(live.npc, "unanswered", "", 2, {"pred":"declined_trust_question"})
            else:
                slice.say("react_decline", {}, "react")
            mark(live, "ask_reason")
            live.used["refused"] = true
            live.discomfort = int(live.discomfort) + 1
        "give_reason":
            var seen := ConversationSelect.evidence(slice, live.npc, subject).any(func(e: Dictionary) -> bool: return e.key==option.get("evidence_key",""))
            slice.say("react_reason_seen" if seen else "react_reason_unseen", {"subject":slice.name_of(subject)}, "react")
            live.new_info = int(live.new_info) + 1
        "feeling":
            slice.say("react_feeling", {}, "react")
        "ask_back_view", "ask_about_person":
            var target := subject if not subject.is_empty() else str(live.topic.get("subject", ""))
            var likes := int(slice.sim.social_state.owners[live.npc].edges[target].scores[1]) >= 500 if slice.sim.roster.has(target) else false
            if style=="reserved" and not live.used.has("npc_guarded_view"):
                live.used["npc_guarded_view"] = true
                # The NPC asked first: a soft, honest answer, not a question back.
                slice.say("guarded_view_question", {"subject":slice.name_of(target)}, "share")
            else:
                slice.say("their_view_like" if likes and style != "reserved" else "their_view_unsure", {"subject":slice.name_of(target)}, "share")
            if not target.is_empty(): live.topic["subject"] = target
        "drop_it":
            slice.say("react_drop", {}, "react")
            live.discomfort = int(live.discomfort) + 1
        "introduce_self":
            slice.introduce()
            if style == "reserved":
                slice.say("reply_intro_reserved", {}, "intro")
            else:
                slice.say("reply_intro", {}, "intro")
                slice.expect("how_settling", "")
                mark(live, "ask_settling")
                asked = true
            mark(live, "intro")
        "ask_settling_in":
            if live.met_at_open == "unmet" and not slice.introduced(live.npc, live.player):
                slice.introduce()
                slice.say("npc_intro_on_settling", {}, "intro")
                mark(live, "intro")
            else:
                slice.say(_settling_family(slice), {}, "share")
        "settling_rough", "settling_good":
            live.used["ask_settling_in"] = true
            ConversationMemory.mark_asked(slice.state.memory, live.player, live.npc, "ask_settling_in")
            slice.say("react_settling", {}, "react")
        "settling_ask_back":
            live.used["ask_settling_in"] = true
            ConversationMemory.mark_asked(slice.state.memory, live.player, live.npc, "ask_settling_in")
            slice.say(_settling_family(slice), {}, "share")
        "settling_later":
            slice.say("react_decline", {}, "react")
        "confirm_seen", "qualify_seen":
            slice.say("react_reason_unseen",{},"react")
        "explain_caution":
            slice.say("caution_ack",{},"react")
        "strategy_preference":
            slice.say("strategy_consider",{"subject":slice.name_of(subject)},"react")
            live.new_info = int(live.new_info)+1
        "strategy_unsure":
            slice.say("strategy_patient",{},"share")
        "personal_steady", "personal_hard":
            slice.say("personal_support",{},"react")
        "get_to_know":
            _share_self(slice,true)
        "ask_camp", "offer_help":
            var needs := slice.sim._public_needs(live.player)
            slice.say("camp_needs" if not needs.is_empty() else "camp_ready",{"need":str(needs[0]) if not needs.is_empty() else ""},"share")
        "accept_close":
            slice.say("close_ack", {}, "close")
            return "natural_close"
        "one_more":
            live.closing = false
            slice.say("reply_check_in", {}, "share")
        "change_subject":
            slice.say("redirect", {}, "react")
            asked=true
        "say_nothing":
            slice.say("silence_react", {}, "react")
            live.discomfort = int(live.discomfort) + 1
        "leave":
            return "departure"
        "strategy_probe_early":
            var family := "reply_strategy_reserved" if style == "reserved" else "reply_strategy_direct" if style == "direct" else "reply_strategy_warm"
            slice.say(family, {}, "react")
            _remember_target_fishing(slice)
            if style == "reserved":
                slice.say("strategy_deflect", {}, "redirect")
                mark(live, "share_self")
                slice.remember(live.npc, "disagreement", "", 2, {"pred":"early_strategy_probe"})
                slice.edge(live.npc, live.player, [0, -3, 0, 4])
                live.discomfort = int(live.discomfort) + 1
            if style not in ["reserved","direct"]:
                slice.expect("strategy_target", "")
                asked = true
        _:
            var row: Dictionary = ConversationMoves.ROWS.get(move, {})
            var family: String = str(row.get("reply", "reply_check_in"))
            if move == "share_observation":
                family = "reply_observation_seen" if not ConversationSelect.evidence(slice, live.npc, subject).is_empty() else "reply_observation_unseen"
            slice.say(family, {"subject":slice.name_of(subject)}, "react")
    if live.has("closed_reason"): return str(live.closed_reason)
    # One own move after a non-question reaction (Q: never two NPC asks in a row).
    if not asked and slice.open_expectation().is_empty():
        _agenda_move(slice)
    return ""

static func _agenda_move(slice: ConversationSlice) -> void:
    var previous:=slice.line_origin
    slice.line_origin="initiative"
    _run_agenda_move(slice)
    slice.line_origin=previous

static func _run_agenda_move(slice: ConversationSlice) -> void:
    var live: Dictionary = slice.state.live
    var goal := next_goal(live)
    match goal:
        "ask_reason", "ask_trust", "intro", "callback":
            mark(live, goal)
            _agenda_move(slice)
        "ask_settling":
            mark(live, goal)
            if int(live.npc_ask_run) == 0 and slice.npc_style() != "reserved":
                slice.say("reply_settling_q", {}, "ask")
                slice.expect("how_settling", "")
            else:
                _agenda_move(slice)
        "reciprocate":
            mark(live, goal)
            if not slice.private_enough():
                slice.say("privacy_pause",{},"redirect")
                return
            # Trust statements come from the NPC's own bands; never "I trust
            # you" on a first acquaintance or right after a refusal.
            var other := slice.npc_trusted_other()
            var e: Array = slice.sim.social_state.owners[live.npc].edges[live.player].scores
            var close: bool = int(e[0]) >= 600 and int(e[1]) >= 600 and int(e[3]) >= ConversationTuning.ACQUAINTED_FAMILIARITY
            var family := "reciprocate_early" if live.used.has("refused") else "reciprocate" if not other.is_empty() else "reciprocate_you" if close else "reciprocate_early"
            # M4 disclosure stance from the NPC's own profile and knowledge.
            var stance := npc_stance(slice.sim, str(live.npc), other) if family == "reciprocate" else "sincere"
            # Withholding is non-committal and leaves no told claim; a false claim
            # names a plausible, low-cost cover (Oracle M4 #1, #5).
            if stance == "withheld": family = "reciprocate_withheld"
            elif stance == "false":
                other = slice.npc_plausible_cover(other)
                if other.is_empty(): family = "reciprocate_withheld"
            slice.host_truth({"speaker":live.npc, "listener":live.player, "pred":"says_trusts", "about":other if family == "reciprocate" else "", "stance":stance if family == "reciprocate" else "withheld"})
            slice.say(family, {"other":slice.name_of(other)}, "share")
            if family == "reciprocate": slice.remember(live.player, "disclosure_strategic", live.npc, 4, {"pred":"npc_trust_opinion", "args":[live.npc,other]}, "told")
        "cite_evidence":
            mark(live, goal)
            if not _cite_evidence(slice): _agenda_move(slice)
        "share_self":
            mark(live, goal)
            _share_self(slice)
        "preclose", "":
            if utility(slice) < CONTINUE_THRESHOLD and not live.closing:
                live.closing = true
                slice.say("preclose", {}, "preclose")
                slice.expect("preclose", "")

## A stable synthetic background, not a different invented biography each turn.
static func _share_self(slice: ConversationSlice, requested := false) -> void:
    var live: Dictionary = slice.state.live
    if not slice.own_record("disclosure_personal","told").is_empty():
        mark(live,"share_self")
        if requested:slice.say("known_story",{},"share")
        else:_agenda_move(slice)
        return
    if slice.npc_style()=="reserved" and int(slice.sim.social_state.owners[live.npc].edges[live.player].scores[1])<=550:
        if requested:slice.say("private_story_later",{},"react")
        else:
            # A reserved NPC can redirect its own agenda to observable camp
            # needs; it must not refuse a personal question nobody asked.
            var needs:=slice.sim._public_needs(live.npc)
            slice.say("camp_needs" if not needs.is_empty() else "camp_ready",{"need":str(needs[0]) if not needs.is_empty() else ""},"redirect")
        mark(live,"share_self")
        return
    # Per-character backstory, offered only once acquainted or after the
    # player shared something personal with this NPC.
    if not _story_allowed(slice):
        slice.say("share_light", {}, "share")
        mark(live, "share_self")
        return
    var story := backstory(live.npc, str(slice.sim.rng.seed))
    slice.say("personal_story",{"story":story},"share")
    slice.remember(live.player,"disclosure_personal",live.npc,4,{"pred":"said_personal_reason","args":[live.npc,story]},"told")
    slice.remember(live.npc,"disclosure_personal",live.player,4,{"pred":"said_personal_reason","args":[live.npc,story]},"own_statement")
    mark(live,"share_self")

const BACKSTORIES := ["I wanted to prove I could handle something this far outside my comfort zone",
    "my family kept telling me I could do this, and I want to show them they were right",
    "I spend most of my time looking after other people; this is something I chose for myself",
    "I spent ten years saying 'next year' about this, and I finally ran out of excuses",
    "I lost my dad last spring, and he was the one who got me watching this game",
    "I work nights in a hospital, so being outside all day is a strange kind of holiday",
    "I grew up on a farm, and I wanted to know if any of that still counts out here",
    "I coach kids, and I keep telling them to try the scary thing, so here I am",
    "I just turned forty and wanted something I'd still be telling stories about at eighty",
    "I'm the quiet one at home, and I wanted to find out who I am when nobody knows me",
    "I moved countries twice before I was twenty, so starting from nothing feels familiar",
    "my brother applied for years and never got in, so part of this is for him",
    "I run a small bakery, and I've never had a whole month away from it",
    "I was a competitive swimmer until an injury, and I miss having something to fight for",
    "I'm a teacher, and my class made me promise I'd come back with a good story",
    "I got divorced last year and wanted to remember I can still surprise myself",
    "I've been in an office for fifteen years, and I wanted to see what I'm like without a desk",
    "my grandmother raised me, and she always said I talk too much to win anything, so we'll see"]

## Deterministic per-character story (distinct across an 18-person cast).
static func backstory(npc: String, seed: String) -> String:
    if npc.is_valid_int(): return BACKSTORIES[(int(npc) - 1) % BACKSTORIES.size()]
    return BACKSTORIES[SocialExchange.roll(seed, "background:" + npc) % BACKSTORIES.size()]

static func _story_allowed(slice: ConversationSlice) -> bool:
    var live: Dictionary = slice.state.live
    if ConversationMemory.met_state(slice.state.memory, slice.sim, live.npc, live.player) in ["acquainted", "familiar"]: return true
    for row: Dictionary in slice.state.memory.ledger.get(live.npc, []):
        if row.kind == "disclosure_personal" and row.channel == "told" and row.source == live.player: return true
    return false

static func _settling_family(slice: ConversationSlice) -> String:
    # Night and hardship lines only once at least one night has passed.
    return "answer_settling_night" if slice.sim.day() >= 2 else "answer_settling"

## Day-1 target fishing is remembered by the NPC through the real season
## memory (owner-private T3 observation) with a style-weighted suspicion.
static func _remember_target_fishing(slice: ConversationSlice) -> void:
    var live: Dictionary = slice.state.live
    var traits: Dictionary = slice.sim.roster[live.npc].get("attributes", {})
    var wary := int(traits.get("paratend", 5)) + int(traits.get("awareness", 5))
    var id := ConversationMemory.remember(slice.state.memory, live.npc, {"kind":"observation", "class":"observation", "channel":"firsthand", "counterparty":live.player,
        "day":slice.sim.day(), "tick":slice.sim.tick, "place":str(slice.sim.roster[live.npc].location), "sig":clampi(2 + (wary - 8) / 3, 2, 5), "text_ref":"x%d" % int(live.id),
        "prop":{"pred":"fished_for_targets", "args":[live.player]}})
    if id > 0: ConversationMemory.believe(slice.state.memory, live.npc, {"subject":live.player, "prov":"suspicion", "support":[id], "confidence":clampi(wary * 50, 100, 900), "day":slice.sim.day(), "prop":{"pred":"strategic_early", "args":[live.player]}})

## M4 verify/investigate: the NPC cites its own evidence (an owned memory id
## carried by the objective, re-read through the owner's index) and asks.
static func _cite_evidence(slice: ConversationSlice) -> bool:
    var live: Dictionary = slice.state.live
    var ids: Array = live.get("evidence", [])
    if ids.is_empty() or not slice.private_enough(): return false
    ConversationMemory.ensure(slice.state.memory)
    var row: Dictionary = slice.state.memory._index.get(live.npc, {}).get("rows", {}).get(int(ids[0]), {})
    if row.is_empty():return false
    if row.prop.get("pred","") in ConversationObjectives.OPPOSITE and str(row.counterparty)==str(live.player):
        var about:=str(row.prop.args[1])
        live.topic["subject"]=about
        slice.say("cite_conflicting",{"subject":slice.name_of(about)},"ask")
        slice.expect("clarify_claim",about)
        return true
    if row.prop.get("pred", "") != "seen_together": return false
    var a := str(row.counterparty)
    var b := str(row.subject)
    var other := b if a == live.player else a
    var family := "cite_seen_you" if live.player in [a, b] else "cite_seen_pair"
    var style := str(slice.sim.gameplay_styles.get(live.npc, ""))
    var p := ConversationObjectives.profile(slice.sim, str(live.npc))
    # Oracle M4 #4: only open players confront; others probe indirectly and keep the sighting private.
    if family == "cite_seen_you" and style not in ["Power Player", "Wildcard"]: family = "probe_pair"
    var named := false
    if row.channel == "told":
        # Oracle M4 #2: sources stay vague unless the speaker is careless or stirring.
        named = not bool(row.get("confidential",false)) and style=="Wildcard" and int(p.risk)>=5
        family = ("cite_told_you" if live.player in [a, b] else "cite_told_pair") if named else ("cite_vague_you" if live.player in [a, b] else "cite_vague_pair")
        if named: slice.remember(live.player, "observation", str(row.source), 3, {"pred":"watched_by", "args":[str(row.source), live.player]}, "told", str(row.source))
    slice.say(family, {"subject":slice.name_of(a), "other":slice.name_of(other), "when":ConversationSliceLines.when_phrase(int(row.day), slice.sim.day()), "place":str(row.place) if not str(row.place).is_empty() else "camp", "source":slice.name_of(str(row.source))}, "ask")
    slice.remember(live.npc, "callback_used", live.player, 2, {"pred":"cited_evidence", "args":[int(row.id)]}, "own_statement")
    return true

## Disclosure stance (contract §4): candid owners say what they believe;
## guarded owners withhold; a deceptive, guarded owner protecting its game may
## misrepresent. Deterministic from attributes + style, never random.
static func npc_stance(sim: SeasonSimulation, npc: String, other: String, listener := "") -> String:
    if other.is_empty(): return "withheld"
    var p := ConversationObjectives.profile(sim, npc)
    var deception := int(sim.roster[npc].attributes.get("deception", 5))
    if int(p.candor) >= ConversationObjectives.CANDID_OPEN: return "sincere"
    # Concealment is cheaper than lying. False covers require a real protected
    # relationship and a risky, guarded competitor. Concealment is the default
    # unless protecting that relationship outweighs the cost of a false cover.
    var trust:=int(sim.social_state.owners[npc].edges[other].scores[1]) if sim.social_state.owners[npc].edges.has(other) else 500
    var recipient:=listener if not listener.is_empty() else sim.contestant_for(sim.player_id)
    var listener_trust:=int(sim.social_state.owners[npc].edges[recipient].scores[1]) if sim.social_state.owners[npc].edges.has(recipient) else 500
    var honesty:=int(sim.roster[npc].attributes.get("honesty",5))
    var incentive:=trust>=600 and int(p.risk)>=0
    var protection_value:=maxi(0,trust-listener_trust)+int(p.guard)*15+int(p.risk)*12+deception*10-honesty*15
    # Early uncertainty makes a lie costly, but strong tactical reasons can
    # outweigh it on Day 1. No day, identity, archetype or seed unlocks lying.
    var cover_cost:=350+maxi(0,4-sim.day())*35
    if deception>=7 and int(p.guard)>=4 and incentive and protection_value>cover_cost:return "false"
    return "withheld" if int(p.guard) >= 2 else "sincere"
