shader_type sky;
// Echter Himmel aus einem HDRI-Panorama. Unterhalb des Horizonts (dort sind im Foto Häuser/Bäume)
// wird zur Horizontfarbe ausgeblendet, das Gelände verdeckt diesen Bereich ohnehin.

uniform sampler2D panorama : source_color, filter_linear, repeat_enable;
uniform float energy = 1.0;
uniform float rot = 0.0;          // Drehung des Panoramas (Bogenmaß)
uniform float cut = 0.04;         // ab dieser Höhe über dem Horizont beginnt das Foto
uniform vec3 below : source_color = vec3(0.5, 0.55, 0.6);

vec3 pano(vec3 d) {
	float u = atan(d.x, -d.z) / (2.0 * PI) + 0.5 + rot / (2.0 * PI);
	float v = acos(clamp(d.y, -1.0, 1.0)) / PI;
	return texture(panorama, vec2(u, v)).rgb;
}

void sky() {
	vec3 d = EYEDIR;
	// Horizontfarbe: Foto knapp über dem Horizont
	vec3 hz = pano(normalize(vec3(d.x, cut + 0.03, d.z)));
	vec3 c = pano(normalize(vec3(d.x, max(d.y, cut), d.z)));
	float t = smoothstep(cut - 0.06, cut + 0.02, d.y);
	vec3 col = mix(mix(below, hz, 0.6), c, t);
	if (d.y < cut) {
		col = mix(hz, mix(below, hz, 0.5), smoothstep(cut, cut - 0.25, d.y));
	}
	COLOR = col * energy;
}
