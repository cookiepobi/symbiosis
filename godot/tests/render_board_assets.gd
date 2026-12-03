extends SceneTree
var vp: SubViewport
var cam: Camera3D
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(2048,1536)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	root.add_child(vp)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.3
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0,1.92,10),Vector3(0,1.92,0))
	var board := Props.make({"asset":"village_notice_board"})
	vp.add_child(board)
	await _save("res://assets/ui/board/model-front.png")
	board.free()
	vp.size = Vector2i(1200,900)
	cam.size = 3.0
	cam.look_at_from_position(Vector3(0,1,8),Vector3(0,1,0))
	for i in 3:
		var cat := CatEngine.create_founder("winter-poster-%d" % i,{"sex":"F","specialChance":0.0})
		cat["costume"] = "santa"
		cat["chubby"] = i == 1
		cat["personality"] = null if i == 2 else 0
		cat["genome"] = Genetics.normalize(Genetics.parse_genotype("BBDDSS" if i == 1 else "BBDDss"),"F")
		cat["genome"]["O"] = ["O","O"] if i == 0 else ["o","o"]
		CatEngine.finalize_cat(cat)
		var model := CatModel.build(cat)
		model.rotation.y = -.12 if i == 0 else .12
		vp.add_child(model)
		if model is ModelCat and model.anim:
			model.anim.play(model._clip("idle"))
			model.anim.advance(.15)
		Thumbnails.studio_materials(model,cat)
		await _save("res://assets/ui/board/santa-%d.png" % i)
		model.free()
	quit()
func _save(path: String) -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await process_frame
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	assert(vp.get_texture().get_image().save_png(path)==OK)
	print("BOARD_ASSET ",path)
