shader_type spatial;
// Bergtiere, Gondeln, Gleitschirme: Bewegung komplett in der Grafikkarte. Vorwärts = +X.
// INSTANCE_CUSTOM: x = Phase 0..1, y = Radius / halbe Strecke (m), z = Tempo, w = Farbe 0..1 oder Steigung
render_mode cull_disabled, diffuse_lambert_wrap;
uniform int art = 0;   // 1 Adler, 2 Vierbeiner (UV.y = Kopf), 3 Murmeltier, 4 Gondel, 5 Skifahrer, 6 Gleitschirm, 7 Schneehase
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
	vec3 p = VERTEX; vec3 nn = NORMAL;
	if (art == 1) {
		// Adler: segelt lange, schlägt selten; Flügelspitzen biegen sich nach oben
		float gl = smoothstep(0.55, 0.95, sin(TIME * 0.5 + ph));
		float f = 0.16 + sin(TIME * 4.2 + ph * 3.0) * 0.5 * gl;
		p.y += abs(p.z) * f * 0.75 + p.z * p.z * 0.045;
		float a = t + ph;
		mat3 r = rotY(-a - 1.5708) * rotX(-0.42);
		p = r * p + vec3(cos(a) * R, sin(t * 1.3 + ph) * 3.0, sin(a) * R);
		nn = r * nn;
	} else if (art == 2) {
		// äst, hebt den Kopf, schaut sich um
		float k = UV.y;
		float u = sin(TIME * 0.45 * inst.z + ph) + sin(TIME * 0.19 * inst.z + ph * 2.3) * 0.6;
		float ae = smoothstep(0.1, 0.8, u) * R;
		mat3 r = rotY(sin(TIME * 0.6 + ph * 3.0) * 0.45 * k * (1.0 - ae)) * rotZ(-1.15 * ae * k);
		vec3 piv = vec3(0.5, 1.12, 0.0);
		p = mix(p, r * (p - piv) + piv, step(0.001, k));
		nn = mix(nn, r * nn, step(0.001, k));
		p.y += sin(TIME * 2.2 + ph) * 0.012 * step(0.5, p.y);
	} else if (art == 3) {
		// taucht aus dem Bau auf, dreht sich, verschwindet wieder
		float u = fract(TIME * 0.06 * inst.z + inst.x);
		float o = smoothstep(0.02, 0.05, u) * (1.0 - smoothstep(0.74, 0.77, u));
		float dr = floor(u * 9.0);
		mat3 r = rotY((fract(sin(dr * 7.3 + ph) * 43.7) - 0.5) * 1.8);
		p = r * p; nn = r * nn;
		p.y *= 1.0 + 0.04 * sin(TIME * 9.0 + ph);
		p.y -= (1.0 - o) * 1.3;
	} else if (art == 4) {
		// Gondel am Seil: läuft von -R nach +R, w = Steigung; hängt immer senkrecht
		float u = fract(TIME * inst.z / (2.0 * R) + inst.x) * 2.0 - 1.0;
		p = rotX(sin(TIME * 0.9 + ph * 3.0) * 0.05) * p;
		p += vec3(u * R, u * R * inst.w - (1.0 - u * u) * R * 0.09, 0.0);
	} else if (art == 5) {
		float u = fract(TIME * inst.z / (2.0 * R) + inst.x) * 2.0 - 1.0;
		float c = sin(u * R * 0.35 + ph);
		mat3 r = rotY(-cos(u * R * 0.35 + ph) * 0.7) * rotX(cos(u * R * 0.35 + ph) * 0.35) * rotZ(atan(inst.w));
		p = r * p; nn = r * nn;
		p *= smoothstep(1.0, 0.94, abs(u));
		p += vec3(u * R, u * R * inst.w, c * 2.0);
	} else if (art == 6) {
		float a = t + ph;
		mat3 r = rotY(-a - 1.5708) * rotX(-0.22);
		p = r * p + vec3(cos(a) * R, sin(t * 2.1 + ph) * 4.0, sin(a) * R * 0.7);
		nn = r * nn;
	} else if (art == 7) {
		float a = t + ph;
		float pa = smoothstep(-0.2, 0.2, sin(TIME * 0.5 + ph * 2.0));
		mat3 r = rotY(-a - 1.5708) * rotZ(cos(TIME * 8.0 + ph) * 0.25 * pa);
		p = r * p + vec3(cos(a) * R, abs(sin(TIME * 4.0 + ph)) * 0.45 * pa, sin(a) * R);
		nn = r * nn;
	}
	VERTEX = p; NORMAL = nn;
}
vec3 lin(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
void fragment() {
	vec3 c = lin(COLOR.rgb);
	float k = floor(UV2.x + 0.5);
	// Gondeln und Skifahrer tragen die Steigung in w: Farbe kommt dann aus der Phase
	float w = (art == 4 || art == 5) ? fract(inst.x * 5.3) : inst.w;
	vec3 ak = akzent[int(clamp(w * 8.0, 0.0, 7.0))];
	if (k == 4.0) c *= ak;
	if (k == 2.0) { c = mix(vec3(0.1, 0.25, 0.4), vec3(0.6, 0.85, 1.0), smoothstep(0.2, 1.2, UV.x * 0.5 + UV.y)); EMISSION = vec3(1.0, 0.7, 0.35) * nacht; }
	if (k == 3.0 || k == 7.0) EMISSION = c * UV2.y * mix(0.4, 1.0, nacht);
	if (k == 8.0) BACKLIGHT = c * 0.5;
	ALBEDO = c;
	ROUGHNESS = k == 5.0 ? 0.3 : 0.75;
	SPECULAR = 0.3;
	RIM = 0.25; RIM_TINT = 0.5;
}
