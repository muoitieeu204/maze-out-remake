extends SceneTree

var passed := 0
var failed := 0


func _initialize() -> void:
	await _run_all()
	print("TEST SUMMARY: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _run_all() -> void:
	await process_frame
	for t: String in [
		"test_level_loader_and_validator",
		"test_validator_detects_deadlock",
		"test_board_clear_and_block_logic",
		"test_main_win_lose_restart",
	]:
		var res = await call(t)
		if res != true:
			failed += 1
			push_error("FAIL %s: did not finish cleanly" % t)


func assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s" % label)


func assert_eq(actual, expected, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, expected, actual])


func test_level_loader_and_validator() -> bool:
	var manifest := LevelLoader.load_manifest()
	assert_eq(manifest.size(), 5, "manifest has 5 levels")
	var levels := LevelLoader.load_all_levels()
	assert_eq(levels.size(), 5, "loaded all 5 levels")

	var prev_waves := 0
	for i: int in levels.size():
		var res := LevelValidator.solve_level(levels[i])
		var waves := int(res["waves"])
		assert_true(res["solvable"], "level %d solvable" % (i + 1))
		assert_eq(res["min_steps"], levels[i]["arrows"].size(), "level %d min_steps == arrow count" % (i + 1))
		assert_eq(res["solution"].size(), levels[i]["arrows"].size(), "level %d solution covers all arrows" % (i + 1))
		assert_true(waves >= prev_waves, "level %d waves (%d) >= prev (%d)" % [i + 1, waves, prev_waves])
		prev_waves = waves
	return true


func test_validator_detects_deadlock() -> bool:
	var deadlock := {
		"grid_width": 4,
		"grid_height": 4,
		"time_limit": 30,
		"max_lives": 3,
		"arrows": [
			{"id": "a1", "color": "#4ECDC4", "cells": [[0, 1], [1, 1]]}, # points right into a2
			{"id": "a2", "color": "#FF6B6B", "cells": [[3, 1], [2, 1]]}, # points left into a1
		],
	}
	assert_eq(LevelValidator.validate_level(deadlock), -1, "deadlock cycle returns -1")
	var res := LevelValidator.solve_level(deadlock)
	assert_eq(res["solvable"], false, "solve_level marks deadlock unsolvable")
	assert_eq(res["deadlocked_ids"].size(), 2, "solve_level reports 2 deadlocked arrows")
	return true


func test_board_clear_and_block_logic() -> bool:
	var board_scene := load("res://scenes/Board.tscn") as PackedScene
	var board := board_scene.instantiate() as Board
	board.size = Vector2(400, 400)
	root.add_child(board)
	await process_frame

	var test_lvl := {
		"grid_width": 4,
		"grid_height": 4,
		"time_limit": 30,
		"max_lives": 3,
		"arrows": [
			{"id": "blocker", "color": "#FF6B6B", "cells": [[3, 1], [3, 0]]},
			{"id": "blocked", "color": "#4ECDC4", "cells": [[1, 0], [2, 0]]},
		],
	}
	board.load_level(test_lvl)
	assert_eq(board.active_arrows.size(), 2, "2 active arrows loaded")

	var blocker_arrow := board.grid_map[Vector2i(3, 0)] as ArrowNode
	var blocked_arrow := board.grid_map[Vector2i(2, 0)] as ArrowNode
	assert_true(board.get_blocker(blocked_arrow) == blocker_arrow, "blocked_arrow sees blocker_arrow")
	assert_true(board.get_blocker(blocker_arrow) == null, "blocker_arrow has clear path")

	var blocked_signals := [0]
	var cleared_signals := [0]
	board.arrow_blocked.connect(func() -> void: blocked_signals[0] += 1)
	board.board_cleared.connect(func() -> void: cleared_signals[0] += 1)

	assert_eq(board.tap_arrow(blocked_arrow), false, "tapping blocked arrow fails")
	assert_eq(blocked_signals[0], 1, "arrow_blocked emitted")
	assert_true(board.grid_map.has(Vector2i(2, 0)), "blocked arrow stays in grid_map")

	assert_eq(board.tap_arrow(blocker_arrow), true, "tapping clear arrow succeeds")
	assert_true(not board.grid_map.has(Vector2i(3, 0)), "cleared arrow immediately removed from grid_map")
	assert_true(board.get_blocker(blocked_arrow) == null, "previously blocked arrow is now free")

	assert_eq(board.tap_arrow(blocked_arrow), true, "now-free arrow clears")
	assert_eq(cleared_signals[0], 1, "board_cleared emitted")

	board.queue_free()
	await process_frame
	return true


func test_main_win_lose_restart() -> bool:
	var main_scene := load("res://scenes/Main.tscn") as PackedScene
	var main := main_scene.instantiate() as Main
	root.add_child(main)
	await process_frame

	assert_eq(main.lives, 3, "starts with 3 lives")
	assert_true(main.is_playing, "game starts in playing state")

	# Find a blocked arrow on level 1 and tap it 3 times to test lose by hearts
	var blocked_arrow: ArrowNode = null
	for a: ArrowNode in main.board.active_arrows:
		if main.board.get_blocker(a) != null:
			blocked_arrow = a
			break
	assert_true(blocked_arrow != null, "level 1 has at least one blocked arrow")

	main.board.tap_arrow(blocked_arrow)
	assert_eq(main.lives, 2, "1st blocked tap -> 2 lives")
	main.board.tap_arrow(blocked_arrow)
	main.board.tap_arrow(blocked_arrow)
	assert_eq(main.lives, 0, "3rd blocked tap -> 0 lives")
	assert_true(not main.is_playing, "game stops on 0 lives")
	assert_true(main.hud.overlay_panel.visible, "lose overlay visible")

	main.hud.retry_button.pressed.emit()
	await process_frame
	assert_eq(main.lives, 3, "retry resets lives to 3")
	assert_true(main.is_playing, "retry resumes playing")
	assert_true(not main.hud.overlay_panel.visible, "retry hides overlay")

	# Verify AudioManager mute toggle and SFX playback
	assert_true(main.audio_manager != null, "AudioManager attached to Main")
	main.audio_manager.toggle_mute()
	assert_eq(AudioServer.is_bus_mute(0), true, "toggle_mute mutes Master bus")
	main.audio_manager.toggle_mute()
	assert_eq(AudioServer.is_bus_mute(0), false, "toggle_mute unmutes Master bus")
	main.audio_manager.play_arrow_click()
	main.audio_manager.play_incorrect_choice()
	main.audio_manager.play_success()
	main.audio_manager.play_fail()

	main.queue_free()
	await process_frame
	return true
