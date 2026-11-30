extends "res://tests/test_case.gd"
## 맵 배치(map-layout.json)·지형·배경 에셋·모델 고양이 털색 (웹 map-layout.js · terrain.js · props.js · model-cat.js)


func test_layout_file_loads() -> void:
	var L := MapLayout.current()
	for id in MapLayout.PLACE_IDS:
		check(L["places"].has(id), "장소 누락: " + id)
	check(L["props"].size() > 300, "배경 에셋 배치 수")
	check(not L["roads"].is_empty(), "곡선 흙길")
	check(L.has("terrain") and L["terrain"]["lines"].size() == 3, "계단식 지형 경계선 3개")
	check_eq(L["places"]["home"].get("style"), "garden", "우리집 둥근 마당")
	check_eq(L["places"]["neighbors"]["slots"].size(), 5, "이웃 집 5자리")
	check_eq(L["places"]["dex"].get("model"), "book_library_hut", "도서관 에셋")
	check_eq(L.get("ground", {}).get("grass"), "grass_soft.png", "잔디 텍스처")


func test_layout_normalize_is_safe() -> void:
	var base := MapLayout.normalize(null)
	check_eq(base["places"]["home"], {"x": -9.0, "z": 2.0}, "기본 배치")
	var odd := MapLayout.normalize({"places": {"home": {"x": "5", "z": null, "style": "garden", "gw": 99}}, "props": [{"asset": 3}, {"asset": "fir_tree", "s": 50}],
		"plazas": [{"x": 1, "z": 2, "r": 0.1, "kind": "lava"}], "ground": {"grass": "../evil.png"}})
	check_eq(odd["places"]["home"]["x"], 5.0, "숫자 문자열")
	check_eq(odd["places"]["home"]["z"], 2.0, "빈 값은 기본값")
	check_eq(odd["places"]["home"]["gw"], 40.0, "마당 크기 상한")
	check_eq(odd["props"].size(), 1, "이름 없는 에셋은 버림")
	check_eq(odd["props"][0]["s"], 10.0, "크기 상한")
	check_eq(odd["plazas"][0]["kind"], "sand", "모르는 바닥 종류")
	check_eq(odd["plazas"][0]["r"], 0.5, "반지름 하한")
	check(not odd["ground"].has("grass"), "경로가 들어간 텍스처 이름은 버림")


func test_terrain_levels_and_stairs() -> void:
	var t := Terrain.make(MapLayout.current()["terrain"])
	check(t.enabled, "지형 켜짐")
	check_near(t.height(0, -33), 3.888, 0.001, "맨 위층")
	check_near(t.height(0, -20), 2.592, 0.001, "둘째 층")
	check_near(t.height(0, 0), 1.296, 0.001, "광장 층")
	check_near(t.height(0, 25), 0.0, 0.001, "맨 아래층")
	# 계단 자리(x=3)는 경계(z≈13.6)를 1.6 반폭 비탈로, 축대 자리(x=-20)는 0.28 반폭 절벽으로 이어짐
	var line_z := 13.6 + (14.2 - 13.6) * 3.0 / 8.0
	check(t.height(3, line_z - 1.0) < 1.296 - 0.05, "계단 비탈은 미리 내려감")
	check_near(t.height(-30, 9.6 - 1.0), 1.296, 0.001, "절벽 위는 평평")
	check_near(Terrain.make(null).height(5, 5), 0.0, 0.0, "지형 없음")


func test_prop_scale_and_colliders() -> void:
	check_near(Props.asset_scale("fir_tree"), 2.4 * 0.85, 1e-6, "나무 분류 배율")
	check_near(Props.asset_scale("red_hip_cottage"), 2.4, 1e-6, "건물 배율")
	var trunk = Props.collider({"asset": "apple_tree", "x": 1.0, "z": 2.0, "s": 1.0})
	check(trunk != null, "줄기 충돌")
	if trunk != null:
		check_near(trunk[1] - trunk[0], 2 * 0.16 * Props.asset_scale("apple_tree"), 1e-6, "줄기 폭")
	check_eq(Props.collider({"asset": "tall_grass_clump", "x": 0.0, "z": 0.0}), null, "풀은 통과")
	var house = Props.collider({"asset": "red_hip_cottage", "x": 0.0, "z": 0.0, "ry": PI / 2}, true)
	var e := Props.entry("red_hip_cottage")
	check_near(house[1] - house[0], (e["bbox"]["max"][2] - e["bbox"]["min"][2]) * 2.4, 1e-4, "90도 돌린 집 폭")


func test_map_point_covers_village() -> void:
	var b := MapLayout.MAP_BOUNDS
	for p in [Vector2(b["minX"], b["minZ"]), Vector2(b["maxX"], b["maxZ"])]:
		var m := Locations.map_point(p)
		check(m.x > 0 and m.x < 600 and m.y > 0 and m.y < 370, "지도 안: %s" % p)
	check_near(Locations.map_point(Vector2(-42, -36)).x, 0.0, 1e-4, "왼쪽 위 = 여백 2")


func test_model_cat_coat_names() -> void:
	check_eq(ModelCat.coat_name({"ph": {"base": "lilac", "bicolor": true}}), "lilac_bicolor", "바이컬러")
	check_eq(ModelCat.coat_name({"ph": {"base": "black", "bicolor": false}}), "black", "단색")
	for base in ["black", "blue", "chocolate", "lilac"]:
		for bi in [false, true]:
			check(ModelCat.coat_texture(ModelCat.coat_name({"ph": {"base": base, "bicolor": bi}})) != null, "털색 텍스처: %s %s" % [base, bi])


func test_navigation_index_matches_full_scan() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var obstacles := []
	for i in 120:
		var x := rng.randf_range(-35, 35)
		var z := rng.randf_range(-30, 22)
		obstacles.append([x, x + rng.randf_range(0.3, 4), z, z + rng.randf_range(0.3, 4)])
	var found := 0
	for i in 15:
		var a := Vector2(rng.randf_range(-38, 38), rng.randf_range(-32, 25))
		var b := Vector2(rng.randf_range(-38, 38), rng.randf_range(-32, 25))
		var path := Navigation.find_path(a, b, obstacles, MapLayout.MAP_BOUNDS)
		if path.is_empty():
			continue
		found += 1
		var prev := a
		for q in path:
			check(Navigation.segment_clear(prev, q, obstacles), "경로가 장애물을 지나감")
			prev = q
		check_eq(path[path.size() - 1], b, "도착점")
	check(found > 5, "대부분 길을 찾음")


func test_terrain_grid_matches_height() -> void:
	var t := Terrain.make(MapLayout.current()["terrain"])
	var grid := t.height_grid(-85.0, -65.0, 0.5, 340, 260)
	var worst := 0.0
	for iz in range(0, 261, 3):
		for ix in range(0, 341, 3):
			worst = maxf(worst, absf(grid[iz * 341 + ix] - t.height(-85.0 + ix * 0.5, -65.0 + iz * 0.5)))
	check(worst < 1e-5, "격자 높이 = height() (최대 차 %f)" % worst)
