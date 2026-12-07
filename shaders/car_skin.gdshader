shader_type spatial;
// Autolack mit Skin: Grundfarbe, zweite Farbe, Muster und Oberfläche (Finish).
// Muster werden im Fahrzeug-Raum berechnet (to_car: Mesh -> Fahrzeug, +X vorne, +Y oben, Z quer),
// dadurch liegen sie bei jedem Modell gleich, ohne passende UVs.
render_mode cull_disabled;

uniform vec4 paint_color : source_color = vec4(0.96, 0.77, 0.09, 1.0);
uniform vec4 color2 : source_color = vec4(0.93, 0.94, 0.95, 1.0);
// 0 einfarbig, 1 rennstreifen, 2 karo, 3 camo, 4 zickzack, 5 flammen, 6 sterne, 7 streifen,
// 8 graffiti, 9 spritzer, 10 blitze, 11 punkte, 12 waben, 13 carbon, 14 verlauf, 15 tribal, 16 pixel, 17 wellen
uniform int pattern = 0;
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

void vertex() {
	cp = (to_car * vec4(VERTEX, 1.0)).xyz;
	cu = (cp - car_min) / max(car_size, vec3(0.01));
}

float pattern_mask() {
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
	return 0.0;
}

void fragment() {
	float m = clamp(pattern_mask(), 0.0, 1.0);
	vec3 col = mix(paint_color.rgb, color2.rgb, m);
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
	SPECULAR = 0.5;
}
