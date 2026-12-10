shader_type spatial;
// Lava: zähflüssig fließende Kruste mit glühenden Rissen (UV.x entlang, UV.y quer)
uniform float speed = 0.06;
uniform vec3 hot : source_color = vec3(1.0, 0.45, 0.05);
uniform vec3 core : source_color = vec3(1.0, 0.85, 0.35);
uniform vec3 crust : source_color = vec3(0.09, 0.05, 0.04);

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * n(p); p *= 2.03; a *= 0.5; }
	return v;
}
void fragment() {
	vec2 p = UV * vec2(0.35, 0.35);
	float t = TIME * speed;
	vec2 q = vec2(fbm(p + vec2(t, 0.0)), fbm(p + vec2(0.0, -t) + 3.1));
	float f = fbm(p * 1.6 + q * 1.8 + vec2(t * 2.0, 0.0));
	float crack = smoothstep(0.42, 0.62, f);
	float pulse = 0.85 + 0.15 * sin(TIME * 2.1 + f * 9.0);
	vec3 glow = mix(hot, core, smoothstep(0.62, 0.85, f));
	ALBEDO = mix(crust, glow * 0.6, crack);
	EMISSION = glow * crack * 3.2 * pulse + hot * 0.15;
	ROUGHNESS = mix(0.95, 0.4, crack);
	METALLIC = 0.0;
}
