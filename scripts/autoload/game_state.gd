extends Node

var pending_level_id: int = 1
var pending_resume: Dictionary = {}
var last_result: Dictionary = {}


func start_level(level_id: int, resume: Dictionary = {}) -> void:
	pending_level_id = level_id
	pending_resume = resume.duplicate(true)
	SceneRouter.goto_game(level_id, not resume.is_empty())


func return_to_map() -> void:
	SceneRouter.goto_level_select()


func return_to_menu() -> void:
	SceneRouter.goto_main_menu()
