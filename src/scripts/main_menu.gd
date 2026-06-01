extends Node2D

const GAME_SCENE = preload("res://src/scenes/main.tscn")

@export var menu_video: VideoStream

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var background_image: TextureRect = get_node_or_null("CanvasLayer/TextureRect") as TextureRect
	var video_player: VideoStreamPlayer = get_node_or_null("CanvasLayer/VideoStreamPlayer") as VideoStreamPlayer
	var active_video: VideoStream = menu_video
	if active_video == null and video_player != null:
		active_video = video_player.stream

	var start_button: BaseButton = get_node_or_null("CanvasLayer/VBoxContainer/start_game") as BaseButton
	if start_button != null:
		start_button.grab_focus()

	if active_video != null and video_player != null:
		if background_image != null:
			background_image.visible = false
		video_player.stream = active_video
		if not video_player.finished.is_connected(_on_menu_video_finished):
			video_player.finished.connect(_on_menu_video_finished)
		video_player.play()
	elif video_player != null:
		video_player.visible = false
		if background_image != null:
			background_image.visible = true
	elif background_image != null:
		background_image.visible = true

	if AudioManager.is_music_muted(AudioManager.MUSIC.TITLE_SCREEN_MUSIC):
		AudioManager.unmute_music_track(AudioManager.MUSIC.TITLE_SCREEN_MUSIC)
	else:
		AudioManager.play_music(AudioManager.MUSIC.TITLE_SCREEN_MUSIC)
	#Start and mute background music
	AudioManager.play_music(AudioManager.MUSIC.BACKGROUND_MUSIC)
	AudioManager.mute_music_track(AudioManager.MUSIC.BACKGROUND_MUSIC)

func _start_game() -> void:
	AudioManager.mute_music_track(AudioManager.MUSIC.TITLE_SCREEN_MUSIC)
	AudioManager.unmute_music_track(AudioManager.MUSIC.BACKGROUND_MUSIC)
	get_tree().change_scene_to_packed(GAME_SCENE)

func _on_start_game_pressed() -> void:
	_start_game()

func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_menu_video_finished() -> void:
	var video_player: VideoStreamPlayer = get_node_or_null("CanvasLayer/VideoStreamPlayer") as VideoStreamPlayer
	if video_player != null:
		video_player.play()
