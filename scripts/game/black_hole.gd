class_name BlackHole
extends ColorRect

const SHADER := preload("res://assets/shaders/effects/portal.gdshader")

var appear: float:
	get:
		return _appear
	set(value):
		_appear = clampf(value, 0.0, 1.0)
		if _material != null:
			_material.set_shader_parameter("appear", _appear)
var active := false

var _material: ShaderMaterial
var _appear := 0.0
var _hold := 1.15
var _tween: Tween


func _ready() -> void:
	color = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 0
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	material = _material
	resized.connect(_sync_aspect)
	_sync_aspect()
	visible = false


func open(power: float, tint: Color = Color(0.55, 0.25, 1.0)) -> void:
	active = true
	visible = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	# Vegas retint: violet/sapphire portal with a warm gold rim bias.
	var casino_tint := tint.lerp(Color("#a855f7"), 0.35).lerp(Color("#3d7bff"), 0.15)
	var outer := casino_tint.darkened(0.25)
	var inner := casino_tint.lerp(Color("#ffd75e"), 0.25).lightened(0.28)
	if outer == Color.WHITE:
		outer = Color("#2a0713")
	if _material != null:
		var strength := minf(power, 2.0)
		_material.set_shader_parameter("color_outer", outer)
		_material.set_shader_parameter("color_inner", inner)
		_material.set_shader_parameter("core_color", Color("#0b0812"))
		_material.set_shader_parameter("arms", int(5.0 + strength * 2.0))
		_material.set_shader_parameter("twist", 0.45 + strength * 0.18)
		_material.set_shader_parameter("flow_speed", 0.0 if AppSettings.reduce_motion else 0.55 + strength * 0.22)
		_material.set_shader_parameter("energy", 1.05 + strength * 0.14)
		_material.set_shader_parameter("spark_amount", 0.0 if AppSettings.reduce_motion else 0.45 + strength * 0.15)
		_material.set_shader_parameter("core_size", 0.3)
		_material.set_shader_parameter("rim_width", 0.07)
		_material.set_shader_parameter("radius", 0.38 + strength * 0.025)
		_material.set_shader_parameter("glow_size", 0.22)
	_sync_aspect()
	_hold = 0.7 if AppSettings.reduce_motion else 1.15
	appear = 0.0
	_tween = create_tween()
	if AppSettings.reduce_motion:
		appear = 1.0
		_tween.tween_interval(_hold)
		_tween.tween_property(self, "appear", 0.0, 0.3)
	else:
		_tween.tween_property(self, "appear", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
		_tween.tween_interval(_hold)
		_tween.tween_property(self, "appear", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_finish)


func close() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_finish()


func _sync_aspect() -> void:
	if _material == null:
		return
	var aspect := size.y / maxf(size.x, 1.0)
	_material.set_shader_parameter("squash", clampf(aspect, 0.5, 2.0))


func _finish() -> void:
	active = false
	visible = false
	appear = 0.0
