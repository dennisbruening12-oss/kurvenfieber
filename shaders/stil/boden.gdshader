shader_type spatial;
// Weiche Fahrbahnen und Randstreifen, stilisiert. UV2.x = Untergrund-Art (edges.gd KIND_OF), UV = (Querlage, Meter) falls vorhanden.
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform vec3 pflaster_a : source_color = vec3(0.93, 0.8, 0.66);
uniform vec3 pflaster_b : source_color = vec3(0.82, 0.63, 0.52);
uniform vec3 sand_a : source_color = vec3(0.98, 0.86, 0.62);
uniform vec3 sand_b : source_color = vec3(0.9, 0.7, 0.45);
uniform vec3 holz_a : source_color = vec3(0.78, 0.55, 0.36);
uniform vec3 holz_b : source_color = vec3(0.6, 0.38, 0.25);
uniform vec3 beton : source_color = vec3(0.8, 0.78, 0.76);
uniform vec3 gras : source_color = vec3(0.5, 0.75, 0.26);
uniform vec3 fels : source_color = vec3(0.86, 0.68, 0.52);
uniform float weg = 0.0;   // 1 = Untergrund "holz/erde" als Waldweg statt Bohlen
uniform float rand_pflaster = 0.0;   // 1 = Randstreifen (Kies) als Pflaster
uniform float wet = 0.0; uniform float rain = 0.0;
varying vec3 wpos; varying vec3 wn; varying flat float kind;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; kind = UV2.x; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); if (wn.y < 0.0) { wn = -wn; } NORMAL = wn; }
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	// Fahrbahnen sind je nach Bauart andersherum gewickelt: Licht immer von oben rechnen
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	int k = int(kind + 0.5);
	if (k == 2 && rand_pflaster > 0.5) { k = 0; }
	vec2 q = wpos.xz;
	float n1 = texture(noise_a, q * 0.02).r;
	float n2 = texture(noise_a, q * 0.12).r;
	vec3 c = beton; float r = 0.8;
	float nah = smoothstep(70.0, 12.0, -VERTEX.z);
	if (k == 0) {
		// Pflaster: versetzte, rundliche Steine
		vec2 p = q * vec2(1.35, 1.35); p.x += floor(p.y) * 0.5;
		vec2 f = abs(fract(p) - 0.5); float id = h(floor(p));
		float e = length(max(f - 0.3, 0.0)) / 0.2;
		c = mix(pflaster_a, pflaster_b, id * 0.75 + (n1 - 0.5) * 0.7);
		c *= mix(1.0, mix(1.04, 0.62, smoothstep(0.55, 1.0, e)), nah);
	} else if (k == 1 && weg > 0.5) {
		// Waldweg: festgefahrene Spuren, Mittelstreifen mit Gras, Moosrand, eingestreute Blätter
		float l = abs(UV.x);
		c = mix(sand_a, sand_b, smoothstep(0.3, 0.7, n1 * 0.5 + n2 * 0.5));
		float spur = smoothstep(1.0, 0.3, abs(l - 1.7)) + smoothstep(1.0, 0.3, abs(l - 4.6));
		c *= 1.0 - 0.2 * spur * (0.7 + 0.6 * (n2 - 0.5));
		c = mix(c, gras * 0.8, smoothstep(0.5, 0.62, n2 + 0.2 - l * 0.35) * 0.7 * step(l, 1.2));
		vec2 bc = floor(q * 1.3); vec2 bf = fract(q * 1.3) - 0.5 - (vec2(h(bc), h(bc + 7.0)) - 0.5) * 0.6;
		float bl = step(0.72, h(bc + 3.0)) * smoothstep(0.13, 0.09, length(bf * vec2(1.0, 1.7)));
		c = mix(c, mix(vec3(0.8, 0.3, 0.06), vec3(0.9, 0.6, 0.1), h(bc + 5.0)), bl * nah);
		r = 0.95;
	} else if (k == 1) {
		float pl = UV.y * 2.6;
		float id = h(vec2(floor(pl), 3.0));
		c = mix(holz_a, holz_b, id * 0.8) * mix(0.88, 1.08, texture(noise_a, vec2(q.x * 0.03 + id, q.y * 0.03) + UV.x * 0.05).r);
		c *= mix(1.0, 1.0 - 0.6 * smoothstep(0.42, 0.48, abs(fract(pl) - 0.5)), nah);
		r = 0.7;
	} else if (k == 3 || k == 8) {
		float rip = sin(q.x * 1.7 + q.y * 2.6 + n1 * 14.0) * 0.5 + 0.5;
		c = mix(sand_a, sand_b, smoothstep(0.3, 0.8, n1) * 0.4 + rip * 0.12);
		if (k == 8) c = mix(c, vec3(0.86, 0.47, 0.22), 0.42 + 0.3 * smoothstep(-0.3, 0.6, sin(length(fract(q * 0.09) - 0.5) * 26.0 - TIME * 1.2)));
		// Reifenspuren im Sand
		c *= 1.0 - 0.12 * (smoothstep(0.5, 0.2, abs(abs(UV.x) - 1.6)) + smoothstep(0.5, 0.2, abs(abs(UV.x) - 3.6)));
		r = 0.95;
	} else if (k == 4) { c = mix(mix(sand_a, sand_b, n1), gras * mix(0.88, 1.12, n1), smoothstep(-0.6, 0.6, wpos.y)); }   // unter dem Meeresspiegel Sand
	else if (k == 7) { c = fels * mix(0.85, 1.1, n1); }
	else if (k == 2) { c = mix(sand_a, sand_b, 0.5) * mix(0.92, 1.08, n2); }
	else {
		vec2 f = abs(fract(q * 0.33) - 0.5);
		c = beton * mix(0.92, 1.06, n1) * mix(1.0, 0.8, smoothstep(0.47, 0.49, max(f.x, f.y)) * nah);
	}
	c *= mix(1.0, 0.65, wet);
	ALBEDO = c; ROUGHNESS = mix(r, 0.15, wet); SPECULAR = 0.3;
}
