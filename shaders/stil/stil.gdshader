shader_type spatial;
// Gemeinsames Material des stilisierten Looks (Häuser, Pflanzen, Felsen, Deko). Keine Foto-Texturen:
// Farbe aus Vertexfarben, weiche Verläufe, gemalte Tonwechsel. UV2.x = Oberflächenart (siehe stil_mesh.gd).
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

uniform float nacht = 0.0;
uniform float wind = 1.0;
uniform vec3 akzent[8] : source_color;
uniform vec3 himmel : source_color = vec3(0.45, 0.72, 0.95);
uniform vec3 schatten : source_color = vec3(0.35, 0.4, 0.75);   // Farbe, in die Bodennähe und Unterseiten kippen
uniform float unterwasser = 0.0;

varying vec3 wpos;
varying vec3 wn;
varying flat vec4 inst;
varying flat float seed;
varying float loc_y;

float h11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
float h31(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	vec3 org = MODEL_MATRIX[3].xyz;
	inst = INSTANCE_CUSTOM;
	seed = fract(sin(dot(org.xz, vec2(12.9898, 78.233))) * 4375.85);
	loc_y = VERTEX.y;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = UV2.x;
	if (k > 5.5 && k < 6.5) {
		// Laub: große Böe + Blattzittern
		float s = UV.y;
		float g = sin(TIME * 1.1 + org.x * 0.07 + org.z * 0.05 + seed * 6.0) * 0.6 + 0.4;
		vec3 off = vec3(0.32, 0.0, 0.2) * g * s * s * wind;
		off += vec3(sin(TIME * 3.1 + wp.x * 1.3 + wp.y), sin(TIME * 2.6 + wp.z * 1.7) * 0.7, cos(TIME * 2.9 + wp.y * 1.1)) * 0.05 * s * wind;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * off;
	} else if (k > 7.5) {
		float s = UV.y;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * (vec3(0.6, 0.25, 0.8) * sin(TIME * 4.0 + UV.y * 5.0 + wp.x * 0.8 + seed * 6.0) * 0.14 * s);
	}
	wpos = wp;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec3 lin(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }

void fragment() {
	float k = floor(UV2.x + 0.5);
	vec3 c = lin(COLOR.rgb);
	vec3 nn = FRONT_FACING ? wn : -wn;
	vec3 ak = akzent[int(clamp(inst.a * 8.0, 0.0, 7.0))];
	float rough = 0.82;
	float spec = 0.25;
	vec3 emis = vec3(0.0);
	float maler = vn(wpos * vec3(0.55, 0.35, 0.55)) * 0.6 + vn(wpos * vec3(1.9, 1.2, 1.9)) * 0.4;   // gemalte Tonwechsel

	if (k == 1.0) {
		vec3 w = dot(inst.rgb, vec3(1.0)) > 0.01 ? lin(inst.rgb) : vec3(0.8);
		c = w * c;
		c = mix(c * vec3(0.86, 0.84, 0.92), c * 1.05, smoothstep(0.25, 0.75, maler));
		c *= mix(vec3(0.80, 0.74, 0.78), vec3(1.0), smoothstep(-0.5, 4.5, loc_y));   // unten etwas satter
		rough = 0.9;
	} else if (k == 2.0) {
		// Fenster: gemalter Verlauf mit Glanzstreifen, nachts warmes oder farbiges Licht
		float id = fract(UV2.y * 13.7 + seed * 7.1);
		float dia = UV.x * 0.55 + UV.y;
		vec3 tag = mix(vec3(0.05, 0.13, 0.22), himmel * 0.75, smoothstep(0.1, 1.25, dia));
		tag += himmel * 0.35 * (smoothstep(0.62, 0.65, fract(dia * 0.9 + id)) - smoothstep(0.78, 0.81, fract(dia * 0.9 + id)));
		c = mix(tag, vec3(0.02, 0.025, 0.06), nacht);
		float an = step(0.42, id);
		vec3 warm = id > 0.93 ? vec3(0.25, 0.75, 1.0) : (id > 0.87 ? vec3(1.0, 0.35, 0.7) : mix(vec3(1.0, 0.55, 0.2), vec3(1.0, 0.75, 0.42), fract(id * 9.0)));
		float vor = smoothstep(0.0, 0.05, abs(UV.x - 0.5) - 0.28 - 0.08 * fract(id * 31.0));   // Vorhänge
		float inn = mix(0.45, 1.0, UV.y) * mix(1.0, 0.45, vor);
		emis = warm * an * inn * nacht * 1.15;
		c = mix(c, warm * 0.2, an * nacht);
		rough = 0.12; spec = 0.6;
	} else if (k == 3.0 || k == 7.0) {
		if (k == 7.0) c = ak;
		float fl = 1.0 - 0.12 * step(0.985, h11(floor(TIME * 12.0) + seed * 100.0));
		emis = c * UV2.y * mix(0.35, 0.62, nacht) * fl;
		c = mix(c, vec3(1.0), 0.25 * nacht);
		rough = 0.4;
	} else if (k == 4.0) {
		c = ak * c;
		c *= mix(0.9, 1.06, maler);
		rough = 0.65;
	} else if (k == 5.0) {
		rough = 0.28; spec = 0.5;
	} else if (k == 6.0) {
		c *= mix(vec3(0.72, 0.8, 0.86), vec3(1.12, 1.1, 0.92), clamp(maler * 0.6 + nn.y * 0.35 + 0.15, 0.0, 1.0));
		BACKLIGHT = c * 0.55 * (1.0 - nacht * 0.6);
		rough = 0.7; spec = 0.2;
	} else if (k == 8.0) {
		BACKLIGHT = c * 0.4;
		rough = 0.8;
	} else {
		c = mix(c * vec3(0.84, 0.84, 0.93), c * 1.06, smoothstep(0.2, 0.8, maler));
	}
	// Unterseiten kippen leicht ins Kühle: wirkt gemalt statt grau verschattet
	if (k != 3.0 && k != 7.0) c = mix(c, c * schatten * 1.6, clamp(-nn.y, 0.0, 1.0) * 0.5);
	if (unterwasser > 0.5) {
		float ca = vn(vec3(wpos.xz * 0.7 + TIME * 0.35, TIME * 0.3));
		float cb = vn(vec3(wpos.zx * 0.9 - TIME * 0.3, TIME * 0.25 + 5.0));
		emis += vec3(0.25, 0.6, 0.65) * smoothstep(0.1, 0.0, abs(ca - cb)) * max(nn.y, 0.0) * 0.6;
	}
	NORMAL = FRONT_FACING ? NORMAL : NORMAL;
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = emis;
	// weicher Lichtsaum
	RIM = 0.18 * (1.0 - nacht * 0.4);
	RIM_TINT = 0.6;
}
