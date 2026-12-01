class_name Fonts
extends RefCounted
## UI 글꼴: IBM Plex Sans KR (SIL OFL, IBM · 예약 이름 "Plex" — 수정하지 않고 그대로 씀).
## 제목·버튼은 SemiBold, 본문은 Medium. 없는 기호는 고운돋움, 이모지는 Noto Color Emoji(웹) / 시스템 이모지 글꼴로 대체.
const TITLE_PATH := "res://assets/fonts/IBMPlexSansKR-SemiBold.ttf"
const BODY_PATH := "res://assets/fonts/IBMPlexSansKR-Medium.ttf"
const EMOJI_PATH := "res://assets/fonts/NotoColorEmoji.ttf"

const DISPLAY_PATH := "res://assets/fonts/Jua-Regular.ttf"   # 창 제목·이름표 전용 둥근 글꼴 (OFL)

static var _title: Font
static var _body: Font
static var _display: Font


## 창 제목·이름표·큰 숫자에만 쓰는 둥근 글꼴 (모여봐요 동물의 숲처럼 제목은 둥글게, 나머지는 깔끔하게)
static func display() -> Font:
	if _display == null:
		_display = _make(DISPLAY_PATH)
	return _display


static func _fallbacks() -> Array[Font]:
	var sys := SystemFont.new()
	sys.font_names = PackedStringArray(["Malgun Gothic", "Apple SD Gothic Neo", "Noto Sans KR", "sans-serif"])
	var emoji := SystemFont.new()
	emoji.font_names = PackedStringArray(["Segoe UI Emoji", "Apple Color Emoji", "Noto Color Emoji"])
	var out: Array[Font] = []
	# 웹은 시스템 글꼴을 못 쓰므로 Noto Color Emoji(OFL)를 함께 넣어 모든 기기에서 같은 이모지로
	if ResourceLoader.exists(EMOJI_PATH):
		out.append(load(EMOJI_PATH))
	out.append(load("res://assets/fonts/GowunDodum-Regular.ttf"))   # 없는 기호(①, ⓘ 등)
	out.append(sys)
	out.append(emoji)
	return out


static func _make(path: String) -> Font:
	var f: FontFile = (load(path) as FontFile).duplicate()
	f.fallbacks = _fallbacks()
	return f


static func title() -> Font:
	if _title == null:
		_title = _make(TITLE_PATH)
	return _title


static func body() -> Font:
	if _body == null:
		_body = _make(BODY_PATH)
	return _body
