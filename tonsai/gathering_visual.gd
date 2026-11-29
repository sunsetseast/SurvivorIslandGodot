class_name GatheringVisual
extends Node3D
## Public, shared metre-scale resource props. Cached meshes, no per-unit stock rendering.
static var meshes: Dictionary = {}
static func make(type: String) -> Node3D:
    if type == "palm_frond" or type == "grove":
        var scene := load("res://tonsai/assets/gathering/" + ("frond" if type == "palm_frond" else "bamboo") + ".glb") as PackedScene
        var node := scene.instantiate() as Node3D
        return node
    var node := GatheringVisual.new()
    node.build(type)
    return node

func build(type: String) -> void:
    if meshes.has(type):
        var instance := MeshInstance3D.new()
        instance.mesh = meshes[type]
        add_child(instance)
        return
    # Reuse the opening's public shape/material primitives; never its catalog/state.
    var parts := MarooningSupplyVisual.new()
    add_child(parts)
    match type:
        "basket":
            parts.vessel(.28, .28, parts.cloth)
            for i in 6:
                var torus := TorusMesh.new()
                torus.inner_radius = .212 + i * .005
                torus.outer_radius = torus.inner_radius + .012
                torus.rings = 16
                torus.ring_segments = 4
                parts.part(torus, Vector3(0,.045 + i * .04,0), parts.light)
            for x: float in [-.29,.29]:
                var torus := TorusMesh.new()
                torus.inner_radius = .05
                torus.outer_radius = .065
                torus.rings = 12
                torus.ring_segments = 4
                parts.part(torus, Vector3(x,.29,0), parts.cloth).rotation.z = PI/2
        "coconut":
            var husk := SphereMesh.new()
            husk.radial_segments = 16
            husk.rings = 8
            husk.radius = .125
            husk.height = .28
            parts.part(husk, Vector3(0,.14,0), parts.timber).scale = Vector3(.94,1, .88)
            for i in 3: parts.rod(Vector3((i-1)*.027,.27,.01 if i==1 else -.01),.008,.01,parts.dark)
        "wood":
            var tool := SurfaceTool.new()
            tool.begin(Mesh.PRIMITIVE_TRIANGLES)
            for i in 9:
                var a := i * TAU/9
                var b := (i+1)*TAU/9
                var radius := .075 + .012*sin(i*2.3)
                var r2 := .075 + .012*sin((i+1)*2.3)
                var p := Vector3(-.22, .085+cos(a)*radius,sin(a)*radius)
                var q := Vector3(-.22, .085+cos(b)*r2,sin(b)*r2)
                var r := Vector3(.22, .1+cos(a)*radius*.7,sin(a)*radius*.7)
                var t := Vector3(.22, .1+cos(b)*r2*.7,sin(b)*r2*.7)
                for v: Vector3 in [p,q,r,r,q,t,p,Vector3(-.22,.085,0),q,r,t,Vector3(.22,.1,0)]: tool.add_vertex(v)
            tool.generate_normals()
            parts.part(tool.commit(),Vector3.ZERO,parts.timber)
            var branch := parts.rod(Vector3(.12,.14,.05),.028,.24,parts.timber)
            branch.rotation.z = -.9
        "bamboo":
            var pole := parts.rod(Vector3(0,.065,0),.055,2.4,parts.green)
            pole.rotation.z = PI/2
            for x: float in [-.9,-.3,.3,.9]:
                parts.rod(Vector3(x,.065,0),.06,.025,parts.light).rotation.z = PI/2
            for x: float in [-1.2,1.2]:
                parts.rod(Vector3(x,.065,0),.048,.01,parts.light).rotation.z = PI/2
                parts.rod(Vector3(x+signf(x)*.007,.065,0),.034,.011,parts.dark).rotation.z = PI/2
    if type == "bamboo":
        for instance: MeshInstance3D in parts.get_children():
            if instance.mesh is CylinderMesh: instance.mesh.radial_segments = 6
    var groups := {}
    for instance: MeshInstance3D in parts.get_children():
        var material: Material = instance.material_override
        if not groups.has(material):
            groups[material] = SurfaceTool.new()
            groups[material].begin(Mesh.PRIMITIVE_TRIANGLES)
        groups[material].append_from(instance.mesh,0,instance.transform)
    var mesh := ArrayMesh.new()
    for material: Material in groups:
        groups[material].set_material(material)
        groups[material].commit(mesh)
    parts.free()
    meshes[type] = mesh
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(instance)

static func grip(type: String) -> Array[Vector3]:
    match type:
        "machete": return [Vector3.ZERO]
        "basket": return [Vector3(-.29,.32,0),Vector3(.29,.32,0)]
        "bamboo": return [Vector3(-.15,.12,0)]
        "palm_frond": return [Vector3(0,.05,-.1),Vector3(0,.05,.1)]
        "wood": return [Vector3(-.15,.12,0),Vector3(.15,.12,0)]
        _: return [Vector3(-.08,.17,0)]

static var bound_cache: Dictionary = {}
static func bounds(type: String) -> AABB:
    if bound_cache.has(type): return bound_cache[type]
    var node := HarvestingVisual.tool() if type=="machete" else make(type)
    var value := mesh_bounds(node,Transform3D.IDENTITY)
    node.free()
    bound_cache[type]=value
    return value

static func mesh_bounds(node: Node3D, parent: Transform3D) -> AABB:
    var transform := parent*node.transform
    var result: AABB = transform*node.mesh.get_aabb() if node is MeshInstance3D else AABB()
    for child: Node in node.get_children():
        if child is not Node3D: continue
        var value := mesh_bounds(child,transform)
        if value.size!=Vector3.ZERO: result=value if result.size==Vector3.ZERO else result.merge(value)
    return result
