extends Node

var _checks := 0
var _failures := 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	print("== Mahjong Jackpot Solitaire core tests ==")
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
	_test_prize_catalog()
	_test_prize_manager()
	_test_prize_migration()
	_test_save_v3_migration()
	_test_daily_rewards()
	_test_daily_puzzle_generation()
	_test_mastery_and_time_trials()
	_test_shaders()
	print("")
	if _failures == 0:
		print("PASS: %d checks" % _checks)
		get_tree().quit(0)
	else:
		printerr("FAIL: %d of %d checks failed" % [_failures, _checks])
		get_tree().quit(1)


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


func _snapshot_save_data() -> Dictionary:
	return SaveManager.data.duplicate(true)


func _restore_save_data(snapshot: Dictionary) -> void:
	SaveManager.data = snapshot.duplicate(true)
	SaveManager.save_game()


func _reset_prize_test_state() -> void:
	SaveManager.data["coins"] = 0
	SaveManager.data["unlocks"] = {
		"themes": ["ivory"],
		"backgrounds": ["warm"],
	}
	SaveManager.data["equipped"] = {
		"theme": "ivory",
		"background": "warm",
	}
	SaveManager.data["prize_vault"] = {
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
		"migration_v2_done": true,
	}
	SaveManager.data["version"] = 2
	SaveManager.save_game()


func _test_shaders() -> void:
	for path in [
		"res://scenes/ui/shaders/radial_shine.gdshader",
		"res://scenes/ui/shaders/sparkling_star.gdshader",
		"res://scenes/ui/shaders/god_rays.gdshader",
		"res://scenes/ui/shaders/rarity_aura.gdshader",
		"res://scenes/ui/shaders/prize_foil.gdshader",
		"res://scenes/ui/shaders/vault_glow.gdshader",
	]:
		_check(ResourceLoader.exists(path), "shader exists: %s" % path)
		var shader: Variant = load(path)
		_check(shader is Shader, "shader loads: %s" % path)
	_check(ResourceLoader.exists("res://assets/ui/icon_key.svg"), "golden key icon exists")


func _test_prize_catalog() -> void:
	var all := PrizeCatalog.all()
	var helper_count := PrizeCatalog.HELPER_UPGRADES.size()
	_check_eq(all.size(), 33 + helper_count, "prize catalog has cosmetic + helper prizes")
	_check_eq(PrizeCatalog.themes().size(), 17, "prize catalog has 17 tile sets")
	_check_eq(PrizeCatalog.backgrounds().size(), 16, "prize catalog has 16 backdrops")
	_check_eq(PrizeCatalog.total_count(), 33, "cosmetic prize count matches")
	var key_price := int(PrizeCatalog.KEY_PRICE) if "KEY_PRICE" in PrizeCatalog else int(PrizeCatalog.BOX_PRICE)
	_check_eq(key_price, 1500, "key price is 1500")
	_check_eq(PrizeCatalog.max_price(), 1500, "max prize price is 1500")
	_check(PrizeCatalog.max_price() / Balance.TARGET_COINS_PER_HOUR <= Balance.MAX_UNLOCK_HOURS, "box price fits unlock pacing budget")

	var seen: Dictionary = {}
	var rarity_counts := {"common": 0, "uncommon": 0, "rare": 0, "epic": 0, "legendary": 0}
	var new_theme_count := 0
	var new_background_count := 0
	var legacy_theme_ids := {"ivory": true, "jade": true, "slate": true, "porcelain": true}
	var legacy_background_ids := {"warm": true, "bamboo": true, "dusk": true, "sunrise": true}
	for item in all:
		var id := str(item.get("id", ""))
		_check(not id.is_empty(), "prize has an id")
		_check(not seen.has(id), "prize id is unique: %s" % id)
		seen[id] = true
		var rarity := str(item.get("rarity", ""))
		_check(PrizeRarity.ORDER.has(rarity), "prize rarity is valid: %s" % id)
		rarity_counts[rarity] = int(rarity_counts.get(rarity, 0)) + 1
		var category := str(item.get("category", ""))
		_check(category == "tileset" or category == "background" or category == "helper", "prize category is valid: %s" % id)
		if category == "tileset":
			var base_path := str(item.get("base", ""))
			_check(FileAccess.file_exists(base_path), "tile base asset exists: %s" % base_path)
			_check(not str(item.get("face_tint", "")).is_empty(), "tile has face tint: %s" % id)
			_check(not str(item.get("accent", "")).is_empty(), "tile has accent: %s" % id)
			if not legacy_theme_ids.has(id):
				new_theme_count += 1
		elif category == "helper":
			var kind := str(item.get("kind", ""))
			_check(kind == "undo" or kind == "hint" or kind == "shuffle", "helper upgrade kind is valid: %s" % id)
			_check(int(item.get("amount", 0)) > 0, "helper upgrade amount is positive: %s" % id)
			_check(FileAccess.file_exists(str(item.get("icon", ""))), "helper icon exists: %s" % id)
			rarity_counts[rarity] = int(rarity_counts.get(rarity, 0)) - 1
		else:
			var texture_path := str(item.get("texture", ""))
			_check(FileAccess.file_exists(texture_path), "background asset exists: %s" % texture_path)
			_check(not str(item.get("tint", "")).is_empty(), "background has tint: %s" % id)
			if not legacy_background_ids.has(id):
				new_background_count += 1

	_check_eq(rarity_counts["common"], 10, "common prize count matches")
	_check_eq(rarity_counts["uncommon"], 8, "uncommon prize count matches")
	_check_eq(rarity_counts["rare"], 7, "rare prize count matches")
	_check_eq(rarity_counts["epic"], 6, "epic prize count matches")
	_check_eq(rarity_counts["legendary"], 2, "legendary prize count matches")
	_check_eq(new_theme_count, 13, "13 new tile sets added")
	_check_eq(new_background_count, 12, "12 new backdrops added")

	var weight_sum := 0.0
	for rarity in PrizeRarity.ORDER:
		weight_sum += PrizeRarity.weight(rarity)
	_check(is_equal_approx(weight_sum, 100.0), "rarity odds weights sum to 100")

	_check_eq(PrizeRarity.duplicate_refund("common"), 150, "common duplicate refund")
	_check_eq(PrizeRarity.duplicate_refund("uncommon"), 300, "uncommon duplicate refund")
	_check_eq(PrizeRarity.duplicate_refund("rare"), 600, "rare duplicate refund")
	_check_eq(PrizeRarity.duplicate_refund("epic"), 1200, "epic duplicate refund")
	_check_eq(PrizeRarity.duplicate_refund("legendary"), 3000, "legendary duplicate refund")
	_check_eq(PrizeRarity.particles("common"), 8, "common particle count")
	_check_eq(PrizeRarity.particles("uncommon"), 16, "uncommon particle count")
	_check_eq(PrizeRarity.particles("rare"), 32, "rare particle count")
	_check_eq(PrizeRarity.particles("epic"), 64, "epic particle count")
	_check_eq(PrizeRarity.particles("legendary"), 120, "legendary particle count")
	_check(PrizeRarity.is_at_least("legendary", "rare"), "legendary is at least rare")
	_check(not PrizeRarity.is_at_least("common", "rare"), "common is not at least rare")
	_check(PrizeCatalog.is_starter("ivory"), "ivory is a starter")
	_check(PrizeCatalog.is_starter("warm"), "warm is a starter")
	_check(not PrizeCatalog.is_starter("jade"), "jade is not a starter")


func _test_prize_manager() -> void:
	var snapshot := _snapshot_save_data()
	_reset_prize_test_state()
	PrizeManager.set_seed(12345)

	var progress := PrizeManager.collection_progress()
	_check_eq(int(progress["owned"]), 2, "fresh vault starts with two starters")
	_check_eq(int(progress["total"]), 33, "collection total is 33")

	var odds := PrizeManager.odds()
	_check_eq(int(odds.get("box_cost", odds.get("key_cost", 0))), 1500, "odds report key/box cost")
	_check_eq(int(odds["pity_rare"]), 5, "odds report rare pity")
	_check_eq(int(odds["pity_epic"]), 20, "odds report epic pity")
	_check_eq(int(odds["pity_legendary"]), 80, "odds report legendary pity")
	_check_eq(odds["box_tiers"].size(), 4, "odds report four box tiers")
	_check_eq(int(odds["box_pity_legendary"]), 24, "odds report legendary box pity")

	# Harder levels shift box tier odds toward rarer boxes.
	var early := PrizeManager.box_tier_weights(1)
	var late := PrizeManager.box_tier_weights(150)
	_check(float(early["common"]) > float(late["common"]), "later levels lower common box odds")
	_check(float(late["legendary"]) > float(early["legendary"]), "later levels raise legendary box odds")
	var weight_sum := 0.0
	for tier in PrizeRarity.BOX_ORDER:
		weight_sum += float(late[tier])
	_check(is_equal_approx(weight_sum, 100.0), "box tier weights sum to 100")

	# Level clears and replays each award a key and a queued box.
	var earned := PrizeManager.award_level_box(150, true)
	_check(PrizeRarity.BOX_ORDER.has(str(earned["tier"])), "level clear awards a valid box tier")
	_check_eq(PrizeManager.keys(), 1, "level clear awards one key")
	_check_eq(PrizeManager.next_box_tier(), str(earned["tier"]), "earned box is queued first")
	var replay := PrizeManager.award_level_box(1, false)
	_check_eq(PrizeManager.keys(), 2, "replay also awards a box")
	_check_eq(PrizeManager.free_keys(), 0, "level boxes are not freebies")

	# Only a single key purchase is available.
	SaveManager.data["coins"] = 1500
	SaveManager.data["prize_vault"]["keys"] = 0
	SaveManager.data["prize_vault"]["boxes"] = []
	SaveManager.data["prize_vault"]["free_keys"] = 0
	SaveManager.data["prize_vault"]["free_boxes"] = 0
	SaveManager.save_game()
	_check(not PrizeManager.buy_keys(5), "bulk five-key purchase is removed")
	_check_eq(Economy.coins(), 1500, "rejected bulk purchase spends nothing")
	_check(PrizeManager.buy_keys(1), "buy_keys(1) succeeds with enough coins")
	_check_eq(Economy.coins(), 0, "buying a key spends 1500 J-coins")
	_check_eq(PrizeManager.keys(), 1, "buying a key adds one key")
	var paid_result := PrizeManager.open_box()
	_check(not paid_result.is_empty(), "opening with a bought key returns a result")
	_check(not bool(paid_result.get("used_free_key", paid_result.get("used_free_box", true))), "bought key is not marked free")
	_check(PrizeRarity.BOX_ORDER.has(str(paid_result.get("box_tier", ""))), "open result reports the box tier")
	_check_eq(PrizeManager.keys(), 0, "opening a box consumes one key")
	_check_eq(Economy.coins(), 0, "opening a box does not spend J-coins")
	_check(PrizeCatalog.find(str(paid_result.get("id", ""))).size() > 0, "opened prize exists in catalog")
	_check(paid_result.has("keys_remaining"), "open result reports keys remaining")
	_check(PrizeManager.owns(str(paid_result.get("id", ""))) or bool(paid_result.get("duplicate", false)), "opened prize is owned or refunded as duplicate")

	# Item pity counters advance or reset based on the opened rarity.
	var opened_rarity := str(paid_result.get("rarity", "common"))
	var pity: Dictionary = SaveManager.data.get("prize_vault", {}).get("pity", {})
	if PrizeRarity.is_at_least(opened_rarity, "rare"):
		_check_eq(int(pity.get("rare", -1)), 0, "rare pity resets on rare+")
	if PrizeRarity.is_at_least(opened_rarity, "epic"):
		_check_eq(int(pity.get("epic", -1)), 0, "epic pity resets on epic+")
	if PrizeRarity.is_at_least(opened_rarity, "legendary"):
		_check_eq(int(pity.get("legendary", -1)), 0, "legendary pity resets on legendary")
	for key in ["rare", "epic", "legendary"]:
		if not PrizeRarity.is_at_least(opened_rarity, key):
			_check(int(pity.get(key, 0)) >= 1, "non-guaranteed pity counters advance: %s" % key)

	# Free key path.
	PrizeManager.add_free_keys(1)
	_check_eq(PrizeManager.free_keys(), 1, "free key is credited")
	_check_eq(PrizeManager.keys(), 1, "free key counts toward available keys")
	SaveManager.data["coins"] = 0
	SaveManager.save_game()
	var free_result := PrizeManager.open_box()
	_check(not free_result.is_empty(), "free key opens a box")
	_check(bool(free_result.get("used_free_key", free_result.get("used_free_box", false))), "free key result is marked free")
	_check_eq(Economy.coins(), 0, "free key does not spend coins")
	_check_eq(PrizeManager.keys(), 0, "free key is consumed")

	# Box rarity guarantees minimum item rarity.
	SaveManager.data["prize_vault"]["boxes"] = ["rare", "epic", "legendary"]
	SaveManager.data["prize_vault"]["free_keys"] = 0
	SaveManager.data["prize_vault"]["free_boxes"] = 0
	SaveManager.data["prize_vault"]["pity"] = {"rare": 0, "epic": 0, "legendary": 0}
	SaveManager.save_game()
	var rare_result := PrizeManager.open_box()
	_check(PrizeRarity.is_at_least(str(rare_result.get("rarity", "common")), "rare"), "rare box guarantees rare+ item")
	var epic_result := PrizeManager.open_box()
	_check(PrizeRarity.is_at_least(str(epic_result.get("rarity", "common")), "epic"), "epic box guarantees epic+ item")
	var legendary_result := PrizeManager.open_box()
	_check_eq(str(legendary_result.get("rarity", "common")), "legendary", "legendary box guarantees a legendary item")

	# Box-tier pity guarantees better boxes over time.
	SaveManager.data["prize_vault"]["boxes"] = []
	SaveManager.data["prize_vault"]["box_pity"] = {"rare": 3, "epic": 0, "legendary": 0}
	SaveManager.save_game()
	var pity_tier := PrizeManager.roll_box_tier(1)
	_check(PrizeRarity.is_at_least(pity_tier, "rare"), "box pity forces rare+ box tier")

	# Item pity guarantee.
	SaveManager.data["prize_vault"]["pity"] = {"rare": 4, "epic": 0, "legendary": 0}
	SaveManager.save_game()
	PrizeManager.set_seed(77)
	var pity_roll := PrizeManager.roll()
	_check(PrizeRarity.is_at_least(str(pity_roll.get("rarity", "common")), "rare"), "rare pity forces at least rare")

	# Duplicate path: own every non-starter prize so the next open must refund.
	SaveManager.data["coins"] = 0
	SaveManager.data["prize_vault"]["boxes"] = ["legendary"]
	SaveManager.data["prize_vault"]["free_keys"] = 0
	SaveManager.data["prize_vault"]["free_boxes"] = 0
	SaveManager.data["unlocks"] = {
		"themes": [],
		"backgrounds": [],
	}
	for item in PrizeCatalog.themes():
		(SaveManager.data["unlocks"]["themes"] as Array).append(str(item["id"]))
	for item in PrizeCatalog.backgrounds():
		(SaveManager.data["unlocks"]["backgrounds"] as Array).append(str(item["id"]))
	SaveManager.save_game()
	var coins_before_dupe := Economy.coins()
	var dupe_result := PrizeManager.open_box()
	_check(not dupe_result.is_empty(), "duplicate open returns a result")
	_check(bool(dupe_result.get("duplicate", false)), "owned catalog produces duplicate")
	var expected_refund := PrizeRarity.duplicate_refund(str(dupe_result.get("rarity", "common")))
	_check_eq(int(dupe_result.get("refund", -1)), expected_refund, "duplicate refund matches rarity")
	_check_eq(Economy.coins(), coins_before_dupe + expected_refund, "duplicate refund adds J-coins without charging for the unlock")
	_check_eq(PrizeManager.keys(), 0, "duplicate unlock still consumes the key")
	_check(int(SaveManager.data.get("prize_vault", {}).get("duplicates", 0)) >= 1, "duplicate counter increments")

	_restore_save_data(snapshot)


func _test_prize_migration() -> void:
	var snapshot := _snapshot_save_data()
	SaveManager.data = SaveManager.default_data()
	SaveManager.data["version"] = 1
	SaveManager.data["coins"] = 0
	SaveManager.data["unlocks"] = {
		"themes": ["ivory", "jade", "bronze"],
		"backgrounds": ["warm", "bamboo", "dusk"],
	}
	SaveManager.data["equipped"] = {
		"theme": "jade",
		"background": "dusk",
	}
	SaveManager.data["prize_vault"] = {
		"keys": 0,
		"free_keys": 0,
		"free_boxes": 0,
		"opens": 0,
		"duplicates": 0,
		"pity": {"rare": 0, "epic": 0, "legendary": 0},
		"migration_v2_done": false,
	}
	SaveManager.save_game()

	PrizeManager.migrate_boutique()

	_check_eq(PrizeManager.keys(), 2, "legacy value converts to two complimentary keys")
	_check_eq(PrizeManager.free_keys(), 2, "legacy value is deposited as free keys")
	_check_eq(Economy.coins(), 1000, "legacy remainder becomes J-coins")
	_check(Economy.owns_theme("ivory"), "starter ivory kept after migration")
	_check(Economy.owns_background("warm"), "starter warm kept after migration")
	_check(not Economy.owns_theme("jade"), "legacy jade is no longer directly owned")
	_check(not Economy.owns_theme("bronze"), "legacy bronze is no longer directly owned")
	_check(not Economy.owns_background("bamboo"), "legacy bamboo is no longer directly owned")
	_check(not Economy.owns_background("dusk"), "legacy dusk is no longer directly owned")
	_check_eq(Economy.equipped_theme_id(), "ivory", "migration resets equipped theme")
	_check_eq(Economy.equipped_background_id(), "warm", "migration resets equipped background")
	_check(bool(SaveManager.data.get("prize_vault", {}).get("migration_v2_done", false)), "migration marks vault as migrated")
	_check("key" in SaveManager.load_warning.to_lower(), "migration sets a key-themed player-facing warning")

	# Running migration again should not grant more keys/coins.
	var coins_after := Economy.coins()
	var keys_after := PrizeManager.keys()
	PrizeManager.migrate_boutique()
	_check_eq(Economy.coins(), coins_after, "migration does not repeat coin refund")
	_check_eq(PrizeManager.keys(), keys_after, "migration does not repeat free keys")

	_restore_save_data(snapshot)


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
		_check(["gold", "scatter", "rack_x2", "rack_time", "rack_wild"].has(kind), "bonus kind is known: %s" % kind)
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


func _test_save_v3_migration() -> void:
	var snapshot := _snapshot_save_data()
	var legacy := SaveManager.default_data()
	legacy.erase("daily")
	legacy.erase("mastery")
	legacy.erase("time_trials")
	legacy["version"] = 2
	SaveManager.data = legacy
	SaveManager.save_game()
	SaveManager.load_game()
	_check_eq(SaveManager.data["version"], 3, "v2 save migrates to v3")
	_check(SaveManager.data.has("daily"), "migration adds daily block")
	_check(SaveManager.data.has("mastery"), "migration adds mastery block")
	_check(SaveManager.data.has("time_trials"), "migration adds time_trials block")
	_check(SaveManager.daily_data().has("daily_puzzle_completions"), "migration adds daily puzzle history")
	_check(SaveManager.mastery_data().has("claimed_levels"), "migration adds mastery claims")
	_restore_save_data(snapshot)


func _test_daily_rewards() -> void:
	var snapshot := _snapshot_save_data()
	SaveManager.data["daily"] = SaveManager.default_data()["daily"]
	SaveManager.data["coins"] = 0
	SaveManager.save_game()

	_check_eq(DailyRewards.shift_date("2026-01-01", -1), "2025-12-31", "shift_date handles year boundaries")
	_check_eq(DailyRewards.shift_date("2026-01-01", 1), "2026-01-02", "shift_date advances one day")
	var first := DailyRewards.claim("2026-01-01")
	_check_eq(int(first["streak"]), 1, "first daily claim starts streak 1")
	_check_eq(int(first["total"]), Balance.daily_reward_for_streak(1)["total"], "first reward matches balance formula")
	_check(DailyRewards.claim("2026-01-01").is_empty(), "double claim on same day is blocked")
	_check_eq(Economy.coins(), int(first["total"]), "daily claim grants coins")

	var second := DailyRewards.claim("2026-01-02")
	_check_eq(int(second["streak"]), 2, "consecutive day increments streak")
	_check_eq(str(DailyRewards.daily_data().get("last_claim_date", "")), "2026-01-02", "last claim date is persisted")

	var last_reward: Dictionary = second
	for day in range(3, 29):
		last_reward = DailyRewards.claim("2026-01-%02d" % day)
	_check_eq(int(last_reward["streak"]), 28, "streak is uncapped across 28 consecutive days")
	_check(int(last_reward["total"]) > int(first["total"]), "rewards keep scaling past milestones")
	var seventh := Balance.daily_reward_for_streak(7)
	_check_eq(int(seventh["milestone"]), Balance.DAILY_MILESTONE_BASE, "7th day includes milestone reward")
	var fourteenth := Balance.daily_reward_for_streak(14)
	_check(int(fourteenth["milestone"]) > int(seventh["milestone"]), "milestone reward scales")

	var reset := DailyRewards.claim("2026-02-10")
	_check_eq(int(reset["streak"]), 1, "missed days reset streak to 1")
	_check(DailyRewards.claim("2026-02-09").is_empty(), "backward clock cannot claim")

	var coins_before := Economy.coins()
	var puzzle := DailyRewards.complete_daily_puzzle("2026-02-10", 5000, 90.0, 3)
	_check(bool(puzzle["first_clear"]), "first daily puzzle clear grants reward")
	_check_eq(Economy.coins() - coins_before, Balance.DAILY_PUZZLE_CLEAR_COINS, "daily puzzle grants configured coins")
	_check(DailyRewards.daily_puzzle_done("2026-02-10"), "daily puzzle completion is recorded")
	var replay := DailyRewards.complete_daily_puzzle("2026-02-10", 6000, 80.0, 3)
	_check(not bool(replay["first_clear"]), "replaying daily puzzle does not regrant reward")
	_check_eq(Economy.coins() - coins_before, Balance.DAILY_PUZZLE_CLEAR_COINS, "replay grants no extra coins")
	_restore_save_data(snapshot)


func _test_daily_puzzle_generation() -> void:
	var layout := LevelCatalog.get_layout(Balance.DAILY_PUZZLE_LAYOUT)
	_check(layout != null, "daily mini layout exists")
	if layout == null:
		return
	_check_eq(layout.slots.size(), 24, "daily mini board has 24 tiles")
	_check(layout.validate().is_empty(), "daily mini layout is valid")
	var a := BoardGenerator.generate_for_daily(layout, "2026-01-01")
	var a_again := BoardGenerator.generate_for_daily(layout, "2026-01-01")
	var b := BoardGenerator.generate_for_daily(layout, "2026-01-02")
	_check_eq(a["seed"], a_again["seed"], "daily seed is deterministic for a date")
	_check_eq(a["assignments"], a_again["assignments"], "daily board is deterministic for a date")
	_check(a["seed"] != b["seed"], "different dates get different seeds")
	_check(not Solvability.find_order(layout).is_empty(), "daily mini layout is solvable")


func _test_mastery_and_time_trials() -> void:
	_check_eq(MasteryDefs.level_for_three_stars(0), 1, "mastery starts at level 1")
	_check_eq(MasteryDefs.level_for_three_stars(2), 2, "two 3-star clears raise mastery level")
	_check_eq(MasteryDefs.prestige_index_for_level(1), 0, "first prestige tier is Bronze")
	_check_eq(MasteryDefs.prestige_name_for_level(1), "Bronze", "starting prestige is Bronze")
	_check_eq(MasteryDefs.prestige_index_for_level(11), 1, "prestige advances every 10 mastery levels")
	_check_eq(MasteryDefs.prestige_name_for_level(11), "Silver", "second prestige is Silver")
	_check(MasteryDefs.prestige_name_for_level(111).begins_with("Mythic"), "prestige names continue past the named tiers")
	_check(Balance.time_trial_par_seconds(144) > Balance.time_trial_par_seconds(24), "bigger boards get more par time")
	_check_eq(Balance.time_trial_medal(100.0, 100.0), "gold", "fast clear earns gold")
	_check_eq(Balance.time_trial_medal(50.0, 100.0), "silver", "mid clear earns silver")
	_check_eq(Balance.time_trial_medal(5.0, 100.0), "bronze", "slow clear earns bronze")
	_check(Balance.time_trial_medal_coins("gold") > Balance.time_trial_medal_coins("silver"), "gold pays more than silver")

	var snapshot := _snapshot_save_data()
	SaveManager.data["time_trials"] = {"best": {}}
	SaveManager.save_game()
	_check(SaveManager.record_time_trial(1, 120.0, "bronze"), "first trial time is a record")
	_check(not SaveManager.record_time_trial(1, 150.0, "bronze"), "slower trial time does not replace best")
	_check(SaveManager.record_time_trial(1, 60.0, "gold"), "faster trial time improves record")
	_check_eq(SaveManager.time_trial_record(1)["medal"], "gold", "best medal is retained")
	_restore_save_data(snapshot)
