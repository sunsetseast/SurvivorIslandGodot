class_name M2ConversationStyle
extends RefCounted
## Isolated M2 reuse of the sound Artisan style factories; ordinary camp is unchanged.
## Phase 5E conversation look (docs/phase5e/UI_UX.md 4.2). Procedural StyleBoxFlat
## only, so the public build looks right without private art. A later art pass
## replaces these factories with nine-slice textures; layout and state machines
## do not change (OD13).

const TOUCH_MIN := 48
const GAP := 8
const PAD := 10
const HEADER := 88
const VISIBLE_ROWS := 4
const DOCK_WIDTH := 700
## Gap kept between the dock and the safe rect when the host passes the raw safe rect.
const DOCK_MARGIN := 16
const FAMILIARITY := {"new": "New to you", "met": "You've met", "familiar": "Old friends"}
## CampTouch move/look split. Docked UI keeps its left edge right of it.
const CLAIM_SPLIT := 0.47
const CHOICE_WIDTH := 300
const TRANSCRIPT_ROWS := 12
const ARMING_MS := 150
const CLOSE_HOLD_MS := 4000
const FADE_SECONDS := 0.16

const DIALOGUE := 23
const CHOICE := 18
const SPEAKER := 20
const CHIP := 24
const OPENER := 26
## M2: newest partner line (prominent current line) and speaker name captions.
const CURRENT := 24
const NAME := 20

## M2 right-side sheet (M2 UI_UX §7): width as a share of the viewport, clamped;
## the reading mode widens to the claim split. Heights are design units.
const SHEET_SHARE := 0.40
const SHEET_MIN := 560
const READING_MAX := 860
## Top-right HUD row (quality / camera / look) stays reachable above the sheet.
const SHEET_TOP := 88
const HISTORY_COMPACT := 176
const HISTORY_DEEP := 128

const PANEL_FILL := Color("#291c12f0")
const CARD_FILL := Color("#33241af0")
const BORDER := Color("#8d673b")
const BRONZE := Color("#bd8a4c")
const ROPE := Color("#b79a6b")
const PARCHMENT := Color("#e7c790")
const PARCHMENT_EDGE := Color("#855c31")
const CHIP_FILL := Color("#3a2a1c")
const CHIP_TEXT := Color("#d9c7a5")
const WOOD := Color("#714321")
const DIM_INK := Color("#6d533a")
const TRACK := Color("#1f150d")
## M2 light-wood sheet and parchment rows.
const SHEET_FILL := Color("#6e4a2bf4")
const PLANK := Color("#5c3c22")
const ROW_FILL := Color("#ecd7ae")
const ROW_EDGE := Color("#9a7343")
const NAME_INK := Color("#8a5a2b")
const MINE_INK := Color("#5a4632")

static func body_font() -> Font:
    # Dialogue and choices stay Noto Sans in every build (UI_UX.md 4.3).
    return preload("res://application/presentation/fonts/NotoSans-Regular.ttf")

static func speaker_font() -> Font:
    return IslandTheme.font()

static func body_height() -> int:
    return VISIBLE_ROWS * TOUCH_MIN + (VISIBLE_ROWS - 1) * GAP

static func flat(fill: Color, border: Color, width := 1, radius := 4, margin_x := PAD, margin_y := 12) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = fill
    box.border_color = border
    box.set_border_width_all(width)
    box.set_corner_radius_all(radius)
    box.content_margin_left = margin_x
    box.content_margin_right = margin_x
    box.content_margin_top = margin_y
    box.content_margin_bottom = margin_y
    return box

static func panel(fill := PANEL_FILL) -> StyleBoxFlat:
    return flat(fill, BORDER, 2, 4, PAD, PAD)

static func inset() -> StyleBoxFlat:
    return flat(PARCHMENT, PARCHMENT_EDGE, 1, 3, PAD, 12)

static func chip() -> StyleBoxFlat:
    return flat(CHIP_FILL, BORDER, 1, 20, 12, 6)

static func wood(tint := Color.WHITE, rule := true) -> StyleBoxFlat:
    var box := flat(WOOD * tint, BRONZE, 1, 3, 18, 6)
    if rule:
        box.border_width_left = 6
    return box

static func sheet() -> StyleBoxFlat:
    return flat(SHEET_FILL, BORDER, 2, 6, 14, 12)

static func parchment_row(tint := Color.WHITE) -> StyleBoxFlat:
    var box := flat(ROW_FILL * tint, ROW_EDGE, 1, 4, 18, 6)
    box.border_width_left = 6
    box.border_color = ROW_EDGE
    return box

static func pill(tint := Color.WHITE) -> StyleBoxFlat:
    return flat(Color("#3a2a1ce8") * tint, BRONZE, 1, 22, 16, 6)

## Thin, visible bronze scrollbar so the player can see there is more.
static func style_scrollbar(bar: ScrollBar) -> void:
    var track := flat(Color("#00000022"), Color.TRANSPARENT, 0, 3, 0, 0)
    track.content_margin_left = 3
    track.content_margin_right = 3
    var grab := flat(BRONZE, Color.TRANSPARENT, 0, 3, 0, 0)
    grab.content_margin_left = 3
    grab.content_margin_right = 3
    bar.add_theme_stylebox_override("scroll", track)
    bar.add_theme_stylebox_override("grabber", grab)
    bar.add_theme_stylebox_override("grabber_highlight", grab)
    bar.add_theme_stylebox_override("grabber_pressed", grab)
    bar.custom_minimum_size.x = 6

static func quiet(tint := Color.WHITE) -> StyleBoxFlat:
    return flat(CHIP_FILL * tint, BORDER, 1, 3, 14, 6)

## Applies one look to a touch button. `kind` is wood, quiet or chip.
static func style_button(button: Button, kind := "wood", size := CHOICE) -> void:
    var tints := {"normal": Color.WHITE, "hover": Color("#fff0cb"), "pressed": Color("#b7a18c"), "disabled": Color("#81786d")}
    for state: String in tints:
        var tint: Color = tints[state]
        var box: StyleBoxFlat
        match kind:
            "quiet": box = quiet(tint)
            "parchment": box = parchment_row(tint)
            "pill": box = pill(tint)
            "chip":
                box = chip()
                box.bg_color = CHIP_FILL * tint
            _: box = wood(tint)
        button.add_theme_stylebox_override(state, box)
        if state == "pressed":
            button.add_theme_stylebox_override("hover_pressed", box)
    var focus := flat(Color.TRANSPARENT, IslandTheme.GOLD, 2, 3, 0, 0)
    button.add_theme_stylebox_override("focus", focus)
    button.add_theme_font_override("font", body_font())
    button.add_theme_font_size_override("font_size", size)
    for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
        button.add_theme_color_override(color_name, IslandTheme.INK if kind == "parchment" else CHIP_TEXT if kind in ["chip", "pill"] else Color.WHITE)
    button.add_theme_color_override("font_disabled_color", Color("#6d6257") if kind == "parchment" else Color("#a6a29a"))
    button.add_theme_color_override("font_outline_color", Color.BLACK)
    button.add_theme_constant_override("outline_size", 0 if kind in ["chip", "pill", "parchment"] else 2)
    button.focus_mode = Control.FOCUS_NONE
    button.mouse_filter = Control.MOUSE_FILTER_STOP
    button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, TOUCH_MIN)

static func style_label(label: Label, size: int, color: Color, outline := 0) -> void:
    label.add_theme_font_override("font", body_font())
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    label.add_theme_constant_override("outline_size", outline)
    label.add_theme_color_override("font_outline_color", Color.BLACK)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE

## Display words must never carry numbers (no scores, counts or percentages).
static func is_safe_word(text: String) -> bool:
    for c in text:
        if c in "0123456789%":
            return false
    return true

## Four small rope lashings and one bronze top line (UI_UX.md 4.3), one _draw pass.
static func draw_frame(canvas: CanvasItem, rect: Rect2) -> void:
    # Faint plank seams give the sheet a light-wood read without textures.
    var y := rect.position.y + 46.0
    while y < rect.end.y - 8.0:
        canvas.draw_line(Vector2(rect.position.x + 6, y), Vector2(rect.end.x - 6, y), PLANK, 1.0)
        y += 92.0
    canvas.draw_line(rect.position + Vector2(18, 3), Vector2(rect.end.x - 18, rect.position.y + 3), BRONZE, 1.0)
    var corners := [rect.position, Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), rect.end]
    var inward := [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
    for i in 4:
        var c: Vector2 = corners[i]
        var d: Vector2 = inward[i]
        for k in 3:
            var o := 5.0 + k * 5.0
            canvas.draw_line(c + Vector2(o * d.x, 2 * d.y), c + Vector2(2 * d.x, o * d.y), ROPE, 2.0)
