shader_type canvas_item;

// Foil sweep for wrapping and reveal cards. progress drives the sweep position.
uniform vec4 foil: source_color = vec4(1.0, 0.843, 0.369, 1.0);
uniform float progress = 0.0;
uniform float intensity = 1.0;
uniform float width = 0.16;

void fragment() {
	float head = clamp(progress, -0.2, 1.2);
	float d = abs(UV.x - head);
	float sweep = 1.0 - smoothstep(0.0, width, d);
	sweep *= step(0.0, head) * step(head, 1.2);
	float shimmer = 0.65 + 0.35 * sin(UV.y * 34.0 + TIME * 6.0);
	vec3 col = COLOR.rgb + foil.rgb * sweep * shimmer * intensity;
	COLOR = vec4(col, COLOR.a);
}
