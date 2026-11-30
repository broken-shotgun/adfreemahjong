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
	_test_shuffle()
	_test_balance()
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
	_check(Balance.combo_multiplier(10) <= 3.0, "combo multiplier is capped")
	_check(Balance.coins_for_points(100) >= 1, "matches always award at least one coin")


func _test_level_catalog() -> void:
	LevelCatalog.ensure_loaded()
	_check_eq(LevelCatalog.levels().size(), 12, "twelve levels are defined")
	for level in LevelCatalog.levels():
		var layout_id := str(level["layout"])
		_check(LevelCatalog.get_layout(layout_id) != null, "layout %s exists" % layout_id)
