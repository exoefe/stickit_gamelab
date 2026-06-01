extends Node3D

@onready var _player: CharacterBody3D = $Player
@onready var _camera: Camera3D = $Camera3D
@onready var _iso_framed_cam: Node = $IsoFramedCam

@export_group("Camera Comfort")
@export var camera_damping_move: Vector3 = Vector3(0.16, 0.12, 0.16)
@export var camera_damping_idle: Vector3 = Vector3(0.42, 0.28, 0.42)
@export var camera_idle_speed_threshold: float = 0.15
@export var camera_damping_blend_speed: float = 6.0

var _current_camera_damping: Vector3


func _ready() -> void:
	get_window().mode = Window.MODE_FULLSCREEN
	#TODO bg music is a little loud
	_current_camera_damping = camera_damping_move
	if _iso_framed_cam != null:
		_iso_framed_cam.set("follow_damping", true)
		_iso_framed_cam.set("follow_damping_value", _current_camera_damping)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		get_window().mode = (
			Window.MODE_FULLSCREEN if
			get_window().mode != Window.MODE_FULLSCREEN else
			Window.MODE_WINDOWED
		)


func _physics_process(_delta: float) -> void:
	if _player == null or _camera == null:
		return

	_update_camera_damping(_delta)

	var camera_basis: Basis = _camera.global_transform.basis
	var forward: Vector3 = +camera_basis.z
	forward.y = 0.0
	if forward.length_squared() > 0.0:
		forward = forward.normalized()

	var right: Vector3 = camera_basis.x
	right.y = 0.0
	if right.length_squared() > 0.0:
		right = right.normalized()

	if _player.has_method("set_camera_direction"):
		_player.call("set_camera_direction", forward, right)


func _update_camera_damping(delta: float) -> void:
	if _iso_framed_cam == null:
		return

	var target_damping: Vector3 = camera_damping_move
	if _player is CharacterBody3D:
		var body: CharacterBody3D = _player as CharacterBody3D
		var horizontal_speed: float = Vector2(body.velocity.x, body.velocity.z).length()
		if horizontal_speed <= camera_idle_speed_threshold:
			target_damping = camera_damping_idle

	var blend_weight: float = clampf(camera_damping_blend_speed * delta, 0.0, 1.0)
	_current_camera_damping = _current_camera_damping.lerp(target_damping, blend_weight)
	_iso_framed_cam.set("follow_damping_value", _current_camera_damping)
