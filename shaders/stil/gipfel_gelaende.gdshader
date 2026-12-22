shader_type spatial;
// Hochgebirge, gemalt: Blumenwiesen, violettgraue Felsbänder, Schnee mit blauen Schatten, Gletscher mit Spalten.
render_mode diffuse_lambert_wrap;
#include "gipfel.gdshaderinc"
uniform vec3 gras_a : source_color = vec3(0.36, 0.66, 0.24);
uniform vec3 gras_b : source_color = vec3(0.66, 0.82, 0.3);
uniform vec3 fels_a : source_color = vec3(0.80, 0.74, 0.79);
uniform vec3 fels_b : source_color = vec3(0.56, 0.53, 0.68);
uniform vec3 fels_c : source_color = vec3(0.42, 0.40, 0.58);
uniform vec3 fels_w : source_color = vec3(0.92, 0.76, 0.66);
uniform vec3 eis_a : source_color = vec3(0.72, 0.93, 1.0);
uniform vec3 eis_b : source_color = vec3(0.16, 0.56, 0.86);
uniform float nacht = 0.0;
uniform float see = 0.0;            // Wasserspiegel des Bergsees
uniform vec4 gletscher = vec4(150.0, 318.0, 62.0, 40.0);   // Mitte x/z, Halbachsen
varying vec3 wpos; varying vec3 wn;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec2 q = wpos.xz;
	float n1 = N(q * 0.0045);
	float n2 = N(q * 0.021);
	float n3 = N(q * 0.11);
	float auf = wn.y;
	float nah = smoothstep(110.0, 25.0, -VERTEX.z);
	// Almwiese mit Blütenteppichen
	vec3 g = mix(gras_a, gras_b, smoothstep(0.38, 0.62, n1 * 0.6 + n2 * 0.4));
	g *= mix(0.88, 1.08, smoothstep(0.4, 0.6, n3));
	vec2 bz = floor(q * 1.7); vec2 bf = fract(q * 1.7) - 0.5;
	float bh = fract(sin(dot(bz, vec2(12.98, 78.23))) * 4375.5);
	float bb = step(0.62, bh) * smoothstep(0.24, 0.14, length(bf - (vec2(fract(bh * 71.0), fract(bh * 37.0)) - 0.5) * 0.5)) * smoothstep(0.5, 0.6, N(q * 0.017 + 0.4)) * nah;
	vec3 bc = bh > 0.9 ? vec3(0.95, 0.2, 0.42) : (bh > 0.8 ? vec3(0.32, 0.28, 0.9) : (bh > 0.72 ? vec3(1.0, 0.78, 0.16) : vec3(1.0)));
	g = mix(g, bc, bb);
	// Fels: schräge Bänder, warme Lichter
	float hh = wpos.y + q.x * 0.22 - q.y * 0.12 + (n2 - 0.5) * 2.5 + (n1 - 0.5) * 10.0;
	float b1 = smoothstep(0.3, 0.7, sin(hh * 0.17) * 0.5 + 0.5);
	float b2 = smoothstep(0.55, 0.85, sin(hh * 0.52 + 1.0) * 0.5 + 0.5);
	vec3 f = mix(fels_a, fels_b, b1 * 0.65);
	f = mix(f, fels_c, b2 * 0.28);
	f = mix(f, fels_w, smoothstep(0.55, 0.75, n1) * 0.45);
	f *= mix(0.86, 1.1, n3);
	float fw = smoothstep(0.24, 0.36, (1.0 - auf) + (n2 - 0.5) * 0.16);
	fw = max(fw, smoothstep(-34.0, -40.0, wpos.y - n2 * 6.0) * 0.0);
	g = mix(g, f, fw);
	float r = mix(0.92, 0.8, fw);
	// Schnee
	float s = schnee(wpos, auf);
	// Schneestreifen auf den Felsbändern
	s = max(s, smoothstep(0.0, 14.0, wpos.y - grenze(q)) * smoothstep(0.62, 0.9, sin(hh * 0.52 + 2.6 + n3) * 0.5 + 0.5) * smoothstep(0.3, 0.5, auf + (n2 - 0.5) * 0.3));
	vec3 sf = schneefarbe(wpos, auf);
	g = mix(g, sf, s);
	r = mix(r, 0.62, s);
	vec3 em = vec3(0.0);
	// Gletscher: blaues Eis mit Querspalten
	vec2 e = (q - gletscher.xy) / gletscher.zw;
	float gl = smoothstep(1.1, 0.75, length(e) + (n2 - 0.5) * 0.7) * smoothstep(0.62, 0.82, auf);
	if (gl > 0.0) {
		float w = q.x * 0.42 + sin(q.y * 0.1 + n1 * 9.0) * 1.8 + n2 * 5.0;
		float sp = smoothstep(0.62, 0.95, sin(w) * 0.5 + 0.5) * smoothstep(0.35, 0.6, N(q * 0.03 + 0.2) + 0.12);
		vec3 ei = mix(sf, eis_a, 0.55 + 0.3 * n3);
		ei = mix(ei, eis_b, sp);
		g = mix(g, ei, gl);
		em += eis_b * sp * gl * 0.25 * (1.0 - nacht * 0.6);
		r = mix(r, 0.3, gl * 0.7);
	}
	// Seegrund: Kies, Algen und Lichtnetze
	if (wpos.y < see + 1.0 && wpos.y > -14.0 && q.y > 545.0) {
		float t = clamp((see - wpos.y) * 0.3, 0.0, 1.0);
		vec3 kies = mix(vec3(0.62, 0.66, 0.62), vec3(0.36, 0.5, 0.5), n3);
		kies = mix(kies, vec3(0.2, 0.52, 0.36), smoothstep(0.5, 0.66, n2) * 0.7);
		g = mix(g, kies, smoothstep(see + 1.0, see + 0.1, wpos.y + (n3 - 0.5) * 0.6));
		float a = N(q * 0.055 + TIME * vec2(0.013, 0.009));
		float b = N(q.yx * 0.048 - TIME * vec2(0.011, 0.012) + 0.37);
		em += vec3(0.3, 0.75, 0.85) * smoothstep(0.07, 0.0, abs(a - b)) * 0.4 * t * (1.0 - nacht);
	}
	// Glitzern im Schnee
	float gk = fract(sin(dot(floor(q * 9.0), vec2(41.3, 289.1))) * 17.7);
	em += vec3(0.9, 0.95, 1.0) * step(0.9965, gk) * s * nah * (0.5 + 0.5 * sin(TIME * 3.0 + gk * 9000.0)) * 0.8 * (1.0 - nacht * 0.7);
	ALBEDO = g;
	EMISSION = em;
	ROUGHNESS = r;
	SPECULAR = 0.3;
}
