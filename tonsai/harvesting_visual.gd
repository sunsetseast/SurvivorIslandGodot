class_name HarvestingVisual
extends RefCounted
## Original procedural sources and tool; existing licensed frond/pole output meshes.
static func material(color: Color) -> StandardMaterial3D:
    var result := StandardMaterial3D.new()
    result.albedo_color=color
    result.roughness=.85
    return result

static func cylinder(parent: Node3D, radius: float, height: float, position: Vector3, color: Color) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius=radius*.9
    mesh.bottom_radius=radius
    mesh.height=height
    mesh.radial_segments=8
    var node := MeshInstance3D.new()
    node.mesh=mesh
    node.material_override=material(color)
    node.position=position
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(node)
    return node

static func tool() -> Node3D:
    var root := Node3D.new()
    cylinder(root,.022,.13,Vector3.ZERO,Color("493221")).rotation.x=PI/2
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    # A tapered clipped blade, in metres. Handle pivot is the hand grip at origin.
    var outline: Array[Vector2]=[Vector2(-.022,.06),Vector2(.022,.06),Vector2(.04,.37),Vector2(.005,.48),Vector2(-.028,.43)]
    for side: float in [-.004,.004]:
        for index in range(1,outline.size()-1):
            var triangle: Array=[0,index,index+1] if side>0 else [0,index+1,index]
            for i: int in triangle: surface.add_vertex(Vector3(outline[i].x,side,outline[i].y))
    for index in outline.size():
        var a: Vector2=outline[index]
        var b: Vector2=outline[(index+1)%outline.size()]
        for v: Vector3 in [Vector3(a.x,-.004,a.y),Vector3(b.x,-.004,b.y),Vector3(a.x,.004,a.y),Vector3(a.x,.004,a.y),Vector3(b.x,-.004,b.y),Vector3(b.x,.004,b.y)]: surface.add_vertex(v)
    surface.generate_normals()
    var blade := MeshInstance3D.new()
    blade.mesh=surface.commit()
    blade.material_override=material(Color("a6afb2"))
    root.add_child(blade)
    return root

static func source(type: String, count := 3) -> Node3D:
    var root := Node3D.new()
    var living := Node3D.new()
    living.name="Living"
    root.add_child(living)
    match type:
        "bamboo":
            for index in count:
                var pole := GatheringVisual.make("bamboo")
                living.add_child(pole)
                pole.rotation.z=PI/2
                pole.position=Vector3(.065,1.85+index*2.4,0)
            cylinder(root,.06,.65,Vector3(0,.325,0),Color("a2a55e"))
        "wood":
            var log := GatheringVisual.make("wood")
            living.add_child(log)
            log.scale=Vector3(3.2,2.1,2.4)
        "coconut":
            cylinder(root,.13,2.5,Vector3(0,1.25,0),Color("816244"))
            living.position.y=2.4
            for index in 5:
                var leaf := GatheringVisual.make("palm_frond")
                living.add_child(leaf)
                leaf.rotation=Vector3(-.4,index*TAU/5,0)
                leaf.scale=Vector3.ONE*.85
            for index in count:
                var fruit := GatheringVisual.make("coconut")
                fruit.name="Fruit"+str(index)
                living.add_child(fruit)
                fruit.position=Vector3((index-1)*.2,-.2,.12)
        "palm_frond":
            cylinder(root,.045,.9,Vector3(0,.45,0),Color("816244"))
            for index in mini(count,2):
                var leaf := GatheringVisual.make("palm_frond")
                living.add_child(leaf)
                leaf.position.y=.9
                leaf.rotation=Vector3(.7,index*1.8,0)
    return root

static func contact(type: String) -> Vector3:
    return Vector3(0,.22 if type=="wood" else .75 if type=="palm_frond" else 1.05 if type=="coconut" else .65,0)
