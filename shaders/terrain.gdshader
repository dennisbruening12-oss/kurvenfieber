shader_type spatial;
// Gelände: Gras auf flachen Stellen, Fels an steilen Hängen, Schnee auf den Gipfeln.
// Vertexfarbe: r = gepflastert (Stadt), g = Sand (Strand), b = Waldboden / Acker.
// Texturen sind optional (use_*_tex), sonst wird mit Rauschen gearbeitet.

uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bump = 1.0;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paved_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_rock_tex = false;
uniform bool use_grass_tex = false;
uniform bool use_paved_tex = false;
uniform bool use_sand_tex = false;
uniform bool use_soil_tex = false;
uniform vec3 grass_col : source_color = vec3(0.25, 0.56, 0.24);
uniform vec3 rock_col : source_color = vec3(0.47, 0.45, 0.43);
uniform vec3 snow_col : source_color = vec3(0.93, 0.95, 1.0);
uniform vec3 paved_col : source_color = vec3(0.55, 0.54, 0.52);
uniform vec3 sand_col : source_color = vec3(0.86, 0.77, 0.58);
uniform vec3 soil_col : source_color = vec3(0.36, 0.28, 0.18);
uniform float paved_scale = 0.08;
uniform float soil_rows = 0.0;
uniform float snow_h = 78.0;
uniform vec3 rock_tint = vec3(1.0);
uniform float strata = 0.0;

varying vec3 wpos;
varying vec3 wnorm;
varying vec4 vmask;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vmask = COLOR;
}


void fragment() {
	float n1 = texture(noise_a, wpos.xz * 0.004).r;
	float n2 = texture(noise_a, wpos.xz * 0.05).r;
	float slope = 1.0 - wnorm.y;
	vec3 bw = pow(abs(wnorm), vec3(4.0));
	bw /= (bw.x + bw.y + bw.z);

	float n0 = texture(noise_a, wpos.xz * 0.0011).r;   // sehr große Flecken
	vec3 grass = grass_col * mix(0.75, 1.2, n1) * mix(0.85, 1.1, n2);
	if (use_grass_tex) {
		// gegen sichtbare Kachelung: zwei Maßstäbe, einer gedreht
		vec2 ruv = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * wpos.xz;
		vec3 g = texture(grass_tex, wpos.xz * 0.08).rgb * 0.5 + texture(grass_tex, ruv * 0.031).rgb * 0.3 + texture(grass_tex, wpos.xz * 0.009).rgb * 0.2;
		grass = mix(grass, g * 1.05 * clamp(grass_col / vec3(0.247, 0.561, 0.235), vec3(0.0), vec3(2.5)), 0.8);
	}
	// trockene und saftige Bereiche wie in echten Wiesen
	grass *= mix(vec3(1.12, 1.05, 0.78), vec3(0.85, 1.0, 0.92), smoothstep(0.3, 0.7, n0));
	float rn = texture(noise_a, wpos.zy * 0.06).r * bw.x + texture(noise_a, wpos.xz * 0.06).r * bw.y + texture(noise_a, wpos.xy * 0.06).r * bw.z;
	vec3 rock = rock_col * mix(0.55, 1.25, rn);
	if (use_rock_tex) {
		rock = (texture(rock_tex, wpos.zy * 0.05).rgb * bw.x + texture(rock_tex, wpos.xz * 0.05).rgb * bw.y + texture(rock_tex, wpos.xy * 0.05).rgb * bw.z) * mix(0.85, 1.1, n2);
	}
	rock *= rock_tint;
	// Gesteinsschichten (Canyon)
	float band = sin(wpos.y * 0.9 + n1 * 6.0) * 0.5 + 0.5;
	float band2 = sin(wpos.y * 0.23 + n2 * 2.0) * 0.5 + 0.5;
	rock *= mix(vec3(1.0), mix(vec3(0.72, 0.55, 0.45), vec3(1.12, 1.02, 0.9), band) * mix(0.85, 1.1, band2), strata);

	// Bodenarten aus der Vertexfarbe
	vec3 soil = soil_col * mix(0.8, 1.15, n2);
	if (use_soil_tex) {
		soil = texture(soil_tex, wpos.xz * 0.12).rgb * mix(0.85, 1.1, n1);
	}
	if (soil_rows > 0.5) {
		// Acker: Furchen
		float row = sin((wpos.x * 0.6 + wpos.z * 0.35) * 2.2) * 0.5 + 0.5;
		soil = mix(soil_col * 0.8, soil_col * 1.12, row) * mix(0.85, 1.1, n2);
	}
	vec3 sand = sand_col * mix(0.9, 1.08, n2);
	if (use_sand_tex) {
		// Textur nur als Körnung, Farbe bleibt Sand (die Vorlage ist moosig)
		float sl = dot(texture(sand_tex, wpos.xz * 0.1).rgb, vec3(0.3, 0.59, 0.11));
		sand = sand_col * clamp(0.6 + sl * 1.6, 0.72, 1.2) * mix(0.94, 1.05, n1);
	}
	vec3 paved = paved_col * mix(0.85, 1.08, n2);
	if (use_paved_tex) {
		paved = texture(paved_tex, wpos.xz * paved_scale).rgb * mix(0.9, 1.06, n1);
	}
	vec3 ground = grass;
	ground = mix(ground, soil, smoothstep(0.35, 0.65, vmask.b + (n2 - 0.5) * 0.3));
	ground = mix(ground, sand, smoothstep(0.3, 0.7, vmask.g + (n2 - 0.5) * 0.25));
	float pav = smoothstep(0.4, 0.6, vmask.r + (n2 - 0.5) * 0.15);
	ground = mix(ground, paved, pav);

	float rock_w = smoothstep(0.22, 0.4, slope + (n2 - 0.5) * 0.2) * (1.0 - pav);
	float snow_w = smoothstep(snow_h - 10.0, snow_h + 6.0, wpos.y + (n1 - 0.5) * 30.0) * (1.0 - smoothstep(0.45, 0.7, slope));
	vec3 c = mix(ground, rock, rock_w);
	c = mix(c, snow_col, snow_w);
	// Hangfuß und Mulden etwas dunkler (Feuchtigkeit), Kuppen heller
	c *= mix(0.92, 1.04, smoothstep(0.25, 0.75, n1));
	ALBEDO = c;
	// Oberflächenrelief: Detail-Normalen, auf Fels stark (triplanar), auf Wiese/Boden leicht
	vec3 nr = texture(detail_n, wpos.zy * 0.11).rgb * bw.x + texture(detail_n, wpos.xz * 0.11).rgb * bw.y + texture(detail_n, wpos.xy * 0.11).rgb * bw.z;
	vec3 ng = texture(detail_n, wpos.xz * 0.37).rgb;
	NORMAL_MAP = mix(ng, nr, rock_w);
	NORMAL_MAP_DEPTH = bump * mix(0.6 * (1.0 - pav), 2.2, rock_w) * (1.0 - snow_w * 0.7);
	ROUGHNESS = mix(mix(mix(0.95, 0.8, pav), 0.82, rock_w), 0.55, snow_w);
	SPECULAR = 0.35;
}
