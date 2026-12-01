class_name UIKit
extends RefCounted
## 공통 UI 모양 (2026-12 · 레퍼런스: 모여봐요 동물의 숲 UI + MEOW VILLAGE 컨셉 시트 + Piece by Piece의 물결 창·바느질).
## 하나의 규칙으로 통일:
## - 표면은 모두 따뜻한 크림 + 갈색 글자 + 부드러운 그림자 (창·알약·알림·버튼 모두 같은 재질, 어두운 반투명 없음)
## - 글꼴 두 가지: 창 제목·이름표는 둥근 Jua(display), 나머지는 IBM Plex Sans KR
## - 색 역할: 초록 = 실행, 노랑 = 선택·강조, 리본 = 캐릭터 이름(고양이·이웃)에만
## - 창 머리는 민트 물결 띠, 책 화면은 스프링 고리, 큰 창·버튼은 바느질 땀
## - 이모지 대신 둥근 선 아이콘(assets/ui/icons)
## 크기는 컨셉 시트 화면(가로 약 900 논리 px)의 90% 기준 (확대는 GameUI가 content_scale_factor로)

const CREAM := "#fff8ea"
const PANEL := "#fcf7ea"
const PANEL_2 := "#f7ecd6"      # 패널 안 칸
const LINE := "#e3cfaa"         # 카드 테두리
const OUTLINE := "#c49d72"      # 패널·HUD 테두리 (따뜻한 갈색)
const OUTLINE_D := "#9c7650"
const INK := "#6b5643"
const INK2 := "#a08c76"
const GREEN := "#6dab7b"        # 주요 동작 (부드러운 초록)
const GREEN_D := "#4f8a5d"      # 입술·테두리
const GREEN_INK := "#3d7049"
const SAGE := "#dde9c9"         # 보조 동작
const SAGE_D := "#a9c08d"
const SAGE_INK := "#4d6a3e"
const PEACH := "#f2a68a"        # 주의·강조
const PEACH_D := "#d68468"
const PEACH_BG := "#fde3d6"
const GOLD := "#f2bf3d"         # 선택 표시 (노랑)
const YELLOW := "#f7d25c"
const YELLOW_BG := "#fdf1c4"
const ROW := "#f2e3c8"          # 목록 줄·보조 버튼 (베이지)
const MINT := "#c3e6cb"         # 선택된 줄
const MINT_BAND := "#d6edd9"    # 패널 머리 띠
const RIBBON := "#4f8a5d"       # 이름표 리본
const DARK := Color(0.12, 0.2, 0.16, 0.66)   # 반투명 어두운 알약
const RED := "#d4573f"
const HUD := Color("#fff8ea")
# 예전 이름(다른 스크립트 호환)
const LEAF := GREEN
const LEAF_D := GREEN_D
const BLUE := GREEN

const ICON_DIR := "res://assets/ui/icons/"
## 글자 앞 이모지 → 선 아이콘
const EMOJI_ICON := {
	"🐱": "cat", "🐈": "cat", "🗺": "map", "⚙": "gear", "🪙": "coin", "🐾": "paw", "👀": "eye", "💞": "heart", "💗": "heart",
	"💕": "heart", "💌": "heart", "🏡": "fence", "🏠": "home", "🏘": "people", "🏪": "shop", "🛍": "shop", "📖": "book", "🕒": "clock",
	"🧹": "broom", "🐟": "bowl", "🧶": "yarn", "🤲": "hand", "🔍": "search", "🔎": "search", "≡": "list", "🔒": "lock", "✔": "check",
	"×": "close", "←": "back", "🔄": "swap", "🏷": "tag", "🔊": "sound", "❔": "help", "💾": "save", "📂": "folder", "⬇": "download",
	"⬆": "upload", "📍": "pin", "💡": "bulb", "🍼": "bottle", "🎨": "palette", "◐": "pattern", "🌳": "family", "🧬": "dna",
	"🧪": "flask", "📈": "chart", "🎁": "gift", "🌙": "moon", "⏩": "skip", "⚠": "warn", "ⓘ": "info", "☆": "star", "⭐": "star",
	"🍙": "body", "〰": "hair", "＋": "plus", "🎵": "music", "🌿": "leaf", "📄": "file", "▽": "filter", "▶": "play", "⚡": "lightning",
	"✨": "sparkle", "🍬": "star", "👒": "star", "🎀": "heart",
}

static var _icons := {}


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


## 떠 있는 패널·팝업 바탕 (크림 + 갈색 테두리 + 부드러운 그림자)
static func panel_style(radius := 22, pad := Vector4(14, 12, 14, 12)) -> StyleBoxFlat:
	var s := sb(PANEL, radius, 0, "#ffffff", pad)
	s.shadow_color = Color(0.25, 0.17, 0.08, 0.22)
	s.shadow_size = 16
	s.shadow_offset = Vector2(0, 6)
	return s


## HUD·알림·안내 알약: 창과 같은 크림 재질 + 부드러운 그림자 (예전 어두운 알약 자리도 모두 이것)
static func hud_style(radius := 99, pad := Vector4(12, 4, 14, 4)) -> StyleBoxFlat:
	var s := sb(PANEL, radius, 0, "#ffffff", pad)
	s.shadow_color = Color(0.3, 0.2, 0.08, 0.2)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	return s


static func dark_style(radius := 99, pad := Vector4(12, 4, 14, 4)) -> StyleBoxFlat:
	return hud_style(radius, pad)


## 키 표시: 갈색 동그라미 안 흰 글자 (동물의 숲 버튼 안내처럼)
static func key_badge(key: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(INK, 99, 0, "#ffffff", Vector4(5, 0, 5, 1)))
	var l := label(key, 9, "#ffffff", true, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.custom_minimum_size = Vector2(16, 16)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## 창 제목용 둥근 글자
static func display_label(text: String, size := 15, color = INK) -> Label:
	var l := label(text, size, color, true, false)
	l.add_theme_font_override("font", Fonts.display())
	return l


static func lip_style(bg, lip, radius := 14, border := 0, border_color = "#ffffff", pad := Vector4(16, 7, 16, 7), lip_h := 4) -> StyleBoxFlat:
	var s := sb(bg, radius, border, border_color, pad)
	s.shadow_color = Color(lip) if lip is String else lip
	s.shadow_size = 1
	s.shadow_offset = Vector2(0, lip_h)
	return s


static func base_theme() -> Theme:
	var t := Theme.new()
	t.default_font = Fonts.title()
	t.default_font_size = 12
	var field := sb("#fffdf6", 12, 2, LINE, Vector4(10, 6, 10, 6))
	var focus := sb("#fffdf6", 12, 2, GREEN, Vector4(10, 6, 10, 6))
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
	t.set_stylebox("panel", "PopupMenu", sb("#fffdf6", 10, 2, OUTLINE, Vector4(6, 6, 6, 6)))
	t.set_stylebox("hover", "PopupMenu", sb(SAGE, 6))
	t.set_color("font_color", "PopupMenu", Color(INK))
	t.set_color("font_hover_color", "PopupMenu", Color(INK))
	t.set_stylebox("background", "ProgressBar", sb("#ece0c7", 99))
	t.set_stylebox("fill", "ProgressBar", sb(GREEN, 99))
	t.set_color("font_color", "ProgressBar", Color(0, 0, 0, 0))
	t.set_stylebox("scroll", "VScrollBar", sb(Color(0, 0, 0, 0), 99, 0, "#ffffff", Vector4(2, 0, 2, 0)))
	t.set_stylebox("grabber", "VScrollBar", sb("#e3cfa9", 99))
	t.set_stylebox("grabber_highlight", "VScrollBar", sb("#d6bd90", 99))
	t.set_stylebox("grabber_pressed", "VScrollBar", sb("#d6bd90", 99))
	t.set_stylebox("slider", "HSlider", sb("#ece0c7", 99, 0, "#ffffff", Vector4(0, 4, 0, 4)))
	t.set_stylebox("grabber_area", "HSlider", sb(GREEN, 99, 0, "#ffffff", Vector4(0, 4, 0, 4)))
	t.set_stylebox("grabber_area_highlight", "HSlider", sb(GREEN, 99, 0, "#ffffff", Vector4(0, 4, 0, 4)))
	t.set_color("font_color", "LinkButton", Color(GREEN_INK))
	t.set_color("font_color", "TooltipLabel", Color(INK))
	t.set_stylebox("panel", "TooltipPanel", sb(PANEL, 8, 2, OUTLINE, Vector4(8, 4, 8, 4)))
	for type in ["CheckBox", "CheckButton"]:
		t.set_color("font_color", type, Color(INK))
		t.set_color("font_hover_color", type, Color(INK))
		t.set_color("font_pressed_color", type, Color(INK))
		t.set_color("font_focus_color", type, Color(INK))
	return t


# ───── 아이콘 ─────
static func icon_tex(name: String) -> Texture2D:
	if not _icons.has(name):
		var p := ICON_DIR + name + ".svg"
		_icons[name] = load(p) if ResourceLoader.exists(p) else null
	return _icons[name]


static func icon(name: String, size := 16, color = INK) -> TextureRect:
	var t := TextureRect.new()
	t.texture = icon_tex(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if name not in ["coin", "sparkle_gold", "check_badge", "stamp", "stamp_white"]:
		t.modulate = Color(color) if color is String else color
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## "🐾 돌보기" → ["paw", "돌보기"]. 앞 이모지가 아이콘으로 바뀌지 않으면 ["", 원문]
static func split_icon(text: String) -> Array:
	var t := text.strip_edges()
	if t.is_empty():
		return ["", text]
	var first := t.substr(0, 1)
	if EMOJI_ICON.has(first):
		var rest := t.substr(1)
		if rest.begins_with("️"):
			rest = rest.substr(1)
		return [EMOJI_ICON[first], rest.strip_edges()]
	return ["", text]


## 앞 이모지를 아이콘으로 바꾼 한 줄 (아이콘 + 글자)
static func ilabel(text: String, size := 12, color = INK, icon_color = null) -> Control:
	var s := split_icon(text)
	var l := label(s[1], size, color, true, false)
	if s[0] == "":
		return l
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(size * 0.4))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(icon(s[0], int(size * 1.25), icon_color if icon_color != null else color))
	h.add_child(l)
	return h


# ───── 글자 ─────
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


## 가운데 글자 + 양옆 선 ("── 함께할 수 있는 고양이 ──")
static func section(text: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var a := divider()
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var b := divider()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(a)
	h.add_child(icon("leaf", 11, "#a9c08d"))
	h.add_child(label(text, 11, INK, true, false))
	h.add_child(icon("leaf", 11, "#a9c08d"))
	h.add_child(b)
	return h


# ───── 버튼 ─────
## 변형: leaf/green(주요) · gray/sage(보조) · pale(크림) · peach(주의) · blue(=green, 예전 이름)
## [바탕, 입술, 글자, 테두리]
const BTN := {
	"leaf": [GREEN, GREEN_D, "#ffffff", GREEN_D], "green": [GREEN, GREEN_D, "#ffffff", GREEN_D], "blue": [GREEN, GREEN_D, "#ffffff", GREEN_D],
	"peach": [PEACH, PEACH_D, "#ffffff", PEACH_D], "gray": [ROW, "#dcc69f", INK, ROW], "sage": [ROW, "#dcc69f", INK, ROW],
	"pale": ["#fffaf0", "#e9dbbe", INK, "#fffaf0"],
}


static func button(text: String, cb: Callable = Callable(), variant := "leaf", small := false, disabled := false) -> Button:
	var b := Button.new()
	var parts := split_icon(text)
	b.text = parts[1]
	b.focus_mode = Control.FOCUS_ALL
	var c: Array = BTN[variant]
	var chip: bool = parts[0] != "" and not small
	var pad := Vector4(9, 3, 10, 3) if small else Vector4(30 if chip else 15, 6, 15, 6)
	var r := 11 if small else 14
	var lip := 2 if small else 3
	r = 99
	b.add_theme_stylebox_override("normal", lip_style(c[0], c[1], r, 0, c[3], pad, lip))
	b.add_theme_stylebox_override("hover", lip_style(Color(c[0]).lightened(0.07), c[1], r, 0, c[3], pad, lip))
	b.add_theme_stylebox_override("pressed", lip_style(Color(c[0]).darkened(0.03), c[1], r, 0, c[3], Vector4(pad.x, pad.y + 2, pad.z, pad.w - 2), 1))
	b.add_theme_stylebox_override("disabled", lip_style("#ece5d6", "#ddd2bd", r, 0, "#ddd2bd", pad, lip))
	b.add_theme_stylebox_override("focus", sb(Color(0, 0, 0, 0), r, 2, GOLD, pad))
	b.add_theme_font_override("font", Fonts.title())
	b.add_theme_font_size_override("font_size", 11 if small else 13)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color(c[2]))
	b.add_theme_color_override("font_disabled_color", Color("#b5a78e"))
	if parts[0] != "" and small:
		b.icon = icon_tex(parts[0])
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 13)
		b.add_theme_constant_override("h_separation", 5)
		for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			b.add_theme_color_override(k, Color(c[2]))
		b.add_theme_color_override("icon_disabled_color", Color("#b5a78e"))
	elif chip:
		_icon_chip(b, parts[0], Color(c[2]), variant in ["leaf", "green", "blue", "peach"])
	if not small and variant in ["leaf", "green", "blue", "peach"]:
		Stitch.add_to(b, Color(1, 1, 1, 0.5), 3.0, 40.0, 1.2)
	b.disabled = disabled
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


## 버튼 왼쪽 동그란 칩 안의 아이콘 (Piece by Piece 버튼의 키 표시처럼)
static func _icon_chip(b: Button, name: String, color: Color, on_color: bool) -> void:
	var holder := Panel.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_theme_stylebox_override("panel", sb(Color(1, 1, 1, 0.28) if on_color else Color(1, 1, 1, 0.85), 99))
	holder.custom_minimum_size = Vector2(20, 20)
	holder.size = Vector2(20, 20)
	var ic := icon(name, 13, color)
	ic.position = Vector2(3.5, 3.5)
	ic.size = Vector2(13, 13)
	holder.add_child(ic)
	b.add_child(holder)
	var place := func():
		holder.position = Vector2(6, (b.size.y - 20) / 2.0 - 1)
	b.resized.connect(place)
	place.call()


## 동그란 아이콘 버튼. text가 아이콘 이름(예: "close")이거나 이모지/글자
static func icon_button(text: String, cb: Callable, size := 26, bg = Color(0, 0, 0, 0), color := INK, font_size := 14) -> Button:
	var b := Button.new()
	var name: String = text if icon_tex(text) != null and text.length() > 1 else (split_icon(text)[0] if split_icon(text)[0] != "" else "")
	var clear: bool = bg is Color and bg.a == 0
	var st := sb(bg, 99)
	var hv := sb(Color(ROW), 99) if clear else sb(Color(bg).lightened(0.08) if bg is String else bg.lightened(0.08), 99)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.add_theme_stylebox_override("focus", sb(Color(0, 0, 0, 0), 99, 2, GOLD))
	if name != "":
		b.icon = icon_tex(name)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.expand_icon = true
		var pad := int(size * 0.24)
		for k in ["normal", "hover", "pressed", "focus"]:
			var s: StyleBox = b.get_theme_stylebox(k)
			s.content_margin_left = pad
			s.content_margin_right = pad
			s.content_margin_top = pad
			s.content_margin_bottom = pad
		for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			b.add_theme_color_override(k, Color(color))
	else:
		b.text = text
		b.add_theme_font_override("font", Fonts.title())
		b.add_theme_font_size_override("font_size", font_size)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, Color(color))
	b.custom_minimum_size = Vector2(size, size)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(cb)
	return b


## 제목 리본: 위 테두리에 걸치는 크림색 알약 (아이콘 + 제목)
static func banner(title: String, icon_name := "paw", size := 13) -> PanelContainer:
	var p := PanelContainer.new()
	var s := sb(RIBBON, 5, 0, "#ffffff", Vector4(14, 3, 16, 4))
	s.skew = Vector2(0.22, 0)
	s.shadow_color = Color(0.1, 0.2, 0.12, 0.25)
	s.shadow_size = 3
	s.shadow_offset = Vector2(0, 2)
	p.add_theme_stylebox_override("panel", s)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	if icon_name != "":
		h.add_child(icon(icon_name, int(size * 1.1), "#ffffff"))
	var tl := label(title, size, "#ffffff", true, false)
	tl.add_theme_font_override("font", Fonts.display())
	h.add_child(tl)
	p.add_child(h)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func segmented(items: Array, current: String, cb: Callable, size := 11) -> Control:
	var bg := PanelContainer.new()
	bg.add_theme_stylebox_override("panel", sb(ROW, 99, 0, "#ffffff", Vector4(3, 3, 3, 3)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	bg.add_child(h)
	for it in items:
		var key: String = it[0]
		var on := key == current
		var parts := split_icon(it[1])
		var b := Button.new()
		b.text = parts[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st := lip_style(GREEN, GREEN_D, 99, 0, "#ffffff", Vector4(10, 3, 10, 3), 2) if on else sb(Color(0, 0, 0, 0), 99, 0, "#ffffff", Vector4(10, 3, 10, 3))
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st if on else sb("#ead6b2", 99, 0, "#ffffff", Vector4(10, 3, 10, 3)))
		b.add_theme_stylebox_override("pressed", st)
		b.add_theme_stylebox_override("focus", st)
		b.add_theme_font_override("font", Fonts.title())
		b.add_theme_font_size_override("font_size", size)
		var col := Color.WHITE if on else Color(INK)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, col)
		if parts[0] != "":
			b.icon = icon_tex(parts[0])
			b.add_theme_constant_override("icon_max_width", size + 2)
			for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
				b.add_theme_color_override(k, col)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(func(): cb.call(key))
		h.add_child(b)
	return bg


static func folder_tabs(items: Array, current: String, cb: Callable, size := 11) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for it in items:
		var key: String = it[0]
		var on := key == current
		var parts := split_icon(it[1])
		var b := Button.new()
		b.text = parts[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st := lip_style(GREEN if on else ROW, GREEN_D if on else "#dcc69f", 12, 0, "#ffffff", Vector4(8, 5, 8, 5), 3)
		for k in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(k, st)
		b.add_theme_font_override("font", Fonts.title())
		b.add_theme_font_size_override("font_size", size)
		var col := Color.WHITE if on else Color(INK)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, col)
		if parts[0] != "":
			b.icon = icon_tex(parts[0])
			b.add_theme_constant_override("icon_max_width", size + 4)
			for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
				b.add_theme_color_override(k, col)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(func(): cb.call(key))
		h.add_child(b)
	return h


static func chip(text: String, on := false, cb: Callable = Callable()) -> Control:
	var bg := MINT if on else ROW
	var border := MINT if on else ROW
	var color := GREEN_INK if on else INK
	if cb.is_valid():
		var b := Button.new()
		b.text = text
		var st := sb(bg, 99, 2, border, Vector4(10, 1, 10, 1))
		for k in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(k, st)
		b.add_theme_font_override("font", Fonts.title())
		b.add_theme_font_size_override("font_size", 10)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, Color(color))
		b.pressed.connect(cb)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		return b
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(bg, 99, 2, border, Vector4(9, 1, 9, 1)))
	p.add_child(ilabel(text, 11, color))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func badge(text: String, color: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(Color(color).lerp(Color("#fff8ea"), 0.7), 99, 0, "#ffffff", Vector4(8, 0, 8, 1)))
	p.add_child(label(text, 10, Color(color).darkened(0.3), true, false))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return p


## 카드 머리표 ("아빠"·"엄마" 같은 알약)
static func tab_pill(text: String, color: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(color, 99, 0, "#ffffff", Vector4(10, 0, 10, 1)))
	p.add_child(label(text, 11, "#ffffff", true, false))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return p


static func box(children: Array, bg := "#ffffff", border := LINE, radius := 14, border_w := 2, pad := 10) -> PanelContainer:
	var p := PanelContainer.new()
	# Piece by Piece처럼 테두리 없이 면으로: 흰 칸은 연한 베이지로
	var fill = "#fbf3e3" if (bg is String and bg == "#ffffff") else bg
	p.add_theme_stylebox_override("panel", sb(fill, radius, 0, border, Vector4(pad, pad, pad, pad)))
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
	back.add_theme_stylebox_override("panel", sb("#efe3cb", 99))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := Panel.new()
	fill.add_theme_stylebox_override("panel", sb(GREEN, 99))
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(fill)
	back.resized.connect(func():
		fill.position = Vector2.ZERO
		var w := back.size.x * clampf(ratio, 0, 1)
		fill.size = Vector2(maxf(back.size.y, w) if ratio > 0 else 0.0, back.size.y))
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


## 고양이 그림 칸: 밝은 크림 바탕 + 아래쪽 따뜻한 그라데이션 (컨셉 카드처럼)
static func thumb_bg(cat: Dictionary, px := 130, display := 0, radius := 12) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb("#f7ecd6", radius))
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
	return "[color=#5d9ad6]♂[/color]" if c["sex"] == "M" else "[color=#e57a9c]♀[/color]"


static func sex_label(c: Dictionary, size := 12) -> Label:
	return label("♂" if c["sex"] == "M" else "♀", size, "#5d9ad6" if c["sex"] == "M" else "#e57a9c", true, false)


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


static func divider() -> Control:
	var c := Panel.new()
	c.custom_minimum_size = Vector2(0, 2)
	c.add_theme_stylebox_override("panel", sb("#eadbbd", 1))
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## 정보 줄: 아이콘 이름 · 오른쪽 값 (컨셉의 상세 표)
static func info_row(icon_text: String, name: String, value, size := 11) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var ic: String = split_icon(icon_text)[0] if icon_text != "" else ""
	if ic != "":
		h.add_child(icon(ic, size + 4, INK2))
	var n := label(name, size, INK2, true, false)
	n.custom_minimum_size = Vector2(62, 0)
	h.add_child(n)
	if value is Control:
		h.add_child(value)
	else:
		var v := label(str(value), size, INK, true, false)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
	return h
