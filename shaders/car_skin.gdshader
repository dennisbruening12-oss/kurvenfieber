shader_type spatial;
// Autolack mit Skin: Grundfarbe, zweite Farbe, Muster und Oberfläche (Finish).
// Muster werden im Fahrzeug-Raum berechnet (to_car: Mesh -> Fahrzeug, +X vorne, +Y oben, Z quer),
// dadurch liegen sie bei jedem Modell gleich, ohne passende UVs.
render_mode cull_disabled;

uniform vec4 paint_color : source_color = vec4(0.96, 0.77, 0.09, 1.0);
uniform vec4 color2 : source_color = vec4(0.93, 0.94, 0.95, 1.0);
// 0 einfarbig, 1 rennstreifen, 2 karo, 3 camo, 4 zickzack, 5 flammen, 6 sterne, 7 streifen
uniform int pattern = 0;
uniform float metal = 0.55;
uniform float rough = 0.28;
uniform float coat = 1.0;
uniform float pearl = 0.0;      // Perleffekt: Farbe kippt am Rand zur zweiten Farbe
uniform mat4 to_car = mat4(1.0);
uniform vec3 car_min = vec3(-2.2, 0.0, -1.0);
uniform vec3 car_size = vec3(4.4, 1.4, 2.0);

varying vec3 cp;   // Position im Fahrzeug (Meter)
varying vec3 cu;   // 0..1 im Fahrzeug-Quader

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	cp = (to_car * vec4(VERTEX, 1.0)).xyz;
	cu = (cp - car_min) / max(car_size, vec3(0.01));
}

float pattern_mask() {
	float c = cu.z - 0.5;            // quer, Mitte = 0
	if (pattern == 1) {              // zwei Rennstreifen über die ganze Länge
		float a = abs(c);
		return step(0.035, a) * (1.0 - step(0.11, a));
	}
	if (pattern == 7) {              // ein seitlicher Streifen
		return step(0.44, cu.y) * (1.0 - step(0.53, cu.y));
	}
	if (pattern == 2) {              // Zielflagge
		vec3 q = floor(cp / 0.32);
		return mod(q.x + q.y + q.z, 2.0);
	}
	if (pattern == 3) {              // Tarnflecken
		float n = vnoise(cp * 1.4) * 0.65 + vnoise(cp * 3.1) * 0.35;
		return step(0.52, n);
	}
	if (pattern == 4) {              // Zickzack an den Flanken
		float tri = abs(fract(cu.x * 7.0) - 0.5) * 2.0;
		float y = 0.42 + tri * 0.12;
		return step(abs(cu.y - y), 0.045);
	}
	if (pattern == 5) {              // Flammen von vorne nach hinten
		float tongue = 0.3 + 0.22 * pow(abs(sin(cu.y * 13.0 + cu.z * 4.0)), 1.5) + (vnoise(cp * 2.5) - 0.5) * 0.12;
		return step(1.0 - cu.x, tongue) * step(0.12, cu.y);
	}
	if (pattern == 6) {              // Sternenhimmel
		vec3 g = cp * 4.0;
		vec3 id = floor(g);
		float h = hash(id);
		if (h < 0.72) return 0.0;
		vec3 f = fract(g) - 0.5 - (vec3(hash(id + 7.0), hash(id + 13.0), hash(id + 29.0)) - 0.5) * 0.4;
		float r = 0.04 + (h - 0.72) * 0.3;
		float star = min(abs(f.x) * abs(f.y), min(abs(f.y) * abs(f.z), abs(f.x) * abs(f.z)));
		return step(length(f), r) + step(star, 0.0012) * step(length(f), r * 2.5);
	}
	return 0.0;
}

void fragment() {
	float m = clamp(pattern_mask(), 0.0, 1.0);
	vec3 col = mix(paint_color.rgb, color2.rgb, m);
	if (pearl > 0.0) {
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		vec3 sheen = col * 1.7 + vec3(0.05, 0.03, 0.1);
		col = mix(col, sheen, fr * 0.6 * pearl);
	}
	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = rough;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.05;
	SPECULAR = 0.5;
}
