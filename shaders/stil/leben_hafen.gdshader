shader_type spatial;
// Bewegtes am Hafen: Riesenrad, Windräder, Laufkatzen, Wagen, Robben, Pelikane, Wal, Löschfontänen, Bojen.
// Gleiche Idee wie leben.gdshader: alles in der Grafikkarte, die Spiellogik merkt nichts davon.
// INSTANCE_CUSTOM: x = Phase 0..1, y = Radius / Weg (m), z = Tempo, w = Farbe 0..1 (Akzent-Palette)
render_mode cull_disabled, diffuse_lambert_wrap;
uniform int art = 0;   // 1 Rad (dreht um Z), 2 Gondel, 3 Laufkatze, 4 Wagen, 5 Robbe an Land, 6 Robbe im Wasser, 7 Vogel sitzt, 8 Pelikan fliegt, 9 Wal, 10 Fontäne, 11 Boje/Schwimmkörper
uniform float nacht = 0.0;
uniform vec3 akzent[8] : source_color;
varying flat vec4 inst;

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
		mat3 r = rotZ(t + ph);
		p = r * p; nn = r * nn;
	} else if (art == 2) {
		float a = t + ph;
		mat3 r = rotZ(sin(TIME * 1.3 + ph * 3.0) * 0.05);
		p = r * p + vec3(cos(a) * R, sin(a) * R, 0.0);
		nn = r * nn;
	} else if (art == 3) {
		// Laufkatze fährt entlang Z, Last (UV.y = Anteil am Seil) senkt sich an den Enden
		float w = sin(t + ph);
		float z = clamp(w * 1.5, -1.0, 1.0) * R;
		float ab = smoothstep(0.68, 1.0, abs(w));
		p.y -= UV2.y * ab * 11.0;
		p.x += UV2.y * sin(TIME * 0.9 + ph) * 0.15;
		p.z += z;
	} else if (art == 4) {
		// Rundkurs: zwei Geraden (halbe Länge R), zwei Kehren mit 5 m Radius; vorwärts = +X
		float r0 = 5.0;
		float um = 4.0 * R + 6.2831 * r0;
		float s = mod(t + inst.x * um, um);
		vec2 q; float a;
		if (s < 2.0 * R) { q = vec2(s - R, -r0); a = 0.0; }
		else if (s < 2.0 * R + 3.14159 * r0) { float u = (s - 2.0 * R) / r0; q = vec2(R + sin(u) * r0, -cos(u) * r0); a = u; }
		else if (s < 4.0 * R + 3.14159 * r0) { q = vec2(R - (s - 2.0 * R - 3.14159 * r0), r0); a = 3.14159; }
		else { float u = (s - 4.0 * R - 3.14159 * r0) / r0; q = vec2(-R - sin(u) * r0, cos(u) * r0); a = 3.14159 + u; }
		mat3 r = rotY(-a);
		p = r * p + vec3(q.x, 0.0, q.y);
		nn = r * nn;
	} else if (art == 5) {
		// Robbe: atmet, hebt den Kopf, klatscht ab und zu mit den Flossen
		p.y *= 1.0 + 0.04 * sin(TIME * 2.0 + ph);
		float kopf = smoothstep(0.35, 1.0, p.x);
		float w = sin(t * 0.8 + ph);
		p.y += kopf * w * 0.13;
		p.z += kopf * sin(t * 0.5 + ph * 2.0) * 0.22;
		float kl = smoothstep(0.6, 0.9, sin(t * 0.45 + ph * 3.0));
		p.y += UV.y * abs(sin(TIME * 9.0 + ph)) * 0.35 * kl;
		p.y += smoothstep(-0.7, -1.4, p.x) * (0.1 + 0.1 * sin(t * 1.1 + ph));
	} else if (art == 6) {
		float a = t * 0.35 + ph;
		mat3 r = rotY(-a - 1.5708) * rotZ(0.12 + 0.1 * sin(TIME * 1.4 + ph));
		p = r * p + vec3(cos(a) * R, sin(TIME * 1.2 + ph) * 0.18 - 0.42, sin(a) * R);
		nn = r * nn;
	} else if (art == 7) {
		float h = smoothstep(0.35, 0.9, p.y);
		float ru = floor(TIME * 0.6 * inst.z + inst.x * 9.0);
		float bl = fract(sin(ru * 12.99 + ph) * 437.5) - 0.5;
		mat3 r = rotY(bl * 1.5 * h);
		p = r * p; nn = r * nn;
		p.x += h * sin(TIME * 1.6 + ph) * 0.03;
	} else if (art == 8) {
		// Pelikan: ruhiger, schwerer Flügelschlag, lange Gleitphasen; Vorwärts = +X
		float gl = smoothstep(0.0, 0.6, sin(t * 2.0 + inst.w * 6.0));
		float f = sin(TIME * 4.2 + inst.w * 5.0) * 0.42 * gl + 0.1;
		p.y += abs(p.z) * f - p.z * p.z * 0.07 * f;
		float a = t + ph;
		mat3 r = rotY(-a - 1.5708) * rotX(-0.22);
		p = r * p + vec3(cos(a) * R, sin(t * 1.3) * 1.5, sin(a) * R);
		nn = r * nn;
	} else if (art == 9) {
		// Wal: springt in einem Bogen aus dem Wasser und taucht mit der Schwanzflosse voran ab
		float u = fract(t * 0.05 + inst.x);
		float s = clamp((u - 0.3) / 0.16, -1.2, 1.2);
		float y = (1.0 - s * s) * 6.5 - 5.0;
		p.y -= 0.02 * p.x * p.x;
		mat3 r = rotZ(clamp(-s * 0.95, -1.1, 1.1)) * rotX(s * 0.7);
		p = r * p + vec3(s * 9.0, max(y, -9.0), 0.0);
		nn = r * nn;
	} else if (art == 10) {
		p.x += sin(TIME * 2.0 + UV.y * 5.0 + ph) * 0.25 * UV.y;
		p.z += cos(TIME * 1.7 + UV.y * 4.0 + ph) * 0.25 * UV.y;
	} else if (art == 11) {
		mat3 r = rotX(sin(TIME * 1.1 + ph) * R) * rotZ(sin(TIME * 0.9 + ph * 2.0) * R);
		p = r * p; nn = r * nn;
		p.y += sin(TIME * 1.0 + ph) * 0.1;
	}
	VERTEX = p;
	NORMAL = nn;
}

vec3 lin(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
float h21(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec3 c = lin(COLOR.rgb);
	float k = floor(UV2.x + 0.5);
	vec3 ak = akzent[int(clamp(inst.w * 8.0, 0.0, 7.0))];
	ROUGHNESS = 0.7;
	if (k == 4.0) c *= ak;
	if (k == 2.0) { c = mix(vec3(0.05, 0.13, 0.22), vec3(0.3, 0.55, 0.75), UV.y); ROUGHNESS = 0.12; }
	if (k == 5.0) ROUGHNESS = 0.3;
	if (k == 3.0 || k == 7.0) {
		if (k == 7.0) c = ak;
		EMISSION = c * max(UV2.y, 1.0) * mix(0.4, 1.0, nacht);
	}
	if (art == 10) {
		// Wasserstrahl: nach außen aufreißende Tropfen, die nach oben und außen laufen
		vec2 z = vec2(UV.x * 5.0, UV.y * 16.0 - TIME * 7.0);
		vec2 f = fract(z); vec2 i = floor(z); f = f * f * (3.0 - 2.0 * f);
		float n = mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
		if (n < UV.y * 0.78) discard;
		EMISSION = c * 0.25;
	}
	ALBEDO = c;
	SPECULAR = 0.3;
	RIM = 0.25;
	RIM_TINT = 0.5;
}
