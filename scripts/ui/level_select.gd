extends Control

var coin_label: Label
var grid: GridContainer
var _scroll: ScrollContainer
var _time_trial_mode := false
var _mode_button: Button


func _ready() -> void:
	theme = UI.theme()
	UI.add_background(self, Economy.equipped_background_id())

	_time_trial_mode = GameState.select_time_trial
	GameState.select_time_trial = false
	var col := UI.screen_column(self, 1080.0, 36.0)
	var top := UI.top_bar("Time Trial" if _time_trial_mode else "Journey", func() -> void: GameState.return_to_menu())
	coin_label = top["coin_label"]
	col.add_child(top["root"])
	var mode_row := UI.hbox(12, BoxContainer.ALIGNMENT_CENTER)
	col.add_child(mode_row)
	_mode_button = UI.button("Mode: Time Trial", "", "CompactGhostButton", 68)
	_mode_button.pressed.connect(_toggle_mode)
	mode_row.add_child(_mode_button)
	mode_row.add_child(_wrapping_label("Beat the clock for medals and bonus J-coins." if _time_trial_mode else "Take your time. Every arrangement is solvable.", "MutedLabel"))

	_build_progress(col)
	if not _time_trial_mode:
		_build_resume(col)

	var scroll := ScrollContainer.new()
	UI.configure_scroll(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_scroll = scroll
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(grid)
	_build_cards()
	_set_scroll_passthrough(grid)
	resized.connect(_update_columns)
	_update_columns()
	call_deferred("_scroll_to_current")

	col.add_child(_wrapping_label("Clear an arrangement to unlock the next.", "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER))

	Economy.coins_changed.connect(_on_coins_changed)
	_on_coins_changed(Economy.coins())
	AudioManager.play_music()


func _build_progress(col: VBoxContainer) -> void:
	var cleared := _cleared_count()
	var panel := UI.panel("CardPanel")
	col.add_child(panel)
	var row := UI.hbox(24)
	panel.add_child(row)

	var info := UI.vbox(0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(_wrapping_label("JOURNEY PROGRESS", "TinyLabel"))
	info.add_child(_wrapping_label("%d of %d arrangements cleared" % [cleared, LevelCatalog.level_count()], "H2Label"))
	row.add_child(info)

	var bar := UI.progress_bar(float(cleared), float(LevelCatalog.level_count()), 16)
	bar.custom_minimum_size = Vector2(140, 16)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)


func _build_resume(col: VBoxContainer) -> void:
	var resume := _resume()
	if resume.is_empty():
		return
	var level := LevelCatalog.get_level(int(resume.get("level_id", 1)))
	var level_name := str(level.get("name", "Level 1"))
	var panel := UI.panel("CardPanel")
	col.add_child(panel)
	var row := UI.hbox(18)
	panel.add_child(row)
	row.add_child(UI.icon("res://assets/ui/icon_play.svg", 48))

	var info := UI.vbox(0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UI.label("IN PROGRESS", "TinyLabel"))
	info.add_child(UI.label(level_name, "H2Label"))
	info.add_child(UI.label("Score %s · %s" % [UI.format_number(int(resume.get("score", 0))), UI.format_time(float(resume.get("elapsed", 0.0)))], "MutedLabel"))
	row.add_child(info)

	var button := UI.button("Resume", "", "PrimaryButton", 72)
	button.custom_minimum_size.x = 200
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void: GameState.start_level(int(resume.get("level_id", 1)), resume))
	row.add_child(button)


func _build_cards() -> void:
	for child in grid.get_children():
		child.queue_free()
	for level in LevelCatalog.levels():
		grid.add_child(_make_card(level))


func _make_card(level: Dictionary) -> PanelContainer:
	var level_id := int(level["id"])
	var unlocked := level_id <= SaveManager.highest_unlocked()
	var cleared := SaveManager.is_level_cleared(level_id)
	var record := SaveManager.level_record(level_id)
	var stars := int(record.get("stars", 0))
	var layout := LevelCatalog.layout_for_level(level_id)
	var level_name := str(level.get("name", "Level %d" % level_id))

	# A PASS-filtered PanelContainer lets drag gestures reach the ScrollContainer
	# on touch screens while still sizing its height to fit wrapped content.
	# Taps are detected manually so scrolling never opens a level.
	var card := UI.panel("CardPanel")
	card.add_theme_stylebox_override("panel", UI.theme().get_stylebox("normal", "CardButton"))
	card.custom_minimum_size = Vector2(320, 210)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
	card.tooltip_text = level_name
	if not unlocked:
		card.modulate = Color(1, 1, 1, 0.68)
	var state := { "press_pos": Vector2.INF }
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index != MOUSE_BUTTON_LEFT:
				return
			if mb.pressed:
				if unlocked:
					state.press_pos = mb.global_position
			elif state.press_pos != Vector2.INF:
				if mb.global_position.distance_to(state.press_pos) < 24.0:
					AudioManager.play_ui_click()
					if _time_trial_mode:
						GameState.start_time_trial(level_id)
					else:
						GameState.start_level(level_id, {})
				state.press_pos = Vector2.INF
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)

	var row := UI.hbox(12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	var preview := UI.panel("PreviewPanel")
	preview.custom_minimum_size = Vector2(112, 112)
	preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(preview)
	var pmini := MiniLayout.new()
	pmini.custom_minimum_size = Vector2(92, 92)
	pmini.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pmini.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if layout != null:
		pmini.set_layout(layout)
	if not unlocked:
		pmini.modulate = Color(1, 1, 1, 0.4)
	preview.add_child(pmini)

	var info := UI.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info)

	info.add_child(UI.label("LEVEL %02d" % level_id, "TinyLabel"))
	var name_label := UI.label(level_name, "H2Label", HORIZONTAL_ALIGNMENT_LEFT, true)
	name_label.custom_minimum_size.x = 120.0
	info.add_child(name_label)
	var tile_count := 0 if layout == null else layout.slots.size()
	info.add_child(UI.label("%d tiles" % tile_count, "MutedLabel"))

	if _time_trial_mode:
		var par := Balance.time_trial_par_seconds(tile_count)
		var trial := SaveManager.time_trial_record(level_id)
		info.add_child(UI.label("Par %s" % UI.format_time(par), "GoldLabel"))
		if trial.has("time"):
			info.add_child(UI.label("%s · Best %s" % [str(trial.get("medal", "")).capitalize(), UI.format_time(float(trial["time"]))], "TinyLabel"))
		else:
			info.add_child(UI.label("No medal yet", "TinyLabel"))
	elif cleared:
		info.add_child(UI.star_row(stars, 30))
		info.add_child(UI.label("Best %s" % UI.format_number(int(record.get("best_score", 0))), "TinyLabel"))
	else:
		info.add_child(UI.star_row(0, 30))
		info.add_child(UI.label("Not played yet", "TinyLabel"))

	return card


func _wrapping_label(text: String, variation: String, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	# A small minimum width lets top-level labels wrap instead of forcing the
	# whole column wider than the viewport on Android (safe-area insets).
	var l := UI.label(text, variation, align, true)
	l.custom_minimum_size.x = 140.0
	return l


func _set_scroll_passthrough(node: Node) -> void:
	if node is Control:
		var control := node as Control
		if control is BaseButton or control is ScrollBar or control is Slider:
			control.mouse_filter = Control.MOUSE_FILTER_STOP
		else:
			control.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		_set_scroll_passthrough(child)


func _scroll_to_current() -> void:
	if _scroll == null or grid == null:
		return
	var target := clampi(SaveManager.highest_unlocked(), 1, LevelCatalog.level_count())
	var cards := grid.get_children()
	if cards.is_empty():
		return
	var card: Control = cards[clampi(target - 1, 0, cards.size() - 1)]
	await get_tree().process_frame
	await get_tree().process_frame
	_scroll.scroll_vertical = maxi(0, int(card.position.y) - 120)


func _update_columns() -> void:
	if grid == null:
		return
	var width := _scroll.size.x if _scroll != null else size.x
	if width <= 0.0:
		width = get_viewport_rect().size.x
	grid.columns = 2 if width >= 900.0 else 1


func _resume() -> Dictionary:
	var raw: Variant = SaveManager.get_resume()
	if not (raw is Dictionary):
		return {}
	if not raw.has("board") or int(raw.get("level_id", 0)) <= 0:
		return {}
	return raw


func _cleared_count() -> int:
	var count := 0
	for level in LevelCatalog.levels():
		if SaveManager.is_level_cleared(int(level["id"])):
			count += 1
	return count


func _toggle_mode() -> void:
	_time_trial_mode = not _time_trial_mode
	_update_mode_button()
	_build_cards()


func _update_mode_button() -> void:
	if _mode_button != null:
		_mode_button.text = "Mode: Time Trial" if _time_trial_mode else "Mode: Journey"


func _on_coins_changed(total: int) -> void:
	if coin_label != null:
		coin_label.text = UI.format_number(total)
