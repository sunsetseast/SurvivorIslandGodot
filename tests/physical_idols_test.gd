extends SceneTree
class FixtureSave extends ConversationIslandSave:
    func root_for(slot: int) -> String:return "user://physical-idols-regression/slot-"+str(slot)
var failures:=0
var checks:=0
func check(ok: bool,label: String) -> void:
    checks+=1
    if not ok:failures+=1;printerr("FAIL: ",label)
func _initialize() -> void:call_deferred("run")
func run() -> void:
    var cast:=SurvivorContestantCatalog.new()
    var generated:=not cast.available
    if generated:cast=OpeningFixture.catalog()
    var config:=OpeningFixture.config(cast)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim:=SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,cast);sim.initialize_opening(packet,9)
    var host:=LocalGameSession.new(sim,sim.player_id);host.enable_island_conversations()
    var owner:=sim.contestant_for(sim.player_id)
    var npc: String=sim.roster.keys().filter(func(id: String)->bool:return id!=owner)[0]
    var idols:=PhysicalIdols.new(host,PhysicalIdols.fixture());host.physical_idols=idols
    var evidence: Dictionary={"safe":true,"visible":true,"distance":0.3,"lit_fire":false}
    idols.contact=func(_a: String,_t: String,_o: String,_r: String)->Dictionary:return evidence
    var store:=FixtureSave.new(LocalDataStore.new("idol-test"),cast)
    store.erase(1)
    store.live_session=host
    check(store.write(1,host.checkpoint(),0).status=="valid","initial generation persisted")
    check(PhysicalIdols.valid(idols.state,sim.roster),"initial deterministic fixture valid")
    check(idols.state==PhysicalIdols.fixture(),"repeat initialization deterministic")
    check(idols.inventory(owner).is_empty(),"sealed contents private")
    check(idols.act(owner,"cache-0-package","examine_item").ok,"world package examination uses authority")
    var examined:=store.restore(ConversationIslandSave.encode(sim,host.island_slice,{}, {},idols.state))
    check(examined.ok and examined.session.physical_idols.knows(owner,"cache-0-package:examined"),"world examination knowledge persists before retrieval")
    if examined.ok:examined.session.close_island_conversations()
    check(not idols.act(owner,"cache-2-package","retrieve").ok,"concealed item requires actual examination")
    check(idols.act(owner,"cache-2","examine_cavity").ok,"independent examination without clue")
    check(idols.knows(owner,"cache-2") and not idols.knows(npc,"cache-2"),"owner memory remains private")
    evidence.distance=4
    check(not idols.act(owner,"cache-2-package","retrieve").ok,"reach revalidated")
    evidence.distance=.3;evidence.visible=false
    check(not idols.act(owner,"cache-2-package","retrieve").ok,"LOS revalidated")
    evidence.visible=true
    check(idols.act(owner,"cache-2-package","retrieve").ok,"physical retrieval")
    check(not idols.act(npc,"cache-2-package","retrieve").ok,"contested retrieval exclusive")
    check(idols.inventory(owner)==["cache-2-package"],"opaque delayed package")
    check(not idols.act(owner,"cache-2-note","read").ok,"contained note inaccessible")
    var raw:=ConversationIslandSave.encode(sim,host.island_slice,{}, {},idols.state)
    var restored:=store.restore(raw)
    check(restored.ok and restored.session.physical_idols.state==idols.state,"save/load retrieved package: "+str(restored.get("reason","")))
    if restored.ok:restored.session.close_island_conversations()
    check(idols.act(owner,"cache-2-package","open").ok,"delayed atomic opening")
    check(not idols.act(owner,"cache-2-package","open").ok and idols.inventory(owner).size()==3,"opening replay cannot duplicate")
    check(idols.act(owner,"cache-2-note","read").ok,"read real configured note")
    check(idols.genuine_idol("cache-2-idol") and not idols.genuine_idol("cache-2-note") and not idols.genuine_idol("fake"),"authenticity independent of packaging")
    check(idols.act(owner,"cache-2-idol","examine_owned").ok,"private component examination")
    check(idols.act(owner,"cache-2-wrapping","transfer",npc).ok,"voluntary independent component transfer")
    check(idols.act(npc,"cache-2-wrapping","transfer",owner).ok,"shared NPC operations")
    check(not idols.act(owner,"cache-2-note","burn").ok,"no arbitrary destruction without lit fire")
    evidence.lit_fire=true
    check(idols.act(owner,"cache-2-note","burn").ok,"eligible evidence permanent destruction authority")
    check(not idols.act(owner,"cache-2-idol","burn").ok,"idol not eligible evidence")
    check(idols.knows(owner,"cache-2-note:read") and idols.genuine_idol("cache-2-idol"),"knowledge and idol survive note destruction")
    check(PhysicalIdols.valid(idols.state,sim.roster),"final lifecycle validates")
    raw=ConversationIslandSave.encode(sim,host.island_slice,{}, {},idols.state)
    restored=store.restore(raw)
    check(restored.ok and restored.session.physical_idols.state==idols.state,"save/load components and destruction")
    check(ConversationSeasonStore.census(raw).physical_items==13,"backup completeness includes every component")
    if restored.ok:restored.session.close_island_conversations()
    var old:=store.restore(ConversationIslandSave.encode(sim,host.island_slice))
    check(old.ok and old.session.physical_idols==null,"old saves never receive idols")
    old.session.close_island_conversations()
    for change: String in ["owner","container","authentic","anchor","life"]:
        var bad:=idols.state.duplicate(true)
        bad.items["cache-2-idol"][change]="forged"
        check(not PhysicalIdols.valid(bad,sim.roster),"reject malformed "+change)
    for field: String in ["version","fixture","rules","anchors","items"]:
        var malformed:=idols.state.duplicate(true);malformed[field]=false
        check(not PhysicalIdols.valid(malformed,sim.roster),"reject malformed top-level "+field)
    var bad:=idols.state.duplicate(true);bad.anchors["cache-2"].clue=""
    check(not PhysicalIdols.valid(bad,sim.roster),"fully concealed fixture must retain associated clue")
    check(store.write(1,host.checkpoint(),1).status=="valid","final generation persisted")
    var manifest:=ConversationSeasonStore.manifest(store.root_for(1))
    var damaged:=FileAccess.open(store.root_for(1)+"/gen-"+str(int(manifest.active))+".json",FileAccess.WRITE)
    damaged.store_string("damaged");damaged.close()
    check(store.inspect(1).status=="corrupt","corrupt active generation never silently replaced")
    var recovered:=store.recover_slot(1,int(manifest.previous))
    check(recovered.ok and recovered.session.physical_idols.state==PhysicalIdols.fixture(),"explicit previous-generation recovery preserves initial placements")
    if recovered.ok:recovered.session.close_island_conversations()
    store.erase(1)
    host.close_island_conversations()
    if generated:DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("Physical idols: ",checks," checks; ",failures," failures")
    quit(1 if failures else 0)
