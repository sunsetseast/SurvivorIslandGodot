class_name GatheringGrip
extends SkeletonModifier3D
## Post-mixer in-place crouch/reach keyframes and proportion-aware arm alignment.
var grips: Array[Vector3] = []
var bend := 0.0
var forward_direction := Vector3.BACK
var grip_errors: Dictionary = {}
var foot_errors: Dictionary = {}
func _process_modification_with_delta(_delta: float) -> void:
    grip_errors.clear()
    foot_errors.clear()
    var skeleton := get_skeleton()
    if skeleton == null: return
    order_grips(skeleton)
    if bend > .001:
        # Bone globals are in Skeleton3D space, often centimetres after GLTF import.
        # Convert metre-space offsets/axes through its basis rather than assuming units.
        var inverse := skeleton.global_basis.inverse()
        var up := (inverse * Vector3.UP).normalized()
        var forward_world := forward_direction
        if not grips.is_empty():
            var center := Vector3.ZERO
            for grip: Vector3 in grips: center+=grip
            var toward := center/grips.size() - skeleton.global_position
            toward.y = 0
            if toward.length_squared() > .0001: forward_world = toward
        var forward := (inverse * forward_world).normalized()
        var axis := up.cross(forward).normalized()
        var feet := {}
        for side: String in ["l","r"]:
            var foot := skeleton.find_bone("foot_"+side)
            if foot >= 0: feet[side] = skeleton.get_bone_global_pose(foot)
        var pelvis := skeleton.find_bone("pelvis")
        if pelvis >= 0:
            var pose := skeleton.get_bone_global_pose(pelvis)
            pose.origin += inverse * Vector3.DOWN * .6 * bend
            skeleton.set_bone_global_pose(pelvis,pose)
        skeleton.force_update_all_bone_transforms()
        var spine := skeleton.find_bone("spine_01")
        if spine >= 0:
            var pose := skeleton.get_bone_global_pose(spine)
            pose.basis = Basis(axis,1.1*bend)*pose.basis
            skeleton.set_bone_global_pose(spine,pose)
        skeleton.force_update_all_bone_transforms()
        # A small body-proportion correction keeps the final reach inside the arm
        # span without deepening every pickup or extending a hand off the object.
        var extra := 0.0
        for index in grips.size():
            var side := "r" if index==0 else "l"
            var upper := skeleton.find_bone("upperarm_"+side)
            var lower := skeleton.find_bone("lowerarm_"+side)
            var hand := skeleton.find_bone("hand_"+side)
            if mini(upper,mini(lower,hand))<0: continue
            var shoulder:=skeleton.to_global(skeleton.get_bone_global_pose(upper).origin)
            var elbow:=skeleton.to_global(skeleton.get_bone_global_pose(lower).origin)
            var wrist:=skeleton.to_global(skeleton.get_bone_global_pose(hand).origin)
            var span: float=(shoulder.distance_to(elbow)+elbow.distance_to(wrist))*.97
            var delta: Vector3=shoulder-grips[index]
            var horizontal:=Vector2(delta.x,delta.z).length_squared()
            if horizontal<span*span:
                extra=maxf(extra,delta.y-sqrt(span*span-horizontal))
        extra=clampf(extra,0,.06*bend)
        if pelvis>=0 and extra>0:
            var pose:=skeleton.get_bone_global_pose(pelvis)
            pose.origin+=inverse*Vector3.DOWN*extra
            skeleton.set_bone_global_pose(pelvis,pose)
            skeleton.force_update_all_bone_transforms()
        for side: String in feet:
            var target: Transform3D=feet[side]
            solve_chain(skeleton,"thigh_"+side,"calf_"+side,"foot_"+side,target.origin,forward)
            var foot:=skeleton.find_bone("foot_"+side)
            var pose:=skeleton.get_bone_global_pose(foot)
            pose.basis=target.basis
            skeleton.set_bone_global_pose(foot,pose)
            skeleton.force_update_all_bone_transforms()
            foot_errors[side]=skeleton.to_global(pose.origin).distance_to(skeleton.to_global(target.origin))
    skeleton.force_update_all_bone_transforms()
    for index in grips.size():
        solve_arm(skeleton,"r" if index == 0 else "l", skeleton.to_local(grips[index]))

func solve_arm(skeleton: Skeleton3D,side: String,target: Vector3) -> void:
    var upper := skeleton.find_bone("upperarm_"+side)
    var lower := skeleton.find_bone("lowerarm_"+side)
    var hand := skeleton.find_bone("hand_"+side)
    if mini(upper,mini(lower,hand))<0: return
    var shoulder := skeleton.get_bone_global_pose(upper)
    var elbow := skeleton.get_bone_global_pose(lower)
    var wrist := skeleton.get_bone_global_pose(hand)
    var length_a := shoulder.origin.distance_to(elbow.origin)
    var length_b := elbow.origin.distance_to(wrist.origin)
    var direction := target-shoulder.origin
    var distance := clampf(direction.length(),absf(length_a-length_b)+.001,length_a+length_b-.001)
    direction=direction.normalized()
    var bend := Vector3(0,-.3,-1)
    bend=(bend-direction*bend.dot(direction)).normalized()
    var cosine := clampf((length_a*length_a+distance*distance-length_b*length_b)/(2*length_a*distance),-1,1)
    var elbow_target := shoulder.origin+direction*length_a*cosine+bend*length_a*sqrt(maxf(0,1-cosine*cosine))
    var rotation_delta := Quaternion((elbow.origin-shoulder.origin).normalized(),(elbow_target-shoulder.origin).normalized())
    shoulder.basis=Basis(rotation_delta)*shoulder.basis
    skeleton.set_bone_global_pose(upper,shoulder)
    skeleton.force_update_all_bone_transforms()
    elbow=skeleton.get_bone_global_pose(lower)
    wrist=skeleton.get_bone_global_pose(hand)
    var reachable := shoulder.origin+direction*distance
    rotation_delta=Quaternion((wrist.origin-elbow.origin).normalized(),(reachable-elbow.origin).normalized())
    elbow.basis=Basis(rotation_delta)*elbow.basis
    skeleton.set_bone_global_pose(lower,elbow)
    skeleton.force_update_all_bone_transforms()
    grip_errors[side]=skeleton.get_bone_global_pose(hand).origin.distance_to(target)

func solve_chain(skeleton: Skeleton3D, upper_name: String, lower_name: String, end_name: String, target: Vector3, bend_direction: Vector3) -> void:
    var upper := skeleton.find_bone(upper_name)
    var lower := skeleton.find_bone(lower_name)
    var end := skeleton.find_bone(end_name)
    if mini(upper,mini(lower,end)) < 0: return
    var a := skeleton.get_bone_global_pose(upper)
    var b := skeleton.get_bone_global_pose(lower)
    var c := skeleton.get_bone_global_pose(end)
    var length_a := a.origin.distance_to(b.origin)
    var length_b := b.origin.distance_to(c.origin)
    var direction := (target-a.origin).normalized()
    var distance := clampf(a.origin.distance_to(target),absf(length_a-length_b)+.001,length_a+length_b-.001)
    var bend_axis := (bend_direction-direction*bend_direction.dot(direction)).normalized()
    var cosine := clampf((length_a*length_a+distance*distance-length_b*length_b)/(2*length_a*distance),-1,1)
    var joint := a.origin+direction*length_a*cosine+bend_axis*length_a*sqrt(maxf(0,1-cosine*cosine))
    a.basis = Basis(Quaternion((b.origin-a.origin).normalized(),(joint-a.origin).normalized()))*a.basis
    skeleton.set_bone_global_pose(upper,a)
    skeleton.force_update_all_bone_transforms()
    b=skeleton.get_bone_global_pose(lower)
    c=skeleton.get_bone_global_pose(end)
    b.basis=Basis(Quaternion((c.origin-b.origin).normalized(),(target-b.origin).normalized()))*b.basis
    skeleton.set_bone_global_pose(lower,b)

func order_grips(skeleton: Skeleton3D) -> void:
    if grips.size()==2:
        var right := skeleton.find_bone("upperarm_r")
        var left := skeleton.find_bone("upperarm_l")
        if mini(right,left)>=0:
            var r := skeleton.to_global(skeleton.get_bone_global_pose(right).origin)
            var l := skeleton.to_global(skeleton.get_bone_global_pose(left).origin)
            if r.distance_to(grips[1])+l.distance_to(grips[0]) < r.distance_to(grips[0])+l.distance_to(grips[1]):
                var first := grips[0]
                grips[0]=grips[1]
                grips[1]=first
