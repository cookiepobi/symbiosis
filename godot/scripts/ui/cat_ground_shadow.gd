class_name CatGroundShadow
extends Control
## Contact ellipse aligned to the actual opaque feet in the preview texture.
var footprint := Rect2()
var accent := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	if footprint.size.x <= 0: return
	var points := PackedVector2Array()
	for i in 64:
		var angle := TAU * float(i) / 64
		points.append(footprint.get_center() + Vector2(cos(angle), sin(angle)) * footprint.size / 2)
	draw_colored_polygon(points, Color(0.25, 0.29, 0.10, 0.32))
	var inner := PackedVector2Array()
	for point in points:
		inner.append(footprint.get_center() + (point - footprint.get_center()) * Vector2(0.72, 0.6))
	draw_colored_polygon(inner, Color(0.28, 0.30, 0.11, 0.10))
	for i in 3:
		var a := -2.7 + i * 0.55
		var direction := Vector2(cos(a),sin(a))
		draw_line(accent+direction*12,accent+direction*22,Color("#f2c64b"),4,true)
