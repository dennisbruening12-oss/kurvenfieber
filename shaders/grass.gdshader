shader_type spatial;
// Grashalme: Farbverlauf von dunkler Basis zu heller Spitze, Wind, weiches Licht von beiden Seiten.
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

uniform vec3 base_col : source_color = vec3(0.12, 0.25, 0.08);
uniform vec3 tip_col : source_color = vec3(0.45, 0.62, 0.25);
uniform vec3 dry_col : source_color = vec3(0.72, 0.64, 0.36);
uniform float night = 0.0;
uniform float wind = 1.0;

varying float hgt;
varying float var_n;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	hgt = UV.y;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 org = MODEL_MATRIX[3].xyz;
	var_n = hash(org.xz);
	// Wind: große Böen + kleines Flattern, nur oben
	float gust = sin(TIME * 1.3 + org.x * 0.05 + org.z * 0.04) * 0.5 + 0.5;
	float flut = sin(TIME * 4.7 + wp.x * 0.9 + wp.z * 0.7 + var_n * 6.0);
	vec2 bend = vec2(0.8, 0.45) * (0.12 + gust * 0.22) + vec2(flut) * 0.035;
	float k = UV.y * UV.y * wind;
	wp.xz += bend * k;
	wp.y -= length(bend) * k * 0.25;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}

void fragment() {
	vec3 tip = mix(tip_col, dry_col, smoothstep(0.65, 1.0, var_n) * 0.6);
	vec3 c = mix(base_col, tip, smoothstep(0.0, 1.0, hgt));
	c *= mix(0.85, 1.12, var_n);
	ALBEDO = c;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	// Halme lassen Licht durch
	BACKLIGHT = vec3(0.35, 0.45, 0.2) * hgt * (1.0 - night * 0.7);
	AO = mix(0.45, 1.0, hgt);
	AO_LIGHT_AFFECT = 0.5;
}
