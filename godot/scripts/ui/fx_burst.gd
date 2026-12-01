class_name FxBurst
extends Control
## 화면 이펙트: 짧은 선이 바깥으로 퍼지는 빛 (컨셉 시트 16·17의 반짝 선) + 선택 아이콘이 톡 튀어 오름
## 클릭 지점, 도착, 돌봄 하트 등에 씀. 끝나면 스스로 사라짐.

var color := Color("#f6c445")
var lines := 8
var r0 := 6.0
var r1 := 22.0
var width := 2.6
var life := 0.45
var icon: Texture2D
var icon_size := 26.0
var rise := 0.0       # 아이콘이 떠오르는 거리
var ring := false     # 동그란 고리도 같이
var t := 0.0


static func spawn(parent: Control, pos: Vector2, opts := {}) -> FxBurst:
	var b := FxBurst.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in opts:
		b.set(k, opts[k])
	b.position = pos
	b.size = Vector2.ZERO
	parent.add_child(b)
	return b


func _process(delta: float) -> void:
	t += delta
	if t >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := clampf(t / life, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)   # ease out
	var a := 1.0 - k * k
	var col := Color(color, a)
	for i in lines:
		var ang := TAU * i / lines - PI / 2 + (0.0 if i % 2 == 0 else 0.12)
		var d := Vector2(cos(ang), sin(ang))
		var inner := lerpf(r0, r1 * 0.75, e)
		var outer := lerpf(r0 + 4, r1, e) * (1.0 if i % 2 == 0 else 0.8)
		if outer > inner:
			draw_line(d * inner, d * outer, col, width * (1.0 - k * 0.5), true)
	if ring:
		draw_arc(Vector2.ZERO, lerpf(r0, r1 * 0.9, e), 0, TAU, 32, Color(1, 1, 1, a * 0.8), 1.8, true)
	if icon:
		var pop := 1.0 + 0.35 * sin(minf(1.0, k * 2.2) * PI)
		var sz := icon_size * pop
		var off := Vector2(0, -rise * e)
		draw_texture_rect(icon, Rect2(off - Vector2(sz, sz) / 2, Vector2(sz, sz)), false, Color(1, 1, 1, minf(1.0, a * 1.6)))
