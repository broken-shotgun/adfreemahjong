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

var rack_slots: Array = [] # each: {face_id:String, group_id:String, bonus:String}
var rack_preview: Dictionary = {} # temporary token for the currently selected tile
var rack_group := ""
var rack_effects: Dictionary = {"x2_matches": 0, "grace": 0, "wild_matches": 0}
var rack_bonus_bank := 0
var rack_streak := 0
var rack_trio_awarded := false

var _earned_box_tier := ""
var _time_accum := 0.0
var _hint_timer := 0.0
var _fever_active := false
var _modal: Dictionary = {}

var coin_label: Label
var score_label: Label
var detail_score_label: Label
var score_chip: Button
var score_layer: Control
var _popup_layer: Control
var time_label: Label
var combo_label: Label
var tiles_label: Label
var progress: ProgressBar
var undo_button: Button
var hint_button: Button
var shuffle_button: Button
var heat_bar: ProgressBar
var heat_caption: Label
var fever_label: Label
var jackpot_label: Label
var jackpot_bar: ProgressBar
var scatter_icons: Array = []
var rack_row: HBoxContainer
var rack_panel: PanelContainer
var rack_info_label: Label
var rack_empty_label: Label
var magnify_panel: PanelContainer
var magnify_face: TextureRect
var magnify_label: Label
var _score_detail_layer: Control
var _score_detail_panel: PanelContainer

var undo_left := 1
var hint_left := 1
var shuffle_left := 1
var _drag_tile: MahjongTile = null

# Retention modes: normal | daily | time_trial
var game_mode := "normal"
var daily_date := ""
var time_par := 0.0
var time_left := 0.0
var bought_undo := false
var bought_hint := false
var bought_shuffle := false
var time_caption: Label = null
var _daily_reward: Dictionary = {}
var _time_medal := ""
var _mastery_bonus := 0


func _ready() -> void:
	theme = UI.theme()
	tracker = ComboTracker.new()
	game_mode = GameState.pending_mode if GameState.pending_mode in ["normal", "daily", "time_trial"] else "normal"
	daily_date = GameState.pending_daily_date
	if game_mode == "daily":
		level_id = 0
		if daily_date.is_empty():
			daily_date = DailyRewards.today_key()
		level = {"id": 0, "layout": Balance.DAILY_PUZZLE_LAYOUT, "name": "Daily Puzzle"}
		layout = LevelCatalog.get_layout(Balance.DAILY_PUZZLE_LAYOUT)
	else:
		level_id = GameState.pending_level_id
		if level_id <= 0:
			level_id = 1
		level = LevelCatalog.get_level(level_id)
		if level.is_empty():
			level_id = 1
			level = LevelCatalog.get_level(level_id)
		layout = LevelCatalog.layout_for_level(level_id)

	UI.add_background(self, Economy.equipped_background_id())
	var col := UI.screen_column(self, 980.0, 8.0)
	col.add_theme_constant_override("separation", 6)
	_build_header(col)
	_build_board(col)
	_build_actions(col)

	_popup_layer = Control.new()
	_popup_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_layer.z_index = UI.OVERLAY_Z - 3
	add_child(_popup_layer)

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
	var bar := UI.hbox(8)
	col.add_child(bar)
	var back := UI.icon_button("res://assets/ui/icon_back.svg", 52, "Back")
	back.pressed.connect(_on_back)
	bar.add_child(back)

	var rack_wrap := Control.new()
	rack_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rack_wrap.custom_minimum_size = Vector2(0, 132)
	bar.add_child(rack_wrap)
	_build_rack(rack_wrap)

	var pause := UI.icon_button("res://assets/ui/icon_pause.svg", 52, "Pause")
	pause.pressed.connect(_on_pause)
	bar.add_child(pause)


func _build_hud_details(panel: PanelContainer) -> VBoxContainer:
	var box := UI.vbox(8)
	panel.add_child(box)

	var top := UI.hbox(10)
	box.add_child(top)
	var score_box := UI.vbox(0)
	score_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_box.add_child(UI.label("SCORE", "TinyLabel"))
	detail_score_label = UI.label("0", "BigScoreLabel")
	detail_score_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	score_box.add_child(detail_score_label)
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
	time_caption = time_stat["caption"]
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
	return box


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
	return {"root": box, "caption": cap, "value": value}


func _build_rack(parent: Control) -> void:
	# Top rack: visible, glowing tray that holds full tile graphics.
	rack_panel = PanelContainer.new()
	rack_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rack_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var rack_sb := StyleBoxFlat.new()
	rack_sb.bg_color = Color(0.05, 0.03, 0.07, 0.72)
	rack_sb.border_color = Color(UI.GOLD_LIGHT, 0.95)
	rack_sb.set_border_width_all(3)
	rack_sb.corner_radius_top_left = 14
	rack_sb.corner_radius_top_right = 14
	rack_sb.corner_radius_bottom_left = 14
	rack_sb.corner_radius_bottom_right = 14
	rack_sb.shadow_color = Color(UI.GOLD_LIGHT, 0.35)
	rack_sb.shadow_size = 10
	rack_sb.shadow_offset = Vector2.ZERO
	rack_panel.add_theme_stylebox_override("panel", rack_sb)
	parent.add_child(rack_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	rack_panel.add_child(margin)

	var stack := Control.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(stack)

	rack_row = UI.hbox(6, BoxContainer.ALIGNMENT_CENTER)
	rack_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rack_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rack_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rack_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(rack_row)

	rack_empty_label = UI.label("Matched tiles go here", "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER, true)
	rack_empty_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rack_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rack_empty_label.modulate = Color(UI.CREAM, 0.82)
	rack_empty_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(rack_empty_label)

	for i in range(Balance.RACK_SLOTS):
		var slot := PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.05)
		sb.border_color = Color(UI.GOLD, 0.35)
		sb.set_border_width_all(2)
		sb.corner_radius_top_left = 8
		sb.corner_radius_top_right = 8
		sb.corner_radius_bottom_left = 8
		sb.corner_radius_bottom_right = 8
		slot.add_theme_stylebox_override("panel", sb)
		var center := CenterContainer.new()
		center.name = "Center"
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		slot.add_child(center)
		rack_row.add_child(slot)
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
	board_view.tile_drag_started.connect(_on_tile_drag_started)
	board_view.tile_drag_ended.connect(_on_tile_drag_ended)
	scroll.add_child(board_view)

	# Floating score: does not consume any board layout height.
	score_layer = Control.new()
	score_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	score_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_layer.z_index = UI.OVERLAY_Z - 2
	panel.add_child(score_layer)
	score_chip = Button.new()
	score_chip.add_theme_stylebox_override("normal", _score_chip_style(Color(0.02, 0.02, 0.05, 0.88), Color(UI.GOLD, 0.85)))
	score_chip.add_theme_stylebox_override("hover", _score_chip_style(Color(0.08, 0.05, 0.09, 0.95), UI.GOLD_LIGHT))
	score_chip.add_theme_stylebox_override("pressed", _score_chip_style(Color(0.12, 0.08, 0.05, 0.98), UI.GOLD_LIGHT))
	score_chip.custom_minimum_size = Vector2(148, 56)
	score_chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	score_chip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	score_chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	score_chip.offset_left = -74.0
	score_chip.offset_right = 74.0
	score_chip.offset_top = 6.0
	score_chip.offset_bottom = 62.0
	score_chip.focus_mode = Control.FOCUS_NONE
	score_chip.tooltip_text = "Tap for score details"
	score_chip.pressed.connect(_on_score_pressed)
	score_layer.add_child(score_chip)
	for child in score_chip.get_children():
		if child is Label:
			child.queue_free()
	var chip_box := MarginContainer.new()
	chip_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_box.add_theme_constant_override("margin_left", 14)
	chip_box.add_theme_constant_override("margin_right", 14)
	chip_box.add_theme_constant_override("margin_top", 4)
	chip_box.add_theme_constant_override("margin_bottom", 4)
	score_chip.add_child(chip_box)
	score_label = UI.label("0", "ScoreLabel", HORIZONTAL_ALIGNMENT_CENTER)
	score_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	score_label.add_theme_font_size_override("font_size", int(round(46.0 * (AppSettings.text_scale() if Engine.get_main_loop() != null else 1.0))))
	chip_box.add_child(score_label)

	_build_score_details()


func _build_score_details() -> void:
	_score_detail_layer = Control.new()
	_score_detail_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_score_detail_layer.visible = false
	_score_detail_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_score_detail_layer.z_index = UI.OVERLAY_Z - 1
	_score_detail_layer.gui_input.connect(_on_score_detail_input)
	add_child(_score_detail_layer)

	_score_detail_panel = UI.panel("HudPanel")
	_score_detail_panel.custom_minimum_size = Vector2(280, 0)
	_score_detail_layer.add_child(_score_detail_panel)
	var inner := _build_hud_details(_score_detail_panel)

	rack_info_label = UI.label("", "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER, true)
	inner.add_child(rack_info_label)

	magnify_panel = UI.panel("PreviewPanel")
	magnify_panel.visible = AppSettings.tile_magnifier
	inner.add_child(magnify_panel)
	var mbox := UI.vbox(2)
	mbox.alignment = BoxContainer.ALIGNMENT_CENTER
	magnify_panel.add_child(mbox)
	mbox.add_child(UI.label("SELECTED", "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER))
	magnify_face = TextureRect.new()
	magnify_face.custom_minimum_size = Vector2(72, 96)
	magnify_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	magnify_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	magnify_face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mbox.add_child(magnify_face)
	magnify_label = UI.label("Tap a tile", "MutedLabel", HORIZONTAL_ALIGNMENT_CENTER, true)
	magnify_label.custom_minimum_size = Vector2(112, 0)
	mbox.add_child(magnify_label)

	_refresh_rack_ui()


func _score_chip_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.corner_radius_top_left = 18
	sb.corner_radius_top_right = 18
	sb.corner_radius_bottom_left = 18
	sb.corner_radius_bottom_right = 18
	return sb


func _on_score_pressed() -> void:
	if _score_detail_layer == null or _score_detail_panel == null:
		return
	if _score_detail_layer.visible:
		_close_score_details()
	else:
		_open_score_details()


func _open_score_details() -> void:
	_score_detail_layer.visible = true
	var layer_size := _score_detail_layer.size
	_score_detail_panel.custom_minimum_size = Vector2(minf(620.0, maxf(240.0, layer_size.x - 16.0)), 0.0)
	var panel_size := _score_detail_panel.get_combined_minimum_size()
	_score_detail_panel.size = panel_size
	var anchor := score_chip.get_global_transform() * Vector2(score_chip.size.x * 0.5, score_chip.size.y)
	var local_anchor := _score_detail_layer.get_global_transform().affine_inverse() * anchor
	var x := clampf(local_anchor.x - panel_size.x * 0.5, 8.0, maxf(8.0, layer_size.x - panel_size.x - 8.0))
	var y := clampf(local_anchor.y + 8.0, 8.0, maxf(8.0, layer_size.y - panel_size.y - 8.0))
	_score_detail_panel.position = Vector2(x, y)
	_update_hud()
	_update_combo()
	_update_casino_hud(Time.get_ticks_msec())


func _close_score_details() -> void:
	if _score_detail_layer != null:
		_score_detail_layer.visible = false


func _on_score_detail_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var local: Vector2 = _score_detail_layer.get_global_transform().affine_inverse() * event.global_position
		if not _score_detail_panel.get_rect().has_point(local):
			_close_score_details()


func _build_actions(col: VBoxContainer) -> void:
	var row := UI.hbox(10)
	col.add_child(row)

	undo_button = UI.button("Undo", "res://assets/ui/icon_undo.svg", "SecondaryButton", 84)
	undo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bind_helper_purchase(undo_button, "undo")
	row.add_child(undo_button)

	hint_button = UI.button("Hint", "res://assets/ui/icon_hint.svg", "SecondaryButton", 84)
	hint_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bind_helper_purchase(hint_button, "hint")
	row.add_child(hint_button)

	shuffle_button = UI.button("Shuffle", "res://assets/ui/icon_shuffle.svg", "SecondaryButton", 84)
	shuffle_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bind_helper_purchase(shuffle_button, "shuffle")
	row.add_child(shuffle_button)


func _load_board() -> bool:
	var resume: Dictionary = {}
	if game_mode != "daily" and GameState.pending_resume is Dictionary:
		resume = GameState.pending_resume.duplicate(true)
	GameState.pending_resume = {}
	if game_mode == "time_trial" and not resume.is_empty() and str(resume.get("mode", "time_trial")) != "time_trial":
		resume = {}
	if game_mode == "normal" and not resume.is_empty() and (str(resume.get("mode", "normal")) != "normal" or int(resume.get("level_id", 0)) != level_id):
		resume = {}
	if game_mode == "time_trial" and not resume.is_empty() and int(resume.get("level_id", 0)) != level_id:
		resume = {}

	if layout == null:
		_show_fatal("This arrangement could not be loaded.")
		return false

	var generated: Dictionary = {}
	if game_mode == "daily":
		generated = BoardGenerator.generate_for_daily(layout, daily_date)
	else:
		generated = BoardGenerator.generate_for_level(layout, level_id)
	if generated.is_empty():
		_show_fatal("This arrangement could not be generated.")
		return false

	model = BoardModel.new()
	if not model.setup(layout, generated["assignments"], generated.get("bonus_tiles", {})):
		_show_fatal("This arrangement has missing tiles.")
		return false

	total_tiles = model.tiles.size()
	time_par = Balance.time_trial_par_seconds(total_tiles)
	time_left = time_par
	if time_caption != null:
		time_caption.text = "TIME LEFT" if game_mode == "time_trial" else "TIME"
	_reset_helper_charges()
	bought_undo = false
	bought_hint = false
	bought_shuffle = false

	if resume.is_empty():
		tracker.reset()
		_reset_rack()
		if game_mode != "daily":
			SaveManager.clear_resume()
	else:
		if resume.has("board") and resume["board"] is Dictionary:
			if model.apply_dict(resume["board"]):
				score = maxi(0, int(resume.get("score", 0)))
				elapsed = maxf(0.0, float(resume.get("elapsed", 0.0)))
				if game_mode == "time_trial":
					time_left = clampf(float(resume.get("time_left", time_left)), 0.0, time_par)
				helper_uses = maxi(0, int(resume.get("helper_uses", 0)))
				session_coins = maxi(0, int(resume.get("session_coins", 0)))
				session_spin_bonus = maxi(0, int(resume.get("session_spin_bonus", 0)))
				undo_left = maxi(0, int(resume.get("undo_left", undo_left)))
				hint_left = maxi(0, int(resume.get("hint_left", hint_left)))
				shuffle_left = maxi(0, int(resume.get("shuffle_left", shuffle_left)))
				bought_undo = bool(resume.get("bought_undo", false))
				bought_hint = bool(resume.get("bought_hint", false))
				bought_shuffle = bool(resume.get("bought_shuffle", false))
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
	rack_preview.clear()
	board_view.select_tile(null)
	_update_magnifier(null)
	_refresh_rack_ui()
	_fever_active = tracker.is_fever(Time.get_ticks_msec())
	celebration.set_fever(_fever_active)
	_update_hud()
	_update_combo()
	_update_casino_hud(Time.get_ticks_msec())

	_ensure_playable_state("No moves left on this board.")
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
	if game_mode == "time_trial":
		time_left = maxf(0.0, time_left - delta)
		if time_left <= 0.0:
			_on_time_trial_timeout()
			return
	_time_accum += delta
	var now := Time.get_ticks_msec()
	tracker.tick(now)
	if _time_accum >= 0.2:
		_time_accum = 0.0
		if time_label != null:
			time_label.text = UI.format_time(time_left if game_mode == "time_trial" else elapsed)
			if game_mode == "time_trial":
				time_label.add_theme_color_override("font_color", UI.DANGER if time_left < 15.0 else UI.CREAM)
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


func _on_tile_drag_started(tile: MahjongTile) -> void:
	if completed or paused or model == null:
		return
	_drag_tile = tile
	# Drag is for visibility; also primes selection.
	if selected_tile == null:
		selected_tile = tile
		board_view.select_tile(tile)
		_update_magnifier(tile)
		_show_matches_for(tile)
		_set_rack_preview(tile)


func _on_tile_drag_ended(tile: MahjongTile, global_pos: Vector2) -> void:
	var was := _drag_tile
	_drag_tile = null
	if completed or paused or model == null or tile == null:
		return
	if not model.is_present(tile):
		return

	# Dropping on the rack "locks" the tile into play (selection) without
	# creating unsolvable states. If a matching tile is already selected,
	# complete the pair.
	if _is_point_over_rack(global_pos):
		if selected_tile != null and selected_tile.slot_id != tile.slot_id and model.can_match(selected_tile, tile):
			_do_match(selected_tile, tile)
			return
		# Lock/select this tile (safe: no board state change).
		selected_tile = tile
		board_view.select_tile(tile)
		_update_magnifier(tile)
		_show_matches_for(tile)
		_set_rack_preview(tile)
		AudioManager.play_sfx("select")
		UI.toast(self, "Tile locked in. Tap a matching tile to clear.")
		return

	# Drag onto another matching free tile also completes a pair (safe).
	var other := _tile_at_global(global_pos, tile.slot_id)
	if other != null and model.can_match(tile, other):
		selected_tile = tile
		_do_match(tile, other)
		return

	# No actionable drop: keep it selected for visibility/tap pairing.
	if was != null and model.is_present(was):
		selected_tile = was
		board_view.select_tile(was)
		_update_magnifier(was)
		_show_matches_for(was)
		_set_rack_preview(was)


func _is_point_over_rack(global_pos: Vector2) -> bool:
	if rack_panel == null or not is_instance_valid(rack_panel):
		return false
	return rack_panel.get_global_rect().has_point(global_pos)


func _tile_at_global(global_pos: Vector2, exclude_slot_id: int = -1) -> MahjongTile:
	if board_view == null or model == null:
		return null
	var best: MahjongTile = null
	var best_z := -999999
	for slot_id in board_view.views.keys():
		var sid := int(slot_id)
		if sid == exclude_slot_id:
			continue
		var view: TileView = board_view.views.get(sid)
		if view == null or not is_instance_valid(view) or not view.visible:
			continue
		if not view.get_global_rect().has_point(global_pos):
			continue
		var t: MahjongTile = model.get_tile(sid)
		if t == null or not model.is_free(t):
			continue
		var z := t.z * 200 + int(t.y) * 2 + int(t.x)
		if z > best_z:
			best_z = z
			best = t
	return best


func _on_tile_pressed(tile: MahjongTile) -> void:
	if completed or paused or model == null:
		return
	if _drag_tile != null:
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
		_set_rack_preview(tile)
		AudioManager.play_sfx("select")
		return

	if selected_tile.slot_id == tile.slot_id:
		selected_tile = null
		board_view.select_tile(null)
		_clear_rack_preview()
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
		_set_rack_preview(tile)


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
	_clear_rack_preview()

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
	var rack_result := _apply_rack_match(a, b, combos)
	if bool(rack_result.get("protected", false)):
		UI.toast(self, "RACK GUARDED!")
	var rack_combo_points := int(rack_result.get("combo_points", 0))
	var rack_combo_coins := int(rack_result.get("combo_coins", 0))
	result["combo_points"] = combo_points + rack_combo_points
	result["combo_coins"] = int(result["combo_coins"]) + rack_combo_coins
	tracker.jackpot_charge = minf(
		Balance.JACKPOT_CHARGE_MAX,
		tracker.jackpot_charge + float(rack_result.get("combo_charge", 0.0))
	)
	var rack_points := int(rack_result.get("points", 0)) + rack_combo_points
	var rack_coins := int(rack_result.get("coins", 0)) + rack_combo_coins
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
	else:
		_ensure_playable_state("No moves left after that match.")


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
	var global_center := board_view.get_global_transform() * center
	var local_center: Vector2 = (_popup_layer.get_global_transform().affine_inverse() if _popup_layer != null else Transform2D.IDENTITY.affine_inverse()) * global_center
	popup.position = local_center - Vector2(100, 34)
	popup.z_index = 10
	if _popup_layer != null:
		_popup_layer.add_child(popup)
	else:
		add_child(popup)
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
	if undo_left <= 0:
		UI.toast(self, "No undos left this level.")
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
	_clear_rack_preview()

	model.restore_pair(a, b)
	board_view.restore_pair(a, b)
	board_view.update_free_state()

	var points := maxi(0, int(entry.get("points", 0)))
	var coins := maxi(0, int(entry.get("coins", 0)))
	score = maxi(0, score - points)
	session_coins = maxi(0, session_coins - coins)
	helper_uses += 1
	undo_left = maxi(0, undo_left - 1)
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
	if hint_left <= 0:
		UI.toast(self, "No hints left this level.")
		return
	var pair := model.hint_pair()
	if pair.is_empty():
		UI.toast(self, "No pair is free — try Shuffle.")
		return
	hint_left = maxi(0, hint_left - 1)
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
	if shuffle_left <= 0:
		UI.toast(self, "No shuffles left this level.")
		_ensure_playable_state("No moves left.")
		return
	if model.remaining_count() <= 2:
		UI.toast(self, "Only one pair left - you can finish this.")
		return

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	if not model.shuffle(rng):
		UI.toast(self, "This board could not be shuffled.")
		_ensure_playable_state("No moves left.")
		return

	selected_tile = null
	board_view.select_tile(null)
	board_view.clear_hint()
	_clear_rack_preview()
	helper_uses += 1
	shuffle_left = maxi(0, shuffle_left - 1)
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
	_ensure_playable_state("No moves left after shuffle.")


func _on_level_clear() -> void:
	if completed:
		return
	completed = true
	selected_tile = null
	board_view.select_tile(null)
	board_view.clear_hint()
	AudioManager.play_sfx("win")
	AudioManager.haptic(70)

	var stars := Balance.stars_for_helper_uses(helper_uses)
	var first_clear := false
	var bonus := 0
	_earned_box_tier = ""
	_time_medal = ""
	_mastery_bonus = 0
	_daily_reward = {}

	if game_mode == "daily":
		_daily_reward = DailyRewards.complete_daily_puzzle(daily_date, score, elapsed, stars)
		if bool(_daily_reward.get("first_clear", false)):
			bonus = int(_daily_reward.get("coins", 0))
			session_coins += bonus
	else:
		first_clear = not SaveManager.is_level_cleared(level_id)
		bonus = Balance.COMPLETION_COIN_BONUS if first_clear else Balance.REPLAY_COMPLETION_BONUS
		Economy.contribute_jackpot(Balance.jackpot_contribution(bonus), false)
		Economy.add_coins(bonus, "completion")
		session_coins += bonus
		SaveManager.unlock_achievement("first_clear")
		if stars >= 3:
			SaveManager.unlock_achievement("three_stars")
		var prev_three_stars := SaveManager.three_star_count()
		SaveManager.record_level_result(level_id, stars, score, first_clear)
		if stars >= 3:
			_grant_mastery_rewards(prev_three_stars, SaveManager.three_star_count())
		var awarded := PrizeManager.award_level_box(level_id, first_clear)
		_earned_box_tier = str(awarded.get("tier", "common"))
		if game_mode == "time_trial":
			_time_medal = Balance.time_trial_medal(time_left, time_par)
			var medal_coins := Balance.time_trial_medal_coins(_time_medal)
			Economy.add_coins(medal_coins, "time_trial")
			session_coins += medal_coins
			SaveManager.record_time_trial(level_id, elapsed, _time_medal)
	SaveManager.clear_resume()
	_update_hud()
	_update_casino_hud(Time.get_ticks_msec())

	await get_tree().create_timer(0.5).timeout
	_run_bonus_spin()
	await get_tree().create_timer(0.95).timeout
	_show_results(stars, bonus, first_clear, _earned_box_tier)


func _grant_mastery_rewards(prev_three_stars: int, new_three_stars: int) -> void:
	var prev_level := MasteryDefs.level_for_three_stars(prev_three_stars)
	var new_level := MasteryDefs.level_for_three_stars(new_three_stars)
	var mastery := SaveManager.mastery_data()
	var claimed_levels: Array = mastery.get("claimed_levels", [])
	var claimed_prestiges: Array = mastery.get("claimed_prestiges", [])
	var total := 0
	for lvl in range(maxi(2, prev_level + 1), new_level + 1):
		if claimed_levels.has(lvl):
			continue
		claimed_levels.append(lvl)
		total += MasteryDefs.level_reward(lvl)
	for idx in range(MasteryDefs.prestige_index_for_level(prev_level) + 1, MasteryDefs.prestige_index_for_level(new_level) + 1):
		if claimed_prestiges.has(idx):
			continue
		claimed_prestiges.append(idx)
		total += MasteryDefs.prestige_reward(idx)
	if total <= 0:
		return
	mastery["claimed_levels"] = claimed_levels
	mastery["claimed_prestiges"] = claimed_prestiges
	SaveManager.data["mastery"] = mastery
	SaveManager.save_game()
	_mastery_bonus = total
	Economy.add_coins(total, "mastery")
	session_coins += total


func _on_time_trial_timeout() -> void:
	if completed or paused:
		return
	paused = true
	_save_resume()
	_show_fail_modal("Time's Up", "", "The clock ran out before this arrangement was cleared.")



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

	var title := "Arrangement Complete"
	if game_mode == "daily":
		title = "Daily Puzzle Complete"
	elif game_mode == "time_trial":
		title = "Time Trial Complete"
	elif is_final:
		title = "Journey Complete"
	UI.modal_title(content, title)

	var star_row := UI.star_row(stars, 66, 3)
	star_row.modulate.a = 0.0
	content.add_child(star_row)
	if not AppSettings.reduce_motion:
		var star_tween := star_row.create_tween()
		star_tween.tween_interval(0.12)
		star_tween.tween_property(star_row, "modulate:a", 1.0, 0.32)

	var name_label := UI.label(_display_title(), "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(name_label)

	_add_result_row(content, "Score", UI.format_number(score))
	_add_result_row(content, "Time", UI.format_time(elapsed))
	if game_mode == "time_trial":
		_add_result_row(content, "Par time", UI.format_time(time_par))
		_add_result_row(content, "Medal", _time_medal.capitalize())
	_add_result_row(content, "Helpers used", str(helper_uses))
	_add_result_row(content, "Best combo", "x%.1f" % tracker.best_multiplier)
	_add_result_row(content, "Longest chain", str(tracker.best_chain))
	if tracker.jackpots > 0:
		_add_result_row(content, "Jackpots", str(tracker.jackpots))
	if session_spin_bonus > 0:
		_add_result_row(content, "Bonus spin", "+%s" % UI.format_number(session_spin_bonus))
	if _mastery_bonus > 0:
		_add_result_row(content, "Mastery reward", "+%s" % UI.format_number(_mastery_bonus))
	_add_result_row(content, "J-coins earned", "+%s" % UI.format_number(session_coins))

	var bonus_label := ""
	if game_mode == "daily":
		bonus_label = "Daily puzzle reward  +%s" % UI.format_number(Balance.DAILY_PUZZLE_CLEAR_COINS) if bool(_daily_reward.get("first_clear", false)) else "Already claimed today"
	elif first_clear:
		bonus_label = "First clear bonus  +%s" % UI.format_number(Balance.COMPLETION_COIN_BONUS)
	else:
		bonus_label = "Replay bonus  +%s" % UI.format_number(Balance.REPLAY_COMPLETION_BONUS)
	if game_mode == "time_trial":
		bonus_label += "  ·  %s medal  +%s" % [_time_medal.capitalize(), UI.format_number(Balance.time_trial_medal_coins(_time_medal))]
	var bonus_text := UI.label(bonus_label, "MutedLabel", HORIZONTAL_ALIGNMENT_CENTER, true)
	content.add_child(bonus_text)

	if not box_tier.is_empty() or (game_mode == "daily" and bool(_daily_reward.get("box", false))):
		var box_row := UI.panel("PillPanel")
		var box_inner := UI.hbox(12, BoxContainer.ALIGNMENT_CENTER)
		box_row.add_child(box_inner)
		box_inner.add_child(UI.icon("res://assets/ui/icon_key.svg", 42))
		var box_text := "Prize box earned" if box_tier.is_empty() else "Prize box earned · %s" % PrizeRarity.box_label(box_tier)
		box_inner.add_child(UI.label(box_text, "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER))
		content.add_child(box_row)

	var row := UI.modal_buttons(content)
	if game_mode == "daily":
		UI.modal_button(row, "Main Menu", true, func() -> void:
			UI.close_modal(_modal)
			_modal = {}
			GameState.return_to_menu()
		)
	else:
		if not is_final:
			UI.modal_button(row, "Next", true, func() -> void:
				UI.close_modal(_modal)
				_modal = {}
				if game_mode == "time_trial":
					GameState.start_time_trial(level_id + 1)
				else:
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
			if game_mode == "time_trial":
				GameState.start_time_trial(level_id)
			else:
				GameState.start_level(level_id, {})
		)
		if not is_final:
			UI.modal_button(row, "Journey", false, func() -> void:
				UI.close_modal(_modal)
				_modal = {}
				GameState.return_to_map()
			)


func _display_title() -> String:
	if game_mode == "daily":
		return "Daily Puzzle · %s" % daily_date
	if game_mode == "time_trial":
		return "Time Trial · %s" % str(level.get("name", "Level %d" % level_id))
	return str(level.get("name", "Level %d" % level_id))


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

	var coin_row := UI.hbox(10, BoxContainer.ALIGNMENT_CENTER)
	coin_row.add_child(UI.icon("res://assets/ui/icon_coin.svg", 32))
	coin_row.add_child(UI.label(UI.format_number(Economy.coins()), "GoldLabel", HORIZONTAL_ALIGNMENT_LEFT))
	content.add_child(coin_row)

	var body := UI.modal_body(content, "Your progress is saved automatically.\n\n%s\nTime %s · Score %s" % [
		_display_title(),
		UI.format_time(time_left if game_mode == "time_trial" else elapsed),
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
		_restart_current_mode()
	)
	UI.modal_button(row, "Journey" if game_mode != "daily" else "Main Menu", false, func() -> void:
		UI.close_modal(_modal)
		_modal = {}
		if game_mode == "daily":
			GameState.return_to_menu()
		else:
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
		if game_mode == "daily":
			GameState.return_to_menu()
		else:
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
		_sync_score_chip_size()
	if detail_score_label != null:
		detail_score_label.text = UI.format_number(score)
	if time_label != null:
		time_label.text = UI.format_time(elapsed)
	if tiles_label != null:
		tiles_label.text = str(model.remaining_count())
	if progress != null:
		progress.max_value = maxf(1.0, float(total_tiles))
		progress.value = float(total_tiles - model.remaining_count())
	if coin_label != null:
		coin_label.text = UI.format_number(Economy.coins())
	_refresh_helper_buttons()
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
	if completed or model == null or game_mode == "daily":
		return
	SaveManager.set_resume({
		"mode": game_mode,
		"daily_date": daily_date,
		"level_id": level_id,
		"time_left": time_left,
		"bought_undo": bought_undo,
		"bought_hint": bought_hint,
		"bought_shuffle": bought_shuffle,
		"board": model.to_dict(),
		"score": score,
		"elapsed": elapsed,
		"helper_uses": helper_uses,
		"history": history.duplicate(true),
		"session_coins": session_coins,
		"session_spin_bonus": session_spin_bonus,
		"tracker": tracker.to_dict(),
		"rack": _rack_state(),
		"undo_left": undo_left,
		"hint_left": hint_left,
		"shuffle_left": shuffle_left,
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
		if _score_detail_layer != null and _score_detail_layer.visible:
			_close_score_details()
			get_viewport().set_input_as_handled()
			return
		if not completed:
			_on_pause()
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if game_mode != "daily" and model != null and not completed:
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


func _reset_helper_charges() -> void:
	undo_left = maxi(0, Balance.BASE_UNDOS + _helper_upgrade_bonus("undo"))
	hint_left = maxi(0, Balance.BASE_HINTS + _helper_upgrade_bonus("hint"))
	shuffle_left = maxi(0, Balance.BASE_SHUFFLES + _helper_upgrade_bonus("shuffle"))


func _helper_upgrade_bonus(kind: String) -> int:
	# Stored as persistent upgrades (awarded from prize boxes).
	return maxi(0, int(SaveManager.data.get("helper_upgrades", {}).get(kind, 0)))


func _refresh_helper_buttons() -> void:
	_configure_helper_button(undo_button, "Undo", undo_left, "undo", history.is_empty())
	_configure_helper_button(hint_button, "Hint", hint_left, "hint", false)
	_configure_helper_button(shuffle_button, "Shuffle", shuffle_left, "shuffle", false)


func _configure_helper_button(button: Button, label_text: String, left: int, kind: String, blocked: bool) -> void:
	if button == null:
		return
	var bought := _helper_bought(kind)
	var cost := Balance.helper_purchase_cost(kind)
	if left > 0:
		button.text = "%s (%d)" % [label_text, left]
		button.disabled = blocked or completed or paused
		button.tooltip_text = "%d left this level" % left
	elif not bought and Economy.can_afford(cost):
		button.text = "Buy %s" % label_text
		button.disabled = completed or paused
		button.tooltip_text = "Buy 1 extra %s for %s J-coins (once per attempt)" % [label_text.to_lower(), UI.format_number(cost)]
	else:
		button.text = "%s (0)" % label_text
		button.disabled = true
		button.tooltip_text = "Extra %s already bought this attempt" % label_text.to_lower() if bought else "Not enough J-coins (%s)" % UI.format_number(cost)


func _helper_bought(kind: String) -> bool:
	match kind:
		"undo": return bought_undo
		"hint": return bought_hint
		"shuffle": return bought_shuffle
		_:
			return false


func _set_helper_bought(kind: String) -> void:
	match kind:
		"undo": bought_undo = true
		"hint": bought_hint = true
		"shuffle": bought_shuffle = true


func _on_buy_helper(kind: String) -> void:
	if completed or paused or model == null or _helper_bought(kind):
		return
	var cost := Balance.helper_purchase_cost(kind)
	if cost <= 0:
		return
	if not Economy.spend(cost):
		UI.toast(self, "Need %s J-coins for an extra %s." % [UI.format_number(cost), kind])
		return
	_set_helper_bought(kind)
	match kind:
		"undo":
			undo_left += 1
		"hint":
			hint_left += 1
		"shuffle":
			shuffle_left += 1
	# Buying grants a charge; using it increments helper_uses (and affects stars).
	SaveManager.add_stat("helpers_bought")
	AudioManager.play_sfx("select")
	UI.toast(self, "Extra %s ready!" % kind)
	_save_resume()
	_update_hud()


func _bind_helper_purchase(button: Button, kind: String) -> void:
	var action := func() -> void:
		var left := 0
		match kind:
			"undo": left = undo_left
			"hint": left = hint_left
			"shuffle": left = shuffle_left
		if left <= 0 and not _helper_bought(kind):
			_on_buy_helper(kind)
			return
		match kind:
			"undo": _on_undo()
			"hint": _on_hint()
			"shuffle": _on_shuffle()
	button.pressed.connect(action)


func _sync_score_chip_size() -> void:
	if score_chip == null or score_label == null:
		return
	var text_size := score_label.get_minimum_size()
	var target_w := clampf(text_size.x + 36.0, 148.0, 420.0)
	var target_h := maxf(56.0, text_size.y + 18.0)
	score_chip.custom_minimum_size = Vector2(target_w, target_h)
	score_chip.offset_left = -target_w * 0.5
	score_chip.offset_right = target_w * 0.5
	score_chip.offset_top = 6.0
	score_chip.offset_bottom = 6.0 + target_h


func _ensure_playable_state(context: String = "") -> void:
	if completed or model == null:
		return
	if model.remaining_count() <= 0 or model.has_moves():
		return
	if shuffle_left > 0:
		UI.toast(self, "%s Shuffle available (%d left)." % [context, shuffle_left])
		return
	_show_fail_modal("No Moves Left", context)


func _show_fail_modal(title: String, context: String = "", message: String = "There are no matching free pairs left on this board.") -> void:
	if completed or _modal_active():
		return
	paused = true
	_save_resume()
	_modal = UI.show_modal(self, 780)
	var content: VBoxContainer = _modal["content"]
	UI.modal_title(content, title)
	var body_text := message
	if not context.is_empty():
		body_text = context + "\n\n" + body_text
	if title == "No Moves Left":
		body_text += "\n\nNo shuffles remaining this level."
	body_text += "\nUndo: %d   Hint: %d   Shuffle: %d" % [undo_left, hint_left, shuffle_left]
	body_text += "\n\nRetry a fresh board for %s J-coins, or pick another arrangement." % UI.format_number(Balance.RETRY_BOARD_COST)
	UI.modal_body(content, body_text)
	var row := UI.modal_buttons(content)
	if Economy.can_afford(Balance.RETRY_BOARD_COST):
		UI.modal_button(row, "Retry (%s)" % UI.format_number(Balance.RETRY_BOARD_COST), true, func() -> void:
			if not Economy.spend(Balance.RETRY_BOARD_COST):
				UI.toast(self, "Not enough J-coins.")
				return
			SaveManager.add_stat("retries_bought")
			UI.close_modal(_modal)
			_modal = {}
			_restart_current_mode()
		)
	UI.modal_button(row, "Journey" if game_mode == "normal" else "Main Menu", false, func() -> void:
		UI.close_modal(_modal)
		_modal = {}
		completed = true
		SaveManager.clear_resume()
		if game_mode == "daily":
			GameState.return_to_menu()
		else:
			GameState.return_to_map()
	)
	if title == "No Moves Left" and undo_left > 0 and not history.is_empty():
		UI.modal_button(row, "Use Undo (%d)" % undo_left, false, func() -> void:
			UI.close_modal(_modal)
			_modal = {}
			paused = false
			_on_undo()
		)
	if title == "No Moves Left" and shuffle_left <= 0 and not bought_shuffle and Economy.can_afford(Balance.EXTRA_SHUFFLE_COST):
		UI.modal_button(row, "Buy Shuffle (%s)" % UI.format_number(Balance.EXTRA_SHUFFLE_COST), false, func() -> void:
			UI.close_modal(_modal)
			_modal = {}
			paused = false
			_on_buy_helper("shuffle")
			_on_shuffle()
		)


func _restart_current_mode() -> void:
	completed = true
	SaveManager.clear_resume()
	match game_mode:
		"daily": GameState.start_daily(daily_date)
		"time_trial": GameState.start_time_trial(level_id)
		_: GameState.start_level(level_id, {})


func _reset_rack() -> void:
	rack_slots.clear()
	rack_preview.clear()
	rack_group = ""
	rack_effects = {"x2_matches": 0, "grace": 0, "wild_matches": 0}
	rack_bonus_bank = 0
	rack_streak = 0
	rack_trio_awarded = false
	_refresh_rack_ui()


func _rack_state() -> Dictionary:
	return {
		"group": rack_group,
		"slots": rack_slots.duplicate(true),
		"effects": rack_effects.duplicate(true),
		"bank": rack_bonus_bank,
		"streak": rack_streak,
		"trio_awarded": rack_trio_awarded,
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
				var face_id := str(s.get("face_id", ""))
				var group_id := str(s.get("group_id", MatchRules.group_for(face_id)))
				rack_slots.append({
					"face_id": face_id,
					"group_id": group_id,
					"bonus": str(s.get("bonus", "")),
				})
	rack_group = str(rack.get("group", ""))
	if rack_group.is_empty() and not rack_slots.is_empty():
		rack_group = str(rack_slots[0].get("group_id", ""))
	var effects = rack.get("effects", {})
	if effects is Dictionary:
		# Support legacy saves from the move-expiry rack.
		rack_effects["x2_matches"] = maxi(0, int(effects.get("x2_matches", effects.get("x2_moves", 0))))
		rack_effects["grace"] = maxi(0, int(effects.get("grace", effects.get("time_moves", 0))))
		rack_effects["wild_matches"] = maxi(0, int(effects.get("wild_matches", effects.get("wild_moves", 0))))
	rack_bonus_bank = maxi(0, int(rack.get("bank", 0)))
	rack_streak = maxi(0, int(rack.get("streak", 0)))
	rack_trio_awarded = bool(rack.get("trio_awarded", rack_slots.size() >= 3))
	_refresh_rack_ui()


func _set_rack_preview(tile: MahjongTile) -> void:
	if tile == null:
		_clear_rack_preview()
		return
	var group := str(tile.group_id)
	if group.is_empty():
		group = MatchRules.group_for(tile.face_id)
	rack_preview = {
		"face_id": tile.face_id,
		"group_id": group,
		"bonus": str(tile.bonus),
	}
	_refresh_rack_ui()


func _clear_rack_preview() -> void:
	if not rack_preview.is_empty():
		rack_preview.clear()
		_refresh_rack_ui()


func _apply_rack_match(a: MahjongTile, b: MahjongTile, combo_ids: Array = []) -> Dictionary:
	var totals := {"points": 0, "coins": 0, "charge": 0.0}
	var reward := Balance.combo_reward_scale(maxi(1, combo))

	var add_rack_combo := func(id: String) -> void:
		var def := ComboDefs.get_def(id)
		if def.is_empty() or combo_ids.has(id):
			return
		combo_ids.append(id)
		var pts := int(round(float(def.get("points", 0)) * reward))
		var cns := int(def.get("coins", 0))
		if cns > 0:
			cns = maxi(1, int(round(float(cns) * reward)))
		totals["points"] = int(totals["points"]) + pts
		totals["coins"] = int(totals["coins"]) + cns
		totals["charge"] = float(totals["charge"]) + float(def.get("charge", 0.0))

	var group_a := str(a.group_id)
	if group_a.is_empty():
		group_a = MatchRules.group_for(a.face_id)
	var group_b := str(b.group_id)
	if group_b.is_empty():
		group_b = MatchRules.group_for(b.face_id)
	var same_set := rack_slots.is_empty() or group_a == rack_group
	var protected := false
	var did_reset := false

	# Grace (from combos / special tiles) protects the rack from one off-type reset.
	if not same_set and int(rack_effects.get("grace", 0)) > 0:
		rack_effects["grace"] = int(rack_effects["grace"]) - 1
		protected = true
		add_rack_combo.call("rack_guard")
	elif not same_set:
		rack_slots.clear()
		rack_group = ""
		rack_effects = {"x2_matches": 0, "grace": 0, "wild_matches": 0}
		rack_bonus_bank = 0
		rack_streak = 0
		rack_trio_awarded = false
		did_reset = true

	# Activate special effects from matched tiles after any reset so new perks survive.
	_apply_special_from_tile(a)
	_apply_special_from_tile(b)

	# Existing combos feed the rack: guards, extra tokens, and effect boosts.
	var extra_tokens := 0
	var existing_combos: Array = combo_ids.duplicate()
	for cid in existing_combos:
		match str(cid):
			"big3_suit", "suit_streak", "quad", "wind_sweep", "dragon_rally", "flower_power", "season_cycle":
				rack_effects["grace"] = mini(2, maxi(int(rack_effects.get("grace", 0)), 1))
				extra_tokens += 1
			"rainbow_suits", "big3_rainbow", "speed_demon", "comeback":
				rack_effects["wild_matches"] = maxi(int(rack_effects.get("wild_matches", 0)), Balance.RACK_SPECIAL_WILD_MATCHES)
			"golden_pair", "scatter", "scatter_bonus":
				extra_tokens += 1
			"fever", "jackpot", "clean_finish":
				rack_effects["x2_matches"] = maxi(int(rack_effects.get("x2_matches", 0)), Balance.RACK_SPECIAL_X2_MATCHES)
				extra_tokens += 2

	# Combo streaks grant rack protection (durable, not turn-based expiry).
	if combo >= Balance.RACK_COMBO_GRACE_CHAIN and not rack_slots.is_empty():
		rack_effects["grace"] = mini(2, maxi(int(rack_effects.get("grace", 0)), 1))

	if not protected:
		rack_group = group_a
		rack_streak += 1
		# Both tiles of the completed pair join the rack (preview tile + second tile).
		_append_rack_token(a.face_id, group_a, str(a.bonus))
		_append_rack_token(b.face_id, group_b, str(b.bonus))
		# Gold/scatter bonus tiles and existing-combo rewards add extra tokens.
		for t in [a, b]:
			if str(t.bonus) in ["gold", "scatter", "rack_x2", "rack_time", "rack_wild"]:
				extra_tokens += 1
		for i in range(extra_tokens):
			_append_rack_token(a.face_id, group_a, "")
		if rack_streak >= 3 and rack_streak % 3 == 0:
			add_rack_combo.call("rack_streak")
		if not rack_trio_awarded and rack_slots.size() >= 3:
			rack_trio_awarded = true
			add_rack_combo.call("rack_trio")
	else:
		rack_streak = 0

	if int(rack_effects.get("x2_matches", 0)) > 0:
		add_rack_combo.call("rack_doubled")
	if int(rack_effects.get("wild_matches", 0)) > 0:
		add_rack_combo.call("rack_wild")
	if tracker != null and tracker.is_fever(Time.get_ticks_msec()):
		add_rack_combo.call("rack_fever")
		if not protected and rack_slots.size() < Balance.RACK_SLOTS:
			_append_rack_token(a.face_id, group_a, "")

	# Score rack.
	var mult := 1.0 + 0.15 * float(maxi(0, rack_slots.size() - 1))
	if int(rack_effects.get("x2_matches", 0)) > 0:
		mult += 1.0
	var points := int(round(float(Balance.RACK_MATCH_BASE) * mult))
	if int(rack_effects.get("wild_matches", 0)) > 0:
		points += 150
	rack_bonus_bank += points
	var coins := maxi(0, int(round(float(points) * Balance.COINS_PER_POINT * 0.25)))

	var filled := rack_slots.size() >= Balance.RACK_SLOTS
	var fill_bonus := 0
	if filled:
		if _rack_is_monochrome():
			add_rack_combo.call("rack_monochrome")
		add_rack_combo.call("rack_full")
		fill_bonus = Balance.RACK_FILL_BONUS + int(round(float(Balance.RACK_FILL_BONUS_PER_MULT) * mult))
		points += fill_bonus
		coins += maxi(1, int(round(float(fill_bonus) * Balance.COINS_PER_POINT * 0.25)))
		rack_bonus_bank = 0
		rack_slots.clear()
		rack_group = ""
		rack_streak = 0
		rack_trio_awarded = false
		rack_effects = {"x2_matches": 0, "grace": 0, "wild_matches": 0}
		_show_rack_fill_bonus(fill_bonus)

	# Consume timed match effects (grace is only consumed when protecting a reset).
	for k in ["x2_matches", "wild_matches"]:
		if int(rack_effects.get(k, 0)) > 0:
			rack_effects[k] = int(rack_effects[k]) - 1

	_refresh_rack_ui()
	return {
		"points": points,
		"coins": coins,
		"filled": filled,
		"fill_bonus": fill_bonus,
		"mult": mult,
		"protected": protected,
		"reset": did_reset,
		"combo_points": int(totals["points"]),
		"combo_coins": int(totals["coins"]),
		"combo_charge": float(totals["charge"]),
	}


func _append_rack_token(face_id: String, group_id: String, bonus: String) -> void:
	if rack_slots.size() >= Balance.RACK_SLOTS:
		return
	rack_slots.append({
		"face_id": face_id,
		"group_id": group_id,
		"bonus": bonus,
	})


func _rack_is_monochrome() -> bool:
	if rack_slots.size() < Balance.RACK_SLOTS:
		return false
	var suit := ""
	var groups := {}
	for slot in rack_slots:
		var face_id := str(slot.get("face_id", ""))
		var s := ComboTracker.suit_for(face_id)
		if s == "flower" or s == "season":
			return false
		if suit.is_empty():
			suit = s
		elif suit != s:
			return false
		groups[str(slot.get("group_id", face_id))] = true
	return groups.size() >= 3


func _apply_special_from_tile(tile: MahjongTile) -> void:
	match str(tile.bonus):
		"rack_x2":
			rack_effects["x2_matches"] = maxi(int(rack_effects.get("x2_matches", 0)), Balance.RACK_SPECIAL_X2_MATCHES)
		"rack_time":
			rack_effects["grace"] = maxi(int(rack_effects.get("grace", 0)), Balance.RACK_SPECIAL_GRACE_MATCHES)
		"rack_wild":
			rack_effects["wild_matches"] = maxi(int(rack_effects.get("wild_matches", 0)), Balance.RACK_SPECIAL_WILD_MATCHES)
		"gold":
			# Small perk: protect the rack from one off-type match.
			rack_effects["grace"] = maxi(int(rack_effects.get("grace", 0)), 1)


func _show_rack_fill_bonus(amount: int) -> void:
	if board_view == null:
		return
	var center := board_view.size * 0.5
	celebration.flash(UI.GOLD_LIGHT, 0.22, 0.35)
	_spawn_score_popup(amount, center)
	UI.toast(self, "RACK FULL! +%s BONUS" % UI.format_number(amount))
	AudioManager.play_sfx("win", 1.15, 0.5)
	AudioManager.haptic(35)


func _rack_tile_size() -> Vector2:
	var tile_w := 62.0
	if board_view != null and is_instance_valid(board_view) and board_view._tile_size.x > 1.0:
		tile_w = board_view._tile_size.x
	# Clamp so 6 slots fit the header on narrow/mobile layouts.
	var available := 0.0
	if rack_row != null and is_instance_valid(rack_row) and rack_row.size.x > 10.0:
		available = rack_row.size.x
	elif rack_panel != null and is_instance_valid(rack_panel) and rack_panel.size.x > 10.0:
		available = rack_panel.size.x - 20.0
	elif is_inside_tree():
		available = get_viewport_rect().size.x * 0.45
	if available <= 10.0:
		available = 320.0
	var max_w := (available - 36.0) / float(Balance.RACK_SLOTS)
	tile_w = clampf(tile_w, 34.0, maxf(34.0, max_w))
	tile_w = minf(tile_w, 84.0)
	return Vector2(tile_w, tile_w * 4.0 / 3.0)


func _make_rack_tile_art(face_id: String, tile_size: Vector2, preview: bool) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = tile_size
	holder.size = tile_size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var base := TextureRect.new()
	base.texture = load(StoreCatalog.base_texture_path(Economy.equipped_theme_id()))
	base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base.stretch_mode = TextureRect.STRETCH_SCALE
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(base)

	var face := TextureRect.new()
	if not face_id.is_empty() and ResourceLoader.exists(MatchRules.face_texture_path(face_id)):
		face.texture = load(MatchRules.face_texture_path(face_id))
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.anchor_left = 0.1
	face.anchor_top = 0.1
	face.anchor_right = 0.9
	face.anchor_bottom = 0.9
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(face)

	if preview:
		holder.modulate = Color(1.0, 1.0, 1.0, 0.72)
	return holder


func _refresh_rack_ui() -> void:
	if rack_row == null:
		return
	var tile_size := _rack_tile_size()
	var show_empty := rack_slots.is_empty() and rack_preview.is_empty()
	if rack_panel != null:
		rack_panel.custom_minimum_size.y = tile_size.y + 30.0
	if rack_empty_label != null:
		rack_empty_label.visible = show_empty
	for i in range(rack_row.get_child_count()):
		var slot := rack_row.get_child(i) as PanelContainer
		if slot == null:
			continue
		slot.custom_minimum_size = tile_size + Vector2(6, 6)
		var center := slot.get_node_or_null("Center") as Control
		if center == null:
			continue
		for c in center.get_children():
			center.remove_child(c)
			c.queue_free()
		var base_sb = slot.get_theme_stylebox("panel")
		var sb: StyleBoxFlat = (base_sb.duplicate() if base_sb != null else StyleBoxFlat.new())
		var is_preview := not rack_preview.is_empty() and i == rack_slots.size()
		var token: Dictionary = rack_slots[i] if i < rack_slots.size() else (rack_preview if is_preview else {})
		if not token.is_empty():
			sb.bg_color = Color(0.14, 0.10, 0.05, 0.35) if not is_preview else Color(0.05, 0.10, 0.16, 0.25)
			if is_preview:
				sb.border_color = UI.SAPPHIRE
			elif int(rack_effects.get("grace", 0)) > 0:
				sb.border_color = UI.GOLD_LIGHT
			else:
				sb.border_color = UI.GOLD
			sb.set_border_width_all(2 if is_preview else 3)
			sb.shadow_color = Color(sb.border_color.r, sb.border_color.g, sb.border_color.b, 0.28)
			sb.shadow_size = 5
			sb.shadow_offset = Vector2.ZERO
			center.add_child(_make_rack_tile_art(str(token.get("face_id", "")), tile_size, is_preview))
		else:
			sb.bg_color = Color(1, 1, 1, 0.03)
			sb.border_color = Color(UI.GOLD, 0.18)
			sb.set_border_width_all(1)
			sb.shadow_color = Color(0, 0, 0, 0)
			sb.shadow_size = 0
			var placeholder := Control.new()
			placeholder.custom_minimum_size = tile_size
			placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			center.add_child(placeholder)
		slot.add_theme_stylebox_override("panel", sb)

	if rack_info_label != null:
		var parts: Array = []
		if not rack_group.is_empty():
			parts.append("%s ×%d/%d" % [_rack_group_name(rack_group), rack_slots.size(), Balance.RACK_SLOTS])
		elif not show_empty:
			parts.append("Select and match the same tile set to fill the rack")
		if int(rack_effects.get("grace", 0)) > 0:
			parts.append("GUARD ×%d" % int(rack_effects["grace"]))
		if int(rack_effects.get("x2_matches", 0)) > 0:
			parts.append("RACK x2 (%d matches)" % int(rack_effects["x2_matches"]))
		if int(rack_effects.get("wild_matches", 0)) > 0:
			parts.append("WILD (+%d matches)" % int(rack_effects["wild_matches"]))
		rack_info_label.text = "  •  ".join(parts)


func _rack_group_name(group: String) -> String:
	match group:
		"flower":
			return "Flowers"
		"season":
			return "Seasons"
		"":
			return ""
	return MatchRules.face_label(group)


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
			return "Rack x2 for %d matches" % Balance.RACK_SPECIAL_X2_MATCHES
		"rack_time":
			return "Rack guard (1 off-type protected)"
		"rack_wild":
			return "Rack wild bonus for %d matches" % Balance.RACK_SPECIAL_WILD_MATCHES
		_:
			return str(kind).capitalize()


var _score_pulse: Tween


func _style_score_label() -> void:
	var col := UI.GOLD_LIGHT
	var detail_size := 88
	var chip_size := 42
	if score >= 15000:
		col = Color("#FF6AD5")
		detail_size = 118
		chip_size = 48
	elif score >= 6000:
		col = Color("#FFB347")
		detail_size = 106
		chip_size = 46
	elif score >= 2000:
		col = Color("#FFE27A")
		detail_size = 96
		chip_size = 44
	if score_label != null:
		score_label.add_theme_color_override("font_color", col)
		score_label.add_theme_font_size_override("font_size", int(round(float(chip_size) * AppSettings.text_scale())))
	if detail_score_label != null:
		detail_score_label.add_theme_color_override("font_color", col)
		detail_score_label.add_theme_font_size_override("font_size", int(round(float(detail_size) * AppSettings.text_scale())))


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
