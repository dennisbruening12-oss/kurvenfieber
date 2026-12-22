class_name StilNatur
extends RefCounted
## Pflanzen, Felsen, Strand, Riff, Boote und Tiere des stilisierten Looks (alles prozedural, ein Material).

const L := StilMesh.LAUB
const A := StilMesh.AKZENT
const N := StilMesh.NEON
const S := StilMesh.STOFF
const LK := StilMesh.LACK
static var _cache := {}


static func _hol(key: String, f: Callable) -> ArrayMesh:
	if not _cache.has(key):
		var b := StilMesh.new()
		f.call(b)
		_cache[key] = b.done()
	return _cache[key]


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


# ---------- Pflanzen ----------
static func palme(v: int) -> ArrayMesh:
	return _hol("palme%d" % v, func(b: StilMesh) -> void:
		var r := _rng(20 + v)
		var h: float = [8.5, 7.0, 10.0][v]
		var neig: float = [1.6, 2.4, 0.9][v]
		var pts: Array[Vector3] = []
		var ns := 9
		for i in ns + 1:
			var t := float(i) / ns
			pts.append(Vector3(neig * t * t, h * t - 0.4, sin(t * 2.0) * 0.3))
		for i in ns:
			var t := float(i) / ns
			var r0 := lerpf(0.36, 0.2, t)
			b.set_col(Color("b98a5e") if i % 2 == 0 else Color("a87a50"))
			b.tube(pts[i], pts[i + 1] + Vector3(0, 0.05, 0), r0 * 0.88, r0 * 1.1, 9)
		var kopf := pts[ns]
		b.set_col(Color("8a5a34"))
		for k in 4:
			b.ball(kopf + Vector3(cos(k * 1.7) * 0.28, -0.2, sin(k * 1.7) * 0.28), Vector3(0.2, 0.22, 0.2), 7, 5)
		var nw := 13
		for k in nw:
			var a := k * TAU / nw + r.randf() * 0.25
			var hoch := 0.75 if k % 2 == 0 else 0.15
			var len := r.randf_range(3.2, 4.1)
			var dir := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-sin(a), 0, cos(a))
			var rip: Array = []
			for q in 8:
				var t := q / 7.0
				rip.append(kopf + dir * len * (t * (1.0 - 0.18 * t)) + Vector3.UP * (hoch * 2.2 * t - (2.1 + hoch) * t * t * 1.05))
			# Mittelrippe + einzelne Fiedern
			var gr := Color("3f9e3f").lerp(Color("8ccf45"), r.randf() * 0.7)
			var br := [0.1, 0.5, 0.9, 1.05, 1.0, 0.75, 0.45, 0.05]
			b.fern.m = b.m
			b.fern.set_col(gr, L)
			b.fern.blatt(rip, br, side, 0.35)      # aus der Ferne: ein Blatt statt einzelner Fiedern
			b.nur_fein = true
			for q in 7:
				for sub in 2:
					var t := (q + sub * 0.5) / 7.0
					if t < 0.08:
						continue
					var p: Vector3 = (rip[q] as Vector3).lerp(rip[q + 1], sub * 0.5)
					var fw: Vector3 = ((rip[q + 1] as Vector3) - rip[q]).normalized()
					var fl := 1.15 * sin(PI * clampf(t * 0.86 + 0.1, 0.0, 1.0)) + 0.12
					for sg: float in [-1.0, 1.0]:
						b.set_col(gr.darkened(0.12) if sub == 0 else gr, L)
						var tip: Vector3 = p + side * sg * fl * 0.82 + fw * fl * 0.55 - Vector3.UP * fl * 0.32
						var w: Vector3 = fw * 0.17
						var nn := (Vector3.UP + side * sg * 0.35).normalized()
						b.tri(p - w, p + w, tip, nn, nn, nn, Vector2(0, t * 0.8), Vector2(0, t * 0.8), Vector2(1, minf(1.0, t + 0.2)))
			b.set_col(Color("a9c45a"), L)
			for q in 7:
				b.tube(rip[q], rip[q + 1], 0.045, 0.03, 4, false)
			b.nur_fein = false
	)


static func busch(v: int) -> ArrayMesh:
	return _hol("busch%d" % v, func(b: StilMesh) -> void:
		var r := _rng(50 + v)
		var nz := FastNoiseLite.new()
		nz.seed = v
		nz.frequency = 1.6
		var gr: Color = [Color("4fa03c"), Color("6fb844"), Color("3c8f56"), Color("58a63e")][v]
		for k in 5:
			var a := k * 1.25
			var rr := r.randf_range(0.6, 0.95)
			b.set_col(gr.lightened(r.randf() * 0.16), L)
			b.ball(Vector3(cos(a) * 0.65, rr * 0.55, sin(a) * 0.65) if k > 0 else Vector3(0, 0.75, 0), Vector3(rr, rr * 0.85, rr), 11, 7, func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 1.5 + Vector3(k, 0, 0)) * 0.3)
		if v in [0, 3]:   # Bougainvillea / Hibiskus
			var bl: Color = Color("ff3f94") if v == 0 else Color("ffb43a")
			for k in 34:
				var a := r.randf() * TAU
				var e := r.randf_range(0.15, 1.3)
				var p := Vector3(cos(a) * cos(e) * 1.45, 0.45 + sin(e) * 1.1, sin(a) * cos(e) * 1.45)
				b.set_col(bl.lightened(r.randf() * 0.25), L)
				b.ball(p, Vector3(0.14, 0.12, 0.14), 5, 4)
	)


## Agave / Strandgras: Blattrosette
static func rosette(v: int) -> ArrayMesh:
	return _hol("ros%d" % v, func(b: StilMesh) -> void:
		var r := _rng(80 + v)
		var nn := 14 if v == 0 else 18
		for k in nn:
			var a := k * 2.4
			var dir := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-sin(a), 0, cos(a))
			var st := 0.35 + 0.65 * k / nn
			var len := (1.25 if v == 0 else r.randf_range(0.8, 1.3))
			b.set_col((Color("6fb7a0") if v == 0 else Color("b7c95a")).lightened(r.randf() * 0.2), L)
			var rip: Array = []
			for q in 4:
				var t := q / 3.0
				rip.append(dir * len * t * (1.15 - st * 0.8) + Vector3.UP * (len * t * st * 1.1 - t * t * (0.1 if v == 0 else 0.35)))
			b.blatt(rip, [0.1, 0.15, 0.1, 0.005] if v == 0 else [0.035, 0.035, 0.025, 0.003], side, 0.4)
	)


## Stadtbaum: runde Kronen, Lichterkette
static func baum(v: int) -> ArrayMesh:
	return _hol("baum%d" % v, func(b: StilMesh) -> void:
		var r := _rng(110 + v)
		b.set_col(Color("5a3f52"))
		b.tube(Vector3(0, -0.3, 0), Vector3(0.1, 2.6, 0), 0.24, 0.15, 8)
		var gr: Color = [Color("3fae7a"), Color("e86fa8"), Color("57b85a")][v]
		var nz := FastNoiseLite.new()
		nz.seed = 9 + v
		for k in 6:
			var a := k * 1.05
			var p := Vector3(cos(a) * 1.0, 3.5 + sin(k * 2.0) * 0.4, sin(a) * 1.0) if k > 0 else Vector3(0, 4.5, 0)
			b.set_col(gr.lightened(r.randf() * 0.18), L)
			b.ball(p, Vector3(1.25, 1.1, 1.25), 11, 7, func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 60.0 + Vector3(k * 9, 0, 0)) * 0.3)
		for k in 26:
			var t := k / 26.0
			var a := t * TAU * 3.0
			var rr := 2.1 * sin(PI * (0.15 + t * 0.75))
			b.set_col(Color("ffd98a"), N, 3.2)
			b.ball(Vector3(cos(a) * rr, 2.7 + t * 2.7, sin(a) * rr), Vector3(0.09, 0.09, 0.09), 5, 4)
		b.set_col(Color("4a4374"))
		b.lathe(Vector3.ZERO, [Vector2(1.1, 0.0), Vector2(1.1, 0.5), Vector2(0.95, 0.55), Vector2(0.0, 0.5)], 12)
	)


# ---------- Felsen ----------
static func fels(v: int) -> ArrayMesh:
	return _hol("fels%d" % v, func(b: StilMesh) -> void:
		var r := _rng(140 + v)
		var nz := FastNoiseLite.new()
		nz.seed = v * 7
		nz.frequency = 0.9
		var kl := [[Vector3.ZERO, Vector3(1.3, 1.0, 1.1)], [Vector3(1.0, -0.2, 0.5), Vector3(0.8, 0.65, 0.75)], [Vector3(-0.8, -0.3, 0.6), Vector3(0.65, 0.5, 0.6)]]
		if v == 3:      # Felsnadel
			kl = [[Vector3(0, 1.4, 0), Vector3(0.9, 2.4, 0.85)], [Vector3(0.6, 0.3, 0.3), Vector3(0.8, 1.2, 0.8)], [Vector3(-0.6, 0.1, 0.2), Vector3(0.7, 0.8, 0.7)]]
		for q: Array in kl:
			var c0: Vector3 = q[0]
			b.set_col(Color("e9c39c").lerp(Color("c98f70"), r.randf() * 0.6))
			# Flächig gebrochen, aber mit weichen Kanten: Richtungen auf wenige Ebenen drücken
			b.ball(c0, q[1], 14, 10, func(d: Vector3) -> float:
				var k := 1.0 + nz.get_noise_3dv(d * 1.2 + c0 * 3.0) * 0.45
				var m := maxf(absf(d.x), maxf(absf(d.y), absf(d.z)))
				return k * lerpf(1.0, 0.72 / m, 0.38))
	)


# ---------- Strand ----------
static func schirm() -> ArrayMesh:
	return _hol("schirm", func(b: StilMesh) -> void:
		b.set_col(Color("fff4e2"))
		b.tube(Vector3(0, -0.3, 0), Vector3(0.25, 2.5, 0), 0.05, 0.05, 6)
		var top := Vector3(0.28, 2.75, 0)
		var seg := 12
		for k in seg:
			var a0 := k * TAU / seg
			var a1 := (k + 1) * TAU / seg
			b.set_col(Color.WHITE, A if k % 2 == 0 else S)
			for q in 3:
				var t0 := q / 3.0
				var t1 := (q + 1) / 3.0
				var f := func(a: float, t: float) -> Vector3: return top + Vector3(cos(a) * 1.65 * t, -0.75 * t * t, sin(a) * 1.65 * t)
				var n0 := Vector3(cos(a0) * 0.6 * t1, 1, sin(a0) * 0.6 * t1).normalized()
				var n1 := Vector3(cos(a1) * 0.6 * t1, 1, sin(a1) * 0.6 * t1).normalized()
				b.quad_n(f.call(a0, t0), f.call(a1, t0), f.call(a1, t1), f.call(a0, t1), n0, n1, n1, n0)
		b.set_col(Color("fff4e2"))
		b.ball(top + Vector3(0, 0.05, 0), Vector3(0.09, 0.12, 0.09), 6, 4)
		# zwei Liegen
		for z: float in [-1.0, 1.0]:
			b.set_col(Color("c98a56"))
			b.box(Vector3(0.6, 0.28, z), Vector3(1.9, 0.08, 0.7), 0.02, true)
			for px: float in [-0.2, 1.4]:
				b.box(Vector3(px, 0.12, z), Vector3(0.08, 0.3, 0.66))
			b.set_col(Color.WHITE, A)
			b.box(Vector3(0.75, 0.37, z), Vector3(1.55, 0.12, 0.6), 0.05)
			b.m = Transform3D(Basis(Vector3(0, 0, 1), -0.75), Vector3(-0.3, 0.62, z))
			b.box(Vector3.ZERO, Vector3(0.85, 0.12, 0.6), 0.05, true)
			b.m = Transform3D.IDENTITY
	)


static func strandkram(v: int) -> ArrayMesh:
	return _hol("kram%d" % v, func(b: StilMesh) -> void:
		match v:
			0:   # Sandburg
				var sd := Color("f0cf95")
				b.set_col(sd)
				b.box(Vector3(0, 0.25, 0), Vector3(1.6, 0.6, 1.6), 0.1)
				for k in 4:
					var p := Vector3([-1, 1, 1, -1][k] * 0.8, 0, [-1, -1, 1, 1][k] * 0.8)
					b.set_col(sd)
					b.tube(p, p + Vector3(0, 0.95, 0), 0.36, 0.28, 10)
					b.set_col(sd.darkened(0.08))
					b.tube(p + Vector3(0, 0.95, 0), p + Vector3(0, 1.45, 0), 0.36, 0.0, 10)
				b.set_col(sd)
				b.tube(Vector3(0, 0.5, 0), Vector3(0, 1.4, 0), 0.42, 0.32, 10)
				b.tube(Vector3(0, 1.4, 0), Vector3(0, 2.0, 0), 0.42, 0.0, 10)
				b.set_col(Color("fff4e2"))
				b.tube(Vector3(0, 1.9, 0), Vector3(0, 2.6, 0), 0.02, 0.02, 4)
				b.set_col(Color.WHITE, A)
				b.tri(Vector3(0, 2.6, 0), Vector3(0, 2.3, 0), Vector3(0.4, 2.45, 0), Vector3.BACK, Vector3.BACK, Vector3.BACK)
			1:   # Wasserball
				var nn := 12
				for k in nn:
					b.set_col(Color("ffffff") if k % 2 == 0 else [Color("f25f4c"), Color("2f7dd1"), Color("ffb627")][(k / 2) % 3], LK)
					var a0 := k * TAU / nn
					var a1 := (k + 1) * TAU / nn
					for q in 8:
						var e0 := PI * q / 8
						var e1 := PI * (q + 1) / 8
						var f := func(a: float, e: float) -> Vector3: return Vector3(sin(e) * cos(a), cos(e), sin(e) * sin(a))
						var p0: Vector3 = f.call(a0, e0)
						var p1: Vector3 = f.call(a1, e0)
						var p2: Vector3 = f.call(a1, e1)
						var p3: Vector3 = f.call(a0, e1)
						var o := Vector3(0, 0.55, 0)
						b.tri(o + p0 * 0.55, o + p2 * 0.55, o + p3 * 0.55, p0, p2, p3)
						b.tri(o + p0 * 0.55, o + p1 * 0.55, o + p2 * 0.55, p0, p1, p2)
			2:   # Surfbretter im Sand
				for k in 3:
					b.m = Transform3D(Basis(Vector3(0, 0, 1), -0.18 + k * 0.14) * Basis(Vector3.UP, 0.3), Vector3(k * 0.85, 0, 0))
					b.set_col(Color.WHITE if k != 1 else Color(0.95, 0.95, 0.95), A if k != 1 else LK)
					b.ball(Vector3(0, 1.1, 0), Vector3(0.33, 1.35, 0.07), 14, 12)
					b.set_col(Color("fff4e2") if k != 1 else Color("f25f4c"), LK)
					b.ball(Vector3(0, 1.1, -0.012), Vector3(0.07, 1.28, 0.07), 8, 10)
				b.m = Transform3D.IDENTITY
			3:   # Handtuch + Eimer
				b.set_col(Color.WHITE, A)
				b.box(Vector3(0, 0.03, 0), Vector3(1.9, 0.05, 0.95), 0.01)
				b.set_col(Color("fff6e6"))
				for k in 4:
					b.box(Vector3(-0.7 + k * 0.45, 0.062, 0), Vector3(0.14, 0.01, 0.95))
				b.set_col(Color("ffb627"), LK)
				b.tube(Vector3(1.4, 0, 0.3), Vector3(1.4, 0.4, 0.3), 0.16, 0.22, 10)
			4:   # Rettungsschwimmer-Turm
				b.set_col(Color("fff4e2"))
				for k in 4:
					b.tube(Vector3([-1, 1, 1, -1][k] * 1.5, 0, [-1, -1, 1, 1][k] * 1.3), Vector3([-1, 1, 1, -1][k] * 1.2, 2.4, [-1, -1, 1, 1][k] * 1.0), 0.1, 0.1, 6)
				b.set_col(Color("d99a62"))
				b.box(Vector3(0, 2.45, -0.3), Vector3(3.4, 0.18, 3.4), 0.04, true)
				b.set_col(Color.WHITE, A)
				b.box(Vector3(0, 3.55, 0.3), Vector3(2.5, 2.1, 2.0), 0.08)
				b.set_col(Color("fff4e2"))
				b.box(Vector3(0, 3.7, -0.72), Vector3(1.5, 1.0, 0.1), 0.03)
				b.set_col(Color.WHITE, StilMesh.GLAS, 0.3)
				b.quad(Vector3(-0.62, 3.3, -0.79), Vector3(0.62, 3.3, -0.79), Vector3(0.62, 4.1, -0.79), Vector3(-0.62, 4.1, -0.79), Vector3(0, 0, -1))
				b.set_col(Color("f25f4c"))
				b.box(Vector3(0, 4.75, 0.1), Vector3(3.2, 0.2, 3.0), 0.06, true)
				b.set_col(Color("fff4e2"))
				b.tube(Vector3(1.3, 4.8, 1.0), Vector3(1.3, 7.0, 1.0), 0.05, 0.05, 5)
				_fahne(b, Vector3(1.3, 6.95, 1.0), 1.6, 0.9)
				for k in 5:
					b.box(Vector3(0, 0.3 + k * 0.45, -2.3 + k * 0.12), Vector3(0.9, 0.08, 0.16), 0.0, true)
			5:   # Strandbar mit Strohdach
				b.set_col(Color("d99a62"))
				b.box(Vector3(0, 0.55, 0), Vector3(4.6, 1.1, 0.5), 0.08)
				b.box(Vector3(0, 1.15, -0.1), Vector3(5.0, 0.14, 0.9), 0.05, true)
				for k in 4:
					b.tube(Vector3([-1, 1, 1, -1][k] * 2.2, 0, [0, 0, 1, 1][k] * 2.8), Vector3([-1, 1, 1, -1][k] * 2.2, 3.0, [0, 0, 1, 1][k] * 2.8), 0.11, 0.1, 7)
				b.set_col(Color("a8703f"))
				b.box(Vector3(0, 1.6, 2.7), Vector3(4.4, 3.0, 0.15), 0.03)
				for k in 9:
					b.set_col([Color("3fae9a"), Color("f25f4c"), Color("ffb627"), Color("7bc96f")][k % 4], LK)
					b.tube(Vector3(-1.7 + k * 0.42, 1.95, 2.45), Vector3(-1.7 + k * 0.42, 2.4, 2.45), 0.08, 0.04, 7)
				var rr := _rng(3)
				for q in 4:
					for k in 26:
						var a0 := k * TAU / 26
						var a1 := (k + 1) * TAU / 26
						var y0 := 2.75 + q * 0.6
						var r0 := 1.0 - q * 0.24
						b.set_col(Color("e8c06a").lerp(Color("c9973f"), rr.randf()))
						var c0 := Vector3(0, 0, 1.4)
						var ex := Vector3(3.4, 0, 2.7)
						var p0 := c0 + Vector3(cos(a0) * ex.x * r0, y0 - rr.randf() * 0.15, sin(a0) * ex.z * r0)
						var p1 := c0 + Vector3(cos(a1) * ex.x * r0, y0 - rr.randf() * 0.15, sin(a1) * ex.z * r0)
						var r1 := maxf(r0 - 0.3, 0.02)
						var p2 := c0 + Vector3(cos(a1) * ex.x * r1, y0 + 0.85, sin(a1) * ex.z * r1)
						var p3 := c0 + Vector3(cos(a0) * ex.x * r1, y0 + 0.85, sin(a0) * ex.z * r1)
						var nn := Vector3(cos(a0), 1.2, sin(a0)).normalized()
						b.quad(p0, p1, p2, p3, nn)
				b.set_col(Color.WHITE, StilMesh.NEON_AKZENT, 1.6)
				StilHaus.schrift(b, "LUNA BAR", Vector3(0, 2.25, -0.15), 0.5)
				for k in 4:
					b.set_col(Color("fff4e2"))
					b.tube(Vector3(-1.6 + k * 1.05, 0, -0.95), Vector3(-1.6 + k * 1.05, 0.75, -0.95), 0.05, 0.05, 5)
					b.set_col(Color.WHITE, A)
					b.lathe(Vector3(-1.6 + k * 1.05, 0.75, -0.95), [Vector2(0.0, 0.0), Vector2(0.27, 0.0), Vector2(0.27, 0.1), Vector2(0.0, 0.12)], 9)
	)


static func _fahne(b: StilMesh, o: Vector3, l: float, h: float) -> void:
	b.set_col(Color.WHITE, A)
	var nq := 6
	for q in nq:
		var t0 := float(q) / nq
		var t1 := float(q + 1) / nq
		b.set_col(Color.WHITE, S if q % 2 == 0 else A)
		var w0 := sin(t0 * 6.0) * 0.12
		var w1 := sin(t1 * 6.0) * 0.12
		var a := o + Vector3(l * t0, -h * 0.5 * t0 * 0.4, w0)
		var c := o + Vector3(l * t1, -h * 0.5 * t1 * 0.4, w1)
		var nn := Vector3(0, 0, 1)
		b.tri(a, c, c - Vector3(0, h * (1 - t1 * 0.5), 0), nn, nn, nn, Vector2(0, t0), Vector2(0, t1), Vector2(0, t1))
		b.tri(a, c - Vector3(0, h * (1 - t1 * 0.5), 0), a - Vector3(0, h * (1 - t0 * 0.5), 0), nn, nn, nn, Vector2(0, t0), Vector2(0, t1), Vector2(0, t0))


## Wimpelkette quer über die Straße, Länge l entlang x (Mitte 0), hängt durch
static func wimpel(l: float, licht: bool) -> ArrayMesh:
	return _hol("wimpel%.1f%s" % [l, licht], func(b: StilMesh) -> void:
		var nn := int(l / 0.9)
		var y := func(t: float) -> float: return -1.4 * sin(PI * t)
		var fb := [Color("f25f4c"), Color("fff6e6"), Color("1fa6b8"), Color("ffb627"), Color("e8567c")]
		for k in nn:
			var t0 := float(k) / nn
			var t1 := float(k + 1) / nn
			var p0 := Vector3((t0 - 0.5) * l, y.call(t0), 0)
			var p1 := Vector3((t1 - 0.5) * l, y.call(t1), 0)
			b.set_col(Color("5a4a5e"))
			b.tube(p0, p1, 0.025, 0.025, 4, false)
			var m := (p0 + p1) * 0.5
			if licht:
				b.set_col(Color("ffd98a"), N, 3.2)
				b.ball(m - Vector3(0, 0.16, 0), Vector3(0.13, 0.16, 0.13), 7, 5)
			else:
				b.set_col(fb[k % 5], S)
				b.tri(m + Vector3(-0.3, 0, 0), m + Vector3(0.3, 0, 0), m + Vector3(0, -0.72, 0.05), Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector2(0, 0), Vector2(0, 0), Vector2(0, 0.7))
	)


static func laterne(stadt: bool) -> ArrayMesh:
	return _hol("lat%s" % stadt, func(b: StilMesh) -> void:
		if stadt:
			b.set_col(Color("2f2b50"))
			b.lathe(Vector3.ZERO, [Vector2(0.3, 0), Vector2(0.3, 0.5), Vector2(0.14, 0.8), Vector2(0.1, 6.2), Vector2(0.0, 6.2)], 10)
			for q in 6:
				var a0 := PI * q / 6.0 * 0.5
				var a1 := PI * (q + 1) / 6.0 * 0.5
				b.tube(Vector3(0, 6.0 + sin(a0) * 1.2, -1.6 + cos(a0) * 1.6), Vector3(0, 6.0 + sin(a1) * 1.2, -1.6 + cos(a1) * 1.6), 0.09, 0.09, 6, false)
			b.tube(Vector3(0, 7.2, -1.6), Vector3(0, 7.2, -2.7), 0.09, 0.07, 6)
			b.set_col(Color("ffe2b0"), N, 4.0)
			b.ball(Vector3(0, 7.02, -2.4), Vector3(0.2, 0.09, 0.6), 10, 6)
			b.set_col(Color.WHITE, StilMesh.NEON_AKZENT, 2.6)
			b.box(Vector3(0, 3.6, -0.13), Vector3(0.05, 3.2, 0.05))
		else:
			b.set_col(Color("2f5a66"))
			b.lathe(Vector3.ZERO, [Vector2(0.34, 0), Vector2(0.34, 0.35), Vector2(0.2, 0.5), Vector2(0.12, 0.9), Vector2(0.09, 4.0), Vector2(0.16, 4.1), Vector2(0.0, 4.15)], 10)
			for sg: float in [-1.0, 1.0]:
				b.tube(Vector3(0, 3.6, 0), Vector3(0, 4.0, sg * 0.7), 0.05, 0.05, 5)
				b.set_col(Color("fff0c9"), N, 1.6)
				b.ball(Vector3(0, 4.3, sg * 0.7), Vector3(0.26, 0.3, 0.26), 10, 7)
				b.set_col(Color("2f5a66"))
				b.lathe(Vector3(0, 4.52, sg * 0.7), [Vector2(0.3, 0), Vector2(0.0, 0.28)], 10)
			b.set_col(Color("e84a9a"), L)
			for k in 7:
				b.ball(Vector3(cos(k * 0.9) * 0.3, 3.1 + sin(k * 2.1) * 0.15, sin(k * 0.9) * 0.3), Vector3(0.18, 0.17, 0.18), 6, 4)
			b.set_col(Color("58a63e"), L)
			b.ball(Vector3(0, 2.95, 0), Vector3(0.36, 0.22, 0.36), 8, 5)
	)


# ---------- Wahrzeichen ----------
static func leuchtturm() -> ArrayMesh:
	return _hol("leucht", func(b: StilMesh) -> void:
		for k in 5:
			b.set_col(Color("fffaf0") if k % 2 == 0 else Color("ee5548"))
			var r0 := 4.2 - k * 0.42
			b.lathe(Vector3(0, k * 5.0, 0), [Vector2(r0, 0), Vector2(r0 - 0.42, 5.0)], 22)
		b.set_col(Color("fffaf0"))
		b.lathe(Vector3(0, 25.0, 0), [Vector2(2.1, 0), Vector2(3.1, 0.6), Vector2(3.1, 1.0), Vector2(0, 1.0)], 22)
		b.set_col(Color("2f5a66"))
		for k in 16:
			var a := k * TAU / 16
			b.tube(Vector3(cos(a) * 2.95, 26, sin(a) * 2.95), Vector3(cos(a) * 2.95, 27.1, sin(a) * 2.95), 0.05, 0.05, 4)
			b.tube(Vector3(cos(a) * 2.95, 27.1, sin(a) * 2.95), Vector3(cos(a + TAU / 16) * 2.95, 27.1, sin(a + TAU / 16) * 2.95), 0.06, 0.06, 4)
		b.set_col(Color("ffe9a8"), N, 2.2)
		b.lathe(Vector3(0, 26, 0), [Vector2(1.5, 0), Vector2(1.5, 2.6), Vector2(0, 2.6)], 14)
		b.set_col(Color("ee5548"))
		b.lathe(Vector3(0, 28.6, 0), [Vector2(2.2, 0), Vector2(1.5, 1.1), Vector2(0.3, 1.9), Vector2(0.0, 2.8)], 18)
		for k in 6:
			var a := k * 1.05
			b.m = Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)
			b.set_col(Color.WHITE, StilMesh.GLAS, 0.2)
			var y := 3.0 + k * 3.4
			var rr := 4.2 - y * 0.084 + 0.02
			b.poly(StilMesh.bogen(0, y, 0.9, 1.1), -rr - 0.02, -1.0)
		b.m = Transform3D.IDENTITY
		# Wärterhaus
		b.set_col(Color("fff1da"))
		b.box(Vector3(7.5, 1.0, 0), Vector3(7, 6, 6), 0.12)
		b.m = Transform3D(Basis.IDENTITY, Vector3(7.5, 0, -3))
		StilHaus.ziegeldach(b, 7, 4.0, 6, 1.9, _rng(4))
		StilHaus.fenster(b, -1.6, 1.2, 1.1, 1.4, _rng(5), 1, true)
		StilHaus.tuer(b, 1.2, 1.2, 2.2)
		b.m = Transform3D.IDENTITY
	)


static func boot(v: int) -> ArrayMesh:
	return _hol("boot%d" % v, func(b: StilMesh) -> void:
		var l: float = [7.0, 5.2, 4.2][v]
		var br := l * 0.17
		# Rumpf aus Spanten, Bug bei +x
		var ns := 12
		var sp := func(t: float, a: float) -> Vector3:   # a 0 = Reling, 1 = Kiel
			var w := br * pow(sin(PI * clampf(0.18 + t * 0.82, 0.0, 1.0)), 0.6)
			var y := 0.75 + 0.55 * pow(t, 3.0) - a * a * (1.25 + 0.2 * t)
			return Vector3((t - 0.5) * l + a * -0.25 * t, y, w * sqrt(maxf(0.0, 1.0 - a * a)))
		for i in ns:
			for q in 5:
				var t0 := float(i) / ns
				var t1 := float(i + 1) / ns
				var a0 := q / 5.0
				var a1 := (q + 1) / 5.0
				for sg: float in [-1.0, 1.0]:
					var f := Vector3(1, 1, sg)
					var p0: Vector3 = sp.call(t0, a0) * f
					var p1: Vector3 = sp.call(t1, a0) * f
					var p2: Vector3 = sp.call(t1, a1) * f
					var p3: Vector3 = sp.call(t0, a1) * f
					b.set_col(Color("fffaf0") if q == 0 else Color.WHITE, LK if q == 0 else A)
					var nn := Vector3((t0 - 0.35) * 0.5, -0.35 * a0, sg).normalized()
					b.quad(p0, p1, p2, p3, nn)
				if q == 0:
					b.set_col(Color("d99a62"))
					var d0: Vector3 = sp.call(t0, 0.15)
					var d1: Vector3 = sp.call(t1, 0.15)
					b.quad(d0, d1, d1 * Vector3(1, 1, -1), d0 * Vector3(1, 1, -1), Vector3.UP)
		b.set_col(Color("fffaf0"))
		b.quad(sp.call(0.0, 0.0), sp.call(0.0, 0.0) * Vector3(1, 1, -1), sp.call(0.0, 0.9) * Vector3(1, 1, -1), sp.call(0.0, 0.9), Vector3.LEFT)
		if v == 0:   # Segelboot
			b.set_col(Color("fff4e2"))
			b.tube(Vector3(0.3, 0.5, 0), Vector3(0.3, 9.2, 0), 0.09, 0.05, 7)
			b.tube(Vector3(0.3, 1.7, 0), Vector3(-3.0, 1.7, 0), 0.06, 0.05, 6)
			for q in 8:
				var t0 := q / 8.0
				var t1 := (q + 1) / 8.0
				b.set_col(Color("fffdf6"), S)
				if q in [2, 3]:
					b.set_col(Color.WHITE, A)
				var y0 := 1.9 + t0 * 7.0
				var y1 := 1.9 + t1 * 7.0
				var x0 := -2.9 * (1.0 - t0)
				var x1 := -2.9 * (1.0 - t1)
				var nn := Vector3(0.2, 0, 1).normalized()
				b.quad(Vector3(0.25, y0, 0), Vector3(0.25 + x0 * 0.5, y0, 0.45 * (1 - t0)), Vector3(0.25 + x1 * 0.5, y1, 0.45 * (1 - t1)), Vector3(0.25, y1, 0), nn)
				b.quad(Vector3(0.25 + x0 * 0.5, y0, 0.45 * (1 - t0)), Vector3(0.25 + x0, y0, 0.2 * (1 - t0)), Vector3(0.25 + x1, y1, 0.2 * (1 - t1)), Vector3(0.25 + x1 * 0.5, y1, 0.45 * (1 - t1)), nn)
			b.set_col(Color.WHITE, A)
			b.tri(Vector3(3.4, 1.5, 0), Vector3(0.45, 1.6, 0.25), Vector3(0.35, 7.6, 0), Vector3.BACK, Vector3.BACK, Vector3.BACK)
		elif v == 1:  # Fischerboot
			b.set_col(Color("fffaf0"))
			b.box(Vector3(-0.7, 1.4, 0), Vector3(1.5, 1.5, 1.2), 0.1)
			b.set_col(Color.WHITE, A)
			b.box(Vector3(-0.7, 2.2, 0), Vector3(1.8, 0.16, 1.5), 0.05, true)
			b.set_col(Color.WHITE, StilMesh.GLAS, 0.2)
			b.quad(Vector3(0.07, 1.4, -0.45), Vector3(0.07, 1.4, 0.45), Vector3(0.07, 2.0, 0.45), Vector3(0.07, 2.0, -0.45), Vector3.RIGHT)
			b.set_col(Color("fff4e2"))
			b.tube(Vector3(0.9, 0.6, 0), Vector3(0.9, 3.4, 0), 0.05, 0.04, 5)
			_fahne(b, Vector3(0.9, 3.4, 0), 0.8, 0.5)
		else:
			b.set_col(Color("d99a62"))
			for x: float in [-1.0, 0.2]:
				b.box(Vector3(x, 0.62, 0), Vector3(0.35, 0.08, 1.2), 0.02, true)
	)


static func ballon() -> ArrayMesh:
	return _hol("ballon", func(b: StilMesh) -> void:
		var nn := 16
		var prof: Array = [Vector2(0.9, 0), Vector2(2.4, 2.2), Vector2(3.9, 5.0), Vector2(4.3, 7.4), Vector2(3.6, 10.0), Vector2(1.9, 11.7), Vector2(0.0, 12.2)]
		for k in nn:
			var a0 := k * TAU / nn
			var a1 := (k + 1) * TAU / nn
			b.set_col(Color.WHITE, A)
			if k % 2 == 1:
				b.set_col(Color("fffaf0"))
			for q in prof.size() - 1:
				var p: Vector2 = prof[q]
				var p2: Vector2 = prof[q + 1]
				var e0 := Vector3(cos(a0), 0, sin(a0))
				var e1 := Vector3(cos(a1), 0, sin(a1))
				var ny := (p.y - 6.5) / 6.0
				var ny2 := (p2.y - 6.5) / 6.0
				b.quad_n(e0 * p.x + Vector3.UP * p.y, e1 * p.x + Vector3.UP * p.y, e1 * p2.x + Vector3.UP * p2.y, e0 * p2.x + Vector3.UP * p2.y, (e0 + Vector3.UP * ny).normalized(), (e1 + Vector3.UP * ny).normalized(), (e1 + Vector3.UP * ny2).normalized(), (e0 + Vector3.UP * ny2).normalized())
		b.set_col(Color("b9794c"))
		b.box(Vector3(0, -2.4, 0), Vector3(1.4, 1.1, 1.4), 0.12, true)
		b.set_col(Color("5a4a5e"))
		for k in 4:
			var s := Vector3([-1, 1, 1, -1][k], 0, [-1, -1, 1, 1][k])
			b.tube(s * 0.6 + Vector3(0, -1.9, 0), s * 0.65 + Vector3(0, 0.1, 0), 0.03, 0.03, 4)
	)


# ---------- Riff ----------
static func koralle(v: int) -> ArrayMesh:
	return _hol("kor%d" % v, func(b: StilMesh) -> void:
		var r := _rng(210 + v)
		match v:
			0, 1:   # Astkoralle
				var f: Color = Color("ff6f91") if v == 0 else Color("ffa24c")
				var stack: Array = [[Vector3.ZERO, Vector3.UP, 0.28, 0]]
				while not stack.is_empty():
					var q: Array = stack.pop_back()
					var p: Vector3 = q[0]
					var d: Vector3 = q[1]
					var rad: float = q[2]
					var e: Vector3 = p + d * (0.75 - q[3] * 0.09)
					b.set_col(f.lerp(Color("ffe3c9"), q[3] * 0.2))
					b.tube(p, e, rad, rad * 0.75, 7)
					b.ball(e, Vector3.ONE * rad * 0.78, 7, 5)
					if q[3] < 3:
						for k in 3:
							var a := k * TAU / 3 + r.randf() * 1.2
							stack.append([e, (d + Vector3(cos(a), 0.1, sin(a)) * 0.75).normalized(), rad * 0.72, q[3] + 1])
			2:   # Fächer
				b.set_col(Color("b06be0"))
				for k in 13:
					var a := lerpf(-1.1, 1.1, k / 12.0)
					var e := Vector3(sin(a) * 2.0, cos(a) * 2.2, 0)
					b.tube(Vector3.ZERO, e, 0.1, 0.05, 5)
					if k < 12:
						var a2 := lerpf(-1.1, 1.1, (k + 1) / 12.0)
						for q: float in [0.45, 0.62, 0.8, 0.97]:
							b.tube(e * q, Vector3(sin(a2) * 2.0, cos(a2) * 2.2, 0) * q, 0.045, 0.045, 4, false)
			3:   # Hirnkoralle + Röhrenschwämme
				b.set_col(Color("5fd0a8"))
				b.ball(Vector3(0, 0.4, 0), Vector3(1.2, 0.95, 1.1), 26, 16, func(d: Vector3) -> float: return 1.0 + sin(d.x * 13.0 + sin(d.z * 9.0) * 2.0) * 0.05)
				for k in 5:
					b.set_col(Color("ffcf4c").lightened(r.randf() * 0.2))
					var p := Vector3(1.4 + r.randf() * 0.9, 0, (k - 2) * 0.42)
					var h := r.randf_range(0.9, 1.9)
					b.lathe(p, [Vector2(0.2, 0), Vector2(0.27, h), Vector2(0.3, h + 0.06), Vector2(0.2, h + 0.06), Vector2(0.15, h - 0.4)], 9)
			4:   # Seetang
				for k in 9:
					var a := k * 2.4
					var o := Vector3(cos(a), 0, sin(a)) * 0.5
					var h := r.randf_range(2.6, 5.0)
					b.set_col(Color("3fae62").lerp(Color("b5d65a"), r.randf() * 0.7), L)
					var rip: Array = []
					var wid: Array = []
					for q in 9:
						var t := q / 8.0
						rip.append(o + Vector3(sin(t * 5.0 + k) * 0.28, h * t, cos(t * 4.0 + k) * 0.28))
						wid.append(0.2 * sin(PI * clampf(0.12 + t * 0.86, 0, 1)))
					b.blatt(rip, wid, Vector3(cos(a + 1.0), 0, sin(a + 1.0)), 0.2)
			5:   # Riesenmuschel mit Perle
				for sg: float in [0.0, 1.0]:
					b.m = Transform3D(Basis(Vector3.RIGHT, -0.75 if sg > 0.0 else 0.12), Vector3(0, 0.25, 0.5))
					for k in 9:
						var a := lerpf(-1.25, 1.25, k / 8.0)
						b.set_col(Color("c9a0ff").lightened(0.15 if k % 2 == 0 else 0.0))
						b.ball(Vector3(sin(a) * 0.62, 0.05 + sg * 0.04, -cos(a) * 0.7), Vector3(0.2, 0.11, 0.62), 8, 5)
				b.m = Transform3D.IDENTITY
				b.set_col(Color("fff6ff"), N, 1.4)
				b.ball(Vector3(0, 0.55, -0.1), Vector3(0.26, 0.26, 0.26), 12, 8)
	)


## Versunkener Tempel von Velaria: Säulen und Bogen
static func ruine(v: int) -> ArrayMesh:
	return _hol("ruine%d" % v, func(b: StilMesh) -> void:
		var st := Color("d9e2cf")
		var saeule := func(o: Vector3, h: float, kap: bool) -> void:
			b.set_col(st.darkened(0.08))
			b.box(o + Vector3(0, 0.2, 0), Vector3(1.7, 0.5, 1.7), 0.08)
			b.set_col(st)
			var seg := 14
			for k in seg:
				var a0 := k * TAU / seg
				var a1 := (k + 1) * TAU / seg
				var am := (a0 + a1) * 0.5
				var f := func(a: float, rr: float, y: float) -> Vector3: return o + Vector3(cos(a) * rr, y, sin(a) * rr)
				b.quad_n(f.call(a0, 0.66, 0.4), f.call(am, 0.56, 0.4), f.call(am, 0.48, h), f.call(a0, 0.57, h), Vector3(cos(a0), 0, sin(a0)), Vector3(cos(am), 0, sin(am)), Vector3(cos(am), 0, sin(am)), Vector3(cos(a0), 0, sin(a0)))
				b.quad_n(f.call(am, 0.56, 0.4), f.call(a1, 0.66, 0.4), f.call(a1, 0.57, h), f.call(am, 0.48, h), Vector3(cos(am), 0, sin(am)), Vector3(cos(a1), 0, sin(a1)), Vector3(cos(a1), 0, sin(a1)), Vector3(cos(am), 0, sin(am)))
			b.ball(o + Vector3(0, h, 0), Vector3(0.58, 0.2, 0.58), 12, 5)
			if kap:
				b.lathe(o + Vector3(0, h, 0), [Vector2(0.55, 0), Vector2(0.95, 0.4), Vector2(0, 0.42)], 14)
				b.box(o + Vector3(0, h + 0.55, 0), Vector3(1.9, 0.35, 1.9), 0.06, true)
		if v == 0:
			saeule.call(Vector3.ZERO, 5.0, true)
		elif v == 1:
			saeule.call(Vector3.ZERO, 2.6, false)
			b.m = Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5 - 0.08) * Basis(Vector3.UP, 0.3), Vector3(4.6, 0.6, 1.0))
			saeule.call(Vector3.ZERO, 3.0, false)
			b.m = Transform3D.IDENTITY
		else:      # Torbogen, 20 m breit: die Strecke führt hindurch
			for sx: float in [-1.0, 1.0]:
				for z: float in [-1.6, 1.6]:
					saeule.call(Vector3(sx * 10.6, 0, z), 6.4, true)
			b.set_col(st)
			var seg2 := 14
			for k in seg2:
				var a := PI * (k + 0.5) / seg2
				var lt := Vector2(3.4 * cos(a), 10.6 * sin(a))    # Tangente der Ellipse
				b.m = Transform3D(Basis(Vector3(0, 0, 1), atan2(-lt.x, lt.y)), Vector3(cos(a) * 10.6, 7.1 + sin(a) * 3.4, 0))
				b.set_col(st.darkened(0.06 if k % 2 == 0 else 0.0))
				b.box(Vector3.ZERO, Vector3(lt.length() * PI / seg2 * 1.06, 1.3, 4.6), 0.12, true)
			b.m = Transform3D.IDENTITY
			for k in 9:
				b.set_col(Color("5fae6a"), L)
				var a := PI * (k + 0.5) / 9
				b.ball(Vector3(cos(a) * 10.4, 7.5 + sin(a) * 3.7, -2.2), Vector3(0.9, 0.5, 0.5), 8, 5)
	)


# ---------- Tiere und Figuren (Bewegung: leben.gdshader) ----------
static func moewe() -> ArrayMesh:
	return _hol("moewe", func(b: StilMesh) -> void:
		b.set_col(Color("ffffff"))
		b.ball(Vector3.ZERO, Vector3(0.5, 0.19, 0.19), 10, 8)
		b.ball(Vector3(0.48, 0.1, 0), Vector3(0.17, 0.15, 0.14), 8, 6)
		b.set_col(Color("ffa62b"))
		b.tube(Vector3(0.6, 0.08, 0), Vector3(0.82, 0.04, 0), 0.045, 0.0, 6)
		for sg: float in [-1.0, 1.0]:
			var pt := [[0.12, 0.26, 0.0], [0.14, 0.24, 0.5], [0.02, 0.2, 1.0], [-0.22, 0.06, 1.55]]
			for q in 3:
				b.set_col(Color("dfe8f2") if q < 2 else Color("3f4660"))
				var a: Array = pt[q]
				var c: Array = pt[q + 1]
				b.quad(Vector3(a[0] + a[1], 0.03, sg * a[2]), Vector3(c[0] + c[1], 0.03, sg * c[2]), Vector3(c[0] - c[1], 0.03, sg * c[2]), Vector3(a[0] - a[1], 0.03, sg * a[2]), Vector3.UP)
		b.set_col(Color("dfe8f2"))
		b.quad(Vector3(-0.4, 0.02, -0.07), Vector3(-0.4, 0.02, 0.07), Vector3(-0.78, 0.02, 0.2), Vector3(-0.78, 0.02, -0.2), Vector3.UP)
	)


static func fisch(v: int) -> ArrayMesh:
	return _hol("fisch%d" % v, func(b: StilMesh) -> void:
		b.set_col(Color.WHITE, A)
		var hh: float = [0.3, 0.42][v]
		b.ball(Vector3.ZERO, Vector3(0.55, hh, 0.14), 12, 8)
		b.set_col(Color("fffaf0"))
		b.ball(Vector3(0.12, 0, 0), Vector3(0.09, hh * 1.0, 0.15), 8, 6)
		b.set_col(Color("20304a"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.36, 0.06, sg * 0.1), Vector3(0.05, 0.05, 0.04), 6, 4)
		b.set_col(Color.WHITE, A)
		var nn := Vector3(0, 0, 1)
		b.tri(Vector3(-0.45, 0, 0), Vector3(-0.9, 0.3, 0), Vector3(-0.76, 0, 0), nn, nn, nn)
		b.tri(Vector3(-0.45, 0, 0), Vector3(-0.9, -0.3, 0), Vector3(-0.76, 0, 0), nn, nn, nn)
		b.tri(Vector3(0.15, hh * 0.9, 0), Vector3(-0.35, hh * 1.35, 0), Vector3(-0.3, hh * 0.6, 0), nn, nn, nn)
	)


static func krabbe() -> ArrayMesh:
	return _hol("krabbe", func(b: StilMesh) -> void:
		b.set_col(Color("f4503c"))
		b.ball(Vector3(0, 0.3, 0), Vector3(0.36, 0.2, 0.46), 12, 8)
		for sg: float in [-1.0, 1.0]:
			for k in 3:
				var x := -0.2 + k * 0.17
				b.tube(Vector3(x, 0.28, sg * 0.36), Vector3(x * 1.3, 0.42, sg * 0.66), 0.045, 0.04, 5)
				b.tube(Vector3(x * 1.3, 0.42, sg * 0.66), Vector3(x * 1.5, 0.0, sg * 0.86), 0.04, 0.015, 5)
			b.tube(Vector3(0.25, 0.32, sg * 0.32), Vector3(0.55, 0.42, sg * 0.5), 0.05, 0.06, 6)
			b.ball(Vector3(0.68, 0.48, sg * 0.46), Vector3(0.17, 0.13, 0.12), 8, 6)
			b.ball(Vector3(0.84, 0.56, sg * 0.4), Vector3(0.11, 0.05, 0.05), 6, 5)
			b.tube(Vector3(0.24, 0.42, sg * 0.14), Vector3(0.27, 0.62, sg * 0.15), 0.025, 0.025, 5)
		b.set_col(Color("ffffff"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.28, 0.66, sg * 0.15), Vector3(0.075, 0.08, 0.075), 7, 5)
		b.set_col(Color("1c2233"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.34, 0.67, sg * 0.15), Vector3(0.035, 0.045, 0.035), 6, 4)
	)


static func delfin() -> ArrayMesh:
	return _hol("delfin", func(b: StilMesh) -> void:
		var ob := Color("4f8fc9")
		b.set_col(ob, LK)
		b.ball(Vector3.ZERO, Vector3(1.35, 0.4, 0.36), 14, 12)
		b.ball(Vector3(-1.0, -0.02, 0), Vector3(0.9, 0.2, 0.16), 10, 8)
		b.ball(Vector3(1.35, -0.06, 0), Vector3(0.35, 0.1, 0.11), 8, 6)
		b.set_col(Color("eaf6ff"), LK)
		b.ball(Vector3(0.1, -0.1, 0), Vector3(1.15, 0.33, 0.3), 12, 10)
		b.set_col(Color("1c2a44"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.98, 0.07, sg * 0.24), Vector3(0.05, 0.05, 0.04), 6, 4)
		b.set_col(ob, LK)
		var nz := Vector3(0, 0, 1)
		b.tri(Vector3(0.15, 0.35, 0), Vector3(-0.45, 0.85, 0), Vector3(-0.35, 0.33, 0), nz, nz, nz)
		for sg: float in [-1.0, 1.0]:
			b.tri(Vector3(0.6, -0.15, sg * 0.28), Vector3(0.05, -0.4, sg * 0.85), Vector3(0.2, -0.15, sg * 0.3), Vector3.UP, Vector3.UP, Vector3.UP)
			b.tri(Vector3(-1.65, 0, 0), Vector3(-2.2, 0.03, sg * 0.6), Vector3(-1.95, 0, 0), Vector3.UP, Vector3.UP, Vector3.UP)
	)


static func qualle() -> ArrayMesh:
	return _hol("qualle", func(b: StilMesh) -> void:
		b.set_col(Color.WHITE, StilMesh.NEON_AKZENT, 0.7)
		b.lathe(Vector3.ZERO, [Vector2(0.55, 0), Vector2(0.62, 0.15), Vector2(0.52, 0.45), Vector2(0.28, 0.62), Vector2(0, 0.68)], 14)
		for k in 8:
			var a := k * TAU / 8
			b.tube(Vector3(cos(a) * 0.4, 0, sin(a) * 0.4), Vector3(cos(a) * 0.3, -1.4, sin(a) * 0.3), 0.04, 0.012, 4, false)
	)


## Zuschauer: rundliche Comic-Figur. UV.y = 1 an den Armen (winken)
static func figur(v: int) -> ArrayMesh:
	return _hol("figur%d" % v, func(b: StilMesh) -> void:
		var haut: Color = [Color("f2c09a"), Color("a86b48"), Color("e0a578"), Color("7a4a34")][v]
		var haar: Color = [Color("5a3522"), Color("22202e"), Color("f0b64a"), Color("2a2230")][v]
		b.set_col(Color("3f4a78") if v % 2 == 0 else Color("f0e2cc"))
		for sg: float in [-1.0, 1.0]:
			b.tube(Vector3(sg * 0.12, 0.05, 0), Vector3(sg * 0.12, 0.65, 0), 0.09, 0.12, 8)
			b.ball(Vector3(sg * 0.12, 0.05, -0.05), Vector3(0.1, 0.07, 0.17), 7, 5)
		b.set_col(Color.WHITE, A)
		b.lathe(Vector3(0, 0.6, 0), [Vector2(0.2, 0), Vector2(0.27, 0.1), Vector2(0.27, 0.42), Vector2(0.18, 0.62), Vector2(0.0, 0.66)], 12)
		b.set_col(haut)
		b.ball(Vector3(0, 1.47, 0), Vector3(0.24, 0.26, 0.23), 12, 9)
		b.set_col(haar)
		b.ball(Vector3(0, 1.56, 0.05), Vector3(0.27, 0.23, 0.25), 11, 7)
		if v == 2:
			b.set_col(Color("f7d58a"))
			b.lathe(Vector3(0, 1.62, 0), [Vector2(0.46, 0), Vector2(0.26, 0.04), Vector2(0.24, 0.22), Vector2(0, 0.25)], 14)
		elif v == 1:
			b.set_col(Color.WHITE, A)
			b.ball(Vector3(0, 1.62, 0.0), Vector3(0.275, 0.2, 0.265), 11, 7)
			b.box(Vector3(0, 1.6, -0.3), Vector3(0.32, 0.04, 0.26), 0.02, true)
		b.set_col(Color("22202e"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(sg * 0.09, 1.47, -0.215), Vector3(0.03, 0.045, 0.02), 6, 4)
		for sg: float in [-1.0, 1.0]:
			var i0 := b.v.size()
			b.set_col(Color.WHITE, A)
			b.tube(Vector3(sg * 0.24, 1.1, 0), Vector3(sg * 0.44, 1.38, -0.05), 0.085, 0.07, 7)
			b.set_col(haut)
			b.tube(Vector3(sg * 0.44, 1.38, -0.05), Vector3(sg * 0.42, 1.78, -0.05), 0.065, 0.055, 7)
			b.ball(Vector3(sg * 0.42, 1.84, -0.05), Vector3(0.08, 0.09, 0.08), 7, 5)
			for i in range(i0, b.v.size()):
				b.uv[i] = Vector2(0, clampf((b.v[i].y - 1.1) / 0.7, 0.0, 1.0))
			if v == 3 and sg > 0:   # Fähnchen
				b.set_col(Color("fff4e2"))
				b.tube(Vector3(0.42, 1.8, -0.05), Vector3(0.42, 2.5, -0.05), 0.02, 0.02, 4)
				_fahne(b, Vector3(0.42, 2.5, -0.05), 0.55, 0.36)
				for i in range(i0, b.v.size()):
					if b.v[i].y > 1.85:
						b.uv[i] = Vector2(0, 1)
						b.uv2[i] = Vector2(A if b.uv2[i].x > 3.0 else 0.0, 0)
	)
