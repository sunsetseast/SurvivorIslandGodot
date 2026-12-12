class_name ConversationGlyph
extends Control
## Procedural icons for conversation chips and buttons. No textures, no text
## except a speaker monogram.

var kind := ""
var color := ConversationStyle.CHIP_TEXT
var monogram := ""

func _init(glyph_kind := "", glyph_size := 24.0) -> void:
    kind = glyph_kind
    custom_minimum_size = Vector2(glyph_size, glyph_size)
    mouse_filter = MOUSE_FILTER_IGNORE
    size_flags_vertical = SIZE_SHRINK_CENTER

func set_kind(value: String) -> void:
    if value != kind:
        kind = value
        queue_redraw()

func _draw() -> void:
    var r := minf(size.x, size.y) * .5
    var c := size * .5
    match kind:
        "open":
            draw_arc(c, r * .8, 0, TAU, 24, color, 2.0)
        "aside":
            draw_circle(c - Vector2(r * .45, 0), r * .32, color)
            draw_circle(c + Vector2(r * .45, 0), r * .32, color)
            draw_line(c + Vector2(0, -r * .7), c + Vector2(0, r * .7), color, 1.5)
        "nearby":
            var eye := PackedVector2Array()
            for i in 17:
                var t := PI * i / 16.0
                eye.append(c + Vector2(-cos(t) * r * .9, -sin(t) * r * .5))
            for i in 17:
                var t := PI * i / 16.0
                eye.append(c + Vector2(cos(t) * r * .9, sin(t) * r * .5))
            draw_polyline(eye, color, 1.5)
            draw_circle(c, r * .22, color)
        "winding":
            draw_arc(c, r * .75, -PI * .5, PI * 1.0, 20, color, 2.0)
            draw_line(c + Vector2(-r * .75, 0), c + Vector2(-r * .95, -r * .25), color, 2.0)
        "relaxed":
            draw_arc(c, r * .8, 0, TAU, 24, color, 2.0)
            var wedge := PackedVector2Array([c])
            for i in 7:
                wedge.append(c + Vector2.from_angle(-PI * .5 + PI * .5 * i / 6.0) * r * .8)
            draw_colored_polygon(wedge, color)
        "live":
            draw_arc(c, r * .8, 0, TAU, 24, color, 2.0)
            draw_line(c, c + Vector2(0, -r * .55), color, 2.0)
            draw_line(c, c + Vector2(r * .4, 0), color, 2.0)
        "held":
            draw_rect(Rect2(c + Vector2(-r * .55, -r * .65), Vector2(r * .38, r * 1.3)), color)
            draw_rect(Rect2(c + Vector2(r * .17, -r * .65), Vector2(r * .38, r * 1.3)), color)
        "check":
            draw_polyline(PackedVector2Array([c + Vector2(-r * .6, 0), c + Vector2(-r * .15, r * .5), c + Vector2(r * .65, -r * .5)]), color, 3.0)
        "more":
            for i in 3:
                draw_circle(c + Vector2((i - 1) * r * .6, 0), r * .15, color)
        "lock":
            draw_rect(Rect2(c + Vector2(-r * .55, -r * .05), Vector2(r * 1.1, r * .85)), color)
            draw_arc(c + Vector2(0, -r * .05), r * .38, PI, TAU, 14, color, 2.0)
        "ear":
            draw_arc(c + Vector2(0, -r * .1), r * .6, PI * .85, PI * 2.15, 18, color, 2.0)
            draw_arc(c + Vector2(r * .05, r * .05), r * .25, PI * .9, PI * 2.0, 10, color, 2.0)
            draw_line(c + Vector2(-r * .1, r * .45), c + Vector2(-r * .1, r * .8), color, 2.0)
        "history":
            for i in 3:
                draw_line(c + Vector2(-r * .65, (i - 1) * r * .5), c + Vector2(r * .65, (i - 1) * r * .5), color, 2.5)
        "minimize":
            draw_line(c + Vector2(-r * .6, r * .45), c + Vector2(r * .6, r * .45), color, 3.0)
        "end":
            draw_line(c + Vector2(-r * .5, -r * .5), c + Vector2(r * .5, r * .5), color, 3.0)
            draw_line(c + Vector2(-r * .5, r * .5), c + Vector2(r * .5, -r * .5), color, 3.0)
        "token":
            draw_circle(c, r, ConversationStyle.CHIP_FILL)
            draw_arc(c, r - 1.5, 0, TAU, 32, ConversationStyle.BRONZE, 2.0)
            if not monogram.is_empty():
                var font := ConversationStyle.speaker_font()
                var fs := int(r)
                var w := font.get_string_size(monogram, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
                draw_string(font, c + Vector2(-w * .5, fs * .35), monogram, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
