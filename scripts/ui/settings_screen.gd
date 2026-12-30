extends Control

var coin_label: Label
var _background: TextureRect
var _music_slider: HSlider
var _music_value: Label
var _sfx_slider: HSlider
var _sfx_value: Label


func _ready() -> void:
	theme = UI.theme()
	_background = UI.add_background(self, Economy.equipped_background_id())

	var col := UI.screen_column(self, 980.0, 36.0)
	var top := UI.top_bar("Settings", func() -> void: SceneRouter.goto_main_menu())
	coin_label = top["coin_label"]
	col.add_child(top["root"])

	var scroll := ScrollContainer.new()
	UI.configure_scroll(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var content := UI.vbox(18)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)

	_build_audio(content)
	_build_gameplay(content)
	_build_data(content)
	_build_about(content)

	Economy.coins_changed.connect(_on_coins_changed)
	_on_coins_changed(Economy.coins())
	AudioManager.play_music()


func _build_audio(content: VBoxContainer) -> void:
	var section := _section(content, "Audio")
	var music := _slider_row(section, "Music", AppSettings.music_volume, func(value: float) -> void:
		AppSettings.set_music_volume(value)
	)
	var sfx := _slider_row(section, "Sound effects", AppSettings.sfx_volume, func(value: float) -> void:
		AppSettings.set_sfx_volume(value)
	)
	_music_slider = music["slider"]
	_music_value = music["value"]
	_sfx_slider = sfx["slider"]
	_sfx_value = sfx["value"]
	AppSettings.changed.connect(_sync_audio)


func _sync_audio() -> void:
	if _music_slider == null or _sfx_slider == null:
		return
	_music_slider.set_value_no_signal(AppSettings.music_volume * 100.0)
	_music_value.text = "%d%%" % int(round(AppSettings.music_volume * 100.0))
	_sfx_slider.set_value_no_signal(AppSettings.sfx_volume * 100.0)
	_sfx_value.text = "%d%%" % int(round(AppSettings.sfx_volume * 100.0))


func _slider_row(section: VBoxContainer, title: String, initial: float, on_change: Callable) -> Dictionary:
	var row := UI.hbox(12)
	section.add_child(row)
	var name_label := UI.label(title, "BodyLabel")
	name_label.custom_minimum_size = Vector2(120, 0)
	name_label.size_flags_horizontal = Control.SIZE_FILL
	row.add_child(name_label)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = clampf(initial * 100.0, 0.0, 100.0)
	slider.custom_minimum_size = Vector2(120, 48)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	row.add_child(slider)

	var value := UI.label("%d%%" % int(round(initial * 100.0)), "GoldLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	value.custom_minimum_size = Vector2(56, 0)
	row.add_child(value)

	slider.value_changed.connect(func(v: float) -> void:
		value.text = "%d%%" % int(round(v))
		on_change.call(v / 100.0)
	)
	return {"slider": slider, "value": value}


func _build_gameplay(content: VBoxContainer) -> void:
	var section := _section(content, "Gameplay")
	_toggle_row(section, "Vibration", "Gentle feedback when tiles match.", AppSettings.vibration, func(enabled: bool) -> void:
		AppSettings.set_vibration(enabled)
	)
	_toggle_row(section, "Easy mode", "Glow matching tiles when you select a tile.", AppSettings.easy_mode, func(enabled: bool) -> void:
		AppSettings.set_easy_mode(enabled)
	)
	_toggle_row(section, "Large tiles", "Make tiles bigger and easier to tap.", AppSettings.large_tiles, func(enabled: bool) -> void:
		AppSettings.set_large_tiles(enabled)
	)
	_toggle_row(section, "High contrast", "Stronger text and button contrast for readability.", AppSettings.high_contrast, func(enabled: bool) -> void:
		AppSettings.set_high_contrast(enabled)
		UI.refresh_theme_for_tree(self)
	)
	_toggle_row(section, "Tile magnifier", "Show a big preview of the selected tile.", AppSettings.tile_magnifier, func(enabled: bool) -> void:
		AppSettings.set_tile_magnifier(enabled)
	)
	_option_row(section, "Text size", "Make words larger across the game.", ["normal", "large", "extra_large"], ["Normal", "Large", "Extra Large"], AppSettings.text_size, func(value: String) -> void:
		AppSettings.set_text_size(value)
		UI.refresh_theme_for_tree(self)
	)
	_toggle_row(section, "Reduce motion", "Turn off shakes, pops, and card animations.", AppSettings.reduce_motion, func(enabled: bool) -> void:
		AppSettings.set_reduce_motion(enabled)
	)
	_toggle_row(section, "Reduce flashing", "Soften screen flashes and celebration bursts.", AppSettings.reduce_flashing, func(enabled: bool) -> void:
		AppSettings.set_reduce_flashing(enabled)
	)


func _toggle_row(section: VBoxContainer, title: String, description: String, initial: bool, on_change: Callable) -> void:
	var row := UI.hbox(12)
	section.add_child(row)
	var info := UI.vbox(0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_stretch_ratio = 1.0
	info.add_child(UI.label(title, "BodyLabel", HORIZONTAL_ALIGNMENT_LEFT, true))
	info.add_child(UI.label(description, "TinyLabel", HORIZONTAL_ALIGNMENT_LEFT, true))
	row.add_child(info)
	var toggle := CheckButton.new()
	toggle.button_pressed = initial
	toggle.custom_minimum_size = Vector2(76, 54)
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toggle.toggled.connect(func(enabled: bool) -> void:
		on_change.call(enabled)
		AudioManager.play_ui_click()
	)
	row.add_child(toggle)


func _option_row(section: VBoxContainer, title: String, description: String, values: Array, labels: Array, current: String, on_change: Callable) -> void:
	var row := UI.hbox(12)
	section.add_child(row)
	var info := UI.vbox(0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_stretch_ratio = 1.0
	info.add_child(UI.label(title, "BodyLabel", HORIZONTAL_ALIGNMENT_LEFT, true))
	info.add_child(UI.label(description, "TinyLabel", HORIZONTAL_ALIGNMENT_LEFT, true))
	row.add_child(info)
	var picker := OptionButton.new()
	picker.custom_minimum_size = Vector2(150, 56)
	picker.size_flags_horizontal = Control.SIZE_FILL
	picker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picker.focus_mode = Control.FOCUS_NONE
	picker.clip_text = true
	var selected_idx := 0
	for i in range(values.size()):
		picker.add_item(str(labels[i]))
		picker.set_item_metadata(i, str(values[i]))
		if str(values[i]) == current:
			selected_idx = i
	picker.select(selected_idx)
	picker.item_selected.connect(func(idx: int) -> void:
		on_change.call(str(picker.get_item_metadata(idx)))
		AudioManager.play_ui_click()
	)
	row.add_child(picker)


func _build_data(content: VBoxContainer) -> void:
	var section := _section(content, "Data")
	var row := UI.hbox(12)
	section.add_child(row)
	var info := UI.vbox(0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UI.label("Progress is stored on this device.", "BodyLabel", HORIZONTAL_ALIGNMENT_LEFT, true))
	info.add_child(UI.label("Coins, unlocks, stars, and saved games live in your local save file.", "TinyLabel", HORIZONTAL_ALIGNMENT_LEFT, true))
	row.add_child(info)
	var reset := UI.button("Reset progress", "", "DangerButton", 76)
	reset.custom_minimum_size.x = 170
	reset.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reset.pressed.connect(_confirm_reset)
	row.add_child(reset)

	var tutorial_row := UI.hbox(12)
	section.add_child(UI.divider(false, 1))
	section.add_child(tutorial_row)
	var tutorial_info := UI.vbox(0)
	tutorial_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tutorial_info.add_child(UI.label("How to play", "BodyLabel"))
	tutorial_info.add_child(UI.label("Review matching, free tiles, and flowers.", "TinyLabel", HORIZONTAL_ALIGNMENT_LEFT, true))
	tutorial_row.add_child(tutorial_info)
	var tutorial_button := UI.button("Review", "res://assets/ui/icon_help.svg", "SecondaryButton", 70)
	tutorial_button.custom_minimum_size.x = 150
	tutorial_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tutorial_button.pressed.connect(_show_tutorial)
	tutorial_row.add_child(tutorial_button)

	var codex_row := UI.hbox(12)
	section.add_child(UI.divider(false, 1))
	section.add_child(codex_row)
	var codex_info := UI.vbox(0)
	codex_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codex_info.add_child(UI.label("Combo Codex", "BodyLabel"))
	codex_info.add_child(UI.label("Review combos, jackpots, and achievements.", "TinyLabel", HORIZONTAL_ALIGNMENT_LEFT, true))
	codex_row.add_child(codex_info)
	var codex_button := UI.button("Open", "res://assets/ui/icon_combo.svg", "SecondaryButton", 70)
	codex_button.custom_minimum_size.x = 150
	codex_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	codex_button.pressed.connect(func() -> void: SceneRouter.goto_combo_codex())
	codex_row.add_child(codex_button)


func _build_about(content: VBoxContainer) -> void:
	var section := _section(content, "About")
	section.add_child(UI.label("Mahjong Jackpot Solitaire", "H2Label"))
	section.add_child(UI.label("Ad-free mahjong solitaire with jackpot combos, prize boxes, and a vault. No real-money gambling.", "MutedLabel", HORIZONTAL_ALIGNMENT_LEFT, true))
	section.add_child(UI.label("No ads. No purchases. No tracking. Just tiles.", "GoldLabel"))
	section.add_child(UI.label("Version %s" % str(ProjectSettings.get_setting("application/config/version", "0.1.0")), "TinyLabel"))


func _section(content: VBoxContainer, title: String) -> VBoxContainer:
	var panel := UI.panel("CardPanel")
	content.add_child(panel)
	var box := UI.vbox(14)
	panel.add_child(box)
	var heading := UI.label(title.to_upper(), "TinyLabel")
	box.add_child(heading)
	return box


func _confirm_reset() -> void:
	var modal := UI.show_modal(self, 760)
	var content: VBoxContainer = modal["content"]
	UI.modal_title(content, "Reset all progress?")
	var body := UI.modal_body(content, "Coins, tile sets, backdrops, stars, and saved games will be erased. Your settings will stay.")
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var row := UI.modal_buttons(content)
	UI.modal_button(row, "Cancel", false, func() -> void:
		UI.close_modal(modal)
	)
	UI.modal_button(row, "Reset", true, func() -> void:
		UI.close_modal(modal)
		SaveManager.reset_progress()
		AppSettings.reload()
		if _background != null:
			_background.texture = load(StoreCatalog.background_texture_path(Economy.equipped_background_id()))
		_on_coins_changed(Economy.coins())
		AudioManager.play_ui_click()
		UI.toast(self, "Progress reset.")
	)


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
