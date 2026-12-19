shader_type spatial;
// Autolack mit Skin: Grundfarbe, zweite Farbe, Muster und Oberfläche (Finish).
// Muster werden im Fahrzeug-Raum berechnet (to_car: Mesh -> Fahrzeug, +X vorne, +Y oben, Z quer),
// dadurch liegen sie bei jedem Modell gleich, ohne passende UVs.
render_mode cull_disabled;

uniform vec4 paint_color : source_color = vec4(0.96, 0.77, 0.09, 1.0);
uniform vec4 color2 : source_color = vec4(0.93, 0.94, 0.95, 1.0);
// 0 einfarbig, 1 rennstreifen, 2 karo, 3 camo, 4 zickzack, 5 flammen, 6 sterne, 7 streifen,
// 8 graffiti, 9 spritzer, 10 blitze, 11 punkte, 12 waben, 13 carbon, 14 verlauf, 15 tribal, 16 pixel, 17 wellen
// bewegt (19.12.): 18 neon, 19 lava, 20 plasma, 21 regenbogen, 22 digital, 23 feuer, 24 galaxie, 25 flut,
// 26 hologramm, 27 gewitter, 28 platine, 29 nordlicht, 30 wabenpuls, 31 glitch, 32 sonar, 33 fluessigmetall
// fest: 40 tiger, 41 zebra, 42 splitter, 43 sonnenstrahl, 44 halbton, 45 chamaeleon, 46 kristall, 47 marmor,
// 48 schuppen, 49 schachbrett-diagonal, 50 doppelstreifen, 51 startnummer, 52 topografie, 53 leopard
uniform int pattern = 0;
uniform vec4 color3 : source_color = vec4(0.1, 0.8, 1.0, 1.0);
uniform float glow = 0.0;       // Leuchtkraft der zweiten Farbe (Neon)
uniform float speed = 1.0;      // Tempo bewegter Muster
uniform float metal = 0.55;
uniform float rough = 0.28;
uniform float coat = 1.0;
uniform float pearl = 0.0;      // Perleffekt: Farbe kippt am Rand zur zweiten Farbe
uniform mat4 to_car = mat4(1.0);
uniform vec3 car_min = vec3(-2.2, 0.0, -1.0);
uniform vec3 car_size = vec3(4.4, 1.4, 2.0);

varying vec3 cp;   // Position im Fahrzeug (Meter)
varying vec3 cu;   // 0..1 im Fahrzeug-Quader

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec3 hue(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

float fbm(vec3 p) {
	float a = 0.5;
	float r = 0.0;
	for (int i = 0; i < 4; i++) {
		r += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return r;
}

void vertex() {
	cp = (to_car * vec4(VERTEX, 1.0)).xyz;
	cu = (cp - car_min) / max(car_size, vec3(0.01));
}

// extra_col: dritte Farbe mit Anteil a; pulse_glow: Leuchten zeitlich moduliert
float pattern_mask(float T, inout vec4 extra_col, inout float pulse_glow) {
	float c = cu.z - 0.5;            // quer, Mitte = 0
	if (pattern == 1) {              // zwei Rennstreifen über die ganze Länge
		float a = abs(c);
		return step(0.035, a) * (1.0 - step(0.11, a));
	}
	if (pattern == 7) {              // ein seitlicher Streifen
		return step(0.44, cu.y) * (1.0 - step(0.53, cu.y));
	}
	if (pattern == 2) {              // Zielflagge
		vec3 q = floor(cp / 0.32);
		return mod(q.x + q.y + q.z, 2.0);
	}
	if (pattern == 3) {              // Tarnflecken
		float n = vnoise(cp * 1.4) * 0.65 + vnoise(cp * 3.1) * 0.35;
		return step(0.52, n);
	}
	if (pattern == 4) {              // Zickzack an den Flanken
		float tri = abs(fract(cu.x * 7.0) - 0.5) * 2.0;
		float y = 0.42 + tri * 0.12;
		return step(abs(cu.y - y), 0.045);
	}
	if (pattern == 5) {              // Flammen von vorne nach hinten
		float tongue = 0.3 + 0.22 * pow(abs(sin(cu.y * 13.0 + cu.z * 4.0)), 1.5) + (vnoise(cp * 2.5) - 0.5) * 0.12;
		return step(1.0 - cu.x, tongue) * step(0.12, cu.y);
	}
	if (pattern == 6) {              // Sternenhimmel
		vec3 g = cp * 4.0;
		vec3 id = floor(g);
		float h = hash(id);
		if (h < 0.72) return 0.0;
		vec3 f = fract(g) - 0.5 - (vec3(hash(id + 7.0), hash(id + 13.0), hash(id + 29.0)) - 0.5) * 0.4;
		float r = 0.04 + (h - 0.72) * 0.3;
		float star = min(abs(f.x) * abs(f.y), min(abs(f.y) * abs(f.z), abs(f.x) * abs(f.z)));
		return step(length(f), r) + step(star, 0.0012) * step(length(f), r * 2.5);
	}
	if (pattern == 8) {              // Graffiti: verwirbelte Sprühbahnen mit Sprühnebel
		vec3 q = cp * 0.8 + vec3(vnoise(cp * 1.7), vnoise(cp * 1.7 + 11.0), vnoise(cp * 1.7 + 23.0)) * 1.6;
		float n = vnoise(q * 1.3);
		float band = 1.0 - smoothstep(0.07, 0.11, abs(fract(n * 3.5) - 0.5));
		float mist = step(0.93, hash(floor(cp * 40.0))) * step(0.45, vnoise(cp * 1.1));
		return max(band * step(0.35, vnoise(cp * 0.7 + 5.0)), mist);
	}
	if (pattern == 9) {              // Farbspritzer
		float blob = step(0.62, vnoise(cp * 2.2) * 0.75 + vnoise(cp * 6.0) * 0.25);
		vec3 g = cp * 9.0;
		float drop = step(0.9, hash(floor(g))) * step(length(fract(g) - 0.5), 0.3);
		return max(blob, drop);
	}
	if (pattern == 10) {             // Blitze an den Flanken
		float m = 0.0;
		for (int b = 0; b < 3; b++) {
			float fb = float(b);
			float seg = floor(cu.x * 9.0 + fb * 3.1);
			float off = (hash(vec3(seg, fb, 1.0)) - 0.5) * 0.22;
			float off2 = (hash(vec3(seg + 1.0, fb, 1.0)) - 0.5) * 0.22;
			float y = 0.3 + fb * 0.12 + mix(off, off2, fract(cu.x * 9.0 + fb * 3.1));
			m = max(m, step(abs(cu.y - y), 0.018));
		}
		return m;
	}
	if (pattern == 11) {             // Punkte
		vec2 g = vec2(cp.x, cp.y + cp.z) * 2.6;
		vec2 f = fract(g) - 0.5;
		return step(length(f), 0.3);
	}
	if (pattern == 12) {             // Waben (sechseckig, Umrisse)
		vec2 p = vec2(cp.x + cp.z * 0.3, cp.y + cp.z * 0.7) * 3.0;
		vec2 r = vec2(1.0, 1.7320508);
		vec2 h = r * 0.5;
		vec2 a = mod(p, r) - h;
		vec2 b = mod(p - h, r) - h;
		vec2 gv = dot(a, a) < dot(b, b) ? a : b;
		vec2 ag = abs(gv);
		float d = max(dot(ag, normalize(vec2(1.0, 1.7320508))), ag.x);
		return step(0.42, d);
	}
	if (pattern == 13) {             // Carbon-Gewebe (Zwischentöne)
		vec2 p = vec2(cp.x + cp.y, cp.z + cp.y) * 14.0;
		vec2 c = floor(p);
		vec2 f = fract(p);
		float dir = mod(c.x + c.y, 2.0);
		float w = dir > 0.5 ? f.x : f.y;
		return 0.35 + 0.4 * sin(w * 3.14159);
	}
	if (pattern == 14) {             // Farbverlauf von vorne nach hinten
		return smoothstep(0.15, 0.85, 1.0 - cu.x);
	}
	if (pattern == 15) {             // Tribal-Schwünge an den Seiten
		float y = cu.y - 0.45;
		float wv = sin(cu.x * 11.0 + sin(cu.x * 4.0) * 1.5);
		float blade = step(abs(y - wv * 0.09), 0.05 * (0.4 + 0.6 * abs(sin(cu.x * 5.5))));
		float hook = step(abs(y + 0.12 - wv * 0.05), 0.02) * step(0.5, fract(cu.x * 2.75));
		return max(blade, hook) * step(0.1, cu.y);
	}
	if (pattern == 16) {             // Pixel-Blöcke
		vec3 q = floor(cp / 0.22);
		return step(0.62, hash(q + 3.0)) * step(0.3, vnoise(cp * 0.9));
	}
	if (pattern == 17) {             // Wellen an den Flanken
		float w1 = step(abs(cu.y - 0.42 - 0.06 * sin(cu.x * 16.0)), 0.035);
		float w2 = step(abs(cu.y - 0.58 - 0.05 * sin(cu.x * 16.0 + 1.6)), 0.025);
		return max(w1, w2);
	}
	if (pattern == 18) {             // Neonlinien, die nach hinten laufen
		float l1 = step(abs(cu.y - 0.47), 0.018);
		float l3 = step(abs(cu.y - 0.3), 0.012);
		float l2 = step(abs(abs(c) - 0.28), 0.016) * step(0.62, cu.y);
		float chev = step(abs(fract(cu.x * 6.0 - abs(c) * 1.5) - 0.5), 0.03) * step(0.62, cu.y) * step(abs(c), 0.26);
		float run = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(cu.x * 18.0 + T * 7.0), 6.0);
		pulse_glow = run;
		return max(max(l1, l3), max(l2, chev));
	}
	if (pattern == 19) {             // Lava: glühende Risse, die fließen
		float n = fbm(cp * 1.8 + vec3(T * 0.25, -T * 0.15, 0.0));
		float crack = 1.0 - smoothstep(0.0, 0.06, abs(n - 0.5));
		pulse_glow = 0.6 + 0.4 * sin(T * 2.0 + n * 9.0);
		extra_col = vec4(color3.rgb, smoothstep(0.02, 0.0, abs(n - 0.5)));
		return crack;
	}
	if (pattern == 20) {             // Plasma in drei Farben
		float v = sin(cp.x * 2.3 + T) + sin(cp.y * 3.1 - T * 1.3) + sin((cp.x + cp.z) * 2.0 + T * 0.7) + sin(length(cp.xz) * 3.0 - T * 1.7);
		v = v * 0.25 + 0.5;
		extra_col = vec4(color3.rgb, smoothstep(0.55, 0.9, v));
		pulse_glow = 0.7 + 0.3 * sin(T * 3.0);
		return smoothstep(0.2, 0.55, v);
	}
	if (pattern == 21) {             // Regenbogen läuft über das Auto
		extra_col = vec4(hue(fract(cu.x * 0.8 + cu.y * 0.3 - T * 0.15)), 0.85);
		return 0.0;
	}
	if (pattern == 22) {             // Digitalregen: fallende Zeichenspalten
		vec2 g = vec2(cp.x + cp.z * 0.7, cp.y) * vec2(9.0, 14.0);
		float col_id = floor(g.x);
		float spd = 1.0 + hash(vec3(col_id, 1.0, 2.0)) * 2.0;
		float yy = g.y + T * spd * 6.0;
		float cell = step(0.3, hash(vec3(col_id, floor(yy), floor(T * 6.0))));
		float trail = fract(-yy * 0.08 + hash(vec3(col_id, 5.0, 3.0)));
		pulse_glow = trail;
		return cell * step(0.35, trail) * step(abs(fract(g.x) - 0.5), 0.36);
	}
	if (pattern == 23) {             // lodernde Flammen von vorne
		float n = fbm(vec3(cp.x * 1.5 + T * 2.2, cp.y * 3.0, cp.z * 1.5));
		float edge = (1.0 - cu.x) * 1.25 + (n - 0.5) * 0.7 - cu.y * 0.15;
		extra_col = vec4(color3.rgb, smoothstep(0.75, 0.95, edge));
		pulse_glow = 0.8 + 0.2 * sin(T * 11.0 + n * 6.0);
		return smoothstep(0.45, 0.55, edge) * step(0.1, cu.y);
	}
	if (pattern == 24) {             // Galaxie: Nebel + funkelnde Sterne
		float n = fbm(cp * 0.9 + vec3(0.0, 0.0, T * 0.06));
		vec3 g = cp * 7.0;
		vec3 id = floor(g);
		float h = hash(id);
		float tw = 0.5 + 0.5 * sin(T * 4.0 + h * 40.0);
		float star = step(0.93, h) * step(length(fract(g) - 0.5), 0.09) * tw;
		extra_col = vec4(color3.rgb, smoothstep(0.55, 0.75, n) * 0.8);
		pulse_glow = 1.0;
		return max(smoothstep(0.35, 0.6, n) * 0.6, star);
	}
	if (pattern == 25) {             // Flut: Wellen schwappen über die Flanken
		float w = 0.38 + 0.08 * sin(cu.x * 14.0 - T * 3.0) + 0.04 * sin(cu.x * 31.0 + T * 4.5);
		float foam = step(abs(cu.y - w), 0.02);
		extra_col = vec4(color3.rgb, foam);
		return step(cu.y, w);
	}
	if (pattern == 26) {             // Hologramm: schillernd mit Scan-Streifen
		float scan = step(0.86, fract(cu.y * 22.0 - T * 1.5));
		float band = smoothstep(0.0, 0.08, fract(cu.x * 0.5 - T * 0.25)) * (1.0 - smoothstep(0.08, 0.2, fract(cu.x * 0.5 - T * 0.25)));
		extra_col = vec4(hue(fract(cu.x * 1.5 + cu.y + T * 0.1)), 0.45);
		pulse_glow = 0.6 + band * 2.0;
		return max(scan, band);
	}
	if (pattern == 27) {             // Gewitter: Blitze flackern auf
		float m = 0.0;
		float flick = step(0.7, hash(vec3(floor(T * 7.0), 3.0, 1.0)));
		for (int b = 0; b < 3; b++) {
			float fb = float(b);
			float seg = floor(cu.x * 12.0 + fb * 3.1);
			float off = (hash(vec3(seg, fb, floor(T * 2.0))) - 0.5) * 0.25;
			float off2 = (hash(vec3(seg + 1.0, fb, floor(T * 2.0))) - 0.5) * 0.25;
			float y = 0.3 + fb * 0.13 + mix(off, off2, fract(cu.x * 12.0 + fb * 3.1));
			m = max(m, step(abs(cu.y - y), 0.014));
		}
		pulse_glow = 0.25 + flick * 2.5;
		return m;
	}
	if (pattern == 28) {             // Platine: Leiterbahnen mit laufenden Signalen
		vec2 p = vec2(cp.x + cp.z * 0.5, cp.y + cp.z * 0.5) * 4.0;
		vec2 id = floor(p);
		vec2 f = fract(p);
		float hh = hash(vec3(id, 4.0));
		float line = hh < 0.5 ? step(abs(f.y - 0.5), 0.05) : step(abs(f.x - 0.5), 0.05);
		float pad = step(length(f - 0.5), 0.14) * step(0.7, hash(vec3(id, 9.0)));
		pulse_glow = 0.3 + pow(0.5 + 0.5 * sin((id.x + id.y) * 0.9 - T * 5.0), 8.0) * 2.5;
		return max(line, pad);
	}
	if (pattern == 29) {             // Nordlicht: weiche Bänder, die wehen
		float y = cu.y + 0.12 * sin(cu.x * 6.0 + T * 0.8) + 0.06 * sin(cu.x * 13.0 - T * 1.3);
		float b1 = exp(-pow((y - 0.55) * 9.0, 2.0));
		float b2 = exp(-pow((y - 0.4) * 12.0, 2.0));
		extra_col = vec4(color3.rgb, b2);
		return b1;
	}
	if (pattern == 30) {             // Waben mit Lichtwelle
		vec2 p = vec2(cp.x + cp.z * 0.3, cp.y + cp.z * 0.7) * 3.0;
		vec2 r = vec2(1.0, 1.7320508);
		vec2 h = r * 0.5;
		vec2 a = mod(p, r) - h;
		vec2 b = mod(p - h, r) - h;
		vec2 gv = dot(a, a) < dot(b, b) ? a : b;
		vec2 cid = p - gv;
		vec2 ag = abs(gv);
		float d = max(dot(ag, normalize(vec2(1.0, 1.7320508))), ag.x);
		float wave = pow(0.5 + 0.5 * sin(cid.x * 0.8 - T * 4.0), 10.0);
		extra_col = vec4(color3.rgb, wave * 0.8 * (1.0 - step(0.42, d)));
		pulse_glow = 0.5 + wave * 2.0;
		return step(0.42, d);
	}
	if (pattern == 31) {             // Glitch: verschobene Blöcke blitzen auf
		float row = floor(cu.y * 18.0);
		float tt = floor(T * 9.0);
		float shift = (hash(vec3(row, tt, 2.0)) - 0.5) * step(0.75, hash(vec3(row, tt, 5.0)));
		float blk = step(0.8, hash(vec3(floor((cu.x + shift) * 14.0), row, tt)));
		extra_col = vec4(color3.rgb, blk * step(0.5, hash(vec3(row, tt, 8.0))));
		return blk;
	}
	if (pattern == 32) {             // Sonar: Ringe laufen vom Heck nach vorne
		float d = length(vec2(cp.x - car_min.x, cp.z * 0.5));
		float ring = pow(0.5 + 0.5 * sin(d * 9.0 - T * 6.0), 18.0);
		pulse_glow = 1.5;
		return ring;
	}
	if (pattern == 33) {             // Flüssigmetall: wabernde Spiegel-Flecken
		float n = fbm(cp * 1.3 + vec3(T * 0.3, T * 0.2, -T * 0.25));
		return smoothstep(0.45, 0.6, n);
	}
	// ---- neue feste Muster ----
	if (pattern == 40) {             // Tigerstreifen
		float n = vnoise(cp * vec3(1.0, 4.0, 1.0));
		float st = abs(fract(cu.x * 6.0 + n * 0.9 + cu.y * 0.6) - 0.5);
		return step(st, 0.13 * (0.4 + n));
	}
	if (pattern == 41) {             // Zebra
		float n = vnoise(cp * 1.7);
		return step(0.5, fract((cu.x + cu.y * 0.6) * 9.0 + n * 1.2));
	}
	if (pattern == 42) {             // Splitter: Dreiecksmosaik, zwei Töne
		vec2 p = vec2(cp.x + cp.z * 0.4, cp.y + cp.z * 0.4) * 2.8;
		vec2 id = floor(p);
		vec2 f = fract(p);
		float tri = step(f.x, f.y);
		float hh = hash(vec3(id, tri));
		extra_col = vec4(color3.rgb, step(0.82, hh));
		return step(0.5, hh);
	}
	if (pattern == 43) {             // Sonnenstrahlen von vorne
		vec2 d = vec2(cu.x - 1.1, cu.y - 0.4);
		float a = atan(d.y, d.x);
		return step(0.5, fract(a * 4.0));
	}
	if (pattern == 44) {             // Halbtonpunkte, nach hinten größer
		vec2 g = vec2(cp.x, cp.y + cp.z) * 7.0;
		vec2 f = fract(g) - 0.5;
		return step(length(f), 0.5 * (1.0 - cu.x));
	}
	if (pattern == 45) {             // Chamäleon: kippt je nach Blickwinkel (Farbe im Fragment)
		return 0.0;
	}
	if (pattern == 46) {             // Kristall: Facetten
		vec3 q = floor(cp * 2.5 + vnoise(cp * 2.0) * 0.8);
		extra_col = vec4(color3.rgb, step(0.85, hash(q + 4.0)));
		return hash(q) * 0.8;
	}
	if (pattern == 47) {             // Marmor
		float n = fbm(cp * 1.4);
		float v = abs(sin((cp.x + cp.y) * 3.0 + n * 9.0));
		return 1.0 - smoothstep(0.0, 0.18, v);
	}
	if (pattern == 48) {             // Drachenschuppen
		vec2 p = vec2(cp.x * 5.0, (cp.y + cp.z * 0.5) * 6.0);
		p.x += step(1.0, mod(floor(p.y), 2.0)) * 0.5;
		vec2 f = fract(p) - vec2(0.5, 0.0);
		float sc = length(f * vec2(1.0, 1.3));
		return smoothstep(0.42, 0.5, sc) * (1.0 - smoothstep(0.5, 0.6, sc)) + (1.0 - sc) * 0.25;
	}
	if (pattern == 49) {             // diagonale Bänder
		return step(0.5, fract((cu.x + cu.y) * 5.0));
	}
	if (pattern == 50) {             // doppelte Seitenstreifen mit Kante
		float a = step(abs(cu.y - 0.4), 0.04);
		float b = step(abs(cu.y - 0.5), 0.015);
		extra_col = vec4(color3.rgb, b);
		return max(a, b);
	}
	if (pattern == 51) {             // Startnummer-Kreis an der Tür + Haubenstreifen
		vec2 d = vec2((cu.x - 0.5) * car_size.x, (cu.y - 0.45) * car_size.y);
		float circ = step(length(d), 0.38) * step(0.3, abs(c));
		float hood = step(abs(c), 0.06) * step(0.6, cu.x);
		return max(circ, hood);
	}
	if (pattern == 52) {             // Höhenlinien (Topografie)
		float n = fbm(cp * 0.8);
		return 1.0 - smoothstep(0.0, 0.12, abs(fract(n * 9.0) - 0.5) * 2.0);
	}
	if (pattern == 53) {             // Leopard
		vec3 g = cp * 3.0;
		vec3 id = floor(g);
		vec3 f = fract(g) - 0.5 - (vec3(hash(id + 1.0), hash(id + 2.0), hash(id + 3.0)) - 0.5) * 0.4;
		float r = length(f);
		extra_col = vec4(color3.rgb, step(r, 0.18));
		return step(r, 0.3) * step(0.18, r) + step(r, 0.18) * 0.0;
	}
	return 0.0;
}

void fragment() {
	vec4 extra_col = vec4(0.0);
	float pulse_glow = 1.0;
	float m = clamp(pattern_mask(TIME * speed, extra_col, pulse_glow), 0.0, 1.0);
	vec3 col = mix(paint_color.rgb, color2.rgb, m);
	if (pattern == 45) {
		float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		col = mix(mix(paint_color.rgb, color2.rgb, smoothstep(0.1, 0.6, fr)), color3.rgb, smoothstep(0.55, 0.95, fr));
	}
	col = mix(col, extra_col.rgb, clamp(extra_col.a, 0.0, 1.0));
	if (pearl > 0.0) {
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		vec3 sheen = col * 1.7 + vec3(0.05, 0.03, 0.1);
		col = mix(col, sheen, fr * 0.6 * pearl);
	}
	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = rough;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.05;
	if (glow > 0.0) {
		vec3 gc = mix(color2.rgb * m, extra_col.rgb, clamp(extra_col.a, 0.0, 1.0) * step(0.001, extra_col.a));
		EMISSION = max(gc, color2.rgb * m) * glow * pulse_glow;
	}
	SPECULAR = 0.5;
}
