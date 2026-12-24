extends Control

var coin_label: Label
var progress_label: Label
var grid: GridContainer
var scroll: ScrollContainer
var detail_preview: CenterContainer
var detail_name: Label
var detail_desc: Label
var detail_status: Label
var detail_badge: HBoxContainer
var equip_button: Button

var _background: TextureRect
var _filters: GridContainer
var _tab := "tileset"
var _filter := "all"
var _selected: Dictionary = {}
var _tab_buttons: Dictionary = {}
var _filter_buttons: Dictionary = {}


func _ready() -> void:
	theme = UI.theme()
	_background = UI.add_background(self, Economy.equipped_background_id())
	_add_vault_spotlight()

	var col := UI.screen_column(self, 1040.0, 34.0)
	var top := UI.top_bar("THE VAULT", func() -> void: SceneRouter.goto_main_menu())
	coin_label = top["coin_label"]
	var boxes_button := UI.icon_button("res://assets/ui/icon_spin.svg", 66, "Open prize boxes")
	boxes_button.pressed.connect(func() -> void: SceneRouter.goto_prize_unboxing())
	top["root"].add_child(boxes_button)
	col.add_child(top["root"])

	col.add_child(UI.label("PRIVATE COLLECTION", "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER))
	progress_label = UI.label("", "MutedLabel", HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(progress_label)

	var tabs := UI.hbox(12, BoxContainer.ALIGNMENT_CENTER)
	col.add_child(tabs)
	_add_tab_button(tabs, "tileset", "Tile Sets")
	_add_tab_button(tabs, "background", "Backdrops")

	_filters = GridContainer.new()
	_filters.add_theme_constant_override("h_separation", 8)
	_filters.add_theme_constant_override("v_separation", 8)
	_filters.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_filters)
	_add_filter_button(_filters, "all", "All")
	_add_filter_button(_filters, "common", "Common")
	_add_filter_button(_filters, "uncommon", "Uncommon")
	_add_filter_button(_filters, "rare", "Rare")
	_add_filter_button(_filters, "epic", "Epic")
	_add_filter_button(_filters, "legendary", "Legendary")

	var detail := UI.panel("VaultPanel")
	detail.custom_minimum_size = Vector2(0, 300)
	col.add_child(detail)
	var detail_col := UI.vbox(10)
	detail.add_child(detail_col)
	detail_preview = CenterContainer.new()
	detail_preview.custom_minimum_size = Vector2(0, 142)
	detail_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_col.add_child(detail_preview)
	detail_name = UI.label("", "PrizeNameLabel", HORIZONTAL_ALIGNMENT_CENTER)
	detail_col.add_child(detail_name)
	detail_badge = UI.hbox(8, BoxContainer.ALIGNMENT_CENTER)
	detail_col.add_child(detail_badge)
	detail_desc = UI.label("", "MutedLabel", HORIZONTAL_ALIGNMENT_CENTER, true)
	detail_col.add_child(detail_desc)
	detail_status = UI.label("", "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER)
	detail_col.add_child(detail_status)
	equip_button = UI.button("Equip", "", "PrimaryButton", 66)
	equip_button.custom_minimum_size.x = 260
	equip_button.pressed.connect(_equip_selected)
	detail_col.add_child(equip_button)

	scroll = ScrollContainer.new()
	UI.configure_scroll(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(grid)

	Economy.cosmetics_changed.connect(_on_cosmetics_changed)
	Economy.coins_changed.connect(_on_coins_changed)
	_refresh_all()
	_on_coins_changed(Economy.coins())
	resized.connect(_update_columns)
	_update_columns()
	_play_door_transition()
	AudioManager.play_music()


func _add_tab_button(row: HBoxContainer, key: String, text: String) -> void:
	var button := UI.button(text, "", "PrimaryButton" if key == _tab else "GhostButton", 62)
	button.custom_minimum_size.x = 240
	button.pressed.connect(func() -> void: _switch_tab(key))
	row.add_child(button)
	_tab_buttons[key] = button


func _add_filter_button(row: GridContainer, key: String, text: String) -> void:
	var button := UI.button(text, "", "CompactPrimaryButton" if key == _filter else "CompactGhostButton", 54)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(func() -> void: _switch_filter(key))
	row.add_child(button)
	_filter_buttons[key] = button


func _switch_tab(tab_id: String) -> void:
	if _tab == tab_id:
		return
	_tab = tab_id
	for key in _tab_buttons.keys():
		var button: Button = _tab_buttons[key]
		button.theme_type_variation = "PrimaryButton" if key == _tab else "GhostButton"
	AudioManager.play_ui_click()
	_refresh_all()
	if scroll != null:
		scroll.scroll_vertical = 0


func _switch_filter(filter_id: String) -> void:
	if _filter == filter_id:
		return
	_filter = filter_id
	for key in _filter_buttons.keys():
		var button: Button = _filter_buttons[key]
		button.theme_type_variation = "CompactPrimaryButton" if key == _filter else "CompactGhostButton"
	AudioManager.play_ui_click()
	_refresh_grid()


func _refresh_all() -> void:
	_refresh_progress()
	if _selected.is_empty() or str(_selected.get("category", "")) != _tab:
		_selected = {}
		for item in PrizeCatalog.all():
			if str(item["category"]) == _tab and PrizeManager.owns(str(item["id"])):
				_selected = item
				break
		if _selected.is_empty():
			var pool := _visible_items()
			if not pool.is_empty():
				_selected = pool[0]
	_refresh_grid()
	_refresh_detail()


func _refresh_progress() -> void:
	if progress_label == null:
		return
	var progress := PrizeManager.collection_progress()
	progress_label.text = "%d of %d prizes secured" % [int(progress["owned"]), int(progress["total"])]


func _visible_items() -> Array:
	var out: Array = []
	for item in PrizeCatalog.all():
		if str(item["category"]) != _tab:
			continue
		if _filter != "all" and str(item.get("rarity", "common")) != _filter:
			continue
		out.append(item)
	return out


func _refresh_grid() -> void:
	if grid == null:
		return
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	for item in _visible_items():
		grid.add_child(_make_card(item))
	_set_scroll_passthrough(grid)
	_refresh_progress()


func _make_card(item: Dictionary) -> PanelContainer:
	var prize_id := str(item["id"])
	var owned := PrizeManager.owns(prize_id)
	var card := UI.panel("CardPanel")
	card.custom_minimum_size = Vector2(400, 236)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.modulate = Color(1, 1, 1, 1.0 if owned else 0.52)

	var inner := UI.vbox(8, BoxContainer.ALIGNMENT_CENTER)
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 16
	inner.offset_top = 14
	inner.offset_right = -16
	inner.offset_bottom = -14
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(inner)

	var preview := CenterContainer.new()
	preview.custom_minimum_size = Vector2(0, 126)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_child(UI.prize_preview(item, 190))
	inner.add_child(preview)
	inner.add_child(UI.label(str(item["name"]), "H2Label", HORIZONTAL_ALIGNMENT_CENTER))
	inner.add_child(UI.rarity_badge(str(item.get("rarity", "common"))))
	inner.add_child(UI.label("Secured" if owned else "Locked", "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER))

	var state := { "press_pos": Vector2.INF }
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index != MOUSE_BUTTON_LEFT:
				return
			if mb.pressed:
				state.press_pos = mb.global_position
			elif state.press_pos != Vector2.INF:
				if mb.global_position.distance_to(state.press_pos) < 24.0:
					_select_prize(item)
				state.press_pos = Vector2.INF
	)
	return card


func _select_prize(item: Dictionary) -> void:
	_selected = item
	AudioManager.play_ui_click()
	_refresh_detail()


func _refresh_detail() -> void:
	if detail_preview == null:
		return
	for child in detail_preview.get_children():
		detail_preview.remove_child(child)
		child.queue_free()
	for child in detail_badge.get_children():
		detail_badge.remove_child(child)
		child.queue_free()
	if _selected.is_empty():
		detail_name.text = "No prize selected"
		detail_desc.text = ""
		detail_status.text = ""
		equip_button.disabled = true
		return

	var prize_id := str(_selected["id"])
	var owned := PrizeManager.owns(prize_id)
	var equipped := (str(_selected["category"]) == "tileset" and Economy.equipped_theme_id() == prize_id) or (str(_selected["category"]) == "background" and Economy.equipped_background_id() == prize_id)
	detail_preview.add_child(UI.prize_preview(_selected, 300))
	detail_name.text = str(_selected["name"])
	detail_desc.text = str(_selected["description"])
	detail_badge.add_child(UI.rarity_badge(str(_selected.get("rarity", "common"))))
	detail_status.text = "Equipped" if equipped else ("Secured" if owned else "Locked · find it in a prize box")
	equip_button.text = "Equipped" if equipped else "Equip"
	equip_button.disabled = not owned or equipped


func _equip_selected() -> void:
	if _selected.is_empty():
		return
	var prize_id := str(_selected["id"])
	if str(_selected["category"]) == "tileset":
		Economy.equip_theme(prize_id)
	else:
		Economy.equip_background(prize_id)
	AudioManager.play_ui_click()
	UI.toast(self, "%s equipped." % str(_selected["name"]))
	_refresh_all()


func _on_cosmetics_changed() -> void:
	_refresh_all()
	if _background != null:
		_background.texture = load(StoreCatalog.background_texture_path(Economy.equipped_background_id()))


func _update_columns() -> void:
	var width := size.x
	if width <= 0.0:
		width = get_viewport_rect().size.x
	var insets := UI.safe_insets(self)
	var available := maxf(1.0, width - insets.x - insets.z - 64.0)
	if _filters != null:
		_filters.columns = 6 if available >= 900.0 else (3 if available >= 480.0 else 2)
	if grid != null:
		grid.columns = 2 if available >= 840.0 else 1


func _add_vault_spotlight() -> void:
	var path := "res://scenes/ui/shaders/vault_glow.gdshader"
	if not ResourceLoader.exists(path):
		return
	var shader: Variant = load(path)
	if not (shader is Shader):
		return
	var glow := ColorRect.new()
	glow.color = Color(0.03, 0.02, 0.05, 0.18)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("intensity", 0.9)
	material.set_shader_parameter("speed", 0.0 if AppSettings.reduce_motion else 0.7)
	glow.material = material
	add_child(glow)
	move_child(glow, 2)


func _set_scroll_passthrough(node: Node) -> void:
	if node is Control:
		var control := node as Control
		if control is BaseButton or control is ScrollBar or control is Slider:
			control.mouse_filter = Control.MOUSE_FILTER_STOP
		else:
			control.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		_set_scroll_passthrough(child)


func _play_door_transition() -> void:
	if AppSettings.reduce_motion:
		return
	var viewport := get_viewport_rect().size
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.clip_contents = true
	layer.z_index = UI.OVERLAY_Z
	add_child(layer)

	var half_width := viewport.x * 0.5
	var panels: Array = []
	for side in [-1.0, 1.0]:
		var door := ColorRect.new()
		door.color = Color(0.12, 0.13, 0.16, 1.0)
		door.position = Vector2(0.0 if side < 0.0 else half_width, 0.0)
		door.size = Vector2(half_width + 2.0, viewport.y)
		door.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(door)
		panels.append({"panel": door, "side": side})

		var seam := ColorRect.new()
		seam.color = UI.GOLD
		seam.position = Vector2(half_width - 3.0 if side < 0.0 else -1.0, 0.0)
		seam.size = Vector2(4.0, viewport.y)
		seam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		door.add_child(seam)

	var tween := layer.create_tween()
	tween.set_parallel(true)
	for entry in panels:
		var door: ColorRect = entry["panel"]
		var side := float(entry["side"])
		tween.tween_property(door, "position:x", door.position.x + side * (half_width + 8.0), 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(layer.queue_free)


func _on_coins_changed(total: int) -> void:
	if coin_label != null:
		coin_label.text = UI.format_number(total)
