class_name MiniLayout
extends Control

var layout: LayoutData
var base_color := Color(0.35, 0.62, 0.5)
var tile_color := Color(0.84, 0.66, 0.29)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_layout(value: LayoutData) -> void:
	layout = value
	queue_redraw()


func _draw() -> void:
	if layout == null or layout.slots.is_empty():
		return
	var b := layout.bounds()
	if b.size.x <= 0.0 or b.size.y <= 0.0:
		return
	var unit := minf(size.x / b.size.x, size.y / b.size.y)
	var origin := (size - b.size * unit) * 0.5
	var order: Array = []
	for i in range(layout.slots.size()):
		order.append(i)
	order.sort_custom(func(a: int, c: int) -> bool:
		var sa: Dictionary = layout.slots[a]
		var sc: Dictionary = layout.slots[c]
		if int(sa["z"]) == int(sc["z"]):
			return float(sa["y"]) < float(sc["y"])
		return int(sa["z"]) < int(sc["z"])
	)
	for index in order:
		var slot: Dictionary = layout.slots[index]
		var z := int(slot["z"])
		var rect := Rect2(
			origin + (Vector2(float(slot["x"]), float(slot["y"])) + Vector2(0.08, 0.24)) * unit,
			Vector2(1.84, 1.52) * unit
		)
		var color := base_color.lightened(minf(0.22, z * 0.07))
		draw_rect(rect, Color(0, 0, 0, 0.25))
		draw_rect(rect.grow(-0.5), color)
		if z > 0:
			draw_rect(rect.grow(-0.5), tile_color * Color(1, 1, 1, 0.22), false, maxf(1.0, unit * 0.5))
