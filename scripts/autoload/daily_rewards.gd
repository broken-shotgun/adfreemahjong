extends Node

signal changed
signal claimed(reward: Dictionary)
signal daily_puzzle_cleared(result: Dictionary)


func _ready() -> void:
	pass


static func date_key_from_dict(date: Dictionary) -> String:
	return "%04d-%02d-%02d" % [int(date.get("year", 0)), int(date.get("month", 0)), int(date.get("day", 0))]


static func today_key() -> String:
	return date_key_from_dict(Time.get_date_dict_from_system())


static func shift_date(date_key: String, days: int) -> String:
	var parts := date_key.split("-")
	if parts.size() != 3:
		return ""
	var y := int(parts[0])
	var m := int(parts[1])
	var d := int(parts[2])
	if y <= 0 or m <= 0 or d <= 0:
		return ""
	var unix := Time.get_unix_time_from_datetime_dict({
		"year": y,
		"month": m,
		"day": d,
		"hour": 12,
		"minute": 0,
		"second": 0,
	})
	return date_key_from_dict(Time.get_date_dict_from_unix_time(unix + days * 86400))


func daily_data() -> Dictionary:
	return SaveManager.daily_data()


func current_streak() -> int:
	return maxi(0, int(daily_data().get("streak", 0)))


func best_streak() -> int:
	return maxi(0, int(daily_data().get("best_streak", 0)))


func can_claim(date_key: String = "") -> bool:
	var today := today_key() if date_key.is_empty() else date_key
	var last := str(daily_data().get("last_claim_date", ""))
	if last == today:
		return false
	# Clock rolled backward: do not award a new streak for an already-seen day.
	if not last.is_empty() and today < last:
		return false
	return last.is_empty() or shift_date(today, -1) == last or today > last


func preview(date_key: String = "") -> Dictionary:
	var today := today_key() if date_key.is_empty() else date_key
	var claimed := not can_claim(today)
	var last := str(daily_data().get("last_claim_date", ""))
	var next_streak := 1
	if not last.is_empty() and shift_date(today, -1) == last and today > last:
		next_streak = current_streak() + 1
	var reward := Balance.daily_reward_for_streak(next_streak)
	reward["can_claim"] = not claimed
	reward["date"] = today
	reward["days_to_milestone"] = Balance.DAILY_MILESTONE_EVERY - (next_streak % Balance.DAILY_MILESTONE_EVERY)
	return reward


func claim(date_key: String = "") -> Dictionary:
	var today := today_key() if date_key.is_empty() else date_key
	if not can_claim(today):
		return {}
	var daily := daily_data()
	var last := str(daily.get("last_claim_date", ""))
	var streak := 1
	if not last.is_empty() and shift_date(today, -1) == last and today > last:
		streak = current_streak() + 1
	var reward := Balance.daily_reward_for_streak(streak)
	daily["last_claim_date"] = today
	daily["streak"] = streak
	daily["best_streak"] = maxi(int(daily.get("best_streak", 0)), streak)
	daily["total_claims"] = int(daily.get("total_claims", 0)) + 1
	SaveManager.data["daily"] = daily
	SaveManager.add_stat("daily_claims")
	Economy.add_coins(int(reward["total"]), "daily_streak")
	reward["can_claim"] = false
	reward["days_to_milestone"] = Balance.DAILY_MILESTONE_EVERY - (streak % Balance.DAILY_MILESTONE_EVERY)
	changed.emit()
	claimed.emit(reward)
	return reward


func daily_puzzle_done(date_key: String = "") -> bool:
	var today := today_key() if date_key.is_empty() else date_key
	var daily := daily_data()
	var completions: Dictionary = daily.get("daily_puzzle_completions", {})
	return completions.has(today)


func daily_puzzle_record(date_key: String = "") -> Dictionary:
	var today := today_key() if date_key.is_empty() else date_key
	var completions: Dictionary = daily_data().get("daily_puzzle_completions", {})
	var entry: Variant = completions.get(today, {})
	return entry if entry is Dictionary else {}


func complete_daily_puzzle(date_key: String, score: int, elapsed: float, stars: int) -> Dictionary:
	var daily := daily_data()
	var completions: Dictionary = daily.get("daily_puzzle_completions", {})
	var first_clear := not completions.has(date_key)
	if first_clear:
		completions[date_key] = {
			"score": score,
			"time": elapsed,
			"stars": stars,
		}
		daily["daily_puzzle_completions"] = completions
		daily["last_daily_puzzle_date"] = date_key
		SaveManager.data["daily"] = daily
		SaveManager.add_stat("daily_puzzles_cleared")
		Economy.add_coins(Balance.DAILY_PUZZLE_CLEAR_COINS, "daily_puzzle")
		if Balance.DAILY_PUZZLE_FIRST_BOX:
			PrizeManager.add_free_keys(1)
		var result := {
			"date": date_key,
			"first_clear": true,
			"coins": Balance.DAILY_PUZZLE_CLEAR_COINS,
			"box": true,
		}
		changed.emit()
		daily_puzzle_cleared.emit(result)
		return result
	return {"date": date_key, "first_clear": false, "coins": 0, "box": false}
