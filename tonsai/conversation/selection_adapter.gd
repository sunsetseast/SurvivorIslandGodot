class_name ConversationSelectionAdapter
extends RefCounted
## Phase 5E.1 M2 (M2_CONTRACT §1.3 / §3): turns conversation_view() into the one
## `selection` shape the presentation renders. When the engine supplies
## `view.selection` it is used as given (order kept; the UI invents no
## eligibility or ranking). Until then, the v9 `choices`/`transcript` fields are
## adapted here, and only here, so the swap is local to this file.
##
## Normalised shape:
##   {speaker, line:{speaker,text}, expectation, primary:[option], categories:[{id,label,options:[option]}],
##    pending, history:[{speaker,text,day}]}
##   option = {key, label, intent, subject, category, group, refs:[{ref,label}], needs_subject, direct}

const PRIMARY_MIN := 3
const PRIMARY_MAX := 5
## Never rendered in M2 (§3.1).
const OMITTED := ["idols"]
## Display words for the v9 category ids (legacy path only; v10 sends its own labels).
const LEGACY_LABELS := {
    "connect": "Connect", "camp_work": "Camp", "read": "Read the Game",
    "about": "Talk About Someone", "game": "Make a Move", "relationships": "Relationships",
}

static func from_view(view: Dictionary) -> Dictionary:
    var given: Variant = view.get("selection", null)
    if given is Dictionary and not (given as Dictionary).is_empty():
        return normalize(given as Dictionary)
    return legacy(view)

## v10 payload: keeps the engine's order, puts direct responses first (stable),
## caps primaries at five, and drops empty or omitted categories.
static func normalize(selection: Dictionary) -> Dictionary:
    var expectation: Variant = selection.get("expectation", null)
    var pending: Dictionary = selection.get("pending", {}) if selection.get("pending", {}) is Dictionary else {}
    var picker_refs: Array = []
    if str(pending.get("need", "")) == "subject" and pending.get("picker", {}) is Dictionary:
        picker_refs = (pending.picker as Dictionary).get("refs", [])
    var primary: Array = []
    for row: Variant in selection.get("primary", []):
        if row is Dictionary:
            primary.append(option(row, picker_refs, expectation))
    var direct: Array = primary.filter(func(o: Dictionary) -> bool: return o.direct)
    var rest: Array = primary.filter(func(o: Dictionary) -> bool: return not o.direct)
    primary = (direct + rest).slice(0, PRIMARY_MAX)
    var flat: Array = selection.get("options", []) if selection.get("options", []) is Array else []
    var categories: Array = []
    for row: Variant in selection.get("categories", []):
        if not row is Dictionary:
            continue
        var id := str(row.get("id", ""))
        if id.is_empty() or id in OMITTED:
            continue
        var options: Array = []
        for item: Variant in row.get("options", []):
            if item is Dictionary: options.append(option(item, picker_refs, expectation, id))
        for group: Variant in row.get("groups", []):
            if group is Dictionary:
                for item: Variant in (group as Dictionary).get("options", []):
                    if item is Dictionary: options.append(option(item, picker_refs, expectation, id, str(group.get("label", ""))))
        for item: Variant in flat:
            if item is Dictionary and str(item.get("category", "")) == id:
                options.append(option(item, picker_refs, expectation, id))
        if options.is_empty() or int(row.get("count", options.size())) <= 0:
            continue
        categories.append({"id": id, "label": str(row.get("label", "")), "options": options})
    var line: Dictionary = selection.get("line", {}) if selection.get("line", {}) is Dictionary else {}
    return {
        "speaker": str(selection.get("speaker", line.get("speaker", ""))), "line": line,
        "expectation": expectation, "primary": primary, "categories": categories, "pending": pending,
        "history": selection.get("history", []) if selection.get("history", []) is Array else [],
    }

static func option(row: Dictionary, picker_refs: Array = [], expectation: Variant = null, category := "", group := "") -> Dictionary:
    var why: Array = row.get("why", []) if row.get("why", []) is Array else []
    var refs: Array = row.get("refs", []) if row.get("refs", []) is Array else []
    var needs := bool(row.get("needs_subject", false))
    if needs and refs.is_empty():
        refs = picker_refs
    var direct := bool(row.get("direct", false)) or "E" in why or "expectation" in why
    if expectation is Dictionary and str(row.get("responds_to", "")) == str((expectation as Dictionary).get("id", "-")):
        direct = true
    return {
        "key": str(row.get("key", row.get("intent", ""))), "label": str(row.get("label", "")),
        "intent": str(row.get("intent", "")), "subject": str(row.get("subject", "")) if row.get("subject", null) != null else "",
        "category": str(row.get("category", category)), "group": str(row.get("group", group)),
        "refs": refs, "needs_subject": needs or not refs.is_empty(), "direct": direct,
    }

## v9 adapter: follow-ups lead, padded to three in contract order; with five or
## fewer choices everything is primary. The rest are grouped by category in
## ConversationCatalog.CATEGORIES order.
static func legacy(view: Dictionary) -> Dictionary:
    var choices: Array = []
    for row: Variant in view.get("choices", []):
        if row is Dictionary and str(row.get("category", "")) not in OMITTED:
            var subjects: Array = row.get("subjects", []) if row.get("subjects", []) is Array else []
            choices.append({
                "key": str(row.get("intent", "")), "label": str(row.get("label", "")).replace("{subject}", "…"),
                "intent": str(row.get("intent", "")), "subject": "", "category": str(row.get("category", "")), "group": "",
                "refs": subjects, "needs_subject": not subjects.is_empty(), "direct": bool(row.get("follow_up", false)),
            })
    var primary: Array = []
    if choices.size() <= PRIMARY_MAX:
        primary = choices.duplicate()
    else:
        for o: Dictionary in choices:
            if o.direct and primary.size() < PRIMARY_MAX: primary.append(o)
        for o: Dictionary in choices:
            if primary.size() >= PRIMARY_MIN: break
            if o not in primary: primary.append(o)
    var order: Array = []
    for id: Variant in ConversationCatalog.CATEGORIES: order.append(str(id))
    for o: Dictionary in choices:
        if o.category not in order: order.append(o.category)
    var categories: Array = []
    for id: String in order:
        var options: Array = choices.filter(func(o: Dictionary) -> bool: return o.category == id and o not in primary)
        if not options.is_empty():
            categories.append({"id": id, "label": str(LEGACY_LABELS.get(id, id.capitalize())), "options": options})
    var history: Array = []
    for row: Variant in view.get("transcript", []):
        if row is Dictionary and not str(row.get("text", "")).is_empty():
            history.append({"speaker": str(row.get("speaker", "")), "text": str(row.text), "day": row.get("day", -1)})
    var line: Dictionary = history.back() if not history.is_empty() else {}
    return {
        "speaker": str(line.get("speaker", "")), "line": line, "expectation": null,
        "primary": primary, "categories": categories, "pending": {}, "history": history,
    }
