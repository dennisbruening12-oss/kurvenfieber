shader_type spatial;
// Schneefahrbahn und Ränder auf Gipfelsturm. UV2.x = Untergrund-Art (edges.gd KIND_OF), UV = (Querlage, Meter).
render_mode cull_disabled, diffuse_lambert_wrap;
#include "gipfel.gdshaderinc"
uniform vec3 beton : source_color = vec3(0.62, 0.62, 0.7);
uniform vec3 gras : source_color = vec3(0.45, 0.71, 0.27);
uniform vec3 fels : source_color = vec3(0.68, 0.64, 0.74);
uniform float wet = 0.0; uniform float rain = 0.0;
varying vec3 wpos; varying vec3 wn; varying flat float kind;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; kind = UV2.x; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); if (wn.y < 0.0) { wn = -wn; } NORMAL = wn; }
void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	int k = int(kind + 0.5);
	vec2 q = wpos.xz;
	float n1 = N(q * 0.02);
	float n2 = N(q * 0.12);
	vec3 c; float r = 0.85;
	if (k == 6) {
		// festgefahrener Schnee: Raupenrillen, blaue Eisplatten, Reifenspuren
		c = mix(vec3(0.95, 0.97, 1.0), vec3(0.76, 0.87, 0.98), smoothstep(0.35, 0.7, n1));
		float ri = sin(UV.x * 26.0) * 0.5 + 0.5;
		c *= 1.0 - 0.05 * ri * smoothstep(40.0, 8.0, -VERTEX.z);
		float eis = smoothstep(0.56, 0.64, n1 * 0.6 + N(q * 0.05 + 0.3) * 0.4);
		c = mix(c, vec3(0.5, 0.79, 0.95), eis * 0.75);
		float sp = smoothstep(0.55, 0.15, abs(abs(UV.x) - 1.5)) + smoothstep(0.55, 0.15, abs(abs(UV.x) - 3.9));
		c *= mix(vec3(1.0), vec3(0.8, 0.87, 0.95), clamp(sp, 0.0, 1.0) * 0.7);
		r = mix(0.6, 0.16, eis);
	} else {
		if (k == 7) c = fels * mix(0.82, 1.1, n1);
		else if (k == 4) c = gras * mix(0.88, 1.12, n1);
		else if (k == 2) c = mix(gras, vec3(0.66, 0.6, 0.5), smoothstep(0.45, 0.75, n1 * 0.5 + n2 * 0.5) * 0.45) * mix(0.9, 1.08, n2);
		else c = beton * mix(0.92, 1.06, n1);
		float s = smoothstep(-4.0, 4.0, wpos.y - grenze(q) + (N(q * 0.05) - 0.5) * 14.0);
		c = mix(c, schneefarbe(wpos, 1.0), s);
	}
	c *= mix(1.0, 0.7, wet);
	ALBEDO = c; ROUGHNESS = mix(r, 0.18, wet); SPECULAR = 0.35;
}
