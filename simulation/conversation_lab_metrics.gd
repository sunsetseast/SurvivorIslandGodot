class_name ConversationLabMetrics
extends RefCounted
## Phase 5E.1 M1 baseline conversation-quality measurements over a Lab report.
## Pure functions of the trace: deterministic, no engine access. Each metric is
## one entry in METRICS (name -> description) plus one branch in `_metric`, so
## the evaluation criteria from the conversation specification slot in without
## touching the runner, the shell or the scenarios.

const METRICS := {
    "player_beats": "Player moves the engine accepted",
    "rejected_commands": "Commands the engine refused (any reason)",
    "partner_lines": "Lines spoken by NPCs",
    "distinct_line_ratio": "Distinct NPC lines / NPC lines (1.0 = no repetition)",
    "adjacent_repeats": "NPC line identical to the NPC line right before it",
    "slot_leaks": "Lines still containing a {slot} or empty text",
    "brief_or_flat_ratio": "Share of NPC replies labelled brief, flat, deflect or hedge",
    "follow_up_offered_ratio": "Share of accepted beats after which a follow-up was offered",
    "beat_cap_closes": "Conversations that ran out of beats (MAX_PLAYER_BEATS)",
    "closes_by": "Who ended each conversation (player, npc, separation)",
    "recall_openings": "Conversations opened with a memory callback",
    "memory_records": "Significant memory records written (all inspected owners)",
    "claims_added": "Claims (beliefs) added",
    "relationship_moves": "Owner>subject edges that moved",
    "npc_invitations": "NPC approaches that reached the player",
}

static func compute(report: Dictionary) -> Dictionary:
    var result := {}
    for name: String in METRICS:
        result[name] = _metric(name, report)
    return result

static func _npc_lines(report: Dictionary) -> Array:
    return report.transcript.filter(func(line: Dictionary) -> bool: return line.role != "player")

static func _metric(name: String, report: Dictionary) -> Variant:
    var trace: Array = report.trace
    match name:
        "player_beats":
            return trace.filter(func(e: Dictionary) -> bool: return e.op == "act" and e.ok).size()
        "rejected_commands":
            return trace.filter(func(e: Dictionary) -> bool: return not e.ok).size()
        "partner_lines":
            return _npc_lines(report).size()
        "distinct_line_ratio":
            var lines := _npc_lines(report)
            if lines.is_empty(): return 1.0
            var seen := {}
            for line: Dictionary in lines: seen[line.text] = true
            return snappedf(float(seen.size()) / lines.size(), .001)
        "adjacent_repeats":
            var count := 0
            var last := ""
            for line: Dictionary in _npc_lines(report):
                if line.text == last: count += 1
                last = line.text
            return count
        "slot_leaks":
            return report.transcript.filter(func(line: Dictionary) -> bool: return line.text.is_empty() or line.text.contains("{") or line.text.contains("}")).size()
        "brief_or_flat_ratio":
            var replies: Array = _npc_lines(report).filter(func(line: Dictionary) -> bool: return not line.intent.begins_with("_"))
            if replies.is_empty(): return 0.0
            return snappedf(float(replies.filter(func(line: Dictionary) -> bool: return line.response in ["brief", "flat", "deflect", "hedge"]).size()) / replies.size(), .001)
        "follow_up_offered_ratio":
            var beats: Array = trace.filter(func(e: Dictionary) -> bool: return e.op == "act" and e.ok)
            if beats.is_empty(): return 0.0
            return snappedf(float(beats.filter(func(e: Dictionary) -> bool: return not e.view.get("follow_ups", []).is_empty()).size()) / beats.size(), .001)
        "beat_cap_closes":
            return trace.filter(func(e: Dictionary) -> bool: return e.op == "act" and e.ok and e.view.get("active", false) and int(e.view.get("beats_left", 1)) == 0).size()
        "closes_by":
            var by := {}
            for e: Dictionary in trace:
                var closed: Dictionary = e.event if e.event.get("type", "") == "conversation_closed" else {}
                if closed.is_empty() and e.view.has("closed") and not e.view.get("active", false) and e.op == "act": closed = e.view.closed
                if not closed.is_empty():
                    var who := str(closed.get("by", ""))
                    if who.is_empty(): who = "ambiguous"
                    by[who] = int(by.get(who, 0)) + 1
            return by
        "recall_openings":
            return trace.filter(func(e: Dictionary) -> bool: return e.op in ["begin", "answer_invitation"] and e.ok and bool(e.event.get("recall", false))).size()
        "memory_records":
            var total := 0
            for e: Dictionary in trace:
                for rows: Array in e.state.new_memories.values(): total += rows.size()
            return total
        "claims_added":
            var total := 0
            for e: Dictionary in trace:
                for rows: Array in e.state.new_claims.values(): total += rows.size()
            return total
        "relationship_moves":
            var moved := {}
            for e: Dictionary in trace:
                for key: String in e.state.relationship_deltas: moved[key] = true
            return moved.size()
        "npc_invitations":
            return trace.filter(func(e: Dictionary) -> bool: return e.op == "wait_invitation" and e.ok).size()
    return null

## Scenario expectations: [{"metric":name,"op":"<=",value:n}] or
## [{"transcript_contains":"text"}]. Results are reported, never asserted here.
static func expectations(report: Dictionary, rules: Array) -> Array:
    var results: Array = []
    for rule: Dictionary in rules:
        var passed := false
        if rule.has("metric"):
            var actual: Variant = report.metrics.get(str(rule.metric))
            var wanted: Variant = rule.get("value")
            if (actual is int or actual is float) and (wanted is int or wanted is float):
                match str(rule.get("op", "==")):
                    "<=": passed = float(actual) <= float(wanted)
                    ">=": passed = float(actual) >= float(wanted)
                    "<": passed = float(actual) < float(wanted)
                    ">": passed = float(actual) > float(wanted)
                    _: passed = is_equal_approx(float(actual), float(wanted))
            results.append({"rule":rule.duplicate(true), "actual":actual, "passed":passed})
        elif rule.has("transcript_contains"):
            passed = report.transcript.any(func(line: Dictionary) -> bool: return line.text.contains(str(rule.transcript_contains)))
            results.append({"rule":rule.duplicate(true), "passed":passed})
    return results
