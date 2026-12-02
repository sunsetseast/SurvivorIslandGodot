class_name ConversationTemplates
extends RefCounted
## Provisional v9 dialogue templates (OD11): keyed by intent, response, then
## conversational style or relationship band. Never keyed by contestant identity.
## Slots are filled only from the speaker's owned facts or public names.
## Content lives in ConversationLines (design-owned); this file owns the schema,
## deterministic selection, rendering and validation (TEMPLATE_CONTRACT.md).

const STYLES := ["warm", "direct", "reserved", "playful", "steady"]
const BANDS := ["close", "friendly", "acquainted", "stranger", "guarded", "tense"]
const SLOTS := ["{subject}", "{need}", "{role}", "{mood}", "{other}", "{level}", "{topic}"]
## Engine-owned line families that are not player intents.
const SPECIAL := ["_wrap", "_repeat", "_recall", "_span_end"]
const MAX_LINE := 120

static func has_line(intent: String, response: String) -> bool:
    return not ConversationLines.LINES.get(intent, {}).get(response, {}).get("default", []).is_empty()

## Deterministic choice: band first, then style, then default; variant by hash.
static func pick(intent: String, response: String, style: String, band: String, roll: int) -> Dictionary:
    var family: Dictionary = ConversationLines.LINES.get(intent, {}).get(response, {})
    var key := "default"
    if family.has(band): key = band
    elif family.has(style): key = style
    var lines: Array = family.get(key, [])
    if lines.is_empty(): return {}
    return {"intent":intent, "response":response, "set":key, "variant":absi(roll) % lines.size()}

static func render(line: Dictionary, params: Dictionary) -> String:
    var text: String = ConversationLines.LINES[line.intent][line.response][line.set][int(line.variant)]
    for slot: String in params:
        text = text.replace("{" + slot + "}", str(params[slot]))
    return text

## Template validator: schema, no identity keys, bounded length, known slots.
static func errors() -> Array[String]:
    var result: Array[String] = []
    for intent: String in ConversationCatalog.INTENTS:
        var label: Variant = ConversationLines.OPTION_LABELS.get(intent)
        if label is not String or label.is_empty() or label.length() > 60: result.append(intent + ": option label missing or too long")
        elif ConversationCatalog.INTENTS[intent].subject in ["none", "exchange"] and label.contains("{"): result.append(intent + ": subject-less label has a slot")
        elif label.replace("{subject}", "").contains("{"): result.append(intent + ": label has an unknown slot")
    for special: String in SPECIAL:
        if not ConversationLines.LINES.has(special) or ConversationLines.LINES[special].is_empty(): result.append(special + ": engine line family missing")
    for intent: Variant in ConversationLines.OPTION_LABELS:
        if not ConversationCatalog.INTENTS.has(intent): result.append(str(intent) + ": label for unknown intent")
    for intent: String in ConversationCatalog.INTENTS:
        for response: String in ConversationCatalog.INTENTS[intent].responses:
            if not has_line(intent, response): result.append(intent + "." + response + ": reachable response has no line")
        if ConversationCatalog.INTENTS[intent].subject == "person" and not has_line(intent, "withhold"): result.append(intent + ": prying needs a withhold line")
    for intent: String in ConversationLines.LINES:
        if intent not in SPECIAL and not ConversationCatalog.INTENTS.has(intent): result.append(intent + ": unknown intent")
        for response: String in ConversationLines.LINES[intent]:
            if response not in ConversationCatalog.RESPONSES: result.append(intent + ": unknown response " + response)
            var family: Dictionary = ConversationLines.LINES[intent][response]
            if not family.has("default"): result.append(intent + "." + response + ": no default")
            for key: String in family:
                if key != "default" and key not in STYLES and key not in BANDS: result.append(intent + "." + response + ": key is not a style or band: " + key)
                for line: Variant in family[key]:
                    var text := str(line)
                    if text.length() > MAX_LINE or text.is_empty(): result.append(intent + "." + response + ": line length")
                    var stripped := text
                    for slot: String in SLOTS: stripped = stripped.replace(slot, "")
                    if stripped.contains("{") or stripped.contains("}"): result.append(intent + "." + response + ": unknown slot")
    return result
