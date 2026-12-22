shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_schlick_ggx;
// Stilisiertes Wasser: klare Türkis-Stufen nach Tiefe, weiße Schaumlinien, die am Ufer auslaufen, weiche Glanzpunkte.
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 flach : source_color = vec3(0.45, 0.95, 0.88);
uniform vec3 mittel : source_color = vec3(0.08, 0.72, 0.8);
uniform vec3 tief : source_color = vec3(0.02, 0.32, 0.62);
uniform vec3 schaum : source_color = vec3(1.0, 1.0, 1.0);
uniform float nacht = 0.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float N(vec2 p) { return texture(noise_a, p).r; }
void fragment() {
	vec2 q = wpos.xz;
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 w = INV_VIEW_MATRIX * (INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0));
	w.xyz /= w.w;
	float t = clamp(wpos.y - w.y, 0.0, 40.0);          // echte Wassertiefe senkrecht
	if (d <= 0.00001) t = 40.0;
	float fern = smoothstep(60.0, 420.0, -VERTEX.z);
	vec3 c = mix(flach, mittel, smoothstep(0.1, 2.6, t));
	c = mix(c, tief, smoothstep(2.2, 9.0, t));
	float n = N(q * 0.006 + TIME * 0.0015);
	c *= mix(0.92, 1.1, smoothstep(0.35, 0.65, n));
	// Schaumlinien: laufen auf das Ufer zu
	float wob = N(q * 0.03 + TIME * 0.004) * 1.6;
	float ufer = smoothstep(1.5, 0.0, t);
	float li = smoothstep(0.72, 0.9, sin((t * 3.6 + TIME * 1.1 + wob * 5.0)) * 0.5 + 0.5) * ufer;
	float rand = smoothstep(0.22 + 0.12 * sin(TIME * 1.1 + wob * 4.0), 0.08, t);
	float loch = smoothstep(0.42, 0.55, N(q * 0.09 - TIME * 0.006));
	float s = clamp(rand + li * loch * 0.85, 0.0, 1.0);
	// kleine Wellenkämme und Glitzern
	float a = N(q * 0.035 + TIME * vec2(0.007, 0.004));
	float b = N(q * 0.041 - TIME * vec2(0.005, 0.008) + 0.4);
	float netz = smoothstep(0.035, 0.0, abs(a - b));
	c = mix(c, flach * 1.05, netz * 0.24 * (1.0 - fern));
	c = mix(c, schaum, s);
	vec3 nm = mix(texture(normal_a, q * 0.022 + TIME * 0.009).rgb, texture(normal_a, q * 0.051 - TIME * 0.011).rgb, 0.5);
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = mix(0.38, 0.12, fern);
	ALBEDO = c * mix(1.0, 0.35, nacht);
	EMISSION = c * 0.1 * (1.0 - nacht);
	ALPHA = clamp(mix(0.42, 0.97, smoothstep(0.0, 5.5, t)) + s, 0.0, 1.0);
	ROUGHNESS = mix(0.09, 0.8, s);
	SPECULAR = 0.5;
	if (CAMERA_POSITION_WORLD.y < wpos.y - 0.02) {
		float cs = smoothstep(0.09, 0.0, abs(a - b));
		ALBEDO = mix(mittel, flach, 0.5);
		EMISSION = mix(mittel * 0.5, vec3(0.75, 1.0, 0.95), 0.18 + cs * 0.7) * mix(0.9, 0.2, nacht);
		ALPHA = 0.75; ROUGHNESS = 0.6; NORMAL_MAP_DEPTH = 0.1; SPECULAR = 0.1;
	}
}
