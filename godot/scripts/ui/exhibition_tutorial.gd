class_name ExhibitionTutorial
extends Control
## 과제전 공통 튜토리얼 (노션 「냥냥 빌리지 과제전 기획」): 프롤로그 → 이름 → 첫 쓰담 → 사랑방 첫 교배 → 첫 수입
## → 할머니 짝 추천 → 이웃집 교배 신청 → 특별한 아기(희귀 이상) → finished.
## 기존 게임 화면을 그대로 쓰고, 위에 노란 화살표(지금 누를 곳 하나)와 대사만 얹는다. 클릭은 아래로 통과.

signal finished

const ARROW := Color("#ffc93c")
const ARROW_LIGHT := Color("#ffe58a")
const ARROW_EDGE := Color("#ffffff")
const ARROW_SHADOW := Color(0.35, 0.22, 0.05, 0.28)

var g: GameState
var world: WorldView
var ui: GameUI
var skipping := false
var target: Callable = Callable()   # -> Control / Vector2 / null
var say_box: PanelContainer
var say_who: Label
var say_text: Label
var say_extra: HBoxContainer
var caption: Label
var skip_btn: Button
var _bob := 0.0
var _rect := Rect2()
var _has_target := false
# 튜토리얼에 쓰는 고양이
var white_m := ""
var white_f := ""
var black_m := ""
var black_f := ""
var tutorial_partner := ""
var goal_key := ""
var auto := false   # 캡처 검증용: 화살표가 가리키는 곳을 스스로 누름 (NYANG_STEPS의 tutauto)
var _auto_t := 0.0


func setup(game: GameState, w: WorldView, game_ui: GameUI) -> ExhibitionTutorial:
	g = game
	world = w
	ui = game_ui
	return self


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UIKit.base_theme()
	caption = UIKit.label("", 20, Color.WHITE, true, true)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_color_override("font_outline_color", Color(0.2, 0.13, 0.05, 0.9))
	caption.add_theme_constant_override("outline_size", 8)
	caption.visible = false
	add_child(caption)
	say_box = PanelContainer.new()
	say_box.add_theme_stylebox_override("panel", UIKit.sb(UIKit.PANEL, 18, 3, "#e7a342", Vector4(16, 10, 16, 10)))
	say_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	say_who = UIKit.label("", 12, UIKit.INK2, true, false)
	say_text = UIKit.label("", 15, UIKit.INK, true, true)
	say_extra = UIKit.hbox([], 8)
	say_extra.alignment = BoxContainer.ALIGNMENT_CENTER
	say_box.add_child(UIKit.vbox([say_who, say_text, say_extra], 4))
	say_box.visible = false
	add_child(say_box)
	skip_btn = UIKit.button("튜토리얼 건너뛰기", skip, "gray", true)
	add_child(skip_btn)
	for cid in g.mine:
		var c: Dictionary = g.cat(cid)
		match [c["ph"]["id"], c["sex"]]:
			["white", "M"]: white_m = cid
			["white", "F"]: white_f = cid
			["black", "M"]: black_m = cid
			["black", "F"]: black_f = cid
	tutorial_partner = g.seed_tutorial_neighbor()
	get_viewport().size_changed.connect(_layout)
	_layout()
	_run()


func _layout() -> void:
	var vp := get_viewport_rect().size
	var w := minf(560.0, vp.x - 24)
	say_box.custom_minimum_size = Vector2(w, 0)
	say_box.size = Vector2(w, 0)
	say_box.position = Vector2((vp.x - w) / 2, 64)
	caption.custom_minimum_size = Vector2(vp.x - 40, 0)
	caption.size = Vector2(vp.x - 40, 0)
	caption.position = Vector2(20, vp.y - 120)
	var bs := skip_btn.get_combined_minimum_size()
	skip_btn.position = Vector2(vp.x - bs.x - 12, vp.y - bs.y - 76)


func _process(delta: float) -> void:
	_bob += delta
	_has_target = false
	if target.is_valid() and not skipping:
		var t = target.call()
		if t is Control and is_instance_valid(t) and t.is_visible_in_tree():
			_rect = t.get_global_rect()
			_has_target = _rect.size.x > 0
		elif t is Vector2:
			_rect = Rect2(t, Vector2.ZERO)
			_has_target = true
	if say_box.visible:
		say_box.size.y = 0
		_place_say()
	queue_redraw()
	if auto and not skipping:
		_autoplay(delta)


## 모달이 열려 있고 옆자리가 넉넉하면 대사 상자를 모달 왼쪽에, 아니면 화면 위쪽 가운데에
func _place_say() -> void:
	var vp := get_viewport_rect().size
	var w := minf(560.0, vp.x - 24)
	var pos := Vector2((vp.x - w) / 2, 64)
	if ui.modal.visible:
		var m := ui.modal_dialog.get_global_rect()
		var space := m.position.x - 28
		if space >= 260:
			w = minf(380.0, space)
			pos = Vector2(m.position.x - 14 - w, maxf(64, m.position.y))
	if say_box.custom_minimum_size.x != w:
		say_box.custom_minimum_size = Vector2(w, 0)
		say_box.size = Vector2(w, 0)
	say_box.position = pos


func _autoplay(delta: float) -> void:
	if is_instance_valid(ui.breed_challenge):
		var bc = ui.breed_challenge
		bc._needs_release = false
		bc._space = (bc.sim.face - bc.sim.bar) - 0.3 * bc.sim.bar_velocity > 0
		if bc.sim.state != BreedChallengeSim.State.FAILED:
			return
	_auto_t += delta
	if _auto_t < 1.3 or not _has_target:
		return
	_auto_t = 0.0
	var t = target.call()
	if t is LineEdit:
		t.text = "관람객"
		print("AUTO name")
	elif t is BaseButton:
		print("AUTO press ", t.text, " ", t.tooltip_text)
		t.pressed.emit()
	elif t is Vector2 and say_extra.visible and say_extra.get_child_count() > 0:
		print("AUTO extra ", say_extra.get_child(0).text)
		say_extra.get_child(0).pressed.emit()
	else:
		var at := _rect.get_center()
		print("AUTO click ", at, " ", t)
		for down in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = down
			ev.position = at
			ev.global_position = at
			get_viewport().push_input(ev, true)


func _draw() -> void:
	if not _has_target:
		return
	var vp := get_viewport_rect().size
	var pulse := 0.5 + 0.5 * sin(_bob * 5.0)
	var below := _rect.position.y < 130
	var tip := Vector2(_rect.get_center().x, (_rect.end.y + 6) if below else (_rect.position.y - 6))
	var dir := -1.0 if below else 1.0   # 화살표가 향하는 방향(아래 = +1)
	tip.y -= dir * (8.0 + sin(_bob * 5.0) * 7.0)
	tip.x = clampf(tip.x, 30, vp.x - 30)
	# 대상 강조: 둥근 테두리(크기 있는 UI) 또는 퍼지는 동그라미(화면 위 한 점)
	if _rect.size.x > 0:
		var hl := StyleBoxFlat.new()
		hl.bg_color = Color(ARROW, 0.10 + 0.08 * pulse)
		hl.border_color = Color(ARROW, 0.95)
		hl.set_border_width_all(4)
		hl.set_corner_radius_all(14)
		hl.anti_aliasing = true
		draw_style_box(hl, _rect.grow(5 + 2 * pulse))
	else:
		var c := _rect.position
		draw_circle(c, 16 + 10 * pulse, Color(ARROW, 0.22 * (1.0 - pulse) + 0.08))
		draw_arc(c, 14 + 8 * pulse, 0, TAU, 40, Color(ARROW, 0.95), 4.0, true)
	# 둥근 화살표: 몽글한 삼각 머리 + 알약 모양 몸통, 흰 테두리와 옅은 그림자
	var head := _rounded([tip, tip + Vector2(-27, -dir * 31), tip + Vector2(27, -dir * 31)], 9.0)
	var body := _rounded([tip + Vector2(-12, -dir * 24), tip + Vector2(12, -dir * 24), tip + Vector2(12, -dir * 60), tip + Vector2(-12, -dir * 60)], 11.5)
	for poly in [body, head]:
		var sh := PackedVector2Array()
		for q in poly: sh.append(q + Vector2(2, 4))
		draw_colored_polygon(sh, ARROW_SHADOW)
	for poly in [body, head]:
		var edge := PackedVector2Array(poly)
		edge.append(poly[0])
		draw_polyline(edge, ARROW_EDGE, 7.0, true)
	draw_colored_polygon(body, ARROW)
	draw_colored_polygon(head, ARROW)
	draw_circle(tip + Vector2(-4, -dir * 50), 4.0, ARROW_LIGHT)   # 하이라이트 점


## 꼭짓점을 반지름 r로 둥글린 볼록 다각형 점 목록
func _rounded(pts: Array, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var p: Vector2 = pts[i]
		var a: Vector2 = (pts[(i - 1 + n) % n] - p).normalized()
		var b: Vector2 = (pts[(i + 1) % n] - p).normalized()
		var half := a.angle_to(b) / 2.0
		var d := r / maxf(0.01, absf(sin(half)))
		var center := p + (a + b).normalized() * d
		var p1 := p + a * (r / maxf(0.01, absf(tan(half))))
		var p2 := p + b * (r / maxf(0.01, absf(tan(half))))
		var a1 := (p1 - center).angle()
		var a2 := (p2 - center).angle()
		var sweep := wrapf(a2 - a1, -PI, PI)
		for k in 7:
			out.append(center + Vector2.from_angle(a1 + sweep * k / 6.0) * r)
	return out


# ───── 도우미 ─────
func say(text: String, who := "", extra: Array = []) -> void:
	say_who.text = who
	say_who.visible = who != ""
	say_text.text = text
	for ch in say_extra.get_children():
		ch.queue_free()
	for b in extra:
		say_extra.add_child(b)
	say_extra.visible = not extra.is_empty()
	say_box.visible = text != ""
	say_box.size = Vector2(say_box.custom_minimum_size.x, 0)


func _until(cond: Callable, timeout := -1.0) -> void:
	var t0 := Time.get_ticks_msec()
	while not skipping and not cond.call():
		if timeout > 0 and (Time.get_ticks_msec() - t0) / 1000.0 > timeout:
			return
		await get_tree().process_frame


## 벽시계 기준 보간(웹에서 프레임이 느려도 제시간에 끝남). f(k), k = 0→1 (사인 가감속)
func _anim(sec: float, f: Callable) -> void:
	var t0 := Time.get_ticks_msec()
	while true:
		var k := clampf((Time.get_ticks_msec() - t0) / 1000.0 / sec, 0.0, 1.0)
		if skipping:
			k = 1.0
		f.call(0.5 - 0.5 * cos(PI * k))
		if k >= 1.0:
			return
		await get_tree().process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while not skipping and (Time.get_ticks_msec() - t0) / 1000.0 < sec:
		await get_tree().process_frame


static func _find(root: Node, pred: Callable) -> Control:
	if root == null:
		return null
	for ch in root.get_children():
		if ch is CanvasItem and not ch.visible:
			continue
		if ch is Control and pred.call(ch):
			return ch
		var r := _find(ch, pred)
		if r != null:
			return r
	return null


func _btn(root: Node, text: String, exact := false) -> Control:
	return _find(root, func(n): return n is Button and not n.disabled and (n.text == text if exact else n.text.contains(text)))


func _tip(root: Node, tip: String) -> Control:
	return _find(root, func(n): return n is Button and n.tooltip_text == tip)


func _card(root: Node, id: String) -> Control:
	return _find(root, func(n): return n.get_meta("cat_id", "") == id)


func _modal_has(text: String) -> bool:
	return ui.modal.visible and _find(ui.modal_body, func(n): return n is Label and n.text.contains(text)) != null


func _modal_open() -> bool:
	return ui.modal.visible


func _cat_point(id: String):
	var p = world.cat_screen_pos(id, 0.9)
	return p if p is Vector2 else null


func _world_point(pos: Vector3):
	if world.camera.is_position_behind(pos):
		return null
	return world.camera.unproject_position(pos)


# ───── 진행 ─────
func _run() -> void:
	await _prologue()
	if skipping: return
	await _name_step()
	if skipping: return
	await _pet_step()
	if skipping: return
	await _first_breed()
	if skipping: return
	await _income_step()
	if skipping: return
	await _grandma_step()
	if skipping: return
	await _neighbor_step()
	if skipping: return
	_end()


func _end() -> void:
	target = Callable()
	say("")
	caption.visible = false
	world.cinema = false
	ui.visible = true
	g.tutorial_next = ""
	g.tutorial_skip_challenge = false
	ui._close_care()
	finished.emit()
	queue_free()


func skip() -> void:
	if skipping:
		return
	skipping = true
	if g.player_name == "":
		g.player_name = "방문객"
		g.save()
	ui.choosing_player_name = false
	ui._close_modal()
	world.player.visible = true
	if world.cinema:
		world.cinema = false
		world.snap_camera()
	world.enabled = true
	_end()


## 0. 프롤로그 · 3컷 약 10초 (화면을 누르면 다음 컷)
func _prologue() -> void:
	ui.visible = false
	world.enabled = false
	world.cinema = true
	var cam := world.camera
	var P: Vector3 = world.player.position
	world.snap_camera()
	var game_pose: Transform3D = cam.global_transform
	var to_cam := Vector3(game_pose.origin.x - P.x, 0, game_pose.origin.z - P.z).normalized()
	world.player.rotation.y = atan2(to_cam.x, to_cam.z)
	# ① 첫인사: 눈높이 정면 클로즈업, 손 흔들기 → “야옹” → 반 바퀴
	cam.global_transform = Transform3D(Basis(), P + to_cam * 2.1 + Vector3(0, 1.5, 0)).looking_at(P + Vector3(0, 1.3, 0))
	if world.player.has_method("wave"):
		world.player.wave()
	_caption("안녕! 여기는 냥냥 빌리지예요.")
	await _wait(1.9)
	ui.audio.play("pet")
	var y0: float = world.player.rotation.y
	await _anim(0.6, func(k: float): world.player.rotation.y = y0 + PI * k)
	await _wait(0.5)
	# ② 마당의 고양이들: 모두 카메라 쪽을 보게 하고 무리 전체를 낮게 잡은 뒤 살짝 다가감
	_caption("마을의 고양이들은 마음에 드는 마당을 찾아 자유롭게 머물죠.")
	var cats: Array = []
	for id in g.mine:
		var o = world.cat_objs.get(id)
		if o != null:
			cats.append(o["holder"])
	if not cats.is_empty():
		var mid := Vector3.ZERO
		for h in cats:
			mid += h.global_position
		mid /= cats.size()
		for h in cats:
			h.rotation.y = atan2(cam.global_position.x - h.global_position.x, cam.global_position.z - h.global_position.z)
		# 맵 배치에 따라 고양이가 카메라 쪽으로 튀어나와 있을 수 있으니, 가장 앞 고양이보다 충분히 뒤에서 찍음
		var front := 0.0
		var spread := 0.0
		for h in cats:
			var d: Vector3 = h.global_position - mid
			front = maxf(front, Vector3(d.x, 0, d.z).dot(to_cam))
			spread = maxf(spread, Vector2(d.x, d.z).length())
		var far := maxf(4.2, front + 2.8 + spread * 0.6)
		var near := maxf(3.0, front + 2.0 + spread * 0.4)
		var a := Transform3D(Basis(), mid + to_cam * far + Vector3(0, 3.6, 0)).looking_at(mid + Vector3(0, 0.45, 0))
		var b := Transform3D(Basis(), mid + to_cam * near + Vector3(0, 2.6, 0)).looking_at(mid + Vector3(0, 0.45, 0))
		world.player.visible = false   # 2컷은 고양이만: 플레이어가 앞을 가리지 않게 잠깐 숨김
		cam.global_transform = a
		await _anim(3.6, func(k: float): cam.global_transform = a.interpolate_with(b, k))
		await _wait(0.2)
		world.player.visible = true
	# ③ 새집: 천천히 멀어지며 높아져 실제 게임 구도에서 멈춤
	_caption("비어 있던 작은 집, 오늘부터 여기가 당신의 집이에요.")
	var from := cam.global_transform
	await _anim(3.0, func(k: float): cam.global_transform = from.interpolate_with(game_pose, k))
	await _wait(0.3)
	caption.visible = false
	world.cinema = false
	world.snap_camera()
	ui.visible = true


func _caption(text: String) -> void:
	caption.text = text
	caption.visible = true


## 1. 이름 입력
func _name_step() -> void:
	ui.show_player_name_prompt()
	say("")
	target = func():
		var input := _find(ui.modal_body, func(n): return n is LineEdit)
		if input != null and input.text.strip_edges() == "":
			return input
		return _btn(ui.modal_body, "마을에 들어가기")
	await _until(func(): return g.player_name != "")
	target = Callable()
	ui.toast("냥냥 빌리지에 어서오세요!", true)
	await _wait(0.6)


## 2. 마당의 첫 고양이 · 쓰다듬기 → 지도
func _pet_step() -> void:
	world.enabled = true
	# 쓰담 1분 쿨다운이 튜토리얼을 막지 않도록: 이 단계 시작 시 쿨다운을 비우고,
	# 버튼 신호 대신 "이 단계 이후 실제로 쓰다듬었는지"로 판정(안내 문구 전에 먼저 눌러도 통과).
	var t0 := g.now()
	for id in g.mine:
		var c = g.cat(id)
		if c != null and c.get("wellbeing") is Dictionary:
			c["wellbeing"].erase("affection")
	var petted := func() -> bool:
		for id in g.mine:
			var li = g.cat(id).get("lastInteraction")
			if li is Dictionary and li.get("action") == "pet" and float(li.get("at", 0)) >= t0:
				return true
		return false
	say("마당에 고양이들이 있네요! 인사하고 싶은 고양이에게 다가가보세요.")
	var pick: String = white_f if white_f != "" else g.mine[0]
	target = func(): return _cat_point(pick)
	await _until(func(): return ui.U["care"] != null or petted.call())
	if not petted.call():
		var cid = ui.U["care"]
		say("이 친구 이름은 %s예요. 한 번 쓰다듬어볼까요?" % g.cat(cid)["name"])
		target = func(): return _btn(ui.care_card, "쓰담")
		await _until(petted)
	await _wait(0.8)
	say("인사가 마음에 들었나 봐요! 이제 사랑방에 가 볼까요?")
	target = func(): return ui.map_btn
	await _until(func(): return _find(ui.modal_body, func(n): return n is VillageMapView) != null)
	say("지도에서 사랑방을 찾아보세요.")
	target = func():
		if ui.U["mapSel"] != "breed":
			return _btn(ui.modal_body, "사랑방", true)
		return _btn(ui.modal_body, "이곳으로 이동")
	await _until(func(): return ui.journey_bar.visible or world.near_zone("breed"))
	target = Callable()
	say("사랑방으로 걸어가고 있어요")
	await _until(func(): return world.near_zone("breed"))
	await _until(func(): return ui.U["open"] and ui.U["tab"] == "breed", 1.5)
	if not (ui.U["open"] and ui.U["tab"] == "breed"):
		ui._open_panel("breed")


## 3. 사랑방 첫 방문 · 아빠(내 고양이) + 엄마(사랑방 손님) → 하트 → 미니게임
func _first_breed() -> void:
	ui._close_care()
	var B: Dictionary = ui.U["breed"]
	var father := black_m if black_m != "" else white_m
	say("먼저 우리 마당에서 아빠가 될 고양이를 골라 보세요.")
	target = func():
		if B["src"] != "mine": return _btn(ui.panel_body, "내 고양이", true)
		return _card(ui.panel, father)
	await _until(func(): return B["father"] != null and g.mine.has(B["father"]))
	_afford_guest(g.cat(B["father"]))
	var guest := ""
	for cid in g.shop:
		var c = g.cat(cid)
		if c != null and c["sex"] == "F" and c.get("personality") != null and g.check_breed(g.cat(B["father"]), c) == "":
			if guest == "" or c["grade"] < g.cat(guest)["grade"]:
				guest = cid
	say("오늘 사랑방에 어떤 손님이 왔을까요? 엄마가 될 고양이를 골라 보세요.")
	target = func():
		if B["src"] != "shop": return _btn(ui.panel_body, "사랑방", true)
		return _card(ui.panel, guest) if guest != "" else null
	await _until(func(): return B["mother"] != null and g.source_of(B["mother"]) == "shop")
	g.tutorial_next = "plain"
	var before := g.mine.size()
	say("두 고양이 사이의 하트를 눌러 주세요.")
	target = func():
		if _modal_has("선택한 두 고양이로"): return _btn(ui.modal_body, "교배하기", true)
		return _tip(ui.panel, "교배하기")
	await _until(func(): return is_instance_valid(ui.breed_challenge) or g.mine.size() > before)
	say("발바닥을 누르면 초록 칸이 오른쪽으로, 손을 떼면 왼쪽으로 움직여요. 고양이 얼굴이 초록 칸 안에 머물게 해 보세요!")
	var pressed := [false]
	target = func():
		if not is_instance_valid(ui.breed_challenge): return null
		var bc := ui.breed_challenge
		if bc.sim.state == BreedChallengeSim.State.FAILED: return _btn(bc, "다시")
		if bc.sim.state == BreedChallengeSim.State.PLAYING and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): pressed[0] = true
		return null if pressed[0] else bc.paw
	await _until(func(): return g.mine.size() > before)
	target = Callable()
	say("아기 고양이가 태어났어요!")
	await _until(func(): return ui.modal.visible)
	target = func(): return _btn(ui.modal_body, "만나기") if ui.modal.visible else null
	await _until(func(): return not ui.modal.visible and not ui.U["busy"])
	target = Callable()


## 4. 자동으로 쌓이는 냥 · 카메라가 내 마당으로 가서 성체 고양이와 오르는 냥을 함께 보여 줌
func _income_step() -> void:
	ui._close_care()
	ui._close_panel()
	var cam := world.camera
	var cats: Array = []
	for id in g.mine:
		var c = g.cat(id)
		var o = world.cat_objs.get(id)
		if o != null and c != null and g.now() - float(c.get("birthTime", 0)) >= Params.growth_ms():
			cats.append(o["holder"])
	var shot_done := false
	if not cats.is_empty():
		var mid := Vector3.ZERO
		for h in cats:
			mid += h.global_position
		mid /= cats.size()
		world.cinema = true
		world.enabled = false
		var from := cam.global_transform
		var back := (from.origin - world.player.global_position)
		back.y = 0
		back = back.normalized() if back.length() > 0.1 else Vector3(0, 0, 1)
		var shot := Transform3D(Basis(), mid + back * 7.5 + Vector3(0, 5.0, 0)).looking_at(mid + Vector3(0, 0.4, 0))
		await _anim(1.1, func(k: float): cam.global_transform = from.interpolate_with(shot, k))
		shot_done = true
	say("고양이들이 마당에서 지내는 동안 냥이 차곡차곡 쌓여요.")
	target = func(): return ui.coins_btn
	ui.audio.play("income")
	ui.fx("🪙", 6)
	var start := int(g.coins)
	var gain := Params.EXHIBITION_TUTORIAL_INCOME
	g.coins += gain
	g.save()
	await _anim(1.4, func(k: float): ui.coins_btn.text = "%s냥" % ui._comma(start + int(round(gain * k))))
	await _wait(1.6)
	target = Callable()
	if shot_done:
		world.cinema = false
		world.snap_camera()
		world.enabled = true


## 5. 사랑방 할머니 · 원하는 아기 모습으로 짝 추천받기
func _grandma_step() -> void:
	var sit := UIKit.button("할머니 앞에 앉기", func(): ui._show_matchmaker(), "leaf", true)
	say("이번엔 어떤 모습의 아기 고양이를 만나고 싶나요? 사랑방 할머니께 물어보세요.", "", [sit])
	target = func():
		if world.activities and world.activities.tea_seat != null:
			return _world_point(world.activities.tea_seat.global_position + Vector3(0, 0.8, 0))
		return null
	await _until(func(): return _modal_has("어떤 친구의 짝을 찾아줄까?"))
	var own := white_m
	if own == "" or g.cat(own).get("personality") == null:
		for cid in g.mine:
			if g.cat(cid).get("personality") != null and g.cat(cid)["sex"] == "M": own = cid
	say("새로 이사 왔구나! 어서 오렴. 오늘 마침 놀러 온 친구들이 있는데, 너희 고양이한테도 짝꿍을 소개해 줄까?", "사랑방 할머니")
	target = Callable()
	await _wait(2.4)
	say("어떤 친구의 짝을 찾아줄까?", "사랑방 할머니")
	target = func(): return _card(ui.modal_body, own)
	await _until(func(): return ui.match_owned != "")
	var owned_name: String = g.cat(ui.match_owned)["name"]
	goal_key = ""
	for key in ui.match_choices:
		for pair in ui.match_choices[key]:
			if pair["partner"] == tutorial_partner and str(key).begins_with("calico:") and goal_key == "":
				goal_key = key
	if goal_key == "":
		for key in ui.match_choices:
			for pair in ui.match_choices[key]:
				if g.source_of(pair["partner"]).begins_with("npc:") and goal_key == "":
					goal_key = key
					tutorial_partner = pair["partner"]
	say("%s의 아기로 어떤 친구를 만나고 싶니?" % owned_name, "사랑방 할머니")
	target = func(): return _find(ui.modal_body, func(n): return n.get_meta("match_goal", "") == goal_key)
	await _until(func(): return _btn(ui.modal_body, "이웃집으로 가기") != null)
	say("그런 모습의 아기를 만나고 싶구나. 그럼 이 친구들을 한번 보렴.", "사랑방 할머니")
	target = func():
		var b := _find(ui.modal_body, func(n): return n is Button and n.get_meta("match_partner", "") == tutorial_partner)
		if b == null:
			b = _btn(ui.modal_body, "이웃집으로 가기")
		if b != null:
			ui.modal_scroll.ensure_control_visible(b)
		return b
	await _until(func(): return ui.recommended_cat != "")
	tutorial_partner = ui.recommended_cat
	say("그래, 이 두 친구로구나! 이 친구는 옆집 마당에 있단다. 한번 만나 보렴.", "사랑방 할머니")
	target = Callable()


## 6. 이웃 방문 · 추천받은 고양이에게 교배 신청 → 특별한 아기
func _neighbor_step() -> void:
	var owner := "npc:" + ui.recommended_owner
	var my_cat := ui.match_owned
	await _until(func(): return world.near_zone(owner))
	await _until(func(): return ui.U["open"] and ui.U["tab"] == "npc", 1.5)
	if not (ui.U["open"] and ui.U["tab"] == "npc"):
		ui.U["npc"] = ui.recommended_owner
		ui._open_panel("npc")
	var neighbor_name := ""
	for n in g.npcs:
		if n["id"] == ui.recommended_owner: neighbor_name = n["name"]
	var partner_name: String = g.cat(tutorial_partner)["name"]
	say("안녕! 옆집에 이사 왔다고 들었어. 할머니가 우리 %s를 소개해 주셨구나!" % partner_name, neighbor_name)
	await _wait(2.2)
	say("할머니가 소개해 주신 %s를 골라 보세요." % partner_name)
	target = func(): return _card(ui.panel, tutorial_partner)
	await _until(func(): return ui.U["npcSel"] == tutorial_partner)
	say("짝꿍을 확인했나요? 이웃에게 교배를 신청해 보세요.")
	target = func(): return _btn(ui.panel_footer, "교배")
	await _until(func(): return ui.U["breed"].get("neighbor", "") != "" and ui.U["tab"] == "breed")
	var B: Dictionary = ui.U["breed"]
	B[B["slot"]] = my_cat
	g.tutorial_skip_challenge = true
	g.tutorial_next = goal_key if goal_key != "" else "plain"
	ui.render()
	var before := g.mine.size()
	say("좋아! 우리 %s도 좋은 짝꿍을 만났네." % partner_name, neighbor_name)
	target = func():
		if _modal_has("선택한 두 고양이로"): return _btn(ui.modal_body, "교배하기", true)
		return _tip(ui.panel, "교배하기")
	await _until(func(): return g.mine.size() > before)
	target = Callable()
	say("두 고양이 사이에서 특별한 아기가 태어났어요!")
	await _until(func(): return ui.modal.visible)
	target = func(): return _btn(ui.modal_body, "만나기") if ui.modal.visible else null
	await _until(func(): return not ui.modal.visible and not ui.U["busy"])
	target = Callable()


## 시작 냥(200)으로 첫 사랑방 교배가 늘 가능하도록: 가장 싼 엄마 후보 교배비 + 미니게임 재도전(반값) 한 번까지 채워 둠
func _afford_guest(father: Dictionary) -> void:
	var need := -1
	for cid in g.shop:
		var c = g.cat(cid)
		if c != null and c["sex"] == "F" and c.get("personality") != null:
			var cost := g.breed_cost(father, c)
			if need < 0 or cost < need:
				need = cost
	need += int(ceil(need / 2.0))
	if need > 0 and g.coins < need:
		g.coins = need
