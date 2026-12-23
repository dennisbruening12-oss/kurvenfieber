shader_type spatial;
// Tiere des Waldpasses: Bewegung komplett in der Grafikkarte. UV = (Körperteil, Gewicht), siehe natur_wald.gd.
// INSTANCE_CUSTOM: x = Phase 0..1, y = Radius / Strecke (m), z = Tempo, w = Farbe 0..1 (Akzent-Palette)
render_mode cull_disabled, diffuse_lambert_wrap;
uniform int art = 0;   // 1 steht/äst, 2 läuft im Kreis, 3 springt über die Straße, 4 Eule sitzt, 5 fliegt, 6 schwimmt, 7 Falter, 8 Blatt, 9 Glühwürmchen, 10 Gondel, 11 hoppelt
uniform vec3 kopf = vec3(0.75, 1.45, 0.0);
uniform float huefte = 1.2;
uniform float nicken = 1.0;      // wie tief der Kopf beim Äsen geht (rad)
uniform float steigung = 0.0;    // Gondel: Höhe je Meter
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
	int teil = int(UV.x + 0.5);
	float w = UV.y;
	if (art <= 3 && art > 0) {
		float lauf = art == 1 ? 0.0 : 1.0;
		if (teil == 1) {
			float n = art == 1 ? smoothstep(0.1, 0.6, sin(TIME * 0.45 * inst.z + ph)) * nicken : 0.12 * sin(TIME * 8.0 + ph);
			float schau = art == 1 ? sin(TIME * 0.8 + ph * 2.0) * 0.45 * (1.0 - n / max(nicken, 0.01)) : 0.0;
			mat3 r = rotY(schau * w) * rotZ(-n * w);
			p = r * (p - kopf) + kopf; nn = r * nn;
		} else if (teil == 2 || teil == 3) {
			float a = sin(TIME * 9.0 * inst.z + ph + (teil == 3 ? 3.1416 : 0.0)) * 0.6 * lauf;
			if (art == 3) a = (p.x > 0.0 ? 0.9 : -0.9) * (0.7 + 0.3 * sin(TIME * 6.0));
			vec3 g = vec3(p.x > 0.0 ? huefte * 0.42 : -huefte * 0.58, huefte, p.z);
			mat3 r = rotZ(a * smoothstep(0.0, 0.25, w));
			p = r * (p - g) + g;
		} else if (teil == 4) {
			p.z += sin(TIME * (art == 1 ? 3.0 : 9.0) + ph) * 0.12 * huefte * w;
		}
	}
	if (art == 2) {
		p.y += abs(sin(TIME * 9.0 * inst.z + ph)) * 0.08 * huefte;
		float a = t * 3.0 / max(R, 0.5) + ph;
		mat3 r = rotY(-a - 1.5708);
		p = r * p + vec3(cos(a) * R, 0.0, sin(a) * R);
		nn = r * nn;
	} else if (art == 3) {
		// quer über die Straße: Anlauf am Hang, weiter Bogen, jenseits den Hang hinauf (R = halbe Sprungweite)
		float u = fract(t * 0.11 + inst.x) * 3.4 - 1.2;   // -1 .. 1 = Sprung, davor und danach unsichtbar im Wald
		float x = u * R;
		float au = abs(u);
		float y = au < 1.0 ? (1.0 - u * u) * R * 0.42 : (au - 1.0) * R * 1.0;
		float st = au < 1.0 ? -2.0 * u * 0.42 : sign(u) * 1.0;
		mat3 r = rotZ(atan(st) * 0.7);
		p = r * p + vec3(x, y, 0.0);
		p *= u > 1.7 || u < -1.19 ? 0.0 : 1.0;
		nn = r * nn;
	} else if (art == 4) {
		if (teil == 1) {
			float a = sin(TIME * 0.5 * inst.z + ph) ;
			a = sign(a) * smoothstep(0.25, 0.6, abs(a)) * 1.5;
			mat3 r = rotY(a); p = r * p; nn = r * nn;
		}
		p.y *= 1.0 + 0.025 * sin(TIME * 2.0 + ph);
	} else if (art == 5) {
		float gl = smoothstep(-0.4, 0.4, sin(t * 1.3 + ph));
		float f = sin(TIME * 5.0 + ph * 3.0) * 0.5 * gl + 0.1;
		if (teil == 5) p.y += w * f - w * w * 0.15 * f;
		p.y -= 0.12 * f;
		float a = t + ph;
		mat3 r = rotY(-a - 1.5708) * rotX(-0.3);
		p = r * p + vec3(cos(a) * R, sin(t * 1.7 + ph) * 1.4, sin(a) * R);
		nn = r * nn;
	} else if (art == 6) {
		p.y += sin(TIME * 1.7 + ph) * 0.03;
		float a = t * 0.12 + ph;
		mat3 r = rotY(-a - 1.5708) * rotX(sin(TIME * 1.3 + ph) * 0.05);
		p = r * p + vec3(cos(a) * R, 0.0, sin(a) * R);
		nn = r * nn;
	} else if (art == 7) {
		if (teil == 5) { float f = sin(TIME * 13.0 + ph * 5.0); p.y += w * f * 0.9; p.z *= 1.0 - 0.35 * f * f; }
		float a = t + ph;
		vec3 o = vec3(cos(a) * R + sin(a * 2.7) * 0.7, sin(a * 3.1) * 0.5 + sin(TIME * 5.0 + ph) * 0.12, sin(a * 1.3) * R);
		p = rotY(-a * 1.1) * p + o;
	} else if (art == 8) {
		float u = fract(TIME * 0.09 * inst.z + inst.x);
		mat3 r = rotY(TIME * 1.5 + ph) * rotX(sin(TIME * 2.6 + ph) * 1.0) * rotZ(TIME * 1.1 + ph);
		p = r * p + vec3(sin(TIME * 1.3 + ph) * 0.9 + u * 2.5, -u * R, cos(TIME * 1.1 + ph * 2.0) * 0.9);
		p *= 1.0; nn = r * nn;
	} else if (art == 9) {
		p *= 0.5 + 0.5 * smoothstep(-0.2, 0.7, sin(TIME * 2.3 + ph * 4.0));
		p += vec3(sin(TIME * 0.5 + ph) * R, sin(TIME * 0.7 + ph * 3.0) * 0.8, cos(TIME * 0.43 + ph * 2.0) * R);
	} else if (art == 10) {
		float u = fract(t * 0.012 + inst.x) * 2.0 - 1.0;
		p = rotZ(sin(TIME * 1.1 + ph) * 0.04) * p;
		p += vec3(u * R, u * R * steigung, 0.0);
	} else if (art == 11) {
		float hz = TIME * 2.2 * inst.z + ph;
		float h = abs(sin(hz)) * smoothstep(-0.2, 0.3, sin(hz * 0.21));
		float a = (floor(hz / 3.1416) + smoothstep(0.1, 0.9, fract(hz / 3.1416))) * 0.28 + ph;
		p = rotZ(cos(hz) * sign(sin(hz)) * 0.3 * step(0.01, h)) * p;
		mat3 r = rotY(-a - 1.5708);
		p = r * p + vec3(cos(a) * R, h * 0.3, sin(a) * R);
		nn = r * nn;
	}
	VERTEX = p;
	NORMAL = nn;
}

vec3 lin(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }

void fragment() {
	vec3 c = lin(COLOR.rgb);
	float k = floor(UV2.x + 0.5);
	if (k == 4.0) c *= akzent[int(clamp(inst.w * 8.0, 0.0, 7.0))];
	if (k == 3.0) EMISSION = c * UV2.y * mix(0.4, 1.0, nacht);
	if (art == 7 || art == 8) BACKLIGHT = c * 0.5;
	ALBEDO = c;
	ROUGHNESS = k == 5.0 ? 0.3 : 0.75;
	SPECULAR = 0.3;
	RIM = 0.3;
	RIM_TINT = 0.6;
}
