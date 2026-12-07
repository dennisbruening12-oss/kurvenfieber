shader_type spatial;
// Boost-Panel: leuchtende Pfeile, die in Fahrtrichtung (+X) laufen
render_mode cull_back;
uniform vec3 col_a : source_color = vec3(1.0, 0.55, 0.12);
uniform vec3 col_b : source_color = vec3(1.0, 0.92, 0.55);
uniform float speed = 1.6;

void fragment() {
	vec2 uv = UV;                       // x: 0..1 entlang, y: 0..1 quer
	float y = abs(uv.y - 0.5) * 2.0;
	float ph = fract(uv.x * 3.0 + y * 0.55 - TIME * speed);
	float chev = smoothstep(0.0, 0.06, ph) * (1.0 - smoothstep(0.32, 0.4, ph));
	float edge = step(0.9, y) + step(uv.x, 0.03) + step(0.97, uv.x);
	vec3 base = vec3(0.05, 0.05, 0.06);
	vec3 c = mix(base, mix(col_a, col_b, ph), chev);
	c = mix(c, col_a * 0.8, clamp(edge, 0.0, 1.0));
	ALBEDO = c;
	ROUGHNESS = 0.35;
	METALLIC = 0.2;
	EMISSION = (chev * mix(col_a, col_b, 0.4) * 2.6) + col_a * clamp(edge, 0.0, 1.0) * 1.2;
}
