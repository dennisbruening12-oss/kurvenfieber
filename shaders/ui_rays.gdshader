shader_type canvas_item;
// Lichtstrahlen hinter dem Gewinn: drehen sich langsam um die Bildmitte (leicht unterhalb)
uniform vec4 col : source_color = vec4(1.0);
uniform float strength = 0.35;
uniform vec2 center = vec2(0.5, 0.62);

void fragment() {
	vec2 d = (UV - center) * vec2(1.78, 1.0);
	float a = atan(d.y, d.x);
	float r = length(d);
	float rays = pow(0.5 + 0.5 * sin(a * 14.0 + TIME * 0.6), 6.0) + 0.5 * pow(0.5 + 0.5 * sin(a * 9.0 - TIME * 0.4), 8.0);
	float fall = exp(-r * 2.2);
	COLOR = vec4(col.rgb, clamp(rays * fall * strength + fall * strength * 0.6, 0.0, 1.0));
}
