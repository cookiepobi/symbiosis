extends SceneTree
## 성능 측정 (최적화 전후 비교용). 실제 저장은 건드리지 않음(메모리 저장소로 새 게임).
## 실행: NYANG_BENCH=1 godot --path godot --resolution 1280x720 -s res://tests/benchmark.gd
## 결과: 시작 시간, 장소별 평균·95% 프레임 시간, 그리기 호출 수, 길찾기 시간

const SPOTS := ["home", "plaza", "neighbors", "windmill"]
const MEASURE_SEC := 3.0

var main: Node
var results := {}


func _initialize() -> void:
	seed(3103)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_run.call_deferred()


func _frames(seconds: float) -> Dictionary:
	var times := []
	var draws := 0
	var prims := 0
	var cpu := 0.0
	var t0 := Time.get_ticks_usec()
	var last := t0
	while Time.get_ticks_usec() - t0 < seconds * 1e6:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		prims = maxi(prims, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		cpu += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	times.sort()
	var sum := 0.0
	for x in times:
		sum += x
	return {"avg_ms": sum / times.size(), "p95_ms": times[int(times.size() * 0.95)], "fps": 1000.0 / (sum / times.size()), "draw_calls": draws, "primitives": prims, "process_ms": cpu / times.size()}


func _spot(w: WorldView, name: String) -> Vector2:
	match name:
		"home":
			return Vector2(w.pens["mine"]["cx"], w.pens["mine"]["maxZ"] + 1.5)
		"plaza":
			return Vector2(0.5, 4.0)
		"neighbors":
			return Vector2(0, -16)
		"windmill":
			return Vector2(33.5,-16)
		_:
			return w.zone_pos(name)


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	while main.get("ui") == null:
		await process_frame
	await process_frame
	results["startup_ms"] = Time.get_ticks_msec() - t0
	var w: WorldView = main.world
	# Fixed appearance/behavior fixture; keep all benchmark mutations in MemoryStorage.
	var fixture_index := 0
	for id in main.g.cats:
		var cat := CatEngine.create_founder("benchmark-fixed-%d" % fixture_index,{"sex":"M" if fixture_index%2 == 0 else "F","birthTime":main.g.now()-2*Params.growth_ms(),"specialChance":0.0})
		cat["id"] = id
		main.g.cats[id] = cat
		fixture_index += 1
	main.ui._sync_world()
	await create_timer(1.0).timeout
	for s in SPOTS:
		var p := _spot(w, s)
		w.teleport(p.x, p.y)
		await create_timer(0.7).timeout
		results[s] = await _frames(MEASURE_SEC)
	# 고양이 30마리 더 (우리집): 모델 고양이 애니메이션·행동 부담. 게임 데이터에 넣어야 UI 동기화에서 지워지지 않음
	var g = main.g
	var base: Dictionary = g.my_cats()[0]
	for i in 30:
		var c: Dictionary = base.duplicate(true)
		c["id"] = "bench%d" % i
		c["seed"] = "bench%d" % i
		g.cats[c["id"]] = c
		g.mine.append(c["id"])
	var p2 := _spot(w, "home")
	w.teleport(p2.x, p2.y)
	var ts := Time.get_ticks_msec()
	main.ui._sync_world()
	results["spawn30_ms"] = Time.get_ticks_msec() - ts
	results["cats_in_world"] = w.cat_objs.size()
	await create_timer(1.0).timeout
	results["cats30"] = await _frames(MEASURE_SEC)
	# 길찾기: 시작 위치에서 모든 장소로
	var tp := Time.get_ticks_usec()
	var n := 0
	for z in w.zones:
		w.teleport(21, 10.6)
		w.go_to_zone(z["id"])
		n += 1
	results["path_avg_ms"] = (Time.get_ticks_usec() - tp) / 1000.0 / n
	w.cancel_journey()
	var timer := Time.get_ticks_usec()
	for i in 2000: w.ambient.update(1.0/60,i/60.0,w.player.position)
	results["ambient_2000_ms"] = (Time.get_ticks_usec()-timer)/1000.0
	timer = Time.get_ticks_usec()
	for i in 10000: Props.entry("red_hip_cottage")
	results["catalog_10000_ms"] = (Time.get_ticks_usec()-timer)/1000.0
	timer = Time.get_ticks_usec()
	for i in 10000: w.check_zones()
	results["stationary_zones_10000_ms"] = (Time.get_ticks_usec()-timer)/1000.0
	print("BENCH ", JSON.stringify(results))
	var out := OS.get_environment("NYANG_BENCH_OUT")
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(results, "  "))
	quit()
