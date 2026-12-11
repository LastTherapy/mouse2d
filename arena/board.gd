extends Control

signal inspected(mouse: Dictionary, selected: String)
signal destination_requested(position: Vector2)
signal selection_changed

const PAN_THRESHOLD := 5.0
const DIRECTIONS = {"right": 0.0, "down": PI / 2, "left": PI, "up": -PI / 2}
const LOOT = ["coins", "cheese", "boots", "belts", "armors", "caps", "bags"]
var art: Dictionary = {}
var terrain: Dictionary = {}
var visible_cells: Dictionary = {}
var snapshot: Dictionary = {}
var zoom := 28.0
var center := Vector2.ZERO
var selected := ""
var selected_ids: Array[String] = []
var orders: Dictionary = {}
var exit_cell = null
var left_pressed := false
var panning := false
var pan_start := Vector2.ZERO
var pan_previous := Vector2.ZERO

func _ready() -> void:
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for key in LOOT + ["wall", "mouse", "exit", "ball", "hatch", "teleport"]:
		art[key] = load("res://assets/%s.svg" % key)
	resized.connect(redraw_layers)

func items(key: String) -> Array:
	var value = snapshot.get(key)
	return value if value is Array else []

func cell(point: Array) -> Vector2:
	return Vector2(point[0], point[1])

func accept(data: Dictionary, reset: bool) -> void:
	if reset:
		terrain.clear()
		exit_cell = null
		selected = ""
		selected_ids.clear()
	snapshot = data
	var owned := {}
	for mouse in items("mice"):
		owned[mouse.id] = true
	selected_ids.assign(selected_ids.filter(func(id): return owned.has(id)))
	visible_cells.clear()
	for key in ["cells", "walls"]:
		for point in items(key):
			var p := cell(point)
			terrain[p] = key == "walls"
			visible_cells[p] = true
	if reset:
		fit()
	update_inspector()
	redraw_layers()

func fit() -> void:
	if terrain.is_empty():
		return
	var points := terrain.keys()
	var bounds := Rect2(points[0], Vector2.ZERO)
	for p in points:
		bounds = bounds.expand(p)
	center = bounds.get_center()
	zoom = clampf(minf(size.x / (bounds.size.x + 3), size.y / (bounds.size.y + 3)), 4, 56)
	redraw_layers()

func screen(p: Vector2) -> Vector2:
	return (p - center) * zoom + size / 2

func world(p: Vector2) -> Vector2:
	return (p - size / 2) / zoom + center

func redraw_layers() -> void:
	for layer in get_children():
		layer.queue_redraw()

func set_exit(position: Vector2) -> void:
	exit_cell = position
	redraw_layers()

func update_inspector() -> void:
	for mouse in items("mice") + items("enemy"):
		if mouse.id == selected:
			inspected.emit(mouse, selected)
			return
	inspected.emit({}, selected)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			pan(event.relative)
		elif left_pressed and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if panning or event.position.distance_to(pan_start) >= PAN_THRESHOLD:
				panning = true
				mouse_default_cursor_shape = Control.CURSOR_DRAG
				pan(event.position - pan_previous)
				pan_previous = event.position
		elif left_pressed:
			finish_pan()
		return
	if not event is InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			left_pressed = true
			pan_start = event.position
			pan_previous = event.position
		elif left_pressed:
			if not panning and event.position.distance_to(pan_start) < PAN_THRESHOLD:
				select_at(world(event.position).round(), event.shift_pressed)
			finish_pan()
	elif event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var anchor := world(event.position)
			zoom = clampf(zoom * (1.2 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2), 3, 100)
			center += anchor - world(event.position)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			destination_requested.emit(world(event.position).round())
	redraw_layers()

func pan(delta: Vector2) -> void:
	center -= delta / zoom
	redraw_layers()

func finish_pan() -> void:
	left_pressed = false
	panning = false
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func select_at(p: Vector2, toggle: bool) -> void:
	var mouse := at("mice", p)
	if not toggle:
		selected_ids.clear()
	if not mouse.is_empty():
		var id: String = mouse.id
		if selected_ids.has(id):
			selected_ids.erase(id)
		else:
			selected_ids.append(id)
		selected = selected_ids.back() if not selected_ids.is_empty() else ""
	elif not toggle:
		selected = at("enemy", p).get("id", "")
	update_inspector()
	selection_changed.emit()

func at(key: String, p: Vector2) -> Dictionary:
	for mouse in items(key):
		if cell(mouse.position) == p:
			return mouse
	return {}

func select_all() -> void:
	selected_ids.clear()
	for mouse in items("mice"):
		selected_ids.append(mouse.id)
	selected = selected_ids.front() if not selected_ids.is_empty() else ""
	update_inspector()
	selection_changed.emit()
	redraw_layers()
