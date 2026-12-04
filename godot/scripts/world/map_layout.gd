class_name MapLayout
extends RefCounted
## 웹 map-layout.js: 맵 배치 데이터. assets/web/map-layout.json이 있으면 그 배치로, 없으면 원래 마을 배치(DEFAULT)로.
## 기능(교배·보내기·돌봄·저장)은 여기 들어 있지 않음. 장소의 위치만 바뀌고 메뉴·도착 판정은 장소를 따라감.

const LAYOUT_PATH := "res://assets/web/map-layout.json"

## 걸어 다닐 수 있는 마을 범위 (키아트 v2 비율에 맞춰 넓힘)
const MAP_BOUNDS := {"minX": -40.0, "maxX": 40.0, "minZ": -34.0, "maxZ": 27.0}
const PLACE_IDS := ["home", "breed", "shop", "dex", "neighbors", "player"]
const PLACE_LOOKS := {"breed": ["model"], "shop": ["model"], "dex": ["model"], "home": ["fence", "shelter"], "neighbors": ["fence", "shelter"]}
## 우리집 '둥근 마당' 스타일: 둥근 잔디 바닥 + 울타리 + 뒤쪽 열린 집. 크기는 고정(우리 레벨과 무관)
const GARDEN := {"w": 16.0, "d": 14.0, "house": "red_hip_cottage", "fence": "wood_picket_fence"}
## 우리 최대 확장(Lv.8) 크기: world_view sync_pen과 같은 식
const PEN_MAX := {"w": 12.0 + 7 * 0.8, "d": 9.0 + 7 * 0.3}

static var _current: Dictionary = {}


static func default_layout() -> Dictionary:
	var paths := [
		{"x": 0, "z": 13, "w": 64, "d": 3}, {"x": -9, "z": 9, "w": 3, "d": 6}, {"x": 6, "z": 11, "w": 3, "d": 4}, {"x": 20, "z": 8.5, "w": 3, "d": 9},
		{"x": 0, "z": -2, "w": 3, "d": 30},
	]
	for x in [-24, -12, 0, 12, 24]:
		paths.append({"x": x, "z": -9, "w": 3, "d": 5})
	paths.append({"x": 0, "z": -10.4, "w": 54, "d": 2.4})
	return {
		"version": 1,
		"places": {
			"home": {"x": -9.0, "z": 2.0}, "breed": {"x": 6.0, "z": 8.0}, "shop": {"x": 20.0, "z": 3.0}, "dex": {"x": -23.0, "z": 4.0},
			"neighbors": {"x": 0.0, "z": -14.0}, "player": {"x": -1.0, "z": 13.0},
		},
		"paths": paths, "randomDecor": true, "props": [], "roads": [], "plazas": [],
	}


static func is_garden(place) -> bool:
	return place is Dictionary and place.get("style") == "garden"


static func _num(v, fallback: float) -> float:
	if v is float or v is int:
		return float(v)
	if v is String and v.is_valid_float():
		return v.to_float()
	return fallback


static func _round(v: float) -> float:
	return roundf(v * 1000.0) / 1000.0


## 자유 모양 마당: poly(울타리 윤곽 [[x,z],...]) · gate({x,z,w}) · 집 위치(hx,hz)
static func _shape_of(q) -> Dictionary:
	if not (q is Dictionary) or not (q.get("poly") is Array) or q["poly"].size() < 3:
		return {}
	var poly := []
	for p in q["poly"].slice(0, 40):
		poly.append([_round(_num(p[0], 0)), _round(_num(p[1], 0))])
	var o := {"poly": poly}
	if q.get("gate") is Dictionary:
		o["gate"] = {"x": _round(_num(q["gate"].get("x"), 0)), "z": _round(_num(q["gate"].get("z"), 0)), "w": _round(clampf(_num(q["gate"].get("w"), 3), 1.5, 8))}
	if q.has("hx"):
		o["hx"] = _round(_num(q["hx"], 0))
	if q.has("hz"):
		o["hz"] = _round(_num(q["hz"], 0))
	return o


## 손상되거나 일부만 있는 파일도 안전하게: 모르는 값은 기본값으로 (웹 normalizeLayout)
static func normalize(raw) -> Dictionary:
	var base := default_layout()
	if not (raw is Dictionary):
		return base
	var out := {"version": 1, "places": {}, "paths": [], "randomDecor": bool(raw.get("randomDecor", base["randomDecor"])), "props": [], "roads": [], "plazas": []}
	if raw.get("roads") is Array:
		for r in raw["roads"]:
			if r is Dictionary and r.get("pts") is Array and r["pts"].size() >= 2:
				var pts := []
				for q in r["pts"]:
					pts.append([_round(_num(q[0], 0)), _round(_num(q[1], 0))])
				out["roads"].append({"pts": pts, "w": _round(clampf(_num(r.get("w"), 3), 0.5, 20))})
	if raw.get("plazas") is Array:
		for q in raw["plazas"]:
			var kind: String = q.get("kind") if q.get("kind") in ["stone", "grass", "sand", "lawn", "paw"] else "sand"
			out["plazas"].append({"x": _round(_num(q.get("x"), 0)), "z": _round(_num(q.get("z"), 0)), "r": _round(clampf(_num(q.get("r"), 3), 0.5, 40)), "kind": kind})
	var places: Dictionary = raw.get("places") if raw.get("places") is Dictionary else {}
	for id in PLACE_IDS:
		var p = places.get(id)
		var d: Dictionary = base["places"][id]
		var o := {"x": _round(_num(p.get("x") if p is Dictionary else null, d["x"])), "z": _round(_num(p.get("z") if p is Dictionary else null, d["z"]))}
		if p is Dictionary:
			for key in PLACE_LOOKS.get(id, []):
				if p.get(key) is String and p[key] != "":
					o[key] = p[key]
			if (id == "home" or id == "neighbors") and p.get("style") == "garden":
				var dw := 16.0 if id == "home" else 11.0
				var dd := 14.0 if id == "home" else 9.0
				o["style"] = "garden"
				o["gw"] = _round(clampf(_num(p.get("gw"), dw), 6, 40))
				o["gd"] = _round(clampf(_num(p.get("gd"), dd), 6, 40))
				if id == "neighbors":
					o["gap"] = _round(clampf(_num(p.get("gap"), 3), 1, 20))
					if p.get("slots") is Array:
						var slots := []
						for q in p["slots"].slice(0, 5):
							var s := {"x": _round(_num(q.get("x"), 0)), "z": _round(_num(q.get("z"), 0))}
							if q.get("house") is String:
								s["house"] = q["house"]
							s.merge(_shape_of(q))
							if q.has("ry"):
								s["ry"] = _round(_num(q["ry"], 0))
							slots.append(s)
						o["slots"] = slots
				if p.has("hs"):
					o["hs"] = _round(clampf(_num(p["hs"], 1), 0.3, 2))
				if p.get("house") is String and p["house"] != "":
					o["house"] = p["house"]
				if p.has("hry"):
					o["hry"] = _round(_num(p["hry"], 0))
				if id == "home":
					o.merge(_shape_of(p))
			if o.has("model"):
				o["ry"] = _round(_num(p.get("ry"), 0))
				o["s"] = _round(clampf(_num(p.get("s"), 1), 0.1, 10))
		out["places"][id] = o
	if raw.get("paths") is Array:
		for p in raw["paths"]:
			out["paths"].append({"x": _round(_num(p.get("x"), 0)), "z": _round(_num(p.get("z"), 0)), "w": _round(maxf(0.5, _num(p.get("w"), 3))), "d": _round(maxf(0.5, _num(p.get("d"), 3)))})
	else:
		out["paths"] = base["paths"]
	if raw.get("props") is Array:
		for p in raw["props"]:
			if p is Dictionary and p.get("asset") is String:
				out["props"].append({"asset": p["asset"], "x": _round(_num(p.get("x"), 0)), "z": _round(_num(p.get("z"), 0)),
					"ry": _round(_num(p.get("ry"), 0)), "s": _round(clampf(_num(p.get("s"), 1), 0.1, 10))})
	# 계단식 지형: 가로 경계선마다 위쪽(above)·아래쪽(below) 높이, 계단(stairs) 자리
	if raw.get("terrain") is Dictionary and raw["terrain"].get("lines") is Array:
		var lines := []
		for L in raw["terrain"]["lines"].slice(0, 8):
			var line := {"z": _round(_num(L.get("z"), 0)), "above": _round(_num(L.get("above"), 0)), "below": _round(_num(L.get("below"), 0)), "stairs": []}
			if L.has("ramp"):
				line["ramp"] = _round(clampf(_num(L["ramp"], 1.05), 0.3, 4))
			if L.get("pts") is Array and L["pts"].size() >= 2:
				var pts := []
				for q in L["pts"].slice(0, 32):
					pts.append([_round(_num(q[0], 0)), _round(_num(q[1], 0))])
				line["pts"] = pts
			if L.get("stairs") is Array:
				for q in L["stairs"].slice(0, 12):
					line["stairs"].append({"x": _round(_num(q.get("x"), 0)), "w": _round(maxf(0.5, _num(q.get("w"), 3)))})
			lines.append(line)
		out["terrain"] = {"lines": lines}
	# 바닥 텍스처 (assets/web/textures/의 파일 이름). 없으면 예전처럼 단색·그린 잔디
	if raw.get("ground") is Dictionary:
		var ground := {}
		var re := RegEx.create_from_string("^[\\w.-]+$")
		for k in ["grass", "path", "plaza", "paw"]:
			if raw["ground"].get(k) is String and re.search(raw["ground"][k]) != null:
				ground[k] = raw["ground"][k]
		out["ground"] = ground
	return out


## 게임 시작 전에 한 번. 파일이 없거나 깨졌으면 기본 배치
static func current() -> Dictionary:
	if _current.is_empty():
		var raw = null
		if FileAccess.file_exists(LAYOUT_PATH):
			raw = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
		if raw == null:
			push_warning("맵 배치 파일을 읽지 못해 기본 배치를 사용합니다.")
		_current = normalize(raw)
	return _current


static func set_layout(raw) -> Dictionary:
	_current = normalize(raw)
	return _current


## 장소 모양(건물·울타리·쉼터)에 쓴 에셋 id
static func place_asset_ids(layout: Dictionary) -> Array:
	var ids := []
	for p in layout["places"].values():
		for k in ["model", "fence", "shelter", "house"]:
			if p.get(k):
				ids.append(p[k])
		if is_garden(p):
			ids.append_array([GARDEN["house"], GARDEN["fence"]])
		for q in p.get("slots", []):
			if q.get("house"):
				ids.append(q["house"])
	return ids
