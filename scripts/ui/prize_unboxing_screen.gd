extends Control

const KEY_ICON := "res://assets/ui/icon_key.svg"
const SHADER_DIR := "res://scenes/ui/shaders/"

var coin_label: Label
var key_label: Label
var tier_label: Label
var unlock_button: Button
var buy_button: Button

var _background: TextureRect
var _key_header: Control
var _stage_area: CenterContainer
var _box_holder: Control
var _carousel: Control
var _box_root: Control
var _box_lid: Control
var _box_glow: ColorRect
var _box_border: StyleBoxFlat
var _box_badge: PanelContainer
var _box_badge_label: Label
var _glow_material: ShaderMaterial = null
var _key_sprite: TextureRect
var _sparkles: Array = []
var _spark_tweens: Array = []
var _stage_layer: Control = null
var _opening_tween: Tween = null

var _busy := false
var _spinning := true
var _spin_angle := 0.0
var _spin_speed := 0.28
var _box_rarity := "common"
var _opening_box_tier := ""
var _flight_start := Vector2.ZERO
var _flight_mid := Vector2.ZERO
var _flight_end := Vector2.ZERO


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

	_key_header = _make_key_counter()
	col.add_child(_key_header)

	tier_label = UI.label("", "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER, true)
	col.add_child(tier_label)

	_stage_area = CenterContainer.new()
	_stage_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_area.custom_minimum_size = Vector2(0, 560)
	col.add_child(_stage_area)
	_stage_area.add_child(_make_box_graphic())

	var unlock_row := UI.hbox(16, BoxContainer.ALIGNMENT_CENTER)
	col.add_child(unlock_row)
	unlock_button = UI.button("Unlock Box", KEY_ICON, "PrimaryButton", 96)
	unlock_button.custom_minimum_size = Vector2(350, 96)
	unlock_button.pressed.connect(_unlock_box)
	unlock_row.add_child(unlock_button)

	var buy_row := UI.hbox(16, BoxContainer.ALIGNMENT_CENTER)
	col.add_child(buy_row)
	buy_button = UI.button("Buy 1 Key", "res://assets/ui/icon_coin.svg", "SecondaryButton", 86)
	buy_button.custom_minimum_size = Vector2(350, 86)
	buy_button.pressed.connect(_buy_key)
	buy_row.add_child(buy_button)

	col.add_child(UI.label("Clear or replay an arrangement to earn a key and a prize box.", "MutedLabel", HORIZONTAL_ALIGNMENT_CENTER, true))

	var odds := UI.button("View Odds", "res://assets/ui/icon_help.svg", "GhostButton", 72)
	odds.custom_minimum_size.x = 250
	odds.pressed.connect(_show_odds)
	col.add_child(odds)

	Economy.coins_changed.connect(_on_coins_changed)
	PrizeManager.keys_changed.connect(_on_keys_changed)
	PrizeManager.boxes_changed.connect(_refresh_box)
	_on_coins_changed(Economy.coins())
	_refresh_box()
	AudioManager.play_music()


func _process(delta: float) -> void:
	if not _spinning or AppSettings.reduce_motion:
		return
	_spin_angle += delta * _spin_speed
	if _carousel != null:
		_carousel.rotation = _spin_angle
	if _box_root != null:
		_box_root.position = Vector2(140, 130) + Vector2(0.0, sin(_spin_angle * 2.4) * 7.0)
		_box_root.rotation = sin(_spin_angle * 1.6) * 0.035


func _make_key_counter() -> Control:
	var holder := CenterContainer.new()
	holder.custom_minimum_size = Vector2(0, 138)
	var row := UI.hbox(20, BoxContainer.ALIGNMENT_CENTER)
	holder.add_child(row)
	row.add_child(UI.icon(KEY_ICON, 104))
	key_label = UI.label("x 0", "KeyCountLabel", HORIZONTAL_ALIGNMENT_LEFT)
	row.add_child(key_label)
	return holder


func _make_box_graphic() -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(620, 560)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box_holder = holder

	_box_glow = _glow_rect()
	_box_glow.anchor_left = 0.5
	_box_glow.anchor_top = 0.5
	_box_glow.anchor_right = 0.5
	_box_glow.anchor_bottom = 0.5
	_box_glow.offset_left = -290.0
	_box_glow.offset_top = -300.0
	_box_glow.offset_right = 290.0
	_box_glow.offset_bottom = 280.0
	holder.add_child(_box_glow)

	_carousel = Control.new()
	_carousel.custom_minimum_size = Vector2(520, 520)
	_carousel.position = Vector2(50, 20)
	_carousel.pivot_offset = Vector2(260, 260)
	_carousel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_carousel)

	var disc := UI.panel("VaultPanel")
	disc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box_border = UI.style(Color(0.06, 0.04, 0.08, 0.94), 250, UI.GOLD, 4, Color(0, 0, 0, 0.5), 18, Vector2(0, 8))
	disc.add_theme_stylebox_override("panel", _box_border)
	_carousel.add_child(disc)

	var inner_ring := PanelContainer.new()
	inner_ring.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	inner_ring.offset_left = -210.0
	inner_ring.offset_top = -210.0
	inner_ring.offset_right = 210.0
	inner_ring.offset_bottom = 210.0
	inner_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_ring.add_theme_stylebox_override("panel", UI.style(Color(1, 1, 1, 0.04), 210, Color(1, 1, 1, 0.22), 2))
	_carousel.add_child(inner_ring)

	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var pip := ColorRect.new()
		pip.color = UI.GOLD_LIGHT
		pip.size = Vector2(12, 12)
		pip.position = Vector2(260, 260) + Vector2(cos(angle), sin(angle)) * 232.0 - Vector2(6, 6)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_carousel.add_child(pip)

	_box_root = Control.new()
	_box_root.custom_minimum_size = Vector2(340, 300)
	_box_root.position = Vector2(140, 130)
	_box_root.pivot_offset = Vector2(170, 150)
	_box_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_box_root)

	var box := UI.panel("VaultPanel")
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box_root.add_child(box)

	var ribbon_v := ColorRect.new()
	ribbon_v.color = UI.DANGER
	ribbon_v.anchor_left = 0.46
	ribbon_v.anchor_right = 0.54
	ribbon_v.anchor_top = 0.0
	ribbon_v.anchor_bottom = 1.0
	ribbon_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(ribbon_v)

	var ribbon_h := ColorRect.new()
	ribbon_h.color = UI.DANGER
	ribbon_h.anchor_left = 0.0
	ribbon_h.anchor_right = 1.0
	ribbon_h.anchor_top = 0.44
	ribbon_h.anchor_bottom = 0.52
	ribbon_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(ribbon_h)

	_box_lid = Control.new()
	_box_lid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box_lid.pivot_offset = Vector2(170, 30)
	_box_lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_box_lid)

	var lid_trim := ColorRect.new()
	lid_trim.color = UI.GOLD_LIGHT
	lid_trim.anchor_left = 0.0
	lid_trim.anchor_right = 1.0
	lid_trim.anchor_bottom = 0.08
	lid_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box_lid.add_child(lid_trim)

	var content := UI.vbox(8, BoxContainer.ALIGNMENT_CENTER)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box_lid.add_child(content)
	content.add_child(UI.icon("res://assets/ui/icon_lock.svg", 72))
	content.add_child(UI.label("LOCKED", "VaultTitleLabel", HORIZONTAL_ALIGNMENT_CENTER))

	var keyhole := PanelContainer.new()
	keyhole.add_theme_stylebox_override("panel", UI.style(UI.INK, 28, UI.GOLD_LIGHT, 3))
	keyhole.custom_minimum_size = Vector2(56, 56)
	keyhole.anchor_left = 0.5
	keyhole.anchor_top = 0.5
	keyhole.anchor_right = 0.5
	keyhole.anchor_bottom = 0.5
	keyhole.offset_left = -28.0
	keyhole.offset_top = -6.0
	keyhole.offset_right = 28.0
	keyhole.offset_bottom = 50.0
	keyhole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(keyhole)
	keyhole.add_child(UI.icon(KEY_ICON, 34))

	_box_badge = UI.panel("PillPanel")
	_box_badge.anchor_left = 0.06
	_box_badge.anchor_right = 0.94
	_box_badge.anchor_top = 1.0
	_box_badge.anchor_bottom = 1.0
	_box_badge.offset_top = -68.0
	_box_badge.offset_bottom = -16.0
	_box_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box_root.add_child(_box_badge)
	_box_badge_label = UI.label(PrizeRarity.box_label(_box_rarity), UI.rarity_variation(_box_rarity), HORIZONTAL_ALIGNMENT_CENTER)
	_box_badge.add_child(_box_badge_label)

	return holder


func _glow_rect() -> ColorRect:
	var glow := ColorRect.new()
	glow.color = Color(0.02, 0.01, 0.04, 0.32)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := SHADER_DIR + "vault_glow.gdshader"
	if ResourceLoader.exists(path):
		var shader: Variant = load(path)
		if shader is Shader:
			var material := ShaderMaterial.new()
			material.shader = shader
			_glow_material = material
			glow.material = material
	return glow


func _refresh_box() -> void:
	# While a box is opening, keep the graphic on the tier being opened rather
	# than switching to the next queued box when consume_box() emits boxes_changed.
	var tier := _opening_box_tier if not _opening_box_tier.is_empty() else PrizeManager.next_box_tier()
	_box_rarity = PrizeRarity.normalize_box(tier)
	var tint := PrizeRarity.box_color(_box_rarity)
	_box_border.border_color = Color(tint.r, tint.g, tint.b, 0.85)
	if _box_badge != null and _box_badge_label != null:
		_box_badge.add_theme_stylebox_override("panel", UI.style(Color(0.02, 0.01, 0.04, 0.94), 14, tint, 2))
		_box_badge_label.text = PrizeRarity.box_label(_box_rarity)
		_box_badge_label.theme_type_variation = UI.rarity_variation(_box_rarity)
	if _glow_material != null:
		_glow_material.set_shader_parameter("tint", tint)
		_glow_material.set_shader_parameter("intensity", (0.45 if AppSettings.reduce_motion else 0.85) * PrizeRarity.box_glow(_box_rarity))
		_glow_material.set_shader_parameter("speed", 0.0 if AppSettings.reduce_motion else 0.9)
	if _box_root != null:
		_box_root.scale = Vector2.ONE
		_box_root.modulate = Color.WHITE
		_box_root.position = Vector2(140, 130)
		_box_root.rotation = 0.0
	if _box_lid != null:
		_box_lid.modulate = Color.WHITE
		_box_lid.position = Vector2.ZERO
		_box_lid.rotation = 0.0
	if _box_glow != null:
		_box_glow.modulate = Color.WHITE
	if _key_sprite != null:
		_key_sprite.queue_free()
		_key_sprite = null
	_clear_sparkles()
	_on_keys_changed(PrizeManager.keys())
	if tier_label != null:
		if PrizeManager.keys() > 0:
			tier_label.text = "%s · READY TO OPEN" % PrizeRarity.box_label(_box_rarity)
		else:
			tier_label.text = "NO KEYS · CLEAR AN ARRANGEMENT TO EARN ONE"
	if unlock_button != null:
		unlock_button.disabled = _busy or PrizeManager.keys() == 0
	if buy_button != null:
		buy_button.disabled = _busy


func _buy_key() -> void:
	if _busy:
		return
	if PrizeManager.buy_keys(1):
		AudioManager.play_sfx("coin")
		UI.toast(self, "1 key purchased · %s ready." % PrizeRarity.box_label(PrizeManager.next_box_tier()))
	else:
		AudioManager.play_sfx("invalid")
		var missing := maxi(0, PrizeCatalog.KEY_PRICE - Economy.coins())
		UI.toast(self, "Need %s more J-coins." % UI.format_number(missing))


func _unlock_box() -> void:
	if _busy:
		return
	if PrizeManager.keys() <= 0:
		AudioManager.play_sfx("invalid")
		UI.toast(self, "Complete an arrangement to earn a key, or buy one.")
		return

	_busy = true
	unlock_button.disabled = true
	buy_button.disabled = true
	_opening_box_tier = PrizeManager.next_box_tier()
	var result := PrizeManager.open_box()
	if result.is_empty():
		_opening_box_tier = ""
		_busy = false
		_refresh_box()
		AudioManager.play_sfx("invalid")
		UI.toast(self, "No key was accepted.")
		return

	await _play_opening(result)


func _play_opening(result: Dictionary) -> void:
	var rarity := PrizeRarity.normalize(str(result.get("rarity", "common")))
	if AppSettings.reduce_motion:
		_play_reveal_audio(rarity)
		_spawn_stage(result)
		await get_tree().process_frame
		return

	_spinning = true
	_spin_speed = 3.2
	AudioManager.play_sfx("select")
	AudioManager.haptic(18)

	_key_sprite = UI.icon(KEY_ICON, 92)
	_key_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key_sprite.z_index = 4
	_box_holder.add_child(_key_sprite)
	var header_center: Vector2 = _key_header.get_global_transform() * Vector2(_key_header.size.x * 0.5, _key_header.size.y * 0.5)
	_flight_start = _box_holder.get_global_transform().affine_inverse() * header_center
	_flight_end = _box_root.position + Vector2(170, 172)
	_flight_mid = Vector2(lerpf(_flight_start.x, _flight_end.x, 0.42) - 90.0, minf(_flight_start.y, _flight_end.y) + 30.0)
	_key_sprite.position = _flight_start
	_key_sprite.rotation = -0.55
	_key_sprite.scale = Vector2(1.15, 1.15)
	_spawn_flight_sparkles()

	var skip := _make_skip_button()
	var t := create_tween()
	_opening_tween = t
	t.set_parallel(true)
	t.tween_method(_update_key_flight, 0.0, 1.0, 0.76).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_key_sprite, "rotation", 0.42, 0.76).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_key_sprite, "scale", Vector2(0.54, 0.54), 0.76).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_box_root, "scale", Vector2(1.12, 1.12), 0.52).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_box_glow, "modulate", Color(1.35, 1.25, 1.0, 1.0), 0.6)
	t.chain()
	t.set_parallel(true)
	t.tween_callback(_on_key_inserted.bind(rarity))
	t.tween_interval(0.52)
	t.chain()
	t.set_parallel(true)
	t.tween_property(_box_lid, "position:y", -120.0, 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_box_lid, "rotation", -0.24, 0.44)
	t.tween_property(_box_lid, "modulate:a", 0.0, 0.40)
	t.tween_property(_box_root, "scale", Vector2(1.42, 1.42), 0.44).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(_box_root, "modulate:a", 0.0, 0.44)
	t.tween_property(_box_glow, "modulate:a", 0.0, 0.5)
	t.chain()
	await t.finished
	_opening_tween = null
	if _key_sprite != null and is_instance_valid(_key_sprite):
		_key_sprite.queue_free()
		_key_sprite = null
	_clear_sparkles()
	if skip != null and is_instance_valid(skip):
		skip.queue_free()
	_spawn_stage(result)


func _make_skip_button() -> Button:
	var skip := UI.button("Skip", "", "GhostButton", 58)
	skip.custom_minimum_size = Vector2(160, 58)
	skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.offset_left = -180
	skip.offset_top = -80
	skip.offset_right = -20
	skip.offset_bottom = -20
	skip.z_index = 10
	skip.pressed.connect(func() -> void:
		if _opening_tween != null and _opening_tween.is_running():
			# Godot 4.8 has no Tween.finish(); a large speed scale completes
			# the tween on the next frame and emits "finished" for _play_opening.
			_opening_tween.set_speed_scale(1000.0)
	)
	_box_holder.add_child(skip)
	return skip


func _update_key_flight(t: float) -> void:
	if _key_sprite == null or not is_instance_valid(_key_sprite):
		return
	var a := _flight_start.lerp(_flight_mid, t)
	var b := _flight_mid.lerp(_flight_end, t)
	_key_sprite.position = a.lerp(b, t)


func _spawn_flight_sparkles() -> void:
	var tint := UI.GOLD_LIGHT
	for i in range(8):
		var spark := ColorRect.new()
		var size := randf_range(6.0, 12.0)
		spark.color = tint
		spark.size = Vector2(size, size)
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spark.z_index = 3
		_box_holder.add_child(spark)
		_sparkles.append(spark)
		var delay := 0.06 * float(i)
		var st := _box_holder.create_tween()
		_spark_tweens.append(st)
		st.set_parallel(true)
		st.tween_method(_spark_follow.bind(spark, delay), 0.0, 1.0, 0.76)
		st.tween_property(spark, "modulate:a", 0.0, 0.32).set_delay(delay + 0.35)
		st.chain().tween_callback(spark.queue_free)


func _spark_follow(t: float, spark: ColorRect, delay: float) -> void:
	if not is_instance_valid(spark):
		return
	var u := clampf(t - delay / 0.76, 0.0, 1.0)
	var a := _flight_start.lerp(_flight_mid, u)
	var b := _flight_mid.lerp(_flight_end, u)
	spark.position = a.lerp(b, u) + Vector2(randf_range(-14.0, 14.0), randf_range(-14.0, 14.0))


func _on_key_inserted(rarity: String) -> void:
	AudioManager.play_sfx("click", 1.25)
	AudioManager.play_sfx("coin", 0.85, 0.7)
	AudioManager.haptic(45)

	var flash := ColorRect.new()
	flash.color = Color(1.0, 0.93, 0.7, 0.0)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.z_index = 6
	_box_root.add_child(flash)
	var ft := flash.create_tween()
	ft.tween_property(flash, "color:a", 0.72 if not AppSettings.reduce_flashing else 0.24, 0.09)
	ft.tween_property(flash, "color:a", 0.0, 0.3)
	ft.chain().tween_callback(flash.queue_free)

	var shake := _box_root.create_tween()
	shake.tween_property(_box_root, "position:x", _box_root.position.x + 10.0, 0.05)
	shake.tween_property(_box_root, "position:x", _box_root.position.x - 8.0, 0.06)
	shake.tween_property(_box_root, "position:x", _box_root.position.x, 0.06)

	if _key_sprite != null and is_instance_valid(_key_sprite):
		var kt := _key_sprite.create_tween()
		kt.set_parallel(true)
		kt.tween_property(_key_sprite, "modulate:a", 0.0, 0.3)
		kt.tween_property(_key_sprite, "scale", Vector2(1.45, 1.45), 0.3)
	_spawn_burst(rarity, 22, _flight_end)


func _clear_sparkles() -> void:
	for st in _spark_tweens:
		if st is Tween and (st as Tween).is_valid():
			(st as Tween).kill()
	_spark_tweens.clear()
	for spark in _sparkles:
		if is_instance_valid(spark):
			spark.queue_free()
	_sparkles.clear()


func _spawn_burst(rarity: String, count: int, center: Vector2) -> void:
	_spawn_particles(_box_holder, rarity, count, center)


func _spawn_particles(layer: Control, rarity: String, count: int = -1, origin: Vector2 = Vector2.ZERO) -> Array:
	var out: Array = []
	if AppSettings.reduce_motion:
		return out
	var total := mini(PrizeRarity.particles(rarity) if count < 0 else count, 120)
	var area := layer.size if layer.size.x > 10.0 else get_viewport_rect().size
	var center := origin if origin != Vector2.ZERO else area * 0.5
	var tint := PrizeRarity.color(rarity)
	for i in range(total):
		var particle := ColorRect.new()
		var psize := randf_range(6.0, 15.0)
		particle.color = tint if i % 3 != 0 else UI.GOLD_LIGHT
		particle.size = Vector2(psize, psize)
		particle.position = center + Vector2(randf_range(-24.0, 24.0), randf_range(-24.0, 24.0))
		particle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		particle.z_index = 5
		layer.add_child(particle)
		out.append(particle)
		var target := particle.position + Vector2(randf_range(-320.0, 320.0), randf_range(-360.0, 140.0))
		var duration := randf_range(0.55, 1.1)
		var pt := layer.create_tween()
		pt.set_parallel(true)
		pt.tween_property(particle, "position", target, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		pt.tween_property(particle, "modulate:a", 0.0, duration)
		pt.chain().tween_callback(particle.queue_free)
	return out


func _spawn_stage(result: Dictionary) -> void:
	var rarity := PrizeRarity.normalize(str(result.get("rarity", "common")))
	var box_tier := PrizeRarity.normalize_box(str(result.get("box_tier", _box_rarity)))
	var tint := PrizeRarity.color(rarity)
	var reduced := AppSettings.reduce_motion
	var no_flash := AppSettings.reduce_flashing or reduced

	# Clear lingering toasts so they cannot overlap the reveal header.
	for child in get_children():
		if child is Control and (child as Control).z_index == UI.OVERLAY_Z and child != _stage_layer:
			child.queue_free()

	var layer := Control.new()
	layer.name = "PrizeStage"
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.z_index = UI.OVERLAY_Z
	add_child(layer)
	_stage_layer = layer

	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.008, 0.03, 0.98)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)

	var aura := _shader_rect(SHADER_DIR + "rarity_aura.gdshader", {
		"aura_color": tint,
		"intensity": (0.35 if no_flash else 1.2) * PrizeRarity.glow(rarity),
		"speed": 0.0 if no_flash else 2.0,
		"pulse": 0.0 if no_flash else 1.0,
	}, 0.45)
	aura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(aura)

	var rays := _shader_rect(SHADER_DIR + "god_rays.gdshader", {
		"color": Color(tint.r, tint.g, tint.b, 0.9),
		"intensity": 0.0 if no_flash else 0.9 * PrizeRarity.glow(rarity),
	})
	rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rays)

	var shine := _shader_rect(SHADER_DIR + "radial_shine.gdshader", {
		"color": Color(tint.r, tint.g, tint.b, 0.9),
		"intensity": 0.0 if no_flash else 0.75 + 0.35 * PrizeRarity.glow(rarity),
		"rotation_speed": 0.0 if reduced else 1.2,
	})
	shine.anchor_left = 0.04
	shine.anchor_right = 0.96
	shine.anchor_top = 0.16
	shine.anchor_bottom = 0.82
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shine)

	var sparkle := _shader_rect(SHADER_DIR + "sparkling_star.gdshader", {
		"color": Color(1.0, 0.95, 0.78, 1.0),
		"intensity": 0.0 if no_flash else 0.75 + 0.25 * PrizeRarity.glow(rarity),
		"rotate_speed": 0.0 if reduced else 0.6,
	})
	sparkle.anchor_left = 0.10
	sparkle.anchor_right = 0.90
	sparkle.anchor_top = 0.20
	sparkle.anchor_bottom = 0.78
	sparkle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(sparkle)

	var foil := _shader_rect(SHADER_DIR + "prize_foil.gdshader", {
		"foil": tint,
		"intensity": 0.25 if no_flash else 0.9,
		"progress": -0.2,
	}, 0.85)
	foil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	foil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(foil)

	var viewport_size := get_viewport_rect().size
	var view_h := viewport_size.y if viewport_size.y > 10.0 else 1920.0
	var insets := UI.safe_insets(self)
	var compact := view_h < 1100.0
	var preview_h := clampf(view_h * 0.28, 200.0, 350.0)

	var content := VBoxContainer.new()
	content.name = "StageContent"
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.add_theme_constant_override("separation", 14)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(content)

	var top_pad := Control.new()
	top_pad.custom_minimum_size = Vector2(0, (92.0 if not compact else 56.0) + insets.y)
	top_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(top_pad)

	var header := VBoxContainer.new()
	header.name = "StageHeader"
	header.add_theme_constant_override("separation", 10)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(header)

	var badge_row := CenterContainer.new()
	badge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_row.add_child(UI.rarity_badge(rarity))
	header.add_child(badge_row)

	var upgrade_kind := str(result.get("upgrade_kind", ""))
	var heading_text := "PRIZE UNLOCKED"
	if bool(result.get("duplicate", false)):
		heading_text = "DUPLICATE PRIZE"
	elif not upgrade_kind.is_empty():
		heading_text = "HELPER UPGRADE"
	var heading := UI.label(heading_text, "JackpotLabel", HORIZONTAL_ALIGNMENT_CENTER, true)
	if PrizeRarity.is_at_least(rarity, "epic"):
		UI.apply_jackpot_shader(heading, 3.5)
	header.add_child(heading)

	header.add_child(UI.label("%s · %s ITEM" % [PrizeRarity.box_label(box_tier), PrizeRarity.label(rarity)], "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER, true))

	var header_gap := Control.new()
	header_gap.custom_minimum_size = Vector2(0, 18.0)
	header_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(header_gap)

	var preview := CenterContainer.new()
	preview.name = "StagePreview"
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.custom_minimum_size = Vector2(0, preview_h)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := UI.panel("VaultPanel")
	frame.add_theme_stylebox_override("panel", UI.style(Color(0.03, 0.02, 0.05, 0.86), 22, tint, 3, Color(0, 0, 0, 0.5), 16, Vector2(0, 8)))
	frame.add_child(UI.prize_preview(result, clampf(preview_h - 10.0, 190.0, 340.0)))
	preview.add_child(frame)
	content.add_child(preview)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 8)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(info)
	info.add_child(UI.label(str(result.get("name", "Prize")), "PrizeNameLabel", HORIZONTAL_ALIGNMENT_CENTER, true))
	info.add_child(UI.label(str(result.get("description", "")), "MutedLabel", HORIZONTAL_ALIGNMENT_CENTER, true))

	if bool(result.get("duplicate", false)):
		info.add_child(UI.label("Already in your vault · +%s J-coins consolation" % UI.format_number(int(result.get("refund", 0))), "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER, true))
	elif not upgrade_kind.is_empty():
		var amount := int(result.get("upgrade_amount", 1))
		var total := int(result.get("upgrade_total", amount))
		info.add_child(UI.label("+%d %s per level · Total +%d" % [amount, upgrade_kind.capitalize(), total], "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER, true))
	else:
		info.add_child(UI.label("Added to your vault", "GoldLabel", HORIZONTAL_ALIGNMENT_CENTER))

	var remaining := int(result.get("keys_remaining", PrizeManager.keys()))
	info.add_child(UI.label("%d %s remaining" % [remaining, "key" if remaining == 1 else "keys"], "TinyLabel", HORIZONTAL_ALIGNMENT_CENTER))

	var closer := VBoxContainer.new()
	closer.alignment = BoxContainer.ALIGNMENT_END
	closer.add_theme_constant_override("separation", 0)
	closer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	closer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(closer)
	var button_row := UI.hbox(0, BoxContainer.ALIGNMENT_CENTER)
	closer.add_child(button_row)
	var close_button := UI.button("", "res://assets/ui/icon_close.svg", "SecodaryButton", 120)
	close_button.name = "CloseButton"
	close_button.custom_minimum_size = Vector2(120, 120)
	close_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_button.add_theme_constant_override("icon_max_width", 96)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := close_button.get_theme_stylebox(state)
		if sb is StyleBoxFlat:
			var padded := (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
			padded.content_margin_left = 8
			padded.content_margin_top = 8
			padded.content_margin_right = 8
			padded.content_margin_bottom = 8
			close_button.add_theme_stylebox_override(state, padded)
	close_button.tooltip_text = "Close"
	close_button.pressed.connect(_dismiss_stage)
	button_row.add_child(close_button)

	var bottom_pad := Control.new()
	bottom_pad.custom_minimum_size = Vector2(0, (34.0 if not compact else 20.0) + insets.w)
	bottom_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(bottom_pad)

	_play_reveal_audio(rarity)
	if not reduced:
		_spawn_particles(layer, rarity)
		var st := layer.create_tween()
		st.set_parallel(true)
		st.tween_property(content, "modulate:a", 1.0, 0.30)
		if foil.material != null:
			st.tween_property(foil.material, "shader_parameter/progress", 1.2, 0.46)
		content.modulate.a = 0.0
	else:
		aura.modulate.a = 0.4


func _shader_rect(path: String, params: Dictionary, base_alpha: float = 0.0) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = Color(0, 0, 0, base_alpha)
	if ResourceLoader.exists(path):
		var shader: Variant = load(path)
		if shader is Shader:
			var material := ShaderMaterial.new()
			material.shader = shader
			for key in params.keys():
				material.set_shader_parameter(key, params[key])
			if path.ends_with("radial_shine.gdshader"):
				material.set_shader_parameter("NOISE", load("res://assets/shaders/fire/fbm_noise.png"))
				material.set_shader_parameter("NOISE2", load("res://assets/shaders/fire/mask.png"))
			rect.material = material
	return rect


func _dismiss_stage() -> void:
	var layer := _stage_layer
	_stage_layer = null
	if layer != null and is_instance_valid(layer):
		var t := layer.create_tween()
		t.tween_property(layer, "modulate:a", 0.0, 0.16)
		t.chain().tween_callback(layer.queue_free)
	_opening_box_tier = ""
	_busy = false
	_spinning = true
	_spin_speed = 0.28
	_refresh_box()


func _play_reveal_audio(rarity: String) -> void:
	var tier := PrizeRarity.index(rarity) + 1
	AudioManager.play_combo(tier, tier)
	if PrizeRarity.is_at_least(rarity, "legendary"):
		AudioManager.play_jackpot()
	elif PrizeRarity.is_at_least(rarity, "rare"):
		AudioManager.play_coin_burst(6)


func _show_odds() -> void:
	var modal := UI.show_modal(self, 860)
	var content: VBoxContainer = modal["content"]
	UI.modal_title(content, "Prize Box Odds")
	UI.modal_body(content, "Clear or replay arrangements to earn keys and prize boxes. You can also buy one key for %s J-coins; its box tier follows your highest cleared arrangement." % UI.format_number(PrizeCatalog.KEY_PRICE))
	UI.modal_body(content, "BOX TIERS\nCOMMON — standard loot odds\nRARE — guarantees Rare+ item\nEPIC — guarantees Epic+ item\nLEGENDARY — guarantees a random Legendary item")
	UI.modal_body(content, "Harder arrangements roll better box tiers. Guaranteed Rare+ box every %d, Epic+ every %d, Legendary every %d." % [
		PrizeManager.BOX_PITY_RARE, PrizeManager.BOX_PITY_EPIC, PrizeManager.BOX_PITY_LEGENDARY,
	])
	UI.modal_body(content, "ITEM ODDS\n" + PrizeRarity.odds_text())
	UI.modal_body(content, "Guaranteed Rare+ item every %d boxes · Epic+ every %d · Legendary every %d." % [
		PrizeManager.PITY_RARE, PrizeManager.PITY_EPIC, PrizeManager.PITY_LEGENDARY,
	])
	UI.modal_body(content, "Already-owned cosmetic prizes refund J-coins instead of duplicating. Helper upgrades stack permanently and add extra Hint, Shuffle, or Undo uses every level.")
	var row := UI.modal_buttons(content)
	UI.modal_button(row, "Close", true, func() -> void: UI.close_modal(modal))


func _on_coins_changed(total: int) -> void:
	if coin_label != null:
		coin_label.text = UI.format_number(total)


func _on_keys_changed(count: int) -> void:
	if key_label != null:
		key_label.text = "x %s" % UI.format_number(count)
