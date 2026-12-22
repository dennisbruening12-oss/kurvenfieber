shader_type spatial;
// Stilisierte Fahrbahn: ruhiger, leicht farbiger Asphalt, saubere Linien. Gleiche Parameter wie road.gdshader.
render_mode cull_disabled;
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform vec3 belag : source_color = vec3(0.36, 0.38, 0.45);
uniform vec3 belag2 : source_color = vec3(0.42, 0.43, 0.5);
uniform vec3 linie : source_color = vec3(1.0, 0.97, 0.9);
uniform vec3 linie_mitte : source_color = vec3(1.0, 0.8, 0.25);
uniform float leucht = 0.0;       // Linien leuchten (Nacht)
uniform float hw = 7.0; uniform float lanes = 4.0; uniform float markings = 1.0;
uniform float wet = 0.0; uniform float rain = 0.0;
varying vec3 wpos; varying vec3 wn;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); if (wn.y < 0.0) { wn = -wn; } NORMAL = wn; }
float band(float x, float c, float w, float aa) { return 1.0 - smoothstep(w * 0.5 - aa, w * 0.5 + aa, abs(x - c)); }
void fragment() {
	// Fahrbahnen sind je nach Bauart andersherum gewickelt: Licht immer von oben rechnen
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	float lat = UV.x; float s = UV.y; vec2 q = wpos.xz;
	float aa = max(fwidth(lat), 0.01) * 0.75;
	float n1 = texture(noise_a, q * 0.012).r;
	float n2 = texture(noise_a, q * 0.09).r;
	vec3 c = mix(belag, belag2, smoothstep(0.35, 0.65, n1 * 0.7 + n2 * 0.3));
	// Ideallinie: weiche dunklere Spur
	float lw = 2.0 * hw / lanes;
	float lp = fract((lat + hw) / lw);
	float sp = band(lp, 0.27, 0.12, 0.12) + band(lp, 0.73, 0.12, 0.12);
	c *= 1.0 - 0.1 * sp;
	float p = 0.0; float pm = 0.0;
	if (markings > 0.5) {
		p = band(lat, -hw + 0.4, 0.2, aa) + band(lat, hw - 0.4, 0.2, aa);
		float fs = fract(s / 8.0);
		float das = smoothstep(0.02, 0.03, fs) * (1.0 - smoothstep(0.45, 0.46, fs));
		pm = band(lat, 0.0, 0.22, aa) * das;
	}
	c = mix(c, linie, clamp(p, 0.0, 1.0));
	c = mix(c, linie_mitte, pm);
	float pud = smoothstep(0.52, 0.66, texture(noise_a, q * 0.021 + 0.3).r * 0.75 + n2 * 0.25 + smoothstep(hw - 2.0, hw, abs(lat)) * 0.1) * wet;
	c *= mix(1.0, 0.62, wet * 0.8);
	ALBEDO = c;
	EMISSION = (linie * p + linie_mitte * pm) * leucht;
	ROUGHNESS = mix(mix(0.78, 0.7, sp), mix(0.3, 0.05, pud), clamp(wet * 1.3, 0.0, 1.0));
	SPECULAR = mix(0.35, 0.65, wet);
	if (rain > 0.0) {
		vec2 f = fract(q * 1.6) - 0.5; vec2 ce = floor(q * 1.6);
		float ph = fract(sin(dot(ce, vec2(41.3, 289.1))) * 17.7);
		float tt = fract(TIME * 0.9 + ph); float r = length(f);
		float ring = smoothstep(0.04, 0.0, abs(r - tt * 0.45)) * (1.0 - tt);
		ALBEDO += vec3(0.12) * ring * rain;
	}
}
