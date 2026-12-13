shader_type canvas_item;
// Profil-Banner: Verlauf, Diagonalstreifen und Carbon-Muster in der Bannerfarbe.
uniform vec4 base : source_color = vec4(0.96, 0.77, 0.09, 1.0);
uniform float style = 0.0;   // 0 Streifen, 1 Carbon, 2 Kurven, 3 Karo
uniform vec2 px = vec2(600.0, 160.0);

void fragment() {
	vec2 p = UV * px;
	vec3 dark = base.rgb * 0.25;
	vec3 col = mix(base.rgb * 0.9, dark, smoothstep(0.0, 1.0, UV.x * 0.9 + UV.y * 0.3));
	float s = 0.0;
	if (style < 0.5) {
		s = step(0.5, fract((p.x + p.y) / 46.0)) * 0.12 * (1.0 - UV.x);
	} else if (style < 1.5) {
		vec2 q = floor(p / 6.0);
		s = mod(q.x + q.y, 2.0) * 0.08 + 0.02 * sin(p.x * 0.5);
	} else if (style < 2.5) {
		s = smoothstep(0.02, 0.0, abs(sin(UV.x * 6.0 + UV.y * 3.0) * 0.25 + 0.5 - UV.y)) * 0.35;
	} else {
		vec2 q = floor(p / 18.0);
		s = mod(q.x + q.y, 2.0) * 0.12 * (1.0 - UV.x * 0.7);
	}
	col += vec3(s);
	float vign = smoothstep(1.2, 0.2, length(UV - vec2(0.3, 0.4)));
	COLOR = vec4(col * (0.75 + 0.35 * vign), 1.0) * COLOR;
}
