class_name HUD
extends Control

signal restart_requested()
signal retry_requested()
signal next_level_requested()
signal mute_toggled(mute: bool)

const COLOR_HEART_FULL := Color(0.95, 0.34, 0.42, 1.0)
const COLOR_HEART_EMPTY := Color(0.24, 0.27, 0.38, 1.0)
const COLOR_TIMER_NORMAL := Color(0.92, 0.94, 0.98, 1.0)
const COLOR_TIMER_LOW := Color(1.0, 0.36, 0.40, 1.0)

@onready var level_label: Label = %LevelLabel
@onready var timer_label: Label = %TimerLabel
@onready var sound_label: Label = %SoundLabel
@onready var hearts_container: HBoxContainer = %HeartsContainer
@onready var restart_button: Button = %RestartButton
@onready var mute_button: TextureButton = %MuteButton

@onready var overlay_panel: ColorRect = %OverlayPanel
@onready var overlay_title: Label = %OverlayTitle
@onready var overlay_subtitle: Label = %OverlaySubtitle
@onready var retry_button: Button = %RetryButton
@onready var next_button: Button = %NextButton


func _ready() -> void:
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	retry_button.pressed.connect(func() -> void: retry_requested.emit())
	mute_button.pressed.connect(func(is_pressed: bool) -> void: mute_toggled.emit(is_pressed))
	next_button.pressed.connect(func() -> void: next_level_requested.emit())
	hide_overlay()


func set_level_info(level_num: int, total_levels: int, level_name: String) -> void:
	level_label.text = "Level %d/%d — %s" % [level_num, total_levels, level_name]


func set_time(seconds_left: float) -> void:
	var clamped := maxi(0, ceili(seconds_left))
	var mins := clamped / 60
	var secs := clamped % 60
	timer_label.text = "%d:%02d" % [mins, secs]
	timer_label.modulate = COLOR_TIMER_LOW if clamped <= 10 else COLOR_TIMER_NORMAL


func set_lives(current_lives: int, max_lives: int) -> void:
	for child in hearts_container.get_children():
		child.queue_free()

	for i: int in max_lives:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(22, 22)
		var style := StyleBoxFlat.new()
		style.bg_color = COLOR_HEART_FULL if i < current_lives else COLOR_HEART_EMPTY
		style.corner_radius_top_left = 11
		style.corner_radius_top_right = 11
		style.corner_radius_bottom_left = 11
		style.corner_radius_bottom_right = 11
		pip.add_theme_stylebox_override("panel", style)
		hearts_container.add_child(pip)


func show_win(time_left: float, has_next_level: bool) -> void:
	overlay_title.text = "Level Clear!" if has_next_level else "All Levels Clear!"
	overlay_title.modulate = Color(0.31, 0.85, 0.72, 1.0)
	var secs := maxi(0, ceili(time_left))
	overlay_subtitle.text = "Time remaining: %d:%02d" % [secs / 60, secs % 60]
	next_button.visible = true
	next_button.text = "Next Level" if has_next_level else "Play Again"
	retry_button.text = "Replay"
	overlay_panel.visible = true
	next_button.grab_focus()


func show_lose(reason: String, remaining_arrows: int) -> void:
	overlay_title.text = reason
	overlay_title.modulate = Color(1.0, 0.42, 0.42, 1.0)
	overlay_subtitle.text = "%d arrow%s remaining" % [remaining_arrows, "" if remaining_arrows == 1 else "s"]
	next_button.visible = false
	retry_button.text = "Retry"
	overlay_panel.visible = true
	retry_button.grab_focus()

func set_muted(muted: bool) -> void:
	mute_button.set_pressed_no_signal(muted)
	if (muted):
		sound_label.text = "Press M key to unmute sound"
	else:
		sound_label.text = "Press M key to mute sound"

func hide_overlay() -> void:
	overlay_panel.visible = false
