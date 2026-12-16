class_name DiscoveryCavity
extends RefCounted
## Isolated instances of approved Tonsai landmark geometry. Masters stay unchanged.
static func build(parent: Node3D, camp: TonsaiCamp, hollow := true) -> void:
    var key: String="hollow-stump-wood-far" if hollow else "fallen-giant-wood-far"
    var mesh:=MeshInstance3D.new();mesh.name="Stump" if hollow else "FallenRoot"
    mesh.mesh=camp.kit.library[key]
    var factor: float=.22 if hollow else .14
    mesh.scale=Vector3.ONE*factor
    mesh.position.y=-mesh.mesh.get_aabb().position.y*factor
    parent.add_child(mesh)
    var body:=StaticBody3D.new();body.collision_layer=4;body.collision_mask=0
    body.transform=mesh.transform
    var shape:=CollisionShape3D.new();shape.shape=mesh.mesh.create_trimesh_shape()
    body.add_child(shape);parent.add_child(body)
    if hollow:
        # A shallow debris shelf supports the wrapped object inside the authored
        # opening; the same shelf exists in empty and occupied stumps.
        var shelf:=MeshInstance3D.new();var disk:=CylinderMesh.new()
        disk.top_radius=.18;disk.bottom_radius=.18;disk.height=.04;disk.radial_segments=14
        shelf.mesh=disk;shelf.position=Vector3(0,.46,0)
        var material:=StandardMaterial3D.new();material.albedo_color=Color("473426");material.roughness=1
        shelf.material_override=material;parent.add_child(shelf)
    var fern:=MeshInstance3D.new();fern.mesh=camp.kit.library["fern_02_a"]
    var bounds:=fern.mesh.get_aabb();var fern_scale:=.32/maxf(bounds.size.y,.01)
    fern.scale=Vector3.ONE*fern_scale
    fern.position=Vector3(-.38,0,-.38)-bounds.position*fern_scale
    parent.add_child(fern)
