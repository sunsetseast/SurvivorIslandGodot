extends CanvasLayer
## Isolated synthetic laboratory. No save provider, identity or cloud is created.
var lab: ConversationLab
var scenarios: Array = []
var _picker := ConversationLabPicker.new()
var _player := ConversationLabPicker.new()
var _partner := ConversationLabPicker.new()
var _actions := VBoxContainer.new()
var _transcript := RichTextLabel.new()
var _inspector := RichTextLabel.new()
var _status := Label.new()
var _description := Label.new()
var _root := Control.new()
var _column := VBoxContainer.new()
var _analysis := CheckButton.new()
var _tool := ConversationLabPicker.new()
var _action_scroll := ScrollContainer.new()
var _cursor := 0
var _playing := false
var _busy := false
var _rendered := ""
var _report_cache: Dictionary = {}
var _report_at := -1
var _last_window := Vector2.ZERO
var _download_button: Button
var _qa: Dictionary = {}
var _replay_button: Button
var _review_enabled := false
var _manual_buttons: Array[Button] = []
var _previous_mouse_emulation := false
var _action_touch := -1
var _action_motion := Vector2.ZERO
var _action_dragged := false

func _ready() -> void:
    layer = 10
    # Normal gameplay disables emulation for simultaneous movement/camera touch.
    # This isolated menu-only lab uses ordinary GUI controls instead.
    _previous_mouse_emulation = Input.emulate_mouse_from_touch
    Input.emulate_mouse_from_touch = true
    if OS.has_feature("web"): _review_enabled = bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('review')"))
    scenarios = ConversationLabScenarios.all()
    add_child(_root)
    _root.theme = Theme.new()
    _root.theme.default_font = preload("res://application/presentation/fonts/NotoSans-Regular.ttf")
    _root.theme.default_font_size = 17
    var style := StyleBoxFlat.new()
    style.bg_color = Color("293b43")
    style.content_margin_left = 10
    style.content_margin_right = 10
    style.content_margin_top = 8
    style.content_margin_bottom = 8
    for type: String in ["Button","OptionButton","CheckButton"]:
        _root.theme.set_stylebox("normal",type,style)
        var hover := style.duplicate() as StyleBoxFlat
        hover.bg_color = Color("405b64")
        _root.theme.set_stylebox("hover",type,hover)
        _root.theme.set_stylebox("pressed",type,hover)
    var back := ColorRect.new()
    back.color = Color("111d24")
    back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.add_child(back)
    _root.add_child(_column)
    _column.add_theme_constant_override("separation",6)
    var top := HBoxContainer.new()
    _column.add_child(top)
    _picker.clip_text = true
    _picker.custom_minimum_size = Vector2(238,44)
    _picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    for scenario: Dictionary in scenarios: _picker.add_item(str(scenario.id)+" · "+str(scenario.title))
    _picker.item_selected.connect(func(_i: int) -> void: reset())
    top.add_child(_picker)
    for i in 18: _player.add_item("Play as %02d" % (i+1),i+1)
    _player.custom_minimum_size.y = 44
    _player.item_selected.connect(func(_i: int) -> void: reset())
    top.add_child(_player)
    _analysis.text = "Analysis"
    _analysis.custom_minimum_size.y = 44
    _analysis.toggled.connect(func(_v: bool) -> void: refresh())
    top.add_child(_analysis)
    _button(top,"Reset",reset)
    _description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _description.custom_minimum_size.y = 42
    _description.add_theme_font_size_override("font_size",15)
    _column.add_child(_description)
    var controls := HBoxContainer.new()
    _column.add_child(controls)
    _partner.clip_text = true
    _partner.custom_minimum_size = Vector2(140,44)
    _partner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    controls.add_child(_partner)
    _button(controls,"Talk",func() -> void: _do({"op":"begin","with":_partner.get_item_metadata(_partner.selected)}))
    _button(controls,"End",func() -> void: _do({"op":"end"}))
    _button(controls,"Step",next_step)
    _replay_button = _button(controls,"Replay",play_script)
    _button(controls,"Wait",func() -> void: _do({"op":"advance","ticks":80}))
    var body := HBoxContainer.new()
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation",12)
    _column.add_child(body)
    _transcript.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _transcript.size_flags_stretch_ratio = 1.3
    _transcript.bbcode_enabled = true
    _transcript.selection_enabled = false
    _transcript.gui_input.connect(_transcript_input)
    _transcript.scroll_following = false
    _transcript.add_theme_font_size_override("normal_font_size",20)
    _transcript.add_theme_font_size_override("bold_font_size",20)
    _transcript.add_theme_constant_override("line_separation",5)
    body.add_child(_transcript)
    var side := VBoxContainer.new()
    side.custom_minimum_size.x = 270
    side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    body.add_child(side)
    for item: String in ["State & intents","Memories & provenance","Relationships & initiative","Metrics & baseline","Replay & full report"]: _tool.add_item(item)
    _tool.custom_minimum_size.y = 44
    _download_button = _button(side,"Download report",_download)
    _tool.item_selected.connect(func(_i: int) -> void: _inspect())
    side.add_child(_tool)
    _action_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _action_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    side.add_child(_action_scroll)
    _actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _action_scroll.add_child(_actions)
    _inspector.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _inspector.selection_enabled = true
    _inspector.gui_input.connect(func(event: InputEvent) -> void:
        if event is InputEventScreenDrag:
            _inspector.get_v_scroll_bar().value -= event.relative.y
            _inspector.accept_event())
    _inspector.add_theme_font_size_override("normal_font_size",16)
    side.add_child(_inspector)
    _status.add_theme_font_size_override("font_size",14)
    _column.add_child(_status)
    for picker: ConversationLabPicker in [_picker,_player,_partner,_tool]:
        picker.pressed.connect(_open_picker.bind(picker))
    reset()
    if is_inside_tree(): set_process(true)

func _open_picker(picker: ConversationLabPicker) -> void:
    _action_touch = -1
    _action_dragged = false
    for other: ConversationLabPicker in [_picker,_player,_partner,_tool]: other.close_choices()
    var title := "Choose scenario" if picker==_picker else "Choose player" if picker==_player else "Choose conversation partner" if picker==_partner else "Choose analysis tool"
    picker.show_choices(_root,_column.get_rect(),title)

func _exit_tree() -> void:
    Input.emulate_mouse_from_touch = _previous_mouse_emulation

func _transcript_input(event: InputEvent) -> void:
    if event is InputEventScreenDrag:
        _transcript.get_v_scroll_bar().value -= event.relative.y
        _transcript.accept_event()

func _input(event: InputEvent) -> void:
    if [_picker,_player,_partner,_tool].any(func(p: ConversationLabPicker) -> bool: return not p.menu_info().is_empty()): return
    if event is InputEventMouseButton and event.pressed and event.device>=0 or event is InputEventKey and event.pressed:
        _action_dragged = false
    if event is InputEventScreenTouch:
        if event.pressed:
            _action_touch = event.index if _action_scroll.is_visible_in_tree() and _action_scroll.get_global_rect().has_point(event.position) else -1
            _action_motion = Vector2.ZERO
            _action_dragged = false
        elif event.index==_action_touch: _action_touch = -1
    elif event is InputEventScreenDrag and event.index==_action_touch:
        var delta: Vector2 = event.relative/_root.scale
        _action_motion += delta
        if _action_motion.length()>=8: _action_dragged = true
        if _action_dragged:
            _action_scroll.get_v_scroll_bar().value -= delta.y
            get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
    _layout()
    if _playing and not _busy:
        next_step()
        if not _busy and (_cursor >= lab.scenario.steps.size() or not lab.error.is_empty()):
            _playing = false
            refresh()
    if _busy: _status.text = ("Replay paused" if lab.paused else "Simulating")+" · tick %d · step %d/%d" % [lab.sim.tick,_cursor,lab.scenario.steps.size()]
    if OS.has_feature("web") and _review_enabled:
        _qa.merge({"busy":_busy,"cursor":_cursor,"playing":_playing,"tick":lab.sim.tick},true)
        # Read-only diagnostics, scoped to this gated lab. No gameplay commands.
        _qa["controls"] = _control_positions(_root)
        _qa["menu"] = {}
        for picker: ConversationLabPicker in [_picker,_player,_partner,_tool]:
            if not picker.menu_info().is_empty(): _qa["menu"] = picker.menu_info()
        var scroll := _transcript.get_v_scroll_bar()
        _qa["transcript_scroll"] = {"value":scroll.value,"max":scroll.max_value,"page":scroll.page}
        _qa["play_text"] = _transcript.get_parsed_text()
        _qa["inspection_text"] = _inspector.get_parsed_text() if _analysis.button_pressed else ""
        var inspection_scroll := _inspector.get_v_scroll_bar()
        _qa["inspection_scroll"] = {"value":inspection_scroll.value,"max":inspection_scroll.max_value,"page":inspection_scroll.page}
        var action_rect := _action_scroll.get_global_rect()
        _qa["action_bounds"] = [action_rect.position.x/_root.scale.x,action_rect.position.y/_root.scale.y,action_rect.size.x/_root.scale.x,action_rect.size.y/_root.scale.y]
        _qa["layout_overflow"] = _column.get_combined_minimum_size().y > _column.size.y+.5
        _qa["build_sha"] = str(ProjectSettings.get_setting("marooning_build/implementation_sha","unknown"))
        JavaScriptBridge.get_interface("window").conversationLab = JSON.stringify(_qa)

func _layout() -> void:
    if not is_inside_tree(): return
    var size := get_viewport().get_visible_rect().size
    var css := size
    if OS.has_feature("web"):
        var window := JavaScriptBridge.get_interface("window")
        css = Vector2(float(window.innerWidth),float(window.innerHeight))
    _root.scale = size/css
    if css == _last_window and _root.size == css: return
    _last_window = css
    _root.size = css
    _root.scale = size/css
    var insets := Vector4(12,8,12,8)
    if OS.has_feature("web"):
        var values = JSON.parse_string(str(JavaScriptBridge.eval("(()=>{let e=document.createElement('div');e.style.cssText='position:fixed;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';document.body.append(e);let s=getComputedStyle(e),r=[s.paddingLeft,s.paddingTop,s.paddingRight,s.paddingBottom].map(parseFloat);e.remove();return JSON.stringify(r)})()")))
        if values is Array and values.size()==4: insets = Vector4(maxf(12,values[0]),maxf(8,values[1]),maxf(12,values[2]),maxf(8,values[3]))
    _column.position = Vector2(insets.x,insets.y)
    _column.size = css-Vector2(insets.x+insets.z,insets.y+insets.w)
    for picker: ConversationLabPicker in [_picker,_player,_partner,_tool]: picker.resize_choices(_column.get_rect())
    _qa["css_size"] = [css.x,css.y]

func _button(parent: Control, text: String, action: Callable) -> Button:
    var button := Button.new()
    button.text = text
    button.custom_minimum_size = Vector2(44,44)
    button.pressed.connect(func() -> void:
        if parent==_actions and _action_dragged: return
        action.call())
    parent.add_child(button)
    if text in ["Talk","End","Wait","Step"]: _manual_buttons.append(button)
    return button

func reset() -> void:
    _playing = false
    _busy = false
    if lab != null: lab.close()
    lab = ConversationLab.new()
    var definition: Dictionary = scenarios[maxi(0,_picker.selected)].duplicate(true)
    if _player.get_selected_id() != 1: definition["selected_player"] = _player.get_selected_id()
    lab.start(definition)
    _cursor = 0
    _rendered = ""
    _report_at = -1
    _partner.clear()
    for role: String in lab.roles:
        if role != "player" and lab.sim.roster[lab.roles[role]].tribe == lab.sim.roster[lab.player()].tribe:
            _partner.add_item(lab.sim.roster[lab.roles[role]].name)
            _partner.set_item_metadata(_partner.item_count-1,role)
    refresh()

func play_script() -> void:
    if not is_inside_tree():
        while _cursor < lab.scenario.steps.size(): next_step()
        return
    if not _playing and (_cursor >= lab.scenario.steps.size() or _cursor == 0 and not lab.trace.is_empty()): reset()
    _playing = not _playing
    lab.paused = not _playing
    refresh()

func next_step() -> void:
    if _busy: return
    if _cursor < lab.scenario.get("steps",[]).size():
        _cursor += 1
        var step: Dictionary = lab.scenario.steps[_cursor-1]
        if is_inside_tree() and step.op in ["advance","wait_invitation"]:
            _busy = true
            var current := lab
            current.paused = false
            refresh()
            await current.apply_timed(step,get_tree())
            if current != lab: return
            _busy = false
            refresh()
        else: _do(step)

func _do(step: Dictionary) -> void:
    if lab.sim == null or _busy: return
    lab.apply(step)
    refresh()

func _clear_actions() -> void:
    for child: Node in _actions.get_children():
        _actions.remove_child(child)
        child.queue_free()

func _response(label: String, step: Dictionary) -> void:
    var button := _button(_actions,label,_do.bind(step))
    button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    button.alignment = HORIZONTAL_ALIGNMENT_LEFT
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.disabled = _playing or _busy

func _subjects(choice: Dictionary) -> void:
    _clear_actions()
    _action_scroll.scroll_vertical = 0
    _button(_actions,"Back to responses",refresh)
    for subject: Dictionary in choice.subjects:
        _response(str(subject.label),{"op":"act","intent":choice.intent,"subject":subject.ref})

func refresh() -> void:
    if lab.sim == null: _status.text = lab.error; return
    _description.text = lab.scenario.description
    for button: Button in _manual_buttons: button.disabled = _playing or _busy
    _partner.disabled = _playing or _busy
    _download_button.disabled = _playing or _busy
    _download_button.visible = _analysis.button_pressed
    _tool.visible = _analysis.button_pressed
    _inspector.visible = _analysis.button_pressed
    _action_scroll.visible = not _analysis.button_pressed
    _clear_actions()
    var view := lab.view()
    # The current question takes priority over optional topic changes. These are
    # the unchanged engine's real answers, including refusal and deferral.
    for answer: String in view.get("request",{}).get("answers",[]): _response("Request: "+answer,{"op":"answer_request","answer":answer})
    if view.has("invitation"):
        for answer: String in SocialInitiative.ANSWERS: _response(str(view.invitation.label)+" · "+answer,{"op":"answer_invitation","answer":answer})
    for choice: Dictionary in view.get("choices",[]):
        if choice.get("subjects",[]).is_empty():
            _response(str(choice.label),{"op":"act","intent":choice.intent})
        else:
            var button := _button(_actions,str(choice.label).replace("{subject}","someone"),_subjects.bind(choice))
            button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            button.alignment = HORIZONTAL_ALIGNMENT_LEFT
            button.disabled = _playing or _busy
    if not view.get("active",false) and not view.has("invitation"):
        var hint := Label.new()
        hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        hint.text = "Choose a partner and tap Talk. Step runs one scenario command. Replay runs the full measurement; tap again to pause."
        _actions.add_child(hint)
        hint.custom_minimum_size.x = 250
    var lines := PackedStringArray()
    for entry: Dictionary in lab.trace:
        if entry.op == "act" and entry.has("chosen"):
            var label: String = entry.chosen.intent
            for choice: Dictionary in entry.before.get("choices",[]):
                if choice.intent == entry.chosen.intent:
                    label = choice.label
                    for subject: Dictionary in choice.get("subjects",[]):
                        if str(subject.ref) == str(entry.chosen.subject): label = label.replace("{subject}",subject.label)
            lines.append("[color=#f3d795][b]You · action%s[/b][/color]\n%s" % [" (refused)" if not entry.ok else "",_escape(label)])
        if entry.ok and entry.op in ["answer_request","answer_invitation","end"]:
            lines.append("[color=#f3d795][b]You · action[/b][/color]\n"+_escape("End conversation" if entry.op=="end" else ("Request: " if entry.op=="answer_request" else "Approach: ")+str(entry.step.get("answer",""))))
        for line: Dictionary in entry.lines:
            if line.get("npc_to_npc",false) and lab.scenario.id != "L16": continue
            lines.append("[color=#a9dccc][b]%s[/b][/color]\n%s" % [str(line.name),_escape(str(line.text))])
    if lines.is_empty(): lines.append("[b]Conversation Laboratory[/b]\nSynthetic contestants · real v9 engine\n\nTalk freely or step through the selected scenario. Nothing here is saved to game slots or synchronized.")
    if lab.scenario.has("ui_fixture"):
        lines.append("[b]Presentation sample — not engine dialogue[/b]\n"+_escape(lab.scenario.ui_fixture))
        for sample: Dictionary in ConversationLabScenarios.presentation_samples(): lines.append("[b]Template stress · "+sample.family+"[/b]\n"+_escape(sample.text))
        var stress := _button(_actions,"UI-only long response sample · "+str(lab.scenario.ui_fixture),func() -> void: pass)
        stress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        stress.disabled = true
    var text := "\n\n".join(lines)
    if text != _rendered:
        var scroll := _transcript.get_v_scroll_bar()
        var at_bottom := not _rendered.is_empty() and scroll.value+scroll.page >= scroll.max_value-8
        var old := scroll.value
        if not _rendered.is_empty() and text.begins_with(_rendered): _transcript.append_text(text.substr(_rendered.length()))
        else: _transcript.text = text
        _rendered = text
        if is_inside_tree(): _preserve_scroll.call_deferred(at_bottom,old)
    _replay_button.text = "Pause" if _playing else "Resume" if _cursor > 0 and _cursor < lab.scenario.steps.size() else "Replay"
    _status.text = ("Automated replay" if _playing else "Interactive play")+" · "+str(lab.scenario.id)+" · day %d · step %d/%d · " % [lab.sim.day(),_cursor,lab.scenario.steps.size()]+("Conversation open" if view.get("active",false) else "Approach waiting" if view.has("invitation") else "Conversation ended" if view.has("closed") else "Ready")
    if not lab.error.is_empty(): _status.text = lab.error
    if _analysis.button_pressed: _inspect()
    _qa.merge({"scenario":lab.scenario.id,"scenario_count":scenarios.size(),"trace_count":lab.trace.size(),"transcript_lines":lab.transcript.size(),"cursor":_cursor,"playing":_playing,"busy":_busy,"ruleset":lab.sim.ruleset_version,"active":view.get("active",false),"choices":view.get("choices",[]),"analysis":_analysis.button_pressed,"saves":"none","cloud":false},true)

func _preserve_scroll(bottom: bool, old: float) -> void:
    await get_tree().process_frame
    var scroll := _transcript.get_v_scroll_bar()
    scroll.value = scroll.max_value if bottom else old

func _escape(value: String) -> String: return value.replace("[","[lb]")

func _report() -> Dictionary:
    if _report_at != lab.trace.size():
        _report_cache = lab.report()
        _report_at = lab.trace.size()
    return _report_cache

func _inspect() -> void:
    if _playing or _busy:
        _inspector.text = "Automated replay is running. Pause at a command boundary to inspect the complete report.\nCurrent tick: "+str(lab.sim.tick)+"\n"+JSON.stringify(lab.view(),"  ",true)
        return
    var data: Variant = {}
    match _tool.selected:
        0: data = {"view":lab.view(),"latest_command":lab.trace.back() if not lab.trace.is_empty() else {},"note":"Inspection includes hidden engine data. It is never shown in normal gameplay."}
        1:
            var partner: String = lab.view().get("with",lab.roles.partner)
            data = {"player_memories":SocialState.projection(lab.sim.social_state,lab.player()),"player_exchange":SocialExchange.projection(lab.sim.social_exchange,lab.player()),"partner_memories":SocialState.projection(lab.sim.social_state,partner),"partner_exchange":SocialExchange.projection(lab.sim.social_exchange,partner),"scenario_checkpoints":lab.observations}
        2: data = {"resolver_events":(lab.sim as ConversationLabSimulation).lab_events,"latest_changes":lab.trace.back().state if not lab.trace.is_empty() else {},"relationship_history":lab.trace.filter(func(e: Dictionary) -> bool: return not e.state.relationship_deltas.is_empty()).map(func(e: Dictionary) -> Dictionary: return {"step":e.index,"changes":e.state.relationship_deltas})}
        3:
            var baseline := ConversationLabBaseline.load_report(str(lab.scenario.id))
            data = {"measurement":_report().assessment,"baseline":baseline.get("assessment",{}),"comparison":ConversationLabAssessment.compare(_report().assessment,baseline.get("assessment",{})),"note":"Partial interactive sessions differ from the complete scripted baseline. Differences are not automatically improvements."}
        4: data = {"replay_hash":_report().hash,"engine_commit":ConversationLab.ENGINE_COMMIT,"harness_version":ConversationLab.HARNESS_VERSION,"script_steps":lab.scenario.steps.size(),"completed_steps":_cursor,"report":"Use Download report below for the complete event stream and definitions."}
    _inspector.text = JSON.stringify(data,"  ",true)


func _download() -> void:
    if OS.has_feature("web"):
        var text := JSON.stringify(_report(),"  ",true)
        JavaScriptBridge.eval("(()=>{let a=document.createElement('a');a.href=URL.createObjectURL(new Blob(["+JSON.stringify(text)+"],{type:'application/json'}));a.download='conversation-lab-"+str(lab.scenario.id)+".json';a.click();setTimeout(()=>URL.revokeObjectURL(a.href),1000)})()")

func _control_positions(node: Node) -> Dictionary:
    var result := {}
    if node is BaseButton and (node as Control).is_visible_in_tree():
        var control := node as Control
        var rect := control.get_global_rect()
        var center := rect.get_center()/_root.scale
        var key: String = "scenario" if node==_picker else "player" if node==_player else "partner" if node==_partner else "analysis" if node==_analysis else str(node.text)
        result[key] = {"center":[center.x,center.y],"size":[rect.size.x/_root.scale.x,rect.size.y/_root.scale.y],"disabled":node.disabled}
    for child: Node in node.get_children(): result.merge(_control_positions(child))
    return result
