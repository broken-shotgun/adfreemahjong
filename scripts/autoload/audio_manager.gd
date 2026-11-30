extends Node

const SFX_PATHS := {
	"select": "res://assets/audio/sfx/select.wav",
	"match": "res://assets/audio/sfx/match.wav",
	"invalid": "res://assets/audio/sfx/invalid.wav",
	"shuffle": "res://assets/audio/sfx/shuffle.wav",
	"coin": "res://assets/audio/sfx/coin.wav",
	"win": "res://assets/audio/sfx/win.wav",
	"click": "res://assets/audio/sfx/click.wav",
}
const MUSIC_PATH := "res://assets/audio/music/ambient.wav"

var _sfx_streams: Dictionary = {}
var _players: Array = []
var _player_index := 0
var _music_player: AudioStreamPlayer
var _music_should_loop := true


func _ready() -> void:
	for i in range(6):
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_players.append(player)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	_music_player.volume_db = -80.0
	add_child(_music_player)
	_music_player.finished.connect(_on_music_finished)
	AppSettings.changed.connect(_apply_volumes)
	_apply_volumes()


func play_sfx(sfx_name: String) -> void:
	if not SFX_PATHS.has(sfx_name):
		return
	var path: String = SFX_PATHS[sfx_name]
	if not ResourceLoader.exists(path):
		return
	if not _sfx_streams.has(path):
		_sfx_streams[path] = load(path)
	var player: AudioStreamPlayer = _players[_player_index]
	_player_index = (_player_index + 1) % _players.size()
	player.stream = _sfx_streams[path]
	player.volume_db = _linear_to_db(AppSettings.sfx_volume)
	player.play()


func play_ui_click() -> void:
	play_sfx("click")


func play_music() -> void:
	if not ResourceLoader.exists(MUSIC_PATH):
		return
	if _music_player.playing:
		return
	_music_player.stream = load(MUSIC_PATH)
	_music_player.volume_db = _linear_to_db(AppSettings.music_volume)
	_music_player.play()


func stop_music() -> void:
	_music_player.stop()


func haptic(milliseconds: int = 18) -> void:
	if not AppSettings.vibration:
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(milliseconds)


func _on_music_finished() -> void:
	if _music_should_loop and _music_player.stream != null:
		_music_player.play()


func _apply_volumes() -> void:
	_music_player.volume_db = _linear_to_db(AppSettings.music_volume)
	if AppSettings.music_volume > 0.001:
		play_music()
	else:
		stop_music()


func _linear_to_db(value: float) -> float:
	if value <= 0.001:
		return -80.0
	return linear_to_db(value)
