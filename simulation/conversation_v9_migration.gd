class_name ConversationV9Migration
extends RefCounted
## Experimental, explicit v9 -> v10 migration (Phase 5E.1 M3). Reads a
## restored v9 simulation and builds a NEW v10 slice state from history that
## genuinely exists in it. The v9 save and slot are never modified or
## overwritten; the result is stored only through ConversationSeasonStore.
##
## Migrated: attributed claims (social_exchange.claims, owner-scoped; prov
## claim/rumor by hop) as T3 rows, and pair sightings (social_exchange.
## sightings) as T1 firsthand observations. Not migrated (absent in v9, never
## fabricated): conversation content (disclosures, commitments, intros,
## opinions), sighting place and earlier repeat dates (only the latest day and
## a count exist), beat wording. SocialState edges, impression memories and
## TribalDynamics stay authoritative in the engine snapshot, unchanged.
const LIMITATIONS := ["no_conversation_content_in_v9", "sighting_place_unknown", "sighting_repeats_collapsed_to_count", "claims_and_sightings_were_bounded_in_v9"]

static func migrate(sim: SeasonSimulation) -> Dictionary:
    var memory := ConversationMemory.initial()
    var counts := {"claims":0, "sightings":0}
    var owners: Array = sim.social_exchange.claims.keys() + sim.social_exchange.sightings.keys()
    var unique := {}
    for owner: Variant in owners: unique[str(owner)] = true
    var ordered := unique.keys()
    ordered.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b) if a.is_valid_int() and b.is_valid_int() else a < b)
    for owner: String in ordered:
        var events: Array = []
        for c: Dictionary in sim.social_exchange.claims.get(owner, []): events.append({"t":"claim", "row":c, "tick":int(c.tick), "id":int(c.id)})
        for s: Dictionary in sim.social_exchange.sightings.get(owner, []): events.append({"t":"sighting", "row":s, "tick":int(s.tick), "id":int(s.id)})
        events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.tick < b.tick or a.tick == b.tick and a.id < b.id)
        for e: Dictionary in events:
            var row: Dictionary = e.row
            if e.t == "claim":
                ConversationMemory.remember(memory, owner, {"kind":"opinion", "class":"observation", "channel":"told", "prov":"rumor" if int(row.hop) >= 2 else "claim",
                    "subject":str(row.subject), "counterparty":str(row.speaker), "source":str(row.speaker), "chain":row.chain.duplicate(), "day":int(row.day), "tick":int(row.tick),
                    "confidence":int(row.confidence), "sig":maxi(int(row.sig), 3), "text_ref":"v9claim:%d" % int(row.id),
                    "prop":{"pred":str(row.kind), "args":[str(row.subject), str(row.other), int(row.detail)], "tellers":row.tellers.size()}})
                counts.claims += 1
            else:
                ConversationMemory.remember(memory, owner, {"kind":"observation", "channel":"firsthand", "subject":str(row.b), "counterparty":str(row.a),
                    "witnesses":[str(row.a), str(row.b)], "day":int(row.day), "tick":int(row.tick), "sig":int(row.get("sig", 2)), "text_ref":"v9sighting:%d" % int(row.id),
                    "prop":{"pred":"seen_together", "args":[str(row.a), str(row.b)], "count":int(row.count), "privacy":str(row.privacy)}})
                counts.sightings += 1
    var state := {"format":ConversationSlice.FORMAT, "ruleset":ConversationSlice.SLICE_RULESET, "seq":0, "memory":ConversationMemory.saved(memory), "shown":{}, "live":{}, "archive":[], "receipts":{},
        "migration":{"from":9, "counts":counts, "limitations":LIMITATIONS.duplicate()}}
    return state
