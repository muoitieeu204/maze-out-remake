@tool
class_name LevelLoader
extends RefCounted

const MANIFEST_PATH := "res://data/levels_manifest.json"


static func load_manifest(manifest_path: String = MANIFEST_PATH) -> Array[String]:
	var result: Array[String] = []
	var parsed: Variant = _read_json(manifest_path)
	if not (parsed is Dictionary):
		push_error("LevelLoader: Invalid manifest at %s" % manifest_path)
		return result
	var levels_raw: Variant = (parsed as Dictionary).get("levels", [])
	if not (levels_raw is Array):
		push_error("LevelLoader: 'levels' must be an array in %s" % manifest_path)
		return result
	for entry in levels_raw:
		if entry is String and not entry.is_empty():
			result.append(entry)
	return result


static func load_level(path: String) -> Dictionary:
	var parsed: Variant = _read_json(path)
	if not (parsed is Dictionary):
		push_error("LevelLoader: Invalid level JSON at %s" % path)
		return {}
	var data: Dictionary = parsed as Dictionary
	for required_key: String in ["grid_width", "grid_height", "time_limit", "max_lives", "arrows"]:
		if not data.has(required_key):
			push_error("LevelLoader: Missing '%s' in %s" % [required_key, path])
			return {}
	return data


static func load_all_levels(manifest_path: String = MANIFEST_PATH) -> Array[Dictionary]:
	var levels: Array[Dictionary] = []
	for path: String in load_manifest(manifest_path):
		var data := load_level(path)
		if not data.is_empty():
			levels.append(data)
	return levels


static func get_arrow_cells(arrow_dict: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var raw_cells: Variant = arrow_dict.get("cells", [])
	if not (raw_cells is Array):
		return cells
	for pair in raw_cells:
		if pair is Array and pair.size() >= 2:
			cells.append(Vector2i(int(pair[0]), int(pair[1])))
	return cells


static func get_arrow_direction(arrow_dict: Dictionary, cells: Array[Vector2i] = []) -> Vector2i:
	var resolved_cells := cells if not cells.is_empty() else get_arrow_cells(arrow_dict)
	if resolved_cells.size() >= 2:
		return resolved_cells[-1] - resolved_cells[-2]
	var raw_dir: Variant = arrow_dict.get("dir", [])
	if raw_dir is Array and raw_dir.size() >= 2:
		return Vector2i(int(raw_dir[0]), int(raw_dir[1]))
	return Vector2i.RIGHT


static func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("LevelLoader: File does not exist: %s" % path)
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("LevelLoader: Failed to open %s (err=%d)" % [path, FileAccess.get_open_error()])
		return null
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	var err := json.parse(text)
	if err != OK:
		push_error("LevelLoader: JSON parse error in %s line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return null
	return json.data
