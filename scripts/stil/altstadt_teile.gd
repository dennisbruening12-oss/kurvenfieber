extends RefCounted
## Bauteile der stilisierten Altstadt (kulisse_altstadt.gd): Fachwerkhäuser, Giebelhäuser, Münster, Rathaus, Stadttor,
## Torturm, Burg, Kanal, Markt und Tiere. Vorderseite wie in StilHaus bei z = 0 (zeigt nach -z zur Straße), Tiefe nach +z.

const W := StilMesh.WAND
const G := StilMesh.GLAS
const N := StilMesh.NEON
const A := StilMesh.AKZENT
const L := StilMesh.LAUB
const S := StilMesh.STOFF
const LK := StilMesh.LACK

const CREME := Color("fff3dd")
const STEIN := Color("e6cba6")
const STEIN_D := Color("c9a582")
const GOLD := Color("ffcb4d")
const DUNKEL := Color("2b2438")
const ROT := [Color("cf6244"), Color("bd523c"), Color("de8058"), Color("b04a38")]
const BRAUN := [Color("a8553c"), Color("8f4634"), Color("bb6a48"), Color("9c4c38")]
const SCHIEFER := [Color("5a6f8f"), Color("4c5f80"), Color("6b82a0"), Color("53688a")]
const HOLZ := [Color("5b3524"), Color("6d2f2a"), Color("4a3a3a"), Color("7a4526"), Color("3f5560")]
const LAEDEN := ["BÄCKEREI", "BUCHLADEN", "APOTHEKE", "UHRMACHER", "WEINKELLER", "SPIELZEUG", "KONDITOREI", "KAFFEE", "HUTMACHER", "BLUMEN", "TÖPFEREI", "KÄSELADEN"]


static func _hol(key: String, f: Callable) -> ArrayMesh:
	return StilNatur._hol("alt_" + key, f)


static func _rng(s: int) -> RandomNumberGenerator:
	return StilNatur._rng(s)


## Tierteil markieren (leben.gdshader art 9 bis 11), auch in der Fernfassung
static func teil(b: StilMesh, i0: int, f0: int, wert: float) -> void:
	for i in range(i0, b.v.size()):
		b.uv[i] = Vector2(wert, 0)
	if b.fern != null:
		for i in range(f0, b.fern.v.size()):
			b.fern.uv[i] = Vector2(wert, 0)


# ---------- Grundformen ----------
## Balken auf einer Wand: von a nach c, Wandnormale nn, Breite br. Seitenflächen nur in der Nahfassung
static func balken(b: StilMesh, a: Vector3, c: Vector3, nn: Vector3, br: float, dick: float = 0.09) -> void:
	var q := (c - a).cross(nn).normalized() * br * 0.5
	var o := nn * dick
	b.quad(a - q + o, c - q + o, c + q + o, a + q + o, nn)
	var alt := b.nur_fein
	b.nur_fein = true
	var qn := q.normalized()
	b.quad(a + q, c + q, c + q + o, a + q + o, qn)
	b.quad(a - q, c - q, c - q + o, a - q + o, -qn)
	b.nur_fein = alt


## Spitzbogen-Umriss (konvex), Breite br, gerade Höhe h
static func spitz(x: float, y: float, br: float, h: float, seg: int = 5) -> Array:
	var o: Array = [Vector2(x - br * 0.5, y), Vector2(x + br * 0.5, y)]
	for i in seg + 1:
		var a := (PI / 3.0) * i / seg
		o.append(Vector2(x - br * 0.5 + cos(a) * br, y + h + sin(a) * br))
	for i in range(seg - 1, -1, -1):
		var a := (PI / 3.0) * i / seg
		o.append(Vector2(x + br * 0.5 - cos(a) * br, y + h + sin(a) * br))
	return o


## Dachlinie: t = 0 Traufe, 1 First. Unten flacher auslaufend (Aufschiebling), das nimmt die Klotzform
static func _dy(t: float) -> float:
	return pow(maxf(t, 0.0), 1.22) if t >= 0.0 else t * 0.45


## Ziegeldach, First entlang x (Länge l, Mitte 0), Traufen bei z = 0 und z = d
static func dach(b: StilMesh, l: float, y: float, d: float, h: float, farben: Array, r: RandomNumberGenerator, ue: float = 0.5) -> void:
	var tu := -ue / (d * 0.5)
	var schraeg := sqrt(d * d * 0.25 + h * h)
	var reihen := clampi(int(schraeg / 0.62), 3, 13)
	var ns := maxi(2, int(l / 1.15))
	for sg: float in [-1.0, 1.0]:
		var pt := func(t: float) -> Vector3: return Vector3(0, y + _dy(t) * h, d * 0.5 + sg * (1.0 - t) * d * 0.5)
		for q in reihen:
			var t0 := lerpf(tu, 1.0, float(q) / reihen)
			var t1 := lerpf(tu, 1.0, float(q + 1) / reihen)
			var p0: Vector3 = pt.call(t0)
			var p1: Vector3 = pt.call(t1)
			var nn := Vector3(0, absf(p1.z - p0.z), sg * (p1.y - p0.y)).normalized()
			var hoch := nn * 0.1
			b.nur_fein = true
			var vs := (q % 2) * 0.5
			for k in ns + 1:
				var x0 := clampf(-l * 0.5 + (k - vs) * l / ns, -l * 0.5, l * 0.5)
				var x1 := clampf(-l * 0.5 + (k + 1 - vs) * l / ns, -l * 0.5, l * 0.5)
				if x1 - x0 < 0.01:
					continue
				b.set_col(farben[r.randi() % farben.size()])
				b.quad(p0 + hoch + Vector3(x0, 0, 0), p0 + hoch + Vector3(x1, 0, 0), p1 + nn * 0.02 + Vector3(x1, 0, 0), p1 + nn * 0.02 + Vector3(x0, 0, 0), nn)
				b.set_col((farben[0] as Color).darkened(0.35))
				b.quad(p0 + Vector3(x0, 0, 0), p0 + Vector3(x1, 0, 0), p0 + hoch + Vector3(x1, 0, 0), p0 + hoch + Vector3(x0, 0, 0), Vector3(0, 0, sg))
			b.nur_fein = false
		# Fernfassung: drei glatte Streifen je Seite
		if b.fern != null:
			b.fern.m = b.m
			for q in 3:
				var t0 := lerpf(tu, 1.0, q / 3.0)
				var t1 := lerpf(tu, 1.0, (q + 1) / 3.0)
				var p0: Vector3 = pt.call(t0)
				var p1: Vector3 = pt.call(t1)
				var nn := Vector3(0, absf(p1.z - p0.z), sg * (p1.y - p0.y)).normalized()
				b.fern.set_col(farben[q % farben.size()])
				b.fern.quad(p0 + Vector3(-l * 0.5, 0, 0), p0 + Vector3(l * 0.5, 0, 0), p1 + Vector3(l * 0.5, 0, 0), p1 + Vector3(-l * 0.5, 0, 0), nn)
	b.set_col((farben[0] as Color).darkened(0.12))
	b.tube(Vector3(-l * 0.5 - 0.05, y + h + 0.06, d * 0.5), Vector3(l * 0.5 + 0.05, y + h + 0.06, d * 0.5), 0.17, 0.17, 6)


## Giebelwand zu dach(): bei x = xx, Normale (sx, 0, 0)
static func giebelwand(b: StilMesh, xx: float, sx: float, y: float, d: float, h: float) -> void:
	for q in 5:
		var t0 := q / 5.0
		var t1 := (q + 1) / 5.0
		b.quad(Vector3(xx, y + _dy(t0) * h, d * 0.5 * t0), Vector3(xx, y + _dy(t0) * h, d - d * 0.5 * t0), Vector3(xx, y + _dy(t1) * h, d - d * 0.5 * t1), Vector3(xx, y + _dy(t1) * h, d * 0.5 * t1), Vector3(sx, 0, 0))


## Umrechnung für Dächer mit Giebel zur Straße: x des Dachs läuft nach -z
static func _quer(w: float, zm: float) -> Transform3D:
	return Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(-w * 0.5, 0, zm))


# ---------- Fachwerk ----------
static func _laden_fl(b: StilMesh, x: float, y: float, w: float, h: float) -> void:
	for sx: float in [-1.0, 1.0]:
		var lx := x + sx * (w * 0.5 + 0.27)
		b.set_col(Color.WHITE, A)
		b.box(Vector3(lx, y + h * 0.5, -0.08), Vector3(0.44, h + 0.08, 0.07), 0.015)
		b.nur_fein = true
		b.set_col(CREME)
		for sy: float in [0.22, 0.78]:
			b.box(Vector3(lx, y + h * sy, -0.125), Vector3(0.38, 0.05, 0.03))
		# Herz
		b.poly([Vector2(lx, y + h * 0.4), Vector2(lx + 0.1, y + h * 0.53), Vector2(lx + 0.05, y + h * 0.6), Vector2(lx, y + h * 0.56), Vector2(lx - 0.05, y + h * 0.6), Vector2(lx - 0.1, y + h * 0.53)], -0.13, -1.0)
		b.nur_fein = false


## Ein Fachwerkgeschoss in der Ebene z = 0 (b.m verschiebt für den Überstand)
static func fachwerk(b: StilMesh, w: float, y: float, eh: float, v: int, r: RandomNumberGenerator, holz: Color) -> void:
	var nn := Vector3(0, 0, -1)
	var nf := maxi(3, int(w / 1.45))
	var fw := w / nf
	var X := func(k: float) -> float: return -w * 0.5 + fw * k
	for k in nf:
		if k == 0 or k == nf - 1:
			continue
		StilHaus.fenster(b, X.call(k + 0.5), y + 1.0, fw * 0.62, 1.2, r, 0, (k + v) % 2 == 0)
	b.set_col(holz)
	balken(b, Vector3(-w * 0.5, y + 0.13, 0), Vector3(w * 0.5, y + 0.13, 0), nn, 0.28, 0.13)
	balken(b, Vector3(-w * 0.5, y + eh - 0.12, 0), Vector3(w * 0.5, y + eh - 0.12, 0), nn, 0.24, 0.13)
	for k in nf + 1:
		var x: float = clampf(X.call(k), -w * 0.5 + 0.1, w * 0.5 - 0.1)
		balken(b, Vector3(x, y + 0.2, 0), Vector3(x, y + eh - 0.2, 0), nn, 0.2)
	balken(b, Vector3(-w * 0.5, y + 0.88, 0), Vector3(w * 0.5, y + 0.88, 0), nn, 0.13)
	for k in nf:
		var x0: float = X.call(k) + 0.1
		var x1: float = X.call(k + 1) - 0.1
		var xm := (x0 + x1) * 0.5
		if k == 0 or k == nf - 1:
			# Eckfeld: lange Streben ("Mann")
			var in_x := x1 if k == 0 else x0
			var au_x := x0 if k == 0 else x1
			balken(b, Vector3(in_x, y + 0.28, 0), Vector3(au_x, y + eh * 0.62, 0), nn, 0.17)
			balken(b, Vector3(au_x, y + eh * 0.62, 0), Vector3(in_x, y + eh - 0.25, 0), nn, 0.15)
		else:
			match (v + k) % 3:
				0:
					balken(b, Vector3(x0, y + 0.28, 0), Vector3(x1, y + 0.82, 0), nn, 0.12)
					balken(b, Vector3(x0, y + 0.82, 0), Vector3(x1, y + 0.28, 0), nn, 0.12)
				1:
					for q: Array in [[Vector2(x0, y + 0.55), Vector2(xm, y + 0.84)], [Vector2(xm, y + 0.84), Vector2(x1, y + 0.55)], [Vector2(x1, y + 0.55), Vector2(xm, y + 0.27)], [Vector2(xm, y + 0.27), Vector2(x0, y + 0.55)]]:
						balken(b, Vector3(q[0].x, q[0].y, 0), Vector3(q[1].x, q[1].y, 0), nn, 0.1)
				2:
					balken(b, Vector3(x0, y + 0.28, 0), Vector3(xm, y + 0.84, 0), nn, 0.12)
					balken(b, Vector3(x1, y + 0.28, 0), Vector3(xm, y + 0.84, 0), nn, 0.12)


## Fachwerk im Giebeldreieck (Ebene z = 0), Breite w, Höhe h ab y
static func fachwerk_giebel(b: StilMesh, w: float, y: float, h: float, r: RandomNumberGenerator, holz: Color) -> void:
	var nn := Vector3(0, 0, -1)
	var hw := func(u: float) -> float: return w * 0.5 * (1.0 - pow(u, 1.0 / 1.22))
	b.set_col(holz)
	for u: float in [0.02, 0.4, 0.7]:
		var x: float = hw.call(u + 0.03)
		balken(b, Vector3(-x, y + u * h, 0), Vector3(x, y + u * h, 0), nn, 0.2, 0.12)
	for q: Array in [[0.0, 0.0, 0.4], [0.24, 0.0, 0.4], [-0.24, 0.0, 0.4], [0.0, 0.7, 0.96], [0.12, 0.4, 0.7], [-0.12, 0.4, 0.7]]:
		if absf(q[0]) < 0.01 and q[1] < 0.5:
			continue
		balken(b, Vector3(q[0] * w, y + q[1] * h, 0), Vector3(q[0] * w, y + q[2] * h, 0), nn, 0.17)
	for sx: float in [-1.0, 1.0]:
		balken(b, Vector3(sx * w * 0.25, y + 0.03 * h, 0), Vector3(sx * w * 0.36, y + 0.2 * h, 0), nn, 0.15)
		balken(b, Vector3(sx * w * 0.13, y + 0.42 * h, 0), Vector3(sx * w * 0.2, y + 0.55 * h, 0), nn, 0.13)
		balken(b, Vector3(0, y + 0.72 * h, 0), Vector3(sx * w * 0.09, y + 0.82 * h, 0), nn, 0.11)
	StilHaus.fenster(b, -w * 0.12, y + 0.09 * h, w * 0.15, 1.15, r, 0, true)
	StilHaus.fenster(b, w * 0.12, y + 0.09 * h, w * 0.15, 1.15, r, 0, true)
	StilHaus.fenster(b, 0, y + 0.46 * h, w * 0.14, 0.95, r)
	# Ortgangbretter
	b.set_col(CREME)
	for sx: float in [-1.0, 1.0]:
		for q in 5:
			var t0 := lerpf(-0.12, 1.0, q / 5.0)
			var t1 := lerpf(-0.12, 1.0, (q + 1) / 5.0)
			balken(b, Vector3(sx * w * 0.5 * (1.0 - t0), y + _dy(t0) * h - 0.02, -0.3), Vector3(sx * w * 0.5 * (1.0 - t1), y + _dy(t1) * h - 0.02, -0.3), nn, 0.26, 0.1)


# ---------- Schilder ----------
## Ausleger mit Zunftzeichen, quer zur Straße lesbar
static func ausleger(b: StilMesh, x: float, y: float, art: int) -> void:
	b.set_col(DUNKEL)
	b.tube(Vector3(x, y + 0.95, 0), Vector3(x, y + 0.95, -1.75), 0.045, 0.045, 5)
	b.tube(Vector3(x, y + 1.6, 0), Vector3(x, y + 0.98, -1.2), 0.035, 0.035, 5)
	b.nur_fein = true
	for q in 7:
		var a := q * 0.8
		b.ball(Vector3(x, y + 1.2 + sin(a) * 0.16, -0.45 + cos(a) * 0.16), Vector3(0.035, 0.05, 0.05), 4, 3)
	b.nur_fein = false
	var c := Vector3(x, y + 0.1, -1.15)
	b.tube(c + Vector3(0, 0.6, -0.3), c + Vector3(0, 0.85, -0.3), 0.02, 0.02, 4)
	b.tube(c + Vector3(0, 0.6, 0.3), c + Vector3(0, 0.85, 0.3), 0.02, 0.02, 4)
	match art % 5:
		0:   # Brezel
			b.set_col(Color("d98a3a"), LK)
			var pts: Array = []
			for q in 25:
				var t := q / 24.0 * TAU
				pts.append(c + Vector3(0.03 * sin(t * 3.0), 0.08 + 0.5 * cos(t) - 0.2 * cos(2.0 * t), 0.6 * sin(t) - 0.24 * sin(2.0 * t)))
			for q in 24:
				b.tube(pts[q], pts[q + 1], 0.1, 0.1, 6, false)
		1:   # Bierkrug
			b.set_col(Color("ffb52e"), LK)
			b.tube(c + Vector3(0, -0.5, 0), c + Vector3(0, 0.3, 0), 0.36, 0.34, 12)
			b.set_col(Color("fffaf0"))
			for q in 6:
				b.ball(c + Vector3(cos(q * 1.05) * 0.24, 0.38, sin(q * 1.05) * 0.24), Vector3(0.2, 0.18, 0.2), 7, 5)
			b.set_col(CREME, LK)
			for q in 6:
				var a0 := -PI * 0.5 + PI * q / 6.0
				var a1 := -PI * 0.5 + PI * (q + 1) / 6.0
				b.tube(c + Vector3(0, -0.1 + sin(a0) * 0.27, -0.34 - cos(a0) * 0.25), c + Vector3(0, -0.1 + sin(a1) * 0.27, -0.34 - cos(a1) * 0.25), 0.05, 0.05, 5, false)
		2:   # Uhr
			b.set_col(GOLD, LK)
			b.tube(c + Vector3(-0.1, 0, 0), c + Vector3(0.1, 0, 0), 0.6, 0.6, 18)
			b.set_col(Color("fffdf4"))
			b.tube(c + Vector3(-0.12, 0, 0), c + Vector3(0.12, 0, 0), 0.5, 0.5, 18)
			b.set_col(DUNKEL)
			b.box(c + Vector3(0, 0.15, 0), Vector3(0.28, 0.34, 0.05))
			b.box(c + Vector3(0, 0, -0.1), Vector3(0.28, 0.05, 0.24))
		3:   # Wappenschild mit Krone
			b.set_col(Color.WHITE, A)
			b.box(c + Vector3(0, 0.1, 0), Vector3(0.12, 0.75, 0.95), 0.05, true)
			b.tube(c + Vector3(-0.06, -0.24, 0), c + Vector3(0.06, -0.24, 0), 0.47, 0.47, 16)
			b.set_col(GOLD, LK)
			b.box(c + Vector3(0, -0.12, 0), Vector3(0.18, 0.14, 0.6), 0.03, true)
			for q in 3:
				b.tube(c + Vector3(0, -0.06, (q - 1) * 0.24), c + Vector3(0, 0.3, (q - 1) * 0.26), 0.09, 0.02, 5)
				b.ball(c + Vector3(0, 0.32, (q - 1) * 0.26), Vector3(0.06, 0.06, 0.06), 6, 4)
		4:   # Blume
			for q in 7:
				b.set_col(Color("ff5f8f") if q % 2 == 0 else Color("ff8fb3"))
				b.ball(c + Vector3(0, cos(q * TAU / 7) * 0.33, sin(q * TAU / 7) * 0.33), Vector3(0.09, 0.22, 0.22), 8, 6)
			b.set_col(GOLD)
			b.ball(c, Vector3(0.15, 0.2, 0.2), 8, 6)


# ---------- Häuser ----------
const N_HAUS := 14
## [Breite, Geschosse, Dach (0 Giebel, 1 Traufe, 2 Treppengiebel, 3 Schweifgiebel), Fachwerk, Erdgeschoss (0 Laden, 1 Lauben, 2 Wohnhaus, 3 Hoftor), Extra (0, 1 Gauben, 2 Erkerturm), Dachfarbe, Dachhöhe]
const HAUS := [
	[7.6, 3, 0, true, 0, 0, 0, 6.6],
	[9.2, 2, 1, true, 1, 1, 1, 5.6],
	[6.8, 3, 2, false, 0, 0, 0, 6.2],
	[8.6, 3, 0, true, 3, 0, 1, 7.2],
	[10.6, 3, 1, false, 0, 1, 0, 5.2],
	[7.2, 3, 3, false, 2, 0, 0, 6.4],
	[8.4, 3, 0, true, 0, 2, 0, 7.0],
	[9.6, 3, 1, true, 0, 1, 1, 5.4],
	[6.2, 4, 0, true, 2, 0, 0, 5.8],
	[11.4, 2, 1, true, 3, 1, 0, 5.8],
	[8.0, 3, 2, false, 1, 0, 1, 6.8],
	[7.4, 3, 0, true, 2, 0, 2, 6.4],
	[8.8, 3, 3, false, 0, 0, 2, 6.8],
	[7.8, 2, 0, true, 1, 0, 0, 7.0],
]


## flach: ohne tiefes Fundament, für Häuser auf dem Dach der Durchfahrt
static func haus(v: int, flach: bool = false) -> Dictionary:
	var key := ("burgh%d" if flach else "alth%d") % v
	if StilHaus._cache.has(key):
		return StilHaus._cache[key]
	var c: Array = HAUS[v]
	var w: float = c[0]
	var et: int = c[1]
	var dart: int = c[2]
	var fach: bool = c[3]
	var d := 10.0
	var gh := 3.5
	var eh := 2.9
	var h := gh + eh * (et - 1)
	var dh: float = c[7]
	var r := _rng(900 + v * 17)
	var b := StilMesh.new()
	var holz: Color = HOLZ[v % HOLZ.size()]
	var df: Array = [ROT, BRAUN, SCHIEFER][c[6]]
	var ueb := 0.32 if fach else 0.0      # Überstand je Geschoss
	# Erdgeschoss mit Fundament
	b.set_col(Color(0.96, 0.94, 0.92) if fach else Color.WHITE, W)
	var fu := 0.3 if flach else 4.0
	b.box(Vector3(0, (gh - fu) * 0.5, d * 0.5), Vector3(w, gh + fu, d), 0.08)
	b.set_col(STEIN_D)
	b.box(Vector3(0, (0.55 - fu) * 0.5, d * 0.5), Vector3(w + 0.14, 0.55 + fu, d + 0.14), 0.06)
	if fach or c[4] == 1:       # Natursteinecken
		b.set_col(STEIN)
		b.nur_fein = true
		for sx: float in [-1.0, 1.0]:
			for q in 5:
				b.box(Vector3(sx * (w * 0.5 - 0.24), 0.75 + q * 0.6, -0.02), Vector3(0.5 if q % 2 == 0 else 0.34, 0.5, 0.14), 0.04)
		b.nur_fein = false
	match int(c[4]):
		0:
			StilHaus.laden(b, 0, w - 1.0, gh - 0.75, r, v % 2 == 0)
			# Schild in Goldschrift
			b.set_col(holz if fach else Color("3a4a5e"))
			b.box(Vector3(0, gh - 0.42, -0.1), Vector3(w - 0.7, 0.62, 0.2), 0.05, true)
			b.nur_fein = true
			b.set_col(Color("ffe3a0"), N, 0.9)
			StilHaus.schrift(b, LAEDEN[(v * 5 + 1) % LAEDEN.size()], Vector3(0, gh - 0.42, -0.23), 0.42)
			b.nur_fein = false
			StilHaus.markise(b, 0, gh - 0.78, w - 0.9, 1.15, 0.45)
		1:
			# Laubengang: Bögen vor dunkler, warm beleuchteter Tiefe
			var nb := maxi(2, int(w / 2.9))
			var bw := w / nb
			b.set_col(STEIN)
			b.box(Vector3(0, gh * 0.5, -0.06), Vector3(w + 0.04, gh, 0.12))
			for k in nb:
				var x := -w * 0.5 + bw * (k + 0.5)
				b.set_col(STEIN.lightened(0.25))
				b.poly(StilMesh.bogen(x, 0, bw - 0.45, 1.55, 10), -0.14, -1.0)
				b.set_col(Color("5a3f4a"))
				b.poly(StilMesh.bogen(x, 0, bw - 0.85, 1.55, 10), -0.17, -1.0)
				b.set_col(Color("ffcf8a"), N, 0.8)
				b.poly(StilMesh.bogen(x, 0.5, bw - 1.7, 1.0, 8), -0.19, -1.0)
				b.nur_fein = true
				b.set_col(Color("5a3f4a"))
				b.box(Vector3(x, 1.3, -0.2), Vector3(0.07, 2.2, 0.04))
				b.box(Vector3(x, 1.5, -0.2), Vector3(bw - 1.6, 0.07, 0.04))
				b.set_col(STEIN_D)
				b.box(Vector3(x, 3.1 if bw < 3.6 else 3.35, -0.2), Vector3(0.4, 0.5, 0.2), 0.05, true)
				b.nur_fein = false
		2:
			var tx := -w * 0.22 if v % 2 == 0 else w * 0.22
			StilHaus.tuer(b, tx, 1.35, 2.3)
			StilHaus.fenster(b, -tx, 0.95, 1.25, 1.45, r, 0, true)
			_laden_fl(b, -tx, 0.95, 1.25, 1.45)
			b.set_col(DUNKEL)
			b.tube(Vector3(tx + 1.1, 2.7, 0), Vector3(tx + 1.1, 2.75, -0.5), 0.03, 0.03, 5)
			b.set_col(Color("ffdf9a"), N, 2.0)
			b.box(Vector3(tx + 1.1, 2.45, -0.5), Vector3(0.24, 0.36, 0.24), 0.05, true)
			# Rosen klettern um die Tür
			for q in 22:
				var a := PI * q / 21.0
				var p := Vector3(tx + cos(a) * 1.05, 1.5 + sin(a) * 1.35, -0.12)
				if q < 5 or q > 16:
					p = Vector3(tx + (1.05 if q < 5 else -1.05), 0.3 + (q if q < 5 else 21 - q) * 0.3, -0.12)
				b.set_col(Color("4f9a48").lightened(r.randf() * 0.15), L)
				b.ball(p, Vector3(0.2, 0.2, 0.13), 6, 4)
				b.nur_fein = true
				b.set_col(Color("ff5f86") if q % 3 != 0 else Color("fff0f3"), L)
				b.ball(p + Vector3(r.randf_range(-0.08, 0.08), 0.06, -0.13), Vector3(0.09, 0.09, 0.07), 5, 4)
				b.nur_fein = false
		3:
			# Hoftor mit Rundbogen, daneben ein Fenster
			b.set_col(STEIN)
			b.poly(StilMesh.bogen(-w * 0.16, 0, 3.7, 1.35, 12), -0.05, -1.0)
			b.set_col(Color("8a4f2e"))
			b.poly(StilMesh.bogen(-w * 0.16, 0, 3.1, 1.35, 12), -0.09, -1.0)
			b.nur_fein = true
			b.set_col(Color("6e3c22"))
			for q in 9:
				b.box(Vector3(-w * 0.16 - 1.4 + q * 0.35, 1.2, -0.1), Vector3(0.04, 2.4, 0.03))
			b.set_col(DUNKEL)
			for sy: float in [0.6, 1.9]:
				b.box(Vector3(-w * 0.16, sy, -0.12), Vector3(2.9, 0.1, 0.05))
			b.nur_fein = false
			StilHaus.fenster(b, w * 0.29, 1.0, 1.3, 1.3, r, 0, true)
			_laden_fl(b, w * 0.29, 1.0, 1.3, 1.3)
	# Obergeschosse
	var zf := 0.0
	for e in range(1, et):
		var y := gh + eh * (e - 1)
		zf = -ueb * e
		b.m = Transform3D.IDENTITY
		b.set_col(Color.WHITE, W)
		b.box(Vector3(0, y + eh * 0.5, (d + zf) * 0.5), Vector3(w, eh, d - zf), 0.03, true)
		b.m = Transform3D(Basis.IDENTITY, Vector3(0, 0, zf))
		if fach:
			fachwerk(b, w, y, eh, v + e, r, holz)
			b.nur_fein = true
			b.set_col(holz.darkened(0.15))
			var nk := int(w / 0.75)
			for k in nk:      # Balkenköpfe unter dem Überstand
				b.box(Vector3(-w * 0.5 + w * (k + 0.5) / nk, y - 0.1, 0.12), Vector3(0.2, 0.2, 0.42), 0.0, true)
			b.nur_fein = false
		else:
			var nf := maxi(2, int(w / 2.3))
			for k in nf:
				var x := -w * 0.5 + w * (k + 0.5) / nf
				StilHaus.fenster(b, x, y + 0.75, 1.0, 1.5, r, 0, e == 1 or (k + e) % 2 == 0)
				_laden_fl(b, x, y + 0.75, 1.0, 1.5)
			b.set_col(CREME)
			b.box(Vector3(0, y + 0.02, -0.06), Vector3(w + 0.02, 0.2, 0.24), 0.05, true)
	b.m = Transform3D.IDENTITY
	# Seiten und Rückseite: schlichte Balken und Fenster
	for sx: float in [-1.0, 1.0]:
		for e in range(1, et):
			var y := gh + eh * (e - 1)
			var xx := sx * w * 0.5
			if fach:
				b.set_col(holz)
				balken(b, Vector3(xx, y + 0.12, 0), Vector3(xx, y + 0.12, d), Vector3(sx, 0, 0), 0.24)
				for z: float in [0.1, 3.3, 6.6, 9.9]:
					balken(b, Vector3(xx, y, z), Vector3(xx, y + eh, z), Vector3(sx, 0, 0), 0.2)
				balken(b, Vector3(xx, y + 0.2, 3.2), Vector3(xx, y + eh - 0.1, 0.3), Vector3(sx, 0, 0), 0.16)
				balken(b, Vector3(xx, y + 0.2, 6.8), Vector3(xx, y + eh - 0.1, 9.7), Vector3(sx, 0, 0), 0.16)
			b.set_col(Color.WHITE, G, r.randf())
			b.quad(Vector3(xx + sx * 0.03, y + 0.9, 4.4), Vector3(xx + sx * 0.03, y + 0.9, 5.5), Vector3(xx + sx * 0.03, y + 2.2, 5.5), Vector3(xx + sx * 0.03, y + 2.2, 4.4), Vector3(sx, 0, 0))
	for e in et:
		for x: float in [-w * 0.27, w * 0.27]:
			var y := 1.0 if e == 0 else gh + eh * (e - 1) + 0.9
			b.set_col(CREME)
			b.quad(Vector3(x - 0.62, y - 0.12, d + 0.02), Vector3(x + 0.62, y - 0.12, d + 0.02), Vector3(x + 0.62, y + 1.42, d + 0.02), Vector3(x - 0.62, y + 1.42, d + 0.02), Vector3(0, 0, 1))
			b.set_col(Color.WHITE, G, r.randf())
			b.quad(Vector3(x - 0.5, y, d + 0.04), Vector3(x + 0.5, y, d + 0.04), Vector3(x + 0.5, y + 1.3, d + 0.04), Vector3(x - 0.5, y + 1.3, d + 0.04), Vector3(0, 0, 1))
	# Dach
	if dart == 1:
		b.m = Transform3D(Basis.IDENTITY, Vector3(0, 0, zf))
		dach(b, w + 0.16, h, d - zf, dh, df, r, 0.55)
		b.set_col(Color.WHITE, W)
		for sx: float in [-1.0, 1.0]:
			giebelwand(b, sx * w * 0.5, sx, h, d - zf, dh)
		b.set_col(CREME)
		b.box(Vector3(0, h - 0.08, -0.1), Vector3(w, 0.2, 0.3), 0.05, true)
		if c[5] == 1:
			var ng := 2 if w < 10.0 else 3
			for k in ng:
				var x := -w * 0.5 + w * (k + 0.5) / ng
				b.m = Transform3D(Basis.IDENTITY, Vector3(x, 0, zf + 1.0))
				b.set_col(Color.WHITE, W)
				b.box(Vector3(0, h + 1.35, 1.2), Vector3(1.5, 1.5, 2.4), 0.03)
				b.tri(Vector3(-0.75, h + 2.1, 0), Vector3(0.75, h + 2.1, 0), Vector3(0, h + 3.0, 0), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1))
				StilHaus.fenster(b, 0, h + 0.95, 0.8, 0.95, r, 0, true)
				b.m = b.m * _quer(1.5, 1.3)
				dach(b, 2.9, h + 2.1, 1.5, 0.95, df, r, 0.22)
		b.m = Transform3D.IDENTITY
	else:
		var vorn := zf - (0.32 if dart == 0 else -0.45)      # Dachüberstand vorn, bei Schmuckgiebeln dahinter
		var len := d + 0.2 - vorn
		b.m = _quer(w, (d + 0.2 + vorn) * 0.5)
		dach(b, len, h, w, dh, df, r, 0.3)
		b.m = Transform3D.IDENTITY
		b.set_col(Color.WHITE, W)
		b.m = _quer(w, 0)
		giebelwand(b, -d, -1.0, h, w, dh)
		if dart == 0:
			giebelwand(b, -zf, 1.0, h, w, dh)
		b.m = Transform3D(Basis.IDENTITY, Vector3(0, 0, zf))
		if dart == 0:
			fachwerk_giebel(b, w, h, dh, r, holz)
		elif dart == 2:
			var st := 5
			var sh := (dh + 0.7) / st
			for q in st:
				var sw := w * (1.0 - q / float(st)) + 0.5
				b.set_col(Color.WHITE, W)
				b.box(Vector3(0, h + sh * (q + 0.5), 0.2), Vector3(sw, sh + 0.02, 0.5), 0.03)
				b.set_col(CREME)
				for sx: float in [-1.0, 1.0]:
					var br := w / st * 0.5 + 0.3 if q < st - 1 else sw * 0.5 + 0.1
					b.box(Vector3(sx * (sw * 0.5 - br * 0.5 + 0.1), h + sh * (q + 1) + 0.06, 0.2), Vector3(br, 0.2, 0.7), 0.05, true)
			b.set_col(GOLD, LK)
			b.ball(Vector3(0, h + sh * st + 0.45, 0.2), Vector3(0.26, 0.3, 0.26), 9, 7)
			for x: float in [-w * 0.2, w * 0.2]:
				StilHaus.fenster(b, x, h + 0.5, 0.95, 1.15, r, 0, false, true)
			StilHaus.fenster(b, 0, h + sh * 1.9, 0.95, 1.1, r, 0, false, true)
			b.set_col(CREME)
			b.poly(_kreis(0, h + sh * 3.6, 0.5, 14), -0.08, -1.0)
			b.set_col(Color.WHITE, A)
			b.poly(_kreis(0, h + sh * 3.6, 0.36, 14), -0.11, -1.0)
		else:
			var kurve: Array = [Vector2(0.5, 0.0), Vector2(0.52, 0.14), Vector2(0.47, 0.24), Vector2(0.36, 0.3), Vector2(0.35, 0.44), Vector2(0.36, 0.54), Vector2(0.28, 0.62), Vector2(0.2, 0.66), Vector2(0.19, 0.8), Vector2(0.17, 0.9), Vector2(0.1, 0.99), Vector2(0.0, 1.03)]
			var gho := dh + 0.8
			for q in kurve.size() - 1:
				var p: Vector2 = kurve[q]
				var p2: Vector2 = kurve[q + 1]
				b.set_col(Color.WHITE, W)
				b.quad(Vector3(-p.x * w, h + p.y * gho, -0.06), Vector3(p.x * w, h + p.y * gho, -0.06), Vector3(p2.x * w, h + p2.y * gho, -0.06), Vector3(-p2.x * w, h + p2.y * gho, -0.06), Vector3(0, 0, -1))
				b.quad(Vector3(-p.x * w, h + p.y * gho, 0.45), Vector3(p.x * w, h + p.y * gho, 0.45), Vector3(p2.x * w, h + p2.y * gho, 0.45), Vector3(-p2.x * w, h + p2.y * gho, 0.45), Vector3(0, 0, 1))
				b.set_col(CREME)
				for sx: float in [-1.0, 1.0]:
					b.tube(Vector3(sx * p.x * w, h + p.y * gho, 0.18), Vector3(sx * p2.x * w, h + p2.y * gho, 0.18), 0.3, 0.3, 6)
			for q: Array in [[0.3, 0.52], [0.64, 0.24]]:
				b.box(Vector3(0, h + q[0] * gho, -0.12), Vector3(w * (q[1] + 0.2), 0.2, 0.25), 0.05, true)
			b.set_col(GOLD, LK)
			b.ball(Vector3(0, h + 1.12 * gho, 0.18), Vector3(0.26, 0.34, 0.26), 9, 7)
			for x: float in [-w * 0.2, w * 0.2]:
				StilHaus.fenster(b, x, h + 0.35, 0.9, 1.2, r, 0, true)
			StilHaus.fenster(b, 0, h + 0.36 * gho, 0.95, 1.2, r, 0, false, true)
			b.set_col(CREME)
			b.poly(_kreis(0, h + 0.78 * gho, 0.42, 14), -0.09, -1.0)
			b.set_col(Color.WHITE, G, 0.3)
			b.poly(_kreis(0, h + 0.78 * gho, 0.3, 14), -0.12, -1.0)
		b.m = Transform3D.IDENTITY
	if c[5] == 2:
		_erkerturm(b, w * 0.5 - 1.25, zf - 0.25, gh + 0.1, h + 1.6, r, holz)
	StilHaus.kamin(b, w * 0.22, h + dh * 0.45, d * 0.72)
	if c[4] != 1:
		ausleger(b, -w * 0.5 + 0.5, gh + 0.35, v)
	StilHaus._cache[key] = {"mesh": b.done(), "w": w, "d": d, "h": h, "dh": dh, "dart": dart, "key": key}
	return StilHaus._cache[key]


static func _kreis(x: float, y: float, r: float, seg: int) -> Array:
	var o: Array = []
	for i in seg:
		o.append(Vector2(x + cos(i * TAU / seg) * r, y + sin(i * TAU / seg) * r))
	return o


static func _erkerturm(b: StilMesh, x: float, z: float, y0: float, y1: float, r: RandomNumberGenerator, holz: Color) -> void:
	var o := Vector3(x, 0, z)
	b.set_col(STEIN)
	b.lathe(o, [Vector2(0.1, y0 - 1.1), Vector2(0.7, y0 - 0.6), Vector2(1.25, y0)], 8)
	b.set_col(Color.WHITE, W)
	b.lathe(o, [Vector2(1.2, y0), Vector2(1.2, y1)], 8)
	b.set_col(holz)
	for y: float in [y0 + 0.08, y0 + (y1 - y0) * 0.5, y1 - 0.08]:
		b.lathe(o, [Vector2(1.2, y - 0.12), Vector2(1.29, y - 0.12), Vector2(1.29, y + 0.12), Vector2(1.2, y + 0.12)], 8)
	for k in 8:
		var a := k * TAU / 8
		b.tube(o + Vector3(cos(a) * 1.2, y0, sin(a) * 1.2), o + Vector3(cos(a) * 1.2, y1, sin(a) * 1.2), 0.09, 0.09, 4, false)
		var am := a + TAU / 16
		var n := Vector3(cos(am), 0, sin(am))
		if n.z > 0.3:
			continue
		var q := Vector3(-n.z, 0, n.x) * 0.3
		for e in 2:
			var yy := y0 + 0.7 + e * (y1 - y0) * 0.5
			var p := o + n * 1.14
			b.set_col(CREME)
			b.quad(p - q * 1.25 + Vector3(0, yy - 0.08, 0), p + q * 1.25 + Vector3(0, yy - 0.08, 0), p + q * 1.25 + Vector3(0, yy + 1.4, 0), p - q * 1.25 + Vector3(0, yy + 1.4, 0), n)
			b.set_col(Color.WHITE, G, r.randf())
			p += n * 0.03
			b.quad(p - q + Vector3(0, yy, 0), p + q + Vector3(0, yy, 0), p + q + Vector3(0, yy + 1.3, 0), p - q + Vector3(0, yy + 1.3, 0), n)
	kegeldach(b, o + Vector3(0, y1, 0), 1.2, 4.6, SCHIEFER, r, 12)


## Spitzes Turmdach mit ausgestellter Traufe und Ziegelringen
static func kegeldach(b: StilMesh, o: Vector3, rad: float, h: float, farben: Array, r: RandomNumberGenerator, seg: int = 16) -> void:
	var nr := clampi(int(h / 0.8), 4, 14)
	for q in nr:
		var t0 := q / float(nr)
		var t1 := (q + 1) / float(nr)
		var f := func(t: float) -> float: return rad * (1.0 - t) + rad * 0.35 * pow(1.0 - t, 5.0)
		b.set_col(farben[(q + r.randi()) % farben.size()])
		b.lathe(o, [Vector2(f.call(t0) + 0.06, t0 * h - 0.02), Vector2(f.call(t1), t1 * h)], seg)
	b.set_col(GOLD, LK)
	b.tube(o + Vector3(0, h - 0.1, 0), o + Vector3(0, h + maxf(0.8, rad * 0.5), 0), 0.05, 0.03, 5)
	b.ball(o + Vector3(0, h + 0.15, 0), Vector3.ONE * maxf(0.16, rad * 0.09), 9, 7)


static func fahne(b: StilMesh, o: Vector3, l: float, h: float) -> void:
	StilNatur._fahne(b, o, l, h)


## Zifferblatt in der Ebene z (Normale -z)
static func uhr(b: StilMesh, x: float, y: float, z: float, rad: float) -> void:
	b.set_col(GOLD, LK)
	b.poly(_kreis(x, y, rad, 28), z - 0.05, -1.0)
	b.set_col(Color("27407a"))
	b.poly(_kreis(x, y, rad * 0.88, 28), z - 0.09, -1.0)
	b.set_col(Color("fff2cf"), N, 0.8)
	b.poly(_kreis(x, y, rad * 0.6, 24), z - 0.12, -1.0)
	b.set_col(GOLD, LK)
	for k in 12:
		var a := k * TAU / 12
		var q := Vector3(x + sin(a) * rad * 0.74, y + cos(a) * rad * 0.74, z - 0.1)
		balken(b, q - Vector3(sin(a), cos(a), 0) * rad * 0.09, q + Vector3(sin(a), cos(a), 0) * rad * 0.09, Vector3(0, 0, -1), rad * 0.06, 0.04)
	b.set_col(DUNKEL)
	balken(b, Vector3(x, y, z - 0.13), Vector3(x + rad * 0.36, y + rad * 0.24, z - 0.13), Vector3(0, 0, -1), rad * 0.09, 0.04)
	balken(b, Vector3(x, y, z - 0.13), Vector3(x - rad * 0.14, y + rad * 0.68, z - 0.13), Vector3(0, 0, -1), rad * 0.07, 0.05)


# ---------- Münster ----------
## Breite 30, Tiefe 58, Türme 62 m hoch. Buntes Rautendach, Fensterrose, Strebebögen
static func muenster() -> ArrayMesh:
	return _hol("muenster", func(b: StilMesh) -> void:
		var r := _rng(77)
		var st := Color("efc9a4")
		var st2 := Color("d9a184")
		var hell := Color("fff0d9")
		var glas := [Color("3f7be0"), Color("e0456f"), Color("ffb52e"), Color("35b08a"), Color("8a55d6")]
		# Langhaus und Seitenschiffe
		b.set_col(st)
		b.box(Vector3(0, 9.5, 32), Vector3(14, 25, 50), 0.2)
		b.box(Vector3(0, 3.5, 32), Vector3(26, 13, 48), 0.2)
		b.set_col(st2)
		b.box(Vector3(0, 0.2, 31), Vector3(27, 1.6, 51), 0.2)
		# Pultdächer der Seitenschiffe
		for sx: float in [-1.0, 1.0]:
			b.set_col(SCHIEFER[0])
			b.quad(Vector3(sx * 13.6, 9.7, 8), Vector3(sx * 13.6, 9.7, 56.3), Vector3(sx * 7, 14.2, 56.3), Vector3(sx * 7, 14.2, 8), Vector3(sx * 0.6, 1, 0).normalized())
			for k in 7:
				var z := 11.0 + k * 7.2
				# Strebepfeiler mit Fiale und Strebebogen
				b.set_col(st2)
				b.box(Vector3(sx * 14.0, 6.0, z), Vector3(2.4, 14, 1.5), 0.12)
				b.set_col(hell)
				b.box(Vector3(sx * 14.0, 13.1, z), Vector3(2.7, 0.4, 1.8), 0.06, true)
				b.tube(Vector3(sx * 14.0, 13.2, z), Vector3(sx * 14.0, 17.8, z), 0.75, 0.0, 4)
				b.set_col(st)
				var vor := Vector3(sx * 13.6, 12.4, z)
				for q in 5:
					var t := (q + 1) / 5.0
					var p := Vector3(sx * lerpf(13.6, 7.0, t), 12.4 + sin(t * PI * 0.5) * 6.0, z)
					b.tube(vor, p, 0.38, 0.38, 5, false)
					vor = p
				if k == 6:
					continue
				# Spitzbogenfenster, oben und unten
				var zz := z + 3.6
				b.m = Transform3D(Basis(Vector3.UP, -PI * 0.5 * sx), Vector3(sx * 13.0, 0, zz))
				b.set_col(hell)
				b.poly(spitz(0, 2.2, 3.0, 2.6), -0.04, -1.0)
				b.set_col(glas[k % 5], N, 0.6)
				b.poly(spitz(-0.62, 2.5, 1.05, 2.6), -0.08, -1.0)
				b.set_col(glas[(k + 2) % 5], N, 0.6)
				b.poly(spitz(0.62, 2.5, 1.05, 2.6), -0.08, -1.0)
				b.m = Transform3D(Basis(Vector3.UP, -PI * 0.5 * sx), Vector3(sx * 7.0, 0, zz))
				b.set_col(hell)
				b.poly(spitz(0, 15.0, 2.6, 3.2), -0.04, -1.0)
				b.set_col(glas[(k + 1) % 5], N, 0.6)
				b.poly(spitz(0, 15.3, 1.9, 3.1), -0.08, -1.0)
				b.m = Transform3D.IDENTITY
		# Rautendach aus bunten, glasierten Ziegeln
		var dh := 14.0
		var nx := 34
		var ny := 14
		for sx: float in [-1.0, 1.0]:
			var nn := Vector3(sx * dh, 7.4, 0).normalized()
			for i in nx:
				for j in ny:
					var u := (i + 0.5) / nx * 8.5
					var w2 := (j + 0.5) / ny * 3.5
					var ra := absf(fposmod(u, 1.0) - 0.5) + absf(fposmod(w2, 1.0) - 0.5)
					var f: Color = Color("2f8f6a") if ra < 0.2 else (Color("ffc23d") if ra < 0.36 else (Color("c8452f") if ra < 0.64 else (Color("fff0c9") if ra < 0.76 else Color("37508f"))))
					b.set_col(f, LK)
					var z0 := 7.5 + 50.0 * i / nx
					var z1 := 7.5 + 50.0 * (i + 1) / nx
					var t0 := float(j) / ny
					var t1 := float(j + 1) / ny
					b.quad(Vector3(sx * 7.6 * (1 - t0), 21.6 + dh * t0, z0), Vector3(sx * 7.6 * (1 - t0), 21.6 + dh * t0, z1), Vector3(sx * 7.6 * (1 - t1), 21.6 + dh * t1, z1), Vector3(sx * 7.6 * (1 - t1), 21.6 + dh * t1, z0), nn)
		b.set_col(st)
		b.tri(Vector3(-7, 21.6, 57), Vector3(7, 21.6, 57), Vector3(0, 35.2, 57), Vector3.BACK, Vector3.BACK, Vector3.BACK)
		b.set_col(GOLD, LK)
		for k in 25:
			b.ball(Vector3(0, 35.8, 8.5 + k * 2.0), Vector3(0.22, 0.4, 0.22), 6, 4)
		# Dachreiter
		b.set_col(SCHIEFER[1])
		b.lathe(Vector3(0, 34, 42), [Vector2(1.6, 0), Vector2(1.4, 5), Vector2(1.9, 5.2)], 8)
		kegeldach(b, Vector3(0, 39.2, 42), 1.5, 11, SCHIEFER, r, 8)
		# Westfassade
		b.set_col(st)
		b.box(Vector3(0, 12.5, 4), Vector3(12, 31, 8), 0.2)
		b.tri(Vector3(-6, 28, 0), Vector3(6, 28, 0), Vector3(0, 38, 0), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
		b.set_col(hell)
		for sx: float in [-1.0, 1.0]:
			b.tube(Vector3(sx * 6, 28, 0), Vector3(0, 38.2, 0), 0.3, 0.3, 6)
			for k in 5:
				b.ball(Vector3(sx * 6 * (1 - k / 5.0), 28.4 + 10 * k / 5.0, 0), Vector3(0.36, 0.5, 0.36), 6, 4)
		b.box(Vector3(0, 28, -0.1), Vector3(12, 0.6, 0.8), 0.1, true)
		b.box(Vector3(0, 13, -0.1), Vector3(12.2, 0.6, 0.8), 0.1, true)
		# Fensterrose
		b.set_col(hell)
		b.poly(_kreis(0, 20.4, 5.1, 36), -0.12, -1.0)
		b.set_col(st2)
		b.poly(_kreis(0, 20.4, 4.6, 36), -0.18, -1.0)
		for ring in 2:
			var nk := 12 if ring == 0 else 6
			for k in nk:
				var a := k * TAU / nk
				var rr := 3.4 if ring == 0 else 1.7
				b.set_col(glas[(k + ring * 2) % 5], N, 1.1)
				b.poly(_kreis(sin(a) * rr, 20.4 + cos(a) * rr, 0.86 if ring == 0 else 0.76, 12), -0.24, -1.0)
		b.set_col(GOLD, N, 1.1)
		b.poly(_kreis(0, 20.4, 0.9, 14), -0.26, -1.0)
		# Portale mit gestuften Gewänden
		for q: Array in [[0.0, 4.4, 4.4], [-11.0, 3.2, 3.4], [11.0, 3.2, 3.4]]:
			for k in 4:
				b.set_col([hell, st2, hell, Color("7a3f2a")][k])
				b.poly(spitz(q[0], 0, q[1] + 2.4 - k * 0.8, q[2] - 0.4), -0.6 + k * 0.02 - (0.12 * k if q[0] == 0.0 else 0.12 * k), -1.0)
			b.set_col(hell)
			var gy: float = q[2] + q[1] + 2.2
			for sx: float in [-1.0, 1.0]:
				b.tube(Vector3(q[0] + sx * (q[1] * 0.5 + 1.8), q[2] + 1.0, -0.7), Vector3(q[0], gy + 3.4, -0.7), 0.24, 0.24, 6)
			b.set_col(GOLD, LK)
			b.ball(Vector3(q[0], gy + 3.8, -0.7), Vector3(0.35, 0.45, 0.35), 8, 6)
			b.nur_fein = true
			b.set_col(Color("5a2d1e"))
			b.box(Vector3(q[0], (q[2] + 1.5) * 0.5, -1.05), Vector3(0.08, q[2] + 1.6, 0.06))
			b.nur_fein = false
		b.set_col(STEIN_D)
		for k in 4:
			b.box(Vector3(0, 0.12 - k * 0.0 + (3 - k) * 0.16, -1.2 - k * 0.55), Vector3(30 + k * 1.2, 0.34, 1.6), 0.05)
		# Zwei Türme
		for sx: float in [-1.0, 1.0]:
			var tx := sx * 11.0
			b.set_col(st)
			b.box(Vector3(tx, 17.0, 5), Vector3(9.6, 42, 9.6), 0.25)
			b.set_col(st2)
			for cx: float in [-1.0, 1.0]:
				for cz: float in [-1.0, 1.0]:
					b.box(Vector3(tx + cx * 4.8, 16.0, 5 + cz * 4.8), Vector3(1.6, 40, 1.6), 0.15)
					b.set_col(hell)
					b.tube(Vector3(tx + cx * 4.8, 36, 5 + cz * 4.8), Vector3(tx + cx * 4.8, 43, 5 + cz * 4.8), 0.95, 0.0, 6)
					b.set_col(st2)
			b.set_col(hell)
			for y: float in [13.0, 25.0, 37.8]:
				b.box(Vector3(tx, y, 5), Vector3(10.6, 0.7, 10.6), 0.12, true)
			for q in 4:
				b.m = Transform3D(Basis(Vector3.UP, q * PI * 0.5), Vector3(tx, 0, 5))
				for x: float in [-1.9, 1.9]:
					b.set_col(hell)
					b.poly(spitz(x, 27.0, 2.9, 5.4), -4.86, -1.0)
					b.set_col(Color("4a3550"))
					b.poly(spitz(x, 27.3, 2.1, 5.3), -4.92, -1.0)
					b.nur_fein = true
					b.set_col(STEIN_D)
					for k in 5:
						b.box(Vector3(x, 28.0 + k * 1.0, -4.97), Vector3(2.0, 0.22, 0.1))
					b.nur_fein = false
					if q != 0 or true:
						b.set_col(hell)
						b.poly(spitz(x, 15.0, 2.2, 5.0), -4.86, -1.0)
						b.set_col(glas[(q + int(x)) % 5], N, 0.6)
						b.poly(spitz(x, 15.3, 1.5, 4.9), -4.92, -1.0)
				if q == 0:
					uhr(b, 0, 22.8, -4.95, 2.0)
			b.m = Transform3D.IDENTITY
			# Achteck und Helm mit Krabben
			b.set_col(st)
			b.lathe(Vector3(tx, 38, 5), [Vector2(4.0, 0), Vector2(3.8, 6.5), Vector2(4.3, 6.8), Vector2(4.3, 7.4)], 8)
			for k in 8:
				var a := (k + 0.5) * TAU / 8
				b.m = Transform3D(Basis(Vector3.UP, a), Vector3(tx, 0, 5))
				b.set_col(Color("4a3550"))
				b.poly(spitz(0, 39.2, 1.4, 3.0), -3.72, -1.0)
			b.m = Transform3D.IDENTITY
			for q in 9:
				var t0 := q / 9.0
				var t1 := (q + 1) / 9.0
				b.set_col(hell if q % 2 == 0 else st2)
				b.lathe(Vector3(tx, 45.2, 5), [Vector2(3.7 * (1 - t0) + 0.1, t0 * 21), Vector2(3.7 * (1 - t1) + 0.06, t1 * 21)], 8)
				b.set_col(hell)
				for k in 8:
					var a := k * TAU / 8
					var rr := 3.8 * (1 - t0) + 0.15
					b.ball(Vector3(tx + cos(a) * rr, 45.4 + t0 * 21, 5 + sin(a) * rr), Vector3(0.24, 0.36, 0.24), 5, 4)
			b.set_col(GOLD, LK)
			b.ball(Vector3(tx, 66.4, 5), Vector3(0.5, 0.6, 0.5), 9, 7)
			b.box(Vector3(tx, 68.2, 5), Vector3(0.2, 3.0, 0.2))
			b.box(Vector3(tx, 68.6, 5), Vector3(1.5, 0.2, 0.2))
	)


## Rathaus: Lauben, Treppengiebel, Balkon, Uhr und Türmchen. Breite 18, Tiefe 14
static func rathaus() -> ArrayMesh:
	return _hol("rathaus", func(b: StilMesh) -> void:
		var r := _rng(31)
		var rot := Color("d8604a")
		b.set_col(rot)
		b.box(Vector3(0, 6.0, 7), Vector3(18, 16, 14), 0.12)
		b.set_col(STEIN)
		b.box(Vector3(0, 2.2, -0.05), Vector3(18.2, 4.4, 0.3), 0.05)
		for k in 5:
			var x := -7.2 + k * 3.6
			b.set_col(CREME)
			b.poly(spitz(x, 0, 3.1, 1.6), -0.24, -1.0)
			b.set_col(Color("5a3f4a"))
			b.poly(spitz(x, 0, 2.5, 1.6), -0.28, -1.0)
			b.set_col(Color("ffcf8a"), N, 0.8)
			b.poly(spitz(x, 0.6, 1.6, 1.2), -0.3, -1.0)
		for y: float in [4.7, 9.4, 14.0]:
			b.set_col(CREME)
			b.box(Vector3(0, y, -0.1), Vector3(18.4, 0.4, 0.6), 0.08, true)
		for e in 2:
			for k in 6:
				var x := -7.5 + k * 3.0
				var y := 5.6 + e * 4.6
				b.set_col(CREME)
				b.box(Vector3(x, y + 1.3, -0.02), Vector3(2.1, 3.0, 0.16), 0.04)
				for q: float in [-0.5, 0.5]:
					StilHaus._glas(b, x + q, y + 0.1, 0.82, 1.5, -0.12, r)
					StilHaus._glas(b, x + q, y + 1.75, 0.82, 0.75, -0.12, r)
		# Balkon mit Blumen und Fahnen
		b.set_col(CREME)
		b.box(Vector3(0, 5.0, -1.0), Vector3(7.5, 0.35, 2.0), 0.08, true)
		b.box(Vector3(0, 5.95, -1.9), Vector3(7.5, 0.16, 0.2), 0.04, true)
		for k in 13:
			b.tube(Vector3(-3.6 + k * 0.6, 5.1, -1.9), Vector3(-3.6 + k * 0.6, 5.9, -1.9), 0.09, 0.09, 6)
		for k in 15:
			b.set_col([Color("ff5f86"), Color("ffd23f"), Color("ffffff")][k % 3], L)
			b.ball(Vector3(-3.6 + k * 0.52, 6.15, -2.0), Vector3(0.28, 0.24, 0.26), 6, 4)
		for x: float in [-7.8, -4.6, 4.6, 7.8]:
			b.set_col(DUNKEL)
			b.tube(Vector3(x, 8.6, 0), Vector3(x, 10.4, -2.4), 0.05, 0.05, 5)
			b.set_col(Color.WHITE, A)
			b.quad(Vector3(x - 0.65, 10.1, -2.3), Vector3(x + 0.65, 10.1, -2.3), Vector3(x + 0.65, 6.9, -2.3), Vector3(x - 0.65, 6.9, -2.3), Vector3(0, 0, -1))
			b.set_col(GOLD)
			b.poly(_kreis(x, 8.7, 0.38, 12), -2.33, -1.0)
		# Dach mit Rautenmuster-Farben und Treppengiebel vorn
		b.m = _quer(18, 7.4)
		dach(b, 13.6, 14, 18, 10.5, ROT, r, 0.4)
		b.m = Transform3D.IDENTITY
		var st := 7
		for q in st:
			var sw := 18.0 * (1.0 - q / float(st)) + 0.6
			var sh := 11.4 / st
			b.set_col(rot)
			b.box(Vector3(0, 14 + sh * (q + 0.5), 0.3), Vector3(sw, sh + 0.02, 0.7), 0.04)
			b.set_col(CREME)
			for sx: float in [-1.0, 1.0]:
				b.box(Vector3(sx * (sw * 0.5 - 0.65), 14 + sh * (q + 1) + 0.1, 0.3), Vector3(1.6, 0.26, 1.0), 0.06, true)
				b.tube(Vector3(sx * (sw * 0.5 - 0.35), 14 + sh * (q + 1) + 0.2, 0.3), Vector3(sx * (sw * 0.5 - 0.35), 14 + sh * (q + 1) + 1.5, 0.3), 0.26, 0.0, 6)
		for k in 4:
			StilHaus.fenster(b, -4.5 + k * 3.0, 14.7, 1.2, 1.5, r, 0, true, true)
		uhr(b, 0, 20.3, -0.1, 1.9)
		# Dachreiter
		b.set_col(CREME)
		b.lathe(Vector3(0, 23.6, 7), [Vector2(1.5, 0), Vector2(1.4, 4.2), Vector2(1.8, 4.4)], 8)
		b.set_col(Color("3f8f86"), LK)
		b.lathe(Vector3(0, 28, 7), [Vector2(1.9, 0), Vector2(2.0, 0.8), Vector2(1.5, 1.8), Vector2(0.6, 2.6), Vector2(0.5, 3.2), Vector2(0.0, 5.4)], 14)
		b.set_col(GOLD, LK)
		b.ball(Vector3(0, 33.5, 7), Vector3(0.3, 0.36, 0.3), 8, 6)
	)


# ---------- Tore und Mauern ----------
static func zinnen(b: StilMesh, x0: float, x1: float, y: float, z: float, tief: float, f: Color) -> void:
	var nn := maxi(2, int(absf(x1 - x0) / 1.7))
	for k in nn:
		b.set_col(f)
		b.box(Vector3(lerpf(x0, x1, (k + 0.5) / nn), y + 0.55, z), Vector3(0.95, 1.1, tief), 0.06)


## Rundturm mit Kegeldach, Schießscharten und Fahne
static func rundturm(b: StilMesh, o: Vector3, rad: float, h: float, dh: float, farben: Array, r: RandomNumberGenerator, mit_fahne: bool = true) -> void:
	b.set_col(STEIN_D)
	b.lathe(o, [Vector2(rad + 0.5, -4), Vector2(rad + 0.5, 1.0), Vector2(rad, 1.8)], 20)
	b.set_col(STEIN)
	b.lathe(o, [Vector2(rad, 1.8), Vector2(rad * 0.95, h - 2.6)], 20)
	b.nur_fein = true
	for q in int(h * rad * 0.45):       # einzelne Steine
		var a := r.randf() * TAU
		var y := r.randf_range(2.0, h - 3.2)
		b.set_col(STEIN.lerp([STEIN_D, CREME][q % 2], 0.6))
		b.m = b.m * Transform3D(Basis(Vector3.UP, a), o)
		b.box(Vector3(0, y, -rad * (1.0 - 0.05 * y / h)), Vector3(r.randf_range(0.7, 1.2), 0.42, 0.14), 0.05)
		b.m = b.m * Transform3D(Basis(Vector3.UP, a), o).affine_inverse()
	b.nur_fein = false
	b.set_col(STEIN_D)
	b.lathe(o, [Vector2(rad * 0.95, h - 2.8), Vector2(rad + 0.55, h - 1.9), Vector2(rad + 0.55, h)], 20)
	for k in 8:
		var a := k * TAU / 8 + 0.2
		var M := b.m
		b.m = M * Transform3D(Basis(Vector3.UP, a), o)
		b.set_col(DUNKEL)
		b.poly(StilMesh.bogen(0, h - 1.5, 0.7, 0.55, 6), -rad - 0.6, -1.0)
		if k % 2 == 0:
			b.set_col(CREME)
			b.poly(StilMesh.bogen(0, h * 0.45 - 0.2, 1.0, 1.4, 6), -rad - 0.02, -1.0)
			b.set_col(Color("ffcf8a"), N, 0.8)
			b.poly(StilMesh.bogen(0, h * 0.45, 0.62, 1.2, 6), -rad - 0.06, -1.0)
		b.m = M
	kegeldach(b, o + Vector3(0, h, 0), rad + 0.6, dh, farben, r, 20)
	if mit_fahne:
		b.set_col(DUNKEL)
		b.tube(o + Vector3(0, h + dh, 0), o + Vector3(0, h + dh + 3.2, 0), 0.06, 0.05, 5)
		fahne(b, o + Vector3(0, h + dh + 3.1, 0), 2.6, 1.3)


## Wandscheibe mit Rundbogen-Durchfahrt (halbe Breite rb, Scheitel hs), Mauer von -hb bis hb, Höhe h, bei z
static func bogenwand(b: StilMesh, z: float, nz: float, rb: float, ka: float, hs: float, hb: float, h: float) -> void:
	var nn := Vector3(0, 0, nz)
	b.quad(Vector3(-hb, -3, z), Vector3(-rb, -3, z), Vector3(-rb, h, z), Vector3(-hb, h, z), nn)
	b.quad(Vector3(rb, -3, z), Vector3(hb, -3, z), Vector3(hb, h, z), Vector3(rb, h, z), nn)
	var seg := 22
	for k in seg:
		var a0 := PI - PI * k / seg
		var a1 := PI - PI * (k + 1) / seg
		var p0 := Vector3(cos(a0) * rb, ka + sin(a0) * (hs - ka), z)
		var p1 := Vector3(cos(a1) * rb, ka + sin(a1) * (hs - ka), z)
		b.quad(p0, p1, Vector3(p1.x, h, z), Vector3(p0.x, h, z), nn)


## Leibung (Unterseite) der Durchfahrt zwischen z0 und z1 und Keilsteine auf der Schauseite
static func leibung(b: StilMesh, z0: float, z1: float, rb: float, ka: float, hs: float, f1: Color, f2: Color) -> void:
	var seg := 22
	for k in seg:
		var a0 := PI - PI * k / seg
		var a1 := PI - PI * (k + 1) / seg
		var p0 := Vector3(cos(a0) * rb, ka + sin(a0) * (hs - ka), 0)
		var p1 := Vector3(cos(a1) * rb, ka + sin(a1) * (hs - ka), 0)
		var n0 := -Vector3(cos(a0), sin(a0), 0)
		b.set_col(f1)
		b.quad(p0 + Vector3(0, 0, z0), p1 + Vector3(0, 0, z0), p1 + Vector3(0, 0, z1), p0 + Vector3(0, 0, z1), n0)
		b.set_col(f1.lightened(0.12) if k % 2 == 0 else f2)
		for zz: Array in [[z0 - 0.12, -1.0], [z1 + 0.12, 1.0]]:
			var o0 := p0 - n0 * 1.05
			var o1 := p1 - Vector3(-cos(a1), -sin(a1), 0) * 1.05
			b.quad(p0 + Vector3(0, 0, zz[0]), p1 + Vector3(0, 0, zz[0]), o1 + Vector3(0, 0, zz[0]), o0 + Vector3(0, 0, zz[0]), Vector3(0, 0, zz[1]))
	b.set_col(f1)
	for sx: float in [-1.0, 1.0]:
		b.quad(Vector3(sx * rb, -3, z0), Vector3(sx * rb, -3, z1), Vector3(sx * rb, ka, z1), Vector3(sx * rb, ka, z0), Vector3(-sx, 0, 0))


## Stadttor über dem Tunnelportal: zwei Rundtürme, Torhaus mit Fachwerk, Wappen und Zinnen. Tiefe 8
static func stadttor(v: int) -> ArrayMesh:
	return _hol("stadttor%d" % v, func(b: StilMesh) -> void:
		var r := _rng(41 + v)
		b.set_col(STEIN)
		bogenwand(b, -0.6, -1.0, 11.0, 3.6, 9.4, 15.0, 15.0)
		leibung(b, -0.6, 2.0, 11.0, 3.6, 9.4, STEIN_D, CREME)
		b.nur_fein = true
		for q in 90:
			var x := r.randf_range(-13.5, 13.5)
			var y := r.randf_range(0.5, 14.2)
			if absf(x) < 12.4 and y < 11.2:
				continue
			b.set_col(STEIN.lerp([STEIN_D, CREME][q % 2], 0.55))
			b.box(Vector3(x, y, -0.62), Vector3(r.randf_range(0.8, 1.5), 0.5, 0.14), 0.05)
		b.nur_fein = false
		b.set_col(STEIN)
		b.box(Vector3(0, 12.6, 4.4), Vector3(30, 4.8, 9.6), 0.1)
		b.set_col(CREME)
		b.box(Vector3(0, 15.0, 3.6), Vector3(27, 0.5, 9.6), 0.1, true)
		# Fachwerkgeschoss und Dach
		var holz: Color = HOLZ[v]
		b.set_col(Color("fff1d6") if v == 0 else Color("ffdc9a"))
		b.box(Vector3(0, 17.2, 4), Vector3(21, 4.2, 8), 0.05)
		fachwerk(b, 21, 15.6, 3.6, v, r, holz)
		dach(b, 21.6, 19.2, 8, 6.4, ROT if v == 0 else SCHIEFER, r, 0.6)
		b.set_col(Color("fff1d6") if v == 0 else Color("ffdc9a"))
		for sx: float in [-1.0, 1.0]:
			giebelwand(b, sx * 10.5, sx, 19.2, 8, 6.4)
		# Uhrgiebel in der Mitte
		b.box(Vector3(0, 20.4, 1.2), Vector3(5.4, 4.0, 3.4), 0.05)
		b.tri(Vector3(-2.7, 22.4, -0.5), Vector3(2.7, 22.4, -0.5), Vector3(0, 25.6, -0.5), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
		b.m = Transform3D(Basis.IDENTITY, Vector3(0, 0, 2.2)) * _quer(5.4, 0)
		dach(b, 6.0, 22.4, 5.4, 3.2, ROT if v == 0 else SCHIEFER, r, 0.35)
		b.m = Transform3D.IDENTITY
		uhr(b, 0, 21.3, -0.55, 1.65)
		# Wappen über dem Bogen
		for x: float in [-6.2, 0.0, 6.2]:
			b.set_col(CREME)
			b.poly([Vector2(x - 1.2, 13.9), Vector2(x - 1.2, 12.2), Vector2(x - 0.8, 11.3), Vector2(x, 10.7), Vector2(x + 0.8, 11.3), Vector2(x + 1.2, 12.2), Vector2(x + 1.2, 13.9)], -0.86, -1.0)
			b.set_col([Color("c93a3a"), Color("2f5fb8"), Color("2f8f5a")][int(x / 6.2) + 1])
			b.poly([Vector2(x - 0.95, 13.65), Vector2(x - 0.95, 12.25), Vector2(x - 0.65, 11.5), Vector2(x, 11.0), Vector2(x + 0.65, 11.5), Vector2(x + 0.95, 12.25), Vector2(x + 0.95, 13.65)], -0.92, -1.0)
			b.set_col(GOLD, LK)
			b.poly(_kreis(x, 12.6, 0.45, 5), -0.97, -1.0)
		for sx: float in [-1.0, 1.0]:
			fackel(b, Vector3(sx * 11.8, 4.4, -0.75))
	)


## Rundturm neben dem Stadttor, mit Banner nach vorn (-z). Einzeln, weil in der Kurve nicht überall Platz ist
static func torrundturm(v: int) -> ArrayMesh:
	return _hol("torrund%d" % v, func(b: StilMesh) -> void:
		rundturm(b, Vector3.ZERO, 3.9, 21.0 + v * 2.0, 10.5, SCHIEFER if v == 0 else ROT, _rng(41 + v))
		b.set_col(Color.WHITE, A)
		b.quad(Vector3(-1.1, 17.0, -4.35), Vector3(1.1, 17.0, -4.35), Vector3(1.1, 11.0, -4.35), Vector3(-1.1, 11.0, -4.35), Vector3(0, 0, -1))
		b.tri(Vector3(-1.1, 11.0, -4.35), Vector3(1.1, 11.0, -4.35), Vector3(0, 9.6, -4.35), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
		b.set_col(GOLD)
		b.poly(_kreis(0, 14.6, 0.75, 16), -4.4, -1.0)
	)


static func fackel(b: StilMesh, o: Vector3) -> void:
	b.set_col(DUNKEL)
	b.tube(o + Vector3(0, -0.9, 0.1), o + Vector3(0, 0, -0.35), 0.08, 0.14, 6)
	b.set_col(Color("ff9a2e"), N, 2.6)
	b.ball(o + Vector3(0, 0.32, -0.36), Vector3(0.24, 0.42, 0.24), 8, 6)
	b.set_col(Color("ffe08a"), N, 3.0)
	b.ball(o + Vector3(0, 0.24, -0.38), Vector3(0.14, 0.24, 0.16), 6, 5)


## Torturm, der die Straße überspannt (Marktturm): Uhr und Durchfahrt von beiden Seiten. Mitte bei z = 0
static func torturm(v: int) -> ArrayMesh:
	return _hol("torturm%d" % v, func(b: StilMesh) -> void:
		var r := _rng(61 + v)
		var putz: Color = [Color("ffd27a"), Color("f29a7c"), Color("a9d3c4")][v]
		var holz: Color = HOLZ[v]
		var df: Array = [ROT, SCHIEFER, BRAUN][v]
		for nz: float in [-1.0, 1.0]:
			b.set_col(putz)
			bogenwand(b, nz * 2.8, nz, 10.7, 4.0, 8.8, 14.6, 11.6)
		leibung(b, -2.8, 2.8, 10.7, 4.0, 8.8, STEIN, STEIN_D)
		for sx: float in [-1.0, 1.0]:
			b.set_col(putz)
			b.quad(Vector3(sx * 14.6, -3, -2.8), Vector3(sx * 14.6, -3, 2.8), Vector3(sx * 14.6, 11.6, 2.8), Vector3(sx * 14.6, 11.6, -2.8), Vector3(sx, 0, 0))
		# Seitenflügel mit Fachwerk und Dach, Mittelturm
		for q in 2:
			b.m = Transform3D(Basis(Vector3.UP, q * PI), Vector3.ZERO)
			for sx: float in [-1.0, 1.0]:
				b.set_col(CREME)
				b.box(Vector3(sx * 9.8, 11.6, -2.8), Vector3(9.8, 0.36, 0.5), 0.06, true)
				b.m = Transform3D(Basis(Vector3.UP, q * PI), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(sx * 9.6, 0, -3.0))
				if q == 0:
					b.set_col(CREME)
					b.box(Vector3(0, 13.1, 3.0), Vector3(9.4, 3.0, 6.0), 0.04, true)
				fachwerk(b, 9.4, 11.7, 2.9, v + q, r, holz)
				b.m = Transform3D(Basis(Vector3.UP, q * PI), Vector3.ZERO)
			b.set_col(putz.lightened(0.12))
			b.box(Vector3(0, 16.5, -1.7), Vector3(7.6, 15.0, 3.6), 0.08, true)
			b.set_col(STEIN)
			for sx: float in [-1.0, 1.0]:
				for k in 13:
					b.box(Vector3(sx * 3.6, 12.2 + k * 1.0, -3.5), Vector3(0.9 if k % 2 == 0 else 0.6, 0.72, 0.18), 0.05)
			uhr(b, 0, 19.6, -3.52, 2.3)
			StilHaus.fenster(b, -1.4, 13.6, 1.1, 1.7, r, 0, true, true)
			StilHaus.fenster(b, 1.4, 13.6, 1.1, 1.7, r, 0, true, true)
			b.m = b.m * Transform3D(Basis.IDENTITY, Vector3(0, 0, -4.1))
			b.set_col(CREME)
			b.box(Vector3(0, 25.4, 2.1), Vector3(8.6, 3.2, 4.2), 0.04, true)
			fachwerk(b, 8.6, 23.8, 3.1, v + q + 1, r, holz)
			b.m = Transform3D.IDENTITY
		for sx: float in [-1.0, 1.0]:
			b.m = Transform3D(Basis.IDENTITY, Vector3(sx * 9.4, 0, -3.0))
			dach(b, 10.4, 14.6, 6.0, 4.4, df, r, 0.55)
			b.set_col(CREME)
			giebelwand(b, sx * 5.0, sx, 14.6, 6.0, 4.4)
			b.m = Transform3D.IDENTITY
			b.set_col(holz)
			for z: float in [-4.0, 0.0, 4.0]:
				balken(b, Vector3(sx * 4.3, 23.9, z), Vector3(sx * 4.3, 26.9, z), Vector3(sx, 0, 0), 0.24)
			balken(b, Vector3(sx * 4.3, 24.0, -4), Vector3(sx * 4.3, 24.0, 4), Vector3(sx, 0, 0), 0.26)
			balken(b, Vector3(sx * 4.3, 24.0, -3.8), Vector3(sx * 4.3, 26.8, -0.2), Vector3(sx, 0, 0), 0.2)
			balken(b, Vector3(sx * 4.3, 24.0, 3.8), Vector3(sx * 4.3, 26.8, 0.2), Vector3(sx, 0, 0), 0.2)
		# Zeltdach
		var nr := 11
		for q in nr:
			var t0 := q / float(nr)
			var t1 := (q + 1) / float(nr)
			var f := func(t: float) -> float: return 6.3 * (1.0 - t) + 1.4 * pow(1.0 - t, 5.0)
			b.set_col(df[r.randi() % 4])
			b.m = Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3.ZERO)
			b.lathe(Vector3.ZERO, [Vector2(f.call(t0) + 0.1, 26.8 + t0 * 9.5), Vector2(f.call(t1), 26.8 + t1 * 9.5)], 4)
			b.m = Transform3D.IDENTITY
		b.set_col(CREME)
		b.lathe(Vector3(0, 35.0, 0), [Vector2(0.8, 0), Vector2(0.8, 2.0), Vector2(1.1, 2.1)], 8)
		kegeldach(b, Vector3(0, 37.1, 0), 0.95, 4.0, df, r, 8)
		b.set_col(DUNKEL)
		b.tube(Vector3(0, 41, 0), Vector3(0, 43.6, 0), 0.05, 0.05, 5)
		fahne(b, Vector3(0, 43.5, 0), 2.2, 1.1)
		# Blumenampeln im Bogen
		for x: float in [-7.0, -3.5, 0.0, 3.5, 7.0]:
			var y := 4.0 + 4.8 * sqrt(1.0 - pow(x / 10.7, 2.0))
			b.set_col(DUNKEL)
			b.tube(Vector3(x, y, -2.5), Vector3(x, y - 0.7, -2.5), 0.02, 0.02, 4)
			b.set_col(Color("58a63e"), L)
			b.ball(Vector3(x, y - 0.95, -2.5), Vector3(0.5, 0.3, 0.5), 9, 6)
			for k in 7:
				b.set_col([Color("ff5f86"), Color("ffd23f"), Color("b06be0")][k % 3], L)
				b.ball(Vector3(x + cos(k * 0.9) * 0.4, y - 0.9 + sin(k * 2.0) * 0.12, -2.5 + sin(k * 0.9) * 0.4), Vector3(0.18, 0.17, 0.18), 6, 4)
	)


## Schwibbogen: schmaler Steinbogen mit Laterne und Efeu zwischen zwei Häusern
static func schwibbogen() -> ArrayMesh:
	return _hol("schwibb", func(b: StilMesh) -> void:
		var r := _rng(9)
		b.set_col(STEIN)
		for nz: float in [-1.0, 1.0]:
			var seg := 20
			for k in seg:
				var a0 := PI - PI * k / seg
				var a1 := PI - PI * (k + 1) / seg
				var p0 := Vector3(cos(a0) * 12.6, 5.6 + sin(a0) * 3.0, nz * 0.7)
				var p1 := Vector3(cos(a1) * 12.6, 5.6 + sin(a1) * 3.0, nz * 0.7)
				var y0 := 10.6 - absf(p0.x) * 0.06
				var y1 := 10.6 - absf(p1.x) * 0.06
				b.set_col(STEIN if k % 2 == 0 else STEIN.lightened(0.1))
				b.quad(p0, p1, Vector3(p1.x, y1, p1.z), Vector3(p0.x, y0, p0.z), Vector3(0, 0, nz))
				if nz < 0.0:
					b.set_col(STEIN_D)
					b.quad(p0, p1, p1 + Vector3(0, 0, 1.4), p0 + Vector3(0, 0, 1.4), Vector3.DOWN)
					b.set_col(ROT[k % 4])
					b.quad(Vector3(p0.x, y0 + 0.02, -1.1), Vector3(p1.x, y1 + 0.02, -1.1), Vector3(p1.x, y1 + 0.7, 0), Vector3(p0.x, y0 + 0.7, 0), Vector3(0, 0.85, -0.5))
					b.quad(Vector3(p0.x, y0 + 0.02, 1.1), Vector3(p1.x, y1 + 0.02, 1.1), Vector3(p1.x, y1 + 0.7, 0), Vector3(p0.x, y0 + 0.7, 0), Vector3(0, 0.85, 0.5))
		for k in 26:
			var x := r.randf_range(-12.0, 12.0)
			b.set_col([Color("4f9a48"), Color("6bb34f"), Color("3f8a52")][k % 3], L)
			b.ball(Vector3(x, 9.4 + r.randf_range(-0.9, 0.7) - absf(x) * 0.08, -0.8), Vector3(0.65, r.randf_range(0.4, 0.9), 0.25), 7, 5)
		b.set_col(DUNKEL)
		b.tube(Vector3(0, 8.6, 0), Vector3(0, 7.9, 0), 0.03, 0.03, 4)
		b.lathe(Vector3(0, 7.75, 0), [Vector2(0.42, 0), Vector2(0.0, 0.35)], 6)
		b.set_col(Color("ffdf9a"), N, 1.8)
		b.lathe(Vector3(0, 7.0, 0), [Vector2(0.24, 0), Vector2(0.36, 0.72)], 6)
	)


## Mauerstück der Stadtmauer, Länge 1 (wird gestreckt), Oberkante h, Außenseite -z
static func mauerstueck(h: float) -> ArrayMesh:
	return _hol("mauer%.1f" % h, func(b: StilMesh) -> void:
		var r := _rng(3)
		b.set_col(STEIN)
		b.quad(Vector3(-0.5, -4, 0), Vector3(0.5, -4, 0), Vector3(0.5, h, 0), Vector3(-0.5, h, 0), Vector3(0, 0, -1))
		b.quad(Vector3(-0.5, h - 1.5, 1.2), Vector3(0.5, h - 1.5, 1.2), Vector3(0.5, h, 1.2), Vector3(-0.5, h, 1.2), Vector3(0, 0, 1))
		b.set_col(CREME)
		b.quad(Vector3(-0.5, h, -0.1), Vector3(0.5, h, -0.1), Vector3(0.5, h, 1.3), Vector3(-0.5, h, 1.3), Vector3.UP)
		b.set_col(STEIN)
		for x: float in [-0.25, 0.25]:
			b.box(Vector3(x, h + 0.55, 0.2), Vector3(0.28, 1.1, 0.55), 0.03)
		for k in 5:
			b.set_col(STEIN.lerp([STEIN_D, CREME][k % 2], 0.5))
			b.box(Vector3(r.randf_range(-0.35, 0.35), 0.8 + k * (h - 2) / 5.0, 0), Vector3(0.24, 0.5, 0.16), 0.04)
	)


## Burg auf dem Hügel: Palas, Bergfried, Rundtürme, Ringmauer
static func burg() -> ArrayMesh:
	return _hol("burg", func(b: StilMesh) -> void:
		var r := _rng(15)
		var pk: Array = []
		for k in 9:
			var a := k * TAU / 9
			pk.append(Vector2(cos(a) * 27.0, sin(a) * 21.0))
		for k in 9:
			var p: Vector2 = pk[k]
			var q: Vector2 = pk[(k + 1) % 9]
			var f := (q - p).normalized()
			var l := p.distance_to(q)
			b.m = Transform3D(Basis(Vector3(f.x, 0, f.y), Vector3.UP, Vector3(-f.y, 0, f.x)), Vector3((p.x + q.x) * 0.5, 0, (p.y + q.y) * 0.5))
			b.set_col(STEIN)
			b.box(Vector3(0, 0.5, 0), Vector3(l, 17, 1.8), 0.05)
			zinnen(b, -l * 0.5, l * 0.5, 9.0, -0.5, 0.7, CREME)
			b.m = Transform3D.IDENTITY
			if k % 2 == 0:
				rundturm(b, Vector3(p.x, 0, p.y), 3.6, 15.0 + (k % 4) * 2.5, 9.0, SCHIEFER if k % 4 == 0 else ROT, r)
		b.set_col(Color("fff1dc"))
		b.box(Vector3(-4, 9, 2), Vector3(26, 26, 12), 0.15)
		b.box(Vector3(9, 12, -5), Vector3(11, 32, 11), 0.15)
		for q in 2:
			b.m = Transform3D(Basis(Vector3.UP, q * PI), Vector3(-4, 0, 2))
			for e in 3:
				for k in 7:
					b.set_col(CREME)
					b.poly(StilMesh.bogen(-10.5 + k * 3.5, 8.0 + e * 4.6, 1.7, 1.7, 6), -6.04, -1.0)
					b.set_col(Color.WHITE, G, r.randf())
					b.poly(StilMesh.bogen(-10.5 + k * 3.5, 8.2 + e * 4.6, 1.2, 1.6, 6), -6.1, -1.0)
		b.m = Transform3D(Basis.IDENTITY, Vector3(-4, 0, -4))
		dach(b, 26.8, 22, 12, 10, SCHIEFER, r, 0.7)
		b.set_col(Color("fff1dc"))
		for sx: float in [-1.0, 1.0]:
			giebelwand(b, sx * 13.0, sx, 22, 12, 10)
		b.m = Transform3D.IDENTITY
		for q in 7:
			var t0 := q / 7.0
			var t1 := (q + 1) / 7.0
			b.set_col(SCHIEFER[q % 4])
			b.m = Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(9, 0, -5))
			b.lathe(Vector3.ZERO, [Vector2(8.6 * (1 - t0) + 0.2, 28 + t0 * 14), Vector2(8.6 * (1 - t1), 28 + t1 * 14)], 4)
		b.m = Transform3D.IDENTITY
		# Schlanke Schlosstürme
		for q: Array in [[Vector3(-16.5, 0, -3), 2.8, 34.0], [Vector3(-16.5, 0, 8), 2.4, 28.0], [Vector3(14.5, 0, 2), 2.6, 40.0], [Vector3(2.6, 0, -10), 2.0, 31.0]]:
			b.set_col(Color("fff1dc"))
			b.lathe(q[0], [Vector2(q[1], -4), Vector2(q[1], q[2] - 3.0), Vector2(q[1] + 0.7, q[2] - 2.0), Vector2(q[1] + 0.7, q[2])], 14)
			for k in 6:
				b.m = Transform3D(Basis(Vector3.UP, k * TAU / 6), q[0])
				b.set_col(Color("4a5f8a"))
				b.poly(StilMesh.bogen(0, q[2] - 7.5, 0.8, 1.6, 6), -q[1] - 0.05, -1.0)
			b.m = Transform3D.IDENTITY
			kegeldach(b, q[0] + Vector3(0, q[2], 0), q[1] + 0.8, q[1] * 4.2, SCHIEFER, r, 14)
			b.set_col(DUNKEL)
			var sp: Vector3 = q[0] + Vector3(0, q[2] + q[1] * 4.2, 0)
			b.tube(sp, sp + Vector3(0, 4.5, 0), 0.08, 0.06, 5)
			fahne(b, sp + Vector3(0, 4.4, 0), 4.0, 2.0)
	)


# ---------- Tunnel im Burgtor ----------
## Gurtbogen im Tunnel (Breite 11.6 je Seite) mit Pfeilern, Laterne und Banner
static func gurtbogen() -> ArrayMesh:
	return _hol("gurt", func(b: StilMesh) -> void:
		var seg := 18
		for k in seg:
			var a0 := PI * k / seg
			var a1 := PI * (k + 1) / seg
			var p0 := Vector3(cos(a0) * 11.4, 3.6 + sin(a0) * 4.75, 0)
			var p1 := Vector3(cos(a1) * 11.4, 3.6 + sin(a1) * 4.75, 0)
			b.set_col(CREME if k % 2 == 0 else STEIN)
			var m := (p0 + p1) * 0.5
			b.m = Transform3D(Basis(Vector3(0, 0, 1), atan2(p1.y - p0.y, p1.x - p0.x)), m)
			b.box(Vector3.ZERO, Vector3(p0.distance_to(p1) * 1.03, 0.6, 1.1), 0.08, true)
			b.m = Transform3D.IDENTITY
		for sx: float in [-1.0, 1.0]:
			b.set_col(STEIN)
			b.box(Vector3(sx * 11.35, 1.7, 0), Vector3(0.9, 3.8, 1.2), 0.1)
			b.set_col(CREME)
			b.box(Vector3(sx * 11.3, 3.6, 0), Vector3(1.1, 0.4, 1.5), 0.08, true)
			b.box(Vector3(sx * 11.3, 0.25, 0), Vector3(1.2, 0.7, 1.6), 0.08)
			b.set_col(DUNKEL)
			b.tube(Vector3(sx * 10.9, 3.1, 0), Vector3(sx * 10.35, 3.3, 0), 0.05, 0.05, 5)
			b.set_col(Color("ffb84a"), N, 2.6)
			b.box(Vector3(sx * 10.3, 2.95, 0), Vector3(0.36, 0.6, 0.36), 0.06, true)
			b.set_col(DUNKEL)
			b.lathe(Vector3(sx * 10.3, 3.25, 0), [Vector2(0.34, 0), Vector2(0, 0.3)], 6)
		# Kronleuchter
		b.set_col(DUNKEL)
		b.tube(Vector3(0, 8.0, 0), Vector3(0, 7.0, 0), 0.04, 0.04, 4)
		for k in 14:
			var a0 := k * TAU / 14
			var a1 := (k + 1) * TAU / 14
			b.set_col(Color("6a4028"))
			b.tube(Vector3(cos(a0) * 1.5, 6.95, sin(a0) * 1.5), Vector3(cos(a1) * 1.5, 6.95, sin(a1) * 1.5), 0.09, 0.09, 5, false)
			if k % 2 == 0:
				b.set_col(Color("ffd98a"), N, 3.0)
				b.ball(Vector3(cos(a0) * 1.5, 7.22, sin(a0) * 1.5), Vector3(0.1, 0.18, 0.1), 6, 5)
				b.set_col(DUNKEL)
				b.tube(Vector3(cos(a0) * 1.5, 6.95, sin(a0) * 1.5), Vector3(0, 7.6, 0), 0.02, 0.02, 3, false)
	)


## Nische mit buntem Fenster zwischen den Gurtbögen, Wand bei z = 0, Blick aus -z
static func nische(v: int) -> ArrayMesh:
	return _hol("nische%d" % v, func(b: StilMesh) -> void:
		b.set_col(CREME)
		b.poly(spitz(0, 0.9, 3.0, 0.9), -0.05, -1.0)
		if v == 0:
			var gl := [Color("3f7be0"), Color("e0456f"), Color("ffb52e"), Color("35b08a")]
			for x in 3:
				for y in 4:
					b.set_col(gl[(x * 3 + y * 5) % 4], N, 1.5)
					b.box(Vector3((x - 1) * 0.74, 1.35 + y * 0.55, -0.08), Vector3(0.66, 0.48, 0.06), 0.0)
		elif v == 1:
			b.set_col(Color("5a3f4a"))
			b.poly(spitz(0, 0.9, 2.5, 0.9), -0.09, -1.0)
			# Ritterrüstung
			b.set_col(Color("b9c4d6"), LK)
			b.lathe(Vector3(0, 0.95, -0.3), [Vector2(0.16, 0), Vector2(0.2, 0.7), Vector2(0.34, 0.8), Vector2(0.4, 1.35), Vector2(0.14, 1.5)], 10)
			b.ball(Vector3(0, 2.65, -0.3), Vector3(0.22, 0.27, 0.24), 10, 7)
			b.set_col(DUNKEL)
			b.box(Vector3(0, 2.66, -0.52), Vector3(0.3, 0.05, 0.08))
			b.set_col(Color("e0453f"), L)
			b.ball(Vector3(0, 3.0, -0.2), Vector3(0.1, 0.25, 0.22), 7, 5)
			b.set_col(Color.WHITE, A)
			b.box(Vector3(-0.42, 1.75, -0.45), Vector3(0.5, 0.7, 0.08), 0.06, true)
			b.set_col(Color("8a5a34"))
			b.tube(Vector3(0.5, 0.9, -0.4), Vector3(0.5, 3.4, -0.4), 0.03, 0.03, 5)
		else:
			b.set_col(Color.WHITE, A)
			b.quad(Vector3(-0.95, 4.0, -0.12), Vector3(0.95, 4.0, -0.12), Vector3(0.95, 1.5, -0.12), Vector3(-0.95, 1.5, -0.12), Vector3(0, 0, -1))
			b.tri(Vector3(-0.95, 1.5, -0.12), Vector3(0.95, 1.5, -0.12), Vector3(0, 0.9, -0.12), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
			b.set_col(GOLD)
			b.poly(_kreis(0, 2.8, 0.6, 18), -0.15, -1.0)
			b.set_col(Color.WHITE, A)
			b.poly(_kreis(0, 2.8, 0.42, 18), -0.17, -1.0)
	)


# ---------- Marktplatz ----------
static func brunnen() -> ArrayMesh:
	return _hol("brunnen", func(b: StilMesh) -> void:
		b.set_col(STEIN_D)
		b.lathe(Vector3.ZERO, [Vector2(6.6, 0), Vector2(6.6, 0.25), Vector2(5.8, 0.25), Vector2(5.8, 0.5), Vector2(5.0, 0.5)], 8)
		b.set_col(STEIN)
		b.lathe(Vector3.ZERO, [Vector2(4.9, 0.4), Vector2(4.9, 1.4), Vector2(5.1, 1.5), Vector2(5.1, 1.7), Vector2(4.5, 1.7), Vector2(4.5, 1.0)], 8)
		b.set_col(Color("5fd0e6"), LK)
		b.lathe(Vector3.ZERO, [Vector2(4.6, 1.42), Vector2(0, 1.45)], 16)
		b.set_col(STEIN)
		b.lathe(Vector3.ZERO, [Vector2(1.1, 1.0), Vector2(0.9, 1.8), Vector2(0.5, 2.4), Vector2(0.55, 3.2), Vector2(2.2, 3.7), Vector2(2.4, 4.0), Vector2(2.1, 4.0), Vector2(0.6, 3.7)], 16)
		b.set_col(Color("5fd0e6"), LK)
		b.lathe(Vector3.ZERO, [Vector2(2.15, 3.92), Vector2(0, 3.95)], 14)
		b.set_col(STEIN)
		b.lathe(Vector3.ZERO, [Vector2(0.45, 3.7), Vector2(0.35, 5.6), Vector2(0.7, 5.8), Vector2(0.7, 6.1), Vector2(0, 6.1)], 12)
		# goldenes Rennkart mit Fahrer
		b.set_col(GOLD, LK)
		b.box(Vector3(0, 6.55, 0), Vector3(2.2, 0.35, 1.0), 0.14, true)
		b.box(Vector3(0.9, 6.8, 0), Vector3(0.7, 0.25, 0.8), 0.1)
		b.box(Vector3(-0.75, 7.0, 0), Vector3(0.25, 0.75, 0.8), 0.08)
		for sx: float in [-0.75, 0.75]:
			for sz: float in [-0.62, 0.62]:
				b.tube(Vector3(sx, 6.45, sz - 0.14), Vector3(sx, 6.45, sz + 0.14), 0.34, 0.34, 12)
		b.ball(Vector3(-0.25, 7.2, 0), Vector3(0.32, 0.5, 0.32), 10, 7)
		b.ball(Vector3(-0.2, 7.85, 0), Vector3(0.32, 0.34, 0.32), 10, 8)
		b.tube(Vector3(-0.1, 7.4, 0.25), Vector3(-0.3, 8.5, 0.6), 0.1, 0.1, 6)
		# Wasserstrahlen
		b.set_col(Color("c9f4ff"), N, 0.7)
		for k in 8:
			var a := k * TAU / 8
			var vor := Vector3(cos(a) * 2.2, 4.0, sin(a) * 2.2)
			for q in 5:
				var t := (q + 1) / 5.0
				var p := Vector3(cos(a) * (2.2 + t * 1.6), 4.0 + t * 0.9 - t * t * 3.4, sin(a) * (2.2 + t * 1.6))
				b.tube(vor, p, 0.09, 0.08, 5, false)
				vor = p
			b.ball(vor, Vector3(0.35, 0.1, 0.35), 8, 4)
		for k in 8:
			var a := (k + 0.5) * TAU / 8
			b.set_col([Color("ff5f86"), Color("ffd23f"), Color("ffffff"), Color("b06be0")][k % 4], L)
			for q in 5:
				b.ball(Vector3(cos(a) * 5.4 + cos(q * 1.3) * 0.4, 0.8, sin(a) * 5.4 + sin(q * 1.3) * 0.4), Vector3(0.3, 0.3, 0.3), 6, 4)
	)


static func marktstand(v: int) -> ArrayMesh:
	return _hol("stand%d" % v, func(b: StilMesh) -> void:
		var r := _rng(200 + v)
		var ho := Color("b87a48")
		b.set_col(ho)
		b.box(Vector3(0, 0.5, 0), Vector3(3.6, 1.0, 1.3), 0.05)
		b.set_col(ho.darkened(0.2))
		for k in 7:
			b.box(Vector3(-1.6 + k * 0.53, 0.5, -0.66), Vector3(0.05, 0.95, 0.03))
		b.set_col(CREME)
		for sx: float in [-1.0, 1.0]:
			for z: float in [-0.75, 1.1]:
				b.tube(Vector3(sx * 1.85, 0, z), Vector3(sx * 1.85, 2.6 + (0.45 if z > 0 else 0.0), z), 0.06, 0.06, 6)
		b.m = Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.2))
		StilHaus.markise(b, 0, 3.1, 4.1, 2.4, 0.6)
		b.m = Transform3D.IDENTITY
		# Auslage
		var fb: Array = [[Color("e8453c"), Color("ff9a2e"), Color("8cc63f"), Color("ffd23f")], [Color("ff5f86"), Color("ffffff"), Color("b06be0"), Color("ffd23f")], [Color("f2c879"), Color("d98a3a"), Color("fff0c0"), Color("c9713a")], [Color("5fa8e0"), Color("e0705a"), Color("58b89a"), Color("f2e0b8")]][v]
		for k in 4:
			var x := -1.35 + k * 0.9
			b.set_col(Color("8f5a34"))
			b.m = Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(x, 1.15, -0.2))
			b.box(Vector3.ZERO, Vector3(0.82, 0.18, 0.95), 0.03, true)
			for i in 4:
				for j in 4:
					b.set_col((fb[k] as Color).lightened(r.randf() * 0.15), L if v == 1 else LK)
					b.ball(Vector3(-0.29 + i * 0.19, 0.15 + r.randf() * 0.05, -0.32 + j * 0.21), Vector3(0.11, 0.11, 0.11) if v != 2 else Vector3(0.1, 0.08, 0.17), 6, 4)
			b.m = Transform3D.IDENTITY
		if v == 2:
			for k in 5:      # Brezeln und Würste an der Leine
				b.set_col(Color("d98a3a"), LK)
				for q in 8:
					var a0 := q * TAU / 8
					var a1 := (q + 1) * TAU / 8
					b.tube(Vector3(-1.4 + k * 0.7 + cos(a0) * 0.17, 2.15 + sin(a0) * 0.17, -0.7), Vector3(-1.4 + k * 0.7 + cos(a1) * 0.17, 2.15 + sin(a1) * 0.17, -0.7), 0.05, 0.05, 4, false)
	)


## Karussell in zwei Teilen: 0 = Sockel und Dach, 1 = drehende Pferde
static func karussell(v: int) -> ArrayMesh:
	return _hol("karu%d" % v, func(b: StilMesh) -> void:
		var R := 5.6
		if v == 0:
			b.set_col(Color("c93a4a"))
			b.lathe(Vector3.ZERO, [Vector2(R + 0.7, 0), Vector2(R + 0.7, 0.5), Vector2(0, 0.5)], 28)
			b.set_col(GOLD, LK)
			b.lathe(Vector3.ZERO, [Vector2(R + 0.75, 0.38), Vector2(R + 0.8, 0.46), Vector2(R + 0.7, 0.54)], 28)
			return
		b.set_col(CREME)
		b.lathe(Vector3.ZERO, [Vector2(1.5, 0.5), Vector2(1.5, 5.2)], 12)
		for k in 6:
			b.m = Transform3D(Basis(Vector3.UP, k * TAU / 6), Vector3.ZERO)
			b.set_col(Color.WHITE, A)
			b.poly(StilMesh.bogen(0, 1.0, 1.1, 2.2), -1.46, -1.0)
			b.set_col(Color("ffe9b0"), N, 1.2)
			b.poly(StilMesh.bogen(0, 1.3, 0.75, 1.9), -1.5, -1.0)
		b.m = Transform3D.IDENTITY
		# Zeltdach in Streifen mit Lichterkranz
		var nk := 24
		for k in nk:
			var a0 := k * TAU / nk
			var a1 := (k + 1) * TAU / nk
			var e0 := Vector3(cos(a0), 0, sin(a0))
			var e1 := Vector3(cos(a1), 0, sin(a1))
			b.set_col(Color("e0453f") if k % 2 == 0 else Color("fff6e6"))
			var pr: Array = [Vector2(R + 0.6, 5.2), Vector2(R * 0.62, 6.3), Vector2(R * 0.3, 7.5), Vector2(0.05, 9.4)]
			for q in 3:
				var p: Vector2 = pr[q]
				var p2: Vector2 = pr[q + 1]
				var nn := ((e0 + e1) * 0.5 * (p2.y - p.y) + Vector3.UP * (p.x - p2.x)).normalized()
				b.quad(e0 * p.x + Vector3.UP * p.y, e1 * p.x + Vector3.UP * p.y, e1 * p2.x + Vector3.UP * p2.y, e0 * p2.x + Vector3.UP * p2.y, nn)
			b.set_col(GOLD if k % 2 == 0 else Color("2f6fb8"))
			b.quad(e0 * (R + 0.6) + Vector3.UP * 5.2, e1 * (R + 0.6) + Vector3.UP * 5.2, e1 * (R + 0.65) + Vector3.UP * 4.4, e0 * (R + 0.65) + Vector3.UP * 4.4, (e0 + e1).normalized())
			b.set_col(Color("fff0b0"), N, 2.6)
			b.ball(e0 * (R + 0.72) + Vector3.UP * 4.8, Vector3(0.13, 0.13, 0.13), 6, 5)
		b.set_col(GOLD, LK)
		b.ball(Vector3(0, 9.6, 0), Vector3(0.35, 0.45, 0.35), 9, 7)
		for k in 10:
			var a := k * TAU / 10
			var rr := R - 0.7 if k % 2 == 0 else R - 2.2
			var p := Vector3(cos(a) * rr, 1.5 + sin(k * 2.2) * 0.35, sin(a) * rr)
			b.set_col(GOLD, LK)
			b.tube(Vector3(p.x, 0.5, p.z), Vector3(p.x, 5.4, p.z), 0.05, 0.05, 6)
			b.m = Transform3D(Basis(Vector3.UP, -a - PI * 0.5), p)
			_pferd(b, [Color("fffaf0"), Color("c98a5a"), Color("f2c9d6"), Color("8fb8e0"), Color("5a4a4a")][k % 5], true, 0.85)
			b.m = Transform3D.IDENTITY
	)


static func _pferd(b: StilMesh, f: Color, sattel: bool, s: float, markiert: bool = false) -> void:
	var M := b.m
	b.m = M * Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)
	var y := 0.0 if sattel else 1.25
	b.set_col(f, LK if sattel else StilMesh.MATT)
	b.ball(Vector3(0, y, 0), Vector3(0.78, 0.36, 0.3), 12, 8)
	b.ball(Vector3(0.5, y + 0.05, 0), Vector3(0.36, 0.4, 0.3), 10, 7)
	b.ball(Vector3(-0.55, y + 0.06, 0), Vector3(0.36, 0.38, 0.32), 10, 7)
	var i0 := b.v.size()
	var f0 := b.fern.v.size()
	b.tube(Vector3(0.6, y + 0.15, 0), Vector3(1.0, y + 0.95, 0), 0.25, 0.15, 9)
	b.ball(Vector3(1.14, y + 0.98, 0), Vector3(0.36, 0.17, 0.15), 10, 7)
	b.ball(Vector3(0.98, y + 1.02, 0), Vector3(0.19, 0.2, 0.16), 9, 7)
	for sg: float in [-1.0, 1.0]:
		b.tube(Vector3(0.93, y + 1.15, sg * 0.09), Vector3(0.92, y + 1.36, sg * 0.1), 0.06, 0.0, 5)
	b.set_col(DUNKEL)
	for sg: float in [-1.0, 1.0]:
		b.ball(Vector3(1.1, y + 1.05, sg * 0.14), Vector3(0.04, 0.05, 0.03), 6, 4)
	b.set_col(Color("ffe0a0") if sattel else Color("4a3228"))
	for q in 6:
		b.ball(Vector3(0.52 + q * 0.075, y + 0.42 + q * 0.14, 0), Vector3(0.14, 0.17, 0.08), 6, 5)
	if markiert:
		teil(b, i0, f0, 1.0)
	i0 = b.v.size()
	f0 = b.fern.v.size()
	b.tube(Vector3(-0.85, y + 0.2, 0), Vector3(-1.12, y - 0.45, 0), 0.13, 0.05, 6)
	if markiert:
		teil(b, i0, f0, 4.0)
	b.set_col(f, LK if sattel else StilMesh.MATT)
	for k in 4:
		var x := 0.5 if k < 2 else -0.55
		var z := 0.17 if k % 2 == 0 else -0.17
		i0 = b.v.size()
		f0 = b.fern.v.size()
		if sattel:
			var vo := 0.35 if k < 2 else -0.3
			b.tube(Vector3(x, y - 0.15, z), Vector3(x + vo, y - 0.6, z), 0.13, 0.08, 6)
			b.tube(Vector3(x + vo, y - 0.6, z), Vector3(x + vo - 0.15, y - 0.98, z), 0.08, 0.07, 6)
		else:
			b.tube(Vector3(x, y - 0.1, z), Vector3(x, 0.12, z), 0.14, 0.08, 7)
			b.set_col(DUNKEL)
			b.tube(Vector3(x, 0.14, z), Vector3(x + 0.03, 0.0, z), 0.09, 0.11, 7)
			b.set_col(f)
		if markiert:
			teil(b, i0, f0, 2.0 if k in [0, 3] else 3.0)
	if sattel:
		b.set_col(Color.WHITE, A)
		b.ball(Vector3(-0.02, y + 0.2, 0), Vector3(0.34, 0.24, 0.32), 9, 6)
	b.m = M


static func pferd(v: int) -> ArrayMesh:
	return _hol("pferd%d" % v, func(b: StilMesh) -> void:
		_pferd(b, [Color("fff4e4"), Color("a8683f")][v], false, 1.15, true)
		b.set_col(Color.WHITE, A)
		b.tube(Vector3(0.6, 1.1, 0), Vector3(0.42, 1.75, 0), 0.42, 0.34, 10, false)
	)


## Kutsche, vorn = +X
static func kutsche() -> ArrayMesh:
	return _hol("kutsche", func(b: StilMesh) -> void:
		b.set_col(Color("2f5fa8"), LK)
		b.box(Vector3(0, 1.35, 0), Vector3(2.0, 0.85, 1.4), 0.22, true)
		b.box(Vector3(1.35, 1.3, 0), Vector3(0.9, 0.3, 1.3), 0.1, true)
		b.set_col(Color("e0453f"))
		b.box(Vector3(-0.5, 1.75, 0), Vector3(0.7, 0.3, 1.2), 0.1)
		b.box(Vector3(1.3, 1.75, 0), Vector3(0.5, 0.2, 1.2), 0.08)
		b.set_col(DUNKEL)
		for q in 6:
			var a0 := PI * 0.5 + q * 0.28
			var a1 := a0 + 0.28
			b.quad(Vector3(-0.2 + cos(a0) * 1.0, 1.9 + sin(a0) * 1.15, -0.75), Vector3(-0.2 + cos(a0) * 1.0, 1.9 + sin(a0) * 1.15, 0.75), Vector3(-0.2 + cos(a1) * 1.0, 1.9 + sin(a1) * 1.15, 0.75), Vector3(-0.2 + cos(a1) * 1.0, 1.9 + sin(a1) * 1.15, -0.75), Vector3(cos(a0), sin(a0), 0))
		b.set_col(GOLD, LK)
		for sz: float in [-1.0, 1.0]:
			b.box(Vector3(0, 1.75, sz * 0.72), Vector3(2.0, 0.07, 0.05), 0.0, true)
			for x: float in [-0.85, 1.35]:
				var rr := 0.68 if x < 0 else 0.5
				var o := Vector3(x, rr, sz * 0.85)
				b.set_col(GOLD, LK)
				for k in 14:
					var a0 := k * TAU / 14
					var a1 := (k + 1) * TAU / 14
					b.tube(o + Vector3(cos(a0), sin(a0), 0) * rr, o + Vector3(cos(a1), sin(a1), 0) * rr, 0.06, 0.06, 5, false)
				b.set_col(Color("e0453f"))
				for k in 4:
					var a := k * PI / 4
					b.tube(o - Vector3(cos(a), sin(a), 0) * rr, o + Vector3(cos(a), sin(a), 0) * rr, 0.035, 0.035, 4, false)
		b.set_col(Color("8a5a34"))
		for sz: float in [-0.5, 0.5]:
			b.tube(Vector3(1.7, 1.0, sz), Vector3(4.4, 1.15, sz), 0.05, 0.05, 5)
	)


## Dinge auf dem Gehweg: 0 Fässer, 1 Blumenkübel, 2 Caféhaustisch, 3 Bank, 4 Obstkisten, 5 Handwagen mit Blumen, 6 Fahrrad, 7 Brunnenpumpe
static func strassenkram(v: int) -> ArrayMesh:
	return _hol("skram%d" % v, func(b: StilMesh) -> void:
		var r := _rng(300 + v)
		match v:
			0:
				for q: Array in [[Vector3(-0.5, 0, 0), 0.0], [Vector3(0.5, 0, 0.1), 0.0], [Vector3(0, 1.15, 0.05), 0.0]]:
					var o: Vector3 = q[0]
					b.set_col(Color("a8683c"))
					b.lathe(o, [Vector2(0.36, 0), Vector2(0.48, 0.35), Vector2(0.5, 0.58), Vector2(0.48, 0.8), Vector2(0.36, 1.12), Vector2(0, 1.12)], 14)
					b.set_col(DUNKEL)
					for y: float in [0.2, 0.92]:
						b.lathe(o, [Vector2(0.42, y - 0.05), Vector2(0.47, y - 0.05), Vector2(0.47, y + 0.05), Vector2(0.42, y + 0.05)], 14)
			1:
				b.set_col(Color("d3683f"))
				b.lathe(Vector3.ZERO, [Vector2(0.45, 0), Vector2(0.65, 0.75), Vector2(0.74, 0.75), Vector2(0.74, 0.92), Vector2(0, 0.88)], 14)
				b.set_col(Color("4f9a48"), L)
				b.ball(Vector3(0, 1.25, 0), Vector3(0.75, 0.6, 0.75), 11, 7)
				for k in 26:
					var a := r.randf() * TAU
					var e := r.randf_range(0.1, 1.4)
					b.set_col([Color("ff5f86"), Color("ffd23f"), Color("ffffff"), Color("b06be0")][k % 4], L)
					b.ball(Vector3(cos(a) * cos(e) * 0.76, 1.28 + sin(e) * 0.6, sin(a) * cos(e) * 0.76), Vector3(0.12, 0.12, 0.12), 5, 4)
			2:
				b.set_col(Color.WHITE, A)
				b.lathe(Vector3(0, 0.78, 0), [Vector2(0, 0), Vector2(0.55, 0), Vector2(0.55, 0.06), Vector2(0, 0.06)], 14)
				b.set_col(DUNKEL)
				b.tube(Vector3.ZERO, Vector3(0, 0.8, 0), 0.05, 0.05, 6)
				b.set_col(Color("fffaf0"), LK)
				for sx: float in [-0.22, 0.22]:
					b.tube(Vector3(sx, 0.84, 0), Vector3(sx, 0.96, 0), 0.07, 0.09, 8)
				for sx: float in [-1.0, 1.0]:
					b.set_col(Color("c98a56"))
					b.box(Vector3(sx * 0.95, 0.48, 0), Vector3(0.44, 0.06, 0.44), 0.02, true)
					b.box(Vector3(sx * 1.16, 0.8, 0), Vector3(0.05, 0.5, 0.42), 0.02, true)
					b.set_col(DUNKEL)
					for q in 4:
						var p := Vector3(sx * 0.95 + (0.18 if q < 2 else -0.18), 0, 0.18 if q % 2 == 0 else -0.18)
						b.tube(p, p + Vector3(0, 0.46, 0), 0.025, 0.025, 4)
				# Sonnenschirm
				b.set_col(CREME)
				b.tube(Vector3(0, 0.8, 0), Vector3(0, 2.75, 0), 0.04, 0.04, 6)
				_schirmdach(b, Vector3(0, 2.8, 0), 1.35, 10)
			3:
				b.set_col(Color("b87a48"))
				for k in 3:
					b.box(Vector3(0, 0.5, -0.16 + k * 0.17), Vector3(1.8, 0.06, 0.14), 0.02, true)
					b.box(Vector3(0, 0.72 + k * 0.17, 0.27 + k * 0.03), Vector3(1.8, 0.13, 0.05), 0.02, true)
				b.set_col(DUNKEL)
				for sx: float in [-0.75, 0.75]:
					b.box(Vector3(sx, 0.25, 0), Vector3(0.08, 0.5, 0.5), 0.02)
					b.tube(Vector3(sx, 0.5, 0.24), Vector3(sx, 1.15, 0.36), 0.04, 0.04, 5)
			4:
				for q: Array in [[Vector3(-0.5, 0.25, 0), Color("e8453c")], [Vector3(0.5, 0.25, 0), Color("ff9a2e")], [Vector3(0, 0.75, 0.05), Color("8cc63f")]]:
					b.set_col(Color("c98a56"))
					b.box(q[0], Vector3(0.92, 0.42, 0.7), 0.03, true)
					for i in 4:
						for j in 3:
							b.set_col((q[1] as Color).lightened(r.randf() * 0.15), LK)
							b.ball(q[0] + Vector3(-0.3 + i * 0.2, 0.24, -0.2 + j * 0.2), Vector3(0.12, 0.11, 0.12), 6, 4)
			5:
				b.set_col(Color("6fa8c9"))
				b.box(Vector3(0, 0.75, 0), Vector3(1.9, 0.4, 1.0), 0.05, true)
				b.set_col(Color("8a5a34"))
				for sz: float in [-0.35, 0.35]:
					b.tube(Vector3(0.9, 0.7, sz), Vector3(1.9, 0.95, sz), 0.04, 0.04, 5)
				for sz: float in [-0.58, 0.58]:
					for k in 12:
						var a0 := k * TAU / 12
						var a1 := (k + 1) * TAU / 12
						b.tube(Vector3(-0.2 + cos(a0) * 0.48, 0.48 + sin(a0) * 0.48, sz), Vector3(-0.2 + cos(a1) * 0.48, 0.48 + sin(a1) * 0.48, sz), 0.05, 0.05, 4, false)
					for k in 3:
						var a := k * PI / 3
						b.tube(Vector3(-0.2 - cos(a) * 0.48, 0.48 - sin(a) * 0.48, sz), Vector3(-0.2 + cos(a) * 0.48, 0.48 + sin(a) * 0.48, sz), 0.03, 0.03, 4, false)
				for k in 34:
					var p := Vector3(r.randf_range(-0.85, 0.85), 1.05 + r.randf() * 0.3, r.randf_range(-0.42, 0.42))
					b.set_col(Color("4f9a48") if k % 3 == 0 else [Color("ff5f86"), Color("ffd23f"), Color("ffffff"), Color("b06be0"), Color("ff8a3d")][k % 5], L)
					b.ball(p, Vector3(0.16, 0.15, 0.16), 6, 4)
			6:
				b.set_col(DUNKEL)
				for x: float in [-0.55, 0.55]:
					for k in 14:
						var a0 := k * TAU / 14
						var a1 := (k + 1) * TAU / 14
						b.tube(Vector3(x + cos(a0) * 0.36, 0.36 + sin(a0) * 0.36, 0), Vector3(x + cos(a1) * 0.36, 0.36 + sin(a1) * 0.36, 0), 0.03, 0.03, 4, false)
				b.set_col(Color.WHITE, A)
				for q: Array in [[Vector3(-0.55, 0.36, 0), Vector3(-0.2, 0.85, 0)], [Vector3(-0.2, 0.85, 0), Vector3(0.4, 0.85, 0)], [Vector3(0.4, 0.95, 0), Vector3(0.55, 0.36, 0)], [Vector3(-0.2, 0.85, 0), Vector3(0.0, 0.36, 0)], [Vector3(0.0, 0.36, 0), Vector3(0.4, 0.85, 0)], [Vector3(-0.55, 0.36, 0), Vector3(0, 0.36, 0)]]:
					b.tube(q[0], q[1], 0.03, 0.03, 5)
				b.set_col(Color("8a5a34"))
				b.ball(Vector3(-0.22, 1.0, 0), Vector3(0.17, 0.05, 0.08), 7, 4)
				b.tube(Vector3(0.38, 1.05, -0.24), Vector3(0.38, 1.05, 0.24), 0.025, 0.025, 5)
				b.box(Vector3(0.68, 0.95, 0), Vector3(0.32, 0.24, 0.36), 0.04, true)
				for k in 8:
					b.set_col([Color("ff5f86"), Color("ffd23f"), Color("ffffff")][k % 3], L)
					b.ball(Vector3(0.68 + cos(k * 0.8) * 0.12, 1.14, sin(k * 0.8) * 0.14), Vector3(0.08, 0.08, 0.08), 5, 4)
			7:
				b.set_col(Color("3f7f72"), LK)
				b.lathe(Vector3.ZERO, [Vector2(0.4, 0), Vector2(0.4, 0.2), Vector2(0.24, 0.35), Vector2(0.2, 1.5), Vector2(0.28, 1.6), Vector2(0.1, 1.95), Vector2(0, 2.1)], 10)
				b.tube(Vector3(0, 1.2, 0), Vector3(0, 1.05, -0.55), 0.07, 0.06, 6)
				b.tube(Vector3(0, 1.5, 0), Vector3(0.7, 1.0, 0.1), 0.04, 0.05, 5)
				b.set_col(STEIN)
				b.lathe(Vector3(0, 0, -0.75), [Vector2(0.55, 0), Vector2(0.6, 0.5), Vector2(0.45, 0.5), Vector2(0.4, 0.3)], 10)
	)


static func _schirmdach(b: StilMesh, top: Vector3, rad: float, seg: int) -> void:
	for k in seg:
		var a0 := k * TAU / seg
		var a1 := (k + 1) * TAU / seg
		b.set_col(Color.WHITE if k % 2 == 0 else Color(0.86, 0.86, 0.9), A)
		for q in 2:
			var t0 := q / 2.0
			var t1 := (q + 1) / 2.0
			var f := func(a: float, t: float) -> Vector3: return top + Vector3(cos(a) * rad * t, -rad * 0.42 * t * t, sin(a) * rad * t)
			var n0 := Vector3(cos(a0) * 0.6 * t1, 1, sin(a0) * 0.6 * t1).normalized()
			var n1 := Vector3(cos(a1) * 0.6 * t1, 1, sin(a1) * 0.6 * t1).normalized()
			b.quad_n(f.call(a0, t0), f.call(a1, t0), f.call(a1, t1), f.call(a0, t1), n0, n1, n1, n0)


## Schirm der Schirmgasse, hängt am Seil
static func schwebeschirm() -> ArrayMesh:
	return _hol("schwebeschirm", func(b: StilMesh) -> void:
		_schirmdach(b, Vector3.ZERO, 1.25, 8)
		b.nur_fein = true
		b.set_col(Color("6a4a3a"))
		b.tube(Vector3(0, 0.15, 0), Vector3(0, -1.2, 0), 0.025, 0.025, 4)
		for q in 4:
			var a0 := PI * q / 4.0
			var a1 := PI * (q + 1) / 4.0
			b.tube(Vector3(0.1 - cos(a0) * 0.1, -1.2 - sin(a0) * 0.1, 0), Vector3(0.1 - cos(a1) * 0.1, -1.2 - sin(a1) * 0.1, 0), 0.03, 0.03, 4, false)
		b.nur_fein = false
	)


static func seil() -> ArrayMesh:
	return _hol("seil", func(b: StilMesh) -> void:
		b.set_col(Color("5a4a5e"))
		b.tube(Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), 0.03, 0.03, 4, false)
	)


## Wäscheleine quer über die Gasse, Länge l
static func waesche(l: float, v: int) -> ArrayMesh:
	return _hol("waesche%.1f_%d" % [l, v], func(b: StilMesh) -> void:
		var r := _rng(500 + v)
		var ho := func(x: float) -> float: return -1.1 * (1.0 - pow(x / (l * 0.5), 2.0))
		b.set_col(CREME)
		for k in 16:
			var x0 := (k / 16.0 - 0.5) * l
			var x1 := ((k + 1) / 16.0 - 0.5) * l
			b.tube(Vector3(x0, ho.call(x0), 0), Vector3(x1, ho.call(x1), 0), 0.025, 0.025, 4, false)
		var x := -l * 0.5 + 1.8
		while x < l * 0.5 - 2.4:
			var br := r.randf_range(0.8, 1.7)
			var hh := r.randf_range(0.9, 1.5)
			var f: Color = [Color("ffffff"), Color("ffd0dc"), Color("bfe3ff"), Color("fff0b0"), Color("ff8f7a"), Color("b6e6c4"), Color("8fa8e0")][r.randi() % 7]
			b.set_col(f, S)
			var y: float = ho.call(x + br * 0.5)
			var nn := Vector3(0, 0, 1)
			if r.randf() < 0.4:      # Hemd
				var c := x + br * 0.5
				b.tri(Vector3(c - 0.5, y, 0), Vector3(c + 0.5, y, 0), Vector3(c + 0.42, y - hh, 0), nn, nn, nn, Vector2(0, 0), Vector2(0, 0), Vector2(0, 1))
				b.tri(Vector3(c - 0.5, y, 0), Vector3(c + 0.42, y - hh, 0), Vector3(c - 0.42, y - hh, 0), nn, nn, nn, Vector2(0, 0), Vector2(0, 1), Vector2(0, 1))
				for sx: float in [-1.0, 1.0]:
					b.tri(Vector3(c + sx * 0.5, y, 0), Vector3(c + sx * 0.95, y - 0.45, 0), Vector3(c + sx * 0.45, y - 0.5, 0), nn, nn, nn, Vector2(0, 0), Vector2(0, 0.4), Vector2(0, 0.4))
			else:
				b.tri(Vector3(x, y, 0), Vector3(x + br, y, 0), Vector3(x + br, y - hh, 0), nn, nn, nn, Vector2(0, 0), Vector2(0, 0), Vector2(0, 1))
				b.tri(Vector3(x, y, 0), Vector3(x + br, y - hh, 0), Vector3(x, y - hh, 0), nn, nn, nn, Vector2(0, 0), Vector2(0, 1), Vector2(0, 1))
			b.set_col(Color("e8a05a"))
			b.nur_fein = true
			for q: float in [0.1, br - 0.1]:
				b.box(Vector3(x + q, y + 0.02, 0), Vector3(0.05, 0.18, 0.08))
			b.nur_fein = false
			x += br + r.randf_range(0.15, 0.5)
	)


## Gusseiserne Altstadtlaterne mit Blumenampeln
static func laterne() -> ArrayMesh:
	return _hol("laterne", func(b: StilMesh) -> void:
		b.set_col(Color("2f3f45"))
		b.lathe(Vector3.ZERO, [Vector2(0.36, 0), Vector2(0.36, 0.3), Vector2(0.24, 0.45), Vector2(0.26, 0.7), Vector2(0.11, 1.0), Vector2(0.08, 3.9), Vector2(0.17, 4.0), Vector2(0.17, 4.1), Vector2(0.0, 4.12)], 12)
		b.lathe(Vector3(0, 4.1, 0), [Vector2(0.12, 0), Vector2(0.24, 0.1)], 6)
		b.lathe(Vector3(0, 4.85, 0), [Vector2(0.48, 0), Vector2(0.4, 0.12), Vector2(0.12, 0.4), Vector2(0.06, 0.6), Vector2(0, 0.75)], 6)
		b.set_col(Color("ffe2a0"), N, 1.5)
		b.lathe(Vector3(0, 4.2, 0), [Vector2(0.23, 0), Vector2(0.38, 0.66)], 6)
		b.set_col(Color("2f3f45"))
		b.tube(Vector3(0, 3.5, -0.75), Vector3(0, 3.5, 0.75), 0.035, 0.035, 5)
		for sz: float in [-0.72, 0.72]:
			b.tube(Vector3(0, 3.5, sz), Vector3(0, 3.2, sz), 0.015, 0.015, 3)
			b.set_col(Color("58a63e"), L)
			b.ball(Vector3(0, 3.0, sz), Vector3(0.3, 0.22, 0.3), 8, 5)
			for k in 7:
				b.set_col([Color("ff5f86"), Color("ff8fb3"), Color("ffffff")][k % 3], L)
				b.ball(Vector3(cos(k * 0.9) * 0.26, 3.02 + sin(k * 2.1) * 0.1, sz + sin(k * 0.9) * 0.26), Vector3(0.13, 0.13, 0.13), 6, 4)
			b.set_col(Color("2f3f45"))
	)


# ---------- Bäume ----------
## 0 Linde, 1 Kirschblüte, 2 Ahorn (golden), 3 Zypresse/Pappel, 4 Trauerweide
static func baum(v: int) -> ArrayMesh:
	return _hol("baum%d" % v, func(b: StilMesh) -> void:
		var r := _rng(600 + v)
		b.set_col(Color("7a5238"))
		var nz := FastNoiseLite.new()
		nz.seed = 20 + v
		var beule := func(k: int) -> Callable: return func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 70.0 + Vector3(k * 9, 0, 0)) * 0.32
		if v == 3:
			b.tube(Vector3(0, -0.4, 0), Vector3(0, 2.0, 0), 0.28, 0.2, 7)
			for k in 6:
				b.set_col(Color("4f9446").lightened(k * 0.025), L)
				var t := k / 5.0
				b.ball(Vector3(sin(k * 2.0) * 0.12, 2.6 + k * 1.55, cos(k * 2.0) * 0.12), Vector3(1.15, 1.6, 1.15) * (1.0 - t * 0.62), 10, 7, beule.call(k))
			return
		if v == 4:
			b.tube(Vector3(0, -0.4, 0), Vector3(0.4, 2.8, 0), 0.42, 0.3, 9)
			for k in 5:
				var a := k * TAU / 5
				b.tube(Vector3(0.4, 2.7, 0), Vector3(0.4 + cos(a) * 1.7, 4.9, sin(a) * 1.7), 0.2, 0.08, 6)
			b.set_col(Color("8fbf4a"), L)
			for k in 6:
				var a := k * TAU / 5
				var p := Vector3(0.4 + cos(a) * 1.35, 5.2 + sin(k * 2.3) * 0.25, sin(a) * 1.35) if k < 5 else Vector3(0.4, 6.0, 0)
				b.set_col(Color("93bd52").lerp(Color("aed063"), r.randf()), L)
				b.ball(p, Vector3(1.45, 1.05, 1.45), 12, 7, beule.call(k))
			for k in 120:
				var a := k * 2.4
				var rr := 1.7 + 1.25 * sqrt(r.randf())
				var o := Vector3(0.4 + cos(a) * rr, 5.9 - rr * 0.3, sin(a) * rr)
				var len := r.randf_range(1.8, 4.3)
				b.set_col(Color("86b048").lerp(Color("b9d56c"), r.randf()), L)
				var rip: Array = []
				for q in 6:
					var t := q / 5.0
					rip.append(o + Vector3(cos(a) * 0.55 * sin(t * 1.6), -len * t, sin(a) * 0.55 * sin(t * 1.6)))
				b.nur_fein = k % 3 == 0
				b.blatt(rip, [0.1, 0.15, 0.09, 0.14, 0.08, 0.02], Vector3(-sin(a), 0, cos(a)), 0.2)
			b.nur_fein = false
			return
		b.tube(Vector3(0, -0.4, 0), Vector3(0.1, 3.0, 0), 0.32, 0.22, 8)
		for k in 4:
			var a := k * 1.6 + 0.3
			b.tube(Vector3(0.1, 2.6, 0), Vector3(cos(a) * 1.2, 4.2, sin(a) * 1.2), 0.15, 0.08, 6)
		var gr: Color = [Color("5aa845"), Color("ff9fc4"), Color("f2a53a")][v]
		for k in 8:
			var a := k * 0.9
			var p := Vector3(cos(a) * 1.45, 4.2 + sin(k * 2.0) * 0.5, sin(a) * 1.45) if k > 0 else Vector3(0, 5.6, 0)
			b.set_col(gr.lightened(r.randf() * 0.2).darkened(0.08 if p.y < 4.0 else 0.0), L)
			b.ball(p, Vector3(1.45, 1.25, 1.45), 12, 8, beule.call(k))
		if v == 1:
			b.nur_fein = true
			for k in 60:
				var a := r.randf() * TAU
				var e := r.randf_range(-0.3, 1.4)
				b.set_col(Color("ffe3ee") if k % 2 == 0 else Color("ff7fb0"), L)
				b.ball(Vector3(cos(a) * cos(e) * 2.75, 4.5 + sin(e) * 2.2, sin(a) * cos(e) * 2.75), Vector3(0.17, 0.15, 0.17), 5, 4)
			b.nur_fein = false
	)


static func busch() -> ArrayMesh:
	return StilNatur.busch(1)


## Rebzeile am Burghang, Länge 9
static func reben() -> ArrayMesh:
	return _hol("reben", func(b: StilMesh) -> void:
		var r := _rng(8)
		for k in 9:
			b.set_col(Color("7a5238"))
			b.tube(Vector3(-4 + k, -0.5, 0), Vector3(-4 + k, 1.3, 0), 0.05, 0.05, 4)
			b.set_col(Color("6fae3f").lerp(Color("a5c94a"), r.randf()), L)
			b.ball(Vector3(-4 + k, 1.15, 0), Vector3(0.62, 0.6, 0.42), 7, 5)
	)


static func windmuehle(v: int) -> ArrayMesh:
	return _hol("muehle%d" % v, func(b: StilMesh) -> void:
		var r := _rng(18)
		if v == 0:
			b.set_col(CREME)
			b.lathe(Vector3.ZERO, [Vector2(5.0, -3), Vector2(4.6, 2), Vector2(3.0, 13)], 12)
			b.set_col(HOLZ[0])
			b.lathe(Vector3.ZERO, [Vector2(4.4, 4.6), Vector2(5.6, 4.6), Vector2(5.6, 4.9), Vector2(4.3, 4.9)], 12)
			kegeldach(b, Vector3(0, 13, 0), 3.3, 4.6, ROT, r, 12)
			for k in 4:
				b.m = Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
				b.set_col(Color.WHITE, G, 0.3)
				b.poly(StilMesh.bogen(0, 8.0, 1.1, 1.1), -3.85, -1.0)
			b.m = Transform3D.IDENTITY
			return
		b.set_col(HOLZ[0])
		b.tube(Vector3(0, 0, 0.8), Vector3(0, 0, -0.5), 0.35, 0.3, 8)
		for k in 4:
			b.m = Transform3D(Basis(Vector3(0, 0, 1), k * PI * 0.5), Vector3.ZERO)
			b.set_col(HOLZ[0])
			b.box(Vector3(0, 4.6, 0), Vector3(0.22, 9.2, 0.2), 0.0, true)
			b.set_col(Color("fff8e6"))
			b.box(Vector3(0.75, 5.4, 0.05), Vector3(1.35, 7.2, 0.06), 0.0, true)
			b.set_col(HOLZ[0])
			for q in 6:
				b.box(Vector3(0.7, 2.1 + q * 1.3, 0), Vector3(1.5, 0.1, 0.14), 0.0, true)
		b.m = Transform3D.IDENTITY
	)


# ---------- Kanal ----------
## Steinbrücke über den Kanal: Länge l entlang x, Breite 5
static func bruecke(l: float) -> ArrayMesh:
	return _hol("bruecke%.1f" % l, func(b: StilMesh) -> void:
		var seg := 18
		var ob := func(t: float) -> float: return 0.12 + 1.5 * sin(PI * t)
		var un := func(t: float) -> float: return -2.2 + 2.9 * sqrt(maxf(0.0, 1.0 - pow((t - 0.5) * 2.15, 2.0)))
		for k in seg:
			var t0 := float(k) / seg
			var t1 := float(k + 1) / seg
			var x0 := (t0 - 0.5) * l
			var x1 := (t1 - 0.5) * l
			b.set_col(STEIN_D)
			b.quad(Vector3(x0, ob.call(t0), -2.5), Vector3(x1, ob.call(t1), -2.5), Vector3(x1, ob.call(t1), 2.5), Vector3(x0, ob.call(t0), 2.5), Vector3.UP)
			b.quad(Vector3(x0, un.call(t0), -2.6), Vector3(x1, un.call(t1), -2.6), Vector3(x1, un.call(t1), 2.6), Vector3(x0, un.call(t0), 2.6), Vector3.DOWN)
			for sz: float in [-1.0, 1.0]:
				b.set_col(STEIN if k % 2 == 0 else STEIN.lightened(0.12))
				b.quad(Vector3(x0, un.call(t0), sz * 2.6), Vector3(x1, un.call(t1), sz * 2.6), Vector3(x1, ob.call(t1) + 0.8, sz * 2.6), Vector3(x0, ob.call(t0) + 0.8, sz * 2.6), Vector3(0, 0, sz))
				b.quad(Vector3(x0, ob.call(t0), sz * 2.2), Vector3(x1, ob.call(t1), sz * 2.2), Vector3(x1, ob.call(t1) + 0.8, sz * 2.2), Vector3(x0, ob.call(t0) + 0.8, sz * 2.2), Vector3(0, 0, -sz))
				b.set_col(CREME)
				b.quad(Vector3(x0, ob.call(t0) + 0.82, sz * 2.05), Vector3(x1, ob.call(t1) + 0.82, sz * 2.05), Vector3(x1, ob.call(t1) + 0.82, sz * 2.75), Vector3(x0, ob.call(t0) + 0.82, sz * 2.75), Vector3.UP)
		for t: float in [0.14, 0.38, 0.62, 0.86]:
			for sz: float in [-2.4, 2.4]:
				b.set_col(Color("d3683f"))
				b.box(Vector3((t - 0.5) * l, ob.call(t) + 1.0, sz), Vector3(1.5, 0.34, 0.45), 0.05)
				for q in 6:
					b.set_col([Color("ff5f86"), Color("ffd23f"), Color("ffffff"), Color("ff8a3d")][q % 4], L)
					b.ball(Vector3((t - 0.5) * l - 0.6 + q * 0.24, ob.call(t) + 1.3, sz), Vector3(0.2, 0.2, 0.22), 6, 4)
	)


## Geländer am Kai, Länge 2, mit Blumenkasten
static func gelaender(blumen: bool) -> ArrayMesh:
	return _hol("gelaender%s" % blumen, func(b: StilMesh) -> void:
		b.set_col(Color("2f3f45"))
		b.box(Vector3(0, 0.98, 0), Vector3(2.0, 0.07, 0.07), 0.0, true)
		b.box(Vector3(0, 0.16, 0), Vector3(2.0, 0.05, 0.05), 0.0, true)
		b.tube(Vector3(-1, 0, 0), Vector3(-1, 1.12, 0), 0.05, 0.05, 6)
		b.ball(Vector3(-1, 1.18, 0), Vector3(0.09, 0.09, 0.09), 6, 5)
		b.nur_fein = true
		for k in 9:
			b.box(Vector3(-0.8 + k * 0.2, 0.55, 0), Vector3(0.03, 0.8, 0.03))
		b.nur_fein = false
		if not blumen:
			return
		b.set_col(Color("d3683f"))
		b.box(Vector3(0, 0.86, 0.17), Vector3(1.3, 0.24, 0.24), 0.04, true)
		for q in 7:
			b.set_col([Color("ff5f86"), Color("e8456f"), Color("ff8fb3"), Color("ffffff")][q % 4], L)
			b.ball(Vector3(-0.54 + q * 0.18, 1.05, 0.19), Vector3(0.14, 0.14, 0.14), 6, 4)
			b.set_col(Color("58a63e"), L)
			b.ball(Vector3(-0.54 + q * 0.18, 0.72, 0.3), Vector3(0.11, 0.2, 0.08), 5, 4)
	)


## Mühlrad, dreht um z
static func muehlrad() -> ArrayMesh:
	return _hol("muehlrad", func(b: StilMesh) -> void:
		b.set_col(Color("8a5a34"))
		b.tube(Vector3(0, 0, -1.0), Vector3(0, 0, 1.6), 0.22, 0.22, 8)
		var nk := 14
		for k in nk:
			var a0 := k * TAU / nk
			var a1 := (k + 1) * TAU / nk
			for z: float in [-0.7, 0.7]:
				b.set_col(Color("a8703f"))
				b.tube(Vector3(cos(a0) * 2.7, sin(a0) * 2.7, z), Vector3(cos(a1) * 2.7, sin(a1) * 2.7, z), 0.13, 0.13, 5, false)
				if k % 2 == 0:
					b.tube(Vector3(0, 0, z), Vector3(cos(a0) * 2.7, sin(a0) * 2.7, z), 0.09, 0.09, 5, false)
			b.set_col(Color("c98a56"))
			b.m = Transform3D(Basis(Vector3(0, 0, 1), a0), Vector3.ZERO)
			b.box(Vector3(2.8, 0, 0), Vector3(0.75, 0.09, 1.5), 0.0, true)
			b.m = Transform3D.IDENTITY
	)


## Stocherkahn mit Kissen und Lampions, vorn = +X
static func kahn() -> ArrayMesh:
	return _hol("kahn", func(b: StilMesh) -> void:
		var ns := 10
		var br := func(t: float) -> float: return 0.75 * pow(sin(PI * clampf(0.12 + t * 0.76, 0, 1)), 0.5)
		var ho := func(t: float) -> float: return 0.5 + 1.2 * pow(absf(t - 0.5) * 2.0, 4.0)
		for k in ns:
			var t0 := float(k) / ns
			var t1 := float(k + 1) / ns
			var x0 := (t0 - 0.5) * 6.6
			var x1 := (t1 - 0.5) * 6.6
			for sz: float in [-1.0, 1.0]:
				b.set_col(Color.WHITE, A)
				b.quad(Vector3(x0, -0.3 + ho.call(t0) * 0.5, sz * br.call(t0) * 0.7), Vector3(x1, -0.3 + ho.call(t1) * 0.5, sz * br.call(t1) * 0.7), Vector3(x1, ho.call(t1), sz * br.call(t1)), Vector3(x0, ho.call(t0), sz * br.call(t0)), Vector3(0, -0.2, sz).normalized())
				b.set_col(CREME)
				b.tube(Vector3(x0, ho.call(t0), sz * br.call(t0)), Vector3(x1, ho.call(t1), sz * br.call(t1)), 0.06, 0.06, 5, false)
			b.set_col(Color("c98a56"))
			b.quad(Vector3(x0, 0.15 + (ho.call(t0) - 0.5), -br.call(t0) * 0.9), Vector3(x1, 0.15 + (ho.call(t1) - 0.5), -br.call(t1) * 0.9), Vector3(x1, 0.15 + (ho.call(t1) - 0.5), br.call(t1) * 0.9), Vector3(x0, 0.15 + (ho.call(t0) - 0.5), br.call(t0) * 0.9), Vector3.UP)
		for x: float in [-1.0, 0.6]:
			b.set_col(Color("e0453f"))
			b.box(Vector3(x, 0.4, 0), Vector3(0.5, 0.2, 1.1), 0.08, true)
		b.set_col(CREME)
		for x: float in [-1.8, 1.6]:
			b.tube(Vector3(x, 0.3, 0), Vector3(x, 2.2, 0), 0.04, 0.04, 5)
		b.tube(Vector3(-1.8, 2.2, 0), Vector3(1.6, 2.2, 0), 0.025, 0.025, 4)
		for k in 4:
			b.set_col([Color("ff8a3d"), Color("ff5f86"), Color("ffd23f"), Color("6fd0c0")][k], N, 1.4)
			b.ball(Vector3(-1.3 + k * 0.85, 1.95, 0), Vector3(0.17, 0.2, 0.17), 8, 6)
	)


# ---------- Tiere ----------
## Katze: v 0..2 sitzend, 3 liegend, 4 laufend. Vorn = +X
const KATZE_F := [["f29a45", "fff1dd"], ["3a3644", "f5efe6"], ["b9b4b8", "ffffff"], ["f2d2a4", "fff6e8"], ["6a5a5a", "f0dcc4"]]
static func katze(v: int) -> ArrayMesh:
	return _hol("katze%d" % v, func(b: StilMesh) -> void:
		var f := Color(KATZE_F[v][0])
		var h := Color(KATZE_F[v][1])
		var i0 := 0
		var f0 := 0
		var ko := Vector3(0.2, 0.72, 0)     # Kopfmitte
		if v < 3:
			b.set_col(f)
			b.ball(Vector3(-0.05, 0.26, 0), Vector3(0.27, 0.28, 0.22), 11, 8)
			b.ball(Vector3(0.07, 0.42, 0), Vector3(0.18, 0.28, 0.17), 10, 8)
			b.set_col(h)
			b.ball(Vector3(0.17, 0.4, 0), Vector3(0.1, 0.2, 0.11), 8, 6)
			for sg: float in [-1.0, 1.0]:
				b.tube(Vector3(0.18, 0.35, sg * 0.08), Vector3(0.21, 0.03, sg * 0.08), 0.06, 0.05, 6)
				b.ball(Vector3(0.24, 0.035, sg * 0.08), Vector3(0.08, 0.04, 0.055), 6, 4)
		elif v == 3:
			b.set_col(f)
			b.ball(Vector3(0, 0.17, 0), Vector3(0.42, 0.18, 0.21), 12, 8)
			b.set_col(h)
			for sg: float in [-1.0, 1.0]:
				b.tube(Vector3(0.3, 0.09, sg * 0.1), Vector3(0.58, 0.05, sg * 0.08), 0.055, 0.05, 6)
			ko = Vector3(0.44, 0.34, 0)
		else:
			b.set_col(f)
			b.ball(Vector3(0, 0.42, 0), Vector3(0.4, 0.17, 0.15), 12, 8)
			for k in 4:
				i0 = b.v.size()
				f0 = b.fern.v.size()
				b.set_col(f if k % 2 == 0 else h)
				var x := 0.27 if k < 2 else -0.28
				var z := 0.08 if k % 2 == 0 else -0.08
				b.tube(Vector3(x, 0.4, z), Vector3(x, 0.02, z), 0.06, 0.045, 6)
				teil(b, i0, f0, 2.0 if k in [0, 3] else 3.0)
			ko = Vector3(0.5, 0.62, 0)
		# Kopf
		i0 = b.v.size()
		f0 = b.fern.v.size()
		b.set_col(f)
		b.ball(ko, Vector3(0.19, 0.18, 0.21), 12, 9)
		for sg: float in [-1.0, 1.0]:
			b.set_col(f)
			b.tube(ko + Vector3(-0.02, 0.12, sg * 0.12), ko + Vector3(-0.02, 0.31, sg * 0.15), 0.08, 0.0, 5)
			b.set_col(Color("ff9fae"))
			b.tube(ko + Vector3(0.015, 0.12, sg * 0.12), ko + Vector3(0.01, 0.26, sg * 0.145), 0.05, 0.0, 4)
			b.set_col(Color("9be05a") if v != 2 else Color("6fc3ff"), N, 0.9)
			b.ball(ko + Vector3(0.165, 0.035, sg * 0.08), Vector3(0.03, 0.045, 0.042), 7, 5)
			b.set_col(DUNKEL)
			b.ball(ko + Vector3(0.19, 0.035, sg * 0.08), Vector3(0.015, 0.038, 0.016), 5, 4)
		b.set_col(h)
		b.ball(ko + Vector3(0.15, -0.055, 0), Vector3(0.075, 0.06, 0.09), 8, 6)
		b.set_col(Color("ff8a9a"))
		b.ball(ko + Vector3(0.225, -0.03, 0), Vector3(0.02, 0.018, 0.025), 5, 4)
		teil(b, i0, f0, 1.0)
		# Streifen
		if v in [0, 4]:
			b.set_col(f.darkened(0.3))
			for k in 3:
				b.ball(Vector3(-0.15 + k * 0.1, (0.5 if v == 0 else 0.56) - k * (0.0 if v == 4 else -0.05), 0), Vector3(0.03, 0.05, 0.14), 6, 4)
		# Schwanz: hängt bei sitzenden Katzen herab, bei laufenden steht er hoch
		i0 = b.v.size()
		f0 = b.fern.v.size()
		b.set_col(f)
		var sw: Array = [Vector3(-0.27, 0.12, 0), Vector3(-0.42, 0.05, 0.04), Vector3(-0.5, -0.18, 0.05), Vector3(-0.47, -0.42, 0.03)]
		if v == 4:
			sw = [Vector3(-0.36, 0.48, 0), Vector3(-0.55, 0.6, 0), Vector3(-0.6, 0.85, 0), Vector3(-0.5, 1.05, 0)]
		elif v == 3:
			sw = [Vector3(-0.38, 0.12, 0), Vector3(-0.55, 0.07, 0.08), Vector3(-0.6, 0.06, 0.25), Vector3(-0.45, 0.06, 0.36)]
		for q in 3:
			b.set_col(f if q < 2 else h)
			b.tube(sw[q], sw[q + 1], 0.06, 0.055, 6)
		teil(b, i0, f0, 4.0)
	)


static func taube(v: int) -> ArrayMesh:
	return _hol("taube%d" % v, func(b: StilMesh) -> void:
		var f: Color = [Color("9aa7bd"), Color("f7f7fb")][v]
		b.set_col(f)
		b.ball(Vector3(0, 0.2, 0), Vector3(0.21, 0.13, 0.13), 10, 7)
		b.set_col(f.darkened(0.12))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(-0.05, 0.22, sg * 0.1), Vector3(0.18, 0.09, 0.05), 8, 5)
			b.set_col(Color("ff7a6a"))
			b.tube(Vector3(0.02, 0.1, sg * 0.05), Vector3(0.04, 0.0, sg * 0.05), 0.014, 0.014, 4)
			b.set_col(f.darkened(0.12))
		b.set_col(Color("5a6680") if v == 0 else Color("e6e6f0"))
		b.quad(Vector3(-0.15, 0.21, -0.07), Vector3(-0.15, 0.21, 0.07), Vector3(-0.4, 0.16, 0.09), Vector3(-0.4, 0.16, -0.09), Vector3.UP)
		var i0 := b.v.size()
		var f0 := b.fern.v.size()
		b.set_col(Color("5aa88f") if v == 0 else f)
		b.tube(Vector3(0.12, 0.23, 0), Vector3(0.2, 0.38, 0), 0.085, 0.06, 7)
		b.set_col(f.darkened(0.2) if v == 0 else f)
		b.ball(Vector3(0.22, 0.42, 0), Vector3(0.085, 0.08, 0.075), 8, 6)
		b.set_col(Color("ffb347"))
		b.tube(Vector3(0.29, 0.41, 0), Vector3(0.38, 0.39, 0), 0.022, 0.0, 5)
		b.set_col(DUNKEL)
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.245, 0.435, sg * 0.066), Vector3(0.018, 0.018, 0.012), 5, 4)
		teil(b, i0, f0, 1.0)
	)


## Fliegende Taube (leben art 1)
static func flugtaube(v: int) -> ArrayMesh:
	return _hol("flugtaube%d" % v, func(b: StilMesh) -> void:
		var f: Color = [Color("a9b6cc"), Color("ffffff")][v]
		b.set_col(f)
		b.ball(Vector3.ZERO, Vector3(0.34, 0.14, 0.14), 9, 7)
		b.ball(Vector3(0.32, 0.07, 0), Vector3(0.12, 0.11, 0.1), 7, 5)
		b.set_col(Color("ffb347"))
		b.tube(Vector3(0.42, 0.06, 0), Vector3(0.54, 0.04, 0), 0.03, 0.0, 5)
		for sg: float in [-1.0, 1.0]:
			var pt := [[0.08, 0.2, 0.0], [0.1, 0.19, 0.35], [-0.02, 0.15, 0.65], [-0.18, 0.04, 0.95]]
			for q in 3:
				b.set_col(f if q < 2 else f.darkened(0.35))
				var a: Array = pt[q]
				var c: Array = pt[q + 1]
				b.quad(Vector3(a[0] + a[1], 0.02, sg * a[2]), Vector3(c[0] + c[1], 0.02, sg * c[2]), Vector3(c[0] - c[1], 0.02, sg * c[2]), Vector3(a[0] - a[1], 0.02, sg * a[2]), Vector3.UP)
		b.set_col(f.darkened(0.1))
		b.quad(Vector3(-0.28, 0.01, -0.06), Vector3(-0.28, 0.01, 0.06), Vector3(-0.58, 0.01, 0.17), Vector3(-0.58, 0.01, -0.17), Vector3.UP)
	)


## Schwimmer (leben art 11): 0 Schwan, 1 Ente, 2 Küken
static func schwimmvogel(v: int) -> ArrayMesh:
	return _hol("schwimm%d" % v, func(b: StilMesh) -> void:
		var i0 := 0
		var f0 := 0
		if v == 0:
			b.set_col(Color("ffffff"))
			b.ball(Vector3(0, 0.22, 0), Vector3(0.75, 0.34, 0.42), 13, 9)
			for sg: float in [-1.0, 1.0]:
				b.ball(Vector3(-0.12, 0.42, sg * 0.24), Vector3(0.62, 0.3, 0.16), 11, 7)
				b.ball(Vector3(-0.55, 0.52, sg * 0.2), Vector3(0.34, 0.16, 0.1), 8, 5)
			b.tube(Vector3(-0.6, 0.35, 0), Vector3(-1.0, 0.6, 0), 0.2, 0.03, 7)
			i0 = b.v.size()
			f0 = b.fern.v.size()
			var hals: Array = [Vector3(0.6, 0.3, 0), Vector3(0.85, 0.6, 0), Vector3(0.82, 0.95, 0), Vector3(0.68, 1.25, 0), Vector3(0.78, 1.48, 0)]
			for q in 4:
				b.tube(hals[q], hals[q + 1], 0.15 - q * 0.018, 0.14 - q * 0.018, 8)
			b.ball(Vector3(0.86, 1.52, 0), Vector3(0.17, 0.12, 0.11), 9, 7)
			b.set_col(Color("ff8a2e"))
			b.tube(Vector3(0.98, 1.5, 0), Vector3(1.24, 1.42, 0), 0.07, 0.03, 6)
			b.set_col(DUNKEL)
			b.ball(Vector3(0.99, 1.54, 0), Vector3(0.06, 0.06, 0.07), 6, 5)
			for sg: float in [-1.0, 1.0]:
				b.ball(Vector3(0.92, 1.56, sg * 0.095), Vector3(0.022, 0.025, 0.015), 5, 4)
			teil(b, i0, f0, 1.0)
		else:
			var kl := v == 2
			b.set_col(Color("b08a68") if not kl else Color("ffd84a"))
			b.ball(Vector3(0, 0.12, 0), Vector3(0.36, 0.19, 0.22), 11, 7)
			if not kl:
				b.set_col(Color("e8e0d6"))
				for sg: float in [-1.0, 1.0]:
					b.ball(Vector3(-0.05, 0.2, sg * 0.15), Vector3(0.27, 0.11, 0.08), 8, 5)
			b.tube(Vector3(-0.28, 0.16, 0), Vector3(-0.48, 0.28, 0), 0.09, 0.02, 6)
			i0 = b.v.size()
			f0 = b.fern.v.size()
			b.set_col(Color("2f9a6a") if not kl else Color("ffd84a"), LK)
			b.tube(Vector3(0.24, 0.2, 0), Vector3(0.3, 0.42, 0), 0.09, 0.08, 7)
			b.ball(Vector3(0.33, 0.48, 0), Vector3(0.13, 0.12, 0.11), 9, 7)
			b.set_col(Color("ffb02e"))
			b.ball(Vector3(0.48, 0.45, 0), Vector3(0.1, 0.03, 0.07), 7, 4)
			b.set_col(DUNKEL)
			for sg: float in [-1.0, 1.0]:
				b.ball(Vector3(0.38, 0.51, sg * 0.095), Vector3(0.02, 0.022, 0.014), 5, 4)
			teil(b, i0, f0, 1.0)
	)


## Storchennest mit Storch (Körper steht, Kopf bewegt sich: leben art 9)
static func storch() -> ArrayMesh:
	return _hol("storch", func(b: StilMesh) -> void:
		var r := _rng(12)
		for k in 46:
			var a := r.randf() * TAU
			b.set_col(Color("8a6a48").lerp(Color("b8935f"), r.randf()))
			var p := Vector3(cos(a) * 0.75, 0.1 + r.randf() * 0.4, sin(a) * 0.75)
			b.tube(p, p + Vector3(-sin(a) * 0.9, r.randf_range(-0.1, 0.15), cos(a) * 0.9), 0.04, 0.03, 4)
		b.set_col(Color("8a6a48"))
		b.lathe(Vector3.ZERO, [Vector2(0.5, 0), Vector2(0.9, 0.45), Vector2(0.7, 0.5), Vector2(0, 0.35)], 12)
		b.set_col(Color("ff5f3a"))
		for sg: float in [-0.1, 0.1]:
			b.tube(Vector3(0, 0.4, sg), Vector3(0, 1.3, sg), 0.035, 0.035, 5)
		b.set_col(Color("ffffff"))
		b.ball(Vector3(0, 1.5, 0), Vector3(0.5, 0.28, 0.25), 11, 8)
		b.set_col(Color("2f2b3a"))
		b.ball(Vector3(-0.42, 1.48, 0), Vector3(0.38, 0.16, 0.24), 9, 6)
		var i0 := b.v.size()
		var f0 := b.fern.v.size()
		b.set_col(Color("ffffff"))
		b.tube(Vector3(0.38, 1.6, 0), Vector3(0.55, 2.25, 0), 0.13, 0.08, 7)
		b.ball(Vector3(0.6, 2.33, 0), Vector3(0.16, 0.13, 0.12), 9, 7)
		b.set_col(Color("ff5f3a"))
		b.tube(Vector3(0.72, 2.32, 0), Vector3(1.35, 2.12, 0), 0.055, 0.01, 6)
		b.set_col(DUNKEL)
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.66, 2.37, sg * 0.1), Vector3(0.022, 0.025, 0.016), 5, 4)
		teil(b, i0, f0, 1.0)
	)


# ---------- Straßenbahn und Fallen ----------
## Historische Straßenbahn, Länge 27 entlang x (drei Wagen), rot-creme mit Goldlinien
static func tram() -> ArrayMesh:
	return _hol("tram", func(b: StilMesh) -> void:
		var r := _rng(2)
		for k in 3:
			var x := -9.2 + k * 9.2
			b.set_col(DUNKEL)
			b.box(Vector3(x, 0.45, 0), Vector3(7.4, 0.5, 2.1), 0.1, true)
			b.set_col(Color("d8402f"), LK)
			b.box(Vector3(x, 1.35, 0), Vector3(8.6, 1.4, 2.7), 0.25, true)
			b.set_col(Color("fff0d2"), LK)
			b.box(Vector3(x, 2.75, 0), Vector3(8.5, 1.5, 2.6), 0.15)
			b.set_col(GOLD, LK)
			b.box(Vector3(x, 2.03, 0), Vector3(8.64, 0.1, 2.76), 0.0, true)
			b.set_col(Color("d8402f"), LK)
			b.box(Vector3(x, 3.65, 0), Vector3(8.8, 0.3, 2.9), 0.14, true)
			b.set_col(CREME, LK)
			b.box(Vector3(x, 3.95, 0), Vector3(6.6, 0.4, 1.5), 0.15)
			for sz: float in [-1.0, 1.0]:
				for q in 6:
					var wx := x - 3.3 + q * 1.32
					b.set_col(Color.WHITE, G, r.randf())
					b.quad(Vector3(wx - 0.5, 2.2, sz * 1.32), Vector3(wx + 0.5, 2.2, sz * 1.32), Vector3(wx + 0.5, 3.3, sz * 1.32), Vector3(wx - 0.5, 3.3, sz * 1.32), Vector3(0, 0, sz))
				for q: float in [-2.6, 2.6]:
					b.set_col(Color("3a3f4e"))
					b.tube(Vector3(x + q, 0.42, sz * 1.05), Vector3(x + q, 0.42, sz * 0.8), 0.42, 0.42, 12)
				b.set_col(GOLD, LK)
				b.nur_fein = true
				b.m = Transform3D(Basis(Vector3.UP, 0.0 if sz < 0 else PI), Vector3(x, 1.35, sz * 1.36))
				StilHaus.schrift(b, "ALTSTADT", Vector3.ZERO, 0.6)
				b.m = Transform3D.IDENTITY
				b.nur_fein = false
		for sx: float in [-1.0, 1.0]:
			b.m = Transform3D(Basis(Vector3.UP, PI * 0.5 * -sx), Vector3(sx * 13.5, 0, 0))
			b.set_col(Color.WHITE, G, 0.2)
			b.quad(Vector3(-1.0, 2.2, -0.06), Vector3(1.0, 2.2, -0.06), Vector3(1.0, 3.3, -0.06), Vector3(-1.0, 3.3, -0.06), Vector3(0, 0, -1))
			b.set_col(Color("fff2c0"), N, 2.6)
			b.poly(_kreis(0, 1.45, 0.3, 14), -0.12, -1.0)
			b.m = Transform3D.IDENTITY
		b.set_col(DUNKEL)
		b.tube(Vector3(0, 4.1, 0), Vector3(-1.4, 5.0, 0), 0.05, 0.05, 5)
		b.tube(Vector3(-1.4, 5.0, 0), Vector3(0, 5.8, 0), 0.05, 0.05, 5)
		b.box(Vector3(0, 5.85, 0), Vector3(0.12, 0.08, 1.5), 0.0, true)
	)


## Torhaus der Straßenbahn: dunkle Einfahrt mit Bogen, Breite 9, so tief (28), dass die Bahn darin verschwindet
static func tramdepot() -> ArrayMesh:
	return _hol("tramdepot", func(b: StilMesh) -> void:
		var r := _rng(4)
		b.set_col(Color("d99a72"))
		for sx: float in [-1.0, 1.0]:
			b.box(Vector3(sx * 3.35, 1.7, 14), Vector3(2.3, 9.4, 28), 0.08)
		b.box(Vector3(0, 7.6, 14), Vector3(9, 3.0, 28), 0.08, true)
		b.box(Vector3(0, 3.0, 27.8), Vector3(6, 7, 0.4))
		for k in 9:
			var a0 := PI * k / 9
			var a1 := PI * (k + 1) / 9
			b.set_col(CREME if k % 2 == 0 else STEIN)
			b.quad(Vector3(cos(a0) * 2.2, 4.4 + sin(a0) * 1.6, -0.06), Vector3(cos(a1) * 2.2, 4.4 + sin(a1) * 1.6, -0.06), Vector3(cos(a1) * 2.9, 4.4 + sin(a1) * 2.3, -0.06), Vector3(cos(a0) * 2.9, 4.4 + sin(a0) * 2.3, -0.06), Vector3(0, 0, -1))
			b.set_col(Color("d99a72"))
			b.quad(Vector3(cos(a0) * 2.2, 4.4 + sin(a0) * 1.6, -0.02), Vector3(cos(a1) * 2.2, 4.4 + sin(a1) * 1.6, -0.02), Vector3(cos(a1) * 2.3, 6.3, -0.02), Vector3(cos(a0) * 2.3, 6.3, -0.02), Vector3(0, 0, -1))
		b.set_col(Color("2f4a5e"))
		b.box(Vector3(0, 7.5, -0.1), Vector3(6.8, 0.9, 0.2), 0.05, true)
		b.set_col(Color("ffe3a0"), N, 1.0)
		StilHaus.schrift(b, "TRAMBAHN", Vector3(0, 7.5, -0.23), 0.62)
		b.m = _quer(9, 14)
		dach(b, 28.6, 9.1, 9, 5.6, ROT, r, 0.35)
		b.m = Transform3D.IDENTITY
		b.set_col(Color("d99a72"))
		b.m = _quer(9, 0)
		giebelwand(b, 0, 1.0, 9.1, 9, 5.6)
		giebelwand(b, -28.0, -1.0, 9.1, 9, 5.6)
		b.m = Transform3D.IDENTITY
		uhr(b, 0, 11.2, 0, 1.2)
	)


static func gleis() -> ArrayMesh:
	return _hol("gleis", func(b: StilMesh) -> void:
		b.set_col(Color("7f8796"), LK)
		for z: float in [-0.75, 0.75]:
			b.box(Vector3(0, 0, z), Vector3(1.0, 0.05, 0.13))
	)


## Baugerüst (kippt um die Kante z = 0, steht nach -z), Maße wie trap_model.gd
static func geruest() -> ArrayMesh:
	return _hol("geruest", func(b: StilMesh) -> void:
		for i in 4:
			var x := -3.5 + i * 7.0 / 3.0
			for z: float in [0.0, -1.3]:
				b.set_col(Color("ffb627"))
				b.tube(Vector3(x, 0, z), Vector3(x, 4.7, z), 0.07, 0.07, 7)
		for lv: float in [1.5, 3.0, 4.5]:
			for k in 3:
				b.set_col(Color("d99a62").lightened(0.08 * (k % 2)))
				b.box(Vector3(0, lv, -0.2 - k * 0.45), Vector3(7.3, 0.09, 0.42), 0.02, true)
			b.set_col(Color("ffb627"))
			b.tube(Vector3(-3.5, lv + 0.7, 0), Vector3(3.5, lv + 0.7, 0), 0.05, 0.05, 6)
		for i in 3:
			b.set_col(Color("f7f3e8"))
			b.tube(Vector3(-3.5 + i * 7.0 / 3.0, 0.1, 0), Vector3(-3.5 + (i + 1) * 7.0 / 3.0, 1.5, 0), 0.045, 0.045, 5)
		b.set_col(Color("3aa6b8"), S)
		for k in 7:
			b.set_col(Color("3aa6b8") if k % 2 == 0 else Color("f7f3e8"), S)
			b.quad(Vector3(-3.5 + k, 3.05, 0.09), Vector3(-2.5 + k, 3.05, 0.09), Vector3(-2.5 + k, 4.5, 0.09), Vector3(-3.5 + k, 4.5, 0.09), Vector3(0, 0, 1))
		b.set_col(Color("e0453f"), LK)
		for x: float in [-2.6, 1.8]:
			b.tube(Vector3(x, 1.55, -0.6), Vector3(x, 1.95, -0.6), 0.2, 0.24, 10)
	)


static func werbetafel() -> ArrayMesh:
	return _hol("werbetafel", func(b: StilMesh) -> void:
		b.set_col(Color("6a4028"))
		for x: float in [-2.2, 2.2]:
			b.box(Vector3(x, 1.3, -0.15), Vector3(0.28, 2.6, 0.28), 0.04)
		b.set_col(Color("8a5a34"))
		b.box(Vector3(0, 3.3, -0.15), Vector3(6.0, 3.2, 0.3), 0.1, true)
		b.set_col(Color("fff3dd"))
		b.box(Vector3(0, 3.3, 0.0), Vector3(5.6, 2.8, 0.12), 0.05, true)
		b.set_col(Color("e0453f"))
		b.m = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 0))
		StilHaus.schrift(b, "TURBOTTO", Vector3(0, 3.7, -0.1), 0.86)
		b.set_col(Color("2f5fa8"))
		StilHaus.schrift(b, "LIMONADE", Vector3(0, 2.6, -0.1), 0.66)
		b.m = Transform3D.IDENTITY
	)
