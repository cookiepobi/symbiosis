class_name PodiumBackdrop
extends Control
## Flat-bottom cloud silhouettes, matching the supplied six cloud references.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
func _draw() -> void:
	draw_style_box(UIKit.sb("#c6e5f1",24),Rect2(Vector2.ZERO,size))
	var specs := [[.05,.20,.24,0],[.43,.12,.20,1],[.77,.29,.18,2],[.13,.49,.15,3],[.65,.51,.20,5]]
	for spec in specs:
		_cloud(Vector2(size.x*spec[0],size.y*spec[1]),size.x*spec[2],minf(size.y*.14,size.x*spec[2]*.30),spec[3])
func _cloud(origin: Vector2,width: float,height: float,variant: int) -> void:
	origin.y = maxf(origin.y,height+7)
	var lobes: Array = [
		[[.25,.25,1.0],[.55,.21,.58],[.76,.22,.28]],
		[[.18,.18,.40],[.45,.22,.85],[.72,.25,.44]],
		[[.24,.20,.47],[.48,.24,.95],[.74,.25,.55]],
		[[.18,.18,.28],[.50,.20,.75],[.72,.26,.35]],
		[[.22,.20,.45],[.43,.28,1.0],[.76,.23,.50]],
		[[.20,.20,.40],[.45,.23,.70],[.74,.25,.45]]][variant]
	var points := PackedVector2Array([origin])
	for i in 81:
		var x := float(i)/80
		var top := 0.0
		for lobe in lobes:
			var distance: float = (x-lobe[0])/lobe[1]
			if absf(distance)<1: top = maxf(top,sqrt(1-distance*distance)*lobe[2])
		points.append(origin+Vector2(x*width,-top*height))
	points.append(origin+Vector2(width,0))
	draw_colored_polygon(points,Color("#fffaf0"))
