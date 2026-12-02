class_name ConversationLapseBar
extends Control
## Thin invitation lapse bar (C5). No digits and no countdown text. In Held the
## engine stops lapsing, so the bar stands still at its true position and is dimmed.

var ratio := 1.0
var held := false

func _init() -> void:
    custom_minimum_size = Vector2(0, 8)
    mouse_filter = MOUSE_FILTER_IGNORE

func set_ratio(value: float, is_held := false) -> void:
    ratio = clampf(value, 0.0, 1.0)
    held = is_held
    queue_redraw()

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), ConversationStyle.TRACK)
    var fill := ConversationStyle.CHIP_TEXT.darkened(.3) if held else ConversationStyle.ROPE
    draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * ratio, size.y)), fill)
