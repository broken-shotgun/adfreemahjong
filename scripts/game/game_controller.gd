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
var total_tiles := 0
var completed := false
var paused := false

var _time_accum := 0.0
var _hint_timer := 0.0
var _modal: Dictionary = {}

var coin_label: Label
var score_label: Label
var time_label: Label
var combo_label: Label
var tiles_label: Label
var progress: ProgressBar
var undo_button: Button


func _ready() -> void:
	theme = UI.theme()
	level_id = GameState.pending_level_id
	if level_id <= 0:
		level_id = 1
	level = LevelCatalog.get_level(level_id)
	if level.is_empty():
		level_id = 1
		level = LevelCatalog.get_level(level_id)
	layout = LevelCatalog.layout_for_level(level_id)

	UI.add_background(self, Economy.equipped_background_id())
	var col := UI.screen_column(self, 1280.0, 18.0)
	col.add_theme_constant_override("separation", 12)
	_build_header(col)
	_build_hud(col)
	_build_board(col)
	_build_actions(col)

	var note := UI.label("Hint, Shuffle & Undo are unlimited.", "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(note)

	Economy.coins_changed.connect(_on_coins_changed)
	_on_coins_changed(Economy.coins())
	AudioManager.play_music()

	if not _load_board():
		return

	if not bool(SaveManager.stats().get("tutorial_seen", false)) and level_id == 1:
		call_deferred("_show_tutorial")


func _build_header(col: VBoxContainer) -> void:
	var bar := UI.hbox(14)
	col.add_child(bar)
	var back := UI.icon_button("res://assets/ui/icon_back.svg", 66, "Pause")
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

	var pause := UI.icon_button("res://assets/ui/icon_pause.svg", 66, "Pause")
	pause.pressed.connect(_on_pause)
	bar.add_child(pause)


func _build_hud(col: VBoxContainer) -> void:
	var panel := UI.panel("HudPanel")
	col.add_child(panel)
	var row := UI.hbox(10)
	panel.add_child(row)

	var score_stat := _make_stat("SCORE", "ScoreLabel", 150)
	score_label = score_stat["value"]
	row.add_child(score_stat["root"])
	row.add_child(UI.divider(true, 52))

	var time_stat := _make_stat("TIME", "HudLabel", 112)
	time_label = time_stat["value"]
	row.add_child(time_stat["root"])
	row.add_child(UI.divider(true, 52))

	var combo_stat := _make_stat("COMBO", "ComboLabel", 112)
	combo_label = combo_stat["value"]
	row.add_child(combo_stat["root"])
	row.add_child(UI.divider(true, 52))

	var tile_stat := _make_stat("TILES LEFT", "HudLabel", 100)
	tiles_label = tile_stat["value"]
	row.add_child(tile_stat["root"])
	row.add_child(UI.hspacer())

	var progress_box := UI.vbox(2)
	progress_box.custom_minimum_size = Vector2(270, 0)
	progress_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress_box.add_child(UI.label("CLEARED", "TinyLabel", HORIZONTAL_ALIGNMENT_RIGHT))
	progress = UI.progress_bar(0.0, 1.0, 12)
	progress_box.add_child(progress)
	row.add_child(progress_box)


func _make_stat(caption: String, variation: String, width: int) -> Dictionary:
	var box := UI.vbox(0)
	var cap := UI.label(caption, "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(cap)
	var value := UI.label("0", variation, HORIZONTAL_ALIGNMENT_CENTER)
	value.custom_minimum_size = Vector2(width, 0)
	box.add_child(value)
	return {"root": box, "value": value}


func _build_board(col: VBoxContainer) -> void:
	var panel := UI.panel("BoardPanel")
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(panel)
	board_view = BoardView.new()
	board_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_view.tile_pressed.connect(_on_tile_pressed)
	panel.add_child(board_view)


func _build_actions(col: VBoxContainer) -> void:
	var row := UI.hbox(14)
	col.add_child(row)

	undo_button = UI.button("Undo", "res://assets/ui/icon_undo.svg", "SecondaryButton", 94)
	undo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_button.tooltip_text = "Unlimited"
	undo_button.pressed.connect(_on_undo)
	row.add_child(undo_button)

	var hint := UI.button("Hint", "res://assets/ui/icon_hint.svg", "SecondaryButton", 94)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.tooltip_text = "Unlimited"
	hint.pressed.connect(_on_hint)
	row.add_child(hint)

	var shuffle := UI.button("Shuffle", "res://assets/ui/icon_shuffle.svg", "SecondaryButton", 94)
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
	if not model.setup(layout, generated["assignments"]):
		_show_fatal("This arrangement has missing tiles.")
		return false

	total_tiles = model.tiles.size()

	if resume.is_empty():
		SaveManager.clear_resume()
	else:
		if resume.has("board") and resume["board"] is Dictionary:
			if model.apply_dict(resume["board"]):
				score = maxi(0, int(resume.get("score", 0)))
				elapsed = maxf(0.0, float(resume.get("elapsed", 0.0)))
				helper_uses = maxi(0, int(resume.get("helper_uses", 0)))
				session_coins = maxi(0, int(resume.get("session_coins", 0)))
				_load_history(resume.get("history", []))
			else:
				push_warning("Ignoring invalid resume board for level %d" % level_id)

	board_view.build(model, layout, Economy.equipped_theme_id())
	selected_tile = null
	board_view.select_tile(null)
	_update_hud()
	_update_combo()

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
		history.append({
			"a": int(entry.get("a", -1)),
			"b": int(entry.get("b", -1)),
			"points": int(entry.get("points", 0)),
			"coins": int(entry.get("coins", 0)),
		})


func _process(delta: float) -> void:
	if completed:
		return
	if paused:
		return

	elapsed += delta
	_time_accum += delta
	if _time_accum >= 0.2:
		_time_accum = 0.0
		if time_label != null:
			time_label.text = UI.format_time(elapsed)

	if combo_timer > 0.0:
		combo_timer = maxf(0.0, combo_timer - delta)
		if combo_timer <= 0.0:
			combo = 0
			_update_combo()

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


func _do_match(a: MahjongTile, b: MahjongTile) -> void:
	selected_tile = null
	board_view.select_tile(null)
	board_view.clear_hint()

	if combo > 0 and combo_timer > 0.0:
		combo = mini(combo + 1, Balance.COMBO_MULTS.size())
	else:
		combo = 1
	combo_timer = float(Balance.COMBO_WINDOW_MS) / 1000.0
	_update_combo()

	var points := Balance.points_for_match(combo)
	var coins := Balance.coins_for_points(points)
	var center := (board_view.tile_center(a) + board_view.tile_center(b)) * 0.5

	model.remove_pair(a, b)
	board_view.remove_pair(a, b)
	board_view.update_free_state()

	score += points
	session_coins += coins
	history.append({
		"a": a.slot_id,
		"b": b.slot_id,
		"points": points,
		"coins": coins,
	})
	_bump_stat("matches")
	Economy.add_coins(coins, "match")
	AudioManager.play_sfx("match")
	AudioManager.haptic(12)
	_spawn_score_popup(points, center)
	_save_resume()
	_update_hud()

	if model.is_clear():
		_on_level_clear()
	elif not model.has_moves():
		UI.toast(self, "No moves left — shuffle is free.")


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

	model.restore_pair(a, b)
	board_view.restore_pair(a, b)
	board_view.update_free_state()

	var points := maxi(0, int(entry.get("points", 0)))
	var coins := maxi(0, int(entry.get("coins", 0)))
	score = maxi(0, score - points)
	session_coins = maxi(0, session_coins - coins)
	helper_uses += 1
	combo = 0
	combo_timer = 0.0
	if coins > 0:
		Economy.remove_coins(coins)
	_bump_stat("undos")
	AudioManager.play_sfx("click")
	AudioManager.haptic(10)
	_save_resume()
	_update_combo()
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
	board_view.refresh_faces(true)
	board_view.update_free_state()
	AudioManager.play_sfx("shuffle")
	AudioManager.haptic(20)
	_save_resume()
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

	Economy.add_coins(bonus, "completion")
	session_coins += bonus
	SaveManager.record_level_result(level_id, stars, score, first_clear)
	SaveManager.clear_resume()
	_update_hud()

	await get_tree().create_timer(0.42).timeout
	_show_results(stars, bonus, first_clear)


func _show_results(stars: int, bonus: int, first_clear: bool) -> void:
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
	_add_result_row(content, "J-coins earned", "+%s" % UI.format_number(session_coins))

	var bonus_label := "First clear bonus  +%s" % UI.format_number(Balance.COMPLETION_COIN_BONUS) if first_clear else "Replay bonus  +%s" % UI.format_number(Balance.REPLAY_COMPLETION_BONUS)
	var bonus_text := UI.label(bonus_label, "MutedLabel", HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(bonus_text)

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


func _update_hud() -> void:
	if model == null:
		return
	if score_label != null:
		score_label.text = UI.format_number(score)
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


func _update_combo() -> void:
	if combo_label == null:
		return
	if combo <= 1:
		combo_label.text = "x1.0"
		combo_label.add_theme_color_override("font_color", UI.MUTED)
	else:
		combo_label.text = "x%.1f" % Balance.combo_multiplier(combo)
		combo_label.add_theme_color_override("font_color", UI.GOLD_LIGHT)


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
