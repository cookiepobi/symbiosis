class_name ModelCat
extends CatModel
## 웹 model-cat.js: Blender 리그 고양이 (assets/web/models/newcat3.glb, 아기: newcat3_kitten.glb)
## - 털색: 유전형(블랙·블루·초콜릿·라일락 × 단색/바이컬러)에 맞는 텍스처로 교체
## - 털색·얼굴·명암이 한 장에 구워진 텍스처라 조명을 다시 받지 않도록 unlit(MeshBasicMaterial)로 표시
## - 동작은 glb 안의 11개 Action을 활동에 맞춰 재생 (Godot은 이름 끝 _loop를 떼고 반복으로 가져옴)
## CatModel과 같은 tick/react/head 구조라 월드·교배 연출·썸네일이 그대로 씀

const ADULT_PATH := "res://assets/web/models/newcat3.glb"
const KITTEN_PATH := "res://assets/web/models/newcat3_kitten.glb"
const COAT_DIR := "res://assets/web/models/coats/"
## 모델 원본(m) → 게임 단위. 성묘 키 0.78m × 2.3 ≈ 1.8 (예전 고양이와 비슷한 크기)
const MODEL_SCALE := 2.3
const FADE := 0.25   # 동작 전환 시간(초)
## 게임 활동 → glb 동작 이름
const ACTIVITY_CLIP := {
	"idle": "idle", "watch": "idle", "explore": "idle", "alert": "idle",
	"rub": "idle", "greet": "idle", "pounce": "bouncy_walk",
	"groom": "groom", "nap": "loaf_doze", "hide": "loaf", "shelter": "loaf",
}
const ONCE := ["happy", "loaf_enter", "loaf_to_walk", "walk_to_loaf_left", "walk_to_loaf_right"]

static var _scenes := {}
static var _coats := {}

var anim: AnimationPlayer
var current := ""
var _clips := {}        # 동작 이름 → 실제 클립 이름 (매 프레임 has_animation 찾기를 피함)
var _happy_len := 0.0
var _pending_dt := 0.0  # 건너뛴 프레임의 시간


static func _scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = AssetPreload.get_resource(path)
	return _scenes[path]


## ?cat=classic 대신: 실행 인자 --classic-cat 이면 예전 코드 고양이
static func ready() -> bool:
	return not OS.get_cmdline_user_args().has("--classic-cat") and _scene(ADULT_PATH) != null


static func coat_name(cat: Dictionary) -> String:
	var ph: Dictionary = cat.get("ph", {})
	if not ph.has("base"):
		return ""
	return ph["base"] + ("_bicolor" if ph.get("bicolor", false) else "")


static func coat_texture(name: String) -> Texture2D:
	if not _coats.has(name):
		var path := COAT_DIR + "coat_" + name + ".jpg"
		_coats[name] = load(path) if ResourceLoader.exists(path) else null
		if _coats[name] == null:
			push_warning("털색 텍스처를 불러오지 못했어요: " + name)
	return _coats[name]


static func build_model(cat: Dictionary) -> ModelCat:
	var m := ModelCat.new()
	m._build_model(cat)
	return m


func _build_model(cat: Dictionary) -> void:
	cat_data = cat
	app = CatTextures.resolve(cat)
	baby = cat.get("personality") == null
	var kitten := _scene(KITTEN_PATH) if baby else null
	var use_kitten := kitten != null
	rig = ToonMat.group()
	add_child(rig)
	var body: Node3D = (kitten if use_kitten else _scene(ADULT_PATH)).instantiate()
	body.scale = Vector3.ONE * MODEL_SCALE
	Props.toonify(body, "basic")
	# 유전형에 맞는 털색으로 바꿈 (못 불러오면 glb 기본 라일락 바이컬러 그대로)
	var coat := coat_texture(coat_name(cat)) if coat_name(cat) != "" else null
	var height := 0.0
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		height = maxf(height, mi.get_aabb().end.y)
		for i in mi.mesh.get_surface_count():
			var mat: Material = mi.get_surface_override_material(i)
			if coat and mat is ShaderMaterial and mat.resource_name == "coat":
				mat.set_shader_parameter("use_map", true)
				mat.set_shader_parameter("map", coat)
	rig.add_child(body)
	# 의상 부착용 머리 기준점 (고양이 크기 비율에 맞춰)
	var h := height * MODEL_SCALE
	head = ToonMat.group(Vector3(0, h * 0.64, h * 0.15))
	rig.add_child(head)
	if cat.get("costume") != null:
		_add_costume(cat["costume"], 1.0)
	size_mul = 0.7 if app["special"] == "singapura" else 1.0
	# 아기 전용 모델이 있으면 원래 크기 그대로, 없으면 성묘를 줄여서
	rig.scale = Vector3.ONE * ((0.62 if baby and not use_kitten else 1.0) * size_mul)
	behavior = Behavior.of(cat.get("personality"))
	anim = body.find_child("AnimationPlayer", true, false)
	if anim:
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for n in ONCE:
			if anim.has_animation(_clip(n)):
				anim.get_animation(_clip(n)).loop_mode = Animation.LOOP_NONE
		for n in ACTIVITY_CLIP.values() + ONCE + ["idle", "walk"]:
			_clips[n] = _clip(n)
		_happy_len = anim.get_animation(_clips["happy"]).length if anim.has_animation(_clips["happy"]) else 0.0
		_play("idle")
		anim.advance(randf() * 3.0)   # 개체마다 시작 위치를 다르게 (모두 똑같이 움직이지 않게)


## Godot 가져오기는 '_loop'를 떼지만, 그대로 둔 파일도 받도록
func _clip(name: String) -> String:
	if anim == null or anim.has_animation(name):
		return name
	if anim.has_animation(name + "_loop"):
		return name + "_loop"
	return name


func _play(name: String, speed := 1.0) -> void:
	if anim == null:
		return
	var n: String = _clips[name] if _clips.has(name) else _clip(name)
	if n == current:
		anim.speed_scale = speed
		return
	if not anim.has_animation(n):
		n = _clips.get("idle", "idle")
		if not anim.has_animation(n):
			return
	anim.speed_scale = speed
	if current == n:
		return
	anim.play(n, FADE)
	current = n


func react(action: String) -> void:
	reaction = {"action": action, "start": Time.get_ticks_msec()}
	if anim and anim.has_animation(_clip("happy")):
		current = ""
		anim.stop()
		_play("happy")


func tick(t: float, activity := "idle", moving := false, dt := 1.0 / 60.0, animate := true) -> void:
	var elapsed: float = (Time.get_ticks_msec() - reaction["start"]) / 1000.0 if reaction != null else 99.0
	if elapsed >= _happy_len:
		if moving:
			_play("walk", 0.6 + behavior["speed"] * 0.25)
		else:
			_play(ACTIVITY_CLIP.get(activity, "idle"))
	# 월드가 걸을 때 몸을 흔드는데, 모델 동작에 이미 들어 있으므로 되돌림
	position.y = 0
	rotation.z = 0
	if anim == null:
		return
	_pending_dt += minf(0.1, dt)
	if animate:
		anim.advance(minf(0.5, _pending_dt))
		_pending_dt = 0.0
