shader_type canvas_item;
// Kachel-Effekte: Glanzstreifen läuft regelmäßig schräg durch, bei Fokus heller,
// dazu ein leichtes Leuchten von unten in der Akzentfarbe.
uniform vec4 accent : source_color = vec4(1.0, 0.42, 0.12, 1.0);
uniform float focus = 0.0;
uniform float phase = 0.0;
uniform float period = 4.5;

void fragment() {
	float tt = mod(TIME + phase, period) / period;
	float x = UV.x + (1.0 - UV.y) * 0.45;
	float pos = tt * 2.6 - 0.5;
	float band = exp(-pow((x - pos) * 9.0, 2.0)) * (0.10 + 0.22 * focus);
	float bottom = pow(UV.y, 5.0) * (0.12 + 0.35 * focus);
	vec3 c = vec3(1.0) * band + accent.rgb * bottom;
	COLOR = vec4(c, max(band, bottom * 0.9));
}
