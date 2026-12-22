class_name SchluchtTeile
extends RefCounted
## Bauteile der Felsenschlucht (alles prozedural): Tafelberge, Felsbögen, Kakteen, Westernhäuser, Dampfzug,
## Kristallmine, Saurierskelett und Tiere. Fronten zeigen nach -z, Tiere laufen nach +x.

const L := StilMesh.LAUB
const A := StilMesh.AKZENT
const N := StilMesh.NEON
const W := StilMesh.WAND
const LK := StilMesh.LACK
const HAUS_N := 9
const BRETT := Color("b98250")

static var _cache := {}


static func _hol(key: String, f: Callable, mat: Material = null) -> ArrayMesh:
	if not _cache.has(key):
		var b := StilMesh.new()
		f.call(b)
		_cache[key] = b.done(mat)
	return _cache[key]


## Tiere: ohne automatische Fernfassung, weil UV die Gelenke beschreibt
static func _tier(key: String, f: Callable) -> ArrayMesh:
	if not _cache.has(key):
		var b := StilMesh.new(true)
		f.call(b)
		_cache[key] = b.done()
	return _cache[key]


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


static func fels_mat(art := "") -> ShaderMaterial:
	var key := "mat_" + art
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/stil/schlucht.gdshader")
		m.set_shader_parameter("noise_a", Stil.rausch())
		m.set_shader_parameter("nacht", 1.0 if Stil.nacht else 0.0)
		m.set_shader_parameter("gelaende", 1.0 if art == "boden" else 0.0)
		m.set_shader_parameter("hoehle", 1.0 if art == "hoehle" else 0.0)
		m.set_shader_parameter("sims", 0.35 if art == "klippe" else 1.0)
		_cache[key] = m
	return _cache[key]


static func leben_mat(a: int) -> ShaderMaterial:
	var key := "leben%d" % a
	if not _cache.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/stil/leben_schlucht.gdshader")
		m.set_shader_parameter("art", a)
		m.set_shader_parameter("nacht", 1.0 if Stil.nacht else 0.0)
		m.set_shader_parameter("akzent", PackedColorArray(Stil.palette("akzent")))
		_cache[key] = m
	return _cache[key]


static func _gelenk(b: StilMesh, i0: int, uv: Vector2) -> void:
	for i in range(i0, b.v.size()):
		b.uv[i] = uv


# ---------- Fels ----------
## Gestufter Fels als Ring aus Schichten. rad(winkel, t) = Radius, stufen = Zahl der Schichten
static func _turm(b: StilMesh, o: Vector3, h: float, seg: int, stufen: int, rad: Callable) -> void:
	var ringe: Array = []
	for k in stufen + 1:
		for q in 2:
			var t := (float(k) + (0.0 if q == 0 else 0.86)) / (stufen + 1)
			var row: Array[Vector3] = []
			for i in seg:
				var a := i * TAU / seg
				var r: float = rad.call(a, float(k) / stufen, q)
				row.append(o + Vector3(cos(a) * r, h * t, sin(a) * r))
			ringe.append(row)
	for k in ringe.size() - 1:
		var u: Array[Vector3] = ringe[k]
		var d: Array[Vector3] = ringe[k + 1]
		var nr: Array[Vector3] = []
		for i in seg:
			var g := (u[(i + 1) % seg] - u[(i + seg - 1) % seg]).cross(d[i] - u[i])
			var aus := (u[i] - o) * Vector3(1, 0, 1)
			if g.length() < 1e-5:
				g = Vector3.UP
			if g.dot(aus + Vector3.UP * 0.02) < 0.0:
				g = -g
			nr.append(g.normalized())
		for i in seg:
			var j := (i + 1) % seg
			b.quad_n(u[i], u[j], d[j], d[i], nr[i], nr[j], nr[j], nr[i])
	var top: Array[Vector3] = ringe[-1]
	var m := Vector3.ZERO
	for p in top:
		m += p / seg
	m.y += h * 0.012
	for i in seg:
		b.tri(m, top[i], top[(i + 1) % seg], Vector3.UP, Vector3.UP, Vector3.UP)


## Tafelberg (0-2), Felsturm (3-5). Höhe 40, Radius ca. 20 bzw. 8; Schutthang am Fuß
static func tafelberg(v: int) -> ArrayMesh:
	return _hol("tafel%d" % v, func(b: StilMesh) -> void:
		var nz := FastNoiseLite.new()
		nz.seed = 31 + v * 5
		nz.frequency = 1.0
		var schlank := v >= 3
		var R: float = [20.0, 26.0, 17.0, 7.5, 9.0, 6.0][v]
		var lang: float = [1.0, 1.5, 1.15, 1.0, 1.4, 1.0][v]
		_turm(b, Vector3(0, -3, 0), 43.0, 44 if not schlank else 28, 13, func(a: float, t: float, q: int) -> float:
			var e := Vector2(cos(a), sin(a) * lang)
			var r := R / e.length()
			# Pfeiler und Spalten laufen senkrecht durch, Schichten springen vor und zurück
			var pf := absf(nz.get_noise_2d(cos(a) * 2.6 + 9.0, sin(a) * 2.6)) * 1.5
			r *= 0.86 + pf * 0.42
			r *= 1.0 + nz.get_noise_1d(floorf(t * 13.0) * 3.7) * 0.12
			r *= 1.0 + nz.get_noise_3d(cos(a) * 1.4, sin(a) * 1.4, t * 6.0) * 0.12
			var fuss := maxf(0.0, 0.34 - t) / 0.34
			r *= 1.0 + fuss * fuss * (0.95 if not schlank else 1.7)
			if q == 1:
				r *= 0.99
			if t > 0.86:
				r *= 1.03 if q == 0 else 0.97
			return r)
	, fels_mat())


## Steinsäule mit Hut
static func hoodoo(v: int) -> ArrayMesh:
	return _hol("hoodoo%d" % v, func(b: StilMesh) -> void:
		var nz := FastNoiseLite.new()
		nz.seed = 70 + v
		nz.frequency = 1.1
		var h: float = [7.0, 9.5, 5.5][v]
		_turm(b, Vector3(0, -0.8, 0), h, 14, 7, func(a: float, t: float, q: int) -> float:
			var r := lerpf(1.7, 0.72, pow(t, 0.7)) * (1.0 + nz.get_noise_1d(floorf(t * 7.0) * 5.1) * 0.35)
			return r * (1.0 + nz.get_noise_3d(cos(a), sin(a), t * 4.0) * 0.35) * (1.06 if q == 0 else 0.94))
		b.ball(Vector3(0.1, h - 0.1, 0), Vector3(1.75, 0.8, 1.6), 14, 8, func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 1.5) * 0.4)
		if v == 1:
			b.ball(Vector3(-0.2, h + 1.1, 0.1), Vector3(0.95, 0.75, 0.9), 12, 8, func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 1.9 + Vector3(4, 0, 0)) * 0.4)
	, fels_mat())


static func brocken(v: int) -> ArrayMesh:
	return _hol("brocken%d" % v, func(b: StilMesh) -> void:
		var nz := FastNoiseLite.new()
		nz.seed = 90 + v * 3
		nz.frequency = 0.9
		for q: Array in [[Vector3.ZERO, Vector3(1.3, 0.95, 1.1)], [Vector3(1.05, -0.2, 0.45), Vector3(0.8, 0.6, 0.75)], [Vector3(-0.85, -0.3, 0.5), Vector3(0.65, 0.5, 0.6)]].slice(0, 3 - v % 2):
			var c0: Vector3 = q[0]
			b.ball(c0, q[1], 13, 9, func(d: Vector3) -> float:
				var m := maxf(absf(d.x), maxf(absf(d.y), absf(d.z)))
				return (1.0 + nz.get_noise_3dv(d * 1.2 + c0 * 3.0) * 0.45) * lerpf(1.0, 0.72 / m, 0.45))
	, fels_mat())


## Natürlicher Felsbogen über der Straße. w = halbe Spannweite (Mitte der Pfeiler), h = Scheitelhöhe der Mitte
static func felsbogen(v: int) -> ArrayMesh:
	return _hol("fbogen%d" % v, func(b: StilMesh) -> void:
		var nz := FastNoiseLite.new()
		nz.seed = 200 + v * 9
		nz.frequency = 0.16
		var w: float = [15.6, 16.2, 15.8, 17.0][v]
		var h: float = [13.0, 16.5, 12.0, 19.0][v]
		var dick: float = [2.7, 2.4, 3.6, 3.0][v]
		var ns := 34
		var seg := 16
		var ringe: Array = []
		for i in ns + 1:
			var t := float(i) / ns
			var a := PI * t
			var fl := pow(absf(sin(a)), 0.72)
			var c := Vector3(-cos(a) * w * (1.0 + 0.05 * sin(t * 9.0)), h * fl - 2.5 * (1.0 - fl), sin(t * 5.0 + v) * 1.2)
			var a2 := a + 0.02
			var tang := Vector3(sin(a) * w, h * 0.9 * cos(a), 0).normalized()
			var quer := Vector3(0, 0, 1)
			var hoch := tang.cross(quer).normalized()
			var fuss := pow(absf(cos(a2)), 5.0)
			var row: Array[Vector3] = []
			for k in seg:
				var e := k * TAU / seg
				var dr := (hoch * cos(e) * (dick * (1.0 + fuss * 0.55)) + quer * sin(e) * (dick * (1.25 + fuss * 0.9)))
				var p := c + dr
				# waagerechte Schichtkanten und grobe Brüche; nach innen (zur Straße) weniger
				var st := (fposmod(p.y * 0.55 + nz.get_noise_2d(p.x, p.z) * 1.5, 1.0) - 0.5) * 0.34
				var g := 1.0 + nz.get_noise_3dv(p) * 0.42 + st
				row.append(c + dr * clampf(g, 0.72, 1.5 if absf(p.x) > w else 1.12))
			ringe.append([c, row])
		for i in ns:
			for k in seg:
				var k1 := (k + 1) % seg
				var P := func(ii: int, kk: int) -> Vector3: return ringe[ii][1][kk]
				var nn := func(ii: int, kk: int) -> Vector3: return ((ringe[ii][1][kk] as Vector3) - ringe[ii][0]).normalized()
				b.quad_n(P.call(i, k), P.call(i + 1, k), P.call(i + 1, k1), P.call(i, k1), nn.call(i, k), nn.call(i + 1, k), nn.call(i + 1, k1), nn.call(i, k1))
	, fels_mat())


# ---------- Pflanzen ----------
static func _kaktusarm(b: StilMesh, pts: Array, r: float, gr: Color) -> void:
	for i in pts.size() - 1:
		var p: Vector3 = pts[i]
		var q: Vector3 = pts[i + 1]
		b.set_col(gr)
		b.tube(p, q, r, r, 12, false)
		b.ball(q, Vector3.ONE * r, 12, 7)
		var d := (q - p).normalized()
		var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
		var y := d.cross(x)
		b.nur_fein = true
		b.set_col(gr.lightened(0.28))
		for k in 7:      # helle Rippen
			var e := (x * cos(k * TAU / 7) + y * sin(k * TAU / 7)) * r * 0.97
			b.tube(p + e, q + e, r * 0.12, r * 0.12, 4, false)
		b.nur_fein = false


static func saguaro(v: int) -> ArrayMesh:
	return _hol("sag%d" % v, func(b: StilMesh) -> void:
		var gr: Color = [Color("3f9a5c"), Color("4fa85a"), Color("2f8f66"), Color("58b060")][v]
		var h: float = [5.4, 7.2, 3.6, 6.2][v]
		_kaktusarm(b, [Vector3(0, -0.4, 0), Vector3(0.05, h * 0.5, 0), Vector3(0, h, 0.05)], 0.46, gr)
		var arme: Array = [[[1.0, 0.42, 1.5], [-1.0, 0.55, 1.1]], [[1.0, 0.36, 2.3], [-1.0, 0.5, 1.7], [0.6, 0.62, 1.0]], [[-1.0, 0.45, 0.8]], [[1.0, 0.5, 1.9], [-1.0, 0.34, 2.4]]][v]
		var spitzen: Array = [Vector3(0, h, 0.05)]
		for k in arme.size():
			var q: Array = arme[k]
			var dir := Vector3(q[0], 0, 0.35 if k == 0 else (-0.2 if k == 1 else 1.0)).normalized()
			var p := Vector3(0, h * q[1], 0)
			var e := p + dir * 1.15 + Vector3(0, 0.15, 0)
			_kaktusarm(b, [p, e, e + dir * 0.12 + Vector3(0, q[2], 0)], 0.3, gr)
			spitzen.append(e + dir * 0.12 + Vector3(0, q[2] + 0.0, 0))
		for p: Vector3 in spitzen:
			for k in 5:
				var a := k * TAU / 5
				b.set_col(Color("ff5f9a") if v % 2 == 0 else Color("fff0a8"))
				b.ball(p + Vector3(cos(a) * 0.2, 0.36, sin(a) * 0.2), Vector3(0.13, 0.12, 0.13), 6, 4)
	)


static func ohrenkaktus(v: int) -> ArrayMesh:
	return _hol("ohr%d" % v, func(b: StilMesh) -> void:
		var r := _rng(300 + v)
		for k in 9:
			var a := r.randf() * TAU
			var y := 0.35 + (k / 9.0) * 1.15
			var o := Vector3(cos(a) * 0.55 * (1.2 - y * 0.4), y, sin(a) * 0.55)
			b.set_col(Color("5fae5a").lerp(Color("8cc46a"), r.randf()))
			b.m = Transform3D(Basis(Vector3.UP, a) * Basis(Vector3(0, 0, 1), r.randf_range(-0.6, 0.6)), o)
			b.ball(Vector3.ZERO, Vector3(0.36, 0.46, 0.1), 10, 7)
			b.set_col(Color("ff4f7a") if v == 0 else Color("ffc23a"))
			for q in 3:
				b.ball(Vector3((q - 1) * 0.2, 0.44 - absf(q - 1.0) * 0.1, 0), Vector3(0.09, 0.12, 0.09), 6, 4)
		b.m = Transform3D.IDENTITY
	)


static func kugelkaktus() -> ArrayMesh:
	return _hol("kugelk", func(b: StilMesh) -> void:
		for q: Array in [[Vector3(0, 0.45, 0), 0.62], [Vector3(0.85, 0.28, 0.3), 0.4], [Vector3(-0.35, 0.22, 0.8), 0.34]]:
			b.set_col(Color("4a9f62"))
			b.ball(q[0], Vector3.ONE * q[1], 20, 9, func(d: Vector3) -> float: return 1.0 + 0.09 * cos(atan2(d.z, d.x) * 10.0))
			b.set_col(Color("ffb02e"))
			for k in 6:
				b.ball(q[0] + Vector3(cos(k * 1.05) * q[1] * 0.3, q[1] * 0.95, sin(k * 1.05) * q[1] * 0.3), Vector3.ONE * q[1] * 0.17, 6, 4)
	)


## Trockener Busch, Salbei, blühende Wüstenblumen
static func strauch(v: int) -> ArrayMesh:
	return _hol("strauch%d" % v, func(b: StilMesh) -> void:
		var r := _rng(320 + v)
		var gr: Color = [Color("a9b05a"), Color("8fae7a"), Color("c9a25a")][v]
		for k in 46:
			var a := r.randf() * TAU
			var e := r.randf_range(0.25, 1.45)
			var l := r.randf_range(0.55, 1.0)
			var d := Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e))
			var s := Vector3(-sin(a), 0, cos(a))
			b.set_col(gr.lightened(r.randf() * 0.25).darkened(r.randf() * 0.12), L)
			b.blatt([Vector3.ZERO, d * l * 0.55, d * l - Vector3(0, 0.08, 0)], [0.05, 0.07, 0.004], s, 0.3)
			if v == 1 and k % 2 == 0:
				b.set_col(Color("b06be0").lightened(r.randf() * 0.3), L)
				b.ball(d * l, Vector3(0.06, 0.09, 0.06), 5, 4)
			elif v == 2 and k % 3 == 0:
				b.set_col(Color("ff6a3a").lightened(r.randf() * 0.2), L)
				b.ball(d * l, Vector3(0.09, 0.08, 0.09), 5, 4)
	)


## Josuabaum
static func josua(v: int) -> ArrayMesh:
	return _hol("josua%d" % v, func(b: StilMesh) -> void:
		var r := _rng(340 + v * 7)
		var stack: Array = [[Vector3(0, -0.3, 0), Vector3(0.05, 1, 0).normalized(), 2.1, 0.3, 0]]
		while not stack.is_empty():
			var q: Array = stack.pop_back()
			var e: Vector3 = q[0] + q[1] * q[2]
			b.set_col(Color("9a6a48").lerp(Color("7f5238"), r.randf()))
			b.tube(q[0], e, q[3], q[3] * 0.82, 8, false)
			b.ball(e, Vector3.ONE * q[3] * 0.85, 7, 5)
			if q[4] < 2 or (q[4] == 2 and r.randf() < 0.35):
				var a0 := r.randf() * TAU
				for k in (3 if q[4] == 0 else 2):
					var a: float = a0 + k * TAU / (3 if q[4] == 0 else 2) + r.randf_range(-0.4, 0.4)
					stack.append([e, ((q[1] as Vector3) * 0.7 + Vector3(cos(a) * 0.8, 0.35, sin(a) * 0.8)).normalized(), r.randf_range(0.9, 1.5), q[3] * 0.76, q[4] + 1])
			else:
				for k in 26:
					var y := 1.0 - 2.0 * (k + 0.5) / 26.0
					var a := k * 2.4
					var d := (Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y)) + (q[1] as Vector3) * 0.5).normalized()
					var s := d.cross(Vector3.UP).normalized()
					b.set_col(Color("7fa84a").lerp(Color("b4c85f"), r.randf()), L)
					b.blatt([e, e + d * 0.35, e + d * 0.72], [0.05, 0.06, 0.002], s, 0.3)
	)


static func totholz() -> ArrayMesh:
	return _hol("totholz", func(b: StilMesh) -> void:
		var r := _rng(9)
		var stack: Array = [[Vector3(0, -0.3, 0), Vector3(0.12, 1, 0).normalized(), 1.9, 0.27, 0]]
		while not stack.is_empty():
			var q: Array = stack.pop_back()
			var e: Vector3 = q[0] + q[1] * q[2]
			b.set_col(Color("c4a283").lerp(Color("9a7a68"), r.randf()))
			b.tube(q[0], e, q[3], q[3] * (0.72 if q[4] < 3 else 0.1), 7, false)
			if q[4] < 3:
				for k in 2:
					var a := r.randf() * TAU
					stack.append([e, ((q[1] as Vector3) + Vector3(cos(a), 0.25, sin(a)) * 0.85).normalized(), (q[2] as float) * r.randf_range(0.6, 0.85), q[3] * 0.7, q[4] + 1])
	)


# ---------- Westernstadt ----------
static func haus(v: int) -> Dictionary:
	var w: float = [11.0, 8.5, 9.5, 12.5, 8.0, 10.0, 9.0, 8.5, 10.5][v]
	var h: float = [5.2, 4.2, 6.4, 7.0, 4.0, 4.6, 6.0, 4.3, 4.8][v]
	var name: String = ["SALOON", "SHERIFF", "BANK", "GRAND HOTEL", "BARBIER", "KAUFLADEN", "GOLDBÜRO", "POST", "STALL"][v]
	var d := 9.0
	var m := _hol("whaus%d" % v, func(b: StilMesh) -> void:
		var r := _rng(400 + v)
		var hell := Color("fff1d8")
		# Baukörper mit Bretterfugen
		b.set_col(Color.WHITE, W)
		b.box(Vector3(0, h * 0.5 - 0.5, d * 0.5 + 0.1), Vector3(w - 0.3, h + 1.0, d), 0.06)
		b.set_col(Color(0.72, 0.7, 0.74), W)
		b.nur_fein = true
		for k in int(h / 0.42):
			b.box(Vector3(0, 0.3 + k * 0.42, 0.08), Vector3(w - 0.2, 0.05, 0.06))
		b.nur_fein = false
		# Satteldach
		var dh := 2.0
		for sg: float in [-1.0, 1.0]:
			b.set_col(Color("9a5a3f"))
			var n := Vector3(sg * dh, w * 0.5, 0).normalized()
			b.quad(Vector3(0, h + dh, 0.3), Vector3(sg * (w * 0.5 + 0.3), h - 0.1, 0.3), Vector3(sg * (w * 0.5 + 0.3), h - 0.1, d + 0.5), Vector3(0, h + dh, d + 0.5), n)
			b.nur_fein = true
			b.set_col(Color("7f4632"))
			for k in 6:
				var t := (k + 0.5) / 6.0
				b.box(Vector3(sg * (w * 0.5 + 0.3) * t, lerpf(h + dh, h - 0.1, t) + 0.05, d * 0.5 + 0.4), Vector3(0.12, 0.08, d))
			b.nur_fein = false
		b.set_col(Color.WHITE, W)
		b.tri(Vector3(-w * 0.5, h, d + 0.1), Vector3(w * 0.5, h, d + 0.1), Vector3(0, h + dh, d + 0.1), Vector3.BACK, Vector3.BACK, Vector3.BACK)
		# Blendfassade: gestuft, geschwungen oder gerade
		var fh := h + 2.7
		var art := v % 3
		b.set_col(Color.WHITE, W)
		if art == 0:
			b.box(Vector3(0, h + 0.75, 0), Vector3(w, 1.7, 0.3), 0.05, true)
			b.box(Vector3(0, h + 2.1, 0), Vector3(w * 0.62, 1.4, 0.3), 0.05, true)
			b.set_col(hell)
			for q: Array in [[w * 0.62 + 0.3, h + 2.85, 0.0], [w * 0.2, h + 1.65, w * 0.41], [w * 0.2, h + 1.65, -w * 0.41]]:
				b.box(Vector3(q[2], q[1], -0.05), Vector3(q[0], 0.24, 0.56), 0.05, true)
		elif art == 1:
			var pts: Array = [Vector2(-w * 0.5, h - 0.2), Vector2(w * 0.5, h - 0.2), Vector2(w * 0.5, h + 1.2)]
			for k in 13:
				var a := PI * k / 12
				pts.append(Vector2(cos(a) * w * 0.36, h + 1.2 + sin(a) * 1.5))
			pts.append(Vector2(-w * 0.5, h + 1.2))
			b.poly(pts, -0.15, -1.0)
			b.poly(pts, 0.15, 1.0)
			b.set_col(hell)
			for k in 12:
				var a0 := PI * k / 12
				var a1 := PI * (k + 1) / 12
				b.tube(Vector3(cos(a0) * w * 0.36, h + 1.2 + sin(a0) * 1.5, 0), Vector3(cos(a1) * w * 0.36, h + 1.2 + sin(a1) * 1.5, 0), 0.17, 0.17, 6, false)
			for sg: float in [-1.0, 1.0]:
				b.box(Vector3(sg * w * 0.43, h + 1.25, -0.05), Vector3(w * 0.15 + 0.2, 0.24, 0.5), 0.05, true)
		else:
			b.box(Vector3(0, h + 1.2, 0), Vector3(w, 2.6, 0.3), 0.05, true)
			b.set_col(hell)
			b.box(Vector3(0, h + 2.55, -0.08), Vector3(w + 0.5, 0.3, 0.7), 0.07, true)
			for k in int(w / 1.0):
				b.box(Vector3(-w * 0.5 + 0.6 + k * 1.0, h + 2.25, -0.25), Vector3(0.2, 0.34, 0.3), 0.03, true)
		# Schild
		var sh := 0.95
		b.set_col(Color("3c2a30"))
		b.box(Vector3(0, h + 1.05, -0.24), Vector3(minf(w - 1.0, name.length() * 0.66 + 1.0), 1.25, 0.14), 0.05, true)
		b.set_col(Color("ffd98a"), N, 1.15)
		StilHaus.schrift(b, name, Vector3(0, h + 1.05, -0.34), sh)
		# Gehsteig, Veranda
		b.set_col(BRETT)
		b.box(Vector3(0, 0.0, -1.35), Vector3(w, 0.5, 2.7), 0.04)
		b.nur_fein = true
		b.set_col(BRETT.darkened(0.25))
		for k in int(w / 0.5):
			b.box(Vector3(-w * 0.5 + 0.3 + k * 0.5, 0.255, -1.35), Vector3(0.05, 0.02, 2.7))
		b.nur_fein = false
		var zwei: bool = h > 5.8
		var np := int(w / 2.8) + 1
		for k in np:
			var x := -w * 0.5 + 0.25 + k * (w - 0.5) / (np - 1)
			b.set_col(hell)
			b.box(Vector3(x, 1.7, -2.5), Vector3(0.2, 3.0, 0.2), 0.03)
			for sg: float in [-1.0, 1.0]:
				if absf(x + sg * 0.5) < w * 0.5:
					b.tube(Vector3(x, 2.7, -2.5), Vector3(x + sg * 0.5, 3.15, -2.5), 0.06, 0.06, 5, false)
		for k in np - 1:
			if k == np / 2 - 1 + (np % 2):
				continue
			var x0 := -w * 0.5 + 0.25 + k * (w - 0.5) / (np - 1)
			var x1 := -w * 0.5 + 0.25 + (k + 1) * (w - 0.5) / (np - 1)
			b.box(Vector3((x0 + x1) * 0.5, 1.15, -2.5), Vector3(x1 - x0, 0.12, 0.12), 0.0, true)
			b.nur_fein = true
			for q in 5:
				b.box(Vector3(lerpf(x0, x1, (q + 0.5) / 5.0), 0.7, -2.5), Vector3(0.07, 0.85, 0.07))
			b.nur_fein = false
		# Vordach mit Schindelreihen
		for q in 4:
			var t := q / 4.0
			b.set_col(Color("b5543a").lerp(Color("8f3f34"), float(q % 2)))
			b.box(Vector3(0, 3.65 - t * 0.55, -0.35 - t * 2.55), Vector3(w + 0.3, 0.14, 0.86), 0.03, true)
		# Tür, Fenster
		if v == 8:
			b.set_col(Color("6a4030"))
			b.box(Vector3(0, 1.7, -0.02), Vector3(3.6, 3.2, 0.12), 0.03)
			b.set_col(hell)
			for sg: float in [-1.0, 1.0]:
				b.m = Transform3D(Basis(Vector3(0, 0, 1), sg * 0.72), Vector3(0, 1.7, -0.1))
				b.box(Vector3.ZERO, Vector3(0.2, 4.4, 0.08))
			b.m = Transform3D.IDENTITY
		else:
			b.set_col(Color("3a2430"))
			b.box(Vector3(0, 1.45, -0.02), Vector3(1.7, 2.4, 0.1))
			b.set_col(Color.WHITE, A)
			for sg: float in [-1.0, 1.0]:      # Schwingtür
				b.box(Vector3(sg * 0.42, 1.35, -0.16), Vector3(0.78, 1.15, 0.08), 0.03, true)
			b.set_col(hell)
			for sg: float in [-1.0, 1.0]:
				b.box(Vector3(sg * 0.95, 1.5, -0.08), Vector3(0.18, 2.6, 0.18), 0.02)
			b.box(Vector3(0, 2.8, -0.08), Vector3(2.2, 0.2, 0.22), 0.02, true)
		for sg: float in [-1.0, 1.0]:
			StilHaus.fenster(b, sg * w * 0.31, 1.0, 1.5, 1.5, r, 0, false)
		if zwei:
			for k in 3:
				StilHaus.fenster(b, (k - 1) * w * 0.29, 4.35, 1.15, 1.4, r, 1, k == 1)
		# Laterne, Fässer, Bank
		b.set_col(Color("ffcf7a"), N, 2.2)
		b.box(Vector3(w * 0.5 - 1.4, 2.75, -2.2), Vector3(0.24, 0.34, 0.24), 0.04, true)
		b.set_col(Color("4a3440"))
		b.box(Vector3(w * 0.5 - 1.4, 2.98, -2.2), Vector3(0.34, 0.08, 0.34), 0.02, true)
		_fass(b, Vector3(-w * 0.5 + 0.8, 0.25, -0.6), 1.0)
		_fass(b, Vector3(-w * 0.5 + 1.6, 0.25, -0.5), 0.8)
		b.set_col(Color.WHITE, A)
		b.box(Vector3(w * 0.31, 0.7, -0.6), Vector3(1.8, 0.1, 0.5), 0.02, true)
	)
	return {"mesh": m, "w": w, "h": h + 3.0, "d": d + 0.6}


static func _fass(b: StilMesh, o: Vector3, s: float) -> void:
	b.set_col(Color("a8683c"))
	b.lathe(o, [Vector2(0.3, 0) * s, Vector2(0.4, 0.5) * s, Vector2(0.3, 1.0) * s, Vector2(0.0, 0.98) * s], 12)
	b.set_col(Color("5a4a56"))
	for y: float in [0.22, 0.78]:
		b.tube(o + Vector3(0, y - 0.04, 0) * s, o + Vector3(0, y + 0.04, 0) * s, 0.385 * s, 0.385 * s, 12, false)


static func wasserturm() -> ArrayMesh:
	return _hol("wturm", func(b: StilMesh) -> void:
		b.set_col(Color("9a6238"))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				b.tube(Vector3(sx * 2.3, -0.5, sz * 2.3), Vector3(sx * 1.7, 8.0, sz * 1.7), 0.2, 0.17, 7)
		for y: float in [2.4, 5.2]:
			for q in 4:
				var a: Vector3 = [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)][q]
				var c: Vector3 = [Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(-1, 0, -1)][q]
				b.tube(a * 2.1 + Vector3(0, y, 0), c * 1.95 + Vector3(0, y + 2.4, 0), 0.08, 0.08, 5, false)
				b.tube(a * 2.1 + Vector3(0, y, 0), c * 2.1 + Vector3(0, y, 0), 0.1, 0.1, 5, false)
		b.set_col(BRETT)
		b.box(Vector3(0, 8.1, 0), Vector3(5.6, 0.3, 5.6), 0.05, true)
		for k in 20:
			var a0 := k * TAU / 20
			b.set_col(Color("c4844e") if k % 2 == 0 else Color("b07040"))
			b.m = Transform3D(Basis(Vector3.UP, a0), Vector3(0, 10.2, 0))
			b.box(Vector3(0, 0, 2.35), Vector3(0.77, 4.0, 0.2), 0.05)
		b.m = Transform3D.IDENTITY
		b.set_col(Color("4a3a48"))
		for y: float in [8.9, 10.3, 11.7]:
			b.tube(Vector3(0, y, 0), Vector3(0, y + 0.16, 0), 2.52, 2.52, 20, false)
		b.set_col(Color("d5573d"))
		b.lathe(Vector3(0, 12.15, 0), [Vector2(3.0, 0), Vector2(0.0, 2.3)], 18)
		b.set_col(Color("fff1d8"), N, 1.1)
		StilHaus.schrift(b, "GOLDSTAUB", Vector3(0, 10.4, -2.62), 0.85)
	)


## Windrad zum Wasserpumpen: Turm (0) und Flügelrad (1, dreht im Shader um die Höhe 11)
static func windrad(teil: int) -> ArrayMesh:
	if teil == 0:
		return _hol("windturm", func(b: StilMesh) -> void:
			b.set_col(Color("b98250"))
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					b.tube(Vector3(sx * 1.6, -0.4, sz * 1.6), Vector3(sx * 0.2, 11.0, sz * 0.2), 0.12, 0.09, 6)
			for k in 5:
				var y := 1.0 + k * 2.0
				var s := lerpf(1.6, 0.2, (y + 0.4) / 11.4)
				var s2 := lerpf(1.6, 0.2, (y + 2.4) / 11.4)
				for q in 4:
					var a: Vector3 = [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)][q]
					var c: Vector3 = [Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(-1, 0, -1)][q]
					b.tube(a * s + Vector3(0, y, 0), c * s2 + Vector3(0, y + 2.0, 0), 0.05, 0.05, 4, false)
					b.tube(a * s + Vector3(0, y, 0), c * s + Vector3(0, y, 0), 0.06, 0.06, 4, false)
			b.set_col(Color("d5573d"))
			b.box(Vector3(0, 11.0, 0.3), Vector3(0.4, 0.4, 1.2), 0.06, true)
			b.quad(Vector3(0, 11.0, 0.9), Vector3(0, 11.0, 2.6), Vector3(0, 12.0, 3.0), Vector3(0, 11.3, 0.9), Vector3.RIGHT)
		)
	return _tier("windflügel", func(b: StilMesh) -> void:
		var i0 := b.v.size()
		for k in 14:
			b.m = Transform3D(Basis(Vector3(0, 0, 1), k * TAU / 14) , Vector3(0, 11, -0.45)) * Transform3D(Basis(Vector3.UP, 0.45), Vector3.ZERO)
			b.set_col(Color("fff1d8") if k % 2 == 0 else Color("d5573d"))
			b.quad(Vector3(-0.12, 0.5, 0), Vector3(0.12, 0.5, 0), Vector3(0.34, 2.3, 0), Vector3(-0.34, 2.3, 0), Vector3(0, 0, -1))
		b.m = Transform3D.IDENTITY
		b.set_col(Color("5a4a56"))
		b.ball(Vector3(0, 11, -0.5), Vector3(0.28, 0.28, 0.2), 9, 6)
		_gelenk(b, i0, Vector2(0, 1)))


## 0 Planwagen, 1 Heuballen, 2 Fässer und Kisten, 3 Lagerfeuer, 4 Wegweiser, 5 Kuhschädel am Pfahl, 6 Lore mit Gold, 7 Zaun 4 m, 8 Förderturm, 9 Warnschild Treibsand
static func kram(v: int) -> ArrayMesh:
	return _hol("wkram%d" % v, func(b: StilMesh) -> void:
		var r := _rng(500 + v)
		match v:
			0:
				b.set_col(BRETT)
				b.box(Vector3(0, 1.15, 0), Vector3(4.0, 0.9, 1.9), 0.06, true)
				for sx: float in [-1.35, 1.35]:
					for sz: float in [-1.1, 1.1]:
						b.set_col(Color("d5573d"))
						for k in 12:
							var a0 := k * TAU / 12
							var a1 := (k + 1) * TAU / 12
							b.tube(Vector3(sx + cos(a0) * 0.75, 0.75 + sin(a0) * 0.75, sz), Vector3(sx + cos(a1) * 0.75, 0.75 + sin(a1) * 0.75, sz), 0.08, 0.08, 5, false)
							if k % 2 == 0:
								b.tube(Vector3(sx, 0.75, sz), Vector3(sx + cos(a0) * 0.72, 0.75 + sin(a0) * 0.72, sz), 0.05, 0.05, 4, false)
				var ns := 10
				for i in 8:
					for k in ns:
						var x0 := -2.2 + i * 0.55
						var bl := func(x: float) -> float: return 1.0 + 0.07 * absf(cos(x * PI / 1.1))
						var a0 := PI * k / ns
						var a1 := PI * (k + 1) / ns
						var f := func(x: float, a: float) -> Vector3: return Vector3(x, 1.55 + sin(a) * 1.75 * bl.call(x), cos(a) * 1.15 * bl.call(x))
						b.set_col(Color("fff6e2") if i % 2 == 0 else Color("f3dfc0"))
						b.quad_n(f.call(x0, a0), f.call(x0 + 0.55, a0), f.call(x0 + 0.55, a1), f.call(x0, a1), Vector3(0, sin(a0), cos(a0)), Vector3(0, sin(a0), cos(a0)), Vector3(0, sin(a1), cos(a1)), Vector3(0, sin(a1), cos(a1)))
				b.set_col(BRETT)
				b.tube(Vector3(2.0, 0.8, 0), Vector3(4.2, 0.35, 0), 0.08, 0.06, 5)
			1:
				for q: Array in [[Vector3(0, 0.55, 0), 0.0], [Vector3(1.5, 0.55, 0.3), 0.4], [Vector3(0.7, 1.6, 0.1), 0.15]]:
					b.m = Transform3D(Basis(Vector3.UP, q[1]), q[0])
					b.set_col(Color("f0c04a"))
					b.box(Vector3.ZERO, Vector3(1.4, 1.05, 1.0), 0.14, true)
					b.set_col(Color("b5543a"))
					for x: float in [-0.35, 0.35]:
						b.box(Vector3(x, 0, 0), Vector3(0.07, 1.09, 1.04), 0.0, true)
				b.m = Transform3D.IDENTITY
			2:
				_fass(b, Vector3(0, 0, 0), 1.1)
				_fass(b, Vector3(0.95, 0, 0.2), 1.1)
				_fass(b, Vector3(0.45, 1.05, 0.1), 1.0)
				for q: Array in [[Vector3(-1.1, 0.45, 0.2), 0.9, 0.2], [Vector3(-1.0, 1.2, 0.25), 0.6, 0.6]]:
					b.m = Transform3D(Basis(Vector3.UP, q[2]), q[0])
					b.set_col(Color("d19a5e"))
					b.box(Vector3.ZERO, Vector3.ONE * q[1], 0.03)
					b.set_col(Color("a06c3c"))
					for sg: float in [-1.0, 1.0]:
						b.box(Vector3(0, sg * q[1] * 0.44, -q[1] * 0.5), Vector3(q[1] * 1.02, 0.12, 0.08), 0.0, true)
				b.m = Transform3D.IDENTITY
				b.set_col(Color("e8412c"), LK)     # Dynamit
				for k in 4:
					b.tube(Vector3(-1.25 + k * 0.14, 1.52, 0.2), Vector3(-1.25 + k * 0.14, 1.9, 0.2), 0.065, 0.065, 7)
			3:
				b.set_col(Color("a89a94"))
				for k in 9:
					var a := k * TAU / 9
					b.ball(Vector3(cos(a) * 0.8, 0.1, sin(a) * 0.8), Vector3(0.2, 0.16, 0.2), 6, 5)
				b.set_col(Color("7a4a30"))
				for k in 5:
					var a := k * TAU / 5
					b.tube(Vector3(cos(a) * 0.65, 0.05, sin(a) * 0.65), Vector3(-cos(a) * 0.1, 0.75, -sin(a) * 0.1), 0.09, 0.07, 6)
				for k in 5:
					b.set_col([Color("ff7a1f"), Color("ffb52e"), Color("ff5a1f"), Color("ffd45a"), Color("ff9a2e")][k], N, 3.0)
					var a := k * 1.3
					b.lathe(Vector3(cos(a) * 0.2, 0.2, sin(a) * 0.2), [Vector2(0.05, 0), Vector2(0.2, 0.3), Vector2(0.12, 0.7), Vector2(0, 1.15 + 0.2 * (k % 2))], 7)
			4:
				b.set_col(Color("9a6238"))
				b.tube(Vector3(0, -0.4, 0), Vector3(0, 4.0, 0), 0.13, 0.1, 7)
				var nm := ["GOLDSTAUB", "MINE", "CANYON"]
				for k in 3:
					b.m = Transform3D(Basis(Vector3.UP, [-0.25, 0.3, -0.1][k]), Vector3(0, 3.6 - k * 0.8, -0.12))
					b.set_col([Color("e0a866"), Color("d5573d"), Color("2f9fa8")][k])
					var sg: float = [1.0, -1.0, 1.0][k]
					b.box(Vector3(sg * 0.5, 0, 0), Vector3(2.9, 0.62, 0.1), 0.03, true)
					b.tri(Vector3(sg * 1.95, 0.31, -0.05), Vector3(sg * 1.95, -0.31, -0.05), Vector3(sg * 2.4, 0, -0.05), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1))
					b.set_col(Color("fff6e2"))
					StilHaus.schrift(b, nm[k], Vector3(sg * 0.5, 0, -0.1), 0.46)
				b.m = Transform3D.IDENTITY
			5:
				b.set_col(Color("9a6238"))
				b.tube(Vector3(0, -0.4, 0), Vector3(0, 2.2, 0), 0.1, 0.08, 6)
				_kuhschaedel(b, Vector3(0, 2.3, -0.15), 1.0)
			6:
				b.set_col(Color("5a4a56"))
				for sx: float in [-0.6, 0.6]:
					for sz: float in [-0.55, 0.55]:
						b.tube(Vector3(sx, 0.32, sz - 0.06), Vector3(sx, 0.32, sz + 0.06), 0.3, 0.3, 12)
				b.set_col(Color("8a5a3a"))
				for q: Array in [[Vector3(0, 1.0, -0.6), Vector3(1.9, 0.95, 0.12)], [Vector3(0, 1.0, 0.6), Vector3(1.9, 0.95, 0.12)], [Vector3(-0.95, 1.0, 0), Vector3(0.12, 0.95, 1.2)], [Vector3(0.95, 1.0, 0), Vector3(0.12, 0.95, 1.2)], [Vector3(0, 0.6, 0), Vector3(1.9, 0.14, 1.2)]]:
					b.box(q[0], q[1], 0.03, true)
				b.set_col(Color("4a3a48"))
				for x: float in [-0.7, 0.7]:
					b.box(Vector3(x, 1.0, 0), Vector3(0.12, 1.0, 1.36), 0.02, true)
				for k in 16:
					b.set_col(Color("ffc52e").lightened(r.randf() * 0.25), N, 0.7)
					b.ball(Vector3(r.randf_range(-0.7, 0.7), r.randf_range(1.35, 1.65), r.randf_range(-0.4, 0.4)), Vector3.ONE * r.randf_range(0.16, 0.28), 6, 5)
			7:
				b.set_col(Color("b98250"))
				for x: float in [-2.0, 0.0]:
					b.box(Vector3(x, 0.6, 0), Vector3(0.18, 1.7, 0.18), 0.03)
				for y: float in [0.55, 1.1]:
					b.tube(Vector3(-2.1, y, 0.05), Vector3(2.0, y + r.randf_range(-0.1, 0.1), 0.05), 0.08, 0.07, 6)
			8:
				b.set_col(Color("9a6238"))
				for sx: float in [-1.0, 1.0]:
					b.tube(Vector3(sx * 2.4, -1, -2.0), Vector3(sx * 1.0, 13.0, 0), 0.26, 0.2, 7)
					b.tube(Vector3(sx * 2.4, -1, 5.0), Vector3(sx * 1.0, 13.0, 0.4), 0.26, 0.2, 7)
				for k in 6:
					var t := (k + 0.5) / 6.5
					var hw := lerpf(2.4, 1.0, t)
					var y := lerpf(-1.0, 13.0, t)
					b.tube(Vector3(-hw, y, lerpf(-2.0, 0, t)), Vector3(hw, y + 1.6, lerpf(-2.0, 0, t + 0.1)), 0.1, 0.1, 5, false)
					b.tube(Vector3(-hw, y, lerpf(-2.0, 0, t)), Vector3(-hw, y, lerpf(5.0, 0.4, t)), 0.1, 0.1, 5, false)
					b.tube(Vector3(hw, y, lerpf(-2.0, 0, t)), Vector3(hw, y, lerpf(5.0, 0.4, t)), 0.1, 0.1, 5, false)
				b.set_col(Color("d5573d"))
				for k in 16:
					var a0 := k * TAU / 16
					var a1 := (k + 1) * TAU / 16
					b.tube(Vector3(0, 13.4 + sin(a0) * 1.5, 0.2 + cos(a0) * 1.5), Vector3(0, 13.4 + sin(a1) * 1.5, 0.2 + cos(a1) * 1.5), 0.13, 0.13, 6, false)
					if k % 4 == 0:
						b.tube(Vector3(0, 13.4, 0.2), Vector3(0, 13.4 + sin(a0) * 1.5, 0.2 + cos(a0) * 1.5), 0.08, 0.08, 5, false)
				b.set_col(Color("4a3a48"))
				b.tube(Vector3(0, 13.4, -1.3), Vector3(0, 0, -1.3), 0.05, 0.05, 4, false)
				b.set_col(Color.WHITE, W)
				b.box(Vector3(0, 1.6, 5.5), Vector3(6, 4.4, 4.5), 0.08)
				b.set_col(Color("9a5a3f"))
				b.box(Vector3(0, 4.0, 5.5), Vector3(6.8, 0.35, 5.4), 0.08, true)
			9:
				b.set_col(Color("9a6238"))
				b.tube(Vector3(-0.9, -0.4, 0), Vector3(-0.85, 2.6, 0), 0.1, 0.09, 6)
				b.tube(Vector3(0.9, -0.4, 0), Vector3(0.85, 2.7, 0), 0.1, 0.09, 6)
				b.set_col(Color("ffc23a"))
				b.box(Vector3(0, 2.1, -0.12), Vector3(3.2, 1.3, 0.12), 0.05, true)
				b.set_col(Color("3a2430"))
				StilHaus.schrift(b, "TREIBSAND!", Vector3(0, 2.12, -0.22), 0.66)
				_kuhschaedel(b, Vector3(0, 3.1, -0.1), 0.8)
	)


static func _kuhschaedel(b: StilMesh, o: Vector3, s: float) -> void:
	b.set_col(Color("fff4de"))
	b.ball(o + Vector3(0, 0.1, 0) * s, Vector3(0.3, 0.26, 0.2) * s, 10, 7)
	b.ball(o + Vector3(0, -0.28, -0.05) * s, Vector3(0.17, 0.36, 0.15) * s, 9, 7)
	for sg: float in [-1.0, 1.0]:
		var p := o + Vector3(sg * 0.24, 0.2, 0) * s
		for k in 4:
			var q: Vector3 = p + Vector3(sg * 0.27, [0.02, 0.1, 0.2, 0.26][k], 0) * s * [1.0, 0.9, 0.7, 0.45][k]
			b.tube(p, q, (0.09 - k * 0.02) * s, (0.07 - k * 0.02) * s, 7)
			p = q
		b.set_col(Color("3a2430"))
		b.ball(o + Vector3(sg * 0.14, 0.06, -0.17) * s, Vector3(0.08, 0.09, 0.06) * s, 7, 5)
		b.set_col(Color("fff4de"))


## Lehmhäuser am Fels (Pueblo): gestapelte Würfel mit Leitern und Balkenköpfen
static func pueblo(v: int) -> ArrayMesh:
	return _hol("pueblo%d" % v, func(b: StilMesh) -> void:
		var r := _rng(600 + v)
		var teile: Array = [
			[[Vector3(0, 0, 2.5), Vector3(8, 3.6, 5)], [Vector3(-1.2, 3.6, 3.2), Vector3(5, 3.0, 3.6)], [Vector3(-1.8, 6.6, 3.6), Vector3(2.8, 2.6, 2.8)]],
			[[Vector3(0, 0, 2.5), Vector3(6, 3.2, 5)], [Vector3(4.6, 0, 3), Vector3(4, 4.6, 4)], [Vector3(-0.6, 3.2, 3.2), Vector3(3.6, 2.8, 3.6)]],
			[[Vector3(0, 0, 2.6), Vector3(10, 3.4, 5.2)], [Vector3(2.4, 3.4, 3.2), Vector3(4.6, 3.0, 4)], [Vector3(-3, 3.4, 3.4), Vector3(3, 2.7, 3.4)], [Vector3(2.6, 6.4, 3.6), Vector3(2.8, 2.6, 2.8)]]][v]
		for q: Array in teile:
			var o: Vector3 = q[0]
			var s: Vector3 = q[1]
			b.set_col(Color("f2b27a").lerp(Color("ffd2a0"), r.randf()))
			b.box(o + Vector3(0, s.y * 0.5 - (0.6 if o.y == 0.0 else 0.0), 0), s + Vector3(0, 0.5 + (1.2 if o.y == 0.0 else 0.0), 0), 0.28)
			var z := o.z - s.z * 0.5
			b.set_col(Color("7a4a30"))
			for k in int(s.x / 0.9):
				b.tube(Vector3(o.x - s.x * 0.5 + 0.55 + k * 0.9, o.y + s.y - 0.35, z - 0.45), Vector3(o.x - s.x * 0.5 + 0.55 + k * 0.9, o.y + s.y - 0.35, z + 0.1), 0.1, 0.1, 6)
			b.set_col(Color("1fa6a8"))
			b.box(Vector3(o.x + s.x * 0.2, o.y + 1.0, z - 0.02), Vector3(0.95, 2.0, 0.14), 0.03)
			b.set_col(Color.WHITE, StilMesh.GLAS, r.randf())
			b.quad(Vector3(o.x - s.x * 0.3 - 0.35, o.y + 1.2, z - 0.03), Vector3(o.x - s.x * 0.3 + 0.35, o.y + 1.2, z - 0.03), Vector3(o.x - s.x * 0.3 + 0.35, o.y + 1.95, z - 0.03), Vector3(o.x - s.x * 0.3 - 0.35, o.y + 1.95, z - 0.03), Vector3(0, 0, -1))
			if o.y > 0.0:      # Leiter aufs Dach darunter
				b.set_col(Color("9a6238"))
				var lx := o.x - s.x * 0.05
				for sg: float in [-0.28, 0.28]:
					b.tube(Vector3(lx + sg, o.y - 3.3, z - 1.9), Vector3(lx + sg, o.y + 1.1, z - 0.3), 0.06, 0.05, 5)
				for k in 8:
					var t := (k + 0.6) / 8.5
					b.tube(Vector3(lx - 0.28, lerpf(o.y - 3.3, o.y + 1.1, t), lerpf(z - 1.9, z - 0.3, t)), Vector3(lx + 0.28, lerpf(o.y - 3.3, o.y + 1.1, t), lerpf(z - 1.9, z - 0.3, t)), 0.04, 0.04, 4)
			b.set_col(Color("c4553a"))       # Tonkrüge
			b.lathe(Vector3(o.x + s.x * 0.38, o.y, z - 0.5), [Vector2(0.15, 0), Vector2(0.32, 0.35), Vector2(0.14, 0.65), Vector2(0.2, 0.75), Vector2(0, 0.72)], 10)
	)


## Cowboy-Zuschauer (Bewegung: leben.gdshader Art 6, UV.y = Arme)
static func cowboy(v: int) -> ArrayMesh:
	return _tier("cowboy%d" % v, func(b: StilMesh) -> void:
		var haut: Color = [Color("f2c09a"), Color("a86b48"), Color("e0a578"), Color("7a4a34")][v]
		b.set_col([Color("3f5a8a"), Color("7a4a34"), Color("4a4a6a"), Color("9a6a48")][v])
		for sg: float in [-1.0, 1.0]:
			b.tube(Vector3(sg * 0.13, 0.05, 0), Vector3(sg * 0.12, 0.68, 0), 0.1, 0.13, 8)
			b.ball(Vector3(sg * 0.13, 0.06, -0.06), Vector3(0.1, 0.08, 0.19), 7, 5)
		b.set_col(Color.WHITE, A)
		b.lathe(Vector3(0, 0.6, 0), [Vector2(0.2, 0), Vector2(0.27, 0.1), Vector2(0.28, 0.42), Vector2(0.18, 0.62), Vector2(0, 0.66)], 12)
		b.set_col(Color("5a3522"))
		b.tube(Vector3(0, 0.64, 0), Vector3(0, 0.74, 0), 0.275, 0.285, 12, false)
		b.set_col([Color("d5373d"), Color("ffc23a"), Color("2f9fa8"), Color("fff1d8")][v])
		b.lathe(Vector3(0, 1.13, 0), [Vector2(0.24, 0), Vector2(0.2, 0.14), Vector2(0.1, 0.16)], 10)
		b.set_col(haut)
		b.ball(Vector3(0, 1.47, 0), Vector3(0.23, 0.25, 0.22), 12, 9)
		if v % 2 == 1:
			b.set_col(Color("4a2f24"))
			b.ball(Vector3(0, 1.38, -0.19), Vector3(0.13, 0.05, 0.05), 8, 5)
		b.set_col(Color("22202e"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(sg * 0.09, 1.49, -0.2), Vector3(0.03, 0.045, 0.02), 6, 4)
		# Hut mit hochgebogener Krempe
		var hut: Color = [Color("8a5a34"), Color("f3e2c0"), Color("5a3a34"), Color("c98a4a")][v]
		b.set_col(hut)
		for k in 16:
			var a0 := k * TAU / 16
			var a1 := (k + 1) * TAU / 16
			var f := func(a: float, rr: float) -> Vector3: return Vector3(cos(a) * rr, 1.62 + pow(absf(cos(a)), 2.0) * 0.16 * (1.0 if rr > 0.4 else 0.0), sin(a) * rr * 1.05)
			b.quad(f.call(a0, 0.2), f.call(a1, 0.2), f.call(a1, 0.5), f.call(a0, 0.5), Vector3.UP)
		b.lathe(Vector3(0, 1.62, 0), [Vector2(0.25, 0), Vector2(0.23, 0.22), Vector2(0.16, 0.3), Vector2(0, 0.26)], 12)
		b.set_col(Color("3a2430"))
		b.tube(Vector3(0, 1.63, 0), Vector3(0, 1.7, 0), 0.257, 0.252, 12, false)
		for sg: float in [-1.0, 1.0]:
			var i0 := b.v.size()
			b.set_col(Color.WHITE, A)
			b.tube(Vector3(sg * 0.24, 1.1, 0), Vector3(sg * 0.46, 1.36, -0.05), 0.085, 0.07, 7)
			b.set_col(haut)
			b.tube(Vector3(sg * 0.46, 1.36, -0.05), Vector3(sg * 0.5, 1.76, -0.05), 0.065, 0.055, 7)
			b.ball(Vector3(sg * 0.5, 1.82, -0.05), Vector3(0.08, 0.09, 0.08), 7, 5)
			for i in range(i0, b.v.size()):
				b.uv[i] = Vector2(0, clampf((b.v[i].y - 1.1) / 0.7, 0.0, 1.0))
	)


# ---------- Eisenbahn ----------
## Gleisstück auf Holzgerüst, 8 m lang (entlang z), Schienenoberkante y = 0, Gerüst bis -h
static func geruest(h: float) -> ArrayMesh:
	return _hol("geruest%d" % int(h), func(b: StilMesh) -> void:
		var ho := Color("a8683c")
		b.set_col(Color("6a5a66"), LK)
		for sg: float in [-0.75, 0.75]:
			b.box(Vector3(sg, -0.08, 0), Vector3(0.12, 0.16, 8.02), 0.0, true)
		for k in 8:
			b.set_col(ho.darkened(0.2 + 0.08 * (k % 2)))
			b.box(Vector3(0, -0.26, -3.5 + k), Vector3(2.7, 0.2, 0.36), 0.02, true)
		if h < 1.5:
			return
		b.set_col(ho)
		for sg: float in [-0.9, 0.9]:
			b.box(Vector3(sg, -0.6, 0), Vector3(0.35, 0.5, 8.02), 0.0, true)
		# Bock mit schrägen Pfosten und Kreuzstreben
		var n := maxi(1, int(round(h / 6.0)))
		var sp := func(y: float) -> float: return 1.1 + (-y) * 0.17
		for x: float in [-1.0, -0.35, 0.35, 1.0]:
			b.set_col(ho.darkened(0.06))
			b.tube(Vector3(x * 1.1, -0.8, 0), Vector3(x * (sp.call(-h) as float), -h, 0), 0.2, 0.22, 7, false)
		for k in n:
			var y0 := -0.9 - (h - 0.9) * k / n
			var y1 := -0.9 - (h - 0.9) * (k + 1) / n
			var w0: float = sp.call(y0)
			var w1: float = sp.call(y1)
			b.set_col(ho.lightened(0.1))
			b.box(Vector3(0, y1 + 0.1, 0), Vector3(w1 * 2.0 + 0.6, 0.3, 0.3), 0.0, true)
			b.tube(Vector3(-w0, y0, -0.2), Vector3(w1, y1, -0.2), 0.11, 0.11, 5, false)
			b.tube(Vector3(w0, y0, 0.2), Vector3(-w1, y1, 0.2), 0.11, 0.11, 5, false)
			b.tube(Vector3(-w1, y1 + 0.1, 0), Vector3(-w1, y1 + 0.1, 8), 0.11, 0.11, 5, false)
			b.tube(Vector3(w1, y1 + 0.1, 0), Vector3(w1, y1 + 0.1, 8), 0.11, 0.11, 5, false)
			b.tube(Vector3(-w1, y1 + 0.1, 0), Vector3(-w0, y0, 8), 0.08, 0.08, 4, false)
			b.tube(Vector3(w1, y1 + 0.1, 0), Vector3(w0, y0, 8), 0.08, 0.08, 4, false)
	)


## Dampflok mit Tender und vier Wagen, fährt nach +z, Spitze bei z = 0. Schornstein bei z = -1.6
static func zug() -> ArrayMesh:
	return _tier("zug", func(b: StilMesh) -> void:
		var rot := Color("d5373d")
		var dunkel := Color("33304a")
		var gold := Color("ffc23a")
		var rad := func(x: float, z: float, r: float, f: Color) -> void:
			b.set_col(f)
			b.tube(Vector3(x - 0.08, r, z), Vector3(x + 0.08, r, z), r, r, 16)
			b.set_col(gold)
			b.tube(Vector3(x - 0.11, r, z), Vector3(x + 0.11, r, z), r * 0.3, r * 0.3, 8)
		# Lok
		b.set_col(dunkel)
		b.box(Vector3(0, 0.95, -4.4), Vector3(1.9, 0.35, 8.4), 0.05, true)
		b.set_col(Color("2f7f8a"), LK)
		b.tube(Vector3(0, 2.05, -0.9), Vector3(0, 2.05, -6.0), 0.95, 0.95, 20)
		b.set_col(gold, LK)
		for z: float in [-0.9, -2.5, -4.1, -5.7]:
			b.tube(Vector3(0, 2.05, z - 0.09), Vector3(0, 2.05, z + 0.09), 1.0, 1.0, 20)
		b.set_col(dunkel)
		b.ball(Vector3(0, 2.05, -0.85), Vector3(0.85, 0.85, 0.22), 16, 8)
		b.set_col(Color("fff0c0"), N, 2.6)
		b.tube(Vector3(0, 3.2, -0.75), Vector3(0, 3.2, -0.55), 0.3, 0.33, 12)
		b.set_col(gold)
		b.box(Vector3(0, 3.2, -1.0), Vector3(0.7, 0.7, 0.5), 0.05, true)
		b.set_col(dunkel)
		b.lathe(Vector3(0, 2.9, -1.7), [Vector2(0.32, 0), Vector2(0.3, 0.9), Vector2(0.72, 1.6), Vector2(0.62, 1.85), Vector2(0.4, 1.85)], 16)
		b.set_col(gold, LK)
		b.lathe(Vector3(0, 2.9, -3.3), [Vector2(0.4, 0), Vector2(0.42, 0.5), Vector2(0.25, 0.8), Vector2(0, 0.9)], 14)
		b.set_col(rot)
		b.lathe(Vector3(0, 2.9, -4.8), [Vector2(0.45, 0), Vector2(0.45, 0.6), Vector2(0.28, 0.85), Vector2(0, 0.95)], 14)
		for k in 7:      # Kuhfänger
			var x := -0.9 + k * 0.3
			b.set_col(rot)
			b.tube(Vector3(x, 1.0, -0.4), Vector3(x * 0.55, 0.15, 0.95 - absf(x) * 0.5), 0.06, 0.06, 5)
		b.box(Vector3(0, 1.0, -0.35), Vector3(2.1, 0.2, 0.2), 0.0, true)
		b.set_col(rot)
		b.box(Vector3(0, 2.3, -7.2), Vector3(2.4, 2.6, 2.4), 0.1)
		b.set_col(gold)
		b.box(Vector3(0, 3.75, -7.2), Vector3(2.9, 0.2, 3.0), 0.08, true)
		b.set_col(Color("ffdf9a"), N, 1.0)
		for sg: float in [-1.0, 1.0]:
			b.box(Vector3(sg * 1.19, 2.8, -7.2), Vector3(0.06, 0.9, 1.3))
		for sg: float in [-0.98, 0.98]:
			for z: float in [-1.6, -2.6]:
				rad.call(sg, z, 0.42, dunkel)
			for z: float in [-4.0, -5.7, -7.3]:
				rad.call(sg, z, 0.78, rot)
			b.set_col(Color("d8d4e0"), LK)
			b.box(Vector3(sg * 1.12, 0.85, -5.0), Vector3(0.08, 0.14, 4.4), 0.0, true)
		# Tender
		b.set_col(Color("2f7f8a"))
		b.box(Vector3(0, 1.6, -10.4), Vector3(2.2, 1.6, 3.4), 0.08)
		b.set_col(Color("3a3040"))
		for k in 14:
			b.ball(Vector3(-0.8 + (k % 5) * 0.4, 2.45 + (k % 3) * 0.1, -11.6 + (k / 5) * 1.1), Vector3(0.36, 0.28, 0.4), 6, 5)
		# Wagen: Personen, Personen, Güter (Kristalle), Bremser
		for k in 5:
			var zc := -16.4 - k * 8.4
			b.set_col(dunkel)
			b.box(Vector3(0, 0.9, zc), Vector3(2.1, 0.3, 7.4), 0.0, true)
			b.box(Vector3(0, 0.9, zc + 4.1), Vector3(0.2, 0.16, 1.4), 0.0, true)
			for sg: float in [-0.98, 0.98]:
				for z: float in [-2.6, -1.6, 1.6, 2.6]:
					rad.call(sg, zc + z, 0.42, dunkel)
			if k == 2 or k == 3:
				b.set_col(Color("a8683c"))
				for sg: float in [-1.0, 1.0]:
					b.box(Vector3(sg * 1.15, 1.6, zc), Vector3(0.14, 1.1, 7.2), 0.02, true)
					b.box(Vector3(0, 1.6, zc + sg * 3.6), Vector3(2.4, 1.1, 0.14), 0.02, true)
				for q in 26:
					b.set_col([Color("ffc23a"), Color("b06be0"), Color("35d6d0")][(q + k) % 3], N, 0.9)
					var p := Vector3(-0.8 + (q % 5) * 0.4, 1.7 + (q % 2) * 0.25, zc - 3.1 + (q / 5) * 1.25)
					b.lathe(p, [Vector2(0.28, 0), Vector2(0.34, 0.35), Vector2(0, 0.95)], 6)
			else:
				b.set_col([Color("e0953a"), rot, rot, rot, Color("c23a3f")][k])
				b.box(Vector3(0, 2.2, zc), Vector3(2.4, 2.4, 7.2), 0.1)
				b.set_col(Color("fff1d8"))
				b.box(Vector3(0, 1.75, zc), Vector3(2.46, 0.14, 7.24), 0.0, true)
				b.box(Vector3(0, 3.5, zc), Vector3(2.8, 0.22, 7.8), 0.1, true)
				b.set_col(dunkel)
				b.box(Vector3(0, 3.7, zc), Vector3(1.3, 0.24, 7.2), 0.08, true)
				b.set_col(Color("ffdf9a"), N, 1.0)
				for sg: float in [-1.0, 1.0]:
					for q in 6:
						b.box(Vector3(sg * 1.21, 2.6, zc - 2.75 + q * 1.1), Vector3(0.05, 0.8, 0.7))
	)


static func rauch() -> ArrayMesh:
	return _tier("rauch", func(b: StilMesh) -> void:
		b.set_col(Color("fff6ee"))
		b.ball(Vector3.ZERO, Vector3(0.75, 0.65, 0.75), 10, 7)
		b.ball(Vector3(0.5, 0.2, 0.2), Vector3(0.5, 0.45, 0.5), 8, 6)
		b.ball(Vector3(-0.4, 0.25, -0.3), Vector3(0.5, 0.45, 0.5), 8, 6)
	)


# ---------- Mine ----------
static func kristall(v: int) -> ArrayMesh:
	return _hol("kristall%d" % v, func(b: StilMesh) -> void:
		var r := _rng(700 + v)
		var f: Color = [Color("b45cff"), Color("2fd8e0"), Color("ff5fa8"), Color("ffb52e")][v]
		for k in 9:
			var a := k * 2.4
			var neig := 0.0 if k == 0 else r.randf_range(0.25, 0.95)
			var d := Vector3(cos(a) * sin(neig), cos(neig), sin(a) * sin(neig))
			var h := (2.6 if k == 0 else r.randf_range(0.9, 2.0))
			var rad := h * r.randf_range(0.13, 0.19)
			var o := Vector3(cos(a), 0, sin(a)) * (0.0 if k == 0 else 0.35) - d * 0.3
			var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
			var y := d.cross(x)
			for q in 6:
				var e0 := x * cos(q * TAU / 6) + y * sin(q * TAU / 6)
				var e1 := x * cos((q + 1) * TAU / 6) + y * sin((q + 1) * TAU / 6)
				var nn := (e0 + e1).normalized()
				b.set_col(f.lightened([0.0, 0.35, 0.12, 0.5, 0.05, 0.25][q]), N, [0.8, 1.5, 1.0, 1.8, 0.7, 1.3][q])
				b.quad(o + e0 * rad, o + e1 * rad, o + d * h * 0.75 + e1 * rad, o + d * h * 0.75 + e0 * rad, nn)
				b.set_col(f.lightened(0.55), N, 1.9)
				b.tri(o + d * h * 0.75 + e0 * rad, o + d * h * 0.75 + e1 * rad, o + d * h, nn, nn, d)
	)


## Stollenrahmen aus Balken: innere halbe Breite 10.95, Höhe 7.6; mit Laterne
static func stollenrahmen(portal: bool) -> ArrayMesh:
	return _hol("stollen%s" % portal, func(b: StilMesh) -> void:
		var ho := Color("a8683c") if not portal else Color("b87a48")
		var g := 1.0 if not portal else 1.35
		var X := 11.35 if not portal else 12.6
		var H := 7.3 if not portal else 9.4
		for sg: float in [-1.0, 1.0]:
			b.set_col(ho)
			b.box(Vector3(sg * X, H * 0.5 - 0.6, 0), Vector3(0.62 * g, H + 1.2, 0.62 * g), 0.08)
			b.set_col(ho.lightened(0.08))
			b.tube(Vector3(sg * X, H - 2.6, 0), Vector3(sg * (X - 2.7), H, 0), 0.24 * g, 0.24 * g, 7)
			b.set_col(Color("4a3a48"))
			for y: float in [0.8, H - 0.9]:
				b.box(Vector3(sg * X, y, 0), Vector3(0.7 * g, 0.22, 0.7 * g), 0.02, true)
			b.set_col(Color("4a3a48"))
			b.tube(Vector3(sg * (X - 2.4), H - 0.2, 0), Vector3(sg * (X - 2.4), H - 0.9, 0), 0.04, 0.04, 4)
			b.set_col(Color("ffc86a"), N, 3.4)
			b.ball(Vector3(sg * (X - 2.4), H - 1.15, 0), Vector3(0.24, 0.3, 0.24), 9, 7)
			b.set_col(Color("4a3a48"))
			b.lathe(Vector3(sg * (X - 2.4), H - 0.92, 0), [Vector2(0.32, 0), Vector2(0.08, 0.2)], 9)
		b.set_col(ho)
		b.box(Vector3(0, H + 0.25, 0), Vector3(X * 2.0 + 1.6, 0.7 * g, 0.66 * g), 0.08, true)
		if portal:
			b.box(Vector3(0, H + 1.35, 0.1), Vector3(X * 2.0 + 0.4, 0.5, 0.6), 0.08, true)
			b.set_col(Color("3c2a30"))
			b.box(Vector3(0, H + 1.7, -0.6), Vector3(17.4, 2.3, 0.3), 0.1, true)
			b.set_col(Color("ffc23a"), N, 1.7)
			StilHaus.schrift(b, "KRISTALLMINE", Vector3(0, H + 1.7, -0.82), 1.7)
			for k in 18:
				for y: float in [0.45, 2.95]:
					b.set_col(Color("fff0c0"), N, 3.0)
					b.ball(Vector3(-8.5 + k, H + y, -0.8), Vector3.ONE * 0.13, 6, 4)
	)


static func gleis() -> ArrayMesh:
	return _hol("minengleis", func(b: StilMesh) -> void:
		b.set_col(Color("8a7a8a"), LK)
		for sg: float in [-0.55, 0.55]:
			b.box(Vector3(sg, 0.14, 0), Vector3(0.09, 0.12, 2.52), 0.0, true)
		b.set_col(Color("8a5a3a"))
		for k in 3:
			b.box(Vector3(0, 0.05, -0.85 + k * 0.85), Vector3(1.6, 0.12, 0.28), 0.0, true)
	)


# ---------- Saurier ----------
## Brustkorb über der Straße: Rippenpaar mit Wirbel (0), Schädel (1), Schwanzwirbel (2), Kralle/Arm (3)
static func saurier(v: int) -> ArrayMesh:
	return _hol("saurier%d" % v, func(b: StilMesh) -> void:
		var kn := Color("ffe6b4")
		var kn2 := Color("e6c79a")
		match v:
			0:
				b.set_col(kn)
				b.ball(Vector3(0, 11.6, 0), Vector3(1.15, 0.95, 1.5), 12, 8)
				b.box(Vector3(0, 13.0, -0.2), Vector3(0.4, 2.2, 0.9), 0.15, true)
				for sg: float in [-1.0, 1.0]:
					b.box(Vector3(sg * 1.4, 11.8, 0), Vector3(1.2, 0.35, 0.7), 0.12, true)
					var n := 16
					for k in n:
						var t0 := float(k) / n
						var t1 := float(k + 1) / n
						var f := func(t: float) -> Vector3:
							var a := lerpf(1.48, -0.42, t)
							return Vector3(sg * cos(a) * 12.9, 4.0 + sin(a) * 7.7, sin(t * PI) * 1.0)
						b.set_col(kn.lerp(kn2, t0 * 0.7))
						var r0 := lerpf(0.62, 0.3, t0)
						var r1 := lerpf(0.62, 0.3, t1)
						b.tube(f.call(t0), f.call(t1), r0, r1, 10, false)
						b.ball(f.call(t1), Vector3.ONE * r1, 9, 5)
			1:
				# Schädel mit offenem Maul, schaut nach -z; Unterkiefer im Sand
				b.set_col(kn)
				b.ball(Vector3(0, 4.6, 2.2), Vector3(2.7, 2.3, 2.6), 18, 12)
				b.ball(Vector3(0, 4.0, -1.6), Vector3(1.9, 1.4, 3.6), 18, 12)
				b.ball(Vector3(0, 4.7, -3.4), Vector3(1.3, 0.9, 1.6), 14, 9)
				b.set_col(kn2)
				b.ball(Vector3(0, 0.7, -1.0), Vector3(1.8, 0.65, 4.0), 16, 8)
				for sg: float in [-1.0, 1.0]:
					b.set_col(kn2)
					b.tube(Vector3(sg * 1.7, 3.4, 2.6), Vector3(sg * 1.5, 0.7, 1.8), 0.6, 0.5, 9)
					b.set_col(Color("4a2838"))
					b.ball(Vector3(sg * 1.95, 5.1, 0.9), Vector3(0.75, 0.95, 0.95), 12, 8)
					b.ball(Vector3(sg * 0.75, 5.0, -4.5), Vector3(0.35, 0.32, 0.5), 8, 6)
					b.set_col(kn)
					b.tube(Vector3(sg * 1.5, 6.3, 0.6), Vector3(sg * 2.5, 8.6, 1.6), 0.6, 0.05, 9)
					for k in 8:
						var z := -4.6 + k * 0.75
						var x := sg * (1.75 * sqrt(maxf(0.05, 1.0 - pow((z + 1.6) / 3.8, 2.0))))
						b.set_col(Color("fffaf0"))
						b.tube(Vector3(x, 3.2, z), Vector3(x * 0.96, 1.95 - 0.35 * (k % 2), z), 0.27, 0.0, 7)
						b.tube(Vector3(x * 0.92, 1.0, z + 0.3), Vector3(x * 0.9, 2.0, z + 0.3), 0.23, 0.0, 7)
			2:
				b.set_col(kn)
				b.ball(Vector3(0, 0.3, 0), Vector3(0.75, 0.7, 1.0), 10, 7)
				b.box(Vector3(0, 1.2, 0), Vector3(0.28, 1.4, 0.6), 0.1)
				for sg: float in [-1.0, 1.0]:
					b.box(Vector3(sg * 0.9, 0.35, 0), Vector3(1.0, 0.25, 0.5), 0.08, true)
			3:
				b.set_col(kn)
				b.tube(Vector3(0, -0.3, 0), Vector3(0.4, 3.6, 0.6), 0.5, 0.36, 10)
				b.ball(Vector3(0.4, 3.7, 0.6), Vector3(0.6, 0.55, 0.6), 10, 7)
				b.tube(Vector3(0.4, 3.7, 0.6), Vector3(0.6, 5.8, -1.0), 0.32, 0.26, 9)
				for k in 3:
					var e := Vector3(0.6 + (k - 1) * 0.6, 6.6, -1.9)
					b.tube(Vector3(0.6, 5.8, -1.0), e, 0.2, 0.17, 7)
					b.tube(e, e + Vector3((k - 1) * 0.25, -0.3, -0.9), 0.17, 0.0, 7)
	)


# ---------- Tiere ----------
static func geier(sitzt: bool) -> ArrayMesh:
	return _tier("geier%s" % sitzt, func(b: StilMesh) -> void:
		var fed := Color("4a3440")
		if sitzt:
			b.set_col(fed)
			b.ball(Vector3(0, 0.62, 0), Vector3(0.36, 0.52, 0.34), 12, 9)
			for sg: float in [-1.0, 1.0]:
				b.set_col(fed.darkened(0.15))
				b.ball(Vector3(-0.08, 0.6, sg * 0.28), Vector3(0.3, 0.55, 0.13), 10, 8)
				b.set_col(Color("ffa62b"))
				b.tube(Vector3(0.05, 0.2, sg * 0.12), Vector3(0.08, 0.0, sg * 0.13), 0.045, 0.045, 5)
			b.set_col(Color("fff1e0"))
			b.ball(Vector3(0.16, 1.05, 0), Vector3(0.27, 0.17, 0.27), 12, 6)
			var i0 := b.v.size()
			b.set_col(Color("f08a7a"))
			b.tube(Vector3(0.18, 1.05, 0), Vector3(0.42, 1.38, 0), 0.09, 0.075, 7)
			b.ball(Vector3(0.48, 1.42, 0), Vector3(0.17, 0.14, 0.13), 10, 7)
			b.set_col(Color("ffc23a"))
			b.tube(Vector3(0.6, 1.4, 0), Vector3(0.82, 1.28, 0), 0.075, 0.01, 7)
			b.set_col(Color("22202e"))
			for sg: float in [-1.0, 1.0]:
				b.ball(Vector3(0.53, 1.47, sg * 0.1), Vector3(0.035, 0.035, 0.03), 5, 4)
			_gelenk(b, i0, Vector2(0, 0.3))
			return
		b.set_col(fed)
		b.ball(Vector3.ZERO, Vector3(0.75, 0.24, 0.27), 12, 8)
		b.set_col(Color("fff1e0"))
		b.ball(Vector3(0.6, 0.06, 0), Vector3(0.2, 0.19, 0.21), 10, 7)
		b.set_col(Color("f08a7a"))
		b.ball(Vector3(0.88, 0.04, 0), Vector3(0.18, 0.12, 0.11), 8, 6)
		b.set_col(Color("ffc23a"))
		b.tube(Vector3(1.0, 0.03, 0), Vector3(1.22, -0.06, 0), 0.06, 0.0, 6)
		b.set_col(fed.darkened(0.1))
		b.quad(Vector3(-0.6, 0.02, -0.14), Vector3(-0.6, 0.02, 0.14), Vector3(-1.25, 0.02, 0.36), Vector3(-1.25, 0.02, -0.36), Vector3.UP)
		for sg: float in [-1.0, 1.0]:
			var pt := [[0.1, 0.36, 0.0], [0.2, 0.42, 0.8], [0.12, 0.42, 1.6]]
			for q in 2:
				var a: Array = pt[q]
				var c: Array = pt[q + 1]
				b.set_col(fed.lightened(0.05 * q))
				b.quad(Vector3(a[0] + a[1], 0.04, sg * a[2]), Vector3(c[0] + c[1], 0.04, sg * c[2]), Vector3(c[0] - c[1], 0.04, sg * c[2]), Vector3(a[0] - a[1], 0.04, sg * a[2]), Vector3.UP)
			for k in 5:       # gespreizte Handschwingen
				var a := lerpf(0.55, -0.75, k / 4.0)
				var p := Vector3(0.42 - k * 0.19, 0.04, sg * 1.55)
				var d := Vector3(sin(a), 0.06, sg * cos(a))
				var s := Vector3(cos(a), 0, -sg * sin(a)) * 0.1
				b.set_col(Color("2c2030"))
				b.quad(p - s, p + s, p + d * 0.95 + s * 0.45, p + d * 0.95 - s * 0.45, Vector3.UP)
	)


static func fledermaus() -> ArrayMesh:
	return _tier("fledermaus", func(b: StilMesh) -> void:
		b.set_col(Color("5a3f78"))
		b.ball(Vector3.ZERO, Vector3(0.2, 0.13, 0.12), 8, 6)
		b.ball(Vector3(0.2, 0.05, 0), Vector3(0.11, 0.11, 0.11), 8, 6)
		for sg: float in [-1.0, 1.0]:
			b.tube(Vector3(0.2, 0.12, sg * 0.06), Vector3(0.2, 0.28, sg * 0.1), 0.045, 0.0, 5)
			b.set_col(Color("ffd45a"), N, 2.0)
			b.ball(Vector3(0.29, 0.08, sg * 0.05), Vector3.ONE * 0.025, 5, 4)
			b.set_col(Color("5a3f78"))
			for q in 3:
				var z0 := q * 0.24
				var z1 := (q + 1) * 0.24
				b.quad(Vector3(0.14 - z0 * 0.1, 0, sg * z0), Vector3(0.14 - z1 * 0.1, 0, sg * z1), Vector3(-0.2 + z1 * 0.2, 0, sg * z1), Vector3(-0.24 + z0 * 0.2, 0, sg * (z0 + 0.06)), Vector3.UP)
	)


## 0 Halsbandleguan (grün-türkis), 1 Dornteufel (orange), 2 Gila-Echse (schwarz-rosa)
static func echse(v: int) -> ArrayMesh:
	return _tier("echse%d" % v, func(b: StilMesh) -> void:
		var f: Color = [Color("35b89a"), Color("f0953a"), Color("ff7a6a")][v]
		var f2: Color = [Color("ffd45a"), Color("a8483a"), Color("3a2a3a")][v]
		b.set_col(f)
		b.ball(Vector3(0, 0.2, 0), Vector3(0.42, 0.14, 0.2), 14, 8)
		b.ball(Vector3(0.5, 0.26, 0), Vector3(0.21, 0.12, 0.15), 10, 7)
		for k in 7:
			var t := k / 7.0
			b.set_col(f if k % 2 == 0 else f2)
			b.tube(Vector3(-0.34 - t * 0.85, 0.17 - t * 0.1, 0), Vector3(-0.34 - (t + 0.15) * 0.85, 0.16 - (t + 0.15) * 0.1, 0), 0.12 * (1.0 - t), 0.12 * (0.86 - t) + 0.005, 8, false)
		b.set_col(f2)
		for k in 5:
			b.ball(Vector3(0.28 - k * 0.15, 0.31 - absf(k - 2.0) * 0.012, 0), Vector3(0.045, 0.035 if v != 1 else 0.11, 0.13 if v != 1 else 0.04), 7, 5)
		b.tube(Vector3(0.34, 0.24, 0), Vector3(0.37, 0.24, 0), 0.15, 0.15, 10, false)
		for sg: float in [-1.0, 1.0]:
			b.set_col(Color("fffaf0"))
			b.ball(Vector3(0.56, 0.33, sg * 0.1), Vector3.ONE * 0.05, 7, 5)
			b.set_col(Color("22202e"))
			b.ball(Vector3(0.59, 0.34, sg * 0.13), Vector3.ONE * 0.028, 6, 4)
			for x: float in [0.27, -0.24]:
				var i0 := b.v.size()
				b.set_col(f.darkened(0.1))
				b.tube(Vector3(x, 0.17, sg * 0.15), Vector3(x + 0.08, 0.17, sg * 0.34), 0.05, 0.045, 6)
				b.tube(Vector3(x + 0.08, 0.17, sg * 0.34), Vector3(x + 0.14, 0.01, sg * 0.4), 0.04, 0.035, 6)
				b.ball(Vector3(x + 0.18, 0.015, sg * 0.41), Vector3(0.08, 0.02, 0.06), 6, 4)
				_gelenk(b, i0, Vector2(0.0 if (x > 0.0) == (sg > 0.0) else 0.5, 1))
	)


static func pferd() -> ArrayMesh:
	return _tier("pferd", func(b: StilMesh) -> void:
		b.set_col(Color("c98a5a"), W)      # Fellfarbe je Tier
		b.ball(Vector3(0.0, 1.35, 0), Vector3(0.85, 0.42, 0.36), 16, 11)
		b.ball(Vector3(-0.55, 1.42, 0), Vector3(0.45, 0.42, 0.37), 12, 9)
		b.ball(Vector3(0.6, 1.38, 0), Vector3(0.38, 0.44, 0.33), 12, 9)
		var i0 := b.v.size()
		b.tube(Vector3(0.68, 1.5, 0), Vector3(1.2, 2.2, 0), 0.29, 0.17, 10)
		b.ball(Vector3(1.24, 2.24, 0), Vector3(0.24, 0.2, 0.16), 10, 8)
		b.tube(Vector3(1.28, 2.25, 0), Vector3(1.68, 1.96, 0), 0.165, 0.11, 9)
		b.ball(Vector3(1.69, 1.95, 0), Vector3(0.13, 0.12, 0.115), 9, 7)
		for sg: float in [-1.0, 1.0]:
			b.tube(Vector3(1.14, 2.36, sg * 0.09), Vector3(1.17, 2.6, sg * 0.11), 0.06, 0.0, 6)
		b.set_col(Color("fff4e2"))
		b.ball(Vector3(1.42, 2.22, 0), Vector3(0.2, 0.06, 0.06), 8, 5)
		b.set_col(Color("22202e"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(1.32, 2.26, sg * 0.135), Vector3(0.045, 0.05, 0.03), 6, 5)
		b.set_col(Color("3a2430"))
		for k in 9:         # Mähne
			var t := k / 8.0
			b.ball(Vector3(lerpf(0.58, 1.18, t) - 0.1, lerpf(1.82, 2.48, t), 0), Vector3(0.17, 0.17, 0.07), 7, 5)
		_gelenk(b, i0, Vector2(0, 0.3))
		i0 = b.v.size()
		for k in 5:
			var t := k / 5.0
			b.ball(Vector3(-1.0 - sin(t * 2.2) * 0.38, 1.55 - t * 0.85, 0), Vector3(0.14, 0.2, 0.12) * (1.1 - t * 0.35), 7, 6)
		_gelenk(b, i0, Vector2(2, 0))
		for q: Array in [[0.55, 0.19, 0.0], [0.62, -0.19, 0.16], [-0.6, 0.2, 0.5], [-0.66, -0.2, 0.66]]:
			i0 = b.v.size()
			b.set_col(Color("c98a5a"), W)
			b.tube(Vector3(q[0], 1.3, q[1]), Vector3(q[0] + 0.02, 0.68, q[1]), 0.17, 0.085, 8)
			b.ball(Vector3(q[0] + 0.02, 0.67, q[1]), Vector3.ONE * 0.09, 7, 5)
			b.tube(Vector3(q[0] + 0.02, 0.68, q[1]), Vector3(q[0], 0.14, q[1]), 0.075, 0.06, 7)
			b.set_col(Color("3a2430"))
			b.tube(Vector3(q[0], 0.15, q[1]), Vector3(q[0] + 0.02, 0.0, q[1]), 0.075, 0.105, 8)
			_gelenk(b, i0, Vector2(q[2], 1))
	)


static func praeriehund() -> ArrayMesh:
	return _tier("phund", func(b: StilMesh) -> void:
		b.set_col(Color("d9a066"))
		b.ball(Vector3(0, 0.38, 0), Vector3(0.2, 0.38, 0.19), 10, 8)
		b.ball(Vector3(0.03, 0.8, 0), Vector3(0.17, 0.17, 0.15), 10, 7)
		b.set_col(Color("fff0d2"))
		b.ball(Vector3(0.08, 0.36, 0), Vector3(0.15, 0.28, 0.14), 9, 7)
		b.ball(Vector3(0.15, 0.76, 0), Vector3(0.09, 0.07, 0.08), 7, 5)
		b.set_col(Color("22202e"))
		b.ball(Vector3(0.235, 0.78, 0), Vector3.ONE * 0.025, 5, 4)
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.14, 0.85, sg * 0.09), Vector3.ONE * 0.032, 6, 4)
			b.set_col(Color("b97a48"))
			b.ball(Vector3(-0.03, 0.94, sg * 0.1), Vector3(0.04, 0.05, 0.05), 6, 4)
			b.tube(Vector3(0.1, 0.52, sg * 0.14), Vector3(0.24, 0.44, sg * 0.05), 0.045, 0.035, 5)
			b.set_col(Color("22202e"))
	)


static func rennkuckuck() -> ArrayMesh:
	return _tier("kuckuck", func(b: StilMesh) -> void:
		b.set_col(Color("5a6fa8"))
		b.ball(Vector3(0, 0.72, 0), Vector3(0.36, 0.2, 0.19), 12, 8)
		b.set_col(Color("3f4a7a"))
		b.quad(Vector3(-0.25, 0.76, -0.08), Vector3(-0.25, 0.76, 0.08), Vector3(-0.95, 1.12, 0.12), Vector3(-0.95, 1.12, -0.12), Vector3(0.4, 1, 0).normalized())
		b.set_col(Color("fff0d2"))
		b.ball(Vector3(0.12, 0.65, 0), Vector3(0.25, 0.14, 0.15), 10, 7)
		var i0 := b.v.size()
		b.set_col(Color("5a6fa8"))
		b.tube(Vector3(0.24, 0.78, 0), Vector3(0.44, 1.14, 0), 0.1, 0.065, 8)
		b.ball(Vector3(0.48, 1.18, 0), Vector3(0.13, 0.1, 0.1), 9, 7)
		b.set_col(Color("ff6a3a"))
		for k in 3:
			b.tube(Vector3(0.44 - k * 0.05, 1.25, 0), Vector3(0.3 - k * 0.1, 1.46 - k * 0.04, 0), 0.035, 0.0, 5)
		b.set_col(Color("ffc23a"))
		b.tube(Vector3(0.58, 1.17, 0), Vector3(0.86, 1.14, 0), 0.04, 0.0, 6)
		b.set_col(Color("22202e"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.52, 1.2, sg * 0.085), Vector3.ONE * 0.026, 5, 4)
		_gelenk(b, i0, Vector2(0, 0.3))
		for sg: float in [-1.0, 1.0]:
			i0 = b.v.size()
			b.set_col(Color("ff9a3a"))
			b.tube(Vector3(0, 0.58, sg * 0.09), Vector3(-0.05, 0.3, sg * 0.09), 0.035, 0.025, 5)
			b.tube(Vector3(-0.05, 0.3, sg * 0.09), Vector3(0.02, 0.02, sg * 0.09), 0.025, 0.02, 5)
			b.box(Vector3(0.08, 0.02, sg * 0.09), Vector3(0.2, 0.03, 0.09))
			_gelenk(b, i0, Vector2(0.0 if sg > 0.0 else 0.5, 1))
	)


static func schlange() -> ArrayMesh:
	return _tier("schlange", func(b: StilMesh) -> void:
		var p := Vector3.INF
		for k in 44:
			var t := k / 43.0
			var a := t * TAU * 2.6
			var rr := lerpf(0.62, 0.2, t)
			var q := Vector3(cos(a) * rr, 0.09 + t * 0.2, sin(a) * rr)
			if p != Vector3.INF:
				b.set_col(Color("e0a23a") if (k / 3) % 2 == 0 else Color("8a4a34"))
				b.tube(p, q, 0.1, 0.1, 7, false)
			p = q
		var i0 := b.v.size()
		for k in 6:
			var t0 := k / 6.0
			var t1 := (k + 1) / 6.0
			var f := func(t: float) -> Vector3: return p.lerp(Vector3(0.12 + sin(t * 3.0) * 0.12, 0.3 + t * 0.7, 0), t)
			b.set_col(Color("e0a23a") if k % 2 == 0 else Color("8a4a34"))
			b.tube(f.call(t0), f.call(t1), 0.1, 0.09, 7, false)
		var h := Vector3(0.18, 1.02, 0)
		b.set_col(Color("e0a23a"))
		b.ball(h, Vector3(0.17, 0.08, 0.13), 9, 6)
		b.set_col(Color("ff3f5a"))
		b.tube(h + Vector3(0.15, 0, 0), h + Vector3(0.34, -0.03, 0.03), 0.012, 0.006, 4)
		b.tube(h + Vector3(0.15, 0, 0), h + Vector3(0.34, -0.03, -0.03), 0.012, 0.006, 4)
		b.set_col(Color("22202e"))
		for sg: float in [-1.0, 1.0]:
			b.ball(h + Vector3(0.07, 0.05, sg * 0.09), Vector3.ONE * 0.028, 5, 4)
		_gelenk(b, i0, Vector2(0, 0.3))
		i0 = b.v.size()
		b.set_col(Color("fff0d2"))
		for k in 4:
			b.ball(Vector3(0.66, 0.12 + k * 0.09, 0), Vector3(0.07 - k * 0.01, 0.055, 0.07 - k * 0.01), 6, 4)
		_gelenk(b, i0, Vector2(0, 1))
	)


static func steppenroller() -> ArrayMesh:
	return _tier("roller", func(b: StilMesh) -> void:
		var r := _rng(77)
		for k in 34:
			var ax := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized()
			var x := ax.cross(Vector3.UP).normalized()
			var y := ax.cross(x)
			var rr := r.randf_range(0.35, 0.62)
			var a0 := r.randf() * TAU
			b.set_col(Color("c99a58").lerp(Color("8f6238"), r.randf()))
			for q in 5:
				var u0 := a0 + q * 0.5
				var u1 := a0 + (q + 1) * 0.5
				b.tube((x * cos(u0) + y * sin(u0)) * rr, (x * cos(u1) + y * sin(u1)) * rr, 0.022, 0.02, 3, false)
	)


# ---------- Kanone ----------
## Riesige Zirkuskanone, durch die man fährt: Achse = +y, Mitte 0, Länge 15, innen 8.6
static func kanone() -> ArrayMesh:
	return _hol("kanone", func(b: StilMesh) -> void:
		var seg := 44
		var holz := Color("c4452f")
		b.set_col(holz)
		b.lathe(Vector3.ZERO, [Vector2(10.4, -7.5), Vector2(10.6, -5.0), Vector2(10.1, 0.0), Vector2(9.5, 5.6), Vector2(10.4, 7.0), Vector2(10.5, 7.6), Vector2(8.7, 7.6)], seg)
		b.set_col(Color("5a2f3a"))
		b.lathe(Vector3.ZERO, [Vector2(8.7, 7.6), Vector2(8.7, -7.5), Vector2(10.4, -7.5)], seg)
		for q: Array in [[-6.9, 10.75], [-3.4, 10.65], [1.4, 10.2], [5.4, 9.85], [7.2, 10.75]]:
			b.set_col(Color("ffc23a"), LK)
			b.lathe(Vector3(0, q[0], 0), [Vector2(q[1] - 0.6, -0.5), Vector2(q[1], -0.42), Vector2(q[1] + 0.12, 0), Vector2(q[1], 0.42), Vector2(q[1] - 0.6, 0.5)], seg)
			for k in 22:
				var a := k * TAU / 22
				b.set_col(Color("fff0c0"), N, 2.6)
				b.ball(Vector3(cos(a) * (q[1] + 0.15), q[0], sin(a) * (q[1] + 0.15)), Vector3.ONE * 0.2, 7, 5)
		for k in 10:      # Sterne auf dem Rohr
			var a := k * TAU / 10 + 0.3
			b.m = Transform3D(Basis(Vector3(-sin(a), 0, cos(a)), Vector3.UP, Vector3(-cos(a), 0, -sin(a))), Vector3(cos(a) * 10.52, -1.2, sin(a) * 10.52))
			b.set_col(Color("fff1d8"))
			for q in 5:
				var e0 := PI * 0.5 + q * TAU / 5
				for sg: float in [-1.0, 1.0]:
					b.tri(Vector3.ZERO, Vector3(cos(e0) * 1.25, sin(e0) * 1.25, 0), Vector3(cos(e0 + sg * TAU / 10) * 0.5, sin(e0 + sg * TAU / 10) * 0.5, 0), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1))
		b.m = Transform3D.IDENTITY
		for k in 40:     # glühende Mündung
			var a0 := k * TAU / 40
			var a1 := (k + 1) * TAU / 40
			b.set_col(Color("ff7a1f"), N, 3.2)
			b.tube(Vector3(cos(a0) * 8.75, 7.65, sin(a0) * 8.75), Vector3(cos(a1) * 8.75, 7.65, sin(a1) * 8.75), 0.24, 0.24, 6, false)
	)
