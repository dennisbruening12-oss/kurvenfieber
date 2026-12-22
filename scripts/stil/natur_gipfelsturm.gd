class_name NaturGipfel
extends RefCounted
## Formen für die Strecke Gipfelsturm: Tannen, Lärchen, Felsen, Eis, Berghäuser, Seilbahn und Bergtiere.
## Bewegung der Tiere: shaders/stil/gipfel_leben.gdshader (vorwärts = +X). Material sonst: Stil.mat().

const L := StilMesh.LAUB
const A := StilMesh.AKZENT
const N := StilMesh.NEON
const S := StilMesh.STOFF
const LK := StilMesh.LACK
const W := StilMesh.WAND
const G := StilMesh.GLAS
const SCHNEE := Color("f8fcff")
const SCHNEE_S := Color("cfe3f8")


static func _hol(key: String, f: Callable) -> ArrayMesh:
	return StilNatur._hol("g_" + key, f)


## Bauteile, die der Shader weit vom Ursprung wegbewegt, brauchen einen größeren Sichtkasten
static func _weit(m: ArrayMesh, r: float, h: float) -> ArrayMesh:
	m.custom_aabb = AABB(Vector3(-r, -h, -r), Vector3(r, h, r) * 2.0)
	return m


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


## Allen Ecken seit Stand (i0, f0) die Bewegungs-Kennung geben (UV.y), auch in der Fernfassung
static func _kopf(b: StilMesh, i0: int, f0: int) -> void:
	for i in range(i0, b.v.size()):
		b.uv[i] = Vector2(b.uv[i].x, 1.0)
	for i in range(f0, b.fern.v.size()):
		b.fern.uv[i] = Vector2(b.fern.uv[i].x, 1.0)


# ---------- Bäume ----------
## v 0..3 grün, 4..7 verschneit, 8..11 goldene Lärche
static func tanne(v: int) -> ArrayMesh:
	return _hol("tanne%d" % v, func(b: StilMesh) -> void:
		var r := _rng(300 + v)
		var weiss := v >= 4 and v < 8
		var gold := v >= 8
		var h: float = [8.5, 11.0, 6.5, 13.5][v % 4]
		var br: float = [2.3, 2.5, 2.0, 2.7][v % 4]
		var st: int = [6, 7, 5, 8][v % 4]
		b.set_col(Color("6a4a3a"))
		b.tube(Vector3(0, -0.6, 0), Vector3(0, h * 0.4, 0), 0.24, 0.13, 7)
		var gr := Color("1f6b52").lerp(Color("3c8a4e"), r.randf())
		if gold:
			gr = Color("e8932a").lerp(Color("f7bb3c"), r.randf())
			br *= 0.86
		for t in st:
			var u := float(t) / st
			var y0 := h * (0.13 + 0.72 * u)
			var y1 := y0 + h * 0.27 * (1.0 - u * 0.35)
			var rr := br * (1.0 - u * 0.82)
			var nl := 11 - t / 2
			var dr := r.randf() * TAU
			var c := gr.lightened(u * 0.12 + r.randf() * (0.16 if gold else 0.05))
			b.fern.m = b.m
			b.fern.set_col(c, L)
			b.fern.tube(Vector3(0, y0, 0), Vector3(0, y1, 0), rr, 0.0, 6, false)
			if weiss:
				b.fern.set_col(SCHNEE, L)
				b.fern.tube(Vector3(0, y0 + (y1 - y0) * 0.24, 0), Vector3(0, y1 + 0.12, 0), rr * 0.82, 0.0, 6, false)
			b.nur_fein = true
			var top := Vector3(0, y1, 0)
			for k in nl:
				var a := dr + k * TAU / nl
				var da := TAU / nl * 0.5
				var len := rr * r.randf_range(0.9, 1.12)
				var sp := Vector3(cos(a) * len, y0 - 0.18 * rr, sin(a) * len)
				var le := Vector3(cos(a - da) * len * 0.66, y0 + 0.3 * rr, sin(a - da) * len * 0.66)
				var ri := Vector3(cos(a + da) * len * 0.66, y0 + 0.3 * rr, sin(a + da) * len * 0.66)
				var na := Vector3(cos(a), 0.75, sin(a)).normalized()
				var nle := Vector3(cos(a - da), 0.35, sin(a - da)).normalized()
				var nr := Vector3(cos(a + da), 0.35, sin(a + da)).normalized()
				var w0 := Vector2(0, 0.12 * u)
				var w1 := Vector2(1, 0.12 + 0.3 * u)
				b.set_col(c.darkened(0.08 if k % 2 == 0 else 0.0), L)
				b.tri(top, le, sp, na, nle, na, w0, w1, w1)
				b.tri(top, sp, ri, na, na, nr, w0, w1, w1)
				if weiss:
					# Schneekissen auf jedem Ast
					var q := 0.78 + r.randf() * 0.12
					var he := Vector3(0, 0.13, 0)
					b.set_col(SCHNEE if k % 3 != 0 else SCHNEE_S, L)
					var s2 := top.lerp(sp, q) + he + Vector3(0, 0.1, 0)
					var l2 := top.lerp(le, q * 0.92) + he
					var r2 := top.lerp(ri, q * 0.92) + he
					b.tri(top + he, l2, s2, na, nle, na, w0, w1, w1)
					b.tri(top + he, s2, r2, na, na, nr, w0, w1, w1)
			b.nur_fein = false
	)


## Goldene Herbstlärche: gleiche Bauart wie die Tanne, luftiger und in Gold
static func laerche(v: int) -> ArrayMesh:
	return tanne(8 + v)


## Alpenblumen: 0 Enzian (blau), 1 Alpenrose (pink), 2 Edelweiß/Margeriten, 3 Arnika (gelb)
static func blumen(v: int) -> ArrayMesh:
	return _hol("blumen%d" % v, func(b: StilMesh) -> void:
		var r := _rng(360 + v)
		var fb: Color = [Color("3f3fe0"), Color("f0357c"), Color("ffffff"), Color("ffc21f")][v]
		for k in 9:
			var a := k * 2.4
			var p := Vector3(cos(a), 0, sin(a)) * sqrt(k / 9.0) * 0.85
			b.set_col(Color("4c9a3c").lightened(r.randf() * 0.2), L)
			var rip := [p, p + Vector3(cos(a) * 0.1, 0.22, sin(a) * 0.1), p + Vector3(cos(a) * 0.32, 0.3, sin(a) * 0.32)]
			b.blatt(rip, [0.09, 0.1, 0.01], Vector3(-sin(a), 0, cos(a)), 0.3)
			var h := r.randf_range(0.32, 0.6)
			b.tube(p, p + Vector3(0, h, 0), 0.02, 0.015, 3, false)
			b.set_col(fb.lightened(r.randf() * 0.2), L)
			for q in 5:
				var e := q * TAU / 5.0 + k
				var d := Vector3(cos(e), 0.35, sin(e))
				b.tri(p + Vector3(0, h, 0), p + Vector3(0, h, 0) + d * 0.17 + Vector3(-sin(e), 0, cos(e)) * 0.08, p + Vector3(0, h, 0) + d * 0.17 - Vector3(-sin(e), 0, cos(e)) * 0.08, Vector3.UP, Vector3.UP, Vector3.UP, Vector2(0, 0.5), Vector2(0, 0.6), Vector2(0, 0.6))
			b.set_col(Color("ffd23f"), L)
			b.ball(p + Vector3(0, h + 0.03, 0), Vector3(0.05, 0.04, 0.05), 5, 3)
	)


# ---------- Fels und Schnee ----------
## Kantiger Bergfels, v 0..3; schnee = Schneehaube
static func fels(v: int, schnee: bool) -> ArrayMesh:
	return _hol("fels%d%s" % [v, schnee], func(b: StilMesh) -> void:
		_brocken(b, _rng(400 + v), Vector3.ZERO, [Vector3(1.3, 1.1, 1.1), Vector3(1.1, 1.6, 1.0), Vector3(1.6, 0.8, 1.3), Vector3(0.9, 2.3, 0.9)][v], schnee)
		var r := _rng(410 + v)
		for k in 2:
			var a := r.randf() * TAU
			_brocken(b, r, Vector3(cos(a) * 1.1, -0.35, sin(a) * 0.9), Vector3(0.75, 0.6, 0.7) * r.randf_range(0.8, 1.2), schnee)
	)


## Ein Brocken: Vielflächner aus zufälligen Schnittebenen = klare Bruchkanten, unten senkrecht statt eingezogen.
## Schnee liegt als dicke Platte oben auf.
static func _brocken(b: StilMesh, r: RandomNumberGenerator, o: Vector3, g: Vector3, schnee: bool) -> void:
	var en: Array[Vector3] = []
	var ed: Array[float] = []
	var dr := r.randf() * TAU
	for k in 7:
		var a := dr + (k + r.randf_range(-0.28, 0.28)) * TAU / 7.0
		en.append(Vector3(cos(a), r.randf_range(0.04, 0.3), sin(a)).normalized())
		ed.append(r.randf_range(0.74, 0.96))
	for k in 5:
		var a := dr + 0.4 + (k + r.randf_range(-0.3, 0.3)) * TAU / 5.0
		en.append(Vector3(cos(a), r.randf_range(0.75, 1.5), sin(a)).normalized())
		ed.append(r.randf_range(0.76, 0.92))
	en.append(Vector3(r.randf_range(-0.25, 0.25), 1, r.randf_range(-0.25, 0.25)).normalized())
	ed.append(r.randf_range(0.74, 0.9))
	en.append(Vector3.DOWN)
	ed.append(0.75)
	var c := Color("b9b1c6").lerp(Color("8f88a8"), r.randf() * 0.7).lerp(Color("d9bfb0"), r.randf() * 0.35)
	for fl: Array in _vielflach(en, ed):
		var nn: Vector3 = fl[0]
		if nn.y < -0.5:
			continue
		b.set_col(c.lightened(0.16 * maxf(0.0, nn.y)).darkened(r.randf() * 0.12))
		_flaeche(b, fl, o, g)
	if schnee:
		for k in en.size() - 1:
			ed[k] += 0.09 if en[k].y > 0.45 else 0.045
		en[-1] = Vector3(r.randf_range(-0.2, 0.2), -1, r.randf_range(-0.2, 0.2)).normalized()
		ed[-1] = -r.randf_range(0.3, 0.42)
		for fl: Array in _vielflach(en, ed):
			b.set_col(SCHNEE if (fl[0] as Vector3).y > 0.3 else SCHNEE_S)
			_flaeche(b, fl, o, g)


## Rollender Felsbrocken über der Fahrbahn (Hindernis), 3,4 m groß, steht auf y = 0
static func rollfels() -> ArrayMesh:
	var m := _hol("rollfels", func(b: StilMesh) -> void:
		var r := _rng(77)
		var en: Array[Vector3] = []
		var ed: Array[float] = []
		for k in 18:
			var y := 1.0 - 2.0 * (k + 0.5) / 18.0
			var a := k * 2.4 + r.randf() * 0.5
			en.append(Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y)))
			ed.append(r.randf_range(0.84, 0.98))
		for fl: Array in _vielflach(en, ed):
			b.set_col(SCHNEE if r.randf() < 0.3 else Color("a49cb6").darkened(r.randf() * 0.18))
			_flaeche(b, fl, Vector3(0, 1.7, 0), Vector3.ONE * 1.8)
	)
	m.surface_set_material(0, Stil.mat())
	return m


static func _flaeche(b: StilMesh, fl: Array, o: Vector3, g: Vector3) -> void:
	var p: PackedVector3Array = fl[1]
	var nn := ((fl[0] as Vector3) / g).normalized()
	var ec: Array[Vector3] = []
	for q in p:
		ec.append((nn * 0.85 + (q / g).normalized() * 0.3).normalized())      # Hauch von Rundung im Licht
	for k in range(1, p.size() - 1):
		b.tri(o + p[0] * g, o + p[k] * g, o + p[k + 1] * g, ec[0], ec[k], ec[k + 1])


## Schnitt von Halbräumen n·x <= d: liefert [[Normale, Ecken der Reihe nach]]
static func _vielflach(en: Array[Vector3], ed: Array[float]) -> Array:
	var z := en.size()
	var ek: Array = []
	for i in z:
		ek.append([] as Array[Vector3])
	for i in z:
		for j in range(i + 1, z):
			var ij := en[i].cross(en[j])
			if ij.length_squared() < 1e-5:
				continue
			for k in range(j + 1, z):
				var det := ij.dot(en[k])
				if absf(det) < 1e-4:
					continue
				var p := (en[j].cross(en[k]) * ed[i] + en[k].cross(en[i]) * ed[j] + ij * ed[k]) / det
				var ok := true
				for q in z:
					if en[q].dot(p) > ed[q] + 1e-4:
						ok = false
						break
				if ok:
					for q: int in [i, j, k]:
						ek[q].append(p)
	var aus: Array = []
	for i in z:
		var l: Array = ek[i]
		if l.size() < 3:
			continue
		var m := Vector3.ZERO
		for p: Vector3 in l:
			m += p / l.size()
		var x := (l[0] - m as Vector3).normalized()
		var y := en[i].cross(x)
		l.sort_custom(func(a: Vector3, c: Vector3) -> bool: return atan2((a - m).dot(y), (a - m).dot(x)) < atan2((c - m).dot(y), (c - m).dot(x)))
		aus.append([en[i], PackedVector3Array(l)])
	return aus


## Felswand-Stück hinter der Begrenzung, 7 m breit, Vorderseite -z
static func wand(v: int, schnee: bool) -> ArrayMesh:
	return _hol("wand%d%s" % [v, schnee], func(b: StilMesh) -> void:
		var r := _rng(430 + v)
		var x := -3.4
		while x < 3.4:
			var w := r.randf_range(1.9, 3.2)
			var h := r.randf_range(2.6, 5.0) if v < 3 else r.randf_range(4.5, 8.0)
			var z := 1.7 + r.randf() * 0.7
			b.m = Transform3D(Basis(Vector3.UP, r.randf_range(-0.5, 0.5)), Vector3(x + w * 0.5, 0, z))
			# gestufter Pfeiler: unten breit, oben schmaler
			_brocken(b, r, Vector3(0, h * 0.2, 0), Vector3(w * 0.8, h * 0.45, 1.6), schnee)
			_brocken(b, r, Vector3(r.randf_range(-0.3, 0.3), h * 0.55, 0.7), Vector3(w * 0.66, h * 0.52, 1.35), schnee)
			x += w * 0.84
		b.m = Transform3D.IDENTITY
		for k in 4:
			_brocken(b, r, Vector3(r.randf_range(-3.2, 3.2), 0.1, 0.5), Vector3.ONE * r.randf_range(0.35, 0.75), schnee and k % 2 == 0)
	)


## Eiskristalle, leuchtend. v 0 blau, 1 türkis, 2 violett
static func kristall(v: int) -> ArrayMesh:
	return _hol("kristall%d" % v, func(b: StilMesh) -> void:
		var r := _rng(460 + v)
		var fb: Color = [Color("49a8ff"), Color("4df0ea"), Color("b07bff")][v]
		for k in 8:
			var a := k * 2.4
			var neig := 0.0 if k == 0 else r.randf_range(0.3, 0.8)
			var h := 3.4 if k == 0 else r.randf_range(1.3, 2.7)
			var rr := h * 0.12
			b.m = Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), neig) * Basis(Vector3.UP, a), Vector3(cos(a) * 0.4, -0.2, sin(a) * 0.4) * (0.0 if k == 0 else 1.0))
			b.set_col(fb.lerp(Color.WHITE, r.randf() * 0.25), N, 0.85)
			b.tube(Vector3.ZERO, Vector3(0, h * 0.72, 0), rr * 0.8, rr, 6, false)
			b.set_col(fb.lerp(Color.WHITE, 0.5), N, 1.25)
			b.tube(Vector3(0, h * 0.72, 0), Vector3(0, h, 0), rr, 0.0, 6, false)
		b.m = Transform3D.IDENTITY
	)


## Eiszapfen-Reihe, hängt von y = 0 nach unten, 3 m breit
static func zapfen(v: int) -> ArrayMesh:
	return _hol("zapfen%d" % v, func(b: StilMesh) -> void:
		var r := _rng(480 + v)
		for k in 9:
			var x := (k - 4) * 0.36 + r.randf_range(-0.1, 0.1)
			var h := r.randf_range(0.5, 1.9)
			b.set_col(Color("bfeeff").lerp(Color("7fd0f5"), r.randf()), LK)
			b.tube(Vector3(x, 0.15, r.randf_range(-0.2, 0.2)), Vector3(x, -h, 0), 0.17, 0.0, 6, false)
	)


## Ferner Berg: Pyramide mit Graten. Radius 1, Höhe 1 (wird groß skaliert)
static func berg(v: int) -> ArrayMesh:
	return _hol("berg%d" % v, func(b: StilMesh) -> void:
		b.fern = null
		var nz := FastNoiseLite.new()
		nz.seed = 77 + v * 5
		nz.fractal_type = FastNoiseLite.FRACTAL_RIDGED
		nz.fractal_octaves = 4
		nz.frequency = 1.5
		var ng: int = [4, 3, 5, 4][v]
		var ring := 26
		var seg := 72
		var hoehe := func(x: float, z: float) -> float:
			var rr := sqrt(x * x + z * z)
			var a := atan2(z, x) + 0.5 * v + rr * 0.5
			var grat := absf(fposmod(a / TAU * ng, 1.0) - 0.5) * 2.0      # 1 auf dem Grat, 0 dazwischen
			var h := pow(maxf(0.0, 1.0 - rr / lerpf(0.74, 1.0, grat)), [1.35, 1.15, 1.5, 1.25][v])
			return h + nz.get_noise_2d(x, z) * 0.13 * clampf(rr * 3.0, 0.15, 1.0) * clampf((1.0 - rr) * 3.0, 0.0, 1.0)
		var P: Array = []
		var Q: Array = []
		for j in ring + 1:
			var rr := pow(float(j) / ring, 1.25)
			var za: Array[Vector3] = []
			var zn: Array[Vector3] = []
			for i in seg:
				var a := i * TAU / seg
				var x := cos(a) * rr
				var z := sin(a) * rr
				var e := 0.012
				za.append(Vector3(x, hoehe.call(x, z), z))
				# Normale gilt für die Form nach dem Strecken auf Höhe/Radius 0,8
				zn.append(Vector3(hoehe.call(x - e, z) - hoehe.call(x + e, z), 2.0 * e, hoehe.call(x, z - e) - hoehe.call(x, z + e)).normalized())
			P.append(za)
			Q.append(zn)
		for j in ring:
			for i in seg:
				var k := (i + 1) % seg
				if j > 0:
					b.tri(P[j][i], P[j][k], P[j + 1][k], Q[j][i], Q[j][k], Q[j + 1][k])
				b.tri(P[j][i], P[j + 1][k], P[j + 1][i], Q[j][i], Q[j + 1][k], Q[j + 1][i])
	)


# ---------- Häuser ----------
const HOLZ := [Color("a8683c"), Color("8d5434"), Color("bf7f4a"), Color("7a4a34")]

static func _dach(b: StilMesh, w: float, y: float, d: float, h: float, ue: float, schnee: bool, r: RandomNumberGenerator) -> void:
	# First entlang z (Giebel zur Straße), weit überstehend
	var z0 := -ue
	var z1 := d + ue * 0.6
	for sg: float in [-1.0, 1.0]:
		var xu := sg * (w * 0.5 + ue)
		var yu := y - h * ue / (w * 0.5)
		var nn := Vector3(sg * h, w * 0.5, 0).normalized()
		b.set_col(Color("5d4036"))
		b.quad(Vector3(xu, yu, z0), Vector3(xu, yu, z1), Vector3(0, y + h, z1), Vector3(0, y + h, z0), nn)
		b.quad(Vector3(xu, yu - 0.22, z0), Vector3(xu, yu - 0.22, z1), Vector3(0, y + h - 0.22, z1), Vector3(0, y + h - 0.22, z0), -nn)
		# Ortgang (geschnitzte Bretter vorn und hinten)
		for z: float in [z0, z1]:
			b.set_col(Color("e0a566"))
			b.quad(Vector3(xu, yu - 0.34, z), Vector3(xu, yu + 0.06, z), Vector3(0, y + h + 0.06, z), Vector3(0, y + h - 0.34, z), Vector3(0, 0, signf(z - 1.0)))
		if schnee:
			# dickes Schneepolster mit runder Kante
			var nq := 5
			var pr: Array[Vector2] = [Vector2(1.02, -0.05), Vector2(1.05, 0.2), Vector2(0.98, 0.42), Vector2(0.6, 0.5), Vector2(0.25, 0.52), Vector2(0.0, 0.46)]
			for q in nq:
				var a0 := pr[q]
				var a1 := pr[q + 1]
				var p0 := Vector3(xu * a0.x, lerpf(y + h, yu, a0.x), 0) + nn * a0.y
				var p1 := Vector3(xu * a1.x, lerpf(y + h, yu, a1.x), 0) + nn * a1.y
				b.set_col(SCHNEE if q > 0 else SCHNEE_S)
				var nq2 := (nn * (0.3 + q * 0.25) + Vector3(sg, 0, 0) * maxf(0.0, 1.0 - q * 0.5)).normalized()
				b.quad(p0 + Vector3(0, 0, z0 - 0.1), p0 + Vector3(0, 0, z1 + 0.1), p1 + Vector3(0, 0, z1 + 0.1), p1 + Vector3(0, 0, z0 - 0.1), nq2)
				b.set_col(SCHNEE_S)
				for z: float in [z0 - 0.1, z1 + 0.1]:
					var o0 := Vector3(xu * a0.x, lerpf(y + h, yu, a0.x), z)
					var o1 := Vector3(xu * a1.x, lerpf(y + h, yu, a1.x), z)
					b.quad(Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), o1, o0, Vector3(0, 0, signf(z - 1.0)))
			b.nur_fein = true
			for k in int((z1 - z0) / 0.5):
				b.set_col(Color("bfeeff"), LK)
				var zz := z0 + 0.25 + k * 0.5
				b.tube(Vector3(xu * 1.01, yu - 0.1, zz), Vector3(xu * 1.01, yu - r.randf_range(0.4, 1.0), zz), 0.06, 0.0, 5, false)
			b.nur_fein = false
		else:
			# Schindelreihen und Dachsteine
			var nr := 6
			for q in nr:
				b.set_col([Color("8a6a5c"), Color("7a5a50"), Color("9a7868")][q % 3])
				var t0 := float(q) / nr
				var t1 := (q + 1.0) / nr
				var p0 := Vector3(xu, yu, 0).lerp(Vector3(0, y + h, 0), t0) + nn * 0.14
				var p1 := Vector3(xu, yu, 0).lerp(Vector3(0, y + h, 0), t1) + nn * 0.03
				b.quad(Vector3(p0.x, p0.y, z0), Vector3(p0.x, p0.y, z1), Vector3(p1.x, p1.y, z1), Vector3(p1.x, p1.y, z0), nn)
				b.quad(Vector3(p0.x, p0.y - 0.14, z0), Vector3(p0.x, p0.y - 0.14, z1), Vector3(p0.x, p0.y, z1), Vector3(p0.x, p0.y, z0), Vector3(sg, 0, 0))
			b.nur_fein = true
			for k in int((z1 - z0) / 1.3):
				for t: float in [0.2, 0.6]:
					b.set_col(Color("c9c2d0"))
					var p := Vector3(xu, yu, 0).lerp(Vector3(0, y + h, 0), t) + nn * 0.2
					b.ball(Vector3(p.x, p.y, z0 + 0.6 + k * 1.3), Vector3(0.22, 0.14, 0.2), 6, 4)
			b.nur_fein = false


const CHALET_N := 6
## Berghaus: Steinsockel, Holzgeschoss, Balkon mit Blumen, Herzläden. v + 100 = verschneit
static func chalet(v: int, schnee: bool) -> Dictionary:
	var key := "gch%d%s" % [v, schnee]
	if StilHaus._cache.has(key):
		return StilHaus._cache[key]
	var r := _rng(500 + v)
	var b := StilMesh.new()
	var w: float = [8.5, 10.5, 7.5, 12.0, 9.0, 6.5][v]
	var d: float = [9.0, 10.0, 8.0, 11.0, 9.0, 7.0][v]
	var et: int = [2, 2, 2, 3, 3, 1][v]
	var ho: Color = HOLZ[v % 4]
	var gh := 2.9
	var h := gh + 2.8 * (et - 1)
	# Sockel aus Bruchstein bis tief in den Hang
	b.set_col(Color.WHITE, W)
	b.box(Vector3(0, (gh - 14.0) * 0.5, d * 0.5), Vector3(w, gh + 14.0, d), 0.1)
	b.set_col(Color("a9a2b5"))
	b.box(Vector3(0, -6.6, d * 0.5), Vector3(w + 0.2, 14.6, d + 0.2), 0.12)
	b.nur_fein = true
	for k in 26:
		b.set_col(Color("c4bccb").lerp(Color("8f879f"), r.randf()))
		b.box(Vector3(r.randf_range(-0.46, 0.46) * w, r.randf_range(-0.9, 0.5), -0.1), Vector3(r.randf_range(0.4, 0.8), r.randf_range(0.25, 0.4), 0.16), 0.06, true)
	b.nur_fein = false
	# Holzgeschosse: liegende Balken
	if et > 1:
		b.set_col(ho)
		b.box(Vector3(0, gh + (h - gh) * 0.5, d * 0.5), Vector3(w + 0.1, h - gh, d + 0.1), 0.05)
		var nb := int((h - gh) / 0.4)
		b.nur_fein = true
		for q in nb:
			b.set_col(ho.lightened(0.07 if q % 2 == 0 else -0.02))
			b.box(Vector3(0, gh + 0.2 + q * 0.4, d * 0.5), Vector3(w + 0.26, 0.34, d + 0.26), 0.07, true)
			b.set_col(ho.lightened(0.2))
			for sx: float in [-1.0, 1.0]:      # Balkenköpfe an den Ecken
				b.box(Vector3(sx * (w * 0.5 - 0.1), gh + 0.2 + q * 0.4, -0.2), Vector3(0.28, 0.28, 0.45), 0.04, true)
		b.nur_fein = false
	var fh := w * 0.34
	# Giebel
	for z: float in [-0.05, d + 0.05]:
		b.set_col(ho.darkened(0.06))
		var nn := Vector3(0, 0, signf(z - 1.0))
		b.tri(Vector3(-w * 0.5, h, z), Vector3(w * 0.5, h, z), Vector3(0, h + fh, z), nn, nn, nn)
	# Erdgeschoss
	var tx := (-w * 0.22 if v % 2 == 0 else w * 0.22)
	StilHaus.tuer(b, tx, 1.3, 2.1)
	StilHaus.fenster(b, -tx * 1.15, 0.9, 1.2, 1.2, r, 1, true)
	b.set_col(Color("ffd98a"), N, 2.2)
	b.ball(Vector3(tx + 1.0, 2.3, -0.4), Vector3(0.13, 0.18, 0.13), 7, 5)
	# Balkone mit Geranien
	for e in range(1, et):
		var y := gh + 2.8 * (e - 1)
		var nf := maxi(2, int(w / 2.8))
		for k in nf:
			var x := -w * 0.5 + w * (k + 0.5) / nf
			StilHaus.fenster(b, x, y + 0.75, 1.0, 1.25, r, 1)
			for sx: float in [-1.0, 1.0]:
				b.set_col(Color.WHITE, G, r.randf())
		b.set_col(ho.lightened(0.1))
		b.box(Vector3(0, y + 0.02, -0.65), Vector3(w + 0.6, 0.16, 1.4), 0.04, true)
		for sx: float in [-1.0, 0.0, 1.0]:
			b.box(Vector3(sx * w * 0.42, y - 0.35, -0.4), Vector3(0.2, 0.6, 0.8), 0.05, true)
		b.set_col(ho.lightened(0.22))
		b.box(Vector3(0, y + 1.0, -1.3), Vector3(w + 0.6, 0.12, 0.14), 0.03, true)
		var ns := int(w / 0.32)
		for k in ns:
			b.box(Vector3(-w * 0.5 + w * (k + 0.5) / ns, y + 0.52, -1.3), Vector3(0.2, 0.86, 0.05), 0.0, true)
		for k in int(w / 0.55):
			var fx := -w * 0.48 + k * 0.55
			b.set_col(Color("4a9a3e"), L)
			b.ball(Vector3(fx, y + 0.98, -1.42), Vector3(0.32, 0.22, 0.2), 6, 4)
			b.set_col([Color("ff2f4f"), Color("ff5f8f"), Color("ff2f4f"), Color("ffffff")][r.randi() % 4], L)
			b.ball(Vector3(fx, y + 1.06, -1.5), Vector3(0.24, 0.17, 0.16), 6, 4)
	# Giebelfenster rund + Geweih
	b.set_col(Color.WHITE, G, 0.8)
	var kr: Array = []
	for k in 10:
		kr.append(Vector2(cos(k * TAU / 10) * 0.55, h + fh * 0.36 + sin(k * TAU / 10) * 0.55))
	b.poly(kr, -0.1, -1.0)
	b.set_col(Color("fff4e2"))
	for k in 10:
		b.tube(Vector3(kr[k].x, kr[k].y, -0.12), Vector3(kr[(k + 1) % 10].x, kr[(k + 1) % 10].y, -0.12), 0.07, 0.07, 5, false)
	# Seitenfenster
	for sx: float in [-1.0, 1.0]:
		for e in et:
			for z: float in [d * 0.3, d * 0.7]:
				var y := 0.9 if e == 0 else gh + 2.8 * (e - 1) + 0.75
				var xx := sx * (w * 0.5 + 0.17)
				b.set_col(Color.WHITE, G, r.randf())
				b.quad(Vector3(xx, y, z - 0.5), Vector3(xx, y, z + 0.5), Vector3(xx, y + 1.2, z + 0.5), Vector3(xx, y + 1.2, z - 0.5), Vector3(sx, 0, 0))
				b.set_col(Color("fff4e2"))
				b.box(Vector3(xx, y - 0.06, z), Vector3(0.24, 0.12, 1.3), 0.0, true)
	_dach(b, w, h, d, fh, 1.3, schnee, r)
	# Kamin
	b.set_col(Color("b4aec2"))
	b.box(Vector3(w * 0.24, h + fh * 0.8, d * 0.62), Vector3(0.9, fh * 1.3, 0.9), 0.08)
	b.set_col(SCHNEE if schnee else Color("fff4e2"))
	b.box(Vector3(w * 0.24, h + fh * 1.48, d * 0.62), Vector3(1.15, 0.22, 1.15), 0.08, true)
	# Brennholz an der Wand
	b.nur_fein = true
	for k in 15:
		b.set_col(Color("d9a066") if k % 2 == 0 else Color("c98a56"))
		b.tube(Vector3(w * 0.5 + 0.2, 0.18 + (k / 5) * 0.27, 1.0 + (k % 5) * 0.28), Vector3(w * 0.5 + 0.9, 0.18 + (k / 5) * 0.27, 1.0 + (k % 5) * 0.28), 0.13, 0.13, 6)
	b.nur_fein = false
	StilHaus._cache[key] = {"mesh": b.done(), "w": w + 2.8, "d": d + 1.5, "h": h + fh, "key": key}
	return StilHaus._cache[key]


## Komet-Sternwarte auf dem Gipfel: Kuppel mit Fernrohr, Aussichtsterrasse
static func sternwarte() -> ArrayMesh:
	return _hol("sternwarte", func(b: StilMesh) -> void:
		b.set_col(Color("9a93ad"))
		b.lathe(Vector3(0, -16, 0), [Vector2(14, 0), Vector2(11.5, 16.0), Vector2(11.5, 16.6), Vector2(0, 16.6)], 24)
		b.set_col(Color("fff6e8"))
		b.lathe(Vector3(0, 0.6, 0), [Vector2(7.2, 0), Vector2(7.0, 6.0), Vector2(7.6, 6.2), Vector2(7.6, 6.9), Vector2(0, 6.9)], 28)
		b.set_col(Color("d8352f"))
		b.lathe(Vector3(0, 4.9, 0), [Vector2(7.12, 0), Vector2(7.1, 0.7)], 28)
		# Kuppel in Segmenten mit Spalt
		var seg := 20
		for k in seg:
			var a0 := k * TAU / seg
			var a1 := (k + 1) * TAU / seg
			if k == 0:
				continue
			for q in 6:
				var e0 := q * PI * 0.5 / 6
				var e1 := (q + 1) * PI * 0.5 / 6
				var f := func(a: float, e: float) -> Vector3: return Vector3(cos(e) * cos(a), sin(e), cos(e) * sin(a))
				var p0: Vector3 = f.call(a0, e0)
				var p1: Vector3 = f.call(a1, e0)
				var p2: Vector3 = f.call(a1, e1)
				var p3: Vector3 = f.call(a0, e1)
				var o := Vector3(0, 7.5, 0)
				b.set_col(Color("3f9fc4") if k % 2 == 0 else Color("56b4d6"), LK)
				b.quad_n(o + p0 * 7.0, o + p1 * 7.0, o + p2 * 7.0, o + p3 * 7.0, p0, p1, p2, p3)
		b.set_col(Color("ffd98a"), N, 1.6)
		b.ball(Vector3(0, 7.6, 0), Vector3(3.0, 1.0, 3.0), 12, 6)
		b.set_col(Color("fff4e2"), LK)
		b.tube(Vector3(-1.5, 8.6, -0.2), Vector3(8.6, 13.2, 1.1), 1.1, 1.35, 16)
		b.set_col(Color("ffcf5c"), LK)
		b.tube(Vector3(8.2, 13.0, 1.05), Vector3(8.9, 13.35, 1.15), 1.5, 1.5, 16)
		b.set_col(Color("2f7dd1"), N, 1.5)
		b.tube(Vector3(8.9, 13.35, 1.15), Vector3(8.95, 13.38, 1.16), 1.2, 1.2, 16)
		# Fenster, Tür, Geländer
		for k in 12:
			b.m = Transform3D(Basis(Vector3.UP, k * TAU / 12), Vector3.ZERO)
			b.set_col(Color.WHITE, G, k * 0.083)
			b.poly(StilMesh.bogen(0, 2.2, 1.1, 1.2), -7.14, -1.0)
			b.set_col(Color("c9c2d6"))
			for q in 2:
				b.tube(Vector3(-1.5 + q * 3.0, 0.6, -11.1), Vector3(-1.5 + q * 3.0, 1.8, -11.1), 0.08, 0.08, 5)
			b.tube(Vector3(-3.0, 1.75, -11.1), Vector3(3.0, 1.75, -11.1), 0.09, 0.09, 5)
		b.m = Transform3D.IDENTITY
		# goldener Komet auf einem Mast
		b.set_col(Color("fff4e2"))
		b.tube(Vector3(-8.5, 0, 0), Vector3(-8.5, 15, 0), 0.25, 0.14, 8)
		b.set_col(Color("ffcf4a"), N, 1.8)
		b.ball(Vector3(-8.5, 15.8, 0), Vector3(0.95, 0.95, 0.95), 14, 9)
		for k in 3:
			b.tube(Vector3(-9.2, 15.9 + (k - 1) * 0.5, 0), Vector3(-13.5 + absf(k - 1) * 1.4, 17.2 + (k - 1) * 1.1, 0), 0.5 - absf(k - 1) * 0.15, 0.0, 8, false)
	)


## Kapelle/Kirchturm, der aus dem Bergsee ragt (versunkenes Dorf)
static func seeturm() -> ArrayMesh:
	return _hol("seeturm", func(b: StilMesh) -> void:
		b.set_col(Color("d8cfc6"))
		b.box(Vector3(0, 2.0, 0), Vector3(5.4, 28, 5.4), 0.2)
		b.set_col(Color("b9afb4"))
		for y: float in [2.0, 8.0, 15.4]:
			b.box(Vector3(0, y, 0), Vector3(5.9, 0.5, 5.9), 0.12, true)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				for q in 13:
					b.box(Vector3(sx * 2.55, -8.0 + q * 1.8, sz * 2.55), Vector3(0.75 if q % 2 == 0 else 1.05, 0.9, 1.05 if q % 2 == 0 else 0.75), 0.06)
		for q in 4:
			b.m = Transform3D(Basis(Vector3.UP, q * PI * 0.5), Vector3.ZERO)
			b.set_col(Color("3a3550"))
			for x: float in [-0.95, 0.95]:
				b.poly(StilMesh.bogen(x, 10.2, 1.3, 2.4), -2.74, -1.0)
			b.poly(StilMesh.bogen(0, 4.0, 0.9, 1.2), -2.74, -1.0)
			b.set_col(Color("fff6e6"))
			var kr: Array = []
			for k in 14:
				kr.append(Vector2(cos(k * TAU / 14) * 1.05, 7.0 - 0.0 + sin(k * TAU / 14) * 1.05))
			b.poly(kr, -2.78, -1.0)
			b.set_col(Color("3a3550"))
			b.box(Vector3(0, 7.3, -2.82), Vector3(0.1, 0.75, 0.04))
			b.box(Vector3(0.25, 7.0, -2.82), Vector3(0.55, 0.1, 0.04))
			b.set_col(Color("d8cfc6"))
			b.tri(Vector3(-2.7, 16.0, -2.7), Vector3(2.7, 16.0, -2.7), Vector3(0, 19.0, -2.7), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1))
		b.m = Transform3D.IDENTITY
		b.set_col(Color("b8432f"))
		b.tube(Vector3(0, 16.0, 0), Vector3(0, 27.0, 0), 3.7, 0.0, 8, false)
		b.set_col(Color("ffcf5c"), LK)
		b.tube(Vector3(0, 26.6, 0), Vector3(0, 29.2, 0), 0.09, 0.09, 6)
		b.box(Vector3(0, 28.4, 0), Vector3(1.1, 0.16, 0.16), 0.0, true)
		b.ball(Vector3(0, 27.1, 0), Vector3(0.3, 0.3, 0.3), 8, 6)
		# Algenbewuchs am Wasserstand
		for k in 20:
			var a := k * TAU / 20
			var q := Vector3(clampf(cos(a) * 4.0, -2.75, 2.75), -0.6 + sin(k * 2.7) * 0.4, clampf(sin(a) * 4.0, -2.75, 2.75))
			b.set_col(Color("4f9a6a"))
			b.ball(q, Vector3(0.7, 0.5, 0.7), 7, 5)
	)


## Ruine eines versunkenen Hauses
static func seehaus() -> ArrayMesh:
	return _hol("seehaus", func(b: StilMesh) -> void:
		var st := Color("b9c4c0")
		for q: Array in [[Vector3(-3, 1.4, 0), Vector3(0.6, 4.2, 6.0)], [Vector3(3, 0.8, 0.6), Vector3(0.6, 3.0, 4.8)], [Vector3(-0.2, 1.8, 2.8), Vector3(6.4, 5.0, 0.6)]]:
			b.set_col(st)
			b.box(q[0], q[1], 0.15)
		b.set_col(Color("24404e"))
		for x: float in [-1.5, 1.2]:
			b.poly(StilMesh.bogen(x, 0.9, 1.0, 1.1), 2.46, -1.0)
		b.set_col(st)
		b.tri(Vector3(-3.3, 4.2, 2.5), Vector3(3.0, 4.2, 2.5), Vector3(-0.3, 6.6, 2.5), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1))
		b.set_col(Color("7a5a50"))
		for k in 4:
			b.tube(Vector3(-3.0 + k * 1.7, 3.8, 2.6), Vector3(-2.6 + k * 1.7, 2.6 - k * 0.5, -2.4), 0.14, 0.12, 6)
		for k in 8:
			b.set_col(Color("3fae62").lerp(Color("9fd65a"), k / 8.0), L)
			b.ball(Vector3(-3.0 + k * 0.8, 3.2 - absf(k - 3) * 0.3, 2.4), Vector3(0.55, 0.3, 0.5), 7, 5)
	)


static func gipfelkreuz() -> ArrayMesh:
	return _hol("kreuz", func(b: StilMesh) -> void:
		for k in 7:
			b.set_col(Color("b4aec2").darkened(k * 0.02))
			b.ball(Vector3(cos(k * 0.9) * 1.0, 0.2, sin(k * 0.9) * 1.0), Vector3(0.7, 0.6, 0.7), 8, 6)
		b.set_col(Color("a8683c"))
		b.box(Vector3(0, 4.0, 0), Vector3(0.6, 9.5, 0.6), 0.1)
		b.box(Vector3(0, 6.6, 0), Vector3(4.6, 0.55, 0.55), 0.1, true)
		b.set_col(Color("ffcf5c"), LK)
		for k in 12:
			var a := k * TAU / 12
			b.tube(Vector3(cos(a) * 0.9, 6.6 + sin(a) * 0.9, -0.32), Vector3(cos(a) * 1.7, 6.6 + sin(a) * 1.7, -0.32), 0.07, 0.02, 5)
		for q in 4:
			var ax := q * PI * 0.5 + 0.8
			b.set_col(Color("5a4a5e"))
			b.tube(Vector3(0, 5.5, 0), Vector3(cos(ax) * 4.5, 0, sin(ax) * 4.5), 0.03, 0.03, 4)
	)


# ---------- Seilbahn ----------
static func gondel() -> ArrayMesh:
	return _hol("gondel", func(b: StilMesh) -> void:
		# Seil bei y = 0
		b.set_col(Color("3a3f55"))
		b.box(Vector3(0, 0.1, 0), Vector3(1.5, 0.28, 0.3), 0.06, true)
		b.tube(Vector3(0, 0, 0), Vector3(0, -2.0, 0), 0.1, 0.1, 6)
		b.set_col(Color.WHITE, A)
		b.box(Vector3(0, -4.5, 0), Vector3(3.6, 1.0, 2.6), 0.3, true)
		b.box(Vector3(0, -2.25, 0), Vector3(3.6, 0.45, 2.6), 0.18, true)
		b.set_col(Color.WHITE, G, 0.4)
		for sz: float in [-1.0, 1.0]:
			b.quad(Vector3(-1.6, -4.1, sz * 1.2), Vector3(1.6, -4.1, sz * 1.2), Vector3(1.6, -2.4, sz * 1.2), Vector3(-1.6, -2.4, sz * 1.2), Vector3(0, 0, sz))
		for sx: float in [-1.0, 1.0]:
			b.quad(Vector3(sx * 1.7, -4.1, -1.15), Vector3(sx * 1.7, -4.1, 1.15), Vector3(sx * 1.7, -2.4, 1.15), Vector3(sx * 1.7, -2.4, -1.15), Vector3(sx, 0, 0))
		b.set_col(Color("fff4e2"))
		for sx: float in [-1.72, -0.58, 0.58, 1.72]:
			for sz: float in [-1.22, 1.22]:
				b.box(Vector3(sx, -3.3, sz), Vector3(0.12, 1.9, 0.1))
		b.box(Vector3(0, -4.05, 0), Vector3(3.7, 0.14, 2.7), 0.03, true)
	)


## Seilbahnstation: Halle mit offenem Tor zur Talseite (+X), Seil läuft in y = 9
static func station() -> ArrayMesh:
	return _hol("station", func(b: StilMesh) -> void:
		b.set_col(Color("a9a2b5"))
		b.box(Vector3(-3, -6.5, 0), Vector3(16, 17, 12), 0.2)
		b.set_col(Color("fff3df"))
		b.box(Vector3(-6, 5.6, 0), Vector3(10, 8.0, 11.4), 0.15)
		b.set_col(Color("8a5634"))
		for sz: float in [-1.0, 1.0]:
			for x: float in [-1.0, 4.6]:
				b.box(Vector3(x, 6.4, sz * 5.4), Vector3(0.6, 10.0, 0.6), 0.08)
		b.set_col(Color("3a3f55"))
		for sz: float in [-2.0, 2.0]:
			b.tube(Vector3(0.5, 9.4, sz - 0.2), Vector3(0.5, 9.4, sz + 0.2), 1.6, 1.6, 18)
		for sg: float in [-1.0, 1.0]:
			var nn := Vector3(0, 0.9, sg * 0.42).normalized()
			b.set_col(Color("d8352f"))
			b.quad(Vector3(-11.6, 11.2, sg * 6.8), Vector3(6.0, 11.2, sg * 6.8), Vector3(6.0, 14.4, 0), Vector3(-11.6, 14.4, 0), nn)
			b.set_col(SCHNEE)
			b.quad(Vector3(-11.8, 11.5, sg * 6.6), Vector3(6.2, 11.5, sg * 6.6), Vector3(6.2, 14.9, 0), Vector3(-11.8, 14.9, 0), nn)
			b.quad(Vector3(-11.8, 11.1, sg * 6.9), Vector3(6.2, 11.1, sg * 6.9), Vector3(6.2, 11.5, sg * 6.6), Vector3(-11.8, 11.5, sg * 6.6), Vector3(0, 0, sg))
		for x: float in [-11.6, 6.0]:
			b.set_col(Color("fff3df"))
			b.tri(Vector3(x, 11.1, -6.6), Vector3(x, 11.1, 6.6), Vector3(x, 14.4, 0), Vector3(signf(x), 0, 0), Vector3(signf(x), 0, 0), Vector3(signf(x), 0, 0))
		for k in 4:
			for sz: float in [-1.0, 1.0]:
				b.set_col(Color.WHITE, G, k * 0.23)
				b.quad(Vector3(-10.2 + k * 2.2, 4.0, sz * 5.76), Vector3(-8.6 + k * 2.2, 4.0, sz * 5.76), Vector3(-8.6 + k * 2.2, 7.6, sz * 5.76), Vector3(-10.2 + k * 2.2, 7.6, sz * 5.76), Vector3(0, 0, sz))
		b.set_col(Color("fffaf0"), N, 1.4)
		b.m = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(6.05, 12.2, 0))
		StilHaus.schrift(b, "GIPFELBAHN", Vector3(0, 0, -0.05), 1.1)
		b.m = Transform3D.IDENTITY
	)


# ---------- Straßenrand ----------
## Schneestange rot/weiß
static func stange() -> ArrayMesh:
	return _hol("stange", func(b: StilMesh) -> void:
		for k in 6:
			b.set_col(Color("e23a2e") if k % 2 == 0 else Color("fffaf0"))
			b.tube(Vector3(0, -0.4 + k * 0.62, 0), Vector3(0, 0.22 + k * 0.62, 0), 0.065, 0.065, 6, k == 5)
	)


## Berglaterne: Holzpfosten mit Eisenlampe
static func laterne() -> ArrayMesh:
	return _hol("laterne", func(b: StilMesh) -> void:
		b.set_col(Color("8a5634"))
		b.box(Vector3(0, 2.0, 0), Vector3(0.28, 4.6, 0.28), 0.05)
		b.box(Vector3(0, 4.05, -0.55), Vector3(0.2, 0.2, 1.4), 0.04, true)
		b.tube(Vector3(0, 3.2, 0), Vector3(0, 3.95, -0.8), 0.07, 0.07, 5)
		b.set_col(Color("a9a2b5"))
		b.box(Vector3(0, 0.15, 0), Vector3(0.6, 0.8, 0.6), 0.12)
		b.set_col(Color("3a3f55"))
		b.tube(Vector3(0, 4.0, -1.1), Vector3(0, 3.75, -1.1), 0.03, 0.03, 4)
		b.lathe(Vector3(0, 3.55, -1.1), [Vector2(0.34, 0), Vector2(0.0, 0.3)], 6)
		b.set_col(Color("ffd07a"), N, 2.2)
		b.lathe(Vector3(0, 3.0, -1.1), [Vector2(0.16, 0), Vector2(0.27, 0.55)], 6)
		b.set_col(Color("3a3f55"))
		b.lathe(Vector3(0, 2.92, -1.1), [Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0, 0.1)], 6)
	)


## Wegweiser mit gelben Tafeln
static func wegweiser(v: int) -> ArrayMesh:
	return _hol("weg%d" % v, func(b: StilMesh) -> void:
		b.set_col(Color("8a5634"))
		b.tube(Vector3(0, -0.4, 0), Vector3(0, 3.6, 0), 0.1, 0.08, 7)
		var tx: Array = [["GIPFEL 2H", "HÜTTE 20M", "SEE 1H"], ["GLETSCHER", "ALM 40M", "TAL 3H"]][v]
		for k in 3:
			var sg := 1.0 if k % 2 == 0 else -1.0
			b.m = Transform3D(Basis(Vector3.UP, 0.25 * sg), Vector3(0, 3.2 - k * 0.52, -0.12))
			b.set_col(Color("ffc928"))
			b.poly([Vector2(-0.2 * sg, -0.2), Vector2(1.5 * sg, -0.2), Vector2(1.8 * sg, 0.0), Vector2(1.5 * sg, 0.2), Vector2(-0.2 * sg, 0.2)], 0.0, -1.0)
			b.nur_fein = true
			b.set_col(Color("20242f"))
			StilHaus.schrift(b, tx[k], Vector3(0.68 * sg, 0, -0.03), 0.24)
			b.nur_fein = false
		b.m = Transform3D.IDENTITY
	)


## Kehrentafel mit Pfeilen: Bretterwand auf Pfosten, 8 m breit. nr = Kehre, ri = +1 Pfeile nach +x
static func kehre(nr: int, ri: float) -> ArrayMesh:
	return _hol("kehre%d%d" % [nr, int(ri)], func(b: StilMesh) -> void:
		b.set_col(Color("8a5634"))
		for x: float in [-3.6, 0.0, 3.6]:
			b.box(Vector3(x, 1.6, 0.2), Vector3(0.3, 4.4, 0.3), 0.05)
		b.set_col(Color("d8352f"))
		b.box(Vector3(0, 2.2, 0), Vector3(8.4, 1.5, 0.16), 0.05, true)
		b.set_col(Color("fffaf0"), N, 0.6)
		for k in 5:
			var x := (k - 2) * 1.55
			b.poly([Vector2(x - 0.4 * ri, 1.65), Vector2(x, 1.65), Vector2(x + 0.5 * ri, 2.2), Vector2(x + 0.1 * ri, 2.2)], -0.1, -1.0)
			b.poly([Vector2(x - 0.4 * ri, 2.75), Vector2(x + 0.1 * ri, 2.2), Vector2(x + 0.5 * ri, 2.2), Vector2(x, 2.75)], -0.1, -1.0)
		b.set_col(Color("6a4a34"))
		b.box(Vector3(0, 3.65, 0), Vector3(3.6, 0.9, 0.16), 0.05, true)
		b.set_col(Color("fff3df"))
		StilHaus.schrift(b, "KEHRE %d" % nr, Vector3(0, 3.65, -0.12), 0.6)
		b.set_col(SCHNEE)
		b.ball(Vector3(0, 4.12, 0), Vector3(1.9, 0.16, 0.26), 12, 5)
		b.ball(Vector3(2.9, 2.98, 0), Vector3(1.2, 0.14, 0.24), 10, 5)
		b.ball(Vector3(-2.9, 2.98, 0), Vector3(1.2, 0.14, 0.24), 10, 5)
	)


## Zelt der Fans
static func zelt() -> ArrayMesh:
	return _hol("zelt", func(b: StilMesh) -> void:
		b.set_col(Color.WHITE, A)
		for sg: float in [-1.0, 1.0]:
			b.quad(Vector3(sg * 1.4, 0, -1.6), Vector3(sg * 1.4, 0, 1.6), Vector3(0, 1.7, 1.3), Vector3(0, 1.7, -1.3), Vector3(sg * 0.77, 0.64, 0))
		b.set_col(Color(0.7, 0.7, 0.72), A)
		b.tri(Vector3(-1.4, 0, 1.6), Vector3(1.4, 0, 1.6), Vector3(0, 1.7, 1.3), Vector3.BACK, Vector3.BACK, Vector3.BACK)
		b.set_col(Color("fff0c9"))
		b.tri(Vector3(-1.4, 0, -1.6), Vector3(1.4, 0, -1.6), Vector3(0, 1.7, -1.3), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
		b.set_col(Color("3a3550"))
		b.tri(Vector3(-0.5, 0, -1.63), Vector3(0.5, 0, -1.63), Vector3(0, 1.3, -1.42), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
	)


static func schneemann() -> ArrayMesh:
	return _hol("schneemann", func(b: StilMesh) -> void:
		b.set_col(SCHNEE)
		b.ball(Vector3(0, 0.6, 0), Vector3(0.85, 0.78, 0.85), 14, 9)
		b.ball(Vector3(0, 1.65, 0), Vector3(0.6, 0.56, 0.6), 12, 8)
		b.ball(Vector3(0, 2.4, 0), Vector3(0.42, 0.4, 0.42), 12, 8)
		b.set_col(Color("ff7a2f"))
		b.tube(Vector3(0, 2.42, -0.38), Vector3(0, 2.38, -0.95), 0.09, 0.0, 7)
		b.set_col(Color("20242f"))
		for q: Vector3 in [Vector3(-0.14, 2.54, -0.37), Vector3(0.14, 2.54, -0.37), Vector3(0, 1.85, -0.57), Vector3(0, 1.6, -0.6), Vector3(0, 1.35, -0.58)]:
			b.ball(q, Vector3(0.06, 0.06, 0.05), 6, 4)
		b.lathe(Vector3(0, 2.7, 0), [Vector2(0.55, 0), Vector2(0.55, 0.07), Vector2(0.34, 0.08), Vector2(0.32, 0.6), Vector2(0, 0.6)], 14)
		b.set_col(Color.WHITE, A)
		b.lathe(Vector3(0, 2.0, 0), [Vector2(0.42, 0), Vector2(0.5, 0.12), Vector2(0.4, 0.24)], 12)
		b.box(Vector3(0.3, 1.75, -0.45), Vector3(0.2, 0.7, 0.08), 0.03, true)
		b.set_col(Color("7a4a34"))
		for sg: float in [-1.0, 1.0]:
			b.tube(Vector3(sg * 0.5, 1.8, 0), Vector3(sg * 1.3, 2.3, -0.1), 0.05, 0.03, 5)
	)


static func iglu() -> ArrayMesh:
	return _hol("iglu", func(b: StilMesh) -> void:
		for q in 5:
			var e0 := q * PI * 0.5 / 5
			var e1 := (q + 1) * PI * 0.5 / 5
			var n := 14 - q * 2
			for k in n:
				var a0 := (k + q * 0.5) * TAU / n + 0.012
				var a1 := (k + 1 + q * 0.5) * TAU / n - 0.012
				b.set_col(SCHNEE if (k + q) % 2 == 0 else SCHNEE_S)
				var f := func(a: float, e: float) -> Vector3: return Vector3(cos(e) * cos(a), sin(e), cos(e) * sin(a))
				b.quad_n(f.call(a0, e0) * 2.4, f.call(a1, e0) * 2.4, f.call(a1, e1 - 0.02) * 2.4, f.call(a0, e1 - 0.02) * 2.4, f.call(a0, e0), f.call(a1, e0), f.call(a1, e1), f.call(a0, e1))
		b.set_col(Color("9fd3f5"))
		b.ball(Vector3(0, 0, 0), Vector3(2.33, 2.33, 2.33), 14, 8)
		b.set_col(SCHNEE_S)
		b.box(Vector3(0, 0.6, -2.5), Vector3(1.9, 1.5, 1.4), 0.4)
		b.set_col(Color("ffd07a"), N, 1.0)
		b.poly(StilMesh.bogen(0, 0, 1.0, 0.6), -3.22, -1.0)
	)


## Startbogen: Rundholz mit Steinbockgehörn, Vorderseite -z
static func starttor(W2: float) -> ArrayMesh:
	return _hol("starttor", func(b: StilMesh) -> void:
		var r := _rng(9)
		for sx: float in [-1.0, 1.0]:
			# Steinsockel und Stämme
			for k in 9:
				_brocken(b, r, Vector3(sx * W2 + r.randf_range(-0.7, 0.7), 0.4 + (k / 3) * 0.7, r.randf_range(-0.8, 0.8)), Vector3(0.75, 0.6, 0.75), k > 5)
			for z: float in [-0.55, 0.55]:
				b.set_col(Color("9a5f38"))
				b.tube(Vector3(sx * W2, 0, z), Vector3(sx * W2, 8.6, z), 0.42, 0.36, 12)
				b.set_col(Color("e0a566"))
				b.tube(Vector3(sx * W2, 8.6, z), Vector3(sx * W2, 8.65, z), 0.36, 0.3, 12)
			b.set_col(Color("b9794c"))
			b.tube(Vector3(sx * W2, 5.2, 0), Vector3(sx * (W2 - 2.6), 7.7, 0), 0.24, 0.22, 9)
			for q in 3:
				b.set_col(Color("fff4e2"))
				b.tube(Vector3(sx * W2, 3.0 + q * 0.22, -0.98), Vector3(sx * W2, 3.0 + q * 0.22, 0.98), 0.1, 0.1, 6)
		b.set_col(Color("9a5f38"))
		for y: float in [7.7, 10.5]:
			b.tube(Vector3(-W2 - 1.4, y, 0), Vector3(W2 + 1.4, y, 0), 0.4, 0.4, 12)
		b.set_col(Color("6a3f28"))
		b.box(Vector3(0, 9.1, 0), Vector3(W2 * 2.0 - 0.6, 2.3, 0.4), 0.08, true)
		b.set_col(Color("fff3df"), N, 0.9)
		for z: float in [-1.0, 1.0]:
			b.m = Transform3D(Basis(Vector3.UP, 0.0 if z < 0.0 else PI), Vector3.ZERO)
			StilHaus.schrift(b, "KURVENFIEBER", Vector3(0, 9.1, -0.26), 1.75)
		b.m = Transform3D.IDENTITY
		# flaches Giebeldach mit Schnee
		for sg: float in [-1.0, 1.0]:
			var nn := Vector3(sg * 0.2, 1, 0).normalized()
			b.set_col(Color("5d4036"))
			b.quad(Vector3(sg * (W2 + 2.4), 10.4, -1.8), Vector3(sg * (W2 + 2.4), 10.4, 1.8), Vector3(0, 13.0, 1.8), Vector3(0, 13.0, -1.8), nn)
			b.set_col(SCHNEE)
			b.quad(Vector3(sg * (W2 + 2.5), 10.8, -1.75), Vector3(sg * (W2 + 2.5), 10.8, 1.75), Vector3(0, 13.5, 1.75), Vector3(0, 13.5, -1.75), nn)
			for z: float in [-1.9, 1.9]:
				b.set_col(SCHNEE_S)
				b.quad(Vector3(sg * (W2 + 2.5), 10.4, z), Vector3(sg * (W2 + 2.5), 10.8, z * 0.92), Vector3(0, 13.5, z * 0.92), Vector3(0, 13.1, z), Vector3(0, 0, signf(z)))
				b.set_col(Color("e0a566"))
				b.quad(Vector3(sg * (W2 + 2.4), 10.0, z), Vector3(sg * (W2 + 2.4), 10.42, z), Vector3(0, 13.1, z), Vector3(0, 12.6, z), Vector3(0, 0, signf(z)))
				for k in 14:
					b.set_col(Color("bfeeff"), LK)
					var t := (k + 0.5) / 14.0
					var p := Vector3(sg * (W2 + 2.4) * (1 - t), lerpf(10.0, 12.6, t), z)
					b.tube(p, p - Vector3(0, 0.35 + 0.5 * absf(sin(k * 2.3)), 0), 0.07, 0.0, 5, false)
		# Gehörn und Kuhglocken
		for z: float in [-1.0, 1.0]:
			b.m = Transform3D(Basis(Vector3.UP, 0.0 if z < 0.0 else PI) * Basis.from_scale(Vector3.ONE * 2.1), Vector3(0, 11.0, z * 2.0))
			_gehoern_front(b)
			b.m = Transform3D.IDENTITY
			for sx: float in [-1.0, 1.0]:
				b.set_col(Color("d8352f"))
				b.box(Vector3(sx * 7.6, 7.2, z * 0.35), Vector3(0.24, 0.8, 0.08), 0.02, true)
				b.set_col(Color("f0b83a"), LK)
				b.lathe(Vector3(sx * 7.6, 5.85, z * 0.35), [Vector2(0.6, 0), Vector2(0.5, 0.2), Vector2(0.42, 0.75), Vector2(0.25, 1.0), Vector2(0, 1.05)], 14)
	)


static func _gehoern_front(b: StilMesh) -> void:
	b.set_col(Color("9a7a5e"))
	b.ball(Vector3(0, 0, 0), Vector3(0.26, 0.36, 0.2), 12, 8)
	b.ball(Vector3(0, -0.28, -0.12), Vector3(0.15, 0.2, 0.18), 10, 7)
	b.set_col(Color("20242f"))
	for sg: float in [-1.0, 1.0]:
		b.ball(Vector3(sg * 0.17, 0.05, -0.15), Vector3(0.04, 0.05, 0.03), 6, 4)
	for sg: float in [-1.0, 1.0]:
		var p := Vector3(sg * 0.12, 0.3, 0)
		for k in 9:
			var a := 1.35 - k * 0.27
			var q := p + Vector3(sg * cos(a) * 0.2, sin(a) * 0.2, 0)
			b.set_col(Color("c9b48e") if k % 2 == 0 else Color("a08a68"))
			var rr := 0.12 - k * 0.011
			b.tube(p, q, rr, rr - 0.011, 8, k == 8)
			p = q


# ---------- Tiere ----------
static func adler() -> ArrayMesh:
	return _hol("adler", func(b: StilMesh) -> void:
		b.set_col(Color("6a4630"))
		b.ball(Vector3.ZERO, Vector3(0.75, 0.24, 0.25), 12, 8)
		b.set_col(Color("e8c98a"))
		b.ball(Vector3(0.72, 0.1, 0), Vector3(0.24, 0.19, 0.18), 10, 7)
		b.set_col(Color("ffb627"))
		b.tube(Vector3(0.9, 0.1, 0), Vector3(1.12, 0.0, 0), 0.08, 0.0, 7)
		b.set_col(Color("20242f"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.82, 0.16, sg * 0.13), Vector3(0.035, 0.035, 0.03), 5, 4)
		for sg: float in [-1.0, 1.0]:
			# Schwinge: Arm, Deckfedern, einzelne Handschwingen
			b.set_col(Color("7d5538"))
			b.quad(Vector3(0.42, 0.05, sg * 0.15), Vector3(0.5, 0.05, sg * 1.3), Vector3(-0.1, 0.04, sg * 1.35), Vector3(-0.35, 0.04, sg * 0.15), Vector3.UP)
			b.set_col(Color("5a3a28"))
			b.quad(Vector3(-0.1, 0.03, sg * 1.35), Vector3(-0.35, 0.03, sg * 0.15), Vector3(-0.62, 0.02, sg * 0.25), Vector3(-0.45, 0.02, sg * 1.3), Vector3.UP)
			b.quad(Vector3(0.5, 0.05, sg * 1.3), Vector3(0.36, 0.05, sg * 1.8), Vector3(-0.3, 0.04, sg * 1.75), Vector3(-0.45, 0.03, sg * 1.3), Vector3.UP)
			for k in 6:
				b.set_col(Color("3f2a22") if k % 2 == 0 else Color("4d3428"))
				var o := Vector3(0.34 - k * 0.12, 0.05, sg * 1.76)
				var sp := Vector3(0.42 - k * 0.24, 0.06, sg * (2.55 - k * 0.09))
				b.tri(o + Vector3(0.07, 0, 0), o - Vector3(0.09, 0, 0), sp, Vector3.UP, Vector3.UP, Vector3.UP)
			b.set_col(Color("f3e6d0"))
			b.quad(Vector3(0.2, 0.0, sg * 1.2), Vector3(0.18, 0.0, sg * 1.7), Vector3(-0.1, 0.0, sg * 1.7), Vector3(-0.12, 0.0, sg * 1.2), Vector3.DOWN)
		for k in 5:
			b.set_col(Color("f3e6d0") if k % 2 == 0 else Color("4d3428"))
			var a := (k - 2) * 0.2
			b.tri(Vector3(-0.6, 0.02, (k - 2) * 0.05 - 0.06), Vector3(-0.6, 0.02, (k - 2) * 0.05 + 0.06), Vector3(-1.25, 0.02, sin(a) * 0.8), Vector3.UP, Vector3.UP, Vector3.UP)
	)


static func dohle() -> ArrayMesh:
	return _hol("dohle", func(b: StilMesh) -> void:
		b.set_col(Color("2a2a3a"))
		b.ball(Vector3.ZERO, Vector3(0.34, 0.13, 0.13), 8, 6)
		b.set_col(Color("ffc21f"))
		b.tube(Vector3(0.32, 0.03, 0), Vector3(0.5, 0.0, 0), 0.04, 0.0, 5)
		b.set_col(Color("20202e"))
		for sg: float in [-1.0, 1.0]:
			b.quad(Vector3(0.18, 0.03, 0), Vector3(0.12, 0.03, sg * 0.5), Vector3(-0.14, 0.03, sg * 0.5), Vector3(-0.18, 0.03, 0), Vector3.UP)
			b.tri(Vector3(0.12, 0.03, sg * 0.5), Vector3(-0.14, 0.03, sg * 0.5), Vector3(-0.16, 0.03, sg * 0.95), Vector3.UP, Vector3.UP, Vector3.UP)
		b.tri(Vector3(-0.25, 0.02, 0), Vector3(-0.6, 0.02, 0.14), Vector3(-0.6, 0.02, -0.14), Vector3.UP, Vector3.UP, Vector3.UP)
	)


## v 0 Bock mit großem Gehörn, 1 Geiß, 2 Kitz
static func steinbock(v: int) -> ArrayMesh:
	return _hol("bock%d" % v, func(b: StilMesh) -> void:
		var fe: Color = [Color("8a6a52"), Color("b08a66"), Color("c9a07a")][v]
		var du := fe.darkened(0.35)
		b.set_col(fe)
		b.ball(Vector3(-0.05, 0.98, 0), Vector3(0.72, 0.34, 0.29), 14, 10)
		b.ball(Vector3(0.42, 1.05, 0), Vector3(0.34, 0.36, 0.27), 12, 8)
		b.ball(Vector3(-0.52, 1.0, 0), Vector3(0.3, 0.32, 0.28), 12, 8)
		b.set_col(Color("f0e2cc"))
		b.ball(Vector3(0.0, 0.84, 0), Vector3(0.6, 0.24, 0.24), 12, 7)
		for sx: float in [-1.0, 1.0]:
			for sg: float in [-1.0, 1.0]:
				var x := -0.5 if sx < 0.0 else 0.44
				b.set_col(fe)
				b.tube(Vector3(x, 0.95, sg * 0.15), Vector3(x + (0.08 if sx < 0.0 else 0.0), 0.48, sg * 0.16), 0.13, 0.075, 8)
				b.set_col(du)
				b.tube(Vector3(x + (0.08 if sx < 0.0 else 0.0), 0.5, sg * 0.16), Vector3(x, 0.06, sg * 0.16), 0.07, 0.05, 7)
				b.set_col(Color("2a2430"))
				b.tube(Vector3(x + 0.02, 0.08, sg * 0.16), Vector3(x + 0.03, 0.0, sg * 0.16), 0.06, 0.075, 7)
		b.set_col(du)
		b.tube(Vector3(-0.78, 1.12, 0), Vector3(-0.92, 1.25, 0), 0.06, 0.02, 6)
		var i0 := b.v.size()
		var f0 := b.fern.v.size()
		b.set_col(fe)
		b.tube(Vector3(0.48, 1.12, 0), Vector3(0.78, 1.52, 0), 0.23, 0.15, 10)
		b.ball(Vector3(0.86, 1.6, 0), Vector3(0.19, 0.17, 0.15), 11, 8)
		b.ball(Vector3(1.02, 1.52, 0), Vector3(0.18, 0.105, 0.1), 10, 7)
		b.set_col(du)
		b.ball(Vector3(1.17, 1.52, 0), Vector3(0.05, 0.06, 0.07), 7, 5)
		if v == 0:
			b.tube(Vector3(0.95, 1.44, 0), Vector3(0.9, 1.18, 0), 0.07, 0.0, 6)
		b.set_col(Color("1c1a26"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.94, 1.64, sg * 0.125), Vector3(0.035, 0.04, 0.025), 6, 5)
			b.set_col(fe)
			b.ball(Vector3(0.76, 1.68, sg * 0.2), Vector3(0.05, 0.05, 0.13), 7, 5)
			b.set_col(Color("1c1a26"))
		# Gehörn: großer Bogen nach hinten mit Wülsten
		var nk: int = [13, 5, 2][v]
		for sg: float in [-1.0, 1.0]:
			var p := Vector3(0.86, 1.74, sg * 0.07)
			var gr: float = [0.085, 0.045, 0.03][v]
			for k in nk:
				var a := 1.5 + k * 0.16
				var q := p + Vector3(cos(a) * 0.105, sin(a) * 0.105, sg * 0.016)
				var rr := gr * (1.0 - 0.8 * k / nk)
				b.set_col(Color("b59f78") if k % 2 == 0 else Color("8a7654"))
				b.tube(p, q, rr * (1.18 if k % 2 == 0 else 0.95), rr, 7, k == nk - 1)
				p = q
		_kopf(b, i0, f0)
	)


static func murmel() -> ArrayMesh:
	return _hol("murmel", func(b: StilMesh) -> void:
		var fe := Color("b07f4c")
		b.set_col(fe)
		b.ball(Vector3(0, 0.34, 0), Vector3(0.24, 0.38, 0.25), 12, 9)
		b.ball(Vector3(0.04, 0.78, 0), Vector3(0.19, 0.17, 0.17), 11, 8)
		b.set_col(Color("f0d3a0"))
		b.ball(Vector3(0.09, 0.34, 0), Vector3(0.18, 0.31, 0.18), 10, 7)
		b.ball(Vector3(0.18, 0.74, 0), Vector3(0.1, 0.09, 0.11), 8, 6)
		b.set_col(Color("3a2a2a"))
		b.ball(Vector3(0.28, 0.77, 0), Vector3(0.035, 0.03, 0.04), 6, 4)
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.15, 0.85, sg * 0.1), Vector3(0.03, 0.04, 0.03), 6, 5)
		b.set_col(Color("fffaf0"))
		b.box(Vector3(0.27, 0.68, 0), Vector3(0.03, 0.08, 0.07))
		b.set_col(fe.darkened(0.2))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(-0.02, 0.92, sg * 0.13), Vector3(0.04, 0.06, 0.05), 6, 4)
			b.tube(Vector3(0.1, 0.5, sg * 0.18), Vector3(0.24, 0.4, sg * 0.08), 0.055, 0.045, 6)
			b.ball(Vector3(0.12, 0.05, sg * 0.14), Vector3(0.14, 0.06, 0.07), 7, 5)
		b.ball(Vector3(-0.32, 0.1, 0), Vector3(0.24, 0.08, 0.09), 8, 5)
	)


## Erdhügel vor dem Murmeltierbau
static func bau() -> ArrayMesh:
	return _hol("bau", func(b: StilMesh) -> void:
		b.set_col(Color("8a6248"))
		for k in 9:
			var a := k * TAU / 9
			b.ball(Vector3(cos(a) * 0.55, 0.02, sin(a) * 0.55), Vector3(0.26, 0.17, 0.26), 7, 5)
		b.set_col(Color("3a2a2a"))
		b.lathe(Vector3(0, 0.05, 0), [Vector2(0.5, 0), Vector2(0, 0.0)], 10)
	)


static func hase() -> ArrayMesh:
	return _hol("hase", func(b: StilMesh) -> void:
		b.set_col(Color("ffffff"))
		b.ball(Vector3(-0.05, 0.3, 0), Vector3(0.36, 0.24, 0.2), 11, 8)
		b.ball(Vector3(0.32, 0.46, 0), Vector3(0.17, 0.15, 0.13), 10, 7)
		b.ball(Vector3(-0.42, 0.36, 0), Vector3(0.1, 0.1, 0.1), 7, 5)
		for sg: float in [-1.0, 1.0]:
			b.set_col(Color("ffffff"))
			b.ball(Vector3(0.22, 0.76, sg * 0.07), Vector3(0.05, 0.22, 0.035), 7, 6)
			b.set_col(Color("ffb3c4"))
			b.ball(Vector3(0.25, 0.76, sg * 0.075), Vector3(0.035, 0.17, 0.025), 6, 5)
			b.set_col(Color("20242f"))
			b.ball(Vector3(0.23, 0.96, sg * 0.07), Vector3(0.03, 0.05, 0.03), 5, 4)
			b.ball(Vector3(0.41, 0.5, sg * 0.09), Vector3(0.025, 0.03, 0.025), 5, 4)
			b.set_col(Color("f0f5fc"))
			b.ball(Vector3(-0.2, 0.1, sg * 0.15), Vector3(0.2, 0.08, 0.07), 7, 5)
			b.ball(Vector3(0.2, 0.12, sg * 0.1), Vector3(0.09, 0.12, 0.05), 6, 5)
	)


static func bernhardiner() -> ArrayMesh:
	return _hol("bernhardiner", func(b: StilMesh) -> void:
		b.set_col(Color("fffaf2"))
		b.ball(Vector3(0.2, 0.75, 0), Vector3(0.42, 0.42, 0.34), 12, 8)
		b.set_col(Color("b5622f"))
		b.ball(Vector3(-0.3, 0.72, 0), Vector3(0.55, 0.4, 0.37), 12, 8)
		b.set_col(Color("fffaf2"))
		for x: float in [-0.55, 0.35]:
			for sg: float in [-1.0, 1.0]:
				b.tube(Vector3(x, 0.65, sg * 0.2), Vector3(x + 0.02, 0.05, sg * 0.2), 0.15, 0.11, 8)
				b.ball(Vector3(x + 0.08, 0.07, sg * 0.2), Vector3(0.17, 0.08, 0.12), 7, 5)
		b.set_col(Color("b5622f"))
		b.tube(Vector3(-0.75, 0.85, 0), Vector3(-1.15, 1.15, 0.1), 0.12, 0.05, 7)
		var i0 := b.v.size()
		var f0 := b.fern.v.size()
		b.set_col(Color("fffaf2"))
		b.ball(Vector3(0.62, 1.22, 0), Vector3(0.29, 0.28, 0.27), 12, 9)
		b.ball(Vector3(0.88, 1.12, 0), Vector3(0.2, 0.15, 0.17), 10, 7)
		b.set_col(Color("b5622f"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.62, 1.32, sg * 0.15), Vector3(0.24, 0.2, 0.15), 9, 6)
			b.ball(Vector3(0.52, 1.18, sg * 0.3), Vector3(0.12, 0.22, 0.06), 8, 6)
		b.set_col(Color("20242f"))
		b.ball(Vector3(1.07, 1.18, 0), Vector3(0.06, 0.06, 0.08), 7, 5)
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.84, 1.3, sg * 0.12), Vector3(0.035, 0.045, 0.035), 6, 5)
		b.set_col(Color("ff6f8a"))
		b.ball(Vector3(0.98, 1.0, 0), Vector3(0.07, 0.09, 0.05), 6, 5)
		# Fässchen
		b.set_col(Color("a8683c"))
		b.tube(Vector3(0.62, 0.86, -0.17), Vector3(0.62, 0.86, 0.17), 0.14, 0.14, 10)
		b.set_col(Color("ffcf5c"), LK)
		for z: float in [-0.12, 0.12]:
			b.tube(Vector3(0.62, 0.86, z - 0.02), Vector3(0.62, 0.86, z + 0.02), 0.152, 0.152, 10)
		_kopf(b, i0, f0)
	)


## Yeti: winkt (Bewegung aus leben.gdshader Art 6, UV.y an den Armen), schaut nach -z
static func yeti() -> ArrayMesh:
	return _hol("yeti", func(b: StilMesh) -> void:
		var r := _rng(66)
		var zott := func(o: Vector3, g: Vector3, n: int) -> void:
			b.set_col(Color("eef6ff"))
			b.ball(o, g, 14, 10)
			b.nur_fein = true
			for k in n:
				var y := 1.0 - 2.0 * (k + 0.5) / n
				var a := k * 2.4
				var d := Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y))
				b.set_col(Color("ffffff") if k % 2 == 0 else Color("cfe0f5"))
				b.tube(o + d * g * 0.94, o + d * g * 1.05 + Vector3(0, -0.3, 0) + d * 0.08, 0.15, 0.0, 5, false)
			b.nur_fein = false
		for sg: float in [-1.0, 1.0]:
			zott.call(Vector3(sg * 0.5, 0.6, 0), Vector3(0.42, 0.7, 0.42), 26)
			b.set_col(Color("7fb0e0"))
			b.ball(Vector3(sg * 0.5, 0.12, -0.25), Vector3(0.38, 0.16, 0.5), 9, 6)
		zott.call(Vector3(0, 2.0, 0), Vector3(1.05, 1.2, 0.8), 80)
		zott.call(Vector3(0, 3.3, -0.05), Vector3(0.68, 0.66, 0.6), 44)
		b.set_col(Color("7fb0e0"))
		b.ball(Vector3(0, 3.25, -0.38), Vector3(0.46, 0.42, 0.32), 12, 9)
		b.set_col(Color("ffffff"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(sg * 0.18, 3.38, -0.65), Vector3(0.13, 0.15, 0.08), 9, 6)
		b.set_col(Color("20242f"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(sg * 0.17, 3.38, -0.72), Vector3(0.06, 0.08, 0.04), 7, 5)
		b.ball(Vector3(0, 3.06, -0.67), Vector3(0.2, 0.12, 0.06), 9, 6)
		b.set_col(Color("ffffff"))
		for sg: float in [-1.0, 1.0]:
			b.tube(Vector3(sg * 0.1, 3.12, -0.73), Vector3(sg * 0.1, 3.0, -0.75), 0.035, 0.0, 5)
		for sg: float in [-1.0, 1.0]:
			b.set_col(Color("5a4a6e"))
			b.tube(Vector3(sg * 0.42, 3.75, -0.05), Vector3(sg * 0.72, 4.15, -0.05), 0.13, 0.0, 7)
			var i0 := b.v.size()
			var f0 := b.fern.v.size()
			zott.call(Vector3(sg * 1.25, 2.95, -0.05), Vector3(0.36, 0.75, 0.36), 26)
			b.set_col(Color("7fb0e0"))
			b.ball(Vector3(sg * 1.4, 3.75, -0.1), Vector3(0.27, 0.3, 0.2), 9, 7)
			_kopf(b, i0, f0)
	)


## Mammut im Eis (vorwärts = +X)
static func mammut() -> ArrayMesh:
	return _hol("mammut", func(b: StilMesh) -> void:
		var fe := Color("8a4f34")
		b.set_col(fe)
		b.ball(Vector3(-0.3, 2.3, 0), Vector3(1.75, 1.15, 0.95), 16, 11)
		b.ball(Vector3(0.7, 2.75, 0), Vector3(0.95, 0.95, 0.85), 14, 9)
		b.ball(Vector3(1.75, 3.1, 0), Vector3(0.75, 0.85, 0.65), 14, 10)
		b.ball(Vector3(1.6, 3.75, 0), Vector3(0.5, 0.45, 0.45), 11, 7)
		for x: float in [-1.35, 0.75]:
			for sg: float in [-1.0, 1.0]:
				b.tube(Vector3(x, 2.0, sg * 0.5), Vector3(x, 0.0, sg * 0.5), 0.45, 0.36, 10)
		b.set_col(fe.darkened(0.25))
		for k in 22:
			var x := -1.8 + k * 0.17
			for sg: float in [-1.0, 1.0]:
				b.tube(Vector3(x, 1.9, sg * 0.85), Vector3(x - 0.05, 0.85 + 0.25 * sin(k * 1.9), sg * 0.8), 0.17, 0.0, 5, false)
		var p := Vector3(2.35, 2.9, 0)
		for k in 9:
			var a := -1.45 + k * 0.17
			var q := p + Vector3(cos(a) * 0.32, sin(a) * 0.32, 0)
			b.set_col(fe.lightened(0.05 if k % 2 == 0 else 0.0))
			b.tube(p, q, 0.27 - k * 0.018, 0.255 - k * 0.018, 9)
			p = q
		for sg: float in [-1.0, 1.0]:
			b.set_col(fe.darkened(0.12))
			b.ball(Vector3(1.45, 3.1, sg * 0.75), Vector3(0.35, 0.45, 0.1), 9, 7)
			b.set_col(Color("20242f"))
			b.ball(Vector3(2.2, 3.25, sg * 0.42), Vector3(0.08, 0.1, 0.06), 7, 5)
			var t := Vector3(2.2, 2.65, sg * 0.38)
			for k in 12:
				var a := -1.0 + k * 0.22
				var q := t + Vector3(cos(a) * 0.27, sin(a) * 0.27, sg * (0.07 if k < 5 else -0.06))
				b.set_col(Color("fff3da"), LK)
				b.tube(t, q, 0.15 - k * 0.011, 0.139 - k * 0.011, 8, k == 11)
				t = q
	)


static func skifahrer() -> ArrayMesh:
	return _hol("ski", func(b: StilMesh) -> void:
		for sg: float in [-1.0, 1.0]:
			b.set_col(Color("ffb627"), LK)
			b.box(Vector3(0.1, 0.05, sg * 0.16), Vector3(1.9, 0.04, 0.12), 0.0, true)
			b.set_col(Color("20242f"))
			b.box(Vector3(0.0, 0.16, sg * 0.16), Vector3(0.36, 0.22, 0.14), 0.04)
			b.set_col(Color("2f3a5e"))
			b.tube(Vector3(-0.02, 0.25, sg * 0.15), Vector3(0.2, 0.6, sg * 0.14), 0.09, 0.11, 7)
			b.tube(Vector3(0.2, 0.6, sg * 0.14), Vector3(-0.1, 0.95, sg * 0.1), 0.11, 0.14, 7)
			b.set_col(Color.WHITE, A)
			b.tube(Vector3(0.12, 1.4, sg * 0.22), Vector3(0.42, 1.15, sg * 0.42), 0.08, 0.07, 6)
			b.set_col(Color("e0e6f0"))
			b.tube(Vector3(0.45, 1.15, sg * 0.43), Vector3(-0.25, 0.1, sg * 0.6), 0.02, 0.015, 4)
		b.set_col(Color.WHITE, A)
		b.tube(Vector3(-0.1, 0.92, 0), Vector3(0.16, 1.5, 0), 0.21, 0.2, 9)
		b.set_col(Color("f2c09a"))
		b.ball(Vector3(0.28, 1.74, 0), Vector3(0.18, 0.2, 0.18), 9, 7)
		b.set_col(Color.WHITE, A)
		b.ball(Vector3(0.25, 1.82, 0), Vector3(0.2, 0.18, 0.2), 9, 6)
		b.set_col(Color("20242f"), LK)
		b.box(Vector3(0.44, 1.78, 0), Vector3(0.06, 0.1, 0.24), 0.02, true)
	)


static func gleitschirm() -> ArrayMesh:
	return _hol("gleit", func(b: StilMesh) -> void:
		var seg := 16
		for k in seg:
			var t0 := lerpf(-1.05, 1.05, float(k) / seg)
			var t1 := lerpf(-1.05, 1.05, (k + 1.0) / seg)
			b.set_col(Color.WHITE, A if (k / 2) % 2 == 0 else S)
			var f := func(t: float, x: float, dy: float) -> Vector3: return Vector3(x * (1.0 - 0.32 * t * t), cos(t) * 6.0 + dy - 0.2, sin(t) * 6.0)
			var n0 := Vector3(0, cos(t0), sin(t0))
			var n1 := Vector3(0, cos(t1), sin(t1))
			for q: Array in [[-1.3, 0.0, 0.2, 0.42], [0.2, 0.42, 1.1, 0.3], [1.1, 0.3, 1.3, 0.0]]:
				b.quad_n(f.call(t0, q[0], q[1]), f.call(t1, q[0], q[1]), f.call(t1, q[2], q[3]), f.call(t0, q[2], q[3]), n0, n1, n1, n0)
			b.quad_n(f.call(t0, -1.3, 0.0), f.call(t1, -1.3, 0.0), f.call(t1, 1.3, 0.0), f.call(t0, 1.3, 0.0), -n0, -n1, -n1, -n0)
			if k % 3 == 1:
				b.set_col(Color("fff4e2"))
				for x: float in [-0.7, 0.8]:
					b.tube(f.call(t0, x, 0.0), Vector3(0.1, 0.9, 0), 0.015, 0.015, 3, false)
		b.set_col(Color("2f3a5e"))
		b.ball(Vector3(-0.1, 0.35, 0), Vector3(0.35, 0.4, 0.3), 9, 7)
		b.tube(Vector3(0.1, 0.2, 0), Vector3(0.95, 0.25, 0), 0.17, 0.1, 7)
		b.set_col(Color.WHITE, A)
		b.tube(Vector3(0.0, 0.35, 0), Vector3(0.05, 0.95, 0), 0.22, 0.17, 8)
		b.ball(Vector3(0.08, 1.2, 0), Vector3(0.19, 0.2, 0.19), 9, 7)
	)


static func forelle() -> ArrayMesh:
	return _hol("forelle", func(b: StilMesh) -> void:
		b.set_col(Color("6f9a7a"))
		b.ball(Vector3.ZERO, Vector3(0.62, 0.19, 0.12), 12, 8)
		b.set_col(Color("ff9a86"))
		b.ball(Vector3(0, -0.02, 0), Vector3(0.52, 0.06, 0.128), 10, 5)
		b.set_col(Color("f3ecd8"))
		b.ball(Vector3(0.02, -0.08, 0), Vector3(0.5, 0.12, 0.1), 10, 6)
		b.set_col(Color("20304a"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.45, 0.04, sg * 0.08), Vector3(0.035, 0.035, 0.03), 6, 4)
		b.set_col(Color("58806a"))
		var nn := Vector3(0, 0, 1)
		b.tri(Vector3(-0.5, 0, 0), Vector3(-0.92, 0.24, 0), Vector3(-0.8, 0, 0), nn, nn, nn)
		b.tri(Vector3(-0.5, 0, 0), Vector3(-0.92, -0.24, 0), Vector3(-0.8, 0, 0), nn, nn, nn)
		b.tri(Vector3(0.05, 0.15, 0), Vector3(-0.25, 0.34, 0), Vector3(-0.3, 0.12, 0), nn, nn, nn)
	)
