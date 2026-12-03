class_name WorldActivities
extends Node3D
## Walking companions and bench seating. Resource props remain decorative.
var world: WorldView
var game: GameState
var followers: Array[String] = []
var returning := {}
var benches: Array[Node3D] = []
var interaction := {}
var trail: Array[Vector3] = []
var routes := {}
var seated: Node3D
var seat_slot := 0
var seat_cooldown := 0.0

func setup(owner_world: WorldView) -> void:
	world = owner_world
	game = GameState.current
	for object in world.prop_objects:
		if object.get_meta("prop",{}).get("asset","") == "wood_slat_bench": benches.append(object)

func toggle_follow(id: String) -> bool:
	world._hook("on_sound",["follow"])
	if not game.mine.has(id) or not world.cat_objs.has(id): return false
	if followers.has(id):
		followers.erase(id)
		returning[id] = true
		return false
	followers.append(id)
	returning.erase(id)
	if trail.is_empty(): trail.append(world.player.position)
	return true

func interact() -> bool:
	if not seated: return false
	stand_up()
	return true

func _scan_action() -> void:
	interaction = {"action":"일어나기","kind":"seat"} if seated else {}
	world._hook("on_activity",[interaction])

func try_sit(at: Vector2) -> bool:
	if seated or seat_cooldown>0: return false
	for bench in benches:
		var local := bench.to_local(Vector3(at.x,bench.position.y,at.y))
		if absf(local.x)>.94 or absf(local.z)>.65: continue
		world._hook("on_sound",["sit"])
		seated = bench
		seat_slot = 0 if local.x<0 else 1
		world.cancel_journey()
		world.keys.clear()
		world.stick = Vector2.ZERO
		world.player.position = seat_position(seat_slot)
		world.player.rotation.y = bench.rotation.y
		_scan_action()
		return true
	return false

func seat_position(slot: int) -> Vector3:
	return seated.to_global(Vector3(-.35 if slot == 0 else .35,.42,.02))

func stand_up() -> void:
	world._hook("on_sound",["stand"])
	if not seated: return
	var exit_point := seated.to_global(Vector3(-.35 if seat_slot == 0 else .35,0,.95))
	if followers.size() == 1 and world.cat_objs.has(followers[0]):
		var cat_exit := seated.to_global(Vector3(.35 if seat_slot == 0 else -.35,0,1.25))
		var cat_free = Navigation.free_point(Vector2(cat_exit.x,cat_exit.z),world.colliders,WorldView.BOUNDS)
		if cat_free != null: world.cat_objs[followers[0]]["holder"].position = Vector3(cat_free.x,world.T(cat_free.x,cat_free.y),cat_free.y)
	var free = Navigation.free_point(Vector2(exit_point.x,exit_point.z),world.colliders,WorldView.BOUNDS)
	if free != null: world.player.position = Vector3(free.x,world.T(free.x,free.y),free.y)
	if world.player is HumanModel: world.player.leave_seat()
	seated = null
	seat_cooldown = 1.0
	trail.clear()
	_scan_action()

func update_seated(_dt: float) -> void:
	world.player.position = seat_position(seat_slot)
	if world.player is HumanModel: world.player.sit_at(seat_position(seat_slot))


func update(dt: float,time: float) -> void:
	seat_cooldown = maxf(0,seat_cooldown-dt)
	if trail.is_empty() or trail[0].distance_to(world.player.position)>.12:
		trail.push_front(world.player.position)
		if trail.size()>600: trail.pop_back()
	followers.assign(followers.filter(func(id): return game.mine.has(id) and world.cat_objs.has(id)))
	for i in followers.size():
		var id: String = followers[i]
		var object: Dictionary = world.cat_objs[id]
		if seated and followers.size() == 1:
			object["holder"].position = seat_position(1-seat_slot)+Vector3(0,.025,0)
			var toward: Vector3 = world.player.position-object["holder"].position
			object["holder"].rotation.y = atan2(toward.x,toward.z)
			object["root"].reaction = null
			object["root"].tick(time,"hide",false,dt)
			continue
		var goal := _trail_point((i+1)*1.4)
		if seated: goal = seated.to_global(Vector3(0,0,1.4+i*.7))
		_move_cat(id,goal,dt,time)
	for id in returning.keys():
		if not world.cat_objs.has(id): returning.erase(id); continue
		var gate: Vector2 = world.pens["mine"]["gate"]
		var goal := Vector3(gate.x,world.T(gate.x,gate.y-1.8),gate.y-1.8)
		_move_cat(id,goal,dt,time)
		if world.cat_objs[id]["holder"].position.distance_to(goal)<.6: returning.erase(id)

func _trail_point(distance: float) -> Vector3:
	for i in range(1,trail.size()):
		var length := trail[i-1].distance_to(trail[i])
		if length>=distance: return trail[i-1].lerp(trail[i],distance/maxf(length,.001))
		distance -= length
	return trail.back()-Vector3(sin(world.player.rotation.y),0,cos(world.player.rotation.y))*distance

func _move_cat(id: String,goal: Vector3,dt: float,time: float) -> void:
	var object: Dictionary = world.cat_objs[id]
	var holder: Node3D = object["holder"]
	var start := Vector2(holder.position.x,holder.position.z)
	# Pen AI can rest cats inside the navigation padding of a prop. A* frees
	# its start internally; apply that same correction to the actual holder.
	if not Navigation.segment_clear(start,start,world.colliders,.3):
		var free = Navigation.free_point(start,world.colliders,WorldView.BOUNDS)
		if free != null:
			start = free
			holder.position = Vector3(start.x,world.T(start.x,start.y),start.y)
	var end := Vector2(goal.x,goal.z)
	if not Navigation.segment_clear(start,end,world.colliders,.3):
		var route: Dictionary = routes.get(id,{"at":-100.0,"points":[]})
		if time-route["at"]>1.2:
			route = {"at":time,"points":Navigation.find_path(start,end,world.colliders,WorldView.BOUNDS)}
			routes[id] = route
		while not route["points"].is_empty() and start.distance_to(route["points"][0])<.2: route["points"].pop_front()
		if not route["points"].is_empty(): end = route["points"][0]
		else: end = start
	var direction := end-start
	var moving := direction.length()>.16
	if moving:
		var point := start.move_toward(end,dt*4.5)
		if Navigation.segment_clear(start,point,world.colliders,.3):
			holder.position = Vector3(point.x,world.T(point.x,point.y),point.y)
			holder.rotation.y = lerp_angle(holder.rotation.y,atan2(direction.x,direction.y),minf(1,dt*10))
	object["root"].tick(time,"idle",moving,dt)
