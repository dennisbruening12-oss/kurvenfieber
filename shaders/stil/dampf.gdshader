shader_type spatial;
// Dampf und Kaminrauch: Kugelgruppen steigen auf, wachsen und lösen sich auf. INSTANCE_CUSTOM: x Phase, y Steighöhe, z Tempo, w Abtrieb
render_mode cull_back, diffuse_lambert_wrap, shadows_disabled;
uniform float nacht = 0.0;
varying float alt;
void vertex() {
	float u = fract(TIME * INSTANCE_CUSTOM.z + INSTANCE_CUSTOM.x);
	alt = u;
	float g = smoothstep(0.0, 0.25, u) * (0.5 + u) * smoothstep(1.0, 0.7, u);
	VERTEX = VERTEX * g + vec3(u * u * INSTANCE_CUSTOM.w, u * INSTANCE_CUSTOM.y, sin(u * 5.0 + INSTANCE_CUSTOM.x * 9.0) * 0.4);
}
void fragment() {
	ALBEDO = vec3(1.0) * mix(1.0, 0.45, nacht);
	EMISSION = vec3(0.16, 0.18, 0.22) * (1.0 - nacht);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
