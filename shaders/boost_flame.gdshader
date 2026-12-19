shader_type spatial;
// Boost-Flamme: additiv, Kern hell, zum Ende hin ausfransend und flackernd (Kegel, Spitze = UV.y 0)
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 c1 : source_color = vec4(1.0, 0.7, 0.28, 1.0);
uniform vec4 c2 : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float power = 2.2;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	float along = clamp(UV.y, 0.0, 1.0);        // 0 = Spitze, 1 = Düse
	float n = noise(vec2(UV.x * 8.0, along * 5.0 - TIME * 14.0));
	float fresnel = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	float a = pow(along, 1.6) * (0.55 + 0.45 * n) * (0.35 + 0.65 * fresnel);
	vec3 col = mix(c1.rgb, c2.rgb, pow(along, 3.0) * fresnel);
	ALBEDO = col * a * power;
}
