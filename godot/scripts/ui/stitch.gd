class_name Stitch
extends Control
## 바느질 땀 장식: 부모 안쪽에 둥근 점선 테두리 (수리·바느질 가게 느낌, 핑킹 가위 창과 짝)
## 부모 크기를 따라가고 마우스는 통과시킴.

var color := Color(1, 1, 1, 0.55)
var inset := 4.0
var radius := 10.0
var dash := 5.0
var gap := 3.5
var width := 1.4


static func add_to(parent: Control, col: Color, inset_px := 4.0, radius_px := 10.0, w := 1.4) -> Stitch:
	var s := Stitch.new()
	s.color = col
	s.inset = inset_px
	s.radius = radius_px
	s.width = w
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(s)
	return s


func _ready() -> void:
	var p := get_parent() as Control
	if p:
		p.resized.connect(_fit)
		_fit()


func _fit() -> void:
	var p := get_parent() as Control
	if p == null:
		return
	if not (p is Container):
		position = Vector2.ZERO
		size = p.size
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	# 컨테이너 안에 들어가면 내용 영역으로 밀리므로, 부모 전체를 기준으로 그림
	var p := get_parent() as Control
	var full := p.size if p else size
	var r := Rect2(Vector2(inset, inset) - position, full - Vector2(inset, inset) * 2)
	if r.size.x <= 2 or r.size.y <= 2:
		return
	var rad := minf(radius, minf(r.size.x, r.size.y) / 2.0)
	# 둥근 사각형 둘레를 점으로 따라감
	var pts := PackedVector2Array()
	var seg := 8
	var corners := [
		[Vector2(r.end.x - rad, r.position.y + rad), -PI / 2, 0.0],
		[Vector2(r.end.x - rad, r.end.y - rad), 0.0, PI / 2],
		[Vector2(r.position.x + rad, r.end.y - rad), PI / 2, PI],
		[Vector2(r.position.x + rad, r.position.y + rad), PI, PI * 1.5],
	]
	pts.append(Vector2(r.position.x + rad, r.position.y))
	for c in corners:
		var ctr: Vector2 = c[0]
		if c == corners[0]:
			pts.append(Vector2(r.end.x - rad, r.position.y))
		for i in seg + 1:
			var a: float = lerpf(c[1], c[2], float(i) / seg)
			pts.append(ctr + Vector2(cos(a), sin(a)) * rad)
	pts.append(Vector2(r.position.x + rad, r.position.y))
	# 점선으로
	var carry := 0.0
	var drawing := true
	for i in pts.size() - 1:
		var a2: Vector2 = pts[i]
		var b2: Vector2 = pts[i + 1]
		var len := a2.distance_to(b2)
		var t := 0.0
		while t < len:
			var room := (dash if drawing else gap) - carry
			var step := minf(room, len - t)
			if drawing:
				draw_line(a2.lerp(b2, t / len), a2.lerp(b2, (t + step) / len), color, width, true)
			t += step
			carry += step
			if carry >= (dash if drawing else gap) - 0.001:
				carry = 0.0
				drawing = not drawing
