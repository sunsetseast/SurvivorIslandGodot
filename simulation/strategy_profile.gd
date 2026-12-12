class_name StrategyProfile
extends RefCounted
## Phase 5G G1a: one strategic profile layer, roster-anchored and neutral-centred.
##
## Every channel is an integer in [-100, 100]. It is the deviation of the owner's
## attribute from the loaded roster's own median, scaled by the roster's own
## spread (a contestant at the roster median scores 0), plus a bounded absolute
## component only for the few channels where the level itself matters. With an
## all-5 roster every attribute channel is 0, so the all-5 fixture is the
## style-only control. A Lab fixture anchors on its own cast. No population
## figure is stored here; the anchor is always computed at runtime.
##
## Every weight, nudge, cap and threshold in this file is a starting hypothesis
## (D-OWN16), checked by the double-counting audit and the attribute-dominance
## diagnostic in tests/strategy_g1_test.gd.

## One strategic channel per attribute (no attribute feeds two channels).
const CHANNELS := {
    "access":"connections",          # reach: who the owner can get to (new contacts)
    "rapport":"likeability",         # warmth: forming new bonds
    "commitment":"alliances",        # deepening and holding existing ties
    "initiative":"leader",           # bringing news, setting the agenda
    "inquiry":"interrogation",       # asking: trust maps, checking evidence
    "deceit_skill":"deception",      # ability to mislead (speaker side only)
    "honest":"honesty",              # willingness to tell the truth (not ability)
    "accuracy":"awareness",          # noticing contradictions, misread resistance
    "recall_horizon":"memory",       # how many days of evidence still count
    "suspicion":"paratend",          # interpretation of trust and claims only
    "tolerance":"risk",              # tolerance for acting on thin footing
    "payoff_appetite":"bigmove",     # scales the value of a real opportunity only
    "confrontation":"aggression",    # direct, adversarial approaches
    "resilience":"fortitude",        # damps reactive responses to pressure
    "persistence":"focus",           # reserved (late plan switching, G2+)
    "idol_search":"idolhunt",        # reserved (idol phase); never implies sharing
    "idol_share":"idolshare",        # reserved (idol phase); independent of search
}
## Attributes with no strategic channel: task-specific skills and effort are owned
## by camp/challenge rules and never stacked into a generic competence.
const NOT_STRATEGIC := ["strength", "speed", "endurance", "dexterity", "balance", "puzzles", "fishing", "laziness", "firemaking", "campcraft"]
## Bounded absolute component (percent of (v - 5) * 10) where the level matters
## regardless of the roster: a low-honesty contestant is willing to lie even in
## a dishonest cast, and a low-deception one is a poor liar even among poor liars.
const ABSOLUTE := {"honest":50, "deceit_skill":40, "accuracy":30}
## Correlated or conceptually overlapping channel groups. A single decision term
## may use at most one channel of a group at full weight (double-counting audit).
const GROUPS := {
    "social":["access", "rapport", "commitment", "initiative"],
    "truth":["honest", "deceit_skill"],
    "risk":["tolerance", "payoff_appetite", "confrontation"],
    "knowledge":["accuracy", "recall_horizon", "inquiry"],
}
## Channel points per one roster spread of deviation (hypothesis).
const SPREAD_POINTS := 30
## Combined cap on the risk group inside any one utility.
const RISK_CAP := 120
## Single style layer under one cap rule (D-F46): every style component, a
## channel nudge or an objective preference, is at most STYLE_CAP points (30%
## of a channel's full range, inside the 40% bound of ARCHITECTURE §2.2), the
## same scale as one fully expressed attribute channel. Style is a bias, never
## a gate. Objective preferences include the D-O8 retune: Power Player and
## Competitive carry no risk nudge; Lethal Charmer shares at the Social Genius
## level (no preference) and leans to learning trust instead.
const STYLE_CAP := 60
const STYLE_NUDGE := {
    "Power Player":{"initiative":40, "inquiry":20},
    "Social Genius":{"rapport":30, "access":20, "confrontation":-20},
    "Shadow Strategist":{"inquiry":60, "suspicion":30, "access":-20},
    "Competitive":{"initiative":20, "confrontation":20, "persistence":20},
    "Wildcard":{"tolerance":30, "payoff_appetite":20},
    "Lethal Charmer":{"rapport":30, "suspicion":20, "inquiry":10},
}
const STYLE_OBJECTIVE := {
    "Social Genius":{"form_relationship":60, "learn_unfamiliar":50, "investigate":-40},
    "Shadow Strategist":{"investigate":60, "verify_claims":50, "learn_trust":40, "share_information":-30},
    "Power Player":{"learn_trust":50, "share_information":40, "form_relationship":15},
    "Competitive":{"form_relationship":30, "share_information":20, "investigate":-25},
    "Wildcard":{"learn_unfamiliar":45, "share_information":45, "investigate":20},
    "Lethal Charmer":{"form_relationship":60, "learn_trust":40, "investigate":-30},
}
const STYLES := ["Power Player", "Social Genius", "Shadow Strategist", "Competitive", "Wildcard", "Lethal Charmer"]

static var _profile_cache: Dictionary = {}

static func _value(attributes: Dictionary, key: String) -> int:
    return clampi(int(attributes.get(key, 5)), 1, 10)

## Roster anchor, frozen per season (review M1, D-F44). It is computed once from
## the full loaded cast (eliminated contestants included, status ignored) when
## the conversation layer attaches to the season, at creation or on load, and
## kept on the season object (not saved: the same immutable cast always gives
## the same anchor). Later rating or status changes to other contestants never
## move an unchanged contestant's channels. A Lab fixture that edits the cast
## calls freeze() again, so a fixture anchors on its own cast. The anchor is a
## calibration device of the design; NPCs never reason about it.
static func anchor(sim: SeasonSimulation) -> Dictionary:
    if sim.has_meta("strategy_anchor"): return sim.get_meta("strategy_anchor")
    return freeze(sim)

static func anchor_hash(sim: SeasonSimulation) -> int:
    anchor(sim)
    return int(sim.get_meta("strategy_anchor_hash"))

static func freeze(sim: SeasonSimulation) -> Dictionary:
    var result:=roster_anchor(sim.roster)
    sim.set_meta("strategy_anchor",result)
    sim.set_meta("strategy_anchor_hash",hash(JSON.stringify(result)))
    return result

## Same calibration for codec validation without restoring a second simulation.
static func roster_anchor(roster: Dictionary) -> Dictionary:
    var ids: Array = roster.keys()
    ids.sort()
    var result := {}
    for attr: String in CHANNELS.values():
        var values: Array = []
        for id: String in ids: values.append(_value(roster[id].get("attributes", {}), attr))
        values.sort()
        var n := values.size()
        var med10 := 50
        if n > 0: med10 = int(values[n / 2]) * 10 if n % 2 == 1 else (int(values[n / 2 - 1]) + int(values[n / 2])) * 5
        var dev := 0
        for v: int in values: dev += absi(v * 10 - med10)
        result[attr] = {"median10":med10, "spread10":maxi(10, dev / maxi(1, n))}
    return result

## Attribute-only channels for an attribute dictionary against an anchor.
static func channels_for(attributes: Dictionary, anchor_value: Dictionary) -> Dictionary:
    var out := {}
    for channel: String in CHANNELS:
        var attr: String = CHANNELS[channel]
        var v := _value(attributes, attr)
        var a: Dictionary = anchor_value.get(attr, {"median10":50, "spread10":10})
        var rel := clampi((v * 10 - int(a.median10)) * SPREAD_POINTS / int(a.spread10), -100, 100)
        var absolute := (v - 5) * 10 * int(ABSOLUTE.get(channel, 0)) / 100
        out[channel] = clampi(rel + absolute, -100, 100)
    return out

## Full profile: attribute channels, the style nudges, and their sum.
static func of(sim: SeasonSimulation, id: String) -> Dictionary:
    var style := str(sim.gameplay_styles.get(id, ""))
    var base := anchor(sim)
    var own: Dictionary = sim.roster[id].get("attributes", {})
    var pkey := "%d|%d|%s|%d|%s" % [sim.get_instance_id(), int(sim.get_meta("strategy_anchor_hash")), id, own.hash(), style]
    if _profile_cache.has(pkey): return _profile_cache[pkey]
    var attr := channels_for(own, base)
    var nudge: Dictionary = STYLE_NUDGE.get(style, {})
    var total := {}
    for channel: String in attr: total[channel] = clampi(int(attr[channel]) + int(nudge.get(channel, 0)), -100, 100)
    var result := {"id":id, "style":style, "attr":attr, "nudge":nudge, "ch":total,
        "horizon":3 + (int(total.recall_horizon) + 100) / 40, "objective":STYLE_OBJECTIVE.get(style, {})}
    if _profile_cache.size() > 512: _profile_cache.clear()
    _profile_cache[pkey] = result
    return result

## Risk-group terms, combined and capped (directive: separate channels, one cap).
static func risk_terms(p: Dictionary, tolerance_w: int, payoff_value: int, confrontation_w: int) -> int:
    var ch: Dictionary = p.ch
    var payoff := payoff_value * (100 + int(ch.payoff_appetite) / 2) / 100 if payoff_value > 0 else 0
    return clampi(int(ch.tolerance) * tolerance_w / 100 + payoff + int(ch.confrontation) * confrontation_w / 100, -RISK_CAP, RISK_CAP)
