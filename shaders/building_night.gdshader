shader_type spatial;
render_mode cull_disabled;
// Gebäude bei Nacht: dunkle Glasflächen leuchten zufällig warm (beleuchtete Fenster).
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 albedo_col : source_color = vec4(1.0);
uniform float lit_share = 0.3;
uniform float glow = 0.9;

varying float wall;

void vertex() {
	// nur senkrechte Fassaden bekommen Fenster, Dächer nicht
	wall = 1.0 - smoothstep(0.35, 0.6, abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).y));
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec3 a = texture(albedo_tex, UV).rgb * albedo_col.rgb;
	ALBEDO = a;
	ROUGHNESS = 0.8;
	float lum = dot(a, vec3(0.299, 0.587, 0.114));
	// Glas: dunkel oder bläulich
	float glass = smoothstep(0.22, 0.1, lum) + smoothstep(0.08, 0.2, a.b - a.r) * 0.4;
	vec2 cell = floor(UV * vec2(10.0, 14.0));
	float on = step(1.0 - lit_share, hash(cell));
	vec3 warm = mix(vec3(1.0, 0.78, 0.45), vec3(0.85, 0.9, 1.0), step(0.85, hash(cell + 7.0)));
	EMISSION = warm * clamp(glass, 0.0, 1.0) * on * glow * wall;
}
