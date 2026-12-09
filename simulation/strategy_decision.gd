class_name StrategyDecision
extends RefCounted
## Phase 5G G1b: utility, choice reasons and the speaker-belief-only stance.
## score = base(type) + one channel term per decision + situational terms from
## the owner's appraisal and edges + the style objective preference.
## Every term appends a reason code; the reason log is the trace (not saved in
## G1; persisted reasons arrive with the G2 save fence). No RNG, no hidden state.

## Decision type -> channel terms {channel: weight percent}. The double-counting
## audit reads this table: at most one channel per StrategyProfile.GROUPS group
## per decision at full weight. form_relationship uses rapport for a new bond and
## commitment for an already trusted partner (a switch, never a sum);
## share_information likewise switches between initiative and rapport.
const TERMS := {
    "learn_unfamiliar":{"access":100},
    "form_relationship":{"rapport":120, "commitment":120, "recall_horizon":50},
    "learn_trust":{"inquiry":100},
    # G1 closeout: confrontation drives the direct approach, deception (ability)
    # the discreet one, memory the weight of older evidence (half weight, so the
    # knowledge group keeps one full-weight channel per decision).
    "investigate":{"inquiry":100, "tolerance":30, "confrontation":100, "deceit_skill":50, "recall_horizon":50},
    "verify_claims":{"accuracy":120, "recall_horizon":50},
    "share_information":{"initiative":100, "rapport":100, "payoff_appetite":0, "confrontation":30, "honest":100, "deceit_skill":50, "recall_horizon":50},
    "stance":{"deceit_skill":100, "suspicion":150, "tolerance":25},
}
## Channels that only gate a decision (never summed into its score).
const GATES := {"stance":["honest"]}
## Mutually exclusive channel pairs inside one decision (switches).
const SWITCHED := {"form_relationship":["commitment", "rapport"], "share_information":["initiative", "rapport"]}
## Per-style response when the owner believes they are under pressure (R5).
## Damped by resilience. Situational, so it changes only when pressure exists.
const PRESSURE_RESPONSE := {
    "Power Player":{"investigate":60}, "Social Genius":{"form_relationship":60}, "Shadow Strategist":{"learn_unfamiliar":40, "learn_trust":40},
    "Competitive":{"share_information":40}, "Wildcard":{"learn_unfamiliar":60}, "Lethal Charmer":{"form_relationship":60},
}
const REASON_CODES := ["channel", "style_pref", "evidence", "threat_related", "day1_lone_sighting", "protects_ally", "discredit_rival", "inform_ally",
    "pressure_response", "preferred_not_viable", "misread_risk", "paranoia_weighting", "overconfidence", "edge", "evidence_fresh", "source_caution",
    "ambiguity", "stir_source_caution", "anchor", "claim_contradicted", "style_notice", "approach", "willingness", "memory_recall", "timing", "follow_up"]

## G1 closeout (owner item 1): style-shaped opportunity recognition. Every
## approach below is generated for every style from the owner's own knowledge
## (universal access; styles are not classes). Style only changes how salient
## an approach is (NOTICE, at most STYLE_CAP) and when acting feels right
## (TIMING, by the age of the owned evidence). Approaches:
##   direct          - take it up with the person concerned (confrontation)
##   indirect        - ask a trusted ally about it instead (discretion; deception skill)
##   rivals_circle   - get closer to someone seen with a believed threat
##   open            - pass news to a wider audience, not only trusted partners
##   both_sides      - pass news to a believed threat too (willingness: low honesty)
##   useful_partner  - approach someone seen contributing at camp
const NOTICE := {
    "Power Player":{"open":50, "direct":30, "both_sides":20, "indirect":-20},
    "Social Genius":{"rivals_circle":30, "useful_partner":20, "direct":-40, "indirect":20},
    "Shadow Strategist":{"indirect":60, "both_sides":30, "direct":-40, "open":-40},
    "Competitive":{"useful_partner":60, "direct":40, "indirect":-30, "rivals_circle":-20},
    "Wildcard":{"both_sides":50, "rivals_circle":30, "open":20, "direct":-20},
    "Lethal Charmer":{"rivals_circle":60, "indirect":30, "both_sides":20, "direct":-40},
}
## Timing by evidence age: "fresh" = learned today, "settled" = a day or more.
const TIMING := {
    "Power Player":{"share_information":{"fresh":30}, "investigate":{"fresh":20}},
    "Shadow Strategist":{"share_information":{"fresh":-30}, "investigate":{"settled":20}},
    "Competitive":{"investigate":{"fresh":20}},
    "Wildcard":{"share_information":{"settled":-20}},
    "Lethal Charmer":{"form_relationship":{"fresh":20}},
}
## Highly honest contestants (willingness channel at or above this) never play
## both sides; below it, willingness is a capped term (D-F52).
const BOTH_SIDES_VETO := 40

## Style-shaped extra opportunities from owned knowledge only. Never repeats a
## (type, recipient) pair the base pool already has.
static func opportunities(state: Dictionary, sim: SeasonSimulation, owner: String, p: Dictionary, appraisal: Dictionary, base: Array) -> Array:
    var out: Array = []
    var today := sim.day()
    var edges: Dictionary = sim.social_state.owners[owner].edges
    var have := {}
    # Dedup key is (type, recipient, approach): a base candidate only blocks an
    # opportunity that carries the same approach (D-F55). A different approach
    # to the same person is a different way of acting, not a duplicate; the
    # ranking in ConversationObjectives.evaluate still keeps one live objective
    # per (type, recipient), so alternatives never stack utility.
    for c: Dictionary in base: have[str(c.type) + ":" + str(c.recipient) + ":" + str(c.get("approach", "standard"))] = true
    # Only people the owner can actually reach now (the initiative pool: same
    # camp, available); style changes whom among them, never adds reach.
    var reachable := {}
    for c: Dictionary in SocialInitiative.pool(sim, owner): reachable[str(c.id)] = true
    # G2a-1: `about` names the person the approach is aimed through or at, and
    # `social` lists the owner's own social-state memory ids that created the
    # opportunity (input-manifest provenance, D-G2A2).
    var add := func(type: String, to: String, ev: Array, approach: String, about := "", social: Array = []) -> void:
        if to == owner or not reachable.has(to) or not edges.has(to): return
        var key := type + ":" + to + ":" + approach
        if have.has(key): return
        have[key] = true
        var c := {"type":type, "owner":owner, "recipient":to, "score":int(ConversationObjectives.TYPES[type].base), "evidence":ev, "approach":approach, "about":about, "social":social}
        out.append(c)
    var threats: Array = []
    for who: String in appraisal.get("threats", {}):
        if StrategyAppraisal.threat(appraisal, who) > 0: threats.append(who)
    threats.sort()
    var allies: Array = appraisal.get("allies", [])
    var memory: Dictionary = state.memory
    for row: Dictionary in ConversationMemory.recall(memory, owner, {"kinds":["observation", "opinion"]}, today):
        if today - int(row.day) > int(p.horizon): continue
        var pred := str(row.prop.get("pred", ""))
        var args: Array = row.prop.get("args", [])
        if pred == "seen_together" and row.channel == "firsthand" and args.size() >= 2:
            var a := str(args[0]); var b := str(args[1])
            for x: String in [a, b]:
                if x in threats: add.call("form_relationship", b if x == a else a, [int(row.id)], "rivals_circle", x)
            if today - int(row.day) <= 2:
                if int(p.ch.honest) < BOTH_SIDES_VETO:
                    for t: String in threats:
                        if not t in [a, b]: add.call("share_information", t, [int(row.id)], "both_sides"); break
                var ids: Array = edges.keys(); ids.sort()
                for id: String in ids:
                    var tr := int(edges[id].scores[1])
                    if tr >= 500 and tr < 560 and not id in [a, b] and not id in threats: add.call("share_information", id, [int(row.id)], "open"); break
        elif pred in ["says_distrusts", "says_trusts"] and row.channel == "told" and args.size() >= 2 and str(args[1]) == owner:
            for ally: String in allies:
                if ally != str(args[0]): add.call("investigate", ally, [int(row.id)], "indirect", str(args[0])); break
    for m: Dictionary in sim.social_state.owners[owner].memories:
        if int(m.kind) <= 4 and today - int(m.get("day", today)) <= 2:
            var who := str(m.subject)
            if edges.has(who) and int(edges[who].scores[0]) >= 400: add.call("form_relationship", who, [], "useful_partner", "", [int(m.id)])
    return out

## Approach, willingness, memory and timing terms (G1 closeout). One reason each.
static func approach_terms(cand: Dictionary, p: Dictionary, appraisal: Dictionary, state: Dictionary, owner: String, today: int, why: Array) -> int:
    var ch: Dictionary = p.ch
    var delta := 0
    var approach := str(cand.get("approach", "standard"))
    match approach:
        "direct":
            var v := clampi(int(ch.confrontation), -STRAT_CAP, STRAT_CAP)
            delta += v; why.append(["approach", "direct", "confrontation", v])
        "indirect":
            var v := clampi(int(ch.deceit_skill) / 2 - int(ch.confrontation) / 2, -STRAT_CAP, STRAT_CAP)
            delta += v; why.append(["approach", "indirect", "deceit_skill", v])
        "open":
            var v := int(ch.confrontation) * 30 / 100
            delta += v; why.append(["approach", "open", "confrontation", v])
        "both_sides":
            var w := clampi(-int(ch.honest), -STRAT_CAP, STRAT_CAP)
            delta += w; why.append(["willingness", "honest", w])
            if w > 0:
                var skill := clampi(int(ch.deceit_skill) / 2, -STRAT_CAP / 2, STRAT_CAP / 2)
                delta += skill; why.append(["approach", "both_sides", "deceit_skill", skill])
    if approach != "standard":
        var notice := int(NOTICE.get(p.style, {}).get(approach, 0))
        if notice != 0: delta += notice; why.append(["style_notice", approach, notice])
    var row := _evidence_row(cand, state, owner)
    if not row.is_empty():
        var age := today - int(row.day)
        if age >= 2:
            var v := clampi(int(ch.recall_horizon) * mini(age, 4) / 8, -STRAT_CAP, STRAT_CAP)
            if v != 0: delta += v; why.append(["memory_recall", age, v])
        var timing := int(TIMING.get(p.style, {}).get(str(cand.type), {}).get("fresh" if age == 0 else "settled", 0))
        if timing != 0: delta += timing; why.append(["timing", "fresh" if age == 0 else "settled", timing])
    return delta
const STRAT_CAP := 60

## Utility of one candidate. `cand` carries type, recipient, evidence and the
## situational score already computed from edges and evidence by the caller.
static func utility(cand: Dictionary, p: Dictionary, appraisal: Dictionary, sim: SeasonSimulation, owner: String, state: Dictionary) -> Dictionary:
    var type := str(cand.type)
    var ch: Dictionary = p.ch
    var why: Array = []
    var delta := 0
    var edges: Dictionary = sim.social_state.owners[owner].edges
    var to := str(cand.recipient)
    var trust_to := int(edges[to].scores[1]) if edges.has(to) else 500
    match type:
        "learn_unfamiliar":
            delta += int(ch.access); why.append(["channel", "access", int(ch.access)])
        "form_relationship":
            var channel := "commitment" if trust_to >= 650 else "rapport"
            var term := int(ch[channel]) * 120 / 100
            delta += term; why.append(["channel", channel, term])
        "learn_trust":
            delta += int(ch.inquiry); why.append(["channel", "inquiry", int(ch.inquiry)])
        "investigate":
            var term := int(ch.inquiry)
            delta += term; why.append(["channel", "inquiry", term])
            if sim.day() <= 2:
                var risk := StrategyProfile.risk_terms(p, 30, 0, 0)
                delta += risk; why.append(["channel", "tolerance", risk])
            var related := _evidence_threat(cand, appraisal, state, owner)
            if related > 0:
                delta += related; why.append(["threat_related", related])
                if appraisal.told_only.get(_evidence_subject(cand, state, owner), false) and int(ch.accuracy) < 0: why.append(["misread_risk"])
                if int(ch.suspicion) > int(ch.accuracy) + 40: why.append(["paranoia_weighting"])
        "verify_claims":
            var term := int(ch.accuracy) * 120 / 100
            delta += term; why.append(["channel", "accuracy", term])
        "share_information":
            # Sharing with a trusted partner is coordination (initiative); with
            # someone not yet trusted it is a bonding gesture (rapport). A switch.
            var share_channel := "initiative" if trust_to >= 650 else "rapport"
            delta += int(ch[share_channel]); why.append(["channel", share_channel, int(ch[share_channel])])
            var row := _evidence_row(cand, state, owner)
            var involved: Array = [str(row.get("counterparty", "")), str(row.get("subject", ""))]
            # Speaker-side motive (carried over M4 #7), from the speaker's beliefs only.
            for ally: String in appraisal.allies:
                if ally in involved:
                    delta -= 80; why.append(["protects_ally", ally]); break
            var best_threat := 0
            var rival := ""
            for who: String in involved:
                var t := StrategyAppraisal.threat(appraisal, who)
                if t > best_threat and who != to: best_threat = t; rival = who
            if best_threat > 0:
                var risk := StrategyProfile.risk_terms(p, 0, mini(best_threat, 400) / 6, 20)
                delta += risk; why.append(["discredit_rival", rival, risk])
            if to in appraisal.allies:
                delta += 30; why.append(["inform_ally", to])
    if appraisal.suspects.has(to) and type in ["share_information", "form_relationship"]:
        delta -= 60; why.append(["source_caution", to, str(appraisal.suspects[to])])
    if type == "form_relationship" and trust_to >= 650 and appraisal.suspects.has(to): why.append(["overconfidence"])
    if appraisal.under_pressure:
        var response := int(PRESSURE_RESPONSE.get(p.style, {}).get(type, 0))
        # Targeted responses (ARCHITECTURE §9.3): the Social Genius repairs with
        # the person said to distrust them or leans on allies; the Lethal Charmer
        # intensifies one-to-one bonds with existing allies only.
        if p.style == "Social Genius" and type == "form_relationship" and not (to in appraisal.pressure_from or to in appraisal.allies): response = 0
        if p.style == "Lethal Charmer" and type == "form_relationship" and not to in appraisal.allies: response = 0
        if response != 0:
            response = response * (100 - int(ch.resilience) / 2) / 100
            delta += response; why.append(["pressure_response", response])
    delta += approach_terms(cand, p, appraisal, state, owner, sim.day(), why)
    var pref := int(p.objective.get(type, 0))
    if pref != 0:
        delta += pref; why.append(["style_pref", p.style, pref])
    return {"delta":delta, "why":why}

static func _evidence_row(cand: Dictionary, state: Dictionary, owner: String) -> Dictionary:
    var ev: Array = cand.get("evidence", [])
    if ev.is_empty(): return {}
    return state.memory._index.get(owner, {}).get("rows", {}).get(int(ev[0]), {})

static func _evidence_subject(cand: Dictionary, state: Dictionary, owner: String) -> String:
    var row := _evidence_row(cand, state, owner)
    return str(row.get("subject", ""))

static func _evidence_threat(cand: Dictionary, appraisal: Dictionary, state: Dictionary, owner: String) -> int:
    var row := _evidence_row(cand, state, owner)
    var best := 0
    for who: String in [str(cand.recipient), str(row.get("counterparty", "")), str(row.get("subject", ""))]:
        best = maxi(best, StrategyAppraisal.threat(appraisal, who))
    return mini(best, 200) / 2

## Preferred-approach check for the reason log: the style's most preferred
## objective type that had no viable candidate at this boundary.
static func preferred_not_viable(p: Dictionary, ranked: Array) -> String:
    var best := ""
    var best_pref := 0
    for type: String in p.objective:
        if int(p.objective[type]) > best_pref: best_pref = int(p.objective[type]); best = type
    if best.is_empty(): return ""
    for c: Dictionary in ranked:
        if str(c.type) == best: return ""
    return best

## Disclosure stance (owner clarification 1, D-OWN12): uses only what the speaker
## knows or believes: their own channels, their own trust in the listener and in
## the person asked about, and their own suspicions. Never the listener's actual
## awareness, private evidence or intentions. Willingness (honest) and ability
## (deceit_skill) are separate: a skilled but honest speaker never lies.
## Suspicion of the listener raises the bar for candour; it is not proof.
static func stance(sim: SeasonSimulation, speaker: String, other: String, listener: String, memory: Dictionary = {}) -> Dictionary:
    if other.is_empty(): return {"stance":"withheld", "why":[["no_subject"]]}
    var p := StrategyProfile.of(sim, speaker)
    var ch: Dictionary = p.ch
    var edges: Dictionary = sim.social_state.owners[speaker].edges
    var trust_other := int(edges[other].scores[1]) if edges.has(other) else 500
    var trust_listener := int(edges[listener].scores[1]) if edges.has(listener) else 500
    var suspected := ""
    if not memory.is_empty():
        suspected = str(StrategyAppraisal.build({"memory":memory}, sim, speaker, p).suspects.get(listener, ""))
    var willing_to_deceive := -int(ch.honest)
    var need := 500 + maxi(0, int(ch.suspicion)) * 3 / 2 + (150 if not suspected.is_empty() else 0)
    var why: Array = [["trust_in_listener", trust_listener, need]]
    if not suspected.is_empty(): why.append(["suspects_listener", suspected])
    if willing_to_deceive >= 40 and int(ch.deceit_skill) >= 40 and trust_other >= 600:
        var protection := maxi(0, trust_other - trust_listener) + int(ch.deceit_skill) + StrategyProfile.risk_terms(p, 25, 0, 0)
        var cover_cost := 350 + maxi(0, 4 - sim.day()) * 35
        why.append(["cover_weighed", protection, cover_cost])
        if protection > cover_cost: return {"stance":"false", "why":why}
    if willing_to_deceive >= 40:
        why.append(["low_willingness"])
        return {"stance":"withheld", "why":why}
    if trust_listener < need: return {"stance":"withheld", "why":why}
    return {"stance":"sincere", "why":why}

## Last-moment check before passing on a sighting the owner chose to share:
## withhold when the speaker suspects the listener (suspicion, not proof) or is
## both unwilling to be candid and inclined to read others as threats.
static func withholds_sighting(sim: SeasonSimulation, speaker: String, listener: String, memory: Dictionary) -> bool:
    var p := StrategyProfile.of(sim, speaker)
    if StrategyAppraisal.build({"memory":memory}, sim, speaker, p).suspects.has(listener): return true
    return -int(p.ch.honest) >= 40 and int(p.ch.suspicion) >= 40

## Play payload (review M6, D-F47): a generic label of what the contestant is
## openly doing, nothing more. No reason, motive, target, number, channel or
## id. Private motives (rivals, threats, pressure, caution, protecting a friend)
## stay in the Lab view. In G1 no player-facing surface shows play_view; it is
## the only form a future journal or Play hint may take.
const PLAY_PHRASES := {
    "learn_unfamiliar":"wants to get to know someone", "form_relationship":"wants to spend time with someone",
    "learn_trust":"wants a private word with someone", "investigate":"wants a private word with someone",
    "verify_claims":"wants a private word with someone", "share_information":"wants to pass on some news",
}
const PLAY_FORBIDDEN := ["rival", "threat", "pressure", "wary", "weaken", "protect", "friend", "distrust", "suspect", "target", "ally", "stir"]
static func play_view(entry: Dictionary) -> String:
    # The approach stays Lab-only: the Play label never says how or why.
    return str(PLAY_PHRASES.get(str(entry.get("type", "")), "is going about camp"))

## Lab payload: the full reason list with numbers, readable as one line.
static func lab_line(entry: Dictionary, sim: SeasonSimulation) -> String:
    var who := func(id: String) -> String: return str(sim.roster[id].name) if sim.roster.has(id) else id
    var bits: Array = []
    for w: Array in entry.get("why", []):
        var text := str(w[0])
        for i in range(1, w.size()):
            var v: Variant = w[i]
            text += " " + (who.call(str(v)) if v is String and sim.roster.has(str(v)) else str(v))
        bits.append(text)
    var approach := str(entry.get("approach", "standard"))
    var line := "day %d %s -> %s %s%s (score %d): %s" % [int(entry.get("day", 0)), who.call(str(entry.owner)), str(entry.type), who.call(str(entry.recipient)), "" if approach == "standard" else " [%s]" % approach, int(entry.score), "; ".join(bits)]
    var m: Dictionary = entry.get("manifest", {})
    if not m.is_empty():
        var rows: Array = m.rows.map(func(r: Array) -> String: return "#%d %s%s d%d" % [int(r[0]), str(r[1]), (" via " + who.call(str(r[2]))) if not str(r[2]).is_empty() else "", int(r[3])])
        var edges: Array = []
        for k: String in m.edges: edges.append("%s aff %d trust %d" % [who.call(k), int(m.edges[k][0]), int(m.edges[k][1])])
        line += " | inputs: %s | own edges: %s | anchor %d | all inputs owner==speaker: %s" % [", ".join(rows) if not rows.is_empty() else "none", ", ".join(edges), int(m.anchor), "yes" if m.owner_only else "NO"]
    return line

## Phase 5G G2a-1: execution plans. The approach chosen at selection is stored
## on the objective row (with `about`, the person it is aimed through or at)
## and drives how the exchange is carried out. The plan is derived on demand
## from the stored approach and the owner's frozen profile, so it is never
## saved separately and stays deterministic across reload.
##   privacy:    seek (wait for no audience), tolerate (go ahead in company),
##               public (meant to be heard), any
##   mode:       direct (about the person to their face) or indirect (through
##               a third person)
##   framing / method: which conversation family the speaker uses
##   disclosure: what the speaker reveals (never the private reason)
##   on_change:  the premise re-checked at execution; if it no longer holds
##               the objective is reconsidered instead of executed
##   follow_up:  what a resolved objective leaves behind (see FOLLOW_UP)
const PLAN := {
    "standard":{"privacy":"any", "mode":"direct", "framing":"neutral", "disclosure":"as_needed", "method":"default", "on_change":"reweigh", "follow_up":"none"},
    "direct":{"privacy":"seek", "mode":"direct", "framing":"challenge", "disclosure":"cite_claim_not_source", "method":"confront", "on_change":"drop_if_no_longer_threat", "follow_up":"verify_if_conflict"},
    "indirect":{"privacy":"seek", "mode":"indirect", "framing":"casual", "disclosure":"discretion", "method":"elicit", "on_change":"drop_if_evidence_gone", "follow_up":"verify_if_conflict"},
    "rivals_circle":{"privacy":"seek", "mode":"indirect", "framing":"warm", "disclosure":"none", "method":"rapport_then_probe", "on_change":"drop_if_no_longer_threat", "follow_up":"cultivate"},
    "open":{"privacy":"public", "mode":"direct", "framing":"news", "disclosure":"full", "method":"inform", "on_change":"drop_if_stale", "follow_up":"none"},
    "both_sides":{"privacy":"seek", "mode":"direct", "framing":"confidential", "disclosure":"selective", "method":"ingratiate", "on_change":"drop_if_no_longer_threat", "follow_up":"none"},
    "useful_partner":{"privacy":"any", "mode":"direct", "framing":"work_praise", "disclosure":"own_intent", "method":"offer_cooperation", "on_change":"drop_if_cooled", "follow_up":"check_back"},
}
## Bounded follow-up salience on the next day for the same (type, recipient),
## only when the resolved exchange left a reason for it (reason code follow_up).
const FOLLOW_UP := 20
## Channel thresholds for plan modifiers (D-G2A3). Each attribute keeps its
## own role: aggression (confrontation) lets a direct challenge go ahead in
## company; honesty (willingness) decides whether an indirect question may use
## a false pretext; deception (skill) decides whether the pretext is attempted
## at all and how hard it is to see through; focus (persistence) is how long
## the owner keeps waiting for privacy before giving the plan up.
const CONFRONT_IN_COMPANY := 30
const PRETEXT_WILLING := 30
const PRETEXT_SKILL := 20

static func plan(sim: SeasonSimulation, owner: String, row: Dictionary) -> Dictionary:
    var approach := str(row.get("approach", "standard"))
    var out: Dictionary = (PLAN.get(approach, PLAN.standard) as Dictionary).duplicate()
    var ch: Dictionary = StrategyProfile.of(sim, owner).ch
    out["approach"] = approach
    out["who"] = str(row.get("recipient", ""))
    out["about"] = str(row.get("about", ""))
    out["why"] = str(row.get("why_code", ""))
    if approach == "direct" and int(ch.confrontation) >= CONFRONT_IN_COMPANY: out.privacy = "tolerate"
    if approach == "indirect" and -int(ch.honest) >= PRETEXT_WILLING and int(ch.deceit_skill) >= PRETEXT_SKILL: out.disclosure = "cover_story"
    out["patience"] = clampi(2 + int(ch.persistence) / 40, 1, 3)
    out["when"] = "when_alone" if out.privacy == "seek" else "now"
    return out

## Response to change: re-check the premise of a stored approach against the
## owner's current knowledge. Returns "" when it still holds, else a note.
static func premise_changed(state: Dictionary, sim: SeasonSimulation, owner: String, row: Dictionary) -> String:
    var approach := str(row.get("approach", "standard"))
    if approach == "standard": return ""
    var p := StrategyProfile.of(sim, owner)
    var appraisal := StrategyAppraisal.build(state, sim, owner, p)
    var about := str(row.get("about", ""))
    var to := str(row.recipient)
    var ev: Array = row.get("evidence", [])
    var index: Dictionary = state.memory.get("_index", {}).get(owner, {}).get("rows", {})
    if not ev.is_empty() and not index.has(int(ev[0])): return "evidence_gone"
    match approach:
        "direct":
            if not (to in appraisal.pressure_from or StrategyAppraisal.threat(appraisal, to) > 0): return "no_longer_threat"
        "rivals_circle":
            if about.is_empty() or StrategyAppraisal.threat(appraisal, about) <= 0: return "no_longer_threat"
        "both_sides":
            if StrategyAppraisal.threat(appraisal, to) <= 0 or to in appraisal.allies: return "no_longer_threat"
        "open":
            if not ev.is_empty() and sim.day() - int(index[int(ev[0])].day) > 2: return "stale"
        "useful_partner":
            var e: Dictionary = sim.social_state.owners[owner].edges.get(to, {})
            if e.is_empty() or int(e.scores[0]) < 400: return "cooled"
    return ""
