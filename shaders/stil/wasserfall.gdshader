shader_type spatial;
// Wasserfall, Gischt, Lichtstrahl, Regenbogen des Waldpasses. art 0 = Wasserband (UV.x 0..1 quer, UV.y Meter abwärts),
// 1 = Gischt/Rauch (zum Betrachter gedreht), 2 = Lichtstrahl, 3 = Regenbogen (UV.y 0..1 innen nach außen)
render_mode cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform int art = 0;
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform float nacht = 0.0;
uniform vec3 farbe : source_color = vec3(1.0);
uniform float staerke = 1.0;
varying flat vec4 inst;
varying vec3 wpos;
varying float leb;
float N(vec2 p) { return texture(noise_a, p).r; }
void vertex() {
	inst = INSTANCE_CUSTOM;
	leb = 1.0;
	if (art == 1) {
		// aufsteigende, wachsende Wölkchen: inst.x Phase, y Steighöhe, z Tempo, w Größe
		float u = fract(TIME * inst.z + inst.x);
		leb = smoothstep(0.0, 0.18, u) * smoothstep(1.0, 0.35, u);
		float g = inst.w * mix(0.45, 1.5, u);
		vec3 o = MODEL_MATRIX[3].xyz + vec3(sin(inst.x * 40.0 + u * 2.0) * 0.8 + u * inst.y * 0.12, u * inst.y, cos(inst.x * 31.0 + u * 1.7) * 0.8);
		wpos = o + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * g;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wpos, 1.0)).xyz;
	} else {
		wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
}
void fragment() {
	ROUGHNESS = 0.4; SPECULAR = 0.2;
	float licht = mix(1.0, 0.35, nacht);
	if (art == 0) {
		float y = UV.y;
		float a = N(vec2(wpos.x * 0.045 + wpos.z * 0.045, y * 0.006 - TIME * 0.17));
		float b = N(vec2(wpos.x * 0.11 + wpos.z * 0.11 + 0.4, y * 0.013 - TIME * 0.3));
		float s = smoothstep(0.4, 0.62, a * 0.55 + b * 0.45);
		float ra = smoothstep(0.0, 0.12 + 0.1 * b, UV.x) * smoothstep(1.0, 0.88 - 0.1 * b, UV.x);
		vec3 c = mix(vec3(0.16, 0.62, 0.72), vec3(1.0), s);
		ALBEDO = c * licht;
		EMISSION = c * 0.22 * licht;
		ALPHA = clamp(ra * mix(0.72, 1.0, s), 0.0, 1.0);
	} else if (art == 1) {
		vec2 q = UV - 0.5;
		float r = length(q) * 2.0 + (N(UV * 0.12 + inst.x) - 0.5) * 0.7;
		ALBEDO = farbe * licht;
		EMISSION = farbe * 0.3 * licht;
		ALPHA = smoothstep(1.0, 0.1, r) * 0.42 * leb * staerke * smoothstep(1.5, 8.0, -VERTEX.z);
	} else if (art == 2) {
		float r = smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x);
		float h = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.55, UV.y);
		ALBEDO = vec3(0.0);
		EMISSION = farbe * 1.1;
		float fl = 0.75 + 0.25 * sin(TIME * 0.5 + wpos.x * 0.2);
		float sicht = abs(dot(normalize(NORMAL), VIEW));
		ALPHA = r * r * h * 0.2 * fl * staerke * sicht * smoothstep(3.0, 14.0, -VERTEX.z) * (1.0 - nacht);
	} else {
		float u = UV.y;
		vec3 c = clamp(vec3(abs((1.0 - u) * 0.82 * 6.0 - 3.0) - 1.0, 2.0 - abs((1.0 - u) * 0.82 * 6.0 - 2.0), 2.0 - abs((1.0 - u) * 0.82 * 6.0 - 4.0)), 0.0, 1.0);
		c = mix(vec3(1.0), c.rgb, 0.85);
		ALBEDO = vec3(0.0);
		EMISSION = c * 0.9;
		SPECULAR = 0.0;
		ALPHA = smoothstep(0.0, 0.2, u) * smoothstep(1.0, 0.8, u) * smoothstep(0.08, 0.35, UV.x) * smoothstep(0.92, 0.65, UV.x) * 0.24 * (1.0 - nacht);
	}
}
