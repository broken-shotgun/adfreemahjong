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
	await _audit("res://scenes/store.tscn", "store")
	await _audit("res://scenes/settings.tscn", "settings")
	await _audit("res://scenes/combo_codex.tscn", "combo codex")
	await _audit_all_levels()

	await _test_store_tabs()
	await _test_store_purchase()
	await _test_fire_effects()
	await _test_gameplay()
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


func _test_store_tabs() -> void:
	vp = _make_viewport()
	var store: Node = load("res://scenes/store.tscn").instantiate()
	vp.add_child(store)
	await _settle()
	var grid: GridContainer = store.grid
	_check(grid != null, "store grid exists")
	_check(grid != null and grid.get_child_count() == StoreCatalog.themes().size(), "store shows every tile set")
	store._switch_tab("backgrounds")
	await _settle()
	_check(grid != null and grid.get_child_count() == StoreCatalog.backgrounds().size(), "store shows every backdrop")
	store._switch_tab("themes")
	await _settle()
	_check(grid != null and grid.get_child_count() == StoreCatalog.themes().size(), "store returns to tile sets")
	await _free_viewport()


func _test_store_purchase() -> void:
	SaveManager.data["coins"] = 0
	SaveManager.data["unlocks"] = {"themes": ["ivory"], "backgrounds": ["warm"]}
	SaveManager.data["equipped"] = {"theme": "ivory", "background": "warm"}
	SaveManager.save_game()
	vp = _make_viewport()
	Economy.add_coins(6000)
	var opening_coins := Economy.coins()
	var store: Node = load("res://scenes/store.tscn").instantiate()
	vp.add_child(store)
	await _settle()

	var theme_button := _find_button(store, UI.format_number(1200))
	_check(theme_button != null, "store offers a locked tile set")
	if theme_button != null:
		theme_button.pressed.emit()
		await _settle()
		_check(Economy.owns_theme("jade"), "store purchase unlocks a tile set")
		_check(Economy.equipped_theme_id() == "jade", "store purchase equips a tile set")
		_check(Economy.coins() == opening_coins - 1200, "store purchase deducts J-coins")

	store._switch_tab("backgrounds")
	await _settle()
	var background_button := _find_button(store, UI.format_number(800))
	_check(background_button != null, "store offers a locked backdrop")
	if background_button != null:
		background_button.pressed.emit()
		await _settle()
		_check(Economy.owns_background("bamboo"), "store purchase unlocks a backdrop")
		_check(Economy.equipped_background_id() == "bamboo", "store purchase equips a backdrop")
		_check(Economy.coins() == opening_coins - 1200 - 800, "backdrop purchase deducts J-coins")
		_check(store._background.texture.resource_path == StoreCatalog.background_texture_path("bamboo"), "backdrop purchase updates the store background")
	await _free_viewport()


func _find_button(root: Node, text: String) -> Button:
	if root is Button and (root as Button).text == text:
		return root as Button
	for child in root.get_children():
		var found := _find_button(child, text)
		if found != null:
			return found
	return null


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
			if not _has_scroll_ancestor(control):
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


func _has_scroll_ancestor(control: Control) -> bool:
	var node := control.get_parent()
	while node != null:
		if node is ScrollContainer:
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


func _fail(message: String) -> void:
	failures += 1
	printerr("FAIL: ", message)
