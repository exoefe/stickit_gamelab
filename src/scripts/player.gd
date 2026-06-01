extends CharacterBody3D

enum PlayerState { IDLE, MOVE, JUMP, FALL, LAUNCHED, ACTIVESTICK }
var state := PlayerState.IDLE

@export_group("Movement")
## Character maximum run speed on the ground in meters per second.
@export var move_speed := 8.5
## Ground movement acceleration in meters per second squared.
@export var acceleration := 100.0
## Air acceleration as a multiplier of ground acceleration (0.3-0.7). Lower = harder to change direction midair.
@export var air_acceleration_multiplier := 0.5
## Air friction/braking as a multiplier of ground acceleration (0.0-0.3). Lower = more drift when releasing input.
@export var air_friction_multiplier := 0.1
## Maximum horizontal speed in air. Usually similar to ground speed to avoid sudden slowdown on jump.
@export var air_max_speed := 8.5
@export var jump_height : float = 4.0
@export var jump_time_to_peak : float = 0.6
@export var jump_time_to_descent : float = 0.4
## Bounce velocity applied when stick hits a valid target
@export var pogo_boost := 15.0
## Maximum combo multiplier while you stay airborne.
@export var pogo_combo_max := 3
## Time in seconds to keep the pogo animation active before falling back to normal state logic.
@export var pogo_hold_time := 0.18

@onready var jump_velocity : float = ((2.0 * jump_height) / jump_time_to_peak) * -1.0
@onready var jump_gravity : float = ((-2.0 * jump_height) / (jump_time_to_peak * jump_time_to_peak)) * -1.0
@onready var fall_gravity : float = ((-2.0 * jump_height) / (jump_time_to_descent * jump_time_to_descent)) * -1.0
## Player model rotation speed in arbitrary units. Controls how fast the
## character skin orients to the movement or camera direction.
@export var rotation_speed := 10.0
## Minimum horizontal speed on the ground. This controls when the character skin's
## animation tree changes between the idle and running states.
@export var stopping_speed := 0.35

## Each frame, we find the height of the ground below the player and store it here.
## The camera uses this to keep a fixed height while the player jumps, for example.
var ground_height := 0.0
var pogo_hold_left := 0.0
var pogo_pending := false
var pogo_combo := 0

var _was_on_floor_last_frame := true

## The last movement or aim direction input by the player. We use this to orient
## the character model.
@onready var _last_input_direction := global_basis.z
# We store the initial position of the player to reset to it when the player falls off the map.
@onready var _start_position := global_position

@onready var _skin: CharacterSkin = %CharacterSkin
@onready var _dust_particles: GPUParticles3D = get_node_or_null("DustParticles") as GPUParticles3D

## Camera direction vectors set by parent (Main)
var _camera_forward := Vector3.BACK
var _camera_right := Vector3.RIGHT

#signal launched_upwards
var prev_vy = 0.0
const LAUNCH_THRESH = 50.0


func _ready() -> void:
	pass


func respawn() -> void:
	_respawn_to_start_position()

func _respawn_to_start_position() -> void:
	global_position = _start_position
	velocity = Vector3.ZERO
	_was_on_floor_last_frame = true
	pogo_pending = false
	pogo_hold_left = 0.0
	pogo_combo = 0
	if _dust_particles != null:
		_dust_particles.emitting = false


func set_camera_direction(forward: Vector3, right: Vector3) -> void:
	"""Called by Main to update camera direction vectors."""
	_camera_forward = forward
	_camera_right = right


func trigger_stick_pogo() -> void:
	if is_on_floor():
		return
	pogo_pending = true
	pogo_hold_left = pogo_hold_time
	state = PlayerState.ACTIVESTICK


func on_stick_hit(_stick: Area3D) -> void:
	"""Called by the stick when it hits a valid target during a pogo activation."""
	if not pogo_pending:
		return
	pogo_combo = min(pogo_combo + 1, pogo_combo_max)
	velocity.y = max(velocity.y, pogo_boost * _get_pogo_combo_multiplier())
	pogo_pending = false
	pogo_hold_left = 0.0


func _get_pogo_combo_multiplier() -> float:
	match pogo_combo:
		1:
			return 1.0
		2:
			return 1.45
		3:
			return 1.8
		_:
			return 1.0

func _update_state(delta: float) -> void:
	"""Update the gameplay state based on physics and velocity."""
	if pogo_hold_left > 0.0:
		pogo_hold_left = maxf(pogo_hold_left - delta, 0.0)
		state = PlayerState.ACTIVESTICK
		if pogo_hold_left <= 0.0:
			pogo_pending = false
		return

	if not is_on_floor() and Input.is_action_just_pressed("pogo"):
		AudioManager.play_sfx(AudioManager.SFX.STICK)
		trigger_stick_pogo()
		prev_vy = velocity.y
		return

	if is_on_floor():
		pogo_combo = 0
		var ground_speed := Vector2(velocity.x, velocity.z).length()
		state = PlayerState.MOVE if ground_speed > stopping_speed else PlayerState.IDLE
	else:
		if velocity.y > LAUNCH_THRESH and prev_vy <= LAUNCH_THRESH:
			state = PlayerState.LAUNCHED
		elif velocity.y > 0.0:
			state = PlayerState.JUMP
		else:
			state = PlayerState.FALL
	prev_vy = velocity.y

func _apply_state() -> void:
	"""Apply animation based on current gameplay state."""
	match state:
		PlayerState.IDLE:
			_skin.idle()
		PlayerState.MOVE:
			_skin.move()
		PlayerState.JUMP:
			_skin.jump()
		PlayerState.FALL:
			_skin.fall()
		PlayerState.LAUNCHED:
			_skin.launched()
		PlayerState.ACTIVESTICK:
			_skin.activatePogo()


func _get_gravity() -> float:
	# Exported values are authored as magnitudes; convert to signed world gravity.
	return -jump_gravity if velocity.y > 0.0 else -fall_gravity


func _physics_process(delta: float) -> void:
	# Calculate movement input and align it to the camera's direction.
	var raw_input := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.4)
	var forward := _camera_forward
	var right := _camera_right
	var move_direction := (forward * raw_input.y + right * raw_input.x).normalized()

	# To not orient the character too abruptly, we filter movement inputs we
	# consider when turning the skin. This also ensures we have a normalized
	# direction for the rotation basis.
	if move_direction.length() > 0.2:
		_last_input_direction = move_direction.normalized()
	var target_angle := Vector3.BACK.signed_angle_to(_last_input_direction, Vector3.UP)
	_skin.global_rotation.y = lerp_angle(_skin.rotation.y, target_angle, rotation_speed * delta)

	# We separate out the y velocity to only interpolate the velocity in the
	# ground plane, and not affect the gravity.
	var y_velocity := velocity.y
	velocity.y = 0.0
	
	# Determine if airborne and apply appropriate acceleration
	var is_airborne := not is_on_floor()
	var current_acceleration := (acceleration * air_acceleration_multiplier) if is_airborne else acceleration
	var current_max_speed := air_max_speed if is_airborne else move_speed
	
	# Move toward target velocity based on input direction and current max speed
	velocity = velocity.move_toward(move_direction * current_max_speed, current_acceleration * delta)
	
	# Apply friction/braking when no input is provided
	if is_equal_approx(move_direction.length_squared(), 0.0):
		if is_airborne:
			# In air: reduced friction maintains momentum for natural jump arcs
			var air_friction_force := acceleration * air_friction_multiplier
			velocity = velocity.move_toward(Vector3.ZERO, air_friction_force * delta)
		else:
			# On ground: apply full braking until below stopping threshold
			if Vector2(velocity.x, velocity.z).length() < stopping_speed:
				velocity = Vector3.ZERO
	
	velocity.y = y_velocity + _get_gravity() * delta

	var is_just_jumping := Input.is_action_just_pressed("jump") and is_on_floor()
	if is_just_jumping:
		AudioManager.play_sfx(AudioManager.SFX.JUMP)
		velocity.y = -jump_velocity

	_update_state(delta)
	_apply_state()

	if _dust_particles != null:
		var ground_speed := Vector2(velocity.x, velocity.z).length()
		_dust_particles.emitting = is_on_floor() && ground_speed > 0.0

	if is_on_floor() and not _was_on_floor_last_frame:
		AudioManager.play_sfx(AudioManager.SFX.LAND)

	_was_on_floor_last_frame = is_on_floor()
	move_and_slide()
