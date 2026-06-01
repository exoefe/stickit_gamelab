extends StaticBody3D

@export var destroy_on_hit := false
@export var pogo_boost := 15.0
@export var debug_platform := true
@export var bouncable := true

@onready var hit_particles: GPUParticles3D = $GPUParticles3D


func _ready() -> void:
	if hit_particles != null:
		hit_particles.one_shot = true
		hit_particles.emitting = false


func _play_hit_particles(combo: int = 0) -> void:
	if hit_particles == null:
		return
	# Scale and color based on combo (1..n). Default when combo==0
	var combo_index: int = int(clamp(combo, 0, 3))
	var scale_factors: Array = [1.0, 1.0, 1.25, 1.5] # index 0 unused/default
	var color_variants: Array = [Color(1, 1, 1), Color(1, 1, 1), Color(1, 0.85, 0.45), Color(1.0, 0.216, 0.0, 1.0)]

	var scale_factor: float = float(scale_factors[combo_index])
	var color_choice: Color = color_variants[combo_index]

	# Apply simple node scaling
	hit_particles.scale = Vector3.ONE * scale_factor

	# Try to set material color if available
	var pm := hit_particles.process_material as ParticleProcessMaterial
	if pm != null:
		pm.color = color_choice

	hit_particles.one_shot = true
	if hit_particles.has_method("restart"):
		hit_particles.call("restart")
	else:
		hit_particles.emitting = false
	hit_particles.emitting = true

func on_stick_hit(stick: Area3D) -> void:
	var player: CharacterBody3D = stick.get_player() if stick.has_method("get_player") else null
	AudioManager.play_sfx(AudioManager.SFX.ROCK_SLAP)

	if debug_platform:
		print("[Platform] on_stick_hit called. Stick: ", stick.name)
		print("[Platform] Player reference: ", player)

	if player != null and bouncable:
		if debug_platform:
			print("[Platform] Applying combo boost through player script (current velocity.y: ", player.velocity.y, ")")
		if player.has_method("on_stick_hit"):
			player.call("on_stick_hit", stick)

		# Read player's combo (if available) to drive particle look
		var combo_val := 0
		if player != null and player.has_method("get") and player.get("pogo_combo") != null:
			combo_val = int(player.get("pogo_combo"))

		_play_hit_particles(combo_val)

		if debug_platform:
			print("[Platform] New velocity.y: ", player.velocity.y, " combo:", combo_val)
	elif player == null:
		if debug_platform:
			print("[Platform] ERROR: Could not get player reference from stick!")
	elif not bouncable and debug_platform:
		print("[Platform] Platform is not bouncable, no bounce applied")

	if destroy_on_hit:
		queue_free()

	# Forward hit events to a scripted parent (for special actors like the duck).
	var current := get_parent()
	while current != null:
		if current.has_method("on_stick_hit"):
			current.call("on_stick_hit", stick)
			break
		current = current.get_parent()
