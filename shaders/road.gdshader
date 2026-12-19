shader_type spatial;
// Fahrbahn (Asphalt/Beton) ab 19.12.: echte Straße statt einfarbiger Fläche.
// UV.x = Querlage in Metern (-hw .. +hw), UV.y = Streckenmeter. Daraus entstehen Fahrspur-Markierungen,
// Randlinien, abgefahrene Reifenspuren, Flickstellen und (bei Nässe) Pfützen, die Himmel und Lichter spiegeln.
render_mode cull_disabled;

uniform sampler2D asphalt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform float hw = 7.0;            // halbe Fahrbahnbreite dieses Pfads
uniform float lanes = 4.0;         // Fahrspuren (Markierung zwischen den Spuren)
uniform float markings = 1.0;      // 0 = keine Linien (Boxengasse, Abkürzungen)
uniform float wet = 0.0;           // 0 trocken .. 1 klatschnass
uniform float rain = 0.0;          // fallender Regen: Ringe in den Pfützen

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float band(float x, float c, float w, float aa) {
	return 1.0 - smoothstep(w * 0.5 - aa, w * 0.5 + aa, abs(x - c));
}

void fragment() {
	float lat = UV.x;
	float s = UV.y;
	vec2 uv = wpos.xz;
	// Pixelbreite der Querlage: Linien bleiben auch in der Ferne glatt (kein Flimmern)
	float aa = max(fwidth(lat), 0.01) * 0.75;

	// --- Grundbelag: Foto-Asphalt in zwei Maßstäben gemischt (keine sichtbaren Kacheln)
	vec3 a1 = texture(asphalt_tex, uv * 0.11).rgb;
	vec3 a2 = texture(asphalt_tex, uv * 0.031 + vec2(0.37, 0.71)).rgb;
	vec3 col = mix(a1, a2, 0.35);
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	float beton = step(0.4, COLOR.r);   // Vertexfarbe aus world.gd: Beton hell
	col = mix(vec3(lum), col, 0.35) * mix(0.62, 1.25, beton);
	float n_big = texture(noise_a, uv * 0.006).r;
	float n_mid = texture(noise_a, uv * 0.04).r;
	float n_fine = texture(noise_a, uv * 0.35).r;
	col *= mix(0.8, 1.12, n_big) * mix(0.92, 1.05, n_mid);

	// Flickstellen: dunklere, frischere Rechtecke
	vec2 pc = vec2(floor(s / 9.0), floor((lat + hw) / 3.5));
	float pr = fract(sin(dot(pc, vec2(12.9898, 78.233))) * 43758.5453);
	float patch = step(0.9, pr) * band(fract(s / 9.0), 0.5, 0.6, 0.02) * band(fract((lat + hw) / 3.5), 0.5, 0.7, 0.03);
	col = mix(col, col * 0.62, patch * 0.8);

	// Reifenspuren: zwei Streifen je Spur, dunkler und glatter
	float lane_w = 2.0 * hw / lanes;
	float lp = fract((lat + hw) / lane_w);
	float tracks = band(lp, 0.27, 0.16, 0.06) + band(lp, 0.73, 0.16, 0.06);
	tracks *= mix(0.55, 1.0, n_mid);
	col *= 1.0 - 0.22 * tracks;

	float rough = mix(0.82, 0.66, tracks) * mix(0.95, 1.05, n_fine);

	// --- Markierungen: weiße Randlinien, gestrichelte Spurlinien
	float paint = 0.0;
	if (markings > 0.5) {
		paint += band(lat, -hw + 0.45, 0.22, aa) + band(lat, hw - 0.45, 0.22, aa);
		for (float k = 1.0; k < 8.0; k += 1.0) {
			if (k >= lanes) break;
			float x = -hw + k * lane_w;
			float dash = step(fract(s / 9.0), 0.4);
			if (abs(x) < 0.01) dash = step(fract(s / 6.0), 0.65);  // Mitte dichter
			paint += band(lat, x, 0.15, aa) * dash;
		}
		paint = clamp(paint, 0.0, 1.0);
		// abgefahrene Farbe: Asphalt schimmert durch
		paint *= mix(0.65, 1.0, smoothstep(0.25, 0.6, n_fine + n_mid * 0.5));
	}
	col = mix(col, vec3(0.86, 0.86, 0.84), paint);
	rough = mix(rough, 0.55, paint);

	// --- Nässe: dunkler Belag, Pfützen in Senken, Spurrinnen und am Rand
	float edge = smoothstep(hw - 2.2, hw - 0.2, abs(lat));
	float pud_n = texture(noise_a, uv * 0.07 + vec2(3.1, 1.7)).r * 0.55 + texture(noise_a, uv * 0.23).r * 0.3 + n_fine * 0.15;
	float pud_v = pud_n + edge * 0.18 + tracks * 0.06 - (1.0 - wet) * 0.2;
	float pud = smoothstep(0.6, 0.7, pud_v) * wet;          // spiegelnde Fläche, weicher Rand
	float pud_c = smoothstep(0.63, 0.68, pud_v) * wet;        // stehendes Wasser (dunkel)
	float damp = smoothstep(0.0, 0.6, wet);
	col *= mix(1.0, 0.55, damp * (1.0 - paint * 0.5));
	col = mix(col, col * 0.6, pud_c);
	rough = mix(rough, mix(0.09, 0.32, n_mid * 0.6 + n_fine * 0.4) + tracks * 0.08, damp);   // nasser Film: glänzt streifig
	rough = mix(rough, 0.03, pud);

	vec3 nm = texture(detail_n, uv * 0.42).rgb;
	// Regenringe in den Pfützen
	if (rain > 0.0) {
		vec2 cell = floor(uv * 1.6);
		vec2 f = fract(uv * 1.6) - 0.5;
		float ph = fract(sin(dot(cell, vec2(41.3, 289.1))) * 17.7);
		float t = fract(TIME * 0.9 + ph);
		float r = length(f + (vec2(ph, fract(ph * 7.3)) - 0.5) * 0.4);
		float ring = sin((r - t * 0.45) * 60.0) * (1.0 - t) * smoothstep(0.45, 0.0, r);
		vec2 d = normalize(f + 1e-4) * ring * 0.35 * rain * pud;
		nm = mix(nm, vec3(0.5 + d.x, 0.5 + d.y, 1.0), pud);
	} else {
		nm = mix(nm, vec3(0.5, 0.5, 1.0), pud * 0.9);
	}
	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.02, 1.0);
	SPECULAR = mix(0.5, 0.7, damp);
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = mix(1.1, 0.35, damp);
}
