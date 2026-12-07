class_name ExhibitionSession
extends Control
## 과제전 체험 흐름 (exhibition=1): 튜토리얼(약 1분 30초) → [지금부터 시작] → 5분 타이머 → 성공/시간 종료 → 다음 관람객.
## 성공 조건: 일반 맵 = 외계 민트·라임(미시컬, 선글라스 착용) 고양이, 크리스마스 맵 = 산타냥.

enum Phase { TUTORIAL, PLAYING, DONE }

var g: GameState
var world: WorldView
var ui: GameUI
var phase := Phase.TUTORIAL
var step := 0
var started_ms := 0
var left_sec := float(Params.EXHIBITION_SESSION_SEC)
var breeds := 0
var specials := 0
var rare_skins := 0
var best: Dictionary = {}
var overlay: Control
var card_holder: CenterContainer
var timer_pill: PanelContainer
var timer_label: Label
var goal_label: Label


func setup(game: GameState, w: WorldView, game_ui: GameUI) -> ExhibitionSession:
	g = game
	world = w
	ui = game_ui
	return self


static func is_christmas() -> bool:
	return Params.MAP_THEME == "christmas"


static func goal_name() -> String:
	return "산타냥" if is_christmas() else "외계 선글라스냥"


static func goal_detail() -> String:
	return "산타 옷을 입고 태어난 고양이" if is_christmas() else "외계 민트 또는 외계 라임 털(미시컬 등급)에 선글라스를 끼고 태어난 고양이"


static func is_goal(kitten: Dictionary) -> bool:
	if is_christmas():
		return kitten.get("costume") == "santa"
	return kitten.get("special") in CatEngine.ALIEN_KEYS


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UIKit.base_theme()
	timer_pill = PanelContainer.new()
	timer_pill.add_theme_stylebox_override("panel", UIKit.sb(UIKit.PANEL, 18, 3, "#e7a342", Vector4(16, 6, 16, 6)))
	timer_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_label = UIKit.label("5:00", 22, UIKit.INK, true, false)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_label = UIKit.label("목표 · " + goal_name(), 11, UIKit.INK2, true, false)
	goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_pill.add_child(UIKit.vbox([timer_label, goal_label], 0))
	timer_pill.visible = false
	add_child(timer_pill)
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.25, 0.2, 0.12, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)
	card_holder = CenterContainer.new()
	card_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(card_holder)
	get_viewport().size_changed.connect(_place_timer)
	ui.on_kitten = on_kitten
	_show_step()


func _process(_delta: float) -> void:
	if phase != Phase.PLAYING:
		return
	left_sec = maxf(0.0, Params.EXHIBITION_SESSION_SEC - (Time.get_ticks_msec() - started_ms) / 1000.0)
	var s := int(ceil(left_sec))
	timer_label.text = "%d:%02d" % [s / 60, s % 60]
	timer_label.add_theme_color_override("font_color", Color(UIKit.RED) if left_sec <= 30 else Color(UIKit.INK))
	if left_sec <= 0:
		_finish(false)


func _place_timer() -> void:
	var vp := get_viewport_rect().size
	var sz := timer_pill.get_combined_minimum_size()
	timer_pill.size = sz
	timer_pill.position = Vector2((vp.x - sz.x) / 2, 10)


# ───── 튜토리얼 ─────
func _steps() -> Array:
	var grade_line := "커먼 < 언커먼 < 레어 < 에픽 < 미시컬"
	return [
		["🐾", "5분 안에 %s을(를) 찾아라!" % goal_name(),
			"목표는 %s예요.\n교배로 아기 고양이를 태어나게 해서 5분 안에 목표 고양이를 만나면 성공이에요." % goal_detail()],
		["🗺️", "움직이고, 사랑방으로",
			"WASD 키나 화면 클릭(터치)으로 집사를 움직여요.\n교배는 💞 사랑방에서 해요. 오른쪽 위 지도 버튼으로 바로 이동할 수 있어요."],
		["💞", "핵심 규칙: 같은 등급끼리!",
			"아빠(수컷)와 엄마(암컷)를 골라 교배해요.\n두 고양이의 등급이 같을 때만 특별한 아기(미시컬 털·스킨)가 나올 수 있어요.\n등급이 다르면 평범한 아기만 태어나요!"],
		["⭐", "등급이 높을수록 확률 UP",
			"%s\n처음 고양이는 검정 2마리(커먼), 흰색 2마리(언커먼)예요.\n흰색끼리 짝지으면 검정끼리보다 확률이 높아요." % grade_line],
		["🎮", "형제는 안 돼요 → 사랑방 손님과 교배",
			"부모·자식·형제끼리는 교배할 수 없어요.\n그럴 땐 사랑방 손님 고양이 중 같은 등급을 골라요. 이때는 미니게임!\n발바닥을 누르고 있으면 초록 바가 움직여요. 고양이 얼굴을 바 안에 두면 성공."],
		["⏱️", "빠르게, 많이!",
			"교배한 부모는 %d초 쉬고, 아기는 %d초 뒤에 어른이 돼요.\n미시컬 아기끼리 짝지으면 확률이 가장 높아요.\n냥(돈)과 우리 공간은 넉넉하니 걱정 말고 계속 교배하세요!" % [int(Params.cooldown_ms() / 1000), int(Params.growth_ms() / 1000)]],
	]


func _show_step() -> void:
	world.enabled = false
	var steps := _steps()
	var s: Array = steps[step]
	var head := UIKit.center_label(s[0], 34, UIKit.INK)
	var title := _text(s[1], 18, UIKit.INK, true)
	var body := _text(s[2], 13, UIKit.INK)
	var dots := UIKit.center_label("튜토리얼 %d / %d" % [step + 1, steps.size()], 11, UIKit.INK2)
	var buttons: Array = []
	if step > 0:
		buttons.append(UIKit.button("이전", func(): step -= 1; _show_step(), "gray"))
	if step < steps.size() - 1:
		buttons.append(UIKit.button("다음", func(): step += 1; _show_step(), "leaf"))
	else:
		buttons.append(UIKit.button("▶ 지금부터 시작", start, "peach"))
	for b in buttons:
		b.clip_text = false
		b.custom_minimum_size.x = 120 if b.text == "이전" else 200
	var nav := UIKit.hbox(buttons, 12)
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	var skip := UIKit.button("튜토리얼 건너뛰고 시작", start, "gray", true)
	skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var items := [dots, head, title, body, nav]
	if step < steps.size() - 1:
		items.append(skip)
	_show_card(items)


static func _text(t: String, size := 13, color = UIKit.INK, title := false) -> Label:
	var l := UIKit.label(t, size, color, title, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _show_card(items: Array, width := 460.0) -> void:
	for ch in card_holder.get_children():
		card_holder.remove_child(ch)
		ch.queue_free()
	var card := UIKit.box([UIKit.vbox(items, 10)], UIKit.PANEL, "#e7a342", 22, 3, 22)
	card.custom_minimum_size = Vector2(minf(width, get_viewport_rect().size.x * 0.92), 0)
	card_holder.add_child(card)
	overlay.visible = true


func start() -> void:
	if phase != Phase.TUTORIAL:
		return
	phase = Phase.PLAYING
	started_ms = Time.get_ticks_msec()
	overlay.visible = false
	timer_pill.visible = true
	_place_timer()
	world.enabled = true
	ui.toast("시작! 5분 안에 %s을(를) 찾아보세요" % goal_name(), true)


# ───── 진행 · 결과 ─────
func on_kitten(kitten: Dictionary) -> void:
	if phase != Phase.PLAYING:
		return
	breeds += 1
	if kitten.get("special") != null:
		specials += 1
	if kitten.get("costume") != null and CatEngine.skin_rarity(kitten) in ["희귀", "초희귀", "산타냥"]:
		rare_skins += 1
	if best.is_empty() or _score(kitten) > _score(best):
		best = kitten
	if is_goal(kitten):
		best = kitten
		_finish(true)


static func _score(c: Dictionary) -> int:
	var s: int = int(c.get("grade", 0)) * 10
	if c.get("costume") != null:
		s += 5 if CatEngine.skin_rarity(c) == "일반" else 8
	if is_goal(c):
		s += 100
	return s


func _finish(success: bool) -> void:
	if phase != Phase.PLAYING:
		return
	phase = Phase.DONE
	timer_pill.visible = false
	var used := int(round(Params.EXHIBITION_SESSION_SEC - left_sec))
	await get_tree().create_timer(1.6 if success else 0.2).timeout
	world.enabled = false
	var items: Array = []
	if success:
		items.append(UIKit.center_label("🎉", 40, UIKit.INK))
		items.append(_text("성공! %s을(를) 찾았어요" % goal_name(), 20, UIKit.INK, true))
		items.append(_text("걸린 시간 %d분 %02d초 · 교배 %d번" % [used / 60, used % 60, breeds], 13, UIKit.INK2))
	else:
		items.append(UIKit.center_label("⏰", 40, UIKit.INK))
		items.append(_text("시간 종료!", 20, UIKit.INK, true))
		items.append(_text("이번엔 %s을(를) 못 만났어요. 교배 %d번 · 미시컬 %d마리 · 희귀 스킨 %d마리" % [goal_name(), breeds, specials, rare_skins], 13, UIKit.INK2))
	if not best.is_empty():
		var pic := CenterContainer.new()
		pic.add_child(UIKit.thumb(best, 220, 120))
		items.append(pic)
		var skin := " · " + CatEngine.skin_name(best) if best.get("costume") != null else ""
		items.append(UIKit.center_label(("%s · %s%s" % [CatEngine.phenotype_name(best), CatEngine.grade_label(best), skin]), 13, UIKit.INK, true))
	var again := UIKit.button("다음 관람객 시작", restart, "leaf")
	items.append(again)
	_show_card(items, 420.0)


func restart() -> void:
	g.reset()
	get_tree().reload_current_scene()
