class_name AudioManager
extends Node

signal mute_changed(is_muted: bool)

@export var arrow_click_sfx: AudioStream
@export var incorrect_choice_sfx: AudioStream
@export var success_sfx: AudioStream
@export var fail_sfx: AudioStream

var is_muted: bool = false
var _player: AudioStreamPlayer
var _fallbacks: Dictionary = {}


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = &"Master"
	_player.max_polyphony = 6
	add_child(_player)

	# shortcut: synthesized tones only when no AudioStream is assigned in Inspector; assign real assets when ready
	_fallbacks = {
		"click": _make_tone([520.0, 680.0], 0.08, 0.28),
		"incorrect": _make_tone([240.0, 170.0], 0.16, 0.35),
		"success": _make_tone([523.25, 659.25, 783.99], 0.28, 0.32),
		"fail": _make_tone([330.0, 261.63, 196.0], 0.34, 0.35),
	}
	is_muted = AudioServer.is_bus_mute(0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_M:
			toggle_mute()
			get_viewport().set_input_as_handled()


func toggle_mute() -> void:
	set_muted(not is_muted)


func set_muted(muted: bool) -> void:
	is_muted = muted
	AudioServer.set_bus_mute(0, is_muted)
	mute_changed.emit(is_muted)


func play_arrow_click() -> void:
	_play(arrow_click_sfx, "click", randf_range(0.96, 1.05))


func play_incorrect_choice() -> void:
	_play(incorrect_choice_sfx, "incorrect", 1.0)


func play_success() -> void:
	_play(success_sfx, "success", 1.0)


func play_fail() -> void:
	_play(fail_sfx, "fail", 1.0)


func _play(stream: AudioStream, fallback_key: String, pitch: float) -> void:
	var to_play: AudioStream = stream if stream != null else _fallbacks.get(fallback_key)
	if to_play == null:
		return
	_player.stream = to_play
	_player.pitch_scale = pitch
	_player.play()


static func _make_tone(freqs: Array[float], duration: float, volume: float) -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	var total_samples := maxi(1, int(duration * SAMPLE_RATE))
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var step_len := float(total_samples) / float(maxi(1, freqs.size()))
	var phase := 0.0

	for i: int in total_samples:
		var freq: float = freqs[mini(int(float(i) / step_len), freqs.size() - 1)]
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := 1.0 - (float(i) / float(total_samples))
		var sample := int(clampf(sin(phase) * env * volume, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav
