extends SceneTree

var _checks := 0
var _failures := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("== Jade Mahjong core tests ==")
	_test_match_rules()
	_test_pair_pool()
	_test_layout_geometry()
	_test_generation_and_solution()
	_test_bonus_tiles()
	_test_matching_tiles()
	_test_shuffle()
	_test_balance()
	_test_combo_defs()
	_test_combo_tracker()
	_test_achievement_defs()
	_test_level_catalog()
	print("")
	if _failures == 0:
		print("PASS: %d checks" % _checks)
		quit(0)
	else:
		printerr("FAIL: %d of %d checks failed" % [_failures, _checks])
		quit(1)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: %s" % message)


func _check_eq(actual: Variant, expected: Variant, message: String) -> void:
	_checks += 1
	if actual != expected:
		_failures += 1
		printerr("FAIL: %s (expected %s, got %s)" % [message, str(expected), str(actual)])


func _tiny_layout(slots: Array) -> LayoutData:
	return LayoutData.from_dict({"id": "tiny", "name": "Tiny", "slots": slots})


func _test_match_rules() -> void:
	_check(MatchRules.is_match("char_1", "char_1"), "identical characters match")
	_check(not MatchRules.is_match("char_1", "char_2"), "different characters do not match")
	_check(MatchRules.is_match("flower_0", "flower_3"), "any flower matches any flower")
	_check(MatchRules.is_match("season_1", "season_2"), "any season matches any season")
	_check(not MatchRules.is_match("flower_0", "season_0"), "flowers do not match seasons")
	_check(MatchRules.is_match("wind_e", "wind_e"), "identical winds match")


func _test_pair_pool() -> void:
	var pool := MatchRules.build_pair_pool()
	_check_eq(pool.size(), 72, "pair pool has 72 pairs")
	var normal_pair_count := 0
	var flower_pairs := 0
	var season_pairs := 0
	for pair in pool:
		var a: String = pair["a"]
		var b: String = pair["b"]
		_check(MatchRules.is_match(a, b), "pool pair matches: %s / %s" % [a, b])
		if a.begins_with("flower_"):
			flower_pairs += 1
		elif a.begins_with("season_"):
			season_pairs += 1
		else:
			normal_pair_count += 1
	_check_eq(normal_pair_count, 68, "68 normal pairs")
	_check_eq(flower_pairs, 2, "2 flower pairs")
	_check_eq(season_pairs, 2, "2 season pairs")


func _test_layout_geometry() -> void:
	var stacked := _tiny_layout([
		{"x": 0, "y": 0, "z": 0},
		{"x": 2, "y": 0, "z": 0},
		{"x": 0, "y": 0, "z": 1},
		{"x": 2, "y": 0, "z": 1},
	])
	_check_eq(stacked.validate().size(), 0, "stacked layout is valid")
	var stacked_model := BoardModel.new()
	var stacked_assignments := {0: "char_1", 1: "char_1", 2: "char_2", 3: "char_2"}
	_check(stacked_model.setup(stacked, stacked_assignments), "stacked model setup")
	_check(not stacked_model.is_free(stacked_model.get_tile(0)), "bottom-left covered")
	_check(not stacked_model.is_free(stacked_model.get_tile(1)), "bottom-right covered")
	_check(stacked_model.is_free(stacked_model.get_tile(2)), "top-left free")
	_check(stacked_model.is_free(stacked_model.get_tile(3)), "top-right free")
	_check(stacked_model.remove_pair(stacked_model.get_tile(2), stacked_model.get_tile(3)), "remove top pair")
	_check(stacked_model.is_free(stacked_model.get_tile(0)), "bottom-left freed")
	_check(stacked_model.is_free(stacked_model.get_tile(1)), "bottom-right freed")

	var row := _tiny_layout([
		{"x": 0, "y": 0, "z": 0},
		{"x": 2, "y": 0, "z": 0},
		{"x": 4, "y": 0, "z": 0},
		{"x": 6, "y": 0, "z": 0},
	])
	var row_model := BoardModel.new()
	row_model.setup(row, {0: "char_1", 1: "char_1", 2: "char_2", 3: "char_2"})
	_check(row_model.is_free(row_model.get_tile(0)), "row left end free")
	_check(not row_model.is_free(row_model.get_tile(1)), "row inner-left blocked both sides")
	_check(not row_model.is_free(row_model.get_tile(2)), "row inner-right blocked both sides")
	_check(row_model.is_free(row_model.get_tile(3)), "row right end free")

	var diagonal := _tiny_layout([
		{"x": 0, "y": 0, "z": 0},
		{"x": 2, "y": 2, "z": 0},
	])
	var diagonal_model := BoardModel.new()
	diagonal_model.setup(diagonal, {0: "char_1", 1: "char_1"})
	_check(diagonal_model.is_free(diagonal_model.get_tile(0)), "diagonal corner does not block")
	_check(diagonal_model.is_free(diagonal_model.get_tile(1)), "diagonal corner tile free")


func _test_generation_and_solution() -> void:
	LevelCatalog.ensure_loaded()
	var levels := LevelCatalog.levels()
	_check(levels.size() >= 10, "at least 10 levels are defined")
	for level in levels:
		var level_id := int(level["id"])
		var layout := LevelCatalog.layout_for_level(level_id)
		_check(layout != null, "level %d has a layout" % level_id)
		if layout == null:
			continue
		_check_eq(layout.validate().size(), 0, "layout %s validates" % layout.id)
		var generated := BoardGenerator.generate_for_level(layout, level_id)
		_check(not generated.is_empty(), "level %d generates" % level_id)
		if generated.is_empty():
			continue
		var order: Array = generated["order"]
		_check_eq(order.size() * 2, layout.slots.size(), "order covers every tile for level %d" % level_id)
		var model := BoardModel.new()
		_check(model.setup(layout, generated["assignments"]), "level %d model setup" % level_id)

		var face_counts: Dictionary = {}
		var group_counts: Dictionary = {}
		for tile in model.tiles:
			face_counts[tile.face_id] = int(face_counts.get(tile.face_id, 0)) + 1
			group_counts[tile.group_id] = int(group_counts.get(tile.group_id, 0)) + 1
		for face_id in face_counts.keys():
			if face_id.begins_with("flower_") or face_id.begins_with("season_"):
				continue
			_check(int(face_counts[face_id]) % 2 == 0, "face count even for %s in level %d" % [face_id, level_id])
		for group_id in group_counts.keys():
			_check(int(group_counts[group_id]) % 2 == 0, "group count even for %s in level %d" % [group_id, level_id])

		var solved := true
		for pair in order:
			var a := model.get_tile(int(pair[0]))
			var b := model.get_tile(int(pair[1]))
			if not model.can_match(a, b):
				solved = false
				break
			model.remove_pair(a, b)
		_check(solved, "generator order is playable for level %d" % level_id)
		_check(model.is_clear(), "generated board clears for level %d" % level_id)

		var hint_model := BoardModel.new()
		hint_model.setup(layout, generated["assignments"])
		var hint := hint_model.hint_pair()
		_check_eq(hint.size(), 2, "hint finds a pair for level %d" % level_id)
		if hint.size() == 2:
			_check(hint_model.can_match(hint[0], hint[1]), "hint pair is legal for level %d" % level_id)


func _test_bonus_tiles() -> void:
	LevelCatalog.ensure_loaded()
	var layout := LevelCatalog.layout_for_level(1)
	_check(layout != null, "bonus test layout exists")
	if layout == null:
		return
	var generated := BoardGenerator.generate_for_level(layout, 1)
	_check(generated.has("bonus_tiles"), "generator emits bonus tiles")
	var bonus: Dictionary = generated.get("bonus_tiles", {})
	_check(bonus.size() > 0, "generated board has bonus tiles")
	var scatter_count := 0
	var gold_count := 0
	var scatter_groups: Dictionary = {}
	for index in bonus.keys():
		_check(int(index) >= 0 and int(index) < layout.slots.size(), "bonus index is valid")
		var kind := str(bonus[index])
		_check(kind == "gold" or kind == "scatter", "bonus kind is known")
		if kind == "scatter":
			scatter_count += 1
			var face := str(generated["assignments"].get(index, ""))
			scatter_groups[MatchRules.group_for(face)] = true
		else:
			gold_count += 1
	_check_eq(scatter_count, 3, "three lanterns are placed on a full board")
	_check_eq(scatter_groups.size(), scatter_count, "lanterns use distinct faces")
	_check(gold_count >= 2, "multiple golden tiles are placed")

	var generated_again := BoardGenerator.generate_for_level(layout, 1)
	_check_eq(str(generated_again["bonus_tiles"]), str(bonus), "bonus placement is deterministic per level")

	var model := BoardModel.new()
	_check(model.setup(layout, generated["assignments"], bonus), "model accepts bonus tiles")
	var model_bonus := 0
	for tile in model.tiles:
		if not tile.bonus.is_empty():
			model_bonus += 1
	_check_eq(model_bonus, bonus.size(), "model carries every bonus tile")

	var state := model.to_dict()
	_check(state.has("bonus"), "board state persists bonus tiles")
	var walkable := model.available_pairs()
	var bonus_pair: Array = []
	for pair in walkable:
		if not pair[0].bonus.is_empty() or not pair[1].bonus.is_empty():
			bonus_pair = pair
			break
	if bonus_pair.is_empty():
		bonus_pair = walkable[0]
	model.remove_pair(bonus_pair[0], bonus_pair[1])
	state = model.to_dict()

	var restored := BoardModel.new()
	restored.setup(layout, generated["assignments"], bonus)
	_check(restored.apply_dict(state), "board state with bonus restores")
	var restored_bonus := 0
	for tile in restored.tiles:
		if not tile.bonus.is_empty():
			restored_bonus += 1
	_check_eq(restored_bonus, bonus.size(), "bonus tiles survive a save round-trip")

	var legacy_state := {"faces": state["faces"], "removed": state["removed"]}
	var legacy := BoardModel.new()
	legacy.setup(layout, generated["assignments"], bonus)
	_check(legacy.apply_dict(legacy_state), "legacy board state without bonus restores")
	var legacy_bonus := 0
	for tile in legacy.tiles:
		if not tile.bonus.is_empty():
			legacy_bonus += 1
	_check_eq(legacy_bonus, bonus.size(), "legacy saves keep generated bonus tiles")


func _test_matching_tiles() -> void:
	LevelCatalog.ensure_loaded()
	var layout := LevelCatalog.layout_for_level(1)
	var generated := BoardGenerator.generate_for_level(layout, 1)
	var model := BoardModel.new()
	_check(model.setup(layout, generated["assignments"], generated.get("bonus_tiles", {})), "matching test board builds")
	_check(model.matching_tiles(null).is_empty(), "matching tiles handles an empty selection")

	var tested := 0
	for tile in model.free_tiles():
		var matches: Array = model.matching_tiles(tile)
		for other in matches:
			_check(other.slot_id != tile.slot_id, "matching tiles never includes itself")
			_check(model.is_free(other), "matching tiles are free")
			_check(model.can_match(tile, other), "matching tiles are legal matches")
		if not matches.is_empty():
			tested += 1
	_check(tested > 0, "free tiles expose their matching partners")


func _test_shuffle() -> void:
	LevelCatalog.ensure_loaded()
	var layout := LevelCatalog.get_layout("pagoda")
	_check(layout != null, "pagoda layout exists")
	if layout == null:
		return
	var generated := BoardGenerator.generate(layout, 4242)
	var model := BoardModel.new()
	_check(model.setup(layout, generated["assignments"]), "shuffle model setup")
	var first_pair := model.available_pairs()
	_check(not first_pair.is_empty(), "initial moves exist")
	if not first_pair.is_empty():
		model.remove_pair(first_pair[0][0], first_pair[0][1])
	var rng := RandomNumberGenerator.new()
	rng.seed = 98765
	_check(model.shuffle(rng), "shuffle succeeds")
	_check(not model.last_shuffle_order.is_empty(), "shuffle stores its solution order")
	var solved := true
	for pair in model.last_shuffle_order:
		var a := model.get_tile(int(pair[0]))
		var b := model.get_tile(int(pair[1]))
		if not model.can_match(a, b):
			solved = false
			break
		model.remove_pair(a, b)
	_check(solved, "shuffled board is solvable")
	_check(model.is_clear(), "shuffled board clears")


func _test_balance() -> void:
	var hours := float(StoreCatalog.max_price()) / Balance.TARGET_COINS_PER_HOUR
	_check(hours <= Balance.MAX_UNLOCK_HOURS, "most expensive unlock is under two hours (%.2f h)" % hours)
	_check_eq(Balance.combo_multiplier(1), 1.0, "first combo is 1x")
	_check(Balance.combo_multiplier(10) > Balance.combo_multiplier(7), "combo ladder keeps climbing")
	_check(Balance.combo_multiplier(72) > Balance.combo_multiplier(50), "combo multiplier keeps climbing past ten")
	_check(Balance.combo_multiplier(1000) > Balance.combo_multiplier(72), "combo multiplier has no hard cap")
	_check_eq(Balance.combo_reward_scale(1), 1.0, "named combos start at full reward")
	_check(Balance.combo_reward_scale(72) > Balance.combo_reward_scale(10), "named combos grow with long chains")
	_check(Balance.points_for_match(72) > Balance.points_for_match(10), "long chains are worth far more points")
	_check(Balance.coins_for_points(100) >= 1, "matches always award at least one coin")
	_check(Balance.jackpot_contribution(100) >= 1, "jackpot grows from every match")


func _test_combo_defs() -> void:
	for id in ComboDefs.order():
		var def := ComboDefs.get_def(str(id))
		_check(not def.is_empty(), "combo def %s exists" % str(id))
		if def.is_empty():
			continue
		_check(not str(def.get("name", "")).is_empty(), "combo %s has a name" % str(id))
		_check(not str(def.get("description", "")).is_empty(), "combo %s has a description" % str(id))
		_check(int(def.get("tier", 0)) >= 1 and int(def.get("tier", 0)) <= 4, "combo %s has a tier" % str(id))
		_check(ResourceLoader.exists(str(def.get("icon", ""))), "combo %s icon exists" % str(id))
	_check_eq(ComboDefs.all().size(), ComboDefs.order().size(), "combo catalog is complete")


func _test_combo_tracker() -> void:
	var suit_tracker := ComboTracker.new()
	suit_tracker.record_match({"face_id": "char_1", "group_id": "char_1"}, 0)
	suit_tracker.record_match({"face_id": "char_2", "group_id": "char_2"}, 400)
	var suit_result := suit_tracker.record_match({"face_id": "char_3", "group_id": "char_3"}, 800)
	_check("big3_suit" in suit_result["combos"], "three same-suit matches trigger BIG 3 monochrome")

	var late_tracker := ComboTracker.new()
	var late_result: Dictionary = {}
	for i in range(12):
		late_result = late_tracker.record_match({"face_id": "char_%d" % (i % 9 + 1), "group_id": "char_%d" % (i % 9 + 1)}, i * 200)
	_check(int(late_result.get("combo_points", 0)) > int(suit_result.get("combo_points", 0)), "named combo rewards scale with the chain")

	var rainbow_tracker := ComboTracker.new()
	rainbow_tracker.record_match({"face_id": "char_1", "group_id": "char_1"}, 0)
	rainbow_tracker.record_match({"face_id": "bamboo_1", "group_id": "bamboo_1"}, 200)
	var rainbow_result := rainbow_tracker.record_match({"face_id": "circle_1", "group_id": "circle_1"}, 400)
	_check("rainbow_suits" in rainbow_result["combos"], "three different suits trigger rainbow suits")

	var quad_tracker := ComboTracker.new()
	quad_tracker.record_match({"face_id": "char_1", "group_id": "char_1"}, 0)
	var quad_result := quad_tracker.record_match({"face_id": "char_1", "group_id": "char_1"}, 400)
	_check("quad" in quad_result["combos"], "two same-face matches trigger a quad")

	var fever_tracker := ComboTracker.new()
	var fever_seen := false
	for i in range(8):
		var face := "circle_%d" % (i % 9 + 1)
		var result := fever_tracker.record_match({"face_id": face, "group_id": face}, i * 300)
		if bool(result["fever_started"]):
			fever_seen = true
			break
	_check(fever_seen, "fast matches fill the heat meter and start fever")

	var jackpot_tracker := ComboTracker.new()
	var jackpot_seen := false
	for i in range(40):
		var suit: String = ["char", "bamboo", "circle"][i % 3]
		var face := "%s_%d" % [suit, (i % 3) + 1]
		var result := jackpot_tracker.record_match({"face_id": face, "group_id": face}, i * 400)
		if bool(result["jackpot"]):
			jackpot_seen = true
			break
	_check(jackpot_seen, "combo charge eventually fills the jackpot")

	var timeout_tracker := ComboTracker.new()
	timeout_tracker.record_match({"face_id": "char_1", "group_id": "char_1"}, 0)
	var timeout_result := timeout_tracker.record_match({"face_id": "char_1", "group_id": "char_1"}, 10000)
	_check_eq(int(timeout_result["chain"]), 1, "chain resets after the combo window")

	var scatter_tracker := ComboTracker.new()
	scatter_tracker.record_match({"face_id": "char_1", "group_id": "char_1", "scatter": 1}, 0)
	scatter_tracker.record_match({"face_id": "char_2", "group_id": "char_2", "scatter": 1}, 200)
	var scatter_result := scatter_tracker.record_match({"face_id": "char_3", "group_id": "char_3", "scatter": 1}, 400)
	_check("scatter_bonus" in scatter_result["combos"], "three scatter tiles light the scatter bonus")

	var wind_tracker := ComboTracker.new()
	for i in range(4):
		var face: String = ["wind_e", "wind_s", "wind_w", "wind_n"][i]
		var result := wind_tracker.record_match({"face_id": face, "group_id": face}, i * 200)
		if i == 3:
			_check("wind_sweep" in result["combos"], "all four winds trigger a wind sweep")

	var flower_tracker := ComboTracker.new()
	flower_tracker.record_match({"face_id": "flower_0", "group_id": "flower"}, 0)
	var flower_result := flower_tracker.record_match({"face_id": "flower_2", "group_id": "flower"}, 200)
	_check("flower_power" in flower_result["combos"], "both flower pairs trigger flower power")

	var golden_tracker := ComboTracker.new()
	var golden_result := golden_tracker.record_match({"face_id": "char_1", "group_id": "char_1", "golden": 1}, 0)
	_check("golden_pair" in golden_result["combos"], "matching a golden tile triggers a golden pair")

	var comeback_tracker := ComboTracker.new()
	comeback_tracker.notify_shuffle(0)
	var comeback_result := comeback_tracker.record_match({"face_id": "char_1", "group_id": "char_1"}, 500)
	_check("comeback" in comeback_result["combos"], "matching soon after a shuffle triggers a comeback")

	var break_tracker := ComboTracker.new()
	break_tracker.record_match({"face_id": "char_1", "group_id": "char_1"}, 0)
	break_tracker.record_match({"face_id": "char_2", "group_id": "char_2"}, 200)
	var heat_before := break_tracker.heat
	break_tracker.break_chain()
	_check_eq(break_tracker.chain, 0, "undo breaks the combo chain")
	_check(break_tracker.recent.is_empty(), "undo clears recent matches")
	_check(break_tracker.heat < heat_before, "undo cools the heat meter")

	var save_tracker := ComboTracker.new()
	save_tracker.record_match({"face_id": "char_1", "group_id": "char_1"}, 0)
	save_tracker.record_match({"face_id": "char_2", "group_id": "char_2"}, 200)
	var state := save_tracker.to_dict()
	var loaded := ComboTracker.new()
	loaded.apply_dict(state)
	_check_eq(loaded.chain, save_tracker.chain, "combo chain round-trips through save data")
	_check_eq(loaded.match_count, save_tracker.match_count, "combo match count round-trips through save data")
	_check(absf(loaded.heat - save_tracker.heat) < 0.01, "combo heat round-trips through save data")

	var shift_tracker := ComboTracker.new()
	shift_tracker.record_match({"face_id": "char_1", "group_id": "char_1"}, 600000)
	shift_tracker.tick(600100)
	var shifted := ComboTracker.new()
	shifted.apply_dict(shift_tracker.to_dict())
	shifted.resume(1000)
	_check_eq(shifted.chain, 1, "resume keeps an active chain")
	_check(shifted.chain_deadline_ms > 1000, "resume rebases the chain deadline")
	_check(shifted.chain_deadline_ms - 1000 <= Balance.COMBO_WINDOW_MS, "resume keeps the remaining combo window")


func _test_achievement_defs() -> void:
	for id in AchievementDefs.order():
		var def := AchievementDefs.get_def(str(id))
		_check(not def.is_empty(), "achievement %s exists" % str(id))
		if def.is_empty():
			continue
		_check(not str(def.get("name", "")).is_empty(), "achievement %s has a name" % str(id))
		_check(not str(def.get("description", "")).is_empty(), "achievement %s has a description" % str(id))
	_check_eq(AchievementDefs.all().size(), AchievementDefs.order().size(), "achievement catalog is complete")


func _test_level_catalog() -> void:
	LevelCatalog.ensure_loaded()
	_check_eq(LevelCatalog.levels().size(), 150, "150 levels are defined")
	for level in LevelCatalog.levels():
		var layout_id := str(level["layout"])
		_check(LevelCatalog.get_layout(layout_id) != null, "layout %s exists" % layout_id)
