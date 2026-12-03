class_name CapsuleButtonArt
extends Control
## Keep the SVG's rounded end caps proportional to height; stretch only its middle.
var texture: Texture2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	if texture == null or size.x<=0 or size.y<=0: return
	var source := Vector2(texture.get_size())
	var cap := source.y/2
	var end_width := minf(size.x/2,cap*size.y/source.y)
	draw_texture_rect_region(texture,Rect2(0,0,end_width,size.y),Rect2(0,0,cap,source.y))
	if size.x>2*end_width:
		draw_texture_rect_region(texture,Rect2(end_width,0,size.x-2*end_width,size.y),Rect2(cap,0,source.x-2*cap,source.y))
	draw_texture_rect_region(texture,Rect2(size.x-end_width,0,end_width,size.y),Rect2(source.x-cap,0,cap,source.y))
