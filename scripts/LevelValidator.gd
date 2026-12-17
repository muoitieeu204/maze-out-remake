class_name LevelValidator
extends RefCounted


## Validates structural integrity and solvability of a level dictionary.
## Returns the number of greedy waves needed to clear the board, or -1 if invalid/unsolvable.
static func validate_level(level_data: Dictionary) -> int:
	if level_data.is_empty():
		return -1

	var width := int(level_data.get("grid_width", 0))
	var height := int(level_data.get("grid_height", 0))
	if width <= 0 or height <= 0:
		push_error("LevelValidator: Invalid grid dimensions %dx%d" % [width, height])
		return -1

	var raw_arrows: Variant = level_data.get("arrows", [])
	if not (raw_arrows is Array) or raw_arrows.is_empty():
		push_error("LevelValidator: 'arrows' must be a non-empty array")
		return -1

	var occupied := {}
	var remaining: Array[Dictionary] = []

	for i: int in raw_arrows.size():
		var raw_arrow: Variant = raw_arrows[i]
		if not (raw_arrow is Dictionary):
			push_error("LevelValidator: Arrow %d is not a Dictionary" % i)
			return -1
		var arrow_dict := raw_arrow as Dictionary
		var arrow_id := str(arrow_dict.get("id", "arrow_%d" % i))
		var cells := LevelLoader.get_arrow_cells(arrow_dict)
		if cells.is_empty():
			push_error("LevelValidator: Arrow '%s' has no cells" % arrow_id)
			return -1

		for c_idx: int in cells.size():
			var cell := cells[c_idx]
			if cell.x < 0 or cell.x >= width or cell.y < 0 or cell.y >= height:
				push_error("LevelValidator: Arrow '%s' cell %s out of bounds (%dx%d)" % [arrow_id, cell, width, height])
				return -1
			if occupied.has(cell):
				push_error("LevelValidator: Overlapping cell %s on arrow '%s' (already used by '%s')" % [cell, arrow_id, occupied[cell]])
				return -1
			occupied[cell] = arrow_id

			if c_idx > 0:
				var diff := cell - cells[c_idx - 1]
				if absi(diff.x) + absi(diff.y) != 1:
					push_error("LevelValidator: Arrow '%s' cells %s -> %s are not 4-adjacent" % [arrow_id, cells[c_idx - 1], cell])
					return -1

		var direction := LevelLoader.get_arrow_direction(arrow_dict, cells)
		if absi(direction.x) + absi(direction.y) != 1:
			push_error("LevelValidator: Arrow '%s' has invalid direction %s" % [arrow_id, direction])
			return -1

		remaining.append({
			"id": arrow_id,
			"cells": cells,
			"head": cells[-1],
			"dir": direction,
		})

	var waves := 0
	while not remaining.is_empty():
		var free_indices: Array[int] = []
		for i: int in remaining.size():
			if _is_free(remaining[i], occupied, width, height):
				free_indices.append(i)

		if free_indices.is_empty():
			push_error("LevelValidator: Deadlock cycle detected with %d arrows remaining" % remaining.size())
			return -1

		free_indices.reverse()
		for idx: int in free_indices:
			var cleared := remaining[idx]
			for cell: Vector2i in cleared["cells"]:
				occupied.erase(cell)
			remaining.remove_at(idx)

		waves += 1

	return waves


static func _is_free(arrow: Dictionary, occupied: Dictionary, width: int, height: int) -> bool:
	var direction: Vector2i = arrow["dir"]
	var arrow_id: String = arrow["id"]
	var cursor: Vector2i = (arrow["head"] as Vector2i) + direction
	while cursor.x >= 0 and cursor.x < width and cursor.y >= 0 and cursor.y < height:
		if occupied.has(cursor) and occupied[cursor] != arrow_id:
			return false
		cursor += direction
	return true
