extends Control

var level_id := 1
var level: Dictionary = {}
var layout: LayoutData
var model: BoardModel

var board_view: BoardView
var selected_tile: MahjongTile

var score := 0
var combo := 0
var combo_timer := 0.0
var elapsed := 0.0
var helper_uses := 0
var history: Array = []
var session_coins := 0
var session_spin_bonus := 0
var total_tiles := 0
var completed := false
var paused := false

var tracker: ComboTracker
var celebration: Celebration

var rack_slots: Array = [] # each: {face_id:String, bonus:String, age:int}
var rack_effects: Dictionary = {"x2_moves": 0, "time_moves": 0, "wild_moves": 0}
var rack_bonus_bank := 0

var _earned_box_tier := ""
var _time_accum := 0.0
var _hint_timer := 0.0
var _fever_active := false
var _modal: Dictionary = {}

var coin_label: Label
var score_label: Label
var time_label: Label
var combo_label: Label
var tiles_label: Label
var progress: ProgressBar
var undo_button: Button
var heat_bar: ProgressBar
var heat_caption: Label
var fever_label: Label
var jackpot_label: Label
var jackpot_bar: ProgressBar
var scatter_icons: Array = []
var rack_row: HBoxContainer
var rack_info_label: Label
var magnify_panel: PanelContainer
var magnify_face: TextureRect
var magnify_label: Label


func _ready() -> void:
	theme = UI.theme()
	tracker = ComboTracker.new()
	level_id = GameState.pending_level_id
	if level_id <= 0:
		level_id = 1
	level = LevelCatalog.get_level(level_id)
	if level.is_empty():
		level_id = 1
		level = LevelCatalog.get_level(level_id)
	layout = LevelCatalog.layout_for_level(level_id)

	UI.add_background(self, Economy.equipped_background_id())
	var col := UI.screen_column(self, 980.0, 12.0)
	col.add_theme_constant_override("separation", 8)
	_build_header(col)
	_build_hud(col)
	_build_rack(col)
	_build_board(col)
	_build_actions(col)

	var note := UI.label("Hint, Shuffle & Undo are unlimited.", "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(note)

	celebration = Celebration.new()
	add_child(celebration)

	Economy.coins_changed.connect(_on_coins_changed)
	Economy.jackpot_changed.connect(_on_jackpot_changed)
	AppSettings.changed.connect(_on_settings_changed)
	_on_coins_changed(Economy.coins())
	AudioManager.play_music()

	if not _load_board():
		return

	if not bool(SaveManager.stats().get("tutorial_seen", false)) and level_id == 1:
		call_deferred("_show_tutorial")


func _build_header(col: VBoxContainer) -> void:
	var bar := UI.hbox(10)
	col.add_child(bar)
	var back := UI.icon_button("res://assets/ui/icon_back.svg", 58, "Pause")
	back.pressed.connect(_on_back)
	bar.add_child(back)

	var title_box := UI.vbox(0)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var level_name := str(level.get("name", "Level %d" % level_id))
	title_box.add_child(UI.label("LEVEL %d · %s" % [level_id, level_name.to_upper()], "H2Label"))
	title_box.add_child(UI.label("Arrange every pair", "TinyLabel"))
	bar.add_child(title_box)

	var pill := UI.coin_pill()
	coin_label = pill["label"]
	bar.add_child(pill["root"])

	var pause := UI.icon_button("res://assets/ui/icon_pause.svg", 58, "Pause")
	pause.pressed.connect(_on_pause)
	bar.add_child(pause)


func _build_hud(col: VBoxContainer) -> void:
	var panel := UI.panel("HudPanel")
	col.add_child(panel)
	var box := UI.vbox(8)
	panel.add_child(box)

	var top := UI.hbox(10)
	box.add_child(top)
	var score_box := UI.vbox(0)
	score_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_box.add_child(UI.label("SCORE", "TinyLabel"))
	score_label = UI.label("0", "BigScoreLabel")
	score_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	score_box.add_child(score_label)
	top.add_child(score_box)

	var progress_box := UI.vbox(2)
	progress_box.custom_minimum_size = Vector2(180, 0)
	progress_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress_box.add_child(UI.label("CLEARED", "TinyLabel", HORIZONTAL_ALIGNMENT_RIGHT))
	progress = UI.progress_bar(0.0, 1.0, 14)
	progress_box.add_child(progress)
	top.add_child(progress_box)

	var row := UI.hbox(10)
	box.add_child(row)

	var time_stat := _make_stat("TIME", "HudLabel", 96)
	time_label = time_stat["value"]
	row.add_child(time_stat["root"])
	row.add_child(UI.divider(true, 44))

	var combo_stat := _make_stat("COMBO", "ComboLabel", 96)
	combo_label = combo_stat["value"]
	row.add_child(combo_stat["root"])
	row.add_child(UI.divider(true, 44))

	var tile_stat := _make_stat("TILES LEFT", "HudLabel", 110)
	tiles_label = tile_stat["value"]
	row.add_child(tile_stat["root"])
	row.add_child(UI.hspacer())

	box.add_child(_build_casino_hud())


func _build_casino_hud() -> Control:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 6)
	var row := UI.hbox(8)
	wrap.add_child(row)
	row.add_child(UI.icon("res://assets/ui/icon_heat.svg", 24))

	var heat_box := UI.vbox(2)
	heat_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heat_box.custom_minimum_size = Vector2(90, 0)
	heat_caption = UI.label("HEAT 0%", "TinyLabel")
	heat_box.add_child(heat_caption)
	heat_bar = UI.progress_bar(0.0, Balance.HEAT_MAX, 12)
	heat_box.add_child(heat_bar)
	row.add_child(heat_box)

	fever_label = UI.label("", "FeverLabel", HORIZONTAL_ALIGNMENT_CENTER)
	fever_label.custom_minimum_size = Vector2(64, 0)
	row.add_child(fever_label)

	row.add_child(UI.icon("res://assets/ui/icon_jackpot.svg", 26))
	var jackpot_box := UI.vbox(2)
	jackpot_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jackpot_box.custom_minimum_size = Vector2(110, 0)
	var jackpot_top := UI.hbox(4)
	jackpot_top.add_child(UI.label("JACKPOT", "TinyLabel"))
	jackpot_top.add_child(UI.hspacer())
	jackpot_label = UI.label(UI.format_number(Economy.jackpot_pot()), "GoldLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	jackpot_top.add_child(jackpot_label)
	jackpot_box.add_child(jackpot_top)
	jackpot_bar = UI.progress_bar(0.0, Balance.JACKPOT_CHARGE_MAX, 10)
	jackpot_box.add_child(jackpot_bar)
	row.add_child(jackpot_box)

	var scatter_box := UI.vbox(2)
	scatter_box.custom_minimum_size = Vector2(76, 0)
	var scatter_caption := UI.label("LANTERNS", "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER)
	scatter_box.add_child(scatter_caption)
	var scatter_row := UI.hbox(2, BoxContainer.ALIGNMENT_CENTER)
	for i in range(3):
		var lantern := UI.icon("res://assets/ui/icon_scatter.svg", 22)
		lantern.modulate = Color(1, 1, 1, 0.22)
		scatter_row.add_child(lantern)
		scatter_icons.append(lantern)
	scatter_box.add_child(scatter_row)
	row.add_child(scatter_box)
	return wrap


func _make_stat(caption: String, variation: String, width: int) -> Dictionary:
	var box := UI.vbox(0)
	var cap := UI.label(caption, "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(cap)
	var value := UI.label("0", variation, HORIZONTAL_ALIGNMENT_CENTER)
	value.custom_minimum_size = Vector2(width, 0)
	box.add_child(value)
	return {"root": box, "value": value}


func _build_rack(col: VBoxContainer) -> void:
	var panel := UI.panel("CardPanel")
	col.add_child(panel)
	var row := UI.hbox(10)
	panel.add_child(row)

	var left := UI.vbox(4)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)

	var title_row := UI.hbox(8)
	left.add_child(title_row)
	title_row.add_child(UI.label("MATCH RACK", "H2Label"))
	title_row.add_child(UI.hspacer())
	rack_info_label = UI.label("Fill all 6 slots for a BIG BONUS!", "GoldLabel", HORIZONTAL_ALIGNMENT_RIGHT, true)
	rack_info_label.custom_minimum_size.x = 240.0
	rack_info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(rack_info_label)

	rack_row = UI.hbox(6, BoxContainer.ALIGNMENT_CENTER)
	left.add_child(rack_row)
	for i in range(Balance.RACK_SLOTS):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(56, 86)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.06)
		sb.border_color = Color(UI.GOLD, 0.45)
		sb.set_border_width_all(2)
		sb.corner_radius_top_left = 10
		sb.corner_radius_top_right = 10
		sb.corner_radius_bottom_left = 10
		sb.corner_radius_bottom_right = 10
		slot.add_theme_stylebox_override("panel", sb)
		var center := CenterContainer.new()
		center.name = "Center"
		slot.add_child(center)
		var lbl := Label.new()
		lbl.name = "Empty"
		lbl.text = str(i + 1)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 24)
		lbl.add_theme_color_override("font_color", Color(1,1,1,0.25))
		center.add_child(lbl)
		rack_row.add_child(slot)

	var hint := UI.label("Matched tiles go here. Each token lasts %d moves." % Balance.RACK_TOKEN_LIFE_MOVES, "TinyLabel", HORIZONTAL_ALIGNMENT_LEFT, true)
	left.add_child(hint)

	magnify_panel = UI.panel("PreviewPanel")
	magnify_panel.custom_minimum_size = Vector2(128, 0)
	magnify_panel.visible = AppSettings.tile_magnifier
	row.add_child(magnify_panel)
	var mbox := UI.vbox(2)
	mbox.alignment = BoxContainer.ALIGNMENT_CENTER
	magnify_panel.add_child(mbox)
	mbox.add_child(UI.label("SELECTED", "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER))
	magnify_face = TextureRect.new()
	magnify_face.custom_minimum_size = Vector2(88, 118)
	magnify_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	magnify_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	magnify_face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mbox.add_child(magnify_face)
	magnify_label = UI.label("Tap a tile", "MutedLabel", HORIZONTAL_ALIGNMENT_CENTER, true)
	magnify_label.custom_minimum_size = Vector2(112, 0)
	mbox.add_child(magnify_label)
	_refresh_rack_ui()


func _build_board(col: VBoxContainer) -> void:
	var panel := UI.panel("BoardPanel")
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	panel.add_child(scroll)
	board_view = BoardView.new()
	board_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_view.tile_pressed.connect(_on_tile_pressed)
	scroll.add_child(board_view)


func _build_actions(col: VBoxContainer) -> void:
	var row := UI.hbox(10)
	col.add_child(row)

	undo_button = UI.button("Undo", "res://assets/ui/icon_undo.svg", "SecondaryButton", 84)
	undo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_button.tooltip_text = "Unlimited"
	undo_button.pressed.connect(_on_undo)
	row.add_child(undo_button)

	var hint := UI.button("Hint", "res://assets/ui/icon_hint.svg", "SecondaryButton", 84)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.tooltip_text = "Unlimited"
	hint.pressed.connect(_on_hint)
	row.add_child(hint)

	var shuffle := UI.button("Shuffle", "res://assets/ui/icon_shuffle.svg", "SecondaryButton", 84)
	shuffle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shuffle.tooltip_text = "Unlimited"
	shuffle.pressed.connect(_on_shuffle)
	row.add_child(shuffle)


func _load_board() -> bool:
	var resume: Dictionary = {}
	if GameState.pending_resume is Dictionary:
		resume = GameState.pending_resume.duplicate(true)
	GameState.pending_resume = {}
	if not resume.is_empty() and int(resume.get("level_id", 0)) != level_id:
		resume = {}

	if layout == null:
		_show_fatal("This arrangement could not be loaded.")
		return false

	var generated := BoardGenerator.generate_for_level(layout, level_id)
	if generated.is_empty():
		_show_fatal("This arrangement could not be generated.")
		return false

	model = BoardModel.new()
	if not model.setup(layout, generated["assignments"], generated.get("bonus_tiles", {})):
		_show_fatal("This arrangement has missing tiles.")
		return false

	total_tiles = model.tiles.size()

	if resume.is_empty():
		tracker.reset()
		_reset_rack()
		SaveManager.clear_resume()
	else:
		if resume.has("board") and resume["board"] is Dictionary:
			if model.apply_dict(resume["board"]):
				score = maxi(0, int(resume.get("score", 0)))
				elapsed = maxf(0.0, float(resume.get("elapsed", 0.0)))
				helper_uses = maxi(0, int(resume.get("helper_uses", 0)))
				session_coins = maxi(0, int(resume.get("session_coins", 0)))
				session_spin_bonus = maxi(0, int(resume.get("session_spin_bonus", 0)))
				_load_history(resume.get("history", []))
				_load_rack_state(resume)
				if resume.get("tracker") is Dictionary:
					tracker.apply_dict(resume["tracker"])
					tracker.resume(Time.get_ticks_msec())
				else:
					tracker.reset()
			else:
				push_warning("Ignoring invalid resume board for level %d" % level_id)
				tracker.reset()
				_reset_rack()
		else:
			_reset_rack()

	board_view.build(model, layout, Economy.equipped_theme_id())
	selected_tile = null
	board_view.select_tile(null)
	_update_magnifier(null)
	_refresh_rack_ui()
	_fever_active = tracker.is_fever(Time.get_ticks_msec())
	celebration.set_fever(_fever_active)
	_update_hud()
	_update_combo()
	_update_casino_hud(Time.get_ticks_msec())

	if model.remaining_count() > 0 and not model.has_moves():
		UI.toast(self, "No moves left — shuffle is free.")
	return true


func _load_history(raw: Variant) -> void:
	history.clear()
	if not (raw is Array):
		return
	for entry in raw:
		if not (entry is Dictionary):
			continue
		if not entry.has("a") or not entry.has("b"):
			continue
		var loaded := {
			"a": int(entry.get("a", -1)),
			"b": int(entry.get("b", -1)),
			"points": int(entry.get("points", 0)),
			"coins": int(entry.get("coins", 0)),
		}
		if entry.get("tracker") is Dictionary:
			loaded["tracker"] = entry["tracker"].duplicate(true)
		if entry.get("jackpot_pot") != null:
			loaded["jackpot_pot"] = int(entry["jackpot_pot"])
		if entry.get("rack") is Dictionary:
			loaded["rack"] = (entry["rack"] as Dictionary).duplicate(true)
		history.append(loaded)


func _process(delta: float) -> void:
	if completed:
		return
	if paused:
		return

	elapsed += delta
	_time_accum += delta
	var now := Time.get_ticks_msec()
	tracker.tick(now)
	if _time_accum >= 0.2:
		_time_accum = 0.0
		if time_label != null:
			time_label.text = UI.format_time(elapsed)
		var fever_now := tracker.is_fever(now)
		if fever_now != _fever_active:
			_fever_active = fever_now
			celebration.set_fever(fever_now)
		_update_combo()
		_update_casino_hud(now)
		if model != null:
			board_view.set_heat(tracker.heat / Balance.HEAT_MAX, fever_now)

	if _hint_timer > 0.0:
		_hint_timer = maxf(0.0, _hint_timer - delta)
		if _hint_timer <= 0.0:
			board_view.clear_hint()


func _on_tile_pressed(tile: MahjongTile) -> void:
	if completed or paused or model == null:
		return
	if not model.is_free(tile):
		AudioManager.play_sfx("invalid")
		board_view.shake(tile)
		return

	if selected_tile == null:
		selected_tile = tile
		board_view.clear_hint()
		board_view.select_tile(tile)
		_update_magnifier(tile)
		_show_matches_for(tile)
		AudioManager.play_sfx("select")
		return

	if selected_tile.slot_id == tile.slot_id:
		selected_tile = null
		board_view.select_tile(null)
		AudioManager.play_sfx("click")
		return

	if model.can_match(selected_tile, tile):
		_do_match(selected_tile, tile)
	else:
		AudioManager.play_sfx("invalid")
		board_view.shake(tile)
		selected_tile = tile
		board_view.select_tile(tile)
		_update_magnifier(tile)
		_show_matches_for(tile)


func _show_matches_for(tile: MahjongTile) -> void:
	if AppSettings.easy_mode and model != null:
		board_view.show_matches(model.matching_tiles(tile))
	else:
		board_view.clear_matches()


func _do_match(a: MahjongTile, b: MahjongTile) -> void:
	selected_tile = null
	board_view.select_tile(null)
	board_view.clear_hint()
	_update_magnifier(null)

	var now := Time.get_ticks_msec()
	var golden := (1 if a.bonus == "gold" else 0) + (1 if b.bonus == "gold" else 0)
	var scatter := (1 if a.bonus == "scatter" else 0) + (1 if b.bonus == "scatter" else 0)
	var tracker_before := tracker.to_dict()
	var rack_before := _rack_state()
	var pot_before := Economy.jackpot_pot()
	var center := (board_view.tile_center(a) + board_view.tile_center(b)) * 0.5

	var result := tracker.record_match({
		"face_id": a.face_id,
		"group_id": a.group_id,
		"suit": ComboTracker.suit_for(a.face_id),
		"golden": golden,
		"scatter": scatter,
	}, now)

	model.remove_pair(a, b)
	board_view.remove_pair(a, b)
	board_view.update_free_state()

	if model.is_clear():
		_merge_combo_result(result, tracker.record_clear(now))

	combo = int(result["chain"])
	var combos: Array = result["combos"]
	var fever_active := bool(result["fever_active"])
	var fever_started := bool(result["fever_started"])
	var base_points := int(round(float(Balance.POINTS_PER_MATCH) * float(result["multiplier"])))
	var combo_points := int(result["combo_points"])
	var rack_result := _apply_rack_match(a, b)
	var rack_points := int(rack_result.get("points", 0))
	var rack_coins := int(rack_result.get("coins", 0))
	var total_points := base_points + combo_points + rack_points
	var base_coins := Balance.coins_for_points(base_points)
	var combo_coins := int(round(float(result["combo_coins"]) * (Balance.FEVER_COIN_MULT if fever_active else 1.0)))
	var contribution := Balance.jackpot_contribution(base_coins + combo_coins + rack_coins)
	Economy.contribute_jackpot(contribution, false)
	var jackpot_amount := Economy.claim_jackpot() if bool(result["jackpot"]) else 0
	var total_coins := base_coins + combo_coins + rack_coins + jackpot_amount

	score += total_points
	session_coins += total_coins
	_animate_score_gain()
	history.append({
		"a": a.slot_id,
		"b": b.slot_id,
		"points": total_points,
		"coins": total_coins,
		"tracker": tracker_before,
		"jackpot_pot": pot_before,
		"rack": rack_before,
	})
	_bump_stat("matches")
	_record_combo_progress(result, golden, scatter, jackpot_amount)
	Economy.add_coins(total_coins, "match")

	AudioManager.play_match(combo)
	if not combos.is_empty():
		var top_tier := 1
		for combo_id in combos:
			top_tier = maxi(top_tier, int(ComboDefs.get_def(str(combo_id)).get("tier", 1)))
		AudioManager.play_combo(top_tier, combo)
	if jackpot_amount > 0:
		AudioManager.play_jackpot()
	if fever_started:
		AudioManager.play_fever()
		celebration.set_fever(true)
		_fever_active = true
	AudioManager.haptic(12 + combos.size() * 4 + (24 if jackpot_amount > 0 else 0))

	var display := result.duplicate(true)
	display["jackpot"] = jackpot_amount
	display["combo_coins"] = combo_coins
	var global_center := board_view.get_global_transform() * center
	celebration.celebrate(display, global_center, board_view)
	_spawn_score_popup(total_points, center)
	_save_resume()
	_update_hud()
	_update_combo()
	_update_casino_hud(now)

	if model.is_clear():
		_on_level_clear()
	elif not model.has_moves():
		UI.toast(self, "No moves left — shuffle is free.")


func _merge_combo_result(base: Dictionary, extra: Dictionary) -> void:
	base["combo_points"] = int(base.get("combo_points", 0)) + int(extra.get("combo_points", 0))
	base["combo_coins"] = int(base.get("combo_coins", 0)) + int(extra.get("combo_coins", 0))
	var combos: Array = base.get("combos", [])
	for combo_id in extra.get("combos", []):
		combos.append(combo_id)
	base["combos"] = combos
	base["heat"] = extra.get("heat", base.get("heat", 0.0))
	base["jackpot_charge"] = extra.get("jackpot_charge", base.get("jackpot_charge", 0.0))


func _record_combo_progress(result: Dictionary, golden: int, scatter: int, jackpot_amount: int) -> void:
	var stats: Dictionary = SaveManager.data.get("stats", {})
	stats["best_chain"] = maxi(int(stats.get("best_chain", 0)), int(result.get("best_chain", 0)))
	stats["best_multiplier"] = maxf(float(stats.get("best_multiplier", 1.0)), float(result.get("best_multiplier", 1.0)))
	var combos: Array = result.get("combos", [])
	stats["combos_triggered"] = int(stats.get("combos_triggered", 0)) + combos.size()
	stats["golden_matches"] = int(stats.get("golden_matches", 0)) + golden
	if "scatter_bonus" in combos:
		stats["scatter_sets"] = int(stats.get("scatter_sets", 0)) + 1
	if jackpot_amount > 0:
		stats["jackpots_won"] = int(stats.get("jackpots_won", 0)) + 1
		stats["jackpot_coins"] = int(stats.get("jackpot_coins", 0)) + jackpot_amount
	SaveManager.data["stats"] = stats
	for combo_id in combos:
		SaveManager.register_combo(str(combo_id))
	if _codex_complete():
		SaveManager.unlock_achievement("codex_complete")
	_check_achievements(combos, result)


func _codex_complete() -> bool:
	for combo_id in ComboDefs.order():
		if SaveManager.combo_count(str(combo_id)) <= 0:
			return false
	return true


func _check_achievements(combos: Array, result: Dictionary) -> void:
	if not combos.is_empty():
		SaveManager.unlock_achievement("first_combo")
	if int(result.get("best_chain", 0)) >= 5:
		SaveManager.unlock_achievement("chain_5")
	if int(result.get("best_chain", 0)) >= 10:
		SaveManager.unlock_achievement("chain_10")
	if bool(result.get("fever_started", false)):
		SaveManager.unlock_achievement("first_fever")
	if int(result.get("chain", 0)) >= 3:
		SaveManager.unlock_achievement("first_big3")
	if "scatter_bonus" in combos:
		SaveManager.unlock_achievement("lantern_master")
	if "quad" in combos:
		SaveManager.unlock_achievement("four_of_a_kind")
	if "wind_sweep" in combos:
		SaveManager.unlock_achievement("wind_sweep")
	if "dragon_rally" in combos:
		SaveManager.unlock_achievement("dragon_rally")
	if int(result.get("jackpot", 0)) > 0:
		SaveManager.unlock_achievement("first_jackpot")


func _spawn_score_popup(points: int, center: Vector2) -> void:
	var popup := UI.label("+%d" % points, "PopupLabel", HORIZONTAL_ALIGNMENT_CENTER)
	popup.size = Vector2(200, 60)
	popup.position = center - Vector2(100, 34)
	popup.z_index = 4000
	board_view.add_child(popup)
	if AppSettings.reduce_motion:
		var hold := popup.create_tween()
		hold.tween_interval(0.6)
		hold.tween_callback(popup.queue_free)
		return
	var tween := popup.create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "position:y", popup.position.y - 86.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(popup, "modulate:a", 0.0, 0.8).set_delay(0.18)
	tween.chain().tween_callback(popup.queue_free)


func _on_undo() -> void:
	if completed or paused or model == null:
		return
	if history.is_empty():
		UI.toast(self, "Nothing to undo yet.")
		return

	var entry: Dictionary = history.pop_back()
	var a := model.get_tile(int(entry.get("a", -1)))
	var b := model.get_tile(int(entry.get("b", -1)))
	if a == null or b == null:
		UI.toast(self, "That move can no longer be undone.")
		_update_hud()
		return

	selected_tile = null
	board_view.select_tile(null)
	board_view.clear_hint()
	_update_magnifier(null)

	model.restore_pair(a, b)
	board_view.restore_pair(a, b)
	board_view.update_free_state()

	var points := maxi(0, int(entry.get("points", 0)))
	var coins := maxi(0, int(entry.get("coins", 0)))
	score = maxi(0, score - points)
	session_coins = maxi(0, session_coins - coins)
	helper_uses += 1
	if entry.get("jackpot_pot") != null:
		Economy.set_jackpot_pot(int(entry["jackpot_pot"]))
	if entry.get("tracker") is Dictionary:
		tracker.apply_dict(entry["tracker"])
	else:
		tracker.break_chain()
	if entry.get("rack") is Dictionary:
		_load_rack_state({"rack": entry["rack"]})
	combo = tracker.chain
	combo_timer = 0.0
	var now := Time.get_ticks_msec()
	_fever_active = tracker.is_fever(now)
	celebration.set_fever(_fever_active)
	if coins > 0:
		Economy.remove_coins(coins)
	_bump_stat("undos")
	AudioManager.play_sfx("click")
	AudioManager.haptic(10)
	_save_resume()
	_update_combo()
	_update_casino_hud(now)
	_update_hud()


func _on_hint() -> void:
	if completed or paused or model == null:
		return
	var pair := model.hint_pair()
	if pair.is_empty():
		UI.toast(self, "No pair is free — try Shuffle.")
		return
	helper_uses += 1
	_bump_stat("hints")
	board_view.show_hint(pair)
	_hint_timer = 3.0
	AudioManager.play_sfx("select")
	_save_resume()
	_update_hud()


func _on_shuffle() -> void:
	if completed or paused or model == null:
		return
	if model.remaining_count() <= 2:
		UI.toast(self, "Only one pair left — you can finish this.")
		return

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	if not model.shuffle(rng):
		UI.toast(self, "This board could not be shuffled. Try Undo.")
		return

	selected_tile = null
	board_view.select_tile(null)
	board_view.clear_hint()
	helper_uses += 1
	_bump_stat("shuffles")
	var now := Time.get_ticks_msec()
	tracker.notify_shuffle(now)
	board_view.refresh_faces(true)
	board_view.update_free_state()
	AudioManager.play_sfx("shuffle")
	AudioManager.haptic(20)
	_save_resume()
	_update_combo()
	_update_casino_hud(now)
	_update_hud()


func _on_level_clear() -> void:
	if completed:
		return
	completed = true
	selected_tile = null
	board_view.select_tile(null)
	board_view.clear_hint()
	AudioManager.play_sfx("win")
	AudioManager.haptic(70)

	var first_clear := not SaveManager.is_level_cleared(level_id)
	var bonus := Balance.COMPLETION_COIN_BONUS if first_clear else Balance.REPLAY_COMPLETION_BONUS
	var stars := Balance.stars_for_helper_uses(helper_uses)

	Economy.contribute_jackpot(Balance.jackpot_contribution(bonus), false)
	Economy.add_coins(bonus, "completion")
	session_coins += bonus
	SaveManager.unlock_achievement("first_clear")
	if stars >= 3:
		SaveManager.unlock_achievement("three_stars")
	SaveManager.record_level_result(level_id, stars, score, first_clear)
	var awarded := PrizeManager.award_level_box(level_id, first_clear)
	_earned_box_tier = str(awarded.get("tier", "common"))
	SaveManager.clear_resume()
	_update_hud()
	_update_casino_hud(Time.get_ticks_msec())

	await get_tree().create_timer(0.5).timeout
	_run_bonus_spin()
	await get_tree().create_timer(0.95).timeout
	_show_results(stars, bonus, first_clear, _earned_box_tier)


func _run_bonus_spin() -> void:
	var spins := Balance.BONUS_SPIN_MIN
	if tracker.scatter_count >= 3:
		spins += 1
	if tracker.fever_count > 0:
		spins += 1
	spins = mini(spins, Balance.BONUS_SPIN_MAX)

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var total := 0
	for i in range(spins):
		var gain := rng.randi_range(40, 120)
		if rng.randf() > 0.9:
			gain *= 5
		total += gain

	session_spin_bonus += total
	session_coins += total
	Economy.add_coins(total, "bonus_spin")
	var stats: Dictionary = SaveManager.data.get("stats", {})
	stats["bonus_spins"] = int(stats.get("bonus_spins", 0)) + spins
	SaveManager.data["stats"] = stats
	SaveManager.unlock_achievement("bonus_spin")
	SaveManager.save_game()

	var local_center := board_view.size * 0.5
	var global_center := board_view.get_global_transform() * local_center
	celebration.bonus_spin(total, spins, global_center, board_view)
	AudioManager.play_coin_burst(8)
	AudioManager.play_sfx("win", 1.25, 0.5)
	AudioManager.haptic(30)
	_update_hud()


func _show_results(stars: int, bonus: int, first_clear: bool, box_tier: String = "") -> void:
	celebration.clear_transient()
	_fever_active = false
	paused = true
	var is_final := level_id >= LevelCatalog.level_count()
	_modal = UI.show_modal(self, 800)
	var content: VBoxContainer = _modal["content"]

	var title := "Journey Complete" if is_final else "Arrangement Complete"
	UI.modal_title(content, title)

	var star_row := UI.star_row(stars, 66, 3)
	star_row.modulate.a = 0.0
	content.add_child(star_row)
	if not AppSettings.reduce_motion:
		var star_tween := star_row.create_tween()
		star_tween.tween_interval(0.12)
		star_tween.tween_property(star_row, "modulate:a", 1.0, 0.32)

	var name_label := UI.label(str(level.get("name", "Level %d" % level_id)), "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(name_label)

	_add_result_row(content, "Score", UI.format_number(score))
	_add_result_row(content, "Time", UI.format_time(elapsed))
	_add_result_row(content, "Helpers used", str(helper_uses))
	_add_result_row(content, "Best combo", "x%.1f" % tracker.best_multiplier)
	_add_result_row(content, "Longest chain", str(tracker.best_chain))
	if tracker.jackpots > 0:
		_add_result_row(content, "Jackpots", str(tracker.jackpots))
	if session_spin_bonus > 0:
		_add_result_row(content, "Bonus spin", "+%s" % UI.format_number(session_spin_bonus))
	_add_result_row(content, "J-coins earned", "+%s" % UI.format_number(session_coins))

	var bonus_label := "First clear bonus  +%s" % UI.format_number(Balance.COMPLETION_COIN_BONUS) if first_clear else "Replay bonus  +%s" % UI.format_number(Balance.REPLAY_COMPLETION_BONUS)
	var bonus_text := UI.label(bonus_label, "MutedLabel", HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(bonus_text)

	if not box_tier.is_empty():
		var box_row := UI.panel("PillPanel")
		var box_inner := UI.hbox(12, BoxContainer.ALIGNMENT_CENTER)
		box_row.add_child(box_inner)
		box_inner.add_child(UI.icon("res://assets/ui/icon_key.svg", 42))
		box_inner.add_child(UI.label("Prize box earned · %s" % PrizeRarity.box_label(box_tier), "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER))
		content.add_child(box_row)

	var row := UI.modal_buttons(content)
	if not is_final:
		UI.modal_button(row, "Next", true, func() -> void:
			UI.close_modal(_modal)
			_modal = {}
			GameState.start_level(level_id + 1, {})
		)
	else:
		UI.modal_button(row, "Journey", true, func() -> void:
			UI.close_modal(_modal)
			_modal = {}
			GameState.return_to_map()
		)
	if not box_tier.is_empty():
		UI.modal_button(row, "Open Prize Box", true, func() -> void:
			UI.close_modal(_modal)
			_modal = {}
			SceneRouter.goto_prize_unboxing()
		)
	UI.modal_button(row, "Replay", false, func() -> void:
		UI.close_modal(_modal)
		_modal = {}
		GameState.start_level(level_id, {})
	)
	if not is_final:
		UI.modal_button(row, "Journey", false, func() -> void:
			UI.close_modal(_modal)
			_modal = {}
			GameState.return_to_map()
		)


func _add_result_row(content: VBoxContainer, label_text: String, value_text: String) -> void:
	var row := UI.hbox(12)
	content.add_child(row)
	var left := UI.label(label_text, "BodyLabel")
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	row.add_child(UI.label(value_text, "GoldLabel", HORIZONTAL_ALIGNMENT_RIGHT))


func _show_tutorial() -> void:
	if completed or not is_inside_tree():
		return
	paused = true
	_modal = UI.show_modal(self, 860)
	var content: VBoxContainer = _modal["content"]
	UI.modal_title(content, "How to play")

	var demo := UI.hbox(22, BoxContainer.ALIGNMENT_CENTER)
	demo.add_child(UI.tile_art(Economy.equipped_theme_id(), "dragon_red", 78))
	demo.add_child(UI.label("+", "H1Label", HORIZONTAL_ALIGNMENT_CENTER))
	demo.add_child(UI.tile_art(Economy.equipped_theme_id(), "dragon_red", 78))
	content.add_child(demo)

	var body := UI.modal_body(content, UI.TUTORIAL_TEXT)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var row := UI.modal_buttons(content)
	UI.modal_button(row, "Start playing", true, func() -> void:
		_mark_tutorial_seen()
		UI.close_modal(_modal)
		_modal = {}
		paused = false
	)


func _mark_tutorial_seen() -> void:
	var stats: Dictionary = SaveManager.data.get("stats", {})
	stats["tutorial_seen"] = true
	SaveManager.data["stats"] = stats
	SaveManager.save_game()


func _show_pause() -> void:
	if _modal_active() or completed:
		return
	paused = true
	_save_resume()
	_modal = UI.show_modal(self, 720)
	var content: VBoxContainer = _modal["content"]
	UI.modal_title(content, "Paused")
	var body := UI.modal_body(content, "Your progress is saved automatically.\n\nLevel %d · %s\nTime %s · Score %s" % [
		level_id,
		str(level.get("name", "")),
		UI.format_time(elapsed),
		UI.format_number(score),
	])
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var row := UI.modal_buttons(content)
	UI.modal_button(row, "Resume", true, func() -> void:
		UI.close_modal(_modal)
		_modal = {}
		paused = false
	)
	UI.modal_button(row, "Restart", false, func() -> void:
		UI.close_modal(_modal)
		_modal = {}
		completed = true
		SaveManager.clear_resume()
		GameState.start_level(level_id, {})
	)
	UI.modal_button(row, "Journey", false, func() -> void:
		UI.close_modal(_modal)
		_modal = {}
		GameState.return_to_map()
	)


func _show_fatal(message: String) -> void:
	paused = true
	_modal = UI.show_modal(self, 720)
	var content: VBoxContainer = _modal["content"]
	UI.modal_title(content, "Something went wrong")
	UI.modal_body(content, message)
	var row := UI.modal_buttons(content)
	UI.modal_button(row, "Back to Journey", true, func() -> void:
		UI.close_modal(_modal)
		_modal = {}
		GameState.return_to_map()
	)


func _on_back() -> void:
	if completed:
		GameState.return_to_map()
	else:
		_show_pause()


func _on_pause() -> void:
	if not completed:
		_show_pause()


func _on_coins_changed(total: int) -> void:
	if coin_label != null:
		coin_label.text = UI.format_number(total)


func _on_jackpot_changed(total: int) -> void:
	if jackpot_label != null:
		jackpot_label.text = UI.format_number(total)


func _update_hud() -> void:
	if model == null:
		return
	if score_label != null:
		score_label.text = UI.format_number(score)
		_style_score_label()
	if time_label != null:
		time_label.text = UI.format_time(elapsed)
	if tiles_label != null:
		tiles_label.text = str(model.remaining_count())
	if progress != null:
		progress.max_value = maxf(1.0, float(total_tiles))
		progress.value = float(total_tiles - model.remaining_count())
	if undo_button != null:
		undo_button.disabled = history.is_empty()
	if coin_label != null:
		coin_label.text = UI.format_number(Economy.coins())
	_refresh_rack_ui()


func _update_combo() -> void:
	if combo_label == null or tracker == null:
		return
	var now := Time.get_ticks_msec()
	var mult := tracker.multiplier(now)
	combo_label.text = "x%.1f" % mult
	if tracker.is_fever(now):
		combo_label.add_theme_color_override("font_color", UI.DANGER)
	elif tracker.chain <= 1:
		combo_label.add_theme_color_override("font_color", UI.MUTED)
	else:
		combo_label.add_theme_color_override("font_color", UI.GOLD_LIGHT)


func _update_casino_hud(now_ms: int) -> void:
	if tracker == null:
		return
	if heat_bar != null:
		heat_bar.value = tracker.heat
		heat_bar.add_theme_stylebox_override("fill", UI.style(_heat_color(tracker.heat), 8))
	if heat_caption != null:
		heat_caption.text = "HEAT %d%%" % int(round(tracker.heat))
	var fever := tracker.is_fever(now_ms)
	if fever_label != null:
		fever_label.text = "FEVER" if fever else ""
	if jackpot_bar != null:
		jackpot_bar.value = tracker.jackpot_charge
		jackpot_bar.add_theme_stylebox_override("fill", UI.style(UI.GOLD_LIGHT if tracker.jackpot_charge > 70.0 else UI.GOLD, 8))
	if jackpot_label != null:
		jackpot_label.text = UI.format_number(Economy.jackpot_pot())
	for i in range(scatter_icons.size()):
		var lantern: TextureRect = scatter_icons[i]
		if i < tracker.scatter_count:
			lantern.modulate = UI.GOLD_LIGHT
		else:
			lantern.modulate = Color(1, 1, 1, 0.22)
	if board_view != null and model != null:
		board_view.set_heat(tracker.heat / Balance.HEAT_MAX, fever)


func _heat_color(value: float) -> Color:
	var t := clampf(value / Balance.HEAT_MAX, 0.0, 1.0)
	if t < 0.5:
		return UI.JADE.lerp(UI.GOLD_LIGHT, t * 2.0)
	return UI.GOLD_LIGHT.lerp(UI.DANGER, (t - 0.5) * 2.0)


func _save_resume() -> void:
	if completed or model == null:
		return
	SaveManager.set_resume({
		"level_id": level_id,
		"board": model.to_dict(),
		"score": score,
		"elapsed": elapsed,
		"helper_uses": helper_uses,
		"history": history.duplicate(true),
		"session_coins": session_coins,
		"session_spin_bonus": session_spin_bonus,
		"tracker": tracker.to_dict(),
		"rack": _rack_state(),
		"saved_at": Time.get_unix_time_from_system(),
	})


func _bump_stat(key: String) -> void:
	var stats: Dictionary = SaveManager.data.get("stats", {})
	stats[key] = int(stats.get(key, 0)) + 1
	SaveManager.data["stats"] = stats


func _modal_active() -> bool:
	if _modal.is_empty():
		return false
	var layer: Control = _modal.get("layer")
	return layer != null and is_instance_valid(layer)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _modal_active():
			return
		if not completed:
			_on_pause()
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if model != null and not completed:
			_save_resume()


func _on_settings_changed() -> void:
	UI.invalidate_theme()
	theme = UI.theme()
	if magnify_panel != null:
		magnify_panel.visible = AppSettings.tile_magnifier
	_update_magnifier(selected_tile)
	if board_view != null:
		board_view._layout_tiles()
		board_view.queue_redraw()
	_refresh_rack_ui()
	_update_hud()


func _reset_rack() -> void:
	rack_slots.clear()
	rack_effects = {"x2_moves": 0, "time_moves": 0, "wild_moves": 0}
	rack_bonus_bank = 0
	_refresh_rack_ui()


func _rack_state() -> Dictionary:
	return {
		"slots": rack_slots.duplicate(true),
		"effects": rack_effects.duplicate(true),
		"bank": rack_bonus_bank,
	}


func _load_rack_state(source: Dictionary) -> void:
	_reset_rack()
	var rack = source.get("rack", {})
	if not (rack is Dictionary):
		_refresh_rack_ui()
		return
	var slots = rack.get("slots", [])
	if slots is Array:
		for s in slots:
			if s is Dictionary:
				rack_slots.append({
					"face_id": str(s.get("face_id", "")),
					"bonus": str(s.get("bonus", "")),
					"age": int(s.get("age", 0)),
				})
	var effects = rack.get("effects", {})
	if effects is Dictionary:
		for k in rack_effects.keys():
			rack_effects[k] = maxi(0, int(effects.get(k, rack_effects[k])))
	rack_bonus_bank = maxi(0, int(rack.get("bank", 0)))
	_refresh_rack_ui()


func _apply_rack_match(a: MahjongTile, b: MahjongTile) -> Dictionary:
	# Age existing tokens (expire by number of moves).
	var next: Array = []
	for slot in rack_slots:
		var age := int(slot.get("age", 0)) + 1
		var life := Balance.RACK_TOKEN_LIFE_MOVES
		if int(rack_effects.get("time_moves", 0)) > 0:
			life += Balance.RACK_SPECIAL_TIME_MOVES
		if age < life:
			slot["age"] = age
			next.append(slot)
	rack_slots = next

	# Activate special effects from matched tiles (last X matches).
	_apply_special_from_tile(a)
	_apply_special_from_tile(b)

	# Add new token for this match.
	var token_bonus := ""
	for t in [a, b]:
		var bkind := str(t.bonus)
		if not bkind.is_empty():
			token_bonus = bkind
			break
	rack_slots.append({"face_id": a.face_id, "bonus": token_bonus, "age": 0})
	if rack_slots.size() > Balance.RACK_SLOTS:
		rack_slots = rack_slots.slice(rack_slots.size() - Balance.RACK_SLOTS, rack_slots.size())

	# Score rack.
	var mult := 1.0
	if int(rack_effects.get("x2_moves", 0)) > 0:
		mult += 1.0
	var points := int(round(float(Balance.RACK_MATCH_BASE) * mult))
	if int(rack_effects.get("wild_moves", 0)) > 0:
		points += 150
	rack_bonus_bank += points
	var coins := maxi(0, int(round(float(points) * Balance.COINS_PER_POINT * 0.25)))

	var filled := rack_slots.size() >= Balance.RACK_SLOTS
	var fill_bonus := 0
	if filled:
		fill_bonus = Balance.RACK_FILL_BONUS + int(round(float(Balance.RACK_FILL_BONUS_PER_MULT) * mult))
		points += fill_bonus
		coins += maxi(1, int(round(float(fill_bonus) * Balance.COINS_PER_POINT * 0.25)))
		rack_bonus_bank = 0
		rack_slots.clear()
		_show_rack_fill_bonus(fill_bonus)

	# Consume effect durations (by matches).
	for k in ["x2_moves", "time_moves", "wild_moves"]:
		if int(rack_effects.get(k, 0)) > 0:
			rack_effects[k] = int(rack_effects[k]) - 1

	_refresh_rack_ui()
	return {"points": points, "coins": coins, "filled": filled, "fill_bonus": fill_bonus, "mult": mult}


func _apply_special_from_tile(tile: MahjongTile) -> void:
	match str(tile.bonus):
		"rack_x2":
			rack_effects["x2_moves"] = maxi(int(rack_effects.get("x2_moves", 0)), Balance.RACK_SPECIAL_X2_MOVES)
		"rack_time":
			rack_effects["time_moves"] = maxi(int(rack_effects.get("time_moves", 0)), Balance.RACK_SPECIAL_TIME_MOVES)
		"rack_wild":
			rack_effects["wild_moves"] = maxi(int(rack_effects.get("wild_moves", 0)), Balance.RACK_SPECIAL_WILD_MOVES)
		"gold":
			# Small perk: keep rack warm for one more move.
			if int(rack_effects.get("wild_moves", 0)) <= 0:
				rack_effects["wild_moves"] = 1


func _show_rack_fill_bonus(amount: int) -> void:
	if board_view == null:
		return
	var center := board_view.size * 0.5
	celebration.flash(UI.GOLD_LIGHT, 0.22, 0.35)
	_spawn_score_popup(amount, center)
	UI.toast(self, "RACK FULL! +%s BONUS" % UI.format_number(amount))
	AudioManager.play_sfx("win", 1.15, 0.5)
	AudioManager.haptic(35)


func _refresh_rack_ui() -> void:
	if rack_row == null:
		return
	for i in range(rack_row.get_child_count()):
		var slot := rack_row.get_child(i) as PanelContainer
		if slot == null:
			continue
		var center := slot.get_node_or_null("Center") as Control
		if center == null:
			continue
		for c in center.get_children():
			c.queue_free()
		var base_sb = slot.get_theme_stylebox("panel")
		var sb: StyleBoxFlat = (base_sb.duplicate() if base_sb != null else StyleBoxFlat.new())
		if i < rack_slots.size():
			var token: Dictionary = rack_slots[i]
			sb.bg_color = Color(0.16, 0.12, 0.06, 0.96)
			sb.border_color = UI.GOLD_LIGHT
			sb.set_border_width_all(3)
			var vb := VBoxContainer.new()
			vb.alignment = BoxContainer.ALIGNMENT_CENTER
			vb.add_theme_constant_override("separation", 2)
			var face := TextureRect.new()
			face.custom_minimum_size = Vector2(68, 82)
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var face_id := str(token.get("face_id", ""))
			if not face_id.is_empty() and ResourceLoader.exists(MatchRules.face_texture_path(face_id)):
				face.texture = load(MatchRules.face_texture_path(face_id))
			vb.add_child(face)
			var age := int(token.get("age", 0))
			var life := Balance.RACK_TOKEN_LIFE_MOVES
			if int(rack_effects.get("time_moves", 0)) > 0:
				life += Balance.RACK_SPECIAL_TIME_MOVES
			var left := maxi(0, life - age)
			var moves_label := Label.new()
			moves_label.text = "%d moves" % left
			moves_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			moves_label.add_theme_font_size_override("font_size", 16)
			moves_label.add_theme_color_override("font_color", UI.CREAM)
			vb.add_child(moves_label)
			center.add_child(vb)
		else:
			sb.bg_color = Color(1, 1, 1, 0.06)
			sb.border_color = Color(UI.GOLD, 0.45)
			sb.set_border_width_all(2)
			var lbl := Label.new()
			lbl.text = str(i + 1)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl.add_theme_font_size_override("font_size", 28)
			lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.25))
			center.add_child(lbl)
		slot.add_theme_stylebox_override("panel", sb)

	if rack_info_label != null:
		var parts: Array = []
		if int(rack_effects.get("x2_moves", 0)) > 0:
			parts.append("RACK x2 (%d moves)" % int(rack_effects["x2_moves"]))
		if int(rack_effects.get("time_moves", 0)) > 0:
			parts.append("+TIME (%d moves)" % int(rack_effects["time_moves"]))
		if int(rack_effects.get("wild_moves", 0)) > 0:
			parts.append("WILD BONUS (%d moves)" % int(rack_effects["wild_moves"]))
		if parts.is_empty():
			rack_info_label.text = "Fill all %d slots for a BIG BONUS!" % Balance.RACK_SLOTS
		else:
			rack_info_label.text = "  •  ".join(parts)


func _update_magnifier(tile: MahjongTile) -> void:
	if magnify_panel == null:
		return
	magnify_panel.visible = AppSettings.tile_magnifier
	if magnify_face == null or magnify_label == null:
		return
	if tile == null or not AppSettings.tile_magnifier:
		magnify_face.texture = null
		magnify_label.text = "Tap a tile"
		return
	if ResourceLoader.exists(MatchRules.face_texture_path(tile.face_id)):
		magnify_face.texture = load(MatchRules.face_texture_path(tile.face_id))
	var name := MatchRules.face_label(tile.face_id)
	if not tile.bonus.is_empty():
		name += "\n" + _bonus_name(tile.bonus)
	magnify_label.text = name


func _bonus_name(kind: String) -> String:
	match str(kind):
		"gold":
			return "Gold bonus"
		"scatter":
			return "Lantern bonus"
		"rack_x2":
			return "Rack x2 for 3 matches"
		"rack_time":
			return "Rack +time for 2 matches"
		"rack_wild":
			return "Rack wild bonus for 2 matches"
		_:
			return str(kind).capitalize()


var _score_pulse: Tween


func _style_score_label() -> void:
	if score_label == null:
		return
	var col := UI.GOLD_LIGHT
	var font_size := 88
	if score >= 15000:
		col = Color("#FF6AD5")
		font_size = 118
	elif score >= 6000:
		col = Color("#FFB347")
		font_size = 106
	elif score >= 2000:
		col = Color("#FFE27A")
		font_size = 96
	score_label.add_theme_color_override("font_color", col)
	score_label.add_theme_font_size_override("font_size", int(round(float(font_size) * AppSettings.text_scale())))


func _animate_score_gain() -> void:
	if score_label == null or AppSettings.reduce_motion:
		return
	if _score_pulse != null and _score_pulse.is_valid():
		_score_pulse.kill()
	score_label.pivot_offset = score_label.size * 0.5
	score_label.scale = Vector2.ONE
	_score_pulse = create_tween()
	var bump := 1.08
	if score >= 6000:
		bump = 1.14
	if score >= 15000:
		bump = 1.22
	_score_pulse.tween_property(score_label, "scale", Vector2(bump, bump), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_score_pulse.tween_property(score_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
