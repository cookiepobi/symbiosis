class_name WaveBand
extends Control
## 종이 패널 공통 머리: 물결 점선 + 작은 잎 장식.

const LEAF: Texture2D = preload("res://assets/ui/reference/leaf-right.svg")

var color := Color(UIKit.MINT_BAND)
var wave := 3.0
var round_top_left := 22.0


func _draw() -> void:
	# Paper header: a quiet stitched wave and one small illustrated sprig.
	if size.x >= 420: draw_texture_rect(LEAF,Rect2(size.x-90,22,29,27),false)
