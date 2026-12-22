shader_type spatial;
// Tiere, Boote und Zuschauer: Bewegung komplett in der Grafikkarte, kostet die Spiellogik nichts.
// INSTANCE_CUSTOM: x = Phase 0..1, y = Radius / Strecke (m), z = Tempo, w = Farbe 0..1 (Akzent-Palette)
render_mode cull_disabled, diffuse_lambert_wrap;
uniform int art = 0;   // 1 Möwe, 2 Fisch, 3 Krabbe, 4 Delfin, 5 Boot, 6 Figur, 7 Ballon, 8 Qualle,
// 9 Vierbeiner, 10 Bodenvogel, 11 Schwimmer. Bei 9 bis 11 sagt UV.x, welches Teil es ist:
// 0 Körper, 1 Kopf/Hals, 2 und 3 Beine (gegengleich), 4 Schwanz, 5 Flügel
uniform float nacht = 0.0;
uniform float unterwasser = 0.0;
uniform float pegel = 100.0;   // Wasserstand: Fische und Quallen bleiben darunter
uniform vec3 kopf = vec3(0.6, 1.0, 0.0);   // Drehpunkt des Halses (9 bis 11)
uniform float kopf_tief = 0.9;             // wie weit der Kopf beim Fressen sinkt (Bogenmaß)
uniform float huefte = 0.7;                // Höhe des Beinansatzes (9)
uniform float schlag = 7.0;                // Flügelschlag je Sekunde (1): große Vögel 2 bis 3
uniform vec3 akzent[8] : source_color;
varying flat vec4 inst;
varying vec3 wpos;

mat3 rotY(float a) { float c = cos(a); float s = sin(a); return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)); }
mat3 rotZ(float a) { float c = cos(a); float s = sin(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }
mat3 rotX(float a) { float c = cos(a); float s = sin(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }

void vertex() {
	inst = INSTANCE_CUSTOM;
	float ph = inst.x * 6.2831;
	float R = inst.y;
	float t = TIME * inst.z;
	vec3 p = VERTEX;
	vec3 nn = NORMAL;
	if (art == 1) {
		// Möwe: Vorwärts = +X, Flügel entlang Z
		float gl = smoothstep(-0.2, 0.5, sin(t * 0.7 + ph));
		float f = sin(TIME * schlag + ph * 3.0) * 0.55 * gl + 0.12;
		p.y += abs(p.z) * f + p.z * p.z * -0.12 * f;
		float a = t + ph;
		mat3 r = rotY(-a - 1.5708) * rotX(-0.35);
		p = r * p + vec3(cos(a) * R, sin(t * 1.7 + ph) * 1.6, sin(a) * R);
		nn = r * nn;
	} else if (art == 2) {
		p.z += sin(TIME * 9.0 * inst.z + ph * 5.0 - p.x * 5.0) * 0.12 * smoothstep(0.3, -0.6, p.x);
		float a = t * 0.6 + ph;
		mat3 r = rotY(-a - 1.5708);
		float rr = R * (0.75 + 0.25 * sin(ph * 7.0));
		p = r * p + vec3(cos(a) * rr, sin(t * 0.9 + ph * 3.0) * 0.5 + (fract(inst.x * 17.0) - 0.5) * 2.6, sin(a) * rr);
		nn = r * nn;
	} else if (art == 3) {
		float w = sin(t + ph) * 1.4;
		float mv = smoothstep(0.1, 0.5, abs(cos(t + ph)));
		p.y += abs(sin(TIME * 14.0 + p.z * 9.0 + p.x * 4.0)) * 0.05 * mv * step(0.25, abs(p.z));
		p.z += clamp(w, -1.0, 1.0) * R;
	} else if (art == 4) {
		// Delfin: Sprungbogen entlang +X, dazwischen unter Wasser
		float u = fract(t * 0.16 + inst.x);
		float s = (u - 0.5) * 2.0;
		float x = s * R;
		float y = (1.0 - s * s * 5.5) * R * 0.32;
		float ang = atan(-2.0 * s * 5.5 * 0.32);
		p.y += -0.05 * p.x * p.x;
		mat3 r = rotZ(clamp(ang, -1.1, 1.1));
		p = r * p + vec3(x, max(y, -7.0), 0.0);
		nn = r * nn;
	} else if (art == 5) {
		mat3 r = rotX(sin(TIME * 0.9 + ph) * 0.05) * rotZ(sin(TIME * 0.7 + ph * 2.0) * 0.035);
		p = r * p; nn = r * nn;
		p.y += sin(TIME * 0.8 + ph) * 0.14;
		if (R > 0.0) p.x += sin(t * 0.1 + ph) * R;
	} else if (art == 6) {
		float j = abs(sin(TIME * 5.0 * inst.z + ph));
		float arm = UV.y;   // Arme winken
		p.y *= 1.0 + 0.06 * j;
		p.y += j * 0.12 * R;
		p.x += sin(TIME * 7.0 * inst.z + ph) * arm * 0.14 * R;
	} else if (art == 7) {
		p += vec3(sin(TIME * 0.07 + ph) * R, sin(TIME * 0.2 + ph * 2.0) * 1.5, cos(TIME * 0.06 + ph) * R);
	} else if (art == 8) {
		float pu = sin(TIME * 1.8 + ph);
		p.xz *= 1.0 + pu * 0.12 * step(0.0, p.y);
		p.xz += vec2(sin(TIME * 1.5 + p.y * 2.0 + ph), cos(TIME * 1.3 + p.y * 2.3)) * 0.12 * step(p.y, 0.0) * -p.y;
		p.y += pu * 0.25 + sin(TIME * 0.4 + ph) * 0.8;
	}
	else if (art == 9) {
		// Vierbeiner, vorwärts = +X. R > 0: läuft im Kreis mit Radius R, R = 0: steht und frisst
		float teil = floor(UV.x + 0.5);
		float geht = step(0.01, R);
		if (teil == 1.0) {
			float fr = smoothstep(-0.2, 0.5, sin(TIME * 0.35 + ph)) * (1.0 - geht);
			float w = -fr * kopf_tief + sin(TIME * mix(2.2, 5.0 * inst.z, geht) + ph) * 0.05;
			mat3 r = rotZ(w) * rotY(sin(TIME * 0.5 + ph * 2.0) * 0.35 * (1.0 - fr) * (1.0 - geht));
			p = r * (p - kopf) + kopf; nn = r * nn;
		} else if (teil == 2.0 || teil == 3.0) {
			float w = sin(TIME * 6.0 * inst.z + ph + (teil == 2.0 ? 0.0 : 3.1416)) * 0.5 * geht;
			p.x += clamp(huefte - p.y, 0.0, 3.0) * w;
		} else if (teil == 4.0) {
			p.z += sin(TIME * 2.6 + ph) * clamp(huefte + 0.3 - p.y, 0.0, 1.5) * 0.4;
		}
		if (geht > 0.5) {
			p.y += abs(sin(TIME * 6.0 * inst.z + ph)) * 0.05;
			float a = TIME * inst.z * 1.3 / R + ph;
			mat3 r = rotY(-a - 1.5708);
			p = r * p + vec3(cos(a) * R, 0.0, sin(a) * R); nn = r * nn;
		}
	} else if (art == 10) {
		// Tauben, Hühner: picken und hüpfen ein Stück
		float teil = floor(UV.x + 0.5);
		if (teil == 1.0) {
			float pi2 = smoothstep(0.3, 0.6, sin(TIME * 0.8 + ph)) * (0.5 + 0.5 * sin(TIME * 9.0 + ph));
			mat3 r = rotZ(-pi2 * kopf_tief);
			p = r * (p - kopf) + kopf; nn = r * nn;
		}
		float u = t * 0.35 + ph;
		float sp = floor(u) + smoothstep(0.75, 1.0, fract(u));
		p.y += sin(smoothstep(0.75, 1.0, fract(u)) * 3.1416) * 0.12 * step(0.01, R);
		mat3 r = rotY(sp * 2.4 + ph);
		p = r * p + vec3(cos(sp * 1.9) * R, 0.0, sin(sp * 2.7) * R); nn = r * nn;
	} else if (art == 11) {
		// Schwäne, Enten, Robben: gleiten im Kreis, schaukeln auf dem Wasser
		float teil = floor(UV.x + 0.5);
		if (teil == 1.0) {
			mat3 r = rotZ(-smoothstep(0.75, 0.95, sin(TIME * 0.3 + ph * 2.0)) * kopf_tief) * rotY(sin(TIME * 0.45 + ph) * 0.3);
			p = r * (p - kopf) + kopf; nn = r * nn;
		}
		p.y += sin(TIME * 1.1 + ph) * 0.05;
		if (R > 0.0) {
			float a = t * 0.8 / R + ph;
			mat3 r = rotY(-a - 1.5708);
			p = r * p + vec3(cos(a) * R, 0.0, sin(a) * R); nn = r * nn;
		}
	}
	if ((art == 4 || art == 5 || art == 11) && pegel < 99.0) {
		// Meer mit Gezeiten: die Lage im Mesh gilt für den normalen Meeresspiegel -1.6
		p.y += (pegel + 1.6) / length(MODEL_MATRIX[1].xyz);
	}
	if (unterwasser > 0.5) {
		// bei Ebbe liegt das Riff trocken: Schwärme verschwinden, statt in der Luft zu schwimmen
		float ob = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y;
		p *= smoothstep(ob + 0.4, ob + 1.6, pegel);
	}
	VERTEX = p;
	NORMAL = nn;
	wpos = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
}

vec3 lin(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }

void fragment() {
	vec3 c = lin(COLOR.rgb);
	float k = floor(UV2.x + 0.5);
	if (k == 4.0) c *= akzent[int(clamp(inst.w * 8.0, 0.0, 7.0))];
	if (k == 3.0 || k == 7.0) {
		if (k == 7.0) c = akzent[int(clamp(inst.w * 8.0, 0.0, 7.0))];
		EMISSION = c * UV2.y * mix(0.4, 1.0, nacht);
	}
	if (k == 8.0) BACKLIGHT = c * 0.5;
	if (unterwasser > 0.5) EMISSION += c * 0.22;
	ALBEDO = c;
	ROUGHNESS = k == 5.0 ? 0.3 : 0.7;
	SPECULAR = 0.3;
	RIM = 0.25;
	RIM_TINT = 0.5;
}
