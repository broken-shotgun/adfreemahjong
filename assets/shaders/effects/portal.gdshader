// Swirling Portal (2D, procedural, open / close) — Pixel Dreamer Studio · MIT
// Source: https://godotshaders.com/shader/swirling-portal-2d-procedural-open-close/
// canvas_item shader: put it on a ColorRect / Sprite2D / TextureRect. No textures needed.
// Spiral arms + energy clouds + sparks pulled into the centre, glowing rim, dark core.
shader_type canvas_item;

uniform vec4 color_outer : source_color = vec4(0.62, 0.28, 1.0, 1.0);
uniform vec4 color_inner : source_color = vec4(0.25, 0.9, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.01, 0.0, 0.035, 1.0);
uniform float radius : hint_range(0.05, 0.5) = 0.38;
uniform float squash : hint_range(0.5, 2.0) = 1.0;
uniform float core_size : hint_range(0.0, 0.9) = 0.26;
uniform float twist : hint_range(-2.0, 2.0) = 0.5;
uniform int arms : hint_range(1, 8) = 3;
uniform float flow_speed : hint_range(-3.0, 3.0) = 0.6667;
uniform float energy : hint_range(0.0, 3.0) = 1.3;
uniform float rim_width : hint_range(0.0, 0.3) = 0.07;
uniform float glow_size : hint_range(0.0, 1.0) = 0.22;
uniform float spark_amount : hint_range(0.0, 1.0) = 0.55;
uniform float appear : hint_range(0.0, 1.0) = 1.0;

const float NP = 6.0;
const float NQ = 2.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float pnoise(vec2 p, vec2 per) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(mod(i, per));
	float b = hash(mod(i + vec2(1.0, 0.0), per));
	float c = hash(mod(i + vec2(0.0, 1.0), per));
	float d = hash(mod(i + vec2(1.0, 1.0), per));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p, vec2 per) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * pnoise(p, per);
		p *= 2.0;
		per *= 2.0;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	float open = smoothstep(0.0, 1.0, appear);
	float flash = 4.0 * open * (1.0 - open);
	vec2 p = UV - 0.5;
	p.y /= squash;
	float R = max(radius * mix(0.15, 1.0, open), 1e-4);
	float r = length(p) / R;
	float ang = atan(p.y, p.x) / TAU;
	float t = mod(TIME * flow_speed, NQ);
	float sv = log(max(r, 1e-3)) + t;
	float q = ang + twist * sv + (1.0 - open) * 0.6;

	float n = fbm(vec2(q * NP, sv * 2.0), vec2(NP, NQ * 2.0));
	float n2 = fbm(vec2(q * NP * 2.0 + 3.1, sv * 3.0), vec2(NP * 2.0, NQ * 3.0));
	float arm = 0.5 + 0.5 * sin(TAU * (q * float(arms) + 0.35 * n));
	arm = pow(arm, 2.5);
	float swirl = clamp(n * 1.25 * (0.35 + 0.9 * arm) + n2 * 0.25, 0.0, 1.5);

	vec2 sc = vec2(q * 24.0, sv * 4.0);
	vec2 cell = floor(sc);
	vec2 f = fract(sc);
	float h = hash(mod(cell, vec2(24.0, NQ * 4.0)) + 7.0);
	vec2 jit = vec2(hash(mod(cell, vec2(24.0, NQ * 4.0)) + 1.7), hash(mod(cell, vec2(24.0, NQ * 4.0)) + 4.3));
	jit = 0.25 + 0.5 * jit;
	vec2 dd = (f - jit) * vec2(TAU / 24.0, 0.25);
	dd.y /= 3.0;
	float spark = step(h, spark_amount) * (1.0 - smoothstep(0.0, 0.045, length(dd)));
	spark *= (1.0 - smoothstep(1.2, 1.9, r)) * smoothstep(core_size, core_size + 0.25, r);

	float wob = (n2 - 0.5) * 0.12;
	float inside = 1.0 - smoothstep(1.0 + wob - 0.02, 1.0 + wob + 0.02, r);
	float rim = exp(-pow((r - 1.0 - wob) / max(rim_width, 1e-3), 2.0));
	float glow = (1.0 - inside) * exp(-max(r - 1.0, 0.0) / max(glow_size, 1e-3)) * 0.55;
	float core = 1.0 - smoothstep(core_size * 0.55, core_size + 0.18, r);

	vec3 body = mix(color_inner.rgb, color_outer.rgb, smoothstep(0.15, 1.0, r));
	vec3 col = body * swirl * (0.3 + 0.9 * smoothstep(0.0, 1.0, r)) * inside;
	col = mix(col, core_color.rgb, core * core_color.a * inside);
	col += color_outer.rgb * glow;
	col += mix(color_outer.rgb, vec3(1.0), 0.25) * rim * (0.85 + flash * 1.5);
	col += mix(color_inner.rgb, vec3(1.0), 0.6) * spark * 1.4;
	col *= energy;

	float edge_fade = 1.0 - smoothstep(0.36, 0.5, length(UV - 0.5));
	col *= edge_fade;
	float alpha = max(inside, max(rim, max(glow, spark))) * edge_fade;
	alpha *= smoothstep(0.0, 0.08, open);
	COLOR = vec4(col, clamp(alpha, 0.0, 1.0));
}
