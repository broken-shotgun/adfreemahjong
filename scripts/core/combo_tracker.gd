class_name ComboTracker
extends RefCounted

const FLOWER := "flower"
const SEASON := "season"

var chain := 0
var chain_deadline_ms := 0
var heat := 0.0
var fever_until_ms := 0
var jackpot_charge := 0.0
var recent: Array = []
var match_count := 0
var best_chain := 0
var best_multiplier := 1.0
var last_match_ms := -1000000
var last_tick_ms := 0
var last_shuffle_ms := -1000000
var comeback_pending := false

var level_combo_counts: Dictionary = {}
var last_trigger_match: Dictionary = {}
var winds: Dictionary = {}
var dragons: Dictionary = {}
var flower_pairs := 0
var season_pairs := 0
var scatter_count := 0
var golden_count := 0
var jackpots := 0
var fever_count := 0
var bonus_points := 0
var bonus_coins := 0

var _event_combos: Array = []
var _event_points := 0
var _event_coins := 0
var _event_charge := 0.0


static func suit_for(face_id: String) -> String:
	if face_id.begins_with("flower_"):
		return FLOWER
	if face_id.begins_with("season_"):
		return SEASON
	return face_id.get_slice("_", 0)


func reset() -> void:
	chain = 0
	chain_deadline_ms = 0
	heat = 0.0
	fever_until_ms = 0
	jackpot_charge = 0.0
	recent.clear()
	match_count = 0
	best_chain = 0
	best_multiplier = 1.0
	last_match_ms = -1000000
	last_tick_ms = 0
	last_shuffle_ms = -1000000
	comeback_pending = false
	level_combo_counts.clear()
	last_trigger_match.clear()
	winds.clear()
	dragons.clear()
	flower_pairs = 0
	season_pairs = 0
	scatter_count = 0
	golden_count = 0
	jackpots = 0
	fever_count = 0
	bonus_points = 0
	bonus_coins = 0


func notify_shuffle(now_ms: int) -> void:
	last_shuffle_ms = now_ms
	comeback_pending = true
	chain = 0
	chain_deadline_ms = 0


func break_chain() -> void:
	chain = 0
	chain_deadline_ms = 0
	recent.clear()
	comeback_pending = false
	heat = maxf(0.0, heat - 20.0)
	jackpot_charge = maxf(0.0, jackpot_charge - 4.0)


func is_fever(now_ms: int) -> bool:
	return fever_until_ms > 0 and now_ms < fever_until_ms


func multiplier(now_ms: int) -> float:
	var value := Balance.combo_multiplier(maxi(1, chain))
	if is_fever(now_ms):
		value *= Balance.FEVER_MULT
	return value


func resume(now_ms: int) -> void:
	var reference := maxi(last_tick_ms, last_match_ms)
	if reference > now_ms:
		var shift := now_ms - reference
		chain_deadline_ms += shift
		if fever_until_ms > 0:
			fever_until_ms += shift
		last_shuffle_ms += shift
		for entry in recent:
			if entry is Dictionary:
				entry["at"] = int(entry.get("at", 0)) + shift
	if last_tick_ms > now_ms:
		last_tick_ms = now_ms
	if chain > 0 and now_ms > chain_deadline_ms:
		chain = 0
	if fever_until_ms > 0 and now_ms >= fever_until_ms:
		fever_until_ms = 0
		heat = 0.0


func tick(now_ms: int) -> void:
	if now_ms <= last_tick_ms:
		return
	var delta := float(now_ms - last_tick_ms) / 1000.0
	last_tick_ms = now_ms

	if chain > 0 and now_ms > chain_deadline_ms:
		chain = 0

	if fever_until_ms > 0 and now_ms >= fever_until_ms:
		fever_until_ms = 0
		heat = 0.0
	elif fever_until_ms > 0:
		heat = Balance.HEAT_MAX
	else:
		heat = maxf(0.0, heat - Balance.HEAT_DECAY_PER_SEC * delta)


func record_match(event: Dictionary, now_ms: int) -> Dictionary:
	_event_combos = []
	_event_points = 0
	_event_coins = 0
	_event_charge = 0.0

	var face_id := str(event.get("face_id", ""))
	var group_id := str(event.get("group_id", face_id))
	var suit := str(event.get("suit", suit_for(face_id)))
	var golden_matched := int(event.get("golden", 0))
	var scatter_matched := int(event.get("scatter", 0))

	if chain > 0 and now_ms <= chain_deadline_ms:
		chain += 1
	else:
		chain = 1
	chain_deadline_ms = now_ms + Balance.COMBO_WINDOW_MS
	match_count += 1
	last_match_ms = now_ms
	best_chain = maxi(best_chain, chain)

	recent.append({
		"face": face_id,
		"group": group_id,
		"suit": suit,
		"at": now_ms,
	})
	while recent.size() > 8:
		recent.pop_front()

	if suit == FLOWER:
		flower_pairs += 1
	elif suit == SEASON:
		season_pairs += 1
	elif suit == "wind":
		winds[group_id] = true
	elif suit == "dragon":
		dragons[group_id] = true

	golden_count += golden_matched
	scatter_count += scatter_matched

	var fever_before := is_fever(now_ms)
	var fever_started := false
	if not fever_before:
		heat = minf(Balance.HEAT_MAX, heat + Balance.HEAT_PER_MATCH + minf(float(chain), 6.0) * Balance.HEAT_CHAIN_BONUS)
		if heat >= Balance.HEAT_MAX:
			fever_until_ms = now_ms + Balance.FEVER_DURATION_MS
			heat = Balance.HEAT_MAX
			fever_started = true
			fever_count += 1
	var fever_now := is_fever(now_ms)

	var value := Balance.combo_multiplier(chain)
	if fever_now:
		value *= Balance.FEVER_MULT
	best_multiplier = maxf(best_multiplier, value)

	_detect_combos(now_ms, golden_matched, scatter_matched)

	if fever_started:
		_add("fever", 1)

	jackpot_charge = minf(
		Balance.JACKPOT_CHARGE_MAX,
		jackpot_charge + Balance.JACKPOT_CHARGE_PER_MATCH + _event_charge
	)
	var jackpot_hit := false
	if jackpot_charge >= Balance.JACKPOT_CHARGE_MAX - 0.001:
		jackpot_hit = true
		_add("jackpot", 1)
		jackpot_charge = 0.0
		jackpots += 1

	bonus_points += _event_points
	bonus_coins += _event_coins

	comeback_pending = false

	return {
		"chain": chain,
		"multiplier": value,
		"combo_points": _event_points,
		"combo_coins": _event_coins,
		"combos": _event_combos.duplicate(),
		"fever_started": fever_started,
		"fever_active": fever_now,
		"jackpot": jackpot_hit,
		"heat": heat,
		"jackpot_charge": jackpot_charge,
		"scatter_count": scatter_count,
		"golden_count": golden_count,
		"best_chain": best_chain,
		"best_multiplier": best_multiplier,
	}


func record_clear(now_ms: int) -> Dictionary:
	_event_combos = []
	_event_points = 0
	_event_coins = 0
	_event_charge = 0.0
	if _add_once("clean_finish"):
		bonus_points += _event_points
		bonus_coins += _event_coins
		return {
			"combos": _event_combos.duplicate(),
			"combo_points": _event_points,
			"combo_coins": _event_coins,
			"heat": heat,
			"jackpot_charge": jackpot_charge,
		}
	return {
		"combos": [],
		"combo_points": 0,
		"combo_coins": 0,
		"heat": heat,
		"jackpot_charge": jackpot_charge,
	}


func _detect_combos(now_ms: int, golden_matched: int, scatter_matched: int) -> void:
	var run_suit := _trailing_run("suit")
	var run_group := _trailing_run("group")
	var distinct_suits := _distinct_last3("suit")
	var distinct_groups := _distinct_last3("group")

	if chain >= 3 and run_suit >= 3:
		_add("big3_suit", 3)
	elif chain >= 3 and distinct_suits:
		_add("rainbow_suits", 3)
	elif chain >= 3 and distinct_groups:
		_add("big3_rainbow", 3)

	if run_group >= 2 and _last_not_special():
		_add("quad", 2)

	if run_suit >= 4:
		_add("suit_streak", 4)

	if chain >= 3 and _recent_fast(3):
		_add("speed_demon", 3)

	if comeback_pending and _add_once("comeback"):
		pass

	if winds.size() >= 4:
		_add_once("wind_sweep")
	if dragons.size() >= 3:
		_add_once("dragon_rally")
	if flower_pairs >= 2:
		_add_once("flower_power")
	if season_pairs >= 2:
		_add_once("season_cycle")

	if golden_matched > 0:
		_add("golden_pair", 1)
	if scatter_matched > 0:
		_add("scatter", 1)
	if scatter_count >= 3:
		_add_once("scatter_bonus")


func _add(id: String, cooldown: int = 1) -> bool:
	if not _can_trigger(id, cooldown):
		return false
	var def := ComboDefs.get_def(id)
	if def.is_empty():
		return false
	_event_combos.append(id)
	var reward := Balance.combo_reward_scale(chain)
	var points := int(def.get("points", 0))
	var coins := int(def.get("coins", 0))
	if points > 0:
		_event_points += int(round(float(points) * reward))
	if coins > 0:
		_event_coins += maxi(1, int(round(float(coins) * reward)))
	_event_charge += float(def.get("charge", 0.0))
	level_combo_counts[id] = int(level_combo_counts.get(id, 0)) + 1
	last_trigger_match[id] = match_count
	return true


func _add_once(id: String) -> bool:
	if int(level_combo_counts.get(id, 0)) > 0:
		return false
	return _add(id, 1)


func _can_trigger(id: String, cooldown: int) -> bool:
	if not last_trigger_match.has(id):
		return true
	return match_count - int(last_trigger_match[id]) >= maxi(1, cooldown)


func _trailing_run(key: String) -> int:
	if recent.is_empty():
		return 0
	var last: Dictionary = recent[recent.size() - 1]
	var value := str(last.get(key, ""))
	if value.is_empty():
		return 0
	var run := 0
	for i in range(recent.size() - 1, -1, -1):
		if str(recent[i].get(key, "")) == value:
			run += 1
		else:
			break
	return run


func _distinct_last3(key: String) -> bool:
	if recent.size() < 3:
		return false
	var a := str(recent[recent.size() - 1].get(key, ""))
	var b := str(recent[recent.size() - 2].get(key, ""))
	var c := str(recent[recent.size() - 3].get(key, ""))
	return a != b and b != c and a != c


func _recent_fast(count: int) -> bool:
	if recent.size() < count:
		return false
	var start := recent.size() - count
	for i in range(start + 1, recent.size()):
		if int(recent[i]["at"]) - int(recent[i - 1]["at"]) > Balance.SPEED_MATCH_MS:
			return false
	return true


func _last_not_special() -> bool:
	if recent.is_empty():
		return false
	var suit := str(recent[recent.size() - 1].get("suit", ""))
	return suit != FLOWER and suit != SEASON


func to_dict() -> Dictionary:
	return {
		"chain": chain,
		"chain_deadline_ms": chain_deadline_ms,
		"heat": heat,
		"fever_until_ms": fever_until_ms,
		"jackpot_charge": jackpot_charge,
		"recent": recent.duplicate(true),
		"match_count": match_count,
		"best_chain": best_chain,
		"best_multiplier": best_multiplier,
		"last_match_ms": last_match_ms,
		"last_tick_ms": last_tick_ms,
		"last_shuffle_ms": last_shuffle_ms,
		"comeback_pending": comeback_pending,
		"level_combo_counts": level_combo_counts.duplicate(true),
		"last_trigger_match": last_trigger_match.duplicate(true),
		"winds": winds.duplicate(true),
		"dragons": dragons.duplicate(true),
		"flower_pairs": flower_pairs,
		"season_pairs": season_pairs,
		"scatter_count": scatter_count,
		"golden_count": golden_count,
		"jackpots": jackpots,
		"fever_count": fever_count,
		"bonus_points": bonus_points,
		"bonus_coins": bonus_coins,
	}


func apply_dict(state: Dictionary) -> void:
	reset()
	chain = int(state.get("chain", 0))
	chain_deadline_ms = int(state.get("chain_deadline_ms", 0))
	heat = float(state.get("heat", 0.0))
	fever_until_ms = int(state.get("fever_until_ms", 0))
	jackpot_charge = float(state.get("jackpot_charge", 0.0))
	var raw_recent: Variant = state.get("recent", [])
	if raw_recent is Array:
		for entry in raw_recent:
			if entry is Dictionary:
				recent.append(entry.duplicate(true))
	match_count = int(state.get("match_count", 0))
	best_chain = int(state.get("best_chain", 0))
	best_multiplier = float(state.get("best_multiplier", 1.0))
	last_match_ms = int(state.get("last_match_ms", -1000000))
	last_tick_ms = int(state.get("last_tick_ms", 0))
	last_shuffle_ms = int(state.get("last_shuffle_ms", -1000000))
	comeback_pending = bool(state.get("comeback_pending", false))
	_merge_int_map(level_combo_counts, state.get("level_combo_counts", {}))
	_merge_int_map(last_trigger_match, state.get("last_trigger_match", {}))
	_merge_bool_map(winds, state.get("winds", {}))
	_merge_bool_map(dragons, state.get("dragons", {}))
	flower_pairs = int(state.get("flower_pairs", 0))
	season_pairs = int(state.get("season_pairs", 0))
	scatter_count = int(state.get("scatter_count", 0))
	golden_count = int(state.get("golden_count", 0))
	jackpots = int(state.get("jackpots", 0))
	fever_count = int(state.get("fever_count", 0))
	bonus_points = int(state.get("bonus_points", 0))
	bonus_coins = int(state.get("bonus_coins", 0))


func _merge_int_map(target: Dictionary, raw: Variant) -> void:
	if not (raw is Dictionary):
		return
	for key in raw.keys():
		target[str(key)] = int(raw[key])


func _merge_bool_map(target: Dictionary, raw: Variant) -> void:
	if not (raw is Dictionary):
		return
	for key in raw.keys():
		if bool(raw[key]):
			target[str(key)] = true
