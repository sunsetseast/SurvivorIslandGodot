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
## Single style layer: channel nudges, |nudge| <= 40 (20% of the channel's full
## range, inside the 40% bound of ARCHITECTURE §2.2), plus objective
## preferences. Style is a bias, never a gate.
const STYLE_NUDGE := {
    "Power Player":{"initiative":30, "inquiry":20},
    "Social Genius":{"rapport":30, "access":20, "confrontation":-20},
    "Shadow Strategist":{"inquiry":40, "suspicion":30, "access":-20},
    "Competitive":{"persistence":20},
    "Wildcard":{"tolerance":30, "payoff_appetite":20},
    "Lethal Charmer":{"rapport":30, "suspicion":20, "inquiry":10},
}
const STYLE_OBJECTIVE := {
    "Social Genius":{"form_relationship":140, "learn_unfamiliar":90, "investigate":-60},
    "Shadow Strategist":{"investigate":90, "verify_claims":80, "learn_trust":65, "share_information":-35},
    "Power Player":{"learn_trust":90, "share_information":70, "form_relationship":25},
    "Competitive":{"form_relationship":55, "share_information":35, "investigate":-40},
    "Wildcard":{"learn_unfamiliar":70, "share_information":70, "investigate":30},
    "Lethal Charmer":{"form_relationship":110, "share_information":100, "investigate":-45},
}
const STYLES := ["Power Player", "Social Genius", "Shadow Strategist", "Competitive", "Wildcard", "Lethal Charmer"]

static var _anchor_cache: Dictionary = {}

static func _value(attributes: Dictionary, key: String) -> int:
    return clampi(int(attributes.get(key, 5)), 1, 10)

## Roster anchor: per attribute, median x10 and spread x10 (mean absolute
## deviation from the median, floored at 1.0 rating point). Cached per roster
## content, so a Lab fixture that edits attributes gets a fresh anchor.
static func anchor(sim: SeasonSimulation) -> Dictionary:
    var key := _anchor_key(sim)
    return _anchor_cache[key] if _anchor_cache.has(key) else _build_anchor(sim, key)

## Content key of the roster's attributes (native dictionary hashes, so an
## in-place Lab or test edit is detected without a full scan in script).
static func _anchor_key(sim: SeasonSimulation) -> String:
    var ids: Array = sim.roster.keys()
    ids.sort()
    var parts := PackedInt32Array()
    for id: String in ids: parts.append(sim.roster[id].get("attributes", {}).hash())
    return "%d:%d:%d" % [ids.size(), hash(ids), hash(parts)]

static func _build_anchor(sim: SeasonSimulation, key: String) -> Dictionary:
    var ids: Array = sim.roster.keys()
    ids.sort()
    var result := {}
    for attr: String in CHANNELS.values():
        var values: Array = []
        for id: String in ids: values.append(_value(sim.roster[id].get("attributes", {}), attr))
        values.sort()
        var n := values.size()
        var med10 := 50
        if n > 0: med10 = int(values[n / 2]) * 10 if n % 2 == 1 else (int(values[n / 2 - 1]) + int(values[n / 2])) * 5
        var dev := 0
        for v: int in values: dev += absi(v * 10 - med10)
        var spread10 := maxi(10, dev / maxi(1, n))
        result[attr] = {"median10":med10, "spread10":spread10}
    if _anchor_cache.size() > 64: _anchor_cache.clear()
    _anchor_cache[key] = result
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
static var _profile_cache: Dictionary = {}

static func of(sim: SeasonSimulation, id: String) -> Dictionary:
    var style := str(sim.gameplay_styles.get(id, ""))
    var akey := _anchor_key(sim)
    var pkey := "%s|%s|%s" % [akey, id, style]
    if _profile_cache.has(pkey): return _profile_cache[pkey]
    var base: Dictionary = _anchor_cache[akey] if _anchor_cache.has(akey) else _build_anchor(sim, akey)
    var attr := channels_for(sim.roster[id].get("attributes", {}), base)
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
