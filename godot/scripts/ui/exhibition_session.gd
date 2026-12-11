class_name ExhibitionSession
extends Control
## 과제전 체험 흐름 (exhibition=1): 공통 튜토리얼(ExhibitionTutorial) → 공통 안내 한 장 → 시간 제한 없는 자유 플레이.
## 게임 안에는 목표·남은 시간을 표시하지 않는다(스티커 안내는 현장에서 말로).
## 귀한 고양이(외계 선글라스냥·프린세스냥·산타냥)가 태어나면 축하 카드만 띄우고 계속 플레이.
## 다음 관람객으로 넘길 때는 왼쪽 아래 작은 ↺ 버튼(스태프용) → 확인 → 처음부터.

enum Phase { TUTORIAL, PLAYING }

var g: GameState
var world: WorldView
var ui: GameUI
var phase := Phase.TUTORIAL
var started_ms := 0
var overlay: Control
var card_holder: CenterContainer
var reset_btn: Button
var replay_btn: Button   # 임시(튜토리얼 피드백용): 언제든 튜토리얼 처음부터. 피드백 끝나면 이 버튼만 지우면 됨
var tutorial: ExhibitionTutorial
var _pending: Array = []   # 출생 창이 닫힌 뒤 보여 줄 축하 카드


func setup(game: GameState, w: WorldView, game_ui: GameUI) -> ExhibitionSession:
	g = game
	world = w
	ui = game_ui
	return self


static func is_christmas() -> bool:
	return Params.MAP_THEME == "christmas"


## 축하 카드를 띄울 귀한 고양이: 외계 민트·라임(선글라스), 프린세스 스킨, 산타 스킨
static func lucky_kind(kitten: Dictionary) -> String:
	if kitten.get("special") in CatEngine.ALIEN_KEYS:
		return "alien"
	if kitten.get("costume") == "santa":
		return "santa"
	if kitten.get("costume") == "princess":
		return "princess"
	return ""


static func lucky_title(kind: String) -> String:
	return {"alien": "선글라스를 낀 외계냥이 태어났어요!", "santa": "산타냥이 태어났어요!", "princess": "프린세스냥이 태어났어요!"}.get(kind, "")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UIKit.base_theme()
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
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
	# 스태프용 처음부터 버튼: 눈에 띄지 않게 왼쪽 아래 구석, 누르면 확인 창
	reset_btn = Button.new()
	reset_btn.text = "↺"
	reset_btn.flat = true
	reset_btn.focus_mode = Control.FOCUS_NONE
	reset_btn.modulate = Color(1, 1, 1, 0.28)
	reset_btn.tooltip_text = "스태프용: 처음부터 다시 시작"
	reset_btn.add_theme_font_size_override("font_size", 18)
	reset_btn.custom_minimum_size = Vector2(36, 36)
	reset_btn.pressed.connect(_ask_reset)
	add_child(reset_btn)
	# 튜토리얼 중엔 「튜토리얼 건너뛰기」만, 끝나고 마을에서 놀 때만 이 버튼이 같은 자리(왼쪽 아래)에 보임
	replay_btn = UIKit.button("튜토리얼 다시 보기", restart, "yellow", true)
	replay_btn.visible = false
	replay_btn.tooltip_text = "임시: 튜토리얼 피드백용"
	replay_btn.focus_mode = Control.FOCUS_NONE
	replay_btn.z_index = 101   # 튜토리얼(z 100)·미니게임 위에서도 눌리게
	add_child(replay_btn)
	get_viewport().size_changed.connect(_place_reset)
	_place_reset()
	ui.on_kitten = on_kitten
	Params.exhibition_goal_locked = true
	_start_tutorial()


func _place_reset() -> void:
	var vp := get_viewport_rect().size
	reset_btn.size = reset_btn.custom_minimum_size
	reset_btn.position = Vector2(4, vp.y - reset_btn.size.y - 4)
	if replay_btn != null:
		# 튜토리얼 건너뛰기와 같은 자리: 왼쪽 아래 ↺ 버튼 바로 위 (오른쪽 내 고양이·지도 버튼과 안 겹침)
		var bs := replay_btn.get_combined_minimum_size()
		replay_btn.size = bs
		replay_btn.position = Vector2(12, vp.y - bs.y - 48)


func _process(_delta: float) -> void:
	if replay_btn != null:
		replay_btn.visible = phase == Phase.PLAYING and not overlay.visible and not ui.modal.visible
	if phase != Phase.PLAYING:
		return
	var played := (Time.get_ticks_msec() - started_ms) / 1000.0
	Params.exhibition_goal_locked = played < Params.EXHIBITION_GOAL_UNLOCK_SEC
	# 출생 창이 닫히고 다른 진행이 없을 때 축하 카드를 하나씩
	if not _pending.is_empty() and not overlay.visible and not ui.modal.visible and not ui.U["busy"]:
		_celebrate(_pending.pop_front())


# ───── 튜토리얼 → 공통 안내 ─────
func _start_tutorial() -> void:
	tutorial = ExhibitionTutorial.new().setup(g, world, ui)
	add_child(tutorial)
	move_child(reset_btn, -1)
	tutorial.finished.connect(_show_hint)


## 튜토리얼 뒤 공통 안내 한 장 (목표·시간은 표시하지 않음)
func _show_hint() -> void:
	tutorial = null
	world.enabled = false
	var go := UIKit.button("마을 둘러보기", start, "peach")
	go.custom_minimum_size.x = 240
	go.clip_text = false
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_show_card([_text("이제 자유롭게 놀아 보세요!", 20, UIKit.INK, true),
		_text("등급이 같은 두 고양이가 만나면 특별한 털이나 스킨을 입은 아기가 태어날 수 있어요!", 14, UIKit.INK2),
		_text("사랑방 할머니께 짝을 추천받거나, 이웃집에 놀러 가 보세요.", 12, UIKit.INK2), go], 440.0)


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


func _close_card() -> void:
	overlay.visible = false
	if phase == Phase.PLAYING:
		world.enabled = true


func start() -> void:
	if phase != Phase.TUTORIAL:
		return
	phase = Phase.PLAYING
	started_ms = Time.get_ticks_msec()
	_close_card()


# ───── 귀한 고양이 축하 ─────
func on_kitten(kitten: Dictionary) -> void:
	if phase != Phase.PLAYING:
		return
	if lucky_kind(kitten) != "":
		_pending.append(kitten)


func _celebrate(kitten: Dictionary) -> void:
	world.enabled = false
	ui.audio.play("birth")
	ui.fx("✨", 10)
	var pic := CenterContainer.new()
	pic.add_child(UIKit.thumb(kitten, 240, 140))
	var ok := UIKit.button("계속 놀기", _close_card, "leaf")
	ok.custom_minimum_size.x = 200
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var skin := " · " + CatEngine.skin_name(kitten) if kitten.get("costume") != null else ""
	_show_card([_text(lucky_title(lucky_kind(kitten)), 20, UIKit.INK, true), pic,
		UIKit.center_label("%s · %s%s" % [CatEngine.phenotype_name(kitten), CatEngine.grade_label(kitten), skin], 13, UIKit.INK, true),
		_text("아주 귀한 고양이예요. 도감에서도 다시 볼 수 있어요.", 12, UIKit.INK2), ok], 420.0)


# ───── 스태프용 처음부터 ─────
func _ask_reset() -> void:
	var was_enabled := world.enabled
	var on_hint := phase == Phase.TUTORIAL and tutorial == null
	var no := UIKit.button("취소", func():
		if on_hint:
			_show_hint()
			return
		overlay.visible = false
		world.enabled = was_enabled, "gray")
	var yes := UIKit.button("처음부터", restart, "peach")
	_show_card([_text("처음부터 다시 시작할까요?", 18, UIKit.INK, true),
		_text("지금까지의 고양이와 진행이 모두 지워지고 튜토리얼부터 다시 시작해요.", 12, UIKit.INK2), UIKit.pair(no, yes)], 380.0)
	world.enabled = false


func restart() -> void:
	if is_instance_valid(tutorial):
		tutorial.skipping = true   # 진행 중이던 튜토리얼 대기 루프를 멈춤
	g.reset()
	get_tree().reload_current_scene()
