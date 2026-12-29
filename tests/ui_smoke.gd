extends Node

const SCREEN_SIZE := Vector2i(1080, 1920)

var checks := 0
var failures := 0
var vp: SubViewport


func _ready() -> void:
	var backup: Dictionary = SaveManager.data.duplicate(true)
	SaveManager.stats()["tutorial_seen"] = true
	await get_tree().process_frame

	await _audit("res://scenes/main_menu.tscn", "main menu")
	await _audit("res://scenes/level_select.tscn", "level select")
	await _audit("res://scenes/game_board.tscn", "game board", 1)
	await _audit("res://scenes/prize_unboxing.tscn", "prize unboxing")
	await _audit("res://scenes/vault.tscn", "vault")
	await _audit("res://scenes/settings.tscn", "settings")
	await _audit("res://scenes/combo_codex.tscn", "combo codex")
	await _audit_all_levels()

	await _test_vault_tabs_and_filters()
	await _test_level_select_scroll_input()
	await _test_level_select_narrow_layout()
	await _test_prize_unboxing_flow()
	await _test_prize_box_tier_display()
	await _test_vault_equip()
	await _test_reduced_motion_reveal()
	await _test_fire_effects()
	await _test_gameplay()
	await _test_helper_limits_and_deadlock()
	await _test_rack_rules()
	await _test_combo_banner_stack()
	await _test_level_completion()
	await _test_tutorial_overlay()

	SaveManager.data = backup
	SaveManager.save_game()

	print("")
	if failures == 0:
		print("PASS: %d UI smoke checks" % checks)
		get_tree().quit(0)
	else:
		printerr("FAIL: %d of %d UI smoke checks failed" % [failures, checks])
		get_tree().quit(1)


func _audit(path: String, label: String, level_id: int = 0) -> void:
	vp = _make_viewport()
	if level_id > 0:
		GameState.pending_level_id = level_id
		GameState.pending_resume = {}
	var scene: Node = load(path).instantiate()
	vp.add_child(scene)
	await _settle()
	_scan(scene)
	if level_id > 0:
		_audit_game(scene, label)
	await _free_viewport()
	print("AUDITED ", label)


func _audit_all_levels() -> void:
	for level_id in range(1, LevelCatalog.level_count() + 1):
		vp = _make_viewport()
		GameState.pending_level_id = level_id
		GameState.pending_resume = {}
		var game: Node = load("res://scenes/game_board.tscn").instantiate()
		vp.add_child(game)
		await _settle()
		_audit_game(game, "level %d" % level_id)
		await _free_viewport()
	print("AUDITED all levels")


func _snapshot_save_data() -> Dictionary:
	return SaveManager.data.duplicate(true)


func _restore_save_data(snapshot: Dictionary) -> void:
	SaveManager.data = snapshot.duplicate(true)
	SaveManager.save_game()


func _reset_prize_ui_state() -> void:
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
		"pity": {"rare": 0, "epic": 0, "legendary": 0},
		"box_pity": {"rare": 0, "epic": 0, "legendary": 0},
		"migration_v2_done": true,
	}
	SaveManager.data["version"] = 2
	SaveManager.save_game()


func _test_vault_tabs_and_filters() -> void:
	var snapshot := _snapshot_save_data()
	_reset_prize_ui_state()
	vp = _make_viewport()
	var vault: Node = load("res://scenes/vault.tscn").instantiate()
	vp.add_child(vault)
	await _settle()

	var grid: GridContainer = vault.grid
	_check(grid != null, "vault grid exists")
	_check(grid != null and grid.get_child_count() == PrizeCatalog.themes().size(), "vault starts on tile sets and shows every tile set")
	_check(str(vault._tab) == "tileset", "vault starts on the tileset tab")

	vault._switch_tab("background")
	await _settle()
	_check(grid != null and grid.get_child_count() == PrizeCatalog.backgrounds().size(), "vault shows every backdrop")

	vault._switch_filter("legendary")
	await _settle()
	var legendary_backgrounds := 0
	for item in PrizeCatalog.backgrounds():
		if str(item.get("rarity", "")) == "legendary":
			legendary_backgrounds += 1
	_check(grid != null and grid.get_child_count() == legendary_backgrounds, "vault legendary filter reduces backdrop grid")

	vault._switch_filter("all")
	await _settle()
	vault._switch_tab("tileset")
	await _settle()
	_check(grid != null and grid.get_child_count() == PrizeCatalog.themes().size(), "vault returns to full tile set grid")

	var selected: Dictionary = {}
	for item in PrizeCatalog.themes():
		if str(item.get("id", "")) != "ivory":
			selected = item
			break
	if selected.is_empty() and not PrizeCatalog.themes().is_empty():
		selected = PrizeCatalog.themes()[0]
	vault._select_prize(selected)
	await _settle()
	_check(str(vault._selected.get("id", "")) == str(selected.get("id", "")), "selecting a vault card updates selected prize")
	_check(vault.detail_name != null and vault.detail_name.text == str(selected.get("name", "")), "selecting a vault card updates detail name")
	_check(vault.detail_desc != null and vault.detail_desc.text == str(selected.get("description", "")), "selecting a vault card updates detail description")

	await _free_viewport()
	_restore_save_data(snapshot)


func _test_level_select_scroll_input() -> void:
	vp = _make_viewport()
	var screen: Node = load("res://scenes/level_select.tscn").instantiate()
	vp.add_child(screen)
	await _settle()

	var scroll := screen.get("_scroll") as ScrollContainer
	_check(scroll != null, "level select exposes its scroll container")
	if scroll != null:
		_check(scroll.scroll_deadzone > 0.0, "level select scroll uses a touch deadzone")
		_check_eq(scroll.get_v_scroll_bar().mouse_filter, Control.MOUSE_FILTER_STOP, "level select scrollbar remains draggable")
	var grid := screen.get("grid") as Control
	_check(grid != null and grid.mouse_filter == Control.MOUSE_FILTER_PASS, "level select grid passes drag gestures to the scroll container")
	if grid != null:
		var buttons := 0
		var stop_filters := 0
		for node in grid.find_children("*", "Control", true, false):
			if node is BaseButton:
				buttons += 1
			if (node as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
				stop_filters += 1
		_check_eq(buttons, 0, "level select cards do not use drag-blocking buttons")
		_check_eq(stop_filters, 0, "level select scroll content passes touch input through to the scroll container")

		if grid != null and grid.get_child_count() > 0:
			var card := grid.get_child(0) as Control
			var center := card.get_global_rect().get_center()
			var busy_before := SceneRouter._busy
			var level_before := GameState.pending_level_id
			SceneRouter._busy = true
			GameState.pending_level_id = -1
			await _drag_pointer(vp, center, center + Vector2(0, -260))
			_check_eq(GameState.pending_level_id, -1, "dragging over a level card does not launch a level")
			await _tap_pointer(vp, center)
			_check_eq(GameState.pending_level_id, 1, "tapping a level card launches that level")
			SceneRouter._busy = busy_before
			GameState.pending_level_id = level_before

	var col: VBoxContainer = null
	for child in screen.get_children():
		if child is VBoxContainer:
			col = child
			break
	_check(col != null, "level select has a screen column")
	_check(col != null and col.get_combined_minimum_size().x <= vp.size.x,
		"level select column minimum width fits the screen")
	_check(scroll != null and scroll.get_global_rect().end.x <= vp.size.x + 1.0,
		"level select scroll container stays inside the screen")
	_check_level_select_layout(screen as Control, "normal text")

	await _free_viewport()


func _test_level_select_narrow_layout() -> void:
	var text_size_before := AppSettings.text_size
	AppSettings.text_size = "extra_large"
	vp = _make_viewport()
	vp.size = Vector2i(960, 1920)
	var screen: Control = load("res://scenes/level_select.tscn").instantiate()
	vp.add_child(screen)
	await _settle()

	_check_level_select_layout(screen, "extra-large text")

	await _free_viewport()
	AppSettings.text_size = text_size_before


func _check_level_select_layout(screen: Control, label: String) -> void:
	var screen_overflows := 0
	for node in screen.find_children("*", "Control", true, false):
		var control := node as Control
		if control.get_global_rect().end.x > float(vp.size.x) + 1.0:
			screen_overflows += 1
	_check_eq(screen_overflows, 0, "level select fits the screen horizontally (%s)" % label)

	var grid := screen.get("grid") as GridContainer
	if grid == null or grid.get_child_count() < 2:
		return
	var card_overflows := 0
	var row_mismatches := 0
	var bad_gaps := 0
	var separation := float(int(grid.get_theme_constant("h_separation")))
	for idx in grid.get_child_count():
		var card := grid.get_child(idx) as Control
		var rect := card.get_global_rect()
		for node in card.find_children("*", "Control", true, false):
			var child := node as Control
			var child_rect := child.get_global_rect()
			if child_rect.end.y > rect.end.y + 1.0 or child_rect.end.x > rect.end.x + 1.0:
				card_overflows += 1
		if idx + 1 < grid.get_child_count():
			var next_card := grid.get_child(idx + 1) as Control
			var next_rect := next_card.get_global_rect()
			if absf(rect.position.y - next_rect.position.y) < 1.0:
				if absf(rect.size.y - next_rect.size.y) > 1.0:
					row_mismatches += 1
				if absf((next_rect.position.x - rect.end.x) - separation) > 1.0:
					bad_gaps += 1
			elif absf(rect.position.x - next_rect.position.x) < 1.0:
				if absf((next_rect.position.y - rect.end.y) - separation) > 1.0:
					bad_gaps += 1
	_check_eq(card_overflows, 0, "level select card contents fit inside their panels (%s)" % label)
	_check_eq(row_mismatches, 0, "level select cards align to a uniform row height (%s)" % label)
	_check_eq(bad_gaps, 0, "level select grid spacing stays consistent (%s)" % label)


func _push_mouse_button(vp: SubViewport, at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.global_position = at
	event.position = at
	vp.push_input(event)


func _push_mouse_motion(vp: SubViewport, at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.global_position = at
	event.position = at
	vp.push_input(event)


func _drag_pointer(vp: SubViewport, from: Vector2, to: Vector2) -> void:
	_push_mouse_button(vp, from, true)
	for i in range(6):
		_push_mouse_motion(vp, from.lerp(to, float(i + 1) / 6.0))
		await get_tree().process_frame
	_push_mouse_button(vp, to, false)
	await get_tree().process_frame


func _tap_pointer(vp: SubViewport, at: Vector2) -> void:
	_push_mouse_button(vp, at, true)
	await get_tree().process_frame
	_push_mouse_button(vp, at, false)
	await get_tree().process_frame


func _test_prize_unboxing_flow() -> void:
	var snapshot := _snapshot_save_data()
	_reset_prize_ui_state()
	SaveManager.data["coins"] = 3000
	SaveManager.save_game()
	PrizeManager.set_seed(20261219)
	var motion_before := AppSettings.reduce_motion
	AppSettings.set_reduce_motion(true)

	vp = _make_viewport()
	var screen: Node = load("res://scenes/prize_unboxing.tscn").instantiate()
	vp.add_child(screen)
	await _settle()

	_check(screen.coin_label != null, "prize screen shows coin label")
	_check(screen.key_label != null, "prize screen shows key label")
	_check_eq(screen.key_label.text, "x 0", "key counter starts empty")
	_check(screen.buy_button != null, "prize screen exposes buy one key button")
	_check(screen.unlock_button != null, "prize screen exposes unlock one box button")
	_check(not screen.has_method("_buy_five_keys") and not screen.has_method("_unlock_boxes"), "bulk 5-key buttons are removed")

	var coins_before := Economy.coins()
	screen._buy_key()
	await _settle()
	_check_eq(Economy.coins(), coins_before - 1500, "buying a key spends J-coins")
	_check_eq(PrizeManager.keys(), 1, "buying a key adds a key")
	_check(screen.key_label.text.begins_with("x 1"), "key counter updates after buying")

	var opens_before := int(SaveManager.data.get("prize_vault", {}).get("opens", 0))
	var coins_before_unlock := Economy.coins()
	screen._unlock_box()
	await _settle()

	_check_eq(int(SaveManager.data.get("prize_vault", {}).get("opens", 0)), opens_before + 1, "unlocking one box records one open")
	_check_eq(PrizeManager.keys(), 0, "unlocking one box consumes a key")
	_check_eq(Economy.coins(), coins_before_unlock, "unlocking a box does not spend extra J-coins")

	var stage := _find_stage_layer(screen)
	_check(stage != null, "unlocking a box opens the reveal stage")
	if stage != null:
		var labels := _all_label_text(stage)
		_check("PRIZE UNLOCKED" in labels or "DUPLICATE PRIZE" in labels, "reveal stage shows the result heading")
		_check("Added to your vault" in labels or "J-coins consolation" in labels, "reveal stage explains unlock or duplicate refund")
		var close_btn := _find_close_button(stage)
		_check(close_btn != null, "reveal stage has an X dismiss button")
		_check_stage_layout(stage, close_btn)
		if close_btn != null:
			close_btn.pressed.emit()
			await _wait_stage_closed()
	_check(_find_stage_layer(screen) == null, "X dismisses the reveal stage")
	_check(not screen._busy, "dismissing the stage resets the box stage")
	_check_eq(screen.key_label.text, "x 0", "key counter stays accurate after dismissal")

	await _free_viewport()
	AppSettings.set_reduce_motion(motion_before)
	_restore_save_data(snapshot)


func _test_prize_box_tier_display() -> void:
	var snapshot := _snapshot_save_data()
	_reset_prize_ui_state()
	SaveManager.data["prize_vault"]["boxes"] = ["legendary", "epic"]
	SaveManager.data["prize_vault"]["keys"] = 2
	SaveManager.save_game()
	PrizeManager.set_seed(20261219)
	var motion_before := AppSettings.reduce_motion
	AppSettings.set_reduce_motion(false)

	vp = _make_viewport()
	var screen: Node = load("res://scenes/prize_unboxing.tscn").instantiate()
	vp.add_child(screen)
	await _settle()
	_check_eq(screen._box_badge_label.text, "LEGENDARY BOX", "first load shows the queued box tier, not COMMON BOX")
	_check_eq(screen._box_badge_label.theme_type_variation, "RarityLegendaryLabel", "first load styles the badge for the queued box tier")
	_check(screen.tier_label.text.begins_with("LEGENDARY BOX"), "first load tier hint shows the queued box tier")

	screen._unlock_box()
	await get_tree().process_frame
	_check_eq(screen._box_badge_label.text, "LEGENDARY BOX", "opening animation keeps the opened box tier")
	_check_eq(screen._box_badge_label.theme_type_variation, "RarityLegendaryLabel", "opening animation keeps the opened box styling")
	var skip := _find_button(screen, "Skip")
	_check(skip != null, "opening animation shows a Skip button")
	if skip != null:
		skip.pressed.emit()
		await _settle()
	_check_eq(screen._opening_tween, null, "Skip ends the opening tween")
	_check_eq(screen._key_sprite, null, "Skip cleans up the flying key")
	_check(screen._sparkles.is_empty(), "Skip cleans up flight sparkles")

	var stage := _find_stage_layer(screen)
	_check(stage != null, "opened box reaches the reveal stage")
	if stage != null:
		_check("LEGENDARY BOX · LEGENDARY ITEM" in _all_label_text(stage), "reveal stage reports the opened box tier")
		var close_btn := _find_close_button(stage)
		if close_btn != null:
			close_btn.pressed.emit()
			await _wait_stage_closed()
	_check_eq(screen._box_badge_label.text, "EPIC BOX", "box stage advances to the next queued box after the reveal")
	_check_eq(screen._opening_box_tier, "", "opening tier override clears after the reveal")

	await _free_viewport()
	AppSettings.set_reduce_motion(motion_before)
	_restore_save_data(snapshot)


func _test_vault_equip() -> void:
	var snapshot := _snapshot_save_data()
	_reset_prize_ui_state()
	var owned_theme := PrizeCatalog.find_theme("jade")
	if owned_theme.is_empty():
		owned_theme = PrizeCatalog.themes()[1]
	Economy.unlock_prize(str(owned_theme["id"]))
	var owned_background := PrizeCatalog.find_background("bamboo")
	if owned_background.is_empty():
		owned_background = PrizeCatalog.backgrounds()[1]
	Economy.unlock_prize(str(owned_background["id"]))
	SaveManager.save_game()

	vp = _make_viewport()
	var vault: Node = load("res://scenes/vault.tscn").instantiate()
	vp.add_child(vault)
	await _settle()

	vault._switch_tab("tileset")
	await _settle()
	vault._select_prize(owned_theme)
	await _settle()
	vault._equip_selected()
	await _settle()
	_check_eq(Economy.equipped_theme_id(), str(owned_theme["id"]), "vault equips an owned tile set")

	vault._switch_tab("background")
	await _settle()
	vault._select_prize(owned_background)
	await _settle()
	vault._equip_selected()
	await _settle()
	_check_eq(Economy.equipped_background_id(), str(owned_background["id"]), "vault equips an owned backdrop")

	await _free_viewport()
	_restore_save_data(snapshot)


func _test_reduced_motion_reveal() -> void:
	var snapshot := _snapshot_save_data()
	_reset_prize_ui_state()
	var motion_before := AppSettings.reduce_motion
	AppSettings.set_reduce_motion(true)

	vp = _make_viewport()
	var screen: Node = load("res://scenes/prize_unboxing.tscn").instantiate()
	vp.add_child(screen)
	await _settle()

	var result := {
		"id": "royalflush",
		"name": "Royal Flush",
		"description": "A legendary gold-and-violet exhibition set.",
		"category": "tileset",
		"rarity": "legendary",
		"asset_path": "res://assets/tiles/tile_base_royalflush.svg",
		"box_tier": "legendary",
		"duplicate": false,
		"refund": 0,
		"used_free_key": true,
		"keys_remaining": 0,
	}
	screen._spawn_stage(result)
	await _settle()

	var stage := _find_stage_layer(screen)
	_check(stage != null, "reduced-motion reveal opens the prize stage")
	if stage != null:
		var labels := _all_label_text(stage)
		_check("Royal Flush" in labels, "reduced-motion reveal shows prize name")
		_check("PRIZE UNLOCKED" in labels, "reduced-motion reveal shows result heading")
		_check("LEGENDARY BOX" in labels, "reduced-motion reveal shows the box tier")
		_scan(stage)
		var close_btn := _find_close_button(stage)
		_check_stage_layout(stage, close_btn)
		if close_btn != null:
			close_btn.pressed.emit()
			await _wait_stage_closed()
	_check(_find_stage_layer(screen) == null, "reduced-motion stage closes with X")

	await _free_viewport()
	AppSettings.set_reduce_motion(motion_before)
	_restore_save_data(snapshot)


func _find_close_button(root: Node) -> Button:
	if root is Button and root.name == "CloseButton":
		return root as Button
	for child in root.get_children():
		var found := _find_close_button(child)
		if found != null:
			return found
	return null


func _check_stage_layout(stage: Control, close_btn: Button) -> void:
	if close_btn != null:
		_check_eq(close_btn.text, "", "X dismiss button shows only one X (icon, no text)")
		_check(close_btn.icon != null, "X dismiss button uses the close icon")
		_check_eq(close_btn.icon_alignment, HORIZONTAL_ALIGNMENT_CENTER, "X icon is centered in the button")
		_check(close_btn.size.x <= 140.0 and close_btn.size.y <= 140.0, "X button fits its icon tightly")
		var btn_rect := close_btn.get_global_rect()
		_check(btn_rect.end.y >= stage.size.y - 70.0, "X dismiss button is anchored near the bottom of the screen")
		_check(absf(btn_rect.get_center().x - stage.size.x * 0.5) < 6.0, "X dismiss button is horizontally centered")
	var header := stage.find_child("StageHeader", true, false) as Control
	var preview := stage.find_child("StagePreview", true, false) as Control
	if header != null and preview != null:
		_check(preview.get_global_rect().position.y > header.get_global_rect().end.y, "prize preview stays below the reveal header")
		var frame := preview.get_child(0) as Control
		var art := frame.find_child("HBoxContainer", true, false) as Control
		if frame != null and art != null:
			_check(art.get_global_rect().get_center().distance_to(frame.get_global_rect().get_center()) < 8.0, "prize preview is centered in the box window")


func _find_button(root: Node, text: String) -> Button:
	if root is Button and (root as Button).text == text:
		return root as Button
	for child in root.get_children():
		var found := _find_button(child, text)
		if found != null:
			return found
	return null


func _wait_stage_closed() -> void:
	await get_tree().create_timer(0.3).timeout
	await _settle()


func _find_stage_layer(root: Node) -> Control:
	if root is Control and root.name == "PrizeStage":
		return root as Control
	for child in root.get_children():
		var found := _find_stage_layer(child)
		if found != null:
			return found
	return null


func _find_modal_layer(root: Node) -> Control:
	if root is Control and root.name == "ModalLayer":
		return root as Control
	for child in root.get_children():
		var found := _find_modal_layer(child)
		if found != null:
			return found
	return null


func _close_all_modals(root: Node) -> void:
	var layers: Array = []
	_collect_modal_layers(root, layers)
	for layer in layers:
		if is_instance_valid(layer):
			layer.queue_free()


func _collect_modal_layers(node: Node, out: Array) -> void:
	if node is Control and node.name == "ModalLayer":
		out.append(node)
	for child in node.get_children():
		_collect_modal_layers(child, out)


func _test_fire_effects() -> void:
	var motion_before := AppSettings.reduce_motion
	var flashing_before := AppSettings.reduce_flashing
	AppSettings.set_reduce_motion(false)
	AppSettings.set_reduce_flashing(false)

	vp = _make_viewport()
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp.add_child(host)
	var celebration := Celebration.new()
	host.add_child(celebration)
	await _settle()

	celebration.celebrate({
		"combos": ["big3_suit", "golden_pair"],
		"combo_points": 900,
		"combo_coins": 45,
		"chain": 3,
		"scatter_count": 0,
		"golden_count": 1,
		"jackpot": 0,
		"fever_started": false,
	}, Vector2(540, 960), host)
	await get_tree().process_frame
	var combo_fire := _find_fires(celebration)
	var small_power := 0.0
	_check(combo_fire.size() > 0, "a combo bonus spawns fire")
	_check(_fires_stay_on_border(celebration, celebration.size), "combo flames stay on the screen border")
	_check(_find_runes(celebration).size() == 2, "each combo draws a magic rune")
	if not combo_fire.is_empty():
		small_power = combo_fire[0].intensity
		_check(small_power > 0.3, "combo fire has visible intensity")

	celebration.clear_transient()
	await get_tree().process_frame
	celebration.celebrate({
		"combos": ["big3_suit", "golden_pair"],
		"combo_points": 2600,
		"combo_coins": 120,
		"chain": 12,
		"scatter_count": 0,
		"golden_count": 1,
		"jackpot": 0,
		"fever_started": false,
	}, Vector2(540, 960), host)
	await get_tree().process_frame
	var big_fire := _find_fires(celebration)
	_check(_fires_stay_on_border(celebration, celebration.size), "big combo flames stay on the border")
	_check(_find_runes(celebration).size() == 2, "big combos keep their magic runes")
	if small_power > 0.0 and not big_fire.is_empty():
		_check(big_fire[0].intensity > small_power, "bigger combos burn hotter")

	celebration.clear_transient()
	await get_tree().process_frame
	celebration.celebrate({
		"combos": ["scatter"],
		"combo_points": 350,
		"combo_coins": 18,
		"chain": 4,
		"scatter_count": 1,
		"golden_count": 0,
		"jackpot": 0,
		"fever_started": false,
	}, Vector2(540, 960), host)
	await get_tree().process_frame
	var lantern_fire := _find_fires(celebration)
	var lantern_power := 0.0
	_check(lantern_fire.size() > 0, "lighting one lantern starts a little flame")
	_check(_fires_stay_on_border(celebration, celebration.size), "lantern flame stays on the border")
	if not lantern_fire.is_empty():
		lantern_power = lantern_fire[0].intensity
		_check(lantern_fire[0].palette == "lantern", "lantern flame uses the lantern palette")

	celebration.clear_transient()
	await get_tree().process_frame
	celebration.celebrate({
		"combos": ["scatter_bonus"],
		"combo_points": 2200,
		"combo_coins": 120,
		"chain": 10,
		"scatter_count": 3,
		"golden_count": 0,
		"jackpot": 0,
		"fever_started": false,
	}, Vector2(540, 960), host)
	await get_tree().process_frame
	var inferno_fire := _find_fires(celebration)
	_check(inferno_fire.size() >= 9, "lighting every lantern spawns a border inferno")
	_check(_fires_stay_on_border(celebration, celebration.size), "the inferno wraps the screen border")
	if lantern_power > 0.0 and not inferno_fire.is_empty():
		_check(inferno_fire[0].intensity >= lantern_power, "the inferno burns hotter than a single lantern")

	await _free_viewport()
	AppSettings.set_reduce_motion(motion_before)
	AppSettings.set_reduce_flashing(flashing_before)


func _find_fires(root: Node) -> Array:
	var fires: Array = []
	for child in root.get_children():
		if child is FireBurst:
			fires.append(child)
	return fires


func _find_runes(root: Node) -> Array:
	var runes: Array = []
	for child in root.get_children():
		if child is MagicCircle:
			runes.append(child)
	return runes


func _fires_stay_on_border(root: Node, area: Vector2) -> bool:
	var fires := _find_fires(root)
	if fires.is_empty():
		return false
	for fire in fires:
		var center: Vector2 = fire.position + fire.size * 0.5
		var edge := minf(minf(absf(center.x), absf(center.y)), minf(absf(area.x - center.x), absf(area.y - center.y)))
		if edge > 260.0:
			return false
	return true


func _test_gameplay() -> void:
	var easy_before := AppSettings.easy_mode
	AppSettings.set_easy_mode(true)
	vp = _make_viewport()
	GameState.pending_level_id = 1
	GameState.pending_resume = {}
	var game: Node = load("res://scenes/game_board.tscn").instantiate()
	vp.add_child(game)
	await _settle()

	var model: BoardModel = game.model
	_check(model != null, "game board generated")
	if model == null:
		await _free_viewport()
		AppSettings.set_easy_mode(easy_before)
		return

	var pair := model.hint_pair()
	_check(pair.size() == 2, "a free pair is available")
	if pair.size() == 2:
		var coins_before := Economy.coins()
		game._on_tile_pressed(pair[0])
		_check(game.selected_tile != null, "first tap selects a tile")
		var expected_matches: Array = model.matching_tiles(pair[0])
		_check(expected_matches.size() > 0, "selected tile has matching partners")
		_check(game.board_view._match_ids.size() == expected_matches.size(), "easy mode glows matching tiles")
		game._on_tile_pressed(pair[1])
		await get_tree().process_frame
		_check(game.selected_tile == null, "second tap clears the selection")
		_check(game.board_view._match_ids.is_empty(), "matching clears the easy mode glow")
		_check(game.score > 0, "matching adds score")
		_check(Economy.coins() > coins_before, "matching awards J-coins")
		_check(game.history.size() == 1, "matching records undo history")
		_check(SaveManager.get_resume() is Dictionary, "matching saves resume data")

		game._on_undo()
		await get_tree().process_frame
		_check(game.score == 0, "undo restores score")
		_check(game.history.is_empty(), "undo removes history")
		_check(Economy.coins() == coins_before, "undo returns J-coins")

		AppSettings.set_easy_mode(false)
		game._on_tile_pressed(pair[0])
		_check(game.selected_tile != null, "easy mode off still selects tiles")
		_check(game.board_view._match_ids.is_empty(), "easy mode off skips the match glow")
		game._on_tile_pressed(pair[0])
		AppSettings.set_easy_mode(true)

	game._on_hint()
	_check(game.board_view._hint_ids.size() == 2, "hint highlights a pair")
	game._on_shuffle()
	_check(game.history.is_empty(), "shuffle keeps history intact")
	game._on_tile_pressed(model.get_tile(0) if model.get_tile(0) != null else pair[0])
	var board_center: Vector2 = game.board_view.get_global_transform() * (game.board_view.size * 0.5)
	game.celebration.celebrate({
		"combos": ["jackpot"],
		"combo_points": 2500,
		"combo_coins": 500,
		"chain": 12,
		"scatter_count": 0,
		"golden_count": 0,
		"jackpot": 500,
		"fever_started": false,
	}, board_center, game.board_view)
	await get_tree().process_frame
	_check(game.board_view.black_hole != null and game.board_view.black_hole.active, "huge combos open a background black hole")
	if game.board_view.black_hole != null:
		_check(game.board_view.black_hole.get_index() == 0, "black hole renders below the board tiles")
		_check(game.board_view.black_hole.mouse_filter == Control.MOUSE_FILTER_IGNORE, "black hole does not block board input")
		game.board_view.black_hole.close()
	game.celebration.clear_transient()
	await _free_viewport()
	AppSettings.set_easy_mode(easy_before)


func _test_helper_limits_and_deadlock() -> void:
	var snapshot := _snapshot_save_data()
	SaveManager.data["helper_upgrades"] = {"undo": 0, "hint": 0, "shuffle": 0}
	SaveManager.save_game()

	vp = _make_viewport()
	GameState.pending_level_id = 1
	GameState.pending_resume = {}
	var game: Node = load("res://scenes/game_board.tscn").instantiate()
	vp.add_child(game)
	await _settle()

	_check_eq(game.undo_left, Balance.BASE_UNDOS, "level starts with base undo attempts")
	_check_eq(game.hint_left, Balance.BASE_HINTS, "level starts with base hint attempts")
	_check_eq(game.shuffle_left, Balance.BASE_SHUFFLES, "level starts with base shuffle attempts")
	_check_eq(game.undo_button.text, "Undo (%d)" % Balance.BASE_UNDOS, "undo button shows remaining attempts")
	_check_eq(game.hint_button.text, "Hint (%d)" % Balance.BASE_HINTS, "hint button shows remaining attempts")
	_check_eq(game.shuffle_button.text, "Shuffle (%d)" % Balance.BASE_SHUFFLES, "shuffle button shows remaining attempts")

	# Dragging a free tile onto the rack locks it into play without changing the board.
	var free_tile: MahjongTile = null
	for t in game.model.tiles:
		if game.model.is_free(t):
			free_tile = t
			break
	_check(free_tile != null, "board has a free tile to drag")
	if free_tile != null:
		var remaining_before: int = int(game.model.remaining_count())
		var view: TileView = game.board_view.views.get(free_tile.slot_id)
		_check(view != null, "free tile has a view")
		if view != null:
			game._on_tile_drag_started(free_tile)
			var rack_center: Vector2 = game.rack_panel.get_global_rect().get_center()
			game._on_tile_drag_ended(free_tile, rack_center)
			_check(game.selected_tile != null and game.selected_tile.slot_id == free_tile.slot_id, "dragging to the rack locks the tile into play")
			_check_eq(game.model.remaining_count(), remaining_before, "rack lock does not remove tiles")

	game._on_hint()
	_check_eq(game.hint_left, Balance.BASE_HINTS - 1, "hint consumes one attempt")
	_check(game.hint_button.disabled, "hint button disables at zero attempts")
	game._on_hint()
	_check_eq(game.hint_left, 0, "hint attempts cannot go negative")

	game.shuffle_left = 0
	game._show_no_moves_modal("Test deadlock.")
	_check(game.paused, "no-moves modal pauses the game")
	var modal_text := ""
	for node in game._modal["content"].find_children("*", "Button", true, false):
		modal_text += (node as Button).text + "\n"
	for node in game._modal["content"].find_children("*", "Label", true, false):
		modal_text += (node as Label).text + "\n"
	_check("No Moves Left" in modal_text, "no-moves modal has a title")
	_check("Test deadlock." in modal_text, "no-moves modal explains the situation")
	_check("Retry Level" in modal_text and "Level Select" in modal_text, "no-moves modal offers retry and level select")

	await _free_viewport()

	# Persistent helper upgrades stack on top of per-level base attempts.
	var grant := PrizeManager._grant({
		"id": "upgrade_undo",
		"name": "+1 Undo / Level",
		"description": "Start every level with one extra Undo.",
		"category": "helper",
		"rarity": "rare",
		"kind": "undo",
		"amount": 1,
	})
	_check_eq(int(grant.get("upgrade_total", 0)), 1, "helper prize grant reports the new total")
	_check_eq(int(SaveManager.data["helper_upgrades"]["undo"]), 1, "helper upgrade is saved")

	vp = _make_viewport()
	GameState.pending_level_id = 1
	GameState.pending_resume = {}
	game = load("res://scenes/game_board.tscn").instantiate()
	vp.add_child(game)
	await _settle()
	_check_eq(game.undo_left, Balance.BASE_UNDOS + 1, "helper upgrade adds to per-level undo attempts")
	_check_eq(game.hint_left, Balance.BASE_HINTS, "other helper attempts are unchanged")

	await _free_viewport()
	_restore_save_data(snapshot)


func _test_rack_rules() -> void:
	vp = _make_viewport()
	GameState.pending_level_id = 1
	GameState.pending_resume = {}
	var game: Node = load("res://scenes/game_board.tscn").instantiate()
	vp.add_child(game)
	await _settle()

	game.combo = 0
	game._reset_rack()
	_check(game.rack_slots.is_empty(), "rack starts empty")

	# Selecting a tile previews it at the end of the rack; deselecting removes the preview.
	var preview_tile := MahjongTile.new(100, "char_1", "char_1", 0.0, 0.0, 0)
	game._set_rack_preview(preview_tile)
	_check(str(game.rack_preview.get("face_id", "")) == "char_1", "selected tile previews on the rack")
	game._clear_rack_preview()
	_check(game.rack_preview.is_empty(), "deselecting removes the rack preview")

	# A completed pair adds both tiles to the rack.
	var combos: Array = []
	var first_result: Dictionary = game._apply_rack_match(preview_tile, preview_tile, combos)
	_check(game.rack_slots.size() == 2 and game.rack_group == "char_1", "a pair adds both tiles to the rack")
	_check(int(first_result.get("points", 0)) > 0, "rack matches award points")
	_check(combos.has("rack_trio") == false, "rack halfway combo waits for three slots")

	var second_result: Dictionary = game._apply_rack_match(preview_tile, preview_tile, combos)
	_check(combos.has("rack_trio"), "filling half the rack awards the halfway combo")
	_check(int(second_result.get("combo_points", 0)) > 0, "rack combos add combo points")

	var fill_result: Dictionary = game._apply_rack_match(preview_tile, preview_tile, combos)
	_check(combos.has("rack_streak"), "three same-set matches award the streak combo")
	_check(bool(fill_result.get("filled", false)), "matching the same set fills the rack")
	_check(int(fill_result.get("fill_bonus", 0)) > 0, "filling the rack awards a bonus")
	_check(combos.has("rack_full"), "filling the rack awards the full house combo")
	_check(game.rack_slots.is_empty(), "rack clears after the fill bonus")

	# A different tile set resets the rack unless a guard is active.
	game._apply_rack_match(preview_tile, preview_tile, [])
	var other := MahjongTile.new(101, "char_2", "char_2", 0.0, 0.0, 0)
	var reset_result: Dictionary = game._apply_rack_match(other, other, [])
	_check(bool(reset_result.get("reset", false)), "a new tile set resets the rack")
	_check(game.rack_slots.size() == 2 and game.rack_group == "char_2", "new set starts a fresh rack")

	game.rack_effects["grace"] = 1
	var protected_result: Dictionary = game._apply_rack_match(preview_tile, preview_tile, [])
	_check(bool(protected_result.get("protected", false)), "grace protects the rack from an off-type match")
	_check(game.rack_group == "char_2", "protected rack keeps its set")
	_check_eq(int(game.rack_effects["grace"]), 0, "grace is consumed when protecting")

	game.combo = Balance.RACK_COMBO_GRACE_CHAIN
	game._apply_rack_match(other, other, [])
	_check(int(game.rack_effects["grace"]) >= 1, "a high combo grants rack protection")

	# Existing combos feed rack tokens and effects.
	game._reset_rack()
	game.combo = 0
	var boosted_combos: Array = ["big3_suit", "fever"]
	game._apply_rack_match(other, other, boosted_combos)
	_check(int(game.rack_effects["grace"]) >= 1, "existing suit combos grant rack guard")
	_check(int(game.rack_effects["x2_matches"]) >= 1, "existing fever/jackpot combos grant rack x2")
	_check(game.rack_slots.size() > 2, "existing combos add extra rack tokens")

	var saved: Dictionary = game._rack_state()
	game._load_rack_state({"rack": saved})
	_check(game.rack_group == str(saved.get("group", "")), "rack group round-trips through save data")
	_check(game.rack_slots.size() == saved["slots"].size(), "rack slots round-trip through save data")
	game._load_rack_state({"rack": {"slots": [{"face_id": "char_1", "age": 2}], "effects": {"x2_moves": 2, "time_moves": 1, "wild_moves": 1}}})
	_check(int(game.rack_effects["x2_matches"]) == 2, "legacy x2 effect migrates")
	_check(int(game.rack_effects["grace"]) == 1, "legacy time effect migrates to guard")
	_check(int(game.rack_effects["wild_matches"]) == 1, "legacy wild effect migrates")

	# Floating score popups render above the board, not inside the scrolling board view.
	game._spawn_score_popup(1234, game.board_view.size * 0.5)
	var popup: Control = game._popup_layer.get_child(game._popup_layer.get_child_count() - 1)
	_check(popup.get_parent() == game._popup_layer, "score popup is parented to the overlay layer")
	_check(game._popup_layer.z_index > game.celebration.z_index, "score popup layer is above celebration effects")
	_check(popup.get_global_rect().intersects(Rect2(Vector2.ZERO, Vector2(SCREEN_SIZE))), "score popup is on screen")
	await _free_viewport()


func _test_combo_banner_stack() -> void:
	vp = _make_viewport()
	var celebration: Control = Celebration.new()
	vp.add_child(celebration)
	await _settle()

	for i in range(20):
		celebration._banner("COMBO %d" % i, Color.WHITE, Vector2(540, 960), 2)
	await _settle()

	var base_y := celebration.size.y * 0.40 - float(celebration.BANNER_HEIGHT) * 0.5
	var stack: Array = celebration._banner_stack
	_check(stack.size() > 0, "combo banners remain in a stack")
	_check(stack.size() < 20, "old combo alerts are dismissed before leaving the screen")
	var newest: Label = stack.back()["label"]
	_check(absf(newest.position.y - base_y) < 1.0, "new combo alert stays centered")
	var last_y := INF
	var ordered := true
	var inside := true
	for entry in stack:
		var label: Label = entry["label"]
		if label.position.y >= last_y:
			ordered = false
		if label.position.y + float(celebration.BANNER_HEIGHT) > celebration.size.y:
			inside = false
		last_y = label.position.y
	_check(ordered, "older combo alerts are pushed progressively down")
	_check(inside, "visible combo alerts stay within the screen")
	await _free_viewport()


func _test_level_completion() -> void:
	vp = _make_viewport()
	GameState.pending_level_id = 1
	GameState.pending_resume = {}
	var game: Node = load("res://scenes/game_board.tscn").instantiate()
	vp.add_child(game)
	await _settle()

	var guard := 0
	while not game.completed and guard < 500:
		if game.model.is_clear():
			break
		var pair: Array = game.model.hint_pair()
		if pair.is_empty():
			game._on_shuffle()
		else:
			game._on_tile_pressed(pair[0])
			game._on_tile_pressed(pair[1])
		await get_tree().process_frame
		guard += 1

	_check(game.completed, "level completes after clearing every pair")
	_check(SaveManager.is_level_cleared(1), "completion records the level")
	_check(SaveManager.get_resume() == null, "completion clears saved resume")
	_check(game.history.size() > 20, "completion exercised the match history")

	await get_tree().create_timer(1.8).timeout
	_check(game.session_spin_bonus > 0, "completion awards a bonus spin")
	_check(game._modal_active(), "completion opens the results modal")
	var modal_text := _all_label_text(game._modal["content"])
	_check("Arrangement Complete" in modal_text, "results modal shows the completion title")
	_check("Bonus spin" in modal_text, "results modal shows the bonus spin")
	_check("J-coins earned" in modal_text, "results modal shows earned J-coins")
	_check("Prize box earned" in modal_text, "results modal shows the earned prize box tier")
	_check(PrizeManager.keys() > 0, "completing a level grants a key and a box")
	await _free_viewport()


func _test_tutorial_overlay() -> void:
	SaveManager.stats()["tutorial_seen"] = false
	vp = _make_viewport()
	GameState.pending_level_id = 1
	GameState.pending_resume = {}
	var game: Node = load("res://scenes/game_board.tscn").instantiate()
	vp.add_child(game)
	await _settle()

	_check(game._modal_active(), "first level opens the tutorial")
	if game._modal_active():
		var layer: Control = game._modal["layer"]
		var max_tile_z := 0
		for view in game.board_view.views.values():
			max_tile_z = maxi(max_tile_z, view.z_index)
		_check(layer.z_index >= UI.OVERLAY_Z, "tutorial overlay uses the top UI layer")
		_check(layer.z_index > max_tile_z, "tutorial overlay renders above board tiles")
		_check(game._modal["dim"].mouse_filter == Control.MOUSE_FILTER_STOP, "tutorial overlay blocks board input while open")

	await _free_viewport()
	SaveManager.stats()["tutorial_seen"] = true


func _all_label_text(root: Node) -> String:
	var text := ""
	if root is Label:
		text += (root as Label).text + "\n"
	elif root is Button:
		text += (root as Button).text + "\n"
	for child in root.get_children():
		text += _all_label_text(child)
	return text


func _audit_game(game: Node, label: String) -> void:
	var board: BoardView = game.board_view
	_check(board != null, "%s has a board view" % label)
	if board == null:
		return
	_check(board.size.x > 100.0 and board.size.y > 100.0, "%s board has usable size" % label)
	_check(board._tile_size.x > 20.0, "%s tiles are large enough" % label)

	var board_rect := board.get_global_rect()
	var same_layer: Array = []
	for tile in game.model.tiles:
		var view: TileView = board.views.get(tile.slot_id)
		_check(view != null, "%s has a view for every tile" % label)
		if view == null:
			continue
		var rect := view.get_global_rect()
		_check(_inside(rect, board_rect, 2.0), "%s tile %d stays inside the board" % [label, tile.slot_id])
		same_layer.append({"z": tile.z, "rect": rect, "id": tile.slot_id})
	for i in range(same_layer.size()):
		for j in range(i + 1, same_layer.size()):
			if same_layer[i]["z"] != same_layer[j]["z"]:
				continue
			var rect_a: Rect2 = same_layer[i]["rect"]
			var rect_b: Rect2 = same_layer[j]["rect"]
			var overlap := rect_a.intersection(rect_b)
			if overlap.size.x > 1.0 and overlap.size.y > 1.0:
				_fail("%s tiles %d and %d overlap on layer %d" % [label, same_layer[i]["id"], same_layer[j]["id"], same_layer[i]["z"]])

	GameState.pending_level_id = 0
	GameState.pending_resume = {}


func _make_viewport() -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = SCREEN_SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.gui_disable_input = false
	add_child(viewport)
	return viewport


func _settle() -> void:
	for i in range(20):
		await get_tree().process_frame


func _free_viewport() -> void:
	if vp != null:
		vp.queue_free()
		vp = null
	await get_tree().process_frame
	await get_tree().process_frame


func _scan(root: Node) -> void:
	var viewport_rect := Rect2(Vector2.ZERO, Vector2(SCREEN_SIZE))
	for node in root.get_children():
		_scan_node(node, viewport_rect)


func _scan_node(node: Node, viewport_rect: Rect2) -> void:
	if node is Control:
		var control := node as Control
		if control.visible and control.size.x > 0.5 and control.size.y > 0.5:
			var rect := control.get_global_rect()
			if not _has_clipping_ancestor(control):
				if not _inside(rect, viewport_rect, 2.0):
					_fail("%s extends outside the screen: %s" % [_describe(control), str(rect)])
			var parent := control.get_parent()
			var parent_control := parent as Control
			if parent is Container and not (parent is ScrollContainer) and parent_control != null and parent_control.visible:
				var parent_rect: Rect2 = parent_control.get_global_rect()
				if parent_rect.size.x > 1.0 and parent_rect.size.y > 1.0 and not _inside(rect, parent_rect, 2.0):
					_fail("%s overflows %s" % [_describe(control), _describe(parent_control)])

			if control is Label:
				var text_label := control as Label
				if not text_label.text.is_empty() and text_label.autowrap_mode == TextServer.AUTOWRAP_OFF:
					var text_size := _text_size(text_label)
					if text_label.size.x + 1.0 < text_size.x:
						_fail("%s text is clipped horizontally (%d < %d)" % [_describe(text_label), int(text_label.size.x), int(text_size.x)])
					if text_label.size.y + 1.0 < text_size.y:
						_fail("%s text is clipped vertically (%d < %d)" % [_describe(text_label), int(text_label.size.y), int(text_size.y)])
			elif control is Button:
				var minimum := control.get_combined_minimum_size()
				if control.size.x + 1.0 < minimum.x:
					_fail("%s is narrower than its content (%d < %d)" % [_describe(control), int(control.size.x), int(minimum.x)])
				if control.size.y + 1.0 < minimum.y:
					_fail("%s is shorter than its content (%d < %d)" % [_describe(control), int(control.size.y), int(minimum.y)])
	for child in node.get_children():
		_scan_node(child, viewport_rect)


func _text_size(text_label: Label) -> Vector2:
	var font := text_label.get_theme_font("font")
	var font_size := text_label.get_theme_font_size("font_size")
	return font.get_string_size(text_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)


func _inside(inner: Rect2, outer: Rect2, tolerance: float) -> bool:
	return inner.position.x >= outer.position.x - tolerance \
		and inner.position.y >= outer.position.y - tolerance \
		and inner.end.x <= outer.end.x + tolerance \
		and inner.end.y <= outer.end.y + tolerance


func _has_clipping_ancestor(control: Control) -> bool:
	var node := control.get_parent()
	while node != null:
		if node is ScrollContainer:
			return true
		if node is Control and (node as Control).clip_contents:
			return true
		node = node.get_parent()
	return false


func _describe(control: Control) -> String:
	var text := ""
	if control is Label:
		text = " \"%s\"" % (control as Label).text.replace("\n", " / ")
	elif control is Button:
		text = " \"%s\"" % (control as Button).text
	return "%s%s" % [control.get_class(), text]


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		_fail(message)


func _check_eq(actual: Variant, expected: Variant, message: String) -> void:
	checks += 1
	if actual != expected:
		_fail("%s (expected %s, got %s)" % [message, str(expected), str(actual)])


func _fail(message: String) -> void:
	failures += 1
	printerr("FAIL: ", message)
