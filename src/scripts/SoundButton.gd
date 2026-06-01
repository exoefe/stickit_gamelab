# SoundButton.gd
class_name SoundButton
extends Button

@export var disable_click_sound:bool = false

func _ready():
	mouse_entered.connect(AudioManager.play_hover)
	if not disable_click_sound:
		pressed.connect(AudioManager.play_click)
