class_name StilHaus
extends RefCounted
## Häuser als Baukasten: Vorderseite bei z = 0 (zeigt nach -z zur Straße), Breite entlang x, Tiefe nach +z.
## Hausfarbe und Akzentfarbe (Läden, Markisen, Türen) kommen je Kopie über INSTANCE_CUSTOM.

const W := StilMesh.WAND
const G := StilMesh.GLAS
const N := StilMesh.NEON
const A := StilMesh.AKZENT
const NA := StilMesh.NEON_AKZENT
const S := StilMesh.STOFF
const L := StilMesh.LAUB

static var _cache := {}


static func text(s: String, hoehe: float, tief: float = 0.06) -> TextMesh:
	var key := "t%s%.2f" % [s, hoehe]
	if not _cache.has(key):
		var t := TextMesh.new()
		t.text = s
		t.font = load("res://assets/fonts/SairaSemiCondensed-Bold.ttf")
		t.font_size = 64
		t.pixel_size = hoehe / 46.0
		t.depth = tief
		t.curve_step = 3.0
		_cache[key] = t
	return _cache[key]


## Text als Teil eines Hauses (Dreiecke übernehmen), Mitte bei p, lesbar von -z
static func schrift(b: StilMesh, s: String, p: Vector3, hoehe: float) -> void:
	var arr := text(s, hoehe).get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	for i in range(0, idx.size() - 2, 3):
		var q: Array[Vector3] = []
		var m: Array[Vector3] = []
		for k in 3:
			var a := v[idx[i + k]]
			var c := n[idx[i + k]]
			q.append(p + Vector3(-a.x, a.y, -a.z))
			m.append(Vector3(-c.x, c.y, -c.z))
		b.tri(q[0], q[1], q[2], m[0], m[1], m[2])


# ---------- Fenster, Türen, Markisen ----------
static func _glas(b: StilMesh, x: float, y: float, w: float, h: float, z: float, r: RandomNumberGenerator) -> void:
	b.set_col(Color.WHITE, G, r.randf())
	b.quad(Vector3(x - w * 0.5, y, z), Vector3(x + w * 0.5, y, z), Vector3(x + w * 0.5, y + h, z), Vector3(x - w * 0.5, y + h, z), Vector3(0, 0, -1))


static func fenster(b: StilMesh, x: float, y: float, w: float, h: float, r: RandomNumberGenerator, laeden: int = 0, blumen: bool = false, bogen: bool = false) -> void:
	var rahmen := Color("fff8ea")
	_glas(b, x, y, w, h, -0.03, r)
	if bogen:
		b.set_col(Color.WHITE, G, 0.1)
		var o := StilMesh.bogen(x, y + h, w, 0.0, 8).slice(2)
		b.poly(o, -0.03, -1.0)
		b.set_col(rahmen)
		for i in o.size() - 1:
			b.tube(Vector3(o[i].x, o[i].y, -0.06), Vector3(o[i + 1].x, o[i + 1].y, -0.06), 0.09, 0.09, 5, false)
	b.set_col(rahmen)
	var t := 0.11
	b.box(Vector3(x - w * 0.5, y + h * 0.5, -0.05), Vector3(t, h + t, 0.14))
	b.box(Vector3(x + w * 0.5, y + h * 0.5, -0.05), Vector3(t, h + t, 0.14))
	b.box(Vector3(x, y + h, -0.05), Vector3(w + t, t, 0.14))
	b.box(Vector3(x, y + h * 0.55, -0.04), Vector3(w, 0.05, 0.06))
	b.box(Vector3(x, y + h * 0.5, -0.04), Vector3(0.05, h, 0.06))
	b.box(Vector3(x, y - 0.06, -0.12), Vector3(w + 0.35, 0.13, 0.3), 0.03, true)   # Fensterbank
	if laeden > 0:
		b.set_col(Color.WHITE if laeden == 1 else Color(0.75, 0.75, 0.78), A)
		for sx: float in [-1.0, 1.0]:
			var lx := x + sx * (w * 0.5 + w * 0.27 + 0.05)
			b.box(Vector3(lx, y + h * 0.5, -0.06), Vector3(w * 0.5, h + 0.05, 0.08), 0.02)
			b.set_col(Color(0.8, 0.8, 0.8), A)
			for k in 5:
				b.box(Vector3(lx, y + h * (0.12 + k * 0.19), -0.115), Vector3(w * 0.38, h * 0.09, 0.04))
			b.set_col(Color.WHITE if laeden == 1 else Color(0.75, 0.75, 0.78), A)
	if blumen:
		b.set_col(Color("b5603f"))
		b.box(Vector3(x, y - 0.02, -0.34), Vector3(w * 1.05, 0.24, 0.26), 0.04, true)
		for k in 7:
			var fx := x + (k - 3) * w * 0.155
			b.set_col(Color("4f9a3a").lightened(r.randf() * 0.15), L)
			b.ball(Vector3(fx, y + 0.16, -0.36), Vector3(0.17, 0.16, 0.17), 6, 4)
			b.set_col([Color("ff4f7b"), Color("ffd23f"), Color("ff7f50"), Color("ffffff")][r.randi() % 4], L)
			b.ball(Vector3(fx + r.randf_range(-0.05, 0.05), y + 0.26 + r.randf() * 0.08, -0.42), Vector3(0.1, 0.09, 0.1), 5, 4)


static func balkon(b: StilMesh, x: float, y: float, w: float, r: RandomNumberGenerator, rund: bool = false) -> void:
	b.set_col(Color("fff4e2"))
	b.box(Vector3(x, y - 0.1, -0.6), Vector3(w, 0.2, 1.3), 0.06, true)
	for sx: float in [-0.38, 0.38]:
		b.box(Vector3(x + sx * w, y - 0.36, -0.35), Vector3(0.18, 0.4, 0.6), 0.05, true)
	b.set_col(Color("3a3f55"))
	var top := y + 0.95
	b.box(Vector3(x, top, -1.18), Vector3(w, 0.07, 0.07), 0.0, true)
	for sx: float in [-1.0, 1.0]:
		b.box(Vector3(x + sx * w * 0.5, top, -0.6), Vector3(0.07, 0.07, 1.2), 0.0, true)
	var nst := int(w / 0.2)
	for k in nst + 1:
		b.box(Vector3(x - w * 0.5 + w * k / nst, y + 0.45, -1.18), Vector3(0.035, 0.95, 0.035))
	if rund:
		for k in 5:
			b.set_col(Color("5aa63f").lightened(r.randf() * 0.2), L)
			b.ball(Vector3(x - w * 0.4 + k * w * 0.2, y + 0.55 + r.randf() * 0.2, -1.22), Vector3(0.3, 0.4, 0.22), 6, 5)
			b.set_col(Color("e84a9a"), L)
			b.ball(Vector3(x - w * 0.4 + k * w * 0.2 + 0.1, y + 0.6, -1.4), Vector3(0.14, 0.2, 0.1), 5, 4)


## Gestreifte Markise mit Bogenkante
static func markise(b: StilMesh, x: float, y: float, w: float, tief: float, fall: float) -> void:
	var nn := maxi(4, int(w / 0.45))
	if nn % 2 == 0:
		nn += 1
	for k in nn:
		var x0 := x - w * 0.5 + w * k / nn
		var x1 := x0 + w / nn
		if k % 2 == 0:
			b.set_col(Color.WHITE, A)
		else:
			b.set_col(Color("fff6e6"), S)
		var nrm := Vector3(0, tief, -fall).normalized()
		b.quad(Vector3(x0, y, 0), Vector3(x1, y, 0), Vector3(x1, y - fall, -tief), Vector3(x0, y - fall, -tief), nrm)
		var lp: Array = [Vector2(x0, y - fall), Vector2(x1, y - fall)]
		for q in 5:
			var a := PI * q / 4
			lp.append(Vector2((x0 + x1) * 0.5 + cos(a) * (x1 - x0) * 0.5, y - fall - 0.12 - sin(a) * 0.14))
		b.poly(lp, -tief, -1.0)
	b.set_col(Color("fff6e6"))
	b.tube(Vector3(x - w * 0.5, y - fall, -tief), Vector3(x + w * 0.5, y - fall, -tief), 0.04, 0.04, 5)


static func tuer(b: StilMesh, x: float, w: float, h: float) -> void:
	b.set_col(Color("fff4e2"))
	var o := StilMesh.bogen(x, 0.0, w + 0.4, h - 0.1)
	b.poly(o, -0.05, -1.0)
	b.set_col(Color.WHITE, A)
	b.poly(StilMesh.bogen(x, 0.0, w, h - 0.1), -0.09, -1.0)
	b.set_col(Color(0.72, 0.72, 0.75), A)
	for sx: float in [-0.24, 0.24]:
		b.box(Vector3(x + sx * w, h * 0.27, -0.1), Vector3(w * 0.34, h * 0.36, 0.06), 0.02)
		b.box(Vector3(x + sx * w, h * 0.72, -0.1), Vector3(w * 0.34, h * 0.36, 0.06), 0.02)
	b.set_col(Color("ffcf5c"), StilMesh.LACK)
	b.ball(Vector3(x + 0.08, h * 0.48, -0.16), Vector3(0.06, 0.06, 0.06), 6, 4)
	b.set_col(Color("e8d6bd"))
	b.box(Vector3(x, 0.08, -0.3), Vector3(w + 0.7, 0.18, 0.6), 0.04)


## Ladenfront mit großen Fenstern, Schild und Markise
static func laden(b: StilMesh, x: float, w: float, h: float, r: RandomNumberGenerator, boegen: bool) -> void:
	b.set_col(Color("fff4e2"))
	b.box(Vector3(x, h * 0.5, -0.03), Vector3(w, h, 0.1), 0.03)
	var nn := maxi(2, int(w / 2.0))
	for k in nn:
		var cx := x - w * 0.5 + w * (k + 0.5) / nn
		var ww := w / nn - 0.4
		var is_t := k == nn / 2
		if boegen:
			b.set_col(Color.WHITE, G, 0.6 + r.randf() * 0.2)
			b.poly(StilMesh.bogen(cx, 0.35 if not is_t else 0.05, ww, h * 0.52), -0.1, -1.0)
		else:
			_glas(b, cx, 0.5 if not is_t else 0.05, ww, h * 0.72 if not is_t else h * 0.72 + 0.45, -0.1, r)
		# Auslage: bunte Waren hinter dem Glas angedeutet
		if not is_t:
			b.set_col(Color.WHITE, A)
			b.box(Vector3(cx, 0.28, -0.12), Vector3(ww + 0.1, 0.5, 0.14), 0.04)


# ---------- Dächer ----------
static func ziegeldach(b: StilMesh, w: float, y: float, d: float, h: float, r: RandomNumberGenerator) -> void:
	var ue := 0.45
	var ton := Color("e2714a")
	var x0 := -w * 0.5 - 0.12
	var x1 := w * 0.5 + 0.12
	for sg: float in [-1.0, 1.0]:
		var zu := d * 0.5 + sg * (d * 0.5 + ue)      # Traufe
		var zo := d * 0.5                             # First
		var yu := y - h * ue / (d * 0.5)
		var nrm := Vector3(0, d * 0.5, sg * h).normalized()
		b.set_col(ton.darkened(0.28))
		b.quad(Vector3(x0, yu, zu), Vector3(x1, yu, zu), Vector3(x1, y + h, zo), Vector3(x0, y + h, zo), nrm)
		b.quad(Vector3(x0, yu - 0.16, zu), Vector3(x1, yu - 0.16, zu), Vector3(x1, yu, zu), Vector3(x0, yu, zu), Vector3(0, 0, sg))
		b.set_col(Color("fff4e2"))
		b.quad(Vector3(x0, yu - 0.16, zu), Vector3(x1, yu - 0.16, zu), Vector3(x1, y - 0.16, zu - sg * ue), Vector3(x0, y - 0.16, zu - sg * ue), Vector3.DOWN)
		var nr := maxi(6, int((x1 - x0) / 0.42))
		var lift := nrm * 0.13
		var rad := (x1 - x0) / nr * 0.5
		var reihen := 4
		for k in nr:
			var cx := x0 + (x1 - x0) * (k + 0.5) / nr
			for q in reihen:
				var f := Color(ton.r, ton.g, ton.b).lerp([Color("c9573a"), Color("f08a5c"), Color("e2714a")][r.randi() % 3], 0.75)
				b.set_col(f)
				var t0 := float(q) / reihen
				var t1 := float(q + 1) / reihen
				var p0 := Vector3(cx, lerpf(yu, y + h, t0), lerpf(zu, zo, t0)) + nrm * 0.05
				var p1 := Vector3(cx, lerpf(yu, y + h, t1), lerpf(zu, zo, t1))
				var sx := Vector3(rad, 0, 0)
				var nl := (nrm - Vector3(1, 0, 0)).normalized()
				var nrr := (nrm + Vector3(1, 0, 0)).normalized()
				b.quad_n(p0 - sx, p0 + lift, p1 + lift, p1 - sx, nl, nrm, nrm, nl)
				b.quad_n(p0 + lift, p0 + sx, p1 + sx, p1 + lift, nrm, nrr, nrr, nrm)
	b.set_col(Color("c9573a"))
	b.tube(Vector3(x0, y + h + 0.08, d * 0.5), Vector3(x1, y + h + 0.08, d * 0.5), 0.17, 0.17, 7)
	# Giebel
	b.set_col(Color.WHITE, W)
	for sx: float in [-1.0, 1.0]:
		var xx := sx * w * 0.5
		b.tri(Vector3(xx, y, 0), Vector3(xx, y, d), Vector3(xx, y + h, d * 0.5), Vector3(sx, 0, 0), Vector3(sx, 0, 0), Vector3(sx, 0, 0))


static func kamin(b: StilMesh, x: float, y: float, z: float) -> void:
	b.set_col(Color.WHITE, W)
	b.box(Vector3(x, y + 0.6, z), Vector3(0.7, 1.8, 0.7), 0.05)
	b.set_col(Color("fff4e2"))
	b.box(Vector3(x, y + 1.55, z), Vector3(0.9, 0.16, 0.9), 0.04, true)
	b.set_col(Color("d3683f"))
	b.tube(Vector3(x, y + 1.6, z), Vector3(x, y + 2.05, z), 0.2, 0.15, 8)


# ---------- Küstenhaus ----------
const KUESTE_N := 10
static func kueste(v: int) -> Dictionary:
	var key := "k%d" % v
	if _cache.has(key):
		return _cache[key]
	var r := RandomNumberGenerator.new()
	r.seed = 700 + v * 13
	var b := StilMesh.new()
	var w: float = [7.0, 9.0, 11.0, 8.0, 6.2, 10.0, 7.6, 12.0, 6.8, 9.4][v]
	var et: int = [3, 2, 3, 4, 3, 2, 4, 2, 2, 3][v]
	var d: float = [9.0, 9.0, 10.0, 9.0, 8.0, 10.0, 8.5, 10.0, 8.0, 9.0][v]
	var gh := 3.5
	var eh := 3.0
	var h := gh + eh * (et - 1)
	var flachdach := v in [5, 8, 3]
	# Baukörper mit Fundament bis -7 (steht auch am Hang)
	b.set_col(Color.WHITE, W)
	b.box(Vector3(0, (h - 7.0) * 0.5, d * 0.5), Vector3(w, h + 7.0, d), 0.12)
	# Natursteinsockel
	b.set_col(Color("d9bd9a"))
	b.box(Vector3(0, -3.2, d * 0.5), Vector3(w + 0.16, 7.6, d + 0.16), 0.08)
	# Gesims über dem Erdgeschoss, Ecken
	b.set_col(Color("fff4e2"))
	b.box(Vector3(0, gh + 0.02, -0.05), Vector3(w + 0.02, 0.22, 0.32), 0.05, true)
	for sx: float in [-1.0, 1.0]:
		for q in int(h / 0.7):
			b.box(Vector3(sx * (w * 0.5 - 0.22), 0.65 + q * 0.7, -0.02), Vector3(0.44 if q % 2 == 0 else 0.3, 0.5, 0.12), 0.03)
	# Erdgeschoss
	var laden_v := v in [0, 2, 5, 7, 9]
	if laden_v:
		laden(b, 0.0, w - 1.4, gh - 0.3, r, v in [2, 7])
		markise(b, 0.0, gh - 0.15, w - 1.2, 1.35, 0.55)
	else:
		var tx := -w * 0.26 if v % 2 == 0 else w * 0.26
		tuer(b, tx, 1.35, 2.2)
		var nfe := maxi(1, int((w - 3.0) / 2.4))
		for k in nfe:
			var fx := -signf(tx) * (w * 0.5 - 1.5 - k * 2.4)
			if absf(fx - tx) > 1.8:
				fenster(b, fx, 0.95, 1.1, 1.5, r, 1, true)
		b.set_col(Color("3a3f55"))
		b.tube(Vector3(tx + 1.15, 2.75, 0), Vector3(tx + 1.15, 2.75, -0.45), 0.03, 0.03, 5)
		b.set_col(Color("ffd98a"), N, 2.5)
		b.ball(Vector3(tx + 1.15, 2.58, -0.45), Vector3(0.14, 0.19, 0.14), 7, 5)
		# Pflanzkübel
		b.set_col(Color("d3683f"))
		b.lathe(Vector3(tx - signf(tx) * 1.25, 0, -0.45), [Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.34, 0.5), Vector2(0.38, 0.5), Vector2(0.38, 0.6), Vector2(0.0, 0.58)], 9)
		b.set_col(Color("4c9a45"), L)
		b.ball(Vector3(tx - signf(tx) * 1.25, 1.05, -0.45), Vector3(0.48, 0.55, 0.42), 8, 6)
	# Obergeschosse
	var nf := maxi(2, int(w / 2.7))
	for e in range(1, et):
		var y := gh + eh * (e - 1) + 0.75
		for k in nf:
			var x := -w * 0.5 + w * (k + 0.5) / nf
			var mitte := (nf % 2 == 1 and k == nf / 2) or (nf % 2 == 0 and v % 3 == 0 and k == 0)
			if e == 1 and mitte and v != 8:
				fenster(b, x, y - 0.65, 1.25, 2.2, r, 1)
				balkon(b, x, y - 0.65, 2.3, r, v % 2 == 0)
			else:
				fenster(b, x, y, 1.05, 1.5, r, 1 if v != 3 else 0, r.randf() < 0.45, v in [3, 6])
	# Rückseite schlicht
	for e in range(0, et):
		for k in nf:
			var x := -w * 0.5 + w * (k + 0.5) / nf
			var y := 0.9 + (0.0 if e == 0 else gh - 0.15 + eh * (e - 1))
			b.set_col(Color.WHITE, G, r.randf())
			b.quad(Vector3(x - 0.5, y, d + 0.03), Vector3(x + 0.5, y, d + 0.03), Vector3(x + 0.5, y + 1.4, d + 0.03), Vector3(x - 0.5, y + 1.4, d + 0.03), Vector3(0, 0, 1))
			b.set_col(Color("fff4e2"))
			b.box(Vector3(x, y - 0.06, d + 0.08), Vector3(1.3, 0.12, 0.22), 0.0, true)
	# Seitenfenster in den oberen Etagen
	for sx: float in [-1.0, 1.0]:
		for e in range(1, et):
			for z: float in [d * 0.3, d * 0.7]:
				var y := gh + eh * (e - 1) + 0.75
				var xx := sx * (w * 0.5 + 0.03)
				b.set_col(Color.WHITE, G, r.randf())
				b.quad(Vector3(xx, y, z - 0.45), Vector3(xx, y, z + 0.45), Vector3(xx, y + 1.35, z + 0.45), Vector3(xx, y + 1.35, z - 0.45), Vector3(sx, 0, 0))
				b.set_col(Color("fff4e2"))
				b.box(Vector3(xx, y - 0.06, z), Vector3(0.24, 0.12, 1.2), 0.0, true)
	if flachdach:
		# Dachterrasse: Brüstung, Pergola, Sonnenschirm
		b.set_col(Color.WHITE, W)
		for q: Array in [[Vector3(0, h + 0.45, 0.12), Vector3(w, 0.9, 0.24)], [Vector3(0, h + 0.45, d - 0.12), Vector3(w, 0.9, 0.24)], [Vector3(-w * 0.5 + 0.12, h + 0.45, d * 0.5), Vector3(0.24, 0.9, d - 0.4)], [Vector3(w * 0.5 - 0.12, h + 0.45, d * 0.5), Vector3(0.24, 0.9, d - 0.4)]]:
			b.box(q[0], q[1], 0.04)
		b.set_col(Color("fff4e2"))
		b.box(Vector3(0, h + 0.93, 0.1), Vector3(w + 0.1, 0.12, 0.42), 0.03, true)
		b.set_col(Color("e0a878"))
		b.box(Vector3(0, h + 0.02, d * 0.5), Vector3(w - 0.4, 0.1, d - 0.4))
		b.set_col(Color("b9794c"))
		for px: float in [-1.0, 1.0]:
			for pz: float in [0.25, 0.65]:
				b.box(Vector3(px * w * 0.3, h + 1.35, d * pz), Vector3(0.16, 2.7, 0.16))
		for q in 7:
			b.box(Vector3(0, h + 2.72, d * (0.2 + q * 0.083)), Vector3(w * 0.72, 0.12, 0.12), 0.0, true)
		for q in 6:
			b.set_col(Color("e84a9a").lerp(Color("5aa63f"), 0.0 if q % 2 == 0 else 1.0), L)
			b.ball(Vector3(-w * 0.3 + q * w * 0.12, h + 2.85, d * (0.25 + 0.4 * r.randf())), Vector3(0.75, 0.35, 0.75), 7, 5)
	else:
		b.set_col(Color("fff4e2"))
		b.box(Vector3(0, h - 0.1, 0.0), Vector3(w + 0.1, 0.24, 0.5), 0.06, true)
		ziegeldach(b, w, h, d, [2.0, 2.2, 2.4, 2.0, 2.3, 2.0, 1.9, 2.3, 2.0, 2.1][v], r)
		kamin(b, w * 0.28, h + 0.9, d * 0.68)
	_cache[key] = {"mesh": b.done(), "w": w, "d": d, "h": h}
	return _cache[key]


## Kirche mit Glockenturm: Wahrzeichen des Hafenstädtchens
static func kirche() -> Dictionary:
	if _cache.has("kirche"):
		return _cache["kirche"]
	var b := StilMesh.new()
	var r := RandomNumberGenerator.new()
	r.seed = 5
	b.set_col(Color("fff6e8"))
	b.box(Vector3(0, 1.0, 9), Vector3(12, 16, 18), 0.15)
	b.m = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-9, 9.0, 9))
	b.m = Transform3D.IDENTITY
	ziegeldach(b, 12, 9.0, 18, 4.5, r)
	tuer(b, 0, 2.6, 3.4)
	b.set_col(Color("2f7dd1"), G, 0.9)
	b.poly(StilMesh.bogen(0, 6.0, 1.8, 0.6), -0.08, -1.0)
	var tx := -8.4
	b.set_col(Color("fff0d8"))
	b.box(Vector3(tx, 6.0, 4), Vector3(5, 26, 5), 0.2)
	b.set_col(Color("f3b38a"))
	for y: float in [6.0, 12.5, 19.0]:
		b.box(Vector3(tx, y, 4), Vector3(5.5, 0.45, 5.5), 0.1, true)
	b.set_col(Color("5a4a5e"))
	for q in 4:
		b.m = Transform3D(Basis(Vector3.UP, q * PI * 0.5), Vector3(tx, 0, 4))
		b.poly(StilMesh.bogen(0, 14.0, 2.0, 2.2), -2.53, -1.0)
	b.m = Transform3D.IDENTITY
	b.set_col(Color("ffcf5c"), StilMesh.LACK)
	b.lathe(Vector3(tx, 14.6, 4), [Vector2(0.95, 0), Vector2(0.8, 0.3), Vector2(0.55, 1.1), Vector2(0.0, 1.5)], 12)
	b.set_col(Color("2aa5b5"), StilMesh.LACK)
	b.lathe(Vector3(tx, 19.2, 4), [Vector2(2.6, 0), Vector2(2.7, 0.8), Vector2(2.2, 2.2), Vector2(1.2, 3.4), Vector2(0.4, 4.2), Vector2(0.0, 4.6)], 16)
	b.set_col(Color("ffcf5c"), StilMesh.LACK)
	b.tube(Vector3(tx, 23.6, 4), Vector3(tx, 25.4, 4), 0.08, 0.08, 6)
	b.ball(Vector3(tx, 24.2, 4), Vector3(0.28, 0.28, 0.28), 8, 6)
	_cache["kirche"] = {"mesh": b.done(), "w": 17.0, "d": 18.0, "h": 9.0}
	return _cache["kirche"]


# ---------- Stadthaus (Innenstadt bei Nacht) ----------
const STADT_N := 10
static func stadt(v: int) -> Dictionary:
	var key := "s%d" % v
	if _cache.has(key):
		return _cache[key]
	var r := RandomNumberGenerator.new()
	r.seed = 4100 + v * 29
	var b := StilMesh.new()
	var w: float = [12.0, 9.0, 14.0, 10.0, 16.0, 11.0, 8.0, 13.0, 10.0, 15.0][v]
	var et: int = [6, 8, 5, 9, 6, 7, 10, 5, 8, 7][v]
	var d := 13.0
	var gh := 4.6
	var eh := 3.3
	var h := gh + eh * et
	b.set_col(Color.WHITE, W)
	b.box(Vector3(0, (h - 5.0) * 0.5, d * 0.5), Vector3(w, h + 5.0, d), 0.18)
	# --- Erdgeschoss: leuchtende Ladenzeile
	b.set_col(Color("2a2748"))
	b.box(Vector3(0, gh * 0.5 - 0.1, -0.05), Vector3(w - 0.3, gh - 0.2, 0.3), 0.06)
	var nl := maxi(2, int(w / 4.2))
	var lw := (w - 0.8) / nl
	for k in nl:
		var cx := -w * 0.5 + 0.4 + lw * (k + 0.5)
		b.set_col([Color("ffcf8a"), Color("ffb7d9"), Color("a8ecff"), Color("fff0c9")][(v + k) % 4], N, 1.0)
		var o := StilMesh.bogen(cx, 0.4, lw - 0.5, 1.6, 8) if v % 3 == 1 else [Vector2(cx - lw * 0.5 + 0.25, 0.4), Vector2(cx + lw * 0.5 - 0.25, 0.4), Vector2(cx + lw * 0.5 - 0.25, 3.3), Vector2(cx - lw * 0.5 + 0.25, 3.3)]
		b.poly(o, -0.22, -1.0)
		# Auslage als Silhouetten
		for q in 5:
			b.set_col([Color("c24a7a"), Color("3a5aa8"), Color("e08a3a"), Color("3a8a7a"), Color("5a3a7a")][r.randi() % 5])
			var sh := r.randf_range(0.5, 1.4)
			b.box(Vector3(cx + (q - 2) * lw * 0.15, 0.4 + sh * 0.5, -0.24), Vector3(lw * 0.1, sh, 0.05), 0.02)
		b.set_col(Color("1d1a38"))
		b.box(Vector3(cx, 1.8, -0.24), Vector3(0.09, 2.8, 0.08))
		b.box(Vector3(cx, 0.3, -0.26), Vector3(lw - 0.35, 0.3, 0.16), 0.03)
		# Vordach oder Markise
		if (v + k) % 3 == 0:
			markise(b, cx, 3.75, lw - 0.2, 1.3, 0.5)
		else:
			b.set_col(Color("3a3560"))
			b.box(Vector3(cx, 3.6, -0.7), Vector3(lw - 0.15, 0.2, 1.3), 0.05, true)
			b.set_col(Color.WHITE, NA, 2.6)
			b.box(Vector3(cx, 3.6, -1.37), Vector3(lw - 0.2, 0.09, 0.05), 0.0, true)
	# Leuchtschrift über der Ladenzeile
	b.set_col(Color.WHITE, NA, 3.0)
	schrift(b, Stil.MARKEN[v % Stil.MARKEN.size()], Vector3(0, gh + 0.42, -0.42), minf(0.85, w * 0.09))
	b.set_col(Color("2a2748"))
	b.box(Vector3(0, gh + 0.42, -0.14), Vector3(w * 0.8, 1.15, 0.3), 0.08, true)
	# --- Obergeschosse
	var stil := v % 5
	var nf := maxi(3, int(w / 2.3))
	var fw := w / nf
	for e in et:
		var y := gh + 1.25 + e * eh - 0.1
		if e == 0:
			y += 0.25
		var top := e == et - 1
		for k in nf:
			var x := -w * 0.5 + fw * (k + 0.5)
			match stil:
				0:   # große Raster mit Rahmen
					_glas(b, x, y, fw * 0.62, 1.9, -0.04, r)
					b.set_col(Color(1.25, 1.2, 1.3), W)
					b.box(Vector3(x, y - 0.08, -0.12), Vector3(fw * 0.76, 0.14, 0.3), 0.03, true)
				1:   # Bogenfenster
					_glas(b, x, y, fw * 0.5, 1.5, -0.04, r)
					b.set_col(Color.WHITE, G, r.randf())
					b.poly(StilMesh.bogen(x, y + 1.5, fw * 0.5, 0.0, 6).slice(2), -0.04, -1.0)
				2:   # Bandfenster
					_glas(b, x, y, fw * 0.96, 1.6, -0.04, r)
				3:   # schmal und hoch
					_glas(b, x, y - 0.2, fw * 0.4, 2.3, -0.04, r)
				4:   # Erker
					if k % 2 == 1:
						b.set_col(Color(1.12, 1.1, 1.15), W)
						b.box(Vector3(x, y + 0.8, -0.35), Vector3(fw * 0.95, eh - 0.35, 0.9), 0.12, true)
						_glas(b, x, y, fw * 0.68, 1.7, -0.82, r)
					else:
						_glas(b, x, y, fw * 0.6, 1.7, -0.04, r)
			# Rückseite
			b.set_col(Color.WHITE, G, r.randf())
			b.quad(Vector3(x - fw * 0.3, y, d + 0.04), Vector3(x + fw * 0.3, y, d + 0.04), Vector3(x + fw * 0.3, y + 1.7, d + 0.04), Vector3(x - fw * 0.3, y + 1.7, d + 0.04), Vector3(0, 0, 1))
		for sx: float in [-1.0, 1.0]:
			for q in 4:
				var z := d * (q + 0.5) / 4.0
				var xx := sx * (w * 0.5 + 0.04)
				b.set_col(Color.WHITE, G, r.randf())
				b.quad(Vector3(xx, y, z - 0.8), Vector3(xx, y, z + 0.8), Vector3(xx, y + 1.7, z + 0.8), Vector3(xx, y + 1.7, z - 0.8), Vector3(sx, 0, 0))
		# Geschossband
		b.set_col(Color(1.2, 1.15, 1.25), W)
		if stil in [0, 2] or top:
			b.box(Vector3(0, gh + e * eh + eh, d * 0.5), Vector3(w + 0.3, 0.2, d + 0.3), 0.05, true)
	# senkrechte Lisenen
	if stil in [0, 1, 3]:
		b.set_col(Color(1.15, 1.1, 1.2), W)
		for k in nf + 1:
			b.box(Vector3(-w * 0.5 + fw * k, gh + 1.0 + (h - gh - 1.0) * 0.5, -0.12), Vector3(0.28, h - gh - 1.0, 0.36), 0.08)
	# Neonlinien an der Fassade
	if v % 2 == 0:
		b.set_col(Color.WHITE, NA, 2.4)
		for sx: float in [-1.0, 1.0]:
			b.box(Vector3(sx * (w * 0.5 - 0.1), gh + 1.2 + (h - gh) * 0.5 - 0.5, -0.3), Vector3(0.09, h - gh - 1.4, 0.09))
	# senkrechtes Neonschild
	if v in [1, 3, 6, 8, 5]:
		var sx := w * 0.5 - 0.8
		var sh := 6.5
		var sy := gh + 2.2
		b.set_col(Color("1d1a38"))
		b.box(Vector3(sx, sy + sh * 0.5, -1.15), Vector3(0.35, sh, 1.5), 0.1, true)
		b.set_col(Color.WHITE, NA, 3.0)
		for q: Array in [[Vector3(sx, sy + 0.02, -1.15), Vector3(0.42, 0.08, 1.56)], [Vector3(sx, sy + sh, -1.15), Vector3(0.42, 0.08, 1.56)], [Vector3(sx, sy + sh * 0.5, -1.92), Vector3(0.42, sh, 0.08)]]:
			b.box(q[0], q[1], 0.0, true)
		var wort: String = ["HOTEL", "KINO", "SUSHI", "BAR", "ARKADE", "PIZZA"][(v / 2) % 6]
		b.set_col(Color("fff0d8"), N, 2.2)
		for li in wort.length():
			for sd: float in [-1.0, 1.0]:
				b.m = Transform3D(Basis(Vector3.UP, -PI * 0.5 * sd), Vector3(sx + sd * 0.2, sy + sh - 0.75 - li * (sh - 0.6) / wort.length(), -1.15))
				schrift(b, wort[li], Vector3.ZERO, 0.85)
		b.m = Transform3D.IDENTITY
	# --- Dach
	b.set_col(Color(1.15, 1.1, 1.2), W)
	b.box(Vector3(0, h + 0.35, 0.15), Vector3(w + 0.3, 0.9, 0.4), 0.08, true)
	b.box(Vector3(0, h + 0.35, d - 0.15), Vector3(w + 0.3, 0.9, 0.4), 0.08, true)
	for sx: float in [-1.0, 1.0]:
		b.box(Vector3(sx * w * 0.5, h + 0.35, d * 0.5), Vector3(0.4, 0.9, d), 0.08, true)
	match v % 4:
		0:   # Wasserturm
			var c := Vector3(-w * 0.2, h, d * 0.55)
			b.set_col(Color("4a3f63"))
			for a in 4:
				var q := c + Vector3(cos(a * PI / 2 + 0.78) * 1.3, 0, sin(a * PI / 2 + 0.78) * 1.3)
				b.tube(q, q + Vector3(0, 2.4, 0), 0.1, 0.1, 5)
			b.set_col(Color("b06a5a"))
			b.lathe(c + Vector3(0, 2.3, 0), [Vector2(0, 0), Vector2(1.6, 0), Vector2(1.65, 2.6), Vector2(0, 2.6)], 14)
			b.set_col(Color("5a4a86"))
			b.lathe(c + Vector3(0, 4.85, 0), [Vector2(1.9, 0), Vector2(0, 1.4)], 14)
		1:   # Dachreklame
			b.set_col(Color("2a2748"))
			for px: float in [-0.35, 0.0, 0.35]:
				b.tube(Vector3(px * w, h, 1.6), Vector3(px * w, h + 4.4, 1.0), 0.09, 0.09, 5)
			b.box(Vector3(0, h + 3.4, 0.9), Vector3(w * 0.92, 2.7, 0.25), 0.08, true)
			b.set_col(Color.WHITE, NA, 3.2)
			for q: Array in [[Vector3(0, h + 2.05, 0.8), Vector3(w * 0.92, 0.1, 0.2)], [Vector3(0, h + 4.75, 0.8), Vector3(w * 0.92, 0.1, 0.2)]]:
				b.box(q[0], q[1], 0.0, true)
			b.set_col(Color("fff4dc"), N, 2.4)
			schrift(b, Stil.MARKEN[(v * 5 + 2) % Stil.MARKEN.size()], Vector3(0, h + 3.4, 0.72), minf(1.7, w * 0.13))
		2:   # Dachgarten mit Lichterkette
			for q in 5:
				b.set_col(Color("3f9a6a"), L)
				b.ball(Vector3(-w * 0.4 + q * w * 0.2, h + 1.2, 1.4 + r.randf() * 2.0), Vector3(1.1, 1.1, 1.0), 9, 6)
			for q in 14:
				b.set_col(Color("ffd98a"), N, 3.0)
				var t := q / 13.0
				b.ball(Vector3(lerpf(-w * 0.45, w * 0.45, t), h + 2.9 - 0.8 * sin(fposmod(t * 3.0, 1.0) * PI), 0.8), Vector3(0.1, 0.1, 0.1), 5, 4)
		3:   # abgerundeter Aufbau
			b.set_col(Color(1.1, 1.05, 1.15), W)
			b.box(Vector3(0, h + 2.0, d * 0.5), Vector3(w * 0.6, 3.6, d * 0.6), 0.5)
			b.set_col(Color.WHITE, NA, 2.6)
			b.box(Vector3(0, h + 3.0, d * 0.5), Vector3(w * 0.61, 0.14, d * 0.61), 0.0, true)
	_cache[key] = {"mesh": b.done(), "w": w, "d": d, "h": h}
	return _cache[key]


## Hochhäuser der Skyline: gestaffelte Formen mit leuchtenden Kronen
const TURM_N := 6
static func turm(v: int) -> Dictionary:
	var key := "turm%d" % v
	if _cache.has(key):
		return _cache[key]
	var r := RandomNumberGenerator.new()
	r.seed = 90 + v
	var b := StilMesh.new()
	var stufen: Array = [
		[[20.0, 38.0], [15.0, 26.0], [9.0, 12.0]],
		[[18.0, 70.0], [18.6, 1.0]],
		[[22.0, 24.0], [17.0, 24.0], [12.0, 24.0], [6.0, 12.0]],
		[[16.0, 55.0], [11.0, 9.0]],
		[[24.0, 42.0], [8.0, 8.0]],
		[[14.0, 88.0], [9.0, 8.0], [3.0, 14.0]],
	][v]
	var y := -5.0
	for sti in stufen.size():
		var s: float = stufen[sti][0]
		var h: float = stufen[sti][1] + (5.0 if sti == 0 else 0.0)
		b.set_col(Color(0.8, 0.8, 0.9), W)
		b.box(Vector3(0, y + h * 0.5, 0), Vector3(s, h, s), minf(1.2, s * 0.1))
		if h > 6.0 and s > 5.0:
			var ne := int(h / 3.6)
			var nf := int(s / 2.6)
			for q in 4:
				b.m = Transform3D(Basis(Vector3.UP, q * PI * 0.5), Vector3.ZERO)
				for e in ne:
					var yy := y + 1.2 + e * 3.6
					if yy < 1.0 or yy > y + h - 2.6:
						continue
					for k in nf:
						var x := (k - (nf - 1) * 0.5) * (s - 2.2) / nf
						b.set_col(Color.WHITE, G, r.randf())
						var ww := (s - 2.2) / nf * (0.72 if v % 2 == 0 else 0.92)
						var z := -s * 0.5 - 0.05
						b.quad(Vector3(x - ww * 0.5, yy, z), Vector3(x + ww * 0.5, yy, z), Vector3(x + ww * 0.5, yy + 1.9, z), Vector3(x - ww * 0.5, yy + 1.9, z), Vector3(0, 0, -1))
			b.m = Transform3D.IDENTITY
		y += h
		b.set_col(Color.WHITE, NA, 2.6)
		b.box(Vector3(0, y - 0.5, 0), Vector3(s + 0.3, 0.4, s + 0.3), 0.0, true)
		if v == 1 and sti == 0:
			for q in 4:
				b.box(Vector3([-1, 1, 1, -1][q] * s * 0.48, y * 0.5, [-1, -1, 1, 1][q] * s * 0.48), Vector3(0.5, y, 0.5))
	b.set_col(Color("3a3560"))
	b.tube(Vector3(0, y, 0), Vector3(0, y + 9, 0), 0.35, 0.08, 6)
	b.set_col(Color("ff5a5a"), N, 5.0)
	b.ball(Vector3(0, y + 9.2, 0), Vector3(0.5, 0.5, 0.5), 6, 5)
	_cache[key] = {"mesh": b.done(), "w": float(stufen[0][0]), "d": float(stufen[0][0]), "h": y}
	return _cache[key]
