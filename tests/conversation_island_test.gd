extends SceneTree
## M5 production session/save adapter checks; actual staged catalog when present.
var failures:=0
var checks:=0
func check(ok: bool,label: String) -> void:
    checks+=1
    if not ok:failures+=1;printerr("FAIL: ",label)
func _init() -> void:
    call_deferred("run")
func run() -> void:
    var cast:=SurvivorContestantCatalog.new()
    var fixture:=not cast.available
    if fixture:cast=OpeningFixture.catalog()
    var config:=OpeningFixture.config(cast)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim:=SeasonSimulation.new("a".repeat(32),"e".repeat(32),42)
    sim.configure(config,cast)
    check(sim.initialize_opening(packet,9),"actual configurable opening accepted")
    var legacy:=LocalGameSession.new(sim,sim.player_id)
    check(legacy.island_slice==null and not sim.slice_command.is_valid(),"normal session has no v10 adapter")
    legacy.enable_island_conversations()
    var host:=legacy
    check(host.island_slice.sim==sim,"one authoritative simulation")
    check(host.island_slice.state.memory.ledger.is_empty(),"new live season has no fabricated memories")
    for id: String in sim.roster:check(sim.gameplay_styles[id]==cast.get_by_id(int(id)).style,"actual catalog gameplay style")
    var me:=sim.contestant_for(sim.player_id)
    var peer: String=sim.camps.tonsai.people.keys().filter(func(id: String)->bool:return id!=me)[0]
    # Explicit deterministic proximity fixture, not the natural scheduling proof.
    host.bind_physical_location("tonsai")
    sim.camps.tonsai.interrupt(peer,sim.tick)
    sim.dynamics_observer=func(_a: String,_b: String,_l: String,_m: String)->bool:return true
    sim.dynamics_observer=func(_a: String,_b: String,_l: String,mode: String)->bool:return mode=="hearing"
    check(not sim._audience(me,peer).is_empty(),"audible bystanders affect privacy")
    sim._bystanders(me,peer,{"privacy":"open","seen":{}})
    check(sim.social_exchange.sightings.values().all(func(rows: Array)->bool:return rows.is_empty()),"hearing alone never fabricates a visual sighting")
    sim.dynamics_observer=func(_a: String,_b: String,_l: String,_m: String)->bool:return true
    sim.unavailable[me]="swimming"
    host.observe_talk(peer,1,true)
    check(not host.submit({"id":"9".repeat(32),"kind":"talk.begin","actor":me,"target":peer}).ok,"swimming player cannot initiate a live conversation")
    sim.unavailable.erase(me)
    var energy: int=sim.conditions[peer].energy
    sim.conditions[peer].energy=10*LivingCampRules.SCALE
    host.observe_talk(peer,1,true)
    check(not host.submit({"id":"0".repeat(32),"kind":"talk.begin","actor":me,"target":peer}).ok,"actual NPC unavailability is authoritative")
    sim.conditions[peer].energy=energy
    host.observe_talk(peer,1,true)
    var result:=host.submit({"id":"c".repeat(32),"kind":"talk.begin","actor":me,"target":peer})
    check(result.ok and host.island_slice.active(),"real begin opens adaptive conversation: "+str(result.get("reason","")))
    if not host.island_slice.active():quit(1);return
    check(not host.island_slice.selection().primary.is_empty(),"real options available")
    var request: Dictionary={"id":"d".repeat(32),"kind":"talk.choose","actor":me,"target":peer,"key":"introduce_self","subject":"","exchange":host.island_slice.state.live.id,"step":0}
    host.set_clock_mode("held")
    host.observe_talk(peer,1,true)
    check(host.submit(request).ok,"first encounter real response")
    var memory:=host.island_slice.to_dict()
    var social:=sim.social_state.duplicate(true)
    var signals: Array=[0]
    var observed:=func(_result: Dictionary)->void:signals[0]+=1
    host.resolved.connect(observed)
    host.observe_talk(peer,1,true)
    check(host.submit({"id":"c".repeat(32),"kind":"talk.begin","actor":me,"target":peer}).ok,"accepted begin receipt survives current busy state")
    check(signals[0]==0 and host.island_slice.to_dict()==memory,"cached receipt does not repeat presentation effects")
    host.resolved.disconnect(observed)
    host.observe_talk(peer,1,true)
    check(host.submit(request).ok and host.island_slice.to_dict()==memory and sim.social_state==social,"retry does not duplicate memory or relationships")
    var provider:=ConversationIslandSave.new(LocalDataStore.new("m5-regression"),cast)
    provider.erase(1)
    provider.live_session=host
    check(provider.write(1,sim.snapshot(),0).status=="valid","complete island generation written")
    var stale:=sim.snapshot()
    stale.revision=int(stale.revision)+1
    check(provider.write(1,stale,1).status=="conflict","mismatched live snapshot cannot replace memories with a fresh slice")
    var saved:=provider.inspect(1)
    check(saved.status=="valid" and saved.state.configuration==config,"configuration retained")
    var restored:=provider.restore(saved.raw)
    check(restored.ok,"complete island restore validated")
    check(restored.session._simulation.snapshot()==sim.snapshot(),"entire real season state round trip")
    check(restored.session.island_slice.to_dict()==host.island_slice.to_dict(),"exact mid-conversation/memory/objective continuation")
    var rs: SeasonSimulation=restored.session._simulation
    check(rs._live==sim._live and rs._talk_origin==sim._talk_origin and rs._talk_anchor==sim._talk_anchor,"walk-away origins and exchange authority retained")
    restored.session.bind_physical_location("tonsai")
    rs.dynamics_observer=sim.dynamics_observer
    restored.session.set_clock_mode("held")
    var held_tick:=rs.tick
    restored.session.observe_talk(peer,1,true)
    check(restored.session.submit(request).ok and restored.session.island_slice.to_dict()==memory,"once-only effects survive restore")
    check(rs.tick==held_tick,"replayed command does not charge Held time again after reload")
    var other:=ConversationIslandSave.new(LocalDataStore.new("m5-other-namespace"),cast)
    check(other.root_for(1)!=provider.root_for(1) and provider.root_for(1).begins_with(ConversationIslandSave.ROOT),"M5 slot and owner isolation")
    check(not provider.root_for(1).begins_with(ConversationSeasonStore.ROOT),"standalone M4 save isolation")
    check(not provider.decode("{}").ok,"unrelated archive rejected")
    check(provider.write(1,sim.snapshot(),1).status=="valid","next generation valid")
    var manifest:=ConversationSeasonStore.manifest(provider.root_for(1))
    var file:=FileAccess.open(provider.root_for(1)+"/gen-"+str(int(manifest.active))+".json",FileAccess.WRITE)
    file.store_string("damaged");file.close()
    check(provider.inspect(1).status=="corrupt","corruption never silently recovers")
    var recovered:=provider.recover_slot(1,int(manifest.previous))
    check(recovered.ok,"explicit previous generation recoverable")
    check(provider.write(1,sim.snapshot(),2).status=="conflict","damaged save not silently overwritten")
    if recovered.ok:
        var raw:=ConversationIslandSave.encode(recovered.session._simulation,recovered.session.island_slice)
        var repair:=ConversationSeasonStore.write(raw,provider.root_for(1),int(manifest.previous))
        check(repair.ok and ConversationSeasonStore.load(provider.root_for(1)).ok,"explicit repair activates validated generation")
        var repaired:=ConversationSeasonStore.manifest(provider.root_for(1))
        check(ConversationSeasonStore._verify(provider.root_for(1),int(repaired.previous),repaired.files[str(int(repaired.previous))]).is_empty(),"explicit repair retains a verified previous checkpoint")
        var before_invalid:=ConversationSeasonStore.manifest(provider.root_for(1))
        check(not ConversationSeasonStore.write(raw,provider.root_for(1),9999).ok and ConversationSeasonStore.manifest(provider.root_for(1))==before_invalid,"invalid recovery parent cannot change the checkpoint")
        var again:=FileAccess.open(provider.root_for(1)+"/gen-"+str(int(repaired.active))+".json",FileAccess.WRITE)
        again.store_string("damaged again");again.close()
        var second:=ConversationSeasonStore.load(provider.root_for(1))
        check(not second.ok and second.recovery.any(func(row:Dictionary)->bool:return int(row.gen)==int(manifest.previous) and row.state=="verified"),"a subsequent damaged head still offers a verified previous checkpoint")
        recovered.session.close_island_conversations()
    provider.erase(2)
    var export_text:=ConversationSeasonStore.export_text(saved.raw)
    var imported:=provider.import_archive(export_text,2,"f".repeat(32))
    check(imported.ok,"complete export/import into empty isolated slot")
    var backup:=provider.inspect(2)
    check(backup.state.player_id=="f".repeat(32) and backup.state.controlled==me,"explicit local-principal rebind preserves contestant identity")
    check(not provider.import_archive(export_text,2,"f".repeat(32)).ok,"import never overwrites an existing season")
    check(provider.decode(backup.raw).data.slice==memory,"backup retains exact conversation/memory/objective state")
    provider.erase(2)
    provider.erase(1)
    for build: bool in [false,true]:
        for web: bool in [false,true]:
            for flag: String in ["","0","1"]:check(ConversationIslandSave.enabled(build,web,flag)==(build and web and flag=="1"),"activation gate")
    # Only an actual engine close can retire the live slice; no invented penalty.
    sim._close_exchange(me,sim.camps.tonsai,"left","")
    host.sync_island_conversation()
    check(not host.island_slice.active() and host.island_slice.state.archive.size()==1,"world close archives once")
    host.sync_island_conversation()
    check(host.island_slice.state.archive.size()==1,"repeated close does not duplicate archive")
    provider.live_session=null
    restored.session.close_island_conversations()
    host.close_island_conversations()
    if fixture:DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("conversation_island_test: ",checks," checks, ",failures," failures; catalog_preexisting=",not fixture)
    quit(1 if failures else 0)
