extends Node

@export var sfx_menu_select: AudioStream
@export var sfx_menu_confirm: AudioStream

@export var music_lobby: AudioStream
@export var music_character_select: AudioStream
@export var music_battle: AudioStream

@onready var ui_player: AudioStreamPlayer = AudioStreamPlayer.new()
@onready var music_player: AudioStreamPlayer = AudioStreamPlayer.new()

func _ready() -> void:
	add_child(ui_player)
	add_child(music_player)
	music_player.volume_db = -20.0  

func play_menu_select() -> void:
	ui_player.stream = sfx_menu_select
	ui_player.play()

func play_menu_confirm() -> void:
	ui_player.stream = sfx_menu_confirm
	ui_player.play()

func play_music(track: AudioStream) -> void:
	if music_player.stream == track and music_player.playing:
		return
	music_player.stream = track
	music_player.play()
