shader_type canvas_item;
// Schrift mit Verlauf wie im Logo ("KURVEN" orange-rot, "FIEBER" hellblau) und Glanzstreifen.
// Dunkle Pixel (Kontur, Schatten) bleiben, nur helle Schrift bekommt den Verlauf.
uniform vec4 top_color : source_color = vec4(1.0, 0.75, 0.25, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.93, 0.22, 0.09, 1.0);
uniform float y0 = 0.0;
uniform float height = 80.0;
uniform float width = 600.0;
uniform float shine = -1.0;   // Position des Glanzstreifens (0..1 über die Breite), <0 = aus
varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float t = clamp((lp.y - y0) / max(height, 1.0), 0.0, 1.0);
	vec3 g = mix(top_color.rgb, bottom_color.rgb, smoothstep(0.0, 1.0, t));
	float lum = dot(COLOR.rgb, vec3(0.333));
	if (lum > 0.5) {
		COLOR.rgb = g * COLOR.rgb;
		if (shine >= 0.0) {
			float x = lp.x / max(width, 1.0) - lp.y / max(width, 1.0) * 0.6;
			float band = 1.0 - smoothstep(0.0, 0.06, abs(x - shine));
			COLOR.rgb += vec3(band * 0.75);
		}
	}
}
