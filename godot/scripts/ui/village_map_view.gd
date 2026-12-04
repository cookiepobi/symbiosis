class_name VillageMapView
extends Control
## 마을 지도: 실제 맵 배치(map-layout.json)의 길·광장·우리·장소를 같은 좌표로 그린다 (600×370 기준).
## 장소 이름표를 누르면 picked(id)로 알려 줌 (지도 창에서 목적지 선택).

signal picked(id)

const MAP_ART: Texture2D = preload("res://assets/ui/map/village-windmill.png")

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
	return {"board":"stamp","shop": "shop", "breed": "heart", "dex": "book", "home": "sprout"}.get(str(id), "pin")


func _label_text(id) -> String:
	if str(id).begins_with("npc:"):
		for i in npcs.size():
			if "npc:" + npcs[i]["id"] == id:
				return "%s의 집" % npcs[i]["name"]
	return {"board":"게시판","shop": "사랑방", "breed": "사랑방", "dex": "도서관", "home": GameState.display_player_name()+"의 집"}.get(str(id), Locations.destination_name(id, npcs))


func _draw() -> void:
	_hits = []
	var k := minf(size.x / 600.0,size.y / 370.0)
	var off := (size-Vector2(600,370)*k)/2
	var P := func(v: Vector2) -> Vector2: return off+_illustrated_point(v)*k
	var art_path := "res://assets/ui/map/village-windmill.png"
	if ResourceLoader.exists(art_path):
		draw_texture_rect(MAP_ART,Rect2(off,Vector2(600,370)*k),false)
	else:
		draw_style_box(UIKit.sb("#d9e3ad",14),Rect2(off,Vector2(600,370)*k))
		_draw_terrain(k,off)
	var font := Fonts.title()
	var fs := int(clampf(14*k,10,15))
	var all := zones.filter(func(zone): return zone["id"] != "matchmaker")
	if not all.any(func(zone): return zone["id"] == "home"):
		all.append({"id":"home","x":pens["mine"]["cx"],"z":pens["mine"]["cz"]})
	for zone in all:
		var id = zone["id"]
		var point: Vector2 = P.call(Vector2(zone["x"],zone["z"]))
		var active: bool = id == selected
		var radius := clampf(10*k,9,15)
		if active and id == "home":
			draw_circle(point,radius+8,Color("#edf1ce"))
			draw_arc(point,radius+7,0,TAU,48,Color(UIKit.GREEN),2,true)
		draw_circle(point+Vector2(0,2),radius+2,Color(0.35,0.25,0.1,0.15))
		draw_circle(point,radius+2,Color("#fff7df"))
		draw_circle(point,radius,Color(UIKit.GREEN) if active else Color("#f5d36b"))
		if str(id).begins_with("npc:"):
			var number := "1"
			for i in npcs.size():
				if "npc:"+str(npcs[i]["id"]) == id: number = str(i+1)
			draw_string(font,point+Vector2(-radius,fs*.35),number,HORIZONTAL_ALIGNMENT_CENTER,radius*2,fs,Color.WHITE if active else Color(UIKit.INK))
		else:
			var icon := UIKit.icon_tex(zone_icon(id))
			if icon: draw_texture_rect(icon,Rect2(point-Vector2.ONE*radius*.65,Vector2.ONE*radius*1.3),false,Color.WHITE if active else Color(UIKit.INK))
		var hit := Rect2(point-Vector2.ONE*maxf(16,radius),Vector2.ONE*maxf(32,radius*2))
		if active:
			var text := _label_text(id)
			if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>140:
				while text.length()>1 and font.get_string_size(text+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>140: text = text.left(text.length()-1)
				text += "…"
			var tw := minf(140,font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x)
			var label_rect := Rect2(point+Vector2(-tw/2-9,-radius-fs-14),Vector2(tw+18,fs+9))
			label_rect.position.x = clampf(label_rect.position.x,off.x+4,off.x+600*k-label_rect.size.x-4)
			label_rect.position.y = maxf(off.y+4,label_rect.position.y)
			draw_style_box(UIKit.sb(UIKit.GREEN,99),label_rect)
			draw_string(font,label_rect.position+Vector2(9,fs+1),text,HORIZONTAL_ALIGNMENT_CENTER,tw,fs,Color.WHITE)
			hit = hit.merge(label_rect)
		if id == "home": hit = hit.merge(Rect2(point-Vector2(22,22),Vector2(44,44)))
		_hits.append({"rect":hit,"point":point,"id":id})
	var pp: Vector2 = P.call(player)
	draw_circle(pp,7*maxf(k,0.8)+2,Color("#fff8e6"))
	draw_circle(pp,7*maxf(k,0.8),Color("#b07845"))
	draw_circle(pp,3*maxf(k,0.8),Color("#ffe096"))


func _draw_terrain(k: float,off: Vector2) -> void:
	var P := func(v: Vector2) -> Vector2: return off+Locations.map_point(v)*k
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


func _get_tooltip(at_position: Vector2) -> String:
	var hit := _hit_at(at_position)
	return _label_text(hit["id"]) if not hit.is_empty() else ""

func _hit_at(position: Vector2) -> Dictionary:
	var nearest := INF
	var result := {}
	for hit in _hits:
		if not hit["rect"].has_point(position): continue
		var distance: float = position.distance_squared_to(hit["point"])
		if distance < nearest:
			nearest = distance
			result = hit
	return result


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit := _hit_at(event.position)
		if not hit.is_empty():
			picked.emit(hit["id"])
			accept_event()


## Calibrate the illustration's door/gate centers to the world-map projection.
## The same continuous projection is used for the player and destinations;
## travel still receives the original zone id and original world coordinates.
func _illustrated_point(world_point: Vector2) -> Vector2:
	var base := Locations.map_point(world_point)
	# Door and gate centers in the final, lightly cropped illustration.
	var targets := {"npc:n5":Vector2(.166,.291),"npc:n1":Vector2(.365,.291),
		"npc:n2":Vector2(.548,.264),"npc:n3":Vector2(.744,.303),
		"shop":Vector2(.888,.28),"npc:n4":Vector2(.246,.60),
		"dex":Vector2(.443,.608),"home":Vector2(.739,.642),"breed":Vector2(.27,.859)}
	var anchors := zones.duplicate()
	if not anchors.any(func(zone): return zone["id"] == "home"):
		anchors.append({"id":"home","x":pens["mine"]["cx"],"z":pens["mine"]["cz"]})
	var shift := Vector2.ZERO
	var total := 0.000001
	for anchor in anchors:
		if not targets.has(anchor["id"]): continue
		var source := Locations.map_point(Vector2(anchor["x"],anchor["z"]))
		var target: Vector2 = targets[anchor["id"]]*Vector2(600,370)
		var distance := base.distance_to(source)
		if distance < .01: return target
		var weight := 1.0/pow(maxf(1.0,distance),4)
		shift += (target-source)*weight
		total += weight
	return (base+shift/total).clamp(Vector2(10,10),Vector2(590,360))
