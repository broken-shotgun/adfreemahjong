class_name TileView
extends Control

signal pressed(tile: MahjongTile)
signal drag_started(tile: MahjongTile)
signal drag_ended(tile: MahjongTile, global_pos: Vector2)

const MATCH_GLOW := Color(0.32, 0.56, 1.0) # sapphire hint accent
const DRAG_THRESHOLD := 14.0

var tile: MahjongTile

var _depth: Panel
var _base: TextureRect
var _face: TextureRect
var _shade: ColorRect
var _glow: Panel
var _bonus_tint: ColorRect
var _bonus_badge: TextureRect
var _selected := false
var _free := true
var _hint := false
var _match_hint := false
var _removed := false
var _dragging := false
var _press_down := false
var _press_pos := Vector2.ZERO
var _base_position := Vector2.ZERO
var _base_z_index := 0
var _theme_id := "ivory"

var _anim: Tween
var _hint_tween: Tween
var _match_tween: Tween
var _bonus_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resized.connect(_update_visuals)


func setup(value: MahjongTile, base_texture: Texture2D, theme_id: String = "ivory") -> void:
	tile = value
	_theme_id = theme_id
	custom_minimum_size = Vector2(40, 54)
	tooltip_text = ""

	_depth = Panel.new()
	_depth.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_depth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_depth)

	_base = TextureRect.new()
	_base.texture = base_texture
	_base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_base.stretch_mode = TextureRect.STRETCH_SCALE
	_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_base)

	_face = TextureRect.new()
	_face.texture = load(MatchRules.face_texture_path(tile.face_id))
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.anchor_left = 0.1
	_face.anchor_top = 0.1
	_face.anchor_right = 0.9
	_face.anchor_bottom = 0.9
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)

	if not tile.bonus.is_empty():
		_bonus_tint = ColorRect.new()
		_bonus_tint.color = _bonus_color(tile.bonus)
		_bonus_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_bonus_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bonus_tint)

	_shade = ColorRect.new()
	_shade.color = Color(0.02, 0.06, 0.05, 0.38)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.visible = false
	add_child(_shade)

	_glow = Panel.new()
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.visible = false
	add_child(_glow)

	if not tile.bonus.is_empty():
		_add_bonus_badge(tile.bonus)

	tooltip_text = MatchRules.face_label(tile.face_id)
	_update_visuals()


func _add_bonus_badge(kind: String) -> void:
	_bonus_badge = TextureRect.new()
	var icon_path := "res://assets/ui/icon_gold.svg"
	if kind == "scatter":
		icon_path = "res://assets/ui/icon_scatter.svg"
	elif kind == "rack_x2":
		icon_path = "res://assets/ui/icon_combo.svg"
	elif kind == "rack_time":
		icon_path = "res://assets/ui/icon_hint.svg"
	elif kind == "rack_wild":
		icon_path = "res://assets/ui/icon_star.svg"
	_bonus_badge.texture = load(icon_path)
	_bonus_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bonus_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bonus_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bonus_badge.anchor_left = 0.62
	_bonus_badge.anchor_top = 0.02
	_bonus_badge.anchor_right = 0.98
	_bonus_badge.anchor_bottom = 0.38
	_bonus_badge.pivot_offset = _bonus_badge.size * 0.5
	add_child(_bonus_badge)
	if AppSettings.reduce_motion:
		return
	_bonus_tween = create_tween().set_loops()
	_bonus_tween.tween_property(_bonus_badge, "modulate:a", 0.55, 0.65).set_trans(Tween.TRANS_SINE)
	_bonus_tween.tween_property(_bonus_badge, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE)
	if _bonus_tint != null:
		_bonus_tween.parallel().tween_property(_bonus_tint, "color:a", 0.16, 0.65).set_trans(Tween.TRANS_SINE)
		_bonus_tween.parallel().tween_property(_bonus_tint, "color:a", 0.36, 0.65).set_trans(Tween.TRANS_SINE)


func set_board_position(value: Vector2) -> void:
	_base_position = value
	position = value


func set_free(value: bool) -> void:
	_free = value
	if _shade != null:
		_shade.visible = not value and not _selected
		_shade.color = Color(0.02, 0.06, 0.05, 0.50) if AppSettings.high_contrast else Color(0.02, 0.06, 0.05, 0.38)


func set_selected(value: bool) -> void:
	_selected = value
	_refresh_glow()
	if _shade != null:
		_shade.visible = not _free and not _selected


func set_hint(value: bool) -> void:
	_hint = value
	if _hint_tween != null and _hint_tween.is_valid():
		_hint_tween.kill()
	if _glow != null:
		_glow.modulate.a = 1.0
	_refresh_glow()
	if value and _glow != null and not AppSettings.reduce_motion:
		_hint_tween = create_tween().set_loops()
		_hint_tween.tween_property(_glow, "modulate:a", 0.25, 0.5)
		_hint_tween.tween_property(_glow, "modulate:a", 1.0, 0.5)


func set_match_hint(value: bool) -> void:
	if _match_hint == value:
		return
	_match_hint = value
	if _match_tween != null and _match_tween.is_valid():
		_match_tween.kill()
	if _glow != null:
		_glow.modulate.a = 1.0
	_refresh_glow()
	if value and _glow != null and not AppSettings.reduce_motion:
		_match_tween = create_tween().set_loops()
		_match_tween.tween_property(_glow, "modulate:a", 0.3, 0.55)
		_match_tween.tween_property(_glow, "modulate:a", 1.0, 0.55)


func _refresh_glow() -> void:
	if _glow == null:
		return
	_glow.visible = _selected or _hint or _match_hint
	if _glow.visible:
		_update_glow_style()


func _bonus_color(kind: String) -> Color:
	match kind:
		"gold":
			return Color(1.0, 0.84, 0.36, 0.30)
		"scatter":
			return Color(0.24, 0.48, 1.0, 0.22)
		"rack_x2":
			return Color(1.0, 0.45, 0.20, 0.28)
		"rack_time":
			return Color(0.20, 0.90, 0.65, 0.24)
		"rack_wild":
			return Color(0.85, 0.45, 1.0, 0.26)
		_:
			return Color(1, 1, 1, 0.15)


func _glow_color() -> Color:
	if _selected:
		return UI.GOLD_LIGHT
	if _hint:
		return Color("#f4e3b2")
	if _match_hint:
		return MATCH_GLOW
	return UI.GOLD_LIGHT


func set_face(face_id: String, animate: bool = false) -> void:
	if tile == null:
		return
	tile.face_id = face_id
	tile.group_id = MatchRules.group_for(face_id)
	if _face == null:
		return
	if not animate or AppSettings.reduce_motion:
		_face.texture = load(MatchRules.face_texture_path(face_id))
		return
	if _anim != null and _anim.is_valid():
		_anim.kill()
	_anim = create_tween()
	_anim.tween_property(self, "scale:x", 0.08, 0.1).set_trans(Tween.TRANS_SINE)
	_anim.tween_callback(func() -> void:
		_face.texture = load(MatchRules.face_texture_path(face_id))
		tooltip_text = MatchRules.face_label(face_id)
	)
	_anim.tween_property(self, "scale:x", 1.0, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func remove_animated(on_done: Callable = Callable()) -> void:
	if _removed:
		if on_done.is_valid():
			on_done.call()
		return
	_removed = true
	if _match_hint:
		set_match_hint(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _anim != null and _anim.is_valid():
		_anim.kill()
	if AppSettings.reduce_motion:
		visible = false
		if on_done.is_valid():
			on_done.call()
		return
	_anim = create_tween()
	_anim.tween_property(self, "scale", Vector2(1.16, 1.16), 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_anim.tween_property(self, "scale", Vector2(0.2, 0.2), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_anim.parallel().tween_property(self, "modulate:a", 0.0, 0.18).set_delay(0.06)
	_anim.tween_callback(func() -> void:
		visible = false
		if on_done.is_valid():
			on_done.call()
	)


func restore_animated() -> void:
	if not _removed and visible:
		return
	_removed = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _anim != null and _anim.is_valid():
		_anim.kill()
	visible = true
	if AppSettings.reduce_motion:
		modulate = Color.WHITE
		scale = Vector2.ONE
		return
	modulate = Color(1, 1, 1, 0)
	scale = Vector2(0.55, 0.55)
	_anim = create_tween()
	_anim.set_parallel(true)
	_anim.tween_property(self, "modulate:a", 1.0, 0.18)
	_anim.tween_property(self, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func shake() -> void:
	if AppSettings.reduce_motion:
		return
	if _anim != null and _anim.is_valid():
		return
	_anim = create_tween()
	_anim.tween_property(self, "position", _base_position + Vector2(10, 0), 0.04)
	_anim.tween_property(self, "position", _base_position - Vector2(9, 0), 0.05)
	_anim.tween_property(self, "position", _base_position + Vector2(6, 0), 0.04)
	_anim.tween_property(self, "position", _base_position, 0.05)


func _update_visuals() -> void:
	pivot_offset = size * 0.5
	_update_depth()
	_update_glow_style()


func _update_glow_style() -> void:
	if _glow == null or size.x <= 1.0:
		return
	var c := _glow_color()
	var radius := int(clampf(size.x * 0.14, 8.0, 22.0))
	var border := maxi(4, int(size.x * 0.05)) if (AppSettings.high_contrast or _selected) else maxi(3, int(size.x * 0.04))
	var sb := UI.style(Color(c.r, c.g, c.b, 0.14), radius, Color(c.r, c.g, c.b, 0.98), border)
	sb.shadow_color = Color(c.r, c.g, c.b, 0.45)
	sb.shadow_size = int(clampf(size.x * 0.12, 6.0, 14.0))
	_glow.add_theme_stylebox_override("panel", sb)


func _update_depth() -> void:
	if _depth == null or tile == null or size.x < 1.0:
		return
	var accent := StoreCatalog.theme_accent(_theme_id)
	var layer := float(maxi(0, tile.z))
	var depth := clampf(size.x * (0.055 + layer * 0.04), 2.0, size.x * 0.26)
	var inset := depth * 0.15
	_depth.offset_left = inset
	_depth.offset_top = inset
	_depth.offset_right = depth
	_depth.offset_bottom = depth
	var radius := int(clampf(size.x * 0.12, 5.0, 20.0))
	var side := accent.darkened(0.58)
	var edge := accent.darkened(0.34)
	_depth.add_theme_stylebox_override("panel", UI.style(side, radius, edge, maxi(1, int(size.x * 0.012))))


func is_dragging() -> bool:
	return _dragging


func begin_drag() -> void:
	if _dragging or tile == null or _removed:
		return
	_dragging = true
	_press_down = false
	_base_z_index = z_index
	z_index += 2000
	scale = Vector2(1.06, 1.06)
	modulate = Color(1, 1, 1, 0.96)
	drag_started.emit(tile)


func end_drag(commit: bool) -> void:
	if not _dragging:
		_press_down = false
		return
	_dragging = false
	_press_down = false
	modulate = Color.WHITE
	scale = Vector2.ONE
	z_index = _base_z_index
	if not commit:
		position = _base_position


func drag_to_global(global_pos: Vector2) -> void:
	if not _dragging:
		return
	var parent := get_parent() as Control
	if parent == null:
		return
	var local := parent.get_global_transform().affine_inverse() * global_pos
	position = local - size * 0.5


func _gui_input(event: InputEvent) -> void:
	if tile == null or _removed:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_down = true
			_press_pos = event.global_position
			accept_event()
		else:
			var was_dragging := _dragging
			var global_pos: Vector2 = event.global_position
			_press_down = false
			if was_dragging:
				drag_ended.emit(tile, global_pos)
			else:
				# Tap (no drag threshold crossed).
				pressed.emit(tile)
			accept_event()
	elif event is InputEventMouseMotion and _press_down and not _dragging:
		if _free and event.global_position.distance_to(_press_pos) >= DRAG_THRESHOLD:
			begin_drag()
			accept_event()
