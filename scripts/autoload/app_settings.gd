extends Node

signal changed

var music_volume: float = 0.55
var sfx_volume: float = 0.8
var vibration: bool = true
var reduce_motion: bool = false
var reduce_flashing: bool = false
var easy_mode: bool = true
var text_size: String = "large"
var large_tiles: bool = true
var high_contrast: bool = true
var tile_magnifier: bool = true


func _ready() -> void:
	reload()


func reload() -> void:
	music_volume = clampf(float(SaveManager.get_setting("music", 0.55)), 0.0, 1.0)
	sfx_volume = clampf(float(SaveManager.get_setting("sfx", 0.8)), 0.0, 1.0)
	vibration = bool(SaveManager.get_setting("vibration", true))
	reduce_motion = bool(SaveManager.get_setting("reduce_motion", false))
	reduce_flashing = bool(SaveManager.get_setting("reduce_flashing", false))
	easy_mode = bool(SaveManager.get_setting("easy_mode", true))
	text_size = str(SaveManager.get_setting("text_size", "large"))
	large_tiles = bool(SaveManager.get_setting("large_tiles", true))
	high_contrast = bool(SaveManager.get_setting("high_contrast", true))
	tile_magnifier = bool(SaveManager.get_setting("tile_magnifier", true))
	changed.emit()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	SaveManager.set_setting("music", music_volume)
	changed.emit()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	SaveManager.set_setting("sfx", sfx_volume)
	changed.emit()


func set_vibration(enabled: bool) -> void:
	vibration = enabled
	SaveManager.set_setting("vibration", vibration)
	changed.emit()


func set_reduce_motion(enabled: bool) -> void:
	reduce_motion = enabled
	SaveManager.set_setting("reduce_motion", reduce_motion)
	changed.emit()


func set_reduce_flashing(enabled: bool) -> void:
	reduce_flashing = enabled
	SaveManager.set_setting("reduce_flashing", reduce_flashing)
	changed.emit()


func set_easy_mode(enabled: bool) -> void:
	easy_mode = enabled
	SaveManager.set_setting("easy_mode", easy_mode)
	changed.emit()


func set_text_size(value: String) -> void:
	var allowed := ["normal", "large", "extra_large"]
	text_size = value if value in allowed else "large"
	SaveManager.set_setting("text_size", text_size)
	changed.emit()


func set_large_tiles(enabled: bool) -> void:
	large_tiles = enabled
	SaveManager.set_setting("large_tiles", large_tiles)
	changed.emit()


func set_high_contrast(enabled: bool) -> void:
	high_contrast = enabled
	SaveManager.set_setting("high_contrast", high_contrast)
	changed.emit()


func set_tile_magnifier(enabled: bool) -> void:
	tile_magnifier = enabled
	SaveManager.set_setting("tile_magnifier", tile_magnifier)
	changed.emit()


func text_scale() -> float:
	match text_size:
		"extra_large":
			return 1.35
		"normal":
			return 1.0
		_:
			return 1.18
