extends CSGBox3D

func _ready() -> void:
	use_collision = true
	add_to_group("stick_interactable") # can maybe be removed as added in godot gui


func on_stick_hit(_stick: Area3D) -> void:
	print("Hit by stick")
	queue_free()
