class_name CrownModel
extends RefCounted

static func build() -> Node3D:
	# Reuse the existing Royal_Crown geometry; never replace the winner's body.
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
		gold.albedo_color = Color("#eab94f")
		gold.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		gold.roughness = 1
		mesh.material_override = gold
		root.add_child(mesh)
	source.free()
	return root
