class_name PodiumBounds
extends RefCounted
## Weighted skin points are convex combinations of their bone transforms.
## Their per-bone boxes therefore bound every animated vertex, including tails.
var model: ModelCat
var parts: Array = []
var last_bounds := AABB()
var ground_locked := false
var ground_local_y := 0.0

func _init(cat: ModelCat) -> void:
	model = cat
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		var skeleton := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
		if mesh.skin == null or skeleton == null:
			parts.append({"mesh":mesh})
			continue
		var boxes := {}
		for surface in mesh.mesh.get_surface_count():
			var arrays = mesh.mesh.surface_get_arrays(surface)
			var vertices = arrays[Mesh.ARRAY_VERTEX]
			var bones = arrays[Mesh.ARRAY_BONES]
			var weights = arrays[Mesh.ARRAY_WEIGHTS]
			if bones == null or bones.is_empty(): continue
			var influence: int = bones.size()/vertices.size()
			for v in vertices.size():
				for w in influence:
					var offset: int = v*influence+w
					if weights[offset] <= 0: continue
					var bone: int = bones[offset]
					boxes[bone] = boxes[bone].expand(vertices[v]) if boxes.has(bone) else AABB(vertices[v],Vector3.ZERO)
		parts.append({"mesh":mesh,"skeleton":skeleton,"boxes":boxes})

func bounds() -> AABB:
	var result := AABB()
	var first := true
	for part in parts:
		var mesh: MeshInstance3D = part["mesh"]
		if not part.has("boxes"):
			var box: AABB = mesh.global_transform*mesh.get_aabb()
			result = box if first else result.merge(box)
			first = false
			continue
		var skeleton: Skeleton3D = part["skeleton"]
		for bind in part["boxes"]:
			var bone: int = mesh.skin.get_bind_bone(bind)
			if bone<0: bone = skeleton.find_bone(mesh.skin.get_bind_name(bind))
			if bone<0: continue
			var transform := skeleton.global_transform*skeleton.get_bone_global_pose(bone)*mesh.skin.get_bind_pose(bind)
			var box: AABB = transform*part["boxes"][bind]
			result = box if first else result.merge(box)
			first = false
	return result

func prepare_stationary(center: Vector3,floor_y: float,detail := false) -> void:
	# Fit all resting poses once. Per-frame animated bounds must not move or
	# resize the cat whenever a grooming paw changes the conservative box.
	if not detail:
		var reach := 0.0
		for activity in ["idle","groom","hide"]:
			for frame in 80:
				model.tick(frame*.1,activity,false,.1)
				for yaw in [-.18,.18]:
					model.rotation.y = yaw
					var box := bounds()
					reach = maxf(reach,maxf(maxf(absf(box.position.x-center.x),absf(box.end.x-center.x)),maxf(absf(box.position.z-center.z),absf(box.end.z-center.z))))
		if reach>.90: model.scale *= .90/reach
	model.rotation.y = 0
	model.current = ""
	if model.anim: model.anim.stop()
	model.tick(0,"idle",false,0)
	if model.anim: model.anim.seek(0,true)
	model.global_position.y += floor_y+.025-bounds().position.y
	ground_local_y = model.position.y
	ground_locked = true
	last_bounds = bounds()


func hold_floor() -> void:
	model.position.y = ground_local_y
	last_bounds = bounds()


func confine(center: Vector3,floor_y: float,centered := false) -> void:
	var box := bounds()
	var factor := minf(1.0,1.82/maxf(box.size.x,box.size.z))
	if centered:
		var reach := maxf(maxf(absf(box.position.x-center.x),absf(box.end.x-center.x)),maxf(absf(box.position.z-center.z),absf(box.end.z-center.z)))
		factor = minf(factor,.92/maxf(reach,.001))
	if ground_locked: factor = 1.0
	if factor<1:
		model.scale *= factor
		box = bounds()
	var delta := Vector3.ZERO
	for axis in [0,2]:
		if centered: continue
		var low: float = center[axis]-.94
		var high: float = center[axis]+.94
		if box.position[axis]<low: delta[axis] = low-box.position[axis]
		elif box.end[axis]>high: delta[axis] = high-box.end[axis]
	delta.y = model.get_parent().to_global(Vector3(model.position.x,ground_local_y,model.position.z)).y-model.global_position.y if ground_locked else floor_y+.025-box.position.y
	model.global_position += delta
	last_bounds = AABB(box.position+delta,box.size)
