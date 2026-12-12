extends SceneTree
## Production island sheet and session with a synthetic season. No fake group API.
## Geometry is logical native landscape; exported browser/device checks are separate.
var checks:=0
var failures:=0
class TouchSurface:
    extends Control
    var safe:=Rect2(0,0,956,440)
class HudSurface:
    extends RefCounted
    var touch:=TouchSurface.new()
    func refresh() -> void: pass
class Venue:
    extends RefCounted
    var local_host: LocalGameSession
    var hud:=HudSurface.new()
func check(ok: bool,label: String) -> void:
    checks+=1
    if not ok:failures+=1;printerr("FAIL: ",label)
func _initialize() -> void:run.call_deferred()
func button_named(node: Node, key: String) -> Button:
    if node is Button and node.get_meta("qa","")==key and not node.is_queued_for_deletion():return node
    for child in node.get_children():
        var found:=button_named(child,key)
        if found!=null:return found
    return null
func run() -> void:
    root.size=Vector2i(956,440)
    var cast:=SurvivorContestantCatalog.new()
    var fixture:=not cast.available
    if fixture:cast=OpeningFixture.catalog()
    var config:=OpeningFixture.config(cast)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim:=SeasonSimulation.new("a".repeat(32),"e".repeat(32),42)
    sim.configure(config,cast)
    check(sim.initialize_opening(packet,9),"opening accepted")
    var host:=LocalGameSession.new(sim,sim.player_id)
    host.enable_island_conversations()
    host.bind_physical_location("tonsai")
    sim.dynamics_observer=func(_a: String,_b: String,_l: String,_m: String)->bool:return true
    var me:=sim.contestant_for(sim.player_id)
    var mates: Array=sim.camps.tonsai.people.keys().filter(func(id: String)->bool:return id!=me)
    mates.sort()
    for id: String in mates:
        sim.camps.tonsai.interrupt(id,sim.tick)
        for other: String in sim.social_state.owners[id].edges:sim.social_state.owners[id].edges[other].scores=[900,850,500,200]
    var peer: String=mates[0]
    host.observe_talk(peer,1,true)
    check(host.submit({"id":GameStateData.new_id(),"kind":"talk.begin","actor":me,"target":peer}).ok,"ordinary 1:1 opened")
    var venue:=Venue.new();venue.local_host=host
    var panel:=IslandConversationPanel.new();panel.camp=venue
    root.add_child(panel)
    await process_frame
    var entry:=button_named(panel,"group_invites")
    check(entry!=null and entry.is_visible_in_tree(),"ordinary 1:1 exposes first-group control")
    if entry==null:quit(1);return
    entry.pressed.emit()
    await process_frame
    var invitations:=panel.session.group_invitations()
    check(not invitations.is_empty(),"eligible nearby people offered")
    var first:=button_named(panel,"group_invite:"+str(invitations[0].id))
    check(first!=null and first.is_visible_in_tree(),"named invitation accessible through sheet")
    if first==null:quit(1);return
    first.pressed.emit()
    await process_frame
    check(ConversationGroup.active(host.island_slice) and panel.group.visible,"sheet forms and renders real group")
    check(host.in_conversation(),"group participates in conversation clock policy")
    host.set_clock_mode("held")
    var before:=sim.tick
    host.step(.5)
    check(sim.tick==before,"Held group has no free-running ticks")
    for size: Vector2i in [Vector2i(956,440),Vector2i(812,375)]:
        root.size=size
        venue.hud.touch.safe=Rect2(Vector2.ZERO,Vector2(size))
        panel.refresh()
        await process_frame
        check(panel.group.visible and panel.css_safe.size.x<=size.x and panel.css_safe.size.y<=size.y,"group remains inside logical safe area "+str(size))
        check(panel.column.position.x+panel.column.size.x<=panel.css_safe.end.x+.5 and panel.column.position.y+panel.column.size.y<=panel.css_safe.end.y+.5,"group sheet fits landscape bounds "+str(size)+" actual "+str(panel.column.get_rect()))
    var session:=panel.session as ConversationIslandSession
    # A pending request from someone who has since moved must not add them.
    var waiting:=session.group_invitations()
    if not waiting.is_empty():
        var walker: String=waiting[0].id
        host.island_slice.state.group.requests.append(walker)
        sim.dynamics_observer=func(a: String,b: String,_l: String,_m: String)->bool:return a!=walker and b!=walker
        check(not session.group_answer_join(walker,true).ok and not walker in ConversationGroup.members(host.island_slice),"stale join request revalidates physical presence")
    sim.dynamics_observer=func(_a: String,_b: String,_l: String,_m: String)->bool:return true
    var more:=session.group_invitations()
    check(not more.is_empty(),"group can expand")
    if not more.is_empty():check(session.group_invite(str(more[0].id)).ok,"existing group invitation API expands membership")
    panel.refresh()
    var receipt:=GameStateData.new_id()
    var request: Dictionary={"id":receipt,"kind":"talk.group","actor":me,"target":peer,"op":"say","key":"chat","subject":"","to":""}
    host.observe_talk(peer,1,true)
    before=sim.tick
    check(host.submit(request).ok and sim.tick==before+20,"group beat charges exactly one Held slice")
    check(session.history().any(func(row: Dictionary)->bool:return row.has("group")),"ordinary History includes actual group events")
    panel.refresh()
    panel.group.reveal_all()
    var rendered:=panel.group.transcript_bbcode()
    var font:=panel.group.transcript.get_theme_font("bold_font")
    check(rendered.contains("Everyone") and not rendered.contains("→") and not rendered.contains("●"),"production group transcript uses supported address/separator glyphs")
    check(font.has_char("›".unicode_at(0)) and font.has_char("•".unicode_at(0)) and font.has_char("·".unicode_at(0)),"production transcript font covers all separator glyphs")
    var once:=host.island_slice.to_dict()
    host.observe_talk(peer,1,true)
    check(host.submit(request).ok and host.island_slice.to_dict()==once and sim.tick==before+20,"group beat replay has no duplicate effects/time")
    panel._choose("leave")
    await process_frame
    check(not ConversationGroup.active(host.island_slice) and not host.in_conversation(),"ordinary End leaves group and releases clock")
    check(not panel.group.visible,"group sheet clears after leaving")
    check(session.history().any(func(row: Dictionary)->bool:return row.has("group")),"group history remains accessible after leaving")
    panel.queue_free()
    await process_frame
    host.close_island_conversations()
    check(not sim.slice_engaged.is_valid() and not sim.slice_group_view.is_valid(),"session teardown releases group callbacks")
    venue.hud.touch.free()
    if fixture:DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("consolidation_ui_test: %d checks, %d failures"%[checks,failures])
    quit(1 if failures else 0)
