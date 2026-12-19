class_name FireBurst
extends TextureRect

const SHADER := preload("res://assets/shaders/fire/anime_fire_2d.gdshader")
const DRAW_TEX := preload("res://assets/shaders/fire/anime_fire.png")
const NORMAL_TEX := preload("res://assets/shaders/fire/anime_fire_2d_normal.png")
const NOISE_TEX := preload("res://assets/shaders/fire/fbm_noise.png")
const MASK_TEX := preload("res://assets/shaders/fire/mask.png")

const PALETTES := {
	"default": {
		"out_a": Color("#a30f27"),
		"out_b": Color("#c69c3a"),
		"in_a": Color("#ffd75e"),
		"in_b": Color("#f4e3b2"),
	},
	"lantern": {
		"out_a": Color("#7a081b"),
		"out_b": Color("#d64545"),
		"in_a": Color("#ffd75e"),
		"in_b": Color("#fff2c2"),
	},
	"gold": {
		"out_a": Color("#a36a12"),
		"out_b": Color("#c69c3a"),
		"in_a": Color("#ffd75e"),
		"in_b": Color("#fff5cf"),
	},
	"rainbow": {
		"out_a": Color("#a855f7"),
		"out_b": Color("#3d7bff"),
		"in_a": Color("#ff61ad"),
		"in_b": Color("#f4e3b2"),
	},
	"wind": {
		"out_a": Color("#143c9a"),
		"out_b": Color("#3d7bff"),
		"in_a": Color("#9fd3ff"),
		"in_b": Color("#f4e3b2"),
	},
	"dragon": {
		"out_a": Color("#5a0416"),
		"out_b": Color("#a30f27"),
		"in_a": Color("#ff8aa6"),
		"in_b": Color("#ffd75e"),
	},
	"jade": {
		"out_a": Color("#063a2a"),
		"out_b": Color("#0d5c43"),
		"in_a": Color("#8be0bf"),
		"in_b": Color("#f4e3b2"),
	},
	"inferno": {
		"out_a": Color("#2a0713"),
		"out_b": Color("#a30f27"),
		"in_a": Color("#ffb347"),
		"in_b": Color("#ffd75e"),
	},
}

var intensity := 1.0
var flame_duration := 1.2
var palette := "default"
var time_offset := 0.0
var flip := false

var _material: ShaderMaterial
var _configured := false


func _ready() -> void:
	texture = DRAW_TEX
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	material = _material
	_apply()


func configure(palette_name: String, power: float, duration: float, offset: float = 0.0, mirrored: bool = false) -> FireBurst:
	palette = palette_name if PALETTES.has(palette_name) else "default"
	intensity = clampf(power, 0.25, 1.6)
	if AppSettings.reduce_flashing:
		intensity *= 0.7
	flame_duration = maxf(0.2, duration)
	time_offset = offset
	flip = mirrored
	_configured = true
	if _material != null:
		_apply()
	return self


func _apply() -> void:
	if _material == null or not _configured:
		return
	var colors: Dictionary = PALETTES.get(palette, PALETTES["default"])
	_material.set_shader_parameter("draw_tex", DRAW_TEX)
	_material.set_shader_parameter("normal_tex", NORMAL_TEX)
	_material.set_shader_parameter("noise_tex", NOISE_TEX)
	_material.set_shader_parameter("mask_tex", MASK_TEX)
	_material.set_shader_parameter("color_out_a", colors["out_a"])
	_material.set_shader_parameter("color_out_b", colors["out_b"])
	_material.set_shader_parameter("color_in_a", colors["in_a"])
	_material.set_shader_parameter("color_in_b", colors["in_b"])
	_material.set_shader_parameter("intensity", intensity)
	_material.set_shader_parameter("speed", 0.0 if AppSettings.reduce_motion else 0.5 + intensity * 0.35)
	_material.set_shader_parameter("fps", 10.0 + intensity * 4.0)
	_material.set_shader_parameter("time_offset", time_offset)
	flip_h = flip
	pivot_offset = size * 0.5


func play(center: Vector2, fire_size: Vector2) -> void:
	size = fire_size
	position = center - fire_size * 0.5
	pivot_offset = fire_size * 0.5
	modulate.a = 1.0
	if AppSettings.reduce_motion:
		var hold := create_tween()
		hold.tween_interval(flame_duration * 0.5)
		hold.tween_property(self, "modulate:a", 0.0, 0.25)
		hold.tween_callback(queue_free)
		return
	scale = Vector2(0.45, 0.45)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(maxf(0.05, flame_duration - 0.5))
	tween.tween_property(self, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(queue_free)
