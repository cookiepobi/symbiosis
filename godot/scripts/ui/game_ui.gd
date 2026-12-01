class_name GameUI
extends Control
## 게임 화면 UI (2026-12 개편 · MEOW VILLAGE 컨셉 시트).
## - 줄인 HUD: 왼쪽 위 로고, 오른쪽 위 냥(누르면 수입 받기)·설정, 왼쪽 아래 [내 고양이][지도] (+ 장소 근처면 장소 버튼)
## - 장소 패널(내 고양이·교배·동물샵·이웃·도감)은 오른쪽(가로) / 아래 시트(세로·모바일)
## - 돌봄 카드, 우리 관리 팝업, 수입 팝업, 확인창, 지도, 설정, 토스트
## - 크기: 컨셉 시트 화면을 기준(가로 900 / 세로 470 논리 px)으로 맞춰 컨셉 대비 약 90% 크기
## 게임 규칙·데이터는 GameState 그대로, 화면만 바뀜

const REF_LANDSCAPE := Vector2(1040, 585)
const REF_PORTRAIT_W := 520.0
const LOGO_PATH := "res://assets/ui/logo.svg"
const STICK := 92.0
const KNOB := 38.0

var g: GameState
var world: WorldView
var audio: GameAudio
var dev := false
var U := {"tab": "home", "sel": null, "breed": {"father": null, "mother": null, "slot": "father", "src": "mine"},
	"open": false, "npc": null, "dexPage": 1, "dexGrade": -1, "dexSearch": "", "busy": false, "goalKey": "",
	"homeMode": "list", "detailTab": "look", "shopMode": "buy", "shopSel": null, "sellSel": null, "dexSel": null,
	"care": null, "npcSel": null, "mapSel": null, "settings": "sound"}

# 노드
var hud: Control
var logo: Control
var coins_btn: Button
var settings_btn: Button
var cat_btn: Button
var map_btn: Button
var place_btn: Button
var place_stamp: VBoxContainer
var place_num: Label
var place_name: Label
var panel: PanelContainer
var panel_head: VBoxContainer
var panel_banner: Control
var panel_close: Button
var panel_rings: NotebookRings
var modal_banner: Control
var modal_close: Button
var modal_has_close := true
var modal_banner_set := false
var showcase := false   # 결과 화면(어두운 막 + 흰 글자)
var modal_dim: ColorRect
var modal_band: WaveBand
var modal_stitch: Stitch
var panel_scroll: ScrollContainer
var panel_body: VBoxContainer
var care_card: PanelContainer
var pop: PanelContainer         # 수입·우리 관리 작은 팝업
var pop_kind := ""
var modal: Control
var modal_dialog: PanelContainer
var modal_scroll: ScrollContainer
var modal_body: VBoxContainer
var modal_width := 340.0
var toasts: VBoxContainer
var fx_layer: Control
var journey_bar: PanelContainer
var journey_label: Label
var watching_pill: PanelContainer
var watching_label: Label
var watching_back: Button
var watching_id = null
var pen_button: Button
var pen_anchor := {"x": 0.0, "y": 0.0, "visible": false}
var save_bar: PanelContainer
var guide: PanelContainer
var stick: Control
var stick_knob: Panel
var breed_overlay: Control
var breed_stage: BreedStage
var lab_layer: Control
var click_layer: Control   # 모든 창 위: 클릭 반짝임
var dev_row: HBoxContainer

var countdowns: Array = []       # {label, until, prefix, suffix}
var cooldown_buttons: Array = []  # {button, until}
var activity_labels: Array = []   # {label, id}
var litter_label: Label
var pending_confirm: Callable
var dex_timer: Timer
var stick_touch := -1
var narrow := false      # 세로(모바일) 배치
var mobile_forced := false


func setup(game: GameState, w: WorldView, a: GameAudio, development: bool) -> void:
	g = game
	world = w
	audio = a
	dev = development


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UIKit.base_theme()
	if OS.has_feature("web"):
		mobile_forced = str(JavaScriptBridge.eval("(window.NYANG_MOBILE ? '1' : '') + (location.search.indexOf('mobile=1') >= 0 ? '1' : '')", true)) != ""
	mobile_forced = mobile_forced or "--mobile" in OS.get_cmdline_user_args()
	_build_layout()
	audio.set_volumes(Preferences.load_audio(g.storage))
	world.hooks = {
		"on_pen_anchor": _on_pen_anchor,
		"on_zone": func(id, _clicked): _handle_zone(id),
		"on_location": func(_z): _update_location_menus(),
		"on_journey": func(id):
			journey_bar.visible = id != null
			journey_label.text = "%s(으)로 이동 중" % _place_short(id) if id != null else " "
			_layout_bars(),
		"on_cat": _on_world_cat,
		"on_arrive": func(_id):
			# 도착: 집사 머리 위로 금색 선이 크게 퍼지고 발자국이 톡
			var sp: Vector2 = world.player_screen_pos(2.4)
			FxBurst.spawn(fx_layer, sp, {"lines": 12, "r0": 10, "r1": 46, "width": 3.0, "life": 0.7, "ring": true, "icon": UIKit.icon_tex("pin_paw"), "icon_size": 30, "rise": 16}),
		"on_focus": func(id):
			watching_id = id
			watching_pill.visible = id != null
			watching_back.visible = id != null
			watching_label.text = "%s 관찰 중" % g.cat(id)["name"] if id != null else ""
			_refresh_hud(),
		"on_clean": func(id):
			var r := g.care_daily(id, "clean")
			if r["ok"]:
				audio.play("clean")
				fx("🧹")
				toast("깨끗해졌어요", true)
				render()
			else:
				toast(r["msg"]),
	}
	world.setup_npcs(g.npcs)
	world.check_zones()
	if U["sel"] == null or g.cat(U["sel"]) == null:
		U["sel"] = g.mine[0] if not g.mine.is_empty() else null
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_every_second)
	add_child(timer)
	dex_timer = Timer.new()
	dex_timer.one_shot = true
	dex_timer.wait_time = 0.18
	dex_timer.timeout.connect(func(): if U["open"] and U["tab"] == "dex": render())
	add_child(dex_timer)
	get_viewport().size_changed.connect(_on_resize)
	get_window().size_changed.connect(_apply_scale)
	_apply_scale()
	_on_resize()
	render()
	_show_capacity_notice()


## 창 크기에 맞춰 UI 배율을 정함: 가로 화면은 논리 900×506, 세로 화면은 논리 너비 470
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		FxBurst.spawn(click_layer, e.position, {"lines": 8, "r0": 5, "r1": 18, "width": 2.4, "life": 0.38, "color": Color("#f6c445"), "ring": true})


## 돌봄 이펙트: 고양이 머리 위에서 하트가 톡 튀어 오르고 분홍·금색 선이 퍼짐 (컨셉 09)
func _care_fx(id: String, action: String) -> void:
	var sp = world.cat_screen_pos(id, 1.5)
	if sp == null:
		sp = get_viewport_rect().size / 2
	var icon_name := "heart_pink"
	FxBurst.spawn(fx_layer, sp, {"lines": 10, "r0": 8, "r1": 34, "width": 2.6, "life": 0.9, "color": Color("#f6a9b9"), "icon": UIKit.icon_tex(icon_name), "icon_size": 26, "rise": 34})
	FxBurst.spawn(fx_layer, sp + Vector2(0, -6), {"lines": 6, "r0": 14, "r1": 40, "width": 2.0, "life": 0.6, "color": Color("#f6c445")})
	if action == "clean":
		FxBurst.spawn(fx_layer, sp + Vector2(18, -10), {"lines": 0, "life": 0.8, "icon": UIKit.icon_tex("sparkle_gold"), "icon_size": 18, "rise": 20})


func _apply_scale() -> void:
	var win := get_window()
	var phys := Vector2(win.size)
	if phys.x <= 0 or phys.y <= 0:
		return
	var portrait := phys.y > phys.x * 1.05 or (mobile_forced and phys.y >= phys.x * 0.9)
	var f: float
	if portrait:
		f = phys.x / REF_PORTRAIT_W
	else:
		f = minf(phys.x / REF_LANDSCAPE.x, phys.y / REF_LANDSCAPE.y)
	f = clampf(f, 0.6, 5.0)
	if absf(win.content_scale_factor - f) > 0.005:
		win.content_scale_factor = f


# ───────────────────────── 레이아웃 ─────────────────────────
func _hud_square(icon: String, cb: Callable, tip := "") -> Button:
	var b := Button.new()
	b.tooltip_text = tip
	var name: String = UIKit.split_icon(icon)[0]
	var st := UIKit.lip_style(UIKit.CREAM, "#dcc39c", 12, 3, UIKit.OUTLINE, Vector4(7, 7, 7, 7), 3)
	var hv := UIKit.lip_style("#fffdf5", "#dcc39c", 12, 3, UIKit.OUTLINE, Vector4(7, 7, 7, 7), 3)
	var pr := UIKit.lip_style("#f6ead2", "#dcc39c", 12, 3, UIKit.OUTLINE, Vector4(7, 8, 7, 6), 1)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", pr)
	b.add_theme_stylebox_override("focus", UIKit.sb(Color(0, 0, 0, 0), 12, 2, UIKit.GOLD))
	if name != "":
		b.icon = UIKit.icon_tex(name)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			b.add_theme_color_override(k, Color(UIKit.INK))
	else:
		b.text = icon
	b.custom_minimum_size = Vector2(40, 40)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(cb)
	return b


func _hud_pill_button(text: String, cb: Callable, variant := "dark", key := "") -> Button:
	var b := Button.new()
	var parts := UIKit.split_icon(text)
	b.text = parts[1]
	var plain := variant == "text"
	var pad := Vector4(11, 4, 14, 4)
	var st: StyleBox = StyleBoxEmpty.new() if plain else UIKit.dark_style(99, pad)
	var hv: StyleBox = StyleBoxEmpty.new() if plain else UIKit.sb(Color(0.12, 0.2, 0.16, 0.8), 99, 0, "#ffffff", pad)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.add_theme_stylebox_override("focus", UIKit.sb(Color(0, 0, 0, 0), 99, 2, UIKit.GOLD, pad))
	b.add_theme_font_override("font", Fonts.title())
	b.add_theme_font_size_override("font_size", 17 if plain else 12)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color.WHITE)
	if plain:
		b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
		b.add_theme_constant_override("shadow_offset_y", 2)
		b.add_theme_constant_override("shadow_outline_size", 3)
	if parts[0] != "":
		b.icon = UIKit.icon_tex(parts[0])
		b.add_theme_constant_override("icon_max_width", 19 if plain else 15)
		b.add_theme_constant_override("h_separation", 6)
		if parts[0] != "coin":
			for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
				b.add_theme_color_override(k, Color.WHITE)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(cb)
	if key != "" and not (mobile_forced or DisplayServer.is_touchscreen_available()):
		_add_key_hint(b, key)
	return b


## 키보드 단축키 표시 (Piece by Piece 하단 안내처럼 흰 키 상자)
func _add_key_hint(b: Button, key: String) -> void:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", UIKit.sb(Color(1, 1, 1, 0.92), 4, 0, "#ffffff", Vector4(4, 0, 4, 0)))
	box.add_child(UIKit.label(key, 9, "#2c3e33", true, false))
	b.add_child(box)
	for k in ["normal", "hover", "pressed", "focus"]:
		var st: StyleBox = b.get_theme_stylebox(k)
		if st:
			st = st.duplicate()
			st.content_margin_right += 20
			b.add_theme_stylebox_override(k, st)
	var place := func():
		var bs := box.get_combined_minimum_size()
		box.size = bs
		box.position = Vector2(b.size.x - bs.x - 9, (b.size.y - bs.y) / 2)
	b.resized.connect(place)
	place.call()


## 단축키: C 내 고양이 · M 지도 · E 장소 열기 (글자 입력 중이 아닐 때)
func handle_shortcut(e: InputEventKey) -> bool:
	if not e.pressed or e.echo or U["busy"] or lab_layer.visible:
		return false
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return false
	match e.keycode:
		KEY_C:
			if not modal.visible:
				_goto_tab("home")
				return true
		KEY_M:
			if modal.visible:
				_close_modal()
			else:
				_act("mapguide")
			return true
		KEY_E:
			if not modal.visible and place_btn.visible:
				_open_place()
				return true
	return false


static func make_logo(height: float) -> Control:
	if ResourceLoader.exists(LOGO_PATH):
		var t := TextureRect.new()
		t.texture = load(LOGO_PATH)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		var asp: float = float(t.texture.get_width()) / maxf(1.0, float(t.texture.get_height()))
		t.custom_minimum_size = Vector2(height * asp, height)
		t.size = t.custom_minimum_size
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return t
	var l := UIKit.label("MEOW\nVILLAGE", int(height * 0.38), "#f3b73c", true, false)
	l.add_theme_color_override("font_outline_color", Color("#6b4a2a"))
	l.add_theme_constant_override("outline_size", 4)
	return l


func _build_layout() -> void:
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	logo = make_logo(44)
	hud.add_child(logo)
	coins_btn = _hud_pill_button("🪙 0냥", func(): _toggle_pop("income"), "text")
	coins_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	coins_btn.tooltip_text = "받을 수입 확인"
	hud.add_child(coins_btn)
	settings_btn = UIKit.icon_button("gear", _show_settings, 30, UIKit.DARK, "#ffffff")
	settings_btn.tooltip_text = "설정"
	hud.add_child(settings_btn)
	cat_btn = _hud_pill_button("🐱 내 고양이", func(): if not U["busy"] and not modal.visible: _goto_tab("home"), "dark", "C")
	cat_btn.custom_minimum_size = Vector2(0, 30)
	hud.add_child(cat_btn)
	map_btn = _hud_pill_button("🗺 지도", func(): _act("mapguide"), "dark", "M")
	map_btn.custom_minimum_size = Vector2(0, 30)
	hud.add_child(map_btn)
	place_btn = _hud_pill_button("", func(): _open_place(), "dark", "E")
	place_btn.custom_minimum_size = Vector2(0, 30)
	place_btn.add_theme_constant_override("icon_max_width", 17)
	place_btn.add_theme_constant_override("h_separation", 6)
	for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		place_btn.add_theme_color_override(k, Color.WHITE)
	place_btn.visible = false
	hud.add_child(place_btn)
	place_stamp = VBoxContainer.new()
	place_stamp.add_theme_constant_override("separation", -4)
	place_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place_num = UIKit.label("01", 24, "#f6a43b", true, false)
	place_name = UIKit.label("", 12, "#ffffff", true, false)
	for l in [place_num, place_name]:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.4))
		l.add_theme_constant_override("shadow_offset_y", 2)
		l.add_theme_constant_override("shadow_outline_size", 3)
		place_stamp.add_child(l)
	place_stamp.visible = false
	hud.add_child(place_stamp)
	if dev:
		dev_row = HBoxContainer.new()
		dev_row.modulate.a = 0.75
		for d in [["+1시간", func(): _dev("1h")], ["+1일", func(): _dev("1d")]]:
			dev_row.add_child(UIKit.button(d[0], d[1], "gray", true))
		hud.add_child(dev_row)

	# 월드 위 우리 관리 표지 (문 옆)
	pen_button = Button.new()
	var pst := UIKit.dark_style(99, Vector4(10, 3, 12, 3))
	var phv := UIKit.sb(Color(0.12, 0.2, 0.16, 0.82), 99, 0, "#ffffff", Vector4(10, 3, 12, 3))
	pen_button.add_theme_stylebox_override("normal", pst)
	pen_button.add_theme_stylebox_override("hover", phv)
	pen_button.add_theme_stylebox_override("pressed", phv)
	pen_button.add_theme_stylebox_override("focus", pst)
	pen_button.add_theme_font_override("font", Fonts.title())
	pen_button.add_theme_font_size_override("font_size", 12)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		pen_button.add_theme_color_override(k, Color.WHITE)
	pen_button.icon = UIKit.icon_tex("fence")
	pen_button.add_theme_constant_override("icon_max_width", 15)
	for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		pen_button.add_theme_color_override(k, Color.WHITE)
	pen_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pen_button.pressed.connect(func(): _toggle_pop("pen"))
	pen_button.visible = false
	add_child(pen_button)

	# 장소 패널
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel_style(24, Vector4(14, 50, 10, 14)))
	panel.visible = false
	add_child(panel)
	Stitch.add_to(panel, Color("#e8d5b0"), 6.0, 20.0, 1.3)
	panel_banner = Control.new()
	panel_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel_banner)
	panel_close = UIKit.icon_button("close", _close_panel, 30, Color(1, 1, 1, 0.75), UIKit.GREEN_INK)
	add_child(panel_close)
	panel_rings = NotebookRings.new()
	panel_rings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel_rings)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	panel.add_child(pv)
	panel_head = VBoxContainer.new()
	panel_head.add_theme_constant_override("separation", 6)
	pv.add_child(panel_head)
	panel_scroll = ScrollContainer.new()
	panel_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.add_child(panel_scroll)
	panel_body = VBoxContainer.new()
	panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_body.add_theme_constant_override("separation", 7)
	panel_scroll.add_child(panel_body)

	# 돌봄 카드 · 작은 팝업
	care_card = PanelContainer.new()
	care_card.add_theme_stylebox_override("panel", UIKit.panel_style(18, Vector4(10, 9, 10, 10)))
	care_card.visible = false
	add_child(care_card)
	pop = PanelContainer.new()
	pop.add_theme_stylebox_override("panel", UIKit.panel_style(16, Vector4(12, 10, 12, 10)))
	pop.visible = false
	add_child(pop)
	Stitch.add_to(pop, Color("#e8d5b0"), 5.0, 13.0, 1.2)

	# 관찰 중 · 이동 중
	watching_pill = PanelContainer.new()
	watching_pill.add_theme_stylebox_override("panel", UIKit.dark_style(99, Vector4(12, 4, 16, 4)))
	watching_label = UIKit.label("", 13, UIKit.INK, true, false)
	watching_label.add_theme_font_size_override("font_size", 15)
	watching_label.add_theme_color_override("font_color", Color.WHITE)
	watching_pill.add_child(UIKit.hbox([UIKit.icon("cat", 18, "#ffffff"), watching_label], 6))
	watching_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	watching_pill.visible = false
	add_child(watching_pill)
	watching_back = _hud_pill_button("←  돌아가기", func(): world.stop_watching())
	watching_back.custom_minimum_size = Vector2(0, 34)
	watching_back.visible = false
	add_child(watching_back)
	journey_bar = PanelContainer.new()
	journey_bar.add_theme_stylebox_override("panel", UIKit.dark_style(99, Vector4(16, 4, 5, 4)))
	journey_label = UIKit.label("", 14, "#ffffff", true, false)
	var jx := UIKit.icon_button("close", func(): world.cancel_journey(), 26, Color(1, 1, 1, 0.9), UIKit.INK)
	journey_bar.add_child(UIKit.hbox([journey_label, jx], 10))
	journey_bar.visible = false
	add_child(journey_bar)

	# 저장 실패 안내
	save_bar = PanelContainer.new()
	save_bar.add_theme_stylebox_override("panel", UIKit.panel_style(99, Vector4(14, 5, 6, 5)))
	save_bar.add_child(UIKit.hbox([UIKit.label("⚠  저장하지 못했어요", 12, UIKit.INK, true, false),
		UIKit.button("백업 저장", _backup, "leaf", true), UIKit.button("다시 저장", func(): g.save(); render(), "gray", true)], 8))
	save_bar.visible = false
	add_child(save_bar)

	# 첫 안내 말풍선
	guide = PanelContainer.new()
	guide.add_theme_stylebox_override("panel", UIKit.dark_style(99, Vector4(14, 5, 6, 5)))
	var gx := UIKit.icon_button("×", func(): guide.visible = false; _mark_guide_seen(), 22, Color(0, 0, 0, 0), "#ffffff", 11)
	var touch := mobile_forced or DisplayServer.is_touchscreen_available()
	guide.add_child(UIKit.hbox([UIKit.label("고양이를 눌러 만나보세요 · " + ("조이스틱·터치로 이동" if touch else "WASD·클릭으로 이동"), 12, "#ffffff", true, false), gx], 6))
	guide.visible = not _guide_seen()
	add_child(guide)

	# 효과·토스트
	fx_layer = Control.new()
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)
	toasts = VBoxContainer.new()
	toasts.alignment = BoxContainer.ALIGNMENT_END
	toasts.add_theme_constant_override("separation", 6)
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toasts)

	# 터치 조이스틱 (모바일)
	stick = Panel.new()
	stick.custom_minimum_size = Vector2(STICK, STICK)
	stick.size = Vector2(STICK, STICK)
	stick.add_theme_stylebox_override("panel", UIKit.sb(Color(1, 1, 1, 0.35), int(STICK / 2), 2, Color(1, 1, 1, 0.7)))
	stick_knob = Panel.new()
	stick_knob.size = Vector2(KNOB, KNOB)
	stick_knob.position = Vector2((STICK - KNOB) / 2, (STICK - KNOB) / 2)
	stick_knob.add_theme_stylebox_override("panel", UIKit.sb(Color("#ffffffee"), int(KNOB / 2), 1, "#e8dcc4", Vector4(0, 0, 0, 0), 2))
	stick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick.add_child(stick_knob)
	stick.gui_input.connect(_on_stick_input)
	add_child(stick)

	# 교배 연출
	breed_overlay = Control.new()
	breed_overlay.visible = false
	var grad_tex := GradientTexture2D.new()
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.62, 0.6201, 1.0])
	grad.colors = PackedColorArray([Color("#eef7e6"), Color("#fff8e8"), Color("#ead9b8"), Color("#ead9b8")])
	grad_tex.gradient = grad
	grad_tex.fill_from = Vector2(0, 0)
	grad_tex.fill_to = Vector2(0, 1)
	var bg := TextureRect.new()
	bg.texture = grad_tex
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	breed_overlay.add_child(bg)
	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	breed_stage = BreedStage.new()
	svc.add_child(breed_stage)
	breed_overlay.add_child(svc)
	var skip := _hud_pill_button("⏩  건너뛰기", func(): breed_stage.clear())
	skip.custom_minimum_size = Vector2(0, 34)
	breed_overlay.add_child(skip)
	breed_overlay.resized.connect(func():
		skip.position = breed_overlay.size - skip.get_combined_minimum_size() - Vector2(16, 16))
	add_child(breed_overlay)

	# 모달
	modal = Control.new()
	modal.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.25, 0.2, 0.12, 0.28)
	modal_dim = dim
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_close_modal())
	modal.add_child(dim)
	modal_dialog = PanelContainer.new()
	modal_dialog.add_theme_stylebox_override("panel", UIKit.panel_style(22, Vector4(18, 40, 12, 18)))
	modal_scroll = ScrollContainer.new()
	modal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	modal_dialog.add_child(modal_scroll)
	modal_body = VBoxContainer.new()
	modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_body.add_theme_constant_override("separation", 8)
	modal_scroll.add_child(modal_body)
	modal.add_child(modal_dialog)
	modal_stitch = Stitch.add_to(modal_dialog, Color("#e8d5b0"), 6.0, 18.0, 1.3)
	modal_band = WaveBand.new()
	modal_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_band.wave = 7.0
	modal.add_child(modal_band)
	modal_banner = Control.new()
	modal_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(modal_banner)
	modal_close = UIKit.icon_button("close", func(): _close_modal(), 28, Color(0, 0, 0, 0), UIKit.INK)
	modal.add_child(modal_close)
	add_child(modal)

	lab_layer = Control.new()
	lab_layer.visible = false
	add_child(lab_layer)
	click_layer = Control.new()
	click_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(click_layer)


func _on_resize() -> void:
	var vp := get_viewport_rect().size
	position = Vector2.ZERO
	size = vp
	for full in [modal, breed_overlay, lab_layer, fx_layer, hud, click_layer]:
		full.position = Vector2.ZERO
		full.size = vp
	narrow = vp.x < 600 or vp.y > vp.x * 1.05
	var m := 12.0
	# HUD
	var lh := 38.0 if narrow else 46.0
	logo.custom_minimum_size = Vector2(lh * logo.custom_minimum_size.x / maxf(1, logo.custom_minimum_size.y), lh)
	logo.size = logo.custom_minimum_size
	logo.position = Vector2(m - 2, m - 4)
	var sb_s := settings_btn.get_combined_minimum_size()
	settings_btn.size = sb_s
	settings_btn.position = Vector2(vp.x - m - sb_s.x, m)
	coins_btn.size = coins_btn.get_combined_minimum_size()
	coins_btn.size.y = sb_s.y
	coins_btn.position = Vector2(settings_btn.position.x - 8 - coins_btn.size.x, m)
	var cs := cat_btn.get_combined_minimum_size()
	var ms := map_btn.get_combined_minimum_size()
	cat_btn.size = cs
	map_btn.size = ms
	place_btn.size = place_btn.get_combined_minimum_size()
	var by := vp.y - m - cs.y
	if narrow:
		# 세로: 오른쪽 아래 [고양이][지도], 왼쪽 아래 조이스틱
		map_btn.position = Vector2(vp.x - m - ms.x, by)
		cat_btn.position = Vector2(map_btn.position.x - 8 - cs.x, by)
		place_btn.position = Vector2(vp.x - m - place_btn.size.x, by - 8 - place_btn.size.y)
	else:
		cat_btn.position = Vector2(m, by)
		map_btn.position = Vector2(m + cs.x + 8, by)
		place_btn.position = Vector2(map_btn.position.x + ms.x + 8, by)
	place_stamp.position = Vector2(m + 2, logo.position.y + logo.size.y + 6)
	if dev_row:
		dev_row.position = Vector2(logo.position.x + logo.size.x + 10, m + 4)
	# 패널
	if narrow:
		var h := minf(vp.y * 0.64, vp.y - 70)
		panel.position = Vector2(8, vp.y - h - 8)
		panel.size = Vector2(vp.x - 16, h)
	else:
		var w := clampf(vp.x * 0.37, 290, 350)
		var top := m + sb_s.y + 10
		panel.position = Vector2(vp.x - w, top)
		panel.size = Vector2(w, vp.y - top)
	_layout_care_card()
	_layout_pop()
	_layout_bars()
	_layout_panel_deco()
	stick.position = Vector2(18, vp.y - STICK - 22)
	_fit_modal()


func _layout_bars() -> void:
	var vp := get_viewport_rect().size
	var jm := journey_bar.get_combined_minimum_size()
	journey_bar.size = jm
	journey_bar.position = Vector2((vp.x - jm.x) / 2, vp.y - 16 - jm.y - (46.0 if narrow else 0.0))
	var wm := watching_pill.get_combined_minimum_size()
	watching_pill.size = wm
	watching_pill.position = Vector2(12, 12)
	var bm := watching_back.get_combined_minimum_size()
	watching_back.size = bm
	watching_back.position = vp - bm - Vector2(14, 14)
	var sm := save_bar.get_combined_minimum_size()
	save_bar.size = sm
	save_bar.position = Vector2((vp.x - sm.x) / 2, vp.y - sm.y - 60)
	var gm := guide.get_combined_minimum_size()
	guide.size = gm
	guide.position = Vector2((vp.x - gm.x) / 2, vp.y - gm.y - (120.0 if narrow else 70.0))
	toasts.size = Vector2(vp.x, 200)
	toasts.position = Vector2(0, vp.y - (130.0 if narrow else 70.0) - 200)


func _fit_modal() -> void:
	var vp := get_viewport_rect().size
	var dw := minf(modal_width, vp.x - 24)
	var content_h := modal_body.get_combined_minimum_size().y + 62
	var top_room := 18.0 if modal_banner.get_child_count() > 0 else 6.0
	var h := minf(content_h, vp.y - 24 - top_room)
	modal_dialog.size = Vector2(dw, h)
	modal_dialog.position = Vector2((vp.x - dw) / 2, (vp.y - h) / 2 + top_room / 2)
	for b in modal_banner.get_children():
		var bs: Vector2 = b.get_combined_minimum_size()
		b.size = bs
		b.pivot_offset = Vector2(0, bs.y / 2)
		b.rotation = deg_to_rad(-2.5)
		b.position = Vector2(modal_dialog.position.x + 16, modal_dialog.position.y - bs.y / 2 + 2)
	modal_band.visible = not showcase
	modal_stitch.visible = not showcase
	modal_band.position = modal_dialog.position
	modal_band.size = Vector2(dw, 30)
	modal_band.round_top_left = 22
	modal_band.queue_redraw()
	modal_close.visible = modal_has_close and not showcase
	modal_close.size = modal_close.custom_minimum_size
	modal_close.position = modal_dialog.position + Vector2(dw - modal_close.size.x - 8, 1)


func _panel_width() -> float:
	return panel.size.x - 18 - 10


func _refresh_hud() -> void:
	var watching: bool = watching_id != null
	var busy: bool = U["busy"]
	logo.visible = not watching and not (narrow and U["open"])
	cat_btn.visible = not watching and not (narrow and (U["open"] or U["care"] != null))
	map_btn.visible = cat_btn.visible
	coins_btn.visible = not watching
	settings_btn.visible = not watching
	hud.visible = not busy
	stick.visible = (narrow or DisplayServer.is_touchscreen_available()) and not U["open"] and not busy and not modal.visible and not watching and U["care"] == null
	guide.visible = guide.visible and not U["open"] and not modal.visible


# ───────────────────────── 공통 ─────────────────────────
func toast(msg: String, ok := false) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.dark_style(99, Vector4(14, 6, 18, 7)))
	var row := UIKit.hbox([], 8)
	if ok:
		row.add_child(UIKit.icon("sparkle_gold", 12))
		row.add_child(UIKit.icon("stamp", 20))
	row.add_child(UIKit.label(msg, 12, "#ffffff", true, false))
	if ok:
		row.add_child(UIKit.icon("sparkle_gold", 12))
	p.add_child(row)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts.add_child(p)
	while toasts.get_child_count() > 3:
		toasts.get_child(0).free()
	p.modulate.a = 0
	var tw := create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	get_tree().create_timer(2.8).timeout.connect(func():
		if is_instance_valid(p):
			var t2 := create_tween()
			t2.tween_property(p, "modulate:a", 0.0, 0.3)
			t2.tween_callback(p.queue_free))


func fx(emoji: String, n := 5) -> void:
	var r := get_viewport_rect().size
	for i in n:
		var l := UIKit.label(emoji, 26, UIKit.INK, false, false)
		l.position = Vector2(r.x * (0.38 + randf() * 0.24), r.y * (0.45 + randf() * 0.2))
		l.modulate.a = 0
		l.scale = Vector2(0.6, 0.6)
		fx_layer.add_child(l)
		var tw := create_tween()
		tw.tween_interval(i * 0.08)
		tw.tween_property(l, "modulate:a", 1.0, 0.2)
		tw.parallel().tween_property(l, "scale", Vector2(1.0, 1.0), 0.2)
		tw.parallel().tween_property(l, "position:y", l.position.y - 16, 0.2)
		tw.tween_property(l, "position:y", l.position.y - 110, 1.0)
		tw.parallel().tween_property(l, "modulate:a", 0.0, 1.0)
		tw.tween_callback(l.queue_free)


func _personality_name(c: Dictionary) -> String:
	if c.get("personality") == null:
		return "성장 중"
	var p: Dictionary = Personality.PERSONALITIES[c["personality"]]
	return "%s %s" % [p["emoji"], p["name"]]


func _personality_chip(c: Dictionary) -> Control:
	return UIKit.chip("🍼 성장 중" if c.get("personality") == null else _personality_name(c))


func _tags(c: Dictionary) -> Array:
	var t := []
	if c.get("special") != null:
		t.append(UIKit.chip("⭐ " + CatEngine.SPECIALS[c["special"]]))
	if c.get("fantasy") != null:
		t.append(UIKit.chip("✨ " + CatEngine.FANTASY[c["fantasy"]]))
	if c.get("costume") != null:
		t.append(UIKit.chip("👒 " + CatEngine.costume_name(c["costume"])))
	return t


func _badge(c: Dictionary) -> Control:
	return UIKit.badge(CatEngine.grade_label(c), CatEngine.grade_color(c))


func _desc(c: Dictionary) -> String:
	var s := ""
	if c.get("special") != null:
		s += CatEngine.SPECIALS[c["special"]] + " · "
	if c.get("fantasy") != null:
		s += CatEngine.FANTASY[c["fantasy"]] + " · "
	return s + CatEngine.phenotype_name(c)


const BASE_KO := {"black": "검정", "blue": "블루(회색)", "chocolate": "초콜릿", "lilac": "라일락"}


func _coat_text(c: Dictionary) -> String:
	return BASE_KO.get(c["ph"]["base"], str(c["ph"]["base"]))


func _pattern_text(c: Dictionary) -> String:
	return "바이컬러(흰 반점)" if c["ph"]["bicolor"] else "단색"


## 고양이 카드 (실제 모델 썸네일 · 이름+성별 · 등급, 아래 한 줄)
func _card(c: Dictionary, opts := {}) -> Control:
	var sel: bool = opts.get("sel", false)
	var dis: bool = opts.get("dis", false)
	var compact: bool = opts.get("compact", false)
	var normal := UIKit.sb("#fffdf6", 16, 3 if sel else 2, UIKit.GOLD if sel else UIKit.LINE, Vector4(5, 5, 5, 6), 2, Color("#e8d6b4"))
	var hover := UIKit.sb("#fffdf6", 16, 3, UIKit.GOLD, Vector4(5, 5, 5, 6), 2, Color("#e8d6b4"))
	var card := ClickCard.new().setup(normal, hover, dis)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var img := PanelContainer.new()
	img.add_theme_stylebox_override("panel", UIKit.sb("#fbf2e1", 12))
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(UIKit.thumb(c, 128, 52 if compact else 76))
	img.add_child(cc)
	v.add_child(img)
	if not compact:
		var nm := UIKit.rich("[center]%s %s[/center]" % [c["name"], UIKit.sex_text(c)], 13)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(nm)
	if opts.has("meta_node"):
		v.add_child(opts["meta_node"])
	elif opts.get("meta", "") != "":
		if opts.get("meta_title", false):
			var price := PanelContainer.new()
			price.add_theme_stylebox_override("panel", UIKit.lip_style(UIKit.GREEN, UIKit.GREEN_D, 99, 0, "#ffffff", Vector4(8, 0, 9, 1), 2))
			var pl := UIKit.ilabel(opts["meta"], 11, "#ffffff")
			if pl is HBoxContainer:
				pl.alignment = BoxContainer.ALIGNMENT_CENTER
				pl.get_child(0).modulate = Color.WHITE
			price.add_child(pl)
			price.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			price.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(price)
		else:
			v.add_child(UIKit.center_label(opts["meta"], 10, opts.get("meta_color", UIKit.INK2), true))
	elif not compact:
		var brow := CenterContainer.new()
		brow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		brow.add_child(_badge(c))
		v.add_child(brow)
	card.add_child(v)
	if sel:
		var chk := UIKit.icon("stamp", 20)
		chk.size_flags_horizontal = Control.SIZE_SHRINK_END
		chk.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		card.add_child(chk)
	if opts.has("on"):
		card.pressed.connect(opts["on"])
	return card


func _countdown(until: float, prefix := "", suffix := "", size := 10, color := UIKit.INK2) -> Label:
	var l := UIKit.label(prefix + UIKit.fmt(maxf(0, until - g.now())) + suffix, size, color, false, false)
	countdowns.append({"label": l, "until": until, "prefix": prefix, "suffix": suffix})
	return l


func _litter_summary(state: Dictionary) -> String:
	if state["total"]:
		return "🧹 화장실 청소 %d개 · 우리 안 화장실을 눌러 치워 주세요" % state["total"]
	return ""


func _place_short(id) -> String:
	var n := Locations.destination_name(id, g.npcs)
	var sp := n.find(" ")
	return n.substr(sp + 1) if sp >= 0 and sp < 4 else n


## 패널 머리: [← ] 아이콘 제목 ……… [×]
func _head(icon: String, title: String, back: Callable = Callable()) -> void:
	for ch in panel_banner.get_children():
		panel_banner.remove_child(ch)
		ch.queue_free()
	var band := WaveBand.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_banner.add_child(band)
	var ic: String = UIKit.split_icon(icon)[0] if icon != "" else ""
	var t := HBoxContainer.new()
	t.add_theme_constant_override("separation", 7)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ic != "":
		t.add_child(UIKit.icon(ic, 15, UIKit.GREEN_INK))
	t.add_child(UIKit.label(title, 14, UIKit.GREEN_INK, true, false))
	panel_banner.add_child(t)
	if back.is_valid():
		var bb := UIKit.icon_button("back", back, 30, Color(1, 1, 1, 0.75), UIKit.GREEN_INK)
		bb.set_meta("back", true)
		panel_banner.add_child(bb)
	_layout_panel_deco()


func _layout_panel_deco() -> void:
	panel_banner.visible = panel.visible
	panel_close.visible = panel.visible
	var notebook: bool = U["tab"] == "dex" or (U["tab"] == "home" and U["homeMode"] == "detail" and U["detailTab"] != "look")
	panel_rings.visible = panel.visible and notebook
	if not panel.visible:
		return
	panel_rings.position = panel.position + Vector2(-12, 60)
	panel_rings.size = Vector2(24, panel.size.y - 80)
	panel_rings.queue_redraw()
	var band_h := 44.0
	for b in panel_banner.get_children():
		if b is WaveBand:
			b.position = panel.position
			b.size = Vector2(panel.size.x, band_h)
			b.round_top_left = 24
			b.queue_redraw()
		elif b.has_meta("back"):
			b.size = b.custom_minimum_size
			b.position = panel.position + Vector2(12, (band_h - 9 - b.size.y) / 2)
		else:
			var bs: Vector2 = b.get_combined_minimum_size()
			b.size = bs
			b.position = Vector2(panel.position.x + (panel.size.x - bs.x) / 2, panel.position.y + (band_h - 9 - bs.y) / 2)
	panel_close.size = panel_close.custom_minimum_size
	panel_close.position = panel.position + Vector2(panel.size.x - panel_close.size.x - 12, (band_h - 9 - panel_close.size.y) / 2)


func _modal_head(icon: String, title: String, close := true) -> Control:
	for ch in modal_banner.get_children():
		modal_banner.remove_child(ch)
		ch.queue_free()
	var ic: String = UIKit.split_icon(icon)[0] if icon != "" else ""
	modal_banner.add_child(UIKit.banner(title, ic if ic != "" else "paw", 16))
	modal_has_close = close
	modal_banner_set = true
	return null


func _modal_title_center(icon: String, title: String) -> Control:
	return _modal_head(icon, title)


func render() -> void:
	_update_location_menus()
	coins_btn.text = "%s냥" % _comma(int(g.coins))
	save_bar.visible = g.save_error != "" and not g.save_error.begins_with("기존 저장을 보호")
	countdowns = countdowns.filter(func(c): return is_instance_valid(c["label"]) and c["label"].is_inside_tree() and not panel.is_ancestor_of(c["label"]) and not care_card.is_ancestor_of(c["label"]) and not pop.is_ancestor_of(c["label"]))
	cooldown_buttons = cooldown_buttons.filter(func(c): return is_instance_valid(c["button"]) and not panel.is_ancestor_of(c["button"]) and not care_card.is_ancestor_of(c["button"]))
	activity_labels = activity_labels.filter(func(c): return is_instance_valid(c["label"]) and not panel.is_ancestor_of(c["label"]))
	if not U["open"]:
		panel.visible = false
		_layout_panel_deco()
	else:
		var scroll := panel_scroll.scroll_vertical
		for ch in panel_head.get_children():
			ch.queue_free()
		for ch in panel_body.get_children():
			ch.queue_free()
		panel.visible = true
		match U["tab"]:
			"home":
				_home_view()
			"breed":
				_breed_view()
			"dex":
				_dex_view()
			"shop":
				_shop_view()
			"npc":
				_npc_view()
		_layout_panel_deco()
		await get_tree().process_frame
		panel_scroll.scroll_vertical = scroll
		_layout_panel_deco()
	_render_care_card()
	if pop.visible:
		_render_pop()
	_refresh_hud()
	_sync_world()
	_layout_bars()


static func _comma(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _sync_world() -> void:
	var pen := g.pen_status()
	world.sync_pen(pen["level"], pen["capacity"], pen["count"])
	pen_button.text = "우리 %d/%d" % [pen["count"], pen["capacity"]]
	var d := []
	for c in g.my_cats():
		d.append({"cat": c, "pen": "mine"})
	for n in g.npcs:
		for id in n["cats"]:
			var c = g.cat(id)
			if c != null:
				d.append({"cat": c, "pen": "npc:" + n["id"]})
	world.sync(d)
	world.sync_litter(Wellbeing.litter_state(g.my_cats(), g.now()))


func _on_pen_anchor(p: Dictionary) -> void:
	pen_anchor = p
	pen_button.visible = p["visible"] and world.at_gate() and not U["open"] and not U["busy"] and not modal.visible and watching_id == null and not (narrow and U["care"] != null)
	var s := pen_button.get_combined_minimum_size()
	pen_button.size = s
	pen_button.position = Vector2(p["x"] - s.x / 2, p["y"] - s.y)
	if pop.visible and pop_kind == "pen":
		_layout_pop()


func _current_goal(cats: Array = []) -> Dictionary:
	if cats.is_empty():
		cats = g.my_cats().duplicate()
		cats.reverse()
	var baby = null
	for c in cats:
		if c.get("personality") == null:
			baby = c["id"]
			break
	var ready := false
	for f in cats:
		if f["sex"] != "M":
			continue
		for m in cats:
			if m["sex"] == "F" and g.check_breed(f, m) == "":
				ready = true
	return Locations.next_step(g.pen_status(), int(g.coins), g.pending_income(), baby, ready)


# ───── 내 고양이 (목록 · 상세 · 유전 · 가계도) ─────
func _home_view() -> void:
	var cats := g.my_cats().duplicate()
	cats.reverse()
	var pen := g.pen_status()
	var c = g.cat(U["sel"])
	if U["homeMode"] == "detail" and c != null and g.source_of(c["id"]) == "mine":
		_home_detail(c)
		return
	U["homeMode"] = "list"
	_head("🐱", "내 고양이 %d/%d" % [pen["count"], pen["capacity"]])
	if cats.is_empty():
		var empty := UIKit.vbox([UIKit.spacer(14), UIKit.center_label("🐈", 44, "#d9c6a6"), UIKit.center_label("함께 지낼 고양이가 없어요", 13, UIKit.INK2, true), UIKit.spacer(6),
			UIKit.button("📂  백업 불러오기", _restore, "leaf"), UIKit.button("▶  새 게임", func(): _new_game_modal(), "gray")], 8)
		panel_body.add_child(empty)
		return
	panel_head.add_child(UIKit.segmented([["list", "≡  목록"], ["detail", "🔍  상세"]], "list", func(k):
		if k == "detail" and g.cat(U["sel"]) != null:
			U["homeMode"] = "detail"
			render()))
	var goal := _current_goal(cats)
	U["goalKey"] = JSON.stringify(goal)
	if pen["over"] > 0:
		panel_body.add_child(UIKit.box([UIKit.label("⚠ 정원 %d마리 초과 · 판매하거나 확장해 주세요" % pen["over"], 11, UIKit.RED, true)], UIKit.PEACH_BG, UIKit.PEACH_BG, 12, 0, 8))
	var tip := ClickCard.new().setup(UIKit.sb("#f3f9ee", 12, 0, "#ffffff", Vector4(10, 6, 10, 6)), UIKit.sb("#e9f4e1", 12, 0, "#ffffff", Vector4(10, 6, 10, 6)))
	var trow := UIKit.hbox([UIKit.icon("bulb", 15, UIKit.GREEN_INK), UIKit.label(goal["title"], 11, UIKit.GREEN_INK, true), UIKit.label(goal["label"] + " ›", 11, UIKit.GREEN_D, true, false)], 6)
	trow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for ch in trow.get_children():
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.add_child(trow)
	tip.tooltip_text = goal["text"]
	tip.pressed.connect(func(): _act(goal["act"], goal))
	panel_body.add_child(tip)
	var litter := Wellbeing.litter_state(cats, g.now())
	litter_label = UIKit.hint(_litter_summary(litter))
	litter_label.visible = litter["total"] > 0
	panel_body.add_child(litter_label)
	if g.save_error != "":
		panel_body.add_child(UIKit.label(g.save_error, 11, UIKit.RED))
	var cards := []
	var t := g.now()
	for x in cats:
		var id: String = x["id"]
		var opts := {"sel": id == U["sel"], "on": func(): U["sel"] = id; U["homeMode"] = "detail"; U["detailTab"] = "look"; render()}
		if Personality.growth_remaining(x, t) > 0:
			var cd := _countdown(float(x["birthTime"]) + Params.GROWTH_WINDOW_MS, "🍼 ")
			cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			opts["meta_node"] = cd
		cards.append(_card(x, opts))
	panel_body.add_child(UIKit.grid_cols(cards, 3 if _panel_width() > 380 else 2))
	var up := UIKit.button(("보유 수 확장하기  ›") if pen["next"] != null else "✔  최대 확장 완료", func(): _act("upgradepen"), "leaf", false, pen["next"] == null)
	panel_body.add_child(UIKit.spacer(2))
	panel_body.add_child(up)


func _home_detail(c: Dictionary) -> void:
	var id: String = c["id"]
	_head("", "%s 상세" % c["name"], func(): U["homeMode"] = "list"; render())
	var t := g.now()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(UIKit.thumb_bg(c, 160, 84, 14))
	var right := UIKit.vbox([UIKit.rich("[b]%s[/b] %s" % [c["name"], UIKit.sex_text(c)], 17), UIKit.row([_badge(c)] + _tags(c), 4)], 4)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(right)
	panel_head.add_child(top)
	panel_head.add_child(UIKit.segmented([["look", "🐱 외형"], ["gene", "🧬 유전"], ["family", "🌳 가계도"]], U["detailTab"], func(k): U["detailTab"] = k; render()))
	match U["detailTab"]:
		"gene":
			panel_body.add_child(_gene_table(c, true))
		"family":
			panel_body.add_child(_family_tree(c))
		_:
			var gr := Personality.growth_remaining(c, t)
			var rows := [
				UIKit.info_row("🐾", "성별", "수컷" if c["sex"] == "M" else "암컷"),
				UIKit.info_row("☆", "희귀도", CatEngine.grade_label(c)),
				UIKit.info_row("🐾", "성격", _personality_name(c) if gr <= 0 else "성장 중 (돌봄으로 정해져요)"),
				UIKit.divider(),
				UIKit.info_row("🎨", "털색", _coat_text(c)),
				UIKit.info_row("◐", "털 무늬", _pattern_text(c)),
				UIKit.info_row("〰", "털 길이", "짧은털"),
				UIKit.info_row("🍙", "체형", "통통" if c["body"]["bulk"] > 0.66 else ("보통" if c["body"]["bulk"] > 0.33 else "날씬")),
			]
			panel_body.add_child(UIKit.box(rows, "#ffffff", UIKit.LINE, 14, 1, 10))
			var act := UIKit.label("🐾 지금: " + world.activity_of(id), 11, UIKit.GREEN_INK)
			activity_labels.append({"label": act, "id": id})
			panel_body.add_child(act)
			if gr > 0:
				var line := UIKit.hbox([UIKit.label("🍼 성격 형성 중", 11, UIKit.INK, true), _countdown(float(c["birthTime"]) + Params.GROWTH_WINDOW_MS, "", " 남음")], 6)
				panel_body.add_child(line)
				panel_body.add_child(UIKit.bar(1.0 - gr / Params.GROWTH_WINDOW_MS, 8))
			elif c.get("personality") != null:
				var pp: Dictionary = Personality.PERSONALITIES[c["personality"]]
				panel_body.add_child(UIKit.hint("%s — %s" % [pp["desc"], pp["act"]]))
			var cd_left := maxf(0, float(c["lastBreedAt"]) + Params.BREED_COOLDOWN_MS - t)
			var info := HBoxContainer.new()
			info.add_child(UIKit.hint("하루 수입 %d냥 · " % int(CatEngine.income_per_hour(c) * 24)))
			if gr > 0:
				info.add_child(UIKit.hint("성장 후 교배 가능"))
			elif cd_left > 0:
				info.add_child(_countdown(float(c["lastBreedAt"]) + Params.BREED_COOLDOWN_MS, "교배 쉬는 중 "))
			else:
				info.add_child(UIKit.hint("교배 가능"))
			panel_body.add_child(info)
			var r1 := UIKit.pair(UIKit.button("🐾 돌보기", func(): _open_care(id), "leaf", true), UIKit.button("👀 관찰하기", func(): world.focus_cat(id); _close_panel(), "gray", true))
			var r2 := UIKit.pair(UIKit.button("💞 교배하기", func(): _go_breed(id), "gray", true, gr > 0), UIKit.button("판매 %d냥" % CatEngine.sell_price(c), func(): _sell(id), "pale", true))
			panel_body.add_child(r1)
			panel_body.add_child(r2)


const LOCI_KO := {"B": "털색 B (검정/초콜릿)", "D": "농도 D (진함/희석)", "S": "흰반점 S"}
const REC := {"B": ["b"], "D": ["d"], "S": ["s"]}


func _gene_table(c: Dictionary, owned: bool) -> Control:
	var rows := [UIKit.label("🧬 유전자형 (대립유전자)", 12, UIKit.INK, true)]
	for loc in Genetics.LOCI:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		var key := PanelContainer.new()
		key.add_theme_stylebox_override("panel", UIKit.sb(UIKit.SAGE, 6, 0, "#ffffff", Vector4(7, 0, 7, 0)))
		key.add_child(UIKit.label(loc, 12, UIKit.GREEN_INK, true, false))
		h.add_child(key)
		var nm := UIKit.label(LOCI_KO[loc], 11, UIKit.INK2, false, false)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nm)
		var al: Array = c["genome"][loc]
		var txt := "%s/%s" % [al[0], al[1]] if owned else "?/?"
		var rec: bool = owned and (al[0] in REC[loc] or al[1] in REC[loc])
		h.add_child(UIKit.label(txt, 12, "#c0485f" if rec else UIKit.INK, true, false))
		rows.append(h)
		rows.append(UIKit.divider())
	rows.pop_back()
	var b := UIKit.box(rows, "#ffffff", UIKit.LINE, 14, 1, 10)
	var hint := "소문자 = 열성 유전자. 겉모습이 같아도 자손에게 숨은 모습이 나올 수 있어요. 숨은 열성 보인자 %d개." % c["carriers"] if owned else "🔒 유전자 정보는 내 고양이만 확인할 수 있어요."
	return UIKit.vbox([b, UIKit.hint(hint)], 6)


func _ped_cell(id, label_text := "") -> Control:
	var c = g.cat(id) if id != null else null
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UIKit.sb("#fffdf7", 10, 1, UIKit.LINE, Vector4(3, 3, 3, 3)))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	box.add_child(v)
	if c == null:
		v.add_child(UIKit.center_label("?", 20, "#cdbb9d", true))
		v.add_child(UIKit.center_label(label_text if label_text != "" else "알 수 없음", 9, UIKit.INK2))
		return box
	var cc := CenterContainer.new()
	cc.add_child(UIKit.thumb(c, 96, 40))
	v.add_child(cc)
	v.add_child(UIKit.rich("[center]%s %s[/center]" % [c["name"], UIKit.sex_text(c)], 10))
	return box


func _family_tree(c: Dictionary) -> Control:
	var f = g.cat(c.get("fatherId")) if c.get("fatherId") != null else null
	var m = g.cat(c.get("motherId")) if c.get("motherId") != null else null
	var gp := UIKit.hbox([_ped_cell(f.get("fatherId") if f != null else null), _ped_cell(f.get("motherId") if f != null else null),
		_ped_cell(m.get("fatherId") if m != null else null), _ped_cell(m.get("motherId") if m != null else null)], 4)
	var pr := UIKit.hbox([_ped_cell(c.get("fatherId"), "아빠"), _ped_cell(c.get("motherId"), "엄마")], 8)
	var me := HBoxContainer.new()
	me.add_child(UIKit.expand())
	var self_cell := _ped_cell(c["id"])
	self_cell.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	self_cell.custom_minimum_size = Vector2(90, 0)
	self_cell.add_theme_stylebox_override("panel", UIKit.sb("#f3f9ee", 10, 2, UIKit.GREEN, Vector4(3, 3, 3, 3)))
	me.add_child(self_cell)
	me.add_child(UIKit.expand())
	var tag := func(t: String) -> Control: return UIKit.badge(t, "#b08a5a")
	return UIKit.vbox([tag.call("조부모"), gp, UIKit.center_label("│", 10, "#d8c6a6"), tag.call("부모"), pr, UIKit.center_label("│", 10, "#d8c6a6"), tag.call("본인"), me], 4)


# ───── 돌봄 카드 (월드에서 고양이를 누르면) ─────
func _open_care(id: String) -> void:
	U["care"] = id
	if world.fx:
		world.fx.focus_cat(id, true)
	U["sel"] = id
	if narrow:
		U["open"] = false
	elif U["open"] and U["tab"] == "home":
		pass
	pop.visible = false
	render()


func _close_care() -> void:
	U["care"] = null
	render()


func _render_care_card() -> void:
	if world.fx and world.fx.cat_id != U["care"]:
		world.fx.focus_cat(U["care"], false)
	for ch in care_card.get_children():
		care_card.remove_child(ch)
		ch.queue_free()
	var c = g.cat(U["care"]) if U["care"] != null else null
	if c == null or g.source_of(c["id"]) != "mine" or U["busy"] or watching_id != null:
		U["care"] = null if c == null or g.source_of(c["id"]) != "mine" else U["care"]
		care_card.visible = false
		return
	var id: String = c["id"]
	var t := g.now()
	var gr := Personality.growth_remaining(c, t)
	if not narrow:
		_render_care_round(c, gr, t)
		return
	care_card.add_theme_stylebox_override("panel", UIKit.panel_style(18, Vector4(10, 9, 10, 10)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	care_card.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UIKit.thumb(c, 96, 40))
	var nm := UIKit.label(c["name"] if gr <= 0 else "%s · 아기" % c["name"], 16, UIKit.INK, true, false)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(nm)
	if narrow:
		head.add_child(UIKit.button("상세", func(): U["care"] = null; U["sel"] = id; U["homeMode"] = "detail"; _open_panel("home"), "pale", true))
	head.add_child(UIKit.icon_button("×", _close_care, 24, Color(0, 0, 0, 0), UIKit.INK, 13))
	v.add_child(head)
	if gr > 0:
		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", UIKit.sb(UIKit.PANEL_2, 99, 2, UIKit.LINE, Vector4(10, 1, 10, 2)))
		pill.add_child(UIKit.hbox([UIKit.icon("clock", 13, UIKit.INK), _countdown(float(c["birthTime"]) + Params.GROWTH_WINDOW_MS, "성장까지 ", "", 11, UIKit.INK)], 4))
		pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(pill)
	var btns := []
	if gr > 0:
		for a in Personality.CARE_ACTIONS:
			var cd := Personality.care_cooldown(c, a["id"], t)
			var aid: String = a["id"]
			var b := _care_btn(CARE_ICON.get(aid, "paw"), _short_care(a["name"]), cd, func(): _do_care(id, aid))
			if cd > 0:
				cooldown_buttons.append({"button": b, "until": t + cd})
			btns.append(b)
	for a in Wellbeing.comfort(c, t):
		if gr > 0 and a["id"] != "clean":
			continue
		var aid2: String = a["id"]
		var b2 := _care_btn(CARE_ICON.get(aid2, "paw"), _short_care(a["name"]), 0, func(): _do_daily(id, aid2))
		b2.tooltip_text = "편안함 %d%%" % a["value"]
		btns.append(b2)
	if narrow:
		var row := UIKit.grid_cols(btns, mini(btns.size(), 5), 6)
		v.add_child(row)
	else:
		v.add_child(UIKit.grid_cols(btns, 2 if gr > 0 else 1, 6))
		var more := LinkButton.new()
		more.text = "상세 보기 ›"
		more.underline = LinkButton.UNDERLINE_MODE_NEVER
		more.add_theme_font_override("font", Fonts.title())
		more.add_theme_font_size_override("font_size", 11)
		more.add_theme_color_override("font_color", Color(UIKit.GREEN_D))
		more.pressed.connect(func(): U["sel"] = id; U["homeMode"] = "detail"; _open_panel("home"))
		var mc := CenterContainer.new()
		mc.add_child(more)
		v.add_child(mc)
	care_card.visible = true
	_layout_care_card()


## 가로 화면 돌봄: 패널 없이 이름 리본 + 둥근 반투명 버튼 (Piece by Piece 오른쪽 원형 버튼처럼)
func _render_care_round(c: Dictionary, gr: float, t: float) -> void:
	var id: String = c["id"]
	care_card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	care_card.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(UIKit.banner(c["name"] if gr <= 0 else "%s · 아기" % c["name"], "cat", 13))
	head.add_child(UIKit.icon_button("close", _close_care, 26, UIKit.DARK, "#ffffff"))
	v.add_child(head)
	if gr > 0:
		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", UIKit.dark_style(99, Vector4(10, 2, 12, 2)))
		pill.add_child(UIKit.hbox([UIKit.icon("clock", 13, "#ffffff"), _countdown(float(c["birthTime"]) + Params.GROWTH_WINDOW_MS, "성장까지 ", "", 11, "#ffffff")], 4))
		pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(pill)
	var acts := []
	if gr > 0:
		for a in Personality.CARE_ACTIONS:
			acts.append({"icon": CARE_ICON.get(a["id"], "paw"), "name": _short_care(a["name"]), "cd": Personality.care_cooldown(c, a["id"], t), "cb": (func(aid): return func(): _do_care(id, aid)).call(a["id"])})
	for a in Wellbeing.comfort(c, t):
		if gr > 0 and a["id"] != "clean":
			continue
		acts.append({"icon": CARE_ICON.get(a["id"], "paw"), "name": _short_care(a["name"]), "cd": 0.0, "cb": (func(aid): return func(): _do_daily(id, aid)).call(a["id"]), "pct": a["value"]})
	var grid := GridContainer.new()
	grid.columns = 2 if acts.size() > 4 else 1
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	for a in acts:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 6)
		var b := Button.new()
		b.custom_minimum_size = Vector2(40, 40)
		var cd: float = a["cd"]
		var ring := Color(UIKit.GOLD) if cd <= 0 else Color(1, 1, 1, 0.4)
		var st := UIKit.sb(Color(1, 1, 1, 0.88), 99, 3, ring)
		var hv := UIKit.sb(Color(1, 1, 1, 1), 99, 3, UIKit.GREEN)
		for k in ["normal", "focus"]:
			b.add_theme_stylebox_override(k, st)
		b.add_theme_stylebox_override("hover", hv)
		b.add_theme_stylebox_override("pressed", hv)
		b.add_theme_stylebox_override("disabled", UIKit.sb(Color(1, 1, 1, 0.45), 99, 3, Color(1, 1, 1, 0.3)))
		b.icon = UIKit.icon_tex(a["icon"] if cd <= 0 else "clock")
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for k in ["normal", "focus", "hover", "pressed", "disabled"]:
			var s2: StyleBox = b.get_theme_stylebox(k)
			s2.content_margin_left = 10
			s2.content_margin_right = 10
			s2.content_margin_top = 10
			s2.content_margin_bottom = 10
		for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_disabled_color"]:
			b.add_theme_color_override(k, Color(UIKit.INK))
		b.disabled = cd > 0
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(a["cb"])
		if a.has("pct"):
			b.tooltip_text = "편안함 %d%%" % a["pct"]
		cell.add_child(b)
		var lab := UIKit.label(a["name"] if cd <= 0 else UIKit.fmt(cd), 12, "#ffffff", true, false)
		lab.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
		lab.add_theme_constant_override("shadow_offset_y", 2)
		lab.add_theme_constant_override("shadow_outline_size", 3)
		lab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.add_child(lab)
		if cd > 0:
			cooldown_buttons.append({"button": b, "until": t + cd})
		grid.add_child(cell)
	v.add_child(grid)
	var more := _hud_pill_button("상세 보기", func(): U["sel"] = id; U["homeMode"] = "detail"; _open_panel("home"))
	more.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(more)
	care_card.visible = true
	_layout_care_card()


func _short_care(name: String) -> String:
	return {"밥 채워 주기": "밥", "털실 놀이": "놀이", "쓰다듬기": "쓰담", "화장실 치우기": "청소", "털실로 놀아주기": "놀이",
		"먹이 주기": "먹이", "새 물건 보여주기": "새 물건", "가만히 두기": "가만히"}.get(name, name)


const CARE_ICON := {"feed": "bowl", "yarn": "yarn", "pet": "hand", "clean": "broom", "novel": "gift", "quiet": "moon"}


func _care_btn(icon_name: String, name: String, cooldown: float, cb: Callable) -> Button:
	var b := Button.new()
	b.text = name if cooldown <= 0 else UIKit.fmt(cooldown)
	b.icon = UIKit.icon_tex(icon_name if cooldown <= 0 else "clock")
	b.add_theme_constant_override("icon_max_width", 20)
	b.add_theme_constant_override("h_separation", 8)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var on := narrow
	if narrow:
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(0, 58)
	var pad := Vector4(10, 6, 10, 6)
	var st := UIKit.lip_style(UIKit.GREEN if on else "#fffaf0", UIKit.GREEN_D if on else "#e2cfac", 14, 2, UIKit.GREEN_D if on else UIKit.LINE, pad, 3)
	var hv := UIKit.lip_style(Color(UIKit.GREEN).lightened(0.07) if on else Color("#eef5e3"), UIKit.GREEN_D if on else "#e2cfac", 14, 2, UIKit.GREEN_D if on else UIKit.GREEN, pad, 3)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.add_theme_stylebox_override("focus", st)
	b.add_theme_stylebox_override("disabled", UIKit.lip_style("#efe6d4", "#ddd0b6", 14, 2, "#ddd0b6", pad, 3))
	b.add_theme_font_override("font", Fonts.title())
	b.add_theme_font_size_override("font_size", 14)
	var col := Color.WHITE if on else Color(UIKit.INK)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, col)
	for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(k, col)
	b.add_theme_color_override("font_disabled_color", Color(UIKit.INK2))
	b.add_theme_color_override("icon_disabled_color", Color(UIKit.INK2))
	b.disabled = cooldown > 0
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(cb)
	return b


func _layout_care_card() -> void:
	if not care_card.visible:
		return
	var vp := get_viewport_rect().size
	if narrow:
		var w := vp.x - 16
		care_card.size = Vector2(w, 0)
		var h := care_card.get_combined_minimum_size().y
		care_card.size = Vector2(w, h)
		care_card.position = Vector2(8, vp.y - h - 8)
	else:
		var cm := care_card.get_combined_minimum_size()
		care_card.size = cm
		care_card.position = Vector2(14, 156)


# ───── 작은 팝업: 수입 받기 · 우리 관리 ─────
func _toggle_pop(kind: String) -> void:
	if U["busy"] or modal.visible:
		return
	if pop.visible and pop_kind == kind:
		pop.visible = false
		return
	pop_kind = kind
	pop.visible = true
	_render_pop()


func _render_pop() -> void:
	for ch in pop.get_children():
		pop.remove_child(ch)
		ch.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	pop.add_child(v)
	var x := UIKit.icon_button("×", func(): pop.visible = false, 22, Color(0, 0, 0, 0), UIKit.INK2, 12)
	if pop_kind == "income":
		var n := g.pending_income()
		var tl := UIKit.label("받을 수입 %s냥" % _comma(n), 14, UIKit.INK, true, false)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UIKit.hbox([UIKit.label("🪙", 16, UIKit.INK, false, false), tl, x], 6))
		v.add_child(UIKit.center_label("🕒 최대 %d시간까지 모여요" % Params.INCOME_CAP_HOURS, 10, UIKit.INK2))
		var b := UIKit.button("받기", func(): pop.visible = false; _collect_income(), "leaf", false, n <= 0)
		v.add_child(b)
	else:
		var pen := g.pen_status()
		var pl := UIKit.label("우리 Lv.%d" % pen["level"], 14, UIKit.INK, true, false)
		pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(UIKit.hbox([UIKit.label("🏡", 15, UIKit.INK, false, false), pl, x], 6))
		v.add_child(UIKit.box([UIKit.label("🐱  %d/%d마리" % [pen["count"], pen["capacity"]], 12, UIKit.INK, true, false)], UIKit.PANEL_2, UIKit.PANEL_2, 10, 0, 7))
		if pen["next"] != null:
			var nx: Dictionary = pen["next"]
			v.add_child(UIKit.box([UIKit.label("⬆  %d마리 · %s냥" % [nx["capacity"], _comma(nx["cost"])], 12, UIKit.GREEN_INK, true, false)], "#eef6e6", "#eef6e6", 10, 0, 7))
			v.add_child(UIKit.button("확장", func(): pop.visible = false; _act("upgradepen"), "leaf"))
		else:
			v.add_child(UIKit.center_label("최대 확장 완료", 12, UIKit.GREEN_INK, true))
		var lv := LinkButton.new()
		lv.text = "확장 단계 보기 ›"
		lv.underline = LinkButton.UNDERLINE_MODE_NEVER
		lv.add_theme_font_size_override("font_size", 10)
		lv.add_theme_color_override("font_color", Color(UIKit.INK2))
		lv.pressed.connect(func(): pop.visible = false; _show_pen_levels())
		var lc := CenterContainer.new()
		lc.add_child(lv)
		v.add_child(lc)
	_layout_pop()


func _layout_pop() -> void:
	if not pop.visible:
		return
	var vp := get_viewport_rect().size
	var w := 176.0
	pop.size = Vector2(w, 0)
	pop.size = Vector2(w, pop.get_combined_minimum_size().y)
	if pop_kind == "income":
		pop.position = Vector2(clampf(coins_btn.position.x + coins_btn.size.x - w, 8, vp.x - w - 8), coins_btn.position.y + coins_btn.size.y + 6)
	else:
		var p := Vector2(pen_anchor["x"] + 24, pen_anchor["y"] - pop.size.y * 0.5)
		pop.position = Vector2(clampf(p.x, 8, vp.x - w - 8), clampf(p.y, 56, vp.y - pop.size.y - 8))


# ───── 교배 (부모 선택) ─────
func _candidate_list(slot: String, src: String) -> Array:
	var need := "M" if slot == "father" else "F"
	var other = g.cat(U["breed"]["mother"] if slot == "father" else U["breed"]["father"])
	var t := g.now()
	var list: Array
	if src == "mine":
		list = g.my_cats()
	elif src == "shop":
		list = g.shop_cats()
	else:
		list = []
		for n in g.npcs:
			for id in n["cats"]:
				list.append(g.cat(id))
	var out := []
	for c in list:
		if c == null or c["sex"] != need:
			continue
		var reason := ""
		if c.get("personality") == null:
			reason = "성장 중"
		elif src != "shop" and t - float(c["lastBreedAt"]) < Params.BREED_COOLDOWN_MS:
			reason = "쉬는 중"
		elif other != null and CatEngine.is_forbidden_pair(c, other) != "":
			reason = "가족"
		out.append({"c": c, "reason": reason})
	return out


func _src_label(c: Dictionary) -> String:
	var s := g.source_of(c["id"])
	if s == "mine":
		return "내 고양이"
	if s == "shop":
		return "동물샵 · %d냥" % CatEngine.shop_breed_price(c)
	if s.begins_with("npc"):
		for n in g.npcs:
			if "npc:" + n["id"] == s:
				return n["name"] + "의 고양이"
	return ""


func _breed_view() -> void:
	var B: Dictionary = U["breed"]
	var f = g.cat(B["father"])
	var m = g.cat(B["mother"])
	_head("🐾", "부모 선택")
	panel_head.add_child(UIKit.center_label("교배할 부모 고양이를 선택해 주세요.", 11, UIKit.INK2))
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 8)
	slots.add_child(_slot("father", f, "아빠"))
	slots.add_child(_slot("mother", m, "엄마"))
	panel_head.add_child(slots)
	var pen := g.pen_status()
	if pen["count"] >= pen["capacity"]:
		var full := ClickCard.new().setup(UIKit.sb(UIKit.PEACH_BG, 12, 0, "#ffffff", Vector4(10, 6, 10, 6)), UIKit.sb("#fcd8c8", 12, 0, "#ffffff", Vector4(10, 6, 10, 6)))
		var fl := UIKit.label("⚠ 빈자리가 없어요 (%d/%d) · 눌러서 정리하기" % [pen["count"], pen["capacity"]], 11, UIKit.RED, true)
		full.add_child(fl)
		full.pressed.connect(_show_full_notice)
		panel_body.add_child(full)
	var msg := g.check_breed(f, m) if f != null and m != null else ""
	var ready := f != null and m != null and msg == ""
	var go := UIKit.button("💞  교배하기", _confirm_breed, "leaf", false, not ready)
	var clear := UIKit.button("비우기", func(): B["father"] = null; B["mother"] = null; B["slot"] = "father"; render(), "pale", false, f == null and m == null)
	clear.size_flags_horizontal = Control.SIZE_SHRINK_END
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_body.add_child(UIKit.hbox([go, clear], 6))
	if msg != "":
		panel_body.add_child(UIKit.label(msg, 11, UIKit.RED))
	panel_body.add_child(UIKit.section("%s가 될 고양이" % ("아빠" if B["slot"] == "father" else "엄마")))
	panel_body.add_child(UIKit.folder_tabs([["mine", "내 고양이"], ["npc", "이웃"], ["shop", "동물샵"]], B["src"], func(k): B["src"] = k; render(), 12))
	var list := _candidate_list(B["slot"], B["src"])
	var cards := []
	for e in list:
		var c: Dictionary = e["c"]
		var id: String = c["id"]
		var meta: String = e["reason"] if e["reason"] != "" else ("🪙 %d냥" % CatEngine.shop_breed_price(c) if B["src"] == "shop" else c["name"])
		cards.append(_card(c, {"compact": true, "dis": e["reason"] != "", "sel": id == B[B["slot"]], "meta": meta, "meta_title": B["src"] == "shop", "on": func():
			B[B["slot"]] = id
			if B["mother" if B["slot"] == "father" else "father"] == null:
				B["slot"] = "mother" if B["slot"] == "father" else "father"
			render()}))
	if list.is_empty():
		panel_body.add_child(UIKit.center_label("함께할 수 있는 고양이가 없어요.", 11, UIKit.INK2))
	else:
		panel_body.add_child(UIKit.grid_cols(cards, 4 if _panel_width() > 250 else 3, 6))


func _slot(key: String, c, title: String) -> Control:
	var B: Dictionary = U["breed"]
	var on: bool = B["slot"] == key
	var st := UIKit.sb("#f3f9ee" if on else "#fffdf7", 16, 2, UIKit.GREEN if on else UIKit.LINE, Vector4(6, 6, 6, 6))
	if c == null:
		st.border_color = Color(UIKit.GREEN) if on else Color("#dccfb5")
	var card := ClickCard.new().setup(st, st)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 112)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tag := UIKit.tab_pill(title, UIKit.GREEN if key == "father" else "#a9c08d")
	v.add_child(tag)
	if c != null:
		var cc := CenterContainer.new()
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cc.add_child(UIKit.thumb(c, 128, 62))
		v.add_child(cc)
		v.add_child(UIKit.center_label(c["name"], 12, UIKit.INK, true))
		v.add_child(UIKit.center_label(_src_label(c), 9, UIKit.INK2))
	else:
		v.add_child(UIKit.center_label("＋", 26, UIKit.INK2, true))
		v.add_child(UIKit.center_label("선택하기", 11, UIKit.INK2, true))
	card.add_child(v)
	card.pressed.connect(func(): B["slot"] = key; render())
	return card


func _confirm_breed() -> void:
	var B: Dictionary = U["breed"]
	var f = g.cat(B["father"])
	var m = g.cat(B["mother"])
	if f == null or m == null:
		return
	var pen := g.pen_status()
	if pen["count"] >= pen["capacity"]:
		_show_full_notice()
		return
	var cost := g.breed_cost(f, m)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 10)
	for e in [[f, "아빠", UIKit.GREEN], [m, "엄마", "#a9c08d"]]:
		var col := UIKit.vbox([UIKit.tab_pill(e[1], e[2]), UIKit.thumb_bg(e[0], 160, 92, 14), UIKit.center_label(e[0]["name"], 13, UIKit.INK, true)], 4)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair.add_child(col)
	var cap := HBoxContainer.new()
	cap.add_theme_constant_override("separation", 6)
	cap.add_child(UIKit.rich("🏡 정원 %d/%d → [color=#d6644a]%d/%d[/color]" % [pen["count"], pen["capacity"], pen["count"] + 1, pen["capacity"]], 11))
	cap.add_child(UIKit.label("🪙 비용 %s" % ("%d냥" % cost if cost else "무료"), 11, UIKit.INK, true, false))
	var info := UIKit.box([cap], UIKit.PANEL_2, UIKit.PANEL_2, 12, 0, 8)
	var coins_l := UIKit.center_label("보유한 냥: %s냥" % _comma(int(g.coins)), 11, UIKit.INK2)
	var btns := UIKit.pair(UIKit.button("취소", _close_modal, "gray"), UIKit.button("교배하기", func(): _close_modal(); _run_breed(), "leaf", false, g.coins < cost))
	modal_width = 330
	_open_modal([_modal_head("🐾", "교배 확인"), UIKit.center_label("선택한 두 고양이로 교배를 진행할까요?", 11, UIKit.INK2), pair, info, coins_l, btns])


func _show_full_notice() -> void:
	var pen := g.pen_status()
	modal_width = 280
	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", UIKit.sb("#ffffff", 99, 1, UIKit.LINE, Vector4(14, 3, 14, 3)))
	cap.add_child(UIKit.label("🏡  %d/%d" % [pen["count"], pen["capacity"]], 14, UIKit.INK, true, false))
	cap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_open_modal([UIKit.center_label("🐱💗🐱", 22, UIKit.INK), UIKit.center_label("빈자리가 없어요", 16, UIKit.INK, true), cap,
		UIKit.button("🏡  우리 확장", func(): _close_modal(); _act("upgradepen"), "leaf", false, pen["next"] == null),
		UIKit.button("🏪  동물샵으로", func(): _close_modal(); _navigate("shop"), "gray")])


func _run_breed() -> void:
	if U["busy"]:
		return
	if not world.can_open("breed"):
		_place_notice("breed")
		return
	var B: Dictionary = U["breed"]
	var f = g.cat(B["father"])
	var m = g.cat(B["mother"])
	var r := g.do_breed(B["father"], B["mother"])
	if r.has("error"):
		toast(r["error"])
		return
	audio.play("breed")
	U["busy"] = true
	U["care"] = null
	pop.visible = false
	world.enabled = false
	world.suspended = true
	U["open"] = false
	render()
	breed_overlay.visible = true
	breed_stage.play_breed(f, m, r["kitten"])
	await breed_stage.finished
	breed_overlay.visible = false
	U["busy"] = false
	world.enabled = true
	world.suspended = false
	B["father"] = null
	B["mother"] = null
	B["slot"] = "father"
	U["sel"] = r["kitten"]["id"]
	U["tab"] = "home"
	U["homeMode"] = "list"
	render()
	_show_result(r)


## 새 가족 (+ 새 도감이면 보상)
func _show_result(r: Dictionary) -> void:
	audio.play("birth")
	var k: Dictionary = r["kitten"]
	var pen := g.pen_status()
	var W := "#ffffff"
	var orn := func(text: String) -> Control:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var a := Panel.new()
		a.custom_minimum_size = Vector2(0, 2)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		a.add_theme_stylebox_override("panel", UIKit.sb(Color(1, 1, 1, 0.85)))
		var b2 := a.duplicate()
		h.add_child(a)
		h.add_child(UIKit.icon("leaf", 16, W))
		if text != "":
			h.add_child(UIKit.label(text, 20, W, true, false))
		h.add_child(UIKit.icon("leaf", 16, W))
		h.add_child(b2)
		return h
	var items := []
	items.append(orn.call("새 가족이 태어났어요"))
	var stage := HBoxContainer.new()
	stage.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_theme_constant_override("separation", 14)
	stage.add_child(UIKit.thumb(k, 256, 170))
	var stamp := UIKit.icon("stamp_white", 60)
	stage.add_child(stamp)
	items.append(stage)
	items.append(UIKit.rich("[center][b]%s[/b] %s[/center]" % [k["name"], UIKit.sex_text(k)], 20, W))
	items.append(UIKit.center_label("%s · %s · %s" % [CatEngine.grade_label(k), _coat_text(k), _pattern_text(k)], 13, Color(1, 1, 1, 0.85), true))
	var par := HBoxContainer.new()
	par.alignment = BoxContainer.ALIGNMENT_CENTER
	par.add_theme_constant_override("separation", 6)
	par.add_child(UIKit.label("부모", 12, Color(1, 1, 1, 0.75), true, false))
	par.add_child(UIKit.thumb(r["father"], 96, 34))
	par.add_child(UIKit.label("×", 13, W, true, false))
	par.add_child(UIKit.thumb(r["mother"], 96, 34))
	items.append(par)
	if r["reward"]:
		var rw := PanelContainer.new()
		rw.add_theme_stylebox_override("panel", UIKit.sb(Color(1, 1, 1, 0.16), 99, 0, "#ffffff", Vector4(14, 4, 16, 4)))
		rw.add_child(UIKit.hbox([UIKit.icon("book", 16, W), UIKit.label("새 도감 등록!", 13, W, true, false), UIKit.icon("coin", 16), UIKit.label("+%d냥" % r["reward"], 13, W, true, false)], 6))
		rw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		items.append(rw)
	if pen["over"] > 0:
		items.append(UIKit.center_label("정원을 %d마리 초과했어요. 판매하거나 확장해야 추가 교배할 수 있어요." % pen["over"], 12, "#ffd2c4", true))
	items.append(UIKit.center_label("앞으로 1시간 동안 돌봐 주면 성격이 정해져요", 11, Color(1, 1, 1, 0.75), true))
	items.append(orn.call(""))
	var kid: String = k["id"]
	var go := UIKit.button("🏠 우리집으로", func(): _close_modal(); _open_care(kid), "leaf")
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.custom_minimum_size = Vector2(180, 0)
	items.append(go)
	showcase = true
	modal_dim.color = Color(0.07, 0.18, 0.16, 0.78)
	modal_dialog.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	modal_width = 460
	for ch in modal_banner.get_children():
		modal_banner.remove_child(ch)
		ch.queue_free()
	modal_banner_set = true
	_open_modal(items)


func _dex_view() -> void:
	var tot := g.dex_totals()
	var total_kinds: int = Genetics.PHENOTYPE_ORDER.size() + 8
	if U["dexSel"] != null and g.cat(U["dexSel"]) != null:
		_dex_detail(g.cat(U["dexSel"]))
		return
	U["dexSel"] = null
	var keys := g.dex.keys()
	var entries := []
	for k in keys:
		var c = g.cat(g.dex[k]["catId"])
		if c != null:
			entries.append({"k": k, "c": c})
	var filtered: bool = U["dexSearch"].strip_edges() != "" or not (U["dexGrade"] is int and U["dexGrade"] == -1)
	if U["dexGrade"] is int and U["dexGrade"] >= 0:
		entries = entries.filter(func(e): return e["c"]["grade"] == U["dexGrade"])
	if U["dexGrade"] is String and U["dexGrade"] == "S":
		entries = entries.filter(func(e): return e["c"].get("special") != null or e["c"].get("fantasy") != null)
	entries.sort_custom(func(a, b): return g.dex[a["k"]]["first"] > g.dex[b["k"]]["first"])
	var query: String = U["dexSearch"].strip_edges().to_lower()
	if query != "":
		entries = entries.filter(func(e):
			var c: Dictionary = e["c"]
			var pname: String = Personality.PERSONALITIES[c["personality"]]["name"] if c.get("personality") != null else "성장 중"
			return ("%s %s %s %s" % [c["name"], _desc(c), CatEngine.grade_label(c), pname]).to_lower().contains(query))
	var shown := entries.slice(0, U["dexPage"] * 60)
	_head("📖", "고양이 도감 · 발견 %d종" % tot["found"])
	var search := LineEdit.new()
	search.placeholder_text = "🔍  이름, 털색, 무늬, 성격"
	search.max_length = 80
	search.text = U["dexSearch"]
	search.clear_button_enabled = true
	search.add_theme_stylebox_override("normal", UIKit.sb("#ffffff", 99, 1, UIKit.LINE, Vector4(12, 5, 12, 5)))
	search.add_theme_stylebox_override("focus", UIKit.sb("#ffffff", 99, 2, UIKit.GREEN, Vector4(12, 5, 12, 5)))
	search.add_theme_font_size_override("font_size", 12)
	search.text_changed.connect(func(text):
		U["dexSearch"] = text
		U["dexPage"] = 1
		dex_timer.start())
	search.text_submitted.connect(func(text):
		dex_timer.stop()
		U["dexSearch"] = text
		U["dexPage"] = 1
		render())
	panel_head.add_child(search)
	if query != "" or search.text != "":
		search.call_deferred("grab_focus")
		search.call_deferred("set_caret_column", search.text.length())
	var chips := [UIKit.chip("전체", U["dexGrade"] is int and U["dexGrade"] == -1, func(): U["dexGrade"] = -1; U["dexPage"] = 1; render())]
	for i in Params.GRADES.size():
		var gi := i
		chips.append(UIKit.chip(Params.GRADES[i], U["dexGrade"] is int and U["dexGrade"] == i, func(): U["dexGrade"] = gi; U["dexPage"] = 1; render()))
	chips.append(UIKit.chip("스페셜", U["dexGrade"] is String, func(): U["dexGrade"] = "S"; U["dexPage"] = 1; render()))
	panel_head.add_child(UIKit.row(chips, 4))
	if entries.is_empty() and filtered:
		panel_body.add_child(UIKit.vbox([UIKit.spacer(18), UIKit.center_label("🐈❔", 34, "#d9c6a6"), UIKit.center_label("아직 발견하지 못했어요", 13, UIKit.INK, true), UIKit.spacer(4),
			UIKit.button("▽  필터 초기화", func(): U["dexGrade"] = -1; U["dexSearch"] = ""; U["dexPage"] = 1; render(), "leaf")], 6))
	else:
		var cols := 3 if _panel_width() < 360 else 4
		var cards := []
		for e in shown:
			var id: String = e["c"]["id"]
			cards.append(_card(e["c"], {"compact": true, "meta": CatEngine.phenotype_name(e["c"]), "on": func(): U["dexSel"] = id; render()}))
		if not filtered:
			var missing := mini(maxi(0, total_kinds - tot["found"]), cols * 2 - (cards.size() % cols if cards.size() % cols else 0) if cards.size() % cols else cols)
			for i in missing:
				var ph := PanelContainer.new()
				ph.add_theme_stylebox_override("panel", UIKit.sb(UIKit.PANEL_2, 14, 0, "#ffffff", Vector4(5, 5, 5, 6)))
				ph.add_child(UIKit.vbox([UIKit.center_label("?", 26, "#cdbb9d", true), UIKit.center_label("미발견", 10, "#cdbb9d")], 2))
				cards.append(ph)
		panel_body.add_child(UIKit.grid_cols(cards, cols, 6))
		if shown.size() < entries.size():
			var more := CenterContainer.new()
			more.add_child(UIKit.button("더 보기", func(): U["dexPage"] += 1; render(), "gray", true))
			panel_body.add_child(more)
	var prog := HBoxContainer.new()
	prog.add_theme_constant_override("separation", 8)
	prog.add_child(UIKit.label("📖 도감 달성도", 10, UIKit.INK, true, false))
	prog.add_child(UIKit.bar(float(tot["found"]) / maxf(1, total_kinds), 8))
	prog.add_child(UIKit.label("%d / %d종" % [tot["found"], total_kinds], 10, UIKit.INK2, true, false))
	panel_body.add_child(UIKit.box([prog, UIKit.hint("일반 %d/%d · 스페셜 %d/4 · 판타지 %d/4 · %d종 더 발견하면 보너스 %d냥" % [tot["normal"], Genetics.PHENOTYPE_ORDER.size(), tot["special"], tot["fantasy"], Params.DEX_MILESTONE_EVERY - (keys.size() % Params.DEX_MILESTONE_EVERY), Params.DEX_MILESTONE_REWARD])], UIKit.PANEL_2, UIKit.PANEL_2, 12, 0, 8))
	panel_body.add_child(UIKit.button("🧪  유전 실험실 · 이론 확률과 교배 표본 비교", _open_lab, "gray", true))


func _dex_detail(c: Dictionary) -> void:
	_head("", "도감 상세", func(): U["dexSel"] = null; render())
	var big := CenterContainer.new()
	big.add_child(UIKit.thumb(c, 220, 150))
	panel_body.add_child(big)
	panel_body.add_child(UIKit.rich("[center][b]%s[/b][/center]" % CatEngine.phenotype_name(c), 16))
	var done := PanelContainer.new()
	done.add_theme_stylebox_override("panel", UIKit.sb("#eef6e6", 99, 0, "#ffffff", Vector4(10, 1, 10, 1)))
	done.add_child(UIKit.label("✔ 발견 완료", 11, UIKit.GREEN_INK, true, false))
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel_body.add_child(done)
	var feats := UIKit.row([UIKit.chip(_coat_text(c)), UIKit.chip(_pattern_text(c)), _badge(c)] + _tags(c), 4)
	feats.alignment = FlowContainer.ALIGNMENT_CENTER
	panel_body.add_child(UIKit.label("🐱 털 특징", 12, UIKit.INK, true))
	panel_body.add_child(feats)
	panel_body.add_child(UIKit.info_row("", "대표 고양이", "%s (%s)" % [c["name"], _src_label(c) if _src_label(c) != "" else "기록"], 11))
	panel_body.add_child(UIKit.button("자세히 보기", func(): _show_detail(c["id"], true), "gray", true))


# ───── 동물샵 (교배 상대 · 판매) ─────
func _shop_view() -> void:
	if U["shopMode"] == "buy" and U["shopSel"] != null and g.cat(U["shopSel"]) != null and g.source_of(U["shopSel"]) == "shop":
		_shop_detail(g.cat(U["shopSel"]))
		return
	U["shopSel"] = null
	_head("🏪", "동물샵")
	panel_head.add_child(UIKit.segmented([["buy", "🐱 교배 상대"], ["sell", "🏷 판매"]], U["shopMode"], func(k): U["shopMode"] = k; render()))
	if U["shopMode"] == "buy":
		var line := UIKit.hbox([UIKit.expand(), UIKit.label("🔄 목록 갱신", 10, UIKit.INK2, true, false), _countdown(g.shop_refresh_at, "", "", 10, UIKit.INK), UIKit.expand()], 5)
		panel_body.add_child(line)
		var cards := []
		for c in g.shop_cats():
			var id: String = c["id"]
			cards.append(_card(c, {"meta": "🪙 %d냥" % CatEngine.shop_breed_price(c), "meta_title": true, "meta_color": UIKit.INK, "on": func(): U["shopSel"] = id; render()}))
		panel_body.add_child(UIKit.grid_cols(cards, 3, 6))
		panel_body.add_child(UIKit.hint("교배하면 그 고양이는 가게를 떠나고 새 친구가 와요. 새끼는 항상 1마리, 내가 데려가요. 6시간마다 입고."))
	else:
		panel_body.add_child(UIKit.center_label("판매할 고양이를 선택하세요", 11, UIKit.INK2))
		var cards := []
		for c in g.my_cats():
			var id2: String = c["id"]
			var meta := UIKit.vbox([UIKit.center_label("🪙 %d냥" % CatEngine.sell_price(c), 11, UIKit.INK, true), UIKit.center_label("📈 %d냥/일" % int(CatEngine.income_per_hour(c) * 24), 9, UIKit.INK2)], 0)
			cards.append(_card(c, {"compact": true, "sel": U["sellSel"] == id2, "meta_node": meta, "on": func(): U["sellSel"] = id2; render()}))
		panel_body.add_child(UIKit.grid_cols(cards, 3, 6))
		var s = g.cat(U["sellSel"]) if U["sellSel"] != null else null
		if s != null and g.source_of(s["id"]) == "mine":
			var sid: String = s["id"]
			var prev := UIKit.box([UIKit.hbox([UIKit.thumb(s, 96, 46), UIKit.vbox([UIKit.label(s["name"], 13, UIKit.INK, true, false),
				UIKit.label("털색 %s · %s" % [_coat_text(s), _pattern_text(s)], 10, UIKit.INK2, false, false)], 1)], 8),
				UIKit.info_row("🪙", "판매가", "%d냥" % CatEngine.sell_price(s), 11), UIKit.info_row("📈", "수익", "%d냥/일" % int(CatEngine.income_per_hour(s) * 24), 11),
				UIKit.button("🏷  판매", func(): _sell(sid), "peach")], "#ffffff", UIKit.LINE, 14, 1, 10)
			panel_body.add_child(prev)


func _shop_detail(c: Dictionary) -> void:
	var id: String = c["id"]
	_head("🏪", "교배 상대 상세", func(): U["shopSel"] = null; render())
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(UIKit.thumb_bg(c, 160, 100, 14))
	var right := UIKit.vbox([UIKit.rich("[b]%s[/b] %s" % [c["name"], UIKit.sex_text(c)], 16), UIKit.row([_badge(c)] + _tags(c), 4),
		UIKit.info_row("🎨", "털색", _coat_text(c), 11), UIKit.info_row("◐", "무늬", _pattern_text(c), 11)], 4)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(right)
	panel_body.add_child(top)
	panel_body.add_child(UIKit.box([UIKit.label("🔒 유전자 정보", 11, UIKit.INK, true), UIKit.hint("내 고양이만 확인할 수 있어요%s" % (" · 숨은 열성 보인자 %d개 (가격에 반영)" % c["carriers"] if c["carriers"] else ""))], UIKit.PANEL_2, UIKit.PANEL_2, 12, 0, 8))
	var cost := UIKit.box([UIKit.center_label("교배 비용", 10, UIKit.INK2), UIKit.center_label("🪙 %d냥" % CatEngine.shop_breed_price(c), 15, UIKit.INK, true)], "#ffffff", UIKit.LINE, 12, 1, 6)
	var pick := UIKit.button("💞  교배 상대 선택", func():
		var B: Dictionary = U["breed"]
		B["father" if c["sex"] == "M" else "mother"] = id
		B["slot"] = "mother" if c["sex"] == "M" else "father"
		B["src"] = "mine"
		U["shopSel"] = null
		toast("%s을(를) 교배 상대로 골랐어요. 교배집에서 마저 골라 주세요" % c["name"])
		_goto_tab("breed"), "leaf")
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_body.add_child(UIKit.hbox([cost, pick], 8))


# ───── 이웃 방문 ─────
func _npc_index(npc_id) -> int:
	for i in g.npcs.size():
		if g.npcs[i]["id"] == npc_id:
			return i
	return 0


func _npc_view() -> void:
	var n: Dictionary = g.npcs[_npc_index(U["npc"])] if U["npc"] != null else g.npcs[0]
	var nid: String = n["id"]
	_head("", "이웃 방문")
	var face := PanelContainer.new()
	face.add_theme_stylebox_override("panel", UIKit.sb(UIKit.PANEL_2, 18, 0, "#ffffff", Vector4(2, 2, 2, 0)))
	face.add_child(UIKit.npc_portrait(_npc_index(nid), 192, 84))
	var name_pill := UIKit.banner(n["name"], "", 13)
	name_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var talk := UIKit.vbox([name_pill, UIKit.label("함께 교환하거나\n교배할까요?", 12, UIKit.INK, false, true)], 5)
	talk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	talk.alignment = BoxContainer.ALIGNMENT_CENTER
	panel_head.add_child(UIKit.hbox([face, talk], 10))
	if U["npcSel"] == null or not (U["npcSel"] in n["cats"]):
		U["npcSel"] = n["cats"][0] if not n["cats"].is_empty() else null
	var cards := []
	for id in n["cats"]:
		var c = g.cat(id)
		if c == null:
			continue
		var cid: String = id
		cards.append(_card(c, {"compact": true, "sel": cid == U["npcSel"], "meta": c["name"], "on": func(): U["npcSel"] = cid; render()}))
	panel_body.add_child(UIKit.box([UIKit.label("%s의 고양이" % n["name"], 11, UIKit.INK2, true), UIKit.grid_cols(cards, 3, 6)], UIKit.PANEL_2, UIKit.PANEL_2, 14, 0, 8))
	var sel = g.cat(U["npcSel"]) if U["npcSel"] != null else null
	if sel != null:
		var sid: String = sel["id"]
		var info := UIKit.vbox([UIKit.rich_inline("[b]%s[/b] %s" % [sel["name"], UIKit.sex_text(sel)], 13), UIKit.label(_desc(sel), 11, UIKit.INK2, false, false)], 0)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var badge := _badge(sel)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		panel_body.add_child(UIKit.hbox([UIKit.thumb(sel, 96, 40), info, badge], 6))
		panel_body.add_child(UIKit.pair(UIKit.button("🔄  교환", func(): _open_trade(nid, sid), "leaf"), UIKit.button("💗  교배 신청", func(): _npc_breed(sid), "gray")))
		panel_body.add_child(UIKit.button("자세히 보기", func(): _show_detail(sid, true), "pale", true))
	panel_body.add_child(UIKit.hint("이웃은 교환과 교배 신청을 언제나 수락해요."))


# ───────────────────────── 모달 ─────────────────────────
func _open_modal(items: Array) -> void:
	pending_confirm = Callable()
	stick_release()
	world.keys = {}
	world.cancel_journey()
	pop.visible = false
	if not modal_banner_set:
		for ch in modal_banner.get_children():
			modal_banner.remove_child(ch)
			ch.queue_free()
		modal_has_close = true
	modal_banner_set = false
	for ch in modal_body.get_children():
		modal_body.remove_child(ch)
		ch.queue_free()
	for it in items:
		if it != null:
			modal_body.add_child(it)
	modal.visible = true
	world.enabled = false
	pen_button.visible = false
	_refresh_hud()
	_fit_modal()
	await get_tree().process_frame
	_fit_modal()


func _close_modal() -> void:
	if not modal.visible:
		return
	modal.visible = false
	if showcase:
		showcase = false
		modal_dim.color = Color(0.25, 0.2, 0.12, 0.28)
		modal_dialog.add_theme_stylebox_override("panel", UIKit.panel_style(22, Vector4(18, 40, 12, 18)))
	modal_width = 340
	for ch in modal_body.get_children():
		ch.queue_free()
	pending_confirm = Callable()
	if not U["busy"]:
		world.enabled = true
	_refresh_hud()


## 확인창: 제목 · 설명 · (경고) · [취소][확인]
func _confirm(title: String, message: String, action: Callable, ok_text := "확인", variant := "leaf", warn := "") -> void:
	var items := [_modal_title_center("", title), UIKit.center_label(message, 12, UIKit.INK)]
	if warn != "":
		items.append(UIKit.box([UIKit.center_label("⚠ " + warn, 11, UIKit.RED, true)], UIKit.PEACH_BG, UIKit.PEACH_BG, 10, 0, 6))
	items.append(UIKit.pair(UIKit.button("취소", _close_modal, "gray"), UIKit.button(ok_text, func():
		var a := pending_confirm
		_close_modal()
		if a.is_valid():
			a.call(), variant)))
	modal_width = 300
	await _open_modal(items)
	pending_confirm = action


func _show_capacity_notice() -> void:
	var pen := g.pen_status()
	if pen["over"] <= 0:
		return
	modal_width = 290
	_open_modal([UIKit.center_label("🏡", 24, UIKit.INK), UIKit.center_label("우리 정원 안내", 15, UIKit.INK, true),
		UIKit.box([UIKit.center_label("⚠ %d/%d마리 · %d마리 초과" % [pen["count"], pen["capacity"], pen["over"]], 12, UIKit.RED, true)], UIKit.PEACH_BG, UIKit.PEACH_BG, 10, 0, 6),
		UIKit.center_label("고양이는 보존돼요.\n정리하거나 확장해 주세요.", 11, UIKit.INK),
		UIKit.pair(UIKit.button("🏪 동물샵으로", func(): _navigate("shop"), "leaf"), UIKit.button("나중에", _close_modal, "gray"))])


## 장소 이용 제한: 그 장소에서만 할 수 있는 일
func _place_notice(zone: String) -> void:
	modal_width = 280
	var name := _place_short(zone)
	_open_modal([UIKit.center_label({"shop": "🏪", "breed": "💞", "dex": "📖"}.get(zone, "🏡"), 30, UIKit.INK),
		UIKit.box([UIKit.center_label("ⓘ  %s에서 이용할 수 있어요" % name, 12, UIKit.RED, true)], UIKit.PEACH_BG, UIKit.PEACH_BG, 99, 0, 6),
		UIKit.pair(UIKit.button("📍 %s(으)로 이동" % name, func(): _navigate(zone), "leaf"), UIKit.button("닫기", _close_modal, "gray"))])


# ───── 마을 지도 ─────
func _show_map() -> void:
	if U["mapSel"] == null:
		for z in world.zones:
			if z["id"] == "shop":
				U["mapSel"] = "shop"
	var map := VillageMapView.new().setup(world.pens, world.zones, world.player_xz(), g.npcs)
	map.selected = U["mapSel"]
	map.custom_minimum_size = Vector2(0, 230 if not narrow else 210)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 8)
	side.custom_minimum_size = Vector2(150 if not narrow else 0, 0)
	var fill_side := func():
		for ch in side.get_children():
			ch.queue_free()
		var zid = U["mapSel"]
		var zone = null
		for z in world.zones:
			if z["id"] == zid:
				zone = z
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIKit.sb("#ffffff", 14, 1, UIKit.LINE, Vector4(10, 12, 10, 12)))
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var v := UIKit.vbox([], 8)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(v)
		if zone == null:
			v.add_child(UIKit.center_label("지도에서 장소를\n눌러 주세요", 12, UIKit.INK2, true))
		else:
			var full := Locations.destination_name(zid, g.npcs)
			var icon := full.substr(0, full.find(" ")) if full.find(" ") > 0 else "📍"
			var ic_box := CenterContainer.new()
			ic_box.add_child(UIKit.icon(VillageMapView.zone_icon(zid), 40, UIKit.INK))
			v.add_child(ic_box)
			var here: bool = world.near_zone(zid)
			var dist := roundi(world.player_xz().distance_to(Vector2(zone["x"], zone["z"])))
			v.add_child(UIKit.center_label("%s · %s" % [_place_short(zid), "여기" if here else "%dm" % dist], 13, UIKit.INK, true))
			v.add_child(UIKit.button("이동" if not here else "열기", func():
				if here:
					_close_modal()
					_handle_zone(zid)
				else:
					_navigate(zid), "leaf"))
		side.add_child(card)
	fill_side.call()
	map.picked.connect(func(id):
		U["mapSel"] = id
		map.selected = id
		map.queue_redraw()
		fill_side.call())
	var mapbox := PanelContainer.new()
	mapbox.add_theme_stylebox_override("panel", UIKit.sb("#e4efd2", 14, 0, "#ffffff", Vector4(4, 4, 4, 4)))
	mapbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mapbox.add_child(map)
	var body: Container = VBoxContainer.new() if narrow else HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.add_child(mapbox)
	body.add_child(side)
	modal_width = 640 if not narrow else 440
	_open_modal([_modal_head("🗺", "마을 지도"), body])


func _show_pen_levels() -> void:
	var rows := []
	for i in Params.PEN_LEVELS.size():
		var lv: Dictionary = Params.PEN_LEVELS[i]
		var cur := i + 1 == g.pen_level
		var r := PanelContainer.new()
		r.add_theme_stylebox_override("panel", UIKit.sb(UIKit.GREEN if cur else "#ffffff", 10, 0 if cur else 1, UIKit.LINE, Vector4(10, 3, 10, 3)))
		var col := "#ffffff" if cur else UIKit.INK
		var a := UIKit.label("Lv.%d" % (i + 1), 11, col, true, false)
		a.custom_minimum_size = Vector2(40, 0)
		var b := UIKit.label("%d마리%s" % [lv["capacity"], (" · %s냥" % _comma(lv["cost"])) if i else ""], 11, col, false, false)
		r.add_child(UIKit.hbox([a, b], 8))
		rows.append(r)
	var list := UIKit.vbox(rows, 4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var maxed := g.pen_level >= Params.PEN_LEVELS.size()
	var right := UIKit.vbox([UIKit.center_label("🏡", 34, UIKit.INK), UIKit.badge("Lv.%d" % g.pen_level, UIKit.GREEN),
		UIKit.center_label("최대 확장 완료" if maxed else "현재 단계", 13, UIKit.INK, true),
		UIKit.box([UIKit.info_row("🐱", "수용 마리 수", "%d마리" % g.pen_status()["capacity"], 11)], "#ffffff", UIKit.LINE, 10, 1, 6)], 6)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_width = 420
	_open_modal([_modal_title_center("🏡", "우리 확장 단계"), UIKit.hbox([list, right], 12),
		UIKit.hint("냥은 시간 수입·새 도감 보상·동물샵 판매로 모아요. 초과한 고양이를 자동으로 팔거나 삭제하지 않아요.")])


# ───── 설정 (소리 · 도움말 · 저장 관리 · 새 게임) ─────
func _show_settings() -> void:
	if U["busy"]:
		return
	var nav := VBoxContainer.new()
	nav.add_theme_constant_override("separation", 5)
	nav.custom_minimum_size = Vector2(110, 0)
	for it in [["sound", "🔊  소리"], ["help", "❔  도움말"], ["save", "💾  저장 관리"], ["new", "🔄  새 게임"]]:
		var key: String = it[0]
		var b := UIKit.button(it[1], func(): U["settings"] = key; _show_settings(), "leaf" if U["settings"] == key else "gray", true)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		nav.add_child(b)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match U["settings"]:
		"help":
			for line in ["🕹  WASD·방향키 또는 땅을 클릭해 이동해요. 모바일은 왼쪽 아래 조이스틱.", "🐱  고양이를 누르면 밥·놀이·쓰담·청소를 할 수 있어요.",
				"🗺  지도에서 장소를 고르면 걸어가요. 도착하면 메뉴가 열려요.", "🪙  오른쪽 위 냥을 누르면 모인 수입을 받아요.", "💞  교배집 · 🏪 동물샵 · 📖 도서관 · 🏘 이웃 집에 다가가 보세요."]:
				body.add_child(UIKit.label(line, 11, UIKit.INK))
			body.add_child(UIKit.row([UIKit.button("🏡 우리 확장 단계", _show_pen_levels, "gray", true), UIKit.button("🗺 장소 안내", _show_map, "gray", true)]))
		"save":
			body.add_child(UIKit.label("💾 진행 백업", 13, UIKit.INK, true))
			body.add_child(UIKit.label("현재 게임의 진행 상황을 파일로 저장할 수 있어요.", 11, UIKit.INK2))
			body.add_child(UIKit.button("⬇  백업 저장", _backup, "leaf"))
			body.add_child(UIKit.divider())
			body.add_child(UIKit.label("📂 백업 불러오기", 13, UIKit.INK, true))
			body.add_child(UIKit.label("이전에 저장한 백업 파일로 현재 진행을 교체해요.", 11, UIKit.INK2))
			body.add_child(UIKit.button("⬆  불러오기", _restore, "gray"))
			if g.save_error != "":
				body.add_child(UIKit.label(g.save_error, 11, UIKit.RED))
		"new":
			body.add_child(UIKit.box([UIKit.label("ⓘ  새로 시작할까요?", 13, UIKit.INK, true), UIKit.label("현재 진행이 교체됩니다.", 11, UIKit.INK)], UIKit.PEACH_BG, UIKit.PEACH_BG, 12, 0, 10))
			var keep := CheckBox.new()
			keep.text = "현재 진행 백업 (권장)"
			keep.button_pressed = true
			keep.add_theme_font_size_override("font_size", 11)
			keep.add_theme_color_override("font_color", Color(UIKit.INK))
			body.add_child(keep)
			body.add_child(UIKit.button("🔄  새 게임", func():
				if keep.button_pressed:
					_backup()
				_do_reset(), "peach"))
		_:
			for kv in [["music", "🎵  배경음악"], ["effects", "🐾  효과음"]]:
				var key: String = kv[0]
				var value_label := UIKit.label("%d%%" % roundi(audio.volumes[key] * 100), 11, UIKit.INK2, false, false)
				var head := HBoxContainer.new()
				var nm := UIKit.label(kv[1], 12, UIKit.INK, true, false)
				nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				head.add_child(nm)
				head.add_child(value_label)
				var slider := HSlider.new()
				slider.min_value = 0
				slider.max_value = 100
				slider.step = 1
				slider.value = roundi(audio.volumes[key] * 100)
				slider.custom_minimum_size = Vector2(0, 22)
				slider.value_changed.connect(func(v):
					var vols: Dictionary = audio.volumes.duplicate()
					vols[key] = v / 100.0
					audio.set_volumes(vols)
					value_label.text = "%d%%" % roundi(audio.volumes[key] * 100)
					if not Preferences.save_audio(g.storage, audio.volumes):
						toast("음량을 저장하지 못했어요. 현재 창에는 적용했어요"))
				body.add_child(head)
				body.add_child(slider)
			body.add_child(UIKit.divider())
			var toggle := CheckButton.new()
			toggle.text = "🔊  소리 켜기"
			toggle.button_pressed = audio.enabled
			toggle.add_theme_font_override("font", Fonts.title())
			toggle.add_theme_font_size_override("font_size", 12)
			toggle.add_theme_color_override("font_color", Color(UIKit.INK))
			toggle.add_theme_color_override("font_hover_color", Color(UIKit.INK))
			toggle.add_theme_color_override("font_pressed_color", Color(UIKit.INK))
			toggle.toggled.connect(func(_on): _toggle_sound())
			body.add_child(toggle)
			body.add_child(UIKit.hint("음량은 이 기기에 기억해요. 게임을 다시 열면 소리는 직접 켜 주세요."))
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 12)
	if narrow:
		var top := HFlowContainer.new()
		top.add_theme_constant_override("h_separation", 5)
		for b in nav.get_children():
			b.reparent(top)
		modal_width = 420
		_open_modal([_modal_title_center("⚙", "설정"), top, UIKit.divider(), body])
	else:
		split.add_child(nav)
		var sep := Panel.new()
		sep.custom_minimum_size = Vector2(1, 0)
		sep.add_theme_stylebox_override("panel", UIKit.sb(UIKit.LINE))
		split.add_child(sep)
		split.add_child(body)
		modal_width = 440
		_open_modal([_modal_title_center("⚙", "설정"), split])


func _toggle_sound() -> void:
	audio.set_enabled(not audio.enabled)


func _guide_seen() -> bool:
	return g.storage.get_item("nyang-ui-guide-v1") != null


func _mark_guide_seen() -> void:
	g.storage.set_item("nyang-ui-guide-v1", "1")


# ───── 상세 모달 (내 고양이가 아닌 고양이도) ─────
func _show_detail(id: String, _view_only: bool) -> void:
	var c = g.cat(id)
	if c == null:
		return
	var owned := g.source_of(id) == "mine"
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.add_child(UIKit.thumb_bg(c, 192, 120, 16))
	var right := UIKit.vbox([UIKit.rich("[b]%s[/b] %s" % [c["name"], UIKit.sex_text(c)], 17), UIKit.row([_badge(c), _personality_chip(c)] + _tags(c), 4),
		UIKit.info_row("🎨", "털색", _coat_text(c), 11), UIKit.info_row("◐", "무늬", _pattern_text(c), 11), UIKit.info_row("🏠", "소속", _src_label(c), 11)], 4)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(right)
	var bars := []
	for kv in [["whisker", "수염 길이"], ["ear", "귀 크기"], ["face", "얼굴 둥글기"], ["bulk", "체형(뚱냥)"]]:
		var r := HBoxContainer.new()
		var l := UIKit.label(kv[1], 10, UIKit.INK2, false, false)
		l.custom_minimum_size = Vector2(70, 0)
		r.add_child(l)
		r.add_child(UIKit.bar(c["body"][kv[0]], 7))
		bars.append(r)
	modal_width = 420
	_open_modal([_modal_head("🐱", "%s 상세" % c["name"]), top, UIKit.vbox(bars, 3), _gene_table(c, owned), UIKit.label("🌳 가계도", 12, UIKit.INK, true), _family_tree(c)])


# ───── 교환 ─────
func _open_trade(npc_id: String, npc_cat_id: String) -> void:
	if not world.near_zone("npc:" + npc_id):
		_navigate("npc:" + npc_id)
		return
	var n: Dictionary = g.npcs[_npc_index(npc_id)]
	var c = g.cat(npc_cat_id)
	var chosen := {"id": null}
	var grid_box := VBoxContainer.new()
	var next_btn := UIKit.button("다음", func():
		if chosen["id"] != null:
			_trade_confirm(chosen["id"], npc_id, npc_cat_id), "leaf", false, true)
	next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next_btn.custom_minimum_size = Vector2(140, 0)
	var fill := func(fill_self: Callable):
		for ch in grid_box.get_children():
			ch.queue_free()
		var cards := []
		for m in g.my_cats():
			var mid: String = m["id"]
			cards.append(_card(m, {"compact": true, "sel": chosen["id"] == mid, "meta": m["name"], "on": func():
				chosen["id"] = mid
				next_btn.disabled = false
				fill_self.call(fill_self)}))
		grid_box.add_child(UIKit.grid_cols(cards, 4, 6))
	fill.call(fill)
	var them := UIKit.box([UIKit.hbox([UIKit.vbox([UIKit.label("%s의 고양이" % n["name"], 12, UIKit.INK, true, false), UIKit.label("(교환 받을 고양이)", 10, UIKit.INK2, false, false), UIKit.rich("[b]%s[/b] %s" % [c["name"], UIKit.sex_text(c)], 12)], 2), UIKit.expand(), UIKit.thumb_bg(c, 128, 70, 12)], 8)], UIKit.PANEL_2, UIKit.PANEL_2, 14, 0, 10)
	modal_width = 380
	_open_modal([_modal_title_center("", "교환 대상 선택"), them, UIKit.center_label("교환할 내 고양이", 11, UIKit.INK2, true), grid_box, next_btn])


func _trade_confirm(my_id: String, npc_id: String, npc_cat_id: String) -> void:
	var n: Dictionary = g.npcs[_npc_index(npc_id)]
	var a = g.cat(my_id)
	var b = g.cat(npc_cat_id)
	var col := func(c: Dictionary, title: String) -> Control:
		var v := UIKit.vbox([UIKit.badge(title, "#b08a5a"), UIKit.thumb_bg(c, 160, 90, 14), UIKit.center_label(c["name"], 12, UIKit.INK, true)], 4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return v
	var mid := UIKit.label("🔄", 22, UIKit.GREEN_D, true, false)
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	modal_width = 320
	_open_modal([_modal_title_center("", "교환 확인"), UIKit.hbox([col.call(a, "내 고양이"), mid, col.call(b, "%s의 고양이" % n["name"])], 8),
		UIKit.box([UIKit.center_label("ⓘ  교환하면 되돌릴 수 없어요.", 11, UIKit.RED, true)], UIKit.PEACH_BG, UIKit.PEACH_BG, 99, 0, 6),
		UIKit.pair(UIKit.button("취소", _close_modal, "gray"), UIKit.button("🔄  교환", func(): _do_trade(my_id, npc_id, npc_cat_id), "leaf"))])


func _do_trade(my_id: String, npc_id: String, npc_cat_id: String) -> void:
	if not world.near_zone("npc:" + npc_id):
		_close_modal()
		_navigate("npc:" + npc_id)
		return
	if g.trade(my_id, npc_id, npc_cat_id):
		toast("교환했어요!", true)
		_close_modal()
		U["sel"] = npc_cat_id
		U["npcSel"] = my_id
		render()
	else:
		_close_modal()
		if g.pen_status()["over"] > 0:
			_show_full_notice()
		else:
			toast("지금은 교환할 수 없어요")


func _npc_breed(id: String) -> void:
	var c = g.cat(id)
	var B: Dictionary = U["breed"]
	B["father" if c["sex"] == "M" else "mother"] = id
	B["slot"] = "mother" if c["sex"] == "M" else "father"
	B["src"] = "mine"
	toast("💌 교배 신청을 보냈어요! 이웃이 수락했어요")
	_goto_tab("breed")


# ───────────────────────── 동작 ─────────────────────────
func _act(act: String, data := {}) -> void:
	if U["busy"]:
		return
	match act:
		"income":
			_collect_income()
		"selectcare":
			_open_care(data.get("id"))
		"navigate":
			_navigate(data.get("zone"))
		"mapguide":
			_show_map()
		"backup":
			_backup()
		"upgradepen":
			var pen := g.pen_status()
			if pen["next"] == null:
				_show_pen_levels()
				return
			var nx: Dictionary = pen["next"]
			var level: int = pen["level"]
			var short: int = nx["cost"] - int(g.coins)
			var rows := [UIKit.box([UIKit.center_label("Lv.%d  →  Lv.%d" % [level, level + 1], 15, UIKit.GREEN_INK, true)], "#e6f1da", "#e6f1da", 12, 0, 6),
				UIKit.info_row("🐱", "수용 마리 수", "%d → %d마리" % [pen["capacity"], nx["capacity"]], 12), UIKit.divider(),
				UIKit.info_row("🪙", "확장 비용", "%s냥" % _comma(nx["cost"]), 12)]
			if short > 0:
				rows.append(UIKit.divider())
				rows.append(UIKit.info_row("🪙", "보유 냥", "%s냥" % _comma(int(g.coins)), 12))
				rows.append(UIKit.box([UIKit.center_label("ⓘ  %s냥 부족" % _comma(short), 12, UIKit.RED, true)], UIKit.PEACH_BG, UIKit.PEACH_BG, 10, 0, 6))
				var pend := g.pending_income()
				var btns := HBoxContainer.new()
				btns.add_theme_constant_override("separation", 6)
				for b in [UIKit.button("취소", _close_modal, "gray"), UIKit.button("확장하기", Callable(), "leaf", false, true), UIKit.button("🪙 수입 받기", func(): _close_modal(); _collect_income(); _act("upgradepen"), "pale", false, pend <= 0)]:
					b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					btns.add_child(b)
				rows.append(btns)
				modal_width = 320
				_open_modal([_modal_title_center("🏡", "우리 확장")] + rows)
				return
			rows.append(UIKit.pair(UIKit.button("취소", _close_modal, "gray"), UIKit.button("확장하기", func():
				_close_modal()
				var r := g.upgrade_pen(level)
				if r["ok"]:
					toast("우리 Lv.%d! %d마리를 키울 수 있어요" % [r["level"], r["capacity"]], true)
				else:
					toast(r["msg"])
				render(), "leaf")))
			modal_width = 320
			_open_modal([_modal_title_center("🏡", "우리 확장 확인")] + rows)


func _collect_income() -> void:
	var n := g.collect_income()
	if n > 0:
		audio.play("income")
		toast("%d냥을 받았어요!" % n, true)
		_coin_float("+%d냥" % n)
	else:
		toast("아직 받을 수입이 없어요")
	render()


func _coin_float(text: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.sb("#ffffff", 99, 1, UIKit.LINE, Vector4(8, 1, 8, 1)))
	p.add_child(UIKit.label(text, 11, UIKit.INK, true, false))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(p)
	p.position = coins_btn.position + Vector2(coins_btn.size.x / 2 - 22, coins_btn.size.y + 2)
	var tw := create_tween()
	tw.tween_property(p, "position:y", p.position.y - 14, 0.9)
	tw.parallel().tween_property(p, "modulate:a", 0.0, 0.9).set_delay(0.6)
	tw.tween_callback(p.queue_free)


func _do_care(id: String, a: String) -> void:
	var r := g.care(id, a)
	if not r["ok"]:
		toast(r["msg"])
	else:
		_care_fx(id, a)
		audio.play(a)
		world.react(id, a)
	render()


func _do_daily(id: String, a: String) -> void:
	var r := g.care_daily(id, a)
	if r["ok"]:
		_care_fx(id, a)
		audio.play(a)
		world.react(id, a)
		if a == "clean":
			toast("깨끗해졌어요", true)
	else:
		toast(r["msg"])
	render()


func _sell(id: String) -> void:
	if not world.can_open("shop"):
		_place_notice("shop")
		return
	var c = g.cat(id)
	var price := CatEngine.sell_price(c)
	var card := UIKit.box([UIKit.hbox([UIKit.thumb(c, 128, 64), UIKit.label("%s  ·  🪙 %d냥" % [c["name"], price], 14, UIKit.INK, true, false)], 10)], "#ffffff", UIKit.LINE, 14, 1, 8)
	modal_width = 300
	var items := [_modal_title_center("", "고양이 판매 확인"), card, UIKit.center_label("⚠ 판매 후 되돌릴 수 없어요.", 11, UIKit.RED, true),
		UIKit.pair(UIKit.button("취소", _close_modal, "gray"), UIKit.button("🏷  판매", func():
			_close_modal()
			var p = g.sell(id)
			if p == null:
				toast("지금은 판매할 수 없는 고양이예요")
				return
			toast("🪙 %d냥에 판매했어요" % p, true)
			if U["sel"] == id:
				U["sel"] = g.mine[0] if not g.mine.is_empty() else null
			if U["care"] == id:
				U["care"] = null
			if U["sellSel"] == id:
				U["sellSel"] = null
			var B: Dictionary = U["breed"]
			if B["father"] == id:
				B["father"] = null
			if B["mother"] == id:
				B["mother"] = null
			render(), "peach"))]
	_open_modal(items)


func _go_breed(id: String) -> void:
	var c = g.cat(id)
	var B: Dictionary = U["breed"]
	B["father" if c["sex"] == "M" else "mother"] = id
	B["slot"] = "mother" if c["sex"] == "M" else "father"
	B["src"] = "mine"
	_goto_tab("breed")


func _dev(v: String) -> void:
	if U["busy"]:
		return
	if v == "reset":
		_new_game_modal()
		return
	if not dev:
		return
	g.skip_time(3600e3 if v == "1h" else 86400e3)
	_after_tick()
	render()


func _new_game_modal() -> void:
	U["settings"] = "new"
	_show_settings()


func _do_reset() -> void:
	_close_modal()
	g.reset()
	U["sel"] = g.mine[0]
	U["care"] = null
	U["homeMode"] = "list"
	U["breed"] = {"father": null, "mother": null, "slot": "father", "src": "mine"}
	_after_tick()
	render()
	toast("새 게임을 시작했어요", true)


func _backup() -> void:
	var d := Time.get_date_dict_from_system()
	var name := "MeowVillage_백업_%04d-%02d-%02d.json" % [d["year"], d["month"], d["day"]]
	var data := g.export_save()
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(data.to_utf8_buffer(), name, "application/json")
		toast("백업을 저장했어요", true)
		return
	var dlg := FileDialog.new()
	dlg.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dlg.access = FileDialog.ACCESS_FILESYSTEM
	dlg.filters = PackedStringArray(["*.json ; 저장 파일"])
	dlg.current_file = name
	dlg.use_native_dialog = true
	dlg.file_selected.connect(func(path):
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			toast("파일을 저장하지 못했어요")
		else:
			f.store_string(data)
			toast("백업을 저장했어요", true))
	add_child(dlg)
	dlg.popup_centered()


func _restore() -> void:
	if OS.has_feature("web"):
		_restore_web()
		return
	var dlg := FileDialog.new()
	dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dlg.access = FileDialog.ACCESS_FILESYSTEM
	dlg.filters = PackedStringArray(["*.json ; 저장 파일"])
	dlg.use_native_dialog = true
	dlg.file_selected.connect(func(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			toast("파일을 열지 못했어요")
			return
		if f.get_length() > 10 * 1024 * 1024:
			toast("10MB 이하의 저장 파일을 골라 주세요")
			return
		_restore_text(f.get_as_text(), path.get_file()))
	add_child(dlg)
	dlg.popup_centered()


## 웹: 브라우저 파일 선택 창으로 읽기
var _web_file_cb: JavaScriptObject


func _restore_web() -> void:
	_web_file_cb = JavaScriptBridge.create_callback(func(args):
		var text := str(args[0])
		var fname := str(args[1])
		call_deferred("_restore_text", text, fname))
	var win := JavaScriptBridge.get_interface("window")
	win.nyangFileCb = _web_file_cb
	JavaScriptBridge.eval("""(function(){var i=document.createElement('input');i.type='file';i.accept='.json,application/json';
		i.onchange=function(){var f=i.files[0];if(!f)return;if(f.size>10*1024*1024){window.nyangFileCb('', 'TOO_BIG');return;}
		var r=new FileReader();r.onload=function(){window.nyangFileCb(String(r.result), f.name);};r.readAsText(f);};i.click();})()""", true)


func _restore_text(raw: String, fname := "") -> void:
	if fname == "TOO_BIG":
		toast("10MB 이하의 저장 파일을 골라 주세요")
		return
	var json := JSON.new()
	var valid := json.parse(raw) == OK and SaveData.validate(json.data) == ""
	var file_box := UIKit.box([UIKit.hbox([UIKit.label("📄", 20, UIKit.INK, false, false), UIKit.vbox([UIKit.label(fname if fname != "" else "백업 파일", 12, UIKit.INK, true, false)], 0)], 8)], UIKit.PANEL_2, UIKit.PANEL_2, 12, 0, 8)
	var keep := CheckBox.new()
	keep.text = "현재 진행 백업 (권장)"
	keep.button_pressed = true
	keep.add_theme_font_size_override("font_size", 11)
	keep.add_theme_color_override("font_color", Color(UIKit.INK))
	var items := [_modal_head("⬆", "백업 불러오기"), file_box, UIKit.center_label("🔄 현재 진행을 교체합니다.", 12, UIKit.INK, true), keep]
	if not valid:
		items.append(UIKit.label("ⓘ  " + SaveData.ERR, 11, UIKit.RED))
	items.append(UIKit.pair(UIKit.button("취소", _close_modal, "gray"), UIKit.button("⬆  불러오기", func():
		if keep.button_pressed:
			_backup()
		var err := g.import_save(raw)
		_close_modal()
		if err != "":
			toast(err)
			return
		U["sel"] = g.mine[0] if not g.mine.is_empty() else null
		U["care"] = null
		U["breed"]["father"] = null
		U["breed"]["mother"] = null
		world.setup_npcs(g.npcs)
		render()
		toast("진행을 불러왔어요", true)
		_show_capacity_notice(), "leaf", false, not valid)))
	modal_width = 330
	_open_modal(items)


func _open_lab() -> void:
	var lab: Control = load("res://scripts/ui/genetics_lab.gd").new()
	for ch in lab_layer.get_children():
		ch.queue_free()
	lab_layer.add_child(lab)
	lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lab_layer.visible = true
	world.enabled = false
	lab.closed.connect(func():
		lab_layer.visible = false
		world.enabled = not modal.visible
		lab.queue_free())


# ───────────────────────── 장소·패널 ─────────────────────────
func _on_world_cat(id: String) -> void:
	if guide.visible:
		guide.visible = false
		_mark_guide_seen()
	if g.source_of(id) == "mine":
		_open_care(id)
	else:
		var source := g.source_of(id)
		if source.begins_with("npc:") and not world.near_zone(source):
			_navigate(source)
		else:
			_show_detail(id, true)


func _handle_zone(id: String) -> void:
	if U["busy"]:
		return
	if not world.near_zone(id):
		_navigate(id)
		return
	if id == "shop":
		_open_panel("shop")
	elif id == "breed":
		_open_panel("breed")
	elif id == "dex":
		_open_panel("dex")
	elif id.begins_with("npc:"):
		U["npc"] = id.substr(4)
		_open_panel("npc")


func _open_place() -> void:
	for t in ["breed", "shop", "dex", "npc"]:
		if world.can_open(t):
			_goto_tab(t)
			return


func _open_panel(tab: String) -> void:
	if not world.can_open(tab):
		_navigate("npc:" + (U["npc"] if U["npc"] != null else g.npcs[0]["id"]) if tab == "npc" else tab)
		return
	if tab == "npc":
		for z in world.zones:
			if str(z["id"]).begins_with("npc:") and world.near_zone(z["id"]):
				U["npc"] = str(z["id"]).substr(4)
				break
		world.greet_npc(U["npc"])
	stick_release()
	world.keys = {}
	world.cancel_journey()
	pop.visible = false
	if narrow:
		U["care"] = null
	if tab != U["tab"]:
		U["shopSel"] = null
		U["dexSel"] = null
	U["tab"] = tab
	U["open"] = true
	if guide.visible:
		guide.visible = false
	render()


func _close_panel() -> void:
	U["open"] = false
	render()


func _goto_tab(t: String) -> void:
	if U["open"] and U["tab"] == t:
		_close_panel()
		return
	if t == "home":
		U["homeMode"] = "list"
	_open_panel(t)


const PLACE_BTN := {"breed": "💞  교배소", "shop": "🏪  동물샵", "dex": "📖  도감", "npc": "🏘  이웃 방문"}


func _update_location_menus() -> void:
	if world == null:
		return
	var here := ""
	for t in ["breed", "shop", "dex", "npc"]:
		if world.can_open(t):
			here = t
			break
	place_btn.visible = here != "" and not (U["open"] and U["tab"] == here) and watching_id == null and not (narrow and (U["open"] or U["care"] != null))
	if here != "":
		var parts := UIKit.split_icon(PLACE_BTN[here])
		place_btn.text = parts[1]
		place_btn.icon = UIKit.icon_tex(parts[0]) if parts[0] != "" else null
		place_num.text = "%02d" % {"breed": 1, "shop": 2, "dex": 3, "npc": 4}[here]
		place_name.text = _place_short(here if here != "npc" else ("npc:" + str(U["npc"] if U["npc"] != null else g.npcs[0]["id"])))
	place_stamp.visible = here != "" and watching_id == null and not (narrow and U["open"])
	if U["open"] and U["tab"] != "home" and not world.can_open(U["tab"]):
		U["open"] = false
		render()
	call_deferred("_on_resize")


func _navigate(id) -> void:
	if U["busy"] or id == null:
		return
	if modal.visible:
		_close_modal()
	U["open"] = false
	U["care"] = null
	pop.visible = false
	stick_release()
	render()
	if not world.go_to_zone(id):
		toast("이곳에서는 길을 찾지 못했어요. 조금 이동한 뒤 다시 시도해 주세요")


# ───────────────────────── 조이스틱 ─────────────────────────
func _on_stick_input(e: InputEvent) -> void:
	var center := stick.size / 2
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		stick_touch = e.index if e is InputEventScreenTouch else 0
		_stick_move(e.position - center)
	elif e is InputEventScreenDrag or (e is InputEventMouseMotion and stick_touch >= 0):
		if stick_touch >= 0:
			_stick_move(e.position - center)
	elif (e is InputEventScreenTouch and not e.pressed) or (e is InputEventMouseButton and not e.pressed):
		stick_release()


func _stick_move(d: Vector2) -> void:
	var v := Preferences.stick_vector(d.x, d.y, 30.0)
	stick_knob.position = Vector2((STICK - KNOB) / 2, (STICK - KNOB) / 2) + Vector2(v["knobX"], v["knobY"])
	world.stick = Vector2(v["x"], v["y"])
	if v["x"] != 0 or v["y"] != 0:
		world.cancel_journey()


func stick_release() -> void:
	stick_touch = -1
	if stick_knob:
		stick_knob.position = Vector2((STICK - KNOB) / 2, (STICK - KNOB) / 2)
	if world:
		world.stick = Vector2.ZERO


# ───────────────────────── 키보드 ─────────────────────────
func handle_escape() -> bool:
	if lab_layer.visible:
		return false
	if U["busy"] and breed_overlay.visible:
		breed_stage.clear()
		return true
	if modal.visible:
		if not U["busy"]:
			_close_modal()
		return true
	if pop.visible:
		pop.visible = false
		return true
	if U["open"] and not U["busy"]:
		_close_panel()
		return true
	if U["care"] != null:
		_close_care()
		return true
	return false


# ───────────────────────── 초당 갱신 ─────────────────────────
func _after_tick() -> bool:
	var done := g.tick()
	for c in done:
		toast("%s의 성격은 \"%s\"!" % [c["name"], Personality.PERSONALITIES[c["personality"]]["name"]], true)
	return not done.is_empty()


var _guide_secs := 0
var _guide_from = null


## 이동 안내: 게임이 시작되면 첫 움직임에 또는 4초 뒤에 바로 사라짐
func _tick_guide() -> void:
	if not guide.visible or not world.enabled:
		return
	if _guide_from == null:
		_guide_from = world.player_xz()
	_guide_secs += 1
	if _guide_secs >= 4 or world.player_xz().distance_to(_guide_from) > 0.3:
		var tw := create_tween()
		tw.tween_property(guide, "modulate:a", 0.0, 0.3)
		tw.tween_callback(func(): guide.visible = false; guide.modulate.a = 1.0)
		_mark_guide_seen()


func _every_second() -> void:
	_tick_guide()
	if U["busy"]:
		return
	var shop_at := g.shop_refresh_at
	var changed := _after_tick()
	coins_btn.text = "%s냥" % _comma(int(g.coins))
	var t := g.now()
	var litter := Wellbeing.litter_state(g.my_cats(), t)
	world.sync_litter(litter)
	if is_instance_valid(litter_label):
		litter_label.text = _litter_summary(litter)
		litter_label.visible = litter["total"] > 0
	for a in activity_labels:
		if is_instance_valid(a["label"]):
			a["label"].text = "🐾 지금: " + world.activity_of(a["id"])
	if pop.visible and pop_kind == "income":
		_render_pop()
	if changed or shop_at != g.shop_refresh_at or (U["open"] and U["tab"] == "home" and U["homeMode"] == "list" and not modal.visible and JSON.stringify(_current_goal()) != U["goalKey"]):
		render()
		return
	for c in countdowns:
		if not is_instance_valid(c["label"]):
			continue
		var left: float = c["until"] - t
		if left <= 0:
			render()
			return
		c["label"].text = c["prefix"] + UIKit.fmt(left) + c["suffix"]
	for b in cooldown_buttons:
		if is_instance_valid(b["button"]):
			if b["until"] <= t:
				render()
				return
			var left2: float = b["until"] - t
			if narrow:
				b["button"].text = UIKit.fmt(left2)
