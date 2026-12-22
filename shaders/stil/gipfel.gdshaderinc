// Gemeinsame Schneegrenze für Gipfelsturm (Gelände, Fahrbahnränder, ferne Berge).
// Muss zu KulisseGipfelsturm.schneegrenze() passen.
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform vec3 schnee_c : source_color = vec3(0.97, 0.985, 1.0);
uniform vec3 schnee_s : source_color = vec3(0.72, 0.84, 0.98);
float N(vec2 p) { return texture(noise_a, p).r; }
float grenze(vec2 q) {
	float d = distance(q, vec2(180.0, 330.0));
	return mix(9.0, 52.0, smoothstep(130.0, 330.0, d)) + smoothstep(420.0, 900.0, d) * 60.0;
}
// 0 = frei, 1 = Schnee. auf = Normale nach oben (1 = eben)
float schnee(vec3 w, float auf) {
	float n = N(w.xz * 0.013) * 0.6 + N(w.xz * 0.06) * 0.4;
	float h = smoothstep(-7.0, 7.0, w.y - grenze(w.xz) + (n - 0.5) * 20.0);
	// weit oben hält sich Schnee auch an steileren Stellen
	float steil = mix(0.68, 0.46, smoothstep(20.0, 120.0, w.y - grenze(w.xz)));
	return h * smoothstep(steil - 0.05, steil + 0.07, auf + (n - 0.5) * 0.3);
}
vec3 schneefarbe(vec3 w, float auf) {
	float n = N(w.xz * 0.03 + w.y * 0.01);
	// vom Wind geformte Wellen
	float r = sin(w.x * 0.55 + w.z * 0.9 + n * 16.0) * 0.5 + 0.5;
	return mix(schnee_c, schnee_s, clamp((1.0 - auf) * 1.1 + smoothstep(0.45, 0.75, n) * 0.25 + r * 0.1, 0.0, 1.0));
}
