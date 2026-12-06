shader_type spatial;
// Gelände: Gras auf flachen Stellen, Fels an steilen Hängen, Schnee auf den Gipfeln.
// Texturen sind optional (use_*_tex), sonst wird mit Rauschen gearbeitet.

uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_rock_tex = false;
uniform bool use_grass_tex = false;
uniform vec3 grass_col : source_color = vec3(0.25, 0.56, 0.24);
uniform vec3 rock_col : source_color = vec3(0.47, 0.45, 0.43);
uniform vec3 snow_col : source_color = vec3(0.93, 0.95, 1.0);
uniform float snow_h = 78.0;
uniform vec3 rock_tint = vec3(1.0);
uniform float strata = 0.0;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}


void fragment() {
	float n1 = texture(noise_a, wpos.xz * 0.004).r;
	float n2 = texture(noise_a, wpos.xz * 0.05).r;
	float slope = 1.0 - wnorm.y;
	vec3 bw = pow(abs(wnorm), vec3(4.0));
	bw /= (bw.x + bw.y + bw.z);

	vec3 grass = grass_col * mix(0.75, 1.2, n1) * mix(0.85, 1.1, n2);
	if (use_grass_tex) {
		vec3 g = texture(grass_tex, wpos.xz * 0.08).rgb * 0.6 + texture(grass_tex, wpos.xz * 0.013).rgb * 0.4;
		grass = mix(grass, g * 1.05 * clamp(grass_col / vec3(0.247, 0.561, 0.235), vec3(0.0), vec3(2.5)), 0.8);
	}
	float rn = texture(noise_a, wpos.zy * 0.06).r * bw.x + texture(noise_a, wpos.xz * 0.06).r * bw.y + texture(noise_a, wpos.xy * 0.06).r * bw.z;
	vec3 rock = rock_col * mix(0.55, 1.25, rn);
	if (use_rock_tex) {
		rock = (texture(rock_tex, wpos.zy * 0.05).rgb * bw.x + texture(rock_tex, wpos.xz * 0.05).rgb * bw.y + texture(rock_tex, wpos.xy * 0.05).rgb * bw.z) * mix(0.85, 1.1, n2);
	}
	rock *= rock_tint;
	// Gesteinsschichten (Canyon)
	float band = sin(wpos.y * 0.9 + n1 * 6.0) * 0.5 + 0.5;
	float band2 = sin(wpos.y * 0.23 + n2 * 2.0) * 0.5 + 0.5;
	rock *= mix(vec3(1.0), mix(vec3(0.72, 0.55, 0.45), vec3(1.12, 1.02, 0.9), band) * mix(0.85, 1.1, band2), strata);
	float rock_w = smoothstep(0.22, 0.4, slope + (n2 - 0.5) * 0.2);
	float snow_w = smoothstep(snow_h - 10.0, snow_h + 6.0, wpos.y + (n1 - 0.5) * 30.0) * (1.0 - smoothstep(0.45, 0.7, slope));
	vec3 c = mix(grass, rock, rock_w);
	c = mix(c, snow_col, snow_w);
	ALBEDO = c;
	ROUGHNESS = mix(mix(0.95, 0.82, rock_w), 0.55, snow_w);
	SPECULAR = 0.35;
}
