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
var pending_seat := {}
var tea_seat: Node3D
var tea_approaching := false

func pick_tea_chair(origin: Vector3, direction: Vector3) -> bool:
	if tea_seat == null or seated or seat_cooldown>0: return false
	var hit = AABB(Vector3(-.15,-.03,-.15),Vector3(.30,.62,.30)).intersects_ray(tea_seat.to_local(origin),tea_seat.global_transform.basis.inverse()*direction)
	if hit == null: return false
	world.stop_watching()
	world.cancel_journey()
	# Try the open sides too: the nearest free grid point can be trapped beside the table.
	for offset in [Vector3(0,0,-.65),Vector3(-.5,0,-.65),Vector3(.5,0,-.65),Vector3(-.9,0,-.85),Vector3(.9,0,-.85)]:
		var approach := tea_seat.to_global(offset)
		var free = Navigation.free_point(Vector2(approach.x,approach.z),world.colliders,WorldView.BOUNDS)
		if free != null and (world.player_xz().distance_to(free)<.5 or world.set_route(free)):
			pending_seat = {"bench":tea_seat,"slot":0,"point":free,"tea":true}
			break
	return true

func pick_bench(origin: Vector3, direction: Vector3) -> bool:
	if seated or seat_cooldown>0: return false
	var chosen: Node3D
	var nearest := INF
	var hit_local := Vector3.ZERO
	for bench in benches:
		# A slightly padded local box covers seat, arms and backrest.
		var local_origin := bench.to_local(origin)
		var local_direction := bench.global_transform.basis.inverse()*direction
		var hit = AABB(Vector3(-1.10,-.10,-.80),Vector3(2.20,1.70,1.65)).intersects_ray(local_origin,local_direction)
		if hit == null: continue
		var distance: float = origin.distance_to(bench.to_global(hit))
		if distance<nearest:
			nearest = distance
			chosen = bench
			hit_local = hit
	if chosen == null: return false
	world.stop_watching()
	world.cancel_journey()
	world.keys.clear()
	world.stick = Vector2.ZERO
	var slot := 0 if hit_local.x<0 else 1
	var approach := chosen.to_global(Vector3(-.35 if slot==0 else .35,0,1.4))
	var free = Navigation.free_point(Vector2(approach.x,approach.z),world.colliders,WorldView.BOUNDS)
	if free != null and world.set_route(free):
		pending_seat = {"bench":chosen,"slot":slot,"point":free}
	return true

func setup(owner_world: WorldView) -> void:
	world = owner_world
	game = GameState.current
	for object in world.prop_objects:
		if object.get_meta("prop",{}).get("asset","") == "grandma_tea_set":
			tea_seat = object.find_child("chair_guest",true,false)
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
	if seated:
		stand_up()
		return true
	_scan_action()
	if interaction.get("kind","") != "bench": return false
	if interaction["bench"] == tea_seat:
		_walk_to_tea_seat(tea_seat)
	else:
		_sit_on(interaction["bench"],interaction["slot"])
	return true

func _scan_action() -> void:
	var next := {"action":"일어나기","kind":"seat"} if seated else {}
	if not seated and seat_cooldown <= 0:
		var nearest := 1.9
		for bench in benches:
			var local := bench.to_local(world.player.position)
			var distance := Vector2(local.x,local.z).distance_to(Vector2(clampf(local.x,-.7,.7),.5))
			if distance < nearest:
				nearest = distance
				next = {"action":"의자 앉기","kind":"bench","bench":bench,"slot":0 if local.x<0 else 1}
		if tea_seat != null and not tea_approaching:
			var front := tea_seat.to_global(Vector3(0,0,-.2))
			if Vector2(front.x,front.z).distance_to(world.player_xz())<4.0:
				next = {"action":"의자 앉기","kind":"bench","bench":tea_seat,"slot":0}
	if next == interaction: return
	interaction = next
	world._hook("on_activity",[interaction])

func try_sit(at: Vector2) -> bool:
	if seated or seat_cooldown>0: return false
	for bench in benches:
		var local := bench.to_local(Vector3(at.x,bench.position.y,at.y))
		if absf(local.x)>1.08 or absf(local.z)>.82: continue
		_sit_on(bench,0 if local.x<0 else 1)
		return true
	return false

func _sit_on(bench: Node3D, slot: int) -> void:
	world._hook("on_sound",["sit"])
	seated = bench
	seat_slot = slot
	world.cancel_journey()
	world.keys.clear()
	world.stick = Vector2.ZERO
	world.player.position = seat_position(seat_slot)
	world.player.rotation.y = bench.global_rotation.y
	update_seated(0)
	_scan_action()

func seat_position(slot: int) -> Vector3:
	if seated == tea_seat: return seated.to_global(Vector3(0,.14,0))
	return seated.to_global(Vector3(-.35 if slot == 0 else .35,.42,.02))

func stand_up() -> void:
	world._hook("on_sound",["stand"])
	if not seated: return
	var exit_point := seated.to_global(Vector3(0,0,-.45) if seated == tea_seat else Vector3(-.35 if seat_slot == 0 else .35,0,.95))
	if seated != tea_seat and followers.size() == 1 and world.cat_objs.has(followers[0]):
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
	if not pending_seat.is_empty():
		var bench: Node3D = pending_seat["bench"]
		if not is_instance_valid(bench): pending_seat = {}
		elif world.player_xz().distance_to(pending_seat["point"])<(.12 if pending_seat.get("tea",false) else .5):
			pending_seat = {}
			_scan_action()
		elif world.target == null and world.waypoints.is_empty(): pending_seat = {}
	_scan_action()
	if trail.is_empty() or trail[0].distance_to(world.player.position)>.12:
		trail.push_front(world.player.position)
		if trail.size()>600: trail.pop_back()
	followers.assign(followers.filter(func(id): return game.mine.has(id) and world.cat_objs.has(id)))
	for i in followers.size():
		var id: String = followers[i]
		var object: Dictionary = world.cat_objs[id]
		if seated and seated != tea_seat and followers.size() == 1:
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
		if world.cat_objs[id]["holder"].position.distance_to(goal)<.6:
			world.cat_objs[id]["root"].walk_speed_scale = 1.0
			returning.erase(id)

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
		var pace := WorldView.PLAYER_SPEED+clampf(direction.length()-.5,0,2.0)*.5
		var point := start.move_toward(end,dt*pace)
		if Navigation.segment_clear(start,point,world.colliders,.3) and world.cat_body_clear(point,id):
			holder.position = Vector3(point.x,world.T(point.x,point.y),point.y)
			holder.rotation.y = lerp_angle(holder.rotation.y,atan2(direction.x,direction.y),minf(1,dt*10))
	var actual_speed := Vector2(holder.position.x,holder.position.z).distance_to(start)/maxf(dt,.001)
	moving = actual_speed>.05
	object["root"].walk_speed_scale = clampf(actual_speed/WorldView.PLAYER_SPEED*1.8,1.0,2.4) if moving else 1.0
	object["root"].tick(time,"idle",moving,dt)

func _open_seated_menu(chair: Node3D) -> void:
	await get_tree().create_timer(.4).timeout
	if seated == chair: world._hook("on_matchmaker_seated",[])

func _walk_to_tea_seat(chair: Node3D) -> void:
	tea_approaching = true
	world.cancel_journey()
	var front := chair.to_global(Vector3(0,0,-.20))
	front.y = world.T(front.x,front.z)
	var direction := front-world.player.position
	world.player.rotation.y = atan2(direction.x,direction.z)
	var approach := create_tween()
	approach.tween_property(world.player,"position",front,.35)
	await approach.finished
	_sit_on(chair,0)
	tea_approaching = false
	_open_seated_menu(chair)

