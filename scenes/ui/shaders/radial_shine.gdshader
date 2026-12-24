/*
CC0 — Adapted from "[2D]Radial Shine ver 1.0" by ohmygodUnderATK
Source: https://godotshaders.com/shader/radial-shine-ver-1-0/
*/
shader_type canvas_item;
render_mode blend_add;

uniform float shine_num = 12.0;
uniform float rotation_speed = 1.2;
uniform float light_magnitude = 1.4;
uniform float filter_distence : hint_range(0.0, 1.0) = 0.6;
uniform float filter_magnitude : hint_range(0.0, 1.0) = 0.9;
uniform float filter_minv : hint_range(0.0, 1.0) = 0.35;
uniform float cut_inner_radius : hint_range(0.0, 0.5) = 0.06;
uniform vec4 color : source_color = vec4(1.0, 0.843, 0.369, 1.0);
uniform float intensity = 1.0;
uniform sampler2D NOISE : source_color;
uniform sampler2D NOISE2 : source_color;
uniform vec2 NOISE_speed = vec2(0.0, 0.0);
uniform float NOISE_magnitude : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float d = length(centered);
	float ang = atan(centered.x, centered.y);

	vec3 rays = color.rgb * abs(sin(ang * shine_num * 0.5 + TIME * rotation_speed));
	if (NOISE_magnitude > 0.001) {
		vec2 p1 = fract(UV + NOISE_speed * TIME);
		vec2 p2 = fract(UV * 1.7 - NOISE_speed.yx * TIME);
		vec3 noise_col = mix(texture(NOISE, p1).rgb, texture(NOISE2, p2).rgb, 0.5) * color.rgb;
		rays = mix(rays, noise_col, NOISE_magnitude);
	}
	rays *= light_magnitude;

	float alpha = clamp(((1.0 - filter_distence * 0.5) - d * filter_magnitude) * light_magnitude, 0.0, 1.0);
	if (d > 0.5 || d < cut_inner_radius || (rays.r < filter_minv && rays.g < filter_minv && rays.b < filter_minv)) {
		alpha = 0.0;
	}
	COLOR = vec4(rays * intensity, alpha * intensity * color.a);
}
