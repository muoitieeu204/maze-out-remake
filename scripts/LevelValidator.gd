@tool
class_name LevelValidator
extends RefCounted


## Returns the number of greedy waves needed to clear the board, or -1 if invalid/unsolvable.
static func validate_level(level_data: Dictionary) -> int:
	var result := solve_level(level_data)
	if not result["solvable"]:
		push_error("LevelValidator: %s" % result["error"])
		return -1
	return int(result["waves"])


## Checks solvability and computes minimum steps (taps), wave depth, and a valid tap order.
static func solve_level(level_data: Dictionary) -> Dictionary:
	if level_data.is_empty():
		return _fail("Empty level data")

	var width := int(level_data.get("grid_width", 0))
	var height := int(level_data.get("grid_height", 0))
	if width <= 0 or height <= 0:
		return _fail("Invalid grid dimensions %dx%d" % [width, height])

	var raw_arrows: Variant = level_data.get("arrows", [])
	if not (raw_arrows is Array) or raw_arrows.is_empty():
		return _fail("'arrows' must be a non-empty array")

	var occupied := {}
	var remaining: Array[Dictionary] = []

	for i: int in raw_arrows.size():
		var raw_arrow: Variant = raw_arrows[i]
		if not (raw_arrow is Dictionary):
			return _fail("Arrow %d is not a Dictionary" % i)
		var arrow_dict := raw_arrow as Dictionary
		var arrow_id := str(arrow_dict.get("id", "arrow_%d" % i))
		var cells := LevelLoader.get_arrow_cells(arrow_dict)
		if cells.is_empty():
			return _fail("Arrow '%s' has no cells" % arrow_id)

		for c_idx: int in cells.size():
			var cell := cells[c_idx]
			if cell.x < 0 or cell.x >= width or cell.y < 0 or cell.y >= height:
				return _fail("Arrow '%s' cell %s out of bounds (%dx%d)" % [arrow_id, cell, width, height])
			if occupied.has(cell):
				return _fail("Overlapping cell %s on arrow '%s' (already used by '%s')" % [cell, arrow_id, occupied[cell]])
			occupied[cell] = arrow_id

			if c_idx > 0:
				var diff := cell - cells[c_idx - 1]
				if absi(diff.x) + absi(diff.y) != 1:
					return _fail("Arrow '%s' cells %s -> %s are not 4-adjacent" % [arrow_id, cells[c_idx - 1], cell])

		var direction := LevelLoader.get_arrow_direction(arrow_dict, cells)
		if absi(direction.x) + absi(direction.y) != 1:
			return _fail("Arrow '%s' has invalid direction %s" % [arrow_id, direction])

		remaining.append({
			"id": arrow_id,
			"cells": cells,
			"head": cells[-1],
			"dir": direction,
		})

	var waves := 0
	var solution: Array[String] = []
	while not remaining.is_empty():
		var free_indices: Array[int] = []
		for i: int in remaining.size():
			if _is_free(remaining[i], occupied, width, height):
				free_indices.append(i)

		if free_indices.is_empty():
			var deadlocked: Array[String] = []
			for arrow: Dictionary in remaining:
				deadlocked.append(str(arrow["id"]))
			return _fail("Deadlock cycle detected with %d arrows remaining" % remaining.size(), deadlocked)

		for idx: int in free_indices:
			solution.append(str(remaining[idx]["id"]))

		free_indices.reverse()
		for idx: int in free_indices:
			for cell: Vector2i in remaining[idx]["cells"]:
				occupied.erase(cell)
			remaining.remove_at(idx)

		waves += 1

	return {
		"solvable": true,
		"waves": waves,
		"min_steps": solution.size(),
		"solution": solution,
		"deadlocked_ids": [] as Array[String],
		"error": "",
	}


static func _fail(msg: String, deadlocked: Array[String] = []) -> Dictionary:
	return {
		"solvable": false,
		"waves": -1,
		"min_steps": -1,
		"solution": [] as Array[String],
		"deadlocked_ids": deadlocked,
		"error": msg,
	}


static func _is_free(arrow: Dictionary, occupied: Dictionary, width: int, height: int) -> bool:
	var direction: Vector2i = arrow["dir"]
	var arrow_id: String = arrow["id"]
	var cursor: Vector2i = (arrow["head"] as Vector2i) + direction
	while cursor.x >= 0 and cursor.x < width and cursor.y >= 0 and cursor.y < height:
		if occupied.has(cursor) and occupied[cursor] != arrow_id:
			return false
		cursor += direction
	return true
