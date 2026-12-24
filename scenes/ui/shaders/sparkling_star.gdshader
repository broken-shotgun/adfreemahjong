/*
CC0 — Adapted from "[2D] Sparkling star effect ver 2.1"
Source: https://godotshaders.com/shader/2d-sparkling-star-effect-ver-2-0/
*/
shader_type canvas_item;
render_mode blend_add;

uniform vec4 color : source_color = vec4(1.0, 0.95, 0.75, 1.0);
uniform float scale : hint_range(0.1, 10000.0, 0.1) = 6500.0;
uniform float circle_ratio : hint_range(0.0, 100.0, 0.1) = 0.0;
uniform float decay_magnitude : hint_range(0.0, 1.0, 0.01) = 0.12;
uniform float rotate_speed : hint_range(-1000.0, 1000.0, 0.01) = 0.6;
uniform float time_speed : hint_range(-1000.0, 1000.0, 0.01) = 1.0;
uniform float frequency_base : hint_range(0.0, 10.0, 0.01) = 1.0;
uniform float frequency_disturbance_scale : hint_range(0.0, 10.0, 0.01) = 0.0;
uniform float intensity = 1.0;
uniform bool stop_shine = false;

float onedx(float x) {
	if (abs(x) < 0.0001) {
		return 1.0;
	}
	return 1.0 / x;
}

float onedx2(float x) {
	return onedx(x) * onedx(x);
}

float getBetaW(float x, float f, float size) {
	return size * x * 3.1415926 / f;
}

float getBetaH(float y, float f, float size) {
	return size * y * 3.1415926 / f;
}

float getI(vec2 uv, float f, vec2 SIZE) {
	return onedx2(getBetaW(uv.x, f, SIZE.x)) * onedx2(getBetaH(uv.y, f, SIZE.y));
}

vec2 rotate(vec2 uv, float addtheta) {
	float theta = atan(uv.y, uv.x) + addtheta;
	float r = length(uv);
	return vec2(r * cos(theta), r * sin(theta));
}

void fragment() {
	vec2 st = rotate((UV - 0.5) * scale, TIME * rotate_speed);
	float r = length(st);
	st *= pow(max(r, 0.0001), circle_ratio);

	float time = TIME * time_speed;
	float f = frequency_base + frequency_disturbance_scale * (
		3.0 * sin(time) + 2.0 * cos(time * 4.0) + 6.0 * sin(time * 2.0) + 1.0 * sin(time * 3.0)
	);
	f = stop_shine ? frequency_base : max(f, 0.01);

	float dist = distance(UV, st);
	float decay = exp(-dist * dist * decay_magnitude * decay_magnitude / max(scale, 0.01));
	decay = decay < 0.05 ? 0.0 : decay;

	float star = clamp(getI(st, f, SCREEN_PIXEL_SIZE) * decay, 0.0, 1.0) * intensity;
	COLOR = vec4(color.rgb * star, star * color.a);
}
