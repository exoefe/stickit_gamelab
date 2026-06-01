extends Node3D

@export var hits_to_fling: int = 3
@export var shake_amplitude: float = 0.12
@export var shake_step_time: float = 0.05
@export var shake_steps: int = 5
@export var fling_distance: float = 32.0
@export var fling_height: float = 8.0
@export var fling_duration: float = 1.0
@export var end_delay_seconds: float = 3.0
@export_file("*.tscn") var end_scene_path: String = "res://src/scenes/end_screen.tscn"

var _hit_count: int = 0
var _is_flung: bool = false
var _end_timer_started: bool = false
var _base_position: Vector3
var _shake_tween: Tween


func _ready() -> void:
	_base_position = position


func on_stick_hit(stick: Area3D) -> void:
	if _is_flung:
		return

	_hit_count += 1
	_shake()
	
	if _hit_count < hits_to_fling:
		AudioManager.play_sfx(AudioManager.SFX.QUACK)

	if _hit_count >= hits_to_fling:
		AudioManager.play_sfx(AudioManager.SFX.GREATFUL_QUACK)
		_fling_away(stick)


func _shake() -> void:
	if _shake_tween != null and _shake_tween.is_running():
		_shake_tween.kill()

	_shake_tween = create_tween()
	for _i in range(shake_steps):
		var offset := Vector3(
			randf_range(-shake_amplitude, shake_amplitude),
			randf_range(-shake_amplitude * 0.4, shake_amplitude * 0.4),
			randf_range(-shake_amplitude, shake_amplitude)
		)
		_shake_tween.tween_property(self, "position", _base_position + offset, shake_step_time)
	_shake_tween.tween_property(self, "position", _base_position, shake_step_time)


func _fling_away(stick: Area3D) -> void:
	_is_flung = true
	_remove_stick_collision()
	_start_end_timer_and_transition()

	var source_pos := _resolve_hit_source(stick)
	var dir := global_position - source_pos
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		dir = -global_basis.z
	dir = dir.normalized()
	
	var start := global_position
	var apex := start + dir * (fling_distance * 0.45) + Vector3.UP * fling_height
	var finish := start + dir * fling_distance + Vector3.UP * 0.5

	var fling_tween := create_tween()
	fling_tween.set_parallel(true)
	fling_tween.tween_property(self, "rotation_degrees", rotation_degrees + Vector3(540.0, 1080.0, 540.0), fling_duration)
	fling_tween.set_parallel(false)
	fling_tween.tween_property(self, "global_position", apex, fling_duration * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fling_tween.tween_property(self, "global_position", finish, fling_duration * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _start_end_timer_and_transition() -> void:
	if _end_timer_started:
		return
	_end_timer_started = true

	await get_tree().create_timer(end_delay_seconds).timeout

	if end_scene_path.is_empty():
		push_warning("Duck end timer finished, but end_scene_path is empty.")
		return

	var err := get_tree().change_scene_to_file(end_scene_path)
	if err != OK:
		push_error("Failed to change to end scene: %s" % end_scene_path)


func _resolve_hit_source(stick: Area3D) -> Vector3:
	if stick != null:
		if stick.has_method("get_player"):
			var player: CharacterBody3D = stick.get_player()
			if player != null:
				return player.global_position
		return stick.global_position
	return global_position - global_basis.z


func _remove_stick_collision() -> void:
	for node in find_children("*", "StaticBody3D", true, false):
		var body := node as StaticBody3D
		if body == null:
			continue
		if body.is_in_group("stick_interactable"):
			body.remove_from_group("stick_interactable")
		for child in body.get_children():
			var shape := child as CollisionShape3D
			if shape != null:
				shape.disabled = true
