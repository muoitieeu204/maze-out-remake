class_name ArrowNode
extends Node2D

var arrow_id: String = ""
var base_color: Color = Color.WHITE
var cells: Array[Vector2i] = []
var head_cell: Vector2i = Vector2i.ZERO
var direction: Vector2i = Vector2i.RIGHT
var cell_size: float = 64.0
var is_exiting: bool = false

var _base_points: PackedVector2Array = PackedVector2Array()
var _bump_tween: Tween
var _flash_tween: Tween
var _exit_tween: Tween

@onready var body_line: Line2D = $BodyLine
@onready var head_poly: Polygon2D = $HeadPoly


func setup(p_id: String, p_color: Color, p_cells: Array[Vector2i], p_cell_size: float, p_direction: Vector2i) -> void:
	arrow_id = p_id
	base_color = p_color
	cells = p_cells.duplicate()
	head_cell = cells[-1]
	direction = p_direction
	cell_size = p_cell_size
	is_exiting = false
	position = Vector2.ZERO
	modulate = Color.WHITE
	_rebuild_geometry()


func update_cell_size(p_cell_size: float) -> void:
	if is_exiting:
		return
	cell_size = p_cell_size
	_rebuild_geometry()


func _rebuild_geometry() -> void:
	if cells.is_empty():
		return

	var pts := PackedVector2Array()
	var dir_vec := Vector2(direction)

	if cells.size() == 1:
		var center := _cell_center(cells[0])
		pts.append(center - dir_vec * (cell_size * 0.22))
		pts.append(center + dir_vec * (cell_size * 0.02))
	else:
		for i: int in cells.size():
			var pt := _cell_center(cells[i])
			if i == cells.size() - 1:
				pt -= dir_vec * (cell_size * 0.14)
			pts.append(pt)

	_base_points = pts

	body_line.width = cell_size * 0.34
	body_line.joint_mode = Line2D.LINE_JOINT_ROUND
	body_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	body_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	body_line.default_color = base_color
	body_line.points = pts

	var head_len := cell_size * 0.44
	var head_half_w := cell_size * 0.28
	head_poly.polygon = PackedVector2Array([
		Vector2(head_len * 0.55, 0.0),
		Vector2(-head_len * 0.45, -head_half_w),
		Vector2(-head_len * 0.45, head_half_w),
	])
	head_poly.color = base_color
	head_poly.position = _cell_center(head_cell) + dir_vec * (cell_size * 0.04)
	head_poly.rotation = dir_vec.angle()


func _cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) * cell_size + Vector2(cell_size * 0.5, cell_size * 0.5)


func play_blocked_bump() -> void:
	if is_exiting:
		return
	if _bump_tween and _bump_tween.is_valid():
		_bump_tween.kill()
	position = Vector2.ZERO
	var bump_offset := Vector2(direction) * clampf(cell_size * 0.18, 6.0, 12.0)
	_bump_tween = create_tween()
	_bump_tween.tween_property(self, "position", bump_offset, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bump_tween.tween_property(self, "position", Vector2.ZERO, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	flash_red()


func flash_red() -> void:
	if is_exiting:
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	modulate = Color(1.0, 0.28, 0.28, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(self, "modulate", Color.WHITE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func play_exit(exit_distance: float) -> void:
	if is_exiting:
		return
	is_exiting = true
	if _bump_tween and _bump_tween.is_valid():
		_bump_tween.kill()
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	position = Vector2.ZERO
	modulate = Color.WHITE

	var dir_vec := Vector2(direction)
	var extended := _base_points.duplicate()
	var total_arrow_len := _polyline_length(_base_points)
	var travel_dist := exit_distance + total_arrow_len + cell_size * 1.5
	extended.append(extended[-1] + dir_vec * travel_dist)

	var duration := clampf(travel_dist / (cell_size * 18.0), 0.22, 0.42)
	_exit_tween = create_tween()
	_exit_tween.tween_method(
		func(t: float) -> void:
			_apply_snake_slice(extended, t, t + total_arrow_len, dir_vec),
		0.0,
		travel_dist,
		duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_exit_tween.parallel().tween_property(self, "modulate:a", 0.0, duration * 0.35).set_delay(duration * 0.65)
	_exit_tween.tween_callback(queue_free)


func _apply_snake_slice(path: PackedVector2Array, start_dist: float, end_dist: float, dir_vec: Vector2) -> void:
	var sliced := _slice_polyline(path, start_dist, end_dist)
	if sliced.size() >= 2:
		body_line.points = sliced
		head_poly.position = sliced[-1] + dir_vec * (cell_size * 0.18)
		head_poly.rotation = dir_vec.angle()


static func _polyline_length(pts: PackedVector2Array) -> float:
	var total := 0.0
	for i: int in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
	return total


static func _slice_polyline(pts: PackedVector2Array, start_d: float, end_d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.size() < 2 or end_d <= start_d:
		return out

	var accum := 0.0
	var started := false

	for i: int in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var seg_len := a.distance_to(b)
		if seg_len <= 0.0001:
			continue
		var seg_start := accum
		var seg_end := accum + seg_len

		if seg_end >= start_d and seg_start <= end_d:
			var t0 := clampf((start_d - seg_start) / seg_len, 0.0, 1.0)
			var t1 := clampf((end_d - seg_start) / seg_len, 0.0, 1.0)
			if not started:
				out.append(a.lerp(b, t0))
				started = true
			out.append(a.lerp(b, t1))

		accum = seg_end
		if accum >= end_d:
			break

	return out
