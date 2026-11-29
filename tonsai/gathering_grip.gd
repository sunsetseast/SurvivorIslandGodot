class_name GatheringGrip
extends SkeletonModifier3D
## Post-mixer in-place crouch/reach keyframes and proportion-aware arm alignment.
var grips: Array[Vector3] = []
var bend := 0.0
var grip_errors: Dictionary = {}
func _process_modification_with_delta(_delta: float) -> void:
    var skeleton := get_skeleton()
    if skeleton == null: return
    if bend > .001:
        # Counter-rotated legs retain planted feet while hips lower and torso bends.
        for spec: Array in [["pelvis", Vector3.RIGHT, -.25], ["spine_01", Vector3.RIGHT, .65], ["thigh_l", Vector3.RIGHT, -.75], ["thigh_r", Vector3.RIGHT, -.75], ["calf_l", Vector3.RIGHT, 1.25], ["calf_r", Vector3.RIGHT, 1.25], ["foot_l", Vector3.RIGHT, -.35], ["foot_r", Vector3.RIGHT, -.35]]:
            var bone := skeleton.find_bone(spec[0])
            if bone >= 0: skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone) * Quaternion(spec[1], float(spec[2])*bend))
        var pelvis := skeleton.find_bone("pelvis")
        if pelvis >= 0: skeleton.set_bone_pose_position(pelvis,skeleton.get_bone_pose_position(pelvis)+Vector3.DOWN*.28*bend)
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
