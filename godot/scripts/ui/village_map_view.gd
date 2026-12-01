class_name VillageMapView
extends Control
## 마을 지도: 실제 맵 배치(map-layout.json)의 길·광장·우리·장소를 같은 좌표로 그린다 (600×370 기준).
## 장소 이름표를 누르면 picked(id)로 알려 줌 (지도 창에서 목적지 선택).

signal picked(id)

var pens: Dictionary
var zones: Array
var player: Vector2
var npcs: Array
var selected = null
var _hits: Array = []   # [{rect, id}]


func setup(p: Dictionary, z: Array, pl: Vector2, n: Array) -> VillageMapView:
	pens = p
	zones = z
	player = pl
	npcs = n
	custom_minimum_size = Vector2(0, 230)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return self


static func zone_icon(id) -> String:
	if str(id).begins_with("npc:"):
		return "home"
	return {"shop": "shop", "breed": "heart", "dex": "book", "home": "fence"}.get(str(id), "pin")


func _label_text(id) -> String:
	if str(id).begins_with("npc:"):
		for i in npcs.size():
			if "npc:" + npcs[i]["id"] == id:
				return "이웃집 %s" % ["①", "②", "③", "④", "⑤", "⑥", "⑦"][mini(i, 6)]
	return {"shop": "동물샵", "breed": "교배소", "dex": "도서관", "home": "우리 집"}.get(str(id), Locations.destination_name(id, npcs))


func _draw() -> void:
	_hits = []
	var k := minf(size.x / 600.0, size.y / 370.0)
	var off := Vector2((size.x - 600 * k) / 2, (size.y - 370 * k) / 2)
	var P := func(v: Vector2) -> Vector2: return off + Locations.map_point(v) * k
	draw_style_box(UIKit.sb("#cfe5b8", int(14 * k), 3, UIKit.OUTLINE), Rect2(off, Vector2(600, 370) * k))
	var road := Color("#ead7ae")
	var MB := Locations.map_rect()
	var L := MapLayout.current()
	# 나무(배경 에셋) 위치를 작은 초록 점으로
	for pr in L.get("props", []):
		var a: String = str(pr.get("asset", ""))
		if a.contains("tree") or a.contains("fir") or a.contains("bush"):
			var q: Vector2 = P.call(Vector2(pr["x"], pr["z"]))
			draw_circle(q, (5.5 if a.contains("tree") or a.contains("fir") else 3.5) * k, Color("#9cc884"))
	for rd in L.get("roads", []):
		var pts := PackedVector2Array()
		for q in rd["pts"]:
			pts.append(P.call(Vector2(q[0], q[1])))
		var wpx: float = rd["w"] / MB.size.x * 600 * k
		draw_polyline(pts, road, wpx, true)
		for q in pts:
			draw_circle(q, wpx / 2, road)
	for q in L.get("plazas", []):
		if q["kind"] != "grass":
			draw_circle(P.call(Vector2(q["x"], q["z"])), q["r"] / MB.size.x * 600 * k, Color("#f1e6d2") if q["kind"] == "stone" else road)
	for r0 in L["paths"]:
		var a: Vector2 = P.call(Vector2(r0["x"] - r0["w"] / 2, r0["z"] - r0["d"] / 2))
		draw_style_box(UIKit.sb(road, int(4 * k)), Rect2(a, Vector2(r0["w"] / MB.size.x * 600, r0["d"] / MB.size.y * 370) * k))
	for pen in pens.values():
		var p0: Vector2 = P.call(Vector2(pen["cx"] - pen["w"] / 2, pen["cz"] - pen["d"] / 2))
		var r := Rect2(p0, Vector2(pen["w"] / MB.size.x * 600, pen["d"] / MB.size.y * 370) * k)
		draw_style_box(UIKit.sb("#f7e7bf" if pen["id"] == "mine" else "#eadfbe", int(8 * k), 1, "#d3b98c"), r)
	var font := Fonts.title()
	var fs := int(clampf(19 * k, 10, 15))
	var all := zones.duplicate()
	all.append({"id": "home", "x": pens["mine"]["cx"], "z": pens["mine"]["cz"]})
	for zone in all:
		var id = zone["id"]
		var p: Vector2 = P.call(Vector2(zone["x"], zone["z"]))
		var npc: bool = str(id).begins_with("npc:")
		var sel: bool = id == selected
		# 장소 표시: 크림 원 + 갈색 테두리 + 선 아이콘 (컨셉 지도처럼)
		var rr := (11.0 if not npc else 9.0) * maxf(k, 0.7)
		draw_circle(p, rr + 2, Color(UIKit.GREEN_D) if sel else Color(UIKit.OUTLINE))
		draw_circle(p, rr, Color(UIKit.GREEN) if sel else Color("#fff8ea"))
		var tex := UIKit.icon_tex(zone_icon(id))
		if tex:
			draw_texture_rect(tex, Rect2(p - Vector2(rr, rr) * 0.7, Vector2(rr, rr) * 1.4), false, Color.WHITE if sel else Color(UIKit.INK))
		var text := _label_text(id)
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var box := Rect2(p + Vector2(-tw / 2 - 7, -(fs + 6) - rr - 4), Vector2(tw + 14, fs + 6))
		draw_style_box(UIKit.sb(UIKit.GREEN if sel else "#fffdf6", 99, 2, UIKit.GREEN_D if sel else UIKit.OUTLINE), box)
		draw_string(font, box.position + Vector2(7, fs + 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE if sel else Color(UIKit.INK))
		if id != "home":
			_hits.append({"rect": box.grow(4).merge(Rect2(p - Vector2(10, 10), Vector2(20, 20))), "id": id})
	var pp: Vector2 = P.call(player)
	draw_circle(pp, 8 * k + 2, Color.WHITE)
	draw_circle(pp, 8 * k, Color("#4a8fd6"))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for h in _hits:
			if h["rect"].has_point(event.position):
				picked.emit(h["id"])
				accept_event()
				return
