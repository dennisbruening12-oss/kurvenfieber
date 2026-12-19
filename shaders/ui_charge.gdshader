shader_type canvas_item;
// Loot-Box aufladen: Bildschirmränder glühen und pulsieren immer schneller
uniform vec4 col : source_color = vec4(1.0);
uniform float charge = 0.0;

void fragment() {
	vec2 d = UV - 0.5;
	float r = length(d * vec2(1.6, 1.0));
	float pulse = 0.5 + 0.5 * sin(TIME * (6.0 + charge * 30.0));
	float edge = smoothstep(0.35, 0.95, r) * charge * (0.55 + 0.45 * pulse);
	COLOR = vec4(mix(vec3(1.0), col.rgb, charge), edge * 0.8);
}
