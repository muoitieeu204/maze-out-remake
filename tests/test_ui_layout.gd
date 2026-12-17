extends SceneTree

var failed := 0


func _initialize() -> void:
	await _run()
	print("UI LAYOUT CHECK: %d failed" % failed)
	quit(1 if failed > 0 else 0)


func _run() -> void:
	var scene := load("res://scenes/Main.tscn") as PackedScene
	var inst := scene.instantiate()
	root.add_child(inst)

	for sz: Vector2i in [Vector2i(540, 960), Vector2i(720, 1280), Vector2i(1080, 1920)]:
		root.size = sz
		await process_frame
		await process_frame
		_check_visible_controls(inst, Rect2(Vector2.ZERO, Vector2(sz)), str(sz))

	inst.queue_free()
	await process_frame


func _check_visible_controls(node: Node, screen: Rect2, label: String) -> void:
	if node is Control:
		var ctrl := node as Control
		if ctrl.is_visible_in_tree():
			var r := ctrl.get_global_rect()
			if r.size.x > 0 and r.size.y > 0:
				if not screen.encloses(r):
					failed += 1
					push_error("OFFSCREEN [%s] %s rect=%s screen=%s" % [label, ctrl.name, r, screen])
	for child in node.get_children():
		_check_visible_controls(child, screen, label)
