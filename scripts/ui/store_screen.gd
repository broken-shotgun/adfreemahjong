extends Control

var coin_label: Label
var grid: GridContainer
var scroll: ScrollContainer
var _background: TextureRect
var _tab := "themes"
var _tab_buttons: Dictionary = {}


func _ready() -> void:
	theme = UI.theme()
	_background = UI.add_background(self, Economy.equipped_background_id())

	var col := UI.screen_column(self, 1080.0, 36.0)
	var top := UI.top_bar("Boutique", func() -> void: SceneRouter.goto_main_menu())
	coin_label = top["coin_label"]
	col.add_child(top["root"])
	col.add_child(UI.label("Everything here is earned by playing. No purchases, ever.", "MutedLabel"))

	var tabs := UI.hbox(12)
	col.add_child(tabs)
	var themes_tab := UI.button("Tile Sets", "", "PrimaryButton", 74)
	themes_tab.custom_minimum_size.x = 250
	themes_tab.pressed.connect(func() -> void: _switch_tab("themes"))
	tabs.add_child(themes_tab)
	_tab_buttons["themes"] = themes_tab

	var backgrounds_tab := UI.button("Backdrops", "", "GhostButton", 74)
	backgrounds_tab.custom_minimum_size.x = 250
	backgrounds_tab.pressed.connect(func() -> void: _switch_tab("backgrounds"))
	tabs.add_child(backgrounds_tab)
	_tab_buttons["backgrounds"] = backgrounds_tab

	scroll = ScrollContainer.new()
	UI.configure_scroll(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)

	_refresh_cards()
	resized.connect(_update_columns)
	_update_columns()

	Economy.coins_changed.connect(_on_coins_changed)
	_on_coins_changed(Economy.coins())
	AudioManager.play_music()


func _switch_tab(tab_id: String) -> void:
	if _tab == tab_id:
		return
	_tab = tab_id
	for key in _tab_buttons:
		var button: Button = _tab_buttons[key]
		button.theme_type_variation = "PrimaryButton" if key == tab_id else "GhostButton"
	AudioManager.play_ui_click()
	_refresh_cards()
	if scroll != null:
		scroll.scroll_vertical = 0


func _refresh_cards() -> void:
	if grid == null:
		return
	for child in grid.get_children():
		child.visible = false
		child.queue_free()
	if _tab == "themes":
		for theme_data in StoreCatalog.themes():
			grid.add_child(_make_theme_card(theme_data))
	else:
		for background in StoreCatalog.backgrounds():
			grid.add_child(_make_background_card(background))


func _make_theme_card(theme_data: Dictionary) -> PanelContainer:
	var item_id := str(theme_data["id"])
	var owned := Economy.owns_theme(item_id)
	var equipped := Economy.equipped_theme_id() == item_id
	var price := int(theme_data["price"])

	var card := UI.panel("CardPanel")
	card.custom_minimum_size.x = 440
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var content := UI.vbox(12)
	card.add_child(content)

	var preview := UI.panel("PreviewPanel")
	preview.custom_minimum_size = Vector2(0, 212)
	content.add_child(preview)
	var art_row := UI.hbox(14, BoxContainer.ALIGNMENT_CENTER)
	preview.add_child(art_row)
	art_row.add_child(UI.tile_art(item_id, "dragon_red", 90))
	art_row.add_child(UI.tile_art(item_id, "flower_0", 90))

	content.add_child(UI.label(str(theme_data["name"]), "H2Label"))
	var desc := UI.label(str(theme_data["description"]), "MutedLabel", HORIZONTAL_ALIGNMENT_LEFT, true)
	desc.custom_minimum_size = Vector2(0, 62)
	content.add_child(desc)

	var bottom := UI.hbox(12)
	content.add_child(bottom)
	var status := UI.label("Equipped" if equipped else ("Owned" if owned else "Locked"), "TinyLabel")
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(status)

	var action := UI.button("Equipped" if equipped else ("Equip" if owned else UI.format_number(price)), "res://assets/ui/icon_coin.svg" if not owned and not equipped else "", "PrimaryButton" if (not owned and not equipped and Economy.can_afford(price)) or equipped else "SecondaryButton", 70)
	action.custom_minimum_size.x = 190
	action.disabled = equipped
	action.pressed.connect(func() -> void:
		if equipped:
			return
		if owned:
			Economy.equip_theme(item_id)
			AudioManager.play_ui_click()
			UI.toast(self, "%s equipped." % str(theme_data["name"]))
			_refresh_cards()
		else:
			_buy_theme(theme_data)
	)
	bottom.add_child(action)
	return card


func _make_background_card(background: Dictionary) -> PanelContainer:
	var item_id := str(background["id"])
	var owned := Economy.owns_background(item_id)
	var equipped := Economy.equipped_background_id() == item_id
	var price := int(background["price"])

	var card := UI.panel("CardPanel")
	card.custom_minimum_size.x = 440
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var content := UI.vbox(12)
	card.add_child(content)

	var preview := UI.panel("PreviewPanel")
	preview.custom_minimum_size = Vector2(0, 212)
	content.add_child(preview)
	var clip := Control.new()
	clip.clip_contents = true
	clip.custom_minimum_size = Vector2(0, 188)
	clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_child(clip)
	var tex := TextureRect.new()
	tex.texture = load(StoreCatalog.background_texture_path(item_id))
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(tex)

	content.add_child(UI.label(str(background["name"]), "H2Label"))
	var desc := UI.label(str(background["description"]), "MutedLabel", HORIZONTAL_ALIGNMENT_LEFT, true)
	desc.custom_minimum_size = Vector2(0, 62)
	content.add_child(desc)

	var bottom := UI.hbox(12)
	content.add_child(bottom)
	var status := UI.label("Equipped" if equipped else ("Owned" if owned else "Locked"), "TinyLabel")
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(status)

	var action := UI.button("Equipped" if equipped else ("Equip" if owned else UI.format_number(price)), "res://assets/ui/icon_coin.svg" if not owned and not equipped else "", "PrimaryButton" if (not owned and not equipped and Economy.can_afford(price)) or equipped else "SecondaryButton", 70)
	action.custom_minimum_size.x = 190
	action.disabled = equipped
	action.pressed.connect(func() -> void:
		if equipped:
			return
		if owned:
			Economy.equip_background(item_id)
			AudioManager.play_ui_click()
			UI.toast(self, "%s equipped." % str(background["name"]))
			_refresh_background()
			_refresh_cards()
		else:
			_buy_background(background)
	)
	bottom.add_child(action)
	return card


func _buy_theme(theme_data: Dictionary) -> void:
	var item_id := str(theme_data["id"])
	var price := int(theme_data["price"])
	if Economy.buy_theme(item_id):
		AudioManager.play_sfx("coin")
		UI.toast(self, "Unlocked %s." % str(theme_data["name"]))
		_refresh_cards()
	else:
		AudioManager.play_sfx("invalid")
		UI.toast(self, "Need %s more J-coins." % UI.format_number(maxi(0, price - Economy.coins())))


func _buy_background(background: Dictionary) -> void:
	var item_id := str(background["id"])
	var price := int(background["price"])
	if Economy.buy_background(item_id):
		AudioManager.play_sfx("coin")
		UI.toast(self, "Unlocked %s." % str(background["name"]))
		_refresh_background()
		_refresh_cards()
	else:
		AudioManager.play_sfx("invalid")
		UI.toast(self, "Need %s more J-coins." % UI.format_number(maxi(0, price - Economy.coins())))


func _refresh_background() -> void:
	if _background != null:
		_background.texture = load(StoreCatalog.background_texture_path(Economy.equipped_background_id()))


func _update_columns() -> void:
	if grid == null:
		return
	var width := size.x
	if width <= 0.0:
		width = get_viewport_rect().size.x
	grid.columns = 2 if width >= 900.0 else 1


func _on_coins_changed(total: int) -> void:
	if coin_label != null:
		coin_label.text = UI.format_number(total)
