class_name NotebookRings
extends Control
## 컨셉 시트의 도감·유전 화면처럼 패널 왼쪽 테두리에 스프링 고리를 그린다.

var gap := 26.0


func _draw() -> void:
	var n := mini(5, maxi(2, int(floor((size.y - 20) / gap))))
	var spacing := minf(58.0, (size.y - 24) / maxf(1, n - 1))
	var y0 := (size.y - (n - 1) * spacing) / 2.0
	var line := Color(UIKit.OUTLINE)
	for i in n:
		var y := y0 + i * spacing
		# 구멍
		draw_circle(Vector2(size.x - 4, y), 3.2, Color("#d9c29c"))
		# 고리 (둥근 사각형 느낌의 두꺼운 선)
		var pts := PackedVector2Array([Vector2(size.x - 4, y), Vector2(size.x - 10, y - 5), Vector2(3, y - 5), Vector2(0.5, y - 1), Vector2(0.5, y + 1), Vector2(3, y + 5), Vector2(size.x - 10, y + 5)])
		draw_polyline(pts, line, 3.6, true)
		draw_polyline(pts, Color("#fff7e6"), 1.6, true)
