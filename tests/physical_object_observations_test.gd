extends SceneTree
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
    var sim:=SeasonSimulation.new("a".repeat(32),"f".repeat(32),42)
    sim.configure(config,cast)
    sim.initialize_opening(packet,9)
    var host:=LocalGameSession.new(sim,sim.player_id)
    host.enable_island_conversations()
    var owner:=sim.contestant_for(sim.player_id)
    var provider:=ConversationIslandSave.new(LocalDataStore.new("interaction-fixture"),cast)
    for slot in [1,2]:provider.erase(slot)
    provider.live_session=host
    var old:=ConversationIslandSave.encode(sim,host.island_slice)
    var restored:=provider.restore(old)
    check(restored.ok and restored.session.island_object_observations=={"version":1,"owners":{}},"old M5 migrates to empty knowledge without revealing locations")
    var observation: Dictionary={"version":1,"owners":{owner:{"spring":{"position":[1,2,3],"tick":sim.tick,"carrier":"","availability":"Observed available"}}}}
    check(PhysicalObjectObservations.valid(observation,sim.snapshot()),"ordinary facility observation valid")
    restored.session.close_island_conversations()
    host.island_object_observations=observation
    check(provider.write(1,sim.snapshot(),0).status=="valid","extended generation write")
    var loaded:=provider.inspect(1)
    restored=provider.restore(loaded.raw)
    check(restored.ok and restored.session.island_object_observations==observation,"exact observation continuation")
    check(restored.session._simulation.snapshot()==sim.snapshot(),"existing engine state unchanged")
    check(ConversationSeasonStore.census(loaded.raw).physical_locations==1,"backup census includes locations")
    var invalid:=observation.duplicate(true)
    invalid.owners[owner]["hidden-test-secret"]=invalid.owners[owner].spring.duplicate(true)
    check(not provider.decode(ConversationIslandSave.encode(sim,host.island_slice,{},invalid)).ok,"secret/unknown instance rejected")
    invalid=observation.duplicate(true)
    invalid.owners[owner].spring.tick=sim.tick+1
    check(not PhysicalObjectObservations.valid(invalid,sim.snapshot()),"future observation rejected")
    invalid=observation.duplicate(true)
    invalid.owners[owner].spring.position=[0,"bad",0]
    check(not PhysicalObjectObservations.valid(invalid,sim.snapshot()),"invalid position rejected")
    invalid=observation.duplicate(true)
    invalid.version=2
    check(not PhysicalObjectObservations.valid(invalid,sim.snapshot()),"unknown extension rejected")
    invalid=observation.duplicate(true)
    invalid.owners[owner].spring.carrier="not-a-contestant"
    check(not PhysicalObjectObservations.valid(invalid,sim.snapshot()),"unknown carrier rejected")
    check(provider.write(1,sim.snapshot(),1).status=="valid","second generation valid")
    var manifest:=ConversationSeasonStore.manifest(provider.root_for(1))
    var file:=FileAccess.open(provider.root_for(1)+"/gen-"+str(int(manifest.active))+".json",FileAccess.WRITE)
    file.store_string("damaged");file.close()
    check(provider.inspect(1).status=="corrupt","damaged head never silently accepted")
    var recovered:=provider.recover_slot(1,int(manifest.previous))
    check(recovered.ok and recovered.session.island_object_observations==observation,"explicit recovery retains exact known locations")
    restored.session.close_island_conversations()
    recovered.session.close_island_conversations()
    host.close_island_conversations()
    for slot in [1,2]:provider.erase(slot)
    if fixture:DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("Physical object observations: ",checks," checks; ",failures," failures")
    quit(1 if failures else 0)
