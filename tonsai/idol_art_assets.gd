class_name IdolArtAssets
extends RefCounted
## Presentation-only private catalog adapter. Original resources stay immutable.
static func instantiate(catalog: Dictionary, key: String, depth := 0) -> Node3D:
    if depth>4 or not catalog.get("assets",{}).has(key):return null
    var row: Dictionary=catalog.assets[key]
    var root: Node3D
    if row.has("parts"):
        root=Node3D.new()
        for part: Dictionary in row.parts:
            var child:=instantiate(catalog,str(part.key),depth+1)
            if child==null:root.free();return null
            var parent: Node3D=root
            if part.has("mount"):
                parent=root.find_child(str(part.mount),true,false) as Node3D
                if parent==null:child.free();root.free();return null
            parent.add_child(child)
            child.position+=vector(part.get("offset",[0,0,0]))
    else:
        var path:=str(row.get("path",""))
        if not path.begins_with("res://private_idol_art/") or not ResourceLoader.exists(path):return null
        var scene:=load(path) as PackedScene
        if scene==null:return null
        root=scene.instantiate() as Node3D
        if root==null:return null
    root.rotation_degrees=vector(row.get("rotation_degrees",[0,0,0]))
    root.position+=vector(row.get("offset",[0,0,0]))
    if row.has("palette"):apply_palette(root,row.palette)
    elif row.has("jewel"):IdolArtView.apply_accent(root,Color(row.jewel))
    if row.has("paper"):_apply_paper(root,row.paper)
    return root

static func vector(value: Array) -> Vector3:
    return Vector3(float(value[0]),float(value[1]),float(value[2]))

static func apply_palette(node: Node, pair: Dictionary) -> int:
    var count:=0
    if node is MeshInstance3D and node.mesh!=null:
        for index in node.mesh.get_surface_count():
            var source: Material=node.mesh.surface_get_material(index)
            if source is not BaseMaterial3D:continue
            if "Tribe Accent" in source.resource_name:
                var gem:=source.duplicate() as BaseMaterial3D
                gem.albedo_color=Color(pair.jewel);node.set_surface_override_material(index,gem);count+=1
            elif "Pigment, patina and stone" in source.resource_name:
                var paint:=ShaderMaterial.new()
                paint.shader=load(str(pair.shader)) as Shader
                paint.set_shader_parameter("pigment_atlas",load(str(pair.atlas)))
                paint.set_shader_parameter("pigment",Color(pair.pigment))
                node.set_surface_override_material(index,paint);count+=1
    for child in node.get_children():count+=apply_palette(child,pair)
    return count

static func _apply_paper(node: Node, row: Dictionary) -> void:
    if node is MeshInstance3D and node.mesh!=null:
        for index in node.mesh.get_surface_count():
            var base: Material=node.mesh.surface_get_material(index)
            if base is not BaseMaterial3D or base.albedo_texture==null:continue
            var paper:=ShaderMaterial.new()
            paper.shader=preload("res://tonsai/shaders/idol_note_paper.gdshader")
            paper.set_shader_parameter("original_note",base.albedo_texture)
            paper.set_shader_parameter("blank_paper",load(str(row.blank)))
            paper.set_shader_parameter("heading_end",float(row.get("heading_end",.225)))
            node.set_surface_override_material(index,paper)
    for child in node.get_children():_apply_paper(child,row)
