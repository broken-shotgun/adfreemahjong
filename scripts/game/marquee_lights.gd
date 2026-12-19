class_name MarqueeLights
extends Control

var intensity := 0.15
var fever := false

var _time := 0.0
var _points := PackedVector2Array()
var _radius := 3.5
var _spacing := 30.0
var _inset := 7.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 1500
	resized.connect(_rebuild)
	_rebuild()


func set_heat(value: float, is_fever: bool) -> void:
	intensity = clampf(value, 0.0, 1.0)
	fever = is_fever
	queue_redraw()


func _process(delta: float) -> void:
	if AppSettings.reduce_motion:
		return
	_time += delta
	if intensity > 0.02 or fever:
		queue_redraw()


func _rebuild() -> void:
	_points = PackedVector2Array()
	if size.x < 24.0 or size.y < 24.0:
		return
	_spacing = clampf(size.x * 0.032, 22.0, 40.0)
	var min_x := _inset
	var max_x := size.x - _inset
	var min_y := _inset
	var max_y := size.y - _inset
	var x := min_x
	while x <= max_x:
		_points.append(Vector2(x, min_y))
		x += _spacing
	x = min_x + _spacing * 0.5
	while x <= max_x:
		_points.append(Vector2(x, max_y))
		x += _spacing
	var y := min_y + _spacing
	while y < max_y:
		_points.append(Vector2(min_x, y))
		_points.append(Vector2(max_x, y))
		y += _spacing
	queue_redraw()


func _draw() -> void:
	if _points.is_empty():
		_rebuild()
		if _points.is_empty():
			return
	var gold := Color("#ffd75e")
	var red := Color("#a30f27")
	for i in range(_points.size()):
		var pulse := 0.5
		if not AppSettings.reduce_motion:
			pulse = 0.5 + 0.5 * sin(_time * (6.0 if fever else 4.2) - float(i) * 0.55)
		var base := gold if i % 2 == 0 else red
		var alpha := 0.22 + intensity * 0.55 + pulse * intensity * 0.35
		var col := base
		if fever:
			alpha = 0.45 + pulse * 0.55
			col = base.lerp(gold if base == red else red, pulse * 0.7)
		else:
			col = base.lerp(Color("#f4e3b2"), 0.18 + (1.0 - intensity) * 0.12)
		var radius := _radius * (0.95 + intensity * 1.0 + (0.45 if fever else 0.0) + pulse * (0.25 if fever else 0.08))
		draw_circle(_points[i], radius + 2.5, Color(col.r, col.g, col.b, clampf(alpha * 0.35, 0.0, 1.0)))
		draw_circle(_points[i], radius, Color(col.r, col.g, col.b, clampf(alpha, 0.0, 1.0)))
