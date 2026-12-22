shader_type spatial;
// Wasserfall: Bahnen aus hellem Wasser laufen nach unten. UV.y = 0 oben, 1 unten, UV.x quer
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform vec3 hell : source_color = vec3(0.93, 1.0, 1.0);
uniform vec3 mittel : source_color = vec3(0.42, 0.86, 0.93);
uniform vec3 dunkel : source_color = vec3(0.16, 0.6, 0.8);
uniform float laenge = 25.0;   // Fallhöhe in m
uniform float breite = 9.0;
void vertex() { VERTEX += NORMAL * sin(UV.x * 21.0 + TIME * 3.0) * 0.12 * UV.y; }
void fragment() {
	vec2 u = vec2(UV.x * breite, UV.y * laenge);
	float a = texture(noise_a, vec2(u.x * 0.11, u.y * 0.012 - TIME * 0.22)).r;
	float b = texture(noise_a, vec2(u.x * 0.23 + 0.4, u.y * 0.02 - TIME * 0.36)).r;
	float s = a * 0.6 + b * 0.4;
	vec3 c = mix(dunkel, mittel, smoothstep(0.38, 0.46, s));
	c = mix(c, hell, smoothstep(0.52, 0.57, s));
	c = mix(c, hell, smoothstep(0.8, 1.0, UV.y + (s - 0.5) * 0.5));   // Gischt unten
	c = mix(c, hell, smoothstep(0.06, 0.0, UV.y));
	float rand_ = min(UV.x, 1.0 - UV.x) * breite;
	if (rand_ < 0.5 * smoothstep(0.35, 0.65, b)) discard;
	ALBEDO = c;
	EMISSION = c * 0.12;
	ROUGHNESS = 0.35;
}
