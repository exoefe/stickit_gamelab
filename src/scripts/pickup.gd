extends Area3D

signal picked_up(player)

@export var pickup_name: String = ""
@export var one_shot: bool = true

func _ready() -> void:
	connect("body_entered", Callable(self, "_on_body_entered"))

func _on_body_entered(body: Node) -> void:
	# Detect the player by type. This works without needing groups.
	if body is CharacterBody3D:
		emit_signal("picked_up", body)
		AudioManager.play_sfx(AudioManager.SFX.CROW_SILVER)
		# Placeholder: play sound/particles here if desired
		if one_shot:
			queue_free()
