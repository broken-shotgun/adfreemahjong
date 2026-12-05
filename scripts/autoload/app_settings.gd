extends Node

signal changed

var music_volume: float = 0.55
var sfx_volume: float = 0.8
var vibration: bool = true
var reduce_motion: bool = false
var reduce_flashing: bool = false
var easy_mode: bool = true


func _ready() -> void:
	reload()


func reload() -> void:
	music_volume = clampf(float(SaveManager.get_setting("music", 0.55)), 0.0, 1.0)
	sfx_volume = clampf(float(SaveManager.get_setting("sfx", 0.8)), 0.0, 1.0)
	vibration = bool(SaveManager.get_setting("vibration", true))
	reduce_motion = bool(SaveManager.get_setting("reduce_motion", false))
	reduce_flashing = bool(SaveManager.get_setting("reduce_flashing", false))
	easy_mode = bool(SaveManager.get_setting("easy_mode", true))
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
