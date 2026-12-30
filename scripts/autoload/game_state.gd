extends Node

var pending_level_id: int = 1
var pending_resume: Dictionary = {}
var last_result: Dictionary = {}

# normal | daily | time_trial
var pending_mode: String = "normal"
var pending_daily_date: String = ""
var select_time_trial: bool = false


func start_level(level_id: int, resume: Dictionary = {}) -> void:
	pending_level_id = level_id
	pending_resume = resume.duplicate(true)
	pending_mode = "normal"
	pending_daily_date = ""
	SceneRouter.goto_game(level_id, not resume.is_empty())


func start_daily(date_key: String = "") -> void:
	pending_level_id = 0
	pending_resume = {}
	pending_mode = "daily"
	pending_daily_date = date_key if not date_key.is_empty() else DailyRewards.today_key()
	SceneRouter.goto_board()


func start_time_trial(level_id: int) -> void:
	pending_level_id = level_id
	pending_resume = {}
	pending_mode = "time_trial"
	pending_daily_date = ""
	SceneRouter.goto_game(level_id, false)


func resume_saved(resume: Dictionary) -> void:
	pending_resume = resume.duplicate(true)
	var mode := str(resume.get("mode", "normal"))
	pending_mode = mode if mode in ["normal", "time_trial"] else "normal"
	pending_daily_date = ""
	pending_level_id = int(resume.get("level_id", 1))
	SceneRouter.goto_game(pending_level_id, true)


func return_to_map() -> void:
	SceneRouter.goto_level_select()


func return_to_menu() -> void:
	SceneRouter.goto_main_menu()
