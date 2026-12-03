class_name ReferenceText
extends Control
## Preserve the approved ink box; font line metrics must not enlarge its layout.
var text := ""
var font: Font
var font_size := 20
var ink := Color("#654725")
var centered := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(queue_redraw)

func _draw() -> void:
	if font == null or size.x <= 0: return
	var visible_text := text
	while visible_text.length() > 1 and font.get_string_size(visible_text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > size.x:
		visible_text = visible_text.left(visible_text.length()-2)+"…"
	var width := font.get_string_size(visible_text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var x := (size.x-width)/2 if centered else 0.0
	var baseline := (size.y-font.get_height(font_size))/2+font.get_ascent(font_size)
	draw_string(font,Vector2(x,baseline),visible_text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,ink)
