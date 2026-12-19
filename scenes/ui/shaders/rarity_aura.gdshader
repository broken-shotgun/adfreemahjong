shader_type canvas_item;

// Rarity-colored halo with rotating rays. Intensity is driven by PrizeRarity.
uniform vec4 aura_color: source_color = vec4(0.659, 0.330, 0.969, 1.0);
uniform float intensity = 1.0;
uniform float speed = 2.0;
uniform float pulse = 1.0;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float d = length(p);
	float radial = pow(max(0.0, 1.0 - d * 1.55), 2.5);
	float angle = atan(p.y, p.x);
	float rays = pow(max(0.0, sin(angle * 12.0 + TIME * speed)), 10.0);
	rays *= max(0.0, 1.0 - d * 1.9);
	float breathe = mix(1.0, 0.78 + 0.22 * sin(TIME * speed * 1.7), pulse);
	vec3 col = COLOR.rgb + aura_color.rgb * (radial + rays * 0.45) * intensity * breathe;
	COLOR = vec4(col, COLOR.a);
}
