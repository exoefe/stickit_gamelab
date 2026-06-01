extends CanvasLayer

const MAIN_MENU_SCENE_PATH = "res://src/scenes/main_menu.tscn"

func _ready() -> void:
	visible = false
	pass

func _toggle_pause() -> void:
	if visible:
		AudioManager.play_click()
	else:
		
		AudioManager.play_hover()
	visible = !visible
	get_tree().paused = visible

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)
	

func _on_resume_pressed() -> void:
	_toggle_pause()
