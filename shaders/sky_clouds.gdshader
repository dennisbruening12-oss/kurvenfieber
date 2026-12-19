shader_type sky;
// Himmel ab 19.12.: Farbverlauf + Sonne + Wolkendecke, komplett gerechnet (keine pixelige Foto-Textur).
// Wolken werden von der Sonne angestrahlt: Abends goldene Ränder, dunkle Unterseiten.

uniform vec3 zenith : source_color = vec3(0.23, 0.31, 0.54);
uniform vec3 horizon : source_color = vec3(0.94, 0.66, 0.42);
uniform vec3 ground : source_color = vec3(0.22, 0.2, 0.2);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.78, 0.55);
uniform vec3 cloud_dark : source_color = vec3(0.32, 0.33, 0.4);
uniform float coverage = 0.55;
uniform float sun_size = 0.9;
uniform float energy = 1.0;
uniform float cloud_scale = 1.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 r = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	for (int i = 0; i < 6; i++) {
		v += a * vnoise(p);
		p = r * p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 sun_dir = LIGHT0_DIRECTION;
	vec3 sun_col = LIGHT0_COLOR;
	float sd = max(dot(d, sun_dir), 0.0);

	// Grundverlauf: Horizont hell, oben satt; um die Sonne herum warm aufgehellt
	float t = pow(clamp(h, 0.0, 1.0), 0.45);
	vec3 col = mix(horizon, zenith, t);
	col += sun_col * horizon * pow(sd, 6.0) * 0.6 * (1.0 - t * 0.5);
	col += sun_col * pow(sd, 64.0) * 0.8;

	// Wolken auf einer gedachten Ebene über der Stadt
	if (h > 0.0) {
		vec2 cuv = d.xz / (h + 0.08) * 0.9 * cloud_scale;
		float n = fbm(cuv * 1.3);
		float n2 = fbm(cuv * 1.3 + sun_dir.xz * 0.12);
		float cov = smoothstep(1.0 - coverage, 1.0 - coverage + 0.35, n);
		// Licht: Sonnenseite der Wolke heller (Abstand der Dichte in Sonnenrichtung)
		float light = clamp(0.5 + (n - n2) * 4.0, 0.0, 1.0);
		vec3 cc = mix(cloud_dark, cloud_lit * mix(vec3(1.0), sun_col, 0.5), light);
		cc += sun_col * pow(sd, 8.0) * 0.9 * (1.0 - cov * 0.6);   // Silberrand Richtung Sonne
		float fade = smoothstep(0.0, 0.12, h);
		col = mix(col, cc, cov * fade * 0.95);
	}
	// Sonnenscheibe (nur sichtbar, wo keine dichten Wolken sind)
	if (!AT_CUBEMAP_PASS) {
		float disk = smoothstep(0.9995 - sun_size * 0.0004, 0.99985, sd);
		col += sun_col * disk * 12.0;
	}
	// unter dem Horizont: dunstiger Boden
	if (h < 0.0) {
		col = mix(horizon * 0.7, ground, smoothstep(0.0, 0.25, -h));
	}
	COLOR = col * energy;
}
