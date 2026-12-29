class_name BoardView
extends Control

signal tile_pressed(tile: MahjongTile)
signal tile_drag_started(tile: MahjongTile)
signal tile_drag_ended(tile: MahjongTile, global_pos: Vector2)

const FELT := Color("#0d3f2f")
const FELT_SHADOW := Color("#0b0812")
const RAIL := UI.GOLD
const RAIL_INNER := Color("#2a0713")

var model: BoardModel
var layout: LayoutData
var theme_id := "ivory"

var views: Dictionary = {}
var marquee: MarqueeLights
var black_hole: BlackHole
var _tile_size := Vector2(80, 106)
var _hint_ids: Array = []
var _match_ids: Array = []
var _drag_view: TileView


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	resized.connect(_on_resized)


func _on_resized() -> void:
	_layout_tiles()
	queue_redraw()


func build(model_: BoardModel, layout_: LayoutData, theme_id_: String) -> void:
	model = model_
	layout = layout_
	theme_id = theme_id_
	_hint_ids.clear()
	_match_ids.clear()
	for child in get_children():
		child.queue_free()
	views.clear()
	marquee = null
	black_hole = null
	if model == null or layout == null:
		return

	var base_texture: Texture2D = load(StoreCatalog.base_texture_path(theme_id))
	for tile in model.tiles:
		var view := TileView.new()
		view.setup(tile, base_texture, theme_id)
		view.pressed.connect(_on_view_pressed)
		view.drag_started.connect(_on_view_drag_started)
		view.drag_ended.connect(_on_view_drag_ended)
		add_child(view)
		views[tile.slot_id] = view
		if not model.present[tile.slot_id]:
			view.visible = false

	marquee = MarqueeLights.new()
	add_child(marquee)
	marquee.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_layout_tiles()
	update_free_state()
	call_deferred("_layout_tiles")


func open_black_hole(power: float, tint: Color) -> void:
	if black_hole == null or not is_instance_valid(black_hole):
		black_hole = BlackHole.new()
		add_child(black_hole)
		move_child(black_hole, 0)
		black_hole.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black_hole.open(power, tint)


func select_tile(tile: MahjongTile) -> void:
	if tile == null:
		clear_matches()
	var selected_id := -1
	if tile != null:
		selected_id = tile.slot_id
	for slot_id in views.keys():
		var view: TileView = views[slot_id]
		view.set_selected(int(slot_id) == selected_id)


func update_free_state() -> void:
	if model == null:
		return
	for slot_id in views.keys():
		if not model.present[int(slot_id)]:
			continue
		var view: TileView = views[slot_id]
		if not view.visible:
			view.visible = true
			view.modulate = Color.WHITE
			view.scale = Vector2.ONE
		view.set_free(model.is_free(model.get_tile(int(slot_id))))


func remove_pair(a: MahjongTile, b: MahjongTile) -> void:
	clear_matches()
	_remove_one(a)
	_remove_one(b)


func restore_pair(a: MahjongTile, b: MahjongTile) -> void:
	_restore_one(a)
	_restore_one(b)


func refresh_faces(animate: bool = true) -> void:
	if model == null:
		return
	for slot_id in views.keys():
		if not model.present[int(slot_id)]:
			continue
		var view: TileView = views[slot_id]
		var tile: MahjongTile = model.get_tile(int(slot_id))
		view.set_face(tile.face_id, animate)


func show_hint(pair: Array) -> void:
	clear_hint()
	for tile in pair:
		var view: TileView = views.get(tile.slot_id)
		if view != null:
			view.set_hint(true)
			_hint_ids.append(tile.slot_id)


func clear_hint() -> void:
	for slot_id in _hint_ids:
		var view: TileView = views.get(slot_id)
		if view != null:
			view.set_hint(false)
	_hint_ids.clear()


func show_matches(tiles: Array) -> void:
	clear_matches()
	for tile in tiles:
		var view: TileView = views.get(tile.slot_id)
		if view != null:
			view.set_match_hint(true)
			_match_ids.append(tile.slot_id)


func clear_matches() -> void:
	for slot_id in _match_ids:
		var view: TileView = views.get(slot_id)
		if view != null:
			view.set_match_hint(false)
	_match_ids.clear()


func shake(tile: MahjongTile) -> void:
	var view: TileView = views.get(tile.slot_id)
	if view != null:
		view.shake()


func set_heat(value: float, fever: bool) -> void:
	if marquee != null and is_instance_valid(marquee):
		marquee.set_heat(value, fever)


func tile_center(tile: MahjongTile) -> Vector2:
	var view: TileView = views.get(tile.slot_id)
	if view == null:
		return size * 0.5
	return view.position + view.size * 0.5


func _remove_one(tile: MahjongTile) -> void:
	var view: TileView = views.get(tile.slot_id)
	if view != null:
		view.remove_animated()


func _restore_one(tile: MahjongTile) -> void:
	var view: TileView = views.get(tile.slot_id)
	if view == null:
		return
	view.set_face(tile.face_id, false)
	view.restore_animated()


func _on_view_pressed(tile: MahjongTile) -> void:
	tile_pressed.emit(tile)


func _on_view_drag_started(tile: MahjongTile) -> void:
	_drag_view = views.get(tile.slot_id)
	tile_drag_started.emit(tile)


func _on_view_drag_ended(tile: MahjongTile, global_pos: Vector2) -> void:
	var view: TileView = views.get(tile.slot_id)
	_drag_view = null
	if view != null and is_instance_valid(view):
		view.end_drag(false)
		_layout_tiles()
	tile_drag_ended.emit(tile, global_pos)


func _process(_delta: float) -> void:
	if _drag_view != null and is_instance_valid(_drag_view) and _drag_view.is_dragging():
		_drag_view.drag_to_global(get_global_mouse_position())


func cancel_drag(commit: bool = false) -> void:
	if _drag_view != null and is_instance_valid(_drag_view):
		_drag_view.end_drag(commit)
		_layout_tiles()
		update_free_state()
	_drag_view = null


func _tile_unit_w() -> float:
	return LayoutData.TILE_W_UNITS


func _tile_unit_h() -> float:
	return LayoutData.TILE_H_UNITS


func _board_pixel_size() -> Vector2:
	var bounds := layout.bounds()
	return Vector2(
		bounds.size.x / _tile_unit_w() * _tile_size.x,
		bounds.size.y / _tile_unit_h() * _tile_size.y
	)


func _draw() -> void:
	if model == null or layout == null or size.x < 8.0 or size.y < 8.0:
		return
	var bounds := layout.bounds()
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return
	var pad := minf(10.0, size.x * 0.015)
	var board_size := _board_pixel_size()
	var origin := _board_origin(bounds)
	var rect := Rect2(origin - Vector2(pad * 2.2, pad * 2.2), board_size + Vector2(pad * 4.4, pad * 4.4))
	var rail := Rect2(rect.position - Vector2(4.0, 4.0), rect.size + Vector2(8.0, 8.0))
	draw_rect(rail, Color(RAIL, 0.95), true, -1.0, true)
	draw_rect(rail, Color(UI.GOLD_LIGHT, 0.95), false, 2.0, true)
	draw_rect(rect, RAIL_INNER, true, -1.0, true)
	var felt_top := FELT.lightened(0.08)
	var felt_bottom := FELT_SHADOW.darkened(0.05)
	var felt_rect := Rect2(rect.position + Vector2(6.0, 6.0), rect.size - Vector2(12.0, 12.0))
	draw_rect(felt_rect, felt_bottom, true, -1.0, true)
	draw_rect(Rect2(felt_rect.position, Vector2(felt_rect.size.x, felt_rect.size.y * 0.55)), Color(felt_top, 0.92), true, -1.0, true)
	draw_rect(felt_rect, Color(RAIL, 0.65), false, 2.0, true)
	draw_arc(felt_rect.position + felt_rect.size * 0.5, minf(felt_rect.size.x, felt_rect.size.y) * 0.22, 0.0, TAU, 48, Color(UI.GOLD_LIGHT, 0.08), 2.0, true)
	var inset := Rect2(felt_rect.position + Vector2(10.0, 10.0), felt_rect.size - Vector2(20.0, 20.0))
	draw_rect(inset, Color(UI.GOLD_LIGHT, 0.08), false, 1.0, true)


func _board_origin(bounds: Rect2) -> Vector2:
	var board_size := _board_pixel_size()
	var origin := (size - board_size) * 0.5
	# If large tiles overflow the view (small screens / dense layouts), pin to top-left
	# so the board stays reachable/visible instead of being centered off-screen.
	if board_size.x > size.x:
		origin.x = 8.0
	if board_size.y > size.y:
		origin.y = 8.0
	return origin


func _layout_tiles() -> void:
	if model == null or layout == null:
		return
	if size.x < 8.0 or size.y < 8.0:
		return
	var bounds := layout.bounds()
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return

	var pad := minf(8.0, size.x * 0.01) if AppSettings.large_tiles else minf(10.0, size.x * 0.015)
	var available := size - Vector2(pad, pad) * 2.0
	var unit_w := _tile_unit_w()
	var unit_h := _tile_unit_h()
	var fit_w := minf(
		available.x / (bounds.size.x / unit_w),
		(available.y / (bounds.size.y / unit_h)) * 0.75
	)
	var tile_w := fit_w
	if AppSettings.large_tiles:
		tile_w = minf(fit_w * 1.16, fit_w + 20.0)
	# Bigger, easier-to-read tiles; may overflow on dense layouts (scroll handles it).
	var min_w := 62.0 if AppSettings.large_tiles else 50.0
	tile_w = clampf(tile_w, minf(min_w, fit_w), maxf(fit_w, min_w))
	var tile_h := tile_w * 4.0 / 3.0
	_tile_size = Vector2(tile_w, tile_h)

	var board_size := _board_pixel_size()
	var overflow := board_size.x > available.x + 2.0 or board_size.y > available.y + 2.0
	custom_minimum_size = (board_size + Vector2(24, 24)) if overflow else Vector2.ZERO
	var origin := _board_origin(bounds)

	for tile in model.tiles:
		var view: TileView = views.get(tile.slot_id)
		if view == null:
			continue
		var local := Vector2(
			(tile.x - bounds.position.x) / unit_w * tile_w,
			(tile.y - bounds.position.y) / unit_h * tile_h
		)
		view.size = _tile_size
		view.set_board_position(origin + local)
		view.z_index = tile.z * 200 + int(tile.y) * 2 + int(tile.x)
