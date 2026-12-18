class_name Main
extends Control

var levels: Array[Dictionary] = []
var current_level_idx: int = 0
var time_left: float = 45.0
var lives: int = 3
var max_lives: int = 3
var is_playing: bool = false

@onready var board: Board = %Board
@onready var hud: HUD = %HUD
@onready var audio_manager: AudioManager = %AudioManager


func _ready() -> void:
	board.arrow_cleared.connect(_on_arrow_cleared)
	board.arrow_blocked.connect(_on_arrow_blocked)
	board.board_cleared.connect(_on_board_cleared)
	hud.restart_requested.connect(_on_restart_requested)
	hud.mute_toggled.connect(audio_manager.set_muted)
	audio_manager.mute_changed.connect(hud.set_muted)
	hud.retry_requested.connect(_on_restart_requested)
	hud.next_level_requested.connect(_on_next_level_requested)

	levels = LevelLoader.load_all_levels()
	if levels.is_empty():
		push_error("Main: No levels loaded from manifest!")
		return

	if OS.is_debug_build():
		for i: int in levels.size():
			var waves := LevelValidator.validate_level(levels[i])
			if waves < 0:
				push_error("Main: Level %d failed validation!" % (i + 1))
			else:
				print("Level %d (%s) validated: %d waves" % [i + 1, levels[i].get("name", ""), waves])

	start_level(0)


func _process(delta: float) -> void:
	if not is_playing:
		return
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		hud.set_time(0.0)
		_trigger_lose("Time's Up!")
	else:
		hud.set_time(time_left)


func start_level(index: int) -> void:
	if levels.is_empty():
		return
	current_level_idx = clampi(index, 0, levels.size() - 1)
	var data := levels[current_level_idx]

	time_left = float(data.get("time_limit", 45))
	max_lives = maxi(1, int(data.get("max_lives", 3)))
	lives = max_lives
	is_playing = true

	hud.hide_overlay()
	hud.set_level_info(current_level_idx + 1, levels.size(), str(data.get("name", "Level %d" % (current_level_idx + 1))))
	hud.set_time(time_left)
	hud.set_lives(lives, max_lives)

	board.load_level(data)


func _on_arrow_cleared(_remaining_count: int) -> void:
	if is_playing:
		audio_manager.play_arrow_click()


func _on_arrow_blocked() -> void:
	if not is_playing:
		return
	lives = maxi(0, lives - 1)
	hud.set_lives(lives, max_lives)
	if lives <= 0:
		_trigger_lose("Out of Hearts!")
	else:
		audio_manager.play_incorrect_choice()


func _on_board_cleared() -> void:
	if not is_playing:
		return
	is_playing = false
	board.set_input_locked(true)
	audio_manager.play_success()
	var has_next := current_level_idx + 1 < levels.size()
	hud.show_win(time_left, has_next)


func _trigger_lose(reason: String) -> void:
	is_playing = false
	board.set_input_locked(true)
	audio_manager.play_fail()
	hud.show_lose(reason, board.active_arrows.size())


func _on_restart_requested() -> void:
	start_level(current_level_idx)


func _on_next_level_requested() -> void:
	if current_level_idx + 1 < levels.size():
		start_level(current_level_idx + 1)
	else:
		start_level(0)
