extends CanvasLayer
## Phase 5E.1 Conversation Laboratory: minimal owner debug view (not the final
## conversation UI). Reached only through ConversationLab.enabled (preview build
## flag + ?convlab=1). Drives the real engine through ConversationLab; nothing
## is saved to any slot and nothing syncs.

var lab: ConversationLab
var scenarios: Array = []
var _picker := OptionButton.new()
var _partner := OptionButton.new()
var _actions := HFlowContainer.new()
var _transcript := RichTextLabel.new()
var _inspector := RichTextLabel.new()
var _status := Label.new()
var _cursor := 0

func _ready() -> void:
    layer = 10
    scenarios = ConversationLabScenarios.all()
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.theme = IslandTheme.create()
    add_child(root)
    var back := ColorRect.new()
    back.color = Color(0.06, 0.07, 0.08)
    back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(back)
    var column := VBoxContainer.new()
    column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
    root.add_child(column)
    var bar := HFlowContainer.new()
    column.add_child(bar)
    var title := Label.new()
    title.text = "Conversation Lab (synthetic cast, nothing saved)"
    bar.add_child(title)
    for scenario: Dictionary in scenarios:
        _picker.add_item(str(scenario.id))
    bar.add_child(_picker)
    _button(bar, "Reset", reset)
    _button(bar, "Play script", play_script)
    _button(bar, "Next step", next_step)
    bar.add_child(_partner)
    _button(bar, "Talk to", func() -> void: _do({"op":"begin", "with":_partner.get_item_text(_partner.selected)}))
    _button(bar, "End", func() -> void: _do({"op":"end"}))
    _button(bar, "Wait 80", func() -> void: _do({"op":"advance", "ticks":80}))
    _button(bar, "Wait for approach", func() -> void: _do({"op":"wait_invitation", "max_ticks":2400}))
    column.add_child(_status)
    column.add_child(_actions)
    var split := HSplitContainer.new()
    split.size_flags_vertical = Control.SIZE_EXPAND_FILL
    column.add_child(split)
    for label: RichTextLabel in [_transcript, _inspector]:
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        label.scroll_following = true
        label.selection_enabled = true
        label.add_theme_font_size_override("normal_font_size", 14)
        split.add_child(label)
    reset()

func _button(parent: Control, text: String, action: Callable) -> Button:
    var button := Button.new()
    button.text = text
    button.custom_minimum_size = Vector2(44, 44)
    button.pressed.connect(action)
    parent.add_child(button)
    return button

## Fresh season for the selected scenario (setup applied, steps not yet run).
func reset() -> void:
    if lab != null: lab.close()
    lab = ConversationLab.new()
    lab.start(scenarios[maxi(0, _picker.selected)])
    _cursor = 0
    _partner.clear()
    for role: String in lab.roles:
        if role != "player": _partner.add_item(role)
    refresh()

func play_script() -> void:
    while _cursor < lab.scenario.get("steps", []).size() and lab.error.is_empty():
        next_step()

func next_step() -> void:
    var steps: Array = lab.scenario.get("steps", [])
    if _cursor < steps.size():
        _cursor += 1
        _do(steps[_cursor - 1])

func _do(step: Dictionary) -> void:
    if lab.sim == null: return
    lab.apply(step)
    refresh()

func refresh() -> void:
    for child: Node in _actions.get_children(): child.queue_free()
    if lab.sim == null:
        _status.text = lab.error
        return
    var summary := "%s | tick %d day %d | %s" % [lab.scenario.get("title", ""), lab.sim.tick, lab.sim.day(), JSON.stringify(lab.trace.back().view if not lab.trace.is_empty() else {})]
    _status.text = lab.error if not lab.error.is_empty() else summary.left(400)
    var view := lab.view()
    for choice: Dictionary in view.get("choices", []):
        var subjects: Array = choice.get("subjects", [])
        if subjects.is_empty():
            _button(_actions, ("> " if choice.follow_up else "") + str(choice.label), _do.bind({"op":"act", "intent":choice.intent}))
        for subject: Dictionary in subjects:
            _button(_actions, ("> " if choice.follow_up else "") + str(choice.label).replace("{subject}", "") + " " + str(subject.label), _do.bind({"op":"act", "intent":choice.intent, "subject":subject.ref}))
    for answer: String in view.get("request", {}).get("answers", []):
        _button(_actions, "Request: " + answer, _do.bind({"op":"answer_request", "answer":answer}))
    if view.has("invitation"):
        _status.text += "\nApproach: " + str(view.invitation.label)
        for answer: String in SocialInitiative.ANSWERS:
            _button(_actions, "Approach: " + answer, _do.bind({"op":"answer_invitation", "answer":answer}))
    var lines := PackedStringArray()
    for line: Dictionary in lab.transcript:
        lines.append("[%d] [b]%s[/b] (%s/%s): %s" % [line.step, line.role, line.intent, line.response, str(line.text).replace("[", "[lb]")])
    _transcript.text = "\n".join(lines)
    var state := PackedStringArray()
    for entry: Dictionary in lab.trace:
        var chosen: Dictionary = entry.get("chosen", {})
        state.append("[b]#%d %s[/b] %s %s %s" % [entry.index, entry.op, "ok" if entry.ok else "refused:" + str(entry.reason), str(chosen.get("intent", "")), str(chosen.get("subject_role", ""))])
        for key: String in ["relationship_deltas", "new_memories", "new_claims", "intentions"]:
            if not entry.state[key].is_empty(): state.append("  %s: %s" % [key, JSON.stringify(entry.state[key]).replace("[", "[lb]").left(600)])
    var report := lab.report()
    state.append("[b]metrics[/b] " + JSON.stringify(report.metrics).replace("[", "[lb]") + "  hash " + str(report.hash).left(12))
    _inspector.text = "\n".join(state)
