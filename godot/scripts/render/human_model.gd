class_name HumanModel
extends Node3D
## 웹 model-human.js + npc-models.js: Blender 사람 캐릭터.
## - 집사(main_human_garden.glb): Idle·Walk·Wave(+눈웃음) 클립을 상황에 맞게 섞어 재생 (계단 동작은 꺼 둠)
## - 이웃(npcs/glb/*.glb): 게임을 열 때마다 7명 중에서 이웃 수만큼 무작위로, 겹치지 않게. Idle 반복,
##   이웃 고양이 목록을 열 때 greet() → 집사 쪽을 보고 Wave + 웃는 얼굴, 끝나면 Idle·원래 방향으로
## - 예전 이웃(neighbor_npc.glb)은 NPC 모델이 모자랄 때 앞치마 색만 바꿔서
## world_view의 예전 아바타와 같은 meta(inner/legs/arms/head)를 갖춰서 나머지 코드는 그대로 동작

const DIR := "res://assets/web/models/characters/"
const MAIN_PATH := DIR + "main_human_garden.glb"
const NPC_PATH := DIR + "neighbor_npc.glb"
const NPC_DIR := DIR + "npcs/"
const MAIN_SMILE := DIR + "main_human_wave_smile.png"
## 모델 키 2.0m → 게임 단위 약 2.4 (예전 코드 아바타 키와 비슷)
const HUMAN_SCALE := 1.2
const WALK_SPEED := 0.946 * HUMAN_SCALE   # Walk 한 바퀴에 실제로 나아가는 속도 (player_metrics.json)
const MAX_RATE := 2.2                     # 게임 이동이 더 빨라도 이 이상 빨리 재생하지 않음
const FADE := 0.18
## 예전 이웃(Walk만 있는 모델): 서 있을 때 Walk의 지나가기 순간에서 멈춤
const GROUND_SPEED := 0.6 * HUMAN_SCALE
const MAX_WALK_RATE := 1.8
const STAND_TIME := 0.2
## 이웃 NPC
const BASE_HEIGHT := 2.4     # 평균 키(게임 단위). 집사 키와 같음
const HEIGHT_SPREAD := 2.0   # 1 = 모델 원래 키 차이 그대로, 2 = 차이를 두 배로, 0 = 모두 같은 키
const FACE_MATERIAL := "Body_baked_0"
const TURN_SPEED := 8.0

static var _chosen: Array = []   # 이번 판에 쓸 NPC (manifest 항목 + 키)
static var _chosen_count := -1

var kind := "main"       # main | npc | legacy
var anim: AnimationPlayer
var model: Node3D
var face: ShaderMaterial
var neutral: Texture2D
var smile: Texture2D
var cur := ""
var waving := false
var want_wave := 0.0
var moving_state := false
var speed := 0.0
var last := Vector3.ZERO
var has_last := false
var base_yaw = null
var target_yaw = null
var npc_info := {}
var _pending_dt := 0.0   # 화면 밖이라 건너뛴 시간


static func ready(k := "main") -> bool:
	return ResourceLoader.exists(MAIN_PATH if k == "main" else NPC_PATH)


func _setup_common(scene_path: String, scale: float, y := 0.0) -> bool:
	if not ResourceLoader.exists(scene_path):
		return false
	var scene = AssetPreload.get_resource(scene_path)
	if not scene is PackedScene:
		return false
	var inner := Node3D.new()
	add_child(inner)
	model = scene.instantiate()
	model.scale = Vector3.ONE * scale
	model.position.y = y
	inner.add_child(model)
	Props.toonify(model, "smooth")   # MeshStandardMaterial처럼 매끈한 조명 (웹은 glTF 재질 그대로)
	anim = model.find_child("AnimationPlayer", true, false)
	if anim:
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var dummy := func() -> Node3D: return Node3D.new()
	set_meta("inner", inner)
	set_meta("legs", [dummy.call(), dummy.call()])
	set_meta("arms", [dummy.call(), dummy.call()])
	set_meta("head", dummy.call())
	set_meta("human", self)
	return true


func _find_material(name: String) -> ShaderMaterial:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.get_surface_override_material(i)
			if m is ShaderMaterial and m.resource_name == name:
				return m
	return null


func _set_loop(name: String, loop: bool) -> void:
	if anim and anim.has_animation(name):
		anim.get_animation(name).loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE


func _to(name: String, speed_scale := 1.0) -> void:
	if anim == null or not anim.has_animation(name) or name == cur:
		return
	anim.play(name, FADE, speed_scale)
	cur = name


func _set_face(on: bool) -> void:
	if face == null or smile == null:
		return
	face.set_shader_parameter("map", smile if on else neutral)


## 집사 (main)
static func build_main() -> HumanModel:
	var h := HumanModel.new()
	h.kind = "main"
	if not h._setup_common(MAIN_PATH, HUMAN_SCALE):
		h.free()
		return null
	for n in ["Idle", "Walk", "StairsUp", "StairsDown"]:
		h._set_loop(n, true)
	h._set_loop("Wave", false)
	# 인사 눈웃음: GLB 재질 extras.waveSmileTexture에 구운 텍스처
	h.face = h._find_material(FACE_MATERIAL)
	if h.face and ResourceLoader.exists(MAIN_SMILE):
		h.neutral = h.face.get_shader_parameter("map")
		h.smile = load(MAIN_SMILE)
	h._to("Idle")
	h.anim.advance(0)
	h.anim.animation_finished.connect(h._on_finished)
	return h


## 예전 이웃 캐릭터 (neighbor_npc.glb). apron: 1~8 앞치마 색
static func build_legacy_npc(apron: int) -> HumanModel:
	var h := HumanModel.new()
	h.kind = "legacy"
	if not h._setup_common(NPC_PATH, HUMAN_SCALE):
		h.free()
		return null
	var mat := h._find_material("pinafore_mustard")
	var tex_path := DIR + "aprons/apron_%d.jpg" % apron
	if mat and ResourceLoader.exists(tex_path):
		mat.set_shader_parameter("map", load(tex_path))
	if h.anim:
		var clip := "Walk" if h.anim.has_animation("Walk") else (h.anim.get_animation_list()[0] if not h.anim.get_animation_list().is_empty() else "")
		if clip != "":
			h._set_loop(clip, true)
			h.anim.play(clip)
			h.anim.seek(STAND_TIME, true)
			h.anim.pause()
			h.cur = clip
	return h


## count명을 겹치지 않게 무작위로 고름 (웹 preloadNpcModels)
static func choose_npcs(count: int) -> void:
	if _chosen_count == count:   # 미리 불러오기 때 이미 고름 (같은 판에서 다시 고르지 않음)
		return
	_chosen_count = count
	_chosen = []
	var path := NPC_DIR + "manifest.json"
	if not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return
	var chars: Array = data.get("characters", [])
	if chars.is_empty():
		return
	var mean := 0.0
	for c in chars:
		mean += c["height"]
	mean /= chars.size()
	var picks := chars.duplicate()
	picks.shuffle()
	for c in picks.slice(0, mini(count, picks.size())):
		if not ResourceLoader.exists(NPC_DIR + c["glb"]):
			continue
		var info: Dictionary = c.duplicate(true)
		info["gameHeight"] = BASE_HEIGHT * (1 + HEIGHT_SPREAD * (c["height"] / mean - 1))
		info["gameScale"] = info["gameHeight"] / c["height"]
		_chosen.append(info)
	print("이번 판 이웃 NPC: ", ", ".join(_chosen.map(func(c): return "%s (키 %.2f)" % [c["name"], c["gameHeight"]])))


static func chosen_paths() -> Array:
	return _chosen.map(func(c): return NPC_DIR + c["glb"])


## i번째 이웃 캐릭터. 준비 안 됐으면 null
static func build_npc(i: int) -> HumanModel:
	if i >= _chosen.size():
		return null
	var c: Dictionary = _chosen[i]
	var h := HumanModel.new()
	h.kind = "npc"
	h.npc_info = c
	var ground_y: float = c.get("origin", {}).get("groundY", 0.0)
	if not h._setup_common(NPC_DIR + c["glb"], c["gameScale"], -ground_y * c["gameScale"]):
		h.free()
		return null
	h.face = h._find_material(FACE_MATERIAL)
	var smile_path := ""
	for t in c.get("face", {}).get("textures", []):
		if t.get("state") == "smile" and t.has("path"):
			smile_path = NPC_DIR + t["path"]
	if h.face and smile_path != "" and ResourceLoader.exists(smile_path):
		h.neutral = h.face.get_shader_parameter("map")
		h.smile = load(smile_path)
	h._set_loop("Idle", true)
	h._set_loop("Wave", false)
	if h.anim and h.anim.has_animation("Idle"):
		h.anim.play("Idle")
		h.cur = "Idle"
		h.anim.seek(randf() * h.anim.get_animation("Idle").length, true)   # 이웃마다 숨쉬는 박자를 다르게
		h.anim.animation_finished.connect(h._on_finished)
	h.set_meta("npcModel", c["id"])
	return h


func _on_finished(name: StringName) -> void:
	if name != "Wave":
		return
	waving = false
	_set_face(false)
	cur = ""
	_to("Idle")
	if kind == "npc":
		target_yaw = base_yaw   # 원래 보던 방향으로


## 매 프레임: 집사는 실제 이동 속도로 걷기/서기/인사를, 이웃은 Idle·인사·돌아보기
## animate=false: 화면 밖이면 뼈대 갱신을 건너뛰고 시간만 모아 둠 (이웃만 씀)
func update(dt: float, is_moving := false, animate := true) -> void:
	if anim == null:
		return
	if kind == "npc":
		if target_yaw != null:   # 가장 짧은 쪽으로 돌기
			var d: float = target_yaw - rotation.y
			d = atan2(sin(d), cos(d))
			rotation.y += d * (1 - exp(-dt * TURN_SPEED))
			if absf(d) < 0.01:
				rotation.y = target_yaw
				if not waving:
					target_yaw = null
		_pending_dt += dt
		if animate or waving:
			anim.advance(minf(0.5, _pending_dt))
			_pending_dt = 0.0
		return
	var moved := Vector2(position.x - last.x, position.z - last.z).length() if has_last else 0.0
	last = position
	has_last = true
	if dt > 0:
		speed = lerpf(speed, moved / dt, 0.3)
	var going := is_moving and speed > 0.2
	if kind == "legacy":
		if going and not moving_state:
			anim.play()
		if not going and moving_state:
			anim.pause()
			anim.seek(STAND_TIME, true)
		moving_state = going
		anim.speed_scale = clampf(speed / GROUND_SPEED, 1, MAX_WALK_RATE)
		if going:
			anim.advance(dt)
		return
	if going and waving:          # 걷기 시작하면 인사 취소
		waving = false
		_set_face(false)
	if want_wave > 0:
		want_wave -= dt
		if not going:
			want_wave = 0
			waving = true
			_set_face(true)
			cur = ""
			_to("Wave")
	if not waving:
		_to("Walk" if going else "Idle")
	anim.speed_scale = clampf(speed / WALK_SPEED, 1, MAX_RATE) if cur == "Walk" else 1.0
	anim.advance(dt)


## 집사: 오른손 인사 한 번 + 눈웃음. 아직 걷는 중이면 멈추자마자(2초 안) 인사
func wave() -> void:
	if kind != "main" or anim == null or not anim.has_animation("Wave") or waving:
		return
	want_wave = 2.0


## 이웃: towards = 바라볼 위치(집사). 인사 중이면 다시 시작하지 않음
func greet(towards = null) -> void:
	if kind != "npc":
		return
	if base_yaw == null:
		base_yaw = rotation.y
	if towards is Vector3:
		target_yaw = atan2(towards.x - position.x, towards.z - position.z)
	if anim == null or not anim.has_animation("Wave") or waving:
		return
	waving = true
	_set_face(true)
	cur = ""
	anim.play("Wave", 0.2)
	cur = "Wave"


var seat_skeleton: Skeleton3D
var seat_pose_active := false

## Runtime sitting pose; the original mesh and animation resources stay intact.
func sit_at(surface: Vector3) -> void:
	if not anim: return
	if not seat_pose_active:
		anim.play("Idle")
		anim.seek(.2,true)
		anim.pause()
		cur = ""
		get_meta("inner").position.y = 0
		seat_skeleton = model.find_children("*","Skeleton3D",true,false)[0]
		var skeleton := seat_skeleton
		for side in ["L","R"]:
			var upper := skeleton.find_bone("UpperLeg."+side)
			var lower := skeleton.find_bone("LowerLeg."+side)
			var parent := skeleton.get_bone_parent(upper)
			var old_upper := skeleton.get_bone_global_rest(upper).basis
			var bent := Basis(Vector3.RIGHT,-PI/2)*old_upper
			var parent_basis := skeleton.get_bone_global_pose(parent).basis
			skeleton.set_bone_pose_rotation(upper,(parent_basis.inverse()*bent).get_rotation_quaternion())
			skeleton.set_bone_pose_rotation(lower,(bent.inverse()*skeleton.get_bone_global_rest(lower).basis).get_rotation_quaternion())
		skeleton.force_update_all_bone_transforms()
		seat_pose_active = true
	var skeleton := seat_skeleton
	var hips := skeleton.find_bone("Hips")
	var pelvis := skeleton.to_global(skeleton.get_bone_global_pose(hips).origin)
	global_position += surface+Vector3(0,.12,0)-pelvis

func leave_seat() -> void:
	seat_pose_active = false
	if not anim: return
	var skeleton: Skeleton3D = model.find_children("*","Skeleton3D",true,false)[0]
	skeleton.reset_bone_poses()
	cur = ""
	_to("Idle")
	anim.advance(0)
