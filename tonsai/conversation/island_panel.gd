class_name IslandConversationPanel
extends "res://application/conversation_m2/play.gd"
## Reuses the approved Play Mode renderer/navigation against the live host.
var camp: Object
var compact := false
var finished := false
var _was_active := false
var chip: Button
var clock: Button
var portrait := TextureRect.new()
var _cast:=SurvivorContestantCatalog.new()
var _poll := 0.0
var _signature := ""
var css_safe := Rect2()
var _safe_insets := Vector4(10,10,10,10)
var _safe_size := Vector2.ZERO
## G2a: the group view renders in place of the 1:1 body inside the same sheet.
var group := ConversationGroupPanel.new()
var group_scroll := ScrollContainer.new()
var header_row: HBoxContainer

func _ready() -> void:
    session=ConversationIslandSession.new(camp.local_host,camp)
    super._ready()
    root.mouse_filter=Control.MOUSE_FILTER_IGNORE
    scene_picker.hide()
    person_picker.hide()
    column.get_child(0).get_child(0).hide()
    column.get_child(column.get_child_count()-1).hide()
    var header: HBoxContainer=column.get_child(0)
    header_row=header
    portrait.custom_minimum_size=Vector2(42,42)
    portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    header.add_child(portrait)
    header.move_child(portrait,0)
    clock=button(header,"Relaxed",_cycle_clock,"clock","pill")
    button(header,"Minimize",func() -> void:compact=true;refresh(),"minimize","pill")
    chip=button(root,"Conversation",func() -> void:compact=false;refresh(),"expand","pill")
    current.add_theme_font_size_override("normal_font_size",22)
    group.source=session
    group.visible=false
    group_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
    group_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    group_scroll.visible=false
    column.add_child(group_scroll)
    column.move_child(group_scroll,body.get_index()+1)
    group_scroll.add_child(group)
    group.acted.connect(refresh)
    group.clock_pressed.connect(_cycle_clock)
    group.history_pressed.connect(_show_history)
    group.minimize_pressed.connect(func() -> void:compact=true;refresh())
    group.end_pressed.connect(func() -> void:_choose("leave"))
    refresh()

func _start(_id: String) -> void:
    pass

func is_open() -> bool:
    return finished or session.slice.active() or group.signature()!="" or not camp.local_host.conversation_view().get("invitation",{}).is_empty()

func _choose(key: String,subject := "") -> void:
    if finished:
        finished=false
        compact=false
        page={"kind":"home"}
        navigation.clear()
        refresh()
        camp.hud.refresh()
        return
    if key=="leave" and group.signature()!="":
        group.reveal_all()
        group.leave()
        return
    super._choose(key,subject)

func _invite_group(id: String) -> void:
    var result: Dictionary=session.group_invite(id)
    status.text="They'd rather not join right now." if result.get("reason","")=="declined" else "They aren't available to join right now." if not result.ok else ""
    if result.ok or result.get("reason","")=="declined":
        page={"kind":"home"}
        navigation.clear()
        finished=false
    refresh()

func _cycle_clock() -> void:
    var modes: Array=camp.local_host.clock_modes()
    var mode: String=modes[(modes.find(camp.local_host.clock_mode())+1)%modes.size()]
    if camp.local_host.set_clock_mode(mode):camp.remember_preference("conversation_clock",mode)
    refresh()

func refresh() -> void:
    if not is_instance_valid(camp) or chip==null:return
    if camp.local_host.paused:
        root.hide()
        return
    var active:=session.slice.active()
    if active:session.selected=str(session.slice.state.live.npc);finished=false
    elif _was_active and not session.slice.state.archive.is_empty():finished=session.slice.state.archive.back().reason=="natural_close"
    _was_active=active
    var opened:=is_open()
    root.visible=opened
    if not opened:
        compact=false
        page={"kind":"home"}
        navigation.clear()
        return
    super.refresh()
    scene_picker.hide();person_picker.hide()
    if active and page.kind=="home" and not session.group_invitations().is_empty():
        button(options,"Ask someone to join",func() -> void:_navigate({"kind":"group_invites","offset":0}),"group_invites")
    elif active and page.kind=="group_invites":
        _clear()
        topic.text="Ask someone nearby to join"
        var invites: Array=session.group_invitations()
        var offset:=mini(int(page.get("offset",0)),maxi(0,invites.size()-1))
        for invite: Dictionary in invites.slice(offset,offset+4):
            button(options,"Ask "+str(invite.name)+" to join",_invite_group.bind(str(invite.id)),"group_invite:"+str(invite.id))
        if offset+4<invites.size():button(options,"More people",func() -> void:page.offset=offset+4;refresh(),"group_invites_more")
        if invites.is_empty():status.text="Nobody nearby is available to join right now."
        more_button.hide()
        back_button.show()
    if finished:
        _clear()
        topic.text="Conversation ended. You can review History or return to camp."
        more_button.hide();back_button.hide()
        end_button.show();end_button.text="Back to camp"
    else:end_button.text="End"
    column.visible=not compact
    chip.visible=compact
    clock.text=camp.local_host.clock_mode().capitalize()
    var id: String=session.selected if finished else str(session.slice.state.live.npc) if active else str(camp.local_host.conversation_view().get("invitation",{}).get("from",""))
    var entry:=_cast.get_by_id(int(id))
    var path: String=entry.get("portrait_path","")
    if not path.is_empty() and ResourceLoader.exists(path):portrait.texture=load(path) as Texture2D
    else:portrait.texture=null
    chip.text="Conversation · "+session.slice.name_of(id)
    group.clock_mode=camp.local_host.clock_mode()
    var grouped: bool=not finished and page.kind!="history" and group.refresh()
    group.visible=grouped
    group_scroll.visible=grouped
    header_row.visible=not grouped
    context.visible=not grouped
    if grouped:
        body.visible=false
        chip.text="Conversation · "+group.summary()
    _layout()

func _layout() -> void:
    if not is_instance_valid(camp) or chip==null:return
    var viewport:=get_viewport().get_visible_rect().size
    var css:=viewport
    if OS.has_feature("web"):
        var window:=JavaScriptBridge.get_interface("window")
        css=Vector2(float(window.innerWidth),float(window.innerHeight))
    root.scale=viewport/css
    root.size=css
    var safe: Rect2=camp.hud.touch.safe
    safe=Rect2(safe.position/root.scale,safe.size/root.scale).grow(-10)
    if OS.has_feature("web"):
        if css!=_safe_size:
            _safe_size=css
            var values: Variant=JSON.parse_string(str(JavaScriptBridge.eval("(()=>{let e=document.createElement('div');e.style.cssText='position:fixed;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';document.body.append(e);let s=getComputedStyle(e),r=[s.paddingLeft,s.paddingTop,s.paddingRight,s.paddingBottom].map(parseFloat);e.remove();return JSON.stringify(r)})()")))
            if values is Array and values.size()==4:_safe_insets=Vector4(maxf(10,values[0]),maxf(10,values[1]),maxf(10,values[2]),maxf(10,values[3]))
        safe=Rect2(Vector2.ZERO,css)
        var visual: JavaScriptObject=JavaScriptBridge.get_interface("window").visualViewport
        if visual!=null:safe=safe.intersection(Rect2(float(visual.offsetLeft),float(visual.offsetTop),float(visual.width),float(visual.height)))
    var inset_rect:=Rect2(Vector2(_safe_insets.x,_safe_insets.y),css-Vector2(_safe_insets.x+_safe_insets.z,_safe_insets.y+_safe_insets.w))
    safe=safe.intersection(inset_rect)
    css_safe=safe
    if OS.has_feature("web"):
        var physical:=Rect2(safe.position*root.scale,safe.size*root.scale)
        if camp.hud.touch.safe!=physical:
            camp.hud.touch.cancel()
            camp.hud.touch.safe=physical
            camp.hud.touch.stick_center=camp.hud.touch.home()
            camp.hud.touch.queue_redraw()
            camp.hud._layout()
    var width:=minf(safe.size.x, maxf(560,safe.size.x*.66))
    if page.kind=="history":width=safe.size.x
    column.position=Vector2(safe.end.x-width,maxf(safe.position.y+70,80))
    # Leave an uncovered lower strip where the camera thumb can acquire its
    # gesture while the conversation stays readable and the movement thumb lives.
    column.size=Vector2(width,maxf(column.get_combined_minimum_size().y,safe.end.y-column.position.y-(20 if group.visible else 55)))
    var background: ColorRect=root.get_child(0)
    background.set_anchors_preset(Control.PRESET_TOP_LEFT)
    background.position=column.position-Vector2(6,0)
    background.size=column.size+Vector2(12,6)
    background.color=Color("152722f2")
    background.visible=not compact
    chip.position=Vector2(safe.end.x-230,safe.position.y+75)
    chip.size=Vector2(230,48)

func _input(event: InputEvent) -> void:
    if not root.visible or group_scroll.visible:return
    if event is InputEventScreenTouch and event.pressed and not scroll.get_global_rect().has_point(event.position):return
    super._input(event)

func _process(delta: float) -> void:
    _layout()
    _poll+=delta
    if _poll<.2:return
    _poll=0
    var card: Dictionary={} if session.slice.active() else camp.local_host.conversation_view().get("invitation",{})
    var signature:=JSON.stringify([camp.local_host.paused,session.slice.state.archive.size(),session.slice.state.live.get("id",0),session.slice.state.live.get("beats",0),card,session.group_invitations() if session.slice.active() else [],session.slice.private_enough() if session.slice.active() else false,group.signature()])
    if signature!=_signature:
        _signature=signature
        refresh()
    if _review:
        var data: Dictionary={"build_sha":ProjectSettings.get_setting("marooning_build/implementation_sha",""),"ruleset":10,"active":session.slice.active(),"tick":session.simulation().tick,"player":{"position":[camp.player.position.x,camp.player.position.y,camp.player.position.z],"heading":camp.player.rendered_yaw(),"swimming":camp.player.swimming()},"participants":camp.inhabitants.map(func(npc)->Dictionary:return {"id":npc.contestant,"position":[npc.position.x,npc.position.y,npc.position.z],"available":SocialInitiative.available(session.simulation(),npc.contestant)}),"controls":_controls(root),"selection":session.slice.selection() if session.slice.active() else {},"history":session.history(),"continuation_hash":JSON.stringify(ConversationLab.canonical(session.slice.state.group if ConversationGroup.active(session.slice) else session.slice.state.live),"",true).sha256_text(),"group":session.group_view(),"bounds":_css_rect(group_scroll if group.visible else scroll),"dialogue":{"text":current.text,"bounds":_css_rect(current),"scroll":current.get_v_scroll_bar().value,"maximum":current.get_v_scroll_bar().max_value-current.get_v_scroll_bar().page},"history_scroll":{"value":history.get_v_scroll_bar().value,"maximum":history.get_v_scroll_bar().max_value-history.get_v_scroll_bar().page},"page":page.kind,"compact":compact,"finished":finished,"cloud":false,"season_store":ConversationIslandSave.ROOT,"layout_overflow":column.get_combined_minimum_size().y>column.size.y+.5,"gaps":session.slice.gaps}
        JavaScriptBridge.get_interface("window").conversationIsland=JSON.stringify(data)

func _exit_tree() -> void:
    session.close()
    if OS.has_feature("web") and _review:JavaScriptBridge.get_interface("window").conversationIsland=null
