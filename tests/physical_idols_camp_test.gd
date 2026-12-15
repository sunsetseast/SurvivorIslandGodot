extends SceneTree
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
    host.physical_idols=PhysicalIdols.new(host,PhysicalIdols.fixture())
    var camp: TonsaiCamp=load("res://tonsai/camp.tscn").instantiate()
    camp.session=host;root.add_child(camp)
    for i in 30:await physics_frame
    var fixture: TonsaiIdolFixture
    for node in camp.get_children():
        if node is TonsaiIdolFixture:fixture=node
    check(fixture!=null,"explicit session installs physical fixture")
    var owner:=sim.contestant_for(sim.player_id)
    var interaction:=camp.interaction
    interaction._owner=owner
    check(interaction.registry.describe(owner,"cache-0",true).name=="Unfamiliar object","exposed package deliberately selectable without secret knowledge")
    check(not interaction.registry.eligible(owner,"cache-0"),"no automatic package identification")
    var occupied: Dictionary=interaction.registry._entries["cache-2"]
    var empty: Dictionary=interaction.registry._entries["empty"]
    check(occupied.name==empty.name and occupied.category==empty.category and occupied.actions==[{"operation":"examine_cavity","target":"cache-2","label":"Examine cavity"}] and empty.actions[0].label==occupied.actions[0].label,"equivalent pre-examination cavity behavior")
    check(interaction._bounds["cache-2"]==interaction._bounds["empty"],"equivalent cavity picking geometry")
    check(not interaction.registry._entries.has("cache-2-package"),"concealed contents never registered before examination")
    check(not interaction.locate("cache-0") and not interaction.locate("cache-2"),"secret/cavity locator prohibited")
    for row: Dictionary in interaction.supply_locations():check(row.id not in fixture.nodes,"no secret supply roster leakage")
    check(not host.view("tonsai").has("physical_idols"),"Play projection never contains item authority")
    # Use actual scene contact callback; no injected discovery success.
    var point: Vector3=fixture.nodes["cache-0"].global_position
    camp.player.global_position=point+Vector3(0,.02,.3)
    for i in 3:await physics_frame
    check(host.physical_idols.act(owner,"cache-0-package","retrieve").ok,"real actor reach and LOS retrieval")
    check(not fixture.nodes["cache-0"].visible,"retrieval removes physical package")
    var npc: TonsaiNpc=camp.inhabitants[0]
    npc.delay=1000
    var cavity: Vector3=fixture.nodes["cache-2"].global_position
    npc.global_position=cavity+Vector3(0,.02,.65)
    for i in 3:await physics_frame
    check(host.physical_idols.act(npc.contestant,"cache-2","examine_cavity").ok,"controlled NPC uses actual scene examination")
    check(not host.physical_idols.knows(owner,"cache-2"),"NPC examination does not inform human")
    camp.queue_free();await process_frame
    host.close_island_conversations()
    if generated:DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    print("Physical idol camp: ",checks," checks; ",failures," failures")
    quit(1 if failures else 0)
