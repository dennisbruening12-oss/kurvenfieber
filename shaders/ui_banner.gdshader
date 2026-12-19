shader_type canvas_item;
// Profil-Banner in der Bannerfarbe. 0-3 einfach (Streifen, Carbon, Kurven, Karo),
// ab 4 besondere, teils bewegte Banner (19.12.).
uniform vec4 base : source_color = vec4(0.96, 0.77, 0.09, 1.0);
uniform vec4 base2 : source_color = vec4(0.1, 0.8, 1.0, 1.0);
uniform vec4 base3 : source_color = vec4(1.0, 0.3, 0.6, 1.0);
uniform float style = 0.0;
uniform vec2 px = vec2(600.0, 160.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float r = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { r += a * noise(p); p *= 2.02; a *= 0.5; }
	return r;
}
vec3 hue(float h) { return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0); }

void fragment() {
	vec2 p = UV * px;
	vec2 q = vec2(UV.x * px.x / px.y, UV.y);   // seitenrichtig, Höhe = 1
	float T = TIME;
	vec3 dark = base.rgb * 0.25;
	vec3 col = mix(base.rgb * 0.9, dark, smoothstep(0.0, 1.0, UV.x * 0.9 + UV.y * 0.3));
	int st = int(style + 0.5);
	float s = 0.0;
	if (st == 0) {
		s = step(0.5, fract((p.x + p.y) / 46.0)) * 0.12 * (1.0 - UV.x);
	} else if (st == 1) {
		vec2 c = floor(p / 6.0);
		s = mod(c.x + c.y, 2.0) * 0.08 + 0.02 * sin(p.x * 0.5);
	} else if (st == 2) {
		s = smoothstep(0.02, 0.0, abs(sin(UV.x * 6.0 + UV.y * 3.0) * 0.25 + 0.5 - UV.y)) * 0.35;
	} else if (st == 3) {
		vec2 c = floor(p / 18.0);
		s = mod(c.x + c.y, 2.0) * 0.12 * (1.0 - UV.x * 0.7);
	} else if (st == 4) {          // Flammen lodern von unten
		float n = fbm(vec2(q.x * 3.0, q.y * 2.0 + T * 1.6));
		float f = smoothstep(0.0, 0.6, (1.0 - UV.y) * 1.25 - n * 0.9 + 0.15);
		col = mix(vec3(0.03, 0.02, 0.02), mix(base.rgb, base2.rgb, f), f);
	} else if (st == 5) {          // Synthwave: Sonne + Gitter läuft auf dich zu
		vec3 sky = mix(base2.rgb * 0.5, base.rgb * 0.15, UV.y * 1.6);
		float sun = step(length((UV - vec2(0.72, 0.52)) * vec2(px.x / px.y, 1.0)), 0.36) * step(UV.y, 0.52);
		sun *= step(0.35, fract(UV.y * 14.0 + T * 0.4)) + step(UV.y, 0.32);
		col = mix(sky, mix(base3.rgb, base.rgb, UV.y * 2.0), sun);
		if (UV.y > 0.55) {
			float y = (UV.y - 0.55) / 0.45;
			float z = 1.0 / max(y, 0.01);
			float gx = abs(fract((q.x - px.x / px.y * 0.72) * z * 0.6) - 0.5);
			float gz = abs(fract(z * 0.5 - T * 0.8) - 0.5);
			float g = max(smoothstep(0.05, 0.0, gx * y * 3.0), smoothstep(0.08, 0.0, gz * 1.5));
			col = mix(vec3(0.02, 0.0, 0.05), base2.rgb * 1.4, g * y);
		}
	} else if (st == 6) {          // Nordlicht
		float y = UV.y + 0.12 * sin(q.x * 2.0 + T * 0.5) + 0.06 * sin(q.x * 5.0 - T * 0.8);
		float b1 = exp(-pow((y - 0.45) * 6.0, 2.0));
		float b2 = exp(-pow((y - 0.3) * 9.0, 2.0));
		col = vec3(0.02, 0.03, 0.08) + base.rgb * b1 * (0.7 + 0.3 * sin(q.x * 9.0 + T)) + base2.rgb * b2 * 0.8;
		col += step(0.996, hash(floor(p / 2.0))) * 0.8;
	} else if (st == 7) {          // Speed-Linien rasen vorbei
		float lane = floor(UV.y * 22.0);
		float spd = 1.0 + hash(vec2(lane, 1.0)) * 3.0;
		float x = fract(UV.x * 0.6 - T * spd * 0.5 + hash(vec2(lane, 7.0)));
		float line = smoothstep(0.0, 0.5, x) * step(x, 0.5) * step(0.55, hash(vec2(lane, 3.0)));
		col = mix(base.rgb * 0.35, base.rgb, 1.0 - UV.x) + vec3(line) * 0.55 * base2.rgb;
	} else if (st == 8) {          // Waben mit Lichtwelle
		vec2 h = q * 9.0;
		vec2 r = vec2(1.0, 1.7320508);
		vec2 a = mod(h, r) - r * 0.5;
		vec2 b = mod(h - r * 0.5, r) - r * 0.5;
		vec2 gv = dot(a, a) < dot(b, b) ? a : b;
		vec2 id = h - gv;
		vec2 ag = abs(gv);
		float d = max(dot(ag, normalize(r)), ag.x);
		float wave = pow(0.5 + 0.5 * sin(id.x * 0.5 - T * 3.0), 8.0);
		col = mix(base.rgb * 0.18, base.rgb * (0.4 + wave), 1.0 - step(0.45, d)) + base2.rgb * wave * 0.4 * (1.0 - step(0.45, d));
	} else if (st == 9) {          // Galaxie
		float n = fbm(q * 2.0 + vec2(T * 0.05, 0.0));
		col = vec3(0.01, 0.01, 0.04) + base.rgb * smoothstep(0.4, 0.8, n) + base2.rgb * smoothstep(0.6, 0.9, fbm(q * 3.0 + 9.0)) * 0.8;
		vec2 g = floor(p / 3.0);
		col += step(0.993, hash(g)) * (0.6 + 0.4 * sin(T * 4.0 + hash(g + 3.0) * 30.0));
	} else if (st == 10) {         // Zielflagge weht
		vec2 w = q + vec2(0.0, 0.05 * sin(q.x * 4.0 - T * 4.0));
		vec2 c = floor(w * 8.0);
		float chk = mod(c.x + c.y, 2.0);
		float shade = 0.75 + 0.25 * sin(q.x * 4.0 - T * 4.0 + 1.2);
		col = mix(vec3(0.06), vec3(0.95), chk) * shade;
		col = mix(col, base.rgb, smoothstep(0.6, 1.0, UV.x) * 0.8);
	} else if (st == 11) {         // Gewitter
		col = mix(base.rgb * 0.12, base.rgb * 0.35, UV.y);
		float flash = step(0.85, hash(vec2(floor(T * 5.0), 2.0)));
		float seg = floor(UV.y * 12.0);
		float x0 = 0.55 + (hash(vec2(seg, floor(T * 1.5))) - 0.5) * 0.15;
		float x1 = 0.55 + (hash(vec2(seg + 1.0, floor(T * 1.5))) - 0.5) * 0.15;
		float bx = mix(x0, x1, fract(UV.y * 12.0));
		float bolt = smoothstep(0.006, 0.0, abs(UV.x - bx));
		col += base2.rgb * (bolt * (0.4 + flash * 2.0) + flash * 0.25);
	} else if (st == 12) {         // Retro-Streifen
		float y = UV.y + UV.x * 0.35;
		col = base.rgb * 0.2;
		col = mix(col, base3.rgb, step(0.45, y) * step(y, 0.53));
		col = mix(col, base2.rgb, step(0.56, y) * step(y, 0.64));
		col = mix(col, base.rgb, step(0.67, y) * step(y, 0.75));
	} else if (st == 13) {         // Carbon mit Glanz, der durchläuft
		vec2 c = floor(p / 5.0);
		float w = mod(c.x + c.y, 2.0) > 0.5 ? fract(p.x / 5.0) : fract(p.y / 5.0);
		col = vec3(0.06) + vec3(0.06) * sin(w * 3.14159) + base.rgb * 0.15;
		float sh = exp(-pow((UV.x + UV.y * 0.4 - fract(T * 0.25) * 2.0 + 0.3) * 6.0, 2.0));
		col += base.rgb * sh * 0.7;
	} else if (st == 14) {         // Lava
		float n = fbm(q * 3.0 + vec2(T * 0.15, -T * 0.1));
		float cr = smoothstep(0.08, 0.0, abs(n - 0.5));
		col = mix(vec3(0.05, 0.03, 0.03), base.rgb * 1.3, cr) + base2.rgb * smoothstep(0.03, 0.0, abs(n - 0.5)) * 0.7;
	} else if (st == 15) {         // Datenregen
		float colid = floor(p.x / 10.0);
		float spd = 1.0 + hash(vec2(colid, 1.0)) * 2.0;
		float yy = p.y / 12.0 - T * spd * 4.0;
		float cell = step(0.4, hash(vec2(colid, floor(yy))));
		float tr = fract(-yy * 0.06 + hash(vec2(colid, 5.0)));
		col = vec3(0.01, 0.03, 0.02) + base.rgb * cell * pow(tr, 2.5) * step(abs(fract(p.x / 10.0) - 0.5), 0.35);
	} else if (st == 16) {         // Konfetti fällt
		col = mix(base.rgb * 0.5, base.rgb * 0.2, UV.y);
		vec2 g = vec2(p.x / 14.0, p.y / 14.0 - T * 1.5);
		vec2 id = floor(g);
		vec2 f = fract(g) - 0.5;
		float h = hash(id);
		float piece = step(0.7, h) * step(abs(f.x + 0.2 * sin(T * 3.0 + h * 20.0)), 0.18) * step(abs(f.y), 0.08);
		col = mix(col, hue(h * 7.0), piece);
	} else if (st == 17) {         // Pfeile ziehen nach rechts
		float x = fract(q.x * 3.0 - abs(UV.y - 0.5) * 1.2 - T * 0.8);
		float chev = step(0.5, x) * step(x, 0.7);
		col = mix(base.rgb * 0.3, base.rgb, chev * (1.0 - UV.x * 0.5));
	} else if (st == 18) {         // Regenbogen-Welle
		col = hue(fract(UV.x * 0.6 + UV.y * 0.2 - T * 0.12)) * (0.55 + 0.25 * sin(q.x * 6.0 + T * 2.0));
	} else if (st == 19) {         // Ozean
		float w = 0.5 + 0.06 * sin(q.x * 5.0 - T * 1.5) + 0.03 * sin(q.x * 11.0 + T * 2.3);
		col = mix(mix(base2.rgb, base.rgb, UV.y * 2.0), base.rgb * 0.3, step(w, UV.y));
		col += vec3(0.8) * smoothstep(0.012, 0.0, abs(UV.y - w));
	}
	col += vec3(s);
	float vign = smoothstep(1.2, 0.2, length(UV - vec2(0.3, 0.4)));
	COLOR = vec4(col * (0.75 + 0.35 * vign), 1.0) * COLOR;
}
