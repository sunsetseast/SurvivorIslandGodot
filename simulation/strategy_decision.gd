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
    "form_relationship":{"rapport":120, "commitment":120},
    "learn_trust":{"inquiry":100},
    "investigate":{"inquiry":100, "tolerance":30},
    "verify_claims":{"accuracy":120},
    "share_information":{"initiative":100, "rapport":100, "payoff_appetite":0, "confrontation":20},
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
    "ambiguity", "stir_source_caution", "anchor", "claim_contradicted"]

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
    var line := "day %d %s -> %s %s (score %d): %s" % [int(entry.get("day", 0)), who.call(str(entry.owner)), str(entry.type), who.call(str(entry.recipient)), int(entry.score), "; ".join(bits)]
    var m: Dictionary = entry.get("manifest", {})
    if not m.is_empty():
        var rows: Array = m.rows.map(func(r: Array) -> String: return "#%d %s%s d%d" % [int(r[0]), str(r[1]), (" via " + who.call(str(r[2]))) if not str(r[2]).is_empty() else "", int(r[3])])
        var edges: Array = []
        for k: String in m.edges: edges.append("%s aff %d trust %d" % [who.call(k), int(m.edges[k][0]), int(m.edges[k][1])])
        line += " | inputs: %s | own edges: %s | anchor %d | all inputs owner==speaker: %s" % [", ".join(rows) if not rows.is_empty() else "none", ", ".join(edges), int(m.anchor), "yes" if m.owner_only else "NO"]
    return line
