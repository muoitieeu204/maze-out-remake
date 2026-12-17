class_name Board
extends Control

signal arrow_cleared(remaining_count: int)
signal arrow_blocked()
signal board_cleared()

const ARROW_SCENE := preload("res://scenes/Arrow.tscn")

var grid_width: int = 5
var grid_height: int = 5
var cell_size: float = 64.0
var grid_origin: Vector2 = Vector2.ZERO
var grid_map: Dictionary = {}
var active_arrows: Array[ArrowNode] = []
var input_locked: bool = false

@onready var arrows_container: Node2D = $ArrowsContainer


func _ready() -> void:
	resized.connect(_on_resized)


func load_level(level_data: Dictionary) -> void:
	_clear_board()
	grid_width = maxi(1, int(level_data.get("grid_width", 5)))
	grid_height = maxi(1, int(level_data.get("grid_height", 5)))
	input_locked = false
	_recompute_layout()

	var raw_arrows: Variant = level_data.get("arrows", [])
	if raw_arrows is Array:
		for i: int in raw_arrows.size():
			var arrow_dict: Dictionary = raw_arrows[i]
			var cells := LevelLoader.get_arrow_cells(arrow_dict)
			if cells.is_empty():
				continue
			var dir := LevelLoader.get_arrow_direction(arrow_dict, cells)
			var arrow_id := str(arrow_dict.get("id", "arrow_%d" % i))
			var color := Color.html(str(arrow_dict.get("color", "#4ECDC4")))

			var arrow := ARROW_SCENE.instantiate() as ArrowNode
			arrows_container.add_child(arrow)
			arrow.setup(arrow_id, color, cells, cell_size, dir)

			active_arrows.append(arrow)
			for cell: Vector2i in cells:
				grid_map[cell] = arrow

	queue_redraw()


func set_input_locked(locked: bool) -> void:
	input_locked = locked


func get_blocker(arrow: ArrowNode) -> ArrowNode:
	var cursor: Vector2i = arrow.head_cell + arrow.direction
	while cursor.x >= 0 and cursor.x < grid_width and cursor.y >= 0 and cursor.y < grid_height:
		if grid_map.has(cursor) and grid_map[cursor] != arrow:
			return grid_map[cursor] as ArrowNode
		cursor += arrow.direction
	return null


func tap_arrow(arrow: ArrowNode) -> bool:
	if input_locked or arrow == null or arrow.is_exiting:
		return false

	var blocker := get_blocker(arrow)
	if blocker == null:
		for cell: Vector2i in arrow.cells:
			if grid_map.get(cell) == arrow:
				grid_map.erase(cell)
		active_arrows.erase(arrow)

		var exit_dist := _compute_exit_distance(arrow)
		arrow.play_exit(exit_dist)

		arrow_cleared.emit(active_arrows.size())
		if active_arrows.is_empty():
			board_cleared.emit()
		return true
	else:
		arrow.play_blocked_bump()
		blocker.flash_red()
		arrow_blocked.emit()
		return false


func _compute_exit_distance(arrow: ArrowNode) -> float:
	var steps := 0
	var dir := arrow.direction
	if dir.x > 0:
		steps = grid_width - arrow.head_cell.x
	elif dir.x < 0:
		steps = arrow.head_cell.x + 1
	elif dir.y > 0:
		steps = grid_height - arrow.head_cell.y
	elif dir.y < 0:
		steps = arrow.head_cell.y + 1
	return float(steps) * cell_size + 120.0


func _gui_input(event: InputEvent) -> void:
	if input_locked:
		return

	var tap_pos := Vector2.ZERO
	var is_tap := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			tap_pos = mb.position
			is_tap = true
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			tap_pos = st.position
			is_tap = true

	if not is_tap:
		return

	var local := tap_pos - grid_origin
	if local.x < 0.0 or local.y < 0.0:
		return
	var cell := Vector2i(int(floorf(local.x / cell_size)), int(floorf(local.y / cell_size)))
	if cell.x < 0 or cell.x >= grid_width or cell.y < 0 or cell.y >= grid_height:
		return
	if grid_map.has(cell):
		accept_event()
		tap_arrow(grid_map[cell] as ArrowNode)


func _recompute_layout() -> void:
	var area := size
	if area.x <= 1.0 or area.y <= 1.0:
		area = Vector2(460.0, 560.0)
	cell_size = minf(area.x / float(grid_width), area.y / float(grid_height))
	var board_px := Vector2(float(grid_width), float(grid_height)) * cell_size
	grid_origin = (area - board_px) * 0.5
	if arrows_container:
		arrows_container.position = grid_origin
	for arrow: ArrowNode in active_arrows:
		if is_instance_valid(arrow) and not arrow.is_exiting:
			arrow.update_cell_size(cell_size)


func _on_resized() -> void:
	_recompute_layout()
	queue_redraw()


func _clear_board() -> void:
	grid_map.clear()
	active_arrows.clear()
	if arrows_container:
		for child in arrows_container.get_children():
			child.queue_free()


func _draw() -> void:
	var board_px := Vector2(float(grid_width), float(grid_height)) * cell_size
	var pad := 10.0
	var bg_rect := Rect2(grid_origin - Vector2(pad, pad), board_px + Vector2(pad * 2.0, pad * 2.0))
	draw_rect(bg_rect, Color(0.137, 0.161, 0.251, 1.0), true)
	draw_rect(bg_rect, Color(0.235, 0.275, 0.42, 1.0), false, 2.0)

	var inset := clampf(cell_size * 0.06, 2.0, 5.0)
	for y: int in grid_height:
		for x: int in grid_width:
			var cell_rect := Rect2(
				grid_origin + Vector2(float(x) * cell_size + inset, float(y) * cell_size + inset),
				Vector2(cell_size - inset * 2.0, cell_size - inset * 2.0)
			)
			draw_rect(cell_rect, Color(0.173, 0.204, 0.314, 1.0), true)
