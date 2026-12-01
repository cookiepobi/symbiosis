class_name WaveBand
extends Control
## Piece by Piece 상점 패널 머리처럼: 민트 띠 + 아래쪽 물결(스캘럽) 가장자리.

var color := Color("#d6edd9")
var wave := 9.0
var round_top_left := 22.0


func _draw() -> void:
	var h := size.y - wave
	# 위쪽 둥근 모서리(왼쪽만) + 사각 띠
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = int(round_top_left)
	sb.corner_radius_top_right = int(round_top_left)
	sb.anti_aliasing = true
	draw_style_box(sb, Rect2(0, 0, size.x, h + 1))
	# 물결: 반원들을 나란히
	var n := maxi(1, int(round(size.x / (wave * 2.2))))
	var step := size.x / n
	for i in n:
		draw_circle(Vector2(step * (i + 0.5), h), step / 2.0, color)
