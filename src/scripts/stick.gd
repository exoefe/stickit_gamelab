extends Area3D

var _player: CharacterBody3D


func _find_player_parent() -> CharacterBody3D:
	var current := get_parent()
	while current != null:
		if current is CharacterBody3D:
			return current as CharacterBody3D
		current = current.get_parent()
	return null


func get_player() -> CharacterBody3D:
	return _player


func _ready() -> void:
	_player = _find_player_parent()
	if _player == null:
		print("[Stick] WARNING: Could not find CharacterBody3D parent!")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _on_body_entered(body: Node) -> void:
	_handle_collision(body)


func _on_area_entered(area: Area3D) -> void:
	_handle_collision(area)


func _handle_collision(collider: Node) -> void:
	if collider == null:
		return
	if _player == null:
		return
	# Only forward the hit if the player actually initiated a pogo
	if not _player.pogo_pending:
		return
	if not collider.is_in_group("stick_interactable"):
		return
	if collider.has_method("on_stick_hit"):
		collider.call("on_stick_hit", self)
	# consume the pending pogo so subsequent collisions don't re-trigger
	_player.pogo_pending = false
	_player.pogo_hold_left = 0.0
