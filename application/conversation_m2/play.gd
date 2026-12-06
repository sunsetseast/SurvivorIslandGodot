extends CanvasLayer
## M2 Play Mode. All semantic eligibility/order/wording comes from selection.
## Categories, Back, subject navigation and History are presentation-only.
const SETTING := "survivor_phase5e_lab/conversation_slice"
var session := ConversationSliceSession.new()
var root := Control.new()
var column := VBoxContainer.new()
var right := VBoxContainer.new()
var options := VBoxContainer.new()
var scroll := ScrollContainer.new()
var current := RichTextLabel.new()
var speaker := Label.new()
var context := Label.new()
var status := Label.new()
var scene_picker := ConversationLabPicker.new()
var person_picker := ConversationLabPicker.new()
var history_button: Button
var end_button: Button
var more_button: Button
var back_button: Button
var save_button: Button
var load_button: Button
var history := RichTextLabel.new()
var body := HBoxContainer.new()
var topic := Label.new()
var chosen := Label.new()
var navigation: Array = []
var page := {"kind":"home"}
var busy := false
var _review := false
var _last_size := Vector2.ZERO
var _buttons: Dictionary = {}
var _touch := -1
var _motion := Vector2.ZERO
var _dragged := false
var _styles := M2ConversationStyle

func _ready() -> void:
    layer = 12
    _review = OS.has_feature("web") and bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('review')"))
    add_child(root)
    root.theme = Theme.new()
    root.theme.default_font = _styles.body_font()
    root.theme.default_font_size = 18
    root.theme.set_stylebox("normal","Button",_styles.parchment_row())
    for color: String in ["font_color","font_hover_color","font_pressed_color"]: root.theme.set_color(color,"Button",IslandTheme.INK)
    var background := ColorRect.new()
    background.color = Color("152722")
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(background)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(column)
    column.add_theme_constant_override("separation",8)
    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation",6)
    column.add_child(header)
    var title := Label.new()
    title.text = "ISLAND CONVERSATIONS"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _styles.style_label(title,16,_styles.PARCHMENT)
    header.add_child(title)
    for label: String in ["First meeting","Trust & impressions","A cautious partner","Trusting each other","Why you're here","Early game","Independent competitors"]: scene_picker.add_item(label)
    scene_picker.custom_minimum_size = Vector2(185,44)
    scene_picker.clip_text = true
    scene_picker.pressed.connect(_scene_menu)
    scene_picker.item_selected.connect(func(index: int) -> void: _start(["A","B1","B3","B4","C","D","E"][index]))
    _styles.style_button(scene_picker,"pill",16)
    header.add_child(scene_picker)
    person_picker.custom_minimum_size = Vector2(90,44)
    person_picker.pressed.connect(_person_menu)
    person_picker.item_selected.connect(func(_index: int) -> void:
        session.approach(str(person_picker.get_item_metadata(person_picker.selected)))
        refresh())
    _styles.style_button(person_picker,"pill",16)
    header.add_child(person_picker)
    history_button = button(header,"History",_show_history,"history","pill")
    end_button = button(header,"End",func() -> void: _choose("leave"),"end","pill")
    _styles.style_label(context,14,_styles.CHIP_TEXT)
    column.add_child(context)
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation",12)
    column.add_child(body)
    var card := PanelContainer.new()
    card.add_theme_stylebox_override("panel",_styles.inset())
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card.size_flags_stretch_ratio = 1.0
    body.add_child(card)
    var left := VBoxContainer.new()
    card.add_child(left)
    _styles.style_label(speaker,20,_styles.NAME_INK)
    left.add_child(speaker)
    current.size_flags_vertical = Control.SIZE_EXPAND_FILL
    current.add_theme_color_override("default_color",IslandTheme.INK)
    current.add_theme_font_size_override("normal_font_size",24)
    current.add_theme_constant_override("line_separation",5)
    current.gui_input.connect(func(event: InputEvent) -> void:
        if event is InputEventScreenDrag:
            current.get_v_scroll_bar().value -= event.relative.y/root.scale.y
            current.accept_event())
    left.add_child(current)
    chosen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _styles.style_label(chosen,15,_styles.MINE_INK)
    left.add_child(chosen)
    right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right.size_flags_stretch_ratio = 1.15
    body.add_child(right)
    topic.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _styles.style_label(topic,15,_styles.CHIP_TEXT)
    right.add_child(topic)
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    right.add_child(scroll)
    options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    options.add_theme_constant_override("separation",6)
    scroll.add_child(options)
    var navigation_row := HBoxContainer.new()
    right.add_child(navigation_row)
    back_button = button(navigation_row,"Back",_back,"back","pill")
    more_button = button(navigation_row,"More topics",func() -> void: _navigate({"kind":"categories"}),"topics","pill")
    history.size_flags_vertical = Control.SIZE_EXPAND_FILL
    history.add_theme_font_size_override("normal_font_size",20)
    history.add_theme_color_override("default_color",_styles.PARCHMENT)
    history.gui_input.connect(func(event: InputEvent) -> void:
        if event is InputEventScreenDrag:
            history.get_v_scroll_bar().value -= event.relative.y/root.scale.y
            history.accept_event())
    column.add_child(history)
    var footer := HBoxContainer.new()
    column.add_child(footer)
    status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _styles.style_label(status,13,_styles.CHIP_TEXT)
    footer.add_child(status)
    save_button = button(footer,"Keep scene",_save,"save","pill")
    load_button = button(footer,"Continue",_load,"load","pill")
    _start("A")

func button(parent: Control,label: String,action: Callable,key: String,kind := "parchment") -> Button:
    var item := Button.new()
    item.text = label
    item.set_meta("qa",key)
    item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    item.alignment = HORIZONTAL_ALIGNMENT_LEFT if parent==options else HORIZONTAL_ALIGNMENT_CENTER
    _styles.style_button(item,kind,18 if parent==options else 15)
    item.pressed.connect(func() -> void:
        if busy or parent==options and _dragged: return
        action.call())
    parent.add_child(item)
    return item

func _start(id: String) -> void:
    session.start(id)
    navigation.clear()
    page = {"kind":"home"}
    _populate_people()
    status.text = "Choose what you want to say. Nobody answers for you."
    refresh()

func _populate_people() -> void:
    person_picker.clear()
    for role: String in session.role_ids():
        var actor: String = session.role_ids()[role]
        if role=="player" or session.simulation().roster[actor].tribe!=session.simulation().roster[session.lab.player()].tribe: continue
        person_picker.add_item(session.slice.name_of(actor))
        person_picker.set_item_metadata(person_picker.item_count-1,role)
        if role==session.selected: person_picker.select(person_picker.item_count-1)

func _scene_menu() -> void:
    if busy:return
    if session.slice.active():
        status.text = "End this conversation before starting another scene."
        return
    scene_picker.show_choices(root,column.get_rect(),"Choose a conversation scene")
    _style_picker(scene_picker)

func _person_menu() -> void:
    if busy or session.slice.active(): return
    person_picker.show_choices(root,column.get_rect(),"Who would you like to talk with?")
    _style_picker(person_picker)

func _style_picker(picker: ConversationLabPicker) -> void:
    for row: Button in picker._rows: _styles.style_button(row,"parchment",18)
    picker._overlay.get_child(0).color = Color("152722")

func _clear() -> void:
    for child: Node in options.get_children(): options.remove_child(child); child.queue_free()
    scroll.scroll_vertical = 0

func _navigate(next: Dictionary) -> void:
    navigation.append(page.duplicate(true))
    page = next
    refresh()

func _back() -> void:
    if page.kind=="history":
        page = navigation.pop_back() if not navigation.is_empty() else {"kind":"home"}
    else: page = navigation.pop_back() if not navigation.is_empty() else {"kind":"home"}
    refresh()

func _show_history() -> void:
    if page.kind=="history": _back()
    else: _navigate({"kind":"history"})

func _option(option: Dictionary) -> void:
    button(options,str(option.label),func() -> void:
        if option.has("picker") and str(option.subject).is_empty(): _navigate({"kind":"subject","option":option})
        else: _choose(str(option.key),str(option.subject)),"option:"+str(option.key))

func _choose(key: String,subject := "") -> void:
    var result := session.choose(key,subject)
    if not result.ok: status.text = "That isn't available right now. Try another thought."
    else:
        status.text = "Conversation ended. You can return to it later." if result.get("event",{}).has("closed") else ""
        page={"kind":"home"}
        navigation.clear()
    refresh()

func refresh() -> void:
    var sim := session.simulation()
    var active := session.slice.active()
    var selection := session.slice.selection() if active else {}
    var rows := session.history()
    var line := {}
    var selected_id: String=str(session.slice.state.live.npc) if active else session.role_ids().get(session.selected,session.selected)
    for row: Dictionary in rows:
        if row.npc and row.speaker==selected_id: line=row
    speaker.text = session.slice.name_of(str(session.slice.state.live.npc)) if active else session.slice.name_of(session.role_ids().get(session.selected,session.selected))
    if line.is_empty() and not active: speaker.text="AT CAMP"
    var latest := str(line.get("text","Choose who you would like to talk with. Earlier conversations stay in your history when you return."))
    if active:
        var turn: PackedStringArray=[]
        var live_rows: Array=session.slice.state.live.history
        for index in range(live_rows.size()-1,-1,-1):
            var row: Dictionary=live_rows[index]
            if not row.npc or row.speaker!=selected_id:break
            turn.insert(0,str(row.text))
        if not turn.is_empty():latest="\n\n".join(turn)
    if current.text!=latest:
        current.text=latest
        current.get_v_scroll_bar().value=0
    chosen.text = ""
    if active:
        for row: Dictionary in selection.history:
            if not row.npc: chosen.text = "You: “"+str(row.text)+"”"
    var calendar := LivingCampRules.calendar(sim.calendar_seconds)
    context.text = "Day %d · %s · %s" % [sim.day(),"Camp", "A quiet conversation" if active and session.slice.private_enough() else "Other people are nearby" if active else "Life at camp continues between conversations"]
    end_button.visible = active
    for index in person_picker.item_count:
        if person_picker.get_item_metadata(index)==session.selected:person_picker.select(index);break
    person_picker.disabled = active or busy
    scene_picker.disabled = active or busy
    save_button.disabled = busy
    load_button.disabled = busy
    body.visible = page.kind!="history"
    history.visible = page.kind=="history"
    history_button.text="Back" if history.visible else "History"
    if history.visible:
        var text := PackedStringArray()
        for row: Dictionary in rows: text.append("%s · Day %d\n%s" % [row.name,int(row.day),row.text])
        var expanded_text := "\n\n".join(text)
        if history.text!=expanded_text: history.text=expanded_text
    _clear()
    topic.text = "What would you like to say?" if active else "Take a moment"
    back_button.visible = page.kind!="home"
    more_button.visible = active and page.kind=="home" and not selection.categories.is_empty()
    if page.kind=="history": return
    if not active:
        var invitation: Dictionary = sim.conversation_view(sim.player_id).get("invitation",{})
        if not invitation.is_empty():
            speaker.text = session.slice.name_of(invitation.from)
            current.text = str(invitation.label)
            for answer: String in ["accept","decline","defer"]:
                var label: String = {"accept":"Of course. What's on your mind?","decline":"Not right now, sorry.","defer":"Can we talk a little later?"}[answer]
                button(options,label,func() -> void:
                    var result:=session.answer_invitation(answer)
                    status.text="They’ll catch you another time." if result.ok and answer!="accept" else "" if result.ok else "That invitation is no longer available."
                    refresh(),"invite:"+answer)
        else:
            button(options,"Talk with "+speaker.text,func() -> void:
                var result := session.begin()
                status.text = "They're busy at the moment. Give them a little time." if not result.ok else ""
                refresh(),"begin")
            button(options,"Could we talk somewhere quieter?",func() -> void:
                var result:=session.begin(true)
                status.text="They'd rather stay near camp for now." if result.get("reason","")=="declined_privacy" else "They're busy at the moment. Give them a little time." if not result.ok else ""
                refresh(),"private_begin")
            button(options,"Spend a little time at camp",_later.bind(64),"later")
            button(options,"Return tomorrow",_later.bind(2880),"tomorrow")
            button(options,"Come back next week",_later.bind(2880*7),"week")
        return
    match str(page.kind):
        "home":
            for option: Dictionary in selection.primary: _option(option)
        "categories":
            topic.text = "Choose a topic"
            for category: Dictionary in selection.categories:
                button(options,str(category.label),_navigate.bind({"kind":"category","category":category}),"category:"+str(category.id))
            for free: Dictionary in selection.free:
                if free.key!="leave": _option(free)
        "category":
            topic.text = str(page.category.label)
            for group: Dictionary in page.category.groups:
                if group.options.size()==1: _option(group.options[0])
                else: button(options,str(group.label),_navigate.bind({"kind":"group","group":group}),"group:"+str(group.id))
        "group":
            topic.text = str(page.group.label)
            for option: Dictionary in page.group.options: _option(option)
        "subject":
            topic.text = "Who do you mean?"
            for ref: Dictionary in page.option.picker.refs:
                button(options,str(ref.label),_choose.bind(str(page.option.key),str(ref.ref)),"subject:"+str(ref.ref))
    if page.kind=="home" and session.slice.state.live.topic.has("subject"):
        var option := {}
        var available: Array=selection.primary.duplicate()
        for category: Dictionary in selection.categories:
            for group: Dictionary in category.groups:available.append_array(group.options)
        # A bound answer needs no repeated picker. A deliberate topic change
        # uses an actually offered question and may choose another tribemate.
        for candidate: Dictionary in available:
            if candidate.move=="ask_about_person" and candidate.has("picker"):option=candidate;break
        if not option.is_empty(): button(options,"Ask about someone else",_navigate.bind({"kind":"subject","option":option}),"change_person","pill")

func _later(ticks: int) -> void:
    if busy: return
    busy = true
    refresh()
    session.simulation().gathering_state.positions[session.lab.player()]=CampGathering.STOCKPILE.duplicate()
    for i in range(0,ticks,16):
        session.later(mini(16,ticks-i))
        if ticks<2880*7 and not session.simulation().conversation_view(session.simulation().player_id).get("invitation",{}).is_empty(): break
        status.text = "Time passes at camp…"
        await get_tree().process_frame
    busy = false
    status.text="Someone wants to talk." if not session.simulation().conversation_view(session.simulation().player_id).get("invitation",{}).is_empty() else "You’re back at camp. Choose who you’d like to visit."
    refresh()

## M3: kept scenes go to the generation-safe season store (user://, which
## Godot Web keeps in IndexedDB). A published M2 slot is read, never rewritten.
var _recovery_offer := 0

func _save() -> void:
    if busy:return
    busy=true
    status.text="Keeping conversation…"
    refresh()
    var written := ConversationSeasonStore.write(ConversationSliceSave.encode(session))
    if written.ok and OS.has_feature("web"):
        JavaScriptBridge.eval("window.m3FlushResult='pending';Promise.resolve().then(()=>{if(!window.survivorM3Flush)throw Error('Durable save bridge unavailable');return window.survivorM3Flush()}).then(()=>window.m3FlushResult='ok').catch(()=>window.m3FlushResult='failed')")
        while str(JavaScriptBridge.eval("window.m3FlushResult"))=="pending":await get_tree().process_frame
        written.ok=str(JavaScriptBridge.eval("window.m3FlushResult"))=="ok"
        if not written.ok:written["reason"]="IndexedDB synchronization failed"
    busy=false
    status.text = "Conversation and its history kept on this device." if written.ok else "The conversation could not be kept (%s)." % str(written.reason)
    refresh()

func _load() -> void:
    var raw := ""
    if _recovery_offer > 0:
        raw = str(ConversationSeasonStore.recover(_recovery_offer).get("raw", ""))
        _recovery_offer = 0
    else:
        var stored := ConversationSeasonStore.load()
        if stored.ok: raw = stored.raw
        elif stored.reason == "none": raw = ConversationSliceSave.load_slot()
        else:
            var usable: Array = stored.recovery.filter(func(r: Dictionary) -> bool: return r.state != "damaged")
            if usable.is_empty(): status.text = "The kept conversation is damaged (%s) and no earlier copy is intact. Nothing was loaded." % str(stored.reason); return
            _recovery_offer = int(usable[0].gen)
            status.text = "The latest kept conversation is damaged (%s). Tap Continue again to restore the earlier kept copy." % str(stored.reason)
            return
    var result := ConversationSliceSave.decode(raw)
    if not result.ok: status.text="There isn't a valid saved conversation here.";return
    session.close()
    session = result.session
    _populate_people()
    scene_picker.select(["A","B1","B3","B4","C","D","E"].find(session.demo))
    navigation.clear()
    page={"kind":"home"}
    status.text="Welcome back. The conversation is where you left it."
    refresh()

func _input(event: InputEvent) -> void:
    if not scene_picker.menu_info().is_empty() or not person_picker.menu_info().is_empty(): return
    if event is InputEventScreenTouch:
        if event.pressed:
            _touch = event.index if scroll.is_visible_in_tree() and scroll.get_global_rect().has_point(event.position) else -1
            _motion=Vector2.ZERO
            _dragged=false
        elif event.index==_touch: _touch=-1
    elif event is InputEventScreenDrag and event.index==_touch:
        var delta: Vector2 = event.relative/root.scale
        _motion+=delta
        if _motion.length()>=8:_dragged=true
        if _dragged: scroll.get_v_scroll_bar().value-=delta.y;get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
    _layout()
    if _review:
        var selection := session.slice.selection() if session.slice.active() else {}
        var rect := scroll.get_global_rect()
        var data := {"build_sha":ProjectSettings.get_setting("marooning_build/implementation_sha",""),"ruleset":10,"active":session.slice.active(),"demo":session.demo,"tick":session.simulation().tick,"busy":busy,"save_status":status.text,"page":page.kind,"selection":selection,"roles":session.role_ids(),"controls":_controls(root),"bounds":[rect.position.x/root.scale.x,rect.position.y/root.scale.y,rect.size.x/root.scale.x,rect.size.y/root.scale.y],"history":session.history(),"dialogue":{"text":current.text,"bounds":_css_rect(current),"scroll":current.get_v_scroll_bar().value,"maximum":current.get_v_scroll_bar().max_value-current.get_v_scroll_bar().page},"history_scroll":{"value":history.get_v_scroll_bar().value,"maximum":history.get_v_scroll_bar().max_value-history.get_v_scroll_bar().page},"gaps":session.slice.gaps,"save_namespace":ConversationSliceSave.SLOT,"season_store":ConversationSeasonStore.ROOT,"cloud":false,"layout_overflow":column.get_combined_minimum_size().y>column.size.y+.5,"menu":scene_picker.menu_info() if not scene_picker.menu_info().is_empty() else person_picker.menu_info(),"state_hash":JSON.stringify(ConversationLab.canonical({"engine":session.simulation().snapshot(),"slice":session.slice.to_dict()}),"",true).sha256_text()}
        JavaScriptBridge.get_interface("window").conversationM2=JSON.stringify(data)

func _css_rect(control: Control) -> Array:
    var rect:=control.get_global_rect()
    return [rect.position.x/root.scale.x,rect.position.y/root.scale.y,rect.size.x/root.scale.x,rect.size.y/root.scale.y]

func _controls(node: Node) -> Dictionary:
    var result := {}
    if node is BaseButton and node.is_visible_in_tree():
        var rect: Rect2=node.get_global_rect()
        var center:=rect.get_center()/root.scale
        var key:=str(node.get_meta("qa",node.text))
        if node==scene_picker:key="scenes"
        if node==person_picker:key="people"
        result[key]={"center":[center.x,center.y],"size":[rect.size.x/root.scale.x,rect.size.y/root.scale.y],"disabled":node.disabled,"label":node.text}
    for child: Node in node.get_children():result.merge(_controls(child))
    return result

func _layout() -> void:
    var size:=get_viewport().get_visible_rect().size
    var css:=size
    if OS.has_feature("web"):
        var window:=JavaScriptBridge.get_interface("window")
        css=Vector2(float(window.innerWidth),float(window.innerHeight))
    root.scale=size/css
    if css==_last_size:return
    _last_size=css
    root.size=css
    var insets:=Vector4(12,8,12,8)
    if OS.has_feature("web"):
        var values: Variant=JSON.parse_string(str(JavaScriptBridge.eval("(()=>{let e=document.createElement('div');e.style.cssText='position:fixed;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';document.body.append(e);let s=getComputedStyle(e),r=[s.paddingLeft,s.paddingTop,s.paddingRight,s.paddingBottom].map(parseFloat);e.remove();return JSON.stringify(r)})()")))
        if values is Array and values.size()==4:insets=Vector4(maxf(12,values[0]),maxf(8,values[1]),maxf(12,values[2]),maxf(8,values[3]))
    column.position=Vector2(insets.x,insets.y)
    column.size=css-Vector2(insets.x+insets.z,insets.y+insets.w)
    scene_picker.resize_choices(column.get_rect())
    person_picker.resize_choices(column.get_rect())

func _exit_tree() -> void:
    session.close()
