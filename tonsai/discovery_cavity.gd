class_name DiscoveryCavity
extends RefCounted
## Isolated provisional fallen-root cavity using the approved coastal bark material.
## Its opaque shell, shape and prompt do not depend on hidden occupancy.
static func build(parent: Node3D, camp: TonsaiCamp, hollow := true) -> void:
    var surface:=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var material:=camp.kit.library["coastal-trunk-far"].surface_get_material(0).duplicate() as BaseMaterial3D
    material.cull_mode=BaseMaterial3D.CULL_DISABLED
    material.roughness=1.0
    surface.set_material(material)
    for ring in 5:
        for segment in 20:
            var a:=point(ring,segment,false)
            var b:=point(ring,segment+1,false)
            var c:=point(ring+1,segment,false)
            var d:=point(ring+1,segment+1,false)
            quad(surface,a,b,c,d,ring,segment)
            if hollow:
                quad(surface,point(ring,segment,true),point(ring+1,segment,true),point(ring,segment+1,true),point(ring+1,segment+1,true),ring,segment)
    if hollow:
        for segment in 20:
            quad(surface,point(5,segment,false),point(5,segment+1,false),point(5,segment,true),point(5,segment+1,true),0,segment)
    # Solid back end; the open front is physically accessible to the examining actor.
    for segment in 20:
        surface.set_uv(Vector2(.5,.5));surface.add_vertex(Vector3(0,.31,-.45))
        surface.set_uv(Vector2(0,0));surface.add_vertex(point(0,segment,false))
        surface.set_uv(Vector2(1,0));surface.add_vertex(point(0,segment+1,false))
    surface.generate_normals();surface.index()
    var mesh:=MeshInstance3D.new();mesh.mesh=surface.commit();parent.add_child(mesh)
    var body:=StaticBody3D.new();body.collision_layer=4;body.collision_mask=0
    var shape:=CollisionShape3D.new();shape.shape=mesh.mesh.create_trimesh_shape();body.add_child(shape);parent.add_child(body)
    # A pair of low broken roots softens the cut silhouette without editing an environment master.
    for side in [-1,1]:
        var root:=MeshInstance3D.new();var form:=CylinderMesh.new()
        form.top_radius=.025;form.bottom_radius=.09;form.height=.4;form.radial_segments=7
        root.mesh=form;root.material_override=material;root.position=Vector3(side*.26,.12,-.22)
        root.rotation=Vector3(.3,0,side*1.0);parent.add_child(root)
    var fern:=MeshInstance3D.new();fern.mesh=camp.kit.library["fern_02_a"]
    var bounds:=fern.mesh.get_aabb();var factor:=.38/maxf(bounds.size.y,.01)
    fern.scale=Vector3.ONE*factor;fern.position=Vector3(-.32,0,-.35)-bounds.position*factor
    parent.add_child(fern)

static func point(ring: int, segment: int, inner: bool) -> Vector3:
    var angle:=float(segment)*TAU/20.0
    var ripple:=1.0+.065*sin(angle*3.0+.7)+.035*cos(angle*7.0)
    var radius: float=(.20 if inner else .30)*ripple
    var z: float=-.45+float(ring)*.18
    if ring==5:z+=.028*sin(angle*5.0)+.012*cos(angle*3.0)
    return Vector3(cos(angle)*radius,.31+sin(angle)*radius*.88,z)

static func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ring: int, segment: int) -> void:
    var start:=Vector2(float(segment)/20.0,float(ring)/5.0)
    for entry: Array in [[a,start],[b,start+Vector2(.05,0)],[c,start+Vector2(0,.2)],[b,start+Vector2(.05,0)],[d,start+Vector2(.05,.2)],[c,start+Vector2(0,.2)]]:
        surface.set_uv(entry[1]);surface.add_vertex(entry[0])
