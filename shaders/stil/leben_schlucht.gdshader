shader_type spatial;
// Tiere, Zug, Windräder der Felsenschlucht. Bewegung komplett in der Grafikkarte.
// INSTANCE_CUSTOM: x = Phase 0..1, y = Radius / Strecke (m), z = Tempo, w = Farbe
// UV.y > 0.5 = Bein/Drehteil, UV.x = Phase des Beins; UV.y zwischen 0.2 und 0.4 = Hals und Kopf
render_mode cull_disabled, diffuse_lambert_wrap;
uniform int art = 0;   // 1 Geier, 2 Echse, 3 Pferd im Galopp, 4 grasendes Pferd, 5 Zug, 6 Rauch, 7 Steppenroller, 8 Windrad, 9 Präriehund, 10 Fledermaus, 11 Rennkuckuck, 12 Klapperschlange, 13 Gischt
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
	float bein = step(0.5, UV.y);
	float kopf = step(0.2, UV.y) * (1.0 - bein);
	if (art == 1 || art == 10) {
		float gl = art == 10 ? 1.0 : smoothstep(0.55, 0.95, sin(TIME * 0.5 + ph * 3.0));
		float f = sin(TIME * (art == 10 ? 19.0 : 4.5) + ph * 3.0) * 0.42 * gl + (art == 10 ? 0.0 : 0.16);
		p.y += abs(p.z) * f;
		float a = t + ph;
		mat3 r = rotY(-a - 1.5708) * rotX(-0.3);
		p = r * p + vec3(cos(a) * R, sin(t * 1.7 + ph) * (art == 10 ? 0.8 : 2.2), sin(a) * R);
		nn = r * nn;
	} else if (art == 2 || art == 11) {
		// huscht los, bleibt stehen, dreht um
		float u = fract(t * 0.09 + inst.x);
		float hin = u < 0.5 ? 1.0 : 0.0;
		float v = fract(u * 2.0);
		float s = smoothstep(0.1, 0.24, v) * 0.45 + smoothstep(0.55, 0.72, v) * 0.55;
		float lauf = max(smoothstep(0.09, 0.12, v) - smoothstep(0.22, 0.25, v), smoothstep(0.54, 0.57, v) - smoothstep(0.7, 0.73, v));
		if (art == 2) {
			p.z += sin(p.x * 5.0 - TIME * 22.0) * 0.09 * lauf + sin(p.x * 3.0 + TIME * 1.3 + ph) * 0.03 * smoothstep(-0.1, -0.7, p.x);
			p.y += max(0.0, p.x) * (1.0 - lauf) * (0.12 + 0.1 * sin(TIME * 2.4 + ph));
			p.x += bein * sin(TIME * 26.0 + UV.x * 6.2831) * 0.09 * lauf;
		} else {
			float a = bein * sin(TIME * 24.0 + UV.x * 6.2831) * 0.9 * lauf;
			mat3 rb = rotZ(a);
			p = mix(p, rb * (p - vec3(0, 0.55, 0)) + vec3(0, 0.55, 0), bein);
			p.x += kopf * lauf * 0.16; p.y -= kopf * lauf * 0.1;
			p.y += abs(sin(TIME * 24.0)) * 0.05 * lauf;
		}
		float x = (hin > 0.5 ? s : 1.0 - s) * R - R * 0.5;
		mat3 r = rotY(hin > 0.5 ? 0.0 : 3.14159);
		p = r * p + vec3(x, 0.0, 0.0);
		nn = r * nn;
	} else if (art == 3) {
		float g = TIME * 9.5 + ph * 7.0;
		float sw = sin(g + UV.x * 6.2831);
		vec3 pv = vec3(p.x > 0.0 ? 0.55 : -0.6, 1.15, p.z);
		mat3 rb = rotZ(sw * 0.75);
		float knick = smoothstep(0.65, 0.1, p.y) * max(0.0, cos(g + UV.x * 6.2831)) * 0.5;
		vec3 pb = rb * (p - pv) + pv + vec3(-knick * 0.7, knick * 0.5, 0.0);
		p = mix(p, pb, bein);
		p.y += kopf * sin(g + 0.8) * 0.09;
		p.x += kopf * sin(g + 0.8) * 0.06;
		p = rotZ(sin(g) * 0.07) * p;
		p.y += abs(sin(g * 0.5)) * 0.22;
		float a = t / max(R, 1.0) + ph;
		mat3 r = rotY(-a - 1.5708);
		float rr = R * (0.86 + 0.28 * fract(inst.x * 37.0));
		p = r * p + vec3(cos(a) * rr, 0.0, sin(a) * rr * 0.72);
		nn = r * nn;
	} else if (art == 4) {
		float d = smoothstep(-0.3, 0.3, sin(TIME * 0.35 + ph)) ;
		vec3 pv = vec3(0.62, 1.45, 0.0);
		mat3 rb = rotZ(-1.45 * d + sin(TIME * 2.2 + ph) * 0.05 * d);
		p = mix(p, rb * (p - pv) + pv, kopf);
		if (UV.x > 1.5) p.z += sin(TIME * 2.3 + ph) * 0.22 * smoothstep(1.3, 0.5, p.y);
	} else if (art == 5) {
		p.z += fract(TIME * inst.z / R + inst.x) * R;
		p.y += sin(p.z * 0.9) * 0.02;
	} else if (art == 6) {
		// Rauch bleibt hinter dem Schornstein stehen, steigt und wird größer
		float alt = fract(TIME * 0.28 + inst.w);
		float tt = TIME - alt / 0.28;
		float zug = fract(tt * inst.z / R + inst.x) * R;
		p *= mix(0.5, 2.6, sqrt(alt)) * smoothstep(1.0, 0.72, alt);
		p += vec3(sin(inst.w * 40.0 + TIME * 0.7) * alt * 1.6, alt * 9.0, zug);
	} else if (art == 7) {
		float u = fract(t / R + inst.x);
		float x = (u - 0.5) * R;
		p = rotZ(-x / 0.6) * p;
		nn = rotZ(-x / 0.6) * nn;
		p *= smoothstep(0.0, 0.04, u) * smoothstep(1.0, 0.96, u);
		p += vec3(x, 0.6 + abs(sin(x * 0.7 + ph)) * 0.55, sin(x * 0.13 + ph) * 2.0);
	} else if (art == 8) {
		if (bein > 0.5) { mat3 r = rotZ(t + ph); p.y -= R; p = r * p; p.y += R; nn = r * nn; }
	} else if (art == 9) {
		float u = fract(t * 0.13 + inst.x);
		float hoch = smoothstep(0.0, 0.05, u) - smoothstep(0.55, 0.6, u);
		p = rotY(floor(sin(TIME * 1.3 + ph) * 2.0) * 0.5) * p;
		p.y -= (1.0 - hoch) * 0.95;
	} else if (art == 12) {
		if (kopf > 0.5) { p.x += sin(TIME * 1.7 + ph) * 0.12 * (p.y - 0.2); p.z += cos(TIME * 1.3 + ph) * 0.16 * (p.y - 0.2); }
		p.z += bein * sin(TIME * 60.0) * 0.03;
	} else if (art == 13) {
		float u = fract(TIME * 0.33 + inst.x);
		p *= (0.4 + u * 1.5) * smoothstep(1.0, 0.6, u);
		p.y += u * R;
	}
	VERTEX = p;
	NORMAL = nn;
}

vec3 lin(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }

void fragment() {
	vec3 c = lin(COLOR.rgb);
	float k = floor(UV2.x + 0.5);
	if (k == 1.0) c *= mix(vec3(1.0), inst.w < 0.3 ? vec3(1.0, 0.62, 0.4) : (inst.w < 0.55 ? vec3(0.36, 0.24, 0.22) : (inst.w < 0.8 ? vec3(1.0, 0.92, 0.8) : vec3(0.7, 0.36, 0.22))), 1.0);
	if (k == 4.0) c *= akzent[int(clamp(inst.w * 8.0, 0.0, 7.0))];
	if (k == 3.0) EMISSION = c * UV2.y * mix(0.4, 1.0, nacht);
	if (art == 6 || art == 13) EMISSION += c * 0.25 * (1.0 - nacht);
	ALBEDO = c;
	ROUGHNESS = k == 5.0 ? 0.3 : 0.75;
	SPECULAR = 0.3;
	RIM = 0.25;
	RIM_TINT = 0.5;
}
