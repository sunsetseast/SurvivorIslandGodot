class_name ConversationMemory
extends RefCounted
## Phase 5E.1 season-long memory (M2 interface, extended in M3 per the M3
## contract). Tiers: T1 ring (recent episodes), T2 digests (lossy routine
## chatter only), T3 ledger (append-only significance, never evicted), T4
## beliefs (derived, support-cited, never facts). Storage is the slice state.
## Records hold only what was said or observed: a player statement is an
## own_statement, never a belief. Nothing here applies relationship deltas.
## Per-owner indexes live under "_index" (rebuilt by reindex, never saved).

const SIGNIFICANT_KINDS := ["commitment", "disclosure_personal", "disclosure_strategic", "intro"]
const KINDS := ["intro", "disclosure_personal", "disclosure_strategic", "opinion", "request", "commitment", "disagreement", "unanswered", "shared_experience", "callback_used", "observation", "vote", "outcome", "betrayal", "bond"]
const CHANNELS := ["firsthand", "told", "own_statement", "inferred"]
const CLASSES := ["commitment", "disclosure_personal", "disclosure_strategic", "intro", "observation", "confidence", "vote", "betrayal", "conflict", "reconciliation", "jury_moment", "bond", "chatter"]
const PROVS := ["objective_event", "observation", "claim", "rumor", "interpretation", "suspicion", "belief", "commitment", "outcome"]
const STATUSES := ["open", "kept", "broken", "resolved", "corrected", "moot", "superseded"]
const RING := 24
const SCORED_TOP := 3
const CONTEXT_DAYS := 3

static func initial() -> Dictionary:
    return {"seq":0, "ledger":{}, "ring":{}, "asked":{}, "digests":{}, "beliefs":{}}

## Additive defaults for M2 saves (never fabricates rows).
static func ensure(memory: Dictionary) -> Dictionary:
    for key: String in ["digests", "beliefs"]:
        if not memory.has(key): memory[key] = {}
    if not memory.has("_index"): reindex(memory)
    return memory

## Save form: everything except the rebuildable index.
static func saved(memory: Dictionary) -> Dictionary:
    var result := memory.duplicate(true)
    result.erase("_index")
    return result

## Legacy (M2) callers pass no class: derive one without changing their lane.
static func derive_class(rec: Dictionary) -> String:
    var kind := str(rec.get("kind", ""))
    if kind in SIGNIFICANT_KINDS: return kind
    if kind in ["unanswered", "disagreement"]: return "conflict"
    if kind in ["vote", "betrayal", "bond"]: return kind
    if bool(rec.get("confidential", false)) or not str(rec.get("subject", "")).is_empty() or kind in ["request", "observation", "outcome"]: return "observation"
    return "chatter"

## Appends one record; returns its id (0 when malformed). No RNG, no edges.
## T3 when sig >= 4, a significant kind, or an explicit non-chatter class.
## A new T3 row promotes earlier T1 observations it makes relevant.
static func remember(memory: Dictionary, owner: String, rec: Dictionary) -> int:
    if str(rec.get("kind", "")) not in KINDS or str(rec.get("channel", "")) not in CHANNELS: return 0
    ensure(memory)
    var explicit := rec.has("class")
    var klass := str(rec.get("class", derive_class(rec)))
    if klass not in CLASSES: return 0
    memory.seq = int(memory.seq) + 1
    var row := {"id":int(memory.seq), "owner":owner, "kind":str(rec.kind), "subject":str(rec.get("subject", "")), "counterparty":str(rec.get("counterparty", "")),
        "day":int(rec.get("day", 1)), "tick":int(rec.get("tick", 0)), "place":str(rec.get("place", "")), "channel":str(rec.channel),
        "source":str(rec.get("source", "")), "chain":rec.get("chain", []).duplicate(), "prop":rec.get("prop", {}).duplicate(true),
        "text_ref":str(rec.get("text_ref", "")), "sig":clampi(int(rec.get("sig", 1)), 0, 6), "visibility":"owner", "status":str(rec.get("status", "open")),
        "links":rec.get("links", []).duplicate(), "corrections":[], "class":klass, "prov":str(rec.get("prov", _default_prov(str(rec.channel), rec))),
        "confidence":clampi(int(rec.get("confidence", 1000)), 0, 1000), "witnesses":rec.get("witnesses", []).duplicate(), "confidential":bool(rec.get("confidential", false))}
    var lane := "ledger" if int(row.sig) >= 4 or row.kind in SIGNIFICANT_KINDS or explicit and klass != "chatter" else "ring"
    if not memory[lane].has(owner): memory[lane][owner] = []
    memory[lane][owner].append(row)
    _index_row(memory, owner, row, lane)
    if lane == "ring" and int(memory._index[owner].chatter) > RING: _overflow(memory, owner)
    if lane == "ledger" and explicit: _promote_related(memory, owner, row)
    return int(row.id)

static func _default_prov(channel: String, rec: Dictionary) -> String:
    if channel == "firsthand": return "observation"
    if channel == "inferred": return "interpretation"
    return "rumor" if rec.get("chain", []).size() >= 2 else "claim"

static func prop_key(prop: Dictionary) -> String:
    if prop.is_empty(): return ""
    return str(prop.get("pred", "")) + "(" + ",".join(prop.get("args", []).map(func(a: Variant) -> String: return str(a))) + ")"

## T1 overflow: when more than RING routine-chatter rows are waiting, the
## oldest are digested (batch, amortized). Only chatter leaves the ring;
## promotable rows stay, so no identity, timing or provenance is ever lost.
static func _overflow(memory: Dictionary, owner: String) -> void:
    var ring: Array = memory.ring[owner]
    var excess := int(memory._index[owner].chatter) - RING / 2
    var keep: Array = []
    var promoted: Dictionary = memory._index.get(owner, {}).get("promoted", {})
    for row: Dictionary in ring:
        if excess > 0 and _compactable(row) and not promoted.has(int(row.id)):
            _digest(memory, owner, row)
            excess -= 1
        else:
            keep.append(row)
    memory.ring[owner] = keep
    reindex(memory, owner)

static func _compactable(row: Dictionary) -> bool:
    return str(row.get("class", derive_class(row))) == "chatter" and int(row.sig) <= 2 and str(row.subject).is_empty() and not bool(row.get("confidential", false)) \
        and row.kind in ["opinion", "shared_experience", "callback_used"] and not (row.kind in ["commitment", "unanswered"] and row.status == "open")

static func _digest(memory: Dictionary, owner: String, row: Dictionary) -> void:
    if not memory.digests.has(owner): memory.digests[owner] = []
    var topic := str(row.prop.get("pred", row.kind))
    var valence := "positive" if int(row.sig) >= 1 else "neutral"
    for digest: Dictionary in memory.digests[owner]:
        if digest.counterparty == row.counterparty and digest.topic == topic and digest.valence == valence:
            digest.count = int(digest.count) + 1
            digest.last_day = maxi(int(digest.last_day), int(row.day))
            return
    memory.digests[owner].append({"counterparty":str(row.counterparty), "topic":topic, "valence":valence, "count":1, "first_day":int(row.day), "last_day":int(row.day), "sample_ref":int(row.id)})

## End-of-day compaction: routine chatter older than `day` moves to T2.
## T3 and every non-chatter row are untouched. Returns rows compacted.
static func compact_day(memory: Dictionary, owner: String, day: int) -> int:
    ensure(memory)
    var keep: Array = []
    var moved := 0
    var promoted: Dictionary = memory._index.get(owner, {}).get("promoted", {})
    for row: Dictionary in memory.ring.get(owner, []):
        if int(row.day) < day and _compactable(row) and not promoted.has(int(row.id)):
            _digest(memory, owner, row)
            moved += 1
        else:
            keep.append(row)
    if memory.ring.has(owner): memory.ring[owner] = keep
    if moved > 0: reindex(memory, owner)
    return moved

## Appends a T3 copy of an earlier observation that later evidence made
## relevant. The source row is not rewritten or deleted.
static func promote(memory: Dictionary, owner: String, id: int, reason: String, sig := 4) -> int:
    ensure(memory)
    var index: Dictionary = memory._index.get(owner, {})
    if index.get("promoted", {}).has(id): return int(index.promoted[id])
    var source: Dictionary = index.get("rows", {}).get(id, {})
    if source.is_empty(): return 0
    var copy := source.duplicate(true)
    for key: String in ["id", "corrections"]: copy.erase(key)
    copy["class"] = "observation" if str(source.get("class", "chatter")) == "chatter" else str(source.class)
    copy.sig = maxi(sig, int(source.sig))
    copy.links = [id]
    copy.prop = source.prop.duplicate(true)
    copy.prop["promoted_from"] = id
    copy.prop["reason"] = reason
    var new_id := remember(memory, owner, copy)
    memory._index[owner]["promoted"][id] = new_id
    return new_id

## Later evidence about the same pair or the same proposition promotes the
## earlier T1 observations (contract §2). A single shared name is not enough.
static func _promote_related(memory: Dictionary, owner: String, row: Dictionary) -> void:
    var index: Dictionary = memory._index[owner]
    var related := {}
    for other: Dictionary in index.by_pair.get(pair_key(row), []): related[int(other.id)] = other
    var pk := prop_key(row.prop)
    if not pk.is_empty():
        for other: Dictionary in index.by_prop.get(pk, []): related[int(other.id)] = other
    var ids := related.keys()
    ids.sort()
    for id: int in ids:
        var other: Dictionary = related[id]
        if id == int(row.id) or index.lane.get(id, "") != "ring" or str(other.get("class", "")) != "observation" or int(other.day) > int(row.day): continue
        if int(other.get("prop", {}).get("promoted_from", 0)) != 0: continue
        promote(memory, owner, id, "linked:%d" % int(row.id))

static func pair_key(row: Dictionary) -> String:
    var a := str(row.get("counterparty", ""))
    var b := str(row.get("subject", ""))
    if a.is_empty() or b.is_empty() or a == b: return ""
    return a + "|" + b if a < b else b + "|" + a

## T4: a derived belief citing its support (T2/T3 ids). Never a fact lane.
static func believe(memory: Dictionary, owner: String, rec: Dictionary) -> int:
    ensure(memory)
    if rec.get("support", []).is_empty() or str(rec.get("prov", "belief")) not in ["belief", "suspicion", "interpretation"]: return 0
    memory.seq = int(memory.seq) + 1
    if not memory.beliefs.has(owner): memory.beliefs[owner] = []
    memory.beliefs[owner].append({"id":int(memory.seq), "owner":owner, "subject":str(rec.get("subject", "")), "prop":rec.get("prop", {}).duplicate(true),
        "prov":str(rec.get("prov", "belief")), "confidence":clampi(int(rec.get("confidence", 500)), 0, 1000), "support":rec.support.duplicate(), "day":int(rec.get("day", 1))})
    return int(memory.seq)

static func beliefs_about(memory: Dictionary, owner: String, subject: String) -> Array:
    return memory.get("beliefs", {}).get(owner, []).filter(func(b: Dictionary) -> bool: return b.subject == subject).map(func(b: Dictionary) -> Dictionary: return b.duplicate(true))

## Consistency check for loaded memory: "" when sound, else the first problem.
## Detects duplicate or future ids, dangling links/corrections/supports and
## misfiled owners, so a historically incomplete season is never used silently.
static func validate(memory: Dictionary) -> String:
    var seq := int(memory.get("seq", -1))
    var seen := {}
    for lane: String in ["ledger", "ring"]:
        if memory.get(lane) is not Dictionary: return "memory_schema"
        for owner: String in memory[lane]:
            for row: Variant in memory[lane][owner]:
                if row is not Dictionary or str(row.get("owner")) != owner: return "memory_owner"
                var id := int(row.get("id", 0))
                if id <= 0 or id > seq or seen.has(id): return "memory_ids"
                if row.has("class") and str(row["class"]) not in CLASSES: return "memory_class"
                seen[id] = owner
    for lane: String in ["digests", "beliefs"]:
        if memory.get(lane, {}) is not Dictionary: return "memory_schema"
    for owner: String in memory.get("beliefs", {}):
        for b: Variant in memory.beliefs[owner]:
            if b is not Dictionary or int(b.get("id", 0)) > seq or b.get("support", []).is_empty(): return "memory_beliefs"
            for ref: Variant in b.support:
                if int(ref) <= 0 or int(ref) > seq: return "memory_beliefs"
    for lane: String in ["ledger", "ring"]:
        for owner: String in memory[lane]:
            for row: Dictionary in memory[lane][owner]:
                for ref: Variant in row.get("links", []) + row.get("corrections", []):
                    if seen.get(int(ref), "") != owner: return "memory_links"
    return ""

# ------------------------------------------------------------------ indexes

static func reindex(memory: Dictionary, only := "") -> void:
    if not memory.has("_index") or only.is_empty(): memory["_index"] = {}
    var owners := {}
    for lane: String in ["ledger", "ring"]:
        for owner: String in memory.get(lane, {}): owners[owner] = true
    for owner: String in owners:
        if not only.is_empty() and owner != only: continue
        memory._index[owner] = _empty_index()
        for lane: String in ["ledger", "ring"]:
            for row: Dictionary in memory[lane].get(owner, []): _index_row(memory, owner, row, lane)

static func _empty_index() -> Dictionary:
    return {"rows":{}, "lane":{}, "by_subject":{}, "by_counterparty":{}, "by_kind":{}, "by_prop":{}, "by_class":{}, "by_day":{}, "by_pair":{}, "open_commitments":[], "open_unanswered":[], "promoted":{}, "chatter":0}

static func _index_row(memory: Dictionary, owner: String, row: Dictionary, lane: String) -> void:
    if not memory.has("_index"): memory["_index"] = {}
    if not memory._index.has(owner): memory._index[owner] = _empty_index()
    var index: Dictionary = memory._index[owner]
    var id := int(row.id)
    index.rows[id] = row
    index.lane[id] = lane
    for pair: Array in [["by_subject", str(row.subject)], ["by_counterparty", str(row.counterparty)], ["by_kind", str(row.kind)], ["by_prop", prop_key(row.prop)],
            ["by_class", str(row.get("class", derive_class(row)))], ["by_day", int(row.day)], ["by_pair", pair_key(row)]]:
        if str(pair[1]).is_empty(): continue
        if not index[pair[0]].has(pair[1]): index[pair[0]][pair[1]] = []
        index[pair[0]][pair[1]].append(row)
    if lane == "ring" and _compactable(row): index.chatter = int(index.chatter) + 1
    if row.kind == "commitment" and row.status == "open": index.open_commitments.append(row)
    if row.kind == "unanswered" and row.status == "open": index.open_unanswered.append(row)
    var from := int(row.get("prop", {}).get("promoted_from", 0))
    if from != 0: index.promoted[from] = id

## Two lanes over the owner's own indexes (no season-length scan).
## Guaranteed: every open commitment/unanswered about the partner or subject,
## every T3 row with the exact subject/counterparty/proposition, and every
## promoted row so linked; never limited by SCORED_TOP. Scored: other matching
## rows by significance, recency, overlap and personal weight, top SCORED_TOP.
## query: {partner, subject, prop, kinds, weights{class:bonus}}.
static func recall(memory: Dictionary, owner: String, query: Dictionary, today: int) -> Array:
    ensure(memory)
    var index: Dictionary = memory._index.get(owner, {})
    if index.is_empty(): return []
    var partner := str(query.get("partner", ""))
    var subject := str(query.get("subject", ""))
    var pk := prop_key(query.get("prop", {}))
    var kinds: Array = query.get("kinds", [])
    var weights: Dictionary = query.get("weights", {})
    var candidates := {}
    var exact := {}
    var matched: Array = []
    if not partner.is_empty(): matched += index.by_counterparty.get(partner, []) + index.by_subject.get(partner, [])
    if not subject.is_empty(): matched += index.by_subject.get(subject, [])
    if not pk.is_empty(): matched += index.by_prop.get(pk, [])
    for row: Dictionary in matched:
        candidates[int(row.id)] = row
        exact[int(row.id)] = true
    if partner.is_empty() and subject.is_empty() and pk.is_empty():
        for day in range(maxi(1, today - CONTEXT_DAYS), today + 1):
            for row: Dictionary in index.by_day.get(day, []): candidates[int(row.id)] = row
    var guaranteed: Array = []
    var scored: Array = []
    var ids := candidates.keys()
    ids.sort()
    for id: int in ids:
        var row: Dictionary = candidates[id]
        if not kinds.is_empty() and row.kind not in kinds: continue
        var open_obligation: bool = row.kind in ["commitment", "unanswered"] and _effective_status(index, row) == "open"
        var ledger: bool = index.lane.get(id, "") == "ledger"
        if exact.has(id) and (ledger or open_obligation or index.promoted.has(id)):
            guaranteed.append(row)
        else:
            var score := int(row.sig) * 100 + maxi(0, 50 - (today - int(row.day)) * 10) + int(weights.get(str(row.get("class", "")), 0))
            scored.append({"row":row, "score":score})
    # M2 order: ledger rows first, then ring rows, each by id.
    guaranteed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
        var la: int = 0 if index.lane[int(a.id)] == "ledger" else 1
        var lb: int = 0 if index.lane[int(b.id)] == "ledger" else 1
        return la < lb or la == lb and int(a.id) < int(b.id))
    scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score or a.score == b.score and int(a.row.id) < int(b.row.id))
    var result: Array = guaranteed.map(func(r: Dictionary) -> Dictionary: return r.duplicate(true))
    for i in mini(SCORED_TOP, scored.size()): result.append(scored[i].row.duplicate(true))
    return result

static func _effective_status(index: Dictionary, row: Dictionary) -> String:
    if row.corrections.is_empty(): return str(row.status)
    return str(index.rows.get(int(row.corrections.back()), row).get("status", row.status))

## Personal weighting from the owner's own catalog attributes (contract §7):
## tendencies, not scripts. Returns {class: score bonus} for recall weights.
static func style_weights(attributes: Dictionary) -> Dictionary:
    var r := func(key: String) -> int: return clampi(int(attributes.get(key, 5)), 1, 10) - 5
    return {"observation":(r.call("paratend") + r.call("awareness") + r.call("alliances")) * 10, "commitment":(r.call("honesty") + r.call("alliances")) * 10,
        "confidence":(r.call("connections") + r.call("likeability") + r.call("awareness")) * 10, "vote":(r.call("honesty") + r.call("paratend") + r.call("alliances")) * 10,
        "betrayal":(r.call("honesty") + r.call("paratend")) * 15, "jury_moment":(r.call("bigmove") + r.call("likeability")) * 10, "bond":(r.call("connections") + r.call("likeability")) * 10,
        "disclosure_personal":(r.call("connections") + r.call("likeability")) * 10}

static func mark_asked(memory: Dictionary, owner: String, partner: String, key: String) -> void:
    memory.asked[owner + "|" + partner + "|" + key] = true

static func asked(memory: Dictionary, owner: String, partner: String, key: String) -> bool:
    return memory.asked.has(owner + "|" + partner + "|" + key)

## Appends a correction link; the original is never changed (beyond the link).
## Status changes (kept, broken, moot, corrected...) are new rows linked here.
static func correct(memory: Dictionary, owner: String, id: int, new_rec: Dictionary) -> int:
    var rec := new_rec.duplicate(true)
    var links: Array = rec.get("links", [])
    if not links.has(id): links.append(id)
    rec["links"] = links
    var new_id := remember(memory, owner, rec)
    for lane: String in ["ledger", "ring"]:
        for row: Dictionary in memory[lane].get(owner, []):
            if int(row.id) == id: row.corrections.append(new_id)
    return new_id

## Latest status of a record: its own, or the newest correction's.
static func status_of(memory: Dictionary, owner: String, id: int) -> String:
    ensure(memory)
    var row: Dictionary = memory._index.get(owner, {}).get("rows", {}).get(id, {})
    if row.is_empty(): return ""
    if row.corrections.is_empty(): return str(row.status)
    var last: Dictionary = memory._index[owner].rows.get(int(row.corrections.back()), {})
    return str(last.get("status", row.status))

static func count(memory: Dictionary, owner: String, kind: String, partner := "") -> int:
    var n := 0
    for lane: String in ["ledger", "ring"]:
        for row: Dictionary in memory[lane].get(owner, []):
            if row.kind == kind and (partner.is_empty() or row.counterparty == partner): n += 1
    return n

## Met-state for the ordered pair (contract §2). Knowing a name never counts.
static func met_state(memory: Dictionary, sim: SeasonSimulation, a: String, b: String) -> String:
    var participant := false
    for row: Dictionary in sim.social_state.owners[a].memories:
        if row.subject == b and int(row.kind) == 5: participant = true
    var intro := count(memory, a, "intro", b) > 0
    var first: bool = not sim.tribal_dynamics.pairs[a].get(b, {}).get("first", {}).is_empty()
    if not participant and not intro: return "unmet"
    var days := {}
    for row: Dictionary in memory.ledger.get(a, []) + memory.ring.get(a, []):
        if row.counterparty == b and row.kind in ["intro", "shared_experience", "callback_used", "opinion", "disclosure_personal"]: days[int(row.day)] = true
    if days.size() >= 3: return "familiar"
    if int(sim.social_state.owners[a].edges[b].scores[3]) >= ConversationTuning.ACQUAINTED_FAMILIARITY: return "acquainted"
    return "introduced"

static func settled(memory: Dictionary, owner: String, partner: String, key: String, context: String) -> bool:
    return memory.asked.get(owner+"|"+partner+"|context:"+key,"")==context

static func settle(memory: Dictionary, owner: String, partner: String, key: String, context: String) -> void:
    memory.asked[owner+"|"+partner+"|context:"+key]=context
