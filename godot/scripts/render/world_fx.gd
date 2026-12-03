class_name WorldFx
extends Node3D
## 월드 이펙트 (컨셉 시트 04·09·10·12 참고)
## - 땅을 누르면: 퍼지는 금색 물결 고리
## - 장소로 이동 중: 목적지 위 초록 발자국 핀(통통 튀며) + 바닥 금색 빛 고리 + 집사→목적지 노란 점선
## - 돌보는 고양이: 발밑 금색 고리 + 머리 위 느낌표 선(잠깐)

const HALO: Texture2D = preload("res://assets/ui/reference/fx-halo.svg")
const HALO_SHADER: Shader = preload("res://shaders/ground_halo.gdshader")
const TRAIL_ART: Texture2D = preload("res://assets/ui/reference/fx-trail.svg")
var world  # WorldView
var pin: Sprite3D
var dest_ring: MeshInstance3D
var dest_glow: MeshInstance3D
var dest_pos = null
var trail: Array = []          # [{node, p: Vector2}]
var cat_ring: MeshInstance3D
var cat_mark: Sprite3D
var cat_id = null
var cat_mark_until := 0.0
var t := 0.0


func setup(w) -> WorldFx:
	world = w
	pin = _sprite("pin_paw", 0.012)
	pin.visible = false
	add_child(pin)
	dest_ring = halo_mesh(1.4,0.85)
	dest_ring.visible = false
	add_child(dest_ring)
	dest_glow = _ring_mesh(0.2, 1.35, Color("#ffe9a6"), 0.28)
	dest_glow.visible = false
	add_child(dest_glow)
	cat_ring = halo_mesh(0.96,0.85)
	cat_ring.visible = false
	add_child(cat_ring)
	cat_mark = _sprite("attention", 0.0095)
	cat_mark.visible = false
	add_child(cat_mark)
	return self


static func _tex(name: String) -> Texture2D:
	var p := "res://assets/ui/icons/%s.svg" % name
	return load(p) if ResourceLoader.exists(p) else null


func _sprite(icon: String, px: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = _tex(icon)
	s.pixel_size = px
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.render_priority = 10
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return s


func _ring_mesh(inner: float, outer: float, color: Color, opacity: float) -> MeshInstance3D:
	var mat := ToonMat.basic(color, {"transparent": true, "opacity": opacity, "double_sided": true})
	var mi := ToonMat.mesh_node(ThreeGeo.ring(inner, outer, 36), mat, Vector3.ZERO, Vector3.ONE, Vector3(-PI / 2, 0, 0))
	return mi


func _ground(p: Vector2, lift := 0.08) -> Vector3:
	return Vector3(p.x, world.T(p.x, p.y) + lift, p.y)


## 땅을 눌렀을 때: 금색 고리가 퍼지며 사라짐
func click_ripple(p: Vector2) -> void:
	for i in 2:
		var r := _ring_mesh(0.18, 0.32, Color("#ffffff") if i == 0 else Color("#f6c445"), 0.9)
		r.position = _ground(p, 0.09 + i * 0.01)
		r.scale = Vector3.ONE * 0.6
		add_child(r)
		var mat: ShaderMaterial = r.material_override
		var tw := create_tween()
		tw.tween_interval(i * 0.08)
		tw.tween_property(r, "scale", Vector3.ONE * (2.6 if i == 0 else 3.4), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(func(v): mat.set_shader_parameter("opacity", v), 0.9, 0.0, 0.55)
		tw.tween_callback(r.queue_free)


## 목적지 표시 + 점선 (route: 집사 위치부터 목적지까지의 꺾은 점들)
func set_journey(route: Array, end) -> void:
	clear_journey()
	if end == null:
		return
	dest_pos = end
	pin.visible = true
	dest_ring.visible = true
	dest_glow.visible = true
	dest_ring.position = _ground(end, 0.09)
	dest_glow.position = _ground(end, 0.085)
	# 노란 점선: 0.75 간격 작은 원판
	var prev: Vector2 = world.player_xz()
	var carry := 0.4
	for q in route:
		var a: Vector2 = prev
		var b: Vector2 = q
		var len := a.distance_to(b)
		var d := carry
		while d < len:
			var p := a.lerp(b, d / len)
			var dot := decal(TRAIL_ART,0.43,0.85)
			dot.position = _ground(p,0.085)
			dot.rotation.z = 0.15 if trail.size()%2 else -0.15
			add_child(dot)
			trail.append({"node":dot,"p":p,"phase":trail.size()*0.45})
			d += 1.25
		carry = d - len
		prev = b


func clear_journey() -> void:
	dest_pos = null
	pin.visible = false
	dest_ring.visible = false
	dest_glow.visible = false
	for tdot in trail:
		if is_instance_valid(tdot["node"]):
			tdot["node"].queue_free()
	trail = []


## 도착: 금색 고리가 크게 한 번 퍼짐
func arrive_burst(p: Vector2) -> void:
	for i in 3:
		var r := _ring_mesh(0.7, 0.95, Color("#f6c445") if i != 1 else Color("#ffffff"), 0.85)
		r.position = _ground(p, 0.09 + i * 0.005)
		add_child(r)
		var mat: ShaderMaterial = r.material_override
		var tw := create_tween()
		tw.tween_interval(i * 0.1)
		tw.tween_property(r, "scale", Vector3.ONE * (2.4 + i * 0.4), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(func(v): mat.set_shader_parameter("opacity", v), 0.85, 0.0, 0.7)
		tw.tween_callback(r.queue_free)


## 돌보는 고양이 표시 (null이면 끔). mark=true면 머리 위 느낌표 선을 잠깐
func focus_cat(id, mark := true) -> void:
	cat_id = id
	cat_ring.visible = id != null
	if id != null and mark:
		cat_mark_until = t + 1.6
	cat_mark.visible = false


func _process(delta: float) -> void:
	t += delta
	if dest_pos != null:
		var base: Vector3 = _ground(dest_pos, 0.0)
		pin.position = base + Vector3(0, 2.1 + sin(t * 4.0) * 0.18, 0)
		var s := 1.0 + sin(t * 3.0) * 0.08
		animate_halo(dest_ring,t)
		dest_glow.scale = Vector3(1, 1, 1) * (1.0 + sin(t * 3.0 + 1.0) * 0.06)
		for mark in trail:
			if is_instance_valid(mark["node"]):
				var material: ShaderMaterial = mark["node"].material_override
				material.set_shader_parameter("opacity",0.62+0.22*sin(t*2.8-mark["phase"]))
		# 지나간 점은 지움
		var pp: Vector2 = world.player_xz()
		while not trail.is_empty() and pp.distance_to(trail[0]["p"]) < 0.9:
			var d0 = trail.pop_front()
			if is_instance_valid(d0["node"]):
				d0["node"].queue_free()
	if cat_id != null:
		var o = world.cat_objs.get(cat_id)
		if o == null:
			focus_cat(null)
		else:
			var hp: Vector3 = o["holder"].global_position
			cat_ring.position = Vector3(hp.x, hp.y + 0.14, hp.z)
			var s2 := 1.0 + sin(t * 4.0) * 0.07
			animate_halo(cat_ring,t)
			cat_mark.visible = t < cat_mark_until
			if cat_mark.visible:
				var k := clampf((cat_mark_until - t) / 1.6, 0.0, 1.0)
				cat_mark.position = hp + Vector3(0, 2.0 + (1.0 - k) * 0.25, 0)
				cat_mark.modulate.a = minf(1.0, k * 2.5)


static func decal(texture: Texture2D, width: float, opacity: float) -> MeshInstance3D:
	var material := ToonMat.basic(Color.WHITE,{"transparent":true,"opacity":opacity,"double_sided":true,"map":texture,"view_bias":0.012})
	var result := ToonMat.mesh_node(ThreeGeo.plane(width,width),material,Vector3.ZERO,Vector3.ONE,Vector3(-PI/2,0,0))
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return result

static func halo_mesh(radius: float, opacity := 0.8) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = HALO_SHADER
	material.set_shader_parameter("opacity",opacity)
	var mesh := ToonMat.mesh_node(ThreeGeo.plane(radius*2.45,radius*2.45),material,Vector3.ZERO,Vector3.ONE,Vector3(-PI/2,0,0))
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

static func animate_halo(mesh: MeshInstance3D,clock: float) -> void:
	mesh.scale = Vector3.ONE
	(mesh.material_override as ShaderMaterial).set_shader_parameter("clock",clock)
