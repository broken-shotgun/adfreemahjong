class_name UI
extends RefCounted

const CREAM := Color(0.999, 0.965, 0.875)
const CREAM_DIM := Color(0.898, 0.820, 0.678)
const INK := Color(0.043, 0.031, 0.071)
const DEEP := Color(0.043, 0.031, 0.071)
const PANEL := Color(0.098, 0.055, 0.086)
const PANEL_LIGHT := Color(0.157, 0.086, 0.118)
const GOLD := Color(0.776, 0.612, 0.227)
const GOLD_LIGHT := Color(1.0, 0.843, 0.369)
const MUTED := Color(0.725, 0.655, 0.541)
const DANGER := Color(0.639, 0.059, 0.153)
const JADE := Color(0.051, 0.361, 0.263)
const SAPPHIRE := Color(0.302, 0.678, 1.0)
const VIOLET := Color(0.659, 0.330, 0.969)
const HOT_PINK := Color(1.0, 0.380, 0.680)
const TRANSPARENT := Color(0, 0, 0, 0)
const OVERLAY_Z := 4096

const TUTORIAL_TEXT := "Tap two matching free tiles to clear them.\n\nA tile is free when nothing sits on top of it and at least one side is open.\n\nFlowers match any flower. Seasons match any season.\n\nHint, Shuffle, and Undo are always unlimited."

static var _theme: Theme


static func theme() -> Theme:
	if _theme == null:
		_theme = _build_theme()
	return _theme


static func _font(names: PackedStringArray, weight: int = 400) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = names
	font.font_weight = weight
	font.multichannel_signed_distance_field = true
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	return font


static func _build_theme() -> Theme:
	var t := Theme.new()
	var body := _font(PackedStringArray(["Avenir Next", "Helvetica Neue", "Segoe UI", "Roboto", "Noto Sans"]), 400)
	var heading := _font(PackedStringArray(["Baskerville", "Palatino Linotype", "Georgia", "Times New Roman", "Noto Serif"]), 400)
	var heading_bold := _font(PackedStringArray(["Baskerville", "Palatino Linotype", "Georgia", "Times New Roman", "Noto Serif"]), 700)
	t.default_font = body
	t.default_font_size = 32

	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_shadow_color", "Label", TRANSPARENT)
	_label_variation(t, "TitleLabel", heading_bold, 84, GOLD_LIGHT, true)
	_label_variation(t, "H1Label", heading_bold, 54, GOLD_LIGHT)
	_label_variation(t, "H2Label", heading, 38, CREAM)
	_label_variation(t, "BodyLabel", body, 30, CREAM)
	_label_variation(t, "MutedLabel", body, 24, MUTED)
	_label_variation(t, "TinyLabel", body, 20, MUTED)
	_label_variation(t, "GoldLabel", body, 30, GOLD)
	_label_variation(t, "HudLabel", heading_bold, 32, CREAM)
	_label_variation(t, "ScoreLabel", heading_bold, 44, GOLD_LIGHT)
	_label_variation(t, "ComboLabel", heading_bold, 30, GOLD_LIGHT)
	_label_variation(t, "PopupLabel", heading_bold, 44, GOLD_LIGHT, true)
	_label_variation(t, "MegaLabel", heading_bold, 76, GOLD_LIGHT, true)
	_label_variation(t, "JackpotLabel", heading_bold, 54, GOLD_LIGHT, true)
	_label_variation(t, "KeyCountLabel", heading_bold, 76, GOLD_LIGHT, true)
	_label_variation(t, "FeverLabel", heading_bold, 30, DANGER, true)
	_label_variation(t, "ChipLabel", body, 24, CREAM, true)
	_label_variation(t, "DangerLabel", body, 28, DANGER)
	_label_variation(t, "WordmarkLabel", heading_bold, 104, GOLD_LIGHT, true)
	_label_variation(t, "VaultTitleLabel", heading_bold, 46, GOLD_LIGHT, true)
	_label_variation(t, "PrizeNameLabel", heading_bold, 34, CREAM, true)
	_label_variation(t, "OddsLabel", body, 22, MUTED)
	_label_variation(t, "RarityCommonLabel", body, 22, PrizeRarity.color("common"), true)
	_label_variation(t, "RarityUncommonLabel", body, 22, PrizeRarity.color("uncommon"), true)
	_label_variation(t, "RarityRareLabel", body, 22, PrizeRarity.color("rare"), true)
	_label_variation(t, "RarityEpicLabel", body, 22, PrizeRarity.color("epic"), true)
	_label_variation(t, "RarityLegendaryLabel", body, 22, PrizeRarity.color("legendary"), true)

	_button_variation(t, "Button", PANEL_LIGHT, Color(0.22, 0.12, 0.16), PANEL, CREAM, Color(0.78, 0.61, 0.23, 0.7), 16, 32, 28, 18)
	_button_variation(t, "PrimaryButton", GOLD, GOLD_LIGHT, Color(0.60, 0.46, 0.16), INK, Color(1.0, 0.88, 0.58, 0.8), 12, 32, 28, 18, true)
	_button_variation(t, "SecondaryButton", Color(0.10, 0.055, 0.09), Color(0.17, 0.09, 0.13), Color(0.06, 0.03, 0.06), CREAM, Color(0.78, 0.61, 0.23, 0.55), 14, 32, 28, 18)
	_button_variation(t, "GhostButton", TRANSPARENT, Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.13), CREAM, TRANSPARENT, 12, 30, 24, 14)
	_button_variation(t, "CompactGhostButton", TRANSPARENT, Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.13), CREAM, TRANSPARENT, 12, 26, 14, 14)
	_button_variation(t, "CompactPrimaryButton", GOLD, GOLD_LIGHT, Color(0.60, 0.46, 0.16), INK, Color(1.0, 0.88, 0.58, 0.8), 12, 26, 14, 14)
	_button_variation(t, "DangerButton", Color(0.30, 0.025, 0.075), Color(0.45, 0.04, 0.11), Color(0.22, 0.015, 0.05), CREAM, Color(0.9, 0.25, 0.35, 0.55), 12, 32, 28, 18)
	_button_variation(t, "CardButton", Color(0.055, 0.031, 0.063, 0.96), Color(0.10, 0.055, 0.10, 0.99), Color(0.035, 0.020, 0.045), CREAM, Color(0.78, 0.61, 0.23, 0.55), 12, 30, 18, 18)
	_button_variation(t, "IconButton", Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0.18), CREAM, Color(0.78, 0.61, 0.23, 0.25), 12, 30, 10, 10)

	t.set_type_variation("CardPanel", "PanelContainer")
	t.set_stylebox("panel", "CardPanel", _padded(style(Color(0.055, 0.031, 0.063, 0.96), 12, Color(0.78, 0.61, 0.23, 0.65), 2, Color(0, 0, 0, 0.38), 18, Vector2(0, 6)), 24, 24, 24, 24))
	t.set_type_variation("VaultPanel", "PanelContainer")
	t.set_stylebox("panel", "VaultPanel", _padded(style(Color(0.028, 0.024, 0.043, 0.97), 14, Color(0.55, 0.58, 0.63, 0.55), 3, Color(0, 0, 0, 0.5), 20, Vector2(0, 8)), 24, 24, 24, 24))
	t.set_type_variation("BoardPanel", "PanelContainer")
	t.set_stylebox("panel", "BoardPanel", _padded(style(Color(0.02, 0.08, 0.055, 0.78), 8, Color(0.78, 0.61, 0.23, 0.75), 3), 6, 6, 6, 6))
	t.set_type_variation("HudPanel", "PanelContainer")
	t.set_stylebox("panel", "HudPanel", _padded(style(Color(0.03, 0.02, 0.045, 0.88), 12, Color(0.78, 0.61, 0.23, 0.6), 2), 20, 12, 20, 12))
	t.set_type_variation("PillPanel", "PanelContainer")
	t.set_stylebox("panel", "PillPanel", _padded(style(Color(0.03, 0.02, 0.045, 0.94), 22, Color(0.78, 0.61, 0.23, 0.75), 2), 16, 6, 16, 6))
	t.set_type_variation("ModalPanel", "PanelContainer")
	t.set_stylebox("panel", "ModalPanel", _padded(style(Color(0.045, 0.028, 0.055, 0.99), 14, Color(0.78, 0.61, 0.23, 0.8), 2, Color(0, 0, 0, 0.55), 30, Vector2(0, 12)), 36, 34, 36, 30))
	t.set_type_variation("PreviewPanel", "PanelContainer")
	t.set_stylebox("panel", "PreviewPanel", _padded(style(Color(0.06, 0.05, 0.08, 0.75), 10, Color(0.78, 0.61, 0.23, 0.45), 1), 12, 12, 12, 12))

	t.set_stylebox("background", "ProgressBar", style(Color(1, 1, 1, 0.10), 6))
	t.set_stylebox("fill", "ProgressBar", style(GOLD, 6))
	t.set_color("font_color", "ProgressBar", CREAM)
	t.set_font_size("font_size", "ProgressBar", 22)

	t.set_stylebox("slider", "HSlider", style(Color(1, 1, 1, 0.14), 7))
	t.set_stylebox("grabber_area", "HSlider", style(GOLD, 7))
	t.set_stylebox("grabber_area_highlight", "HSlider", style(GOLD_LIGHT, 7))

	t.set_color("font_color", "CheckButton", CREAM)
	t.set_color("font_hover_color", "CheckButton", CREAM)
	t.set_color("font_pressed_color", "CheckButton", GOLD_LIGHT)
	t.set_color("font_hover_pressed_color", "CheckButton", GOLD_LIGHT)
	t.set_font_size("font_size", "CheckButton", 30)

	t.set_stylebox("panel", "PopupPanel", style(Color(0.045, 0.028, 0.055, 0.99), 14, Color(0.78, 0.61, 0.23, 0.55), 2))
	return t


static func _label_variation(t: Theme, name: String, font: Font, size: int, color: Color, shadow: bool = false) -> void:
	t.set_type_variation(name, "Label")
	t.set_font("font", name, font)
	t.set_font_size("font_size", name, size)
	t.set_color("font_color", name, color)
	if shadow:
		t.set_color("font_shadow_color", name, Color(0, 0, 0, 0.4))
		t.set_color("font_outline_color", name, Color(0, 0, 0, 0.25))
		t.set_constant("shadow_offset_x", name, 0)
		t.set_constant("shadow_offset_y", name, 4)
		t.set_constant("shadow_outline_size", name, 10)


static func _button_variation(t: Theme, name: String, bg: Color, hover: Color, pressed: Color, text_color: Color, border: Color, radius: int, font_size: int, pad_x: int, pad_y: int, shadow: bool = false) -> void:
	if name != "Button":
		t.set_type_variation(name, "Button")
	t.set_font_size("font_size", name, font_size)
	t.set_color("font_color", name, text_color)
	t.set_color("font_hover_color", name, text_color)
	t.set_color("font_pressed_color", name, text_color)
	t.set_color("font_focus_color", name, text_color)
	t.set_color("font_disabled_color", name, Color(text_color.r, text_color.g, text_color.b, 0.35))
	t.set_color("icon_normal_color", name, text_color)
	t.set_color("icon_hover_color", name, text_color)
	t.set_color("icon_pressed_color", name, text_color)
	t.set_color("icon_disabled_color", name, Color(text_color.r, text_color.g, text_color.b, 0.35))
	t.set_constant("h_separation", name, 12)
	t.set_stylebox("normal", name, _padded(style(bg, radius, border, 2 if border.a > 0.0 else 0, Color(0, 0, 0, 0.22) if shadow else TRANSPARENT, 12 if shadow else 0, Vector2(0, 4) if shadow else Vector2.ZERO), pad_x, pad_y, pad_x, pad_y))
	t.set_stylebox("hover", name, _padded(style(hover, radius, border, 2 if border.a > 0.0 else 0, Color(0, 0, 0, 0.22) if shadow else TRANSPARENT, 12 if shadow else 0, Vector2(0, 4) if shadow else Vector2.ZERO), pad_x, pad_y, pad_x, pad_y))
	t.set_stylebox("pressed", name, _padded(style(pressed, radius, border, 2 if border.a > 0.0 else 0), pad_x, pad_y, pad_x, pad_y))
	t.set_stylebox("disabled", name, _padded(style(Color(bg.r, bg.g, bg.b, 0.32), radius, Color(border.r, border.g, border.b, border.a * 0.3), 2 if border.a > 0.0 else 0), pad_x, pad_y, pad_x, pad_y))
	t.set_stylebox("focus", name, StyleBoxEmpty.new())


static func style(bg: Color, radius: int = 20, border: Color = TRANSPARENT, border_width: int = 0, shadow: Color = TRANSPARENT, shadow_size: int = 0, shadow_offset: Vector2 = Vector2.ZERO) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.border_color = border
	s.border_width_left = border_width
	s.border_width_top = border_width
	s.border_width_right = border_width
	s.border_width_bottom = border_width
	s.shadow_color = shadow
	s.shadow_size = shadow_size
	s.shadow_offset = shadow_offset
	s.anti_aliasing = true
	return s


static func _padded(s: StyleBoxFlat, left: float, top: float, right: float, bottom: float) -> StyleBoxFlat:
	s.content_margin_left = left
	s.content_margin_top = top
	s.content_margin_right = right
	s.content_margin_bottom = bottom
	return s


static func label(text: String, variation: String = "BodyLabel", align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, icon_path: String = "", variation: String = "SecondaryButton", height: int = 92) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.custom_minimum_size = Vector2(0, height)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not icon_path.is_empty():
		b.icon = load(icon_path)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", int(height * 0.48))
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b


static func icon_button(icon_path: String, icon_size: int = 72, tooltip: String = "") -> Button:
	var b := Button.new()
	b.theme_type_variation = "IconButton"
	b.custom_minimum_size = Vector2(icon_size, icon_size)
	b.icon = load(icon_path)
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", int(icon_size * 0.52))
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = tooltip
	return b


static func panel(variation: String = "CardPanel") -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = variation
	return p


static func hbox(separation: int = 16, alignment: int = BoxContainer.ALIGNMENT_BEGIN) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separation)
	h.alignment = alignment
	return h


static func vbox(separation: int = 16, alignment: int = BoxContainer.ALIGNMENT_BEGIN) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separation)
	v.alignment = alignment
	return v


static func hspacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func vspacer() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func icon(path: String, icon_size: int = 36) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load(path)
	tr.custom_minimum_size = Vector2(icon_size, icon_size)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func coin_pill() -> Dictionary:
	var p := panel("PillPanel")
	var row := hbox(8)
	row.add_child(icon("res://assets/ui/icon_coin.svg", 32))
	var amount := label("0", "GoldLabel")
	row.add_child(amount)
	p.add_child(row)
	return {"root": p, "label": amount}


static func add_background(root: Control, background_id: String) -> TextureRect:
	var tex := TextureRect.new()
	tex.texture = load(StoreCatalog.background_texture_path(background_id))
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tex)

	var veil := ColorRect.new()
	veil.color = Color(0.02, 0.01, 0.05, 0.62)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(veil)
	return tex


static func safe_insets(root: Control) -> Vector4:
	if not OS.has_feature("mobile") or not (root.get_viewport() is Window):
		return Vector4.ZERO
	var window_size := DisplayServer.window_get_size()
	if window_size.x <= 0 or window_size.y <= 0 or root.size.x <= 0.0 or root.size.y <= 0.0:
		return Vector4.ZERO
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4.ZERO
	var window_pos := DisplayServer.window_get_position()
	var safe_local := Rect2i(safe.position - window_pos, safe.size)
	var scale_x := root.size.x / float(window_size.x)
	var scale_y := root.size.y / float(window_size.y)
	return Vector4(
		maxf(0.0, float(safe_local.position.x)) * scale_x,
		maxf(0.0, float(safe_local.position.y)) * scale_y,
		maxf(0.0, float(window_size.x - safe_local.end.x)) * scale_x,
		maxf(0.0, float(window_size.y - safe_local.end.y)) * scale_y
	)


static func screen_column(root: Control, max_width: float = 1040.0, margin_y: float = 40.0) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 20)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(col)
	var update := func() -> void:
		var viewport_width := root.size.x
		if viewport_width <= 0.0:
			viewport_width = root.get_viewport_rect().size.x
		var insets := safe_insets(root)
		var usable_width := maxf(1.0, viewport_width - insets.x - insets.z)
		var width := minf(max_width, usable_width - 64.0)
		width = maxf(width, minf(usable_width, 320.0))
		var side_space := (usable_width - width) * 0.5
		col.offset_left = insets.x + side_space
		col.offset_right = -(insets.z + side_space)
		col.offset_top = insets.y + margin_y
		col.offset_bottom = -(insets.w + margin_y)
	root.resized.connect(update)
	update.call()
	return col


static func top_bar(title: String, on_back: Callable = Callable(), show_coins: bool = true) -> Dictionary:
	var bar := hbox(14)
	if on_back.is_valid():
		var back := icon_button("res://assets/ui/icon_back.svg", 68, "Back")
		back.pressed.connect(on_back)
		bar.add_child(back)
	var heading := label(title, "H1Label")
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(heading)
	var coin_label: Label = null
	if show_coins:
		var pill := coin_pill()
		bar.add_child(pill["root"])
		coin_label = pill["label"]
	return {"root": bar, "title": heading, "coin_label": coin_label}


static func star_row(stars: int, icon_size: int = 34, max_stars: int = 3) -> HBoxContainer:
	var row := hbox(6, BoxContainer.ALIGNMENT_CENTER)
	for i in range(max_stars):
		var star := icon("res://assets/ui/icon_star.svg", icon_size)
		star.modulate = GOLD if i < stars else Color(1, 1, 1, 0.14)
		row.add_child(star)
	return row


static func progress_bar(value: float, maximum: float = 100.0, minimum_height: int = 14) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = maximum
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, minimum_height)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


static func configure_scroll(scroll: ScrollContainer) -> void:
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.scroll_deadzone = 12


static func format_time(seconds: float) -> String:
	var total := int(maxf(0.0, seconds))
	return "%d:%02d" % [total / 60, total % 60]


static func format_number(value: int) -> String:
	var text := str(abs(value))
	var out := ""
	while text.length() > 3:
		out = "," + text.substr(text.length() - 3) + out
		text = text.substr(0, text.length() - 3)
	out = text + out
	return ("-" if value < 0 else "") + out


static func tile_art(theme_id: String, face_id: String, tile_width: float = 100.0) -> Control:
	var height := tile_width * 4.0 / 3.0
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(tile_width, height)
	holder.size = holder.custom_minimum_size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var base := TextureRect.new()
	base.texture = load(StoreCatalog.base_texture_path(theme_id))
	base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base.stretch_mode = TextureRect.STRETCH_SCALE
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(base)

	var face := TextureRect.new()
	face.texture = load(MatchRules.face_texture_path(face_id))
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.anchor_left = 0.1
	face.anchor_top = 0.1
	face.anchor_right = 0.9
	face.anchor_bottom = 0.9
	face.offset_left = 0
	face.offset_top = 0
	face.offset_right = 0
	face.offset_bottom = 0
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(face)
	return holder


static func tile_art_rotated(theme_id: String, face_id: String, tile_width: float, angle: float) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(tile_width * 1.25, tile_width * 1.7)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := tile_art(theme_id, face_id, tile_width)
	art.position = Vector2(tile_width * 0.125, tile_width * 0.17)
	holder.add_child(art)
	holder.rotation = deg_to_rad(angle)
	holder.pivot_offset = holder.custom_minimum_size * 0.5
	return holder


static func divider(vertical: bool = true, length: int = 48) -> Control:
	var c := ColorRect.new()
	c.color = Color(1, 1, 1, 0.12)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if vertical:
		c.custom_minimum_size = Vector2(1, length)
	else:
		c.custom_minimum_size = Vector2(length, 1)
	return c


static func toast(root: Control, text: String) -> void:
	var layer := VBoxContainer.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.alignment = BoxContainer.ALIGNMENT_BEGIN
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top_space := Control.new()
	top_space.custom_minimum_size = Vector2(0, 132.0 + safe_insets(root).y)
	top_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(top_space)
	var row := hbox(0, BoxContainer.ALIGNMENT_CENTER)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(row)
	var pill := panel("PillPanel")
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(label(text, "BodyLabel", HORIZONTAL_ALIGNMENT_CENTER))
	row.add_child(pill)
	root.add_child(layer)
	layer.z_index = OVERLAY_Z
	layer.modulate.a = 0.0
	var tween := layer.create_tween()
	tween.tween_property(layer, "modulate:a", 1.0, 0.16)
	tween.tween_interval(1.85)
	tween.tween_property(layer, "modulate:a", 0.0, 0.28)
	tween.tween_callback(layer.queue_free)


static func show_modal(root: Control, width: int = 760) -> Dictionary:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(layer)
	layer.z_index = OVERLAY_Z

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.04, 0.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)

	var panel := panel("ModalPanel")
	panel.custom_minimum_size = Vector2(width, 0)
	center.add_child(panel)
	var content := vbox(18)
	panel.add_child(content)

	dim.color.a = 0.0
	panel.modulate.a = 0.0
	var tween := layer.create_tween()
	tween.set_parallel(true)
	tween.tween_property(dim, "color:a", 0.78, 0.18)
	tween.tween_property(panel, "modulate:a", 1.0, 0.2)
	return {"layer": layer, "dim": dim, "panel": panel, "content": content}


static func close_modal(modal: Dictionary) -> void:
	var layer: Control = modal.get("layer")
	if layer == null or not is_instance_valid(layer):
		return
	var tween := layer.create_tween()
	tween.set_parallel(true)
	tween.tween_property(modal["dim"], "color:a", 0.0, 0.14)
	tween.tween_property(modal["panel"], "modulate:a", 0.0, 0.14)
	tween.chain().tween_callback(layer.queue_free)


static func modal_title(content: VBoxContainer, text: String, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var title := label(text, "H1Label", align, true)
	content.add_child(title)
	return title


static func modal_body(content: VBoxContainer, text: String) -> Label:
	var body := label(text, "BodyLabel", HORIZONTAL_ALIGNMENT_LEFT, true)
	content.add_child(body)
	return body


static func modal_buttons(content: VBoxContainer) -> HBoxContainer:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(spacer)
	var row := hbox(14, BoxContainer.ALIGNMENT_CENTER)
	content.add_child(row)
	return row


static func modal_button(row: HBoxContainer, text: String, primary: bool, on_press: Callable) -> Button:
	var b := button(text, "", "PrimaryButton" if primary else "GhostButton", 84)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if on_press.is_valid():
		b.pressed.connect(on_press)
	row.add_child(b)
	return b


static func rarity_variation(rarity: String) -> String:
	var key := PrizeRarity.normalize(rarity)
	return "Rarity%sLabel" % key.capitalize()


static func rarity_badge(rarity: String) -> PanelContainer:
	var key := PrizeRarity.normalize(rarity)
	var tint := PrizeRarity.color(key)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", style(Color(0.02, 0.01, 0.04, 0.92), 4, tint, 2))
	badge.custom_minimum_size = Vector2(150, 38)
	var text := label(PrizeRarity.label(key), rarity_variation(key), HORIZONTAL_ALIGNMENT_CENTER)
	badge.add_child(text)
	return badge


static func apply_jackpot_shader(target: Label, speed: float = 3.0) -> void:
	var path := "res://scenes/ui/shaders/jackpot_gold.gdshader"
	if not ResourceLoader.exists(path):
		return
	var shader: Variant = load(path)
	if not (shader is Shader):
		return
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("speed", 0.0 if AppSettings.reduce_motion else speed)
	material.set_shader_parameter("gold", GOLD_LIGHT)
	material.set_shader_parameter("hot_pink", HOT_PINK)
	target.material = material


static func prize_preview(prize: Dictionary, width: float = 220.0) -> Control:
	var holder := CenterContainer.new()
	holder.custom_minimum_size = Vector2(width, width * 0.75)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var prize_id := str(prize.get("id", ""))
	if str(prize.get("category", "")) == "tileset":
		var row := hbox(12, BoxContainer.ALIGNMENT_CENTER)
		holder.add_child(row)
		row.add_child(tile_art(prize_id, "dragon_red", width * 0.42))
		row.add_child(tile_art(prize_id, "flower_0", width * 0.42))
		return holder
	var path := str(prize.get("texture", StoreCatalog.background_texture_path(prize_id)))
	if ResourceLoader.exists(path):
		var tex := TextureRect.new()
		tex.texture = load(path)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.custom_minimum_size = holder.custom_minimum_size
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(tex)
	return holder
