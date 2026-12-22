shader_type sky;
// Stilisierter Himmel: satter Verlauf, runde Wolkentürme mit weicher Schattenseite, Sterne und Mond bei Nacht.
uniform vec3 oben : source_color = vec3(0.1, 0.42, 0.86);
uniform vec3 mitte : source_color = vec3(0.36, 0.72, 0.96);
uniform vec3 rand : source_color = vec3(0.85, 0.95, 1.0);
uniform vec3 wolke : source_color = vec3(1.0, 0.99, 0.97);
uniform vec3 wolke_s : source_color = vec3(0.62, 0.76, 0.95);
uniform float menge = 0.5;
uniform float nacht = 0.0;
uniform float energie = 1.0;
uniform float polarlicht = 0.0;   // Nordlicht bei Nacht (Gipfelsturm)

float h2(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
// Wolkenturm: Kugeln in Azimut/Höhe, unten flach
float turm(vec2 q, out float licht) {
	float d = 0.0; licht = 0.5;
	for (int o = 0; o < 2; o++) {
		float sc = o == 0 ? 5.0 : 9.0;
		vec2 g = vec2(q.x * sc, 0.0);
		float id = floor(g.x);
		for (int k = -1; k <= 1; k++) {
			float cc = id + float(k);
			float c = mod(cc, 3.0 * sc);      // rundum nahtlos: q.x läuft über 3 Einheiten
			float an = h2(vec2(c, 3.7 + float(o) * 11.0));
			if (an > menge + 0.12) continue;
			float cx = (cc + 0.5 + (h2(vec2(c, 9.1)) - 0.5) * 0.5) / sc;
			float by = o == 0 ? 0.075 + 0.06 * h2(vec2(c, 5.0)) : 0.03 + 0.05 * h2(vec2(c, 6.0));
			float w = (0.075 + 0.07 * h2(vec2(c, 2.0))) * (o == 0 ? 1.0 : 0.6);
			for (int b = 0; b < 7; b++) {
				float fb = float(b);
				float u = (fb - 3.0) / 3.0;
				float r = w * (0.62 - 0.4 * abs(u)) * (0.75 + 0.5 * h2(vec2(c * 3.0 + fb, 1.0)));
				vec2 ce = vec2(cx + u * w * 1.15, by + r * 0.55 + (1.0 - abs(u)) * w * 0.35 * h2(vec2(fb, c)));
				vec2 e = q - ce;
				float dd = length(e) + (vn(q * 90.0) - 0.5) * 0.006;
				float m = smoothstep(r, r * 0.9, dd) * smoothstep(by - 0.012, by + 0.012, q.y);
				if (m > 0.0) {
					float l = clamp(0.55 + (e.y * 0.9 + e.x * 0.35) / r * 0.6, 0.0, 1.0);
					l *= smoothstep(-0.02, w * 0.7, q.y - by) * 0.5 + 0.5;
					licht = mix(licht, l, m);
					d = max(d, m);
				}
			}
		}
	}
	return d;
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 c = mix(rand, mitte, smoothstep(0.0, 0.22, h));
	c = mix(c, oben, smoothstep(0.15, 0.75, h));
	float sd = max(dot(d, LIGHT0_DIRECTION), 0.0);
	if (nacht > 0.5) {
		// Sterne
		vec2 s = d.xz / (h + 0.35) * 60.0;
		float st = h2(floor(s));
		float tw = 0.6 + 0.4 * sin(TIME * 2.0 + st * 90.0);
		c += vec3(0.8, 0.85, 1.0) * smoothstep(0.985, 1.0, st) * smoothstep(0.32, 0.0, length(fract(s) - 0.5)) * tw * smoothstep(0.1, 0.4, h);
		// großer Mond
		float md = distance(d, normalize(vec3(-0.55, 0.42, -0.72)));
		float m = smoothstep(0.085, 0.082, md);
		float kr = vn(d.xy * 38.0) * 0.6 + vn(d.xy * 80.0) * 0.4;
		c = mix(c, mix(vec3(1.0, 0.86, 0.72), vec3(1.0, 0.72, 0.68), smoothstep(0.4, 0.6, kr)), m);
		c += mix(vec3(0.75, 0.35, 0.6), vec3(0.45, 0.6, 0.8), polarlicht) * exp(-md * 7.0) * 0.45;
		if (polarlicht > 0.0 && h > 0.02) {
			// wehende Vorhänge: helle Unterkante, nach oben grün -> violett auslaufend
			vec2 pq = d.xz / (h + 0.2);
			for (int o = 0; o < 3; o++) {
				float fo = float(o);
				float w = pq.y * 0.8 + sin(pq.x * 1.1 + TIME * 0.07 + fo * 2.1) * 0.5 + vn(pq * 1.6 + vec2(TIME * 0.05, fo * 7.0)) * 0.9 - 1.6 + fo * 1.5;
				float v = smoothstep(0.0, 0.05, w) * exp(-max(w, 0.0) * 2.6);
				float st = 0.6 + 0.4 * vn(vec2(pq.x * 9.0 + fo * 5.0, TIME * 0.25));
				c += mix(vec3(0.1, 0.95, 0.55), vec3(0.55, 0.25, 0.95), smoothstep(0.05, 0.7, w)) * v * st * 0.55 * polarlicht * smoothstep(0.02, 0.2, h);
			}
		}
	} else if (!AT_CUBEMAP_PASS) {
		c += LIGHT0_COLOR * (smoothstep(0.9993, 0.9996, sd) * 6.0 + pow(sd, 180.0) * 0.6 + pow(sd, 14.0) * 0.12);
	}
	if (h > -0.02 && !AT_CUBEMAP_PASS) {
		float az = atan(d.z, d.x) / 6.2831 + 0.5 + TIME * 0.00035;
		float l;
		float w = turm(vec2(az * 3.0, h * 0.75), l);
		vec3 wc = mix(wolke_s, wolke, smoothstep(0.3, 0.75, l));
		c = mix(c, wc, w * mix(0.96, 0.75, nacht) * smoothstep(-0.02, 0.05, h));
		// Federwolken weit oben
		vec2 cu = d.xz / (h + 0.25) * vec2(1.2, 3.2);
		float ci = smoothstep(0.55, 0.95, vn(cu * 1.3) * 0.65 + vn(cu * 3.1 + 7.0) * 0.35) * smoothstep(0.25, 0.6, h);
		c = mix(c, wolke, ci * 0.4 * (1.0 - nacht * 0.7) * (1.0 - w));
	}
	if (h < 0.0) c = mix(rand, rand * 0.8, smoothstep(0.0, 0.3, -h));
	COLOR = c * energie;
}
