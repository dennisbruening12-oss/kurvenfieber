class_name StilHafen
extends RefCounted
## Bauteile der Strecke Hafen im stilisierten Look: Container, Kräne, Schiffe, Speicherstadt, Wahrzeichen,
## Hafenkram und Tiere (Robben, Pelikane, Möwen, Wal). Alles prozedural, ein Material (stil.gdshader),
## Bewegtes mit leben_hafen.gdshader.

const A := StilMesh.AKZENT
const N := StilMesh.NEON
const S := StilMesh.STOFF
const LK := StilMesh.LACK
const W := StilMesh.WAND
const G := StilMesh.GLAS

const WEISS := Color("fffaf0")
const STAHL := Color("3d4a63")
const GELB := Color("ffc233")
const ROT := Color("f0523f")
const TEAL := Color("16a0a8")
const NAVY := Color("223a6b")

const LINIEN := ["VELARIA", "KAI & CO", "NOVA", "ORBIT", "TURBOTTO", "ZITRO", "FIEBER"]


static func _hol(key: String, f: Callable) -> ArrayMesh:
	return StilNatur._hol("hf_" + key, f)


static func _rng(s: int) -> RandomNumberGenerator:
	return StilNatur._rng(s)


## Nur in der Fernfassung: schlichter Kasten statt vieler kleiner Teile
static func _fern_box(b: StilMesh, p: Vector3, s: Vector3, c: Color, k: float) -> void:
	b.fern.m = b.m
	b.fern.set_col(c, k)
	b.fern.box(p, s, 0.0, true)


## Fachwerkträger von a nach b (Rechteckquerschnitt b0 x h0)
static func traeger(b: StilMesh, a: Vector3, e: Vector3, br: float, ho: float, feld: float, r: float) -> void:
	var d := e - a
	var len := d.length()
	d /= len
	var sx := d.cross(Vector3.UP).normalized() if absf(d.y) < 0.9 else Vector3.RIGHT
	var up := sx.cross(d).normalized()
	var ek := [sx * br * 0.5 + up * ho * 0.5, -sx * br * 0.5 + up * ho * 0.5, -sx * br * 0.5 - up * ho * 0.5, sx * br * 0.5 - up * ho * 0.5]
	for k in 4:
		b.tube(a + ek[k], e + ek[k], r, r, 6)
	var n := maxi(1, int(roundf(len / feld)))
	for q in n:
		var p0 := a + d * len * q / n
		var p1 := a + d * len * (q + 1) / n
		for k in 4:
			var k1 := (k + 1) % 4
			b.tube(p0 + ek[k], p1 + ek[k1], r * 0.55, r * 0.55, 5, false)
			b.tube(p0 + ek[k], p0 + ek[k1], r * 0.55, r * 0.55, 5, false)


static func seil(b: StilMesh, a: Vector3, e: Vector3, r: float = 0.05) -> void:
	b.tube(a, e, r, r, 5, false)


# ---------- Container ----------
## Länge entlang x, Boden Mitte = Ursprung, gleiche Maße wie der gekaufte Bausatz (darum passen Lage und Kollision).
## v 0..4: 40 Fuß (Farbe je Kopie), 5: Kühlcontainer, 6: 20 Fuß, 7: 20 Fuß offen mit Plane
static func container(v: int) -> ArrayMesh:
	return _hol("cont%d" % v, func(b: StilMesh) -> void:
		var l := 12.2 if v < 6 else 6.1
		var h: float = [2.88, 2.88, 2.58, 2.88, 2.58, 2.88, 2.58, 2.4][v]
		var w := 2.43
		var kuehl := v == 5
		var kf := A if not kuehl else StilMesh.MATT
		var kc := Color.WHITE if not kuehl else Color("f7fbff")
		_fern_box(b, Vector3(0, h * 0.5, 0), Vector3(l, h, w), kc, kf)
		b.nur_fein = true
		var dk := Color(0.8, 0.8, 0.84) if not kuehl else Color("d4e2ee")
		# Rahmen
		b.set_col(dk, kf)
		for sz: float in [-1.0, 1.0]:
			b.box(Vector3(0, 0.09, sz * (w * 0.5 - 0.07)), Vector3(l, 0.18, 0.14), 0.02, true)
			b.box(Vector3(0, h - 0.07, sz * (w * 0.5 - 0.06)), Vector3(l, 0.14, 0.12), 0.02)
			for sx: float in [-1.0, 1.0]:
				b.box(Vector3(sx * (l * 0.5 - 0.09), h * 0.5, sz * (w * 0.5 - 0.09)), Vector3(0.18, h, 0.18), 0.03)
		# Eckbeschläge
		b.set_col(STAHL)
		for sz: float in [-1.0, 1.0]:
			for sx: float in [-1.0, 1.0]:
				for y: float in [0.07, h - 0.07]:
					b.box(Vector3(sx * (l * 0.5 - 0.1), y, sz * (w * 0.5 - 0.09)), Vector3(0.24, 0.16, 0.2), 0.02, true)
		# Trapezblech: Seiten und Dach
		var nr := int(l / 0.5)
		for k in nr:
			var x0 := -l * 0.5 + 0.18 + (l - 0.36) * k / nr
			var br := (l - 0.36) / nr
			for sz: float in [-1.0, 1.0]:
				var zo := sz * (w * 0.5 - 0.02)
				var zi := sz * (w * 0.5 - 0.1)
				var q := [[0.0, zo], [0.4, zo], [0.55, zi], [0.85, zi], [1.0, zo]]
				for i in 4:
					b.set_col(kc if i != 2 else dk, kf)
					var xa: float = x0 + br * q[i][0]
					var xb: float = x0 + br * q[i + 1][0]
					var za: float = q[i][1]
					var zb: float = q[i + 1][1]
					var nn := Vector3(-(zb - za) * sz, 0, (xb - xa)).normalized() * Vector3(1, 1, sz)
					b.quad(Vector3(xa, 0.16, za), Vector3(xb, 0.16, zb), Vector3(xb, h - 0.12, zb), Vector3(xa, h - 0.12, za), nn)
		b.set_col(kc, kf)
		if v != 7:
			b.quad(Vector3(-l * 0.5, h - 0.03, -w * 0.5), Vector3(l * 0.5, h - 0.03, -w * 0.5), Vector3(l * 0.5, h - 0.03, w * 0.5), Vector3(-l * 0.5, h - 0.03, w * 0.5), Vector3.UP)
		else:
			b.set_col(Color("fff1d2"), S)
			for k in 8:
				var x0 := -l * 0.5 + l * k / 8.0
				var x1 := x0 + l / 8.0
				for sz: float in [-1.0, 1.0]:
					b.quad(Vector3(x0, h + 0.42, 0), Vector3(x1, h + 0.42, 0), Vector3(x1, h - 0.1, sz * w * 0.52), Vector3(x0, h - 0.1, sz * w * 0.52), Vector3(0, 0.9, sz * 0.4).normalized())
		# Stirnwand und Türen mit Verschlussstangen
		for sx: float in [-1.0, 1.0]:
			b.set_col(kc, kf)
			var xx := sx * (l * 0.5 - 0.04)
			b.quad(Vector3(xx, 0.1, -w * 0.5), Vector3(xx, 0.1, w * 0.5), Vector3(xx, h, w * 0.5), Vector3(xx, h, -w * 0.5), Vector3(sx, 0, 0))
			if kuehl and sx < 0.0:
				b.set_col(Color("cbd8e4"))
				b.box(Vector3(xx, h * 0.55, 0), Vector3(0.16, h * 0.7, w * 0.8), 0.03, true)
				b.set_col(STAHL)
				b.m = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(xx - 0.05, h * 0.66, 0))
				b.lathe(Vector3.ZERO, [Vector2(0.55, 0), Vector2(0.55, 0.08), Vector2(0, 0.08)], 14)
				b.m = Transform3D.IDENTITY
				continue
			b.set_col(WEISS)
			for z: float in [-0.8, -0.35, 0.35, 0.8]:
				b.tube(Vector3(xx + sx * 0.06, 0.15, z), Vector3(xx + sx * 0.06, h - 0.1, z), 0.035, 0.035, 5)
				b.box(Vector3(xx + sx * 0.08, h * 0.42, z), Vector3(0.05, 0.08, 0.34), 0.0, true)
			b.set_col(STAHL)
			b.box(Vector3(xx + sx * 0.01, h * 0.5, 0), Vector3(0.04, h - 0.2, 0.05), 0.0, true)
		# Schriftzug der Reederei
		b.set_col(WEISS if not kuehl else TEAL)
		var wort: String = LINIEN[v % LINIEN.size()] if v < 6 else ["FIEBER", "NOVA"][v - 6]
		for q in 2:
			b.m = Transform3D(Basis(Vector3.UP, PI * q), Vector3.ZERO)
			StilHaus.schrift(b, wort, Vector3(0, h * 0.52, -w * 0.5 + 0.0), 1.0 if l > 8.0 else 0.75)
		b.m = Transform3D.IDENTITY
		b.nur_fein = false
	)


# ---------- Kräne ----------
## Containerbrücke: Kaikante bei z = +8, Ausleger zeigt nach +z über das Schiff. hoch = Ausleger hochgeklappt
static func bruecke(hoch: bool) -> ArrayMesh:
	return _hol("sts%s" % hoch, func(b: StilMesh) -> void:
		var H := 31.0
		# Fahrwerke
		for sx: float in [-1.0, 1.0]:
			for z: float in [-9.0, 6.0]:
				b.set_col(STAHL)
				b.box(Vector3(sx * 9.0, 1.2, z), Vector3(5.6, 0.9, 1.2), 0.12, true)
				for q in 4:
					b.tube(Vector3(sx * 9.0 - 2.1 + q * 1.4, 0.5, z - 0.35), Vector3(sx * 9.0 - 2.1 + q * 1.4, 0.5, z + 0.35), 0.5, 0.5, 12)
				b.set_col(GELB)
				b.box(Vector3(sx * 11.95, 1.2, z), Vector3(0.35, 0.8, 1.0), 0.05, true)
				# Beine (Farbe je Kran)
				b.set_col(Color.WHITE, A)
				b.box(Vector3(sx * 9.0, 1.6 + H * 0.5, z), Vector3(1.5, H, 1.5), 0.16)
			# Querriegel und Diagonalen in Fahrtrichtung zum Wasser
			b.set_col(Color.WHITE, A)
			b.box(Vector3(sx * 9.0, 12.0, -1.5), Vector3(1.2, 1.5, 15.0), 0.12, true)
			b.tube(Vector3(sx * 9.0, 12.6, -8.6), Vector3(sx * 9.0, H, 5.6), 0.42, 0.42, 8)
			b.set_col(WEISS)
			b.box(Vector3(sx * 9.0, H + 1.4, -1.5), Vector3(1.3, 1.6, 18.0), 0.12, true)
		for z: float in [-9.0, 6.0]:
			b.set_col(WEISS)
			b.box(Vector3(0, H + 1.4, z), Vector3(18.0, 1.6, 1.3), 0.12, true)
			b.set_col(Color.WHITE, A)
			b.box(Vector3(0, 12.0, z), Vector3(18.0, 1.4, 1.1), 0.12, true)
		# Name der Reederei quer zwischen den Beinen
		b.set_col(WEISS, N, 1.0)
		for q in 2:
			b.m = Transform3D(Basis(Vector3.UP, PI * q), Vector3(0, 12.0, -9.0 if q == 0 else 6.0))
			StilHaus.schrift(b, "HAFEN VELARIA", Vector3(0, 0, -0.62), 1.25)
		b.m = Transform3D.IDENTITY
		# Bock (A-Rahmen) mit Abspannung
		b.set_col(Color.WHITE, A)
		var sp := Vector3(0, H + 19.0, 3.0)
		for sx: float in [-1.0, 1.0]:
			b.tube(Vector3(sx * 9.0, H + 2.0, 6.0), sp + Vector3(sx * 1.6, 0, 0), 0.5, 0.36, 9)
			b.tube(Vector3(sx * 9.0, H + 2.0, -9.0), sp + Vector3(sx * 1.6, 0, 0), 0.36, 0.3, 8)
		b.box(sp, Vector3(4.6, 0.9, 1.2), 0.12, true)
		b.set_col(ROT, N, 2.4)
		b.ball(sp + Vector3(0, 0.9, 0), Vector3(0.35, 0.35, 0.35), 8, 6)
		# Ausleger
		var hinten := Vector3(0, H + 1.6, -26.0)
		var gelenk := Vector3(0, H + 1.6, 8.0)
		var spitze := Vector3(0, H + 1.6, 44.0) if not hoch else Vector3(0, H + 34.0, 19.0)
		for sx: float in [-1.0, 1.0]:
			b.set_col(WEISS)
			b.box(Vector3(sx * 2.3, H + 1.4, -9.0), Vector3(0.7, 1.5, 34.0), 0.08, true)
			var d := spitze - gelenk
			b.m = Transform3D(Basis.looking_at(-d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.BACK), gelenk + Vector3(sx * 2.3, 0, 0))
			var le := d.length()
			for q in 6:
				b.set_col(WEISS if q % 2 == 0 else ROT)
				b.box(Vector3(0, -0.2, le * (q + 0.5) / 6.0), Vector3(0.7, 1.5, le / 6.0), 0.06, true)
			b.m = Transform3D.IDENTITY
		b.set_col(STAHL)
		for q in 9:
			var t := q / 8.0
			var p := gelenk.lerp(spitze, t)
			b.tube(p - Vector3(2.3, 0, 0), p + Vector3(2.3, 0, 0), 0.16, 0.16, 6)
			var p2 := gelenk.lerp(hinten, t)
			b.tube(p2 - Vector3(2.3, 0, 0), p2 + Vector3(2.3, 0, 0), 0.16, 0.16, 6)
		for sx: float in [-1.0, 1.0]:
			for t: float in [0.45, 0.92]:
				b.tube(sp + Vector3(sx * 1.6, 0, 0), gelenk.lerp(spitze, t) + Vector3(sx * 2.3, 0.6, 0), 0.13, 0.13, 6)
			b.tube(sp + Vector3(sx * 1.6, 0, 0), hinten + Vector3(sx * 2.3, 0.6, 3.0), 0.13, 0.13, 6)
		# Maschinenhaus
		b.set_col(WEISS)
		b.box(Vector3(0, H + 4.4, -15.5), Vector3(6.4, 4.0, 9.5), 0.25, true)
		b.set_col(Color.WHITE, A)
		b.box(Vector3(0, H + 6.55, -15.5), Vector3(6.9, 0.35, 10.0), 0.1, true)
		b.set_col(Color.WHITE, G, 0.2)
		for sx: float in [-1.0, 1.0]:
			for q in 3:
				var x := sx * 3.23
				var z := -18.4 + q * 2.9
				b.quad(Vector3(x, H + 4.0, z - 0.8), Vector3(x, H + 4.0, z + 0.8), Vector3(x, H + 5.4, z + 0.8), Vector3(x, H + 5.4, z - 0.8), Vector3(sx, 0, 0))
		# Treppenturm
		b.set_col(GELB)
		for q in 9:
			var y := 2.0 + q * 3.2
			var s := 1.0 if q % 2 == 0 else -1.0
			b.box(Vector3(-10.4, y + 1.6, -9.0), Vector3(1.0, 0.12, 3.4), 0.0, true)
			b.tube(Vector3(-10.4, y, -9.0 - s * 1.5), Vector3(-10.4, y + 1.6, -9.0 + s * 1.5), 0.07, 0.07, 5)
			b.tube(Vector3(-10.9, y + 2.6, -10.6), Vector3(-10.9, y + 2.6, -7.4), 0.06, 0.06, 4)
	)


## Laufkatze mit Greifrahmen und Container. UV2.y: Anteil, mit dem sich das Teil absenkt (Shader)
static func katze(mit: bool) -> ArrayMesh:
	return _hol("katze%s" % mit, func(b: StilMesh) -> void:
		b.set_col(GELB)
		b.box(Vector3(0, 0, 0), Vector3(5.2, 0.8, 3.4), 0.1, true)
		b.set_col(WEISS)
		b.box(Vector3(1.6, -1.6, 2.6), Vector3(1.9, 2.0, 1.9), 0.18, true)
		b.set_col(Color.WHITE, G)
		b.quad(Vector3(0.75, -2.3, 3.57), Vector3(2.45, -2.3, 3.57), Vector3(2.45, -1.0, 3.57), Vector3(0.75, -1.0, 3.57), Vector3.BACK)
		var i0 := b.v.size()
		b.set_col(STAHL)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-0.8, 0.8]:
				b.tube(Vector3(sx * 1.8, -8.0, sz), Vector3(sx * 1.8, -0.4, sz), 0.06, 0.06, 5, false)
		for i in range(i0, b.v.size()):
			b.uv2[i] = Vector2(0, clampf(-(b.v[i].y + 0.4) / 7.6, 0.0, 1.0))
		b.set_col(GELB, StilMesh.MATT, 1.0)
		b.box(Vector3(0, -8.1, 0), Vector3(12.0, 0.4, 0.7), 0.06, true)
		for sx: float in [-1.0, 1.0]:
			b.box(Vector3(sx * 5.9, -8.2, 0), Vector3(0.4, 0.5, 2.5), 0.05, true)
		if mit:
			b.set_col(Color.WHITE, A, 1.0)
			b.box(Vector3(0, -9.8, 0), Vector3(12.2, 2.7, 2.43), 0.05, true)
			b.set_col(Color(0.8, 0.8, 0.84), A, 1.0)
			for q in 20:
				for sz: float in [-1.0, 1.0]:
					b.box(Vector3(-5.7 + q * 0.6, -9.8, sz * 1.23), Vector3(0.26, 2.4, 0.08))
		# Fernfassung kennt die Absenkung der Seile nicht: gleiche Werte setzen
		for i in b.fern.v.size():
			if b.fern.v[i].y < -3.0 and b.fern.uv2[i].y < 0.01:
				b.fern.uv2[i].y = 1.0
	)


## Stapelkran (Portal auf Reifen) über den Containerreihen, Spannweite sw entlang x, fährt optisch entlang z
static func portal(sw: float) -> ArrayMesh:
	return _hol("rtg%.0f" % sw, func(b: StilMesh) -> void:
		var H := 17.0
		for sx: float in [-1.0, 1.0]:
			var x := sx * sw * 0.5
			b.set_col(Color.WHITE, A)
			for z: float in [-4.0, 4.0]:
				b.box(Vector3(x, H * 0.5 + 1.0, z), Vector3(0.9, H - 1.0, 0.9), 0.1)
			b.box(Vector3(x, 1.9, 0), Vector3(1.1, 1.0, 11.0), 0.1, true)
			b.tube(Vector3(x, 3.0, -4.0), Vector3(x, H - 1.0, 4.0), 0.22, 0.22, 7)
			b.set_col(Color("2c3147"))
			for z: float in [-4.6, -3.0, 3.0, 4.6]:
				b.tube(Vector3(x - 0.35, 0.75, z), Vector3(x + 0.35, 0.75, z), 0.75, 0.75, 14)
			b.set_col(GELB)
			for z: float in [-5.7, 5.7]:
				b.box(Vector3(x, 1.4, z), Vector3(1.0, 1.4, 0.3), 0.05, true)
		for z: float in [-4.0, 4.0]:
			b.set_col(WEISS)
			b.box(Vector3(0, H + 0.4, z), Vector3(sw + 2.4, 1.6, 1.0), 0.12, true)
		b.set_col(WEISS, N, 1.0)
		for q in 2:
			b.m = Transform3D(Basis(Vector3.UP, PI * q), Vector3.ZERO)
			b.set_col(NAVY)
			StilHaus.schrift(b, "KAI & CO", Vector3(0, H + 0.4, -4.52), 1.1)
		b.m = Transform3D.IDENTITY
	)


## Riesiger Werftkran quer über die Strecke: Stützen bei x = +-28, Träger ab Höhe 20
static func werftkran() -> ArrayMesh:
	return _hol("werft", func(b: StilMesh) -> void:
		for sx: float in [-1.0, 1.0]:
			for z: float in [-7.0, 7.0]:
				for q in 5:
					b.set_col(WEISS if q % 2 == 1 else NAVY)
					var t0 := q / 5.0
					var t1 := (q + 1) / 5.0
					b.tube(Vector3(sx * 28.0, 1.5 + t0 * 19.5, z * (1.0 - t0 * 0.55)), Vector3(sx * 28.0, 1.5 + t1 * 19.5, z * (1.0 - t1 * 0.55)), 0.85, 0.85, 12)
			b.set_col(STAHL)
			b.box(Vector3(sx * 28.0, 1.0, 0), Vector3(2.0, 1.5, 18.0), 0.2, true)
			for q in 6:
				b.tube(Vector3(sx * 28.0 - 0.5, 0.5, -7.5 + q * 3.0), Vector3(sx * 28.0 + 0.5, 0.5, -7.5 + q * 3.0), 0.5, 0.5, 12)
		for z: float in [-2.4, 2.4]:
			b.set_col(NAVY)
			b.box(Vector3(0, 22.4, z), Vector3(66.0, 3.6, 1.6), 0.2, true)
			b.set_col(GELB)
			b.box(Vector3(0, 24.35, z), Vector3(66.4, 0.3, 1.9), 0.05, true)
		b.set_col(WEISS, N, 1.3)
		for q in 2:
			b.m = Transform3D(Basis(Vector3.UP, PI * q), Vector3.ZERO)
			StilHaus.schrift(b, "WERFT VELARIA", Vector3(0, 22.4, -3.28), 2.7)
		b.m = Transform3D.IDENTITY
		b.set_col(STAHL)
		for q in 14:
			b.box(Vector3(-31.0 + q * 4.77, 20.8, 0), Vector3(0.4, 0.4, 4.0), 0.0, true)
		b.set_col(ROT)
		b.box(Vector3(20.0, 26.2, 0), Vector3(7.0, 3.4, 5.6), 0.25, true)
		b.set_col(Color.WHITE, G, 0.3)
		for sz: float in [-1.0, 1.0]:
			b.quad(Vector3(17.4, 25.6, sz * 2.83), Vector3(22.6, 25.6, sz * 2.83), Vector3(22.6, 27.1, sz * 2.83), Vector3(17.4, 27.1, sz * 2.83), Vector3(0, 0, sz))
	)


## Pendelnde Kranlast über der Fahrbahn (Hindernis): Kiste 2,8 m, Seil bis zum Werftkran
static func kranlast() -> ArrayMesh:
	return _hol("kranlast", func(b: StilMesh) -> void:
		b.set_col(ROT)
		b.box(Vector3(0, 1.6, 0), Vector3(2.8, 2.2, 2.8), 0.12, true)
		for q in 4:
			b.m = Transform3D(Basis(Vector3.UP, q * PI * 0.5), Vector3.ZERO)
			b.set_col(WEISS)
			b.box(Vector3(0, 1.6, -1.42), Vector3(2.2, 0.5, 0.06))
			b.set_col(GELB)
			b.box(Vector3(-1.3, 1.6, -1.3), Vector3(0.3, 2.26, 0.3), 0.04)
			b.set_col(NAVY)
			StilHaus.schrift(b, "ACHTUNG", Vector3(0, 1.6, -1.47), 0.4)
			b.set_col(STAHL)
			b.tube(Vector3(1.2, 2.7, 1.2), Vector3(0, 6.0, 0), 0.05, 0.05, 5, false)
		b.m = Transform3D.IDENTITY
		b.set_col(GELB)
		b.box(Vector3(0, 6.4, 0), Vector3(0.9, 1.1, 0.9), 0.15, true)
		b.set_col(STAHL)
		for sx: float in [-0.2, 0.2]:
			b.tube(Vector3(sx, 6.8, 0), Vector3(sx, 20.6, 0), 0.06, 0.06, 5, false)
	)


## Hafenbahn: Lok und zwei Containerwagen, Länge entlang x (46 m)
static func zug() -> ArrayMesh:
	return _hol("zug", func(b: StilMesh) -> void:
		for sx: float in [-1.0, 0.0, 1.0]:
			for q in 4:
				for sz: float in [-1.0, 1.0]:
					b.set_col(Color("2c3147"))
					var x: float = sx * 15.5 + [-5.4, -3.8, 3.8, 5.4][q]
					b.tube(Vector3(x, 0.55, sz * 1.0), Vector3(x, 0.55, sz * 1.3), 0.55, 0.55, 14)
					b.set_col(GELB)
					b.tube(Vector3(x, 0.55, sz * 1.3), Vector3(x, 0.55, sz * 1.34), 0.25, 0.25, 10)
			b.set_col(STAHL)
			b.box(Vector3(sx * 15.5, 1.15, 0), Vector3(14.8, 0.35, 2.7), 0.05, true)
		# Loks an beiden Enden (der Zug fährt in beide Richtungen)
		for sx: float in [-1.0, 1.0]:
			b.m = Transform3D(Basis(Vector3.UP, 0.0 if sx > 0.0 else PI), Vector3(sx * 15.5, 0, 0))
			b.set_col(ROT, LK)
			b.box(Vector3(0.2, 2.35, 0), Vector3(14.2, 2.2, 2.9), 0.3, true)
			b.box(Vector3(4.4, 3.5, 0), Vector3(4.4, 1.5, 2.8), 0.35, true)
			b.set_col(WEISS, LK)
			b.box(Vector3(0.2, 2.05, 0), Vector3(14.3, 0.4, 2.96), 0.05, true)
			b.set_col(Color.WHITE, G, 0.3)
			b.quad(Vector3(6.63, 3.1, -1.1), Vector3(6.63, 3.1, 1.1), Vector3(6.63, 4.05, 1.05), Vector3(6.63, 4.05, -1.05), Vector3.RIGHT)
			for sz: float in [-1.0, 1.0]:
				b.quad(Vector3(2.8, 3.1, sz * 1.42), Vector3(6.1, 3.1, sz * 1.42), Vector3(6.1, 4.0, sz * 1.42), Vector3(2.8, 4.0, sz * 1.42), Vector3(0, 0, sz))
				b.set_col(Color("fff0b8"), N, 3.0)
				b.ball(Vector3(7.3, 2.6, sz * 0.95), Vector3(0.14, 0.2, 0.2), 8, 6)
				b.set_col(Color.WHITE, G, 0.3)
				for q in 5:
					b.quad(Vector3(-6.2 + q * 1.6, 2.6, sz * 1.47), Vector3(-5.1 + q * 1.6, 2.6, sz * 1.47), Vector3(-5.1 + q * 1.6, 3.2, sz * 1.47), Vector3(-6.2 + q * 1.6, 3.2, sz * 1.47), Vector3(0, 0, sz))
			b.set_col(GELB)
			for q in 5:
				b.box(Vector3(7.35, 1.35, -1.2 + q * 0.6), Vector3(0.16, 0.6, 0.3), 0.02, true)
			b.set_col(STAHL)
			b.lathe(Vector3(-3.0, 3.4, 0), [Vector2(0.4, 0), Vector2(0.45, 0.7), Vector2(0.3, 0.7), Vector2(0, 0.5)], 10)
		b.m = Transform3D.IDENTITY
		b.set_col(TEAL)
		b.box(Vector3(0, 2.75, 0), Vector3(12.2, 2.8, 2.43), 0.06, true)
		b.set_col(TEAL.darkened(0.2))
		for q in 20:
			for sz: float in [-1.0, 1.0]:
				b.box(Vector3(-5.7 + q * 0.6, 2.75, sz * 1.23), Vector3(0.26, 2.5, 0.08))
		b.set_col(WEISS)
		for q in 2:
			b.m = Transform3D(Basis(Vector3.UP, PI * q), Vector3.ZERO)
			StilHaus.schrift(b, "HAFENBAHN", Vector3(0, 2.75, -1.3), 1.1)
		b.m = Transform3D.IDENTITY
	)


# ---------- Schiffe (Wasserlinie y = 0, Bug bei +x) ----------
## Rumpf: Spanten von Heck bis Bug. sprung = Anstieg des Decks zum Bug, streifen = [[Höhe von, bis, Farbe], ...]
static func rumpf(b: StilMesh, len: float, br: float, deck: float, tief: float, haupt: Color, streifen: Array, sprung: float, heck: float = 0.9) -> void:
	var ns := 26
	var hoehen := [-tief, -tief * 0.7, -0.4, 0.3]
	for st: Array in streifen:
		hoehen.append(st[0])
		hoehen.append(st[1])
	hoehen.append(deck)
	hoehen.sort()
	var pt := func(t: float, y: float) -> Vector3:
		var sp := sprung * pow(maxf(0.0, t - 0.55) / 0.45, 2.0)
		var yy := y + (sp * clampf(y / deck, 0.0, 1.0) if y > 0.0 else 0.0)
		var v := clampf(y / deck, 0.0, 1.0)
		# Bug: oben weiter vorn und breiter ausgestellt als an der Wasserlinie
		var be := 1.0 - pow(clampf((t - 0.62) / 0.38, 0.0, 1.0), lerpf(1.7, 2.6, v))
		var hk := lerpf(heck, 1.0, smoothstep(0.0, 0.16, t))
		var ww := br * 0.5 * be * hk
		if y < 0.0:
			ww *= sqrt(maxf(0.0, 1.0 - pow(-y / (tief * 1.02), 3.0)))
		return Vector3((t - 0.5) * len + v * len * 0.035 * smoothstep(0.7, 1.0, t), yy, ww)
	for i in ns:
		var t0 := float(i) / ns
		var t1 := float(i + 1) / ns
		for h in hoehen.size() - 1:
			var y0: float = hoehen[h]
			var y1: float = hoehen[h + 1]
			if y1 - y0 < 0.01:
				continue
			var c := haupt
			if y1 <= 0.31:
				c = Color("b8402f") if y1 <= -0.39 else WEISS
			for st: Array in streifen:
				if y0 >= st[0] - 0.01 and y1 <= st[1] + 0.01:
					c = st[2]
			b.set_col(c, LK)
			var p0: Vector3 = pt.call(t0, y0)
			var p1: Vector3 = pt.call(t1, y0)
			var p2: Vector3 = pt.call(t1, y1)
			var p3: Vector3 = pt.call(t0, y1)
			var nn := (p1 - p0).cross(p3 - p0).normalized()
			if nn.z < 0.0:
				nn = -nn
			for sg: float in [-1.0, 1.0]:
				var f := Vector3(1, 1, sg)
				b.quad(p0 * f, p1 * f, p2 * f, p3 * f, nn * f)
			if i == 0:
				b.quad(p0, p0 * Vector3(1, 1, -1), p3 * Vector3(1, 1, -1), p3, Vector3.LEFT)
		# Deck und Schanzkleid
		var d0: Vector3 = pt.call(t0, deck)
		var d1: Vector3 = pt.call(t1, deck)
		var ab := Vector3(0, -0.9, 0) if deck > 3.0 else Vector3(0, -0.3, 0)
		b.set_col(Color("d49a66") if deck < 12.0 else Color("e6b98a"))
		b.quad(d0 + ab, d1 + ab, d1 * Vector3(1, 1, -1) + ab, d0 * Vector3(1, 1, -1) + ab, Vector3.UP)
		b.set_col(WEISS)
		for sg: float in [-1.0, 1.0]:
			var f := Vector3(1, 1, sg)
			b.tube(d0 * f, d1 * f, 0.14 if deck > 3.0 else 0.08, 0.14 if deck > 3.0 else 0.08, 5, false)


## Containerschiff 112 m (Stapel kommen als eigene Container dazu, siehe Kulisse)
static func frachter(v: int) -> ArrayMesh:
	return _hol("frachter%d" % v, func(b: StilMesh) -> void:
		var hc: Color = [NAVY, Color("b93a3a"), Color("127a80")][v]
		rumpf(b, 112.0, 18.0, 9.0, 6.0, hc, [[7.2, 8.0, WEISS]], 3.4)
		b.set_col(WEISS)
		for sg in 2:
			b.m = Transform3D(Basis(Vector3.UP, PI * sg), Vector3.ZERO)
			StilHaus.schrift(b, ["VELARIA LINE", "FIEBER EXPRESS", "NOVA TRANS"][v], Vector3(0, 4.3, -9.06), 3.6)
		b.m = Transform3D.IDENTITY
		# Deckshaus am Heck
		for e in 6:
			b.set_col(WEISS)
			b.box(Vector3(-43.0, 9.6 + e * 2.9, 0), Vector3(10.5 - e * 0.5, 2.9, 15.6 - e * 0.3), 0.15, true)
			b.set_col(Color.WHITE, G, 0.1 + e * 0.13)
			for sg: float in [-1.0, 1.0]:
				for q in 4:
					var x := -46.4 + q * 2.2
					var z := sg * (7.83 - e * 0.15)
					b.quad(Vector3(x, 9.5 + e * 2.9, z), Vector3(x + 1.3, 9.5 + e * 2.9, z), Vector3(x + 1.3, 10.5 + e * 2.9, z), Vector3(x, 10.5 + e * 2.9, z), Vector3(0, 0, sg))
			for q in 6:
				var z := -6.6 + q * 2.3
				var x := -37.72 - e * 0.25
				b.quad(Vector3(x, 9.5 + e * 2.9, z), Vector3(x, 9.5 + e * 2.9, z + 1.4), Vector3(x, 10.6 + e * 2.9, z + 1.4), Vector3(x, 10.6 + e * 2.9, z), Vector3.RIGHT)
			b.set_col(hc)
			b.box(Vector3(-43.0, 11.05 + e * 2.9, 0), Vector3(11.4 - e * 0.5, 0.2, 16.6 - e * 0.3), 0.04, true)
		# Brücke mit Nocken, Mast, Schornstein
		b.set_col(WEISS)
		b.box(Vector3(-42.0, 27.6, 0), Vector3(7.0, 3.0, 19.6), 0.25, true)
		b.set_col(Color.WHITE, G, 0.5)
		for q in 9:
			var z := -9.2 + q * 2.05
			b.quad(Vector3(-38.46, 27.4, z), Vector3(-38.46, 27.4, z + 1.85), Vector3(-38.46, 28.7, z + 1.85), Vector3(-38.46, 28.7, z), Vector3.RIGHT)
		b.set_col(hc)
		b.box(Vector3(-42.0, 29.3, 0), Vector3(7.6, 0.4, 20.2), 0.1, true)
		b.lathe(Vector3(-50.5, 9.0, 0), [Vector2(2.4, 0), Vector2(2.4, 14.5)], 16)
		b.set_col(GELB)
		b.lathe(Vector3(-50.5, 23.5, 0), [Vector2(2.4, 0), Vector2(2.4, 2.4)], 16)
		b.set_col(STAHL)
		b.lathe(Vector3(-50.5, 25.9, 0), [Vector2(2.4, 0), Vector2(2.3, 1.2), Vector2(1.6, 1.2), Vector2(0, 0.6)], 16)
		b.set_col(WEISS)
		b.tube(Vector3(-42, 29.4, 0), Vector3(-42, 37.0, 0), 0.3, 0.14, 8)
		b.box(Vector3(-42, 33.5, 0), Vector3(0.3, 0.3, 5.0), 0.05, true)
		# Laschbrücken zwischen den Stapeln, Rettungsboot, Bugmast
		b.set_col(STAHL)
		for q in 6:
			for z: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
				b.box(Vector3(-34.6 + q * 13.4, 11.2, z), Vector3(0.6, 5.0, 0.4), 0.0)
			b.box(Vector3(-34.6 + q * 13.4, 13.6, 0), Vector3(0.8, 0.3, 16.6), 0.0, true)
		b.set_col(Color("ff8a2b"), LK)
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(-46.5, 15.4, sg * 8.9), Vector3(3.2, 1.2, 1.1), 12, 8)
		b.set_col(WEISS)
		b.tube(Vector3(50, 10.0, 0), Vector3(50, 18.0, 0), 0.3, 0.16, 8)
	)


## Kreuzfahrtschiff 170 m: das größte Ding im Hafen
static func kreuzfahrer() -> ArrayMesh:
	return _hol("kreuz", func(b: StilMesh) -> void:
		var r := _rng(77)
		rumpf(b, 170.0, 25.0, 13.0, 6.5, Color("fdfdfb"), [[1.4, 2.3, TEAL], [9.0, 9.7, Color("ff8a5c")], [9.9, 10.4, GELB]], 4.2, 0.94)
		# geschwungenes Band am Bug
		for sg: float in [-1.0, 1.0]:
			b.set_col(TEAL, LK)
			# Bullaugen
			for q in 44:
				b.set_col(Color.WHITE, G, r.randf())
				var x := -78.0 + q * 2.6
				for y: float in [4.4, 7.2]:
					b.quad(Vector3(x, y, sg * 12.54), Vector3(x + 1.1, y, sg * 12.54), Vector3(x + 1.1, y + 1.1, sg * 12.54), Vector3(x, y + 1.1, sg * 12.54), Vector3(0, 0, sg))
		b.set_col(TEAL)
		for sg in 2:
			b.m = Transform3D(Basis(Vector3.UP, PI * sg), Vector3.ZERO)
			StilHaus.schrift(b, "VELARIA DREAM", Vector3(-36.0 * (1.0 if sg == 0 else -1.0), 6.6, -12.75), 3.4)
		b.m = Transform3D.IDENTITY
		# Kabinendecks mit Balkonen
		for e in 7:
			var y := 12.8 + e * 2.9
			var x0 := -78.0 + e * 1.6
			var x1 := 52.0 - e * 3.4
			var z := 12.1 - (0.0 if e < 5 else 1.8)
			b.set_col(Color("fdfdfb"))
			b.box(Vector3((x0 + x1) * 0.5, y + 1.45, 0), Vector3(x1 - x0, 2.9, z * 2.0 - 1.6), 0.1, true)
			b.set_col(Color("fdfdfb") if e % 2 == 0 else Color("eaf4f6"))
			b.box(Vector3((x0 + x1) * 0.5 + 0.6, y + 0.1, 0), Vector3(x1 - x0 + 2.4, 0.24, z * 2.0 + 0.3), 0.06, true)
			var n := int((x1 - x0) / 3.1)
			for q in n:
				var x := x0 + (x1 - x0) * q / n
				for sg: float in [-1.0, 1.0]:
					b.set_col(Color.WHITE, G, r.randf())
					var zz := sg * (z - 0.78)
					b.quad(Vector3(x + 0.35, y + 0.3, zz), Vector3(x + 2.75, y + 0.3, zz), Vector3(x + 2.75, y + 2.4, zz), Vector3(x + 0.35, y + 2.4, zz), Vector3(0, 0, sg))
					b.set_col([Color("ff8a5c"), TEAL, GELB, Color("fdfdfb"), Color("fdfdfb")][(q * 3 + e * 2) % 5])
					b.box(Vector3(x + 1.55, y + 0.7, sg * z), Vector3(2.7, 0.9, 0.1), 0.0)
					b.set_col(Color("fdfdfb"))
					b.box(Vector3(x, y + 1.4, sg * (z - 0.4)), Vector3(0.14, 2.7, 0.8))
			# gestaffelte Front mit Fensterband
			b.set_col(Color.WHITE, G, 0.3)
			for q in 7:
				var za := (q - 3.5) * (z * 2.0 - 2.4) / 7.0
				b.quad(Vector3(x1 + 0.05, y + 0.8, za + 0.12), Vector3(x1 + 0.05, y + 0.8, za + 2.6), Vector3(x1 + 0.05, y + 2.2, za + 2.6), Vector3(x1 + 0.05, y + 2.2, za + 0.12), Vector3.RIGHT)
		# Rettungsboote
		for q in 9:
			for sg: float in [-1.0, 1.0]:
				b.set_col(Color("ff8a2b"), LK)
				b.ball(Vector3(-66.0 + q * 12.0, 13.2, sg * 13.4), Vector3(4.0, 1.3, 1.2), 12, 8)
				b.set_col(WEISS)
				b.box(Vector3(-66.0 + q * 12.0, 13.9, sg * 13.4), Vector3(5.0, 0.9, 1.6), 0.3, true)
		# Sonnendeck: Pool, Rutschen, Schirme, Kletterwand
		var yd := 33.2
		b.set_col(Color("e6b98a"))
		b.box(Vector3(-21.0, yd, 0), Vector3(96.0, 0.3, 21.0), 0.05, true)
		b.set_col(Color("2fd0e6"), N, 0.9)
		b.box(Vector3(-6.0, yd + 0.3, 0), Vector3(20.0, 0.4, 8.0), 0.1)
		for q in 46:
			var a := q / 46.0 * TAU * 3.0
			var a1 := (q + 1) / 46.0 * TAU * 3.0
			b.set_col(ROT if q % 4 < 2 else GELB, LK)
			b.tube(Vector3(-26.0 + cos(a) * 5.0, yd + 13.0 - q * 0.27, sin(a) * 5.0), Vector3(-26.0 + cos(a1) * 5.0, yd + 13.0 - (q + 1) * 0.27, sin(a1) * 5.0), 0.8, 0.8, 8, false)
		b.set_col(WEISS)
		b.tube(Vector3(-26, yd, 0), Vector3(-26, yd + 14.5, 0), 0.7, 0.5, 10)
		for q in 24:
			b.set_col(Color.WHITE if q % 2 == 0 else WEISS, StilMesh.MATT)
			b.set_col([ROT, TEAL, GELB, WEISS][q % 4])
			b.lathe(Vector3(-16.0 + (q % 12) * 2.6, yd + 2.0, 7.5 if q < 12 else -7.5), [Vector2(1.3, 0), Vector2(0, 0.7)], 8)
		# Schornstein mit Flosse, Kuppel, Mast
		b.set_col(TEAL, LK)
		for q in 5:
			b.box(Vector3(-52.0 - q * 1.1, yd + 2.0 + q * 2.6, 0), Vector3(15.0 - q * 1.7, 2.7, 9.0 - q * 0.9), 0.5, true)
		b.set_col(GELB)
		b.box(Vector3(-55.5, yd + 9.2, 0), Vector3(12.0, 0.9, 7.6), 0.2, true)
		b.set_col(WEISS, N, 1.0)
		for sg in 2:
			b.m = Transform3D(Basis(Vector3.UP, PI * sg), Vector3.ZERO)
			StilHaus.schrift(b, "V", Vector3(53.5 * (1.0 if sg == 0 else -1.0), yd + 5.0, -4.7), 5.0)
		b.m = Transform3D.IDENTITY
		b.set_col(Color.WHITE, G, 0.4)
		b.ball(Vector3(18.0, yd - 0.5, 0), Vector3(8.0, 5.5, 8.0), 18, 10)
		b.set_col(WEISS)
		for q in 9:
			var a := q * TAU / 9.0
			for s in 6:
				var u0 := s / 6.0 * PI * 0.5
				var u1 := (s + 1) / 6.0 * PI * 0.5
				b.tube(Vector3(18.0 + cos(a) * cos(u0) * 8.1, yd - 0.5 + sin(u0) * 5.6, sin(a) * cos(u0) * 8.1), Vector3(18.0 + cos(a) * cos(u1) * 8.1, yd - 0.5 + sin(u1) * 5.6, sin(a) * cos(u1) * 8.1), 0.13, 0.13, 5, false)
		b.tube(Vector3(29.0, yd - 2.0, 0), Vector3(26.0, yd + 11.0, 0), 0.6, 0.25, 8)
		b.box(Vector3(27.0, yd + 6.5, 0), Vector3(0.5, 0.4, 8.0), 0.1, true)
		# Lichterkette über alle Toppen
		for q in 40:
			var t := q / 40.0
			var x := lerpf(80.0, -80.0, t)
			var y := yd + 11.0 + sin(PI * t) * 3.0 - pow(absf(t - 0.5) * 2.0, 3.0) * 26.0
			b.set_col([ROT, GELB, TEAL, WEISS][q % 4], N, 1.4)
			b.ball(Vector3(x, y, 0), Vector3(0.35, 0.35, 0.35), 6, 5)
	)


## Dreimaster mit vollen Segeln
static func windjammer() -> ArrayMesh:
	return _hol("windj", func(b: StilMesh) -> void:
		rumpf(b, 58.0, 9.5, 4.6, 3.0, Color("6e3f28"), [[2.6, 3.5, Color("f6e3b8")], [3.9, 4.2, GELB]], 1.8)
		b.set_col(Color("2f2430"))
		for q in 14:
			for sg: float in [-1.0, 1.0]:
				b.box(Vector3(-20.0 + q * 2.7, 3.05, sg * 4.72), Vector3(0.9, 0.7, 0.12), 0.02, true)
		b.set_col(Color("8a5232"))
		b.box(Vector3(-21.0, 5.4, 0), Vector3(12.0, 2.2, 7.4), 0.2, true)
		b.set_col(Color("f6e3b8"))
		b.box(Vector3(-21.0, 6.6, 0), Vector3(12.6, 0.2, 7.9), 0.05, true)
		b.set_col(Color("a8683d"))
		b.tube(Vector3(26.0, 5.8, 0), Vector3(41.0, 10.0, 0), 0.34, 0.14, 8)
		b.set_col(GELB, LK)
		b.ball(Vector3(30.0, 5.4, 0), Vector3(1.2, 0.7, 0.5), 8, 6)
		var mh := [30.0, 34.0, 27.0]
		for mi in 3:
			var x: float = [15.0, 0.0, -15.0][mi]
			var h: float = mh[mi]
			b.set_col(Color("a8683d"))
			b.tube(Vector3(x, 3.5, 0), Vector3(x, h, 0), 0.42, 0.16, 9)
			b.lathe(Vector3(x, h * 0.55, 0), [Vector2(0.4, 0), Vector2(1.3, 0.5), Vector2(1.3, 0.8), Vector2(0, 0.7)], 10)
			var yy := 7.5
			for q in 4:
				var br := 15.0 - q * 2.8 - (1.5 if mi != 1 else 0.0)
				var hs := (h - 11.0) / 4.0
				b.set_col(Color("8a5232"))
				b.tube(Vector3(x + 0.5, yy + hs, -br * 0.5 - 0.5), Vector3(x + 0.5, yy + hs, br * 0.5 + 0.5), 0.17, 0.17, 6)
				# gebauchtes Segel, 6 Bahnen
				for s in 6:
					for z in 4:
						var f := func(u: float, w: float) -> Vector3:
							var bw := br + (1.0 - w) * 1.6
							return Vector3(x + 0.6 + sin(PI * u) * sin(PI * (0.15 + w * 0.8)) * 2.3, yy + 0.35 + w * (hs - 0.5), (u - 0.5) * bw)
						var u0 := s / 6.0
						var u1 := (s + 1) / 6.0
						var w0 := z / 4.0
						var w1 := (z + 1) / 4.0
						b.set_col(Color("fff8e8") if not (q == 1 and s in [2, 3]) else ROT, StilMesh.MATT)
						var a: Vector3 = f.call(u0, w0)
						var c: Vector3 = f.call(u1, w0)
						var d: Vector3 = f.call(u1, w1)
						var e: Vector3 = f.call(u0, w1)
						b.quad(a, c, d, e, -(c - a).cross(e - a).normalized())
				yy += hs
			b.set_col(Color("4a3a40"))
			for sg: float in [-1.0, 1.0]:
				for q in 3:
					seil(b, Vector3(x - 1.6 + q * 1.6, 4.8, sg * 4.6), Vector3(x, h * 0.62, 0), 0.06)
			b.set_col(ROT)
			StilNatur._fahne(b, Vector3(x, h + 0.2, 0), 3.0, 1.5)
		b.set_col(Color("4a3a40"))
		seil(b, Vector3(40.5, 9.9, 0), Vector3(15.0, 29.5, 0), 0.07)
		seil(b, Vector3(36.0, 8.6, 0), Vector3(15.0, 21.0, 0), 0.07)
		for q in 3:
			b.set_col(Color("fff8e8"))
			var p0 := Vector3(39.0 - q * 4.5, 10.0 - q * 0.9, 0)
			b.tri(p0, Vector3(20.0 - q * 1.2, 9.0, 0.8), Vector3(16.5, 27.0 - q * 5.0, 0), Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1))
	)


## Schlepper / Löschboot, 16 m
static func schlepper() -> ArrayMesh:
	return _hol("schlepper", func(b: StilMesh) -> void:
		rumpf(b, 17.0, 6.4, 2.0, 1.8, Color("222a44"), [[1.2, 1.6, ROT]], 1.2)
		b.set_col(Color("2c3147"))
		for q in 9:
			for sg: float in [-1.0, 1.0]:
				b.m = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-6.5 + q * 1.25, 1.1, sg * (3.3 if q < 6 else 3.3 - (q - 5) * 0.35)))
				b.lathe(Vector3.ZERO, [Vector2(0.28, -0.16), Vector2(0.5, 0), Vector2(0.28, 0.16)], 10)
		b.m = Transform3D.IDENTITY
		b.set_col(ROT, LK)
		b.box(Vector3(0.4, 2.9, 0), Vector3(7.0, 2.2, 4.2), 0.3, true)
		b.set_col(WEISS, LK)
		b.box(Vector3(1.6, 5.1, 0), Vector3(4.0, 2.4, 3.6), 0.35, true)
		b.set_col(Color.WHITE, G, 0.3)
		b.quad(Vector3(3.63, 4.9, -1.4), Vector3(3.63, 4.9, 1.4), Vector3(3.63, 6.0, 1.4), Vector3(3.63, 6.0, -1.4), Vector3.RIGHT)
		for sg: float in [-1.0, 1.0]:
			b.quad(Vector3(0.0, 4.9, sg * 1.83), Vector3(3.2, 4.9, sg * 1.83), Vector3(3.2, 6.0, sg * 1.83), Vector3(0.0, 6.0, sg * 1.83), Vector3(0, 0, sg))
		b.set_col(GELB)
		b.box(Vector3(1.6, 6.4, 0), Vector3(4.5, 0.25, 4.1), 0.08, true)
		b.lathe(Vector3(-1.8, 3.9, 0), [Vector2(0.75, 0), Vector2(0.7, 2.8), Vector2(0, 2.8)], 14)
		b.set_col(STAHL)
		b.lathe(Vector3(-1.8, 6.7, 0), [Vector2(0.72, 0), Vector2(0.72, 0.6), Vector2(0.5, 0.6), Vector2(0, 0.3)], 14)
		b.set_col(ROT)
		b.tube(Vector3(1.6, 6.5, 0), Vector3(1.6, 9.6, 0), 0.14, 0.08, 7)
		for sg: float in [-1.0, 1.0]:
			b.tube(Vector3(3.0, 6.5, sg * 1.4), Vector3(3.7, 7.3, sg * 1.7), 0.16, 0.12, 8)
	)


## Wasserstrahl des Löschboots: Bogen aus mehreren gekreuzten Bändern (Bewegung im Shader)
static func fontaene() -> ArrayMesh:
	return _hol("font", func(b: StilMesh) -> void:
		b.set_col(Color("f4fdff"))
		for sg: float in [-1.0, 1.0]:
			var f := func(t: float) -> Vector3: return Vector3(3.7 + t * 15.0, 7.3 + t * 21.0 - t * t * 28.0, sg * (1.7 + t * 9.0))
			for q in 16:
				var t0 := q / 16.0
				var t1 := (q + 1) / 16.0
				for w in 4:
					var a := w * PI / 4.0
					var e := Vector3(-sin(a) * 0.6, cos(a), sin(a) * 0.6)
					var r0 := 0.2 + t0 * 1.7
					var r1 := 0.2 + t1 * 1.7
					var p0: Vector3 = f.call(t0)
					var p1: Vector3 = f.call(t1)
					b.tri(p0 - e * r0, p1 - e * r1, p1 + e * r1, Vector3.UP, Vector3.UP, Vector3.UP, Vector2(0, t0), Vector2(0, t1), Vector2(1, t1))
					b.tri(p0 - e * r0, p1 + e * r1, p0 + e * r0, Vector3.UP, Vector3.UP, Vector3.UP, Vector2(0, t0), Vector2(1, t1), Vector2(1, t0))
	)


static func boje(v: int) -> ArrayMesh:
	return _hol("boje%d" % v, func(b: StilMesh) -> void:
		b.set_col([ROT, Color("35b06a")][v], LK)
		b.lathe(Vector3(0, -0.5, 0), [Vector2(0.9, 0), Vector2(1.2, 0.5), Vector2(1.2, 0.9), Vector2(0.3, 1.2), Vector2(0, 1.2)], 16)
		for q in 4:
			var a := q * TAU / 4.0
			b.tube(Vector3(cos(a) * 0.7, 0.5, sin(a) * 0.7), Vector3(cos(a) * 0.2, 3.0, sin(a) * 0.2), 0.07, 0.07, 6)
		b.set_col(WEISS)
		b.lathe(Vector3(0, 1.5, 0), [Vector2(0.55, 0), Vector2(0.42, 0.6)], 10)
		b.set_col(GELB, N, 2.4)
		b.ball(Vector3(0, 3.2, 0), Vector3(0.24, 0.3, 0.24), 8, 6)
	)


# ---------- Häuser: Speicher aus Backstein und bunte Giebelhäuser ----------
const SPEICHER_N := 5
static func speicher(v: int) -> Dictionary:
	var key := "hfsp%d" % v
	if StilHaus._cache.has(key):
		return StilHaus._cache[key]
	var r := _rng(300 + v * 7)
	var b := StilMesh.new()
	var w: float = [13.0, 10.5, 15.0, 11.5, 9.0][v]
	var d: float = [12.0, 12.0, 13.0, 12.0, 11.0][v]
	var et: int = [5, 6, 5, 4, 6][v]
	var eh := 3.1
	var h := et * eh + 0.8
	var hell := Color("f8e8c8")
	b.set_col(Color.WHITE, W)
	b.box(Vector3(0, h * 0.5 - 2.0, d * 0.5), Vector3(w, h + 4.0, d), 0.12)
	b.set_col(Color("6d6a78"))
	b.box(Vector3(0, -0.6, d * 0.5), Vector3(w + 0.2, 3.2, d + 0.2), 0.08)
	# Lisenen, Gesimsbänder
	var nf := int(w / 2.6)
	for k in nf + 1:
		b.set_col(Color(0.9, 0.86, 0.86), W)
		b.box(Vector3(-w * 0.5 + w * k / nf, h * 0.5 + 0.4, -0.08), Vector3(0.45, h - 0.6, 0.3), 0.05)
	for e in range(1, et + 1):
		b.set_col(hell)
		b.box(Vector3(0, 0.75 + e * eh, -0.06), Vector3(w + 0.1, 0.2, 0.26), 0.04, true)
	var mitte := nf / 2
	for e in et:
		for k in nf:
			var x := -w * 0.5 + w * (k + 0.5) / nf
			var y := 1.35 + e * eh
			if k == mitte:
				# Ladeluken übereinander
				b.set_col(hell)
				b.poly(StilMesh.bogen(x, y - 0.35, 1.75, 1.75), -0.05, -1.0)
				b.set_col(Color.WHITE, A)
				b.poly(StilMesh.bogen(x, y - 0.3, 1.5, 1.7), -0.1, -1.0)
				b.set_col(Color(0.72, 0.72, 0.76), A)
				b.box(Vector3(x, y + 0.65, -0.11), Vector3(0.07, 1.9, 0.06))
				b.box(Vector3(x, y + 0.6, -0.11), Vector3(1.4, 0.1, 0.06))
			else:
				b.set_col(hell)
				b.poly(StilMesh.bogen(x, y - 0.1, 1.5, 1.05), -0.04, -1.0)
				b.set_col(Color.WHITE, G, r.randf())
				b.poly(StilMesh.bogen(x, y, 1.22, 1.0), -0.08, -1.0)
				b.set_col(Color("2f6f66"))
				b.box(Vector3(x, y + 0.75, -0.1), Vector3(0.07, 1.5, 0.05))
				b.box(Vector3(x, y + 0.75, -0.1), Vector3(1.2, 0.07, 0.05))
			b.set_col(Color.WHITE, G, r.randf())
			b.quad(Vector3(x - 0.6, y, d + 0.03), Vector3(x + 0.6, y, d + 0.03), Vector3(x + 0.6, y + 1.5, d + 0.03), Vector3(x - 0.6, y + 1.5, d + 0.03), Vector3.BACK)
	# Seitenwände: Fensterreihen, Gesimse, Rundfenster im Giebel
	for sx: float in [-1.0, 1.0]:
		var xs := sx * (w * 0.5 + 0.03)
		var sn := Vector3(sx, 0, 0)
		var seite := func(z0: float, z1: float, ya: float, yb: float, aus: float) -> void:
			b.quad(Vector3(xs + sx * aus, ya, z0), Vector3(xs + sx * aus, ya, z1), Vector3(xs + sx * aus, yb, z1), Vector3(xs + sx * aus, yb, z0), sn)
		for e in et:
			var y := 1.35 + e * eh
			b.set_col(hell)
			seite.call(0.1, d - 0.1, y - 0.62, y - 0.42, 0.0)
			for k in 3:
				var z := d * (k + 0.75) / 3.5 + 0.2
				b.set_col(hell)
				seite.call(z - 0.8, z + 0.8, y - 0.12, y + 1.75, 0.0)
				b.set_col(Color.WHITE, A if k == 1 else G, r.randf() if k != 1 else 0.0)
				seite.call(z - 0.62, z + 0.62, y, y + 1.6, 0.03)
				b.set_col(Color("2f6f66"))
				seite.call(z - 0.04, z + 0.04, y, y + 1.6, 0.05)
				seite.call(z - 0.62, z + 0.62, y + 0.76, y + 0.84, 0.05)
		b.set_col(hell)
		b.ball(Vector3(xs, h + 1.9, d * 0.5), Vector3(0.08, 1.15, 1.15), 14, 8)
		b.set_col(Color.WHITE, G, 0.6)
		b.ball(Vector3(xs + sx * 0.05, h + 1.9, d * 0.5), Vector3(0.09, 0.85, 0.85), 14, 8)
	# Giebel vorn: Treppen oder Dreieck, dahinter Kupferdach
	var gh := 5.2
	var gx := -w * 0.5 + w * (mitte + 0.5) / nf
	var gw := minf(w * 0.62, 7.5)
	gx = clampf(gx, -w * 0.5 + gw * 0.5, w * 0.5 - gw * 0.5)
	b.set_col(Color.WHITE, W)
	if v % 2 == 0:
		for q in 4:
			b.box(Vector3(gx, h + 0.6 + q * 1.25, 0.35), Vector3(gw * (1.0 - q * 0.23), 1.3, 0.8), 0.06, true)
			b.set_col(hell)
			b.box(Vector3(gx, h + 1.27 + q * 1.25, 0.35), Vector3(gw * (1.0 - q * 0.23) + 0.2, 0.16, 1.0), 0.04, true)
			b.set_col(Color.WHITE, W)
	else:
		b.tri(Vector3(gx - gw * 0.5, h, -0.04), Vector3(gx + gw * 0.5, h, -0.04), Vector3(gx, h + gh, -0.04), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1))
		b.set_col(hell)
		b.tube(Vector3(gx - gw * 0.5 - 0.2, h - 0.1, 0), Vector3(gx, h + gh + 0.1, 0), 0.2, 0.2, 6)
		b.tube(Vector3(gx + gw * 0.5 + 0.2, h - 0.1, 0), Vector3(gx, h + gh + 0.1, 0), 0.2, 0.2, 6)
	b.set_col(Color.WHITE, G, 0.7)
	b.poly(StilMesh.bogen(gx, h + 0.9, 1.3, 0.9), -0.12, -1.0)
	# Kranbalken mit Seil und Sack
	b.set_col(Color("7a4a34"))
	b.box(Vector3(gx, h + 3.0, -0.9), Vector3(0.3, 0.35, 2.4), 0.04, true)
	b.set_col(STAHL)
	b.tube(Vector3(gx, h + 2.9, -1.9), Vector3(gx, h - 3.5, -1.9), 0.04, 0.04, 4)
	b.set_col(Color("e8c795"))
	b.ball(Vector3(gx, h - 4.1, -1.9), Vector3(0.55, 0.7, 0.55), 9, 7)
	# Dach: grünes Kupfer mit Falzen
	var kup := Color("5cc2a4")
	for sg: float in [-1.0, 1.0]:
		b.set_col(kup if sg < 0.0 else kup.darkened(0.08))
		var zt := d * 0.5 + sg * (d * 0.5 + 0.35)
		b.quad(Vector3(-w * 0.5 - 0.1, h - 0.1, zt), Vector3(w * 0.5 + 0.1, h - 0.1, zt), Vector3(w * 0.5 + 0.1, h + gh, d * 0.5), Vector3(-w * 0.5 - 0.1, h + gh, d * 0.5), Vector3(0, d * 0.5, sg * gh).normalized())
		b.set_col(kup.lightened(0.2))
		for q in int(w / 1.1) + 1:
			var x := -w * 0.5 + q * w / int(w / 1.1)
			b.tube(Vector3(x, h - 0.05, zt), Vector3(x, h + gh + 0.05, d * 0.5), 0.07, 0.07, 4, false)
	b.set_col(kup.lightened(0.15))
	b.tube(Vector3(-w * 0.5 - 0.2, h + gh + 0.05, d * 0.5), Vector3(w * 0.5 + 0.2, h + gh + 0.05, d * 0.5), 0.18, 0.18, 6)
	b.set_col(Color.WHITE, W)
	for sx: float in [-1.0, 1.0]:
		b.tri(Vector3(sx * w * 0.5, h, 0), Vector3(sx * w * 0.5, h, d), Vector3(sx * w * 0.5, h + gh, d * 0.5), Vector3(sx, 0, 0), Vector3(sx, 0, 0), Vector3(sx, 0, 0))
	if v in [1, 3]:
		# Ecktürmchen mit Kupferspitze
		b.set_col(Color.WHITE, W)
		b.tube(Vector3(-w * 0.5 + 1.0, h - 4.0, 0.2), Vector3(-w * 0.5 + 1.0, h + 3.0, 0.2), 1.35, 1.35, 12)
		b.set_col(hell)
		b.tube(Vector3(-w * 0.5 + 1.0, h + 3.0, 0.2), Vector3(-w * 0.5 + 1.0, h + 3.3, 0.2), 1.55, 1.55, 12)
		b.set_col(kup)
		b.lathe(Vector3(-w * 0.5 + 1.0, h + 3.3, 0.2), [Vector2(1.6, 0), Vector2(0.9, 2.2), Vector2(0.12, 5.6), Vector2(0, 5.7)], 12)
		b.set_col(GELB, LK)
		b.ball(Vector3(-w * 0.5 + 1.0, h + 9.2, 0.2), Vector3(0.28, 0.28, 0.28), 8, 6)
	b.set_col(WEISS)
	StilHaus.schrift(b, ["KAFFEE", "TEE & TAU", "GEWÜRZE", "KAKAO", "SEGEL"][v], Vector3(gx, h - 0.85 - (0.0 if v % 2 == 0 else 0.0), -0.3), 0.85)
	StilHaus._cache[key] = {"mesh": b.done(), "w": w, "d": d, "h": h + gh, "key": key}
	return StilHaus._cache[key]


const GIEBEL_N := 7
static func giebel(v: int) -> Dictionary:
	var key := "hfgi%d" % v
	if StilHaus._cache.has(key):
		return StilHaus._cache[key]
	var r := _rng(400 + v * 11)
	var b := StilMesh.new()
	var w: float = [6.4, 7.6, 5.8, 8.4, 6.8, 7.2, 6.0][v]
	var d: float = [9.0, 9.5, 8.5, 10.0, 9.0, 9.0, 8.5][v]
	var et: int = [3, 3, 4, 2, 4, 3, 3][v]
	var h := 3.4 + (et - 1) * 2.9
	b.set_col(Color.WHITE, W)
	b.box(Vector3(0, h * 0.5 - 3.5, d * 0.5), Vector3(w, h + 7.0, d), 0.1)
	b.set_col(Color("8b8896"))
	b.box(Vector3(0, -3.2, d * 0.5), Vector3(w + 0.16, 7.4, d + 0.16), 0.06)
	# Erdgeschoss
	if v % 2 == 0:
		StilHaus.laden(b, 0.0, w - 1.0, 3.0, r, v % 4 == 0)
		StilHaus.markise(b, 0.0, 3.15, w - 0.9, 1.3, 0.5)
	else:
		StilHaus.tuer(b, -w * 0.24, 1.3, 2.2)
		StilHaus.fenster(b, w * 0.2, 1.0, 1.3, 1.4, r, 1, true)
	var nf := maxi(2, int(w / 2.3))
	for e in range(1, et):
		for k in nf:
			StilHaus.fenster(b, -w * 0.5 + w * (k + 0.5) / nf, 3.4 + (e - 1) * 2.9 + 0.65, 1.0, 1.5, r, 1 if v in [1, 3, 5] else 0, r.randf() < 0.4, v in [2, 6])
	# Giebelwand zur Straße: Treppe, Glocke oder Dreieck
	var gh := w * 0.62
	b.set_col(Color.WHITE, W)
	var hell := Color("fff8ea")
	if v % 3 == 0:
		for q in 5:
			var t := q / 5.0
			b.set_col(Color.WHITE, W)
			b.box(Vector3(0, h + gh * (t + 0.1), 0.2), Vector3(w * (1.0 - t * 0.92), gh * 0.2 + 0.05, 0.5), 0.05, true)
			b.set_col(hell)
			b.box(Vector3(0, h + gh * (t + 0.2) + 0.04, 0.2), Vector3(w * (1.0 - t * 0.92) + 0.15, 0.13, 0.62), 0.03, true)
	elif v % 3 == 1:
		var pt: Array = []
		for q in 13:
			var u := q / 12.0
			var brt := w * 0.5 * (1.0 - smoothstep(0.0, 0.55, u) * 0.62) * (1.0 if u < 0.75 else sqrt(maxf(0.0, 1.0 - pow((u - 0.75) / 0.25, 2.0))))
			pt.append(Vector2(brt, h + u * gh * 1.15))
		for q in 12:
			var p0: Vector2 = pt[q]
			var p1: Vector2 = pt[q + 1]
			b.set_col(Color.WHITE, W)
			b.quad(Vector3(-p0.x, p0.y, -0.03), Vector3(p0.x, p0.y, -0.03), Vector3(p1.x, p1.y, -0.03), Vector3(-p1.x, p1.y, -0.03), Vector3.FORWARD)
			b.quad(Vector3(-p0.x, p0.y, 0.45), Vector3(p0.x, p0.y, 0.45), Vector3(p1.x, p1.y, 0.45), Vector3(-p1.x, p1.y, 0.45), Vector3.BACK)
			b.set_col(hell)
			for sg: float in [-1.0, 1.0]:
				b.tube(Vector3(sg * p0.x, p0.y, 0.2), Vector3(sg * p1.x, p1.y, 0.2), 0.27, 0.27, 6)
	else:
		b.tri(Vector3(-w * 0.5, h, -0.02), Vector3(w * 0.5, h, -0.02), Vector3(0, h + gh, -0.02), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
		b.set_col(hell)
		for sg: float in [-1.0, 1.0]:
			b.tube(Vector3(sg * (w * 0.5 + 0.2), h - 0.15, -0.1), Vector3(0, h + gh + 0.05, -0.1), 0.17, 0.17, 6)
	StilHaus.fenster(b, 0.0, h + 0.5, 1.0, 1.2, r, 0, false, true)
	# Satteldach quer zur Straße
	var ton: Color = [Color("e2674a"), Color("4f6f9a"), Color("d8573f"), Color("3f7f86"), Color("e2674a"), Color("5a5f8c"), Color("e87f4a")][v]
	for sg: float in [-1.0, 1.0]:
		var nn := Vector3(sg * gh, w * 0.5, 0).normalized()
		for q in 6:
			var t0 := q / 6.0
			var t1 := (q + 1) / 6.0
			b.set_col(ton if q % 2 == 0 else ton.darkened(0.12))
			var xa := sg * (w * 0.5 + 0.3) * (1.0 - t0)
			var xb := sg * (w * 0.5 + 0.3) * (1.0 - t1) + sg * 0.06
			b.quad(Vector3(xa, h - 0.25 + t0 * (gh + 0.2), 0.3), Vector3(xa, h - 0.25 + t0 * (gh + 0.2), d + 0.3), Vector3(xb, h - 0.25 + t1 * (gh + 0.2) + 0.06, d + 0.3), Vector3(xb, h - 0.25 + t1 * (gh + 0.2) + 0.06, 0.3), nn)
	b.set_col(ton.lightened(0.15))
	b.tube(Vector3(0, h + gh, 0.3), Vector3(0, h + gh, d + 0.3), 0.16, 0.16, 6)
	b.set_col(Color.WHITE, W)
	b.tri(Vector3(-w * 0.5, h, d), Vector3(w * 0.5, h, d), Vector3(0, h + gh, d), Vector3.BACK, Vector3.BACK, Vector3.BACK)
	StilHaus.kamin(b, w * 0.26, h + gh * 0.35, d * 0.65)
	StilHaus._cache[key] = {"mesh": b.done(), "w": w, "d": d, "h": h + gh, "key": key}
	return StilHaus._cache[key]


# ---------- Wahrzeichen ----------
## Wellenhaus: gläserne Welle auf einem alten Backsteinspeicher (Konzerthaus von Velaria). 64 x 40 m
static func wellenhaus() -> ArrayMesh:
	return _hol("welle", func(b: StilMesh) -> void:
		var r := _rng(9)
		var X := 32.0
		var Z := 20.0
		b.set_col(Color("c9573f"))
		b.box(Vector3(0, 8.0, 0), Vector3(X * 2, 20.0, Z * 2), 0.3)
		for sz: float in [-1.0, 1.0]:
			for q in 21:
				b.set_col(Color("b04a36"))
				b.box(Vector3(-X + q * 3.2, 8.5, sz * (Z + 0.1)), Vector3(0.6, 18.0, 0.5), 0.06)
				if q == 20:
					continue
				for e in 5:
					b.set_col(Color.WHITE, G, r.randf())
					b.m = Transform3D(Basis(Vector3.UP, 0.0 if sz < 0.0 else PI), Vector3(0, 0, sz * Z))
					b.poly(StilMesh.bogen(-X + (q + 0.5) * 3.2, 1.8 + e * 3.3, 1.5, 1.1), -0.12, -1.0)
					b.m = Transform3D.IDENTITY
		for sx: float in [-1.0, 1.0]:
			b.m = Transform3D(Basis(Vector3.UP, -PI * 0.5 * sx), Vector3(sx * X, 0, 0))
			for q in 12:
				for e in 5:
					b.set_col(Color.WHITE, G, r.randf())
					b.poly(StilMesh.bogen(-Z + (q + 0.5) * 3.33, 1.8 + e * 3.3, 1.5, 1.1), -0.12, -1.0)
			b.m = Transform3D.IDENTITY
		# Fuge mit Aussichtsterrasse
		b.set_col(WEISS)
		b.box(Vector3(0, 18.3, 0), Vector3(X * 2 + 1.6, 0.6, Z * 2 + 1.6), 0.15, true)
		b.set_col(Color("ffd98a"), N, 1.6)
		b.box(Vector3(0, 19.6, 0), Vector3(X * 2 - 4, 2.0, Z * 2 - 4))
		# Glaskörper: Höhe schwingt wie eine Welle
		var dach := func(x: float, z: float) -> float:
			var u := x / X
			return 40.0 + 9.0 * absf(sin(u * 3.6 + 0.9)) + 8.0 * maxf(0.0, u) * maxf(0.0, u) + 5.0 * maxf(0.0, -u - 0.4) * 2.0 - 3.0 * (1.0 - absf(z / Z))
		var seiten := [[Vector3(-X, 0, -Z), Vector3(X, 0, -Z), Vector3.FORWARD, 32], [Vector3(X, 0, Z), Vector3(-X, 0, Z), Vector3.BACK, 32], [Vector3(X, 0, -Z), Vector3(X, 0, Z), Vector3.RIGHT, 20], [Vector3(-X, 0, Z), Vector3(-X, 0, -Z), Vector3.LEFT, 20]]
		for s: Array in seiten:
			var a: Vector3 = s[0]
			var e: Vector3 = s[1]
			var nn: Vector3 = s[2]
			var n: int = s[3]
			for q in n:
				var p0 := a.lerp(e, float(q) / n)
				var p1 := a.lerp(e, float(q + 1) / n)
				var h0: float = dach.call(p0.x, p0.z)
				var h1: float = dach.call(p1.x, p1.z)
				var et := 9
				for k in et:
					var y00 := lerpf(20.6, h0, float(k) / et)
					var y01 := lerpf(20.6, h1, float(k) / et)
					var y10 := lerpf(20.6, h0, float(k + 1) / et)
					var y11 := lerpf(20.6, h1, float(k + 1) / et)
					# leicht gewölbte Scheiben, dazwischen helle Fugen
					var id := r.randf()
					b.set_col(Color.WHITE, G, id)
					if r.randf() < 0.16:
						b.set_col([Color("bff2ff"), Color("ffe2b8"), Color("e6fbff")][r.randi() % 3], LK)
					var ein := nn * 0.12
					b.quad(p0.lerp(p1, 0.06) + Vector3(0, y00 + 0.16, 0) + ein, p0.lerp(p1, 0.94) + Vector3(0, y01 + 0.16, 0) + ein, p0.lerp(p1, 0.94) + Vector3(0, y11 - 0.1, 0) + ein, p0.lerp(p1, 0.06) + Vector3(0, y10 - 0.1, 0) + ein, nn)
				b.set_col(Color("e4f3fa"))
				b.quad(p0 + Vector3(0, 20.6, 0), p1 + Vector3(0, 20.6, 0), p1 + Vector3(0, h1, 0), p0 + Vector3(0, h0, 0), nn)
				b.set_col(WEISS)
				b.tube(p0 + Vector3(0, h0 + 0.2, 0), p1 + Vector3(0, h1 + 0.2, 0), 0.5, 0.5, 6)
		b.set_col(Color("f6fbff"), LK)
		for i in 24:
			for j in 8:
				var x0 := lerpf(-X, X, i / 24.0)
				var x1 := lerpf(-X, X, (i + 1) / 24.0)
				var z0 := lerpf(-Z, Z, j / 8.0)
				var z1 := lerpf(-Z, Z, (j + 1) / 8.0)
				b.quad(Vector3(x0, dach.call(x0, z0), z0), Vector3(x1, dach.call(x1, z0), z0), Vector3(x1, dach.call(x1, z1), z1), Vector3(x0, dach.call(x0, z1), z1), Vector3.UP)
	)


const RAD_R := 24.0
static func radgestell() -> ArrayMesh:
	return _hol("radg", func(b: StilMesh) -> void:
		var H := RAD_R + 5.0
		for sz: float in [-1.0, 1.0]:
			for sx: float in [-1.0, 1.0]:
				b.set_col(WEISS)
				b.tube(Vector3(sx * 13.0, 0, sz * 6.0), Vector3(0, H, sz * 2.4), 0.7, 0.42, 10)
			b.set_col(TEAL)
			b.tube(Vector3(-7.6, 12.0, sz * 4.5), Vector3(7.6, 12.0, sz * 4.5), 0.3, 0.3, 8)
			b.set_col(GELB, LK)
			b.ball(Vector3(0, H, sz * 2.8), Vector3(1.5, 1.5, 0.6), 14, 8)
		b.set_col(ROT)
		b.box(Vector3(0, 0.6, 0), Vector3(30.0, 1.4, 15.0), 0.2)
		b.set_col(WEISS)
		b.box(Vector3(0, 2.4, -7.0), Vector3(12.0, 2.6, 0.5), 0.1, true)
		b.set_col(ROT, N, 1.4)
		StilHaus.schrift(b, "HAFENRAD", Vector3(0, 2.4, -7.32), 1.7)
	)


static func rad() -> ArrayMesh:
	return _hol("rad", func(b: StilMesh) -> void:
		var n := 32
		for sz: float in [-1.6, 1.6]:
			for k in n:
				var a := k * TAU / n
				var a1 := (k + 1) * TAU / n
				var e := Vector3(cos(a), sin(a), 0)
				var e1 := Vector3(cos(a1), sin(a1), 0)
				b.set_col(WEISS)
				b.tube(e * RAD_R + Vector3(0, 0, sz), e1 * RAD_R + Vector3(0, 0, sz), 0.22, 0.22, 6, false)
				b.tube(e * (RAD_R - 2.4) + Vector3(0, 0, sz), e1 * (RAD_R - 2.4) + Vector3(0, 0, sz), 0.14, 0.14, 6, false)
				b.tube(e * RAD_R + Vector3(0, 0, sz), e1 * (RAD_R - 2.4) + Vector3(0, 0, sz), 0.1, 0.1, 5, false)
				if k % 2 == 0:
					b.set_col([ROT, GELB, TEAL, Color("ff7ab0")][(k / 2) % 4])
					b.tube(Vector3(0, 0, sz), e * RAD_R + Vector3(0, 0, sz), 0.13, 0.13, 5, false)
				b.set_col([GELB, ROT, Color("5ce0ff")][k % 3], N, 1.8)
				b.ball(e * (RAD_R + 0.4) + Vector3(0, 0, sz * 1.1), Vector3(0.3, 0.3, 0.2), 6, 5)
		b.set_col(NAVY)
		b.tube(Vector3(0, 0, -2.8), Vector3(0, 0, 2.8), 1.1, 1.1, 14)
	)


static func gondel() -> ArrayMesh:
	return _hol("gondel", func(b: StilMesh) -> void:
		b.set_col(WEISS)
		b.tube(Vector3(0, 0, -1.6), Vector3(0, 0, 1.6), 0.1, 0.1, 6)
		for sz: float in [-1.0, 1.0]:
			b.tube(Vector3(0, 0, sz), Vector3(0, -1.3, sz), 0.06, 0.06, 5)
		b.set_col(Color.WHITE, A)
		b.lathe(Vector3(0, -1.6, 0), [Vector2(1.5, 0), Vector2(0.9, 0.45), Vector2(0, 0.55)], 12)
		b.lathe(Vector3(0, -3.7, 0), [Vector2(0.0, 0), Vector2(1.1, 0.1), Vector2(1.35, 0.9), Vector2(1.2, 0.9)], 12)
		b.set_col(WEISS)
		for q in 5:
			var a := q * TAU / 5
			b.tube(Vector3(cos(a) * 1.2, -2.9, sin(a) * 1.2), Vector3(cos(a) * 1.2, -1.5, sin(a) * 1.2), 0.05, 0.05, 4)
	)


## Windrad: Mast (ruhend) und Rotor (dreht um Z)
static func windmast() -> ArrayMesh:
	return _hol("wmast", func(b: StilMesh) -> void:
		b.set_col(GELB)
		b.lathe(Vector3(0, -6, 0), [Vector2(3.0, 0), Vector2(3.0, 12.0), Vector2(0, 12.0)], 16)
		b.set_col(Color("fbfdff"))
		b.lathe(Vector3(0, 6, 0), [Vector2(2.1, 0), Vector2(1.2, 56.0), Vector2(0, 56.0)], 16)
		b.box(Vector3(0, 62.6, 1.6), Vector3(3.0, 3.0, 7.0), 0.5, true)
	)


static func rotor() -> ArrayMesh:
	return _hol("rotor", func(b: StilMesh) -> void:
		b.set_col(Color("fbfdff"))
		b.ball(Vector3(0, 0, 0), Vector3(1.6, 1.6, 2.0), 12, 8)
		for q in 3:
			b.m = Transform3D(Basis(Vector3.BACK, q * TAU / 3.0), Vector3.ZERO)
			b.set_col(Color("fbfdff"))
			b.quad(Vector3(-0.6, 1, 0.2), Vector3(1.3, 1, -0.2), Vector3(0.9, 24, 0), Vector3(-0.3, 24, 0), Vector3.FORWARD)
			b.set_col(ROT)
			b.quad(Vector3(-0.3, 24, 0), Vector3(0.9, 24, 0), Vector3(0.3, 32, 0), Vector3(-0.1, 32, 0), Vector3.FORWARD)
		b.m = Transform3D.IDENTITY
	)


## Großer Tank mit Wandbild (Wellen, Fisch, Streifen)
static func tank(v: int) -> ArrayMesh:
	return _hol("tank%d" % v, func(b: StilMesh) -> void:
		var R := 11.0
		var H := 13.0
		var n := 40
		for k in n:
			var a0 := k * TAU / n
			var a1 := (k + 1) * TAU / n
			var e0 := Vector3(cos(a0), 0, sin(a0))
			var e1 := Vector3(cos(a1), 0, sin(a1))
			# geschwungene Farbbänder: Grenzhöhen laufen als Wellen um den Tank
			var far: Array = [[Color("1c6fb5"), Color("2f9bd6"), Color("6fd0e8"), Color("fdf6e6")], [ROT, Color("ff8a4c"), GELB, Color("fdf6e6")], [TEAL, Color("fdf6e6"), Color("7fd6c8"), Color("fdf6e6")]][v]
			var gr := func(a: float, q: int) -> float:
				if q == 0 or q == 4:
					return H * q / 4.0
				return H * 0.22 * q + sin(a * [5.0, 3.0, 4.0][v] + q * 0.9) * [0.8, 1.1, 0.5][v]
			for q in 4:
				b.set_col(far[q])
				b.quad_n(e0 * R + Vector3.UP * gr.call(a0, q), e1 * R + Vector3.UP * gr.call(a1, q), e1 * R + Vector3.UP * gr.call(a1, q + 1), e0 * R + Vector3.UP * gr.call(a0, q + 1), e0, e1, e1, e0)
		b.set_col(WEISS)
		b.lathe(Vector3(0, H, 0), [Vector2(R + 0.25, 0), Vector2(R + 0.25, 0.3), Vector2(R * 0.5, 1.4), Vector2(0, 1.8)], 32)
		# Wendeltreppe
		b.set_col(GELB)
		for q in 34:
			var a := q * 0.055
			var e := Vector3(cos(a), 0, sin(a))
			b.box(e * (R + 0.6) + Vector3.UP * (0.4 + q * 0.37), Vector3(0.9, 0.1, 0.9), 0.0, true)
			if q % 3 == 0:
				b.tube(e * (R + 1.0) + Vector3.UP * (0.4 + q * 0.37), e * (R + 1.0) + Vector3.UP * (1.5 + q * 0.37), 0.05, 0.05, 4)
		b.set_col(NAVY)
		for q in 4:
			b.m = Transform3D(Basis(Vector3.UP, q * PI * 0.5), Vector3.ZERO)
			StilHaus.schrift(b, ["FIEBERSPRIT", "ORBIT GAS", "ZITRO"][v], Vector3(0, H * 0.72, -R - 0.12), 2.0)
		b.m = Transform3D.IDENTITY
	)


# ---------- Hafenkram ----------
## 0 Poller mit Tau, 1 Fischkisten, 2 Kabeltrommel, 3 Fässer, 4 Anker-Denkmal, 5 Netz mit Schwimmern, 6 Gabelstapler,
## 7 Hummerkörbe, 8 Fischbrötchen-Bude, 9 Absperrung mit Banner, 10 Rettungsring, 11 Sitzkiste, 12 Pfahlgruppe im Wasser, 13 Schwimmponton
static func kram(v: int) -> ArrayMesh:
	return _hol("kram%d" % v, func(b: StilMesh) -> void:
		var r := _rng(500 + v)
		match v:
			0:
				b.set_col(Color("2f3a56"), LK)
				b.lathe(Vector3.ZERO, [Vector2(0.75, 0), Vector2(0.75, 0.12), Vector2(0.42, 0.2), Vector2(0.36, 0.7), Vector2(0.62, 0.95), Vector2(0.6, 1.2), Vector2(0, 1.3)], 16)
				b.set_col(Color("f3d9a4"))
				for q in 3:
					for k in 12:
						var a := k * TAU / 12
						var a1 := (k + 1) * TAU / 12
						b.tube(Vector3(cos(a) * 0.5, 0.3 + q * 0.13, sin(a) * 0.5), Vector3(cos(a1) * 0.5, 0.3 + q * 0.13, sin(a1) * 0.5), 0.08, 0.08, 5, false)
			1:
				for q in 5:
					var p := Vector3((q % 2) * 1.05 - 0.5, 0.25 + (q / 2) * 0.5, (q % 3) * 0.12)
					b.set_col([Color("2f8fd0"), Color("fdf6e6"), Color("ff8a4c")][q % 3])
					b.box(p, Vector3(0.98, 0.46, 0.7), 0.04)
				for q in 9:
					b.set_col(Color("b9d4e6") if q % 2 == 0 else Color("ff9a86"), LK)
					b.ball(Vector3(-0.75 + (q % 3) * 0.28, 1.3 + (q / 3) * 0.05, -0.1 + (q / 3) * 0.16), Vector3(0.26, 0.08, 0.09), 8, 5)
			2:
				b.m = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.1, 0))
				b.set_col(Color("d49a66"))
				b.lathe(Vector3(0, -0.6, 0), [Vector2(0, 0), Vector2(1.1, 0), Vector2(1.1, 0.12), Vector2(0, 0.12)], 20)
				b.lathe(Vector3(0, 0.5, 0), [Vector2(0, 0), Vector2(1.1, 0), Vector2(1.1, 0.12), Vector2(0, 0.12)], 20)
				b.set_col(ROT, LK)
				b.lathe(Vector3(0, -0.5, 0), [Vector2(0.85, 0), Vector2(0.85, 1.0)], 18)
				b.m = Transform3D.IDENTITY
			3:
				for q in 5:
					b.set_col([ROT, TEAL, GELB, Color("2f6fc0"), ROT][q], LK)
					b.lathe(Vector3([-0.6, 0.1, 0.8, -0.2, 0.5][q], 0, [0, 0.1, 0, 0.75, 0.75][q]), [Vector2(0.33, 0), Vector2(0.33, 0.35), Vector2(0.36, 0.38), Vector2(0.33, 0.41), Vector2(0.33, 0.95), Vector2(0, 0.95)], 14)
			4:
				b.set_col(Color("e8dcc8"))
				b.box(Vector3(0, 0.6, 0), Vector3(3.6, 1.2, 2.6), 0.2)
				b.set_col(Color("2a3350"), LK)
				b.tube(Vector3(0, 1.2, 0), Vector3(0, 6.0, 0), 0.26, 0.22, 10)
				b.tube(Vector3(-1.3, 5.2, 0), Vector3(1.3, 5.2, 0), 0.17, 0.17, 8)
				for k in 12:
					var a := PI + PI * k / 12.0
					var a1 := PI + PI * (k + 1) / 12.0
					b.tube(Vector3(cos(a) * 2.1, 3.4 + sin(a) * 2.1, 0), Vector3(cos(a1) * 2.1, 3.4 + sin(a1) * 2.1, 0), 0.24, 0.24, 8)
				for sg: float in [-1.0, 1.0]:
					b.tri(Vector3(sg * 2.7, 3.3, 0), Vector3(sg * 1.4, 3.3, 0), Vector3(sg * 2.2, 4.4, 0), Vector3.BACK, Vector3.BACK, Vector3.BACK)
				b.set_col(GELB, LK)
				for k in 10:
					var a := k * TAU / 10
					b.tube(Vector3(cos(a) * 0.5, 6.4 + sin(a) * 0.5, 0), Vector3(cos(a + TAU / 10) * 0.5, 6.4 + sin(a + TAU / 10) * 0.5, 0), 0.12, 0.12, 6)
			5:
				b.set_col(Color("3aa58c"))
				b.ball(Vector3(0, 0.1, 0), Vector3(1.6, 0.7, 1.1), 14, 8, func(dv: Vector3) -> float: return 1.0 + sin(dv.x * 9.0) * 0.06 + cos(dv.z * 11.0) * 0.06)
				for q in 13:
					b.set_col([ROT, GELB, WEISS][q % 3], LK)
					var a := r.randf() * TAU
					b.ball(Vector3(cos(a) * 1.35, 0.35 + r.randf() * 0.3, sin(a) * 0.95), Vector3(0.18, 0.18, 0.18), 8, 6)
			6:
				b.set_col(GELB, LK)
				b.box(Vector3(-0.3, 0.85, 0), Vector3(2.0, 0.8, 1.2), 0.15, true)
				b.set_col(Color("2c3147"))
				for sx: float in [-0.95, 0.5]:
					for sz: float in [-0.62, 0.62]:
						b.tube(Vector3(sx, 0.38, sz - 0.13), Vector3(sx, 0.38, sz + 0.13), 0.38, 0.38, 12)
				b.box(Vector3(-0.5, 1.45, 0), Vector3(0.6, 0.6, 0.6), 0.1, true)
				for sx: float in [-1.0, 0.45]:
					for sz: float in [-0.5, 0.5]:
						b.tube(Vector3(sx, 1.2, sz), Vector3(sx * 0.9, 2.4, sz), 0.05, 0.05, 5)
				b.box(Vector3(-0.27, 2.42, 0), Vector3(1.6, 0.1, 1.2), 0.04, true)
				b.set_col(STAHL)
				for sz: float in [-0.35, 0.35]:
					b.box(Vector3(0.85, 1.5, sz), Vector3(0.12, 2.9, 0.12))
					b.box(Vector3(1.5, 0.6, sz), Vector3(1.3, 0.07, 0.16), 0.0, true)
				b.set_col(Color("d49a66"))
				b.box(Vector3(1.6, 1.1, 0), Vector3(1.1, 0.9, 1.1), 0.05, true)
			7:
				for q in 6:
					b.m = Transform3D(Basis(Vector3.UP, (q % 3) * 0.12 - 0.1), Vector3((q % 3) * 1.2 - 1.2, (q / 3) * 0.72, 0))
					b.set_col([Color("e8a35c"), TEAL, ROT][q % 3])
					for k in 5:
						for s in 6:
							var a := PI * s / 6
							var a1 := PI * (s + 1) / 6
							var x := -0.5 + k * 0.25
							b.tube(Vector3(x, sin(a) * 0.62, cos(a) * 0.42), Vector3(x, sin(a1) * 0.62, cos(a1) * 0.42), 0.035, 0.035, 4, false)
					b.box(Vector3(0, 0.04, 0), Vector3(1.05, 0.08, 0.86), 0.0, true)
				b.m = Transform3D.IDENTITY
			8:
				b.set_col(Color.WHITE, A)
				b.box(Vector3(0, 0.55, 0.9), Vector3(4.6, 1.1, 2.2), 0.08)
				b.set_col(WEISS)
				b.box(Vector3(0, 1.15, 0.8), Vector3(4.9, 0.14, 2.5), 0.04, true)
				b.box(Vector3(0, 1.9, 1.95), Vector3(4.6, 1.6, 0.12), 0.03)
				for sx: float in [-1.0, 1.0]:
					b.box(Vector3(sx * 2.2, 1.9, -0.15), Vector3(0.14, 1.7, 0.14), 0.02)
				StilHaus.markise(b, 0.0, 3.0, 5.2, 1.2, 0.45)
				b.set_col(Color.WHITE, A)
				b.box(Vector3(0, 2.95, 0.9), Vector3(5.2, 0.18, 2.6), 0.05, true)
				b.set_col(NAVY)
				b.box(Vector3(0, 3.55, 0.4), Vector3(4.6, 0.95, 0.16), 0.05, true)
				b.set_col(GELB, N, 1.5)
				StilHaus.schrift(b, "FISCHBRÖTCHEN", Vector3(0, 3.55, 0.28), 0.6)
				# großer Fisch auf dem Dach
				b.set_col(Color("ff8a5c"), LK)
				b.ball(Vector3(-0.2, 4.7, 0.6), Vector3(1.3, 0.6, 0.4), 14, 9)
				b.tri(Vector3(-1.3, 4.7, 0.6), Vector3(-2.2, 5.4, 0.6), Vector3(-1.9, 4.7, 0.6), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
				b.tri(Vector3(-1.3, 4.7, 0.6), Vector3(-2.2, 4.0, 0.6), Vector3(-1.9, 4.7, 0.6), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
				b.set_col(WEISS)
				b.ball(Vector3(0.6, 4.85, 0.28), Vector3(0.17, 0.17, 0.1), 8, 6)
				b.set_col(Color("1c2233"))
				b.ball(Vector3(0.62, 4.85, 0.2), Vector3(0.08, 0.09, 0.06), 6, 5)
				for q in 6:
					b.set_col([Color("e8a35c"), ROT, Color("7ac06a")][q % 3])
					b.ball(Vector3(-1.7 + q * 0.65, 1.32, 0.0), Vector3(0.24, 0.11, 0.12), 8, 5)
			9:
				b.set_col(STAHL)
				for x: float in [-1.4, 0.0, 1.4]:
					b.tube(Vector3(x, 0, 0), Vector3(x, 1.1, 0), 0.04, 0.04, 5)
				b.set_col(Color.WHITE, A)
				b.box(Vector3(0, 0.62, 0), Vector3(2.96, 0.84, 0.07), 0.02, true)
				b.set_col(WEISS)
				for q in 2:
					b.m = Transform3D(Basis(Vector3.UP, PI * q), Vector3.ZERO)
					StilHaus.schrift(b, "FIEBER", Vector3(0, 0.62, -0.05), 0.55)
				b.m = Transform3D.IDENTITY
			10:
				b.set_col(WEISS)
				b.box(Vector3(0, 1.0, 0), Vector3(0.14, 2.0, 0.14), 0.02)
				b.set_col(TEAL)
				b.box(Vector3(0, 1.75, -0.06), Vector3(1.0, 1.0, 0.1), 0.05, true)
				for k in 14:
					var a := k * TAU / 14
					var a1 := (k + 1) * TAU / 14
					b.set_col(ROT if (k / 2) % 2 == 0 else WEISS, LK)
					b.tube(Vector3(cos(a) * 0.34, 1.75 + sin(a) * 0.34, -0.17), Vector3(cos(a1) * 0.34, 1.75 + sin(a1) * 0.34, -0.17), 0.1, 0.1, 7, false)
			11:
				b.set_col(Color("d49a66"))
				b.box(Vector3(0, 0.45, 0), Vector3(1.5, 0.9, 1.1), 0.05)
				b.set_col(Color("a8683d"))
				for q in 4:
					b.box(Vector3(0, 0.16 + q * 0.22, 0), Vector3(1.56, 0.05, 1.16), 0.0, true)
				b.set_col(Color("d49a66"))
				b.m = Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.1, 0.9, 0))
				b.box(Vector3(0, 0.35, 0), Vector3(0.9, 0.7, 0.8), 0.04)
				b.m = Transform3D.IDENTITY
			12:
				for q in 3:
					var a := q * TAU / 3
					b.set_col(Color("9a6a48"))
					b.tube(Vector3(cos(a) * 1.0, -9.0, sin(a) * 1.0), Vector3(cos(a) * 0.35, 3.4 + q * 0.3, sin(a) * 0.35), 0.4, 0.36, 9)
					b.set_col(WEISS)
					b.tube(Vector3(cos(a) * 0.42, 2.6, sin(a) * 0.42), Vector3(cos(a) * 0.36, 3.45 + q * 0.3, sin(a) * 0.36), 0.42, 0.4, 9)
				b.set_col(Color("f3d9a4"))
				b.lathe(Vector3(0, 1.6, 0), [Vector2(0.95, 0), Vector2(1.02, 0.25), Vector2(0.95, 0.5)], 12)
			13:
				b.set_col(Color("d49a66"))
				for q in 12:
					b.set_col(Color("d49a66") if q % 2 == 0 else Color("c08655"))
					b.box(Vector3(-5.5 + q, 0.32, 0), Vector3(0.94, 0.16, 6.0), 0.03, true)
				b.set_col(TEAL)
				for sz: float in [-2.2, 0.0, 2.2]:
					b.tube(Vector3(-5.9, -0.1, sz), Vector3(5.9, -0.1, sz), 0.42, 0.42, 10)
				b.set_col(WEISS)
				for sx: float in [-1.0, 1.0]:
					for sz: float in [-1.0, 1.0]:
						b.tube(Vector3(sx * 5.6, 0.2, sz * 2.8), Vector3(sx * 5.6, 1.1, sz * 2.8), 0.14, 0.14, 8)
	)


## Fahrerloser Transportwagen mit Container (fährt im Shader seinen Rundkurs)
static func wagen() -> ArrayMesh:
	return _hol("wagen", func(b: StilMesh) -> void:
		b.set_col(WEISS)
		b.box(Vector3(0, 1.0, 0), Vector3(14.4, 0.6, 2.9), 0.12, true)
		b.set_col(TEAL)
		b.box(Vector3(6.9, 1.35, 0), Vector3(0.8, 0.9, 2.8), 0.15, true)
		b.box(Vector3(-6.9, 1.35, 0), Vector3(0.8, 0.9, 2.8), 0.15, true)
		b.set_col(Color("2c3147"))
		for x: float in [-5.2, -3.7, 3.7, 5.2]:
			for sz: float in [-1.2, 1.2]:
				b.tube(Vector3(x, 0.6, sz - 0.25), Vector3(x, 0.6, sz + 0.25), 0.6, 0.6, 12)
		b.set_col(Color("fff0b8"), N, 3.0)
		for sz: float in [-0.9, 0.9]:
			b.ball(Vector3(7.3, 1.3, sz), Vector3(0.1, 0.18, 0.25), 7, 5)
		b.set_col(Color.WHITE, A)
		b.box(Vector3(0, 2.75, 0), Vector3(12.2, 2.75, 2.43), 0.05, true)
		b.set_col(Color(0.8, 0.8, 0.84), A)
		for q in 20:
			for sz: float in [-1.0, 1.0]:
				b.box(Vector3(-5.7 + q * 0.6, 2.75, sz * 1.23), Vector3(0.26, 2.4, 0.08))
	)


# ---------- Tiere ----------
## Robbe, Kopf bei +x, liegt auf dem Bauch. UV.y = 1 an den Vorderflossen
static func robbe(v: int) -> ArrayMesh:
	return _hol("robbe%d" % v, func(b: StilMesh) -> void:
		var fell: Color = [Color("8f9bb0"), Color("a98467"), Color("e9e2d6")][v]
		var bauch: Color = fell.lightened(0.35)
		b.set_col(fell, LK)
		b.ball(Vector3(-0.05, 0.36, 0), Vector3(0.85, 0.36, 0.4), 16, 10)
		b.ball(Vector3(-0.85, 0.22, 0), Vector3(0.55, 0.2, 0.22), 12, 8)
		b.ball(Vector3(0.6, 0.56, 0), Vector3(0.4, 0.4, 0.32), 14, 9)
		b.ball(Vector3(0.84, 0.92, 0), Vector3(0.28, 0.26, 0.25), 14, 9)
		b.set_col(bauch, LK)
		b.ball(Vector3(0.12, 0.27, 0), Vector3(0.72, 0.28, 0.37), 14, 8)
		b.ball(Vector3(0.7, 0.55, 0), Vector3(0.34, 0.33, 0.26), 12, 8)
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(1.05, 0.84, sg * 0.08), Vector3(0.12, 0.09, 0.1), 9, 6)
		b.set_col(Color("20202e"), LK)
		b.ball(Vector3(1.15, 0.92, 0), Vector3(0.06, 0.05, 0.07), 7, 5)
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(1.0, 1.01, sg * 0.15), Vector3(0.055, 0.07, 0.055), 8, 6)
		b.set_col(Color("ffffff"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(1.045, 1.035, sg * 0.165), Vector3(0.02, 0.022, 0.02), 5, 4)
			for q in 3:
				b.tube(Vector3(1.08, 0.83, sg * 0.14), Vector3(1.12, 0.78 + q * 0.06, sg * 0.36), 0.008, 0.004, 3, false)
		b.set_col(fell.darkened(0.12), LK)
		if v == 0:
			for q in 9:
				b.ball(Vector3(-0.7 + q * 0.16, 0.62 + 0.06 * sin(q * 2.0), sin(q * 2.4) * 0.2), Vector3(0.07, 0.05, 0.06), 6, 4)
		for sg: float in [-1.0, 1.0]:
			var i0 := b.v.size()
			b.ball(Vector3(0.38, 0.12, sg * 0.52), Vector3(0.18, 0.05, 0.3), 9, 6)
			for i in range(i0, b.v.size()):
				b.uv[i] = Vector2(0, clampf((absf(b.v[i].z) - 0.3) / 0.45, 0.0, 1.0))
			b.ball(Vector3(-1.42, 0.2, sg * 0.14), Vector3(0.28, 0.05, 0.13), 9, 6)
	)


static func _pelikan_kopf(b: StilMesh, k: Vector3, sch: float) -> void:
	b.set_col(Color("ffffff"))
	b.ball(k, Vector3(0.17, 0.15, 0.14), 10, 7)
	b.set_col(Color("ffd86b"))
	b.ball(k + Vector3(-0.08, 0.1, 0), Vector3(0.14, 0.07, 0.08), 8, 5)
	b.set_col(Color("ff9a2e"), LK)
	b.tube(k + Vector3(0.12, 0.0, 0), k + Vector3(0.95, -0.22 * sch, 0), 0.075, 0.02, 8)
	b.set_col(Color("ff7f3a"), LK)
	b.ball(k + Vector3(0.42, -0.07 - 0.1 * sch, 0), Vector3(0.34, 0.11, 0.075), 12, 8)
	b.set_col(Color("20202e"))
	for sg: float in [-1.0, 1.0]:
		b.ball(k + Vector3(0.08, 0.04, sg * 0.12), Vector3(0.035, 0.04, 0.03), 6, 5)


## Pelikan, sitzt; Schnabel nach +x
static func pelikan() -> ArrayMesh:
	return _hol("pelikan", func(b: StilMesh) -> void:
		b.set_col(Color("ff9a2e"))
		for sg: float in [-1.0, 1.0]:
			b.tube(Vector3(0.0, 0.0, sg * 0.13), Vector3(0.0, 0.32, sg * 0.12), 0.035, 0.05, 6)
			b.ball(Vector3(0.09, 0.02, sg * 0.14), Vector3(0.16, 0.03, 0.1), 7, 4)
		b.set_col(Color("ffffff"))
		b.ball(Vector3(-0.08, 0.58, 0), Vector3(0.52, 0.32, 0.31), 14, 10)
		b.tube(Vector3(-0.45, 0.55, 0), Vector3(-0.75, 0.42, 0), 0.14, 0.05, 7)
		var hals := [Vector3(0.28, 0.66, 0), Vector3(0.44, 0.86, 0), Vector3(0.38, 1.08, 0), Vector3(0.36, 1.26, 0), Vector3(0.46, 1.42, 0)]
		for q in 4:
			b.tube(hals[q], hals[q + 1], 0.13 - q * 0.015, 0.12 - q * 0.015, 9)
			b.ball(hals[q + 1], Vector3.ONE * (0.12 - q * 0.013), 8, 6)
		_pelikan_kopf(b, Vector3(0.5, 1.48, 0), 1.6)
		for sg: float in [-1.0, 1.0]:
			b.set_col(Color("f1f4f8"))
			b.ball(Vector3(-0.14, 0.62, sg * 0.27), Vector3(0.44, 0.22, 0.09), 11, 7)
			b.set_col(Color("3f4660"))
			b.ball(Vector3(-0.46, 0.55, sg * 0.27), Vector3(0.26, 0.09, 0.07), 9, 5)
	)


## Pelikan im Flug, Flügel entlang z (Spannweite 3,4 m)
static func pelikan_flug() -> ArrayMesh:
	return _hol("pelflug", func(b: StilMesh) -> void:
		b.set_col(Color("ffffff"))
		b.ball(Vector3.ZERO, Vector3(0.62, 0.26, 0.26), 12, 8)
		b.ball(Vector3(0.5, 0.14, 0), Vector3(0.22, 0.2, 0.15), 9, 6)
		_pelikan_kopf(b, Vector3(0.68, 0.24, 0), 0.7)
		b.tri(Vector3(-0.5, 0.02, -0.12), Vector3(-0.5, 0.02, 0.12), Vector3(-0.95, 0.0, 0.0), Vector3.UP, Vector3.UP, Vector3.UP)
		for sg: float in [-1.0, 1.0]:
			var pt := [[0.12, 0.36, 0.0], [0.2, 0.34, 0.6], [0.1, 0.3, 1.15], [-0.15, 0.12, 1.75]]
			for q in 3:
				var a: Array = pt[q]
				var c: Array = pt[q + 1]
				for h in 2:
					b.set_col(Color("ffffff") if h == 0 and q < 2 else Color("3a4058"))
					var o0 := 1.0 if h == 0 else -0.2
					var o1 := -0.2 if h == 0 else -1.0
					b.quad(Vector3(a[0] + a[1] * o0, 0.05, sg * a[2]), Vector3(c[0] + c[1] * o0, 0.05, sg * c[2]), Vector3(c[0] + c[1] * o1, 0.05, sg * c[2]), Vector3(a[0] + a[1] * o1, 0.05, sg * a[2]), Vector3.UP)
	)


## Möwe, sitzt
static func moewe_sitzt() -> ArrayMesh:
	return _hol("moewes", func(b: StilMesh) -> void:
		b.set_col(Color("ffa62b"))
		for sg: float in [-1.0, 1.0]:
			b.tube(Vector3(0.02, 0, sg * 0.07), Vector3(0.0, 0.2, sg * 0.06), 0.02, 0.025, 5)
			b.ball(Vector3(0.06, 0.01, sg * 0.07), Vector3(0.08, 0.02, 0.05), 6, 4)
		b.set_col(Color("ffffff"))
		b.ball(Vector3(0, 0.34, 0), Vector3(0.34, 0.18, 0.17), 11, 8)
		b.ball(Vector3(0.24, 0.52, 0), Vector3(0.13, 0.2, 0.12), 9, 7)
		b.ball(Vector3(0.28, 0.66, 0), Vector3(0.13, 0.12, 0.11), 9, 7)
		b.set_col(Color("ffa62b"))
		b.tube(Vector3(0.38, 0.65, 0), Vector3(0.58, 0.6, 0), 0.04, 0.0, 6)
		b.set_col(Color("20202e"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.34, 0.69, sg * 0.09), Vector3(0.022, 0.026, 0.02), 5, 4)
			b.set_col(Color("c3d0de"))
			b.ball(Vector3(-0.08, 0.38, sg * 0.13), Vector3(0.32, 0.13, 0.06), 9, 6)
			b.set_col(Color("3f4660"))
			b.ball(Vector3(-0.38, 0.37, sg * 0.08), Vector3(0.15, 0.045, 0.04), 7, 4)
			b.set_col(Color("20202e"))
	)


## Buckelwal, 13 m, Kopf bei +x
static func wal() -> ArrayMesh:
	return _hol("wal", func(b: StilMesh) -> void:
		var ob := Color("2f4f86")
		b.set_col(ob, LK)
		b.ball(Vector3(1.0, 0, 0), Vector3(5.2, 1.7, 1.75), 22, 14)
		b.ball(Vector3(-4.0, 0.1, 0), Vector3(3.6, 0.85, 0.7), 16, 10)
		b.set_col(Color("eaf3fb"), LK)
		b.ball(Vector3(1.9, -0.45, 0), Vector3(4.2, 1.4, 1.5), 20, 12)
		b.set_col(Color("9fb6d2"))
		for q in 7:
			var z := -1.05 + q * 0.35
			b.tube(Vector3(5.2, -0.8 + absf(z) * 0.3, z), Vector3(0.0, -1.8 + absf(z) * 0.42, z), 0.05, 0.05, 4, false)
		b.set_col(ob, LK)
		b.tri(Vector3(-1.6, 1.4, 0), Vector3(-3.0, 2.1, 0), Vector3(-3.0, 0.9, 0), Vector3.BACK, Vector3.BACK, Vector3.BACK)
		for sg: float in [-1.0, 1.0]:
			b.quad(Vector3(3.0, -0.6, sg * 1.5), Vector3(1.8, -0.7, sg * 1.5), Vector3(0.2, -1.4, sg * 4.6), Vector3(0.9, -1.3, sg * 4.8), Vector3.UP)
			b.quad(Vector3(-6.9, 0.2, 0), Vector3(-7.4, 0.2, sg * 1.2), Vector3(-9.0, 0.5, sg * 2.7), Vector3(-8.2, 0.2, sg * 0.3), Vector3.UP)
			b.set_col(Color("ffffff"))
			b.ball(Vector3(4.6, -0.05, sg * 1.18), Vector3(0.2, 0.2, 0.12), 8, 6)
			b.set_col(Color("151a2b"))
			b.ball(Vector3(4.66, -0.05, sg * 1.26), Vector3(0.11, 0.12, 0.08), 7, 5)
			b.set_col(ob, LK)
	)
