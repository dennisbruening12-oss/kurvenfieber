shader_type spatial;
// Stilisiertes Gelände: gemalte Farbflächen statt Foto-Texturen. Vertexfarbe r = gepflastert, g = Sand, b = Waldboden.
render_mode diffuse_lambert_wrap;
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform vec3 gras_a : source_color = vec3(0.45, 0.72, 0.22);
uniform vec3 gras_b : source_color = vec3(0.68, 0.84, 0.32);
uniform vec3 sand_a : source_color = vec3(0.98, 0.86, 0.62);
uniform vec3 sand_b : source_color = vec3(0.9, 0.7, 0.45);
uniform vec3 fels_a : source_color = vec3(0.95, 0.78, 0.6);
uniform vec3 fels_b : source_color = vec3(0.72, 0.5, 0.42);
uniform vec3 fels_c : source_color = vec3(0.52, 0.42, 0.5);
uniform vec3 platz_a : source_color = vec3(0.86, 0.76, 0.66);
uniform vec3 platz_b : source_color = vec3(0.76, 0.64, 0.56);
uniform float meer = -100.0;     // Meeresspiegel: darunter Riffboden mit Lichtmustern, darüber nasser Sand
uniform float nacht = 0.0;
uniform float schicht = 1.0;     // Deutlichkeit der Gesteinsschichten, darunter mehr Risse und Flecken
uniform float waldboden = 0.0;   // Stärke von Laub und Nadeln am Boden (Vertexfarbe b)
varying vec3 wpos; varying vec3 wn; varying vec4 vm;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); vm = COLOR; }
float N(vec2 p) { return texture(noise_a, p).r; }
void fragment() {
	float n1 = N(wpos.xz * 0.0045);
	float n2 = N(wpos.xz * 0.021);
	float n3 = N(wpos.xz * 0.11);
	float slope = 1.0 - wn.y;
	// Wiese: zwei Grüntöne in weichen Flecken, feine Pinselstriche
	vec3 gras = mix(gras_a, gras_b, smoothstep(0.38, 0.62, n1 * 0.6 + n2 * 0.4));
	gras *= mix(0.9, 1.08, smoothstep(0.4, 0.6, n3));
	// Sand: Rippel, zum Wasser hin nass und dunkler
	float rip = sin(wpos.x * 1.7 + wpos.z * 2.6 + n2 * 14.0) * 0.5 + 0.5;
	vec3 sand = mix(sand_a, sand_b, smoothstep(0.35, 0.8, n2) * 0.45 + rip * 0.1);
	float nass = 1.0 - smoothstep(meer + 0.1, meer + 0.9 + (n2 - 0.5) * 0.8, wpos.y);
	sand = mix(sand, sand_b * vec3(0.72, 0.66, 0.66), nass * 0.85);
	// Fels: breite, warme Schichten mit weichen Kanten
	float hh = wpos.y + (n2 - 0.5) * 1.2 + (n1 - 0.5) * 7.0;
	float b1 = smoothstep(0.35, 0.65, sin(hh * 0.62) * 0.5 + 0.5);
	float b2 = smoothstep(0.55, 0.8, sin(hh * 1.73 + 1.0) * 0.5 + 0.5);
	vec3 fels = mix(fels_a, fels_b, b1 * 0.75 * schicht);
	fels = mix(fels, fels_c, b2 * 0.35 * schicht);
	fels *= mix(0.9, 1.08, n3);
	if (schicht < 1.0) {
		// Risse und Blöcke quer durch die Wand statt gleichmäßiger Bänder
		vec2 wq = abs(wn.x) > abs(wn.z) ? wpos.zy : wpos.xy;
		float r1 = N(wq * vec2(0.03, 0.012) + 0.2);
		float r2 = N(wq * vec2(0.075, 0.05) + 0.6);
		fels = mix(fels, fels_c * 0.85, (1.0 - smoothstep(0.0, 0.05, abs(r1 - 0.5))) * 0.55 * (1.0 - schicht));
		fels *= mix(0.72, 1.14, smoothstep(0.32, 0.66, r1 * 0.55 + r2 * 0.45));
		fels = mix(fels, gras_a * 0.9, smoothstep(0.58, 0.7, r2) * smoothstep(0.75, 0.45, slope) * 0.7);
	}
	// Pflaster: große Platten mit weichen Fugen
	vec2 pq = wpos.xz * 0.42; pq.x += floor(pq.y) * 0.5;
	vec2 pf = abs(fract(pq) - 0.5);
	float fug = smoothstep(0.44, 0.485, max(pf.x, pf.y));
	float pid = fract(sin(dot(floor(pq), vec2(12.98, 78.23))) * 4375.5);
	vec3 pl = mix(platz_a, platz_b, pid * 0.6 + n2 * 0.4) * mix(1.0, 0.72, fug * smoothstep(120.0, 20.0, -VERTEX.z));
	vec3 g = gras;
	if (waldboden > 0.0) {
		vec3 lb = mix(vec3(0.33, 0.24, 0.1), vec3(0.62, 0.34, 0.11), smoothstep(0.42, 0.6, n3));
		g = mix(g, lb, smoothstep(0.45, 0.75, vm.b + (n2 - 0.5) * 0.7) * waldboden);
	}
	g = mix(g, sand, smoothstep(0.35, 0.6, vm.g + (n2 - 0.5) * 0.35));
	g = mix(g, pl, smoothstep(0.42, 0.58, vm.r + (n3 - 0.5) * 0.12));
	float fw = smoothstep(0.2, 0.32, slope + (n2 - 0.5) * 0.12) * (1.0 - smoothstep(0.42, 0.58, vm.r));
	// Oberkante: Gras hängt über den Fels
	g = mix(g, fels, fw);
	vec3 em = vec3(0.0);
	if (wpos.y < meer) {
		// Riffboden: Sand mit türkisem Schimmer und wandernden Lichtnetzen
		float t = clamp((meer - wpos.y) * 0.25, 0.0, 1.0);
		vec3 rf = mix(sand, mix(vec3(0.55, 0.72, 0.66), vec3(0.3, 0.55, 0.58), n2), t * 0.7);
		rf = mix(rf, fels_b * vec3(0.6, 0.8, 0.9), fw * 0.7);
		g = rf;
		float a = N(wpos.xz * 0.055 + TIME * vec2(0.013, 0.009));
		float b = N(wpos.zx * 0.048 - TIME * vec2(0.011, 0.012) + 0.37);
		em = vec3(0.35, 0.8, 0.8) * smoothstep(0.07, 0.0, abs(a - b)) * 0.45 * t * (1.0 - nacht);
	}
	ALBEDO = g;
	EMISSION = em;
	ROUGHNESS = mix(0.92, 0.35, nass * step(0.5, vm.g) * step(meer, wpos.y));
	SPECULAR = 0.25;
}
