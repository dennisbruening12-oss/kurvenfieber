shader_type spatial;
// Wasserfall: fallende Strähnen in Türkis und Weiß. UV.x quer 0..1, UV.y Fallhöhe in Metern von oben.
render_mode blend_mix, cull_disabled, depth_draw_opaque;
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform float nacht = 0.0;
uniform float hoehe = 30.0;
void vertex() {
	VERTEX += NORMAL * (sin(UV.x * 21.0 + TIME * 3.0) * 0.12 + sin(UV.y * 0.8 - TIME * 6.0) * 0.12);
}
void fragment() {
	float a = texture(noise_a, vec2(UV.x * 0.62, UV.y * 0.012 - TIME * 0.24)).r;
	float b = texture(noise_a, vec2(UV.x * 1.7 + 0.3, UV.y * 0.03 - TIME * 0.42)).r;
	float w = smoothstep(0.42, 0.62, a * 0.6 + b * 0.4);
	float u = UV.y / hoehe;
	w = max(w, smoothstep(0.75, 1.0, u + (b - 0.5) * 0.4));
	w = max(w, smoothstep(0.05, 0.0, u));
	vec3 c = mix(vec3(0.05, 0.55, 0.68), vec3(0.93, 1.0, 1.0), w);
	float r = smoothstep(0.0, 0.1 + b * 0.12, UV.x) * smoothstep(0.0, 0.1 + b * 0.12, 1.0 - UV.x);
	ALBEDO = c * mix(1.0, 0.45, nacht);
	EMISSION = c * 0.12 * (1.0 - nacht * 0.6);
	ALPHA = r * mix(0.8, 0.97, w);
	ROUGHNESS = 0.3;
}
