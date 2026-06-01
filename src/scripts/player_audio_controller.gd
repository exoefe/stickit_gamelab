extends Node

class_name PlayerAudioController

const IDLE = 0
const MOVE = 1
const JUMP = 2
const FALL = 3
const LAUNCHED = 4
const ACTIVESTICK = 5

var _player = null
var _state_machine = null
var _footstep_timer: Timer = null
var _footstep_interval := 0.40

func setup(player, state_machine) -> void:
	_player = player
	_state_machine = state_machine
	if _state_machine != null:
		_state_machine.connect("state_changed", Callable(self, "_on_state_changed"))

	_footstep_timer = Timer.new()
	_footstep_timer.one_shot = false
	_footstep_timer.wait_time = _footstep_interval
	add_child(_footstep_timer)
	_footstep_timer.connect("timeout", Callable(self, "_on_footstep_timeout"))

func _on_state_changed(new_state: Variant, prev_state: Variant) -> void:
	if new_state == MOVE:
		if not _footstep_timer.is_stopped():
			pass
		_footstep_timer.start()
	else:
		if _footstep_timer and not _footstep_timer.is_stopped():
			_footstep_timer.stop()

	if new_state == JUMP:
		_play_jump()

	if prev_state in [JUMP, FALL, LAUNCHED] and (new_state == IDLE or new_state == MOVE):
		_play_land()

	if new_state == ACTIVESTICK:
		_play_stick()

func _on_footstep_timeout() -> void:
	if _player == null:
		return
	if not _player.is_on_floor():
		return
	var ground_speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	if ground_speed <= _player.stopping_speed:
		return
	var pa := _find_player_audio()
	if pa and pa.has_method("play_step"):
		pa.play_step()
	else:
		AudioManager.play_random_step()

func _play_jump() -> void:
	var pa := _find_player_audio()
	if pa and pa.has_method("play_jump"):
		pa.play_jump()
	else:
		AudioManager.play_sfx(AudioManager.SFX.JUMP)

func _play_land() -> void:
	var pa := _find_player_audio()
	if pa and pa.has_method("play_land"):
		pa.play_land()
	else:
		AudioManager.play_sfx(AudioManager.SFX.LAND)

func _play_stick() -> void:
	var pa := _find_player_audio()
	if pa and pa.has_method("play_stick"):
		pa.play_stick()
	else:
		AudioManager.play_sfx(AudioManager.SFX.STICK)

func _find_player_audio() -> Object:
	if _player == null:
		return null
	var pa: Variant = _player.get_node_or_null("PlayerAudio")
	if pa != null:
		return pa
	var root_pa: Variant = get_node_or_null("/root/PlayerAudio")
	return root_pa
