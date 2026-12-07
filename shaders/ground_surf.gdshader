shader_type spatial;
// Weiche Fahrbahnen (Pflaster, Erde, Kies, Sand, Gras, Holz, Schnee) und Randstreifen:
// world.gd liefert nur eine Vertexfarbe je Untergrund, hier wird daraus eine echte Textur.
render_mode cull_disabled;

uniform sampler2D cobble_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform float wet = 0.0;
uniform vec3 soil_tint = vec3(1.0);   // Landschaftsfarbe für Kies/Sand (Schlucht: rötlich)

varying vec3 wpos;
varying float vkind;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vkind = UV2.x;
}


void fragment() {
	vec2 uv = wpos.xz;
	float n1 = texture(noise_a, uv * 0.01).r;
	float n2 = texture(noise_a, uv * 0.07).r;
	// Art kommt fest kodiert aus edges.gd: 0 Pflaster, 1 Erde, 2 Kies, 3 Sand, 4 Gras, 5 Beton, 6 Schnee, 7 Fels, 8 Treibsand
	int kind = int(vkind + 0.5);

	vec3 col;
	float rough = 0.9;
	float bump = 1.0;
	if (kind == 0) {
		col = texture(cobble_tex, uv * 0.22).rgb; rough = 0.75; bump = 1.6;
	} else if (kind == 1) {
		// Feldweg: Erde mit hellen Fahrspuren
		col = texture(dirt_tex, uv * 0.18).rgb * vec3(1.05, 0.98, 0.9);
		bump = 1.2;
	} else if (kind == 2) {
		col = texture(gravel_tex, uv * 0.3).rgb; bump = 1.4;
	} else if (kind == 3) {
		// Körnung aus der Kies-Textur, Farbe Sand (die Sand-Vorlage ist moosig)
		float sl = dot(texture(gravel_tex, uv * 0.11).rgb, vec3(0.3, 0.59, 0.11));
		col = vec3(0.84, 0.72, 0.52) * (0.5 + sl * 0.75); rough = 0.95; bump = 0.8;
	} else if (kind == 4) {
		col = texture(grass_tex, uv * 0.12).rgb * 0.95; bump = 0.7;
	} else if (kind == 5) {
		col = texture(concrete_tex, uv * 0.12).rgb; rough = 0.8; bump = 0.5;
	} else if (kind == 8) {
		// Treibsand: dunkler, nasser Sand, der langsam in Strudeln einsinkt
		vec2 cc = fract(uv * 0.08) - 0.5;
		float rr = length(cc);
		float sw = sin(rr * 40.0 + TIME * 2.0 + atan(cc.y, cc.x) * 2.0);
		float sl8 = dot(texture(gravel_tex, uv * 0.11 + vec2(TIME * 0.02)).rgb, vec3(0.3, 0.59, 0.11));
		col = vec3(0.62, 0.5, 0.34) * (0.55 + sl8 * 0.6) * (0.85 + 0.15 * sw) * soil_tint;
		rough = 0.45; bump = 1.6;
	} else if (kind == 7) {
		col = texture(rock_tex, uv * 0.1).rgb * 0.9; rough = 0.92; bump = 1.8;
	} else {
		col = vec3(0.92, 0.94, 0.97) * mix(0.9, 1.04, n2); rough = 0.6; bump = 0.4;
	}
	if (kind == 2 || kind == 3) {
		col *= soil_tint;
	}
	col *= mix(0.88, 1.08, n1);
	col = mix(col, col * 0.55, wet);
	ALBEDO = col;
	ROUGHNESS = mix(rough, 0.15, wet);
	NORMAL_MAP = texture(detail_n, uv * 0.45).rgb;
	NORMAL_MAP_DEPTH = bump;
}
