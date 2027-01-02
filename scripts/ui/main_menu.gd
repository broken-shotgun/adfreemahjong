extends Control

var coin_label: Label
var _daily_panel: PanelContainer
var _daily_label: Label
var _daily_button: Button
var _mastery_label: Label
var _mastery_bar: ProgressBar


func _build_daily_card(center: VBoxContainer) -> void:
	_daily_panel = UI.panel("CardPanel")
	_daily_panel.custom_minimum_size = Vector2(0, 0)
	_daily_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(_daily_panel)
	var row := UI.hbox(12, BoxContainer.ALIGNMENT_CENTER)
	_daily_panel.add_child(row)
	row.add_child(UI.icon("res://assets/ui/icon_coin.svg", 36))
	_daily_label = UI.label("", "BodyLabel", HORIZONTAL_ALIGNMENT_LEFT, true)
	_daily_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_daily_label.custom_minimum_size.x = 0.0
	row.add_child(_daily_label)
	_daily_button = UI.button("Claim", "", "CompactPrimaryButton", 58)
	_daily_button.custom_minimum_size = Vector2(120, 58)
	_daily_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_daily_button.pressed.connect(_on_claim_daily)
	row.add_child(_daily_button)
	_refresh_daily_card()


func _refresh_daily_card() -> void:
	if _daily_label == null or _daily_button == null or _daily_panel == null:
		return
	var info := DailyRewards.preview()
	if bool(info.get("can_claim", false)):
		_daily_panel.visible = true
		_daily_label.text = "DAY %d STREAK · +%s J-COINS" % [int(info["streak"]), UI.format_number(int(info["total"]))]
		if int(info.get("milestone", 0)) > 0:
			_daily_label.text += " (milestone!)"
		_daily_button.text = "Claim"
		_daily_button.disabled = false
	else:
		_daily_panel.visible = false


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
	UI.modal_button(buttons, "Collect", true, func() -> void:
		UI.close_modal(modal)
		if _daily_panel != null:
			_daily_panel.visible = false
	)


func _build_mastery_panel(center: VBoxContainer) -> void:
	var panel := UI.panel("CardPanel")
	panel.custom_minimum_size = Vector2(0, 0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(panel)
	var row := UI.hbox(12)
	panel.add_child(row)
	var info := UI.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	_mastery_label = UI.label("", "GoldLabel", HORIZONTAL_ALIGNMENT_LEFT, true)
	_mastery_label.custom_minimum_size.x = 0.0
	info.add_child(_mastery_label)
	_mastery_bar = UI.progress_bar(0.0, 1.0, 10)
	info.add_child(_mastery_bar)
	var info_btn := UI.button("Tiers", "", "CompactGhostButton", 60)
	info_btn.custom_minimum_size = Vector2(110, 60)
	info_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_btn.pressed.connect(_show_mastery_modal)
	row.add_child(info_btn)
	_refresh_mastery_panel()


func _refresh_mastery_panel() -> void:
	if _mastery_label == null or _mastery_bar == null:
		return
	var prog := MasteryDefs.progress_to_next(SaveManager.three_star_count())
	var level := int(prog["level"])
	_mastery_label.text = "MASTERY LV. %d · %s  ·  %d/%d" % [level, MasteryDefs.prestige_name_for_level(level), int(prog["into"]), int(prog["needed"])]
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

	var col := UI.screen_column(self, 980.0, 24.0)
	col.add_theme_constant_override("separation", 14)
	_build_top(col)

	var center := UI.vbox(14, BoxContainer.ALIGNMENT_CENTER)
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(center)
	_build_hero(center)
	_build_daily_card(center)
	_build_mastery_panel(center)
	_build_actions(center)

	var footer := UI.label("NO ADS · NO PURCHASES · NO REAL-MONEY GAMBLING", "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER, true)
	footer.custom_minimum_size.x = 0.0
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
	var bar := UI.hbox(8)
	col.add_child(bar)
	var brand := UI.label("MAHJONG SOLITAIRE", "H2Label", HORIZONTAL_ALIGNMENT_LEFT, true)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.custom_minimum_size.x = 0.0
	bar.add_child(brand)
	var pill := UI.coin_pill()
	coin_label = pill["label"]
	bar.add_child(pill["root"])
	var help := UI.icon_button("res://assets/ui/icon_help.svg", 52, "How to Play")
	help.pressed.connect(_show_tutorial)
	bar.add_child(help)
	var settings := UI.icon_button("res://assets/ui/icon_settings.svg", 52, "Settings")
	settings.pressed.connect(func() -> void: SceneRouter.goto_settings())
	bar.add_child(settings)


func _build_hero(center: VBoxContainer) -> void:
	var tiles := UI.hbox(2, BoxContainer.ALIGNMENT_CENTER)
	tiles.add_child(UI.tile_art_rotated(Economy.equipped_theme_id(), "dragon_red", 58, -7.0))
	tiles.add_child(UI.tile_art_rotated(Economy.equipped_theme_id(), "flower_0", 68, 2.0))
	tiles.add_child(UI.tile_art_rotated(Economy.equipped_theme_id(), "wind_e", 58, 7.0))
	center.add_child(tiles)

	var title := UI.label("MAHJONG JACKPOT", "WordmarkLabel", HORIZONTAL_ALIGNMENT_CENTER, true)
	title.custom_minimum_size.x = 0.0
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.apply_jackpot_shader(title)
	center.add_child(title)

	var cleared := _cleared_count()
	var progress := "Your first arrangement awaits" if cleared <= 0 else "%d of %d cleared" % [cleared, LevelCatalog.level_count()]
	var subtitle := UI.label("SOLITAIRE · %s" % progress, "MutedLabel", HORIZONTAL_ALIGNMENT_CENTER, true)
	subtitle.custom_minimum_size.x = 0.0
	subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(subtitle)


func _build_actions(center: VBoxContainer) -> void:
	var actions := UI.vbox(12)
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(actions)

	var resume := _resume()
	if not resume.is_empty():
		var cont := UI.button(_continue_label(resume), "res://assets/ui/icon_play.svg", "PrimaryButton", 88)
		cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cont.clip_text = true
		cont.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cont.pressed.connect(_continue_game)
		actions.add_child(cont)

	var start := UI.button("Start", "res://assets/ui/icon_play.svg", "SecondaryButton" if not resume.is_empty() else "PrimaryButton", 80)
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.clip_text = true
	start.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	start.pressed.connect(_show_start_modal)
	actions.add_child(start)

	var boxes := UI.button("Prize Boxes", "res://assets/ui/icon_store.svg", "PrimaryButton", 72)
	boxes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boxes.clip_text = true
	boxes.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	boxes.pressed.connect(func() -> void: SceneRouter.goto_prize_unboxing())
	actions.add_child(boxes)

	var vault := UI.button("The Vault", "res://assets/ui/icon_gold.svg", "SecondaryButton", 72)
	vault.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vault.clip_text = true
	vault.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	vault.pressed.connect(func() -> void: SceneRouter.goto_vault())
	actions.add_child(vault)

	var codex := UI.button("Combo Codex", "res://assets/ui/icon_combo.svg", "GhostButton", 72)
	codex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codex.clip_text = true
	codex.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	codex.pressed.connect(func() -> void: SceneRouter.goto_combo_codex())
	actions.add_child(codex)


func _continue_label(resume: Dictionary) -> String:
	var mode := str(resume.get("mode", "normal"))
	var level_id := int(resume.get("level_id", 1))
	if mode == "time_trial":
		return "Time Trial\nLevel %d" % level_id
	return "Level %d" % level_id


func _show_start_modal() -> void:
	var modal := UI.show_modal(self, 680)
	var content: VBoxContainer = modal["content"]
	UI.modal_title(content, "Start")
	var options := UI.vbox(12)
	content.add_child(options)

	var classic := UI.button("Play Classic", "res://assets/ui/icon_map.svg", "PrimaryButton", 84)
	classic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	classic.pressed.connect(func() -> void:
		UI.close_modal(modal)
		GameState.select_time_trial = false
		SceneRouter.goto_level_select()
	)
	options.add_child(classic)

	var daily := UI.button("Daily Puzzle", "res://assets/ui/icon_play.svg", "SecondaryButton", 84)
	daily.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	daily.pressed.connect(func() -> void:
		UI.close_modal(modal)
		GameState.start_daily()
	)
	options.add_child(daily)

	var time_trial := UI.button("Time Trial", "res://assets/ui/icon_spin.svg", "SecondaryButton", 84)
	time_trial.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_trial.pressed.connect(func() -> void:
		UI.close_modal(modal)
		GameState.select_time_trial = true
		SceneRouter.goto_level_select()
	)
	options.add_child(time_trial)

	var row := UI.modal_buttons(content)
	UI.modal_button(row, "Close", false, func() -> void: UI.close_modal(modal))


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
