class_name FamilyLinks
extends Control
## Family rows connect through real geometry instead of a text glyph.
var pairs := 1

func _ready() -> void:
	custom_minimum_size.y = 24
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	for i in pairs:
		var left := size.x*(float(i)/pairs+0.125/pairs*2)
		var right := size.x*(float(i)/pairs+0.375/pairs*2)
		var mid := (left+right)/2
		var points := PackedVector2Array([Vector2(left,1),Vector2(left,9),Vector2(right,9),Vector2(right,1)])
		draw_polyline(points,Color("#c4b57b"),1.5,true)
		draw_line(Vector2(mid,9),Vector2(mid,size.y-2),Color("#c4b57b"),1.5,true)
		draw_circle(Vector2(mid,size.y-3),2.3,Color("#f0ca62"))
