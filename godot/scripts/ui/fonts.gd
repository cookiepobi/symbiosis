class_name Fonts
extends RefCounted
## 제목·버튼·주요 표시: Dongle Bold(동글, 류양희), 본문: 고운돋움. 둘 다 SIL OFL.
## Dongle은 글자가 작게 디자인돼 있어 1.75배 키우고 줄 높이를 줄인 판을 씀 (assets/fonts/DongleGame-Bold.ttf, 이름 바꾼 수정본)
## 이모지는 Noto Color Emoji(웹) / 시스템 이모지 글꼴로 대체.
const TITLE_PATH := "res://assets/fonts/DongleGame-Bold.ttf"

const EMOJI_PATH := "res://assets/fonts/NotoColorEmoji.ttf"


static var _title: Font
static var _body: Font


static func _fallbacks(with_body := false) -> Array[Font]:
	var sys := SystemFont.new()
	sys.font_names = PackedStringArray(["Malgun Gothic", "Apple SD Gothic Neo", "Noto Sans KR", "sans-serif"])
	var emoji := SystemFont.new()
	emoji.font_names = PackedStringArray(["Segoe UI Emoji", "Apple Color Emoji", "Noto Color Emoji"])
	# 웹은 시스템 글꼴을 못 쓰므로 Noto Color Emoji(OFL)를 함께 넣어 모든 기기에서 같은 이모지로
	if ResourceLoader.exists(EMOJI_PATH):
		var out: Array[Font] = [load(EMOJI_PATH)]
		if with_body:
			out.append(load("res://assets/fonts/GowunDodum-Regular.ttf"))   # Jua에 없는 기호(×, ←, ① 등)
		out.append(sys)
		out.append(emoji)
		return out
	return [emoji, sys]


static func title() -> Font:
	if _title == null:
		var f: FontFile = (load(TITLE_PATH) as FontFile).duplicate()
		f.fallbacks = _fallbacks(true)
		_title = f
	return _title


static func body() -> Font:
	if _body == null:
		var f: FontFile = (load("res://assets/fonts/GowunDodum-Regular.ttf") as FontFile).duplicate()
		f.fallbacks = _fallbacks()
		_body = f
	return _body
