shader_type spatial;
// Wasserfall und Bach: fließende weiße Strähnen auf Türkis. UV.x = quer 0..1, UV.y = Meter abwärts, COLOR.r = Gischt (steil)
render_mode cull_disabled, diffuse_lambert_wrap, depth_draw_opaque;
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform float nacht = 0.0;
void fragment() {
	float st = COLOR.r;
	float t = TIME * mix(0.25, 1.0, st);
	float a = texture(noise_a, vec2(UV.x * 0.32, UV.y * 0.012 - t * 0.16)).r;
	float b = texture(noise_a, vec2(UV.x * 0.75 + 0.3, UV.y * 0.03 - t * 0.31)).r;
	float s = smoothstep(0.4, 0.62, a * 0.55 + b * 0.45 + st * 0.08);
	float rand = min(UV.x, 1.0 - UV.x);
	s = max(s, smoothstep(0.1, 0.02, rand + (b - 0.5) * 0.08));
	vec3 c = mix(vec3(0.12, 0.6, 0.78), vec3(0.45, 0.86, 0.95), a);
	c = mix(c, vec3(1.0), s * mix(0.7, 0.95, st));
	ALBEDO = c * mix(1.0, 0.5, nacht);
	EMISSION = c * 0.14 * (1.0 - nacht * 0.5);
	ROUGHNESS = mix(0.2, 0.7, s);
	ALPHA = clamp(smoothstep(0.0, 0.07, rand + (a - 0.5) * 0.1) * mix(0.8, 1.0, s), 0.0, 1.0);
}
