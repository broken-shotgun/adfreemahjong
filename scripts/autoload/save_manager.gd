extends Node

signal data_changed

const SAVE_VERSION := 2
const SAVE_PATH := "user://save.json"
const BACKUP_PATH := "user://save.bak.json"
const TEMP_PATH := "user://save.tmp.json"

var data: Dictionary = {}
var load_warning: String = ""


func _ready() -> void:
	load_game()


func default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"coins": 0,
		"unlocks": {
			"themes": ["ivory"],
			"backgrounds": ["warm"],
		},
		"equipped": {
			"theme": "ivory",
			"background": "warm",
		},
		"prize_vault": {
			"keys": 0,
			"boxes": [],
			"free_keys": 0,
			"free_boxes": 0,
			"opens": 0,
			"duplicates": 0,
			"pity": {
				"rare": 0,
				"epic": 0,
				"legendary": 0,
			},
			"box_pity": {
				"rare": 0,
				"epic": 0,
				"legendary": 0,
			},
			"migration_v2_done": false,
		},
		"progress": {
			"highest_unlocked": 1,
			"levels": {},
		},
		"settings": {
			"music": 0.55,
			"sfx": 0.8,
			"vibration": true,
			"reduce_motion": false,
			"reduce_flashing": false,
			"easy_mode": true,
			"text_size": "large",
			"large_tiles": true,
			"high_contrast": true,
			"tile_magnifier": true,
		},
		"stats": {
			"matches": 0,
			"levels_won": 0,
			"coins_earned": 0,
			"hints": 0,
			"shuffles": 0,
			"undos": 0,
			"tutorial_seen": false,
			"best_chain": 0,
			"best_multiplier": 1.0,
			"combos_triggered": 0,
			"jackpots_won": 0,
			"jackpot_coins": 0,
			"golden_matches": 0,
			"scatter_sets": 0,
			"bonus_spins": 0,
		},
		"jackpot_pot": Balance.JACKPOT_SEED,
		"codex": {},
		"achievements": {},
		"helper_upgrades": {
			"undo": 0,
			"hint": 0,
			"shuffle": 0,
		},
		"resume": null,
	}


func load_game() -> void:
	var defaults := default_data()
	var loaded := _read_json(SAVE_PATH)
	if loaded.is_empty():
		loaded = _read_json(BACKUP_PATH)
	if loaded.is_empty():
		loaded = _read_json(TEMP_PATH)
	if loaded.is_empty():
		data = defaults
		return
	data = _merge(defaults, loaded)
	_migrate()
	if int(data.get("version", 0)) < SAVE_VERSION:
		load_warning = "Your save was upgraded to the latest format."
	data["version"] = SAVE_VERSION


func save_game() -> void:
	data["version"] = SAVE_VERSION
	var json := JSON.stringify(data, "\t")
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Unable to write save file: %s" % TEMP_PATH)
		return
	file.store_string(json)
	file.close()

	if FileAccess.file_exists(SAVE_PATH):
		if FileAccess.file_exists(BACKUP_PATH):
			DirAccess.remove_absolute(BACKUP_PATH)
		DirAccess.copy_absolute(SAVE_PATH, BACKUP_PATH)
		DirAccess.remove_absolute(SAVE_PATH)

	var error := DirAccess.rename_absolute(TEMP_PATH, SAVE_PATH)
	if error != OK:
		push_error("Unable to finalize save file (error %d)" % error)
	data_changed.emit()


func get_coins() -> int:
	return int(data.get("coins", 0))


func set_coins(value: int) -> void:
	data["coins"] = maxi(0, value)
	save_game()


func get_setting(key: String, fallback: Variant = null) -> Variant:
	var settings: Dictionary = data.get("settings", {})
	return settings.get(key, fallback)


func set_setting(key: String, value: Variant) -> void:
	var settings: Dictionary = data.get("settings", {})
	settings[key] = value
	data["settings"] = settings
	save_game()


func is_level_cleared(level_id: int) -> bool:
	var levels: Dictionary = data.get("progress", {}).get("levels", {})
	return levels.has(str(level_id))


func level_record(level_id: int) -> Dictionary:
	var levels: Dictionary = data.get("progress", {}).get("levels", {})
	return levels.get(str(level_id), {})


func record_level_result(level_id: int, stars: int, score: int, was_first_clear: bool) -> void:
	var progress: Dictionary = data.get("progress", {})
	var levels: Dictionary = progress.get("levels", {})
	var key := str(level_id)
	var existing: Dictionary = levels.get(key, {})
	var best := maxi(int(existing.get("best_score", 0)), score)
	levels[key] = {
		"cleared": true,
		"stars": maxi(int(existing.get("stars", 0)), stars),
		"best_score": best,
		"first_clear": bool(existing.get("first_clear", was_first_clear)),
	}
	progress["levels"] = levels
	progress["highest_unlocked"] = maxi(int(progress.get("highest_unlocked", 1)), level_id + 1)
	data["progress"] = progress
	if was_first_clear:
		add_stat("levels_won")
	save_game()


func highest_unlocked() -> int:
	return int(data.get("progress", {}).get("highest_unlocked", 1))


func get_resume() -> Variant:
	return data.get("resume", null)


func set_resume(resume_data: Dictionary) -> void:
	data["resume"] = resume_data
	save_game()


func clear_resume() -> void:
	data["resume"] = null
	save_game()


func add_stat(key: String, amount: int = 1) -> void:
	var stats: Dictionary = data.get("stats", {})
	stats[key] = int(stats.get(key, 0)) + amount
	data["stats"] = stats
	save_game()


func stats() -> Dictionary:
	return data.get("stats", {})


func register_combo(combo_id: String, amount: int = 1) -> void:
	var codex: Dictionary = data.get("codex", {})
	codex[combo_id] = int(codex.get(combo_id, 0)) + amount
	data["codex"] = codex


func combo_count(combo_id: String) -> int:
	return int(data.get("codex", {}).get(combo_id, 0))


func codex() -> Dictionary:
	return data.get("codex", {})


func unlock_achievement(achievement_id: String) -> bool:
	var unlocked: Dictionary = data.get("achievements", {})
	if unlocked.has(achievement_id):
		return false
	unlocked[achievement_id] = true
	data["achievements"] = unlocked
	return true


func has_achievement(achievement_id: String) -> bool:
	return bool(data.get("achievements", {}).get(achievement_id, false))


func achievements() -> Dictionary:
	return data.get("achievements", {})


func add_helper_upgrade(kind: String, amount: int = 1) -> int:
	var upgrades: Dictionary = data.get("helper_upgrades", {})
	if not upgrades.has(kind):
		return -1
	var cap := 25
	upgrades[kind] = clampi(int(upgrades.get(kind, 0)) + maxi(0, amount), 0, cap)
	data["helper_upgrades"] = upgrades
	save_game()
	return int(upgrades[kind])


func reset_progress() -> void:
	var settings: Dictionary = data.get("settings", default_data()["settings"]).duplicate(true)
	data = default_data()
	data["settings"] = settings
	save_game()


func _migrate() -> void:
	# Version 1 was the original boutique schema. PrizeManager performs the
	# one-time refund conversion after all autoloads are ready.
	var version := int(data.get("version", 0))
	if version < 1:
		data["version"] = 1
	if version < 2:
		data["version"] = 2
	# Helper limit upgrades (added with per-level helper limits).
	var upgrades: Dictionary = data.get("helper_upgrades", {})
	for k in ["undo", "hint", "shuffle"]:
		upgrades[k] = clampi(int(upgrades.get(k, 0)), 0, 25)
	data["helper_upgrades"] = upgrades
	# Accessibility defaults for existing saves (do not override explicit choices).
	var settings: Dictionary = data.get("settings", {})
	if not settings.has("text_size"):
		settings["text_size"] = "normal"
	if not settings.has("large_tiles"):
		settings["large_tiles"] = false
	if not settings.has("high_contrast"):
		settings["high_contrast"] = false
	if not settings.has("tile_magnifier"):
		settings["tile_magnifier"] = false
	data["settings"] = settings


func _merge(defaults: Variant, loaded: Variant) -> Variant:
	if defaults is Dictionary and loaded is Dictionary:
		var result: Dictionary = defaults.duplicate(true)
		for key in loaded.keys():
			if result.has(key):
				result[key] = _merge(result[key], loaded[key])
			else:
				result[key] = loaded[key]
		return result
	return loaded


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	if text.strip_edges().is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		push_warning("Ignoring corrupt save file: %s" % path)
		return {}
	return parsed
