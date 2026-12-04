class_name NoticeboardPan
extends Control
signal popular_pressed
var surface: Control
var image_scale := 1.0
var pointer := -2
var drag_start := Vector2.ZERO
var original := Vector2.ZERO
var moved := 0.0
const POPULAR := Rect2(907,625,300,345)

func setup(content: Control,k: float) -> void:
	clip_contents = true
	image_scale = k
	surface = content
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(surface)
	surface.size = Vector2(2048,1536)*k
	resized.connect(_initial_position)

func _initial_position() -> void:
	if surface == null: return
	surface.position = Vector2(size.x/2-POPULAR.get_center().x*image_scale,(size.y-surface.size.y)/2)
	_constrain()

func _constrain() -> void:
	for axis in 2:
		if surface.size[axis] <= size[axis]: surface.position[axis] = (size[axis]-surface.size[axis])/2
		else: surface.position[axis] = clampf(surface.position[axis],size[axis]-surface.size[axis],0)

func drag_by(delta: Vector2) -> void:
	surface.position += delta
	_constrain()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed: _begin(event.index,event.position)
		else: _end(event.index,event.position)
		accept_event()
	elif event is InputEventScreenDrag and pointer == event.index:
		_move(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed: _begin(-1,event.position)
		else: _end(-1,event.position)
		accept_event()
	elif event is InputEventMouseMotion and pointer == -1:
		_move(event.position)
		accept_event()

func _begin(id: int,at: Vector2) -> void:
	if pointer != -2: return
	pointer = id
	drag_start = at
	original = surface.position
	moved = 0

func _move(at: Vector2) -> void:
	moved = maxf(moved,at.distance_to(drag_start))
	surface.position = original+at-drag_start
	_constrain()

func _end(id: int,at: Vector2) -> void:
	if pointer != id: return
	pointer = -2
	if maxf(moved,at.distance_to(drag_start)) < 8 and POPULAR.has_point((at-surface.position)/image_scale):
		popular_pressed.emit()
