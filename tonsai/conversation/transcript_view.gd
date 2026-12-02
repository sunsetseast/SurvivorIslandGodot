class_name ConversationTranscript
extends ScrollContainer
## C2 dialogue block. A fixed pool of recycled Label rows renders the view's
## transcript; no node is created per message. Text comes only from
## transcript[].text. The partner's lines are ink; the player's own lines are
## right-aligned and dimmed. Typewriter is off.

var rows: Array[Label] = []
var _column := VBoxContainer.new()

func _init() -> void:
    horizontal_scroll_mode = SCROLL_MODE_DISABLED
    vertical_scroll_mode = SCROLL_MODE_SHOW_NEVER
    size_flags_vertical = SIZE_EXPAND_FILL
    size_flags_horizontal = SIZE_EXPAND_FILL
    mouse_filter = MOUSE_FILTER_PASS
    _column.size_flags_horizontal = SIZE_EXPAND_FILL
    _column.add_theme_constant_override("separation", 6)
    add_child(_column)
    for i in ConversationStyle.TRANSCRIPT_ROWS:
        var label := Label.new()
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.size_flags_horizontal = SIZE_EXPAND_FILL
        ConversationStyle.style_label(label, ConversationStyle.DIALOGUE, IslandTheme.INK)
        label.hide()
        _column.add_child(label)
        rows.append(label)

## `partner` is the view's `with` id, used only for equality.
func render(transcript: Array, partner: String) -> void:
    var spoken: Array = []
    for row: Variant in transcript:
        if row is Dictionary and not str(row.get("text", "")).is_empty():
            spoken.append(row)
    spoken = spoken.slice(maxi(0, spoken.size() - rows.size()))
    var last_partner := -1
    for i in spoken.size():
        if str(spoken[i].get("speaker", "")) == partner:
            last_partner = i
    for i in rows.size():
        var label := rows[i]
        if i >= spoken.size():
            label.hide()
            label.text = ""
            continue
        var mine := str(spoken[i].get("speaker", "")) != partner
        label.text = str(spoken[i].text)
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if mine else HORIZONTAL_ALIGNMENT_LEFT
        label.add_theme_font_size_override("font_size", ConversationStyle.CHIP if mine else ConversationStyle.DIALOGUE)
        label.add_theme_color_override("font_color", ConversationStyle.DIM_INK if mine else IslandTheme.INK)
        label.modulate.a = 1.0 if mine or i == last_partner else .72
        label.show()
    _scroll_to_end.call_deferred()

func _scroll_to_end() -> void:
    if is_inside_tree():
        scroll_vertical = int(get_v_scroll_bar().max_value)

func last_line() -> String:
    for i in range(rows.size() - 1, -1, -1):
        if rows[i].visible:
            return rows[i].text
    return ""

func visible_texts() -> PackedStringArray:
    var texts := PackedStringArray()
    for label in rows:
        if label.visible:
            texts.append(label.text)
    return texts
