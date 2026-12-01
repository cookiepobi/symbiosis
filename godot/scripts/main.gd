extends Node
## 웹 main.js + recovery.js: 저장을 불러오고(실패하면 원본을 보호하는 복구 화면) 월드와 UI를 시작한다.

var g: GameState
var world: WorldView
var ui: GameUI
var audio: GameAudio
var layer: CanvasLayer
var dev := false
var title: Control


func _ready() -> void:
	var scale := DisplayServer.screen_get_scale()
	if OS.has_feature("web"):
		scale = float(JavaScriptBridge.eval("window.devicePixelRatio || 1", true))
	get_window().content_scale_factor = maxf(1.0, scale)
	AssetPreload.start(AssetPreload.game_assets())   # 최적화: 큰 모델을 여러 스레드에서 미리 불러옴
	add_child(Thumbnails.new())
	audio = GameAudio.new()
	add_child(audio)
	layer = CanvasLayer.new()
	add_child(layer)
	dev = "--dev" in OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		var host := str(JavaScriptBridge.eval("location.hostname", true))
		var q := str(JavaScriptBridge.eval("location.search", true))
		dev = host in ["localhost", "127.0.0.1", "[::1]"] and q.contains("dev=1")
	var capture := OS.get_environment("NYANG_CAPTURE") != "" or OS.get_environment("NYANG_BENCH") != ""
	g = GameState.new(GameState.MemoryStorage.new() if capture else null)   # 화면 캡처 실행은 실제 저장을 건드리지 않음
	GameState.current = g
	if g.load_game():
		_start()
	elif g.load_issue != null:
		_show_recovery()
	else:
		g.new_game()
		_start()


func _start() -> void:
	g.tick()
	g.save()
	world = WorldView.new()
	add_child(world)
	await get_tree().process_frame
	ui = GameUI.new()
	ui.setup(g, world, audio, dev)
	layer.add_child(ui)
	if OS.get_environment("NYANG_CAPTURE") != "":
		if OS.get_environment("NYANG_TITLE") != "":
			_show_title()
		_capture_steps(OS.get_environment("NYANG_CAPTURE"), OS.get_environment("NYANG_STEPS"))
	elif OS.get_environment("NYANG_BENCH") == "":
		_show_title()


## 시작 화면: 마을 위에 로고만. 화면을 누르거나 아무 키나 누르면 게임으로
func _show_title() -> void:
	world.enabled = false
	title = Control.new()
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(title)
	var dim := ColorRect.new()
	dim.color = Color(1.0, 0.97, 0.9, 0.28)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(dim)
	var logo: Control = GameUI.make_logo(200)
	title.add_child(logo)
	var place := func():
		var vp := title.get_viewport_rect().size
		var w := minf(vp.x * 0.72, 560.0)
		var h: float = w * logo.custom_minimum_size.y / maxf(1.0, logo.custom_minimum_size.x)
		logo.size = Vector2(w, h)
		logo.pivot_offset = logo.size / 2
		logo.position = (vp - logo.size) / 2 - Vector2(0, vp.y * 0.04)
	place.call()
	title.resized.connect(place)
	logo.scale = Vector2(0.92, 0.92)
	logo.modulate.a = 0
	var tw := title.create_tween()
	tw.tween_property(logo, "modulate:a", 1.0, 0.5)
	tw.parallel().tween_property(logo, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var bob := title.create_tween().set_loops()
	bob.tween_property(logo, "position:y", 6.0, 1.4).as_relative().set_trans(Tween.TRANS_SINE)
	bob.tween_property(logo, "position:y", -6.0, 1.4).as_relative().set_trans(Tween.TRANS_SINE)
	title.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			_leave_title())


func _leave_title() -> void:
	if title == null:
		return
	var t := title
	title = null
	world.enabled = true
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := t.create_tween()
	tw.tween_property(t, "modulate:a", 0.0, 0.35)
	tw.tween_callback(t.queue_free)


## 개발용: NYANG_CAPTURE=파일경로 NYANG_STEPS="home,shot,breed,shot" 로 화면을 찍고 종료
func _capture_steps(path: String, steps: String) -> void:
	var n := 0
	var sz := OS.get_environment("NYANG_SIZE")
	if sz != "":
		var wh := sz.split("x")
		get_window().size = Vector2i(int(wh[0]), int(wh[1]))
	for step in (steps if steps != "" else "shot").split(","):
		await get_tree().create_timer(1.5).timeout
		match step:
			"shot":
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%d.png" % n))
				n += 1
			"home", "breed", "shop", "dex", "npc":
				if step == "home":
					ui._open_panel("home")
				else:
					var zp = world.zone_pos(("npc:" + g.npcs[0]["id"]) if step == "npc" else step)
					if zp != null:
						world.teleport(zp.x, zp.y)
			"close":
				ui._close_panel()
				ui._close_modal()
			"map":
				ui._show_map()
			"care":
				ui._open_care(g.mine[g.mine.size() - 1])
			"settings":
				ui._show_settings()
			"pen":
				ui._toggle_pop("pen")
			"income":
				ui._toggle_pop("income")
			"upgrade":
				ui._act("upgradepen")
			"full":
				ui._show_full_notice()
			"pick":
				var f = g.my_cats().filter(func(c): return c["sex"] == "M")[0]
				var m = g.my_cats().filter(func(c): return c["sex"] == "F")[0]
				ui.U["breed"]["father"] = f["id"]
				ui.U["breed"]["mother"] = m["id"]
				ui.render()
			"confirm":
				ui._confirm_breed()
			"sell":
				ui.U["shopMode"] = "sell"
				ui.U["sellSel"] = g.mine[0]
				ui.render()
			"shopdetail":
				ui.U["shopMode"] = "buy"
				ui.U["shopSel"] = g.shop[0] if not g.shop.is_empty() else null
				ui.render()
			"trade":
				var nn: Dictionary = g.npcs[0]
				ui._open_trade(nn["id"], nn["cats"][0])
			"dexdetail":
				ui.U["dexSel"] = g.mine[0]
				ui.render()
			"homedetail":
				ui.U["homeMode"] = "detail"
				ui.render()
			"gene":
				ui.U["detailTab"] = "gene"
				ui.render()
			"family":
				ui.U["detailTab"] = "family"
				ui.render()
			"gate":
				var pen: Dictionary = world.pens["mine"]
				world.teleport(pen["maxX"], pen["gate"].y + 1.0)
			"tray":
				var tp: Vector3 = world.litter_tray.global_position
				world.teleport(tp.x + 0.8, tp.z + 1.6)
			"atbreed":
				var zb = world.zone_pos("breed")
				world.teleport(zb.x, zb.y)
			"gonav":
				ui._navigate("shop")
			"fxcare", "fxclick", "fxarrive":
				var cid = g.mine[g.mine.size() - 1]
				if step == "fxcare":
					ui._open_care(cid)
					await get_tree().create_timer(0.6).timeout
					ui._do_daily(cid, "pet")
				elif step == "fxclick":
					var pp: Vector2 = world.player_xz() + Vector2(2.5, 1.5)
					world.fx.click_ripple(pp)
					var sp: Vector2 = world.camera.unproject_position(Vector3(pp.x, world.T(pp.x, pp.y), pp.y))
					FxBurst.spawn(ui.click_layer, sp, {"lines": 8, "r0": 5, "r1": 18, "width": 2.4, "life": 0.38, "color": Color("#f6c445"), "ring": true})
				else:
					world.fx.arrive_burst(world.player_xz())
					world.hooks["on_arrive"].call("shop")
				await get_tree().create_timer(0.18).timeout
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%d.png" % n))
				n += 1
			"skipbreed":
				ui.breed_stage.clear()
			"mobile":
				get_window().size = Vector2i(430, 900)
			"detail":
				ui._show_detail(g.mine[0], false)
			"lab":
				ui._open_lab()
				await get_tree().process_frame
			"labrun":
				var lab = ui.lab_layer.get_child(0)
				lab._preset("all")
				lab.count_opt.select(2)
				await lab._run()
				await get_tree().process_frame
				lab.get_child(1).scroll_vertical = 1400
			"breedrun":
				g.coins = 9999
				var f = g.my_cats().filter(func(c): return c["sex"] == "M")[0]
				var m = g.my_cats().filter(func(c): return c["sex"] == "F")[0]
				ui.U["breed"]["father"] = f["id"]
				ui.U["breed"]["mother"] = m["id"]
				ui._run_breed()
			"skip":
				g.skip_time(86400e3)
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if ui == null or world == null:
		return
	if title != null:
		if event is InputEventKey and event.pressed and not event.echo:
			_leave_title()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		if event.pressed and event.keycode == KEY_ESCAPE:
			if ui.handle_escape():
				get_viewport().set_input_as_handled()
			return
		if ui.handle_shortcut(event):
			get_viewport().set_input_as_handled()
			return
		if (not event.pressed or world.enabled) and world.handle_key(event):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton or event is InputEventMouseMotion:
		world.handle_pointer(event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if world:
			world.keys = {}
		if ui:
			ui.stick_release()
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if audio:
			audio.visibility(true)
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		if audio:
			audio.visibility(false)


# ───── 복구 화면 ─────
func _show_recovery() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UIKit.base_theme()
	layer.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color("#e8eedf")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var status := UIKit.label("", 14, "#d6644a")
	var confirm_box := UIKit.vbox([UIKit.label("원본을 먼저 내려받아 보관해 주세요. 새 게임을 시작하면 기존 저장을 교체합니다.", 15)])
	confirm_box.visible = false
	var raw = g.load_issue["raw"]
	var download := UIKit.button("원본 저장 내려받기", func(): _save_file(str(raw), "냥냥-원본저장-복구용.json"))
	download.disabled = raw == null
	var restore := UIKit.button("백업으로 복구", func(): _open_file(func(text):
		var err := g.import_save(text)
		if err != "":
			status.text = err
			return
		root.queue_free()
		_start()))
	var fresh := UIKit.button("새 게임 시작", func(): confirm_box.visible = true, "gray")
	confirm_box.add_child(UIKit.row([UIKit.button("취소", func(): confirm_box.visible = false, "gray"), UIKit.button("원본 교체하고 새 게임 시작", func():
		g.reset()
		root.queue_free()
		_start(), "peach")]))
	var dialog := UIKit.box([UIKit.h2("💾 저장 파일을 보호하고 있어요", 24), UIKit.label(g.load_issue["message"], 15),
		UIKit.hint("원본을 내려받거나, 이전에 백업한 정상 저장을 불러올 수 있어요. 새 게임을 선택하기 전까지 기존 저장은 바뀌지 않습니다."),
		UIKit.row([download, restore, fresh]), confirm_box, status], UIKit.PANEL, "#ffffff", 32, 6, 22)
	dialog.custom_minimum_size = Vector2(minf(640, get_viewport().get_visible_rect().size.x * 0.94), 0)
	center.add_child(dialog)


func _save_file(text: String, name: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(), name, "application/json")
		return
	var dlg := FileDialog.new()
	dlg.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dlg.access = FileDialog.ACCESS_FILESYSTEM
	dlg.current_file = name
	dlg.use_native_dialog = true
	dlg.file_selected.connect(func(path):
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_string(text))
	add_child(dlg)
	dlg.popup_centered()


func _open_file(cb: Callable) -> void:
	var dlg := FileDialog.new()
	dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dlg.access = FileDialog.ACCESS_FILESYSTEM
	dlg.filters = PackedStringArray(["*.json"])
	dlg.use_native_dialog = true
	dlg.file_selected.connect(func(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f and f.get_length() <= 10 * 1024 * 1024:
			cb.call(f.get_as_text()))
	add_child(dlg)
	dlg.popup_centered()
