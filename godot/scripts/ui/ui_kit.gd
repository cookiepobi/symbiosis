class_name UIKit
extends RefCounted
## 공통 UI 모양 (2026-12 UI 개편 · MEOW VILLAGE 컨셉 시트).
## 크림색 패널 + 부드러운 초록 포인트, 반투명 HUD. 크기는 컨셉 시트 화면(가로 약 900 논리 px)의 90% 기준으로 정함.
## (게임 화면의 실제 확대는 GameUI가 창 크기에 맞춰 content_scale_factor로 맞춤)

const CREAM := "#fffaf0"
const PANEL := "#fffaf1"
const PANEL_2 := "#f8f1e2"      # 패널 안 칸
const LINE := "#efe2c8"
const INK := "#5b4636"
const INK2 := "#9a836c"
const GREEN := "#79b98a"        # 주요 동작 (부드러운 초록)
const GREEN_D := "#5f9e71"
const GREEN_INK := "#3f7350"
const SAGE := "#e3eed6"         # 보조 동작
const SAGE_D := "#c9dbb7"
const PEACH := "#f4ab90"        # 주의·강조
const PEACH_D := "#e08f73"
const PEACH_BG := "#fde3d6"
const RED := "#d6644a"
const HUD := Color(1, 1, 1, 0.82)   # 반투명 HUD 바탕
# 예전 이름(다른 스크립트 호환)
const LEAF := GREEN
const LEAF_D := GREEN_D
const BLUE := GREEN


static func sb(bg, radius := 0, border := 0, border_color = "#ffffff", pad := Vector4(0, 0, 0, 0), shadow := 0, shadow_color := Color(0.55, 0.42, 0.28, 0.16)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(bg) if bg is String else bg
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = Color(border_color) if border_color is String else border_color
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w
	s.anti_aliasing = true
	if shadow > 0:
		s.shadow_color = shadow_color
		s.shadow_size = 1
		s.shadow_offset = Vector2(0, shadow)
	return s


## 떠 있는 패널·팝업 바탕 (크림 + 얇은 테두리 + 부드러운 그림자)
static func panel_style(radius := 18, pad := Vector4(14, 12, 14, 12)) -> StyleBoxFlat:
	var s := sb(PANEL, radius, 2, LINE, pad)
	s.shadow_color = Color(0.36, 0.26, 0.15, 0.18)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 4)
	return s


static func base_theme() -> Theme:
	var t := Theme.new()
	t.default_font = Fonts.body()
	t.default_font_size = 12
	var field := sb("#fffdf8", 10, 2, LINE, Vector4(10, 6, 10, 6))
	var focus := sb("#fffdf8", 10, 2, GREEN, Vector4(10, 6, 10, 6))
	for type in ["LineEdit", "OptionButton", "SpinBox"]:
		t.set_stylebox("normal", type, field)
		t.set_stylebox("focus", type, focus)
		t.set_stylebox("hover", type, field)
		t.set_stylebox("pressed", type, field)
		t.set_stylebox("read_only", type, field)
		t.set_color("font_color", type, Color(INK))
		t.set_color("font_hover_color", type, Color(INK))
		t.set_color("font_pressed_color", type, Color(INK))
		t.set_color("font_focus_color", type, Color(INK))
		t.set_color("font_placeholder_color", type, Color(INK2))
		t.set_color("caret_color", type, Color(INK))
	t.set_stylebox("panel", "PopupMenu", sb("#fffdf8", 10, 2, LINE, Vector4(6, 6, 6, 6)))
	t.set_stylebox("hover", "PopupMenu", sb(SAGE, 6))
	t.set_color("font_color", "PopupMenu", Color(INK))
	t.set_color("font_hover_color", "PopupMenu", Color(INK))
	t.set_stylebox("background", "ProgressBar", sb("#ebe4d3", 99))
	t.set_stylebox("fill", "ProgressBar", sb(GREEN, 99))
	t.set_color("font_color", "ProgressBar", Color(0, 0, 0, 0))
	t.set_stylebox("scroll", "VScrollBar", sb(Color(0, 0, 0, 0), 99, 0, "#ffffff", Vector4(2, 0, 2, 0)))
	t.set_stylebox("grabber", "VScrollBar", sb("#e8d8b8", 99))
	t.set_stylebox("grabber_highlight", "VScrollBar", sb("#dcc79f", 99))
	t.set_stylebox("grabber_pressed", "VScrollBar", sb("#dcc79f", 99))
	t.set_constant("scroll_speed", "VScrollBar", 30)
	t.set_stylebox("slider", "HSlider", sb("#ebe4d3", 99, 0, "#ffffff", Vector4(0, 3, 0, 3)))
	t.set_stylebox("grabber_area", "HSlider", sb(GREEN, 99, 0, "#ffffff", Vector4(0, 3, 0, 3)))
	t.set_stylebox("grabber_area_highlight", "HSlider", sb(GREEN, 99, 0, "#ffffff", Vector4(0, 3, 0, 3)))
	t.set_color("font_color", "LinkButton", Color(GREEN_INK))
	t.set_color("font_color", "TooltipLabel", Color(INK))
	t.set_stylebox("panel", "TooltipPanel", sb(PANEL, 8, 1, LINE, Vector4(8, 4, 8, 4)))
	return t


static func label(text: String, size := 12, color = INK, title := false, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Fonts.title() if title else Fonts.body())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(color) if color is String else color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func center_label(text: String, size := 12, color = INK, title := false) -> Label:
	var l := label(text, size, color, title, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func rich(bbcode: String, size := 12, color := INK) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = bbcode
	r.add_theme_font_override("normal_font", Fonts.body())
	r.add_theme_font_override("bold_font", Fonts.title())
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_color_override("default_color", Color(color))
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r


static func rich_inline(bbcode: String, size := 12, color := INK) -> RichTextLabel:
	var r := rich(bbcode, size, color)
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return r


static func h2(text: String, size := 16) -> Label:
	return label(text, size, INK, true, false)


static func h3(text: String) -> Label:
	return label(text, 13, INK2, true)


static func hint(text: String) -> Label:
	return label(text, 10, INK2)


## 변형: leaf/green(주요) · gray/sage(보조) · pale(크림) · peach(주의) · blue(=green, 예전 이름)
const BTN := {
	"leaf": [GREEN, GREEN_D, "#ffffff"], "green": [GREEN, GREEN_D, "#ffffff"], "blue": [GREEN, GREEN_D, "#ffffff"],
	"peach": [PEACH, PEACH_D, "#ffffff"], "gray": [SAGE, SAGE_D, GREEN_INK], "sage": [SAGE, SAGE_D, GREEN_INK],
	"pale": ["#fffdf7", LINE, INK],
}


static func button(text: String, cb: Callable = Callable(), variant := "leaf", small := false, disabled := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	var c: Array = BTN[variant]
	var pad := Vector4(10, 4, 10, 4) if small else Vector4(16, 7, 16, 7)
	var r := 10 if small else 12
	var border := 1 if variant == "pale" else 0
	b.add_theme_stylebox_override("normal", sb(c[0], r, border, LINE, pad, 3, Color(c[1])))
	b.add_theme_stylebox_override("hover", sb(Color(c[0]).lightened(0.07), r, border, LINE, pad, 3, Color(c[1])))
	b.add_theme_stylebox_override("pressed", sb(Color(c[0]).darkened(0.04), r, border, LINE, Vector4(pad.x, pad.y + 2, pad.z, pad.w - 2), 1, Color(c[1])))
	b.add_theme_stylebox_override("disabled", sb("#e6dfd0", r, 0, "#ffffff", pad, 3, Color("#d4cab6")))
	b.add_theme_stylebox_override("focus", sb(Color(0, 0, 0, 0), r, 2, GREEN, pad))
	b.add_theme_font_override("font", Fonts.title())
	b.add_theme_font_size_override("font_size", 12 if small else 14)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color(c[2]))
	b.add_theme_color_override("font_disabled_color", Color("#b3a68f"))
	b.disabled = disabled
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


## 동그란 아이콘 버튼 (닫기 ×, 뒤로 ←, 설정 ⚙ 등)
static func icon_button(text: String, cb: Callable, size := 26, bg = Color(0, 0, 0, 0), color := INK, font_size := 14) -> Button:
	var b := Button.new()
	b.text = text
	var st := sb(bg, 99)
	var hv := sb(Color(SAGE) if (bg is Color and bg.a == 0) else (Color(bg).lightened(0.08) if bg is String else bg.lightened(0.08)), 99)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.add_theme_stylebox_override("focus", sb(Color(0, 0, 0, 0), 99, 2, GREEN))
	b.add_theme_font_override("font", Fonts.title())
	b.add_theme_font_size_override("font_size", font_size)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color(color))
	b.custom_minimum_size = Vector2(size, size)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(cb)
	return b


## 분할 탭 (목록|상세, 외형|유전|가계도 등). items: [[key, text], ...]
static func segmented(items: Array, current: String, cb: Callable, size := 12) -> Control:
	var bg := PanelContainer.new()
	bg.add_theme_stylebox_override("panel", sb(PANEL_2, 12, 0, "#ffffff", Vector4(3, 3, 3, 3)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	bg.add_child(h)
	for it in items:
		var key: String = it[0]
		var on := key == current
		var b := Button.new()
		b.text = it[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st := sb(GREEN if on else Color(0, 0, 0, 0), 10, 0, "#ffffff", Vector4(10, 3, 10, 3))
		for k in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(k, st if on or k == "normal" else sb(SAGE, 10, 0, "#ffffff", Vector4(10, 3, 10, 3)))
		b.add_theme_font_override("font", Fonts.title())
		b.add_theme_font_size_override("font_size", size)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, Color.WHITE if on else Color(INK2))
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(func(): cb.call(key))
		h.add_child(b)
	return bg


static func chip(text: String, on := false, cb: Callable = Callable()) -> Control:
	var bg := GREEN if on else "#ffffff"
	var border := GREEN if on else LINE
	var color := "#ffffff" if on else INK
	if cb.is_valid():
		var b := Button.new()
		b.text = text
		var st := sb(bg, 99, 1, border, Vector4(9, 1, 9, 1))
		for k in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(k, st)
		b.add_theme_font_override("font", Fonts.title())
		b.add_theme_font_size_override("font_size", 11)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, Color(color))
		b.pressed.connect(cb)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		return b
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(bg, 99, 1, border, Vector4(8, 1, 8, 1)))
	p.add_child(label(text, 11, color, true, false))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func badge(text: String, color: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(Color(color).lerp(Color.WHITE, 0.72), 99, 0, "#ffffff", Vector4(7, 0, 7, 0)))
	p.add_child(label(text, 10, Color(color).darkened(0.25), true, false))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return p


static func box(children: Array, bg := "#ffffff", border := LINE, radius := 14, border_w := 1, pad := 10) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(bg, radius, border_w, border, Vector4(pad, pad, pad, pad)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	for c in children:
		if c != null:
			v.add_child(c)
	p.add_child(v)
	return p


static func row(children: Array, sep := 6, wrap := true) -> Container:
	var r: Container = HFlowContainer.new() if wrap else HBoxContainer.new()
	r.add_theme_constant_override("h_separation" if wrap else "separation", sep)
	if wrap:
		r.add_theme_constant_override("v_separation", 5)
	for c in children:
		if c != null:
			r.add_child(c)
	return r


static func hbox(children: Array, sep := 6) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", sep)
	for c in children:
		if c != null:
			r.add_child(c)
	return r


## 두 버튼을 같은 폭으로 나란히 (취소 | 확인)
static func pair(a: Control, b: Control, sep := 8) -> HBoxContainer:
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return hbox([a, b], sep)


static func vbox(children: Array, sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	for c in children:
		if c != null:
			v.add_child(c)
	return v


static func expand() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func bar(ratio: float, height := 10) -> Control:
	var back := Panel.new()
	back.custom_minimum_size = Vector2(0, height)
	back.add_theme_stylebox_override("panel", sb("#efe6d2", 99))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := Panel.new()
	fill.add_theme_stylebox_override("panel", sb(GREEN, 99))
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(fill)
	back.resized.connect(func():
		fill.position = Vector2.ZERO
		fill.size = Vector2(maxf(back.size.y, back.size.x * clampf(ratio, 0, 1)) if ratio > 0 else 0.0, back.size.y))
	return back


static func grid(children: Array, width: float, min_w := 96.0, gap := 7) -> GridContainer:
	var g := GridContainer.new()
	g.columns = maxi(1, int(floor((width + gap) / (min_w + gap))))
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", gap)
	for c in children:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(c)
	return g


static func grid_cols(children: Array, cols: int, gap := 7) -> GridContainer:
	var g := GridContainer.new()
	g.columns = maxi(1, cols)
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", gap)
	for c in children:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(c)
	return g


## 실제 고양이 모델을 찍은 이미지 (Thumbnails)
static func thumb(cat: Dictionary, px := 130, display := 0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Thumbnails.get_texture(cat, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var d := display if display > 0 else px
	t.custom_minimum_size = Vector2(d, d)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func thumb_bg(cat: Dictionary, px := 130, display := 0, radius := 12) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(PANEL_2, radius))
	p.add_child(thumb(cat, px, display))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## 이웃 NPC 실제 모델 얼굴 이미지
static func npc_portrait(index: int, px := 128, display := 64) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Thumbnails.get_npc_texture(index, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(display, display)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func sex_text(c: Dictionary) -> String:
	return "[color=#6aa8de]♂[/color]" if c["sex"] == "M" else "[color=#ec86a6]♀[/color]"


static func sex_label(c: Dictionary, size := 12) -> Label:
	return label("♂" if c["sex"] == "M" else "♀", size, "#6aa8de" if c["sex"] == "M" else "#ec86a6", true, false)


static func fmt(ms: float) -> String:
	var s := ceili(ms / 1000.0)
	if s >= 3600:
		return "%d시간 %d분" % [s / 3600, (s % 3600) / 60]
	return "%d:%02d" % [s / 60, s % 60]


static func spacer(h := 6) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## 가는 구분선
static func divider() -> Control:
	var c := Panel.new()
	c.custom_minimum_size = Vector2(0, 1)
	c.add_theme_stylebox_override("panel", sb(LINE))
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## 정보 줄: 왼쪽 이름 · 오른쪽 값
static func info_row(icon: String, name: String, value, size := 11) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var n := label("%s  %s" % [icon, name] if icon != "" else name, size, INK2, false, false)
	n.custom_minimum_size = Vector2(70, 0)
	h.add_child(n)
	if value is Control:
		h.add_child(value)
	else:
		var v := label(str(value), size, INK, true, false)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
	return h
