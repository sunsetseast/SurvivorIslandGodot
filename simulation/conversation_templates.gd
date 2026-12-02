class_name ConversationTemplates
extends RefCounted
## Provisional v9 dialogue templates (OD11): keyed by intent, response, then
## "style+band", band, style or default. Never keyed by contestant identity.
## Slots are filled only from the speaker's owned facts or public names.
## Content lives in ConversationLines (design-owned); this file owns the schema,
## deterministic selection, rendering and validation (TEMPLATE_CONTRACT.md).

const STYLES := ["warm", "direct", "reserved", "playful", "steady"]
const BANDS := ["close", "friendly", "acquainted", "stranger", "guarded", "tense"]
const SLOTS := ["{subject}", "{need}", "{role}", "{mood}", "{other}", "{level}", "{topic}", "{source}", "{condition}"]
## Longest filled value per slot (characters). render() clamps to these, and
## errors() checks every line's worst case against MAX_LINE after filling.
const SLOT_MAX := {"subject":24, "need":24, "role":20, "mood":20, "other":24, "level":40, "topic":64, "source":24, "condition":12}
## Filler when a line uses an optional slot the engine has no value for.
const SLOT_FALLBACK := {"subject":"them", "other":"someone", "source":"someone", "condition":"busy", "topic":"that", "need":"a few things", "role":"helping out", "mood":"steady", "level":"Not sure yet."}
## Engine-owned line families that are not player intents.
const SPECIAL := ["_greet", "_wrap", "_wrap_need", "_repeat", "_recall", "_span_end", "_source_relayed"]
## Slots each special family may use (player intents may use any slot).
const SPECIAL_SLOTS := {"_greet":["{condition}"], "_wrap":[], "_wrap_need":["{condition}"], "_repeat":[], "_recall":["{topic}"], "_span_end":["{condition}"], "_source_relayed":["{source}", "{subject}"]}
## Slots each player intent may use (TEMPLATE_CONTRACT §3). {condition} is the
## speaker's own visible state and is allowed everywhere.
const INTENT_SLOTS := {"{need}":["what_needs_doing", "practical_request"], "{role}":["read_person:helping"], "{mood}":["camp_mood"], "{other}":["read_person:close_with"], "{level}":["read_person:trust"]}
const MAX_LINE := 120
const MAX_NAME := 24

static func has_line(intent: String, response: String) -> bool:
    return not ConversationLines.LINES.get(intent, {}).get(response, {}).get("default", []).is_empty()

## Key precedence (TEMPLATE_CONTRACT §3): "style+band", band, style, default.
static func key_for(family: Dictionary, style: String, band: String) -> String:
    if not style.is_empty() and not band.is_empty() and family.has(style + "+" + band): return style + "+" + band
    if not band.is_empty() and family.has(band): return band
    if not style.is_empty() and family.has(style): return style
    return "default"

## Deterministic choice by key precedence; variant by hash.
static func pick(intent: String, response: String, style: String, band: String, roll: int) -> Dictionary:
    var family: Dictionary = ConversationLines.LINES.get(intent, {}).get(response, {})
    var key := key_for(family, style, band)
    var lines: Array = family.get(key, [])
    if lines.is_empty(): return {}
    return {"intent":intent, "response":response, "set":key, "variant":absi(roll) % lines.size()}

static func render(line: Dictionary, params: Dictionary) -> String:
    var text: String = ConversationLines.LINES[line.intent][line.response][line.set][int(line.variant)]
    for token: String in SLOTS:
        if not text.contains(token): continue
        var slot := token.substr(1, token.length() - 2)
        var value := str(params.get(slot, ""))
        if value.is_empty(): value = str(SLOT_FALLBACK[slot])
        text = text.replace(token, clamp_slot(slot, value))
    return text.left(MAX_LINE)

static func clamp_slot(slot: String, value: String) -> String:
    var limit: int = SLOT_MAX.get(slot, MAX_NAME)
    return value if value.length() <= limit else value.left(limit - 1).strip_edges() + "…"

## Longest possible text of a template after every slot is filled at its cap.
static func worst_case(text: String) -> int:
    var length := text.length()
    for token: String in SLOTS:
        length += text.count(token) * (int(SLOT_MAX[token.substr(1, token.length() - 2)]) - token.length())
    return length

static func allowed_slots(intent: String) -> Array:
    var result: Array = ["{condition}"]
    if ConversationCatalog.INTENTS.get(intent, {}).get("subject", "") in ["person", "owned_memory", "owned_claim"]: result.append("{subject}")
    for slot: String in INTENT_SLOTS:
        if intent in INTENT_SLOTS[slot]: result.append(slot)
    return result

static func _key_ok(key: String) -> bool:
    if key == "default" or key in STYLES or key in BANDS: return true
    var parts := key.split("+")
    return parts.size() == 2 and parts[0] in STYLES and parts[1] in BANDS

## Template validator: schema, no identity keys, bounded length, known slots.
static func errors() -> Array[String]:
    var result: Array[String] = []
    for intent: String in ConversationCatalog.INTENTS:
        var label: Variant = ConversationLines.OPTION_LABELS.get(intent)
        if label is not String or label.is_empty() or label.length() > 60 or worst_case(label) > int(SLOT_MAX.topic): result.append(intent + ": option label missing or too long")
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
                if not _key_ok(key): result.append(intent + "." + response + ": key is not default, a style, a band or style+band: " + key)
                for line: Variant in family[key]:
                    var text := str(line)
                    if text.is_empty() or worst_case(text) > MAX_LINE: result.append(intent + "." + response + ": line too long once slots are filled (" + str(worst_case(text)) + "): " + text)
                    var stripped := text
                    var allowed: Array = SPECIAL_SLOTS.get(intent, allowed_slots(intent))
                    for slot: String in allowed: stripped = stripped.replace(slot, "")
                    if stripped.contains("{") or stripped.contains("}"): result.append(intent + "." + response + ": unknown or disallowed slot: " + text)
    return result
