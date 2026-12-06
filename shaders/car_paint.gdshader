shader_type spatial;
// Autolack für KI-Modelle mit einer Textur: helle Flächen = Lack (wird eingefärbt),
// dunkle Flächen = Reifen, Fenster, Anbauteile (bleiben dunkel und matt).
render_mode cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 paint_color : source_color = vec4(1.0, 0.2, 0.1, 1.0);
uniform float paint_metallic = 0.45;
uniform float paint_roughness = 0.22;
uniform float mask_low = 0.42;
uniform float mask_high = 0.68;

void fragment() {
	vec3 t = texture(albedo_tex, UV).rgb;
	float lum = dot(t, vec3(0.299, 0.587, 0.114));
	float sat = max(t.r, max(t.g, t.b)) - min(t.r, min(t.g, t.b));
	// Lack: hell und ohne Eigenfarbe (Rückleuchten usw. bleiben rot)
	float m = smoothstep(mask_low, mask_high, lum) * (1.0 - smoothstep(0.12, 0.25, sat));
	vec3 painted = paint_color.rgb * mix(0.55, 1.05, lum);
	vec3 dark = t;
	ALBEDO = mix(dark, painted, m);
	METALLIC = m * paint_metallic;
	ROUGHNESS = mix(0.55, paint_roughness, m);
	CLEARCOAT = m;
	CLEARCOAT_ROUGHNESS = 0.06;
	SPECULAR = 0.5;
}
