class_name MagicCircle
extends ColorRect

const SHADER := preload("res://assets/shaders/effects/magic_circle.gdshader")

var appear: float:
	get:
		return _appear
	set(value):
		_appear = clampf(value, 0.0, 1.0)
		if _material != null:
			_material.set_shader_parameter("appear", _appear)
var duration := 0.85

var _material: ShaderMaterial
var _configured := false
var _appear := 0.0
var _seed := 0.0
var _color := Color.WHITE
var _hot := Color.WHITE
var _rune_count := 24
var _rotation_speed := 0.06
var _intensity := 2.2
var _line_width := 0.011
var _fill_glow := 0.3
var _pulse := 0.25


func _ready() -> void:
	color = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 6
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	material = _material
	if _configured:
		_apply()


func configure(combo_id: String, tier: int, power: float, hold: float = 0.85, offset: float = 0.0) -> MagicCircle:
	_seed = float(abs(combo_id.hash()) % 997) + offset
	_color = ComboDefs.color(combo_id)
	if _color == Color.WHITE:
		_color = ComboDefs.tier_color(tier)
	# Vegas retint: keep combo identity but bias toward gold/violet/sapphire.
	var casino := Color("#ffd75e") if tier >= 4 else (Color("#a855f7") if tier >= 3 else Color("#3d7bff"))
	_color = _color.lerp(casino, 0.45)
	_hot = _color.lerp(Color("#f4e3b2"), 0.55)
	_rune_count = clampi(18 + tier * 4 + int(power * 6.0), 18, 40)
	_rotation_speed = 0.0 if AppSettings.reduce_motion else 0.05 + float(tier) * 0.012
	_intensity = 2.0 + power * 0.7 + float(tier) * 0.12
	_line_width = 0.009 + float(tier) * 0.0008
	_fill_glow = 0.22 + float(tier) * 0.04
	_pulse = 0.1 if AppSettings.reduce_flashing else 0.28
	duration = maxf(0.3, hold)
	_configured = true
	if _material != null:
		_apply()
	return self


func _apply() -> void:
	if _material == null:
		return
	_material.set_shader_parameter("appear", _appear)
	_material.set_shader_parameter("rotation_speed", _rotation_speed)
	_material.set_shader_parameter("rune_count", _rune_count)
	_material.set_shader_parameter("line_width", _line_width)
	_material.set_shader_parameter("seed", _seed)
	_material.set_shader_parameter("color", _color)
	_material.set_shader_parameter("color_hot", _hot)
	_material.set_shader_parameter("intensity", _intensity)
	_material.set_shader_parameter("fill_glow", _fill_glow)
	_material.set_shader_parameter("pulse", _pulse)


func play(center: Vector2, ring_size: float) -> void:
	size = Vector2(ring_size, ring_size)
	position = center - size * 0.5
	appear = 0.0
	if AppSettings.reduce_motion:
		appear = 1.0
		var hold := create_tween()
		hold.tween_interval(duration * 0.6)
		hold.tween_property(self, "appear", 0.0, 0.25)
		hold.tween_callback(queue_free)
		return
	var tween := create_tween()
	tween.tween_property(self, "appear", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(duration)
	tween.tween_property(self, "appear", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(queue_free)
