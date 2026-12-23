class_name NaturWald
extends RefCounted
## Bauteile für den Waldpass (stilisiert): Bäume, Pilze, Felsen mit Moos, Blockhäuser, Staumauer, Burg, Tiere.
## Nutzt StilMesh und das gemeinsame Material. Tiere bewegen sich über shaders/stil/leben_wald.gdshader:
## UV = (Körperteil, Gewicht), Teile siehe KOPF, BEIN_A usw.

const L := StilMesh.LAUB
const A := StilMesh.AKZENT
const N := StilMesh.NEON
const LK := StilMesh.LACK
const KOPF := 1.0
const BEIN_A := 2.0
const BEIN_B := 3.0
const SCHWANZ := 4.0
const FLUEGEL := 5.0
const RINDE := Color("7a5238")
const RINDE_D := Color("553828")
const MOOS := Color("7fae3a")


static func _hol(key: String, f: Callable) -> ArrayMesh:
	return StilNatur._hol("w_" + key, f)


static func _rng(s: int) -> RandomNumberGenerator:
	return StilNatur._rng(s)


# ---------- Helfer ----------
## Vertexfarben ab i0 nachträglich setzen: f(Punkt, Normale, Farbe) -> Farbe. Wirkt auf Nah- und Fernfassung.
static func _tönen(z: StilMesh, i0: int, f: Callable) -> void:
	for i in range(i0, z.v.size()):
		z.c[i] = f.call(z.v[i], z.n[i], z.c[i])


static func _moos(b: StilMesh, i0: int, j0: int, ab: float = 0.55, farbe: Color = MOOS) -> void:
	var f := func(_p: Vector3, nn: Vector3, c: Color) -> Color: return c.lerp(farbe, smoothstep(ab - 0.15, ab + 0.15, nn.y))
	_tönen(b, i0, f)
	if b.fern != null:
		_tönen(b.fern, j0, f)


## Schlauch entlang einer Punktliste mit Rillen (Rinde). Fernfassung mit wenigen Seiten.
static func _strang(b: StilMesh, pts: Array, rad: Array, seg: int, rille: float = 0.0, zahl: float = 7.0) -> void:
	if b.fern != null and not b.nur_fein:
		b.fern.m = b.m
		b.fern.col = b.col
		b.fern.kind = b.kind
		b.fern.par = b.par
		_strang_roh(b.fern, pts, rad, clampi(seg / 2, 4, 8), 0.0, zahl)
	b._tiefe += 1
	_strang_roh(b, pts, rad, seg, rille, zahl)
	b._tiefe -= 1


static func _strang_roh(b: StilMesh, pts: Array, rad: Array, seg: int, rille: float, zahl: float) -> void:
	var ringe: Array = []
	var nrm: Array = []
	var x := Vector3.ZERO
	for i in pts.size():
		var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - pts[maxi(i - 1, 0)]).normalized()
		if i == 0:
			x = d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
		else:
			x = (x - d * x.dot(d)).normalized()
		var y := d.cross(x)
		var r: Array[Vector3] = []
		var nn: Array[Vector3] = []
		for k in seg:
			var a := k * TAU / seg
			var e := x * cos(a) + y * sin(a)
			r.append((pts[i] as Vector3) + e * float(rad[i]) * (1.0 + rille * (sin(a * zahl + i * 0.35) * 0.6 + sin(a * zahl * 2.3 + i) * 0.4)))
			nn.append((e + (x * -sin(a) + y * cos(a)) * -rille * cos(a * zahl + i * 0.35) * 2.0).normalized())
		ringe.append(r)
		nrm.append(nn)
	for i in pts.size() - 1:
		for k in seg:
			var q := (k + 1) % seg
			b.quad_n(ringe[i][k], ringe[i][q], ringe[i + 1][q], ringe[i + 1][k], nrm[i][k], nrm[i][q], nrm[i + 1][q], nrm[i + 1][k])


static func _teil(b: StilMesh, i0: int, id: float, w: Callable = Callable()) -> void:
	for i in range(i0, b.v.size()):
		b.uv[i] = Vector2(id, w.call(b.v[i]) if w.is_valid() else 1.0)


# ---------- Bäume ----------
## Fichte: hängende Zweige in Etagen, Spitzen heller
static func tanne(v: int) -> ArrayMesh:
	return _hol("tanne%d" % v, func(b: StilMesh) -> void:
		var r := _rng(300 + v)
		var h: float = [13.0, 16.5, 10.0, 20.0][v]
		var br: float = [3.3, 3.6, 3.0, 4.0][v]
		var gr: Color = [Color("2f7d4a"), Color("236b52"), Color("4a9446"), Color("1f6056")][v]
		b.set_col(RINDE)
		b.tube(Vector3(0, -1.0, 0), Vector3(0, h * 0.5, 0), 0.34, 0.2, 8, false)
		var nl := 7 + (v % 2)
		for q in nl:
			var t := float(q) / (nl - 1)
			var y := lerpf(1.7, h - 1.5, pow(t, 0.92))
			var rr := br * pow(1.0 - t, 0.85) + 0.55
			var hh := h / nl * 1.75
			var c := gr.lerp(gr.lightened(0.18), t)
			b.fern.m = b.m
			b.fern.set_col(c.lightened(0.07), L)
			b.fern._tube(Vector3(0, y - rr * 0.32, 0), Vector3(0, y + hh * 0.72, 0), rr * 0.93, 0.0, 7, false)
			b.nur_fein = true
			b.set_col(c.darkened(0.2), L)
			b._tube(Vector3(0, y - rr * 0.22, 0), Vector3(0, y + hh * 0.72, 0), rr * 0.82, 0.0, 10, false)
			var nz := 17 - q
			for k in nz:
				var a := (k + 0.5 * (q % 2)) * TAU / nz + r.randf_range(-0.12, 0.12)
				var l := rr * r.randf_range(0.9, 1.1)
				var dir := Vector3(cos(a), 0, sin(a))
				var o := Vector3(0, y + hh * 0.34, 0)
				var i0 := b.v.size()
				b.set_col(c.lerp(c.darkened(0.12), r.randf()), L)
				b.blatt([o, o + dir * l * 0.45 + Vector3(0, -l * 0.2, 0), o + dir * l * 0.8 + Vector3(0, -l * 0.46, 0), o + dir * l * 1.06 + Vector3(0, -l * 0.55, 0)],
					[0.1, l * 0.2 + 0.08, l * 0.17 + 0.05, 0.02], Vector3(-sin(a), 0, cos(a)), 0.55)
				var hell := c.lightened(0.32).lerp(Color("b9d85a"), 0.22)
				_tönen(b, i0, func(p: Vector3, _n: Vector3, cc: Color) -> Color: return cc.lerp(hell, smoothstep(0.5, 1.08, Vector2(p.x, p.z).length() / l) * 0.75))
			b.nur_fein = false
		b.set_col(gr.lightened(0.3), L)
		b.tube(Vector3(0, h - 1.4, 0), Vector3(0, h + 0.7, 0), 0.3, 0.0, 6, false)
	)


const LAUB_N := 6
const LAUBFARBEN := ["f08a2c", "f7bd36", "dc4a34", "7fbf3f", "4f9f45", "f2a23a"]
## Laubbaum mit runden Kronen und einzelnen Blättern am Rand; 5 = Birke
static func laub(v: int) -> ArrayMesh:
	return _hol("laub%d" % v, func(b: StilMesh) -> void:
		var r := _rng(340 + v)
		var gr := Color(LAUBFARBEN[v])
		var nz := FastNoiseLite.new()
		nz.seed = v
		nz.frequency = 1.4
		var h: float = [8.5, 7.5, 9.5, 10.5, 9.0, 11.0][v]
		var birke := v == 5
		b.set_col(Color("f3ede2") if birke else RINDE)
		_strang(b, [Vector3(0, -0.8, 0), Vector3(0.05, 0.5, 0), Vector3(0.25, h * 0.35, 0.1), Vector3(0.1, h * 0.7, 0)], [0.55, 0.33, 0.24, 0.12] if not birke else [0.3, 0.2, 0.17, 0.09], 9, 0.08)
		if birke:
			b.nur_fein = true
			b.set_col(Color("3a3436"))
			for k in 11:
				var a := r.randf() * TAU
				var y := 0.6 + k * 0.42
				b.box(Vector3(cos(a) * 0.17 + y * 0.035, y, sin(a) * 0.17), Vector3(0.18, 0.07, 0.18))
			b.nur_fein = false
		else:
			for k in 3:
				var a := k * 2.1 + v
				b.tube(Vector3(0.2, h * 0.32, 0.1), Vector3(cos(a) * 1.7, h * 0.55, sin(a) * 1.7), 0.14, 0.07, 6, false)
		var nb := 9
		for k in nb:
			var a := k * 2.4
			var t := float(k) / (nb - 1)
			var rk := (1.9 if not birke else 1.15) * lerpf(1.12, 0.72, t)
			var c0 := Vector3(cos(a) * rk * 1.05 * (1.0 - t * 0.75), h * lerpf(0.5, 0.93, t), sin(a) * rk * 1.05 * (1.0 - t * 0.75))
			var i0 := b.v.size()
			var j0 := b.fern.v.size()
			b.set_col(gr.lightened(r.randf() * 0.12), L)
			b.ball(c0, Vector3(rk, rk * 0.85, rk), 11, 7, func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 1.3 + Vector3(k * 3, 0, 0)) * 0.42)
			var unten := gr.darkened(0.3).lerp(Color("8a3a4a") if v in [0, 1, 2, 5] else Color("2f6a55"), 0.25)
			var tön := func(p: Vector3, _n: Vector3, cc: Color) -> Color: return cc.lerp(unten, smoothstep(0.25, -0.8, (p.y - c0.y) / rk) * 0.75)
			_tönen(b, i0, tön)
			_tönen(b.fern, j0, tön)
			b.nur_fein = true
			for q in 30:
				var d := Vector3(r.randfn(), r.randfn() * 0.8 + 0.15, r.randfn()).normalized()
				var p := c0 + d * Vector3(rk, rk * 0.85, rk) * r.randf_range(0.98, 1.16)
				var s := d.cross(Vector3(r.randf(), r.randf(), r.randf())).normalized() * r.randf_range(0.17, 0.3)
				var w := (d.cross(s).normalized() * 0.55 + d * 0.6) * s.length() * 1.7
				b.set_col(gr.lightened(r.randf_range(0.0, 0.35)), L)
				b.tri(p - s, p + s, p + w, d, d, d, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 1))
			b.nur_fein = false
	)


## Baumriese: 40 m hoch, Wurzelanläufe, Moos, Baumpilze; v 1 mit Tür und Fenstern (Waldbewohner)
static func riese(v: int) -> ArrayMesh:
	return _hol("riese%d" % v, func(b: StilMesh) -> void:
		var r := _rng(380 + v)
		var h := 36.0 + v * 4.0
		var R := 2.5
		var i0 := b.v.size()
		var j0 := b.fern.v.size()
		b.set_col(Color("8c5a3c"))
		var pts: Array = []
		var rad: Array = []
		for k in 12:
			var t := k / 11.0
			pts.append(Vector3(sin(t * 3.0 + v) * 0.7 * t, -1.5 + (h + 1.5) * t * t * 0.35 + (h + 1.5) * t * 0.65, cos(t * 2.0) * 0.5 * t))
			rad.append(R * (1.0 - t * 0.86) + 1.1 * exp(-t * 13.0))
		_strang(b, pts, rad, 22, 0.085, 9.0)
		for k in 7:    # Wurzeln
			var a := k * TAU / 7 + r.randf() * 0.4
			var d := Vector3(cos(a), 0, sin(a))
			var q := Vector3(-sin(a), 0, cos(a)) * r.randf_range(-1.0, 1.0)
			_strang(b, [d * R * 0.6 + Vector3(0, 3.0, 0), d * (R + 0.7) + Vector3(0, 1.0, 0), d * (R + 2.4) + q + Vector3(0, 0.25, 0), d * (R + 4.2) + q * 2.0 + Vector3(0, -0.6, 0)], [0.9, 0.75, 0.42, 0.12], 9, 0.08, 5.0)
		var fm := func(p: Vector3, nn: Vector3, c: Color) -> Color:
			var m := smoothstep(0.2, 0.6, nn.y) * smoothstep(5.0, 1.0, p.y) + smoothstep(0.1, 0.9, sin(p.y * 1.3 + p.x * 2.0) * nn.x) * 0.5 * smoothstep(13.0, 2.0, p.y)
			return c.lerp(MOOS, clampf(m, 0.0, 0.9)).darkened(0.12 * smoothstep(3.0, 0.0, p.y))
		_tönen(b, i0, fm)
		_tönen(b.fern, j0, fm)
		# Kronenetagen
		var gr := Color("2f7a4c") if v == 0 else Color("47904a")
		for q in 14:
			var t := q / 13.0
			var y := lerpf(h * 0.4, h * 1.02, t)
			var rr := lerpf(7.8, 1.7, pow(t, 0.9))
			var c := gr.lerp(Color("8fc24e"), t * 0.35)
			b.fern.set_col(c, L)
			b.fern._tube(Vector3(0, y - rr * 0.18, 0), Vector3(0, y + rr * 0.6, 0), rr * 0.95, 0.0, 8, false)
			b.nur_fein = true
			b.set_col(c.darkened(0.22), L)
			b._tube(Vector3(0, y - rr * 0.1, 0), Vector3(0, y + rr * 0.6, 0), rr * 0.8, 0.0, 10, false)
			for k in 15:
				var a := (k + 0.5 * (q % 2)) * TAU / 15 + r.randf_range(-0.1, 0.1)
				var l := rr * r.randf_range(0.85, 1.15)
				var dir := Vector3(cos(a), 0, sin(a))
				var o := Vector3(0, y + rr * 0.35, 0)
				var i1 := b.v.size()
				b.set_col(c, L)
				b.blatt([o, o + dir * l * 0.4 + Vector3(0, -l * 0.08, 0), o + dir * l * 0.75 + Vector3(0, -l * 0.27, 0), o + dir * l + Vector3(0, -l * 0.42, 0)], [0.2, l * 0.2, l * 0.18, 0.03], Vector3(-sin(a), 0, cos(a)), 0.5)
				_tönen(b, i1, func(p: Vector3, _n: Vector3, cc: Color) -> Color: return cc.lerp(cc.lightened(0.35), smoothstep(0.4, 1.0, Vector2(p.x, p.z).length() / l)))
			b.nur_fein = false
		# Baumpilze
		for k in 9:
			var a := k * 0.55 + v
			var y := 3.6 + k * 0.75
			var rr := R * (1.0 - y / h * 0.86) + 0.05
			b.set_col(Color("ffb35c") if k % 2 == 0 else Color("ffe0a8"))
			b.ball(Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(0.75, 0.16, 0.75), 11, 5)
		if v == 1:   # Wohnbaum: Tür und runde Fenster nach -z
			var z := -R - 0.32
			b.set_col(Color("5a3524"))
			b.poly(StilMesh.bogen(0, 0.0, 1.9, 1.7), z - 0.16, -1.0)
			b.set_col(Color("d8703a"))
			b.poly(StilMesh.bogen(0, 0.0, 1.5, 1.6), z - 0.2, -1.0)
			b.set_col(Color("ffd27a"), N, 1.6)
			b.poly(StilMesh.bogen(0, 1.35, 0.7, 0.2), z - 0.23, -1.0)
			b.ball(Vector3(1.35, 2.5, z - 0.35), Vector3(0.2, 0.26, 0.2), 8, 6)
			for q: Array in [[-1.0, 5.0], [0.9, 6.6], [-0.2, 8.6]]:
				b.set_col(Color("5a3524"))
				b.ball(Vector3(q[0], q[1], -R + 0.35), Vector3(0.75, 0.75, 0.28), 14, 7)
				b.set_col(Color("ffd27a"), N, 1.5)
				b.ball(Vector3(q[0], q[1], -R + 0.22), Vector3(0.55, 0.55, 0.26), 12, 7)
			b.set_col(Color("9a6a42"))
			for k in 4:
				b.box(Vector3(0, -0.1 + k * 0.05 - 0.2, z - 0.5 - (3 - k) * 0.35), Vector3(2.2, 0.35, 0.5), 0.04)
	)


## Wurzeltor: zwei verwachsene Baumriesen bilden einen Bogen über die Straße (lichte Weite 25 m, Fahrtrichtung z)
static func wurzeltor() -> ArrayMesh:
	return _hol("tor", func(b: StilMesh) -> void:
		var r := _rng(41)
		var i0 := b.v.size()
		var j0 := b.fern.v.size()
		for s in 5:   # Stränge des Bogens
			b.set_col(Color("8c5a3c").lerp(Color("6e4630"), r.randf()))
			var pts: Array = []
			var rad: Array = []
			var ph := s * TAU / 5
			for k in 21:
				var t := k / 20.0
				var a := PI * t
				var dr := cos(ph + t * 9.0) * 1.35
				var dz := sin(ph + t * 9.0) * 1.7
				pts.append(Vector3(-cos(a) * (15.2 + dr), pow(sin(a), 0.72) * (12.8 + dr) - 0.9, dz))
				rad.append(lerpf(1.5, 0.75, sin(a)) * (0.85 if s > 2 else 1.1))
			_strang(b, pts, rad, 12, 0.09, 6.0)
		for sx: float in [-1.0, 1.0]:
			for k in 6:
				var a := k * TAU / 6 + 0.3
				var d := Vector3(cos(a), 0, sin(a))
				if d.x * sx < -0.5:
					continue
				_strang(b, [Vector3(sx * 15.6, 3.2, 0) + d * 1.2, Vector3(sx * 15.6, 1.2, 0) + d * 2.6, Vector3(sx * 15.6, -0.5, 0) + d * 5.0], [1.1, 0.8, 0.2], 9, 0.08, 5.0)
		_moos(b, i0, j0, 0.35)
		# Laub, Farne und hängende Ranken auf dem Bogen
		var nz := FastNoiseLite.new()
		nz.frequency = 1.3
		for k in 26:
			var a := lerpf(0.35, PI - 0.35, k / 25.0)
			var p := Vector3(-cos(a) * 16.2, pow(sin(a), 0.72) * 14.0, r.randf_range(-1.9, 1.9))
			b.set_col([Color("5fa83e"), Color("8cc244"), Color("3f8f4a"), Color("f2a23a")][k % 4], L)
			b.ball(p, Vector3(1.5, 0.95, 1.4) * r.randf_range(0.7, 1.15), 11, 7, func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 1.4 + p) * 0.4)
		b.nur_fein = true
		for k in 44:
			var a := lerpf(0.45, PI - 0.45, r.randf())
			var p := Vector3(-cos(a) * 14.6, pow(sin(a), 0.72) * 11.6, r.randf_range(-1.8, 1.8))
			var l := r.randf_range(0.8, 2.3) * smoothstep(0.4, 0.9, sin(a))
			b.set_col(Color("6fb043"), L)
			b.tube(p, p - Vector3(0, l, 0), 0.03, 0.02, 4, false)
			for q in int(l / 0.3):
				b.set_col(Color("8fca4c") if q % 2 == 0 else Color("5fa040"), L)
				b.ball(p - Vector3(sin(q * 2.0) * 0.1, q * 0.3 + 0.15, cos(q * 2.0) * 0.1), Vector3(0.13, 0.1, 0.13), 5, 3)
		b.nur_fein = false
		# Leuchtpilze an den Stämmen und Laternen im Bogen
		for sx: float in [-1.0, 1.0]:
			for k in 9:
				b.set_col(Color("5ff0d8"), N, 1.5)
				b.ball(Vector3(sx * (13.6 + r.randf() * 0.4), 1.2 + k * 0.62, -1.6 + r.randf() * 3.2), Vector3(0.42, 0.13, 0.42) * r.randf_range(0.7, 1.3), 9, 5)
		for k in 5:
			var a := lerpf(0.9, PI - 0.9, k / 4.0)
			var p := Vector3(-cos(a) * 14.3, pow(sin(a), 0.72) * 11.4 - 1.3, 0)
			b.set_col(Color("4a3226"))
			b.tube(p, p + Vector3(0, 1.8, 0), 0.04, 0.04, 5, false)
			b.set_col(Color("ffd27a"), N, 2.2)
			b.ball(p, Vector3(0.36, 0.45, 0.36), 10, 7)
			b.set_col(Color("4a3226"))
			b.lathe(p + Vector3(0, 0.36, 0), [Vector2(0.42, 0), Vector2(0, 0.35)], 9)
	)


# ---------- Unterwuchs ----------
## Pilze: 0 Fliegenpilz-Gruppe, 1 Riesen-Fliegenpilz, 2 Leuchtpilze, 3 Steinpilze
static func pilz(v: int) -> ArrayMesh:
	return _hol("pilz%d" % v, func(b: StilMesh) -> void:
		var r := _rng(420 + v)
		var stelle := [[Vector3.ZERO, 1.0], [Vector3(0.9, 0, 0.3), 0.62], [Vector3(-0.6, 0, 0.7), 0.45], [Vector3(0.2, 0, -0.8), 0.52]]
		if v == 1:
			stelle = [[Vector3.ZERO, 4.0], [Vector3(3.2, 0, 1.0), 2.2], [Vector3(-2.4, 0, 1.4), 1.5]]
		for q: Array in stelle:
			var o: Vector3 = q[0]
			var s: float = q[1]
			var hut: Color = [Color("ee3b2f"), Color("ee3b2f"), Color("4fe6d2"), Color("a8683c")][v]
			b.set_col(Color("fff3dd"))
			b.lathe(o, [Vector2(0.2 * s, -0.2 * s), Vector2(0.17 * s, 0.2 * s), Vector2(0.12 * s, 0.75 * s), Vector2(0.14 * s, 1.0 * s)], 11)
			if v < 2:
				b.lathe(o, [Vector2(0.13 * s, 0.72 * s), Vector2(0.27 * s, 0.6 * s), Vector2(0.13 * s, 0.74 * s)], 12)
			b.set_col(Color("ffe6c8") if v != 2 else Color("bffff0"), StilMesh.MATT if v != 2 else N, 0.9)
			b.lathe(o, [Vector2(0.12 * s, 1.02 * s), Vector2(0.6 * s, 0.9 * s)], 16)
			b.set_col(hut, LK if v < 2 else (N if v == 2 else StilMesh.MATT), 1.3)
			b.lathe(o, [Vector2(0.6 * s, 0.9 * s), Vector2(0.63 * s, 0.98 * s), Vector2(0.52 * s, 1.2 * s), Vector2(0.3 * s, 1.36 * s), Vector2(0, 1.42 * s)], 16)
			if v < 2:
				b.set_col(Color("fffaf0"))
				for k in 13:
					var a := k * 2.4
					var t := sqrt((k + 0.5) / 13.0)
					b.ball(o + Vector3(cos(a) * t * 0.55 * s, (1.42 - t * t * 0.4) * s, sin(a) * t * 0.55 * s), Vector3(0.075, 0.045, 0.075) * s * r.randf_range(0.8, 1.3), 7, 4)
	)


static func farn(v: int) -> ArrayMesh:
	return _hol("farn%d" % v, func(b: StilMesh) -> void:
		var r := _rng(440 + v)
		var gr := Color("58a83c") if v == 0 else Color("86b53a")
		for k in 10:
			var a := k * TAU / 10 + r.randf() * 0.3
			var dir := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-sin(a), 0, cos(a))
			var l := r.randf_range(1.1, 1.6)
			var p := func(t: float) -> Vector3: return dir * l * t + Vector3.UP * (l * 1.05 * t - l * 0.95 * t * t)
			b.fern.set_col(gr, L)
			b.fern.blatt([p.call(0.0), p.call(0.5), p.call(1.0)], [0.05, 0.3, 0.02], side, 0.2)
			b.nur_fein = true
			for q in 9:
				var t := (q + 1) / 10.0
				var o: Vector3 = p.call(t)
				var fw: Vector3 = ((p.call(t + 0.05) as Vector3) - o).normalized()
				var w := 0.42 * sin(PI * clampf(t * 0.9 + 0.12, 0, 1)) + 0.03
				b.set_col(gr.lightened(t * 0.25), L)
				for sg: float in [-1.0, 1.0]:
					var nn := (Vector3.UP + side * sg * 0.3).normalized()
					b.tri(o - fw * 0.07, o + fw * 0.07, o + side * sg * w + fw * w * 0.4 - Vector3.UP * w * 0.2, nn, nn, nn, Vector2(0, t * 0.6), Vector2(0, t * 0.6), Vector2(0, t))
			b.nur_fein = false
	)


## Grasbüschel (0), Wiesenblumen (1 weiß/gelb, 2 violett, 3 Fingerhut)
static func gras(v: int) -> ArrayMesh:
	return _hol("gras%d" % v, func(b: StilMesh) -> void:
		b.fern = null
		var r := _rng(460 + v)
		for k in (13 if v == 0 else 8):
			var a := r.randf() * TAU
			var o := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.5)
			var h := r.randf_range(0.35, 0.8)
			var nei := Vector3(cos(a), 0, sin(a)) * h * 0.4
			var s := Vector3(-sin(a), 0, cos(a)) * 0.055
			b.set_col(Color("6fb23c").lerp(Color("a5cf4e"), r.randf()), L)
			b.tri(o - s, o + s, o + nei + Vector3(0, h, 0), Vector3.UP, Vector3.UP, Vector3.UP, Vector2(0, 0), Vector2(0, 0), Vector2(0, 0.6))
		if v > 0:
			for k in (7 if v < 3 else 4):
				var a := r.randf() * TAU
				var o := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.1, 0.65)
				var h := r.randf_range(0.45, 0.8) * (1.0 if v < 3 else 1.9)
				b.set_col(Color("4f9a3a"), L)
				b._tube(o, o + Vector3(0, h, 0), 0.018, 0.015, 3, false)
				if v == 3:
					for q in 7:
						b.set_col(Color("e05aa8").lerp(Color("a85ae0"), q / 7.0), L)
						b._tube(o + Vector3(0, h * (0.45 + q * 0.08), 0), o + Vector3(cos(q * 2.4) * 0.17, h * (0.45 + q * 0.08) - 0.08, sin(q * 2.4) * 0.17), 0.03, 0.085, 5, false)
				else:
					var c: Color = [Color("ffffff"), Color("ffd23a"), Color("fff0f6")][k % 3] if v == 1 else [Color("8a6af0"), Color("b06af0"), Color("5a8af5")][k % 3]
					for q in 6:
						var e := q * TAU / 6
						var d := Vector3(cos(e), 0.25, sin(e)) * 0.15
						var w := Vector3(-sin(e), 0, cos(e)) * 0.055
						b.set_col(c, L)
						b.tri(o + Vector3(0, h, 0), o + Vector3(0, h, 0) + d + w, o + Vector3(0, h, 0) + d - w, Vector3.UP, Vector3.UP, Vector3.UP, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6))
					b.set_col(Color("ffb52e"), L)
					b._ball(o + Vector3(0, h + 0.02, 0), Vector3(0.05, 0.035, 0.05), 5, 3)
	)


static func strauch(v: int) -> ArrayMesh:
	return _hol("strauch%d" % v, func(b: StilMesh) -> void:
		var r := _rng(480 + v)
		var nz := FastNoiseLite.new()
		nz.seed = v
		nz.frequency = 1.6
		var gr: Color = [Color("3f8f42"), Color("6aa83a"), Color("d9742c")][v]
		for k in 5:
			var a := k * 1.25
			var rr := r.randf_range(0.6, 0.95)
			b.set_col(gr.lightened(r.randf() * 0.14), L)
			b.ball(Vector3(cos(a) * 0.65, rr * 0.5, sin(a) * 0.65) if k > 0 else Vector3(0, 0.75, 0), Vector3(rr, rr * 0.8, rr), 10, 6, func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 1.5 + Vector3(k, 0, 0)) * 0.35)
		b.nur_fein = true
		for k in 60:
			var d := Vector3(r.randfn(), absf(r.randfn()) + 0.1, r.randfn()).normalized()
			var p := d * Vector3(1.5, 1.35, 1.5) + Vector3(0, 0.15, 0)
			var s := d.cross(Vector3(r.randf(), r.randf(), r.randf())).normalized() * 0.14
			b.set_col(gr.lightened(r.randf_range(0.05, 0.35)), L)
			b.tri(p - s, p + s, p + d * 0.3, d, d, d, Vector2(0, 0.7), Vector2(0, 0.7), Vector2(0, 1))
		if v < 2:    # Beeren
			b.set_col(Color("e8344a") if v == 0 else Color("5a6af0"), LK)
			for k in 22:
				var d := Vector3(r.randfn(), absf(r.randfn()) * 0.8 + 0.1, r.randfn()).normalized()
				b.ball(d * Vector3(1.48, 1.3, 1.48) + Vector3(0, 0.15, 0), Vector3.ONE * 0.075, 5, 4)
		b.nur_fein = false
	)


## Fels in Kühlgrau mit Moosdecke; 3 = hohe Felsnadel, 4 = flache Platte
static func fels(v: int) -> ArrayMesh:
	return _hol("fels%d" % v, func(b: StilMesh) -> void:
		var r := _rng(500 + v)
		var nz := FastNoiseLite.new()
		nz.seed = v * 7 + 2
		nz.frequency = 0.9
		var kl := [[Vector3.ZERO, Vector3(1.3, 1.05, 1.1)], [Vector3(1.0, -0.2, 0.5), Vector3(0.8, 0.65, 0.75)], [Vector3(-0.8, -0.3, 0.6), Vector3(0.65, 0.5, 0.6)]]
		if v == 3:
			kl = [[Vector3(0, 1.0, 0), Vector3(1.0, 1.7, 0.9)], [Vector3(0.25, 2.6, 0.15), Vector3(0.7, 1.0, 0.62)], [Vector3(0.9, 0.4, 0.3), Vector3(0.8, 1.2, 0.8)], [Vector3(-0.8, 0.1, 0.35), Vector3(0.8, 0.8, 0.75)]]
		elif v == 4:
			kl = [[Vector3.ZERO, Vector3(1.6, 0.45, 1.2)], [Vector3(0.3, 0.35, 0.1), Vector3(1.0, 0.35, 0.8)]]
		for q: Array in kl:
			var c0: Vector3 = q[0]
			b.set_col(Color("aaa7ae").lerp(Color("82849a"), r.randf() * 0.75))
			b.ball(c0, q[1], 14, 10, func(d: Vector3) -> float:
				var k := 1.0 + nz.get_noise_3dv(d * 1.2 + c0 * 3.0) * 0.45
				var m := maxf(absf(d.x), maxf(absf(d.y), absf(d.z)))
				return k * lerpf(1.0, 0.72 / m, 0.6))
		_moos(b, 0, 0, 0.72, Color("7fae44"))
	)


## Holzgerüst der Bergleute (Falle im Stollen): 7 m lang, 4.6 m hoch, Straßenseite z = 0, reicht nach -z
static func geruest() -> ArrayMesh:
	return _hol("geruest", func(b: StilMesh) -> void:
		var r := _rng(77)
		var l := 7.0
		var h := 4.6
		var t := 1.3
		for k in 4:
			var x := -l * 0.5 + 0.2 + k * (l - 0.4) / 3.0
			for z: float in [-0.14, -t]:
				b.set_col(RINDE.lightened(0.1 + r.randf() * 0.1))
				_strang(b, [Vector3(x, 0, z), Vector3(x + 0.04, h * 0.5, z), Vector3(x, h + 0.35, z)], [0.17, 0.14, 0.13], 9, 0.06)
				b.set_col(Color("f0c78a"))
				b.lathe(Vector3(x, h + 0.35, z), [Vector2(0.13, 0), Vector2(0, 0.02)], 9)
				b.set_col(Color("e8d2a0"))
				for y: float in [1.4, 2.9]:
					b.lathe(Vector3(x + 0.03, y - 0.12, z), [Vector2(0.15, 0), Vector2(0.21, 0.04), Vector2(0.21, 0.2), Vector2(0.15, 0.24)], 9)
		for y: float in [1.4, 2.9, h]:
			for k in 4:    # Bohlen, leicht versetzt
				b.set_col(Color("c98a52").lerp(Color("e0b27a"), r.randf()))
				b.box(Vector3(r.randf_range(-0.12, 0.12), y, -t + 0.17 + k * 0.33), Vector3(l + 0.2, 0.1, 0.3), 0.03, true)
		for k in 3:        # Kreuzstreben auf der Straßenseite
			var x0 := -l * 0.5 + 0.2 + k * (l - 0.4) / 3.0
			var x1 := x0 + (l - 0.4) / 3.0
			b.set_col(Color("a8744a"))
			b.tube(Vector3(x0, 0.2, -0.02), Vector3(x1, 1.35, -0.02), 0.07, 0.07, 6)
			b.tube(Vector3(x1, 1.5, -0.02), Vector3(x0, 2.85, -0.02), 0.07, 0.07, 6)
		for k in 7:        # Warnbrett orange-weiß wie die Banden
			b.set_col(Color("e8743b") if k % 2 == 0 else Color("fff6e2"), LK)
			b.box(Vector3(-3.0 + k, 3.55, -0.02), Vector3(0.98, 0.5, 0.12), 0.03, true)
		# Ladung: Kristalle, Kiste, Fass, Grubenlampen
		for q: Array in [[Vector3(-2.3, 1.45, -0.7), 0], [Vector3(1.9, 2.95, -0.7), 1]]:
			b.set_col(Color("8d86a6"))
			b.ball(q[0] + Vector3(0, 0.08, 0), Vector3(0.6, 0.22, 0.45), 9, 5)
			for k in 5:
				var a := k * 1.257
				var d := Vector3(cos(a) * 0.4, 1.0, sin(a) * 0.4).normalized() if k > 0 else Vector3.UP
				var o: Vector3 = q[0] + Vector3(cos(a), 0, sin(a)) * (0.24 if k > 0 else 0.0)
				var hoehe := 0.95 if k == 0 else 0.6
				b.set_col([Color("2fb8e8"), Color("8a4df0"), Color("35d8a8")][(k + q[1]) % 3], N, 1.0)
				b.tube(o, o + d * hoehe * 0.7, 0.1, 0.14, 6, false)
				b.tube(o + d * hoehe * 0.7, o + d * hoehe, 0.14, 0.0, 6, false)
		b.set_col(Color("d99a62"))
		b.box(Vector3(0.9, 1.82, -0.7), Vector3(0.85, 0.75, 0.75), 0.05, true)
		b.set_col(Color("8f5a3c"))
		b.box(Vector3(0.9, 1.82, -0.7), Vector3(0.9, 0.12, 0.8), 0.02, true)
		b.set_col(Color("a8623a"))
		b.lathe(Vector3(-1.0, 2.95, -0.7), [Vector2(0.3, 0), Vector2(0.38, 0.4), Vector2(0.3, 0.8), Vector2(0, 0.8)], 12)
		for x: float in [-2.25, 0.0, 2.25]:
			b.set_col(Color("4a3226"))
			b.tube(Vector3(x, 2.85, -0.3), Vector3(x, 2.45, -0.3), 0.03, 0.03, 5)
			b.set_col(Color("ffd27a"), N, 2.0)
			b.ball(Vector3(x, 2.3, -0.3), Vector3(0.15, 0.2, 0.15), 9, 6)
	)


## Pfosten zum Anfahren, löst die Falle aus
static func geruestpfosten() -> ArrayMesh:
	return _hol("geruestpfosten", func(b: StilMesh) -> void:
		for k in 5:
			b.set_col(Color("e8743b") if k % 2 == 0 else Color("fff6e2"), LK)
			b.tube(Vector3(0, k * 0.24, 0), Vector3(0, (k + 1) * 0.24, 0), 0.13, 0.13, 10, k == 4)
		b.set_col(Color("ffd27a"), N, 2.0)
		b.ball(Vector3(0, 1.32, 0), Vector3(0.14, 0.16, 0.14), 9, 6)
	)


## Runder Brocken für das rollende Hindernis, Mitte im Ursprung
static func kugelfels() -> ArrayMesh:
	return _hol("kugelfels", func(b: StilMesh) -> void:
		var nz := FastNoiseLite.new()
		nz.seed = 5
		nz.frequency = 0.8
		b.set_col(Color("a39da6"))
		b.ball(Vector3.ZERO, Vector3.ONE * 2.0, 15, 11, func(d: Vector3) -> float: return 1.0 + snappedf(nz.get_noise_3dv(d * 1.6), 0.12) * 0.4)
		b.set_col(Color("7fae44"))
		for q: Vector3 in [Vector3(0.6, 0.7, 0.3), Vector3(-0.8, 0.1, -0.5), Vector3(0.2, -0.8, 0.6)]:
			b.ball(q.normalized() * 1.5, Vector3(0.8, 0.7, 0.75), 9, 6)
	)


## 0 umgestürzter Stamm mit Moos und Pilzen, 1 Baumstumpf mit Axt, 2 Holzstapel, 3 Hochsitz, 4 Wegweiser
static func holz(v: int) -> ArrayMesh:
	return _hol("holz%d" % v, func(b: StilMesh) -> void:
		var r := _rng(520 + v)
		var schnitt := Color("f0c78a")
		match v:
			0:
				b.set_col(RINDE)
				_strang(b, [Vector3(-3.6, 0.6, 0), Vector3(-1.0, 0.62, 0.15), Vector3(1.5, 0.55, 0), Vector3(3.8, 0.5, -0.2)], [0.75, 0.68, 0.62, 0.55], 14, 0.07)
				_moos(b, 0, 0, 0.45)
				b.set_col(schnitt)
				b.tube(Vector3(-3.62, 0.6, 0), Vector3(-3.6, 0.6, 0), 0.7, 0.7, 14)
				b.tube(Vector3(3.8, 0.5, -0.2), Vector3(3.83, 0.5, -0.2), 0.5, 0.5, 14)
				for k in 8:
					b.set_col(Color("ffb35c"))
					b.ball(Vector3(-2.6 + k * 0.7, 0.75 + (k % 3) * 0.15, -0.62), Vector3(0.24, 0.07, 0.2), 8, 4)
				b.set_col(RINDE)
				b.tube(Vector3(1.0, 0.9, 0), Vector3(1.7, 2.2, 0.4), 0.16, 0.06, 7)
			1:
				b.set_col(RINDE)
				b.lathe(Vector3.ZERO, [Vector2(1.05, -0.3), Vector2(0.75, 0.25), Vector2(0.66, 0.8)], 13)
				_moos(b, 0, 0, 0.3)
				b.set_col(schnitt)
				b.lathe(Vector3(0, 0.8, 0), [Vector2(0.66, 0), Vector2(0.0, 0.02)], 13)
				b.set_col(Color("c88a4e"))
				b.lathe(Vector3(0, 0.822, 0), [Vector2(0.4, 0), Vector2(0.34, 0.004)], 13)
				b.m = Transform3D(Basis(Vector3(0, 0, 1), -0.7), Vector3(0.1, 0.85, 0))
				b.set_col(Color("c98a56"))
				b.tube(Vector3(0, 0, 0), Vector3(0, 1.3, 0), 0.045, 0.04, 6)
				b.set_col(Color("c9d4e0"), LK)
				b.box(Vector3(0.1, 0.05, 0), Vector3(0.5, 0.26, 0.07), 0.02, true)
				b.m = Transform3D.IDENTITY
			2:
				for q in 4:
					for k in 6 - q:
						var y := 0.42 + q * 0.72
						var x := (k - (5 - q) * 0.5) * 0.84
						var l := 2.9 + r.randf_range(-0.2, 0.2)
						b.set_col(RINDE.lightened(r.randf() * 0.12))
						b.tube(Vector3(x, y, -l), Vector3(x, y, l), 0.42, 0.42, 11, false)
						for sg: float in [-1.0, 1.0]:
							b.set_col(schnitt.darkened(r.randf() * 0.1))
							b.tube(Vector3(x, y, sg * l), Vector3(x, y, sg * (l + 0.02)), 0.38, 0.38, 11)
							b.set_col(Color("c88a4e"))
							b.tube(Vector3(x, y, sg * (l + 0.02)), Vector3(x, y, sg * (l + 0.03)), 0.17, 0.17, 9)
			3:
				b.set_col(Color("9a6a42"))
				for k in 4:
					var sx: float = [-1, 1, 1, -1][k]
					var sz: float = [-1, -1, 1, 1][k]
					b.tube(Vector3(sx * 1.5, -0.5, sz * 1.5), Vector3(sx * 1.0, 5.2, sz * 1.0), 0.13, 0.11, 7)
				for k in 2:
					var sg := -1.0 if k == 0 else 1.0
					b.tube(Vector3(-1.4, 0.6, sg * 1.4), Vector3(1.1, 4.6, sg * 1.05), 0.07, 0.07, 5)
				b.box(Vector3(0, 5.3, 0), Vector3(2.8, 0.2, 2.8), 0.04, true)
				b.set_col(Color("b9804e"))
				for q: Array in [[Vector3(0, 5.9, -1.25), Vector3(2.6, 1.0, 0.12)], [Vector3(0, 5.9, 1.25), Vector3(2.6, 1.0, 0.12)], [Vector3(1.25, 5.9, 0), Vector3(0.12, 1.0, 2.5)], [Vector3(-1.25, 5.9, 0), Vector3(0.12, 1.0, 2.5)]]:
					b.box(q[0], q[1], 0.03, true)
				b.set_col(Color("9a6a42"))
				for k in 4:
					b.tube(Vector3([-1, 1, 1, -1][k] * 1.2, 5.3, [-1, -1, 1, 1][k] * 1.2), Vector3([-1, 1, 1, -1][k] * 1.2, 7.6, [-1, -1, 1, 1][k] * 1.2), 0.08, 0.08, 6)
				b.set_col(Color("4f8a4a"))
				b.tube(Vector3(0, 7.5, 0), Vector3(0, 8.8, 0), 2.3, 0.0, 4, false)
				b.set_col(Color("c98a56"))
				for k in 11:
					b.box(Vector3(0, 0.3 + k * 0.45, -1.75 + k * 0.03), Vector3(0.7, 0.07, 0.1), 0.0, true)
			4:
				b.set_col(Color("9a6a42"))
				b.tube(Vector3(0, -0.3, 0), Vector3(0, 3.4, 0), 0.13, 0.11, 8)
				for k in 3:
					b.m = Transform3D(Basis(Vector3.UP, [-0.25, 0.35, -0.1][k]), Vector3(0, 2.9 - k * 0.6, 0))
					var rr := 1.0 if k != 1 else -1.0
					b.set_col([Color("e8743b"), Color("3f9a8a"), Color("f2b53a")][k])
					b.box(Vector3(rr * 0.6, 0, -0.12), Vector3(1.7, 0.44, 0.1), 0.03, true)
					b.tri(Vector3(rr * 1.45, 0.22, -0.17), Vector3(rr * 1.45, -0.22, -0.17), Vector3(rr * 1.8, 0, -0.17), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
					b.set_col(Color("fff6e2"), N, 1.0)
					StilHaus.schrift(b, ["STAUSEE", "SÄGEWERK", "PASS"][k], Vector3(rr * 0.6, 0, -0.18), 0.27)
				b.m = Transform3D.IDENTITY
	)


# ---------- Bauten ----------
## Schindeldach, First entlang z (Giebel zur Straße)
static func _dach(b: StilMesh, w: float, y: float, z0: float, z1: float, h: float, ton: Color, r: RandomNumberGenerator) -> void:
	var xe := w * 0.5 + 0.95
	var ye := y - h * 0.95 / (w * 0.5)
	for sg: float in [-1.0, 1.0]:
		var nn := Vector3(sg * h, w * 0.5, 0).normalized()
		b.fern.set_col(ton)
		b.fern.quad(Vector3(sg * xe, ye, z0), Vector3(sg * xe, ye, z1), Vector3(0, y + h, z1), Vector3(0, y + h, z0), nn)
		b.nur_fein = true
		b.set_col(ton.darkened(0.35))
		b.quad(Vector3(sg * xe, ye - 0.1, z0), Vector3(sg * xe, ye - 0.1, z1), Vector3(0, y + h - 0.1, z1), Vector3(0, y + h - 0.1, z0), -nn)
		var reihen := 9
		var nz := int((z1 - z0) / 0.75)
		for q in reihen:
			var t0 := float(q) / reihen
			var t1 := minf(1.0, float(q + 1.25) / reihen)
			for k in nz:
				var za := lerpf(z0, z1, (k + 0.5 * (q % 2) * 0.0) / nz)
				var zb := lerpf(z0, z1, (k + 1.0) / nz)
				var c := ton.lerp(ton.lightened(0.22) if r.randf() < 0.5 else ton.darkened(0.2), r.randf())
				if r.randf() < 0.13:
					c = MOOS.darkened(0.08)
				b.set_col(c)
				var au := r.randf_range(0.0, 0.1)
				var p0 := Vector3(sg * lerpf(xe, 0, t0 - au * 0.1), lerpf(ye, y + h, t0 - au * 0.1), 0) + nn * 0.17
				var p1 := Vector3(sg * lerpf(xe, 0, t1), lerpf(ye, y + h, t1), 0) + nn * 0.03
				b.quad(p0 + Vector3(0, 0, za + 0.02), p0 + Vector3(0, 0, zb - 0.02), p1 + Vector3(0, 0, zb - 0.02), p1 + Vector3(0, 0, za + 0.02), nn)
				b.set_col(c.darkened(0.25))
				b.quad(p0 + Vector3(0, 0, za + 0.02), p0 + Vector3(0, 0, zb - 0.02), p0 + Vector3(0, 0, zb - 0.02) - nn * 0.12, p0 + Vector3(0, 0, za + 0.02) - nn * 0.12, Vector3(sg, -0.4, 0).normalized())
		b.nur_fein = false
		# Ortgang (geschnitztes Brett)
		b.set_col(Color("fff0d6"))
		for z: float in [z0 - 0.06, z1 + 0.06]:
			b.quad(Vector3(sg * xe, ye - 0.3, z), Vector3(sg * xe, ye + 0.16, z), Vector3(0, y + h + 0.16, z), Vector3(0, y + h - 0.36, z), Vector3(0, 0, -1 if z < z1 else 1))
	b.set_col(ton.darkened(0.2))
	b.tube(Vector3(0, y + h + 0.1, z0 - 0.1), Vector3(0, y + h + 0.1, z1 + 0.1), 0.17, 0.17, 7)


const HAUS_N := 5
## Blockhaus/Almhütte: Vorderseite z = 0 nach -z
static func haus(v: int) -> Dictionary:
	var key := "wh%d" % v
	if StilHaus._cache.has(key):
		return StilHaus._cache[key]
	var r := _rng(600 + v)
	var b := StilMesh.new()
	var w: float = [10.0, 8.0, 13.0, 9.0, 11.0][v]
	var d: float = [10.0, 9.0, 11.0, 8.5, 10.0][v]
	var et: int = [2, 1, 2, 2, 1][v]
	var h := 3.3 + (et - 1) * 2.9
	# Steinsockel
	b.set_col(Color("a8a4ac"))
	b.box(Vector3(0, -2.4, d * 0.5), Vector3(w + 0.3, 6.2, d + 0.3), 0.1)
	b.nur_fein = true
	for k in int(w / 0.8):
		b.set_col(Color("b9b5ba").lerp(Color("8f8fa0"), r.randf()))
		b.box(Vector3(-w * 0.5 + 0.4 + k * 0.8, 0.3 + r.randf() * 0.15, -0.18), Vector3(0.7, 0.5, 0.16), 0.06)
	b.nur_fein = false
	# Balkenwände
	b.set_col(Color.WHITE, StilMesh.WAND)
	b.box(Vector3(0, 0.6 + (h - 0.6) * 0.5, d * 0.5), Vector3(w - 0.2, h - 0.6, d - 0.2), 0.0)
	b.nur_fein = true
	var nr := int((h - 0.6) / 0.42)
	for q in nr:
		var y := 0.6 + (q + 0.5) * (h - 0.6) / nr
		var ue := 0.35 if q % 2 == 0 else 0.0
		b.set_col(Color.WHITE.darkened(r.randf() * 0.12), StilMesh.WAND)
		b.tube(Vector3(-w * 0.5 - ue, y, 0.05), Vector3(w * 0.5 + ue, y, 0.05), 0.21, 0.21, 7)
		b.tube(Vector3(-w * 0.5 - ue, y, d - 0.05), Vector3(w * 0.5 + ue, y, d - 0.05), 0.21, 0.21, 6)
		for sx: float in [-1.0, 1.0]:
			b.tube(Vector3(sx * (w * 0.5 - 0.05), y, -0.35 + ue), Vector3(sx * (w * 0.5 - 0.05), y, d + 0.35 - ue), 0.21, 0.21, 6)
	b.nur_fein = false
	# Giebel
	var gh := w * 0.42
	for z: float in [0.05, d - 0.05]:
		b.set_col(Color.WHITE.darkened(0.08), StilMesh.WAND)
		var nn := Vector3(0, 0, -1 if z < 1.0 else 1)
		b.tri(Vector3(-w * 0.5, h, z), Vector3(w * 0.5, h, z), Vector3(0, h + gh, z), nn, nn, nn)
	b.nur_fein = true
	b.set_col(Color.WHITE.darkened(0.25), StilMesh.WAND)
	for k in int(w / 0.5):
		var x := -w * 0.5 + 0.25 + k * 0.5
		b.box(Vector3(x, h + gh * (1.0 - absf(x) / (w * 0.5)) * 0.5, -0.01), Vector3(0.05, gh * (1.0 - absf(x) / (w * 0.5)), 0.06))
	b.nur_fein = false
	_dach(b, w, h, -1.5, d + 0.9, gh, [Color("8a5a46"), Color("4f7f6a"), Color("a8553c"), Color("6a5a6e"), Color("5f7f46")][v], r)
	# Fenster, Tür, Balkon
	StilHaus.tuer(b, 0.0 if v % 2 == 0 else -w * 0.22, 1.4, 2.3)
	for sx: float in [-1.0, 1.0]:
		if v % 2 == 1 and sx < 0.0:
			continue
		StilHaus.fenster(b, sx * w * 0.3, 1.25, 1.2, 1.25, r, 1, true)
	if et == 2:
		for k in 3:
			StilHaus.fenster(b, (k - 1) * w * 0.29, 4.1, 1.1, 1.4, r, 1, false)
		b.set_col(Color("b9804e"))
		b.box(Vector3(0, 3.45, -0.75), Vector3(w * 0.94, 0.18, 1.5), 0.04, true)
		b.box(Vector3(0, 4.45, -1.42), Vector3(w * 0.94, 0.12, 0.14), 0.03, true)
		for k in int(w / 0.42):
			b.box(Vector3(-w * 0.46 + k * 0.42, 3.95, -1.42), Vector3(0.24, 0.9, 0.06))
		for k in 8:
			b.set_col([Color("ff5a5a"), Color("ff8ac0"), Color("ffd23a")][k % 3], L)
			b.ball(Vector3(-w * 0.42 + k * w * 0.12, 4.6, -1.55), Vector3(0.5, 0.25, 0.25), 7, 4)
			b.set_col(Color("4f9a3a"), L)
			b.ball(Vector3(-w * 0.42 + k * w * 0.12, 4.38, -1.55), Vector3(0.6, 0.25, 0.28), 7, 4)
	StilHaus.fenster(b, 0.0, h + gh * 0.28, 1.0, 1.1, r, 0, false)
	b.set_col(Color("fff0d6"))     # geschnitztes Geweih unter dem First
	for sx: float in [-1.0, 1.0]:
		b.tube(Vector3(0, h + gh * 0.72, -0.2), Vector3(sx * 0.7, h + gh * 0.8, -0.3), 0.06, 0.05, 5)
		b.tube(Vector3(sx * 0.4, h + gh * 0.76, -0.27), Vector3(sx * 0.45, h + gh * 0.76 + 0.45, -0.3), 0.045, 0.02, 5)
		b.tube(Vector3(sx * 0.7, h + gh * 0.8, -0.3), Vector3(sx * 0.8, h + gh * 0.8 + 0.5, -0.3), 0.05, 0.02, 5)
	# Kamin aus Feldsteinen
	b.set_col(Color("9a97a2"))
	b.box(Vector3(w * 0.27, h + gh * 0.75, d * 0.65), Vector3(1.0, gh * 1.3, 1.0), 0.08)
	b.set_col(Color("c9c4c6"))
	b.box(Vector3(w * 0.27, h + gh * 1.42, d * 0.65), Vector3(1.25, 0.2, 1.25), 0.05, true)
	# Laterne, Brennholz
	b.set_col(Color("ffd27a"), N, 2.0)
	b.ball(Vector3(w * 0.14 if v % 2 == 0 else -w * 0.06, 2.5, -0.35), Vector3(0.17, 0.23, 0.17), 8, 6)
	for q in 3:
		for k in 6 - q:
			b.set_col(Color("e0b27a").darkened(r.randf() * 0.2))
			b.tube(Vector3(-w * 0.5 + 0.35 + k * 0.3 + q * 0.15, 0.8 + q * 0.27, -0.75), Vector3(-w * 0.5 + 0.35 + k * 0.3 + q * 0.15, 0.8 + q * 0.27, -0.2), 0.14, 0.14, 7)
	StilHaus._cache[key] = {"mesh": b.done(), "w": w, "d": d, "h": h + gh, "key": key, "rauch": Vector3(w * 0.27, h + gh * 1.5, d * 0.65)}
	return StilHaus._cache[key]


## Baumhaus auf Stelzen und Stamm, Plattform in 7 m Höhe
static func baumhaus() -> ArrayMesh:
	return _hol("baumhaus", func(b: StilMesh) -> void:
		var r := _rng(71)
		b.set_col(RINDE)
		_strang(b, [Vector3(0, -1, 0), Vector3(0, 1, 0), Vector3(0.2, 7, 0), Vector3(0, 13, 0.2)], [1.6, 1.0, 0.8, 0.5], 14, 0.08)
		_moos(b, 0, 0, 0.4)
		b.set_col(Color("b9804e"))
		b.lathe(Vector3(0, 7.0, 0), [Vector2(0, 0), Vector2(3.6, 0), Vector2(3.6, 0.25), Vector2(0, 0.25)], 16)
		for k in 8:
			var a := k * TAU / 8
			var d := Vector3(cos(a), 0, sin(a))
			b.set_col(Color("9a6a42"))
			b.tube(d * 0.9 + Vector3(0, 4.6, 0), d * 3.2 + Vector3(0, 7.0, 0), 0.12, 0.1, 6)
			b.tube(d * 3.45 + Vector3(0, 7.2, 0), d * 3.45 + Vector3(0, 8.2, 0), 0.07, 0.07, 5)
			var e := Vector3(cos(a + TAU / 8), 0, sin(a + TAU / 8))
			b.tube(d * 3.45 + Vector3(0, 8.15, 0), e * 3.45 + Vector3(0, 8.15, 0), 0.05, 0.05, 5)
		b.set_col(Color("d99a5e"))
		b.lathe(Vector3(0, 7.25, 0), [Vector2(2.2, 0), Vector2(2.35, 2.5)], 10)
		for k in 5:
			var a := k * TAU / 5 + 0.3
			b.set_col(Color("ffd27a"), N, 1.4)
			b.ball(Vector3(cos(a) * 2.2, 8.6, sin(a) * 2.2), Vector3(0.45, 0.45, 0.45), 10, 7)
		var ton := Color("c9622f")
		for q in 6:
			b.set_col(ton.lerp(ton.lightened(0.25), (q % 2) * 0.7))
			b.lathe(Vector3(0, 9.5 + q * 0.62, 0), [Vector2(3.3 - q * 0.52, 0), Vector2(2.72 - q * 0.5, 0.8)], 14)
		b.set_col(Color("5fa83e"), L)
		for k in 8:
			var a := k * 0.8
			b.ball(Vector3(cos(a) * 1.9, 14.3 + sin(k * 2.1) * 0.9, sin(a) * 1.9), Vector3(1.9, 1.4, 1.9), 11, 7)
		for k in 14:
			b.set_col(Color("c98a56"))
			b.box(Vector3(0, 0.4 + k * 0.48, -3.75), Vector3(0.7, 0.08, 0.1), 0.0, true)
		for sx: float in [-0.35, 0.35]:
			b.tube(Vector3(sx, 0, -3.75), Vector3(sx, 7.2, -3.6), 0.04, 0.04, 4)
	)


## Hängebrücke entlang x, Länge l, durchhängend
static func haengebruecke(l: float) -> ArrayMesh:
	return _hol("hbr%.1f" % l, func(b: StilMesh) -> void:
		var nn := int(l / 0.55)
		var y := func(t: float) -> float: return -1.3 * sin(PI * t)
		for k in nn:
			var t := (k + 0.5) / nn
			b.set_col(Color("c98a56").lerp(Color("9a6a42"), fposmod(k * 0.37, 1.0)))
			b.box(Vector3((t - 0.5) * l, y.call(t), 0), Vector3(0.46, 0.1, 1.5), 0.0, true)
		for q in 24:
			var t0 := q / 24.0
			var t1 := (q + 1) / 24.0
			for sg: float in [-0.75, 0.75]:
				b.set_col(Color("e8d2a0"))
				var h0 := 1.1 + 0.35 * absf(t0 - 0.5)
				var h1 := 1.1 + 0.35 * absf(t1 - 0.5)
				b.tube(Vector3((t0 - 0.5) * l, y.call(t0) + h0, sg), Vector3((t1 - 0.5) * l, y.call(t1) + h1, sg), 0.06, 0.06, 5, false)
				b.tube(Vector3((t0 - 0.5) * l, y.call(t0), sg), Vector3((t0 - 0.5) * l, y.call(t0) + h0, sg), 0.03, 0.03, 4, false)
				if q % 3 == 1:
					b.set_col(Color("ffd27a"), N, 2.0)
					b.ball(Vector3((t0 - 0.5) * l, y.call(t0) - 0.35, sg), Vector3(0.19, 0.24, 0.19), 7, 5)
	)


## Camp: 0 Zelt, 1 Lagerfeuer mit Bänken, 2 Kanus auf Bock, 3 Steg (nach +z ins Wasser), 4 Bootshaus
static func camp(v: int) -> ArrayMesh:
	return _hol("camp%d" % v, func(b: StilMesh) -> void:
		var r := _rng(80 + v)
		match v:
			0:
				var n := 8
				for k in n:
					var z0 := -2.0 + 4.0 * k / n
					var z1 := z0 + 4.0 / n
					for sg: float in [-1.0, 1.0]:
						b.set_col(Color.WHITE if k % 2 == 0 else Color("fff4e0"), A if k % 2 == 0 else StilMesh.MATT)
						for q in 4:
							var t0 := q / 4.0
							var t1 := (q + 1) / 4.0
							var f := func(t: float) -> Vector2: return Vector2(sg * (1.0 - t) * 1.75, 2.3 * t - 0.35 * sin(PI * t))
							var a: Vector2 = f.call(t0)
							var c: Vector2 = f.call(t1)
							b.quad(Vector3(a.x, a.y, z0), Vector3(a.x, a.y, z1), Vector3(c.x, c.y, z1), Vector3(c.x, c.y, z0), Vector3(sg * 0.8, 0.6, 0))
				b.set_col(Color("3a2f3a"))
				b.tri(Vector3(-1.6, 0, -1.7), Vector3(1.6, 0, -1.7), Vector3(0, 2.2, -1.7), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
				b.set_col(Color("ffd27a"), N, 1.1)
				b.tri(Vector3(-0.7, 0, -1.74), Vector3(0.7, 0, -1.74), Vector3(0, 1.7, -1.74), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
				b.set_col(Color.WHITE, A)
				b.tri(Vector3(-1.75, 0, -2.05), Vector3(-0.6, 0, -2.15), Vector3(0, 2.3, -2.0), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
				b.tri(Vector3(1.75, 0, -2.05), Vector3(0.6, 0, -2.15), Vector3(0, 2.3, -2.0), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
				b.set_col(Color("fff4e0"))
				b.tri(Vector3(-1.6, 0, 2.0), Vector3(1.6, 0, 2.0), Vector3(0, 2.3, 2.0), Vector3.BACK, Vector3.BACK, Vector3.BACK)
			1:
				for k in 10:
					var a := k * TAU / 10
					b.set_col(Color("9a97a2"))
					b.ball(Vector3(cos(a) * 0.85, 0.12, sin(a) * 0.85), Vector3(0.24, 0.2, 0.22), 7, 5)
				b.set_col(RINDE)
				for k in 5:
					var a := k * TAU / 5
					b.tube(Vector3(cos(a) * 0.6, 0.05, sin(a) * 0.6), Vector3(cos(a) * -0.05, 0.85, sin(a) * -0.05), 0.09, 0.07, 6)
				for q: Array in [[0.42, 1.5, "ff6a1f", 2.0], [0.28, 1.15, "ffb52e", 2.6], [0.15, 0.8, "fff0b0", 3.2]]:
					b.set_col(Color(q[2]), N, q[3])
					b.lathe(Vector3(0, 0.15, 0), [Vector2(q[0] * 0.6, 0), Vector2(q[0], q[1] * 0.25), Vector2(q[0] * 0.6, q[1] * 0.6), Vector2(0, q[1])], 9)
				for k in 3:
					var a := k * TAU / 3 + 0.5
					b.m = Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 2.5, 0.35, sin(a) * 2.5))
					b.set_col(RINDE)
					b.tube(Vector3(0, 0, -1.1), Vector3(0, 0, 1.1), 0.32, 0.32, 10)
				b.m = Transform3D.IDENTITY
			2:
				b.set_col(Color("9a6a42"))
				for z: float in [-1.4, 1.4]:
					for x: float in [-0.9, 0.9]:
						b.tube(Vector3(x, 0, z), Vector3(x, 2.4, z), 0.08, 0.08, 6)
					for y: float in [0.6, 1.4, 2.2]:
						b.tube(Vector3(-0.9, y, z), Vector3(0.9, y, z), 0.07, 0.07, 6)
				for k in 3:
					b.set_col([Color("e8503b"), Color("f2b53a"), Color("2f9a9a")][k], LK)
					b.ball(Vector3(0, 0.95 + k * 0.8, 0), Vector3(0.5, 0.3, 2.9), 12, 10)
			3:
				for k in 26:
					b.set_col(Color("c98a56").lerp(Color("a87444"), r.randf()))
					b.box(Vector3(0, 0, k * 0.6), Vector3(2.6, 0.14, 0.54), 0.02, true)
				for k in 27:
					b.box(Vector3(-4.6 + k * 0.36, 0, 16.4), Vector3(0.32, 0.14, 2.6), 0.0, true)
				b.set_col(RINDE)
				for k in 5:
					for sx: float in [-1.3, 1.3]:
						b.tube(Vector3(sx, -6.0, k * 3.9), Vector3(sx, 0.9 if k % 2 == 0 else 0.2, k * 3.9), 0.16, 0.15, 8)
				b.set_col(Color("ffd27a"), N, 2.0)
				for sx: float in [-1.3, 1.3]:
					b.ball(Vector3(sx, 1.15, 15.6), Vector3(0.2, 0.26, 0.2), 8, 6)
					b.ball(Vector3(sx, 1.15, 7.8), Vector3(0.2, 0.26, 0.2), 8, 6)
			4:
				b.set_col(Color("a8492f"))
				b.box(Vector3(0, 2.0, 4), Vector3(7, 4.2, 8), 0.08)
				b.set_col(Color("fff0d6"))
				for k in 15:
					b.box(Vector3(-3.4 + k * 0.486, 2.0, -0.02), Vector3(0.06, 4.0, 0.08))
				b.set_col(Color("2a2430"))
				b.poly(StilMesh.bogen(0, -0.1, 3.4, 1.7), -0.08, -1.0)
				b.set_col(Color("a8492f"))
				for z: float in [0.0, 8.0]:
					var nn := Vector3(0, 0, -1 if z < 1.0 else 1)
					b.tri(Vector3(-3.5, 4.1, z), Vector3(3.5, 4.1, z), Vector3(0, 7.0, z), nn, nn, nn)
				_dach(b, 7.0, 4.1, -1.0, 8.8, 2.9, Color("5a6a7e"), r)
				b.set_col(Color("fff0d6"))
				b.lathe(Vector3(0, 5.2, -0.1), [Vector2(0.0, -0.01), Vector2(0.0, 0.0)], 8)
				StilHaus.schrift(b, "BOOTE", Vector3(0, 4.9, -0.12), 0.8)
	)


## Märchenburg auf der Insel, etwa 34 m hoch
static func burg() -> ArrayMesh:
	return _hol("burg", func(b: StilMesh) -> void:
		var r := _rng(90)
		var st := Color("e3d8cc")
		var turm := func(o: Vector3, rad: float, h: float, dach: float, ton: Color) -> void:
			b.set_col(st.darkened(r.randf() * 0.06))
			b.lathe(o + Vector3(0, -4, 0), [Vector2(rad * 1.18, 0), Vector2(rad * 1.02, 5.0), Vector2(rad, h + 2.6), Vector2(rad * 1.28, h + 3.6), Vector2(rad * 1.28, h + 4.8), Vector2(rad * 1.1, h + 4.8)], 18)
			for k in 9:    # Zinnen
				var a := k * TAU / 9
				b.m = Transform3D(Basis(Vector3.UP, -a), o + Vector3(cos(a) * rad * 1.2, h + 1.1, sin(a) * rad * 1.2))
				b.box(Vector3.ZERO, Vector3(0.36, 0.75, rad * 0.42), 0.05)
			b.m = Transform3D.IDENTITY
			for q in 5:
				b.set_col(ton.lerp(ton.lightened(0.22), q % 2))
				var t0 := q / 5.0
				b.lathe(o + Vector3(0, h + 1.0 + dach * t0, 0), [Vector2(rad * 1.22 * (1.0 - t0) + 0.12, 0), Vector2(rad * 1.22 * (1.0 - t0 - 0.2), dach * 0.21)], 18)
			b.set_col(Color("fff0d6"))
			b.tube(o + Vector3(0, h + dach + 0.8, 0), o + Vector3(0, h + dach + 3.0, 0), 0.06, 0.05, 5)
			StilNatur._fahne(b, o + Vector3(0, h + dach + 3.0, 0), 1.7, 0.9)
			for k in int(h / 3.2) + 2:
				var a := k * 2.1 + rad
				b.m = Transform3D(Basis(Vector3.UP, a), o)
				b.set_col(Color("8a7f86"))
				b.poly(StilMesh.bogen(0, 0.8 + k * 2.7, 1.0, 1.0), -rad * 1.05 - 0.06, -1.0)
				b.set_col(Color("ffd27a"), N, 1.1)
				b.poly(StilMesh.bogen(0, 0.95 + k * 2.7, 0.66, 0.9), -rad * 1.05 - 0.1, -1.0)
			b.m = Transform3D.IDENTITY
		var blau := Color("2f6fa8")
		var rot := Color("c2503a")
		turm.call(Vector3(0, 0, 3), 3.4, 19.0, 10.0, blau)
		turm.call(Vector3(-6.2, 0, -2), 2.4, 12.0, 7.5, rot)
		turm.call(Vector3(6.6, 0, -1), 2.6, 14.0, 8.0, blau)
		turm.call(Vector3(-4.5, 0, 8), 2.0, 10.0, 6.5, blau)
		turm.call(Vector3(5.2, 0, 8.6), 2.1, 9.0, 6.5, rot)
		b.set_col(st)
		b.box(Vector3(0, 2.0, 3.5), Vector3(11, 13, 9), 0.2)
		b.box(Vector3(0, 0.5, -3.6), Vector3(12, 9, 1.4), 0.15)
		for k in 8:
			b.box(Vector3(-5.4 + k * 1.55, 5.4, -3.6), Vector3(0.85, 0.9, 1.4), 0.06)
		b.set_col(Color("6a4a3a"))
		b.poly(StilMesh.bogen(0, -0.2, 3.0, 2.0), -4.36, -1.0)
		b.set_col(Color("ffd27a"), N, 0.9)
		b.poly(StilMesh.bogen(0, -0.2, 2.2, 1.8), -4.4, -1.0)
		for k in 16:     # Efeu
			b.set_col(Color("5fa83e").lightened(r.randf() * 0.2), L)
			b.ball(Vector3(r.randf_range(-6, 6), r.randf_range(-0.5, 4.0), -4.4), Vector3(1.0, r.randf_range(0.6, 1.6), 0.3), 8, 5)
	)


## Gondel der Seilbahn, hängt 3 m unter dem Seil (y = 0)
static func gondel() -> ArrayMesh:
	return _hol("gondel", func(b: StilMesh) -> void:
		b.set_col(Color("4a4a5e"))
		b.box(Vector3(0, 0.1, 0), Vector3(1.4, 0.3, 0.3), 0.05, true)
		b.tube(Vector3(0, 0, 0.1), Vector3(0, -2.0, 0.1), 0.09, 0.09, 6)
		b.set_col(Color.WHITE, A)
		b.box(Vector3(0, -3.9, 0), Vector3(3.0, 1.1, 2.2), 0.3, true)
		b.box(Vector3(0, -2.2, 0), Vector3(3.0, 0.45, 2.2), 0.2, true)
		b.set_col(Color("bfe6f5"), LK)
		b.box(Vector3(0, -2.95, 0), Vector3(2.8, 1.2, 2.0), 0.15, true)
		b.set_col(Color("fff4e0"))
		b.box(Vector3(0, -3.42, 0), Vector3(3.08, 0.14, 2.28), 0.05, true)
	)


static func mast() -> ArrayMesh:
	return _hol("mast", func(b: StilMesh) -> void:
		b.set_col(Color("e8503b"))
		for k in 4:
			var o := Vector3([-1, 1, 1, -1][k], 0, [-1, -1, 1, 1][k])
			b.tube(o * 2.0 + Vector3(0, -25, 0), o * 0.5, 0.22, 0.16, 7)
			var p := Vector3([1, 1, -1, -1][k], 0, [-1, 1, 1, -1][k])
			for q in 8:
				var t0 := q / 8.0
				var t1 := (q + 1) / 8.0
				b.set_col(Color("fff4e0") if q % 2 == 0 else Color("e8503b"))
				b.tube(o * lerpf(2.0, 0.5, t0) + Vector3(0, -25 + 25 * t0, 0), p * lerpf(2.0, 0.5, t1) + Vector3(0, -25 + 25 * t1, 0), 0.08, 0.08, 5)
		b.set_col(Color("4a4a5e"))
		b.box(Vector3(0, 0.2, 0), Vector3(1.2, 0.5, 5.4), 0.1, true)
	)


## Seerosen (0) und Schilf (1), 2 = Kristallgruppe (Tunnel), y = 0 Wasser/Boden
static func ufer(v: int) -> ArrayMesh:
	return _hol("ufer%d" % v, func(b: StilMesh) -> void:
		var r := _rng(100 + v)
		if v == 0:
			for k in 9:
				var a := k * 2.4
				var o := Vector3(cos(a), 0, sin(a)) * sqrt(k) * 0.85 + Vector3(0, 0.06, 0)
				var rr := r.randf_range(0.45, 0.8)
				b.set_col(Color("4fa84a").lerp(Color("8cc84e"), r.randf()))
				for q in 11:
					var e0 := a + 0.3 + q * 5.7 / 11
					var e1 := a + 0.3 + (q + 1) * 5.7 / 11
					b.tri(o, o + Vector3(cos(e0), 0.03, sin(e0)) * rr, o + Vector3(cos(e1), 0.03, sin(e1)) * rr, Vector3.UP, Vector3.UP, Vector3.UP)
				if k % 3 == 0:
					for ring in 2:
						for q in 8:
							var e := q * TAU / 8 + ring * 0.4
							var d := Vector3(cos(e), 0, sin(e))
							b.set_col(Color("ffb8dc") if ring == 0 else Color("fff0f8"), L)
							b.blatt([o, o + d * 0.2 + Vector3(0, 0.12, 0), o + d * (0.34 - ring * 0.12) + Vector3(0, 0.26 + ring * 0.08, 0)], [0.04, 0.09, 0.01], Vector3(-d.z, 0, d.x), 0.3)
					b.set_col(Color("ffd23a"), N, 0.8)
					b.ball(o + Vector3(0, 0.15, 0), Vector3(0.09, 0.09, 0.09), 6, 4)
		elif v == 1:
			for k in 18:
				var o := Vector3(r.randf_range(-1.1, 1.1), -1.0, r.randf_range(-1.1, 1.1))
				var h := r.randf_range(2.2, 3.6)
				var nei := Vector3(r.randf_range(-0.4, 0.4), 0, r.randf_range(-0.4, 0.4))
				var a := r.randf() * TAU
				b.set_col(Color("6fa83e").lerp(Color("c2c25a"), r.randf()), L)
				b.blatt([o, o + Vector3(0, h * 0.6, 0) + nei * 0.4, o + Vector3(0, h, 0) + nei * 1.6], [0.06, 0.05, 0.004], Vector3(cos(a), 0, sin(a)), 0.2)
				if k % 3 == 0:
					b.set_col(Color("8a9a4a"), L)
					b.tube(o, o + Vector3(0, h, 0), 0.025, 0.02, 4)
					b.set_col(Color("7a4a2c"))
					b.tube(o + Vector3(0, h - 0.1, 0), o + Vector3(0, h + 0.42, 0), 0.075, 0.075, 7)
		else:
			b.set_col(Color("8d86a6"))
			b.ball(Vector3(0, -0.1, 0), Vector3(1.0, 0.4, 0.95), 9, 5)
			for k in 6:
				var a := k * 1.257
				var d := Vector3(cos(a) * 0.42, 1.0, sin(a) * 0.42).normalized() if k > 0 else Vector3.UP
				var o := Vector3(cos(a), 0, sin(a)) * (0.42 if k > 0 else 0.0)
				var l := r.randf_range(0.9, 1.5) if k > 0 else 2.3
				b.set_col([Color("2fb8e8"), Color("8a4df0"), Color("35d8a8")][k % 3], N, 1.0)
				b.tube(o, o + d * l * 0.72, 0.24, 0.32, 6, false)
				b.set_col([Color("8ff0ff"), Color("c8a0ff"), Color("a8ffdc")][k % 3], N, 1.1)
				b.tube(o + d * l * 0.72, o + d * l, 0.32, 0.0, 6, false)
	)


# ---------- Tiere: vorwärts = +x ----------
static func _bein(b: StilMesh, x: float, z: float, y: float, r0: float, teil: float, huf: Color) -> void:
	var i0 := b.v.size()
	b._tube(Vector3(x, y, z), Vector3(x + 0.03, y * 0.5, z * 0.9), r0, r0 * 0.62, 7)
	b._tube(Vector3(x + 0.03, y * 0.5, z * 0.9), Vector3(x, 0.08, z * 0.9), r0 * 0.6, r0 * 0.48, 7)
	var c := b.col
	b.set_col(huf)
	b._tube(Vector3(x, 0.12, z * 0.9), Vector3(x + 0.03, 0.0, z * 0.9), r0 * 0.55, r0 * 0.7, 7)
	b.set_col(c)
	_teil(b, i0, teil, func(p: Vector3) -> float: return clampf(1.0 - p.y / y, 0.0, 1.0))


static func _augen(b: StilMesh, p: Vector3, s: float) -> void:
	for sg: float in [-1.0, 1.0]:
		var q := Vector3(p.x, p.y, p.z * sg)
		b.set_col(Color("241c22"), LK)
		b._ball(q, Vector3(s, s * 1.2, s * 0.7), 8, 6)
		b.set_col(Color("ffffff"), N, 0.7)
		b._ball(q + Vector3(s * 0.4, s * 0.5, sg * s * 0.55), Vector3.ONE * s * 0.3, 5, 4)


## Hirsch (0, Geweih), Hirschkuh (1), Kitz (2). Kopfgelenk bei (0.75, 1.5, 0)
static func hirsch(v: int) -> ArrayMesh:
	return _hol("hirsch%d" % v, func(b: StilMesh) -> void:
		b.fern = null
		var fell: Color = [Color("b8703a"), Color("c98548"), Color("d8954e")][v]
		var hell := Color("fbe3c0")
		b.set_col(fell)
		b._ball(Vector3(0.38, 1.28, 0), Vector3(0.52, 0.42, 0.34), 14, 10)
		b._ball(Vector3(-0.15, 1.27, 0), Vector3(0.62, 0.36, 0.31), 14, 10)
		b._ball(Vector3(-0.6, 1.3, 0), Vector3(0.42, 0.39, 0.33), 13, 9)
		var bauch := func(p: Vector3, nn: Vector3, c: Color) -> Color: return c.lerp(hell, smoothstep(-0.35, -0.8, nn.y) * smoothstep(1.3, 1.0, p.y))
		_tönen(b, 0, bauch)
		_teil(b, 0, 0.0)
		b.set_col(fell)
		for sg: float in [-1.0, 1.0]:
			_bein(b, 0.52, sg * 0.19, 1.2, 0.14, BEIN_A if sg > 0.0 else BEIN_B, Color("3a2c2c"))
			_bein(b, -0.72, sg * 0.2, 1.25, 0.17, BEIN_B if sg > 0.0 else BEIN_A, Color("3a2c2c"))
		var i0 := b.v.size()
		b.set_col(hell)
		b._ball(Vector3(-1.0, 1.4, 0), Vector3(0.13, 0.19, 0.12), 8, 6)
		_teil(b, i0, SCHWANZ)
		if v == 2 or v == 1:
			i0 = b.v.size()
			b.set_col(Color("fff0d6"))
			for k in 14:
				var sg := -1.0 if k % 2 == 0 else 1.0
				b._ball(Vector3(-0.75 + (k / 2) * 0.17, 1.47 + sin(k * 2.0) * 0.06, sg * 0.255), Vector3(0.045, 0.045, 0.03), 6, 4)
			_teil(b, i0, 0.0)
		# Hals und Kopf
		i0 = b.v.size()
		b.set_col(fell)
		b._tube(Vector3(0.62, 1.4, 0), Vector3(1.05, 2.1, 0), 0.27, 0.15, 11)
		b._ball(Vector3(1.12, 2.2, 0), Vector3(0.24, 0.2, 0.18), 12, 9)
		b._tube(Vector3(1.2, 2.18, 0), Vector3(1.52, 2.05, 0), 0.14, 0.09, 10)
		b.set_col(hell)
		b._ball(Vector3(1.5, 2.04, 0), Vector3(0.12, 0.09, 0.1), 9, 7)
		b._ball(Vector3(0.93, 1.72, 0), Vector3(0.14, 0.27, 0.13), 9, 7)
		b.set_col(Color("2a2024"), LK)
		b._ball(Vector3(1.61, 2.08, 0), Vector3(0.045, 0.04, 0.06), 7, 5)
		_augen(b, Vector3(1.22, 2.25, 0.16), 0.05)
		for sg: float in [-1.0, 1.0]:
			b.set_col(fell)
			b._ball(Vector3(0.98, 2.38, sg * 0.27), Vector3(0.08, 0.1, 0.2), 8, 6)
			b.set_col(Color("f5bfa0"))
			b._ball(Vector3(1.02, 2.38, sg * 0.28), Vector3(0.06, 0.06, 0.15), 7, 5)
			if v == 0:
				b.set_col(Color("ecd2a0"))
				var pts: Array[Vector3] = [Vector3(1.05, 2.36, sg * 0.1), Vector3(0.95, 2.7, sg * 0.3), Vector3(0.85, 3.05, sg * 0.55), Vector3(0.98, 3.4, sg * 0.66), Vector3(1.12, 3.68, sg * 0.6)]
				for k in 4:
					b._tube(pts[k], pts[k + 1], 0.062 - k * 0.011, 0.052 - k * 0.011, 7)
				b._tube(pts[0].lerp(pts[1], 0.4), Vector3(1.35, 2.75, sg * 0.24), 0.045, 0.012, 6)
				b._tube(pts[1], Vector3(1.32, 3.02, sg * 0.42), 0.045, 0.012, 6)
				b._tube(pts[2], Vector3(0.62, 3.42, sg * 0.72), 0.04, 0.012, 6)
				b._tube(pts[3], Vector3(0.78, 3.72, sg * 0.78), 0.035, 0.012, 6)
		_teil(b, i0, KOPF, func(p: Vector3) -> float: return smoothstep(1.35, 1.95, p.y))
	)


## Fuchs, Kopfgelenk (0.4, 0.6, 0)
static func fuchs() -> ArrayMesh:
	return _hol("fuchs", func(b: StilMesh) -> void:
		b.fern = null
		var o := Color("f0742a")
		var hell := Color("fff3e2")
		b.set_col(o)
		b._ball(Vector3(0.18, 0.58, 0), Vector3(0.32, 0.2, 0.17), 12, 9)
		b._ball(Vector3(-0.2, 0.58, 0), Vector3(0.33, 0.19, 0.17), 12, 9)
		_tönen(b, 0, func(p: Vector3, nn: Vector3, c: Color) -> Color: return c.lerp(hell, smoothstep(-0.3, -0.8, nn.y)))
		_teil(b, 0, 0.0)
		b.set_col(Color("3a2a30"))
		for sg: float in [-1.0, 1.0]:
			_bein(b, 0.3, sg * 0.1, 0.52, 0.075, BEIN_A if sg > 0.0 else BEIN_B, Color("2a2024"))
			_bein(b, -0.38, sg * 0.1, 0.54, 0.085, BEIN_B if sg > 0.0 else BEIN_A, Color("2a2024"))
		var i0 := b.v.size()
		b.set_col(o)
		b._ball(Vector3(-0.75, 0.62, 0), Vector3(0.36, 0.16, 0.16), 12, 8)
		b.set_col(hell)
		b._ball(Vector3(-1.05, 0.66, 0), Vector3(0.2, 0.125, 0.125), 10, 7)
		_teil(b, i0, SCHWANZ, func(p: Vector3) -> float: return clampf((-0.4 - p.x) / 0.8, 0.0, 1.0))
		i0 = b.v.size()
		b.set_col(o)
		b._tube(Vector3(0.35, 0.65, 0), Vector3(0.52, 0.86, 0), 0.15, 0.13, 10)
		b._ball(Vector3(0.58, 0.92, 0), Vector3(0.2, 0.17, 0.19), 12, 9)
		b.set_col(hell)
		b._ball(Vector3(0.44, 0.7, 0), Vector3(0.12, 0.14, 0.12), 9, 6)
		for sg: float in [-1.0, 1.0]:
			b._ball(Vector3(0.66, 0.86, sg * 0.1), Vector3(0.13, 0.09, 0.08), 8, 6)
		b.set_col(o)
		b._tube(Vector3(0.7, 0.9, 0), Vector3(0.95, 0.84, 0), 0.09, 0.035, 9)
		b.set_col(Color("2a2024"), LK)
		b._ball(Vector3(0.96, 0.85, 0), Vector3.ONE * 0.04, 7, 5)
		_augen(b, Vector3(0.7, 0.97, 0.115), 0.036)
		for sg: float in [-1.0, 1.0]:
			b.set_col(o)
			b._tube(Vector3(0.52, 1.02, sg * 0.12), Vector3(0.5, 1.3, sg * 0.17), 0.085, 0.0, 6)
			b.set_col(Color("3a2a30"))
			b._tube(Vector3(0.505, 1.19, sg * 0.15), Vector3(0.5, 1.31, sg * 0.172), 0.04, 0.0, 6)
		_teil(b, i0, KOPF, func(p: Vector3) -> float: return smoothstep(0.62, 0.85, p.y))
	)


## Eule: 0 sitzend (Kopf dreht sich um y), 1 fliegend. Kopfgelenk (0, 0.75, 0)
static func eule(v: int) -> ArrayMesh:
	return _hol("eule%d" % v, func(b: StilMesh) -> void:
		b.fern = null
		var br := Color("9a6a44")
		var hell := Color("fbe6c6")
		var flug := v == 1
		if flug:
			b.m = Transform3D(Basis(Vector3(0, 0, 1), -1.15), Vector3(-0.3, 0.1, 0))
		b.set_col(br)
		b._ball(Vector3(0, 0.45, 0), Vector3(0.3, 0.45, 0.32), 13, 10)
		b.set_col(hell)
		b._ball(Vector3(0.09, 0.42, 0), Vector3(0.25, 0.38, 0.25), 12, 9)
		b.set_col(Color("dcb98c"))
		for q in 4:
			for k in 3:
				b._ball(Vector3(0.33 - absf(k - 1) * 0.04 - q * 0.004, 0.2 + q * 0.14, (k - 1) * 0.13 + (q % 2) * 0.05), Vector3(0.025, 0.035, 0.05), 5, 4)
		b.set_col(Color("f5a52e"))
		for sg: float in [-1.0, 1.0]:
			b._ball(Vector3(0.13, 0.03, sg * 0.13), Vector3(0.13, 0.05, 0.08), 7, 5)
		b.m = Transform3D.IDENTITY
		if not flug:
			b.set_col(br.darkened(0.15))
			for sg: float in [-1.0, 1.0]:
				b._ball(Vector3(-0.05, 0.43, sg * 0.29), Vector3(0.21, 0.36, 0.09), 10, 7)
		_teil(b, 0, 0.0)
		var i0 := b.v.size()
		if flug:
			for sg: float in [-1.0, 1.0]:
				var pt := [[0.1, 0.34, 0.15], [0.12, 0.36, 0.6], [0.02, 0.33, 1.1], [-0.12, 0.14, 1.5]]
				for q in 3:
					b.set_col(br.lerp(hell, 0.25 * (q % 2)))
					var a: Array = pt[q]
					var c: Array = pt[q + 1]
					b.quad(Vector3(a[0] + a[1], 0.12, sg * a[2]), Vector3(c[0] + c[1], 0.12, sg * c[2]), Vector3(c[0] - c[1], 0.12, sg * c[2]), Vector3(a[0] - a[1], 0.12, sg * a[2]), Vector3.UP)
				for q in 6:
					b.set_col(br.darkened(0.2 * (q % 2)))
					var z := 0.3 + q * 0.22
					b.tri(Vector3(-0.2, 0.12, sg * z), Vector3(-0.2, 0.12, sg * (z + 0.24)), Vector3(-0.52, 0.1, sg * (z + 0.16)), Vector3.UP, Vector3.UP, Vector3.UP)
			_teil(b, i0, FLUEGEL, func(p: Vector3) -> float: return absf(p.z))
		i0 = b.v.size()
		if flug:
			b.m = Transform3D(Basis.IDENTITY, Vector3(0.42, -0.65, 0))
		b.set_col(br)
		b._ball(Vector3(0, 0.95, 0), Vector3(0.31, 0.28, 0.34), 13, 10)
		for sg: float in [-1.0, 1.0]:
			b.set_col(hell)
			b._ball(Vector3(0.2, 0.97, sg * 0.135), Vector3(0.12, 0.17, 0.16), 12, 8)
			b.set_col(Color("ffb52e"), N, 1.2)
			b._ball(Vector3(0.275, 0.98, sg * 0.13), Vector3(0.06, 0.1, 0.1), 11, 8)
			b.set_col(Color("1c161c"), LK)
			b._ball(Vector3(0.32, 0.98, sg * 0.125), Vector3(0.03, 0.055, 0.055), 9, 6)
			b.set_col(br.darkened(0.2))
			b._tube(Vector3(0.05, 1.15, sg * 0.18), Vector3(0.02, 1.38, sg * 0.28), 0.08, 0.0, 6)
		b.set_col(Color("f5a52e"))
		b._tube(Vector3(0.3, 0.93, 0), Vector3(0.38, 0.82, 0), 0.05, 0.0, 6)
		b.m = Transform3D.IDENTITY
		_teil(b, i0, KOPF)
	)


## Bär am Wasser, Kopfgelenk (0.8, 1.2, 0)
static func baer() -> ArrayMesh:
	return _hol("baer", func(b: StilMesh) -> void:
		b.fern = null
		var br := Color("7a4a30")
		b.set_col(br)
		b._ball(Vector3(0.45, 1.15, 0), Vector3(0.68, 0.62, 0.52), 14, 10)
		b._ball(Vector3(-0.45, 1.12, 0), Vector3(0.75, 0.62, 0.56), 14, 10)
		b._ball(Vector3(0.35, 1.6, 0), Vector3(0.42, 0.28, 0.36), 11, 7)
		_teil(b, 0, 0.0)
		for sg: float in [-1.0, 1.0]:
			_bein(b, 0.7, sg * 0.32, 0.95, 0.26, BEIN_A if sg > 0.0 else BEIN_B, Color("3f2a22"))
			_bein(b, -0.8, sg * 0.34, 0.95, 0.29, BEIN_B if sg > 0.0 else BEIN_A, Color("3f2a22"))
		var i0 := b.v.size()
		b.set_col(br)
		b._ball(Vector3(1.05, 1.4, 0), Vector3(0.4, 0.38, 0.36), 12, 9)
		b._ball(Vector3(1.35, 1.52, 0), Vector3(0.36, 0.33, 0.34), 13, 10)
		for sg: float in [-1.0, 1.0]:
			b._ball(Vector3(1.22, 1.83, sg * 0.24), Vector3(0.08, 0.13, 0.13), 8, 6)
		b.set_col(Color("d8a878"))
		b._ball(Vector3(1.66, 1.43, 0), Vector3(0.22, 0.16, 0.17), 11, 8)
		b.set_col(Color("1c161c"), LK)
		b._ball(Vector3(1.86, 1.49, 0), Vector3(0.06, 0.055, 0.08), 8, 6)
		_augen(b, Vector3(1.6, 1.64, 0.17), 0.05)
		_teil(b, i0, KOPF, func(p: Vector3) -> float: return smoothstep(0.75, 1.15, p.x))
	)


## Hase (0) und Eichhörnchen (1), Kopfgelenk (0.12, 0.35, 0)
static func klein(v: int) -> ArrayMesh:
	return _hol("klein%d" % v, func(b: StilMesh) -> void:
		b.fern = null
		var c := Color("b89a80") if v == 0 else Color("c9562a")
		var hell := Color("fff3e2")
		b.set_col(c)
		b._ball(Vector3(-0.08, 0.24, 0), Vector3(0.25, 0.22, 0.17), 11, 8)
		b._ball(Vector3(-0.12, 0.1, 0.12), Vector3(0.17, 0.09, 0.07), 7, 5)
		b._ball(Vector3(-0.12, 0.1, -0.12), Vector3(0.17, 0.09, 0.07), 7, 5)
		b.set_col(hell)
		b._ball(Vector3(0.07, 0.22, 0), Vector3(0.13, 0.17, 0.12), 8, 6)
		_teil(b, 0, 0.0)
		var i0 := b.v.size()
		if v == 0:
			b._ball(Vector3(-0.34, 0.26, 0), Vector3.ONE * 0.09, 8, 6)
		else:
			b.set_col(c.lightened(0.08))
			b._ball(Vector3(-0.38, 0.42, 0), Vector3(0.15, 0.32, 0.12), 10, 8)
			b._ball(Vector3(-0.3, 0.74, 0), Vector3(0.19, 0.16, 0.12), 9, 7)
		_teil(b, i0, SCHWANZ)
		i0 = b.v.size()
		b.set_col(c)
		b._ball(Vector3(0.18, 0.47, 0), Vector3(0.16, 0.14, 0.13), 11, 8)
		b.set_col(hell)
		b._ball(Vector3(0.29, 0.43, 0), Vector3(0.07, 0.06, 0.07), 7, 5)
		b.set_col(Color("f08a90"))
		b._ball(Vector3(0.355, 0.46, 0), Vector3.ONE * 0.022, 5, 4)
		_augen(b, Vector3(0.25, 0.51, 0.1), 0.028)
		for sg: float in [-1.0, 1.0]:
			b.set_col(c)
			if v == 0:
				b._ball(Vector3(0.09, 0.75, sg * 0.07), Vector3(0.045, 0.21, 0.055), 8, 7)
				b.set_col(Color("f5b0a8"))
				b._ball(Vector3(0.115, 0.75, sg * 0.07), Vector3(0.03, 0.16, 0.035), 7, 6)
			else:
				b._tube(Vector3(0.12, 0.57, sg * 0.08), Vector3(0.08, 0.74, sg * 0.1), 0.045, 0.0, 5)
		_teil(b, i0, KOPF)
	)


## Wasservögel: 0 Stockente, 1 Schwan, 2 Reiher (steht). Wasserlinie y = 0
static func vogel(v: int) -> ArrayMesh:
	return _hol("vogel%d" % v, func(b: StilMesh) -> void:
		b.fern = null
		if v == 2:
			var g := Color("9fb2c8")
			b.set_col(Color("5a5048"))
			for sg: float in [-1.0, 1.0]:
				b._tube(Vector3(0, -0.4, sg * 0.09), Vector3(-0.03, 1.05, sg * 0.08), 0.022, 0.03, 5)
			b.set_col(g)
			b._ball(Vector3(-0.08, 1.25, 0), Vector3(0.42, 0.2, 0.17), 12, 8)
			b._tube(Vector3(-0.35, 1.22, 0), Vector3(-0.72, 1.05, 0), 0.12, 0.02, 7)
			_teil(b, 0, 0.0)
			var i0 := b.v.size()
			b.set_col(Color("eef2f6"))
			var h: Array[Vector3] = [Vector3(0.25, 1.32, 0), Vector3(0.48, 1.55, 0), Vector3(0.36, 1.85, 0), Vector3(0.45, 2.12, 0)]
			for k in 3:
				b._tube(h[k], h[k + 1], 0.075 - k * 0.012, 0.065 - k * 0.012, 8)
			b._ball(Vector3(0.5, 2.16, 0), Vector3(0.12, 0.075, 0.07), 9, 6)
			b.set_col(Color("2a3048"))
			b._tube(Vector3(0.5, 2.22, 0), Vector3(0.1, 2.2, 0), 0.035, 0.0, 5)
			b.set_col(Color("f5a52e"))
			b._tube(Vector3(0.58, 2.15, 0), Vector3(0.95, 2.1, 0), 0.035, 0.0, 6)
			_teil(b, i0, KOPF, func(p: Vector3) -> float: return smoothstep(1.3, 1.7, p.y))
			return
		var s := 1.0 if v == 0 else 1.9
		b.set_col(Color("b9a48c") if v == 0 else Color("ffffff"))
		b._ball(Vector3(0, 0.1, 0) * s, Vector3(0.34, 0.17, 0.19) * s, 13, 9)
		b._tube(Vector3(-0.25, 0.14, 0) * s, Vector3(-0.47, 0.25, 0) * s, 0.1 * s, 0.01, 7)
		b.set_col(Color("8a6a52") if v == 0 else Color("f3f3fa"))
		for sg: float in [-1.0, 1.0]:
			b._ball(Vector3(-0.06, 0.17, sg * 0.14) * s, Vector3(0.27, 0.12, 0.07) * s, 10, 7)
		if v == 0:
			b.set_col(Color("7a3a2a"))
			b._ball(Vector3(0.22, 0.13, 0), Vector3(0.15, 0.14, 0.14), 9, 7)
			b.set_col(Color("ffffff"))
			b._tube(Vector3(0.27, 0.24, 0), Vector3(0.28, 0.27, 0), 0.085, 0.08, 9)
			b.set_col(Color("1f8a5a"), LK)
			b._tube(Vector3(0.27, 0.26, 0), Vector3(0.3, 0.38, 0), 0.08, 0.07, 9)
			b._ball(Vector3(0.33, 0.43, 0), Vector3(0.12, 0.1, 0.1), 11, 8)
			b.set_col(Color("ffc83a"))
			b._ball(Vector3(0.47, 0.41, 0), Vector3(0.09, 0.03, 0.055), 8, 5)
			_augen(b, Vector3(0.37, 0.46, 0.085), 0.02)
		else:
			var h: Array[Vector3] = [Vector3(0.5, 0.25, 0), Vector3(0.78, 0.6, 0), Vector3(0.66, 1.0, 0), Vector3(0.72, 1.35, 0)]
			for k in 3:
				b._tube(h[k], h[k + 1], 0.13 - k * 0.022, 0.108 - k * 0.022, 9)
			b._ball(Vector3(0.8, 1.42, 0), Vector3(0.16, 0.11, 0.1), 10, 7)
			b.set_col(Color("f5762a"))
			b._tube(Vector3(0.92, 1.4, 0), Vector3(1.14, 1.33, 0), 0.055, 0.02, 7)
			_augen(b, Vector3(0.88, 1.45, 0.075), 0.025)
		_teil(b, 0, 0.0)
	)


## Schmetterling
static func falter() -> ArrayMesh:
	return _hol("falter", func(b: StilMesh) -> void:
		b.fern = null
		b.set_col(Color("3a2c2c"))
		b._ball(Vector3.ZERO, Vector3(0.13, 0.025, 0.025), 6, 5)
		_teil(b, 0, 0.0)
		var i0 := b.v.size()
		for sg: float in [-1.0, 1.0]:
			b.set_col(Color.WHITE, A)
			b.poly([Vector2.ZERO, Vector2(0.01, 0.01), Vector2(0, 0.02)], 0.0, 1.0)
			b.tri(Vector3(0.06, 0, 0), Vector3(0.2, 0, sg * 0.24), Vector3(0.0, 0, sg * 0.28), Vector3.UP, Vector3.UP, Vector3.UP)
			b.tri(Vector3(0.06, 0, 0), Vector3(0.0, 0, sg * 0.28), Vector3(-0.05, 0, 0), Vector3.UP, Vector3.UP, Vector3.UP)
			b.tri(Vector3(0.0, 0, 0), Vector3(-0.04, 0, sg * 0.22), Vector3(-0.2, 0, sg * 0.13), Vector3.UP, Vector3.UP, Vector3.UP)
			b.set_col(Color("fff6d8"))
			b.tri(Vector3(0.14, 0.004, sg * 0.18), Vector3(0.1, 0.004, sg * 0.24), Vector3(0.05, 0.004, sg * 0.2), Vector3.UP, Vector3.UP, Vector3.UP)
		_teil(b, i0, FLUEGEL, func(p: Vector3) -> float: return absf(p.z))
	)


## Fallendes Blatt (0) und Glühwürmchen (1)
static func flug(v: int) -> ArrayMesh:
	return _hol("flug%d" % v, func(b: StilMesh) -> void:
		b.fern = null
		if v == 0:
			b.set_col(Color.WHITE, A)
			b.tri(Vector3(-0.14, 0, 0), Vector3(0, 0, 0.09), Vector3(0.16, 0.03, 0), Vector3.UP, Vector3.UP, Vector3.UP)
			b.tri(Vector3(-0.14, 0, 0), Vector3(0, 0, -0.09), Vector3(0.16, 0.03, 0), Vector3.UP, Vector3.UP, Vector3.UP)
		else:
			b.set_col(Color("f3ff8a"), N, 3.0)
			b._ball(Vector3.ZERO, Vector3.ONE * 0.07, 6, 4)
	)


## Lichtstrahl zwischen den Bäumen: Fläche von y = 0 bis 1, Breite 1 (Shader macht den weichen Rand)
static func strahl() -> ArrayMesh:
	return _hol("strahl", func(b: StilMesh) -> void:
		b.fern = null
		for k in 3:
			var a := k * PI / 3
			var s := Vector3(cos(a), 0, sin(a)) * 0.5
			var nn := Vector3(-sin(a), 0, cos(a))
			b.set_col(Color.WHITE)
			b.tri(-s, s, s + Vector3.UP, nn, nn, nn, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1))
			b.tri(-s, s + Vector3.UP, -s + Vector3.UP, nn, nn, nn, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1))
	)
