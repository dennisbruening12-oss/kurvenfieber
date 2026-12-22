shader_type spatial;
// Gletschereis (Tunnelwände, Eisblöcke): tiefes Blau mit hellen Rissen, leuchtet leicht von innen.
render_mode cull_disabled, diffuse_lambert_wrap;
uniform vec3 hell : source_color = vec3(0.78, 0.96, 1.0);
uniform vec3 mittel : source_color = vec3(0.28, 0.72, 0.94);
uniform vec3 tief : source_color = vec3(0.07, 0.3, 0.66);
uniform float glut = 0.32;
uniform float deck = 1.0;
varying vec3 wpos;
vec3 h3(vec3 p) { p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6))); return fract(sin(p) * 43758.5453); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// große Eisplatten (Voronoi) mit Rissen dazwischen
	vec3 p = wpos * vec3(0.3, 0.42, 0.3);
	vec3 i = floor(p); vec3 f = fract(p);
	float d1 = 9.0; float d2 = 9.0; float id = 0.0; vec3 zu = vec3(0.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z));
		vec3 o = h3(i + g);
		vec3 r = g + o - f;
		float d = dot(r, r);
		if (d < d1) { d2 = d1; d1 = d; id = o.x; zu = o - 0.5; } else if (d < d2) d2 = d;
	}
	float riss = smoothstep(0.09, 0.0, sqrt(d2) - sqrt(d1));
	float v = sin(wpos.y * 1.6 + wpos.x * 0.25 + wpos.z * 0.2 + id * 5.0) * 0.5 + 0.5;
	vec3 c = mix(tief, mittel, clamp(id * 0.7 + v * 0.45, 0.0, 1.0));
	c = mix(c, hell, riss * 0.75);
	// jede Platte leicht gekippt: Licht bricht sich in Flächen
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(zu, 0.0)).xyz * 0.55);
	float fr = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = mix(c, hell, fr * 0.4);
	EMISSION = c * glut + hell * riss * glut * 0.7;
	ROUGHNESS = 0.14;
	SPECULAR = 0.7;
	if (deck < 0.99) ALPHA = clamp(deck + riss * 0.3 + fr * 0.4, 0.0, 0.95);
}
