shader_type spatial;
// Fels und Boden der Felsenschlucht: gemalte Gesteinsschichten nach Welthöhe, dadurch laufen die Bänder
// ohne Bruch über Gelände, Klippen, Tafelberge und Felsbögen. gelaende = 1: COLOR.g = Oase (Grün).
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform float gelaende = 0.0;
uniform float nacht = 0.0;
uniform float sims = 1.0;        // wie sandig waagerechte Flächen sind (Klippensimse: wenig)
uniform float hoehle = 0.0;      // Stollenwände: dunkler, violett, mit Goldadern
uniform vec3 s0 : source_color = vec3(0.72, 0.27, 0.17);
uniform vec3 s1 : source_color = vec3(0.90, 0.45, 0.22);
uniform vec3 s2 : source_color = vec3(0.98, 0.64, 0.36);
uniform vec3 s3 : source_color = vec3(1.0, 0.82, 0.58);
uniform vec3 s4 : source_color = vec3(0.64, 0.29, 0.27);
uniform vec3 sand_a : source_color = vec3(0.98, 0.74, 0.43);
uniform vec3 sand_b : source_color = vec3(0.90, 0.54, 0.29);
uniform vec3 steppe : source_color = vec3(0.70, 0.71, 0.33);
uniform vec3 oase : source_color = vec3(0.42, 0.72, 0.27);
varying vec3 wpos; varying vec3 wn; varying vec4 vm;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); vm = COLOR; }
float N(vec2 p) { return texture(noise_a, p).r; }
float h1(float p) { return fract(sin(p * 91.345) * 47453.21); }
vec3 band(float id) {
	float r = h1(id);
	vec3 c = r < 0.28 ? s1 : (r < 0.5 ? s2 : (r < 0.7 ? s0 : (r < 0.87 ? s4 : s3)));
	c = mix(c, s1, 0.2);      // Bänder verwandt halten, sonst wirkt der Fels gestreift
	return c * mix(0.92, 1.06, h1(id + 7.3));
}
void fragment() {
	vec3 nn = FRONT_FACING ? wn : -wn;
	vec2 q = wpos.xz;
	float n1 = N(q * 0.0045);
	float n2 = N(q * 0.021);
	float n3 = N(q * 0.11);
	float nw = N(vec2((wpos.x + wpos.z) * 0.035, wpos.y * 0.02));
	// Schichten: ungleich dicke Bänder, Kanten leicht wellig
	float hh = wpos.y + (n1 - 0.5) * 9.0 + (n2 - 0.5) * 1.5 + (nw - 0.5) * 0.7;
	float b = hh * 0.52 + sin(hh * 0.31) * 0.55;
	float f = fract(b);
	float w = clamp(fwidth(b), 0.02, 0.5);
	vec3 fels = mix(band(floor(b)), band(floor(b) + 1.0), smoothstep(1.0 - w - 0.06, 1.0, f));
	float fern = smoothstep(120.0, 420.0, -VERTEX.z);
	fels *= 1.0 - 0.28 * smoothstep(0.16, 0.0, f) * (1.0 - fern);      // Schattenfuge unter jeder Schicht
	fels *= 1.0 + 0.12 * smoothstep(0.7, 0.95, f) * (1.0 - fern);     // helle Oberkante
	// dünne Zwischenlagen und senkrechte Wasserstreifen
	fels *= mix(0.93, 1.05, smoothstep(0.3, 0.7, sin(hh * 5.3 + n2 * 4.0) * 0.5 + 0.5));
	float st = N(vec2((wpos.x - wpos.z) * 0.06 + n2 * 0.05, wpos.y * 0.006));
	fels = mix(fels, fels * vec3(0.66, 0.52, 0.6), smoothstep(0.56, 0.72, st) * 0.55);
	fels *= mix(0.9, 1.08, n3);
	// Boden: Sandflecken, Rippel, Steppengras
	float rip = sin(q.x * 1.3 + q.y * 2.1 + n2 * 16.0) * 0.5 + 0.5;
	vec3 sand = mix(sand_a, sand_b, smoothstep(0.35, 0.68, n1 * 0.45 + n2 * 0.55) * 0.85 + rip * 0.08);
	sand *= mix(0.92, 1.07, n3);
	float gr = smoothstep(0.52, 0.62, N(q * 0.0085 + 0.37) * 0.65 + n3 * 0.35);
	sand = mix(sand, steppe * mix(0.88, 1.12, n3), gr * 0.7 * gelaende);
	sand = mix(sand, oase * mix(0.85, 1.15, n3), smoothstep(0.35, 0.6, vm.g + (n2 - 0.5) * 0.4) * gelaende);
	float flach = smoothstep(0.62, 0.86, nn.y + (n2 - 0.5) * 0.2);
	vec3 c = mix(fels, sand, flach * sims);
	vec3 em = vec3(0.0);
	if (hoehle > 0.5) {
		c = mix(c, c * vec3(0.55, 0.42, 0.62), 0.8);
		float ad = abs(N(vec2(wpos.x + wpos.z, wpos.y * 1.6) * 0.022) - 0.5);
		float gold = smoothstep(0.012, 0.0, ad) * smoothstep(0.45, 0.6, n2);
		c = mix(c, vec3(1.0, 0.72, 0.2), gold);
		em = vec3(1.0, 0.6, 0.12) * gold * 0.7;
	} else {
		c = mix(c, c * vec3(0.62, 0.5, 0.85) * 1.2, clamp(-nn.y, 0.0, 1.0) * 0.6);   // Unterseiten kühl-violett
	}
	ALBEDO = c;
	EMISSION = em;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	RIM = 0.12 * (1.0 - nacht * 0.5);
	RIM_TINT = 0.7;
}
