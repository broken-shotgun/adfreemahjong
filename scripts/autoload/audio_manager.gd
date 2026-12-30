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


func play_sfx(sfx_name: String, pitch: float = 1.0, volume_scale: float = 1.0) -> void:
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
	player.pitch_scale = clampf(pitch, 0.25, 4.0)
	player.volume_db = _linear_to_db(AppSettings.sfx_volume * clampf(volume_scale, 0.0, 2.0))
	player.play()


func play_ui_click() -> void:
	play_sfx("click")


func play_match(chain: int = 1) -> void:
	play_sfx("match", 1.0 + minf(float(maxi(chain, 1) - 1), 10.0) * 0.055)


func play_combo(tier: int, chain: int = 1) -> void:
	var base := 1.0 + minf(float(maxi(chain, 1) - 1), 10.0) * 0.05
	play_sfx("coin", base + float(tier) * 0.08, 1.0)
	if tier >= 2:
		play_sfx("win", 0.92 + float(tier) * 0.06, 0.42)


func play_jackpot() -> void:
	play_sfx("win", 0.82, 1.0)
	play_sfx("coin", 1.25, 1.0)
	play_sfx("coin", 1.55, 0.8)


func play_fever() -> void:
	play_sfx("win", 1.12, 0.75)
	play_sfx("coin", 1.3, 0.9)


func play_coin_burst(count: int = 6) -> void:
	var total := clampi(count, 1, 6)
	for i in range(total):
		if i == 0:
			play_sfx("coin", 1.0, 0.9)
			continue
		var timer := get_tree().create_timer(0.05 * float(i))
		timer.timeout.connect(_play_coin_pitch.bind(1.0 + 0.08 * float(i)))


func _play_coin_pitch(pitch: float) -> void:
	play_sfx("coin", pitch, 0.8)


func play_music() -> void:
	if not ResourceLoader.exists(MUSIC_PATH):
		return
	if _music_player.playing:
		return
	var music_stream := load(MUSIC_PATH) as AudioStreamWAV
	if music_stream == null:
		return
	# Ensure gapless looping regardless of the WAV import loop settings.
	# loop_end is in frames; leaving it at 0 makes the loop zero-length and stops playback.
	music_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	music_stream.loop_end = int(round(music_stream.get_length() * float(music_stream.mix_rate)))
	_music_player.stream = music_stream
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
