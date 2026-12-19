shader_type canvas_item;

// Soft gold spotlight used by the Vault and prize-box pedestal.
uniform vec4 tint: source_color = vec4(1.0, 0.843, 0.369, 1.0);
uniform float intensity = 0.6;
uniform float speed = 1.2;

void fragment() {
	float d = distance(UV, vec2(0.5, 0.52));
	float breathe = 0.9 + 0.1 * sin(TIME * speed);
	float glow = pow(max(0.0, 1.0 - d * 1.35), 2.0) * intensity * breathe;
	float ring = smoothstep(0.40, 0.43, d) * (1.0 - smoothstep(0.46, 0.50, d));
	vec3 col = COLOR.rgb + tint.rgb * (glow + ring * 0.28 * intensity);
	COLOR = vec4(col, COLOR.a);
}
