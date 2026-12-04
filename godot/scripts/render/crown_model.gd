class_name CrownModel
extends RefCounted

static func winner_look(cat: Dictionary) -> Dictionary:
	var look := cat.duplicate(true)
	look["costume"] = "crown"
	return look


static func build() -> Node3D:
	# Reuse Royal_Crown geometry with a bright, outlined presentation material.
	var root := Node3D.new()
	var source := ModelCat._scene("res://assets/models/newcat4/newcat4crown.glb").instantiate()
	var original := source.find_child("Royal_Crown",true,false) as MeshInstance3D
	if original:
		var mesh := MeshInstance3D.new()
		var geometry := ArrayMesh.new()
		for surface in original.mesh.get_surface_count():
			var arrays := original.mesh.surface_get_arrays(surface)
			arrays[Mesh.ARRAY_BONES] = null
			arrays[Mesh.ARRAY_WEIGHTS] = null
			geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.mesh = geometry
		var bounds := geometry.get_aabb()
		var factor := .75 / maxf(bounds.size.x,.001)
		mesh.scale = Vector3.ONE*factor
		mesh.position = -Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*factor
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color("#ffda55")
		gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gold.roughness = 1
		mesh.material_override = gold
		var outline := MeshInstance3D.new()
		outline.mesh = geometry
		var ink := StandardMaterial3D.new()
		ink.albedo_color = Color("#936228")
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.cull_mode = BaseMaterial3D.CULL_FRONT
		ink.grow = true
		ink.grow_amount = .012
		outline.material_override = ink
		outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.add_child(outline)
		root.add_child(mesh)
	source.free()
	return root
