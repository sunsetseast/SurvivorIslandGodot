extends SceneTree
## Production HUD/session integration with technical cast; private-cast acceptance is separate.
var failures := 0
var camp: TonsaiCamp
var generated_catalog := false
func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        printerr("FAIL: ", label)
func _initialize() -> void: call_deferred("run")
func frames(count_value := 3) -> void:
    for frame in count_value: await physics_frame
func run() -> void:
    root.size = Vector2i(956, 440)
    var cast := SurvivorContestantCatalog.new()
    if not cast.available:
        if FileAccess.file_exists(SurvivorContestantCatalog.PRIVATE_PATH):
            check(false, "existing invalid catalog is preserved")
            quit(1)
            return
        generated_catalog = true
        cast = OpeningFixture.catalog()
    var config := OpeningFixture.config(cast, 3)
    var packet := SurvivorOpeningHandoff.build(OpeningFixture.session(config, cast).result(), config, cast)
    var sim := SeasonSimulation.new("a".repeat(32), "b".repeat(32), 42)
    sim.configure(config, cast)
    sim.initialize_opening(packet)
    camp = load("res://tonsai/camp.tscn").instantiate()
    camp.session = LocalGameSession.new(sim, sim.player_id)
    root.add_child(camp)
    await frames(10)
    check(camp.loaded, "v4 physical camp loads")
    if not camp.loaded:
        camp.free()
        cleanup_catalog()
        quit(1)
        return
    camp.player.position = camp.destinations[&"spring"]
    await frames()
    camp.hud.refresh()
    check(camp.hud.drink_button.visible and camp.hud.tribe_water_button.visible and camp.hud.sip_button.visible, "well actions and separate drink visible")
    check(camp.hud.stats.text.contains("1000/1000 ml"), "canteen distinct from hydration")
    sim.water_state.canteens["1"] = 0
    camp.hud.drink_button.pressed.emit()
    check(sim.camps.tonsai.people["1"].activity == "spring" and sim.camps.tonsai.people["1"].water_mode == "personal", "HUD starts actual personal fill")
    camp.hud.refresh()
    check(camp.hud.drink_button.text.contains("Cancel fill"), "truthful fill progress and cancel")
    camp.hud.drink_button.pressed.emit()
    check(sim.camps.tonsai.people["1"].stage == "waiting" and sim.water_state.canteens["1"] == 0, "HUD cancel grants nothing")
    camp.hud.tribe_water_button.pressed.emit()
    check(sim.camps.tonsai.people["1"].stage == "waiting", "no tribal service without others deficit")
    var teammate: String = PersonalWater.members(sim.roster, "1")[1]
    sim.water_state.canteens[teammate] = 0
    camp.hud.tribe_water_button.pressed.emit()
    check(sim.camps.tonsai.people["1"].get("water_ticks") == 48, "HUD tribal mode duration")
    camp.player.position = camp.destinations[&"shelter"]
    await frames()
    check(sim.camps.tonsai.people["1"].stage == "waiting" and sim.water_state.canteens["1"] == 0, "physical movement cancels fill")
    sim.water_state.canteens["1"] = 500
    sim.conditions["1"].hydration = 0
    camp.hud.sip_button.pressed.emit()
    check(sim.water_state.canteens["1"] == 250, "HUD safe-land drink")
    camp.player.locked = true
    camp.hud.sip_button.pressed.emit()
    check(sim.water_state.canteens["1"] == 250, "locked drinking denied by trusted observation")
    camp.player.locked = false
    camp.hud.refresh()
    check(camp.hud.eat_button.visible and camp.hud.fruit_button.visible and camp.hud.water_button.visible, "shelter exposes both foods and finite reserve")
    for steering: bool in [false, true]:
        camp.player.camera_relative_steering = steering
        camp.hud.select_controller(false)
        camp.hud.refresh()
        check(camp.hud.water_button.get_global_rect().end.x <= root.size.x and not camp.hud.eat_button.get_global_rect().intersects(camp.hud.fruit_button.get_global_rect()), "landscape action layout in both steering modes")
    camp.free()
    cleanup_catalog()
    print("Equipment/water HUD: ", failures, " failures")
    quit(1 if failures else 0)

func cleanup_catalog() -> void:
    if generated_catalog: DirAccess.remove_absolute(SurvivorContestantCatalog.PRIVATE_PATH)
