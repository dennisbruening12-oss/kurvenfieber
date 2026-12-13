shader_type canvas_item;
// Logo: Glanzstreifen, Einblenden von links (reveal) und leichtes Glühen.
uniform float shine = -1.0;      // 0..1 Position des Glanzstreifens, <0 = aus
uniform float reveal = 1.0;      // 0 = unsichtbar, 1 = ganz sichtbar (Wischen von links)
uniform float glow = 0.0;        // zusätzliche Helligkeit

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float x = UV.x + (1.0 - UV.y) * 0.18;
	float band = 1.0 - smoothstep(0.0, 0.05, abs(x - shine * 1.4 + 0.2));
	if (shine < 0.0) band = 0.0;
	c.rgb += vec3(band * 0.85) * c.a;
	c.rgb *= 1.0 + glow;
	float edge = reveal * 1.25 - 0.1;
	c.a *= 1.0 - smoothstep(edge - 0.1, edge, x);
	COLOR = c * COLOR;
}
