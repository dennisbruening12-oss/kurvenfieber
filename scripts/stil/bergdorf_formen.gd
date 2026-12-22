extends RefCounted
## Eigene Formen für das Bergdorf (alles prozedural): Fachwerkhäuser, Chalets, Kirche, Brunnen, Maibaum,
## Tannen, Almen, Bergbahn, Seilbahn und Tiere. Platzierung in kulisse_bergdorf.gd.

const W := StilMesh.WAND
const G := StilMesh.GLAS
const N := StilMesh.NEON
const A := StilMesh.AKZENT
const S := StilMesh.STOFF
const L := StilMesh.LAUB
const LK := StilMesh.LACK
const CREME := Color("fff6e4")
const HOLZ := [Color("a5673b"), Color("8a5230"), Color("c08a50"), Color("96603a")]
const BALKEN := [Color("5b3827"), Color("7a3228"), Color("4a3a30"), Color("6d4a2c")]
const DACH := [Color("b8553c"), Color("8d4a3c"), Color("c76a43"), Color("7c5a4c")]
const BLUETE := [Color("ff3d5c"), Color("ff6fa3"), Color("ff2f3f"), Color("ffffff"), Color("ffc93c")]


static func _hol(key: String, f: Callable) -> ArrayMesh:
	return StilNatur._hol("bd_" + key, f)


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


## Balken in der XY-Ebene (Fassade) von p0 nach p1
static func balken(b: StilMesh, p0: Vector2, p1: Vector2, br: float, z: float, tief: float = 0.12) -> void:
	var alt := b.m
	var d := p1 - p0
	b.m = alt * Transform3D(Basis(Vector3(0, 0, 1), d.angle()), Vector3((p0.x + p1.x) * 0.5, (p0.y + p1.y) * 0.5, z))
	b.box(Vector3.ZERO, Vector3(d.length(), br, tief), 0.0, true)
	b.m = alt


## Satteldach, First entlang z (Giebel zur Straße). ue = Überstand an den Traufen
static func giebeldach(b: StilMesh, w: float, y: float, z0: float, z1: float, h: float, ue: float, ton: Color, r: RandomNumberGenerator, rand: Color, schindel: bool = false) -> void:
	var hw := w * 0.5
	var ye := y - h * ue / hw
	for sg: float in [-1.0, 1.0]:
		var nrm := Vector3(sg * h, hw, 0).normalized()
		var e0 := Vector3(sg * (hw + ue), ye, z0)
		var e1 := Vector3(sg * (hw + ue), ye, z1)
		var f0 := Vector3(0, y + h, z0)
		var f1 := Vector3(0, y + h, z1)
		b.set_col(ton)
		b.quad(e0 + nrm * 0.16, e1 + nrm * 0.16, f1 + nrm * 0.16, f0 + nrm * 0.16, nrm)
		b.set_col(Color("c99a68"))
		b.quad(e0, e1, f1, f0, -nrm)
		b.quad(e0, e1, e1 + nrm * 0.16, e0 + nrm * 0.16, Vector3(sg, 0, 0))
		b.nur_fein = true
		var reihen := 9 if not schindel else 11
		var nz := maxi(4, int((z1 - z0) / (0.62 if not schindel else 0.8)))
		for q in reihen:
			var t0 := float(q) / reihen
			var t1 := float(q + 1) / reihen
			for k in nz:
				var s0 := (k + (0.5 if q % 2 == 1 else 0.0)) / nz
				var s1 := minf(1.0, s0 + 1.0 / nz)
				s0 = 0.0 if k == 0 else s0
				b.set_col(ton.lightened(r.randf() * 0.16).darkened(r.randf() * 0.14))
				var a := e0.lerp(e1, s0).lerp(f0.lerp(f1, s0), t0) + nrm * 0.27
				var c := e0.lerp(e1, s1).lerp(f0.lerp(f1, s1), t0) + nrm * 0.27
				var d := e0.lerp(e1, s1).lerp(f0.lerp(f1, s1), t1) + nrm * 0.19
				var e := e0.lerp(e1, s0).lerp(f0.lerp(f1, s0), t1) + nrm * 0.19
				b.quad(a, c, d, e, nrm)
				b.set_col(ton.darkened(0.35))
				b.quad(a, c, c - nrm * 0.1, a - nrm * 0.1, (e0 - f0).normalized())
		b.nur_fein = false
		# Ortgang
		b.set_col(rand)
		for z: float in [z0 - 0.03, z1 + 0.03]:
			balken(b, Vector2(e0.x, ye + 0.06), Vector2(0, y + h + 0.1), 0.34, z, 0.1)
	b.set_col(ton.darkened(0.15))
	b.tube(Vector3(0, y + h + 0.26, z0), Vector3(0, y + h + 0.26, z1), 0.17, 0.17, 7)
	b.set_col(rand)
	b.box(Vector3(0, y + h + 0.35, z0 - 0.04), Vector3(0.2, 1.0, 0.12), 0.03, true)


static func geranien(b: StilMesh, x0: float, x1: float, y: float, z: float, r: RandomNumberGenerator, dicht: float = 0.3) -> void:
	b.set_col(Color("7a4a2c"))
	b.box(Vector3((x0 + x1) * 0.5, y, z), Vector3(x1 - x0, 0.24, 0.26), 0.03, true)
	var nn := maxi(3, int((x1 - x0) / dicht))
	for k in nn + 1:
		var x := lerpf(x0 + 0.1, x1 - 0.1, float(k) / nn)
		b.set_col(Color("4c9a3c").lightened(r.randf() * 0.15), L)
		b.ball(Vector3(x, y + 0.15, z - 0.04), Vector3(0.21, 0.2, 0.2), 6, 4)
		b.set_col(BLUETE[r.randi() % 3], L)
		b.ball(Vector3(x + r.randf_range(-0.06, 0.06), y + 0.29, z - 0.12), Vector3(0.14, 0.12, 0.13), 5, 4)
		b.ball(Vector3(x + r.randf_range(-0.1, 0.1), y + 0.02, z - 0.2), Vector3(0.13, 0.15, 0.09), 5, 4)


## Brezel aus Röhren, Mitte p
static func brezel(b: StilMesh, p: Vector3, g: float) -> void:
	b.set_col(Color("c9792e"), LK)
	var pts: Array[Vector2] = []
	for k in 25:
		var t := lerpf(-1.0, 1.0, k / 24.0)
		var a := t * PI * 1.28
		pts.append(Vector2(sin(a) * (1.0 - 0.18 * absf(t)), -cos(a) * 0.8 + 0.25 * (1.0 - absf(t))) if absf(t) < 0.8 else Vector2(sin(a) * 0.86 - signf(t) * (absf(t) - 0.8) * 2.2, -cos(a) * 0.8 + (absf(t) - 0.8) * -1.9))
	for k in 24:
		b.tube(p + Vector3(pts[k].x, -pts[k].y, 0) * g, p + Vector3(pts[k + 1].x, -pts[k + 1].y, 0) * g, 0.15 * g, 0.15 * g, 6)


const LADEN := ["BÄCKEREI", "GASTHOF", "KÄSEREI", "CAFÉ", "SKIVERLEIH", "POST", "EISDIELE", "TRACHTEN"]


static func _nasenschild(b: StilMesh, x: float, y: float, z: float, v: int) -> void:
	b.set_col(Color("3a3040"))
	b.tube(Vector3(x, y, z), Vector3(x, y, z - 1.7), 0.045, 0.045, 5)
	b.tube(Vector3(x, y - 0.75, z), Vector3(x, y - 0.05, z - 0.9), 0.035, 0.035, 5)
	b.set_col(Color("ffcf5c"), LK)
	b.ball(Vector3(x, y, z - 1.75), Vector3(0.09, 0.09, 0.09), 6, 4)
	var alt := b.m
	b.m = alt * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, y - 0.75, z - 1.1))
	if v % 3 == 0:
		brezel(b, Vector3.ZERO, 0.5)
	else:
		b.set_col(Color("ffcf5c"), LK)
		b.tube(Vector3(0, 0, -0.05), Vector3(0, 0, 0.05), 0.56, 0.56, 16)
		b.set_col(Color.WHITE, A)
		b.tube(Vector3(0, 0, -0.07), Vector3(0, 0, 0.07), 0.47, 0.47, 16)
		b.set_col(CREME)
		if v % 3 == 1:      # Krug
			b.box(Vector3(-0.04, -0.04, 0), Vector3(0.32, 0.42, 0.2), 0.03)
			b.ball(Vector3(-0.04, 0.2, 0), Vector3(0.2, 0.1, 0.11), 7, 4)
			b.box(Vector3(0.18, -0.04, 0), Vector3(0.06, 0.26, 0.18))
		else:               # Edelweiß
			for k in 6:
				var a := k * TAU / 6
				b.ball(Vector3(cos(a) * 0.2, sin(a) * 0.2, 0), Vector3(0.14, 0.14, 0.09), 6, 4)
			b.set_col(Color("ffcf5c"))
			b.ball(Vector3.ZERO, Vector3(0.11, 0.11, 0.12), 6, 4)
	b.m = alt


# ---------- Häuser ----------
const HAUS_N := 12
static func haus(v: int) -> Dictionary:
	var key := "bd_h%d" % v
	if StilHaus._cache.has(key):
		return StilHaus._cache[key]
	var b := StilMesh.new()
	var r := _rng(900 + v * 17)
	var w: float = [7.6, 9.6, 8.6, 11.4, 6.8, 10.2, 9.2, 8.8, 7.4, 12.2, 8.2, 9.8][v]
	var et: int = [3, 3, 4, 2, 3, 3, 3, 2, 4, 3, 2, 2][v]
	var d: float = [10.0, 11.0, 10.0, 11.0, 9.0, 11.0, 10.0, 10.0, 9.0, 12.0, 9.0, 10.0][v]
	var h := 0.0
	if v % 2 == 0:
		h = _fachwerk(b, v, w, et, d, r)
	else:
		h = _chalet(b, v, w, et, d, r)
	var o := {"mesh": b.done(), "w": w, "d": d, "h": h, "key": key}
	StilHaus._cache[key] = o
	return o


static func _erdgeschoss(b: StilMesh, v: int, w: float, gh: float, d: float, r: RandomNumberGenerator, laden: bool) -> void:
	# Bruchsteinsockel, reicht am Hang bis -7
	b.set_col(Color("a8a19c"))
	b.box(Vector3(0, -3.1, d * 0.5), Vector3(w + 0.14, 7.8, d + 0.14), 0.06)
	b.nur_fein = true
	for k in int(w / 0.62):
		for q in 2:
			b.set_col(Color("b9b1a8").lerp(Color("8f8a8c"), r.randf()))
			b.box(Vector3(-w * 0.5 + 0.35 + k * 0.62 + (q % 2) * 0.2, 0.18 + q * 0.38, -0.08), Vector3(0.54, 0.32, 0.12), 0.05)
	b.nur_fein = false
	if laden:
		StilHaus.laden(b, 0.0, w - 1.6, gh - 0.4, r, v % 4 == 1)
		StilHaus.markise(b, 0.0, gh - 0.2, w - 1.4, 1.3, 0.5)
	else:
		var tx := -w * 0.27 if v % 4 < 2 else w * 0.27
		StilHaus.tuer(b, tx, 1.35, 2.2)
		var nfe := maxi(1, int((w - 3.0) / 2.3))
		for k in nfe:
			var fx := -signf(tx) * (w * 0.5 - 1.4 - k * 2.3)
			if absf(fx - tx) > 1.7:
				StilHaus.fenster(b, fx, 1.0, 1.05, 1.35, r, 1, true)
		# Laterne, Bank und Blumentopf neben der Tür
		b.set_col(Color("3a3040"))
		b.tube(Vector3(tx + 1.1, 2.7, 0), Vector3(tx + 1.1, 2.7, -0.4), 0.03, 0.03, 5)
		b.set_col(Color("ffd98a"), N, 2.5)
		b.ball(Vector3(tx + 1.1, 2.5, -0.4), Vector3(0.14, 0.18, 0.14), 7, 5)
		b.set_col(HOLZ[v % 4])
		b.box(Vector3(-signf(tx) * w * 0.2, 0.48, -0.45), Vector3(1.7, 0.09, 0.42), 0.02, true)
		b.box(Vector3(-signf(tx) * w * 0.2, 0.8, -0.24), Vector3(1.7, 0.3, 0.07), 0.02, true)
		for sx: float in [-0.7, 0.7]:
			b.box(Vector3(-signf(tx) * w * 0.2 + sx, 0.24, -0.45), Vector3(0.1, 0.48, 0.38))


static func _seiten(b: StilMesh, w: float, y: float, d: float, r: RandomNumberGenerator) -> void:
	for sx: float in [-1.0, 1.0]:
		for z: float in [d * 0.3, d * 0.7]:
			var xx := sx * (w * 0.5 + 0.03)
			b.set_col(Color.WHITE, G, r.randf())
			b.quad(Vector3(xx, y, z - 0.45), Vector3(xx, y, z + 0.45), Vector3(xx, y + 1.25, z + 0.45), Vector3(xx, y + 1.25, z - 0.45), Vector3(sx, 0, 0))
			b.set_col(CREME)
			b.box(Vector3(xx, y - 0.06, z), Vector3(0.22, 0.12, 1.15), 0.0, true)
			b.box(Vector3(xx, y + 1.3, z), Vector3(0.12, 0.1, 1.1), 0.0, true)
			b.box(Vector3(xx, y + 0.62, z), Vector3(0.06, 1.25, 0.07), 0.0, true)
			b.set_col(Color.WHITE, A)
			for sz: float in [-0.72, 0.72]:
				b.box(Vector3(xx, y + 0.62, z + sz), Vector3(0.1, 1.3, 0.46), 0.0, true)
	for x: float in [-w * 0.27, w * 0.27]:
		b.set_col(Color.WHITE, G, r.randf())
		b.quad(Vector3(x - 0.5, y, d + 0.03), Vector3(x + 0.5, y, d + 0.03), Vector3(x + 0.5, y + 1.25, d + 0.03), Vector3(x - 0.5, y + 1.25, d + 0.03), Vector3(0, 0, 1))
		b.set_col(CREME)
		b.box(Vector3(x, y - 0.06, d + 0.03), Vector3(1.2, 0.12, 0.22), 0.0, true)
		b.box(Vector3(x, y + 0.62, d + 0.03), Vector3(0.07, 1.25, 0.06), 0.0, true)
		b.set_col(Color.WHITE, A)
		for sx: float in [-0.76, 0.76]:
			b.box(Vector3(x + sx, y + 0.62, d + 0.03), Vector3(0.46, 1.3, 0.1), 0.0, true)


## Fachwerk der Rückseite (in der zweiten Reihe schaut sie zur Strecke)
static func _hinten(b: StilMesh, w: float, y0: float, y1: float, et: int, d: float, gi: float, bk: Color) -> void:
	var alt := b.m
	b.m = alt * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, d))
	b.set_col(bk)
	var hw := w * 0.5
	var eh := (y1 - y0) / maxi(1, et - 1)
	var z := -0.05
	for e in et:
		balken(b, Vector2(-hw, y0 + eh * e), Vector2(hw, y0 + eh * e), 0.24, z)
	for e in et - 1:
		var y := y0 + eh * e
		for sx: float in [-1.0, 1.0]:
			balken(b, Vector2(sx * (hw - 0.12), y), Vector2(sx * (hw - 0.12), y + eh), 0.24, z)
			balken(b, Vector2(sx * (hw - 0.2), y + 0.2), Vector2(sx * (w * 0.27 + 1.1), y + eh - 0.2), 0.15, z)
		balken(b, Vector2(0, y), Vector2(0, y + eh), 0.2, z)
	balken(b, Vector2(-hw * 0.52, y1 + gi * 0.47), Vector2(hw * 0.52, y1 + gi * 0.47), 0.2, z)
	balken(b, Vector2(0, y1), Vector2(0, y1 + gi * 0.95), 0.2, z)
	for sx: float in [-1.0, 1.0]:
		balken(b, Vector2(sx * hw * 0.5, y1), Vector2(sx * hw * 0.5, y1 + gi * 0.46), 0.17, z)
		balken(b, Vector2(sx * hw * 0.92, y1 + 0.05), Vector2(sx * 0.2, y1 + gi * 0.45), 0.15, z - 0.004)
	b.m = alt


static func _fachwerk(b: StilMesh, v: int, w: float, et: int, d: float, r: RandomNumberGenerator) -> float:
	var gh := 3.3
	var eh := 2.75
	var h := gh + eh * (et - 1)
	var bk: Color = BALKEN[(v / 2) % 4]
	var hw := w * 0.5
	var laden := v in [0, 6, 8]
	b.set_col(Color.WHITE, W)
	b.box(Vector3(0, (gh - 7.0) * 0.5, d * 0.5), Vector3(w, gh + 7.0, d), 0.05)
	_erdgeschoss(b, v, w, gh, d, r, laden)
	_seiten(b, w, 1.0, d, r)
	var nf := maxi(2, int(w / 2.5))
	for e in range(1, et):
		var z := -0.28 * e
		var y := gh + eh * (e - 1)
		b.set_col(Color.WHITE, W)
		b.box(Vector3(0, y + eh * 0.5, (d + z) * 0.5), Vector3(w, eh, d - z), 0.0, true)
		_seiten(b, w, y + 0.85, d, r)
		b.set_col(bk)
		# Balkenköpfe unter dem Überhang
		b.nur_fein = true
		for k in int(w / 0.75):
			b.box(Vector3(-hw + 0.4 + k * 0.75, y - 0.1, z + 0.06), Vector3(0.24, 0.24, 0.42), 0.03, true)
		b.nur_fein = false
		var zf := z - 0.05
		balken(b, Vector2(-hw, y + 0.13), Vector2(hw, y + 0.13), 0.28, zf)
		balken(b, Vector2(-hw, y + eh - 0.1), Vector2(hw, y + eh - 0.1), 0.22, zf)
		balken(b, Vector2(-hw, y + 0.92), Vector2(hw, y + 0.92), 0.17, zf - 0.005)
		var fw := w / nf
		for sx: float in [-1.0, 1.0]:
			balken(b, Vector2(sx * (hw - 0.13), y), Vector2(sx * (hw - 0.13), y + eh), 0.26, zf - 0.01)
			for sz: float in [d * 0.02, d * 0.5, d * 0.98]:
				b.box(Vector3(sx * hw, y + eh * 0.5, sz), Vector3(0.12, eh, 0.24))
			b.box(Vector3(sx * hw, y + 0.13, d * 0.5), Vector3(0.12, 0.26, d))
		for k in nf:
			var cx := -hw + fw * (k + 0.5)
			var alt := b.m
			b.m = Transform3D(Basis.IDENTITY, Vector3(0, 0, z - 0.05))
			StilHaus.fenster(b, cx, y + 1.02, 0.95, 1.25, r, 1 if fw > 2.35 and v % 4 == 0 else 0, r.randf() < 0.65)
			b.m = alt
			b.set_col(bk)
			for sx: float in [-1.0, 1.0]:
				balken(b, Vector2(cx + sx * 0.68, y), Vector2(cx + sx * 0.68, y + eh), 0.17, zf)
			# Brüstungsfeld: Kreuz oder Raute
			if (k + e + v) % 2 == 0:
				balken(b, Vector2(cx - 0.6, y + 0.24), Vector2(cx + 0.6, y + 0.86), 0.13, zf)
				balken(b, Vector2(cx - 0.6, y + 0.86), Vector2(cx + 0.6, y + 0.24), 0.13, zf)
			else:
				for q in 4:
					var a := [Vector2(-0.55, 0), Vector2(0, 0.31), Vector2(0.55, 0), Vector2(0, -0.31)]
					balken(b, Vector2(cx, y + 0.55) + a[q], Vector2(cx, y + 0.55) + a[(q + 1) % 4], 0.11, zf)
			# Streben zwischen den Fenstern
			var x1 := cx + fw * 0.5
			if k < nf - 1:
				balken(b, Vector2(x1, y), Vector2(x1, y + eh), 0.15, zf)
			if fw > 1.9:
				balken(b, Vector2(cx + 0.72, y + 0.98), Vector2(x1 - 0.12, y + eh - 0.2), 0.14, zf)
				balken(b, Vector2(cx - 0.72, y + 0.98), Vector2(cx - fw * 0.5 + 0.12, y + eh - 0.2), 0.14, zf)
	# Giebel
	var zg := -0.28 * (et - 1)
	var gi := w * 0.62
	b.set_col(Color.WHITE, W)
	for z: float in [zg, d]:
		b.tri(Vector3(-hw, h, z), Vector3(hw, h, z), Vector3(0, h + gi, z), Vector3(0, 0, -1 if z < 1.0 else 1), Vector3(0, 0, -1 if z < 1.0 else 1), Vector3(0, 0, -1 if z < 1.0 else 1))
	b.set_col(bk)
	var zz := zg - 0.05
	balken(b, Vector2(-hw * 0.52, h + gi * 0.47), Vector2(hw * 0.52, h + gi * 0.47), 0.2, zz)
	balken(b, Vector2(0, h + gi * 0.47), Vector2(0, h + gi * 0.95), 0.18, zz)
	for sx: float in [-1.0, 1.0]:
		balken(b, Vector2(sx * 0.7, h), Vector2(sx * 0.7, h + gi * 0.47), 0.17, zz)
		balken(b, Vector2(sx * hw * 0.58, h), Vector2(sx * hw * 0.58, h + gi * 0.4), 0.15, zz)
		balken(b, Vector2(sx * hw * 0.92, h + 0.05), Vector2(sx * 0.78, h + gi * 0.42), 0.15, zz - 0.004)
		balken(b, Vector2(0, h + gi * 0.55), Vector2(sx * hw * 0.3, h + gi * 0.68), 0.13, zz)
	var alt2 := b.m
	b.m = Transform3D(Basis.IDENTITY, Vector3(0, 0, zg - 0.04))
	StilHaus.fenster(b, 0.0, h + 0.55, 0.95, 1.15, r, 0, true)
	b.m = alt2
	_hinten(b, w, gh, h, et, d, gi, bk)
	giebeldach(b, w, h, zg - 0.75, d + 0.6, gi, 0.32, DACH[(v / 2) % 4], r, bk)
	StilHaus.kamin(b, w * 0.2, h + gi * 0.55, d * 0.6)
	if laden:
		b.set_col(bk)
		b.box(Vector3(0, gh + 0.42, -0.42), Vector3(w * 0.66, 0.72, 0.12), 0.05, true)
		b.set_col(Color("ffdf9a"), N, 1.1)
		StilHaus.schrift(b, LADEN[(v / 2) % 8], Vector3(0, gh + 0.42, -0.5), 0.46)
	_nasenschild(b, hw - 0.5, gh + 1.5 if not laden else gh + 0.7, -0.2, v / 2)
	return h + gi * 0.4


static func _chalet(b: StilMesh, v: int, w: float, et: int, d: float, r: RandomNumberGenerator) -> float:
	var gh := 3.3
	var eh := 2.8
	var h := gh + eh * (et - 1)
	var hw := w * 0.5
	var ho: Color = HOLZ[(v / 2) % 4]
	var laden := v in [1, 5, 9]
	b.set_col(Color.WHITE, W)
	b.box(Vector3(0, (gh - 7.0) * 0.5, d * 0.5), Vector3(w, gh + 7.0, d), 0.06)
	_erdgeschoss(b, v, w, gh, d, r, laden)
	_seiten(b, w, 1.0, d, r)
	# Holz-Obergeschosse aus Bohlen
	b.set_col(ho.darkened(0.1))
	b.box(Vector3(0, (gh + h) * 0.5, d * 0.5), Vector3(w, h - gh, d), 0.0, true)
	b.nur_fein = true
	var nb := int((h - gh) / 0.28)
	for k in nb:
		b.set_col(ho.lightened(r.randf() * 0.12).darkened(r.randf() * 0.1))
		b.box(Vector3(0, gh + (k + 0.5) * (h - gh) / nb, -0.05), Vector3(w + 0.12, 0.24, 0.1), 0.03, true)
		for sx: float in [-1.0, 1.0]:
			b.box(Vector3(sx * (hw + 0.02), gh + (k + 0.5) * (h - gh) / nb, d * 0.5), Vector3(0.08, 0.24, d), 0.0, true)
	b.nur_fein = false
	var nf := maxi(2, int(w / 2.6))
	for e in range(1, et):
		var y := gh + eh * (e - 1)
		_seiten(b, w + 0.12, y + 0.8, d, r)
		var alt := b.m
		b.m = Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.12))
		for k in nf:
			var x := -hw + w * (k + 0.5) / nf
			if e == 1 and k == nf / 2:
				StilHaus.fenster(b, x, y + 0.15, 1.15, 2.05, r, 1)
			else:
				StilHaus.fenster(b, x, y + 0.85, 1.0, 1.25, r, 1, e > 1 and v % 4 == 1)
		b.m = alt
		# durchgehender Balkon mit geschnitzter Brüstung
		if e == 1 or v % 4 == 3:
			var bt := 1.25
			b.set_col(ho.darkened(0.2))
			b.box(Vector3(0, y + 0.02, -bt * 0.5), Vector3(w - 0.1, 0.16, bt), 0.03, true)
			for k in 4:
				var x := lerpf(-hw + 0.3, hw - 0.3, k / 3.0)
				b.tube(Vector3(x, y - 0.75, -0.05), Vector3(x, y - 0.03, -bt + 0.25), 0.07, 0.07, 5)
			b.set_col(ho.lightened(0.16))
			b.box(Vector3(0, y + 1.02, -bt + 0.06), Vector3(w - 0.05, 0.1, 0.16), 0.03, true)
			b.box(Vector3(0, y + 0.24, -bt + 0.06), Vector3(w - 0.05, 0.08, 0.1), 0.0, true)
			b.fern.m = b.m
			b.fern.set_col(ho.lightened(0.08))
			b.fern.box(Vector3(0, y + 0.6, -bt + 0.06), Vector3(w - 0.1, 0.7, 0.05))
			b.nur_fein = true
			var nl := int(w / 0.3)
			for k in nl:
				var x := -hw + 0.18 + k * (w - 0.36) / maxi(1, nl - 1)
				b.set_col(ho.lightened(0.12 if k % 2 == 0 else 0.02))
				b.box(Vector3(x, y + 0.62, -bt + 0.06), Vector3(0.2, 0.74, 0.05))
				b.set_col(ho.darkened(0.35))
				b.ball(Vector3(x, y + 0.72, -bt + 0.03), Vector3(0.045, 0.07, 0.02), 6, 4)
			b.nur_fein = false
			for sx: float in [-1.0, 1.0]:
				b.set_col(ho.lightened(0.05))
				b.box(Vector3(sx * (hw - 0.1), y + 0.55, -bt * 0.5), Vector3(0.07, 0.95, bt))
			geranien(b, -hw + 0.15, hw - 0.15, y + 0.98, -bt - 0.12, r, 0.34)
	# Lüftlmalerei: gemalte Bögen über den Fenstern im Erdgeschoss
	if not laden:
		b.set_col(Color.WHITE, A)
		for sx: float in [-1.0, 1.0]:
			for q in 6:
				b.box(Vector3(sx * (hw - 0.22), 0.95 + q * 0.4, -0.02), Vector3(0.26 if q % 2 == 0 else 0.4, 0.3, 0.06), 0.02)
	# flaches, breites Dach
	var gi := w * 0.33
	b.set_col(ho)
	for z: float in [-0.02, d]:
		var nz := Vector3(0, 0, -1 if z < 1.0 else 1)
		b.tri(Vector3(-hw, h, z), Vector3(hw, h, z), Vector3(0, h + gi, z), nz, nz, nz)
	b.nur_fein = true
	var ns := int(w / 0.36)
	for k in ns:
		var x := -hw + 0.18 + k * (w - 0.36) / maxi(1, ns - 1)
		var hh := gi * (1.0 - absf(x) / hw)
		if hh > 0.12:
			b.set_col(ho.lightened(0.1 if k % 2 == 0 else 0.0))
			b.box(Vector3(x, h + hh * 0.5, -0.05), Vector3(0.31, hh, 0.09))
	b.nur_fein = false
	b.set_col(CREME)
	for sx: float in [-1.0, 1.0]:     # Herz im Giebel
		b.ball(Vector3(sx * 0.17, h + gi * 0.68, -0.12), Vector3(0.22, 0.22, 0.05), 9, 6)
	b.tri(Vector3(-0.36, h + gi * 0.65, -0.13), Vector3(0.36, h + gi * 0.65, -0.13), Vector3(0, h + gi * 0.65 - 0.46, -0.13), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
	giebeldach(b, w, h, -1.75, d + 0.6, gi, 0.36, [Color("8a6a55"), Color("a2553f"), Color("77706e"), Color("94583f")][(v / 2) % 4], r, CREME if v % 4 == 1 else ho.darkened(0.3), true)
	# Pfetten und Steine auf dem Dach
	b.set_col(ho.darkened(0.25))
	for q: float in [-0.85, 0.0, 0.85]:
		b.box(Vector3(q * hw, h + gi * (1.0 - absf(q)) - 0.2, -0.85), Vector3(0.26, 0.3, 1.8), 0.04, true)
	for sg: float in [-1.0, 1.0]:
		for q in 5:
			for t: float in [0.3, 0.7]:
				b.set_col(Color("a9a7ae").lightened(r.randf() * 0.15))
				b.ball(Vector3(sg * hw * (1.0 - t), h + gi * t + 0.4, lerpf(-1.2, d, q / 4.0)), Vector3(0.24, 0.16, 0.22), 6, 4)
	StilHaus.kamin(b, -w * 0.22, h + gi * 0.55, d * 0.55)
	if laden:
		b.set_col(ho.darkened(0.3))
		b.box(Vector3(0, gh - 0.05, -1.36), Vector3(w * 0.62, 0.72, 0.12), 0.05, true)
		b.set_col(Color("ffdf9a"), N, 1.1)
		StilHaus.schrift(b, LADEN[(v * 3) % 8], Vector3(0, gh - 0.05, -1.45), 0.46)
	return h + gi * 0.4


## Dorfkirche mit Zwiebelturm. klein = Inselkapelle
static func kirche(klein: bool) -> ArrayMesh:
	return _hol("kirche%s" % klein, func(b: StilMesh) -> void:
		var r := _rng(8)
		var k := 0.55 if klein else 1.0
		b.m = Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO)
		b.set_col(Color("fffaf0"))
		b.box(Vector3(0, 1.5, 12), Vector3(12, 17, 20), 0.12)
		b.lathe(Vector3(0, -6.5, 22), [Vector2(5.0, 0), Vector2(5.0, 15.0), Vector2(0, 19)], 16)
		b.set_col(Color("e9b46a"))
		for sx: float in [-1.0, 1.0]:
			b.box(Vector3(sx * 5.9, 5, 2.0), Vector3(0.5, 10, 0.3), 0.05)
			for q in 4:
				b.box(Vector3(sx * 6.05, 3.0, 5.0 + q * 4.6), Vector3(0.7, 12, 0.8), 0.1)
		giebeldach(b, 12.0, 10.0, 1.7, 22.5, 6.2, 0.5, Color("8c4a42"), r, CREME)
		b.set_col(Color("fffaf0"))
		b.tri(Vector3(-6, 10, 2.0), Vector3(6, 10, 2.0), Vector3(0, 16.2, 2.0), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
		for sx: float in [-1.0, 1.0]:
			for q in 4:
				var z := 7.3 + q * 4.0
				b.set_col(Color("3f77c9"), G, 0.9)
				var y0 := 3.0
				b.quad(Vector3(sx * 6.05, y0, z - 0.7), Vector3(sx * 6.05, y0, z + 0.7), Vector3(sx * 6.05, y0 + 4.2, z + 0.7), Vector3(sx * 6.05, y0 + 4.2, z - 0.7), Vector3(sx, 0, 0))
				b.set_col(CREME)
				b.box(Vector3(sx * 6.05, y0 - 0.1, z), Vector3(0.3, 0.2, 1.8), 0.0, true)
		# Turm
		b.set_col(Color("fffaf0"))
		b.box(Vector3(0, 8.5, 0), Vector3(6.4, 31, 6.4), 0.18)
		b.set_col(Color("e9b46a"))
		for y: float in [9.0, 17.0, 23.8]:
			b.box(Vector3(0, y, 0), Vector3(7.0, 0.5, 7.0), 0.12, true)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				b.box(Vector3(sx * 3.1, 8.5, sz * 3.1), Vector3(0.6, 31, 0.6), 0.1)
		var alt := b.m
		b.m = alt * Transform3D(Basis.IDENTITY, Vector3(0, 0, -3.25))
		StilHaus.tuer(b, 0, 2.2, 3.4)
		for q in 4:
			b.m = alt * Transform3D(Basis(Vector3.UP, q * PI * 0.5), Vector3.ZERO)
			b.set_col(Color("4a3a48"))
			b.poly(StilMesh.bogen(0, 18.4, 2.2, 2.4), -3.24, -1.0)
			b.set_col(Color("a86f45"))
			for l in 6:
				b.box(Vector3(0, 18.7 + l * 0.42, -3.3), Vector3(2.1, 0.14, 0.12), 0.0, true)
			# Turmuhr
			b.set_col(Color("ffcf5c"), LK)
			b.tube(Vector3(0, 14.3, -3.2), Vector3(0, 14.3, -3.36), 1.75, 1.75, 24)
			b.set_col(Color("24476e"))
			b.tube(Vector3(0, 14.3, -3.2), Vector3(0, 14.3, -3.42), 1.55, 1.55, 24)
			b.set_col(Color("ffe08a"), LK)
			for hh in 12:
				var a := hh * TAU / 12
				b.box(Vector3(sin(a) * 1.28, 14.3 + cos(a) * 1.28, -3.46), Vector3(0.15, 0.15, 0.06))
			balken(b, Vector2(0, 14.3), Vector2(0.75, 14.75), 0.17, -3.48, 0.06)
			balken(b, Vector2(0, 14.3), Vector2(-0.35, 15.4), 0.12, -3.5, 0.06)
		b.m = alt
		# Zwiebel
		b.set_col(Color("4fae94"), LK)
		b.lathe(Vector3(0, 24, 0), [Vector2(4.0, 0), Vector2(3.3, 0.7), Vector2(2.3, 1.7), Vector2(2.2, 2.3), Vector2(3.0, 3.3), Vector2(3.4, 4.5), Vector2(3.1, 5.8), Vector2(2.1, 7.1), Vector2(1.0, 8.2), Vector2(0.4, 9.6), Vector2(0.15, 11.2), Vector2(0, 11.4)], 22)
		b.set_col(Color("ffcf5c"), LK)
		b.ball(Vector3(0, 35.6, 0), Vector3(0.5, 0.5, 0.5), 10, 7)
		b.box(Vector3(0, 36.9, 0), Vector3(0.14, 2.2, 0.14))
		b.box(Vector3(0, 37.2, 0), Vector3(1.1, 0.14, 0.14), 0.0, true)
		b.m = Transform3D.IDENTITY
	)


# ---------- Dorfplatz ----------
static func brunnen() -> ArrayMesh:
	return _hol("brunnen", func(b: StilMesh) -> void:
		var st := Color("d9d2c8")
		b.set_col(st.darkened(0.12))
		b.lathe(Vector3.ZERO, [Vector2(5.0, -0.4), Vector2(5.0, 0.22), Vector2(4.4, 0.22), Vector2(4.4, 0.42), Vector2(3.9, 0.42)], 8)
		b.set_col(st)
		b.lathe(Vector3.ZERO, [Vector2(3.7, 0.3), Vector2(3.7, 1.25), Vector2(3.95, 1.3), Vector2(3.95, 1.55), Vector2(3.3, 1.55), Vector2(3.3, 0.9)], 8)
		b.set_col(Color("49c3e0"), LK)
		b.lathe(Vector3(0, 1.28, 0), [Vector2(3.4, 0), Vector2(0, 0.01)], 24)
		b.set_col(st)
		b.lathe(Vector3.ZERO, [Vector2(0.8, 0.9), Vector2(0.6, 1.6), Vector2(0.45, 3.0), Vector2(0.7, 3.3), Vector2(1.7, 3.6), Vector2(1.8, 3.85), Vector2(1.5, 3.85), Vector2(0.4, 3.6), Vector2(0.35, 4.6), Vector2(0.6, 4.8), Vector2(0.6, 5.0), Vector2(0, 5.0)], 16)
		# goldener Rennfahrer mit Pokal
		b.set_col(Color("ffc93c"), LK)
		for sx: float in [-0.17, 0.17]:
			b.tube(Vector3(sx, 5.0, 0), Vector3(sx, 5.8, 0), 0.13, 0.16, 8)
		b.lathe(Vector3(0, 5.75, 0), [Vector2(0.3, 0), Vector2(0.38, 0.5), Vector2(0.2, 0.85), Vector2(0, 0.9)], 12)
		b.ball(Vector3(0, 6.95, 0), Vector3(0.36, 0.38, 0.38), 12, 8)
		b.set_col(Color("3a3040"), LK)
		b.ball(Vector3(0, 6.95, -0.13), Vector3(0.28, 0.15, 0.28), 10, 6)
		b.set_col(Color("ffc93c"), LK)
		b.tube(Vector3(0.3, 6.45, 0), Vector3(0.7, 7.3, -0.1), 0.1, 0.09, 7)
		b.tube(Vector3(-0.3, 6.45, 0), Vector3(-0.62, 5.95, -0.1), 0.1, 0.09, 7)
		b.lathe(Vector3(0.72, 7.3, -0.1), [Vector2(0.2, 0), Vector2(0.07, 0.12), Vector2(0.07, 0.3), Vector2(0.3, 0.55), Vector2(0.34, 0.95), Vector2(0, 0.9)], 12)
		# Wasserstrahlen
		for k in 8:
			var a := k * TAU / 8
			var dir := Vector3(cos(a), 0, sin(a))
			for q in 6:
				var t0 := q / 6.0
				var t1 := (q + 1) / 6.0
				b.set_col(Color("c9f3ff"), LK)
				b.tube(dir * (1.65 + t0 * 1.1) + Vector3.UP * (3.85 + 0.5 * t0 - 2.9 * t0 * t0), dir * (1.65 + t1 * 1.1) + Vector3.UP * (3.85 + 0.5 * t1 - 2.9 * t1 * t1), 0.07 + 0.03 * t0, 0.08 + 0.04 * t1, 5, false)
			b.set_col(Color.WHITE)
			b.ball(dir * 2.75 + Vector3.UP * 1.32, Vector3(0.32, 0.12, 0.32), 7, 4)
		# Blumenkranz
		var r := _rng(4)
		for k in 44:
			var a := k * TAU / 44
			var p := Vector3(cos(a) * 4.35, 0.45, sin(a) * 4.35)
			b.set_col(Color("4c9a3c").lightened(r.randf() * 0.2), L)
			b.ball(p, Vector3(0.34, 0.26, 0.34), 6, 4)
			b.set_col(BLUETE[r.randi() % 5], L)
			b.ball(p + Vector3(r.randf_range(-0.1, 0.1), 0.24, r.randf_range(-0.1, 0.1)), Vector3(0.17, 0.12, 0.17), 5, 4)
	)


static func maibaum() -> ArrayMesh:
	return _hol("maibaum", func(b: StilMesh) -> void:
		var hh := 21.0
		var nn := 42
		for k in nn:
			var y0 := hh * k / nn
			b.set_col(Color("fffaf0") if k % 4 < 2 else Color("2f7fd0"))
			b.tube(Vector3(0, y0, 0), Vector3(0, y0 + hh / nn, 0), lerpf(0.36, 0.17, float(k) / nn), lerpf(0.36, 0.17, float(k + 1) / nn), 10, false)
		b.set_col(Color("8a5230"))
		b.box(Vector3(0, 0.8, 0), Vector3(1.3, 1.8, 1.3), 0.12)
		for q: Array in [[17.8, 1.5], [14.6, 2.1], [11.2, 2.6]]:
			var y: float = q[0]
			var rr: float = q[1]
			for k in 22:
				var a := k * TAU / 22
				b.set_col(Color("3c8a45").lightened(0.08 * (k % 3)), L)
				b.ball(Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(0.36, 0.3, 0.36), 6, 4)
			b.set_col(Color("5b3827"))
			for k in 4:
				var a := k * TAU / 4
				b.tube(Vector3(0, y + 1.6, 0), Vector3(cos(a) * rr, y, sin(a) * rr), 0.03, 0.03, 4, false)
			for k in 12:       # Bänder
				var a := k * TAU / 12
				b.set_col([Color("ff3d5c"), Color("fff6e4"), Color("ffc93c"), Color("2f7fd0")][k % 4], S)
				var p := Vector3(cos(a) * rr, y - 0.2, sin(a) * rr)
				var t := Vector3(-sin(a), 0, cos(a)) * 0.11
				for z in 3:
					var a0 := p - Vector3(0, z * 0.65, 0)
					var a1 := p - Vector3(0, (z + 1) * 0.65, 0)
					var nv := Vector3(cos(a), 0, sin(a))
					b.tri(a0 - t, a0 + t, a1 + t, nv, nv, nv, Vector2(0, z / 3.0), Vector2(0, z / 3.0), Vector2(0, (z + 1) / 3.0))
					b.tri(a0 - t, a1 + t, a1 - t, nv, nv, nv, Vector2(0, z / 3.0), Vector2(0, (z + 1) / 3.0), Vector2(0, (z + 1) / 3.0))
		# Zunftschilder
		for q in 4:
			var y := 4.5 + q * 1.7
			for sx: float in [-1.0, 1.0]:
				b.set_col(Color("5b3827"))
				b.tube(Vector3(0, y, 0), Vector3(sx * 1.5, y, 0), 0.05, 0.05, 5)
				b.set_col(CREME)
				b.box(Vector3(sx * 1.35, y + 0.55, 0), Vector3(1.0, 0.95, 0.1), 0.05)
				b.set_col([Color("e0503c"), Color("2f8f57"), Color("2f7fd0"), Color("f2a72b")][(q + int(sx + 1)) % 4])
				b.box(Vector3(sx * 1.35, y + 0.55, 0), Vector3(0.74, 0.7, 0.16), 0.04)
				b.set_col(Color("ffe08a"), LK)
				b.ball(Vector3(sx * 1.35, y + 0.55, 0), Vector3(0.2, 0.2, 0.14), 6, 5)
		b.set_col(Color("2f7a45"), L)
		for q in 4:
			b.lathe(Vector3(0, hh + q * 0.7, 0), [Vector2(1.0 - q * 0.2, 0), Vector2(0.25, 1.1), Vector2(0, 1.2)], 9)
	)


static func biertisch() -> ArrayMesh:
	return _hol("biertisch", func(b: StilMesh) -> void:
		b.set_col(Color("e0a75c"))
		b.box(Vector3(0, 0.8, 0), Vector3(2.6, 0.08, 0.75), 0.02, true)
		for sz: float in [-0.75, 0.75]:
			b.box(Vector3(0, 0.46, sz), Vector3(2.6, 0.07, 0.3), 0.02, true)
		b.set_col(Color("3c7a4a"))
		for sx: float in [-0.95, 0.95]:
			b.box(Vector3(sx, 0.4, 0), Vector3(0.07, 0.8, 0.6))
			for sz: float in [-0.75, 0.75]:
				b.box(Vector3(sx, 0.22, sz), Vector3(0.07, 0.45, 0.24))
		for k in 5:
			b.set_col(Color("ffc24a"), LK)
			b.tube(Vector3(-1.0 + k * 0.5, 0.84, 0.16 * (1 if k % 2 == 0 else -1)), Vector3(-1.0 + k * 0.5, 1.08, 0.16 * (1 if k % 2 == 0 else -1)), 0.08, 0.08, 7)
			b.set_col(Color.WHITE)
			b.ball(Vector3(-1.0 + k * 0.5, 1.1, 0.16 * (1 if k % 2 == 0 else -1)), Vector3(0.09, 0.06, 0.09), 6, 4)
	)


static func sonnenschirm() -> ArrayMesh:
	return _hol("sschirm", func(b: StilMesh) -> void:
		b.set_col(HOLZ[1])
		b.tube(Vector3.ZERO, Vector3(0, 3.3, 0), 0.06, 0.05, 6)
		for k in 8:
			var a0 := k * TAU / 8
			var a1 := (k + 1) * TAU / 8
			b.set_col(Color.WHITE if k % 2 == 0 else CREME, A if k % 2 == 0 else S)
			var e0 := Vector3(cos(a0) * 2.2, 2.6, sin(a0) * 2.2)
			var e1 := Vector3(cos(a1) * 2.2, 2.6, sin(a1) * 2.2)
			var t := Vector3(0, 3.4, 0)
			var nv := (e0 + e1 - t * 1.0).normalized() + Vector3.UP * 1.6
			nv = nv.normalized()
			b.tri(e0, e1, t, nv, nv, nv)
			b.quad(e0, e1, e1 - Vector3(0, 0.3, 0), e0 - Vector3(0, 0.3, 0), Vector3(e0.x + e1.x, 0, e0.z + e1.z).normalized())
	)


## Musikpavillon
static func pavillon() -> ArrayMesh:
	return _hol("pavillon", func(b: StilMesh) -> void:
		b.set_col(Color("b9b1a8"))
		b.lathe(Vector3.ZERO, [Vector2(4.2, -0.5), Vector2(4.2, 0.6), Vector2(0, 0.61)], 8)
		for k in 8:
			var a := k * TAU / 8
			var p := Vector3(cos(a) * 3.8, 0.6, sin(a) * 3.8)
			var q := Vector3(cos(a + TAU / 8) * 3.8, 0.6, sin(a + TAU / 8) * 3.8)
			b.set_col(CREME)
			b.tube(p, p + Vector3(0, 3.2, 0), 0.14, 0.12, 8)
			b.tube(p + Vector3(0, 3.2, 0), q + Vector3(0, 3.2, 0), 0.12, 0.12, 6)
			if k != 5:
				b.set_col(HOLZ[0])
				b.tube(p + Vector3(0, 0.9, 0), q + Vector3(0, 0.9, 0), 0.07, 0.07, 5)
				b.nur_fein = true
				for z in 5:
					var m := p.lerp(q, (z + 0.5) / 5.0)
					b.box(m + Vector3(0, 0.45, 0), Vector3(0.1, 0.9, 0.1))
				b.nur_fein = false
			b.set_col(BLUETE[k % 3], L)
			b.ball(p + Vector3(0, 3.0, 0), Vector3(0.34, 0.3, 0.34), 7, 5)
		b.set_col(Color("b8553c"))
		b.lathe(Vector3(0, 3.7, 0), [Vector2(4.7, 0), Vector2(3.0, 1.0), Vector2(1.4, 2.4), Vector2(0.4, 3.3), Vector2(0, 3.4)], 8)
		b.set_col(CREME)
		b.lathe(Vector3(0, 3.6, 0), [Vector2(0, 0), Vector2(4.7, 0), Vector2(4.75, 0.14)], 8)
		b.set_col(Color("ffcf5c"), LK)
		b.ball(Vector3(0, 7.3, 0), Vector3(0.24, 0.3, 0.24), 8, 6)
	)


## Dorfbewohner in Tracht. 0 Lederhose mit Hut, 1 Dirndl, 2 Musiker mit Tuba, 3 Musiker mit Trommel
static func tracht(v: int) -> ArrayMesh:
	return _hol("tracht%d" % v, func(b: StilMesh) -> void:
		var haut: Color = [Color("f2c09a"), Color("f0b896"), Color("d99a72"), Color("f2c09a")][v]
		var kurz := v != 1
		for sg: float in [-1.0, 1.0]:
			b.set_col(CREME)
			b.tube(Vector3(sg * 0.12, 0.08, 0), Vector3(sg * 0.12, 0.42, 0), 0.075, 0.085, 7)
			b.set_col(Color("4a2f24"))
			b.ball(Vector3(sg * 0.12, 0.05, -0.05), Vector3(0.1, 0.07, 0.17), 7, 5)
			if kurz:
				b.set_col(Color("7a4f32"))
				b.tube(Vector3(sg * 0.12, 0.4, 0), Vector3(sg * 0.12, 0.72, 0), 0.13, 0.14, 8)
		if v == 1:
			b.set_col(Color.WHITE, A)
			b.lathe(Vector3(0, 0.3, 0), [Vector2(0.42, 0), Vector2(0.36, 0.18), Vector2(0.18, 0.52), Vector2(0.24, 0.72), Vector2(0.2, 0.92), Vector2(0, 0.96)], 13)
			b.set_col(CREME)
			b.box(Vector3(0, 0.55, -0.32), Vector3(0.3, 0.46, 0.05), 0.02)
			b.ball(Vector3(0, 1.14, 0), Vector3(0.25, 0.14, 0.2), 9, 6)
		else:
			b.set_col(CREME)
			b.lathe(Vector3(0, 0.66, 0), [Vector2(0.2, 0), Vector2(0.27, 0.1), Vector2(0.26, 0.4), Vector2(0.17, 0.56), Vector2(0, 0.6)], 12)
			b.set_col(Color("3c7a4a") if v == 0 else Color("b5382f"))
			for sg: float in [-1.0, 1.0]:
				b.box(Vector3(sg * 0.13, 0.96, -0.02), Vector3(0.08, 0.56, 0.53), 0.02)
			b.box(Vector3(0, 1.0, -0.25), Vector3(0.24, 0.08, 0.06))
		b.set_col(haut)
		b.ball(Vector3(0, 1.47, 0), Vector3(0.24, 0.26, 0.23), 12, 9)
		if v == 1:
			b.set_col(Color("e8b24a"))
			b.ball(Vector3(0, 1.56, 0.05), Vector3(0.27, 0.23, 0.25), 11, 7)
			for sg: float in [-1.0, 1.0]:
				b.tube(Vector3(sg * 0.22, 1.45, 0), Vector3(sg * 0.27, 1.05, -0.05), 0.075, 0.04, 6)
		else:
			b.set_col(Color("6a4028"))
			b.ball(Vector3(0, 1.53, 0.06), Vector3(0.26, 0.2, 0.23), 10, 6)
			b.set_col(Color("3c6a45"))
			b.lathe(Vector3(0, 1.62, 0), [Vector2(0.4, 0.0), Vector2(0.27, 0.03), Vector2(0.22, 0.24), Vector2(0, 0.28)], 13)
			b.set_col(Color("ffffff"))
			b.tube(Vector3(0.22, 1.7, 0.05), Vector3(0.32, 2.1, 0.14), 0.04, 0.01, 5)
		b.set_col(Color("22202e"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(sg * 0.09, 1.48, -0.215), Vector3(0.03, 0.045, 0.02), 6, 4)
		if v < 2:
			for sg: float in [-1.0, 1.0]:
				var i0 := b.v.size()
				b.set_col(CREME)
				b.tube(Vector3(sg * 0.24, 1.12, 0), Vector3(sg * 0.44, 1.38, -0.05), 0.09, 0.075, 7)
				b.set_col(haut)
				b.tube(Vector3(sg * 0.44, 1.38, -0.05), Vector3(sg * 0.42, 1.78, -0.05), 0.065, 0.055, 7)
				b.ball(Vector3(sg * 0.42, 1.84, -0.05), Vector3(0.08, 0.09, 0.08), 7, 5)
				for i in range(i0, b.v.size()):
					b.uv[i] = Vector2(0, clampf((b.v[i].y - 1.1) / 0.7, 0.0, 1.0))
		else:
			b.set_col(CREME)
			for sg: float in [-1.0, 1.0]:
				b.tube(Vector3(sg * 0.25, 1.12, 0), Vector3(sg * 0.2, 0.92, -0.38), 0.085, 0.07, 7)
			if v == 2:
				b.set_col(Color("ffc93c"), LK)
				b.tube(Vector3(0.1, 0.75, -0.42), Vector3(0.1, 1.55, -0.4), 0.13, 0.15, 10)
				b.lathe(Vector3(0.16, 1.5, -0.38), [Vector2(0.13, 0), Vector2(0.2, 0.35), Vector2(0.46, 0.62), Vector2(0.4, 0.62), Vector2(0.1, 0.3)], 14)
				b.tube(Vector3(-0.12, 0.8, -0.42), Vector3(-0.12, 1.3, -0.4), 0.07, 0.07, 8)
				b.tube(Vector3(-0.12, 0.8, -0.42), Vector3(0.1, 0.75, -0.42), 0.09, 0.12, 8)
				b.tube(Vector3(-0.12, 1.3, -0.4), Vector3(0, 1.4, -0.22), 0.05, 0.03, 6)
			else:
				b.set_col(Color("d8402f"), LK)
				b.tube(Vector3(-0.25, 0.95, -0.55), Vector3(0.25, 0.95, -0.55), 0.38, 0.38, 16)
				b.set_col(CREME)
				b.tube(Vector3(-0.29, 0.95, -0.55), Vector3(0.29, 0.95, -0.55), 0.34, 0.34, 16)
	)


# ---------- Pflanzen ----------
static func tanne(v: int) -> ArrayMesh:
	return _hol("tanne%d" % v, func(b: StilMesh) -> void:
		var r := _rng(300 + v)
		var h: float = [9.5, 12.5, 7.0, 4.2][v]
		var br: float = [2.5, 2.9, 2.2, 1.6][v]
		var gr: Color = [Color("2f7d4f"), Color("276e4a"), Color("3f9455"), Color("56a85a")][v]
		b.set_col(Color("7a5138"))
		b.tube(Vector3(0, -0.8, 0), Vector3(0, h * 0.5, 0), h * 0.03, h * 0.018, 7, false)
		var st: int = [7, 8, 6, 5][v]
		# Ferne: drei schlichte Kegel
		for q in 3:
			var t := q / 3.0
			b.fern.m = b.m
			b.fern.set_col(gr.lightened(0.1 * t), L)
			b.fern._tube(Vector3(0, h * (0.1 + t * 0.62), 0), Vector3(0, h * (0.5 + t * 0.52), 0), br * (0.95 - t * 0.72), 0.0, 7, false)
		b.nur_fein = true
		for q in st:
			var t := float(q) / st
			var y0 := h * (0.1 + t * 0.78)
			var rr := br * pow(1.0 - t, 0.85) + 0.22
			var hh := h * 0.26 * (1.0 - t * 0.35)
			var zn := 9 if q < st - 2 else 7
			var dr := r.randf() * TAU
			var fa := gr.lightened(t * 0.16 + r.randf() * 0.05)
			for k in zn:
				var a := dr + k * TAU / zn
				var am := a + PI / zn
				var a2 := a + TAU / zn
				var rk := rr * r.randf_range(0.9, 1.08)
				var top := Vector3(0, y0 + hh, 0)
				var tip := Vector3(cos(am) * rk, y0 - rk * 0.2, sin(am) * rk)
				var e0 := Vector3(cos(a) * rr * 0.62, y0 + hh * 0.12, sin(a) * rr * 0.62)
				var e1 := Vector3(cos(a2) * rr * 0.62, y0 + hh * 0.12, sin(a2) * rr * 0.62)
				var n0 := (Vector3(cos(a), 0.75, sin(a))).normalized()
				var n1 := (Vector3(cos(a2), 0.75, sin(a2))).normalized()
				var nm := (Vector3(cos(am), 0.6, sin(am))).normalized()
				var s := 0.25 + t * 0.55
				b.set_col(fa, L)
				b.tri(top, e0, tip, nm, n0, nm, Vector2(0, s), Vector2(0, s), Vector2(1, s + 0.1))
				b.tri(top, tip, e1, nm, nm, n1, Vector2(0, s), Vector2(1, s + 0.1), Vector2(0, s))
				b.set_col(fa.darkened(0.38), L)
				b.tri(e0, e1, tip, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, Vector2(0, s), Vector2(0, s), Vector2(1, s + 0.1))
		b.nur_fein = false
	)


## 0 Apfelbaum, 1 Birke, 2 Linde, 3 blühender Kirschbaum
static func laubbaum(v: int) -> ArrayMesh:
	return _hol("lbaum%d" % v, func(b: StilMesh) -> void:
		var r := _rng(340 + v)
		var h: float = [2.2, 4.4, 3.2, 2.4][v]
		b.set_col(Color("7a5138") if v != 1 else Color("f2ede4"))
		b.tube(Vector3(0, -0.6, 0), Vector3(0.12, h, 0), 0.26 if v != 1 else 0.17, 0.15, 8, false)
		if v == 1:
			b.set_col(Color("3a3436"))
			for q in 6:
				b.box(Vector3(0.05, 0.5 + q * 0.65, -0.15 if q % 2 == 0 else 0.13), Vector3(0.2, 0.07, 0.05))
		else:
			for q in 3:
				var a := q * 2.1
				b.tube(Vector3(0.1, h * 0.75, 0), Vector3(cos(a) * 1.1, h + 0.9, sin(a) * 1.1), 0.12, 0.07, 6, false)
		var gr: Color = [Color("5fb143"), Color("8cc84b"), Color("4c9f40"), Color("ffc2dc")][v]
		var nz := FastNoiseLite.new()
		nz.seed = v + 3
		nz.frequency = 1.4
		var g: float = [1.45, 1.05, 1.9, 1.5][v]
		for k in 7:
			var a := k * 1.05
			var p := Vector3(cos(a) * g * 0.75, h + 0.9 + sin(k * 2.0) * 0.35, sin(a) * g * 0.75) if k > 0 else Vector3(0, h + g * 1.25, 0)
			if v == 1:
				p = Vector3(cos(a * 2.0) * 0.6, h - 1.2 + k * 0.72, sin(a * 2.0) * 0.6)
			b.set_col(gr.lightened(r.randf() * 0.16), L)
			b.ball(p, Vector3(g, g * 0.88, g), 11, 7, func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 1.5 + Vector3(k * 3, 0, 0)) * 0.35)
		if v == 0:
			for k in 24:
				var a := r.randf() * TAU
				var e := r.randf_range(-0.5, 1.2)
				b.set_col(Color("e8382f"), LK)
				b.ball(Vector3(cos(a) * cos(e) * 2.5, h + 1.3 + sin(e) * 1.8, sin(a) * cos(e) * 2.5), Vector3(0.14, 0.14, 0.14), 6, 5)
	)


static func felsen(v: int) -> ArrayMesh:
	return _hol("fels%d" % v, func(b: StilMesh) -> void:
		var r := _rng(140 + v)
		var nz := FastNoiseLite.new()
		nz.seed = v * 7 + 2
		nz.frequency = 0.9
		var kl := [[Vector3.ZERO, Vector3(1.3, 1.0, 1.1)], [Vector3(1.0, -0.2, 0.5), Vector3(0.8, 0.65, 0.75)], [Vector3(-0.8, -0.3, 0.6), Vector3(0.65, 0.5, 0.6)]]
		if v == 3:
			kl = [[Vector3(0, 1.4, 0), Vector3(0.9, 2.4, 0.85)], [Vector3(0.6, 0.3, 0.3), Vector3(0.8, 1.2, 0.8)], [Vector3(-0.6, 0.1, 0.2), Vector3(0.7, 0.8, 0.7)]]
		for q: Array in kl:
			var c0: Vector3 = q[0]
			b.set_col(Color("c3c5d2").lerp(Color("9a9bb0"), r.randf() * 0.7))
			b.ball(c0, q[1], 14, 10, func(d: Vector3) -> float:
				var k := 1.0 + nz.get_noise_3dv(d * 1.2 + c0 * 3.0) * 0.45
				var m := maxf(absf(d.x), maxf(absf(d.y), absf(d.z)))
				return k * lerpf(1.0, 0.72 / m, 0.42))
			b.set_col(Color("7db850"), L)       # Moos obenauf
			var sz: Vector3 = q[1]
			b.ball(c0 + Vector3(0, sz.y * 0.72, 0), Vector3(sz.x * 0.62, sz.y * 0.26, sz.z * 0.62), 9, 5)
	)


## Blumenbüschel der Almwiese: 0 Margeriten, 1 Mohn, 2 Enzian, 3 Butterblumen
static func blumen(v: int) -> ArrayMesh:
	return _hol("blumen%d" % v, func(b: StilMesh) -> void:
		var r := _rng(400 + v)
		var f: Color = [Color("ffffff"), Color("ff4a3a"), Color("5a6cf0"), Color("ffd23c")][v]
		for k in 15:
			var a := r.randf() * TAU
			var p := Vector3(cos(a), 0, sin(a)) * sqrt(r.randf()) * 1.15
			var h := r.randf_range(0.35, 0.7)
			var t := p + Vector3(r.randf_range(-0.1, 0.1), h, r.randf_range(-0.1, 0.1))
			var s := Vector3(cos(a + 1.5), 0, sin(a + 1.5)) * 0.03
			b.set_col(Color("5da63c"), L)
			b.tri(p - s, p + s, t, Vector3.UP, Vector3.UP, Vector3.UP, Vector2(0, 0), Vector2(0, 0), Vector2(0, 0.6))
			b.set_col(f.darkened(r.randf() * 0.1), L)
			for q in 5:
				var e := q * TAU / 5
				var d0 := Vector3(cos(e - 0.45), 0.25, sin(e - 0.45)) * 0.15
				var d1 := Vector3(cos(e + 0.45), 0.25, sin(e + 0.45)) * 0.15
				b.tri(t, t + d0, t + d1, Vector3.UP, Vector3.UP, Vector3.UP, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6))
			b.set_col(Color("ffc83c") if v != 3 else Color("e89a2a"), L)
			b.tri(t + Vector3(-0.05, 0.04, -0.03), t + Vector3(0.05, 0.04, -0.03), t + Vector3(0, 0.04, 0.05), Vector3.UP, Vector3.UP, Vector3.UP, Vector2(0, 0.6), Vector2(0, 0.6), Vector2(0, 0.6))
		_halme(b, r, 12, 1.1, 0.42)
	)


static func _halme(b: StilMesh, r: RandomNumberGenerator, nn: int, rad: float, h: float) -> void:
	for k in nn:
		var a := r.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * sqrt(r.randf()) * rad
		var s := Vector3(cos(a * 3.0), 0, sin(a * 3.0)) * 0.06
		var hh := h * r.randf_range(0.7, 1.3)
		b.set_col(Color("6fbf3f").lerp(Color("a6d653"), r.randf()), L)
		b.tri(p - s, p + s, p + Vector3(r.randf_range(-0.15, 0.15), hh, r.randf_range(-0.15, 0.15)), Vector3.UP, Vector3.UP, Vector3.UP, Vector2(0, 0), Vector2(0, 0), Vector2(0, 0.7))


static func gras(v: int) -> ArrayMesh:
	return _hol("gras%d" % v, func(b: StilMesh) -> void:
		_halme(b, _rng(420 + v), 26, 1.0, 0.5 + v * 0.18))


# ---------- Alm ----------
## Zaunfeld, 1 m lang entlang x (wird auf Feldlänge gestreckt)
static func zaun() -> ArrayMesh:
	return _hol("zaun", func(b: StilMesh) -> void:
		b.set_col(Color("b98352"))
		b.box(Vector3(0, 0.42, 0), Vector3(1.0, 0.17, 0.09), 0.0, true)
		b.box(Vector3(0, 0.88, 0), Vector3(1.0, 0.17, 0.09), 0.0, true)
	)


static func pfosten() -> ArrayMesh:
	return _hol("pfosten", func(b: StilMesh) -> void:
		b.set_col(Color("9a6640"))
		b.tube(Vector3(0, -0.6, 0), Vector3(0, 1.15, 0), 0.13, 0.12, 8, false)
		b.set_col(Color("fff6e4"))
		b.lathe(Vector3(0, 1.13, 0), [Vector2(0.15, 0), Vector2(0.15, 0.1), Vector2(0, 0.2)], 8)
	)


## Almhütte aus Blockbohlen: 0 Hütte, 1 Stall mit offenem Tor. Front bei z=0
static func alm(v: int) -> Dictionary:
	var w: float = [8.0, 10.5][v]
	var d: float = [7.0, 8.0][v]
	var h: float = [2.9, 3.7][v]
	var m := _hol("alm%d" % v, func(b: StilMesh) -> void:
		var r := _rng(500 + v)
		var ho: Color = [Color("8a5230"), Color("a34a35")][v]
		b.set_col(Color("a8a19c"))
		b.box(Vector3(0, -2.2, d * 0.5), Vector3(w + 0.5, 5.4, d + 0.5), 0.1)
		b.set_col(ho.darkened(0.12))
		b.box(Vector3(0, h * 0.5, d * 0.5), Vector3(w, h, d))
		b.nur_fein = true
		var nb := int(h / 0.34)
		for k in nb:
			var y := 0.55 + k * 0.34
			if y > h:
				break
			b.set_col(ho.lightened(r.randf() * 0.14))
			b.tube(Vector3(-w * 0.5 - 0.3, y, 0), Vector3(w * 0.5 + 0.3, y, 0), 0.17, 0.17, 7)
			for sx: float in [-1.0, 1.0]:
				b.tube(Vector3(sx * w * 0.5, y + 0.12, -0.3), Vector3(sx * w * 0.5, y + 0.12, d + 0.3), 0.17, 0.17, 7)
		b.nur_fein = false
		var alt := b.m
		b.m = Transform3D(Basis.IDENTITY, Vector3(0, 0.3, -0.18))
		if v == 0:
			StilHaus.tuer(b, 0, 1.2, 2.0)
			for sx: float in [-2.4, 2.4]:
				StilHaus.fenster(b, sx, 0.8, 0.95, 1.0, r, 1, true)
		else:
			b.set_col(Color("3c2a26"))
			b.poly([Vector2(-1.7, 0), Vector2(1.7, 0), Vector2(1.7, 2.9), Vector2(-1.7, 2.9)], -0.02, -1.0)
			b.set_col(Color("fff6e4"))
			for sx: float in [-1.0, 1.0]:
				balken(b, Vector2(sx * 1.75, 0), Vector2(sx * 1.75, 3.0), 0.2, -0.06)
				b.set_col(ho.lightened(0.1))
				b.box(Vector3(sx * 2.75, 1.45, -0.1), Vector3(1.8, 2.8, 0.12), 0.03)
				b.set_col(Color("fff6e4"))
				balken(b, Vector2(sx * 1.95, 0.15), Vector2(sx * 3.55, 2.75), 0.16, -0.18, 0.06)
				balken(b, Vector2(sx * 1.95, 2.75), Vector2(sx * 3.55, 0.15), 0.16, -0.18, 0.06)
			balken(b, Vector2(-1.85, 3.0), Vector2(1.85, 3.0), 0.2, -0.06)
			b.set_col(Color("f0c75a"))
			b.ball(Vector3(-0.7, 0.3, 0.1), Vector3(0.9, 0.7, 0.5), 9, 5)
		b.m = alt
		var gi := w * 0.36
		b.set_col(ho)
		for z: float in [-0.02, d]:
			var nz := Vector3(0, 0, -1 if z < 1.0 else 1)
			b.tri(Vector3(-w * 0.5, h, z), Vector3(w * 0.5, h, z), Vector3(0, h + gi, z), nz, nz, nz)
		giebeldach(b, w, h, -1.2, d + 0.6, gi, 0.6, Color("8f8078"), r, Color("fff6e4"), true)
		for q in 8:
			b.set_col(Color("b9b7be"))
			b.ball(Vector3((1 if q % 2 == 0 else -1) * w * 0.3, h + gi * 0.4 + 0.4, q * d / 8.0), Vector3(0.28, 0.18, 0.26), 6, 4)
		if v == 0:
			StilHaus.kamin(b, w * 0.24, h + gi * 0.5, d * 0.6)
		# Holzstapel an der Seite
		for q in 4:
			for k in 7:
				b.set_col(Color("d9a86c").darkened(r.randf() * 0.15))
				b.tube(Vector3(w * 0.5 + 0.35, 0.5 + q * 0.3, 1.0 + k * 0.32), Vector3(w * 0.5 + 1.2, 0.5 + q * 0.3, 1.0 + k * 0.32), 0.15, 0.15, 6)
	)
	return {"mesh": m, "w": w, "d": d, "h": h + w * 0.3}


## 0 Rundballen, 1 Heuhaufen am Gestell, 2 Milchkannen, 3 Brunnentrog, 4 Wegweiser, 5 Strohquader
static func almkram(v: int) -> ArrayMesh:
	return _hol("almkram%d" % v, func(b: StilMesh) -> void:
		var r := _rng(520 + v)
		match v:
			0:
				b.set_col(Color("ecc65c"))
				b.tube(Vector3(-0.7, 0.8, 0), Vector3(0.7, 0.8, 0), 0.82, 0.82, 18)
				for sx: float in [-1.0, 1.0]:
					for q in 3:
						b.set_col(Color("c99a3a") if q % 2 == 0 else Color("f2d276"))
						b.tube(Vector3(sx * 0.7, 0.8, 0), Vector3(sx * (0.71 + q * 0.01), 0.8, 0), 0.68 - q * 0.22, 0.68 - q * 0.22, 16)
			1:
				b.set_col(Color("8a5a38"))
				b.tube(Vector3(0, -0.3, 0), Vector3(0, 3.0, 0), 0.08, 0.06, 6)
				var nz := FastNoiseLite.new()
				nz.frequency = 2.0
				for q in 4:
					b.set_col(Color("e6c257").lerp(Color("cfa344"), r.randf()))
					b.ball(Vector3(0, 0.55 + q * 0.6, 0), Vector3(1.15 - q * 0.22, 0.65, 1.15 - q * 0.22), 12, 7, func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 3.0) * 0.25)
			2:
				for k in 3:
					b.set_col(Color("cfd6de"), LK)
					b.lathe(Vector3(k * 0.6, 0, (k % 2) * 0.3), [Vector2(0.24, 0), Vector2(0.25, 0.55), Vector2(0.13, 0.75), Vector2(0.17, 0.9), Vector2(0, 0.95)], 12)
			3:
				b.set_col(Color("9a6640"))
				b.box(Vector3(0, 0.4, 0), Vector3(3.2, 0.75, 0.95), 0.1)
				b.set_col(Color("49c3e0"), LK)
				b.quad(Vector3(-1.45, 0.79, -0.35), Vector3(1.45, 0.79, -0.35), Vector3(1.45, 0.79, 0.35), Vector3(-1.45, 0.79, 0.35), Vector3.UP)
				b.set_col(Color("7a4f32"))
				b.box(Vector3(-1.7, 0.9, 0), Vector3(0.3, 2.1, 0.3), 0.05)
				b.tube(Vector3(-1.6, 1.5, 0), Vector3(-1.0, 1.4, 0), 0.06, 0.05, 6)
				b.set_col(Color("c9f3ff"), LK)
				b.tube(Vector3(-1.0, 1.38, 0), Vector3(-0.9, 0.8, 0), 0.05, 0.07, 5)
			4:
				b.set_col(Color("8a5a38"))
				b.tube(Vector3(0, -0.4, 0), Vector3(0, 3.1, 0), 0.1, 0.08, 7)
				for q in 3:
					var sg := 1.0 if q % 2 == 0 else -1.0
					b.set_col(Color("ffd34a"))
					b.box(Vector3(sg * 0.65, 2.7 - q * 0.45, 0), Vector3(1.4, 0.32, 0.08), 0.03, true)
					b.set_col(Color("3a3040"))
					var alt := b.m
					StilHaus.schrift(b, ["ALM", "SEE", "GIPFEL"][q], Vector3(sg * 0.65, 2.7 - q * 0.45, -0.06), 0.2)
					b.m = alt
			5:
				for k in 5:
					b.set_col(Color("ecc65c").darkened(r.randf() * 0.12))
					b.box(Vector3([-0.6, 0.6, 0.0, -0.55, 0.62][k], [0.3, 0.3, 0.9, 0.3, 0.3][k], [0, 0, 0.3, 0.75, 0.72][k]), Vector3(1.15, 0.6, 0.7), 0.06)
	)


# ---------- Bergbahn ----------
## Viadukt-Feld, 12 m entlang x, Fahrbahnhöhe y = 0, Pfeiler bis -20
static func viadukt() -> ArrayMesh:
	return _hol("viadukt", func(b: StilMesh) -> void:
		var r := _rng(33)
		var st := Color("cfc6ba")
		b.set_col(st)
		b.box(Vector3(0, -0.75, 0), Vector3(12.02, 0.9, 5.0))
		b.set_col(st.lightened(0.12))
		for sz: float in [-1.0, 1.0]:
			b.box(Vector3(0, -0.05, sz * 2.45), Vector3(12.02, 0.8, 0.35), 0.05, true)
		# Bogen: Scheibe mit runder Öffnung
		var seg := 14
		for sz: float in [-1.0, 1.0]:
			for k in seg:
				var a0 := PI * k / seg
				var a1 := PI * (k + 1) / seg
				var p0 := Vector2(cos(a0) * 4.9, -6.1 + sin(a0) * 4.5)
				var p1 := Vector2(cos(a1) * 4.9, -6.1 + sin(a1) * 4.5)
				b.set_col(st.darkened(0.04))
				b.quad(Vector3(p0.x, p0.y, sz * 2.2), Vector3(p1.x, p1.y, sz * 2.2), Vector3(p1.x, -1.1, sz * 2.2), Vector3(p0.x, -1.1, sz * 2.2), Vector3(0, 0, sz))
				if sz > 0.0:
					b.set_col(st.darkened(0.18))
					b.quad(Vector3(p0.x, p0.y, -2.2), Vector3(p1.x, p1.y, -2.2), Vector3(p1.x, p1.y, 2.2), Vector3(p0.x, p0.y, 2.2), Vector3(-cos((a0 + a1) * 0.5), -sin((a0 + a1) * 0.5), 0))
				# Keilsteine
				b.nur_fein = true
				b.set_col(Color("e4dccf") if k % 2 == 0 else Color("b8aea3"))
				var alt := b.m
				var am := (a0 + a1) * 0.5
				b.m = alt * Transform3D(Basis(Vector3(0, 0, 1), am + PI * 0.5), Vector3(cos(am) * 5.2, -6.1 + sin(am) * 4.8, sz * 2.22))
				b.box(Vector3.ZERO, Vector3(1.0, 0.62, 0.18), 0.04, true)
				b.m = alt
				b.nur_fein = false
		b.set_col(st)
		for sx: float in [-1.0, 1.0]:
			b.box(Vector3(sx * 5.45, -13.0, 0), Vector3(1.1, 14.0, 4.4))
			b.set_col(st.darkened(0.1))
			b.box(Vector3(sx * 5.6, -6.2, 0), Vector3(0.9, 0.5, 5.0), 0.05, true)
			b.set_col(st)
		b.nur_fein = true
		for k in 46:
			b.set_col(Color("ddd5c9").lerp(Color("a89f96"), r.randf()))
			var sx := -1.0 if k % 2 == 0 else 1.0
			b.box(Vector3(sx * r.randf_range(5.1, 5.75), -7.0 - r.randf() * 11.0, (2.2 if r.randf() < 0.5 else -2.2)), Vector3(0.6, 0.35, 0.1), 0.03, true)
		b.nur_fein = false
	)


## Gleis, 6 m entlang x, Schienenoberkante ca. y = 0.12
static func gleis() -> ArrayMesh:
	return _hol("gleis", func(b: StilMesh) -> void:
		b.set_col(Color("a59c98"))
		b.box(Vector3(0, -0.28, 0), Vector3(6.02, 0.3, 3.4), 0.0)
		b.set_col(Color("7a5138"))
		for k in 8:
			b.box(Vector3(-2.6 + k * 0.75, -0.08, 0), Vector3(0.3, 0.14, 2.6), 0.02)
		b.set_col(Color("8b93a6"), LK)
		for sz: float in [-0.78, 0.78]:
			b.box(Vector3(0, 0.05, sz), Vector3(6.02, 0.14, 0.1))
	)


static func _raeder(b: StilMesh, xs: Array, rr: float) -> void:
	for x: float in xs:
		for sz: float in [-1.0, 1.0]:
			b.set_col(Color("d8402f"), LK)
			b.tube(Vector3(x, rr + 0.1, sz * 0.92), Vector3(x, rr + 0.1, sz * 1.1), rr, rr, 14)
			b.set_col(Color("ffcf5c"), LK)
			b.tube(Vector3(x, rr + 0.1, sz * 1.08), Vector3(x, rr + 0.1, sz * 1.16), rr * 0.35, rr * 0.35, 8)


## Dampflok, 11 m, Mitte 0, vorwärts +X
static func lok() -> ArrayMesh:
	return _hol("lok", func(b: StilMesh) -> void:
		var gr := Color("1f6f4a")
		_raeder(b, [-2.6, -1.1, 0.4, 1.9], 0.72)
		_raeder(b, [3.6, -4.4], 0.45)
		b.set_col(Color("2c2f3c"))
		b.box(Vector3(0, 1.35, 0), Vector3(10.6, 0.5, 2.0), 0.08, true)
		b.set_col(gr, LK)
		b.tube(Vector3(-1.4, 2.75, 0), Vector3(4.3, 2.75, 0), 1.1, 1.1, 20)
		b.set_col(Color("ffcf5c"), LK)
		for x: float in [-0.6, 1.2, 3.0]:
			b.tube(Vector3(x, 2.75, 0), Vector3(x + 0.14, 2.75, 0), 1.14, 1.14, 20, false)
		b.set_col(Color("2c2f3c"), LK)
		b.tube(Vector3(4.3, 2.75, 0), Vector3(4.6, 2.75, 0), 1.0, 0.85, 18)
		b.lathe(Vector3(3.5, 3.7, 0), [Vector2(0.34, 0), Vector2(0.3, 1.0), Vector2(0.52, 1.35), Vector2(0.52, 1.5), Vector2(0.3, 1.5)], 14)
		b.set_col(Color("ffcf5c"), LK)
		b.lathe(Vector3(1.9, 3.75, 0), [Vector2(0.42, 0), Vector2(0.42, 0.35), Vector2(0.2, 0.65), Vector2(0, 0.7)], 12)
		b.lathe(Vector3(0.3, 3.75, 0), [Vector2(0.3, 0), Vector2(0.3, 0.3), Vector2(0, 0.55)], 12)
		b.set_col(Color("fff3c4"), N, 2.4)
		b.ball(Vector3(4.75, 3.5, 0), Vector3(0.2, 0.28, 0.28), 10, 7)
		# Führerhaus + Tender
		b.set_col(gr, LK)
		b.box(Vector3(-2.5, 3.0, 0), Vector3(2.4, 2.9, 2.7), 0.12)
		b.box(Vector3(-4.6, 2.3, 0), Vector3(1.7, 1.5, 2.5), 0.1)
		b.set_col(Color("3a3440"))
		b.ball(Vector3(-4.6, 3.05, 0), Vector3(0.75, 0.4, 1.0), 9, 5)
		b.set_col(Color("d8402f"), LK)
		b.box(Vector3(-2.5, 4.55, 0), Vector3(2.9, 0.24, 3.1), 0.1, true)
		for sz: float in [-1.0, 1.0]:
			b.set_col(Color.WHITE, G, 0.5)
			b.quad(Vector3(-3.2, 3.2, sz * 1.37), Vector3(-1.8, 3.2, sz * 1.37), Vector3(-1.8, 4.1, sz * 1.37), Vector3(-3.2, 4.1, sz * 1.37), Vector3(0, 0, sz))
			b.set_col(Color("e4e8ee"), LK)
			b.box(Vector3(-0.3, 0.8, sz * 1.22), Vector3(4.6, 0.16, 0.1), 0.0, true)
			b.set_col(Color("d8402f"), LK)
			b.box(Vector3(4.2, 1.0, sz * 0.95), Vector3(1.3, 0.7, 0.55), 0.1)
			b.tube(Vector3(5.3, 1.35, sz * 0.7), Vector3(5.65, 1.35, sz * 0.7), 0.22, 0.26, 10)
		b.set_col(Color("d8402f"))
		for k in 7:
			b.tube(Vector3(5.2, 1.1, 0), Vector3(5.9, 0.3, (k - 3) * 0.34), 0.05, 0.05, 5)
	)


## Personenwagen, 11 m
static func wagen() -> ArrayMesh:
	return _hol("wagen", func(b: StilMesh) -> void:
		_raeder(b, [-4.0, -2.9, 2.9, 4.0], 0.45)
		b.set_col(Color("2c2f3c"))
		b.box(Vector3(0, 1.1, 0), Vector3(11.2, 0.35, 2.2), 0.05, true)
		b.set_col(Color("d8402f"), LK)
		b.box(Vector3(0, 1.95, 0), Vector3(10.6, 1.5, 2.8), 0.14, true)
		b.set_col(Color("fff1d6"), LK)
		b.box(Vector3(0, 3.2, 0), Vector3(10.6, 1.2, 2.8), 0.1, true)
		b.set_col(Color("ffcf5c"), LK)
		for sz: float in [-1.0, 1.0]:
			b.box(Vector3(0, 2.62, sz * 1.41), Vector3(10.5, 0.1, 0.04))
			for k in 7:
				var x := -4.35 + k * 1.45
				b.set_col(Color.WHITE, G, k * 0.13)
				b.quad(Vector3(x - 0.55, 2.75, sz * 1.43), Vector3(x + 0.55, 2.75, sz * 1.43), Vector3(x + 0.55, 3.62, sz * 1.43), Vector3(x - 0.55, 3.62, sz * 1.43), Vector3(0, 0, sz))
				b.set_col(Color("ffcf5c"), LK)
		b.set_col(Color("5b5f70"))
		b.m = Transform3D(Basis.from_scale(Vector3(1, 0.45, 1)), Vector3(0, 3.8, 0))
		b.tube(Vector3(-5.5, 0, 0), Vector3(5.5, 0, 0), 1.52, 1.52, 16)
		b.m = Transform3D.IDENTITY
	)


## Tunnelportal, Öffnung 5,4 m breit, Front bei z = 0 (zeigt nach -z), Boden y = 0
static func portal() -> ArrayMesh:
	return _hol("portal", func(b: StilMesh) -> void:
		var st := Color("bdb4aa")
		var seg := 12
		b.set_col(Color("1d1a24"))
		b.poly(StilMesh.bogen(0, -0.4, 5.4, 3.6, 12), 1.2, -1.0)
		for k in seg:
			var a0 := PI * k / seg
			var a1 := PI * (k + 1) / seg
			var am := (a0 + a1) * 0.5
			b.set_col(Color("e0d8cc") if k % 2 == 0 else Color("a39a92"))
			b.m = Transform3D(Basis(Vector3(0, 0, 1), am + PI * 0.5), Vector3(cos(am) * 3.1, 3.2 + sin(am) * 3.1, -0.15))
			b.box(Vector3.ZERO, Vector3(0.86, 0.85, 0.9), 0.07, true)
		b.m = Transform3D.IDENTITY
		for sx: float in [-1.0, 1.0]:
			for q in 5:
				b.set_col(Color("e0d8cc") if q % 2 == 0 else Color("a39a92"))
				b.box(Vector3(sx * 3.1, -0.1 + q * 0.72, -0.15), Vector3(0.9, 0.68, 0.9), 0.07)
			b.set_col(st)
			b.box(Vector3(sx * 6.0, 2.6, 0.8), Vector3(5.2, 9.0, 1.4), 0.1)
			b.quad(Vector3(sx * 3.4, 3, 0.12), Vector3(sx * 3.4, 7.1, 0.12), Vector3(0, 7.1, 0.12), Vector3(sx * 2.4, 5.6, 0.12), Vector3(0, 0, -1))
			b.quad(Vector3(sx * 2.4, 5.6, 0.12), Vector3(0, 7.1, 0.12), Vector3(0, 6.2, 0.12), Vector3(sx * 1.2, 6.1, 0.12), Vector3(0, 0, -1))
		b.set_col(Color("e0d8cc"))
		b.box(Vector3(0, 7.3, 0.6), Vector3(17.6, 0.6, 2.0), 0.12, true)
		for k in 9:
			b.set_col(Color("5fae4a"), L)
			b.ball(Vector3(-7.5 + k * 1.9, 7.7, 0.6), Vector3(1.0, 0.6, 0.8), 8, 5)
	)


# ---------- Seilbahn ----------
static func gondel() -> ArrayMesh:
	return _hol("gondel", func(b: StilMesh) -> void:
		b.set_col(Color("3a3f55"))
		b.tube(Vector3(0, 0.1, 0), Vector3(0, -1.6, 0), 0.07, 0.07, 6)
		b.box(Vector3(0, 0.05, 0), Vector3(0.9, 0.3, 0.3), 0.06, true)
		b.set_col(Color.WHITE, A)
		b.box(Vector3(0, -3.35, 0), Vector3(2.3, 1.1, 2.0), 0.3, true)
		b.box(Vector3(0, -1.75, 0), Vector3(2.3, 0.4, 2.0), 0.16, true)
		b.set_col(Color("bfe9ff"), LK)
		b.box(Vector3(0, -2.4, 0), Vector3(2.1, 1.0, 1.8), 0.1)
		b.set_col(CREME)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				b.box(Vector3(sx * 1.05, -2.4, sz * 0.9), Vector3(0.12, 1.1, 0.12))
		for q in 2:
			b.set_col([Color("e8553f"), Color("2f7fd0")][q])
			b.ball(Vector3(-0.4 + q * 0.8, -2.65, 0), Vector3(0.22, 0.4, 0.2), 7, 5)
			b.set_col(Color("f2c09a"))
			b.ball(Vector3(-0.4 + q * 0.8, -2.2, 0), Vector3(0.18, 0.2, 0.18), 7, 5)
	)


## Stütze: Höhe 1 = 1 m wird über Skalierung nicht gestreckt; h fest
static func stuetze(h: float) -> ArrayMesh:
	return _hol("stuetze%d" % int(h), func(b: StilMesh) -> void:
		b.set_col(Color("e9edf2"))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				b.tube(Vector3(sx * 1.7, -3, sz * 1.7), Vector3(sx * 0.4, h - 0.5, sz * 0.4), 0.16, 0.1, 6, false)
		var nq := int(h / 3.2)
		for q in nq:
			var t0 := float(q) / nq
			var t1 := float(q + 1) / nq
			for k in 4:
				var a := Vector2([-1, 1, 1, -1][k], [-1, -1, 1, 1][k])
				var c := Vector2([1, 1, -1, -1][k], [-1, 1, 1, -1][k])
				var w0 := lerpf(1.6, 0.4, t0)
				var w1 := lerpf(1.6, 0.4, t1)
				b.set_col(Color("d8402f") if q % 2 == 0 else Color("e9edf2"))
				b.tube(Vector3(a.x * w0, h * t0, a.y * w0), Vector3(c.x * w1, h * t1, c.y * w1), 0.065, 0.065, 4, false)
		b.set_col(Color("3a3f55"))
		b.box(Vector3(0, h - 0.4, 0), Vector3(0.6, 0.4, 7.0), 0.08, true)
		for sz: float in [-3.0, 3.0]:
			b.box(Vector3(0, h - 0.12, sz), Vector3(2.4, 0.24, 0.3), 0.05, true)
	)


## Seilbahnstation, Seil verlässt sie Richtung +x in Höhe 7
static func station() -> ArrayMesh:
	return _hol("station", func(b: StilMesh) -> void:
		var r := _rng(71)
		b.set_col(Color("a8a19c"))
		b.box(Vector3(-4, 0, 0), Vector3(14, 7, 12), 0.15)
		b.set_col(HOLZ[0])
		b.box(Vector3(-5, 5.0, 0), Vector3(12, 3.4, 11.4), 0.1)
		for sz: float in [-1.0, 1.0]:
			for k in 4:
				b.set_col(Color.WHITE, G, 0.2 * k)
				b.quad(Vector3(-9.8 + k * 2.6, 4.2, sz * 5.74), Vector3(-7.8 + k * 2.6, 4.2, sz * 5.74), Vector3(-7.8 + k * 2.6, 6.0, sz * 5.74), Vector3(-9.8 + k * 2.6, 6.0, sz * 5.74), Vector3(0, 0, sz))
			b.set_col(CREME)
			b.tube(Vector3(2.6, 3.4, sz * 5.4), Vector3(2.6, 9.6, sz * 5.4), 0.2, 0.2, 8)
		b.m = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)
		giebeldach(b, 12.4, 9.4, -4.6, 11.6, 4.2, 0.8, Color("b8553c"), r, CREME)
		b.m = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(3.2, 0, 0))
		b.set_col(Color("24476e"))
		b.box(Vector3(0, 10.1, -1.1), Vector3(8.4, 1.3, 0.2), 0.08, true)
		b.set_col(Color("fff1c9"), N, 1.4)
		StilHaus.schrift(b, "GIPFELBAHN", Vector3(0, 10.1, -1.25), 0.85)
		b.m = Transform3D.IDENTITY
		b.set_col(Color("d8402f"), LK)
		b.tube(Vector3(-1, 7.6, 0), Vector3(-1, 7.9, 0), 3.1, 3.1, 26)
	)


# ---------- Wassermühle, Kleinteile ----------
static func wasserrad() -> ArrayMesh:
	return _hol("rad", func(b: StilMesh) -> void:
		b.set_col(HOLZ[1])
		b.tube(Vector3(0, 0, -1.0), Vector3(0, 0, 1.0), 0.28, 0.28, 10)
		for sz: float in [-0.7, 0.7]:
			for k in 16:
				var a0 := k * TAU / 16
				var a1 := (k + 1) * TAU / 16
				b.set_col(HOLZ[1].lightened(0.06 * (k % 2)))
				b.tube(Vector3(cos(a0) * 3.2, sin(a0) * 3.2, sz), Vector3(cos(a1) * 3.2, sin(a1) * 3.2, sz), 0.14, 0.14, 6, false)
				if k % 2 == 0:
					b.tube(Vector3(0, 0, sz), Vector3(cos(a0) * 3.2, sin(a0) * 3.2, sz), 0.1, 0.1, 5, false)
		for k in 16:
			var a := k * TAU / 16
			b.set_col(HOLZ[2])
			b.m = Transform3D(Basis(Vector3(0, 0, 1), a), Vector3.ZERO)
			b.box(Vector3(3.2, 0, 0), Vector3(0.75, 0.1, 1.5), 0.0, true)
		b.m = Transform3D.IDENTITY
	)


static func gleitschirm() -> ArrayMesh:
	return _hol("gleitschirm", func(b: StilMesh) -> void:
		var nn := 14
		for k in nn:
			var a0 := lerpf(-1.05, 1.05, float(k) / nn)
			var a1 := lerpf(-1.05, 1.05, float(k + 1) / nn)
			b.set_col(Color.WHITE if k % 2 == 0 else CREME, A if k % 2 == 0 else 0.0)
			var p := func(a: float, x: float) -> Vector3: return Vector3(x * cos(a * 0.9), cos(a) * 6.0 - x * x * 0.12, sin(a) * 6.0)
			for q in 3:
				var x0 := -1.3 + q * 0.87
				var x1 := x0 + 0.87
				b.quad(p.call(a0, x0), p.call(a1, x0), p.call(a1, x1), p.call(a0, x1), Vector3(0, cos(a0), sin(a0)))
			if k % 2 == 0:
				b.set_col(Color("5a4a5e"))
				b.tube(p.call(a0, 0.0), Vector3(0, 0.6, signf(a0) * 0.25), 0.015, 0.015, 3, false)
		b.set_col(Color("e8553f"))
		b.ball(Vector3(0, 0.2, 0), Vector3(0.45, 0.45, 0.3), 8, 6)
		b.set_col(Color("2f5a9c"))
		b.tube(Vector3(0.2, 0, 0.12), Vector3(1.0, -0.15, 0.12), 0.12, 0.09, 6)
		b.tube(Vector3(0.2, 0, -0.12), Vector3(1.0, -0.15, -0.12), 0.12, 0.09, 6)
		b.set_col(Color("ffd34a"), LK)
		b.ball(Vector3(0.05, 0.82, 0), Vector3(0.24, 0.26, 0.24), 9, 7)
	)


## Rauch aus dem Kamin / Gischt: ein paar weiche Kugeln
static func wolke() -> ArrayMesh:
	return _hol("wolke", func(b: StilMesh) -> void:
		b.set_col(Color("ffffff"))
		for q: Array in [[Vector3.ZERO, 1.0], [Vector3(0.8, 0.15, 0.2), 0.7], [Vector3(-0.75, 0.05, -0.2), 0.75], [Vector3(0.1, 0.55, 0.1), 0.7]]:
			b.ball(q[0], Vector3.ONE * float(q[1]), 10, 7)
	)


# ---------- Tiere (Bewegung: leben.gdshader, Teile über UV.x) ----------
## baut Formen und markiert sie als Teil nr (Kopf 1, Beine 2/3, Schwanz 4), nah und fern
static func _teil(b: StilMesh, nr: int, f: Callable) -> void:
	var i0 := b.v.size()
	var j0 := b.fern.v.size()
	f.call()
	for i in range(i0, b.v.size()):
		b.uv[i].x = nr
	for j in range(j0, b.fern.v.size()):
		b.fern.uv[j].x = nr


static func _beine(b: StilMesh, xs: Array, z: float, h: float, r0: float, c: Color, huf: Color) -> void:
	var k := 0
	for x: float in xs:
		for sg: float in [-1.0, 1.0]:
			_teil(b, 2 + (k % 2), func() -> void:
				b.set_col(c)
				b.tube(Vector3(x, h, sg * z), Vector3(x, 0.12, sg * z), r0, r0 * 0.7, 7, false)
				b.set_col(huf)
				b.tube(Vector3(x + 0.02, 0.14, sg * z), Vector3(x + 0.02, 0.0, sg * z), r0 * 0.78, r0 * 0.9, 7))
			k += 1
		k += 1


static func _augen(b: StilMesh, x: float, y: float, z: float, g: float) -> void:
	for sg: float in [-1.0, 1.0]:
		b.set_col(Color("ffffff"))
		b.ball(Vector3(x, y, sg * z), Vector3(g, g * 1.25, g), 7, 5)
		b.set_col(Color("1c1a26"))
		b.ball(Vector3(x + g * 0.55, y, sg * (z + g * 0.45)), Vector3(g * 0.6, g * 0.85, g * 0.6), 6, 4)


const KUH_WERTE := {"kopf": Vector3(0.95, 1.4, 0), "kopf_tief": 1.05, "huefte": 0.85}
## 0 braun-weiß, 1 grau (Braunvieh), 2 schwarz-weiß mit Blumenkranz
static func kuh(v: int) -> ArrayMesh:
	return _hol("kuh%d" % v, func(b: StilMesh) -> void:
		var fe: Color = [Color("b5673a"), Color("a08c80"), Color("35323c")][v]
		var we := Color("fff8ee")
		b.set_col(we if v != 1 else fe)
		b.ball(Vector3(0, 1.25, 0), Vector3(1.12, 0.56, 0.5), 16, 11)
		b.ball(Vector3(0.62, 1.32, 0), Vector3(0.55, 0.52, 0.45), 12, 8)
		b.set_col(fe if v != 1 else fe.lightened(0.2))
		b.ball(Vector3(-0.45, 1.34, 0), Vector3(0.6, 0.53, 0.52), 12, 9)
		b.ball(Vector3(0.62, 1.42, 0.06), Vector3(0.42, 0.47, 0.44), 10, 8)
		b.set_col(Color("ffb3ac"))
		b.ball(Vector3(-0.55, 0.78, 0), Vector3(0.3, 0.2, 0.24), 9, 6)
		_beine(b, [0.68, -0.72], 0.27, 1.0, 0.15, we if v != 1 else fe, Color("4a3a38"))
		_teil(b, 4, func() -> void:
			b.set_col(fe)
			b.tube(Vector3(-1.08, 1.45, 0), Vector3(-1.24, 0.75, 0), 0.05, 0.035, 5)
			b.ball(Vector3(-1.25, 0.65, 0), Vector3(0.09, 0.17, 0.09), 6, 5))
		_teil(b, 1, func() -> void:
			b.set_col(fe)
			b.tube(Vector3(0.85, 1.4, 0), Vector3(1.3, 1.72, 0), 0.33, 0.25, 10)
			b.ball(Vector3(1.42, 1.76, 0), Vector3(0.36, 0.31, 0.28), 12, 8)
			b.set_col(we)
			b.ball(Vector3(1.52, 1.82, 0), Vector3(0.28, 0.27, 0.13), 9, 7)
			b.set_col(Color("ffc4b8") if v != 1 else Color("fff1e2"))
			b.ball(Vector3(1.74, 1.62, 0), Vector3(0.23, 0.2, 0.25), 10, 7)
			b.set_col(Color("8a4a4a"))
			for sg: float in [-1.0, 1.0]:
				b.ball(Vector3(1.93, 1.66, sg * 0.1), Vector3(0.04, 0.05, 0.04), 5, 4)
			_augen(b, 1.6, 1.88, 0.2, 0.075)
			for sg: float in [-1.0, 1.0]:
				b.set_col(fe)
				b.ball(Vector3(1.3, 1.86, sg * 0.42), Vector3(0.1, 0.09, 0.2), 7, 5)
				b.set_col(Color("f5e6c8"))
				b.tube(Vector3(1.32, 1.98, sg * 0.18), Vector3(1.36, 2.12, sg * 0.36), 0.055, 0.04, 6)
				b.tube(Vector3(1.36, 2.12, sg * 0.36), Vector3(1.42, 2.32, sg * 0.36), 0.04, 0.008, 6)
			# Halsband mit Glocke
			b.set_col(Color("d8402f"))
			b.tube(Vector3(1.0, 1.5, 0), Vector3(1.1, 1.57, 0), 0.34, 0.33, 12, false)
			b.set_col(Color("ffcf5c"), LK)
			b.lathe(Vector3(1.12, 0.92, 0), [Vector2(0.17, 0), Vector2(0.14, 0.12), Vector2(0.1, 0.26), Vector2(0, 0.3)], 10)
			if v == 2:
				for k in 9:
					var a := k * TAU / 9
					b.set_col(BLUETE[k % 5])
					b.ball(Vector3(1.34 + cos(a) * 0.2, 2.06, sin(a) * 0.22), Vector3(0.1, 0.09, 0.1), 6, 4))
	)


const ZIEGE_WERTE := {"kopf": Vector3(0.5, 0.95, 0), "kopf_tief": 1.1, "huefte": 0.6}
static func ziege(v: int) -> ArrayMesh:
	return _hol("ziege%d" % v, func(b: StilMesh) -> void:
		var fe: Color = [Color("fbf4e8"), Color("a8714a")][v]
		b.set_col(fe)
		b.ball(Vector3(0, 0.82, 0), Vector3(0.62, 0.32, 0.28), 12, 8)
		b.set_col(fe.darkened(0.12) if v == 0 else Color("fbf4e8"))
		b.ball(Vector3(-0.2, 0.78, 0), Vector3(0.34, 0.3, 0.29), 10, 7)
		_beine(b, [0.36, -0.38], 0.15, 0.68, 0.075, fe, Color("4a3a38"))
		_teil(b, 4, func() -> void:
			b.set_col(fe)
			b.tube(Vector3(-0.58, 0.95, 0), Vector3(-0.72, 1.16, 0), 0.07, 0.03, 6))
		_teil(b, 1, func() -> void:
			b.set_col(fe)
			b.tube(Vector3(0.45, 0.9, 0), Vector3(0.68, 1.25, 0), 0.17, 0.12, 8)
			b.ball(Vector3(0.78, 1.32, 0), Vector3(0.23, 0.17, 0.14), 10, 7)
			b.ball(Vector3(0.96, 1.25, 0), Vector3(0.12, 0.1, 0.1), 8, 6)
			_augen(b, 0.84, 1.38, 0.1, 0.04)
			b.set_col(Color("f3ead8"))
			b.tube(Vector3(0.93, 1.17, 0), Vector3(0.93, 0.95, 0), 0.05, 0.005, 6)
			for sg: float in [-1.0, 1.0]:
				b.set_col(fe.darkened(0.1))
				b.ball(Vector3(0.68, 1.35, sg * 0.2), Vector3(0.05, 0.05, 0.13), 6, 4)
				b.set_col(Color("8a7a6a"))
				for q in 4:
					var t0 := q / 4.0
					var t1 := (q + 1) / 4.0
					b.tube(Vector3(0.72 - t0 * t0 * 0.42, 1.46 + t0 * 0.42 - t0 * t0 * 0.1, sg * (0.06 + t0 * 0.12)), Vector3(0.72 - t1 * t1 * 0.42, 1.46 + t1 * 0.42 - t1 * t1 * 0.1, sg * (0.06 + t1 * 0.12)), 0.045 * (1.0 - t0 * 0.7), 0.045 * (1.0 - t1 * 0.8), 6, false))
	)


const HUND_WERTE := {"kopf": Vector3(0.42, 0.78, 0), "kopf_tief": 0.35, "huefte": 0.5}
## Berner Sennenhund
static func hund() -> ArrayMesh:
	return _hol("hund", func(b: StilMesh) -> void:
		var sw := Color("2b2830")
		var br := Color("b5652f")
		var we := Color("fff8ee")
		b.set_col(sw)
		b.ball(Vector3(-0.05, 0.62, 0), Vector3(0.56, 0.27, 0.25), 12, 8)
		b.set_col(we)
		b.ball(Vector3(0.34, 0.6, 0), Vector3(0.22, 0.25, 0.2), 10, 7)
		_beine(b, [0.3, -0.38], 0.14, 0.52, 0.085, br, we)
		_teil(b, 4, func() -> void:
			b.set_col(sw)
			b.tube(Vector3(-0.55, 0.7, 0), Vector3(-0.85, 0.95, 0), 0.09, 0.08, 7)
			b.set_col(we)
			b.ball(Vector3(-0.88, 1.0, 0), Vector3(0.09, 0.1, 0.09), 7, 5))
		_teil(b, 1, func() -> void:
			b.set_col(sw)
			b.tube(Vector3(0.38, 0.72, 0), Vector3(0.58, 0.95, 0), 0.19, 0.16, 8)
			b.ball(Vector3(0.64, 1.02, 0), Vector3(0.22, 0.2, 0.2), 11, 8)
			b.set_col(we)
			b.ball(Vector3(0.74, 1.05, 0), Vector3(0.15, 0.19, 0.055), 8, 6)
			b.ball(Vector3(0.86, 0.95, 0), Vector3(0.14, 0.09, 0.1), 9, 6)
			b.set_col(br)
			for sg: float in [-1.0, 1.0]:
				b.ball(Vector3(0.74, 0.96, sg * 0.12), Vector3(0.12, 0.09, 0.07), 7, 5)
			b.set_col(Color("17151c"))
			b.ball(Vector3(1.0, 0.98, 0), Vector3(0.045, 0.045, 0.05), 6, 5)
			b.set_col(Color("ff7f8a"))
			b.ball(Vector3(0.92, 0.86, 0), Vector3(0.09, 0.025, 0.05), 6, 4)
			_augen(b, 0.79, 1.1, 0.1, 0.038)
			b.set_col(sw)
			for sg: float in [-1.0, 1.0]:
				b.ball(Vector3(0.56, 1.02, sg * 0.21), Vector3(0.09, 0.17, 0.05), 7, 5)
			b.set_col(Color("d8402f"))
			b.tube(Vector3(0.42, 0.78, 0), Vector3(0.48, 0.84, 0), 0.2, 0.19, 10, false))
	)


const HUHN_WERTE := {"kopf": Vector3(0.13, 0.42, 0), "kopf_tief": 1.5}
static func huhn(v: int) -> ArrayMesh:
	return _hol("huhn%d" % v, func(b: StilMesh) -> void:
		var fe: Color = [Color("fff8ee"), Color("b8683a")][v]
		b.set_col(fe)
		b.ball(Vector3(0, 0.33, 0), Vector3(0.24, 0.18, 0.16), 10, 7)
		b.set_col(fe.darkened(0.1) if v == 0 else Color("2f5a4a"))
		for q in 3:
			b.ball(Vector3(-0.24, 0.42 + q * 0.05, (q - 1) * 0.05), Vector3(0.14, 0.16, 0.035), 7, 5)
		for sg: float in [-1.0, 1.0]:
			b.set_col(fe.darkened(0.08))
			b.ball(Vector3(-0.02, 0.34, sg * 0.14), Vector3(0.16, 0.1, 0.05), 7, 5)
			b.set_col(Color("ffa62b"))
			b.tube(Vector3(0, 0.2, sg * 0.06), Vector3(0, 0, sg * 0.06), 0.018, 0.018, 4)
		_teil(b, 1, func() -> void:
			b.set_col(fe)
			b.tube(Vector3(0.12, 0.38, 0), Vector3(0.2, 0.56, 0), 0.1, 0.075, 7)
			b.ball(Vector3(0.21, 0.58, 0), Vector3(0.09, 0.09, 0.08), 8, 6)
			b.set_col(Color("e8382f"))
			for q in 3:
				b.ball(Vector3(0.16 + q * 0.05, 0.68, 0), Vector3(0.035, 0.05, 0.02), 5, 4)
			b.ball(Vector3(0.28, 0.51, 0), Vector3(0.025, 0.045, 0.02), 5, 4)
			b.set_col(Color("ffb52e"))
			b.tube(Vector3(0.28, 0.58, 0), Vector3(0.37, 0.56, 0), 0.03, 0.0, 5)
			b.set_col(Color("1c1a26"))
			for sg: float in [-1.0, 1.0]:
				b.ball(Vector3(0.25, 0.61, sg * 0.065), Vector3(0.016, 0.02, 0.016), 5, 4))
	)


const SCHWAN_WERTE := {"kopf": Vector3(0.5, 0.35, 0), "kopf_tief": 1.1}
## 0 Schwan, 1 Ente
static func schwan(v: int) -> ArrayMesh:
	return _hol("schwan%d" % v, func(b: StilMesh) -> void:
		var fe: Color = [Color("ffffff"), Color("a3795a")][v]
		var g := 1.0 if v == 0 else 0.55
		b.m = Transform3D(Basis.from_scale(Vector3.ONE * g), Vector3.ZERO)
		b.set_col(fe)
		b.ball(Vector3(0, 0.22, 0), Vector3(0.78, 0.36, 0.42), 13, 9)
		b.tube(Vector3(-0.6, 0.35, 0), Vector3(-1.0, 0.6, 0), 0.22, 0.02, 7)
		for sg: float in [-1.0, 1.0]:
			b.set_col(fe.darkened(0.05))
			b.ball(Vector3(-0.12, 0.42, sg * 0.3), Vector3(0.62, 0.26, 0.15), 10, 7)
		_teil(b, 1, func() -> void:
			b.set_col(fe if v == 0 else Color("1f7a52"))
			var hs: Array = [Vector3(0.55, 0.3, 0), Vector3(0.82, 0.62, 0), Vector3(0.78, 1.0, 0), Vector3(0.7, 1.28, 0), Vector3(0.84, 1.46, 0)] if v == 0 else [Vector3(0.5, 0.35, 0), Vector3(0.7, 0.65, 0), Vector3(0.74, 0.85, 0)]
			for q in hs.size() - 1:
				var h1: Vector3 = hs[q + 1]
				b.tube(hs[q], h1, 0.16 - q * 0.02, 0.14 - q * 0.02, 8)
				b.ball(h1, Vector3.ONE * (0.14 - q * 0.015), 7, 5)
			var k: Vector3 = hs[-1]
			b.ball(k + Vector3(0.06, 0.02, 0), Vector3(0.18, 0.13, 0.12) if v == 0 else Vector3(0.24, 0.2, 0.18), 9, 7)
			b.set_col(Color("ff8a2b") if v == 0 else Color("ffc93c"))
			b.tube(k + Vector3(0.18, 0, 0), k + Vector3(0.44, -0.06, 0), 0.07, 0.03, 6)
			b.set_col(Color("1c1a26"))
			for sg: float in [-1.0, 1.0]:
				b.ball(k + Vector3(0.14, 0.06, sg * 0.1), Vector3(0.03, 0.035, 0.03), 5, 4))
		b.m = Transform3D.IDENTITY
	)


## Steinadler: vorwärts +X, Flügel entlang z
static func adler() -> ArrayMesh:
	return _hol("adler", func(b: StilMesh) -> void:
		b.set_col(Color("6b4630"))
		b.ball(Vector3.ZERO, Vector3(0.6, 0.2, 0.2), 10, 8)
		b.set_col(Color("d9a860"))
		b.ball(Vector3(0.6, 0.08, 0), Vector3(0.2, 0.15, 0.14), 8, 6)
		b.set_col(Color("ffc93c"))
		b.tube(Vector3(0.75, 0.06, 0), Vector3(0.94, -0.02, 0), 0.06, 0.0, 6)
		for sg: float in [-1.0, 1.0]:
			var pt := [[0.12, 0.38, 0.0], [0.18, 0.4, 0.7], [0.1, 0.42, 1.4], [-0.05, 0.3, 1.9]]
			for q in 3:
				b.set_col([Color("7d5438"), Color("6b4630"), Color("4a3226")][q])
				var a: Array = pt[q]
				var c: Array = pt[q + 1]
				b.quad(Vector3(a[0] + a[1], 0.05, sg * a[2]), Vector3(c[0] + c[1], 0.05, sg * c[2]), Vector3(c[0] - c[1], 0.05, sg * c[2]), Vector3(a[0] - a[1], 0.05, sg * a[2]), Vector3.UP)
			for q in 5:       # Fingerfedern
				var x := 0.2 - q * 0.13
				b.set_col(Color("3a2820"))
				b.tri(Vector3(x + 0.07, 0.05, sg * 1.88), Vector3(x - 0.06, 0.05, sg * 1.88), Vector3(x - 0.05 - q * 0.05, 0.08, sg * (2.45 - absf(q - 1.5) * 0.08)), Vector3.UP, Vector3.UP, Vector3.UP)
		b.set_col(Color("fff1dc"))
		b.quad(Vector3(-0.5, 0.03, -0.1), Vector3(-0.5, 0.03, 0.1), Vector3(-1.05, 0.03, 0.34), Vector3(-1.05, 0.03, -0.34), Vector3.UP)
	)


static func falter() -> ArrayMesh:
	return _hol("falter", func(b: StilMesh) -> void:
		b.set_col(Color("3a3040"))
		b.ball(Vector3.ZERO, Vector3(0.11, 0.02, 0.02), 5, 4)
		b.set_col(Color.WHITE, A)
		for sg: float in [-1.0, 1.0]:
			b.tri(Vector3(0.03, 0, 0), Vector3(0.16, 0, sg * 0.2), Vector3(-0.02, 0, sg * 0.17), Vector3.UP, Vector3.UP, Vector3.UP)
			b.tri(Vector3(0.0, 0, 0), Vector3(-0.02, 0, sg * 0.16), Vector3(-0.14, 0, sg * 0.12), Vector3.UP, Vector3.UP, Vector3.UP)
	)
