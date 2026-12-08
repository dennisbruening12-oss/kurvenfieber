shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_schlick_ggx;
// Wasser: zwei wandernde Normalenkarten, Tiefenfärbung über den Bildschirm-Tiefenpuffer, Gischt am Ufer.

uniform sampler2D normal_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform vec3 deep_col : source_color = vec3(0.05, 0.23, 0.32);
uniform vec3 shallow_col : source_color = vec3(0.16, 0.56, 0.6);
uniform float uv_scale = 0.03;
uniform float night = 0.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wpos.xz * uv_scale;
	vec3 na = texture(normal_a, uv + TIME * vec2(0.012, 0.007)).rgb;
	vec3 nb = texture(normal_b, uv * 0.43 - TIME * vec2(0.006, 0.01)).rgb;
	NORMAL_MAP = normalize(mix(na, nb, 0.5));
	NORMAL_MAP_DEPTH = 0.6;
	// Wassertiefe aus dem Tiefenpuffer
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 world = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	world.xyz /= world.w;
	float thick = clamp((VERTEX.z - world.z) * 0.12, 0.0, 1.0);
	vec3 col = mix(shallow_col, deep_col, thick);
	float foam = (1.0 - smoothstep(0.0, 0.08, thick)) * (0.6 + 0.4 * sin(TIME * 1.3 + wpos.x * 0.4));
	col = mix(col, vec3(0.92, 0.95, 0.95), foam * 0.6);
	ALBEDO = col * mix(1.0, 0.35, night);
	ALPHA = clamp(0.55 + thick * 0.45 + foam * 0.3, 0.0, 0.97);
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.6;
	if (CAMERA_POSITION_WORLD.y < wpos.y - 0.02) {
		// von unten: helle, bewegte Oberfläche mit Lichtflecken statt dunkler Fläche
		float ca = texture(normal_a, uv * 2.0 + TIME * vec2(0.03, 0.02)).r;
		float cb = texture(normal_b, uv * 1.3 - TIME * vec2(0.02, 0.03)).g;
		float caust = smoothstep(0.55, 0.8, ca * cb * 1.6);
		ALBEDO = mix(shallow_col * 1.25, vec3(0.75, 0.92, 0.95), 0.35 + caust * 0.4) * mix(1.0, 0.35, night);
		EMISSION = shallow_col * (0.35 + caust * 0.5) * mix(1.0, 0.2, night);
		ALPHA = 0.6;
		ROUGHNESS = 0.4;
		NORMAL_MAP_DEPTH = 0.15;
		SPECULAR = 0.2;
	}
}
