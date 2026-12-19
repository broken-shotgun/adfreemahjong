shader_type canvas_item;

// Animated gold sweep for score and multiplier text.
uniform float speed = 3.0;
uniform vec4 gold: source_color = vec4(1.0, 0.82, 0.18, 1.0);
uniform vec4 hot_pink: source_color = vec4(1.0, 0.38, 0.68, 1.0);

void fragment() {
	float wave = sin(UV.x * 7.0 - TIME * speed) * 0.5 + 0.5;
	float sparkle = pow(max(0.0, sin(UV.x * 47.0 + TIME * speed * 2.3)), 18.0);
	vec3 col = mix(gold.rgb, hot_pink.rgb, wave * 0.32);
	col += sparkle * 0.55;
	col *= 0.94 + 0.14 * sin(TIME * 5.0);
	float ink = step(0.25, dot(COLOR.rgb, vec3(0.299, 0.587, 0.114)));
	COLOR = vec4(mix(vec3(0.34, 0.08, 0.24), col, ink), COLOR.a);
}
