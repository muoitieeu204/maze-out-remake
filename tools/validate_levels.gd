@tool
extends EditorScript


func _run() -> void:
	var paths := LevelLoader.load_manifest()
	if paths.is_empty():
		push_error("No level files found in manifest.")
		return

	var failed := 0
	for path: String in paths:
		var data := LevelLoader.load_level(path)
		var res := LevelValidator.solve_level(data)
		var label := "%s (%s)" % [path.get_file(), str(data.get("name", "unknown"))]
		if res["solvable"]:
			print("[PASS] %s | min_steps=%d | waves=%d | order=%s" % [
				label,
				res["min_steps"],
				res["waves"],
				" -> ".join(res["solution"]),
			])
		else:
			failed += 1
			printerr("[FAIL] %s | %s | deadlocked=%s" % [
				label,
				res["error"],
				", ".join(res["deadlocked_ids"]),
			])

	print("Checked %d level(s): %d passed, %d failed" % [paths.size(), paths.size() - failed, failed])
