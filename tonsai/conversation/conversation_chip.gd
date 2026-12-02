class_name ConversationChip
extends PanelContainer
## C4 context cue: icon + word, never colour alone and never a number.

var glyph := ConversationGlyph.new()
var word := Label.new()

func _init() -> void:
    add_theme_stylebox_override("panel", ConversationStyle.chip())
    mouse_filter = MOUSE_FILTER_IGNORE
    size_flags_vertical = SIZE_SHRINK_CENTER
    custom_minimum_size.y = 44
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    row.mouse_filter = MOUSE_FILTER_IGNORE
    add_child(row)
    row.add_child(glyph)
    ConversationStyle.style_label(word, ConversationStyle.CHIP, ConversationStyle.CHIP_TEXT)
    word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    row.add_child(word)
    hide()

## Lets the chip shrink inside a tight row; the word ellipsizes instead of overflowing.
func allow_shrink() -> void:
    size_flags_horizontal = SIZE_EXPAND_FILL
    word.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    word.clip_text = true
    word.size_flags_horizontal = SIZE_EXPAND_FILL

## Shows the cue, or hides the chip for an empty word. Context cues refuse digits
## so no score, count or percentage can appear; `literal` is for a banner that
## carries only a public display name.
func set_cue(kind: String, text: String, literal := false) -> bool:
    if text.is_empty() or (not literal and not ConversationStyle.is_safe_word(text)):
        hide()
        return text.is_empty()
    glyph.set_kind(kind)
    word.text = text
    show()
    return true
