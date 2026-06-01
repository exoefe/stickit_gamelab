extends Node

const MUSIC_DEFAULT_VOLUME:float=-14
const SFX_DEFAULT_VOLUME:float=-10
const UI_DEFAULT_VOLUME:float=-16
const SFX_POOL_SIZE := 12

# Alle lyd effekt navn
enum SFX {MAGIC, JUMP, STICK, LAND, CROW_SILVER, ROCK_SLAP, QUACK, GREATFUL_QUACK}
# Alle UI lyd navn
enum UI {CLICK, HOVER}
# Alle music navn
enum MUSIC {NATURE_AMBIENT, TITLE_SCREEN_MUSIC, BACKGROUND_MUSIC}

const SFX_STREAMS := {
	#SFX.MAGIC: preload("res://src/assets/sound/sfx/universfield-magic-03-278824.wav"),
	SFX.JUMP: preload("res://src/assets/sound/sfx/egne_lyder/SFX/jump.wav"),
	SFX.LAND: preload("res://src/assets/sound/sfx/egne_lyder/SFX/land3.wav"),
	SFX.STICK: preload("res://src/assets/sound/sfx/egne_lyder/SFX/swoosh.wav"),
	SFX.CROW_SILVER: preload("res://src/assets/sound/sfx/egne_lyder/SFX/crow_silver.wav"),
	SFX.ROCK_SLAP: preload("res://src/assets/sound/sfx/egne_lyder/SFX/rock_slap.wav"),
	SFX.QUACK: preload("res://src/assets/sound/sfx/egne_lyder/SFX/quack.wav"),
	SFX.GREATFUL_QUACK: preload("res://src/assets/sound/sfx/egne_lyder/SFX/greatful_quack.wav"),
}
const UI_STREAMS := {
	UI.CLICK: preload("res://src/assets/sound/sfx/egne_lyder/UI_SFX/knekkelyd crunchy_A1-0023.wav"),
	UI.HOVER: preload("res://src/assets/sound/sfx/egne_lyder/UI_SFX/kort_knekk.wav"),
}
const MUSIC_STREAMS := {
	#MUSIC.NATURE_AMBIENT: preload("res://src/assets/sound/music/monume-nature-498024.ogg"),
	MUSIC.TITLE_SCREEN_MUSIC: preload("res://src/assets/sound/music/title_screen_theme.wav"),
	MUSIC.BACKGROUND_MUSIC: preload("res://src/assets/sound/music/background_music.wav")
}

const FOOTSTEP_STREAMS := [
	preload("res://src/assets/sound/sfx/egne_lyder/SFX/step1.wav"),
	preload("res://src/assets/sound/sfx/egne_lyder/SFX/step2.wav"),
	preload("res://src/assets/sound/sfx/egne_lyder/SFX/step3.wav"),
	preload("res://src/assets/sound/sfx/egne_lyder/SFX/step4.wav")
]


# TODO: add footsteps. should be added in the animation panel, which will call a function here

var _music_players := {}
var _current_music = null
var _music_prev_volume := {}
var _music_muted := {}
var _footstep_player: AudioStreamPlayer
var _ui_player_volume_db := UI_DEFAULT_VOLUME
var _active_ui_players: Array[AudioStreamPlayer] = []
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx_player_index := 0
var _last_step_index := -1


func _ready() -> void:
	_footstep_player = AudioStreamPlayer.new()
	_footstep_player.bus = "SFX"
	# Create one AudioStreamPlayer per music track so each can be muted individually
	for music_key in MUSIC_STREAMS.keys():
		var player := AudioStreamPlayer.new()
		player.bus = "Music"
		player.stream = MUSIC_STREAMS[music_key]
		player.volume_db = MUSIC_DEFAULT_VOLUME
		player.finished.connect(_on_music_finished.bind(music_key))
		_music_players[music_key] = player
		add_child(player)
	for _i in range(SFX_POOL_SIZE):
		var sfx_player := AudioStreamPlayer.new()
		sfx_player.bus = "SFX"
		_sfx_players.append(sfx_player)
		add_child(sfx_player)
	add_child(_footstep_player)
	# TODO: load volume from save
	set_music_volume(MUSIC_DEFAULT_VOLUME)
	set_sfx_volume(SFX_DEFAULT_VOLUME)
	set_ui_volume(UI_DEFAULT_VOLUME)


func play_music(music: MUSIC) -> void:
	if not MUSIC_STREAMS.has(music):
		push_warning("AudioManager: missing MUSIC stream for " + str(music))
		return
	if not _music_players.has(music):
		push_warning("AudioManager: no player for music " + str(music))
		return
	var player = _music_players[music]
	player.play()
	_current_music = music


func _on_music_finished(music: MUSIC) -> void:
	# Loop the music if it's still the current track
	if _current_music == music:
		if _music_players.has(music):
			var player = _music_players[music]
			if is_instance_valid(player):
				player.play()


func stop_music(music = null) -> void:
	if music == null:
		for p in _music_players.values():
			if is_instance_valid(p):
				p.stop()
		_current_music = null
		return
	if _music_players.has(music):
		var p = _music_players[music]
		if is_instance_valid(p):
			p.stop()
		if _current_music == music:
			_current_music = null


func play_sfx(sfx: SFX) -> void:
	if not SFX_STREAMS.has(sfx):
		push_warning("AudioManager: missing SFX stream for " + str(sfx))
		return
	if _sfx_players.is_empty():
		push_warning("AudioManager: SFX pool is empty")
		return

	var sfx_player := _sfx_players[_next_sfx_player_index]
	_next_sfx_player_index = (_next_sfx_player_index + 1) % _sfx_players.size()
	sfx_player.stream = SFX_STREAMS[sfx]
	sfx_player.play()


func play_ui(ui: UI) -> void:
	if not UI_STREAMS.has(ui):
		push_warning("AudioManager: missing UI stream for " + str(ui))
		return

	var ui_player := AudioStreamPlayer.new()
	ui_player.bus = "UI"
	ui_player.process_mode = Node.PROCESS_MODE_ALWAYS
	ui_player.volume_db = _ui_player_volume_db
	ui_player.stream = UI_STREAMS[ui]
	ui_player.finished.connect(_on_ui_player_finished.bind(ui_player))
	_active_ui_players.append(ui_player)
	add_child(ui_player)
	ui_player.play()


func play_click() -> void:
	play_ui(UI.CLICK)


func play_hover() -> void:
	play_ui(UI.HOVER)


func play_random_step() -> void:
	if FOOTSTEP_STREAMS.is_empty():
		push_warning("AudioManager: FOOTSTEP_STREAMS is empty")
		return

	var step_index := randi_range(0, FOOTSTEP_STREAMS.size() - 1)
	if FOOTSTEP_STREAMS.size() > 1 and step_index == _last_step_index:
		step_index = (step_index + 1) % FOOTSTEP_STREAMS.size()

	_last_step_index = step_index
	_footstep_player.stream = FOOTSTEP_STREAMS[step_index]
	_footstep_player.play()


func set_music_volume(value: float, music = null) -> void:
	if music == null:
		for p in _music_players.values():
			if is_instance_valid(p):
				p.volume_db = value
	else:
		if _music_players.has(music):
			var p = _music_players[music]
			if is_instance_valid(p):
				p.volume_db = value

func mute_music_track(music: MUSIC) -> void:
	if not _music_players.has(music):
		push_warning("AudioManager: no player to mute for " + str(music))
		return
	var p = _music_players[music]
	if not is_instance_valid(p):
		return
	_music_prev_volume[music] = p.volume_db
	p.volume_db = -80
	_music_muted[music] = true

func unmute_music_track(music: MUSIC) -> void:
	if not _music_players.has(music):
		push_warning("AudioManager: no player to unmute for " + str(music))
		return
	var p = _music_players[music]
	if not is_instance_valid(p):
		return
	var prev = MUSIC_DEFAULT_VOLUME
	if _music_prev_volume.has(music):
		prev = _music_prev_volume[music]
	p.volume_db = prev
	_music_muted[music] = false

func is_music_muted(music: MUSIC) -> bool:
	return _music_muted.get(music, false)


func set_sfx_volume(value: float) -> void:
	for sfx_player in _sfx_players:
		if is_instance_valid(sfx_player):
			sfx_player.volume_db = value
	_footstep_player.volume_db = value


func set_ui_volume(value: float) -> void:
	_ui_player_volume_db = value
	for ui_player in _active_ui_players:
		if is_instance_valid(ui_player):
			ui_player.volume_db = value


func _on_ui_player_finished(ui_player: AudioStreamPlayer) -> void:
	_active_ui_players.erase(ui_player)
	if is_instance_valid(ui_player):
		ui_player.queue_free()
