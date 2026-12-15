extends SceneTree
## Explicit local diagnostic launcher; no normal/new/old season is modified.
class FixtureSave extends ConversationIslandSave:
    func root_for(slot: int) -> String:return "user://physical-idol-fixture/slot-"+str(slot)
var camp: TonsaiCamp
var provider: FixtureSave
func _initialize() -> void:call_deferred("start")
func start() -> void:
    var cast:=SurvivorContestantCatalog.new()
    var generated:=not cast.available
    if generated:cast=OpeningFixture.catalog()
    var config:=OpeningFixture.config(cast)
    var packet:=SurvivorOpeningHandoff.build(OpeningFixture.session(config,cast).result(),config,cast)
    var sim:=SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    sim.configure(config,cast);sim.initialize_opening(packet,9)
    var host:=LocalGameSession.new(sim,sim.player_id);host.enable_island_conversations()
    host.physical_idols=PhysicalIdols.new(host,PhysicalIdols.fixture())
    provider=FixtureSave.new(LocalDataStore.new("physical-idol-fixture"),cast)
    if generated:DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
    show_camp(host)
func show_camp(host: LocalGameSession) -> void:
    camp=load("res://tonsai/camp.tscn").instantiate()
    camp.session=host;provider.live_session=host
    root.add_child(camp)
    var bar:=HBoxContainer.new();bar.position=Vector2(280,12);camp.hud.add_child(bar)
    var status:=camp.hud._label("Isolated diagnostic save",14)
    bar.add_child(camp.hud._button("Save fixture",func() -> void:
        var previous:=provider.inspect(1)
        var result:=provider.write(1,host.checkpoint(),int(previous.get("save_revision",0)))
        status.text=str(result.status)))
    bar.add_child(camp.hud._button("Load fixture",func() -> void:
        var previous:=provider.inspect(1)
        if previous.status!="valid":status.text=str(previous.status);return
        var result:=provider.restore(previous.raw)
        if not result.ok:status.text=str(result.reason);return
        camp.queue_free();host.close_island_conversations()
        call_deferred("show_camp",result.session)))
    bar.add_child(status)
