shader_type spatial;
// Hügelland (Autobahn): Flickenteppich aus Feldern. Vertexfarbe r = gepflastert, g = Sand/Ufer, b = Feld, a = Bauland.
// felder: ein Bildpunkt je Feld (x, z der Feldmitte, Feldart, Reihenrichtung), dieselben Daten nutzt kulisse_autobahn.gd für die Pflanzen.
render_mode diffuse_lambert_wrap;
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D felder : filter_nearest, repeat_disable;
uniform vec2 f_org; uniform float f_zelle = 60.0; uniform ivec2 f_n = ivec2(1, 1);
uniform float nacht = 0.0;
uniform float nur_fels = 0.0;
varying vec3 wpos; varying vec3 wn; varying vec4 vm;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); vm = COLOR; }
float N(vec2 p) { return texture(noise_a, p).r; }
vec3 lin(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
void fragment() {
	float n1 = N(wpos.xz * 0.0045);
	float n2 = N(wpos.xz * 0.021);
	float n3 = N(wpos.xz * 0.11);
	float slope = 1.0 - wn.y;
	vec3 ga = lin(vec3(0.43, 0.72, 0.21)); vec3 gb = lin(vec3(0.66, 0.85, 0.31));
	vec3 gras = mix(ga, gb, smoothstep(0.38, 0.62, n1 * 0.6 + n2 * 0.4));
	gras *= mix(0.9, 1.08, smoothstep(0.4, 0.6, n3));
	// Mähstreifen auf dem Randstreifen und den Weiden
	vec3 g = gras;
	// nächstes und zweitnächstes Feld suchen
	ivec2 z = ivec2(floor((wpos.xz - f_org) / f_zelle));
	float d1 = 1e9; float d2 = 1e9; vec4 f1 = vec4(0.0); vec4 f2 = vec4(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec4 f = texelFetch(felder, clamp(z + ivec2(x, y), ivec2(0), f_n - 1), 0);
		float d = distance(f.xy, wpos.xz);
		if (d < d1) { d2 = d1; f2 = f1; d1 = d; f1 = f; } else if (d < d2) { d2 = d; f2 = f; }
	}
	// Abstand zur Feldgrenze in Metern
	float rand = dot((f1.xy + f2.xy) * 0.5 - wpos.xz, normalize(f2.xy - f1.xy + 1e-4)) + (n2 - 0.5) * 1.5;
	int art = int(f1.z + 0.5);
	vec2 ri = vec2(cos(f1.w), sin(f1.w));
	float q = dot(wpos.xz, vec2(-ri.y, ri.x));
	float aa = fwidth(q);
	float reihe = (sin(q * 3.927) * 0.5 + 0.5);                 // alle 1,6 m eine Reihe
	reihe = mix(reihe, 0.5, smoothstep(0.35, 1.0, aa));
	float breit = smoothstep(0.3, 0.7, sin(q * 0.52) * 0.5 + 0.5);    // breite Bahnen, auch von weitem sichtbar
	vec3 fa = gras; vec3 fb = gras;
	if (art == 0) { fa = mix(gras, gb, 0.35); fb = fa * 0.93; reihe = breit; }
	else if (art == 1) { fa = lin(vec3(1.0, 0.86, 0.13)); fb = lin(vec3(0.72, 0.76, 0.16)); }
	else if (art == 2) { fa = lin(vec3(0.96, 0.78, 0.36)); fb = lin(vec3(0.84, 0.62, 0.25)); }
	else if (art == 3) { fa = lin(vec3(0.66, 0.46, 0.89)); fb = lin(vec3(0.44, 0.52, 0.36)); }
	else if (art == 4) { fa = lin(vec3(0.42, 0.68, 0.24)); fb = lin(vec3(0.44, 0.46, 0.22)); }
	else if (art == 5) {
		float st = floor(q / 6.4 + 0.5); float w = mod(st, 5.0);
		fa = w < 0.5 ? vec3(0.95, 0.22, 0.24) : (w < 1.5 ? vec3(1.0, 0.8, 0.2) : (w < 2.5 ? vec3(0.98, 0.5, 0.72) : (w < 3.5 ? vec3(1.0, 0.97, 0.9) : vec3(1.0, 0.52, 0.16))));
		fa = lin(fa); fb = mix(fa, lin(vec3(0.36, 0.6, 0.26)), 0.7);
	}
	else if (art == 6) { fa = lin(vec3(0.93, 0.72, 0.16)); fb = lin(vec3(0.42, 0.56, 0.2)); }
	else { fa = lin(vec3(0.52, 0.74, 0.3)); fb = lin(vec3(0.72, 0.58, 0.38)); }
	vec3 feld = mix(fb, fa, reihe) * mix(0.93, 1.06, breit) * mix(0.93, 1.07, n3);
	// Feldwege zwischen den Feldern: heller Weg mit zwei Fahrspuren oder nur ein Grasstreifen
	float weg_da = step(0.42, fract((f1.x + f2.x) * 0.37 + (f1.y + f2.y) * 0.23));
	float gr = smoothstep(3.0, 2.2, rand);
	float spur = smoothstep(1.7, 1.4, rand) * smoothstep(0.25, 0.55, rand);
	vec3 weg = lin(vec3(0.93, 0.81, 0.6)) * mix(0.93, 1.07, n3);
	feld = mix(feld, gras * 0.96, gr);
	feld = mix(feld, weg, spur * weg_da);
	g = mix(g, feld, smoothstep(0.42, 0.58, vm.b + (n3 - 0.5) * 0.12));
	// Ufer
	vec3 sand = mix(lin(vec3(0.98, 0.87, 0.62)), lin(vec3(0.88, 0.7, 0.46)), n2);
	g = mix(g, sand, smoothstep(0.35, 0.6, vm.g + (n2 - 0.5) * 0.35));
	// Bauland: ockerfarbener Boden mit Reifenspuren
	float rs = smoothstep(0.55, 0.8, sin(wpos.x * 2.1 + sin(wpos.z * 0.12) * 9.0) * 0.5 + 0.5) * smoothstep(0.45, 0.6, n2);
	vec3 bau = mix(lin(vec3(0.93, 0.74, 0.48)), lin(vec3(0.82, 0.6, 0.38)), smoothstep(0.35, 0.65, n2) * 0.7 + rs * 0.4);
	g = mix(g, bau, smoothstep(0.35, 0.6, vm.a + (n2 - 0.5) * 0.4));
	// Fels: breite, warme Schichten
	float hh = wpos.y + (n2 - 0.5) * 1.2 + (n1 - 0.5) * 7.0;
	float b1 = smoothstep(0.35, 0.65, sin(hh * 0.62) * 0.5 + 0.5);
	float b2 = smoothstep(0.55, 0.8, sin(hh * 1.73 + 1.0) * 0.5 + 0.5);
	vec3 fels = mix(lin(vec3(0.95, 0.78, 0.6)), lin(vec3(0.76, 0.54, 0.44)), b1 * 0.75);
	fels = mix(fels, lin(vec3(0.55, 0.45, 0.52)), b2 * 0.35) * mix(0.9, 1.08, n3);
	// Platten (Rastplatz)
	vec2 pq = wpos.xz * 0.3;
	vec2 pf = abs(fract(pq) - 0.5);
	float fug = smoothstep(0.455, 0.485, max(pf.x, pf.y)) * smoothstep(120.0, 20.0, -VERTEX.z);
	vec3 pl = mix(lin(vec3(0.72, 0.7, 0.7)), lin(vec3(0.66, 0.63, 0.65)), fract(sin(dot(floor(pq), vec2(12.98, 78.23))) * 4375.5)) * mix(1.0, 0.8, fug);
	g = mix(g, pl, smoothstep(0.42, 0.58, vm.r + (n3 - 0.5) * 0.06));
	float fw = smoothstep(0.26, 0.38, slope + (n2 - 0.5) * 0.12) * (1.0 - smoothstep(0.42, 0.58, vm.r));
	g = mix(g, fels, max(fw, nur_fels));
	ALBEDO = g;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
