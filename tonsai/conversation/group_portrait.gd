class_name ConversationGroupPortrait
extends Control
## Placeholder portrait for one group participant: an accent-coloured circle with
## the person's initial and their name underneath. The current speaker gets a gold
## ring and the word "speaking". Real portraits replace the circle later; nothing
## here loads a texture.

const GOLD := Color("#f6c453")

var display_name := ""
var accent := Color("#1f5f5b")
var speaking := false

func _init() -> void:
    custom_minimum_size = Vector2(58, 58)
    mouse_filter = MOUSE_FILTER_IGNORE
    size_flags_vertical = SIZE_SHRINK_CENTER

func set_person(person_name: String, color: Color, is_speaking: bool) -> void:
    display_name = person_name
    accent = color
    speaking = is_speaking
    queue_redraw()

func _draw() -> void:
    var font := M2ConversationStyle.body_font()
    var center := Vector2(size.x * .5, 20.0)
    draw_circle(center, 16.0, accent)
    draw_arc(center, 16.0, 0, TAU, 28, Color("#f3e3c0"), 2.0)
    if speaking:
        draw_arc(center, 19.5, 0, TAU, 32, GOLD, 3.0)
    var initial := display_name.substr(0, 1).to_upper()
    var iw := font.get_string_size(initial, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
    draw_string(font, center + Vector2(-iw * .5, 6.0), initial, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
    var label := "speaking" if speaking else display_name
    var color := GOLD if speaking else M2ConversationStyle.PARCHMENT
    var text := label
    while text.length() > 1 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > size.x:
        text = text.substr(0, text.length() - 1)
    var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
    draw_string(font, Vector2((size.x - tw) * .5, 52.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)
