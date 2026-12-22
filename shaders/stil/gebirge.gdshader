shader_type spatial;
// Gipfelkranz am Horizont: gemalte Felsflanken mit Schnee, eigener Dunst statt Szenennebel (sonst verschwindet er).
render_mode fog_disabled, diffuse_lambert_wrap, specular_disabled, cull_disabled;
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform vec3 fels_a : source_color = vec3(0.62, 0.64, 0.76);
uniform vec3 fels_b : source_color = vec3(0.42, 0.44, 0.6);
uniform vec3 wald : source_color = vec3(0.24, 0.5, 0.32);
uniform vec3 schnee : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 dunst : source_color = vec3(0.7, 0.87, 1.0);
uniform float schnee_h = 205.0;
uniform float hell = 1.0;
varying vec3 wpos; varying vec3 wn;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
float N(vec2 p) { return texture(noise_a, p).r; }
void fragment() {
	float n1 = N(wpos.xz * 0.0016);
	float n2 = N(vec2(wpos.x + wpos.z, wpos.y * 0.45) * 0.006);
	float n3 = N(vec2(wpos.x - wpos.z, wpos.y * 0.7) * 0.02);
	vec3 f = mix(fels_a, fels_b, smoothstep(0.35, 0.65, n2 * 0.6 + n3 * 0.4));
	float hh = wpos.y + (n1 - 0.5) * 90.0 + (n2 - 0.5) * 70.0;
	f = mix(wald, f, smoothstep(40.0, 85.0, hh));
	float s = smoothstep(schnee_h - 14.0, schnee_h + 14.0, hh + (wn.y - 0.62) * 170.0);
	s *= smoothstep(0.3, 0.46, n3 * 0.55 + n2 * 0.25 + wn.y * 0.3);
	vec3 c = mix(f, schnee, s);
	float d = 1.0 - exp(-length(wpos - CAMERA_POSITION_WORLD) / 4800.0);
	d = clamp(d + smoothstep(120.0, -10.0, wpos.y) * 0.3, 0.0, 0.62);
	ALBEDO = c * (1.0 - d);
	EMISSION = dunst * d * hell * 0.9;
	ROUGHNESS = 1.0;
}
