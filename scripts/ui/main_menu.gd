extends Control

var coin_label: Label
var _daily_label: Label
var _daily_button: Button
var _mastery_label: Label
var _mastery_bar: ProgressBar


func _build_daily_card(center: VBoxContainer) -> void:
	var panel := UI.panel("CardPanel")
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)
	var row := UI.hbox(16, BoxContainer.ALIGNMENT_CENTER)
	panel.add_child(row)
	row.add_child(UI.icon("res://assets/ui/icon_coin.svg", 44))
	var info := UI.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	_daily_label = UI.label("", "BodyLabel", HORIZONTAL_ALIGNMENT_LEFT, true)
	info.add_child(_daily_label)
	info.add_child(UI.label("Come back every day for uncapped streak rewards.", "TinyLabel", HORIZONTAL_ALIGNMENT_LEFT, true))
	_daily_button = UI.button("Claim", "", "CompactPrimaryButton", 74)
	_daily_button.custom_minimum_size = Vector2(180, 74)
	_daily_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_daily_button.pressed.connect(_on_claim_daily)
	row.add_child(_daily_button)
	_refresh_daily_card()


func _refresh_daily_card() -> void:
	if _daily_label == null or _daily_button == null:
		return
	var info := DailyRewards.preview()
	var streak := DailyRewards.current_streak()
	if bool(info.get("can_claim", false)):
		_daily_label.text = "DAY %d STREAK · +%s J-COINS" % [int(info["streak"]), UI.format_number(int(info["total"]))]
		if int(info.get("milestone", 0)) > 0:
			_daily_label.text += " (milestone!)"
		_daily_button.text = "Claim"
		_daily_button.disabled = false
	else:
		_daily_label.text = "DAY %d STREAK · Claimed today" % maxi(1, streak)
		_daily_button.text = "Done"
		_daily_button.disabled = true


func _on_claim_daily() -> void:
	var reward := DailyRewards.claim()
	if reward.is_empty():
		_refresh_daily_card()
		return
	_refresh_daily_card()
	AudioManager.play_coin_burst(6)
	var modal := UI.show_modal(self, 680)
	var content: VBoxContainer = modal["content"]
	UI.modal_title(content, "Day %d Reward" % int(reward["streak"]))
	var row := UI.hbox(18, BoxContainer.ALIGNMENT_CENTER)
	content.add_child(row)
	row.add_child(UI.icon("res://assets/ui/icon_coin.svg", 64))
	row.add_child(UI.label("+%s" % UI.format_number(int(reward["total"])), "KeyCountLabel"))
	var detail := "Base +%s" % UI.format_number(int(reward["base"]))
	if int(reward.get("milestone", 0)) > 0:
		detail += "  ·  Milestone +%s" % UI.format_number(int(reward["milestone"]))
	detail += "\nNext milestone in %d day(s)." % int(reward.get("days_to_milestone", 7))
	UI.modal_body(content, detail)
	var buttons := UI.modal_buttons(content)
	UI.modal_button(buttons, "Collect", true, func() -> void: UI.close_modal(modal))


func _build_mastery_panel(center: VBoxContainer) -> void:
	var panel := UI.panel("CardPanel")
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)
	var row := UI.hbox(14)
	panel.add_child(row)
	var info := UI.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var count := SaveManager.three_star_count()
	var prog := MasteryDefs.progress_to_next(count)
	var level := int(prog["level"])
	_mastery_label = UI.label("MASTERY LV. %d · %s" % [level, MasteryDefs.prestige_name_for_level(level)], "GoldLabel")
	info.add_child(_mastery_label)
	_mastery_bar = UI.progress_bar(float(prog["into"]), float(prog["needed"]), 12)
	info.add_child(_mastery_bar)
	info.add_child(UI.label("%d 3-star clears · %d/%d to next level" % [count, int(prog["into"]), int(prog["needed"])], "TinyLabel"))
	var info_btn := UI.button("Tiers", "", "CompactGhostButton", 70)
	info_btn.custom_minimum_size = Vector2(130, 70)
	info_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_btn.pressed.connect(_show_mastery_modal)
	row.add_child(info_btn)
	_refresh_mastery_panel()


func _refresh_mastery_panel() -> void:
	if _mastery_label == null or _mastery_bar == null:
		return
	var prog := MasteryDefs.progress_to_next(SaveManager.three_star_count())
	var level := int(prog["level"])
	_mastery_label.text = "MASTERY LV. %d · %s" % [level, MasteryDefs.prestige_name_for_level(level)]
	_mastery_bar.max_value = float(prog["needed"])
	_mastery_bar.value = float(prog["into"])


func _show_mastery_modal() -> void:
	var modal := UI.show_modal(self, 760)
	var content: VBoxContainer = modal["content"]
	UI.modal_title(content, "Mastery & Prestige")
	var count := SaveManager.three_star_count()
	var prog := MasteryDefs.progress_to_next(count)
	UI.modal_body(content, "Earn 3 stars without helpers to raise your Mastery level.\n\n3-star clears: %d\nMastery level: %d · %s\nProgress to next: %d/%d" % [
		count,
		int(prog["level"]),
		MasteryDefs.prestige_name_for_level(int(prog["level"])),
		int(prog["into"]),
		int(prog["needed"]),
	])
	var tiers := UI.vbox(6)
	content.add_child(tiers)
	var current_idx := MasteryDefs.prestige_index_for_level(int(prog["level"]))
	for idx in range(MasteryDefs.PRESTIGE_NAMES.size()):
		var line := "Lv. %d  %s" % [idx * Balance.MASTERY_PRESTIGE_LEVELS + 1, MasteryDefs.PRESTIGE_NAMES[idx]]
		if idx == current_idx:
			line += "  · CURRENT"
		tiers.add_child(UI.label(line, "GoldLabel" if idx == current_idx else "MutedLabel"))
	var buttons := UI.modal_buttons(content)
	UI.modal_button(buttons, "Close", true, func() -> void: UI.close_modal(modal))


func _ready() -> void:
	theme = UI.theme()
	UI.add_background(self, Economy.equipped_background_id())

	var col := UI.screen_column(self, 1000.0, 42.0)
	_build_top(col)

	var center := UI.vbox(20, BoxContainer.ALIGNMENT_CENTER)
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(center)
	_build_hero(center)
	_build_daily_card(center)
	_build_mastery_panel(center)
	_build_actions(center)

	var footer := UI.label("NO ADS · NO PURCHASES · NO REAL-MONEY GAMBLING", "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(footer)

	Economy.coins_changed.connect(_on_coins_changed)
	DailyRewards.changed.connect(_refresh_daily_card)
	DailyRewards.changed.connect(_refresh_mastery_panel)
	_on_coins_changed(Economy.coins())
	AudioManager.play_music()

	if not SaveManager.load_warning.is_empty():
		UI.toast(self, SaveManager.load_warning)
		SaveManager.load_warning = ""


func _build_top(col: VBoxContainer) -> void:
	var bar := UI.hbox(14)
	col.add_child(bar)
	bar.add_child(UI.label("MAHJONG SOLITAIRE", "H2Label"))
	bar.add_child(UI.hspacer())
	var pill := UI.coin_pill()
	coin_label = pill["label"]
	bar.add_child(pill["root"])
	var settings := UI.icon_button("res://assets/ui/icon_settings.svg", 66, "Settings")
	settings.pressed.connect(func() -> void: SceneRouter.goto_settings())
	bar.add_child(settings)


func _build_hero(center: VBoxContainer) -> void:
	var tiles := UI.hbox(4, BoxContainer.ALIGNMENT_CENTER)
	tiles.add_child(UI.tile_art_rotated(Economy.equipped_theme_id(), "dragon_red", 82, -7.0))
	tiles.add_child(UI.tile_art_rotated(Economy.equipped_theme_id(), "flower_0", 96, 2.0))
	tiles.add_child(UI.tile_art_rotated(Economy.equipped_theme_id(), "wind_e", 82, 7.0))
	center.add_child(tiles)

	var title := UI.label("MAHJONG JACKPOT", "WordmarkLabel", HORIZONTAL_ALIGNMENT_CENTER, true)
	title.custom_minimum_size.x = 760.0
	UI.apply_jackpot_shader(title)
	center.add_child(title)
	center.add_child(UI.label("SOLITAIRE · VEGAS-STYLE TILE MATCHING", "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER))

	var cleared := _cleared_count()
	var progress_text := "Your first arrangement awaits."
	if cleared > 0:
		progress_text = "%d of %d arrangements cleared" % [cleared, LevelCatalog.level_count()]
	if not _resume().is_empty():
		var resume := _resume()
		var resume_level := LevelCatalog.get_level(int(resume.get("level_id", 1)))
		progress_text = "In progress · %s" % str(resume_level.get("name", "Level 1"))
	center.add_child(UI.label(progress_text, "MutedLabel", HORIZONTAL_ALIGNMENT_CENTER))


func _build_actions(center: VBoxContainer) -> void:
	var actions := UI.vbox(14)
	actions.custom_minimum_size = Vector2(560, 0)
	actions.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(actions)

	var resume := _resume()
	if not resume.is_empty():
		var resume_level := LevelCatalog.get_level(int(resume.get("level_id", 1)))
		var level_name := str(resume_level.get("name", "Level 1"))
		var cont := UI.button("Continue · %s" % level_name, "res://assets/ui/icon_play.svg", "PrimaryButton", 104)
		cont.pressed.connect(_continue_game)
		actions.add_child(cont)

		var journey := UI.button("Choose an Arrangement", "res://assets/ui/icon_map.svg", "SecondaryButton", 92)
		journey.pressed.connect(func() -> void: SceneRouter.goto_level_select())
		actions.add_child(journey)
	else:
		var play := UI.button("Begin Your Journey", "res://assets/ui/icon_play.svg", "PrimaryButton", 104)
		play.pressed.connect(func() -> void: SceneRouter.goto_level_select())
		actions.add_child(play)

	var daily_puzzle := UI.button("Daily Puzzle", "res://assets/ui/icon_play.svg", "PrimaryButton", 88)
	daily_puzzle.pressed.connect(func() -> void: GameState.start_daily())
	actions.add_child(daily_puzzle)

	var time_trial := UI.button("Time Trial", "res://assets/ui/icon_spin.svg", "SecondaryButton", 84)
	time_trial.pressed.connect(func() -> void:
		GameState.select_time_trial = true
		SceneRouter.goto_level_select()
	)
	actions.add_child(time_trial)

	var boxes := UI.button("Prize Boxes", "res://assets/ui/icon_store.svg", "PrimaryButton", 88)
	boxes.pressed.connect(func() -> void: SceneRouter.goto_prize_unboxing())
	actions.add_child(boxes)

	var vault := UI.button("The Vault", "res://assets/ui/icon_gold.svg", "SecondaryButton", 84)
	vault.pressed.connect(func() -> void: SceneRouter.goto_vault())
	actions.add_child(vault)

	var codex := UI.button("Combo Codex", "res://assets/ui/icon_combo.svg", "GhostButton", 84)
	codex.pressed.connect(func() -> void: SceneRouter.goto_combo_codex())
	actions.add_child(codex)

	var help := UI.button("How to Play", "res://assets/ui/icon_help.svg", "GhostButton", 84)
	help.pressed.connect(_show_tutorial)
	actions.add_child(help)


func _continue_game() -> void:
	var resume := _resume()
	if resume.is_empty():
		SceneRouter.goto_level_select()
		return
	GameState.resume_saved(resume)


func _resume() -> Dictionary:
	var raw: Variant = SaveManager.get_resume()
	if not (raw is Dictionary):
		return {}
	if not raw.has("board"):
		return {}
	if int(raw.get("level_id", 0)) <= 0:
		return {}
	return raw


func _cleared_count() -> int:
	var count := 0
	for level in LevelCatalog.levels():
		if SaveManager.is_level_cleared(int(level["id"])):
			count += 1
	return count


func _show_tutorial() -> void:
	var modal := UI.show_modal(self, 860)
	var content: VBoxContainer = modal["content"]
	UI.modal_title(content, "How to play")

	var demo := UI.hbox(22, BoxContainer.ALIGNMENT_CENTER)
	demo.add_child(UI.tile_art(Economy.equipped_theme_id(), "dragon_red", 78))
	demo.add_child(UI.label("+", "H1Label", HORIZONTAL_ALIGNMENT_CENTER))
	demo.add_child(UI.tile_art(Economy.equipped_theme_id(), "dragon_red", 78))
	content.add_child(demo)

	var body := UI.modal_body(content, UI.TUTORIAL_TEXT)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var row := UI.modal_buttons(content)
	UI.modal_button(row, "Got it", true, func() -> void:
		var stats: Dictionary = SaveManager.data.get("stats", {})
		stats["tutorial_seen"] = true
		SaveManager.data["stats"] = stats
		SaveManager.save_game()
		UI.close_modal(modal)
	)


func _on_coins_changed(total: int) -> void:
	if coin_label != null:
		coin_label.text = UI.format_number(total)
