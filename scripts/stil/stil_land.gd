class_name StilLand
extends RefCounted
## Bauteile der Autobahn-Landschaft "Velarisches Hügelland" (ab 22.12.): Feldfrüchte, Bäume, Höfe, Windräder,
## Eisenbahn, Baustelle, Rastplatz, Verkehr und Tiere. Alles prozedural mit StilMesh.
## Tiere und Fahrzeuge schauen nach +X, Häuser haben die Vorderseite bei z = 0 (nach -z).
## Bewegung: shaders/stil/leben_land.gdshader (UV.y = Kopf, UV.x = Beine).

const W := StilMesh.WAND
const L := StilMesh.LAUB
const A := StilMesh.AKZENT
const N := StilMesh.NEON
const NA := StilMesh.NEON_AKZENT
const S := StilMesh.STOFF
const LK := StilMesh.LACK
const G := StilMesh.GLAS

const ROT := Color("d9483b")
const CREME := Color("fff6e6")
const ORANGE := Color("ff8a2b")
const BLAU := Color("1f6fc4")
const HOLZ := Color("b27a4a")
const REIFEN := Color("2c2f42")


static func _hol(key: String, f: Callable) -> ArrayMesh:
	return StilNatur._hol("land_" + key, f)


static func _rng(s: int) -> RandomNumberGenerator:
	return StilNatur._rng(s)


static func _kopf(b: StilMesh, ab: int) -> void:
	for i in range(ab, b.v.size()):
		b.uv[i] = Vector2(0, 1)


static func _bein(b: StilMesh, ab: int, sg: float) -> void:
	for i in range(ab, b.v.size()):
		b.uv[i] = Vector2(sg, 0)


# =====================================================================
#                              PFLANZEN
# =====================================================================
static func sonnenblume(v: int) -> ArrayMesh:
	return _hol("sonne%d" % v, func(b: StilMesh) -> void:
		var h: float = [1.75, 1.5, 2.0][v]
		b.set_col(Color("5f9a35"), L)
		b.blatt([Vector3(0, 0, 0), Vector3(0.05, h * 0.5, 0), Vector3(0, h, 0)], [0.045, 0.04, 0.035], Vector3(1, 0, 0), 0.0)
		for k in 3:
			var a := k * 2.2 + v
			var d := Vector3(cos(a), 0, sin(a))
			var o := Vector3(0, h * (0.3 + k * 0.2), 0)
			b.set_col(Color("6fb03c").lightened(k * 0.06), L)
			b.blatt([o, o + d * 0.3 + Vector3(0, 0.1, 0), o + d * 0.6 - Vector3(0, 0.08, 0)], [0.05, 0.2, 0.01], Vector3(-d.z, 0, d.x), 0.2)
		# Blüte schaut leicht nach oben zur Sonne
		var c := Vector3(0, h + 0.05, -0.08)
		var bas := Basis(Vector3.RIGHT, -0.95)
		for k in 13:
			var a := k * TAU / 13.0
			var r0 := bas * Vector3(cos(a - 0.2) * 0.17, 0, sin(a - 0.2) * 0.17)
			var r1 := bas * Vector3(cos(a + 0.2) * 0.17, 0, sin(a + 0.2) * 0.17)
			var r2 := bas * Vector3(cos(a) * 0.45, 0.05, sin(a) * 0.45)
			b.set_col(Color("ffc928") if k % 2 == 0 else Color("ffb01f"), L)
			var nn := bas * Vector3.UP
			b.tri(c + r0, c + r1, c + r2, nn, nn, nn, Vector2(0, 1), Vector2(0, 1), Vector2(0, 1))
		b.set_col(Color("6b4022"))
		b.m = Transform3D(bas, c)
		b.ball(Vector3.ZERO, Vector3(0.19, 0.07, 0.19), 9, 4)
		b.m = Transform3D.IDENTITY
	)


## 0 Lavendel, 1 Weizen, 2 Raps, 3 Mais, 4 Tulpen (Akzentfarbe je Kopie), 5 Wiesenblumen, 6 Grasbüschel, 7 Schilf
static func halm(v: int) -> ArrayMesh:
	return _hol("halm%d" % v, func(b: StilMesh) -> void:
		var r := _rng(300 + v)
		match v:
			0:
				b.set_col(Color("7f9a6a"), L)
				b.ball(Vector3(0, 0.12, 0), Vector3(0.42, 0.28, 0.42), 7, 4)
				for k in 17:
					var a := k * 2.4
					var q := sqrt(k / 17.0)
					var d := Vector3(cos(a) * q, 0, sin(a) * q)
					var o := d * 0.32 + Vector3(0, 0.25, 0)
					var e := d * 0.62 + Vector3(0, 0.78 - q * 0.18, 0)
					b.set_col(Color("8d5fd3").lerp(Color("b98af0"), r.randf()), L)
					b.blatt([o, o.lerp(e, 0.55), e], [0.02, 0.075, 0.012], Vector3(-sin(a), 0, cos(a)), 0.5)
			1:
				for k in 15:
					var a := k * 2.4
					var q := sqrt(k / 15.0) * 0.45
					var o := Vector3(cos(a) * q, 0, sin(a) * q)
					var h := r.randf_range(0.8, 1.05)
					var nei := Vector3(r.randf_range(-0.1, 0.22), 0, r.randf_range(-0.1, 0.1))
					var sd := Vector3(cos(a * 1.7), 0, sin(a * 1.7))
					b.set_col(Color("d9a441"), L)
					b.blatt([o, o + nei * 0.5 + Vector3(0, h * 0.65, 0)], [0.022, 0.018], sd, 0.0)
					b.set_col(Color("f3c65a").lightened(r.randf() * 0.15), L)
					b.blatt([o + nei * 0.5 + Vector3(0, h * 0.62, 0), o + nei * 0.8 + Vector3(0, h * 0.82, 0), o + nei * 1.3 + Vector3(0, h, 0)], [0.03, 0.065, 0.008], sd, 0.3)
			2:
				b.set_col(Color("6fae3f"), L)
				b.ball(Vector3(0, 0.35, 0), Vector3(0.42, 0.45, 0.42), 7, 5)
				for k in 13:
					var a := k * 2.4
					var q := sqrt(k / 13.0) * 0.46
					b.set_col(Color("ffd91f").lerp(Color("ffe75a"), r.randf()), L)
					b.ball(Vector3(cos(a) * q, r.randf_range(0.78, 1.0) - q * 0.3, sin(a) * q), Vector3(0.12, 0.13, 0.12), 5, 3)
			3:
				b.set_col(Color("7fae3a"), L)
				b.blatt([Vector3.ZERO, Vector3(0, 1.1, 0), Vector3(0, 2.1, 0)], [0.05, 0.045, 0.02], Vector3.RIGHT, 0.0)
				for k in 7:
					var a := k * PI * 0.95 + 0.4
					var d := Vector3(cos(a), 0, sin(a))
					var o := Vector3(0, 0.25 + k * 0.24, 0)
					b.set_col(Color("5fa336").lerp(Color("8cc94a"), r.randf()), L)
					b.blatt([o, o + d * 0.35 + Vector3(0, 0.32, 0), o + d * 0.72 + Vector3(0, 0.22, 0), o + d * 0.95 - Vector3(0, 0.08, 0)], [0.05, 0.085, 0.06, 0.005], Vector3(-d.z, 0, d.x), 0.3)
				b.set_col(Color("ffd257"))
				b.ball(Vector3(0.1, 1.05, 0.03), Vector3(0.075, 0.2, 0.075), 6, 5)
			4:
				for k in 5:
					var a := k * 2.4
					var q := 0.12 + 0.09 * k
					var o := Vector3(cos(a) * q, 0, sin(a) * q)
					var h := 0.42 + 0.05 * (k % 3)
					b.set_col(Color("5fae4a"), L)
					b.blatt([o, o + Vector3(0, h, 0)], [0.02, 0.018], Vector3.RIGHT, 0.0)
					b.blatt([o, o + Vector3(cos(a) * 0.14, 0.22, sin(a) * 0.14), o + Vector3(cos(a) * 0.2, 0.34, sin(a) * 0.2)], [0.03, 0.05, 0.005], Vector3(-sin(a), 0, cos(a)), 0.4)
					b.set_col(Color.WHITE, A)
					b.lathe(o + Vector3(0, h - 0.02, 0), [Vector2(0.03, 0), Vector2(0.095, 0.07), Vector2(0.075, 0.2), Vector2(0.04, 0.22)], 6)
			5:
				for k in 9:
					var a := k * 2.4
					var q := sqrt(k / 9.0) * 0.6
					var o := Vector3(cos(a) * q, 0, sin(a) * q)
					var h := r.randf_range(0.25, 0.5)
					b.set_col(Color("5fa63c"), L)
					b.blatt([o, o + Vector3(0.03, h, 0)], [0.018, 0.012], Vector3.RIGHT, 0.0)
					var f: Color = [Color("ff5747"), Color("fffdf5"), Color("5b8ff0"), Color("ffd23c"), Color("f07ac0")][k % 5]
					b.set_col(f, L)
					var c := o + Vector3(0.03, h, 0)
					for p in 5:
						var w0 := p * TAU / 5.0
						b.tri(c, c + Vector3(cos(w0 - 0.5) * 0.1, 0.03, sin(w0 - 0.5) * 0.1), c + Vector3(cos(w0 + 0.5) * 0.1, 0.03, sin(w0 + 0.5) * 0.1), Vector3.UP, Vector3.UP, Vector3.UP, Vector2(0, 1), Vector2(0, 1), Vector2(0, 1))
			6:
				for k in 11:
					var a := k * 2.4
					var q := sqrt(k / 11.0) * 0.3
					var d := Vector3(cos(a), 0, sin(a))
					var h := r.randf_range(0.28, 0.6)
					b.set_col(Color("5fae38").lerp(Color("a4d653"), r.randf()), L)
					b.blatt([d * q, d * (q + 0.08) + Vector3(0, h * 0.6, 0), d * (q + 0.26) + Vector3(0, h, 0)], [0.045, 0.035, 0.004], Vector3(-d.z, 0, d.x), 0.2)
			7:
				for k in 13:
					var a := k * 2.4
					var q := sqrt(k / 13.0) * 0.6
					var d := Vector3(cos(a), 0, sin(a))
					var h := r.randf_range(1.2, 2.2)
					b.set_col(Color("6fa544").lerp(Color("b9c65c"), r.randf()), L)
					b.blatt([d * q, d * (q + 0.08) + Vector3(0, h * 0.6, 0), d * (q + 0.3) + Vector3(0, h, 0)], [0.05, 0.04, 0.004], Vector3(-d.z, 0, d.x), 0.2)
					if k % 3 == 0:
						b.set_col(Color("8a5530"))
						b.tube(d * q + Vector3(0, h * 0.8, 0), d * q + Vector3(0, h * 0.8 + 0.32, 0), 0.05, 0.05, 6)
	)


## Rebzeile, 4 m entlang x
static func reben() -> ArrayMesh:
	return _hol("reben", func(b: StilMesh) -> void:
		var r := _rng(9)
		b.set_col(HOLZ)
		b.tube(Vector3(-1.9, -0.2, 0), Vector3(-1.9, 1.7, 0), 0.05, 0.045, 5)
		for k in 7:
			b.set_col(Color("5f9e3a").lerp(Color("93c94c"), r.randf()), L)
			b.ball(Vector3(-1.8 + k * 0.6, 1.05 + r.randf() * 0.2, r.randf_range(-0.08, 0.08)), Vector3(0.42, 0.45, 0.3), 7, 5)
			b.set_col(Color("7a3f9e"))
			b.ball(Vector3(-1.8 + k * 0.6, 0.62, 0.22 * (1 if k % 2 == 0 else -1)), Vector3(0.09, 0.15, 0.09), 5, 4)
	)


## 0-2 Laubbäume, 3 Apfelbaum, 4 Pappel, 5 Tanne, 6 Birke, 7 Kirschblüte
static func baum(v: int) -> ArrayMesh:
	return _hol("baum%d" % v, func(b: StilMesh) -> void:
		var r := _rng(410 + v)
		var nz := FastNoiseLite.new()
		nz.seed = 40 + v
		nz.frequency = 1.7
		var beule := func(k: float) -> Callable:
			return func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 1.6 + Vector3(k * 3.0, 0, 0)) * 0.42
		if v == 4:
			b.set_col(Color("8a6a4c"))
			b.tube(Vector3(0, -0.6, 0), Vector3(0, 2.4, 0), 0.26, 0.2, 7)
			for k in 6:
				var t := k / 5.0
				var rr := 1.35 * sin(PI * (0.2 + t * 0.68))
				b.set_col(Color("4f9a3c").lerp(Color("8ccb52"), t * 0.6 + r.randf() * 0.2), L)
				b.ball(Vector3(r.randf_range(-0.12, 0.12), 2.3 + t * 8.4, r.randf_range(-0.12, 0.12)), Vector3(rr, 1.75, rr), 11, 8, beule.call(k))
			return
		if v == 5:
			b.set_col(Color("7a553a"))
			b.tube(Vector3(0, -0.6, 0), Vector3(0, 1.8, 0), 0.32, 0.24, 7)
			for k in 5:
				var y := 1.2 + k * 1.75
				var rr := 2.5 - k * 0.45
				var seg := 13
				for q in seg:
					var a0 := q * TAU / seg
					var a1 := (q + 1) * TAU / seg
					var z0 := rr * (1.0 if q % 2 == 0 else 0.8)
					var z1 := rr * (1.0 if (q + 1) % 2 == 0 and q + 1 < seg else 0.8)
					var e0 := Vector3(cos(a0) * z0, y - (0.35 if q % 2 == 0 else 0.0), sin(a0) * z0)
					var e1 := Vector3(cos(a1) * z1, y - (0.35 if (q + 1) % 2 == 0 and q + 1 < seg else 0.0), sin(a1) * z1)
					var top := Vector3(0, y + 2.7, 0)
					b.set_col(Color("2f8a5a").lerp(Color("5cb56a"), k * 0.14 + r.randf() * 0.12), L)
					b.tri(e0, e1, top, Vector3(cos(a0), 0.7, sin(a0)).normalized(), Vector3(cos(a1), 0.7, sin(a1)).normalized(), Vector3.UP, Vector2(0, 0.3), Vector2(0, 0.3), Vector2(0, 0.5))
			return
		var h: float = [3.0, 2.6, 3.6, 1.7, 0, 0, 3.6, 2.0][v]
		var st := Color("8a5f42") if v != 6 else Color("f6f1e6")
		b.set_col(st)
		b.tube(Vector3(0, -0.7, 0), Vector3(0.12, h * 0.55, 0.05), 0.42 if v < 3 else 0.24, 0.3 if v < 3 else 0.18, 9)
		b.tube(Vector3(0.12, h * 0.5, 0.05), Vector3(0, h * 1.25, 0), 0.3 if v < 3 else 0.18, 0.12, 8)
		for k in 3:
			var a := k * 2.1 + v
			b.tube(Vector3(0.08, h * 0.75, 0), Vector3(cos(a) * 1.1, h * 1.2, sin(a) * 1.1), 0.15, 0.07, 6)
		if v == 6:
			b.set_col(Color("3f3a44"))
			for k in 6:
				b.box(Vector3(0.1, 0.4 + k * 0.5, -0.2 if k % 2 == 0 else 0.2), Vector3(0.2, 0.07, 0.06))
		var g0: Color = [Color("4c9c39"), Color("6db23f"), Color("3f8f4c"), Color("5cab42"), Color.WHITE, Color.WHITE, Color("8cc454"), Color("ff9fc6")][v]
		var g1: Color = [Color("8fce4e"), Color("b3dc58"), Color("7cc65e"), Color("9bd552"), Color.WHITE, Color.WHITE, Color("c8e36c"), Color("ffd9e8")][v]
		var R: float = [1.0, 0.85, 1.15, 0.62, 0, 0, 0.72, 0.8][v]
		var nk := 9
		for k in nk:
			var a := k * 2.4
			var q := sqrt((k + 0.3) / nk)
			var y := h + 1.9 * R * (1.25 - q * 1.15) + (0.8 * R if k == 0 else 0.0)
			var p := Vector3(cos(a) * q * 2.1 * R, y, sin(a) * q * 2.1 * R)
			var br := R * r.randf_range(1.15, 1.5)
			b.set_col(g0.lerp(g1, clampf((y - h) / (2.6 * R), 0.0, 1.0) * 0.8 + r.randf() * 0.15), L)
			b.ball(p, Vector3(br, br * 0.88, br), 12, 8, beule.call(k))
		if v == 3 or v == 7:
			for k in 26:
				var a := k * 2.4
				var e := r.randf_range(-0.4, 1.1)
				b.set_col(Color("f0402f") if v == 3 else Color("ffffff"), LK if v == 3 else L)
				b.ball(Vector3(cos(a) * cos(e) * 2.15 * R, h + 1.0 * R + sin(e) * 1.9 * R, sin(a) * cos(e) * 2.15 * R), Vector3(0.13, 0.13, 0.13), 6, 4)
	)


## Heuballen (liegend, rund), Achse entlang z
static func heu(v: int) -> ArrayMesh:
	return _hol("heu%d" % v, func(b: StilMesh) -> void:
		var eins := func(o: Vector3) -> void:
			for k in 16:
				var a0 := k * TAU / 16
				var a1 := (k + 1) * TAU / 16
				b.set_col(Color("e9bd58") if k % 2 == 0 else Color("d9a945"))
				var e0 := Vector3(cos(a0), sin(a0), 0)
				var e1 := Vector3(cos(a1), sin(a1), 0)
				b.quad_n(o + e0 * 0.8 + Vector3(0, 0, -0.65), o + e1 * 0.8 + Vector3(0, 0, -0.65), o + e1 * 0.8 + Vector3(0, 0, 0.65), o + e0 * 0.8 + Vector3(0, 0, 0.65), e0, e1, e1, e0)
				for z: float in [-0.65, 0.65]:
					for q in 3:
						b.set_col(Color("f6d27a") if (q + k / 4) % 2 == 0 else Color("e3b454"))
						var r0 := 0.8 - q * 0.27
						var r1 := 0.8 - (q + 1) * 0.27
						b.quad(o + e0 * r0 + Vector3(0, 0, z), o + e1 * r0 + Vector3(0, 0, z), o + e1 * maxf(r1, 0) + Vector3(0, 0, z), o + e0 * maxf(r1, 0) + Vector3(0, 0, z), Vector3(0, 0, signf(z)))
		if v == 0:
			eins.call(Vector3(0, 0.76, 0))
		else:
			for q: Vector3 in [Vector3(-1.6, 0.76, 0), Vector3(0, 0.76, 0), Vector3(1.6, 0.76, 0), Vector3(-0.8, 2.13, 0), Vector3(0.8, 2.13, 0), Vector3(0, 3.5, 0)]:
				eins.call(q)
	)


static func zaun() -> ArrayMesh:      # Koppelzaun, 3 m entlang x
	return _hol("zaun", func(b: StilMesh) -> void:
		b.set_col(CREME)
		b.box(Vector3(-1.5, 0.45, 0), Vector3(0.16, 1.5, 0.16), 0.03, true)
		for y: float in [0.45, 0.9]:
			b.box(Vector3(0, y, 0), Vector3(3.0, 0.14, 0.07), 0.02, true)
	)


# =====================================================================
#                          HÖFE UND DÖRFER
# =====================================================================
const HAUS_N := 5
## Landhaus: Fachwerk oder verputzt, steiles Ziegeldach
static func haus(v: int) -> Dictionary:
	var w: float = [9.0, 11.0, 8.0, 12.0, 10.0][v]
	var d: float = [8.0, 8.5, 7.5, 9.0, 8.0][v]
	var h: float = [5.6, 3.4, 6.0, 5.6, 3.4][v]
	var m := _hol("haus%d" % v, func(b: StilMesh) -> void:
		var r := _rng(500 + v)
		b.set_col(Color.WHITE, W)
		b.box(Vector3(0, (h - 5.0) * 0.5, d * 0.5), Vector3(w, h + 5.0, d), 0.1)
		b.set_col(Color("c9ab8c"))
		b.box(Vector3(0, -2.2, d * 0.5), Vector3(w + 0.2, 5.6, d + 0.2), 0.08)
		var fw := v in [0, 2, 3]
		if fw:      # Fachwerkbalken
			b.set_col(Color("8a4f36"))
			for z: float in [-0.03, d + 0.03]:
				for y: float in [3.0, h - 0.12]:
					b.box(Vector3(0, y, z), Vector3(w, 0.22, 0.1), 0.02, true)
				for k in 6:
					b.box(Vector3(-w * 0.5 + 0.12 + k * (w - 0.24) / 5.0, 3.0 + (h - 3.0) * 0.5, z), Vector3(0.2, h - 3.0, 0.1), 0.02)
				for sx: float in [-1.0, 1.0]:
					b.tube(Vector3(sx * (w * 0.5 - 0.2), 3.1, z), Vector3(sx * (w * 0.5 - (w - 0.24) / 5.0), h - 0.2, z), 0.09, 0.09, 4)
		StilHaus.tuer(b, -w * 0.18, 1.3, 2.2)
		var nf := int(w / 2.6)
		for k in nf:
			var x := -w * 0.5 + w * (k + 0.5) / nf
			if absf(x + w * 0.18) > 1.4:
				StilHaus.fenster(b, x, 1.0, 1.15, 1.25, r, 1, true)
			if h > 5.0:
				StilHaus.fenster(b, x, 3.6, 1.05, 1.2, r, 0 if fw else 1, k % 2 == 0)
		b.m = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, d))
		for k in nf:
			var x := -w * 0.5 + w * (k + 0.5) / nf
			StilHaus.fenster(b, x, 1.0, 1.15, 1.25, r, 1, false)
			if h > 5.0:
				StilHaus.fenster(b, x, 3.6, 1.05, 1.2, r, 0, false)
		b.m = Transform3D.IDENTITY
		StilHaus.ziegeldach(b, w, h, d, d * 0.52, r)
		StilHaus.kamin(b, w * 0.27, h + d * 0.2, d * 0.7)
		for sx: float in [-1.0, 1.0]:      # Giebelfenster
			b.set_col(CREME)
			b.box(Vector3(sx * (w * 0.5 + 0.02), h + d * 0.16, d * 0.5), Vector3(0.12, 1.25, 1.15), 0.03, true)
			b.set_col(Color.WHITE, G, 0.4)
			var xx := sx * (w * 0.5 + 0.1)
			b.quad(Vector3(xx, h + d * 0.16 - 0.5, d * 0.5 - 0.45), Vector3(xx, h + d * 0.16 - 0.5, d * 0.5 + 0.45), Vector3(xx, h + d * 0.16 + 0.5, d * 0.5 + 0.45), Vector3(xx, h + d * 0.16 + 0.5, d * 0.5 - 0.45), Vector3(sx, 0, 0))
	)
	return {"mesh": m, "w": w, "d": d, "h": h}


## Große rote Scheune mit Mansarddach, weißen Kanten, Tor und Heuboden
static func scheune() -> ArrayMesh:
	return _hol("scheune", func(b: StilMesh) -> void:
		var w := 11.0
		var d := 17.0
		var prof: Array[Vector2] = [Vector2(-5.5, 5.0), Vector2(-4.1, 8.2), Vector2(0, 10.2), Vector2(4.1, 8.2), Vector2(5.5, 5.0)]
		b.set_col(ROT)
		b.box(Vector3(0, 0.5, d * 0.5), Vector3(w, 9.0, d), 0.06)
		for z: float in [0.0, d]:
			var nn := Vector3(0, 0, -1.0 if z == 0.0 else 1.0)
			b.set_col(ROT)
			for k in 4:
				b.tri(Vector3(0, 5.0, z), Vector3(prof[k].x, prof[k].y, z), Vector3(prof[k + 1].x, prof[k + 1].y, z), nn, nn, nn)
			b.set_col(CREME)
			for k in 4:
				b.tube(Vector3(prof[k].x, prof[k].y, z + nn.z * 0.05), Vector3(prof[k + 1].x, prof[k + 1].y, z + nn.z * 0.05), 0.16, 0.16, 5)
			for sx: float in [-1.0, 1.0]:
				b.box(Vector3(sx * 5.4, 2.4, z), Vector3(0.35, 5.4, 0.3), 0.04)
			# Bretterfugen
			b.nur_fein = true
			b.set_col(ROT.darkened(0.18))
			for k in 21:
				b.box(Vector3(-5.0 + k * 0.5, 2.5, z + nn.z * 0.02), Vector3(0.05, 5.0, 0.04))
			b.nur_fein = false
			# Tor mit Kreuz
			b.set_col(ROT.darkened(0.1))
			b.box(Vector3(0, 1.9, z + nn.z * 0.06), Vector3(4.6, 3.8, 0.12), 0.02)
			b.set_col(CREME)
			for sx: float in [-1.0, 1.0]:
				var x0 := sx * 1.15
				b.box(Vector3(x0, 3.75, z + nn.z * 0.14), Vector3(2.3, 0.24, 0.1))
				b.box(Vector3(x0, 0.15, z + nn.z * 0.14), Vector3(2.3, 0.24, 0.1))
				for ex: float in [-1.08, 1.08]:
					b.box(Vector3(x0 + ex, 1.9, z + nn.z * 0.14), Vector3(0.2, 3.7, 0.1))
				b.tube(Vector3(x0 - 1.0, 0.25, z + nn.z * 0.14), Vector3(x0 + 1.0, 3.6, z + nn.z * 0.14), 0.09, 0.09, 4)
				b.tube(Vector3(x0 + 1.0, 0.25, z + nn.z * 0.14), Vector3(x0 - 1.0, 3.6, z + nn.z * 0.14), 0.09, 0.09, 4)
			b.box(Vector3(0, 6.7, z + nn.z * 0.06), Vector3(2.0, 2.0, 0.12), 0.03)
			b.set_col(Color("5a2f28"))
			b.box(Vector3(0, 6.7, z + nn.z * 0.1), Vector3(1.6, 1.6, 0.12))
			b.set_col(Color("f0c45c"))
			b.ball(Vector3(0, 6.2, z + nn.z * 0.15), Vector3(0.75, 0.35, 0.25), 9, 5)
		for k in 4:      # Dach
			var a := prof[k]
			var c := prof[k + 1]
			if k == 0: a += Vector2(-0.45, -0.9)
			if k == 3: c += Vector2(0.45, -0.9)
			var t := (c - a).normalized()
			var nn := Vector3(-t.y, t.x, 0)
			var ns := 17
			for q in ns:
				b.set_col(Color("7b8794") if q % 2 == 0 else Color("8b98a5"))
				var z0 := -0.7 + (d + 1.4) * q / ns
				var z1 := -0.7 + (d + 1.4) * (q + 1) / ns
				b.quad(Vector3(a.x, a.y, z0) + nn * 0.2, Vector3(c.x, c.y, z0) + nn * 0.2, Vector3(c.x, c.y, z1) + nn * 0.2, Vector3(a.x, a.y, z1) + nn * 0.2, nn)
			b.set_col(CREME)
			for z: float in [-0.7, d + 0.7]:
				b.quad(Vector3(a.x, a.y, z), Vector3(c.x, c.y, z), Vector3(c.x, c.y, z) + nn * 0.22, Vector3(a.x, a.y, z) + nn * 0.22, Vector3(0, 0, signf(z)))
		for sx: float in [-1.0, 1.0]:      # Seitenfenster
			for k in 5:
				b.set_col(CREME)
				b.box(Vector3(sx * 5.52, 2.6, 2.5 + k * 3.0), Vector3(0.12, 1.3, 1.3), 0.02, true)
				b.set_col(Color.WHITE, G, k * 0.17)
				var xx := sx * 5.6
				b.quad(Vector3(xx, 2.1, 2.0 + k * 3.0), Vector3(xx, 2.1, 3.0 + k * 3.0), Vector3(xx, 3.1, 3.0 + k * 3.0), Vector3(xx, 3.1, 2.0 + k * 3.0), Vector3(sx, 0, 0))
		# Laterne mit Wetterhahn
		b.set_col(CREME)
		b.box(Vector3(0, 10.8, d * 0.5), Vector3(1.6, 1.8, 1.6), 0.06)
		b.set_col(Color("2f9aa8"), LK)
		b.lathe(Vector3(0, 11.7, d * 0.5), [Vector2(1.35, 0), Vector2(0.5, 0.9), Vector2(0, 1.7)], 8)
		b.set_col(Color("ffcf5c"), LK)
		b.tube(Vector3(0, 13.3, d * 0.5), Vector3(0, 14.4, d * 0.5), 0.05, 0.05, 5)
		b.ball(Vector3(0, 14.5, d * 0.5), Vector3(0.4, 0.25, 0.08), 7, 5)
	)


static func silo() -> ArrayMesh:
	return _hol("silo", func(b: StilMesh) -> void:
		for sx: float in [-1.0, 1.0]:
			var o := Vector3(sx * 2.3, 0, 0)
			var h := 13.0 if sx < 0 else 10.5
			for k in int(h / 1.3):
				b.set_col(Color("dfe6ea") if k % 2 == 0 else Color("cbd5dc"), LK)
				b.lathe(o + Vector3(0, k * 1.3 - 0.8, 0), [Vector2(2.0, 0), Vector2(2.06, 0.65), Vector2(2.0, 1.3)], 16)
			b.set_col(ROT if sx < 0 else Color("2f9aa8"), LK)
			b.lathe(o + Vector3(0, int(h / 1.3) * 1.3 - 0.8, 0), [Vector2(2.15, 0), Vector2(1.9, 0.8), Vector2(1.1, 1.6), Vector2(0, 1.95)], 16)
		b.set_col(CREME)
		b.tube(Vector3(-2.3, 13.2, 0), Vector3(2.3, 11.2, 0), 0.2, 0.2, 7)
	)


## Alte Windmühle (Turm); Flügel getrennt: muehlfluegel(), Nabe bei (0, 13, -3.4)
static func muehle() -> ArrayMesh:
	return _hol("muehle", func(b: StilMesh) -> void:
		b.set_col(CREME)
		b.lathe(Vector3(0, -2, 0), [Vector2(4.4, 0), Vector2(4.2, 2.0), Vector2(2.7, 13.0), Vector2(2.7, 13.2)], 12)
		b.set_col(Color("d8b48c"))
		b.lathe(Vector3(0, -2, 0), [Vector2(4.7, 0), Vector2(4.5, 3.2), Vector2(4.1, 3.3)], 12)
		b.set_col(HOLZ)
		b.lathe(Vector3(0, 5.0, 0), [Vector2(3.4, 0), Vector2(5.4, 0.1), Vector2(5.4, 0.3), Vector2(3.4, 0.35)], 16)
		for k in 16:
			var a := k * TAU / 16
			var a1 := (k + 1) * TAU / 16
			b.set_col(CREME)
			b.tube(Vector3(cos(a) * 5.2, 5.3, sin(a) * 5.2), Vector3(cos(a) * 5.2, 6.3, sin(a) * 5.2), 0.07, 0.07, 4)
			b.tube(Vector3(cos(a) * 5.2, 6.3, sin(a) * 5.2), Vector3(cos(a1) * 5.2, 6.3, sin(a1) * 5.2), 0.07, 0.07, 4)
		b.set_col(Color("c0563a"))
		b.lathe(Vector3(0, 11.2, 0), [Vector2(3.1, 0), Vector2(3.0, 1.0), Vector2(2.2, 2.6), Vector2(0.9, 3.7), Vector2(0, 4.0)], 14)
		b.set_col(HOLZ)
		b.tube(Vector3(0, 13, -1.5), Vector3(0, 13, -3.6), 0.35, 0.3, 8)
		b.tube(Vector3(0, 13, 2), Vector3(0, 5.6, 6.0), 0.14, 0.14, 5)
		for k in 4:
			b.m = Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
			b.set_col(Color("2f9aa8"))
			b.poly(StilMesh.bogen(0, 7.4, 1.3, 1.0), -3.25, -1.0)
			b.set_col(Color.WHITE, G, 0.3 + k * 0.1)
			b.poly(StilMesh.bogen(0, 7.55, 0.95, 0.9), -3.3, -1.0)
		b.m = Transform3D.IDENTITY
		StilHaus.tuer(b, 0, 0.1, 0.1)
		b.set_col(Color("2f9aa8"))
		b.poly(StilMesh.bogen(0, 0.1, 1.7, 1.8), -4.32, -1.0)
	)


static func muehlfluegel() -> ArrayMesh:
	return _hol("mfluegel", func(b: StilMesh) -> void:
		for k in 4:
			b.m = Transform3D(Basis(Vector3(0, 0, 1), k * PI * 0.5), Vector3.ZERO)
			b.set_col(HOLZ)
			b.box(Vector3(0, 4.6, 0), Vector3(0.28, 9.2, 0.18), 0.02)
			b.set_col(CREME)
			for q in 9:
				b.box(Vector3(0.75, 1.6 + q * 0.9, 0), Vector3(1.6, 0.09, 0.08))
			b.box(Vector3(1.55, 5.2, 0), Vector3(0.1, 7.6, 0.08))
			b.set_col(ROT if k % 2 == 0 else CREME, S)
			b.quad(Vector3(0.2, 2.6, 0.06), Vector3(1.5, 2.6, 0.06), Vector3(1.5, 8.8, 0.06), Vector3(0.2, 8.8, 0.06), Vector3(0, 0, -1))
		b.m = Transform3D.IDENTITY
		b.set_col(HOLZ)
		b.ball(Vector3.ZERO, Vector3(0.6, 0.6, 0.5), 10, 7)
	)


## Modernes Windrad: Turm mit Gondel, Nabe bei (0, 44, -2.6)
static func windrad() -> ArrayMesh:
	return _hol("windrad", func(b: StilMesh) -> void:
		b.set_col(Color("fbfdff"))
		b.lathe(Vector3(0, -3, 0), [Vector2(1.7, 0), Vector2(1.5, 8.0), Vector2(0.85, 46.2), Vector2(0, 46.3)], 14)
		b.set_col(ROT)
		b.lathe(Vector3(0, 33, 0), [Vector2(1.1, 0), Vector2(1.05, 2.6)], 14)
		b.set_col(Color("fbfdff"), LK)
		b.ball(Vector3(0, 44.0, 0.9), Vector3(1.25, 1.35, 3.3), 14, 9)
		b.set_col(Color("ff4a3a"), N, 3.0)
		b.ball(Vector3(0, 45.6, 2.4), Vector3(0.22, 0.25, 0.22), 7, 5)
	)


static func rotor() -> ArrayMesh:
	return _hol("rotor", func(b: StilMesh) -> void:
		b.set_col(Color("fbfdff"), LK)
		b.ball(Vector3(0, 0, -0.2), Vector3(0.95, 0.95, 1.35), 12, 8)
		for k in 3:
			b.m = Transform3D(Basis(Vector3(0, 0, 1), k * TAU / 3.0), Vector3.ZERO)
			var pr := [[0.6, 0.45], [3.0, 1.05], [8.0, 0.8], [14.0, 0.5], [19.0, 0.22], [20.5, 0.03]]
			for q in 5:
				b.set_col(ROT if q == 3 else Color("fbfdff"), LK)
				var y0: float = pr[q][0]
				var y1: float = pr[q + 1][0]
				var w0: float = pr[q][1]
				var w1: float = pr[q + 1][1]
				for z: float in [-0.12, 0.12]:
					b.quad(Vector3(-w0 * 0.35, y0, z * 0.4), Vector3(w0, y0, z), Vector3(w1, y1, z), Vector3(-w1 * 0.35, y1, z * 0.4), Vector3(0.1, 0, signf(z)).normalized())
		b.m = Transform3D.IDENTITY
	)


static func wasserturm() -> ArrayMesh:
	return _hol("wturm", func(b: StilMesh) -> void:
		b.set_col(CREME)
		for k in 6:
			var a := k * TAU / 6
			b.tube(Vector3(cos(a) * 4.4, -2, sin(a) * 4.4), Vector3(cos(a) * 3.0, 17, sin(a) * 3.0), 0.26, 0.22, 7)
		for y: float in [5.0, 11.0]:
			var rr := 4.4 - (y + 2) / 19.0 * 1.4
			for k in 6:
				var a := k * TAU / 6
				var a1 := (k + 1) * TAU / 6
				b.tube(Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(cos(a1) * rr, y, sin(a1) * rr), 0.12, 0.12, 5)
		b.set_col(Color("2fa3b3"), LK)
		b.lathe(Vector3(0, 16, 0), [Vector2(0.6, 0), Vector2(4.2, 1.4), Vector2(4.9, 3.0)], 22)
		b.set_col(CREME, LK)
		b.lathe(Vector3(0, 19, 0), [Vector2(4.9, 0), Vector2(4.9, 3.4)], 22)
		b.set_col(ROT, LK)
		b.lathe(Vector3(0, 22.4, 0), [Vector2(5.2, 0), Vector2(3.4, 1.7), Vector2(0.8, 2.6), Vector2(0, 3.8)], 22)
		b.set_col(BLAU)
		for k in 10:
			var wort := "VELARIA  "
			if k < wort.length():
				b.m = Transform3D(Basis(Vector3.UP, (k - 3.0) * 0.3), Vector3(0, 20.7, 0))
				StilHaus.schrift(b, wort[k], Vector3(0, 0, -4.95), 1.7)
		b.m = Transform3D.IDENTITY
	)


# =====================================================================
#                              TIERE
# =====================================================================
static func schaf(v: int) -> ArrayMesh:      # 0 weiß, 1 schwarzes Gesicht, 2 Lamm
	return _hol("schaf%d" % v, func(b: StilMesh) -> void:
		var r := _rng(600 + v)
		var g := 1.0 if v < 2 else 0.62
		b.m = Transform3D(Basis.from_scale(Vector3.ONE * g), Vector3.ZERO)
		var haut := Color("3b3340") if v == 1 else Color("f1cdb0")
		b.set_col(haut)
		for x: float in [-0.35, 0.35]:
			for z: float in [-0.2, 0.2]:
				var i0 := b.v.size()
				b.tube(Vector3(x, 0, z), Vector3(x, 0.45, z), 0.06, 0.075, 6)
				_bein(b, i0, signf(x) * signf(z))
		var wo := Color("fffaf0")
		b.set_col(wo)
		b.ball(Vector3(0, 0.72, 0), Vector3(0.62, 0.42, 0.42), 12, 8)
		for k in 24:
			var a := k * 2.4
			var y := 1.0 - 1.7 * (k + 0.5) / 24.0
			var q := sqrt(maxf(0.0, 1.0 - y * y))
			b.set_col(wo.darkened(r.randf() * 0.06))
			b.ball(Vector3(cos(a) * q * 0.56, 0.75 + y * 0.36, sin(a) * q * 0.38), Vector3.ONE * r.randf_range(0.16, 0.22), 7, 5)
		b.ball(Vector3(-0.68, 0.8, 0), Vector3(0.14, 0.12, 0.11), 6, 5)
		var i1 := b.v.size()
		b.set_col(haut)
		b.ball(Vector3(0.78, 0.98, 0), Vector3(0.24, 0.17, 0.155), 10, 8)
		b.tube(Vector3(0.5, 0.85, 0), Vector3(0.72, 0.95, 0), 0.17, 0.14, 7)
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.66, 1.02, sg * 0.22), Vector3(0.07, 0.05, 0.13), 6, 4)
		b.set_col(wo)
		b.ball(Vector3(0.64, 1.14, 0), Vector3(0.17, 0.12, 0.16), 8, 6)
		for sg: float in [-1.0, 1.0]:
			b.set_col(Color.WHITE)
			b.ball(Vector3(0.86, 1.04, sg * 0.115), Vector3(0.055, 0.06, 0.045), 6, 5)
			b.set_col(Color("1c1a26"))
			b.ball(Vector3(0.895, 1.045, sg * 0.13), Vector3(0.028, 0.035, 0.026), 5, 4)
		b.set_col(Color("e58d8d"))
		b.ball(Vector3(1.0, 0.96, 0), Vector3(0.035, 0.035, 0.055), 5, 4)
		_kopf(b, i1)
		b.m = Transform3D.IDENTITY
	)


static func hund() -> ArrayMesh:      # Hütehund
	return _hol("hund", func(b: StilMesh) -> void:
		var sw := Color("2e2b3a")
		for x: float in [-0.3, 0.3]:
			for z: float in [-0.12, 0.12]:
				var i0 := b.v.size()
				b.set_col(Color("fffaf0"))
				b.tube(Vector3(x, 0, z), Vector3(x, 0.4, z), 0.045, 0.06, 6)
				_bein(b, i0, signf(x) * signf(z))
		b.set_col(sw)
		b.ball(Vector3(0, 0.52, 0), Vector3(0.46, 0.19, 0.17), 11, 7)
		b.set_col(Color("fffaf0"))
		b.ball(Vector3(0.32, 0.52, 0), Vector3(0.17, 0.2, 0.175), 9, 6)
		b.set_col(sw)
		b.ball(Vector3(-0.55, 0.68, 0), Vector3(0.24, 0.09, 0.08), 8, 5)
		b.set_col(Color("fffaf0"))
		b.ball(Vector3(-0.76, 0.78, 0), Vector3(0.1, 0.08, 0.07), 6, 5)
		var i1 := b.v.size()
		b.set_col(sw)
		b.ball(Vector3(0.52, 0.82, 0), Vector3(0.17, 0.15, 0.14), 9, 7)
		for sg: float in [-1.0, 1.0]:
			b.tri(Vector3(0.46, 0.92, sg * 0.05), Vector3(0.46, 0.9, sg * 0.15), Vector3(0.42, 1.08, sg * 0.13), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0))
			b.set_col(Color("fffdf5"))
			b.ball(Vector3(0.64, 0.86, sg * 0.07), Vector3(0.035, 0.035, 0.03), 5, 4)
			b.set_col(sw)
		b.set_col(Color("fffaf0"))
		b.ball(Vector3(0.68, 0.78, 0), Vector3(0.12, 0.07, 0.065), 8, 5)
		b.set_col(Color("1c1a26"))
		b.ball(Vector3(0.79, 0.81, 0), Vector3(0.03, 0.03, 0.03), 5, 4)
		b.set_col(Color("ff6f7a"))
		b.ball(Vector3(0.72, 0.7, 0), Vector3(0.05, 0.05, 0.03), 5, 4)
		_kopf(b, i1)
	)


static func hase() -> ArrayMesh:
	return _hol("hase", func(b: StilMesh) -> void:
		var f := Color("c08a5c")
		b.set_col(f)
		b.ball(Vector3(-0.05, 0.24, 0), Vector3(0.27, 0.21, 0.17), 10, 7)
		b.ball(Vector3(-0.16, 0.16, 0.12), Vector3(0.14, 0.13, 0.06), 7, 5)
		b.ball(Vector3(-0.16, 0.16, -0.12), Vector3(0.14, 0.13, 0.06), 7, 5)
		b.set_col(Color("fffaf0"))
		b.ball(Vector3(-0.32, 0.28, 0), Vector3(0.09, 0.09, 0.09), 7, 5)
		b.set_col(f.lightened(0.1))
		b.ball(Vector3(0.22, 0.42, 0), Vector3(0.14, 0.13, 0.12), 9, 7)
		for sg: float in [-1.0, 1.0]:
			b.set_col(f)
			b.ball(Vector3(0.13, 0.68, sg * 0.06), Vector3(0.045, 0.19, 0.04), 7, 6)
			b.set_col(Color("1c1a26"))
			b.ball(Vector3(0.3, 0.45, sg * 0.085), Vector3(0.028, 0.034, 0.024), 5, 4)
			b.set_col(f)
			b.tube(Vector3(0.12, 0.0, sg * 0.07), Vector3(0.1, 0.2, sg * 0.07), 0.035, 0.045, 5)
	)


## 0 stehend/gehend, 1 fliegend, 2 im Nest (sitzend)
static func storch(v: int) -> ArrayMesh:
	return _hol("storch%d" % v, func(b: StilMesh) -> void:
		var ws := Color("ffffff")
		var sw := Color("2b2a3a")
		var rt := Color("f2512f")
		if v == 1:
			b.set_col(ws)
			b.ball(Vector3.ZERO, Vector3(0.62, 0.19, 0.19), 11, 8)
			b.tube(Vector3(0.45, 0.02, 0), Vector3(1.15, 0.05, 0), 0.12, 0.06, 7)
			b.ball(Vector3(1.2, 0.06, 0), Vector3(0.15, 0.1, 0.09), 8, 6)
			b.set_col(rt)
			b.tube(Vector3(1.28, 0.05, 0), Vector3(1.8, 0.0, 0), 0.05, 0.0, 6)
			for sg: float in [-1.0, 1.0]:
				b.set_col(rt)
				b.tube(Vector3(-0.5, -0.05, sg * 0.05), Vector3(-1.35, -0.08, sg * 0.05), 0.03, 0.025, 4)
				var pt := [[0.2, 0.32, 0.0], [0.24, 0.36, 0.6], [0.14, 0.36, 1.3], [-0.12, 0.16, 2.0]]
				for q in 3:
					var a: Array = pt[q]
					var c: Array = pt[q + 1]
					b.set_col(ws if q < 2 else sw)
					b.quad(Vector3(a[0] + a[1] * 0.6, 0.05, sg * a[2]), Vector3(c[0] + c[1] * 0.6, 0.05, sg * c[2]), Vector3(c[0] - c[1] * 0.2, 0.05, sg * c[2]), Vector3(a[0] - a[1] * 0.2, 0.05, sg * a[2]), Vector3.UP)
					b.set_col(sw)
					b.quad(Vector3(a[0] - a[1] * 0.2, 0.05, sg * a[2]), Vector3(c[0] - c[1] * 0.2, 0.05, sg * c[2]), Vector3(c[0] - c[1] * 1.2, 0.05, sg * c[2]), Vector3(a[0] - a[1] * 1.2, 0.05, sg * a[2]), Vector3.UP)
			return
		var y := 1.05 if v == 0 else 0.25
		if v == 0:
			for sg: float in [-1.0, 1.0]:
				var i0 := b.v.size()
				b.set_col(rt)
				b.tube(Vector3(0, 0, sg * 0.1), Vector3(-0.04, y - 0.1, sg * 0.08), 0.03, 0.035, 5)
				b.ball(Vector3(0.07, 0.02, sg * 0.1), Vector3(0.13, 0.025, 0.07), 6, 3)
				_bein(b, i0, sg)
		b.set_col(ws)
		b.ball(Vector3(0, y + 0.12, 0), Vector3(0.44, 0.24, 0.22), 12, 8)
		b.set_col(sw)
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(-0.28, y + 0.12, sg * 0.12), Vector3(0.36, 0.13, 0.1), 9, 6)
		b.set_col(ws)
		b.ball(Vector3(-0.02, y + 0.2, 0), Vector3(0.36, 0.2, 0.235), 10, 7)
		var i1 := b.v.size()
		b.tube(Vector3(0.3, y + 0.2, 0), Vector3(0.46, y + 0.62, 0), 0.11, 0.065, 8)
		b.ball(Vector3(0.48, y + 0.72, 0), Vector3(0.14, 0.12, 0.11), 9, 7)
		b.set_col(rt)
		b.tube(Vector3(0.58, y + 0.72, 0), Vector3(1.05, y + 0.62, 0), 0.05, 0.0, 6)
		b.set_col(sw)
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.54, y + 0.75, sg * 0.09), Vector3(0.03, 0.035, 0.02), 5, 4)
		_kopf(b, i1)
	)


## Nest auf einem Mast, Oberkante bei y = 9
static func nest(mast: bool) -> ArrayMesh:
	return _hol("nest%s" % mast, func(b: StilMesh) -> void:
		var r := _rng(5)
		if mast:
			b.set_col(HOLZ)
			b.tube(Vector3(0, -0.8, 0), Vector3(0, 8.5, 0), 0.17, 0.12, 7)
			for k in 4:
				var a := k * PI * 0.5
				b.tube(Vector3(0, 7.7, 0), Vector3(cos(a) * 0.8, 8.5, sin(a) * 0.8), 0.06, 0.06, 5)
		b.set_col(Color("a87a4a"))
		b.lathe(Vector3(0, 8.45, 0), [Vector2(0.4, 0), Vector2(0.95, 0.2), Vector2(1.1, 0.55), Vector2(0.85, 0.6), Vector2(0.0, 0.4)], 13)
		for k in 30:
			var a := r.randf() * TAU
			var y := 8.55 + r.randf() * 0.45
			b.set_col([Color("8a5f38"), Color("c79a62"), Color("a87a4a")][k % 3])
			b.tube(Vector3(cos(a), y, sin(a)) * Vector3(1.0, 1, 1.0), Vector3(cos(a + 0.7) * 1.15, y + r.randf_range(-0.05, 0.2), sin(a + 0.7) * 1.15), 0.035, 0.02, 4)
	)


## Rotmilan (Greifvogel) im Segelflug
static func milan() -> ArrayMesh:
	return _hol("milan", func(b: StilMesh) -> void:
		var br := Color("b5562c")
		var hl := Color("e9a35c")
		b.set_col(br)
		b.ball(Vector3.ZERO, Vector3(0.6, 0.17, 0.17), 11, 7)
		b.set_col(Color("e8dccb"))
		b.ball(Vector3(0.55, 0.05, 0), Vector3(0.2, 0.13, 0.13), 8, 6)
		b.set_col(Color("ffc233"))
		b.tube(Vector3(0.7, 0.04, 0), Vector3(0.87, -0.05, 0), 0.05, 0.0, 6)
		for sg: float in [-1.0, 1.0]:
			var pt := [[0.12, 0.36, 0.0], [0.2, 0.4, 0.55], [0.12, 0.38, 1.15], [-0.05, 0.3, 1.7]]
			for q in 3:
				var a: Array = pt[q]
				var c: Array = pt[q + 1]
				b.set_col(br if q < 1 else (hl if q == 1 else Color("5a3426")))
				b.quad(Vector3(a[0] + a[1] * 0.5, 0.04, sg * a[2]), Vector3(c[0] + c[1] * 0.5, 0.04, sg * c[2]), Vector3(c[0] - c[1], 0.04, sg * c[2]), Vector3(a[0] - a[1], 0.04, sg * a[2]), Vector3.UP)
			for q in 5:      # Fingerfedern
				b.set_col(Color("3b2a2e"))
				var o := Vector3(0.05 - q * 0.09, 0.04, sg * 1.66)
				b.tri(o + Vector3(0.05, 0, 0), o - Vector3(0.05, 0, 0), o + Vector3(0.1 - q * 0.1, 0.05, sg * 0.5), Vector3.UP, Vector3.UP, Vector3.UP)
			b.set_col(br.lightened(0.12))      # Gabelschwanz
			b.tri(Vector3(-0.45, 0.02, 0), Vector3(-0.5, 0.02, sg * 0.1), Vector3(-1.2, 0.02, sg * 0.34), Vector3.UP, Vector3.UP, Vector3.UP)
			b.tri(Vector3(-0.45, 0.02, 0), Vector3(-1.0, 0.02, 0), Vector3(-1.2, 0.02, sg * 0.34), Vector3.UP, Vector3.UP, Vector3.UP)
	)


static func falter() -> ArrayMesh:
	return _hol("falter", func(b: StilMesh) -> void:
		b.set_col(Color("3a2f3f"))
		b.ball(Vector3.ZERO, Vector3(0.12, 0.025, 0.025), 6, 4)
		for sg: float in [-1.0, 1.0]:
			b.set_col(Color.WHITE, A)
			b.tri(Vector3(0.05, 0, 0), Vector3(0.18, 0, sg * 0.24), Vector3(-0.04, 0, sg * 0.2), Vector3.UP, Vector3.UP, Vector3.UP)
			b.set_col(Color(0.85, 0.85, 0.85), A)
			b.tri(Vector3(-0.02, 0, 0), Vector3(-0.02, 0, sg * 0.19), Vector3(-0.17, 0, sg * 0.14), Vector3.UP, Vector3.UP, Vector3.UP)
	)


static func ente(v: int) -> ArrayMesh:      # 0 Erpel, 1 Ente, 2 Küken
	return _hol("ente%d" % v, func(b: StilMesh) -> void:
		var g: float = [1.0, 0.95, 0.5][v]
		b.m = Transform3D(Basis.from_scale(Vector3.ONE * g), Vector3.ZERO)
		b.set_col([Color("d9dde2"), Color("c9965f"), Color("ffd94a")][v])
		b.ball(Vector3(0, 0.08, 0), Vector3(0.36, 0.18, 0.2), 11, 7)
		b.ball(Vector3(-0.34, 0.18, 0), Vector3(0.12, 0.07, 0.08), 6, 5)
		b.set_col([Color("8a5a44"), Color("b07f4c"), Color("ffd94a")][v])
		b.ball(Vector3(0.2, 0.14, 0), Vector3(0.18, 0.15, 0.16), 8, 6)
		b.set_col([Color("1f8a58"), Color("b98a56"), Color("ffe064")][v], LK if v == 0 else StilMesh.MATT)
		b.ball(Vector3(0.32, 0.42, 0), Vector3(0.13, 0.12, 0.11), 9, 7)
		b.tube(Vector3(0.27, 0.15, 0), Vector3(0.31, 0.38, 0), 0.08, 0.07, 7)
		b.set_col(Color("ffa62b"))
		b.ball(Vector3(0.47, 0.4, 0), Vector3(0.1, 0.025, 0.06), 7, 4)
		b.m = Transform3D.IDENTITY
	)


# =====================================================================
#                       FAHRZEUGE UND LUFTVERKEHR
# =====================================================================
static func _rad(b: StilMesh, p: Vector3, r: float, br: float) -> void:
	b.set_col(REIFEN)
	b.tube(p - Vector3(0, 0, br * 0.5), p + Vector3(0, 0, br * 0.5), r, r, 14)
	b.set_col(Color("dfe5ea"), LK)
	b.tube(p - Vector3(0, 0, br * 0.5 + 0.02), p + Vector3(0, 0, br * 0.5 + 0.02), r * 0.55, r * 0.55, 10)


static func _lichter(b: StilMesh, xv: float, xh: float, y: float, z: float) -> void:
	for sg: float in [-1.0, 1.0]:
		b.set_col(Color("fff3cf"), N, 1.8)
		b.ball(Vector3(xv, y, sg * z), Vector3(0.07, 0.14, 0.14), 8, 5)
		b.set_col(Color("ff3a2f"), N, 1.8)
		b.box(Vector3(xh, y, sg * z), Vector3(0.08, 0.2, 0.26), 0.03)


## Verkehr und parkende Autos, max. 4,6 x 2 m, vorne +X.
## 0 Campingbus, 1 Lieferwagen, 2 Kleinlaster, 3 Kombi mit Dachgepäck, 4 Eiswagen, 5 Abschleppwagen, 6 Kleinwagen
const AUTO_N := 7
static func auto(v: int) -> ArrayMesh:
	return _hol("auto%d" % v, func(b: StilMesh) -> void:
		var fl := func(x0: float, x1: float, y0: float, y1: float, z: float) -> void:      # Seitenfenster beidseitig
			for sg: float in [-1.0, 1.0]:
				b.set_col(Color.WHITE, G, 0.2)
				b.quad(Vector3(x0, y0, sg * z), Vector3(x1, y0, sg * z), Vector3(x1, y1, sg * z), Vector3(x0, y1, sg * z), Vector3(0, 0, sg))
		var vs := func(x: float, y0: float, y1: float, z: float, nei: float, nx: float) -> void:
			b.set_col(Color.WHITE, G, 0.25)
			b.quad(Vector3(x, y0, -z), Vector3(x, y0, z), Vector3(x - nei, y1, z * 0.94), Vector3(x - nei, y1, -z * 0.94), Vector3(nx, 0.3, 0).normalized())
		match v:
			0, 4:
				b.set_col(Color.WHITE, A)
				b.box(Vector3(0, 0.85, 0), Vector3(4.4, 0.95, 1.86), 0.24, true)
				b.set_col(CREME, LK)
				b.box(Vector3(-0.05, 1.72, 0), Vector3(4.15, 1.1, 1.76), 0.28, true)
				b.set_col(CREME, LK)
				b.box(Vector3(0, 1.3, 0), Vector3(4.44, 0.1, 1.9), 0.04, true)
				vs.call(2.05, 1.42, 2.08, 0.72, 0.03, 1.0)
				vs.call(-2.15, 1.42, 2.05, 0.65, -0.02, -1.0)
				if v == 0:
					for k in 4:
						fl.call(-1.65 + k * 0.88, -0.9 + k * 0.88, 1.45, 2.05, 0.895)
					b.set_col(Color.WHITE, A)
					b.box(Vector3(-0.3, 2.38, 0), Vector3(2.5, 0.2, 1.4), 0.08)
					b.set_col(Color("ffb627"), LK)
					b.ball(Vector3(-0.3, 2.58, 0.3), Vector3(1.3, 0.06, 0.24), 12, 5)
					b.set_col(CREME, LK)
					b.ball(Vector3(2.2, 0.95, 0), Vector3(0.05, 0.3, 0.3), 14, 6)
				else:
					fl.call(1.0, 1.75, 1.45, 2.05, 0.895)
					b.set_col(Color.WHITE, S)
					for sg: float in [-1.0, 1.0]:
						for k in 6:
							b.set_col(CREME if k % 2 == 0 else Color("f0709c"), S)
							b.quad(Vector3(-1.6 + k * 0.35, 2.1, sg * 0.9), Vector3(-1.25 + k * 0.35, 2.1, sg * 0.9), Vector3(-1.25 + k * 0.35, 1.9, sg * 1.3), Vector3(-1.6 + k * 0.35, 1.9, sg * 1.3), Vector3(0, 1, sg * 0.4).normalized())
					b.set_col(Color("e0a35c"))
					b.lathe(Vector3(-0.6, 2.25, 0), [Vector2(0.05, 0), Vector2(0.42, 0.85), Vector2(0.45, 0.9)], 12)
					b.set_col(Color("ffb3cf"))
					b.ball(Vector3(-0.6, 3.25, 0), Vector3(0.48, 0.42, 0.48), 12, 8)
					b.set_col(CREME)
					b.ball(Vector3(-0.6, 3.65, 0), Vector3(0.34, 0.3, 0.34), 10, 7)
					b.set_col(ROT, LK)
					b.ball(Vector3(-0.6, 3.98, 0), Vector3(0.11, 0.11, 0.11), 7, 5)
				_lichter(b, 2.18, -2.2, 0.95, 0.68)
				b.set_col(Color("dfe5ea"), LK)
				for x: float in [2.25, -2.25]:
					b.box(Vector3(x, 0.5, 0), Vector3(0.16, 0.2, 1.8), 0.05, true)
				for x: float in [-1.35, 1.35]:
					for z: float in [-0.86, 0.86]:
						_rad(b, Vector3(x, 0.36, z), 0.36, 0.26)
			1, 2, 5:
				# Fahrerhaus mit runder Schnauze
				b.set_col(Color.WHITE, A)
				b.box(Vector3(1.35, 0.85, 0), Vector3(1.9, 0.9, 1.8), 0.24, true)
				b.box(Vector3(0.95, 1.5, 0), Vector3(1.1, 1.0, 1.66), 0.2, true)
				vs.call(1.53, 1.3, 1.88, 0.7, 0.05, 1.0)
				fl.call(0.55, 1.35, 1.3, 1.85, 0.845)
				b.set_col(Color("3a4054"))
				b.box(Vector3(-0.6, 0.55, 0), Vector3(3.4, 0.24, 1.3), 0.04, true)
				b.set_col(Color("dfe5ea"), LK)
				b.box(Vector3(2.28, 0.5, 0), Vector3(0.14, 0.22, 1.76), 0.05, true)
				for q in 4:
					b.box(Vector3(2.31, 0.75 + q * 0.12, 0), Vector3(0.04, 0.05, 0.8))
				if v == 1:
					b.set_col(CREME)
					b.box(Vector3(-0.95, 1.65, 0), Vector3(2.7, 2.0, 1.96), 0.14, true)
					b.set_col(Color.WHITE, A)
					b.box(Vector3(-0.95, 1.0, 0), Vector3(2.72, 0.3, 1.99), 0.03, true)
					b.set_col(Color("2f3550"))
					b.m = Transform3D(Basis.IDENTITY, Vector3(-0.95, 1.85, -0.99))
					StilHaus.schrift(b, "ZITRO", Vector3.ZERO, 0.62)
					b.m = Transform3D(Basis(Vector3.UP, PI), Vector3(-0.95, 1.85, 0.99))
					StilHaus.schrift(b, "ZITRO", Vector3.ZERO, 0.62)
					b.m = Transform3D.IDENTITY
				elif v == 2:
					b.set_col(HOLZ)
					b.box(Vector3(-0.95, 0.78, 0), Vector3(2.7, 0.14, 1.94), 0.03, true)
					for sg: float in [-1.0, 1.0]:
						for y: float in [1.0, 1.25, 1.5]:
							b.box(Vector3(-0.95, y, sg * 0.94), Vector3(2.7, 0.16, 0.07), 0.02, true)
					b.box(Vector3(-2.27, 1.25, 0), Vector3(0.07, 0.66, 1.9), 0.02, true)
					var r := _rng(4)
					for k in 26:      # Ladung Kürbisse / Orangen
						b.set_col(ORANGE.lerp(Color("ffb72e"), r.randf()), LK)
						b.ball(Vector3(r.randf_range(-2.0, 0.1), 1.2 + r.randf() * 0.5, r.randf_range(-0.7, 0.7)), Vector3(0.27, 0.23, 0.27), 8, 6)
				else:
					b.set_col(Color("ffb627"), LK)
					b.box(Vector3(-0.95, 0.8, 0), Vector3(2.7, 0.2, 1.9), 0.05, true)
					b.tube(Vector3(-0.1, 0.9, 0), Vector3(-2.2, 2.2, 0), 0.11, 0.09, 7)
					b.tube(Vector3(-2.2, 2.2, 0), Vector3(-2.2, 1.2, 0), 0.025, 0.025, 4)
					b.set_col(ORANGE, N, 2.6)
					b.box(Vector3(0.95, 2.1, 0), Vector3(0.3, 0.2, 1.2), 0.06, true)
				_lichter(b, 2.24, -2.3, 0.85, 0.66)
				for x: float in [-1.45, 1.4]:
					for z: float in [-0.84, 0.84]:
						_rad(b, Vector3(x, 0.38, z), 0.38, 0.28)
			_:
				var kurz := v == 6
				var l := 3.5 if kurz else 4.5
				b.set_col(Color.WHITE, A)
				b.box(Vector3(0, 0.68, 0), Vector3(l, 0.62, 1.8), 0.22, true)
				b.set_col(Color.WHITE if kurz else Color("f7efe0"), A if kurz else LK)
				b.box(Vector3(-0.35 if not kurz else -0.1, 1.2, 0), Vector3(l * 0.62, 0.62, 1.56), 0.24, true)
				var xm := -0.35 if not kurz else -0.1
				var hl := l * 0.31
				vs.call(xm + hl + 0.02, 1.02, 1.42, 0.64, 0.02, 1.0)
				vs.call(xm - hl - 0.02, 1.02, 1.42, 0.62, -0.02, -1.0)
				fl.call(xm - hl + 0.25, xm - 0.05, 1.02, 1.42, 0.795)
				fl.call(xm + 0.05, xm + hl - 0.25, 1.02, 1.42, 0.795)
				if not kurz:      # Koffer auf dem Dach
					for k in 4:
						b.set_col([Color("e8a13c"), Color("4f8bd6"), ROT, Color("57b06a")][k])
						b.box(Vector3(-1.2 + k * 0.55, 1.68, 0.1 * (k % 2)), Vector3(0.48, 0.3 + 0.08 * (k % 2), 1.0), 0.06, true)
				else:
					b.set_col(CREME)
					for z: float in [-0.25, 0.25]:
						b.box(Vector3(0, 1.0, z), Vector3(l * 0.98, 0.01, 0.16))
				_lichter(b, l * 0.5 - 0.03, -l * 0.5, 0.75, 0.64)
				b.set_col(Color("dfe5ea"), LK)
				for sg: float in [-1.0, 1.0]:
					b.box(Vector3(sg * l * 0.5, 0.45, 0), Vector3(0.14, 0.17, 1.7), 0.05, true)
				for x: float in [-l * 0.31, l * 0.31]:
					for z: float in [-0.82, 0.82]:
						_rad(b, Vector3(x, 0.33, z), 0.33, 0.24)
	)


## Fernlaster (Rastplatz), 14 m, vorne +X
static func laster(v: int) -> ArrayMesh:
	return _hol("laster%d" % v, func(b: StilMesh) -> void:
		b.set_col(Color.WHITE, A)
		b.box(Vector3(5.6, 2.0, 0), Vector3(2.3, 2.9, 2.4), 0.3, true)
		b.box(Vector3(4.9, 3.6, 0), Vector3(1.0, 0.7, 2.2), 0.25)
		b.set_col(Color.WHITE, G, 0.2)
		b.quad(Vector3(6.77, 2.1, -1.0), Vector3(6.77, 2.1, 1.0), Vector3(6.77, 3.1, 1.0), Vector3(6.77, 3.1, -1.0), Vector3.RIGHT)
		for sg: float in [-1.0, 1.0]:
			b.quad(Vector3(5.5, 2.1, sg * 1.22), Vector3(6.5, 2.1, sg * 1.22), Vector3(6.5, 3.0, sg * 1.22), Vector3(5.5, 3.0, sg * 1.22), Vector3(0, 0, sg))
		b.set_col(Color("dfe5ea"), LK)
		b.box(Vector3(6.75, 0.8, 0), Vector3(0.2, 0.5, 2.3), 0.08, true)
		for q in 5:
			b.box(Vector3(6.78, 1.2 + q * 0.14, 0), Vector3(0.05, 0.07, 1.5))
		for sg: float in [-1.0, 1.0]:
			b.tube(Vector3(4.2, 1.0, sg * 1.0), Vector3(4.2, 4.3, sg * 1.0), 0.1, 0.1, 7)
		b.set_col(Color("3a4054"))
		b.box(Vector3(-1.0, 0.95, 0), Vector3(12.0, 0.3, 1.4), 0.04, true)
		if v == 0:
			b.set_col(CREME)
			b.box(Vector3(-2.0, 2.65, 0), Vector3(10.0, 3.0, 2.5), 0.12, true)
			b.set_col(Color.WHITE, A)
			b.box(Vector3(-2.0, 1.5, 0), Vector3(10.03, 0.5, 2.54), 0.03, true)
			b.set_col(Color("d9483b"))
			b.m = Transform3D(Basis.IDENTITY, Vector3(-2.0, 2.9, -1.27))
			StilHaus.schrift(b, "VELA COLA", Vector3.ZERO, 1.35)
			b.m = Transform3D(Basis(Vector3.UP, PI), Vector3(-2.0, 2.9, 1.27))
			StilHaus.schrift(b, "VELA COLA", Vector3.ZERO, 1.35)
			b.m = Transform3D.IDENTITY
		else:
			b.set_col(Color("dfe8ee"), LK)
			b.m = Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(-2.0, 2.5, 0))
			b.lathe(Vector3(0, -5.0, 0), [Vector2(0, 0), Vector2(0.9, 0.15), Vector2(1.3, 0.7), Vector2(1.3, 9.3), Vector2(0.9, 9.85), Vector2(0, 10)], 18)
			b.set_col(Color.WHITE, A)
			for q: float in [-2.6, 0.0, 2.6]:
				b.lathe(Vector3(0, q - 0.25, 0), [Vector2(1.33, 0), Vector2(1.33, 0.5)], 18)
			b.m = Transform3D.IDENTITY
		_lichter(b, 6.8, -7.0, 1.0, 0.9)
		for x: float in [-6.0, -4.9, -3.8, 3.3, 5.7]:
			for z: float in [-1.05, 1.05]:
				_rad(b, Vector3(x, 0.52, z), 0.52, 0.36)
	)


## Zug: 0 Triebkopf (vorne +X), 1 Wagen, 2 Endwagen; je 16 m
static func zug(v: int) -> ArrayMesh:
	return _hol("zug%d" % v, func(b: StilMesh) -> void:
		var pr: Array = [Vector2(1.35, 0.55), Vector2(1.5, 1.2), Vector2(1.5, 2.3), Vector2(1.38, 3.1), Vector2(0.95, 3.75), Vector2(0.0, 3.95)]
		var n := 16
		var quer := func(t: float) -> float:      # Verjüngung an der Spitze
			if v == 1: return 1.0
			var u := t if v == 0 else 1.0 - t
			return 1.0 - 0.62 * pow(clampf((u - 0.55) / 0.45, 0.0, 1.0), 2.2)
		for k in n:
			var t0 := float(k) / n
			var t1 := float(k + 1) / n
			var x0 := -7.9 + 15.8 * t0
			var x1 := -7.9 + 15.8 * t1
			var q0: float = quer.call(t0)
			var q1: float = quer.call(t1)
			for q in 5:
				var a: Vector2 = pr[q]
				var c: Vector2 = pr[q + 1]
				var nn := Vector2(c.y - a.y, a.x - c.x).normalized()
				for sg: float in [-1.0, 1.0]:
					b.set_col([ROT, ROT, Color("fffaf0"), Color("fffaf0"), Color("e9eef2")][q], LK)
					if q == 2 and k % 2 == 1 and q0 > 0.72 and q1 > 0.72:
						b.set_col(Color.WHITE, G, fposmod(k * 0.37, 1.0))
					var y := func(yy: float, qq: float) -> float: return 0.55 + (yy - 0.55) * (0.35 + 0.65 * qq)
					b.quad(Vector3(x0, y.call(a.y, q0), sg * a.x * q0), Vector3(x1, y.call(a.y, q1), sg * a.x * q1), Vector3(x1, y.call(c.y, q1), sg * c.x * q1), Vector3(x0, y.call(c.y, q0), sg * c.x * q0), Vector3(0, nn.y, sg * nn.x))
		for x: float in [-7.9, 7.9]:
			var qq: float = quer.call(0.0 if x < 0 else 1.0)
			b.set_col(Color("2f3550") if qq > 0.9 else ROT, LK)
			b.box(Vector3(x, 1.0 + 0.7 * qq, 0), Vector3(0.3, 1.0 + 1.6 * qq, 2.4 * qq), 0.1, true)
		if v != 1:
			var sg := 1.0 if v == 0 else -1.0
			b.set_col(Color("25304a"), LK)
			b.ball(Vector3(sg * 5.4, 2.35, 0), Vector3(1.5, 0.75, 0.95), 12, 7)
			for z: float in [-0.35, 0.35]:
				b.set_col(Color("fff3cf") if v == 0 else Color("ff3a2f"), N, 2.6)
				b.ball(Vector3(sg * 8.0, 1.05, z), Vector3(0.1, 0.13, 0.16), 8, 5)
		b.set_col(Color("3a4054"))
		b.box(Vector3(0, 0.45, 0), Vector3(14.0, 0.5, 2.0), 0.05, true)
		for x: float in [-5.5, -4.1, 4.1, 5.5]:
			for z: float in [-0.9, 0.9]:
				b.tube(Vector3(x, 0.35, z - 0.1), Vector3(x, 0.35, z + 0.1), 0.38, 0.38, 10)
	)


## Eisenbahnviadukt: ein Bogen, 14 m entlang x, Schwellenhöhe y = 0, Pfeiler bis -30
static func viaduktbogen() -> ArrayMesh:
	return _hol("viadukt", func(b: StilMesh) -> void:
		var st := Color("eac9a0")
		var st2 := Color("d9ae84")
		var r := 5.6
		for z: float in [-2.3, 2.3]:
			var nn := Vector3(0, 0, signf(z))
			var seg := 14
			for k in seg:
				var a0 := PI * k / seg
				var a1 := PI * (k + 1) / seg
				var p0 := Vector3(-cos(a0) * r, -7.4 + sin(a0) * r, z)
				var p1 := Vector3(-cos(a1) * r, -7.4 + sin(a1) * r, z)
				var x0 := -7.0 if k == 0 else p0.x
				var x1 := 7.0 if k == seg - 1 else p1.x
				b.set_col(st)
				b.quad(p0, p1, Vector3(x1, -0.6, z), Vector3(x0, -0.6, z), nn)
				# Bogensteine
				b.set_col(st2 if k % 2 == 0 else Color("f6ddba"))
				var o0 := Vector3(-cos(a0) * (r + 0.75), -7.4 + sin(a0) * (r + 0.75), z + nn.z * 0.1)
				var o1 := Vector3(-cos(a1) * (r + 0.75), -7.4 + sin(a1) * (r + 0.75), z + nn.z * 0.1)
				b.quad(p0 + nn * 0.1, p1 + nn * 0.1, o1, o0, nn)
			b.set_col(CREME)
			b.box(Vector3(0, -0.35, z + nn.z * 0.15), Vector3(14.0, 0.5, 0.6), 0.06, true)
			b.set_col(Color("3f5f78"))
			for k in 7:
				b.tube(Vector3(-6 + k * 2.0, -0.1, z), Vector3(-6 + k * 2.0, 0.9, z), 0.05, 0.05, 4)
			b.tube(Vector3(-7, 0.9, z), Vector3(7, 0.9, z), 0.05, 0.05, 4)
		for k in 14:      # Laibung
			var a0 := PI * k / 14
			var a1 := PI * (k + 1) / 14
			var nn := Vector3(cos((a0 + a1) * 0.5), -sin((a0 + a1) * 0.5), 0)
			b.set_col(st2)
			b.quad(Vector3(-cos(a0) * r, -7.4 + sin(a0) * r, -2.3), Vector3(-cos(a1) * r, -7.4 + sin(a1) * r, -2.3), Vector3(-cos(a1) * r, -7.4 + sin(a1) * r, 2.3), Vector3(-cos(a0) * r, -7.4 + sin(a0) * r, 2.3), nn)
		b.set_col(st)
		b.box(Vector3(-7.0, -18.7, 0), Vector3(2.8, 22.6, 4.8), 0.12)
		b.set_col(CREME)
		b.box(Vector3(-7.0, -7.4, 0), Vector3(3.2, 0.5, 5.2), 0.08, true)
		b.set_col(Color("a58f80"))
		b.box(Vector3(0, -0.35, 0), Vector3(14.0, 0.4, 4.2), 0.0)
		b.set_col(Color("7a5a48"))
		for k in 14:
			b.box(Vector3(-6.5 + k, -0.1, 0), Vector3(0.3, 0.14, 2.6))
		b.set_col(Color("8d99a5"), LK)
		for z: float in [-0.75, 0.75]:
			b.box(Vector3(0, 0.03, z), Vector3(14.0, 0.14, 0.12))
	)


static func tunnelportal() -> ArrayMesh:      # Bahntunnel, Öffnung schaut nach -x
	return _hol("bahnportal", func(b: StilMesh) -> void:
		b.m = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
		b.set_col(Color("eac9a0"))
		b.box(Vector3(0, 1.5, 1.2), Vector3(13, 13, 2.2), 0.2, true)
		b.set_col(CREME)
		b.box(Vector3(0, 8.1, 1.0), Vector3(13.8, 0.7, 2.8), 0.12, true)
		b.set_col(Color("1d1b2a"))
		b.poly(StilMesh.bogen(0, -0.4, 5.6, 3.2, 12), 0.05, -1.0)
		for k in 13:
			var a := PI * (k + 0.5) / 13
			b.set_col(Color("d9ae84") if k % 2 == 0 else Color("f6ddba"))
			b.m = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO) * Transform3D(Basis(Vector3(0, 0, 1), a), Vector3(cos(a) * 3.2, 2.8 + sin(a) * 3.2, 0))
			b.box(Vector3.ZERO, Vector3(0.95, 0.76, 0.5), 0.06, true)
		b.m = Transform3D.IDENTITY
	)


static func traktor() -> ArrayMesh:
	return _hol("traktor", func(b: StilMesh) -> void:
		b.set_col(Color("3aa655"), LK)
		b.box(Vector3(1.0, 1.35, 0), Vector3(2.2, 0.9, 1.0), 0.2, true)
		b.box(Vector3(-0.7, 1.2, 0), Vector3(1.6, 0.7, 1.3), 0.12, true)
		b.set_col(CREME, LK)
		b.box(Vector3(-0.75, 3.0, 0), Vector3(1.9, 0.2, 1.7), 0.07, true)
		b.set_col(Color.WHITE, G, 0.2)
		for sg: float in [-1.0, 1.0]:
			b.quad(Vector3(-1.5, 1.6, sg * 0.72), Vector3(0.05, 1.6, sg * 0.72), Vector3(-0.05, 2.9, sg * 0.72), Vector3(-1.45, 2.9, sg * 0.72), Vector3(0, 0, sg))
		b.quad(Vector3(0.05, 1.7, -0.7), Vector3(0.05, 1.7, 0.7), Vector3(-0.05, 2.9, 0.7), Vector3(-0.05, 2.9, -0.7), Vector3.RIGHT)
		b.set_col(Color("3a4054"))
		b.tube(Vector3(1.4, 1.8, 0.3), Vector3(1.4, 2.8, 0.3), 0.08, 0.07, 7)
		_lichter(b, 2.12, -1.5, 1.4, 0.36)
		for sg: float in [-1.0, 1.0]:
			_rad(b, Vector3(-0.8, 0.95, sg * 0.95), 0.95, 0.5)
			_rad(b, Vector3(1.4, 0.55, sg * 0.75), 0.55, 0.32)
		# Anhänger mit Heu
		b.set_col(HOLZ)
		b.box(Vector3(-4.6, 1.05, 0), Vector3(4.2, 0.25, 2.2), 0.05, true)
		b.tube(Vector3(-1.5, 0.8, 0), Vector3(-2.6, 0.95, 0), 0.07, 0.07, 5)
		var r := _rng(8)
		for k in 11:
			b.set_col(Color("f0c45c").darkened(r.randf() * 0.14))
			b.ball(Vector3(-6.2 + (k % 4) * 1.05, 1.6 + (k / 4) * 0.55, (k % 3 - 1) * 0.55), Vector3(0.85, 0.6, 0.7), 8, 6)
		for x: float in [-5.8, -3.4]:
			for z: float in [-1.0, 1.0]:
				_rad(b, Vector3(x, 0.5, z), 0.5, 0.3)
	)


static func zeppelin() -> ArrayMesh:
	return _hol("zeppelin", func(b: StilMesh) -> void:
		var pr: Array = []
		for k in 15:
			var t := k / 14.0
			pr.append([-17.0 + 34.0 * t, 5.4 * pow(sin(PI * clampf(0.02 + t * 0.96, 0, 1)), 0.62)])
		var seg := 16
		for k in 14:
			for q in seg:
				var a0 := q * TAU / seg
				var a1 := (q + 1) * TAU / seg
				b.set_col(CREME if q % 4 < 2 else ORANGE, LK)
				if k > 11: b.set_col(ROT, LK)
				var p := func(e: Array, a: float) -> Vector3: return Vector3(e[0], cos(a) * e[1], sin(a) * e[1])
				var n := func(a: float) -> Vector3: return Vector3((float(k) - 6.5) * 0.08, cos(a), sin(a)).normalized()
				b.quad_n(p.call(pr[k], a0), p.call(pr[k + 1], a0), p.call(pr[k + 1], a1), p.call(pr[k], a1), n.call(a0), n.call(a0), n.call(a1), n.call(a1))
		for k in 4:
			b.m = Transform3D(Basis(Vector3.RIGHT, k * PI * 0.5 + PI * 0.25), Vector3.ZERO)
			b.set_col(ROT, LK)
			for z: float in [-0.12, 0.12]:
				b.quad(Vector3(-10.5, 3.6, z), Vector3(-16, 1.4, z), Vector3(-18, 6.4, z), Vector3(-14, 7.0, z), Vector3(0, 0, signf(z)))
		b.m = Transform3D.IDENTITY
		b.set_col(ROT, LK)
		b.box(Vector3(2, -5.9, 0), Vector3(7, 1.5, 2.2), 0.4, true)
		b.set_col(Color.WHITE, G, 0.3)
		for sg: float in [-1.0, 1.0]:
			for k in 5:
				b.quad(Vector3(-0.8 + k * 1.2, -6.0, sg * 1.13), Vector3(0.1 + k * 1.2, -6.0, sg * 1.13), Vector3(0.1 + k * 1.2, -5.4, sg * 1.13), Vector3(-0.8 + k * 1.2, -5.4, sg * 1.13), Vector3(0, 0, sg))
		b.set_col(Color("2f3a66"))
		for sg: float in [-1.0, 1.0]:
			b.m = Transform3D(Basis(Vector3.UP, 0.0 if sg < 0 else PI), Vector3(0, 0, 0))
			StilHaus.schrift(b, "KURVENFIEBER", Vector3(0, 0.0, -5.42), 2.4)
		b.m = Transform3D.IDENTITY
	)


## Doppeldecker mit Schleppbanner
static func flieger() -> ArrayMesh:
	return _hol("flieger", func(b: StilMesh) -> void:
		b.set_col(ROT, LK)
		b.ball(Vector3.ZERO, Vector3(2.6, 0.62, 0.55), 14, 9)
		b.set_col(CREME, LK)
		b.tube(Vector3(2.0, 0, 0), Vector3(2.7, 0, 0), 0.55, 0.4, 12)
		b.set_col(Color("ffb627"), LK)
		for y: float in [-0.35, 1.15]:
			b.box(Vector3(0.7, y, 0), Vector3(1.3, 0.12, 7.6), 0.05, true)
		b.box(Vector3(-2.4, 0.2, 0), Vector3(0.8, 0.1, 2.6), 0.04, true)
		b.box(Vector3(-2.5, 0.7, 0), Vector3(0.8, 1.1, 0.1), 0.04, true)
		b.set_col(CREME)
		for z: float in [-2.6, 2.6]:
			for x: float in [0.35, 1.05]:
				b.tube(Vector3(x, -0.35, z), Vector3(x, 1.15, z), 0.05, 0.05, 5)
		b.box(Vector3(2.85, 0, 0), Vector3(0.05, 2.3, 0.2), 0.02, true)
		b.box(Vector3(2.85, 0, 0), Vector3(0.05, 0.2, 2.3), 0.02, true)
		for sg: float in [-1.0, 1.0]:
			_rad(b, Vector3(1.0, -1.1, sg * 0.7), 0.34, 0.2)
		b.set_col(Color("5a4a5e"))
		b.tube(Vector3(-2.7, 0, 0), Vector3(-7.0, 0, 0), 0.03, 0.03, 4)
		for k in 14:
			b.set_col(CREME, S)
			var x0 := -7.0 - k * 1.3
			for z: float in [-0.03, 0.03]:
				b.tri(Vector3(x0, 1.1, z), Vector3(x0 - 1.3, 1.1, z), Vector3(x0 - 1.3, -1.1, z), Vector3(0, 0, signf(z)), Vector3(0, 0, signf(z)), Vector3(0, 0, signf(z)))
				b.tri(Vector3(x0, 1.1, z), Vector3(x0 - 1.3, -1.1, z), Vector3(x0, -1.1, z), Vector3(0, 0, signf(z)), Vector3(0, 0, signf(z)), Vector3(0, 0, signf(z)))
		b.set_col(ROT)
		for sg: float in [-1.0, 1.0]:
			b.m = Transform3D(Basis(Vector3.UP, 0.0 if sg < 0 else PI), Vector3(-16.1, 0, 0))
			StilHaus.schrift(b, "GAS GEBEN!", Vector3(0, 0, -0.08), 1.7)
		b.m = Transform3D.IDENTITY
	)


# =====================================================================
#                        AUTOBAHN-AUSSTATTUNG
# =====================================================================
static func _pfeil(b: StilMesh, p: Vector3, g: float, w: float) -> void:
	var m0 := b.m
	b.m = m0 * Transform3D(Basis(Vector3(0, 0, 1), w), p)
	b.box(Vector3(0, -0.25 * g, 0), Vector3(0.24 * g, 0.75 * g, 0.05))
	b.tri(Vector3(-0.38 * g, 0.05 * g, -0.03), Vector3(0.38 * g, 0.05 * g, -0.03), Vector3(0, 0.6 * g, -0.03), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1))
	b.m = m0


## Schilderbrücke: lesbar von -z (Fahrer fährt nach +z). l/r = Abstand der Füße, tafeln = [[x, Breite, Zeile1, Zeile2, Pfeilwinkel, Farbe]]
static func schilderbruecke(key: String, l: float, r: float, tafeln: Array) -> ArrayMesh:
	return _hol("sbr" + key, func(b: StilMesh) -> void:
		var y := 7.6
		b.set_col(Color("e9eff4"), LK)
		for x: float in [-l, r]:
			b.lathe(Vector3(x, -0.4, 0), [Vector2(0.7, 0), Vector2(0.7, 0.9), Vector2(0.34, 1.2), Vector2(0.28, y + 1.4), Vector2(0, y + 1.5)], 12)
			b.set_col(ORANGE)
			b.lathe(Vector3(x, 1.4, 0), [Vector2(0.37, 0), Vector2(0.37, 0.7)], 12)
			b.set_col(Color("e9eff4"), LK)
		var w := l + r
		var nn := int(w / 1.5)
		for q: Vector2 in [Vector2(y, -0.35), Vector2(y, 0.35), Vector2(y + 1.1, -0.35), Vector2(y + 1.1, 0.35)]:
			b.tube(Vector3(-l, q.x, q.y), Vector3(r, q.x, q.y), 0.09, 0.09, 6)
		for k in nn:
			var x0 := -l + w * k / nn
			var x1 := -l + w * (k + 1) / nn
			for z: float in [-0.35, 0.35]:
				b.tube(Vector3(x0, y if k % 2 == 0 else y + 1.1, z), Vector3(x1, y + 1.1 if k % 2 == 0 else y, z), 0.05, 0.05, 4)
		for t: Array in tafeln:
			var c := Vector3(-float(t[0]), y + 0.7, -0.62)      # lesbar von -z: rechts ist -x
			var bw: float = t[1]
			b.set_col(CREME)
			b.box(c, Vector3(bw, 3.0, 0.16), 0.12, true)
			b.set_col(t[5])
			b.box(c + Vector3(0, 0, -0.06), Vector3(bw - 0.22, 2.78, 0.14), 0.1, true)
			b.set_col(CREME, N, 1.0)
			StilHaus.schrift(b, t[2], c + Vector3(-0.0 if t[4] == null else -0.55, 0.62, -0.17), 0.78)
			StilHaus.schrift(b, t[3], c + Vector3(-0.0 if t[4] == null else -0.55, -0.62, -0.17), 0.6)
			if t[4] != null:
				_pfeil(b, c + Vector3(bw * 0.5 - 0.75, 0, -0.18), 1.5, t[4])
	)


static func leitpfosten() -> ArrayMesh:
	return _hol("pfosten", func(b: StilMesh) -> void:
		b.set_col(Color("fffdf5"))
		b.box(Vector3(0, 0.5, 0), Vector3(0.16, 1.1, 0.12), 0.03)
		b.set_col(Color("2c2f42"))
		b.box(Vector3(0, 0.8, 0), Vector3(0.17, 0.24, 0.13))
		b.set_col(ORANGE, N, 2.2)
		b.box(Vector3(0, 0.8, 0), Vector3(0.09, 0.17, 0.15))
	)


static func kurventafel() -> ArrayMesh:      # roter Pfeil, zeigt nach +x (für den Fahrer aus -z nach links)
	return _hol("ktafel", func(b: StilMesh) -> void:
		b.set_col(Color("e9eff4"))
		for x: float in [-0.8, 0.8]:
			b.tube(Vector3(x, -0.4, 0.1), Vector3(x, 1.6, 0.1), 0.06, 0.06, 6)
		b.set_col(ROT)
		b.box(Vector3(0, 1.75, 0), Vector3(2.4, 1.3, 0.12), 0.08, true)
		b.set_col(CREME, N, 1.0)
		for k in 2:
			var x := -0.55 + k * 0.95
			for sg: float in [-1.0, 1.0]:
				b.quad(Vector3(x - 0.3, 1.75 + sg * 0.5, -0.08), Vector3(x + 0.05, 1.75 + sg * 0.5, -0.08), Vector3(x + 0.45, 1.75, -0.08), Vector3(x + 0.1, 1.75, -0.08), Vector3(0, 0, -1))
	)


## Autobahnlaterne: schlanker Doppelarm
static func laterne() -> ArrayMesh:
	return _hol("lat", func(b: StilMesh) -> void:
		b.set_col(Color("e9eff4"), LK)
		b.lathe(Vector3.ZERO, [Vector2(0.26, -0.4), Vector2(0.26, 0.7), Vector2(0.13, 1.0), Vector2(0.09, 8.6), Vector2(0, 8.7)], 10)
		for sg: float in [-1.0, 1.0]:
			for q in 5:
				var t0 := q / 5.0
				var t1 := (q + 1) / 5.0
				b.tube(Vector3(0, 8.2 + sin(t0 * PI * 0.5) * 0.9, sg * t0 * 2.4), Vector3(0, 8.2 + sin(t1 * PI * 0.5) * 0.9, sg * t1 * 2.4), 0.07, 0.06, 6, false)
			b.set_col(Color("fff0c9"), N, 1.5)
			b.ball(Vector3(0, 9.02, sg * 2.5), Vector3(0.16, 0.07, 0.5), 9, 5)
			b.set_col(ORANGE, LK)
			b.ball(Vector3(0, 9.12, sg * 2.5), Vector3(0.2, 0.09, 0.58), 9, 5)
			b.set_col(Color("e9eff4"), LK)
	)


## Große Werbetafel auf Stützen, lesbar von -z
static func werbetafel(v: int) -> ArrayMesh:
	return _hol("werbung%d" % v, func(b: StilMesh) -> void:
		b.set_col(Color("3f5f78"))
		for x: float in [-3.6, 0.0, 3.6]:
			b.tube(Vector3(x, -2.0, 0.5), Vector3(x, 5.0, 0.5), 0.2, 0.18, 7)
			b.tube(Vector3(x, -1.0, 2.6), Vector3(x, 4.5, 0.6), 0.12, 0.12, 5)
		b.set_col(CREME)
		b.box(Vector3(0, 7.0, 0.3), Vector3(12.0, 5.2, 0.4), 0.14, true)
		var gr: Color = [Color("e23b36"), Color("20a5b8"), Color("ffb627"), Color("7b4fd0")][v]
		b.set_col(gr)
		b.box(Vector3(0, 7.0, 0.1), Vector3(11.5, 4.7, 0.2), 0.05, true)
		b.set_col(gr.lightened(0.18))      # Sonnenstrahlen
		for k in 9:
			var a := PI * (k + 0.15) / 9.0
			var a1 := PI * (k + 0.62) / 9.0
			var f := func(w: float) -> Vector3:
				var t := minf(5.7 / maxf(absf(cos(w)), 0.01), 4.65 / maxf(sin(w), 0.01))
				return Vector3(cos(w) * t, 4.67 + sin(w) * t, -0.02)
			b.tri(Vector3(0, 4.67, -0.02), f.call(a), f.call(a1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1))
		b.set_col(CREME, N, 1.1)
		_schrift(b, ["VELA COLA", "FIEBER FM", "TURBOTTO", "ORBIT"][v], Vector3(-1.7, 7.6, -0.06), 1.7, 7.4)
		b.set_col(Color("2f3550") if v == 2 else CREME)
		_schrift(b, ["EISKALT VORNE", "100,7 VOLLGAS", "TANKT DICH VOLL", "REIFEN MIT BISS"][v], Vector3(-1.7, 5.7, -0.06), 0.72, 7.2)
		match v:      # Bild links (vom Fahrer aus rechts)
			0:
				b.set_col(Color("5a1f1f"), LK)
				b.lathe(Vector3(4.2, 5.0, -0.5), [Vector2(0.75, 0), Vector2(0.85, 1.0), Vector2(0.65, 1.8), Vector2(0.8, 2.5), Vector2(0.35, 3.6), Vector2(0.35, 4.2)], 14)
				b.set_col(CREME)
				b.lathe(Vector3(4.2, 6.1, -0.5), [Vector2(0.88, 0), Vector2(0.7, 0.75), Vector2(0.72, 1.0)], 14)
				b.set_col(ROT, LK)
				b.lathe(Vector3(4.2, 9.2, -0.5), [Vector2(0.42, 0), Vector2(0.42, 0.25), Vector2(0, 0.3)], 12)
			1:
				b.set_col(Color("2f3550"))
				b.ball(Vector3(4.2, 7.0, -0.2), Vector3(1.7, 1.7, 0.2), 20, 10)
				b.set_col(ORANGE)
				b.ball(Vector3(4.2, 7.0, -0.36), Vector3(0.7, 0.7, 0.12), 14, 7)
			2:
				b.set_col(ROT, LK)
				b.box(Vector3(4.2, 6.7, -0.4), Vector3(1.9, 3.2, 0.9), 0.25, true)
				b.set_col(CREME)
				b.box(Vector3(4.2, 7.4, -0.9), Vector3(1.3, 0.9, 0.1), 0.04, true)
			3:
				b.set_col(REIFEN)
				for k in 18:
					var a := k * TAU / 18
					b.ball(Vector3(4.2 + cos(a) * 1.35, 7.0 + sin(a) * 1.35, -0.3), Vector3(0.48, 0.48, 0.45), 8, 6)
				b.set_col(CREME, LK)
				b.ball(Vector3(4.2, 7.0, -0.3), Vector3(0.8, 0.8, 0.3), 14, 7)
		b.set_col(Color("3f5f78"))
		b.box(Vector3(0, 4.25, -0.4), Vector3(12.0, 0.12, 0.9), 0.0, true)
		for x: float in [-4.0, 0.0, 4.0]:
			b.tube(Vector3(x, 4.3, -0.8), Vector3(x, 4.3, -1.6), 0.05, 0.05, 4)
			b.set_col(Color("fff0c9"), N, 1.8)
			b.ball(Vector3(x, 4.4, -1.7), Vector3(0.3, 0.12, 0.16), 7, 5)
			b.set_col(Color("3f5f78"))
	)


# ---------- Baustelle ----------
## 0 Betonleitwand 3 m (orange/weiß), 1 Leitkegel, 2 Warnbake mit Blinklampe, 3 Pfeiltafel, 4 Bagger, 5 Walze,
## 6 Betonmischer, 7 Rohrstapel, 8 Sandhaufen, 9 Baucontainer, 10 Gerüstturm mit Plane, 11 Mischturm
static func bau(v: int) -> ArrayMesh:
	return _hol("bau%d" % v, func(b: StilMesh) -> void:
		var gelb := Color("ffbf1f")
		var kette := func(x0: float, x1: float, z: float) -> void:
			b.set_col(REIFEN)
			b.box(Vector3((x0 + x1) * 0.5, 0.5, z), Vector3(x1 - x0, 0.95, 0.7), 0.35, true)
			b.set_col(Color("8d95a5"))
			for k in 4:
				b.tube(Vector3(lerpf(x0 + 0.5, x1 - 0.5, k / 3.0), 0.45, z - 0.37), Vector3(lerpf(x0 + 0.5, x1 - 0.5, k / 3.0), 0.45, z + 0.37), 0.26, 0.26, 8)
		match v:
			0:
				for k in 2:
					b.set_col(ORANGE if k == 0 else CREME)
					var x := -0.75 + k * 1.5
					b.box(Vector3(x, 0.2, 0.35), Vector3(1.5, 0.5, 0.7), 0.06)
					b.box(Vector3(x, 0.75, 0.35), Vector3(1.5, 0.75, 0.32), 0.08)
				b.set_col(Color("8d99a5"))
				for x: float in [-1.4, 1.4]:
					b.tube(Vector3(x, 1.0, 0.35), Vector3(x, 2.7, 0.35), 0.04, 0.04, 5)
				b.set_col(ORANGE, S)
				b.quad(Vector3(-1.4, 1.25, 0.35), Vector3(1.4, 1.25, 0.35), Vector3(1.4, 2.55, 0.35), Vector3(-1.4, 2.55, 0.35), Vector3(0, 0, -1))
				b.set_col(CREME, S)
				b.quad(Vector3(-1.4, 1.75, 0.33), Vector3(1.4, 1.75, 0.33), Vector3(1.4, 2.0, 0.33), Vector3(-1.4, 2.0, 0.33), Vector3(0, 0, -1))
			1:
				b.set_col(ORANGE)
				b.box(Vector3(0, 0.04, 0), Vector3(0.6, 0.08, 0.6), 0.02)
				b.tube(Vector3(0, 0.08, 0), Vector3(0, 0.85, 0), 0.22, 0.05, 10)
				b.set_col(CREME)
				b.tube(Vector3(0, 0.33, 0), Vector3(0, 0.55, 0), 0.175, 0.127, 10, false)
			2:
				b.set_col(REIFEN)
				b.box(Vector3(0, 0.08, 0), Vector3(0.7, 0.16, 0.5), 0.04)
				for k in 5:
					b.set_col(ROT if k % 2 == 0 else CREME)
					b.box(Vector3(0, 0.35 + k * 0.26, 0), Vector3(0.36, 0.26, 0.08))
				b.set_col(Color("ffb020"), N, 3.5)
				b.ball(Vector3(0, 1.72, 0), Vector3(0.17, 0.17, 0.12), 9, 6)
			3:
				b.set_col(gelb)
				b.box(Vector3(0, 0.5, 0.6), Vector3(3.0, 0.5, 1.6), 0.08, true)
				for x: float in [-1.0, 1.0]:
					_rad(b, Vector3(x, 0.35, 1.3), 0.35, 0.2)
				b.tube(Vector3(0, 0.7, 0.6), Vector3(0, 1.8, 0.6), 0.1, 0.1, 6)
				b.set_col(Color("2c2f42"))
				b.box(Vector3(0, 3.0, 0.5), Vector3(4.2, 2.4, 0.2), 0.1, true)
				b.set_col(Color("ffb020"), N, 3.5)
				for k in 11:      # Lichtpfeil nach links (aus Fahrersicht: +x)
					var q: Vector2 = [Vector2(-1.5, 0), Vector2(-1.0, 0), Vector2(-0.5, 0), Vector2(0, 0), Vector2(0.5, 0), Vector2(1.0, 0), Vector2(1.5, 0), Vector2(1.05, 0.4), Vector2(0.6, 0.8), Vector2(1.05, -0.4), Vector2(0.6, -0.8)][k]
					b.ball(Vector3(q.x, 3.0 + q.y, 0.36), Vector3(0.17, 0.17, 0.08), 8, 5)
			4:
				for z: float in [-1.1, 1.1]:
					kette.call(-1.9, 1.9, z)
				b.set_col(gelb, LK)
				b.box(Vector3(-0.3, 1.75, 0), Vector3(3.6, 1.2, 2.5), 0.25, true)
				b.box(Vector3(0.6, 2.8, 0.55), Vector3(1.5, 1.5, 1.2), 0.18, true)
				b.set_col(Color.WHITE, G, 0.2)
				b.quad(Vector3(1.37, 2.4, 0.1), Vector3(1.37, 2.4, 1.0), Vector3(1.37, 3.35, 1.0), Vector3(1.37, 3.35, 0.1), Vector3.RIGHT)
				b.quad(Vector3(0.0, 2.4, 1.17), Vector3(1.2, 2.4, 1.17), Vector3(1.2, 3.35, 1.17), Vector3(0.0, 3.35, 1.17), Vector3.BACK)
				b.set_col(gelb, LK)
				for q: Array in [[Vector3(1.2, 1.9, -0.5), Vector3(4.0, 5.2, -0.5), 0.34, 0.3], [Vector3(4.0, 5.2, -0.5), Vector3(6.6, 3.2, -0.5), 0.3, 0.22]]:
					b.tube(q[0], q[1], q[2], q[3], 8)
				b.set_col(Color("8d95a5"), LK)
				b.tube(Vector3(1.6, 1.8, -0.5), Vector3(3.0, 3.7, -0.5), 0.12, 0.09, 7)
				b.tube(Vector3(3.6, 5.6, -0.5), Vector3(5.6, 4.6, -0.5), 0.1, 0.08, 7)
				b.set_col(Color("3a4054"), LK)
				b.ball(Vector3(6.6, 2.5, -0.5), Vector3(0.75, 0.75, 0.8), 10, 7)
				for k in 4:
					b.tube(Vector3(7.0, 2.1, -1.05 + k * 0.36), Vector3(6.6, 1.55, -1.05 + k * 0.36), 0.1, 0.02, 5)
				b.set_col(ORANGE, N, 3.0)
				b.ball(Vector3(0.6, 3.7, 0.55), Vector3(0.16, 0.18, 0.16), 8, 5)
			5:
				b.set_col(gelb, LK)
				b.box(Vector3(-0.6, 1.4, 0), Vector3(2.8, 1.0, 1.7), 0.2, true)
				b.set_col(CREME)
				b.box(Vector3(-0.4, 3.0, 0), Vector3(2.0, 0.16, 1.8), 0.05, true)
				for x: float in [-1.2, 0.4]:
					for z: float in [-0.75, 0.75]:
						b.tube(Vector3(x, 1.8, z), Vector3(x, 3.0, z), 0.05, 0.05, 5)
				b.set_col(Color("8d95a5"), LK)
				b.tube(Vector3(1.7, 0.8, -1.0), Vector3(1.7, 0.8, 1.0), 0.8, 0.8, 18)
				b.set_col(gelb, LK)
				b.tube(Vector3(1.7, 0.8, -1.05), Vector3(1.7, 0.8, 1.05), 0.3, 0.3, 10)
				for z: float in [-0.85, 0.85]:
					_rad(b, Vector3(-1.3, 0.7, z), 0.7, 0.4)
			6:
				b.set_col(Color.WHITE, A)
				b.box(Vector3(2.9, 1.7, 0), Vector3(1.8, 2.1, 2.2), 0.28, true)
				b.set_col(Color.WHITE, G, 0.2)
				b.quad(Vector3(3.82, 1.8, -0.9), Vector3(3.82, 1.8, 0.9), Vector3(3.82, 2.55, 0.9), Vector3(3.82, 2.55, -0.9), Vector3.RIGHT)
				b.set_col(Color("3a4054"))
				b.box(Vector3(-0.6, 0.9, 0), Vector3(6.0, 0.35, 1.4), 0.05, true)
				b.m = Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5 + 0.25), Vector3(1.6, 2.2, 0))
				for k in 6:
					b.set_col(CREME if k % 2 == 0 else ORANGE, LK)
					var pr := [0.7, 1.35, 1.55, 1.5, 1.2, 0.8, 0.5]
					b.lathe(Vector3(0, k * 0.8, 0), [Vector2(pr[k], 0), Vector2(pr[k + 1], 0.8)], 16)
				b.m = Transform3D.IDENTITY
				for x: float in [-2.6, -1.4, 2.9]:
					for z: float in [-0.95, 0.95]:
						_rad(b, Vector3(x, 0.52, z), 0.52, 0.36)
			7:
				for q: Vector2 in [Vector2(-1.3, 0.62), Vector2(0, 0.62), Vector2(1.3, 0.62), Vector2(-0.65, 1.72), Vector2(0.65, 1.72), Vector2(0, 2.8)]:
					b.set_col(Color("cfd6dc"))
					b.tube(Vector3(-2.5, q.y, q.x), Vector3(2.5, q.y, q.x), 0.62, 0.62, 14, false)
					b.set_col(Color("5b6474"))
					for x: float in [-2.45, 2.45]:
						b.m = Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(x, q.y, q.x))
						b.lathe(Vector3.ZERO, [Vector2(0.5, 0), Vector2(0.0, 0.01)], 14)
						b.m = Transform3D.IDENTITY
			8:
				var nz := FastNoiseLite.new()
				nz.frequency = 1.1
				b.set_col(Color("f0c98c"))
				b.ball(Vector3.ZERO, Vector3(4.2, 2.6, 3.6), 20, 12, func(d: Vector3) -> float: return 0.85 + 0.15 * absf(d.y) + nz.get_noise_3dv(d * 2.0) * 0.16)
				b.set_col(Color("e2b275"))
				b.ball(Vector3(3.2, 0, 1.4), Vector3(2.4, 1.5, 2.2), 14, 8, func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 2.0 + Vector3(4, 0, 0)) * 0.2)
			9:
				for e in 2:
					b.set_col(Color.WHITE, A)
					b.m = Transform3D(Basis.IDENTITY, Vector3(0.0 if e == 0 else 0.4, e * 2.7, 0))
					b.box(Vector3(0, 1.35, 1.25), Vector3(6.0, 2.6, 2.5), 0.07, true)
					b.nur_fein = true
					b.set_col(Color(0.85, 0.85, 0.85), A)
					for k in 14:
						b.box(Vector3(-2.75 + k * 0.42, 1.35, -0.01), Vector3(0.12, 2.3, 0.05))
					b.nur_fein = false
					b.set_col(CREME)
					b.box(Vector3(-1.2, 1.55, -0.04), Vector3(1.9, 1.15, 0.1), 0.03, true)
					b.set_col(Color.WHITE, G, 0.5 + e * 0.2)
					b.quad(Vector3(-2.0, 1.1, -0.11), Vector3(-0.4, 1.1, -0.11), Vector3(-0.4, 2.0, -0.11), Vector3(-2.0, 2.0, -0.11), Vector3(0, 0, -1))
					b.set_col(CREME)
					b.box(Vector3(1.7, 1.1, -0.04), Vector3(1.0, 2.05, 0.08), 0.02)
				b.m = Transform3D.IDENTITY
			10:
				for e in 5:
					b.set_col(HOLZ)
					b.box(Vector3(0, e * 2.1, 0.8), Vector3(7.0, 0.12, 1.5), 0.0, true)
				b.set_col(Color("8d99a5"))
				for x: float in [-3.4, -1.1, 1.1, 3.4]:
					for z: float in [0.1, 1.5]:
						b.tube(Vector3(x, -0.4, z), Vector3(x, 9.6, z), 0.06, 0.06, 5)
				for e in 4:
					b.tube(Vector3(-3.4 if e % 2 == 0 else 3.4, e * 2.1, 0.08), Vector3(3.4 if e % 2 == 0 else -3.4, (e + 1) * 2.1, 0.08), 0.045, 0.045, 4)
					for y: float in [0.55, 1.05]:
						b.tube(Vector3(-3.4, e * 2.1 + y, 0.08), Vector3(3.4, e * 2.1 + y, 0.08), 0.04, 0.04, 4)
				b.set_col(Color("20a5b8"), S)
				b.quad(Vector3(-3.4, 4.3, -0.02), Vector3(1.1, 4.3, -0.02), Vector3(1.1, 9.4, -0.02), Vector3(-3.4, 9.4, -0.02), Vector3(0, 0, -1))
				b.set_col(CREME)
				_schrift(b, "NOVA", Vector3(-1.15, 7.2, -0.1), 1.3, 3.9)
				_schrift(b, "BAUT FÜR DICH", Vector3(-1.15, 5.7, -0.1), 0.55, 3.9)
			11:
				for k in 3:
					var x := -4.2 + k * 4.2
					b.set_col(Color("e9eff4") if k != 1 else ORANGE, LK)
					b.lathe(Vector3(x, 5.0, 0), [Vector2(0.4, 0), Vector2(1.8, 2.4), Vector2(1.8, 8.0), Vector2(1.2, 9.0), Vector2(0, 9.4)], 16)
					b.set_col(Color("3f5f78"))
					for q in 4:
						var a := q * PI * 0.5 + PI * 0.25
						b.tube(Vector3(x + cos(a) * 1.7, -1, sin(a) * 1.7), Vector3(x + cos(a) * 1.7, 7.6, sin(a) * 1.7), 0.12, 0.12, 5)
				b.set_col(gelb, LK)
				b.tube(Vector3(-9, 0.4, -2.0), Vector3(-1, 5.4, -1.0), 0.35, 0.35, 8)
	)


## Turmdrehkran: Mast (v = 0) und drehender Ausleger (v = 1, Drehpunkt y = 0)
static func kran(v: int) -> ArrayMesh:
	return _hol("kran%d" % v, func(b: StilMesh) -> void:
		var gelb := Color("ffbf1f")
		var gitter := func(p: Vector3, d: Vector3, u: Vector3, w: Vector3, n: int, l: float) -> void:
			for su: float in [-1.0, 1.0]:
				for sw: float in [-1.0, 1.0]:
					b.tube(p + u * su + w * sw, p + u * su + w * sw + d * n * l, 0.1, 0.1, 5)
			for k in n:
				var a := p + d * k * l
				var c := p + d * (k + 1) * l
				var s := 1.0 if k % 2 == 0 else -1.0
				for q: float in [-1.0, 1.0]:
					b.tube(a + u * s + w * q, c - u * s + w * q, 0.06, 0.06, 4)
					b.tube(a + w * s + u * q, c - w * s + u * q, 0.06, 0.06, 4)
		b.set_col(gelb)
		if v == 0:
			gitter.call(Vector3(0, 0, 0), Vector3.UP, Vector3(0.8, 0, 0), Vector3(0, 0, 0.8), 17, 1.8)
			b.set_col(Color("c9ced6"))
			b.box(Vector3(0, 0.2, 0), Vector3(5, 1.6, 5), 0.15)
		else:
			b.set_col(CREME, LK)
			b.box(Vector3(1.4, 0.9, 1.3), Vector3(1.7, 1.8, 1.4), 0.15, true)
			b.set_col(Color.WHITE, G, 0.3)
			b.quad(Vector3(2.27, 0.5, 0.75), Vector3(2.27, 0.5, 1.85), Vector3(2.27, 1.6, 1.85), Vector3(2.27, 1.6, 0.75), Vector3.RIGHT)
			b.set_col(gelb)
			gitter.call(Vector3(0, 0, 0), Vector3.UP, Vector3(0.7, 0, 0), Vector3(0, 0, 0.7), 4, 1.8)
			gitter.call(Vector3(0.8, 1.8, 0), Vector3.RIGHT, Vector3(0, 0.55, 0), Vector3(0, 0, 0.55), 15, 2.0)
			gitter.call(Vector3(-0.8, 1.8, 0), Vector3.LEFT, Vector3(0, 0.5, 0), Vector3(0, 0, 0.55), 5, 2.0)
			b.set_col(Color("8d95a5"))
			b.box(Vector3(-9.6, 1.2, 0), Vector3(2.2, 2.4, 1.6), 0.1, true)
			b.set_col(Color("5a6070"))
			b.tube(Vector3(0, 7.2, 0), Vector3(20, 2.4, 0), 0.05, 0.05, 4)
			b.tube(Vector3(0, 7.2, 0), Vector3(-9, 2.4, 0), 0.05, 0.05, 4)
			b.tube(Vector3(22, 1.2, 0), Vector3(22, -11, 0), 0.05, 0.05, 4)
			b.set_col(ROT, LK)
			b.box(Vector3(22, -11.2, 0), Vector3(0.6, 0.7, 0.6), 0.1, true)
			b.set_col(HOLZ)
			for k in 3:
				b.box(Vector3(22, -12.6 - k * 0.3, 0), Vector3(5.0, 0.24, 1.2), 0.03, true)
			b.set_col(Color("5a6070"))
			for sg: float in [-1.0, 1.0]:
				b.tube(Vector3(22, -11.5, 0), Vector3(22 + sg * 2, -12.5, 0), 0.03, 0.03, 4)
			b.set_col(ROT, N, 3.0)
			b.ball(Vector3(0, 7.5, 0), Vector3(0.25, 0.3, 0.25), 7, 5)
	)


# ---------- Rastplatz ----------
## Tankstelle im Fünfziger-Stil: Schwingdach auf zwei Pilzstützen, Zapfsäulen. 22 x 12 m, Mitte 0
static func tankstelle() -> ArrayMesh:
	return _hol("tanke", func(b: StilMesh) -> void:
		var W2 := 12.0
		var y := func(x: float) -> float: return 5.0 + pow(absf(x) / W2, 2.0) * 1.9
		var ns := 20
		for k in ns:
			var x0 := -W2 + 2.0 * W2 * k / ns
			var x1 := -W2 + 2.0 * W2 * (k + 1) / ns
			var y0: float = y.call(x0)
			var y1: float = y.call(x1)
			b.set_col(CREME)
			b.quad(Vector3(x0, y0, -5.5), Vector3(x1, y1, -5.5), Vector3(x1, y1, 5.5), Vector3(x0, y0, 5.5), Vector3.DOWN)
			b.set_col(ROT, LK)
			b.quad(Vector3(x0, y0 + 0.6, -5.7), Vector3(x1, y1 + 0.6, -5.7), Vector3(x1, y1 + 0.6, 5.7), Vector3(x0, y0 + 0.6, 5.7), Vector3.UP)
			for z: float in [-5.7, 5.7]:
				b.set_col(ROT, LK)
				b.quad(Vector3(x0, y0, z), Vector3(x1, y1, z), Vector3(x1, y1 + 0.6, z), Vector3(x0, y0 + 0.6, z), Vector3(0, 0, signf(z)))
				b.set_col(Color("ffe9b0"), N, 2.0)
				b.quad(Vector3(x0, y0 + 0.22, z * 1.005), Vector3(x1, y1 + 0.22, z * 1.005), Vector3(x1, y1 + 0.36, z * 1.005), Vector3(x0, y0 + 0.36, z * 1.005), Vector3(0, 0, signf(z)))
		for x: float in [-5.0, 5.0]:
			b.set_col(CREME)
			b.lathe(Vector3(x, 0, 0), [Vector2(0.9, 0), Vector2(0.45, 0.5), Vector2(0.4, 3.0), Vector2(1.0, 4.4), Vector2(2.6, 5.3)], 16)
			b.set_col(Color("cfd6dc"))
			b.box(Vector3(x, 0.1, 0), Vector3(6.0, 0.25, 1.8), 0.08)
			for sx: float in [-1.9, 1.9]:
				b.set_col(ROT if sx < 0 else Color("20a5b8"), LK)
				b.box(Vector3(x + sx, 1.05, 0), Vector3(0.95, 1.7, 0.7), 0.16)
				b.set_col(CREME)
				b.box(Vector3(x + sx, 1.45, 0), Vector3(0.7, 0.5, 0.74), 0.04, true)
				b.set_col(Color("fff6dc"), N, 1.6)
				b.ball(Vector3(x + sx, 2.25, 0), Vector3(0.42, 0.42, 0.2), 12, 8)
				b.set_col(REIFEN)
				b.tube(Vector3(x + sx + 0.5, 1.5, 0.1), Vector3(x + sx + 0.7, 0.5, 0.15), 0.04, 0.04, 5)
	)


## Rasthaus "LUNA BAR" mit riesigem Donut (v = 0) oder Burger (v = 1) auf dem Dach. Front bei z = 0
static func diner(v: int) -> ArrayMesh:
	return _hol("diner%d" % v, func(b: StilMesh) -> void:
		var w := 16.0
		var d := 9.0
		b.set_col(Color("fdf3e3"))
		b.box(Vector3(0, 1.0, d * 0.5), Vector3(w, 6.0, d), 0.3)
		for q: Array in [[0.55, Color("20a5b8")], [1.0, CREME], [3.35, ROT], [3.75, CREME]]:
			b.set_col(q[1], LK)
			b.box(Vector3(0, q[0], d * 0.5), Vector3(w + 0.12, 0.34, d + 0.12), 0.1, true)
		b.set_col(Color.WHITE, G, 0.6)
		for k in 6:
			if k != 3:
				b.quad(Vector3(-7.3 + k * 2.45, 1.25, -0.02), Vector3(-5.1 + k * 2.45, 1.25, -0.02), Vector3(-5.1 + k * 2.45, 3.05, -0.02), Vector3(-7.3 + k * 2.45, 3.05, -0.02), Vector3(0, 0, -1))
		StilHaus.tuer(b, 1.15, 1.6, 2.5)
		b.set_col(ROT, LK)
		b.box(Vector3(0, 4.15, d * 0.5 - 0.5), Vector3(w + 1.6, 0.35, d + 2.0), 0.14, true)
		b.set_col(Color("ff5b8d"), N, 2.4)
		b.box(Vector3(0, 4.15, -1.02), Vector3(w + 1.5, 0.1, 0.06), 0.0, true)
		b.set_col(CREME)
		b.box(Vector3(4.6, 5.4, 0.3), Vector3(6.6, 1.7, 0.3), 0.14, true)
		b.set_col(Color("20a5b8"))
		b.box(Vector3(4.6, 5.4, 0.2), Vector3(6.3, 1.4, 0.3), 0.1, true)
		b.set_col(CREME, N, 1.8)
		_schrift(b, ["LUNA BAR", "BURGER ECK"][v], Vector3(4.6, 5.4, 0.0), 0.95, 5.7)
		var o := Vector3(-3.4, 7.3, 2.6)
		if v == 0:
			var R := 2.2
			var rr := 1.0
			for k in 26:
				for q in 12:
					var a0 := k * TAU / 26
					var a1 := (k + 1) * TAU / 26
					var b0 := q * TAU / 12
					var b1 := (q + 1) * TAU / 12
					var p := func(a: float, c: float) -> Vector3: return o + Vector3(cos(a) * (R + cos(c) * rr), sin(a) * (R + cos(c) * rr), sin(c) * rr)
					var nn := func(a: float, c: float) -> Vector3: return Vector3(cos(a) * cos(c), sin(a) * cos(c), sin(c))
					var guss := sin((b0 + b1) * 0.5) < -0.05 + 0.25 * sin(a0 * 5.0)
					b.set_col(Color("ff7fb0") if guss else Color("e0a257"), LK if guss else StilMesh.MATT)
					b.quad_n(p.call(a0, b0), p.call(a1, b0), p.call(a1, b1), p.call(a0, b1), nn.call(a0, b0), nn.call(a1, b0), nn.call(a1, b1), nn.call(a0, b1))
			var r := _rng(2)
			for k in 46:
				var a := r.randf() * TAU
				var c := r.randf_range(-2.5, -0.65)
				b.set_col([CREME, Color("ffcf3c"), Color("4fc3e8"), Color("7bd66a")][k % 4])
				var p := o + Vector3(cos(a) * (R + cos(c) * 1.03), sin(a) * (R + cos(c) * 1.03), sin(c) * 1.03)
				var t := Vector3(-sin(a + k), cos(a + k), 0) * 0.16
				b.tube(p - t, p + t, 0.05, 0.05, 5)
			b.set_col(Color("3f5f78"))
			b.box(Vector3(-3.4, 4.35, 2.6), Vector3(3.0, 0.4, 1.6), 0.08)
		else:
			b.set_col(Color("e0a04a"))
			b.lathe(o + Vector3(0, -3.0, 0), [Vector2(2.4, 0), Vector2(2.8, 0.3), Vector2(2.8, 0.8), Vector2(0, 0.85)], 20)
			b.set_col(Color("6fc24a"))
			for k in 20:
				b.ball(o + Vector3(cos(k * TAU / 20) * 2.75, -2.1 + sin(k * 2.4) * 0.1, sin(k * TAU / 20) * 2.75), Vector3(0.55, 0.14, 0.55), 8, 4)
			b.set_col(Color("7a3f28"))
			b.lathe(o + Vector3(0, -2.0, 0), [Vector2(2.6, 0), Vector2(2.95, 0.35), Vector2(2.6, 0.75), Vector2(0, 0.75)], 20)
			b.set_col(Color("ffc72e"))
			b.m = Transform3D(Basis(Vector3.UP, 0.5), o + Vector3(0, -1.2, 0))
			b.box(Vector3.ZERO, Vector3(4.6, 0.12, 4.6), 0.03, true)
			b.m = Transform3D.IDENTITY
			b.set_col(ROT, LK)
			b.lathe(o + Vector3(0, -1.1, 0), [Vector2(2.6, 0), Vector2(2.65, 0.3), Vector2(0, 0.3)], 20)
			b.set_col(Color("e8a84f"))
			b.lathe(o + Vector3(0, -0.75, 0), [Vector2(2.85, 0), Vector2(2.9, 0.4), Vector2(2.5, 1.2), Vector2(1.5, 1.8), Vector2(0, 2.0)], 22)
			b.set_col(CREME)
			for k in 34:
				var a := k * 2.4
				var q := sqrt((k + 0.5) / 34.0) * 2.3
				b.ball(o + Vector3(cos(a) * q, 1.27 - q * q * 0.165, sin(a) * q), Vector3(0.11, 0.07, 0.07), 5, 4)
	)


## Schrift, die höchstens "breit" Meter breit wird
static func _schrift(b: StilMesh, s: String, p: Vector3, hoehe: float, breit: float) -> void:
	StilHaus.schrift(b, s, p, hoehe * minf(1.0, breit / maxf(StilHaus.text(s, hoehe).get_aabb().size.x, 0.1)))


## Hoher Rasthof-Mast mit Sternen und Tafeln
static func totem() -> ArrayMesh:
	return _hol("totem", func(b: StilMesh) -> void:
		b.set_col(CREME)
		for x: float in [-1.1, 1.1]:
			b.tube(Vector3(x, -1, 0), Vector3(x, 15, 0), 0.24, 0.2, 9)
		var q := [["RASTHOF", Color("20a5b8"), 13.2, 6.4, 1.15], ["TANKEN", ROT, 10.9, 5.4, 0.95], ["ESSEN", Color("ffb627"), 8.9, 5.0, 0.95], ["PAUSE", Color("7b4fd0"), 6.9, 4.6, 0.95]]
		for t: Array in q:
			b.set_col(CREME)
			b.box(Vector3(0, t[2], 0), Vector3(t[3], 1.75, 0.55), 0.2, true)
			b.set_col(t[1])
			b.box(Vector3(0, t[2], 0), Vector3(t[3] - 0.3, 1.45, 0.66), 0.16, true)
			b.set_col(CREME, N, 1.8)
			for w in 2:
				b.m = Transform3D(Basis(Vector3.UP, w * PI), Vector3(0, t[2], 0))
				_schrift(b, t[0], Vector3(0, 0, -0.36), t[4], float(t[3]) - 0.9)
			b.m = Transform3D.IDENTITY
		b.set_col(Color("ffcf3c"), N, 2.4)
		for w: float in [-0.12, 0.12]:
			for k in 5:
				var a := PI * 0.5 + k * TAU / 5
				var a0 := a - TAU / 10
				var a1 := a + TAU / 10
				var c := Vector3(0, 16.0, w)
				var nn := Vector3(0, 0, signf(w))
				b.tri(c, c + Vector3(cos(a0), sin(a0), 0) * 0.65, c + Vector3(cos(a), sin(a), 0) * 1.6, nn, nn, nn)
				b.tri(c, c + Vector3(cos(a), sin(a), 0) * 1.6, c + Vector3(cos(a1), sin(a1), 0) * 0.65, nn, nn, nn)
	)


static func picknick() -> ArrayMesh:
	return _hol("picknick", func(b: StilMesh) -> void:
		b.set_col(Color("c98a56"))
		for k in 3:
			b.box(Vector3(0, 0.78, -0.3 + k * 0.3), Vector3(2.2, 0.08, 0.27), 0.02, true)
		for z: float in [-0.85, 0.85]:
			b.box(Vector3(0, 0.45, z), Vector3(2.2, 0.08, 0.32), 0.02, true)
		for x: float in [-0.8, 0.8]:
			b.tube(Vector3(x, 0, -0.8), Vector3(x, 0.75, 0.1), 0.05, 0.05, 5)
			b.tube(Vector3(x, 0, 0.8), Vector3(x, 0.75, -0.1), 0.05, 0.05, 5)
		b.set_col(ROT)
		b.box(Vector3(0.4, 0.87, 0), Vector3(0.45, 0.1, 0.35), 0.02)
		b.set_col(Color("7bc96f"), LK)
		b.tube(Vector3(-0.3, 0.82, 0.1), Vector3(-0.3, 1.1, 0.1), 0.05, 0.03, 6)
		# Schirm
		b.set_col(CREME)
		b.tube(Vector3(0, 0.8, 0), Vector3(0, 2.6, 0), 0.04, 0.04, 5)
		for k in 10:
			b.set_col(Color.WHITE if k % 2 == 0 else CREME, A if k % 2 == 0 else S)
			var a0 := k * TAU / 10
			var a1 := (k + 1) * TAU / 10
			b.tri(Vector3(0, 2.75, 0), Vector3(cos(a0) * 1.6, 2.2, sin(a0) * 1.6), Vector3(cos(a1) * 1.6, 2.2, sin(a1) * 1.6), Vector3.UP, Vector3(cos(a0) * 0.4, 1, sin(a0) * 0.4).normalized(), Vector3(cos(a1) * 0.4, 1, sin(a1) * 0.4).normalized())
	)


## Bauarbeiter: Figur mit Helm und Warnweste
static func arbeiter() -> ArrayMesh:
	return _hol("arbeiter", func(b: StilMesh) -> void:
		b.set_col(Color("3f4a78"))
		for sg: float in [-1.0, 1.0]:
			b.tube(Vector3(sg * 0.12, 0.05, 0), Vector3(sg * 0.12, 0.65, 0), 0.09, 0.12, 8)
		b.set_col(ORANGE)
		b.lathe(Vector3(0, 0.6, 0), [Vector2(0.21, 0), Vector2(0.28, 0.1), Vector2(0.28, 0.42), Vector2(0.18, 0.62), Vector2(0.0, 0.66)], 12)
		b.set_col(Color("fff48a"), N, 0.8)
		b.lathe(Vector3(0, 0.82, 0), [Vector2(0.295, 0), Vector2(0.295, 0.09)], 12)
		b.set_col(Color("f2c09a"))
		b.ball(Vector3(0, 1.47, 0), Vector3(0.24, 0.26, 0.23), 12, 9)
		b.set_col(Color("ffd21f"), LK)
		b.lathe(Vector3(0, 1.55, 0), [Vector2(0.36, 0), Vector2(0.28, 0.03), Vector2(0.26, 0.17), Vector2(0.12, 0.27), Vector2(0, 0.28)], 14)
		b.set_col(Color("22202e"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(sg * 0.09, 1.46, -0.215), Vector3(0.03, 0.045, 0.02), 6, 4)
		for sg: float in [-1.0, 1.0]:
			var i0 := b.v.size()
			b.set_col(ORANGE)
			b.tube(Vector3(sg * 0.24, 1.1, 0), Vector3(sg * 0.44, 1.38, -0.05), 0.085, 0.07, 7)
			b.set_col(Color("f2c09a"))
			b.tube(Vector3(sg * 0.44, 1.38, -0.05), Vector3(sg * 0.42, 1.78, -0.05), 0.065, 0.055, 7)
			for i in range(i0, b.v.size()):
				b.uv[i] = Vector2(0, clampf((b.v[i].y - 1.1) / 0.7, 0.0, 1.0))
	)
