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

const TUTORIAL_TEXT := "Tap two matching free tiles to clear them.\n\nA tile is free when nothing sits on top of it and at least one side is open.\n\nFlowers match any flower. Seasons match any season.\n\nMatch Rack: selecting a tile previews it on the rack; completing a pair adds both tiles. Match the same tile set in a row to fill all 6 slots for a BIG BONUS and rack combos. A different tile set resets the rack — combos and special tiles can guard it, double points, or add extra tokens. Tap the floating score for details.\n\nDrag a free tile onto the rack to lock it in, or onto a matching free tile to clear the pair.\n\nHint, Shuffle, and Undo have limited uses per level; prize boxes can grant permanent +1 upgrades. In Settings you can make text and tiles bigger, turn on High Contrast, and use the Tile Magnifier."

static var _theme: Theme


static var _theme_key := ""

static func theme() -> Theme:
	var key := _theme_cache_key()
	if _theme == null or _theme_key != key:
		_theme = _build_theme()
		_theme_key = key
	return _theme


static func invalidate_theme() -> void:
	_theme = null
	_theme_key = ""


static func _theme_cache_key() -> String:
	# AppSettings is an autoload; guard for tool/test contexts.
	if Engine.has_singleton("AppSettings") == false and not (typeof(AppSettings) == TYPE_OBJECT):
		return "default"
	return "%s|%s|%s|%s" % [str(AppSettings.text_size), str(AppSettings.large_tiles), str(AppSettings.high_contrast), str(AppSettings.tile_magnifier)]


static func _font(names: PackedStringArray, weight: int = 400) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = names
	font.font_weight = weight
	font.multichannel_signed_distance_field = true
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	return font


static func _sz(base: int, scale: float) -> int:
	return int(round(float(base) * scale))


static func _build_theme() -> Theme:
	var t := Theme.new()
	var body := _font(PackedStringArray(["Avenir Next", "Helvetica Neue", "Segoe UI", "Roboto", "Noto Sans"]), 500)
	var heading := _font(PackedStringArray(["Baskerville", "Palatino Linotype", "Georgia", "Times New Roman", "Noto Serif"]), 400)
	var heading_bold := _font(PackedStringArray(["Baskerville", "Palatino Linotype", "Georgia", "Times New Roman", "Noto Serif"]), 800)
	var scale := AppSettings.text_scale() if Engine.get_main_loop() != null else 1.0
	var hc := AppSettings.high_contrast if Engine.get_main_loop() != null else false
	var cream := Color("#FFFDF7") if hc else CREAM
	var muted := Color("#E8DCC8") if hc else Color("#D8C9AE")
	var gold := Color("#FFD966") if hc else GOLD_LIGHT
	var panel_border := Color(0.95, 0.82, 0.45, 0.95) if hc else Color(0.78, 0.61, 0.23, 0.75)
	var panel_fill := Color(0.02, 0.02, 0.04, 0.96) if hc else Color(0.055, 0.031, 0.063, 0.96)
	t.default_font = body
	t.default_font_size = _sz(32, scale)

	t.set_color("font_color", "Label", cream)
	t.set_color("font_shadow_color", "Label", TRANSPARENT)
	_label_variation(t, "TitleLabel", heading_bold, _sz(84, scale), gold, true)
	_label_variation(t, "H1Label", heading_bold, _sz(58, scale), gold)
	_label_variation(t, "H2Label", heading_bold, _sz(42, scale), cream)
	_label_variation(t, "BodyLabel", body, _sz(34, scale), cream)
	_label_variation(t, "MutedLabel", body, _sz(28, scale), muted)
	_label_variation(t, "TinyLabel", body, _sz(24, scale), muted)
	_label_variation(t, "GoldLabel", body, _sz(34, scale), gold)
	_label_variation(t, "HudLabel", heading_bold, _sz(38, scale), cream)
	_label_variation(t, "ScoreLabel", heading_bold, _sz(52, scale), gold)
	_label_variation(t, "BigScoreLabel", heading_bold, _sz(88, scale), gold, true)
	_label_variation(t, "ComboLabel", heading_bold, _sz(36, scale), gold)
	_label_variation(t, "PopupLabel", heading_bold, _sz(52, scale), gold, true)
	_label_variation(t, "MegaLabel", heading_bold, _sz(82, scale), gold, true)
	_label_variation(t, "JackpotLabel", heading_bold, _sz(60, scale), gold, true)
	_label_variation(t, "KeyCountLabel", heading_bold, _sz(76, scale), gold, true)
	_label_variation(t, "FeverLabel", heading_bold, _sz(34, scale), DANGER, true)
	_label_variation(t, "ChipLabel", body, _sz(26, scale), cream, true)
	_label_variation(t, "DangerLabel", body, _sz(32, scale), DANGER)
	_label_variation(t, "WordmarkLabel", heading_bold, _sz(104, scale), gold, true)
	_label_variation(t, "VaultTitleLabel", heading_bold, _sz(46, scale), gold, true)
	_label_variation(t, "PrizeNameLabel", heading_bold, _sz(36, scale), cream, true)
	_label_variation(t, "OddsLabel", body, _sz(24, scale), muted)
	_label_variation(t, "RarityCommonLabel", body, _sz(24, scale), PrizeRarity.color("common"), true)
	_label_variation(t, "RarityUncommonLabel", body, _sz(24, scale), PrizeRarity.color("uncommon"), true)
	_label_variation(t, "RarityRareLabel", body, _sz(24, scale), PrizeRarity.color("rare"), true)
	_label_variation(t, "RarityEpicLabel", body, _sz(24, scale), PrizeRarity.color("epic"), true)
	_label_variation(t, "RarityLegendaryLabel", body, _sz(24, scale), PrizeRarity.color("legendary"), true)

	var btn_font := _sz(34, scale)
	_button_variation(t, "Button", PANEL_LIGHT, Color(0.24, 0.14, 0.18), PANEL, cream, panel_border, 16, btn_font, 30, 20)
	_button_variation(t, "PrimaryButton", GOLD, GOLD_LIGHT, Color(0.60, 0.46, 0.16), INK, Color(1.0, 0.92, 0.70, 0.95), 14, btn_font, 32, 22, true)
	_button_variation(t, "SecondaryButton", Color(0.12, 0.07, 0.10), Color(0.20, 0.11, 0.15), Color(0.06, 0.03, 0.06), cream, panel_border, 14, btn_font, 30, 20)
	_button_variation(t, "GhostButton", Color(1, 1, 1, 0.03) if hc else TRANSPARENT, Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.18), cream, Color(panel_border.r, panel_border.g, panel_border.b, 0.55) if hc else TRANSPARENT, 12, btn_font, 24, 18)
	_button_variation(t, "CompactGhostButton", Color(1, 1, 1, 0.03) if hc else TRANSPARENT, Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.18), cream, Color(panel_border.r, panel_border.g, panel_border.b, 0.55) if hc else TRANSPARENT, 12, _sz(28, scale), 16, 14)
	_button_variation(t, "CompactPrimaryButton", GOLD, GOLD_LIGHT, Color(0.60, 0.46, 0.16), INK, Color(1.0, 0.92, 0.70, 0.95), 12, _sz(28, scale), 16, 14)
	_button_variation(t, "DangerButton", Color(0.34, 0.04, 0.09), Color(0.50, 0.06, 0.13), Color(0.22, 0.015, 0.05), cream, Color(1.0, 0.45, 0.52, 0.85), 12, btn_font, 30, 20)
	_button_variation(t, "CardButton", panel_fill, Color(0.12, 0.07, 0.12, 0.99), Color(0.04, 0.02, 0.05), cream, panel_border, 12, _sz(32, scale), 18, 18)
	_button_variation(t, "IconButton", Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.24), cream, Color(panel_border.r, panel_border.g, panel_border.b, 0.45), 14, _sz(30, scale), 10, 10)

	t.set_type_variation("CardPanel", "PanelContainer")
	t.set_stylebox("panel", "CardPanel", _padded(style(panel_fill, 14, panel_border, 2, Color(0, 0, 0, 0.45), 18, Vector2(0, 6)), 24, 24, 24, 24))
	t.set_type_variation("VaultPanel", "PanelContainer")
	t.set_stylebox("panel", "VaultPanel", _padded(style(Color(0.02, 0.02, 0.04, 0.97), 14, Color(0.72, 0.76, 0.84, 0.75), 3, Color(0, 0, 0, 0.5), 20, Vector2(0, 8)), 24, 24, 24, 24))
	t.set_type_variation("BoardPanel", "PanelContainer")
	t.set_stylebox("panel", "BoardPanel", _padded(style(Color(0.02, 0.08, 0.055, 0.86), 10, panel_border, 3), 8, 8, 8, 8))
	t.set_type_variation("HudPanel", "PanelContainer")
	t.set_stylebox("panel", "HudPanel", _padded(style(Color(0.02, 0.02, 0.05, 0.94), 14, panel_border, 2), 22, 14, 22, 14))
	t.set_type_variation("PillPanel", "PanelContainer")
	t.set_stylebox("panel", "PillPanel", _padded(style(Color(0.02, 0.02, 0.05, 0.96), 24, panel_border, 2), 18, 8, 18, 8))
	t.set_type_variation("ModalPanel", "PanelContainer")
	t.set_stylebox("panel", "ModalPanel", _padded(style(Color(0.04, 0.03, 0.06, 0.99), 16, panel_border, 2, Color(0, 0, 0, 0.55), 30, Vector2(0, 12)), 36, 34, 36, 30))
	t.set_type_variation("PreviewPanel", "PanelContainer")
	t.set_stylebox("panel", "PreviewPanel", _padded(style(Color(0.06, 0.05, 0.08, 0.85), 10, Color(panel_border.r, panel_border.g, panel_border.b, 0.65), 1), 12, 12, 12, 12))

	t.set_stylebox("background", "ProgressBar", style(Color(1, 1, 1, 0.16), 8))
	t.set_stylebox("fill", "ProgressBar", style(gold, 8))
	t.set_color("font_color", "ProgressBar", cream)
	t.set_font_size("font_size", "ProgressBar", _sz(24, scale))

	t.set_stylebox("slider", "HSlider", style(Color(1, 1, 1, 0.18), 8))
	t.set_stylebox("grabber_area", "HSlider", style(gold, 8))
	t.set_stylebox("grabber_area_highlight", "HSlider", style(GOLD_LIGHT, 8))

	t.set_color("font_color", "CheckButton", cream)
	t.set_color("font_hover_color", "CheckButton", cream)
	t.set_color("font_pressed_color", "CheckButton", gold)
	t.set_color("font_hover_pressed_color", "CheckButton", gold)
	t.set_font_size("font_size", "CheckButton", _sz(32, scale))

	t.set_stylebox("panel", "PopupPanel", style(Color(0.04, 0.03, 0.06, 0.99), 14, panel_border, 2))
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
		# A sane minimum width keeps Container minimum-size calculation from
		# wrapping the label to a single character per line and inflating layouts.
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 120.0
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
	# Apply safe-area insets only where browser/system chrome can overlap content.
	# This intentionally avoids aggressive fullscreen insets that can push UI off-screen.
	var mobile_like := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	if not mobile_like or not (root.get_viewport() is Window):
		return Vector4.ZERO
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		return Vector4.ZERO
	var window_size := DisplayServer.window_get_size()
	if window_size.x <= 0 or window_size.y <= 0 or root.size.x <= 0.0 or root.size.y <= 0.0:
		return Vector4.ZERO
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4.ZERO
	var window_pos := DisplayServer.window_get_position()
	var window_rect := Rect2i(window_pos, window_size)
	var clamped := safe.intersection(window_rect)
	if clamped.size.x <= 0 or clamped.size.y <= 0:
		return Vector4.ZERO
	# Ignore bogus/screen-space mismatches that would eat too much of the viewport.
	if clamped.size.x < int(float(window_size.x) * 0.6) or clamped.size.y < int(float(window_size.y) * 0.6):
		return Vector4.ZERO
	var safe_local := Rect2i(clamped.position - window_pos, clamped.size)
	var scale_x := root.size.x / float(window_size.x)
	var scale_y := root.size.y / float(window_size.y)
	var left := clampf(float(safe_local.position.x) * scale_x, 0.0, root.size.x * 0.2)
	var top := clampf(float(safe_local.position.y) * scale_y, 0.0, root.size.y * 0.2)
	var right := clampf(float(window_size.x - safe_local.end.x) * scale_x, 0.0, root.size.x * 0.2)
	var bottom := clampf(float(window_size.y - safe_local.end.y) * scale_y, 0.0, root.size.y * 0.2)
	# Small fallback padding for mobile web browsers where safe area can be underreported.
	if OS.has_feature("web") and top < 4.0 and bottom < 4.0:
		top = maxf(top, 10.0)
		bottom = maxf(bottom, 10.0)
	# Avoid tiny/no-op insets that can still cause rounding/layout jitter.
	if left < 2.0 and top < 2.0 and right < 2.0 and bottom < 2.0:
		return Vector4.ZERO
	return Vector4(left, top, right, bottom)


static func screen_column(root: Control, max_width: float = 1040.0, margin_y: float = 40.0) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 20)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(col)
	var update := func() -> void:
		var viewport_width := root.size.x
		var viewport_height := root.size.y
		if viewport_width <= 0.0 or viewport_height <= 0.0:
			var vr := root.get_viewport_rect().size
			viewport_width = vr.x
			viewport_height = vr.y
		var insets := safe_insets(root)
		var usable_width := maxf(1.0, viewport_width - insets.x - insets.z)
		var usable_height := maxf(1.0, viewport_height - insets.y - insets.w)
		var narrow := usable_width < 700.0
		var short := usable_height < 900.0
		var side_margin := 8.0 if usable_width < 520.0 else (14.0 if narrow else 32.0)
		var width := minf(max_width, usable_width - side_margin * 2.0)
		width = maxf(width, minf(usable_width - 8.0, 280.0))
		var side_space := maxf(4.0, (usable_width - width) * 0.5)
		var top_margin := margin_y
		if short:
			top_margin = minf(top_margin, 10.0)
		elif narrow:
			top_margin = minf(top_margin, 18.0)
		var bottom_margin := 8.0 if short else minf(top_margin, 20.0)
		col.offset_left = insets.x + side_space
		col.offset_right = -(insets.z + side_space)
		col.offset_top = insets.y + top_margin
		col.offset_bottom = -(insets.w + bottom_margin)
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


static func refresh_theme_for_tree(root: Control) -> void:
	invalidate_theme()
	var t := theme()
	root.theme = t
	root.propagate_call("update_theme")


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

	var scroll := ScrollContainer.new()
	configure_scroll(scroll)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.add_child(scroll)

	var content := vbox(18)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)

	var update := func() -> void:
		if not is_instance_valid(layer) or not is_instance_valid(panel) or not is_instance_valid(scroll):
			return
		var insets := safe_insets(root)
		var viewport_size := root.size
		if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
			viewport_size = root.get_viewport_rect().size
		var max_w := maxf(240.0, viewport_size.x - insets.x - insets.z - 24.0)
		var target_w := minf(float(width), max_w)
		panel.custom_minimum_size = Vector2(target_w, 0.0)
		var max_h := maxf(160.0, viewport_size.y - insets.y - insets.w - 24.0)
		# Allow the content to decide height, but cap the scroll area to the viewport.
		var panel_overhead := 80.0
		var desired := content.get_combined_minimum_size().y
		scroll.custom_minimum_size.y = clampf(desired, 0.0, maxf(120.0, max_h - panel_overhead))
		panel.custom_minimum_size.y = minf(max_h, panel.get_combined_minimum_size().y)

	root.resized.connect(update)
	panel.resized.connect(update)
	content.resized.connect(update)
	update.call()
	update.call_deferred()

	dim.color.a = 0.0
	panel.modulate.a = 0.0
	var tween := layer.create_tween()
	tween.set_parallel(true)
	tween.tween_property(dim, "color:a", 0.78, 0.18)
	tween.tween_property(panel, "modulate:a", 1.0, 0.2)
	return {"layer": layer, "dim": dim, "panel": panel, "scroll": scroll, "content": content}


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


static func modal_buttons(content: VBoxContainer) -> VBoxContainer:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(spacer)
	var row := vbox(10, BoxContainer.ALIGNMENT_CENTER)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(row)
	return row


static func modal_button(row: Container, text: String, primary: bool, on_press: Callable) -> Button:
	var b := button(text, "", "PrimaryButton" if primary else "GhostButton", 76)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.x = 0.0
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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
	if str(prize.get("category", "")) == "helper":
		var path := str(prize.get("icon", prize.get("asset_path", "")))
		if ResourceLoader.exists(path):
			var icon := TextureRect.new()
			icon.texture = load(path)
			icon.expand_mode = TextureRect.EXPAND_KEEP_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size = Vector2(width * 0.42, width * 0.42)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(icon)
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
