extends SceneTree
class FixtureCamp extends TonsaiCamp:
    func _ready() -> void: pass
    func _physics_process(_delta: float) -> void: pass
    func _process(_delta: float) -> void: pass
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:
        failures+=1
        printerr("FAIL: ",label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
    var sim := SeasonSimulation.new("a".repeat(32),"b".repeat(32),42)
    var session := LocalGameSession.new(sim,sim.player_id)
    var camp := FixtureCamp.new()
    root.add_child(camp)
    camp.local_host=session
    camp.loaded=true
    camp.player=CampThirdPerson.new()
    camp.add_child(camp.player)
    camp.player.set_physics_process(false)
    camp.player.position=Vector3.ZERO
    camp.player.travel_heading=0
    var npc := TonsaiNpc.new()
    npc.contestant="cirie"
    camp.inhabitants.append(npc)
    camp.add_child(npc)
    npc.set_physics_process(false)
    npc.position=Vector3(0,0,4)
    npc.position.z=2.5
    await physics_frame
    check(camp._dynamics_witness("explorer","cirie","tonsai","encounter"),"close physical encounter")
    camp.player.travel_heading=PI
    check(not camp._dynamics_witness("explorer","cirie","tonsai","encounter"),"encounter avatar facing")
    camp.player.travel_heading=0
    camp.player.yaw=PI
    check(camp._dynamics_witness("explorer","cirie","tonsai","direct"),"camera independent direct presence")
    npc.position.z=3.1
    check(not camp._dynamics_witness("explorer","cirie","tonsai","encounter"),"encounter 3m boundary")
    npc.position.z=4
    var anchor := [0,0,4]
    await physics_frame
    check(camp._social_witness("explorer","cirie","tonsai",1,anchor),"actual avatar facing target")
    camp.player.travel_heading=PI
    check(not camp._social_witness("explorer","cirie","tonsai",1,anchor),"facing away")
    camp.player.travel_heading=0
    camp.player.yaw=PI
    check(camp._social_witness("explorer","cirie","tonsai",1,anchor),"camera orbit does not change avatar evidence")
    npc.position.z=9
    check(not camp._social_witness("explorer","cirie","tonsai",1,[0,0,9]),"range")
    npc.position.z=4
    camp.player.locomotion=CampPhysicalMotor.Locomotion.UNDERWATER
    check(not camp._social_witness("explorer","cirie","tonsai",1,anchor),"submerged")
    camp.player.locomotion=CampPhysicalMotor.Locomotion.LAND
    check(not camp._social_witness("explorer","cirie","tonsai",1,[20,0,20]),"destination not position")
    var wall := StaticBody3D.new()
    var collision := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size=Vector3(5,3,.2)
    collision.shape=box
    wall.add_child(collision)
    camp.add_child(wall)
    wall.position=Vector3(0,1.5,2)
    await physics_frame
    await physics_frame
    check(not camp._social_witness("explorer","cirie","tonsai",1,anchor),"real physics occlusion")
    camp.player.position.z=1.4
    npc.position.z=2.5
    check(not camp._social_witness("explorer","cirie","tonsai",1,[0,0,2.5]),"near does not bypass LOS")
    check(not camp._dynamics_witness("explorer","cirie","tonsai","encounter"),"near wall denies encounter")
    session.bind_social_observer(camp._social_witness)
    session.bind_physical_location("")
    check(not sim.social_observer.is_valid(),"unbind clears callback")
    camp.loaded=false
    check(not camp._social_witness("explorer","cirie","tonsai",1,anchor),"unloaded denies observation")
    camp.queue_free()
    print("Tribal physical checks: ",checks," failures: ",failures)
    quit(1 if failures else 0)
