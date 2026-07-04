extends Node

const MENU_MUSIC: String = "res://assets/audio/music/main_menu_theme.mp3"
const COLLECTION_MUSIC: String = "res://assets/audio/music/collection_menu_theme.mp3"
const DUNGEON_SELECT_MUSIC: String = "res://assets/audio/music/dungeons_choices.mp3"
const DUNGEON_MUSIC: String = "res://assets/audio/music/dungeons_ambiance.mp3"
const BOSS_MUSIC: String = "res://assets/audio/music/final_battle.mp3"
const EVENT_BOSS_MUSIC: String = "res://assets/audio/music/event_boss.mp3"
const VICTORY_JINGLE: String = "res://assets/audio/jingles/victory_dungeon_1.mp3"
const DEFEAT_JINGLE: String = "res://assets/audio/jingles/defeat_dungeon_1.mp3"
const BUTTON_HOVER_SFX: String = "res://assets/audio/sfx/ui_button_hover_metal_latch.ogg"
const OPTIONS_GEAR_HOVER_SFX: String = "res://assets/audio/sfx/ui_options_gear_hover.mp3"
const BUTTON_CLICK_SFX: String = "res://assets/audio/sfx/ui_button_click.mp3"
const CARD_DRAW_SFX: String = "res://assets/audio/sfx/card_draw.ogg"
const CARD_HOVER_SFX: String = "res://assets/audio/sfx/card_hover.ogg"
const BUTTON_HOVER_VOLUME_MULTIPLIER: float = 0.25
const CARD_HOVER_VOLUME_MULTIPLIER: float = 0.45
const BOOSTER_BUY_SFX: Array[String] = [
	"res://assets/audio/sfx/booster_buy_01.mp3",
	"res://assets/audio/sfx/booster_buy_02.mp3",
	"res://assets/audio/sfx/booster_buy_03.mp3",
	"res://assets/audio/sfx/booster_buy_04.mp3",
	"res://assets/audio/sfx/booster_buy_05.mp3"
]

var music_player: AudioStreamPlayer
var jingle_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var button_hover_player: AudioStreamPlayer
var button_click_player: AudioStreamPlayer
var card_hover_player: AudioStreamPlayer
var current_music_path: String = ""
var master_volume: float = 1.0
var music_volume: float = 0.8
var sfx_volume: float = 0.8
var last_button_click_msec: int = -1000
var windowed_size: Vector2i = Vector2i.ZERO
var windowed_position: Vector2i = Vector2i.ZERO

func _ready() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Master"
	add_child(music_player)

	jingle_player = AudioStreamPlayer.new()
	jingle_player.bus = "Master"
	add_child(jingle_player)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.bus = "Master"
	add_child(sfx_player)

	button_hover_player = AudioStreamPlayer.new()
	button_hover_player.bus = "Master"
	add_child(button_hover_player)

	button_click_player = AudioStreamPlayer.new()
	button_click_player.bus = "Master"
	add_child(button_click_player)

	card_hover_player = AudioStreamPlayer.new()
	card_hover_player.bus = "Master"
	add_child(card_hover_player)
	apply_saved_options()

func _exit_tree() -> void:
	# Release decoded streams explicitly so headless runs and application exits
	# do not leave the audio backend holding project resources.
	for player in [music_player, jingle_player, sfx_player, button_hover_player, button_click_player, card_hover_player]:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
			player.free()
	music_player = null
	jingle_player = null
	sfx_player = null
	button_hover_player = null
	button_click_player = null
	card_hover_player = null
	current_music_path = ""

func play_menu() -> void:
	play_music(MENU_MUSIC, true)

func play_collection() -> void:
	play_music(COLLECTION_MUSIC, true)

func play_dungeon_select() -> void:
	play_music(DUNGEON_SELECT_MUSIC, true)

func play_dungeon_combat(is_boss: bool, custom_music: String = "", is_event_boss: bool = false) -> void:
	if is_event_boss:
		play_music(EVENT_BOSS_MUSIC, true)
	elif is_boss:
		play_music(BOSS_MUSIC, true)
	elif custom_music != "":
		play_music(custom_music, true)
	else:
		play_music(DUNGEON_MUSIC, true)

func play_victory() -> void:
	stop_music()
	play_jingle(VICTORY_JINGLE)

func play_defeat() -> void:
	stop_music()
	play_jingle(DEFEAT_JINGLE)

func play_button_hover() -> void:
	play_sfx_on(button_hover_player, BUTTON_HOVER_SFX)

func play_options_gear_hover() -> void:
	play_sfx_on(button_hover_player, OPTIONS_GEAR_HOVER_SFX)

func play_button_click() -> void:
	var now: int = Time.get_ticks_msec()
	if now - last_button_click_msec < 80:
		return
	last_button_click_msec = now
	play_sfx_on(button_click_player, BUTTON_CLICK_SFX)

func play_card_draw() -> void:
	play_sfx(CARD_DRAW_SFX)

func play_card_hover() -> void:
	play_sfx_on(card_hover_player, CARD_HOVER_SFX)

func play_booster_buy() -> void:
	if BOOSTER_BUY_SFX.is_empty():
		return
	play_sfx(BOOSTER_BUY_SFX[randi() % BOOSTER_BUY_SFX.size()])

func play_music(path: String, loop: bool) -> void:
	if jingle_player != null:
		jingle_player.stop()
	if current_music_path == path and music_player.playing:
		return
	var stream: AudioStream = load_stream(path, loop)
	if stream == null:
		return
	current_music_path = path
	music_player.stop()
	music_player.stream = stream
	_apply_player_volumes()
	music_player.play()

func play_jingle(path: String) -> void:
	var stream: AudioStream = load_stream(path, false)
	if stream == null:
		return
	jingle_player.stop()
	jingle_player.stream = stream
	_apply_player_volumes()
	jingle_player.play()

func play_sfx(path: String) -> void:
	play_sfx_on(sfx_player, path)

func play_sfx_on(player: AudioStreamPlayer, path: String) -> void:
	var stream: AudioStream = load_stream(path, false)
	if stream == null or player == null:
		return
	player.stop()
	player.stream = stream
	_apply_player_volumes()
	player.play()

func stop_music() -> void:
	current_music_path = ""
	music_player.stop()

func load_stream(path: String, loop: bool) -> AudioStream:
	if not FileAccess.file_exists(path):
		push_warning("Audio file not found: " + path)
		return null
	var loaded: Resource = load(path)
	if loaded == null:
		push_warning("Audio file could not be loaded. Let Godot import it, then run again: " + path)
		return null
	var stream: AudioStream = loaded as AudioStream
	if stream == null:
		push_warning("Resource is not an AudioStream: " + path)
		return null
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = loop
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop
	return stream

func apply_saved_options() -> void:
	var options: Dictionary = SaveManager.data.get("options", {}) as Dictionary
	set_master_volume(float(options.get("master_volume", master_volume)), false)
	set_music_volume(float(options.get("music_volume", music_volume)), false)
	set_sfx_volume(float(options.get("sfx_volume", sfx_volume)), false)
	var fullscreen: bool = bool(options.get("fullscreen", false))
	_apply_fullscreen(fullscreen)

func set_master_volume(value: float, save: bool = true) -> void:
	master_volume = clamp(value, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), _volume_to_db(master_volume))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), master_volume <= 0.001)
	if save:
		_save_option("master_volume", master_volume)

func set_music_volume(value: float, save: bool = true) -> void:
	music_volume = clamp(value, 0.0, 1.0)
	_apply_player_volumes()
	if save:
		_save_option("music_volume", music_volume)

func set_sfx_volume(value: float, save: bool = true) -> void:
	sfx_volume = clamp(value, 0.0, 1.0)
	_apply_player_volumes()
	if save:
		_save_option("sfx_volume", sfx_volume)

func set_fullscreen(enabled: bool, save: bool = true) -> void:
	_apply_fullscreen(enabled)
	if save:
		_save_option("fullscreen", enabled)

func _apply_fullscreen(enabled: bool) -> void:
	if enabled:
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
			windowed_size = DisplayServer.window_get_size()
			windowed_position = DisplayServer.window_get_position()
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		if windowed_size != Vector2i.ZERO:
			DisplayServer.window_set_size(windowed_size)
		if windowed_position != Vector2i.ZERO:
			DisplayServer.window_set_position(windowed_position)

func _apply_player_volumes() -> void:
	if music_player != null:
		music_player.volume_db = _volume_to_db(music_volume)
	if jingle_player != null:
		jingle_player.volume_db = _volume_to_db(sfx_volume)
	if sfx_player != null:
		sfx_player.volume_db = _volume_to_db(sfx_volume * 0.5)
	if button_hover_player != null:
		button_hover_player.volume_db = _volume_to_db(sfx_volume * BUTTON_HOVER_VOLUME_MULTIPLIER)
	if button_click_player != null:
		button_click_player.volume_db = _volume_to_db(sfx_volume * 0.5)
	if card_hover_player != null:
		card_hover_player.volume_db = _volume_to_db(sfx_volume * CARD_HOVER_VOLUME_MULTIPLIER)

func _volume_to_db(value: float) -> float:
	if value <= 0.001:
		return -80.0
	return linear_to_db(clamp(value, 0.001, 1.0))

func _save_option(key: String, value: Variant) -> void:
	if not SaveManager.data.has("options") or typeof(SaveManager.data["options"]) != TYPE_DICTIONARY:
		SaveManager.data["options"] = {}
	(SaveManager.data["options"] as Dictionary)[key] = value
	SaveManager.save_game()
