extends SceneTree
func _init() -> void:
	for name in ["collection", "showcase", "pocket"]:
		var image := Image.new()
		var result := image.load_svg_from_string(FileAccess.get_file_as_string("res://assets/ui/paper/" + name + ".svg"))
		assert(result == OK)
		var imported: Texture2D = load("res://assets/ui/paper/" + name + ".svg")
		print(name," imported ",imported.get_width(),"x",imported.get_height()," ",imported.get_image().get_pixel(0,0))
		imported.get_image().save_png("../output/ui-proposals-dec03/imported-" + name + ".png")
		assert(image.save_png("../output/ui-proposals-dec03/shape-" + name + ".png") == OK)
	quit()
