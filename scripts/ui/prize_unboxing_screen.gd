extends Control

var coin_label: Label
var key_label: Label
var free_label: Label
var buy_one_key: Button
var buy_five_keys: Button
var unlock_one: Button
var unlock_five: Button
var _background: TextureRect
var _busy := false


func _ready() -> void:
	theme = UI.theme()
	_background = UI.add_background(self, Economy.equipped_background_id())

	var col := UI.screen_column(self, 1040.0, 34.0)
	var top := UI.top_bar("PRIZE BOXES", func() -> void: SceneRouter.goto_main_menu())
	coin_label = top["coin_label"]
	var vault_button := UI.icon_button("res://assets/ui/icon_gold.svg", 66, "Open the Vault")
	vault_button.pressed.connect(func() -> void: SceneRouter.goto_vault())
	top["root"].add_child(vault_button)
	col.add_child(top["root"])

	key_label = UI.label("", "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(key_label)
	free_label = UI.label("", "MutedLabel", HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(free_label)
	col.add_child(UI.label("J-coins buy keys · keys unlock locked prize boxes · no real money", "MutedLabel", HORIZONTAL_ALIGNMENT_CENTER))

	var stage := CenterContainer.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(0, 430)
	col.add_child(stage)
	stage.add_child(_make_box_graphic())

	var key_row := UI.hbox(16, BoxContainer.ALIGNMENT_CENTER)
	col.add_child(key_row)
	buy_one_key = UI.button("Buy 1 Key", "res://assets/ui/icon_coin.svg", "PrimaryButton", 86)
	buy_one_key.custom_minimum_size.x = 280
	buy_one_key.pressed.connect(func() -> void: _buy_keys(1))
	key_row.add_child(buy_one_key)

	buy_five_keys = UI.button("Buy 5 Keys", "res://assets/ui/icon_coin.svg", "SecondaryButton", 86)
	buy_five_keys.custom_minimum_size.x = 280
	buy_five_keys.pressed.connect(func() -> void: _buy_keys(5))
	key_row.add_child(buy_five_keys)

	var unlock_row := UI.hbox(16, BoxContainer.ALIGNMENT_CENTER)
	col.add_child(unlock_row)
	unlock_one = UI.button("Unlock 1 Box", "res://assets/ui/icon_lock.svg", "PrimaryButton", 92)
	unlock_one.custom_minimum_size.x = 280
	unlock_one.pressed.connect(func() -> void: _unlock_boxes(1))
	unlock_row.add_child(unlock_one)

	unlock_five = UI.button("Unlock 5 Boxes", "res://assets/ui/icon_lock.svg", "SecondaryButton", 92)
	unlock_five.custom_minimum_size.x = 280
	unlock_five.pressed.connect(func() -> void: _unlock_boxes(5))
	unlock_row.add_child(unlock_five)

	var odds := UI.button("View Odds", "res://assets/ui/icon_help.svg", "GhostButton", 76)
	odds.custom_minimum_size.x = 240
	odds.pressed.connect(_show_odds)
	col.add_child(odds)

	Economy.coins_changed.connect(_on_coins_changed)
	PrizeManager.keys_changed.connect(_on_keys_changed)
	PrizeManager.free_boxes_changed.connect(_on_free_boxes_changed)
	_on_coins_changed(Economy.coins())
	_on_keys_changed(PrizeManager.keys())
	_on_free_boxes_changed(PrizeManager.free_keys())
	AudioManager.play_music()


func _make_box_graphic() -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(520, 420)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var glow := _glow_rect()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(glow)

	var box := UI.panel("VaultPanel")
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.size = Vector2(410, 340)
	box.custom_minimum_size = Vector2(410, 340)
	holder.add_child(box)

	var ribbon_v := ColorRect.new()
	ribbon_v.color = Color(0.639, 0.059, 0.153, 0.85)
	ribbon_v.anchor_left = 0.46
	ribbon_v.anchor_right = 0.54
	ribbon_v.anchor_top = 0.0
	ribbon_v.anchor_bottom = 1.0
	ribbon_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(ribbon_v)

	var ribbon_h := ColorRect.new()
	ribbon_h.color = Color(0.639, 0.059, 0.153, 0.85)
	ribbon_h.anchor_left = 0.0
	ribbon_h.anchor_right = 1.0
	ribbon_h.anchor_top = 0.46
	ribbon_h.anchor_bottom = 0.54
	ribbon_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(ribbon_h)

	var content := UI.vbox(10, BoxContainer.ALIGNMENT_CENTER)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(content)
	content.add_child(UI.icon("res://assets/ui/icon_lock.svg", 84))
	content.add_child(UI.label("ORIGINAL", "VaultTitleLabel", HORIZONTAL_ALIGNMENT_CENTER))
	content.add_child(UI.label("PRIZE BOX", "H1Label", HORIZONTAL_ALIGNMENT_CENTER))
	content.add_child(UI.label("LOCKED", "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER))
	return holder


func _glow_rect() -> ColorRect:
	var glow := ColorRect.new()
	glow.color = Color(0.08, 0.04, 0.06, 0.7)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := "res://scenes/ui/shaders/vault_glow.gdshader"
	if ResourceLoader.exists(path):
		var shader: Variant = load(path)
		if shader is Shader:
			var material := ShaderMaterial.new()
			material.shader = shader
			material.set_shader_parameter("intensity", 0.6 if AppSettings.reduce_motion else 1.1)
			material.set_shader_parameter("speed", 0.0 if AppSettings.reduce_motion else 0.9)
			glow.material = material
	return glow


func _buy_keys(count: int) -> void:
	if _busy:
		return
	if PrizeManager.buy_keys(count):
		AudioManager.play_sfx("coin")
		UI.toast(self, "%d %s purchased." % [count, "key" if count == 1 else "keys"])
	else:
		AudioManager.play_sfx("invalid")
		var missing := maxi(0, PrizeCatalog.KEY_PRICE * count - Economy.coins())
		UI.toast(self, "Need %s more J-coins." % UI.format_number(missing))


func _unlock_boxes(count: int) -> void:
	if _busy:
		return
	var available := PrizeManager.keys()
	if available < count:
		var missing := count - available
		AudioManager.play_sfx("invalid")
		UI.toast(self, "Buy %d more %s first." % [missing, "key" if missing == 1 else "keys"])
		return

	_busy = true
	_set_buttons_disabled(true)
	var results: Array = PrizeManager.open_boxes(count)

	if results.is_empty():
		AudioManager.play_sfx("invalid")
		UI.toast(self, "No key was accepted.")
	else:
		AudioManager.play_sfx("coin")
		if results.size() == 1:
			await _show_reveal(results[0])
		else:
			_show_summary(results)

	_busy = false
	_set_buttons_disabled(false)


func _set_buttons_disabled(disabled: bool) -> void:
	for button in [buy_one_key, buy_five_keys, unlock_one, unlock_five]:
		if button != null:
			button.disabled = disabled


func _show_reveal(result: Dictionary) -> void:
	var rarity := PrizeRarity.normalize(str(result.get("rarity", "common")))
	var modal := UI.show_modal(self, 840)
	var layer: Control = modal["layer"]
	var panel: PanelContainer = modal["panel"]
	var content: VBoxContainer = modal["content"]

	var aura := ColorRect.new()
	aura.color = Color(1, 1, 1, 0.0)
	aura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(aura)
	panel.move_child(aura, 0)
	var aura_path := "res://scenes/ui/shaders/rarity_aura.gdshader"
	if ResourceLoader.exists(aura_path):
		var shader: Variant = load(aura_path)
		if shader is Shader:
			var material := ShaderMaterial.new()
			material.shader = shader
			material.set_shader_parameter("aura_color", PrizeRarity.color(rarity))
			material.set_shader_parameter("intensity", PrizeRarity.glow(rarity))
			material.set_shader_parameter("speed", 0.0 if AppSettings.reduce_motion or AppSettings.reduce_flashing else 2.0)
			material.set_shader_parameter("pulse", 0.0 if AppSettings.reduce_motion or AppSettings.reduce_flashing else 1.0)
			aura.material = material

	content.add_child(UI.rarity_badge(rarity))
	var heading := UI.label("DUPLICATE REFUND" if bool(result.get("duplicate", false)) else "PRIZE UNLOCKED", "JackpotLabel", HORIZONTAL_ALIGNMENT_CENTER, true)
	if PrizeRarity.is_at_least(rarity, "epic"):
		UI.apply_jackpot_shader(heading, 4.0)
	content.add_child(heading)

	var preview := CenterContainer.new()
	preview.custom_minimum_size = Vector2(0, 260)
	preview.add_child(UI.prize_preview(result, 300))
	content.add_child(preview)

	content.add_child(UI.label(str(result.get("name", "Prize")), "PrizeNameLabel", HORIZONTAL_ALIGNMENT_CENTER, true))
	content.add_child(UI.label(str(result.get("description", "")), "MutedLabel", HORIZONTAL_ALIGNMENT_CENTER, true))

	if bool(result.get("duplicate", false)):
		content.add_child(UI.label("Already in the vault · +%s J-coins" % UI.format_number(int(result.get("refund", 0))), "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER))
	else:
		content.add_child(UI.label("Added to your vault", "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER))
	content.add_child(UI.label("%d %s remaining" % [PrizeManager.keys(), "key" if PrizeManager.keys() == 1 else "keys"], "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER))

	var foil := ColorRect.new()
	foil.color = Color(1, 1, 1, 0.22)
	foil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	foil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(foil)
	panel.move_child(foil, 1)
	var foil_material: ShaderMaterial = null
	var foil_path := "res://scenes/ui/shaders/prize_foil.gdshader"
	if ResourceLoader.exists(foil_path):
		var shader: Variant = load(foil_path)
		if shader is Shader:
			foil_material = ShaderMaterial.new()
			foil_material.shader = shader
			foil_material.set_shader_parameter("foil", PrizeRarity.color(rarity))
			foil_material.set_shader_parameter("intensity", 0.9 if not AppSettings.reduce_flashing else 0.35)
			foil_material.set_shader_parameter("progress", -0.2)
			foil.material = foil_material

	var particles := _spawn_particles(layer, rarity)
	_play_reveal_audio(rarity)

	var tween := layer.create_tween()
	var cap := 0.28 if AppSettings.reduce_flashing else 0.72
	var skip_button: Button = null
	if AppSettings.reduce_motion:
		aura.modulate.a = cap * 0.5
		foil.visible = false
		await get_tree().process_frame
	else:
		panel.scale = Vector2(0.72, 0.72)
		panel.pivot_offset = Vector2(420, 240)
		if foil_material != null:
			foil_material.set_shader_parameter("progress", -0.2)
		tween.set_parallel(true)
		tween.tween_property(aura, "modulate:a", cap, 0.18)
		tween.tween_property(panel, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if foil_material != null:
			tween.tween_property(foil_material, "shader_parameter/progress", 1.2, 0.42)
		for particle in particles:
			if not is_instance_valid(particle):
				continue
			var target: Vector2 = particle.position + Vector2(
				_rng_range(-180.0, 180.0), _rng_range(-220.0, 60.0)
			)
			tween.tween_property(particle, "position", target, _rng_range(0.45, 0.9))
			tween.tween_property(particle, "modulate:a", 0.0, _rng_range(0.45, 0.9))
		tween.chain().tween_interval(0.12)
		skip_button = UI.button("Skip", "", "GhostButton", 62)
		skip_button.pressed.connect(func() -> void: tween.finish())
		content.add_child(skip_button)
		await tween.finished
		if skip_button != null and is_instance_valid(skip_button):
			content.remove_child(skip_button)
			skip_button.queue_free()

	var row := UI.modal_buttons(content)
	var equip_text := "Equip Now" if not bool(result.get("duplicate", false)) else "Open Vault"
	UI.modal_button(row, "Keep in Vault", false, func() -> void: UI.close_modal(modal))
	UI.modal_button(row, equip_text, true, func() -> void:
		_equip_prize(result)
		UI.close_modal(modal)
		SceneRouter.goto_vault()
	)


func _equip_prize(result: Dictionary) -> void:
	var prize_id := str(result.get("id", ""))
	var category := str(result.get("category", ""))
	if category == "tileset":
		Economy.equip_theme(prize_id)
	elif category == "background":
		Economy.equip_background(prize_id)


func _spawn_particles(layer: Control, rarity: String) -> Array:
	var out: Array = []
	if AppSettings.reduce_motion:
		return out
	var count := mini(PrizeRarity.particles(rarity), 120)
	var center := get_viewport_rect().size * 0.5
	var tint := PrizeRarity.color(rarity)
	for i in range(count):
		var particle := ColorRect.new()
		var size := _rng_range(6.0, 14.0)
		particle.color = tint if i % 3 != 0 else UI.GOLD_LIGHT
		particle.custom_minimum_size = Vector2(size, size)
		particle.size = Vector2(size, size)
		particle.position = center + Vector2(_rng_range(-40.0, 40.0), _rng_range(-20.0, 20.0))
		particle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		particle.z_index = 2
		layer.add_child(particle)
		out.append(particle)
	return out


func _play_reveal_audio(rarity: String) -> void:
	var tier := PrizeRarity.index(rarity) + 1
	AudioManager.play_combo(tier, tier)
	if PrizeRarity.is_at_least(rarity, "legendary"):
		AudioManager.play_jackpot()
	elif PrizeRarity.is_at_least(rarity, "rare"):
		AudioManager.play_coin_burst(6)


func _show_summary(results: Array) -> void:
	var modal := UI.show_modal(self, 880)
	var content: VBoxContainer = modal["content"]
	UI.modal_title(content, "%d BOXES UNLOCKED" % results.size())
	var best_rarity := "common"
	for result in results:
		var rarity := str(result.get("rarity", "common"))
		if PrizeRarity.index(rarity) > PrizeRarity.index(best_rarity):
			best_rarity = rarity
	content.add_child(UI.rarity_badge(best_rarity))
	var body := ""
	for result in results:
		var rarity := str(result.get("rarity", "common"))
		var suffix := " (duplicate +%s)" % UI.format_number(int(result.get("refund", 0))) if bool(result.get("duplicate", false)) else ""
		body += "%s — %s%s\n" % [PrizeRarity.label(rarity), str(result.get("name", "Prize")), suffix]
	content.add_child(UI.modal_body(content, body))
	content.add_child(UI.label("%d %s remaining" % [PrizeManager.keys(), "key" if PrizeManager.keys() == 1 else "keys"], "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER))
	var row := UI.modal_buttons(content)
	UI.modal_button(row, "Open Vault", true, func() -> void:
		UI.close_modal(modal)
		SceneRouter.goto_vault()
	)
	UI.modal_button(row, "Unlock More", false, func() -> void: UI.close_modal(modal))


func _show_odds() -> void:
	var modal := UI.show_modal(self, 820)
	var content: VBoxContainer = modal["content"]
	UI.modal_title(content, "Prize Box Odds")
	UI.modal_body(content, "Each key costs %s earned J-coins and unlocks one locked box. No real money or purchases." % UI.format_number(PrizeCatalog.KEY_PRICE))
	UI.modal_body(content, PrizeRarity.odds_text())
	UI.modal_body(content, "Guaranteed Rare+ every %d boxes · Epic+ every %d · Legendary every %d." % [
		PrizeManager.PITY_RARE, PrizeManager.PITY_EPIC, PrizeManager.PITY_LEGENDARY,
	])
	UI.modal_body(content, "Already-owned prizes refund J-coins instead of duplicating.")
	var row := UI.modal_buttons(content)
	UI.modal_button(row, "Close", true, func() -> void: UI.close_modal(modal))


func _rng_range(from: float, to: float) -> float:
	return randf_range(from, to)


func _on_coins_changed(total: int) -> void:
	if coin_label != null:
		coin_label.text = UI.format_number(total)


func _on_keys_changed(count: int) -> void:
	if key_label != null:
		key_label.text = "%d %s in inventory" % [count, "key" if count == 1 else "keys"]


func _on_free_boxes_changed(count: int) -> void:
	if free_label != null:
		free_label.text = "%d complimentary %s" % [count, "key" if count == 1 else "keys"]
