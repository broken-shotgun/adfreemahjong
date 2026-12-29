class_name LayoutData
extends RefCounted

const EPS := 0.001
# Grid units per tile. Tiles are 2 units wide x 3 units high, so they can
# stack off-center in a pyramid (half-width / third-height offsets).
const TILE_W_UNITS := 2.0
const TILE_H_UNITS := 3.0

var id: String = ""
var display_name: String = ""
var slots: Array = []
var covered_by: Array = []
var left_blockers: Array = []
var right_blockers: Array = []
var build_errors: Array = []
var _bounds: Rect2 = Rect2()


static func from_dict(data: Dictionary) -> LayoutData:
	var layout := LayoutData.new()
	layout.id = str(data.get("id", "layout"))
	layout.display_name = str(data.get("name", layout.id))
	var raw_slots: Variant = data.get("slots", [])
	if raw_slots is Array:
		for i in range(raw_slots.size()):
			var raw: Variant = raw_slots[i]
			if raw is Dictionary:
				layout.slots.append({
					"slot_id": i,
					"x": float(raw.get("x", 0.0)),
					"y": float(raw.get("y", 0.0)),
					"z": int(raw.get("z", 0)),
				})
	layout._build_adjacency()
	return layout


func _build_adjacency() -> void:
	var n := slots.size()
	covered_by.resize(n)
	left_blockers.resize(n)
	right_blockers.resize(n)
	for i in range(n):
		covered_by[i] = []
		left_blockers[i] = []
		right_blockers[i] = []

	var min_x := INF
	var min_y := INF
	var max_x := -INF
	var max_y := -INF

	for i in range(n):
		var a: Dictionary = slots[i]
		min_x = minf(min_x, a["x"])
		min_y = minf(min_y, a["y"])
		max_x = maxf(max_x, a["x"] + TILE_W_UNITS)
		max_y = maxf(max_y, a["y"] + TILE_H_UNITS)
		for j in range(i + 1, n):
			var b: Dictionary = slots[j]
			var dx: float = b["x"] - a["x"]
			var dy: float = b["y"] - a["y"]
			var overlap := absf(dx) < TILE_W_UNITS - EPS and absf(dy) < TILE_H_UNITS - EPS
			if overlap:
				if a["z"] == b["z"]:
					build_errors.append("Overlap on layer %d between slots %d and %d" % [a["z"], i, j])
				elif b["z"] > a["z"]:
					covered_by[i].append(j)
				else:
					covered_by[j].append(i)
			elif a["z"] == b["z"] and absf(dy) < TILE_H_UNITS - EPS and absf(absf(dx) - TILE_W_UNITS) < EPS:
				if dx > 0.0:
					right_blockers[i].append(j)
					left_blockers[j].append(i)
				else:
					left_blockers[i].append(j)
					right_blockers[j].append(i)

	if n > 0:
		_bounds = Rect2(min_x, min_y, max_x - min_x, max_y - min_y)


func validate() -> Array:
	var errors := build_errors.duplicate()
	if slots.is_empty():
		errors.append("Layout has no slots")
	elif slots.size() % 2 != 0:
		errors.append("Layout tile count must be even (got %d)" % slots.size())
	if slots.size() > 144:
		errors.append("Layout exceeds 144 tiles (got %d)" % slots.size())
	if slots.size() < 2:
		errors.append("Layout needs at least two tiles")
	return errors


func bounds() -> Rect2:
	return _bounds


func center() -> Vector2:
	return _bounds.position + _bounds.size * 0.5


func slot_position(index: int) -> Vector2:
	var slot: Dictionary = slots[index]
	return Vector2(slot["x"], slot["y"])


func max_layer() -> int:
	var highest := 0
	for slot in slots:
		highest = maxi(highest, int(slot["z"]))
	return highest
