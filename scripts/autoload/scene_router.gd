extends Node

const MAIN_MENU := "res://scenes/main_menu.tscn"
const LEVEL_SELECT := "res://scenes/level_select.tscn"
const GAME_BOARD := "res://scenes/game_board.tscn"
const PRIZE_UNBOXING := "res://scenes/prize_unboxing.tscn"
const VAULT := "res://scenes/vault.tscn"
const SETTINGS := "res://scenes/settings.tscn"
const COMBO_CODEX := "res://scenes/combo_codex.tscn"

var _overlay: ColorRect
var _busy := false


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_overlay = ColorRect.new()
	_overlay.color = Color(0.043, 0.031, 0.071, 1.0)
	_overlay.modulate = Color(1, 1, 1, 0)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_overlay)


func goto(path: String) -> void:
	if _busy:
		return
	_busy = true
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var fade_in := create_tween()
	fade_in.tween_property(_overlay, "modulate:a", 1.0, 0.18)
	await fade_in.finished

	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("Unable to change scene to %s (error %d)" % [path, error])
	else:
		await get_tree().process_frame
		await get_tree().process_frame

	var fade_out := create_tween()
	fade_out.tween_property(_overlay, "modulate:a", 0.0, 0.22)
	await fade_out.finished
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false


func goto_main_menu() -> void:
	goto(MAIN_MENU)


func goto_level_select() -> void:
	goto(LEVEL_SELECT)


func goto_prize_unboxing() -> void:
	goto(PRIZE_UNBOXING)


func goto_vault() -> void:
	goto(VAULT)


func goto_settings() -> void:
	goto(SETTINGS)


func goto_combo_codex() -> void:
	goto(COMBO_CODEX)


func goto_game(level_id: int, use_resume: bool = true) -> void:
	GameState.pending_level_id = level_id
	if not use_resume:
		GameState.pending_resume = {}
	goto(GAME_BOARD)


func goto_board() -> void:
	# GameState has already configured pending_mode / pending_level_id / pending_resume.
	goto(GAME_BOARD)
