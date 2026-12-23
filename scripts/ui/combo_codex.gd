extends Control

var coin_label: Label


func _ready() -> void:
	theme = UI.theme()
	UI.add_background(self, Economy.equipped_background_id())

	var col := UI.screen_column(self, 1000.0, 36.0)
	var top := UI.top_bar("Combo Codex", func() -> void: SceneRouter.goto_main_menu())
	coin_label = top["coin_label"]
	col.add_child(top["root"])

	var scroll := ScrollContainer.new()
	UI.configure_scroll(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)

	var content := UI.vbox(18)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(content)

	_build_summary(content)
	_sync_codex_achievement()
	_build_combos(content)
	_build_achievements(content)
	_set_scroll_passthrough(content)

	Economy.coins_changed.connect(_on_coins_changed)
	_on_coins_changed(Economy.coins())
	AudioManager.play_music()


func _build_summary(content: VBoxContainer) -> void:
	var section := _section(content, "Your run")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 14)
	section.add_child(grid)
	var stats: Dictionary = SaveManager.stats()
	_stat(grid, "BEST CHAIN", str(int(stats.get("best_chain", 0))))
	_stat(grid, "BEST MULTIPLIER", "x%.1f" % float(stats.get("best_multiplier", 1.0)))
	_stat(grid, "COMBOS HIT", UI.format_number(int(stats.get("combos_triggered", 0))))
	_stat(grid, "JACKPOTS WON", str(int(stats.get("jackpots_won", 0))))
	_stat(grid, "LANTERN SETS", str(int(stats.get("scatter_sets", 0))))
	_stat(grid, "BONUS SPINS", str(int(stats.get("bonus_spins", 0))))


func _stat(grid: GridContainer, caption: String, value: String) -> void:
	var box := UI.vbox(0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cap := UI.label(caption, "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER, true)
	box.add_child(cap)
	box.add_child(UI.label(value, "HudLabel", HORIZONTAL_ALIGNMENT_CENTER))
	grid.add_child(box)


func _sync_codex_achievement() -> void:
	if SaveManager.has_achievement("codex_complete"):
		return
	for id in ComboDefs.order():
		if SaveManager.combo_count(str(id)) <= 0:
			return
	SaveManager.unlock_achievement("codex_complete")
	SaveManager.save_game()


func _build_combos(content: VBoxContainer) -> void:
	var section := _section(content, "Combos")
	var seen := 0
	for def in ComboDefs.all():
		var id := str(def.get("id", ""))
		var count := SaveManager.combo_count(id)
		if count > 0:
			seen += 1
		section.add_child(_combo_card(def, count))
	section.add_child(UI.label("%d of %d discovered" % [seen, ComboDefs.order().size()], "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER))


func _combo_card(def: Dictionary, count: int) -> PanelContainer:
	var card := UI.panel("CardPanel")
	card.modulate = Color.WHITE if count > 0 else Color(1, 1, 1, 0.55)
	var row := UI.hbox(14)
	card.add_child(row)
	row.add_child(UI.icon(str(def.get("icon", "res://assets/ui/icon_combo.svg")), 44))

	var info := UI.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UI.label(str(def.get("name", "")), "GoldLabel", HORIZONTAL_ALIGNMENT_LEFT, true))
	info.add_child(UI.label(str(def.get("description", "")), "TinyLabel", HORIZONTAL_ALIGNMENT_LEFT, true))
	row.add_child(info)

	var badge := UI.label("x%d" % count if count > 0 else "—", "HudLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	badge.custom_minimum_size = Vector2(72, 0)
	badge.add_theme_color_override("font_color", ComboDefs.tier_color(int(def.get("tier", 1))) if count > 0 else UI.MUTED)
	row.add_child(badge)
	return card


func _build_achievements(content: VBoxContainer) -> void:
	var section := _section(content, "Achievements")
	var unlocked := 0
	for def in AchievementDefs.all():
		var id := str(def.get("id", ""))
		var has := SaveManager.has_achievement(id)
		if has:
			unlocked += 1
		section.add_child(_achievement_card(def, has))
	section.add_child(UI.label("%d of %d unlocked" % [unlocked, AchievementDefs.order().size()], "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER))


func _achievement_card(def: Dictionary, unlocked: bool) -> PanelContainer:
	var card := UI.panel("CardPanel")
	card.modulate = Color.WHITE if unlocked else Color(1, 1, 1, 0.55)
	var row := UI.hbox(14)
	card.add_child(row)
	var star := UI.icon("res://assets/ui/icon_star.svg", 38)
	star.modulate = UI.GOLD if unlocked else Color(1, 1, 1, 0.2)
	row.add_child(star)
	var info := UI.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UI.label(str(def.get("name", "")), "BodyLabel", HORIZONTAL_ALIGNMENT_LEFT, true))
	info.add_child(UI.label(str(def.get("description", "")), "TinyLabel", HORIZONTAL_ALIGNMENT_LEFT, true))
	row.add_child(info)
	var status := UI.label("UNLOCKED" if unlocked else "LOCKED", "TinyLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	status.add_theme_color_override("font_color", UI.GOLD_LIGHT if unlocked else UI.MUTED)
	row.add_child(status)
	return card


func _section(content: VBoxContainer, title: String) -> VBoxContainer:
	var panel := UI.panel("CardPanel")
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	content.add_child(panel)
	var box := UI.vbox(14)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(box)
	box.add_child(UI.label(title.to_upper(), "TinyLabel"))
	return box


func _set_scroll_passthrough(node: Node) -> void:
	if node is Control:
		var control := node as Control
		if control is BaseButton or control is ScrollBar or control is Slider:
			control.mouse_filter = Control.MOUSE_FILTER_STOP
		else:
			control.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		_set_scroll_passthrough(child)


func _on_coins_changed(total: int) -> void:
	if coin_label != null:
		coin_label.text = UI.format_number(total)
