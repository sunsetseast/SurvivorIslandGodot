class_name ConversationMemory
extends RefCounted
## Phase 5E.1 M2 narrow memory interface (M3-compatible schema). Significant
## records go to an append-only ledger that is never evicted; lower records go
## to a bounded per-owner ring. Storage is the slice state (not social_exchange,
## whose validator rejects extra keys). Records hold only what was said or
## observed: a player statement is an own_statement, never a belief.

const SIGNIFICANT_KINDS := ["commitment", "disclosure_personal", "disclosure_strategic", "intro"]
const KINDS := ["intro", "disclosure_personal", "disclosure_strategic", "opinion", "request", "commitment", "disagreement", "unanswered", "shared_experience", "callback_used"]
const CHANNELS := ["firsthand", "told", "own_statement", "inferred"]
const RING := 24
const SCORED_TOP := 3

static func initial() -> Dictionary:
    return {"seq":0, "ledger":{}, "ring":{}, "asked":{}}

## Appends one record; returns its id (0 when malformed). No RNG.
static func remember(memory: Dictionary, owner: String, rec: Dictionary) -> int:
    if str(rec.get("kind", "")) not in KINDS or str(rec.get("channel", "")) not in CHANNELS: return 0
    memory.seq = int(memory.seq) + 1
    var row := {"id":int(memory.seq), "owner":owner, "kind":str(rec.kind), "subject":str(rec.get("subject", "")), "counterparty":str(rec.get("counterparty", "")),
        "day":int(rec.get("day", 1)), "tick":int(rec.get("tick", 0)), "place":str(rec.get("place", "")), "channel":str(rec.channel),
        "source":str(rec.get("source", "")), "chain":rec.get("chain", []).duplicate(), "prop":rec.get("prop", {}).duplicate(true),
        "text_ref":str(rec.get("text_ref", "")), "sig":clampi(int(rec.get("sig", 1)), 0, 6), "visibility":"owner", "status":str(rec.get("status", "open")),
        "links":[], "corrections":[]}
    var lane := "ledger" if int(row.sig) >= 4 or row.kind in SIGNIFICANT_KINDS else "ring"
    if not memory[lane].has(owner): memory[lane][owner] = []
    memory[lane][owner].append(row)
    if lane == "ring" and memory.ring[owner].size() > RING: memory.ring[owner].pop_front()
    return int(row.id)

## Guaranteed lane: every open commitment/unanswered with the partner or
## subject, and every ledger row about the same partner/subject, regardless of
## age or count. Scored lane: other rows by sig + recency + overlap, top 3.
static func recall(memory: Dictionary, owner: String, query: Dictionary, today: int) -> Array:
    var partner := str(query.get("partner", ""))
    var subject := str(query.get("subject", ""))
    var kinds: Array = query.get("kinds", [])
    var guaranteed: Array = []
    var scored: Array = []
    for lane: String in ["ledger", "ring"]:
        for row: Dictionary in memory[lane].get(owner, []):
            if not kinds.is_empty() and row.kind not in kinds: continue
            var about: bool = (not partner.is_empty() and (row.counterparty == partner or row.subject == partner)) or (not subject.is_empty() and row.subject == subject)
            var open_obligation: bool = row.kind in ["commitment", "unanswered"] and row.status == "open"
            if about and (lane == "ledger" or open_obligation): guaranteed.append(row)
            elif about or partner.is_empty() and subject.is_empty():
                scored.append({"row":row, "score":int(row.sig) * 100 + maxi(0, 50 - (today - int(row.day)) * 10)})
    scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score or a.score == b.score and int(a.row.id) < int(b.row.id))
    var result := guaranteed.duplicate(true)
    for i in mini(SCORED_TOP, scored.size()): result.append(scored[i].row.duplicate(true))
    return result

static func mark_asked(memory: Dictionary, owner: String, partner: String, key: String) -> void:
    memory.asked[owner + "|" + partner + "|" + key] = true

static func asked(memory: Dictionary, owner: String, partner: String, key: String) -> bool:
    return memory.asked.has(owner + "|" + partner + "|" + key)

## Appends a correction link; the original is never changed (beyond the link).
static func correct(memory: Dictionary, owner: String, id: int, new_rec: Dictionary) -> int:
    var new_id := remember(memory, owner, new_rec)
    for lane: String in ["ledger", "ring"]:
        for row: Dictionary in memory[lane].get(owner, []):
            if int(row.id) == id: row.corrections.append(new_id)
    return new_id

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
