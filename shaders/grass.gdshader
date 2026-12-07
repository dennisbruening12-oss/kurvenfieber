shader_type spatial;
// Grasteppich: Büschel-Raster folgt der Kamera, Höhe/Wuchs aus Gelände-Texturen, Wind, Ausblenden am Rand.
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

uniform sampler2D hmap : filter_linear, repeat_disable;
uniform sampler2D gmap : filter_linear, repeat_disable;
uniform vec2 map_origin;
uniform vec2 map_size;
uniform vec2 map_cells;
uniform vec3 cam_pos;
uniform float radius = 38.0;
uniform vec3 base_col : source_color = vec3(0.12, 0.25, 0.08);
uniform vec3 tip_col : source_color = vec3(0.45, 0.62, 0.25);
uniform vec3 dry_col : source_color = vec3(0.72, 0.64, 0.36);
uniform float night = 0.0;
uniform float wind = 1.0;
// Karts (xyz = Position, w = 1 aktiv): Gras unter und neben den Autos wird flachgedrückt
uniform vec4 karts[8];

varying float hgt;
varying float var_n;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	hgt = UV.y;
	vec3 org = MODEL_MATRIX[3].xyz;
	vec2 uv = (org.xz - map_origin) / map_size;
	// Texelmitten treffen
	uv = (uv * (map_cells - 1.0) + 0.5) / map_cells;
	float ground = textureLod(hmap, uv, 0.0).r;
	float grow = textureLod(gmap, uv, 0.0).r;
	var_n = hash(floor(org.xz * 4.0));
	// Rand ausblenden (kleiner werden), damit kein harter Kreis sichtbar ist
	float dcam = distance(org.xz, cam_pos.xz);
	float fade = 1.0 - smoothstep(radius * 0.6, radius, dcam);
	float s = clamp(grow * 1.3 - var_n * 0.35, 0.0, 1.0) * fade;
	for (int i = 0; i < 8; i++) {
		if (karts[i].w > 0.5) {
			float dk = distance(org.xz, karts[i].xz);
			s *= mix(1.0, smoothstep(1.8, 3.2, dk), step(abs(ground - karts[i].y), 3.0));
		}
	}
	// Wind: große Böen + kleines Flattern, nur oben
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX * vec3(1.0, s, 1.0), 1.0)).xyz;
	float gust = sin(TIME * 1.3 + org.x * 0.05 + org.z * 0.04) * 0.5 + 0.5;
	float flut = sin(TIME * 4.7 + wp.x * 0.9 + wp.z * 0.7 + var_n * 6.0);
	vec2 bend = vec2(0.8, 0.45) * (0.1 + gust * 0.2) + vec2(flut) * 0.03;
	float k = UV.y * UV.y * wind * s;
	wp.xz += bend * k;
	wp.y += ground - org.y - length(bend) * k * 0.25;
	if (s < 0.02) {
		wp = vec3(0.0, -10000.0, 0.0);   // nichts zeichnen
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}

void fragment() {
	vec3 tip = mix(tip_col, dry_col, smoothstep(0.6, 1.0, var_n) * 0.55);
	vec3 c = mix(base_col, tip, smoothstep(0.0, 1.0, hgt));
	c *= mix(0.85, 1.12, var_n);
	ALBEDO = c;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	BACKLIGHT = vec3(0.3, 0.4, 0.15) * hgt * (1.0 - night * 0.7);
	AO = mix(0.4, 1.0, hgt);
	AO_LIGHT_AFFECT = 0.4;
}
