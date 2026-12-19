class_name MiniLayout
extends Control

const BASE_COLOR := Color("#0d5c43")
const TILE_COLOR := Color("#f4e3b2")
const EDGE_COLOR := Color("#c69c3a")
const TEXTURE_SIZE := 256

static var _texture_cache: Dictionary = {}

var layout: LayoutData
var base_color := BASE_COLOR
var tile_color := TILE_COLOR
var _texture: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	resized.connect(queue_redraw)


func set_layout(value: LayoutData) -> void:
	layout = value
	_texture = texture_for(layout)
	queue_redraw()


static func texture_for(value: LayoutData) -> Texture2D:
	if value == null or value.slots.is_empty():
		return null
	if _texture_cache.has(value.id):
		return _texture_cache[value.id]
	var bounds := value.bounds()
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return null
	var image := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var pad := 8.0
	var unit := minf((TEXTURE_SIZE - pad * 2.0) / bounds.size.x, (TEXTURE_SIZE - pad * 2.0) / bounds.size.y)
	var origin := (Vector2(TEXTURE_SIZE, TEXTURE_SIZE) - bounds.size * unit) * 0.5
	var order: Array = []
	for i in range(value.slots.size()):
		order.append(i)
	order.sort_custom(func(a: int, c: int) -> bool:
		var sa: Dictionary = value.slots[a]
		var sc: Dictionary = value.slots[c]
		if int(sa["z"]) == int(sc["z"]):
			return float(sa["y"]) < float(sc["y"])
		return int(sa["z"]) < int(sc["z"])
	)
	for index in order:
		var slot: Dictionary = value.slots[index]
		var z := int(slot["z"])
		var top_left := origin + (Vector2(float(slot["x"]), float(slot["y"])) + Vector2(0.08, 0.24)) * unit
		var rect := Rect2i(
			Vector2i(roundi(top_left.x), roundi(top_left.y)),
			Vector2i(maxi(1, roundi(1.84 * unit)), maxi(1, roundi(1.52 * unit)))
		)
		var shadow := Rect2i(rect.position + Vector2i(0, maxi(1, roundi(unit * 0.3))), rect.size)
		image.fill_rect(_clip(shadow), Color(0, 0, 0, 0.32))
		var color := BASE_COLOR.lightened(minf(0.28, z * 0.08))
		image.fill_rect(_clip(rect), color)
		# champagne face hint + gold rail for a richer preview
		image.fill_rect(_clip(Rect2i(rect.position + Vector2i(1, 1), Vector2i(maxi(1, rect.size.x - 2), maxi(1, rect.size.y - 2)))), color.lerp(TILE_COLOR, 0.18))
		if z > 0:
			image.fill_rect(_clip(Rect2i(rect.position, Vector2i(rect.size.x, maxi(1, roundi(unit * 0.12))))), EDGE_COLOR)
			image.fill_rect(_clip(Rect2i(rect.position, Vector2i(1, rect.size.y))), EDGE_COLOR.darkened(0.2))
	var texture := ImageTexture.create_from_image(image)
	_texture_cache[value.id] = texture
	return texture


static func _clip(rect: Rect2i) -> Rect2i:
	return rect.intersection(Rect2i(0, 0, TEXTURE_SIZE, TEXTURE_SIZE))


func _draw() -> void:
	if _texture != null:
		draw_texture_rect(_texture, Rect2(Vector2.ZERO, size), false)
