extends SceneTree
## Explicit local diagnostic launcher; no normal/new/old season is modified.
class FixtureSave extends ConversationIslandSave:
    func root_for(slot: int) -> String:return "user://environmental-idol-review/slot-"+str(slot)
var camp: TonsaiCamp
var provider: FixtureSave
func _initialize() -> void:call_deferred("start")
func start(seed: int = -1) -> void:
    var first:=seed<0
    if first:seed=int(Time.get_unix_time_from_system())%2147483647
    if first and OS.has_feature("web"):
        var requested: Variant=JavaScriptBridge.eval("new URLSearchParams(location.search).get('seed')")
        if requested is String and requested.is_valid_int():seed=clampi(int(requested),0,2147483647)
    var cast:=SurvivorContestantCatalog.new()
    var generated:=not cast.available
    if generated:cast=OpeningFixture.catalog()
    var config:=OpeningFixture.config(cast)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim:=SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,cast);sim.initialize_opening(packet,9)
    var host:=LocalGameSession.new(sim,sim.player_id);host.enable_island_conversations()
    host.physical_idols=PhysicalIdols.new(host,IdolPlacement.create(seed))
    provider=FixtureSave.new(LocalDataStore.new("environmental-idol-review"),cast)
    if generated:DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    show_camp(host)
func show_camp(host: LocalGameSession, notice := "") -> void:
    camp=load("res://tonsai/camp.tscn").instantiate()
    camp.session=host;provider.live_session=host
    root.add_child(camp)
    var fixture: TonsaiIdolFixture
    for child in camp.get_children():
        if child is TonsaiIdolFixture:fixture=child
    fixture.add_testing_action("New unassisted exploration",func() -> void:
        camp.queue_free();host.close_island_conversations();call_deferred("start",int(Time.get_unix_time_from_system()*1000)%2147483647))
    var status:=fixture.testing_status
    status.text="Exploration review · seed %d · season rules unset" % int(host.physical_idols.state.placement.seed)
    if not notice.is_empty():status.text=notice
    fixture.add_testing_action("Save exploration",func() -> void:
        var previous:=provider.inspect(1)
        var result:=provider.write(1,host.checkpoint(),int(previous.get("save_revision",0)))
        status.text="Saved" if result.status=="valid" else "Save failed: "+str(result.status),true)
    fixture.add_testing_action("Load exploration",func() -> void:
        var previous:=provider.inspect(1)
        if previous.status!="valid":status.text=str(previous.status);return
        var result:=provider.restore(previous.raw)
        if not result.ok:status.text=str(result.reason);return
        camp.queue_free();host.close_island_conversations()
        call_deferred("show_camp",result.session,"Loaded"),true)
