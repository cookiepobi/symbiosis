class_name WorldAmbient
extends Node3D
## Port of the deployed village's ambient.js. No gameplay state or collision changes.
const CHIMNEY := {"red_hip_cottage":Vector3(.46,2.17,-.87),"red_hip_cottage_2":Vector3(.46,2.17,-.87),"green_hip_cottage":Vector3(.42,2.13,-.89),"red_timber_cottage":Vector3(.73,2.41,-.6),"green_timber_cottage":Vector3(.71,2.39,-.64)}
const LIFE := 3.6
var grass: Array = []
var mushrooms: Array = []
var signs: Array = []
var vanes: Array = []
var wheels: Array = []
var blades: Array = []
var chimneys: Array = []
var scan := 0.0 # retained for older capture fixtures; discovery is event-driven
static var _shared_puff: Texture2D
var puff_texture: Texture2D

func _init() -> void:
	if _shared_puff != null:
		puff_texture = _shared_puff
		return
	var image := Image.create(128,128,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	for y in 128:
		for x in 128:
			var distance := Vector2(x-64,y-64).length()
			if distance > 59: continue
			var color := Color.WHITE.lerp(Color("e6e4ee"),clampf((y-77)/45.0,0,1))
			color.a = clampf(59-distance,0,1)
			image.set_pixel(x,y,color)
	puff_texture = ImageTexture.create_from_image(image)
	_shared_puff = puff_texture

func set_props(objects: Array) -> void:
	grass.clear(); mushrooms.clear(); signs.clear(); vanes.clear(); wheels.clear(); blades.clear()
	for i in objects.size():
		var object: Node3D = objects[i]
		var asset: String = object.get_meta("prop",{}).get("asset","")
		var phase := fmod(i*1.7,TAU)
		if asset == "tall_grass_clump": grass.append({"node":object,"phase":phase})
		if asset in ["mushroom_red","mushroom_brown_cluster"]:
			mushrooms.append({"node":object,"base":object.scale,"x":0.0,"v":0.0})
		if asset == "apple":
			object.rotation.x = (fposmod(sin(i*12.9898)*43758.5453,1)-.5)*.7
			object.rotation.z = (fposmod(sin(i*78.233)*12345.678,1)-.5)*.7
		for pair in [["swing",signs],["vane",vanes],["pinwheel",wheels],["blades",blades]]:
			var part := object.find_child(pair[0],true,false) as Node3D
			if part: pair[1].append({"node":part,"phase":phase,"speed":2.2+(i%5)*.35,"base":part.rotation})

func register_house(house: Node3D) -> void:
	var asset: String = house.get_meta("prop",{}).get("asset",str(house.name))
	if not CHIMNEY.has(asset) or house.has_meta("ambient_chimney"): return
	house.set_meta("ambient_chimney",true)
	var mouth := Node3D.new()
	mouth.position = CHIMNEY[asset]
	house.add_child(mouth)
	var puffs := []
	for i in 7:
		var sprite := Sprite3D.new()
		sprite.texture = puff_texture
		sprite.pixel_size = 1.0/128
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.shaded = false
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.modulate.a = 0
		add_child(sprite)
		puffs.append({"node":sprite,"age":fmod(i/7.0*LIFE+chimneys.size()*.37,LIFE),"dx":0.0,"dz":0.0})
	chimneys.append({"mouth":mouth,"puffs":puffs})

func _scan_houses(root: Node) -> void:
	# Compatibility helper for explicit audits; never walk the scene each frame.
	for child in root.get_children():
		if child == self: continue
		if child is Node3D and CHIMNEY.has(str(child.name)):
			register_house(child)
			continue
		_scan_houses(child)

func _prune_houses() -> void:
	var i := chimneys.size()-1
	while i >= 0:
		var mouth = chimneys[i]["mouth"]
		if not is_instance_valid(mouth) or mouth.is_queued_for_deletion() or not mouth.is_inside_tree():
			for puff in chimneys[i]["puffs"]: puff["node"].queue_free()
			chimneys.remove_at(i)
		i -= 1

func update(dt: float,t: float,player: Vector3) -> void:
	_prune_houses()
	for chimney in chimneys:
		if not is_instance_valid(chimney["mouth"]): continue
		var mouth: Vector3 = chimney["mouth"].global_position
		for puff in chimney["puffs"]:
			puff["age"] += dt
			if puff["age"] > LIFE:
				puff["age"] -= LIFE
				puff["dx"] = randf_range(-.15,.15); puff["dz"] = randf_range(-.15,.15)
			var k: float = puff["age"]/LIFE
			var sprite: Sprite3D = puff["node"]
			sprite.global_position = mouth+Vector3((.9+puff["dx"])*k,3*k,(-.4+puff["dz"])*k)
			var grow := .35+1.1*k if k < .8 else 1.23*(1-(k-.8)/.2*.6)
			sprite.scale = Vector3.ONE*grow
			sprite.modulate.a = .95*minf(1,k*8)*(1 if k < .8 else 1-(k-.8)/.2)
	for entry in grass:
		var rotation_value: Vector3 = entry["node"].rotation
		rotation_value.z = sin(t*1.7+entry["phase"])*.07
		rotation_value.x = sin(t*1.25+entry["phase"]*1.3)*.05
		entry["node"].rotation = rotation_value
	var steps := maxi(1,int(ceil(dt*120)))
	var sub_dt := dt/steps
	for entry in mushrooms:
		var node: Node3D = entry["node"]
		var near := 1.0 if Vector2(player.x-node.position.x,player.z-node.position.z).length_squared() < 1.4*1.4 else 0.0
		# A settled spring needs no integration or transform upload until proximity changes.
		if absf(entry["x"]-near) < .000001 and absf(entry["v"]) < .000001: continue
		# Keep exactly the same sub-step integrator for active springs.
		for i in steps:
			entry["v"] += (-60*(entry["x"]-near)-9*entry["v"])*sub_dt
			entry["x"] += entry["v"]*sub_dt
		node.scale = entry["base"]*Vector3(1+.16*entry["x"],1-.3*entry["x"],1+.16*entry["x"])
	for entry in signs: entry["node"].rotation.x = entry["base"].x+sin(t*1.6+entry["phase"])*.13
	for entry in vanes: entry["node"].rotation.y = entry["base"].y+sin(t*.35+entry["phase"])*.9+sin(t*1.3+entry["phase"]*2)*.12
	for entry in wheels: entry["node"].rotation.z += dt*entry["speed"]*(1+.35*sin(t*.6))
	for entry in blades: entry["node"].rotation.z -= dt*.7
