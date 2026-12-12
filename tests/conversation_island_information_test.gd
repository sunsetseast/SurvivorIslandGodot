extends SceneTree
## Controlled physical fixture, NOT an autonomous scheduling claim. No memory or
## personality is seeded: the source actually sees a real player conversation.
var failures:=0
var checks:=0
func check(ok: bool,label: String) -> void:
    checks+=1
    if not ok:failures+=1;printerr("FAIL: ",label)
func _initialize() -> void:call_deferred("run")
func run() -> void:
    var cast:=SurvivorContestantCatalog.new()
    var fixture:=not cast.available
    if fixture:cast=OpeningFixture.catalog()
    var config:=OpeningFixture.config(cast)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim:=SeasonSimulation.new("a".repeat(32),"8".repeat(32),42)
    sim.configure(config,cast);sim.initialize_opening(packet,9)
    var host:=LocalGameSession.new(sim,sim.player_id)
    host.enable_island_conversations()
    var camp: TonsaiCamp=load("res://tonsai/camp.tscn").instantiate()
    camp.session=host;root.add_child(camp)
    # Settle physical/navigation presentation at the initial simulation instant.
    for i in 20:await physics_frame
    var peer: TonsaiNpc=camp.inhabitants[0]
    var source: TonsaiNpc
    for npc: TonsaiNpc in camp.inhabitants:
        if npc==peer or not SocialInitiative.available(sim,npc.contestant):continue
        var p:=ConversationObjectives.profile(sim,npc.contestant)
        if int(p.guard)<6 or int(p.candor)>=ConversationObjectives.CANDID_OPEN:source=npc;break
    check(source!=null,"actual cast has an available willing reporter for controlled coverage")
    if source==null:quit(1);return
    var recipient: TonsaiNpc
    for npc: TonsaiNpc in camp.inhabitants:
        if npc!=peer and npc!=source and SocialInitiative.available(sim,npc.contestant):recipient=npc;break
    check(recipient!=null,"actual available recipient")
    if recipient==null:quit(1);return
    camp.player.position=camp.site.ground(-7,-26)+Vector3.UP*.14
    peer.position=camp.player.position+Vector3(.8,0,0)
    source.position=camp.player.position+Vector3(0,0,-4)
    recipient.position=source.position+Vector3(-1,0,0)
    source.set_heading(0);recipient.set_heading(PI/2)
    check(camp.begin_talk(),"real observed player/NPC interaction starts")
    camp.island_panel._choose("introduce_self")
    host.island_slice.observe_owned_sightings(source.contestant)
    var evidence:=ConversationMemory.recall(host.island_slice.state.memory,source.contestant,{"kinds":["observation"]},sim.day())
    check(not evidence.is_empty(),"actual visual interaction ingested as owner-specific firsthand knowledge")
    if evidence.is_empty():quit(1);return
    check(not sim._audience(sim.contestant_for(sim.player_id),peer.contestant).has(source.contestant),"visible pair is not falsely described as overheard content")
    camp.end_talk()
    source.set_heading(-PI/2);recipient.set_heading(PI/2)
    var store:=ConversationObjectives.ensure(host.island_slice.state)
    store.seq=int(store.seq)+1
    var row: Dictionary={"id":int(store.seq),"owner":source.contestant,"type":"share_information","recipient":recipient.contestant,"status":"open","evidence":[int(evidence[0].id)],"motive":"share_news","agenda":"check_in","score":400,"created_day":sim.day(),"updated_tick":sim.tick,"note":"controlled physical coverage"}
    store.rows[source.contestant]=[row]
    sim.social_exchange.intentions[source.contestant]=ConversationObjectives.intention(host.island_slice.state,sim,row)
    check(sim._intention_try(source.contestant),"real live NPC exchange adapter resolves at physical presence")
    var learned:=ConversationMemory.recall(host.island_slice.state.memory,recipient.contestant,{"kinds":["observation"]},sim.day()).filter(func(r: Dictionary)->bool:return r.channel=="told" and r.source==source.contestant)
    check(not learned.is_empty(),"grounded information actually transferred")
    if not learned.is_empty():
        check(learned[0].chain==[source.contestant] and int(learned[0].confidence)<=600,"secondhand source/chain/uncertainty retained")
        check(learned[0].prop.args==evidence[0].prop.args,"selected evidence and reported subject stay consistent")
    var before:=host.island_slice.to_dict()
    var social:=sim.social_state.duplicate(true)
    host.island_slice.npc_exchange(source.contestant,recipient.contestant,row)
    check(host.island_slice.to_dict()==before and sim.social_state==social,"NPC retry has no duplicate memory/relationship effects")
    var provider:=ConversationIslandSave.new(LocalDataStore.new("m5-information-fixture"),cast)
    var restored:=provider.restore(ConversationIslandSave.encode(sim,host.island_slice))
    check(restored.ok and restored.session.island_slice.to_dict()==before,"full season save retains transferred information and objectives")
    if restored.ok:restored.session.close_island_conversations()
    root.remove_child(camp);camp.queue_free();host.close_island_conversations()
    await physics_frame
    if fixture:DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("conversation_island_information_test: ",checks," checks, ",failures," failures; controlled physical fixture")
    quit(1 if failures else 0)
