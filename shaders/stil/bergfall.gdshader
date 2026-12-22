shader_type spatial;
// Wasserfall und Bach: laufende helle Streifen. UV.x = quer 0..1, UV.y = Meter entlang des Laufs, COLOR.r = Gischt
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform float nacht = 0.0;
void fragment() {
	float v = UV.y - TIME * 9.0;
	float a = texture(noise_a, vec2(UV.x * 0.5, v * 0.012)).r;
	float b = texture(noise_a, vec2(UV.x * 1.1 + 0.3, v * 0.026)).r;
	float st = smoothstep(0.42, 0.6, a * 0.55 + b * 0.45);
	vec3 c = mix(vec3(0.25, 0.68, 0.9), vec3(1.0), clamp(st + COLOR.r, 0.0, 1.0));
	float rand = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	c = mix(vec3(1.0), c, rand);
	ALBEDO = c * mix(1.0, 0.4, nacht);
	EMISSION = c * 0.22 * (1.0 - nacht);
	ROUGHNESS = 0.4;
}
