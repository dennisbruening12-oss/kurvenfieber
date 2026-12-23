shader_type spatial;
// Tiere, Windräder, Zug und Fahrzeuge der Autobahn-Landschaft: Bewegung komplett in der Grafikkarte.
// INSTANCE_CUSTOM: x = Phase 0..1, y = Radius / Strecke (m), z = Tempo, w = Farbe 0..1 (Akzent-Palette)
render_mode cull_disabled, diffuse_lambert_wrap;
uniform int art = 0;   // 1 Rotor, 2 Vogel im Kreis, 3 Weidetier, 4 Zug, 5 Storch zu Fuß, 6 Hase, 7 Falter, 8 Wasservogel, 9 Traktor, 10 Luftschiff, 11 Kranausleger, 12 Blinklicht, 13 Nest
uniform float nacht = 0.0;
uniform vec3 akzent[8] : source_color;
uniform vec3 himmel : source_color = vec3(0.45, 0.72, 0.95);
varying flat vec4 inst;
varying float an;

mat3 rotY(float a) { float c = cos(a); float s = sin(a); return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)); }
mat3 rotZ(float a) { float c = cos(a); float s = sin(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }
mat3 rotX(float a) { float c = cos(a); float s = sin(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }

// um einen Punkt in der Seitenansicht drehen (Kopf, Beine)
vec3 dreh(vec3 p, vec2 o, float a) { vec2 q = p.xy - o; float c = cos(a); float s = sin(a); p.xy = o + vec2(q.x * c - q.y * s, q.x * s + q.y * c); return p; }

void vertex() {
	inst = INSTANCE_CUSTOM;
	an = 1.0;
	float ph = inst.x * 6.2831;
	float R = inst.y;
	float t = TIME * inst.z;
	vec3 p = VERTEX;
	vec3 nn = NORMAL;
	if (art == 1) {
		mat3 r = rotZ(t + ph);
		p = r * p; nn = r * nn;
	} else if (art == 2) {
		// lange Gleitphasen, dazwischen ein paar ruhige Flügelschläge
		float gl = smoothstep(0.45, 0.95, sin(TIME * 0.33 + ph * 1.7));
		float f = sin(TIME * 4.4 + ph * 3.0) * 0.42 * gl + 0.13;
		p.y += abs(p.z) * f - p.z * p.z * 0.05;
		float a = t + ph;
		mat3 r = rotY(-a - 1.5708) * rotX(-0.32);
		p = r * p + vec3(cos(a) * R, sin(t * 1.3 + ph) * 2.2, sin(a) * R);
		nn = r * nn;
	} else if (art == 3) {
		// grasen: Kopf senkt sich, kaut, schaut wieder auf. R > 0: fröhliche Hüpfer (Lämmer)
		float g = smoothstep(-0.25, 0.35, sin(TIME * 0.42 * inst.z + ph));
		float kau = sin(TIME * 7.0 + ph) * 0.05 * g;
		if (UV.y > 0.5) p = dreh(p, vec2(0.42, 0.8), -1.15 * g + kau);
		float hu = max(0.0, sin(TIME * 5.5 + ph)) * step(0.55, sin(TIME * 0.6 + ph * 2.0)) * R;
		if (abs(UV.x) > 0.5) p.x += UV.x * hu * 0.25 * (0.5 - p.y);
		p.y += hu * 0.55;
		p.x += sin(TIME * 0.13 + ph) * 0.8;
		mat3 r = rotY(sin(TIME * 0.17 * inst.z + ph * 3.0) * 0.5);
		p = r * p; nn = r * nn;
	} else if (art == 4) {
		// fährt entlang +X von -R bis +R; außerhalb unsichtbar (im Bahntunnel)
		float x = mod(TIME * inst.z + inst.x * 1000.0, 2.0 * R + 260.0) - R - 130.0;
		float si = step(abs(x), R);
		p = p * si + vec3(clamp(x, -R, R), 0.0, 0.0);
	} else if (art == 5) {
		// stolzieren: langsam im Kreis, Kopf nickt, hin und wieder nach Fröschen picken
		float a = t + sin(t * 2.0 + ph) * 0.35 + ph;
		float geh = smoothstep(0.1, 0.5, 1.0 + 0.7 * cos(t * 2.0 + ph));
		if (abs(UV.x) > 0.5) p = dreh(p, vec2(-0.02, 1.0), UV.x * sin(TIME * 3.2 + ph) * 0.38 * geh);
		float pick = smoothstep(0.86, 0.97, sin(TIME * 0.55 + ph * 2.0));
		if (UV.y > 0.5) p = dreh(p, vec2(0.3, 1.22), -1.75 * pick + sin(TIME * 6.4 + ph) * 0.07 * geh);
		mat3 r = rotY(-a - 1.5708);
		p = r * p + vec3(cos(a) * R, 0.0, sin(a) * R);
		nn = r * nn;
	} else if (art == 6) {
		float a = t + ph;
		float lauf = smoothstep(-0.1, 0.3, sin(TIME * 0.5 + ph * 2.0));
		float hp = abs(sin(TIME * 6.5 + ph)) * lauf;
		mat3 r = rotY(-a - 1.5708) * rotZ(cos(TIME * 6.5 + ph) * 0.35 * lauf);
		p = r * p + vec3(cos(a) * R, hp * 0.42, sin(a) * R);
		nn = r * nn;
	} else if (art == 7) {
		p.y += abs(p.z) * (sin(TIME * 17.0 + ph * 5.0) * 1.5 + 0.3);
		float a = t + ph;
		mat3 r = rotY(-a - 1.5708);
		p = r * p + vec3(cos(a) * R + sin(t * 2.7 + ph) * 0.7, 0.5 + sin(t * 3.1 + ph * 2.0) * 0.45, sin(a * 1.3) * R + cos(t * 2.1) * 0.6);
	} else if (art == 8) {
		float a = t + ph;
		mat3 r = rotY(-a - 1.5708) * rotX(sin(TIME * 2.0 + ph) * 0.06);
		p = r * p + vec3(cos(a) * R, sin(TIME * 1.6 + ph) * 0.035, sin(a) * R);
		nn = r * nn;
	} else if (art == 9) {
		// hin und her auf dem Feld, wendet an den Enden
		float u = fract(t / (4.0 * R) + inst.x);
		float hin = step(u, 0.5);
		float x = hin > 0.5 ? (u * 4.0 - 1.0) * R : (3.0 - u * 4.0) * R;
		float w = smoothstep(0.0, 0.025, u) - smoothstep(0.5, 0.525, u);
		mat3 r = rotY(3.14159 * (1.0 - w));
		p.y += sin(TIME * 9.0 + p.x) * 0.02;
		p = r * p + vec3(x, 0.0, 0.0); nn = r * nn;
	} else if (art == 10) {
		float a = t + ph;
		mat3 r = rotY(-a - 1.5708) * rotX(-0.06 - 0.18 * step(R, 200.0) * step(0.06, inst.z));
		p.z += sin(TIME * 3.0 + p.x * 0.55) * 0.35 * smoothstep(-6.0, -12.0, p.x) * step(0.06, inst.z);
		p = r * p + vec3(cos(a) * R, sin(TIME * 0.2 + ph) * 3.0, sin(a) * R);
		nn = r * nn;
	} else if (art == 11) {
		mat3 r = rotY(ph + sin(t) * R);
		p = r * p; nn = r * nn;
	} else if (art == 12) {
		an = step(0.5, fract(TIME * 1.1 + inst.x));
	} else if (art == 13) {
		// Klappern im Nest: Kopf in den Nacken
		float k = smoothstep(0.4, 0.7, sin(TIME * 0.5 + ph));
		if (UV.y > 0.5) p = dreh(p, vec2(0.3, 0.42), 1.1 * k + sin(TIME * 26.0) * 0.06 * k);
	}
	VERTEX = p;
	NORMAL = nn;
}

vec3 lin(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }

void fragment() {
	vec3 c = lin(COLOR.rgb);
	float k = floor(UV2.x + 0.5);
	vec3 ak = akzent[int(clamp(inst.w * 8.0, 0.0, 7.0))];
	if (k == 4.0) c *= ak;
	ROUGHNESS = k == 5.0 ? 0.3 : 0.7;
	if (k == 3.0 || k == 7.0) {
		if (k == 7.0) c = ak;
		EMISSION = c * UV2.y * mix(0.4, 0.9, nacht) * an;
		c *= mix(0.45, 1.0, an);
	} else if (k == 2.0) {
		c = mix(vec3(0.05, 0.13, 0.22), himmel * 0.75, smoothstep(0.1, 1.25, UV.x * 0.55 + UV.y));
		EMISSION = vec3(1.0, 0.7, 0.35) * nacht * 0.6;
		ROUGHNESS = 0.12;
	}
	if (k == 8.0) BACKLIGHT = c * 0.4;
	ALBEDO = c;
	SPECULAR = 0.3;
	RIM = 0.22;
	RIM_TINT = 0.5;
}
