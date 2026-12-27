class_name Celebration
extends Control

const CELEBRATION_Z := 3500
const BANNER_HEIGHT := 104.0

var _fever_rect: ColorRect
var _fever_tween: Tween
var _banner_stack: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = CELEBRATION_Z


func celebrate(result: Dictionary, global_center: Vector2, board: Control) -> void:
	var center := get_global_transform().affine_inverse() * global_center
	var ids: Array = result.get("combos", [])
	var jackpot := int(result.get("jackpot", 0))
	var fever_started := bool(result.get("fever_started", false))
	var golden := int(result.get("golden_count", 0))
	var scatter := int(result.get("scatter_count", 0))
	var coins := int(result.get("combo_coins", 0))

	var defs: Array = []
	for id in ids:
		var def := ComboDefs.get_def(str(id))
		if not def.is_empty():
			defs.append(def)
	defs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("tier", 0)) > int(b.get("tier", 0))
	)

	var offset := -30.0
	var shown := 0
	for def in defs:
		if shown >= 8:
			break
		var id := str(def.get("id", ""))
		_banner(str(def.get("name", "")), ComboDefs.color(id), center + Vector2(0, offset), int(def.get("tier", 1)))
		offset -= 64.0
		shown += 1

	if defs.size() > shown:
		_float_text("+%d COMBO" % (defs.size() - shown), UI.GOLD_LIGHT, center + Vector2(0, offset), 26)

	var flash_color := UI.GOLD_LIGHT
	if not defs.is_empty():
		flash_color = ComboDefs.color(str(defs[0].get("id", "")))
		if flash_color == Color.WHITE:
			flash_color = ComboDefs.tier_color(int(defs[0].get("tier", 1)))
		flash_color = flash_color.lerp(UI.GOLD_LIGHT, 0.18)
	if golden > 0:
		flash_color = UI.GOLD_LIGHT
	elif scatter > 0:
		flash_color = Color("#3d7bff")

	var bonus_points := int(result.get("combo_points", 0))
	var chain := int(result.get("chain", 0))
	var top_id := str(defs[0].get("id", "")) if not defs.is_empty() else ""
	var top_tier := int(defs[0].get("tier", 1)) if not defs.is_empty() else 0
	var scatter_bonus := "scatter_bonus" in ids
	var power := clampf(0.28 + float(bonus_points) / 2100.0 + float(top_tier) * 0.1 + float(jackpot) / 5000.0, 0.3, 1.6)
	var really_big := jackpot > 0 or scatter_bonus or top_tier >= 4 or chain >= 10 or bonus_points >= 2600
	_spawn_runes(defs, center, power)
	if really_big:
		var tint := ComboDefs.color(top_id) if not top_id.is_empty() else UI.GOLD_LIGHT
		if tint == Color.WHITE:
			tint = ComboDefs.tier_color(top_tier)
		_open_black_hole(board, power, tint)
	if jackpot > 0:
		_inferno(power + 0.3, "inferno")
	elif scatter_bonus:
		_inferno(maxf(1.1, power + 0.2), "inferno")
		if not fever_started:
			shake_board(board)
	elif scatter > 0:
		var lantern_power := maxf(0.45, power)
		_spawn_border_fire(lantern_power, "lantern", 1.1 + lantern_power * 0.5, 0 if center.x < _area_size().x * 0.5 else 1, center.y)
	elif not defs.is_empty():
		var palette := _palette_for(top_id)
		var duration := 0.9 + power * 0.6
		_spawn_border_fire(power, palette, duration, 0, center.y)
		_spawn_border_fire(power, palette, duration, 1, center.y)
		if top_tier >= 4:
			_spawn_border_fire(power, palette, duration, 2, center.x)

	if jackpot > 0:
		_jackpot(jackpot, center, board)
	elif fever_started:
		_banner("FEVER!", UI.DANGER, center + Vector2(0, offset - 6.0), 4)
		flash(UI.DANGER, 0.32, 0.35)
		shake_board(board)
	else:
		flash(flash_color, 0.10 + 0.04 * mini(3, shown), 0.26)
		if not defs.is_empty() and int(defs[0].get("tier", 1)) >= 3:
			shake_board(board)

	if jackpot <= 0:
		if coins > 0:
			var burst := clampi(5 + shown * 4 + golden * 3 + scatter * 4, 5, 26)
			_coin_burst(center, burst, coins)
			_float_text("+%s" % UI.format_number(coins), Color("#ffd75e"), center + Vector2(0, 48.0), 34)
		elif golden > 0 or scatter > 0:
			_coin_burst(center, 8 + golden * 3 + scatter * 4, 0)


func flash(color: Color, strength: float = 0.28, duration: float = 0.3) -> void:
	if AppSettings.reduce_motion:
		return
	var rect := ColorRect.new()
	var alpha := strength * (0.4 if AppSettings.reduce_flashing else 1.0)
	rect.color = Color(color.r, color.g, color.b, 0.0)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	var tween := rect.create_tween()
	tween.tween_property(rect, "color:a", alpha, duration * 0.28)
	tween.tween_property(rect, "color:a", 0.0, duration * 0.72)
	tween.tween_callback(rect.queue_free)


func set_fever(on: bool) -> void:
	if on:
		if _fever_rect != null and is_instance_valid(_fever_rect):
			return
		_fever_rect = ColorRect.new()
		_fever_rect.color = Color(1.0, 0.42, 0.16, 0.0)
		_fever_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_fever_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_fever_rect)
		var target := 0.05 if AppSettings.reduce_motion or AppSettings.reduce_flashing else 0.11
		var tween := _fever_rect.create_tween()
		tween.tween_property(_fever_rect, "color:a", target, 0.3)
		if not AppSettings.reduce_motion and not AppSettings.reduce_flashing:
			_fever_tween = _fever_rect.create_tween().set_loops()
			_fever_tween.tween_property(_fever_rect, "color:a", 0.06, 0.9).set_delay(0.3).set_trans(Tween.TRANS_SINE)
			_fever_tween.tween_property(_fever_rect, "color:a", 0.14, 0.9).set_trans(Tween.TRANS_SINE)
	elif _fever_rect != null and is_instance_valid(_fever_rect):
		if _fever_tween != null and _fever_tween.is_valid():
			_fever_tween.kill()
		var rect := _fever_rect
		_fever_rect = null
		var tween := rect.create_tween()
		tween.tween_property(rect, "color:a", 0.0, 0.35)
		tween.tween_callback(rect.queue_free)


func shake_board(board: Control) -> void:
	if board == null or not is_instance_valid(board) or AppSettings.reduce_motion:
		return
	var base: Vector2 = board.get_meta("shake_base", board.position)
	board.set_meta("shake_base", base)
	var tween := board.create_tween()
	var strength := 7.0
	for i in range(5):
		var offset := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength * (1.0 - float(i) * 0.16)
		tween.tween_property(board, "position", base + offset, 0.035)
	tween.tween_property(board, "position", base, 0.05)
	tween.tween_callback(func() -> void:
		if is_instance_valid(board) and board.has_meta("shake_base"):
			board.remove_meta("shake_base")
	)


func clear_transient() -> void:
	if _fever_tween != null and _fever_tween.is_valid():
		_fever_tween.kill()
	_fever_tween = null
	_fever_rect = null
	_banner_stack.clear()
	for child in get_children():
		child.queue_free()


func bonus_spin(amount: int, spins: int, global_center: Vector2, board: Control) -> void:
	var center := get_global_transform().affine_inverse() * global_center
	var label := "BONUS SPIN x%d" % spins if spins > 1 else "BONUS SPIN"
	_banner(label, Color("#f4e3b2"), center + Vector2(0, -64), 3)
	_banner("+%s" % UI.format_number(amount), UI.GOLD_LIGHT, center + Vector2(0, 16), 4)
	flash(Color("#ff61ad"), 0.18, 0.35)
	flash(UI.GOLD_LIGHT, 0.26, 0.4)
	if not AppSettings.reduce_motion:
		_coin_shower(22)
	shake_board(board)


func _spawn_fire(center: Vector2, power: float, palette: String, fire_size: Vector2, duration: float, clock: float = -1.0) -> void:
	if fire_size.x < 8.0 or fire_size.y < 8.0:
		return
	fire_size.x = minf(fire_size.x, maxf(160.0, size.x * 0.7))
	fire_size.y = minf(fire_size.y, maxf(200.0, size.y * 0.7))
	var offset := randf() * 10.0 if clock < 0.0 else clock
	var burst := FireBurst.new().configure(palette, power, duration, offset, randf() > 0.5)
	add_child(burst)
	burst.play(center, fire_size)


func _area_size() -> Vector2:
	var area := size
	if area.x < 32.0 or area.y < 32.0:
		area = Vector2(1080, 1920)
	return area


func _spawn_border_fire(power: float, palette: String, duration: float, side: int, hint: float) -> void:
	var area := _area_size()
	var fire_size := Vector2(140.0, 230.0) * (0.72 + power * 0.72)
	var center := Vector2.ZERO
	if side == 0:
		center = Vector2(fire_size.x * 0.04, clampf(hint, area.y * 0.12, area.y * 0.88))
	elif side == 1:
		center = Vector2(area.x - fire_size.x * 0.04, clampf(hint, area.y * 0.12, area.y * 0.88))
	else:
		center = Vector2(clampf(hint, area.x * 0.14, area.x * 0.86), area.y - fire_size.y * 0.06)
	_spawn_fire(center, power, palette, fire_size, duration, randf() * 12.0)


func _spawn_runes(defs: Array, center: Vector2, power: float) -> void:
	if defs.is_empty():
		return
	var area := _area_size()
	var count := mini(4, defs.size())
	for i in range(count):
		var def: Dictionary = defs[i]
		var id := str(def.get("id", ""))
		var tier := int(def.get("tier", 1))
		var ring_size := (380.0 - float(i) * 54.0) * clampf(0.85 + power * 0.2, 0.9, 1.25)
		ring_size = minf(ring_size, minf(area.x, area.y) * 0.62)
		var half := ring_size * 0.5
		var pos := center
		if area.x > ring_size + 12.0:
			pos.x = clampf(pos.x, half + 6.0, area.x - half - 6.0)
		else:
			pos.x = area.x * 0.5
		if area.y > ring_size + 12.0:
			pos.y = clampf(pos.y, half + 6.0, area.y - half - 6.0)
		else:
			pos.y = area.y * 0.5
		var rune := MagicCircle.new().configure(id, tier, power, 0.82 + power * 0.22, float(i) * 13.0)
		add_child(rune)
		rune.play(pos, ring_size)


func _open_black_hole(board: Control, power: float, tint: Color) -> void:
	if board == null or not is_instance_valid(board) or not board.has_method("open_black_hole"):
		return
	board.open_black_hole(power, tint)


func _inferno(power: float, palette: String) -> void:
	var area := _area_size()
	var duration := 1.8 + power * 0.4
	for i in range(3):
		var y := area.y * (0.18 + float(i) * 0.31)
		var flame_power := clampf(power + randf_range(-0.12, 0.12), 1.0, 1.7)
		_spawn_border_fire(flame_power, palette, duration, 0, y)
		_spawn_border_fire(flame_power, palette, duration, 1, y + randf_range(-40.0, 40.0))
	for i in range(4):
		var x := area.x * (0.18 + float(i) * 0.213)
		var flame_power := clampf(power + randf_range(-0.12, 0.12), 1.0, 1.7)
		_spawn_border_fire(flame_power, palette, duration, 2, x + randf_range(-30.0, 30.0))


func _palette_for(combo_id: String) -> String:
	match combo_id:
		"big3_rainbow", "rainbow_suits":
			return "rainbow"
		"wind_sweep":
			return "wind"
		"dragon_rally":
			return "dragon"
		"flower_power", "season_cycle", "clean_finish":
			return "jade"
		"golden_pair", "big3_suit", "quad", "suit_streak", "jackpot", "rack_full", "rack_doubled", "rack_trio":
			return "gold"
		"scatter", "scatter_bonus", "rack_guard", "rack_wild":
			return "lantern"
		"rack_streak", "rack_monochrome":
			return "rainbow"
		"rack_fever":
			return "inferno"
	return "default"


func _jackpot(amount: int, center: Vector2, board: Control) -> void:
	flash(Color("#a30f27"), 0.24, 0.5)
	flash(UI.GOLD_LIGHT, 0.45, 0.6)
	_banner("JACKPOT!", Color("#ffd75e"), center + Vector2(0, -70), 4)
	_banner("+%s COINS" % UI.format_number(amount), Color("#f4e3b2"), center + Vector2(0, 4), 3)
	_coin_shower(36)
	shake_board(board)


func _banner(text: String, color: Color, center: Vector2, tier: int) -> void:
	if text.is_empty():
		return
	var area := _area_size()
	var base_y := area.y * 0.40 - BANNER_HEIGHT * 0.5

	# Push older banner alerts down; dismiss anything that would fall past the bottom.
	var total := _banner_stack.size() + 1
	for i in range(_banner_stack.size() - 1, -1, -1):
		var entry: Dictionary = _banner_stack[i]
		var older: Label = entry.get("label")
		if older == null or not is_instance_valid(older):
			_banner_stack.remove_at(i)
			continue
		var target_y := base_y + float(total - 1 - i) * BANNER_HEIGHT
		if target_y + BANNER_HEIGHT > area.y - 8.0:
			_dismiss_banner(entry, true)
			continue
		var move: Tween = entry.get("move_tween")
		if move != null and move.is_valid():
			move.kill()
		entry["move_tween"] = older.create_tween()
		(entry["move_tween"] as Tween).tween_property(older, "position:y", target_y, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var variation := "MegaLabel" if tier >= 4 else ("JackpotLabel" if tier >= 3 else "H1Label")
	var label := UI.label(text, variation, HORIZONTAL_ALIGNMENT_CENTER)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72))
	label.add_theme_constant_override("shadow_outline_size", 16)
	label.add_theme_constant_override("shadow_offset_y", 5)
	label.size = Vector2(area.x, BANNER_HEIGHT)
	label.position = Vector2(0, base_y)
	label.pivot_offset = label.size * 0.5
	label.z_index = 10
	add_child(label)

	var entry := {"label": label, "dying": false, "move_tween": null, "life_tween": null}
	_banner_stack.append(entry)
	if AppSettings.reduce_motion:
		label.modulate.a = 0.0
		var still := label.create_tween()
		entry["life_tween"] = still
		still.tween_property(label, "modulate:a", 1.0, 0.12)
		still.tween_interval(0.9)
		still.tween_property(label, "modulate:a", 0.0, 0.3)
		still.tween_callback(func() -> void: _finish_banner(entry))
		return
	label.modulate.a = 0.0
	label.scale = Vector2(0.55, 0.55)
	var life := label.create_tween()
	entry["life_tween"] = life
	life.tween_property(label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	life.parallel().tween_property(label, "modulate:a", 1.0, 0.12)
	life.tween_interval(0.55)
	life.tween_property(label, "modulate:a", 0.0, 0.4)
	life.tween_callback(func() -> void: _finish_banner(entry))


func _finish_banner(entry: Dictionary) -> void:
	_banner_stack.erase(entry)
	var label: Label = entry.get("label")
	if label != null and is_instance_valid(label):
		label.queue_free()


func _dismiss_banner(entry: Dictionary, fast: bool = false) -> void:
	if bool(entry.get("dying", false)):
		return
	entry["dying"] = true
	var move: Tween = entry.get("move_tween")
	if move != null and move.is_valid():
		move.kill()
	var life: Tween = entry.get("life_tween")
	if life != null and life.is_valid():
		life.kill()
	_banner_stack.erase(entry)
	var label: Label = entry.get("label")
	if label == null or not is_instance_valid(label):
		return
	var tween := label.create_tween()
	tween.tween_property(label, "modulate:a", 0.0, 0.16 if fast else 0.25)
	tween.tween_callback(label.queue_free)


func _float_text(text: String, color: Color, center: Vector2, font_size: int) -> void:
	var label := UI.label(text, "PopupLabel", HORIZONTAL_ALIGNMENT_CENTER)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	label.size = Vector2(size.x, 64.0)
	label.position = Vector2(0, center.y - 32.0)
	label.z_index = 11
	add_child(label)
	if AppSettings.reduce_motion:
		var hold := label.create_tween()
		hold.tween_interval(0.7)
		hold.tween_callback(label.queue_free)
		return
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 46.0, 0.7).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.15)
	tween.tween_callback(label.queue_free)


func _coin_burst(center: Vector2, count: int, amount: int) -> void:
	if AppSettings.reduce_motion:
		if amount > 0:
			_float_text("+%d" % amount, Color("#ffd75e"), center + Vector2(0, 70), 30)
		return
	var accents := [Color("#ffd75e"), Color("#f4e3b2"), Color("#ff61ad"), Color("#3d7bff"), Color("#a855f7")]
	for i in range(count):
		var coin := UI.icon("res://assets/ui/icon_coin.svg", 30)
		coin.size = Vector2(30, 30)
		coin.position = center - Vector2(15, 15)
		coin.z_index = 12
		coin.modulate = accents[i % accents.size()] if i % 4 == 0 else Color("#ffd75e")
		add_child(coin)
		var angle := randf_range(-PI * 0.95, -PI * 0.05)
		var distance := randf_range(70.0, 190.0)
		var target := center + Vector2(cos(angle), sin(angle)) * distance + Vector2(0, 70)
		var tween := coin.create_tween()
		tween.set_parallel(true)
		tween.tween_property(coin, "position", target, randf_range(0.45, 0.75)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(coin, "rotation", randf_range(-TAU, TAU), 0.6)
		tween.tween_property(coin, "scale", Vector2(0.4, 0.4), 0.2).set_delay(0.4)
		tween.tween_property(coin, "modulate:a", 0.0, 0.2).set_delay(0.4)
		tween.chain().tween_callback(coin.queue_free)


func _coin_shower(count: int) -> void:
	if AppSettings.reduce_motion:
		return
	var accents := [Color("#ffd75e"), Color("#f4e3b2"), Color("#a30f27"), Color("#3d7bff"), Color("#a855f7"), Color("#ff61ad")]
	for i in range(count):
		var coin := UI.icon("res://assets/ui/icon_coin.svg", 34)
		coin.size = Vector2(34, 34)
		coin.position = Vector2(randf_range(0.0, size.x - 34.0), -40.0)
		coin.z_index = 12
		coin.modulate = accents[i % accents.size()]
		add_child(coin)
		var tween := coin.create_tween()
		tween.set_parallel(true)
		tween.tween_property(coin, "position:y", size.y + 40.0, randf_range(1.1, 1.9)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(coin, "rotation", randf_range(-TAU * 2.0, TAU * 2.0), 1.6)
		tween.tween_property(coin, "position:x", coin.position.x + randf_range(-60.0, 60.0), 1.6)
		tween.chain().tween_callback(coin.queue_free)
