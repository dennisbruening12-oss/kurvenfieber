extends StilKulisse
## Altstadt: Fachwerkstadt mit Marktplatz und Münster, Stadttor mit Burgviertel, Schirmgasse, Kanal und Burgberg.
## Bauteile stehen in altstadt_teile.gd.

const B := preload("res://scripts/stil/altstadt_teile.gd")

const TRAM_S := 171.0
const TOR_A := 293.0          # Durchfahrt unter dem Burgviertel
const TOR_B := 388.0
const TUERME := [[577.0, 0], [1122.0, 1]]     # Tortürme über der Straße
const KANAL_A := 852.0
const KANAL_B := 998.0
const KANAL_I := 16.0         # Kanalwände, Abstand zur Mittellinie
const KANAL_O := 31.0
const WEHR := 929.0           # hier fällt das Wasser eine Stufe
const WASSER_U := -0.42
const WASSER_O := 0.42
const PLATZ := Rect2(0.0, 10.2, 92.0, 54.0)
const BURG := Vector2(318, -52)
const BURG_H := 36.0


static func stil() -> Dictionary:
	return {
		"pal": {
			"wand": ["fff0d0", "ffd98f", "f7b48e", "f2a08c", "cfe0b4", "bcdce6", "f6cfc4", "ffe7b8", "e9c9a0", "fff8ea"],
			"akzent": ["2f8f86", "d9483b", "f5b02e", "3565ad", "4f9a52", "b8487a", "ec7a35", "fff3dd"],
			"holz": "7a4526", "stein": "e6cba6",
		},
		"geh": 2.9,
		"strasse": {"belag": Color("8d8078"), "belag2": Color("9d9087"), "linie": Color("fff3dc")},
		"boden": {"pflaster_a": Color("e8cfae"), "pflaster_b": Color("cfa98a")},
		"gelaende": {"gras_a": Color("6fae3a"), "gras_b": Color("a8cf55"), "platz_a": Color("d9bd9a"), "platz_b": Color("c9a582"), "fels_a": Color("e0c09a"), "fels_b": Color("b98f72")},
		"wasser": {"flach": Color("86dcc6"), "mittel": Color("2fa79f"), "tief": Color("1f6f80")},
		"himmel": {"tag": {"oben": Color("2a74d6"), "mitte": Color("74c1f3"), "rand": Color("fff0d4"), "wolke": Color("fffaf0"), "wolke_s": Color("c3cfe8"), "dunst": Color("f5e6d6")},
			"abend": {"oben": Color("4668bd"), "mitte": Color("f0a088"), "rand": Color("ffe09c"), "wolke": Color("ffe2b8"), "wolke_s": Color("c98a92"), "dunst": Color("ffd2a0")}},
		"sonne": {"rotation_degrees": Vector3(-39, -146, 0), "light_color": Color("ffe6bd"), "light_energy": 1.9},
		"sockel": Color("dcb58f"), "felswand": Color("d9b48c"), "hof": Color("fff0d8"), "tribuene": Color("b9794c"),
		# niedrige Kaimauer, damit man auf den Kanal schaut (nur die Optik, die Wand bleibt)
		"profil": {"mauer": [Vector2(0.0, -0.3), Vector2(0.0, 0.42), Vector2(-0.05, 0.42), Vector2(-0.05, 0.6), Vector2(0.0, 0.66), Vector2(0.36, 0.66), Vector2(0.41, 0.6), Vector2(0.41, 0.42), Vector2(0.36, 0.42), Vector2(0.36, -0.3)]},
		"lade": {
			"tipps": ["Die Straßenbahn klingelt nicht. Achte auf die roten Warnlichter an der Tramgasse.", "Zwei wacklige Gerüste stehen am Rand. Wer sie anfährt, versperrt den anderen den Weg.", "Unter dem Burgviertel ist die Fahrbahn eng: innen bleiben und früh herausbeschleunigen.", "Auf der Kaimauer sitzen Katzen. Sie schauen zu, wer am Kanal zu spät bremst."],
			"farbe": ["5a2f22", "ffcb4d"],
		},
	}


static func kante(bt: String, k: int, n: int, u: float) -> Array:
	var oben := k > 1 and k < n - 1
	match bt:
		"gebaeude", "mauer":
			if oben:
				return [Color("fff0d8"), StilMesh.MATT, 0.0]
			return [Color("d8ac86") if int(u / 1.6) % 2 == 0 else Color("cc9c78"), StilMesh.MATT, 0.0]
		"boxenmauer":
			return [Color("d9483b") if int(u / 3.0) % 2 == 0 else Color("fff3dd"), StilMesh.MATT, 0.0]
	return []


## Teil, das sich dreht (Karussell, Mühlrad, Windmühle)
class Dreher extends Node3D:
	var achse := Vector3.UP
	var tempo := 0.5

	func _process(d: float) -> void:
		rotate_object_local(achse, tempo * d)


func _strecke() -> void:
	_boden()
	_marktplatz()
	_tramgasse()
	_burgviertel()
	_tuerme()
	_kanal()
	for side: float in [-1.0, 1.0]:
		zeile(T, side, "gebaeude", _ah, B.N_HAUS, geh)
	if T.pit != null:
		_hinter_box()
	_hinterhaeuser()
	_schirmgasse()
	_leinen()
	_burgberg()
	_laternen(false, 23.0)
	_gehweg()
	_katzen()
	_tauben()
	_himmel()
	race.set_meta("stil_kulisse", self)     # am Leben halten, bis _umbau lief
	_umbau.call_deferred()


# ---------- Helfer ----------
func _ah(v: int) -> Dictionary:
	return B.haus(v)


## _hinter_box der Vorlage setzt Küstenhäuser, hier stehen Altstadthäuser
func _kh(v: int) -> Dictionary:
	return B.haus((v * 3 + 1) % B.N_HAUS)


## Stützpunkt vor s und Anteil bis zum nächsten (ohne Zwischenwerte rasten Bauteile auf 2,5 m ein)
func _teil(s: float) -> Vector2:
	s = fposmod(s, T.L)
	var i := T.idx_at(s)
	if T.SS[i] > s:
		i = maxi(0, i - 1)
	var e := T.SS[i + 1] if i + 1 < T.N else T.L
	return Vector2(i, clampf((s - T.SS[i]) / maxf(0.01, e - T.SS[i]), 0.0, 1.0))


func _pt(s: float, lat: float) -> Vector2:
	var q := _teil(s)
	var i := int(q.x)
	var j := (i + 1) % T.N
	return (T.P[i] + T.normal_at(i) * lat).lerp(T.P[j] + T.normal_at(j) * lat, q.y)


func _h(s: float) -> float:
	var q := _teil(s)
	return lerpf(T.H[int(q.x)], T.H[(int(q.x) + 1) % T.N], q.y)


func _f(s: float) -> Vector2:
	var i := T.idx_at(fposmod(s, T.L))
	return Vector2(cos(T.TA[i]), sin(T.TA[i]))


func _n(s: float) -> Vector2:
	return T.normal_at(T.idx_at(fposmod(s, T.L)))


func _wy(s: float) -> float:
	return WASSER_O if s > WEHR else WASSER_U


func _zw(s: float, a: float, b: float) -> bool:
	return s >= a and s <= b


## Hier steht keine Häuserzeile: Platz, Tramgasse, Tore
func _luecke(s: float, side: float) -> bool:
	if side > 0.0 and (s < 95.0 or s > T.L - 3.0):
		return true
	if absf(s - TRAM_S) < 5.2 or _zw(s, TOR_A - 8.0, TOR_B + 8.0):
		return true
	for t: Array in TUERME:
		if absf(s - t[0]) < 3.6:
			return true
	return false


## Wie die Vorlage, aber mit Lücken für Platz, Gassen und Tore
func zeile(p: Track, side: float, art: String, haus: Callable, anzahl: int, off0: float) -> void:
	var lauf: Array = []
	for i in p.N + 1:
		var ii := i % p.N
		var ok: bool = i < p.N and (p.BL[ii] if side < 0.0 else p.BR[ii]) == art and not p.TUNNEL[ii] and not p.GAP[ii]
		if ok and (Scenery.pit_zone(p, ii, side) or _luecke(p.SS[ii], side)):
			ok = false
		if ok:
			var w := maxf(wand(p, ii, side), p.hw + 1.0)
			var q := p.P[ii] + p.normal_at(ii) * side * (w + off0)
			if D.road_clear(q) > off0 - 0.75:
				if lauf.is_empty() or (q - (lauf[-1][0] as Vector2)).dot(Vector2(cos(p.TA[ii]), sin(p.TA[ii]))) > 0.3:
					lauf.append([q, p.H[ii], ii, p.P[ii] + p.normal_at(ii) * side * (w + 0.3)])
			elif lauf.size() > 3 and (q - (lauf[-1][0] as Vector2)).length() > 25.0:
				_zeile_bauen(lauf, side, haus, anzahl)
				lauf = []
		elif not lauf.is_empty():
			_zeile_bauen(lauf, side, haus, anzahl)
			lauf = []


func _dreher(mesh: Mesh, t: Transform3D, achse: Vector3, tempo: float) -> void:
	var d := Dreher.new()
	d.achse = achse
	d.tempo = tempo
	d.transform = t
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	d.add_child(mi)
	d.add_to_group("dressing")
	race.add_child(d)


## Gehwegplatte zwischen zwei Querabständen, folgt der Strecke
func _platte(s0: float, s1: float, l0: float, l1: float, dy: float, y_fest: float = INF) -> void:
	weg.kind = 0.0
	var s := s0
	while s < s1 - 0.01:
		var e := minf(s + 2.5, s1)
		var y0 := (_h(s) if y_fest == INF else y_fest) + dy
		var y1 := (_h(e) if y_fest == INF else y_fest) + dy
		var a := _pt(s, l0)
		var b := _pt(e, l0)
		var c := _pt(e, l1)
		var d := _pt(s, l1)
		weg.quad(Vector3(a.x, y0, a.y), Vector3(b.x, y1, b.y), Vector3(c.x, y1, c.y), Vector3(d.x, y0, d.y), Vector3.UP)
		s = e


func _sperre(p: Vector2, r: float) -> void:
	D.placed.append([p, r])


# ---------- Gelände ----------
## Kanal ausheben, Platz einebnen, Burgberg aufschütten. Das Geländenetz ist da schon gebaut, darum hier nachträglich.
func _boden() -> void:
	var mi: MeshInstance3D = null
	for c in race.find_children("*", "MeshInstance3D", true, false):
		if c.is_in_group("terrain"):
			mi = c
	if mi == null:
		return
	var arr := (mi.mesh as ArrayMesh).surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var neu := {}
	# Punkte rund um Durchfahrt und Kanal einzeln prüfen (Abstand zur Strecke entscheidet)
	for g: Array in [[TOR_A - 14.0, TOR_B + 14.0, 95.0], [KANAL_A - 4.0, KANAL_B + 4.0, 36.0]]:
		var tor: bool = g[2] > 50.0
		var r := Rect2(_pt(g[0], 0), Vector2.ZERO)
		var s: float = g[0]
		while s < g[1]:
			r = r.expand(_pt(s, 0))
			s += 5.0
		r = r.grow(g[2])
		var x := r.position.x
		while x < r.end.x:
			var z := r.position.y
			while z < r.end.y:
				var k := S._cell(x, z)
				var p := Vector2(S.x0 + (k % S.nx) * Scenery.CELL, S.z0 + (k / S.nx) * Scenery.CELL)
				z += Scenery.CELL
				var i: int = T.nearest(p)[0]
				var lat := T.lateral(p, i)
				var si := T.SS[i]
				if si < g[0] or si > g[1]:
					continue
				if tor:
					var hoch := -0.6 if _zw(si, TOR_A - 3.0, TOR_B + 3.0) and absf(lat) < 40.0 else -0.15
					neu[k] = minf(S.hgt[k], hoch + maxf(0.0, absf(lat) - 45.0) * 0.12)
				elif lat > 12.5 and lat < 34.0 and _zw(si, KANAL_A - 1.5, KANAL_B + 1.5):
					neu[k] = -3.2
			x += Scenery.CELL
	for x in range(int(PLATZ.position.x) - 4, int(PLATZ.end.x) + 6):
		for y in range(12, 72):
			var k := S._cell(x, y)
			neu[k] = minf(S.hgt[k], -0.15)
	for x in range(-95, 96, 2):
		for y in range(-95, 96, 2):
			var p := BURG + Vector2(x, y)
			var r := Vector2(x, y).length()
			if r < 95.0 and D.road_dist(p) > 40.0:
				var k := S._cell(p.x, p.y)
				neu[k] = maxf(S.hgt[k], BURG_H * (1.0 - smoothstep(24.0, 95.0, r)))
	# Dreiecke, die am Tunnel ausgespart waren, wieder schließen
	var offen := {}
	for k: int in neu:
		for q: int in [k, k - 1, k - S.nx, k - S.nx - 1]:
			if q >= 0 and not offen.has(q):
				offen[q] = S._pokes(q) or S._pokes(q + 1) or S._pokes(q + S.nx) or S._pokes(q + S.nx + 1)
	for k: int in neu:
		S.hgt[k] = neu[k]
		if S._keep.size() > k:
			S._keep[k] = 0
	for k: int in neu:
		v[k].y = S.hgt[k]
		if k > S.nx and k < v.size() - S.nx - 1:
			nn[k] = Vector3(S.hgt[k - 1] - S.hgt[k + 1], 2.0 * Scenery.CELL, S.hgt[k - S.nx] - S.hgt[k + S.nx]).normalized()
	for q: int in offen:
		if offen[q] and not (S._pokes(q) or S._pokes(q + 1) or S._pokes(q + S.nx) or S._pokes(q + S.nx + 1)):
			idx.append_array([q, q + 1, q + S.nx, q + 1, q + S.nx + 1, q + S.nx])
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.mesh = m


# ---------- Marktplatz ----------
func _marktplatz() -> void:
	weg.kind = 0.0
	var x := PLATZ.position.x - 2.0
	while x < PLATZ.end.x + 4.0:
		var z := PLATZ.position.y
		while z < 74.0:
			if D.road_clear(Vector2(x + 2, z + 2)) > 1.2:
				weg.quad(Vector3(x, 0.1, z), Vector3(x + 4, 0.1, z), Vector3(x + 4, 0.1, z + 4), Vector3(x, 0.1, z + 4), Vector3.UP)
			z += 4.0
		x += 4.0
	var nord := Vector2(0, 1)       # Gebäude mit dem Rücken nach +z, Schauseite zur Strecke
	put("muenster", B.muenster(), xf_n(Vector2(47, 55), 0.1, nord), Color(1, 1, 1, 0.1))
	for q in 5:
		_sperre(Vector2(47, 60 + q * 12), 16.0)
	put("rathaus", B.rathaus(), xf_n(Vector2(17, 58), 0.1, nord), akz())
	_sperre(Vector2(17, 65), 12.0)
	# Häuser an den Seiten und zwischen den großen Bauten
	var z := 16.0
	while z < 56.0:
		var h := B.haus(rng.randi() % B.N_HAUS)
		put(h.key, h.mesh, xf_n(Vector2(1.0, z + h.w * 0.5), 0.1, Vector2(-1, 0)), hausfarbe())
		_sperre(Vector2(-4.0, z + h.w * 0.5), 5.0)
		z += h.w
	z = 24.0
	while z < 62.0:
		var h := B.haus(rng.randi() % B.N_HAUS)
		var m := Vector2(85.0, z + h.w * 0.5)
		if D.road_clear(m + Vector2(10, 0)) > 11.0:
			put(h.key, h.mesh, xf_n(m, 0.1, Vector2(1, 0)), hausfarbe())
			_sperre(m + Vector2(5, 0), 5.0)
		z += h.w
	for q: Array in [[68.0, 62.0, 4], [76.5, 62.0, 6], [31.5, 80.0, 0]]:
		var h := B.haus(q[2])
		put(h.key, h.mesh, xf_n(Vector2(q[0], q[1]), 0.1, nord), hausfarbe())
		_sperre(Vector2(q[0], q[1] + 5.0), 5.0)
	put("brunnen", B.brunnen(), xf(Vector2(47, 33), 0.1, 0.4))
	_sperre(Vector2(47, 33), 7.0)
	# Karussell
	put("karu0", B.karussell(0), xf(Vector2(20, 34), 0.1, 0.0))
	_dreher(B.karussell(1), xf(Vector2(20, 34), 0.1, 0.0), Vector3.UP, 0.45)
	_sperre(Vector2(20, 34), 7.5)
	# Marktstände in zwei lockeren Reihen, Kundschaft davor
	var nr := 0
	for q: Array in [[58.0, 20.0], [64.0, 20.4], [70.0, 20.0], [76.0, 20.4], [60.0, 32.0], [66.5, 32.6], [73.0, 32.0], [62.0, 44.0], [69.0, 44.4], [30.0, 21.0], [10.0, 20.5], [16.0, 20.2]]:
		var p := Vector2(q[0], q[1])
		put("stand%d" % (nr % 4), B.marktstand(nr % 4), xf_n(p, 0.1, nord.rotated(rng.randf_range(-0.12, 0.12))), akz())
		_sperre(p, 2.6)
		for m in 3:
			_fans(p + Vector2(-1.2 + m * 1.2, -1.9 - rng.randf() * 0.7), 0.1, -nord)
		_fans(p + Vector2(0, 1.0), 0.1, nord)
		nr += 1
	# Kutsche mit zwei Pferden
	var ku := Vector2(33.5, 43.0)
	put("kutsche", B.kutsche(), xf(ku, 0.1, 0.35), akz())
	for sg: float in [-0.75, 0.75]:
		var o: Vector3 = xf(ku, 0.1, 0.35) * Vector3(3.4, 0, sg)
		put("pferd%d" % (0 if sg < 0.0 else 1), B.pferd(0 if sg < 0.0 else 1), Transform3D(Basis(Vector3.UP, 0.35), o), Color(rng.randf(), 0.0, 1.0, 0.3), Stil.tier_mat("altpferd", 9, {"kopf": Vector3(0.69, 1.6, 0), "kopf_tief": 0.35, "huefte": 1.4}))
	_sperre(ku, 4.0)
	# Bäume in Kübelbeeten
	for q: Array in [[8, 44, 0], [28, 53, 2], [80, 20, 1], [80, 50, 0], [38, 22, 1], [56, 26, 2], [78, 57, 1]]:
		var p := Vector2(q[0], q[1])
		put("baum%d" % q[2], B.baum(q[2]), xf(p, 0.1, rng.randf() * TAU, rng.randf_range(0.85, 1.05)))
		for k in 6:
			var a := k * TAU / 6
			put("skram1", B.strassenkram(1), xf(p + Vector2(cos(a), sin(a)) * 1.25, 0.1, a, 0.55))
	# Café am Platz
	for q in 12:
		var p := Vector2(6.5 + (q % 3) * 3.2, 47.0 + float(q / 3) * 2.9 - 2.0)
		if D._free(p, 1.2, 0.0):
			put("skram2", B.strassenkram(2), xf(p, 0.1, rng.randf() * TAU), akz())
	# Zuschauer direkt an der Mauer
	x = 4.0
	while x < 90.0:
		for r in 2:
			if rng.randf() < 0.8:
				var p := Vector2(x + rng.randf_range(-0.2, 0.2), 11.2 + r * 0.95)
				if D.road_clear(p) > 0.6:
					_fans(p, 0.1, nord)
		x += 0.95
	# Spaziergänger
	for k in 70:
		var p := Vector2(rng.randf_range(5, 82), rng.randf_range(15, 53))
		if D._free(p, 0.6, 0.0) and D.road_clear(p) > 2.0:
			_fans(p, 0.1, Vector2.RIGHT.rotated(rng.randf() * TAU))
	# Lichterketten vom Brunnenplatz zu den Häusern
	for q: Array in [[Vector2(24, 25), 0.0], [Vector2(24, 48), 0.0], [Vector2(70, 26), 0.0], [Vector2(70, 38), 0.0]]:
		put("mkette", StilNatur.wimpel(28.0, false), xf(q[0], 7.4, q[1]), Color(0, 0, 0, 0), null, false)


# ---------- Tramgasse ----------
func _tramgasse() -> void:
	var c := _pt(TRAM_S, 0.0)
	var n := _n(TRAM_S)
	var f := _f(TRAM_S)
	var y := _h(TRAM_S)
	var quer := Transform3D(Basis(Vector3(n.x, 0, n.y), Vector3.UP, Vector3(-f.x, 0, -f.y)) * Basis.from_scale(Vector3(37, 1, 1)), Vector3(c.x, y + 0.02, c.y))
	put("gleis", B.gleis(), quer, Color(0, 0, 0, 0), null, false)
	put("seil", B.seil(), quer.translated(Vector3(0, 5.95, 0)), Color(0, 0, 0, 0), null, false)
	for side: float in [-1.0, 1.0]:
		_platte(TRAM_S - 5.5, TRAM_S + 5.5, side * 9.7, side * 19.0, 0.1)
		var p := c + n * side * 18.4
		put("tramdepot", B.tramdepot(), xf_n(p, y + 0.05, n * side), Color(1, 1, 1, 0.1))
		for q in 4:
			_sperre(p + n * side * (4.0 + q * 7.0), 5.5)


# ---------- Burgviertel über der Durchfahrt ----------
func _burgviertel() -> void:
	D._hide("tunnel")
	for c in race.get_children():     # Leuchtbalken der alten Röhre
		if c is MeshInstance3D and c.mesh is BoxMesh:
			var g := (c.mesh as BoxMesh).size
			if absf(g.x - 2.2) < 0.01 and absf(g.y - 0.12) < 0.01:
				c.visible = false
	for c in race.find_children("*", "MultiMeshInstance3D", true, false):
		var bm := (c as MultiMeshInstance3D).multimesh.mesh as BoxMesh
		if bm != null and absf(bm.size.x - 2.2) < 0.01 and absf(bm.size.y - 0.12) < 0.01:
			c.visible = false
	put("stadttor0", B.stadttor(0), xf_n(_pt(TOR_A, 0), _h(TOR_A), _f(TOR_A)), Color(0, 0, 0, 0.2))
	put("stadttor1", B.stadttor(1), xf_n(_pt(TOR_B, 0), _h(TOR_B), -_f(TOR_B)), Color(0, 0, 0, 0.45))
	for t: Array in [[TOR_A, 1.0], [TOR_B, -1.0]]:
		for side: float in [-1.0, 1.0]:
			# Turm so dicht ans Tor wie die Kurve es zulässt
			for z: float in [2.6, 1.0, -1.0, -3.0, -5.0, -7.0, -9.0]:
				var m: Vector2 = _pt(t[0], 0) + _n(t[0]) * side * (16.2 if z > -4.0 else 17.5) + _f(t[0]) * t[1] * z
				if D.road_clear(m) > 4.8:
					var v := 0 if t[1] > 0.0 else 1
					put("torrund%d" % v, B.torrundturm(v), xf_n(m, _h(t[0]), _f(t[0]) * t[1]), Color(0, 0, 0, 0.2 + v * 0.25))
					Solids.post(race, Vector3(m.x, _h(t[0]), m.y), 3.7, 18.0)
					_sperre(m, 5.5)
					print("STIL Torturm ", t[0], " ", side, " bei ", z)
					break
			_platte(t[0] - 9.0, t[0] + 9.0, side * 9.7, side * 22.0, 0.1)
	# Gewölbe und Fußwege innen, Dach und Außenmauern
	var g := StilMesh.new()
	var s := TOR_A
	while s < TOR_B - 0.01:
		var e := minf(s + 2.5, TOR_B)
		var seg := 14
		var pr: Array = [Vector2(11.7, -0.6)]
		for k in seg + 1:
			var a := PI * k / seg
			pr.append(Vector2(cos(a) * 11.7, 3.6 + sin(a) * 5.0))
		pr.append(Vector2(-11.7, -0.6))
		for k in pr.size() - 1:
			var p0: Vector2 = pr[k]
			var p1: Vector2 = pr[k + 1]
			var q: Array = []
			for w: Array in [[s, p0], [e, p0], [e, p1], [s, p1]]:
				var xz := _pt(w[0], w[1].x)
				q.append(Vector3(xz.x, _h(w[0]) + w[1].y, xz.y))
			var mm := (p0 + p1) * 0.5
			var nw := _n(s)
			var nq := Vector3(-nw.x * mm.x, -(maxf(mm.y - 3.6, 0.0)) * 2.0, -nw.y * mm.x).normalized()
			var hell := Color("f0cfa4") if (k + int(s / 2.5)) % 2 == 0 else Color("e6bf92")
			g.set_col(hell if mm.y > 1.2 else Color("b98a6a"), StilMesh.NEON if mm.y > 3.0 else StilMesh.MATT, 0.28)
			g.quad(q[0], q[1], q[2], q[3], nq)
		s = e
	var gm := MeshInstance3D.new()
	gm.mesh = g.done()
	gm.add_to_group("dressing")
	race.add_child(gm)
	for side: float in [-1.0, 1.0]:
		_platte(TOR_A - 1.0, TOR_B + 1.0, side * 7.0, side * 11.8, 0.0)
	_platte(TOR_A + 4.0, TOR_B - 4.0, -17.0, 17.0, 9.3)
	s = TOR_A + 6.0
	var nr := 0
	while s < TOR_B - 4.0:
		put("gurt", B.gurtbogen(), xf_n(_pt(s, 0), _h(s), _f(s)))
		for side: float in [-1.0, 1.0]:
			var v := (nr + (1 if side > 0.0 else 0)) % 3
			put("nische%d" % v, B.nische(v), xf_n(_pt(s + 5.0, side * 11.6), _h(s + 5.0), _n(s + 5.0) * side), akz())
		if nr % 2 == 0:
			var l := OmniLight3D.new()
			l.light_color = Color("ffc27a")
			l.light_energy = 2.2
			l.omni_range = 17.0
			var p := _pt(s, 0)
			l.position = Vector3(p.x, _h(s) + 5.6, p.y)
			race.add_child(l)
		nr += 1
		s += 10.0
	# Außenmauer und Häuser auf dem Dach
	for side: float in [-1.0, 1.0]:
		s = TOR_A + 6.0
		while s < TOR_B - 6.0:
			var a := _pt(s, side * 16.6)
			var e := _pt(s + 4.0, side * 16.6)
			var l := a.distance_to(e)
			if l > 0.4:
				var f := (e - a) / l
				var n := Vector2(-f.y, f.x) * side
				# Außenseite des Bauteils ist -z, also Rücken zur Strecke hin
				put("mauer", B.mauerstueck(12.0), xf_n((a + e) * 0.5, _h(s), -n, Vector3(l * 1.02, 1, 1)))
				Solids.box(race, AABB(Vector3(-0.5, -1, -0.2), Vector3(1, 12, 1.4)), xf_n((a + e) * 0.5, _h(s), -n, Vector3(l, 1, 1)))
			s += 4.0
		s = TOR_A + 13.0
		while s < TOR_B - 12.0:
			var h := B.haus([0, 6, 11, 8, 3, 13][rng.randi() % 6], true)
			var c := _pt(s + h.w * 0.5, side * 11.5)
			put(h.key, h.mesh, xf_n(c, _h(s) + 9.3, -_n(s + h.w * 0.5) * side), hausfarbe())
			s += float(h.w) * (1.12 if side * 1.0 > 0.0 else 1.0) + 0.3
		for t: float in [0.33, 0.66]:
			var sm := lerpf(TOR_A, TOR_B, t)
			var key := "mturm%d" % int(t * 10)
			var m := B._hol(key, func(b: StilMesh) -> void: B.rundturm(b, Vector3.ZERO, 3.2, 17.0 if t < 0.5 else 20.0, 9.0, B.ROT if t < 0.5 else B.SCHIEFER, B._rng(int(t * 90))))
			var p := _pt(sm, side * 18.0)
			if D.road_clear(p) > 5.0:
				put(key, m, xf(p, _h(sm), 0.0), akz())
				_sperre(p, 5.0)


# ---------- Tortürme und Bögen ----------
func _tuerme() -> void:
	for t: Array in TUERME:
		var s: float = t[0]
		var x := xf_n(_pt(s, 0), _h(s), _f(s))
		put("torturm%d" % t[1], B.torturm(t[1]), x, akz())
		for side: float in [-1.0, 1.0]:
			_platte(s - 5.0, s + 5.0, side * 9.7, side * 16.0, 0.1)
			Solids.box(race, AABB(Vector3(side * 12.65 - 1.95, -1, -2.8), Vector3(3.9, 9, 5.6)), x)
			_sperre(_pt(s, side * 13.0), 3.0)
	for s: float in [240.0, 505.0, 632.0, 1045.0, 1160.0]:
		var i := T.idx_at(s)
		if T.GAP[i] or T.TUNNEL[i]:
			continue
		put("schwibb", B.schwibbogen(), xf_n(T.P[i], T.H[i], _f(s)))


# ---------- Kanal ----------
func _kanal() -> void:
	# Wasserfläche
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := KANAL_A
	while s < KANAL_B - 0.01:
		var e := minf(s + 3.0, KANAL_B)
		if s < WEHR and e > WEHR:
			e = WEHR
		var y0 := _wy((s + e) * 0.5)
		for q in 5:
			var l0 := lerpf(KANAL_I - 0.4, KANAL_O + 0.4, q / 5.0)
			var l1 := lerpf(KANAL_I - 0.4, KANAL_O + 0.4, (q + 1) / 5.0)
			var pts: Array = []
			for w: Array in [[s, l0], [s, l1], [e, l1], [e, l0]]:
				var p := _pt(w[0], w[1])
				pts.append(Vector3(p.x, y0, p.y))
			var um: bool = (pts[1] - pts[0]).cross(pts[2] - pts[0]).y > 0.0
			for k: int in ([0, 2, 1, 0, 3, 2] if um else [0, 1, 2, 0, 2, 3]):
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(pts[k].x, pts[k].z) * 0.1)
				st.add_vertex(pts[k])
		s = e
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Stil.wasser()
	mi.add_to_group("dressing")
	race.add_child(mi)
	# Kaimauern und Gehwege
	var g := StilMesh.new()
	s = KANAL_A
	while s < KANAL_B - 0.01:
		var e := minf(s + 2.5, KANAL_B)
		for w: Array in [[KANAL_I, 1.0], [KANAL_O, -1.0]]:
			var a := _pt(s, w[0])
			var b := _pt(e, w[0])
			var n: Vector2 = _n(s) * w[1]
			var n3 := Vector3(n.x, 0, n.y)
			for r in 6:
				var t0 := r / 6.0
				var t1 := (r + 1) / 6.0
				var ya := lerpf(-3.2, _h(s) + 0.1, t0)
				var yb := lerpf(-3.2, _h(e) + 0.1, t0)
				var ya1 := lerpf(-3.2, _h(s) + 0.1, t1)
				var yb1 := lerpf(-3.2, _h(e) + 0.1, t1)
				g.set_col([Color("d8ac86"), Color("e6c49c"), Color("cc9c78")][(r + int(s / 2.5)) % 3])
				g.quad(Vector3(a.x, ya, a.y), Vector3(b.x, yb, b.y), Vector3(b.x, yb1, b.y), Vector3(a.x, ya1, a.y), n3)
			g.set_col(Color("fff0d8"))
			var a2: Vector2 = a - n * 0.7
			var b2: Vector2 = b - n * 0.7
			var a1: Vector2 = a + n * 0.12
			var b1: Vector2 = b + n * 0.12
			g.quad(Vector3(a1.x, _h(s) + 0.17, a1.y), Vector3(b1.x, _h(e) + 0.17, b1.y), Vector3(b2.x, _h(e) + 0.17, b2.y), Vector3(a2.x, _h(s) + 0.17, a2.y), Vector3.UP)
			g.quad(Vector3(a1.x, _h(s) - 0.12, a1.y), Vector3(b1.x, _h(e) - 0.12, b1.y), Vector3(b1.x, _h(e) + 0.17, b1.y), Vector3(a1.x, _h(s) + 0.17, a1.y), n3)
		s = e
	# Stirnseiten: gemauerte Bögen, unter denen das Wasser verschwindet
	for t: Array in [[KANAL_A, 1.0], [KANAL_B, -1.0]]:
		var f: Vector2 = _f(t[0]) * t[1]
		g.m = xf_n(_pt(t[0], (KANAL_I + KANAL_O) * 0.5), _h(t[0]), -f)
		g.set_col(Color("d8ac86"))
		g.box(Vector3(0, -1.4, 0.3), Vector3(KANAL_O - KANAL_I + 0.4, 4.6, 0.6), 0.05)
		g.set_col(Color("fff0d8"))
		g.poly(StilMesh.bogen(0, -3.0, 9.0, 0.6 - _h(t[0]) * 0.0, 14).map(func(q: Vector2) -> Vector2: return Vector2(q.x, minf(q.y, 0.45))), -0.04, -1.0)
		g.set_col(Color("3a3346"))
		g.poly(StilMesh.bogen(0, -3.0, 7.8, 0.6, 14).map(func(q: Vector2) -> Vector2: return Vector2(q.x, minf(q.y, 0.05))), -0.08, -1.0)
		g.m = Transform3D.IDENTITY
	var gm := MeshInstance3D.new()
	gm.mesh = g.done()
	gm.add_to_group("dressing")
	race.add_child(gm)
	_platte(KANAL_A - 9.0, KANAL_B + 10.0, 10.2, KANAL_I - 0.6, 0.1)
	_platte(KANAL_A - 9.0, KANAL_B + 10.0, KANAL_O + 0.6, 37.0, 0.1)
	_platte(KANAL_A - 9.0, KANAL_A - 0.2, KANAL_I - 0.6, KANAL_O + 0.6, 0.1)
	_platte(KANAL_B + 0.2, KANAL_B + 10.0, KANAL_I - 0.6, KANAL_O + 0.6, 0.1)
	s = KANAL_A - 4.0
	while s < KANAL_B + 4.0:
		_sperre(_pt(s, 23.5), 9.0)
		s += 7.0
	# Häuserzeile am anderen Ufer
	s = KANAL_A - 8.0
	var alt := -1
	while s < KANAL_B + 6.0:
		var v := rng.randi() % B.N_HAUS
		if v == alt:
			v = (v + 5) % B.N_HAUS
		alt = v
		var h := B.haus(v)
		# außen in der Kurve kürzer: Schritt an der Baulinie messen
		var ds: float = h.w
		for k in 6:
			ds = clampf(ds * float(h.w) / maxf(1.0, _pt(s, 34.5).distance_to(_pt(s + ds, 34.5))), h.w * 0.7, h.w * 1.8)
		var a := _pt(s, 34.5)
		var b := _pt(s + ds, 34.5)
		var f := (b - a).normalized()
		var n := Vector2(-f.y, f.x)
		var m := (a + b) * 0.5
		if D.road_clear(m + n * h.d) > 3.0:
			put(h.key, h.mesh, xf_n(m, minf(_h(s), _h(s + ds)) + 0.08, n), hausfarbe())
			_sperre(m + n * 5.0, 5.0)
		s += ds
	# Geländer, Laternen, Weiden
	for w: Array in [[KANAL_I - 0.35, 1.0], [KANAL_O + 0.35, -1.0]]:
		s = KANAL_A + 1.0
		var k := 0
		while s < KANAL_B - 1.0:
			var bei := false
			for bs: float in [878.0, 925.0, 972.0]:
				if absf(s - bs) < 3.4:
					bei = true
			if not bei:
				var gv := 1 if k % 3 == 0 or w[1] < 0.0 else 0
				put("gelaender%d" % gv, B.gelaender(gv == 1), xf_n(_pt(s, w[0]), _h(s) + 0.12, -_n(s) * w[1]), Color(0, 0, 0, 0), null, true, 150.0)
			s += 2.0
			k += 1
	for q: Array in [[862.0, 32.6, 4], [900.0, 14.0, 1], [914.0, 32.8, 4], [948.0, 32.8, 4], [960.0, 14.0, 1], [988.0, 32.8, 4], [990.0, 14.0, 0]]:
		var p := _pt(q[0], q[1])
		put("baum%d" % q[2], B.baum(q[2]), xf(p, _h(q[0]) + 0.05, rng.randf() * TAU, 0.8 if q[2] != 4 else 1.05))
		_sperre(p, 1.5)
	# Brücken
	for bs: float in [878.0, 925.0, 972.0]:
		var l := KANAL_O - KANAL_I + 1.6
		var n := _n(bs)
		var f := _f(bs)
		var c := _pt(bs, (KANAL_I + KANAL_O) * 0.5)
		put("bruecke", B.bruecke(l), Transform3D(Basis(Vector3(n.x, 0, n.y), Vector3.UP, Vector3(-f.x, 0, -f.y)), Vector3(c.x, _h(bs) + 0.02, c.y)))
		for k in 4:
			var t := rng.randf_range(0.2, 0.8)
			_fans(_pt(bs + rng.randf_range(-1.2, 1.2), lerpf(KANAL_I, KANAL_O, t)), _h(bs) + 0.1 + 1.5 * sin(PI * t), n)
	# Mühle: Rad an einem Haus am Ufer
	for ms: float in [902.0, 952.0]:
		var p := _pt(ms, KANAL_O - 1.3)
		var n := _n(ms)
		_dreher(B.muehlrad(), Transform3D(xf_n(p, 0, n).basis, Vector3(p.x, _wy(ms) + 1.7, p.y)), Vector3(0, 0, 1), 0.55)
	# Wehr: Wasserfall über die ganze Kanalbreite, mit Gischt
	var wf := StilMesh.new()
	wf.m = xf_n(_pt(WEHR, (KANAL_I + KANAL_O) * 0.5), 0.0, _f(WEHR))
	var wb := KANAL_O - KANAL_I + 0.6
	wf.set_col(Color("d8ac86"))
	wf.box(Vector3(0, -1.6, 0.35), Vector3(wb, 3.9, 0.5))
	for k in 30:
		var x0 := (k / 30.0 - 0.5) * wb
		var x1 := x0 + wb / 30.0
		wf.set_col([Color("bdf0ec"), Color("e6fffb"), Color("8fdcd6")][k % 3], StilMesh.LACK)
		var vor := Vector2(0.3, WASSER_O + 0.03)
		for q in 5:
			var t := (q + 1) / 5.0
			var nx := Vector2(0.3 - t * 0.75, WASSER_O + 0.03 - t * t * (WASSER_O - WASSER_U + 0.1))
			wf.quad(Vector3(x0, vor.y, vor.x), Vector3(x1, vor.y, vor.x), Vector3(x1, nx.y, nx.x), Vector3(x0, nx.y, nx.x), Vector3(0, 0.5, -0.8))
			vor = nx
		wf.set_col(Color("ffffff"))
		for q in 2:
			wf.ball(Vector3(x0 + rng.randf() * 0.5, WASSER_U + 0.03, -0.6 - rng.randf() * 0.6), Vector3(rng.randf_range(0.2, 0.42), 0.14, rng.randf_range(0.18, 0.32)), 7, 5)
	put("wehr", wf.done(), Transform3D.IDENTITY)
	# Kähne
	for q: Array in [[866.0, 20.0], [893.0, 26.0], [911.0, 19.5], [938.0, 25.0], [959.0, 20.0], [985.0, 26.0]]:
		var f := _f(q[0])
		put("kahn", B.kahn(), xf(_pt(q[0], q[1]), _wy(q[0]), atan2(-f.y, f.x) + rng.randf_range(-0.15, 0.15)), Color(rng.randf(), 0.0, 1.0, rng.randf()), Stil.leben_mat(5))
		_fans(_pt(q[0] - 2.0, q[1]), _wy(q[0]) + 0.3, f, 0.1)
	# Schwäne, Enten und Küken
	var schwan := Stil.tier_mat("altschwan", 11, {"kopf": Vector3(0.6, 0.35, 0), "kopf_tief": 0.7})
	var ente := Stil.tier_mat("altente", 11, {"kopf": Vector3(0.24, 0.2, 0), "kopf_tief": 0.9})
	for q: Array in [[859.0, 24.0], [886.0, 21.0], [905.0, 24.5], [916.0, 24.0], [939.0, 20.5], [946.0, 22.0], [964.0, 25.5], [981.0, 20.5], [992.0, 23.0]]:
		var p := _pt(q[0], q[1])
		put("schwan", B.schwimmvogel(0), xf(p, _wy(q[0]), 0.0, 1.15), Color(rng.randf(), rng.randf_range(2.0, 3.0), rng.randf_range(0.25, 0.45), 0), schwan)
		var ph := rng.randf()
		var r := rng.randf_range(3.2, 4.2)
		for k in 5:
			put("ente%d" % (1 if k == 0 else 2), B.schwimmvogel(1 if k == 0 else 2), xf(p + Vector2(0.4, 0.2), _wy(q[0]), 0.0, 1.35 if k == 0 else 0.62), Color(fposmod(ph + k * 0.035 + (0.02 if k > 0 else 0.0), 1.0), r, 0.35, 0), ente, false, 150.0)


# ---------- Zweite Reihen und Backdrop ----------
func _hinterhaeuser() -> void:
	for ri in 6:
		var off := 13.6 + ri * 13.2
		for side: float in [-1.0, 1.0]:
			var s := rng.randf() * 5.0
			while s < T.L:
				var h := B.haus(rng.randi() % B.N_HAUS)
				var i := T.idx_at(s)
				s += float(h.w) + rng.randf_range(0.0, 1.5 + ri)
				if T.TUNNEL[i]:
					continue
				var n := T.normal_at(i) * side
				var basis_w := 9.8 if not Scenery.pit_zone(T, i, side) else 32.0
				var c := T.P[i] + n * (basis_w + geh + off)
				var m: Vector2 = c + n * h.d * 0.5
				if D.road_clear(m) < 9.5 or not D._free(m, 4.4, 0.0):
					continue
				if PLATZ.grow(4.0).has_point(m) or m.distance_to(BURG) < 90.0:
					continue
				var y := S.height(m.x, m.y)
				# innere Reihen drehen auch mal den Giebel zur Nachbargasse
				var r := n if (ri + int(s / 40.0)) % 3 != 0 else -n
				var o: Vector2 = c if r == n else c + n * h.d
				put(h.key, h.mesh, xf_n(o, y + 0.2, r.rotated(rng.randf_range(-0.08, 0.08))), hausfarbe())
				D.placed.append([m, 4.6])
	# Bäume und Büsche in den Lücken
	for k in 1500:
		var p := Vector2(rng.randf_range(-330, 260), rng.randf_range(-210, 320))
		var d := D.road_dist(p)
		if d < 24.0 or p.distance_to(BURG) < 40.0 or not D._free(p, 2.6, 0.0) or PLATZ.grow(3.0).has_point(p):
			continue
		if D.road_clear(p) < 9.0:
			continue
		var v: int = [0, 0, 0, 2, 3, 3, 1][rng.randi() % 7]
		put("baum%d" % v, B.baum(v), xf(p, _tief(p) - 0.1, rng.randf() * TAU, rng.randf_range(0.9, 1.6)))
		D.placed.append([p, 2.4 if d < 100.0 else 4.5])


func _burgberg() -> void:
	put("burg", B.burg(), xf(BURG, BURG_H - 0.5, -0.5, 1.25), Color(1, 1, 1, 0.3))
	# Weinberge an der Stadtseite, darüber Bäume
	for r in 9:
		var rad := 44.0 + r * 4.6
		var a := PI - 1.1
		while a < PI + 1.0:
			var p := BURG + Vector2(cos(a), sin(a)) * rad
			if D.road_dist(p) > 42.0:
				put("reben", B.reben(), xf(p, _tief(p), -a - PI * 0.5), Color(0, 0, 0, 0), null, false)
			a += 9.6 / rad
	for k in 130:
		var a := rng.randf() * TAU
		var p := BURG + Vector2(cos(a), sin(a)) * rng.randf_range(38, 92)
		if absf(wrapf(a - PI, -PI, PI)) < 1.15 or D.road_dist(p) < 45.0:
			continue
		put("baum%d" % (k % 4 if k % 4 != 1 else 0), B.baum(k % 4 if k % 4 != 1 else 0), xf(p, _tief(p) - 0.2, rng.randf() * TAU, rng.randf_range(1.2, 2.0)))
	var mp := Vector2(-75, 285)
	for q: Vector2 in [mp, Vector2(-270, -110)]:
		var y := _tief(q)
		put("muehle0", B.windmuehle(0), xf(q, y, 0.0, 1.5))
		var zu := (Vector2(-50, 60) - q).normalized()
		_dreher(B.windmuehle(1), Transform3D(xf_n(q, 0, -zu, Vector3.ONE * 1.5).basis, Vector3(q.x + zu.x * 7.0, y + 19.5, q.y + zu.y * 7.0)), Vector3(0, 0, 1), 0.5)


# ---------- Über der Straße ----------
func _schirmgasse() -> void:
	var s := TOR_B + 20.0
	var r := 0
	while s < 486.0:
		var c := _pt(s, 0)
		var n := _n(s)
		var y := _h(s) + 8.6
		put("seil", B.seil(), Transform3D(Basis(Vector3(n.x, 0, n.y), Vector3.UP, Vector3(-_f(s).x, 0, -_f(s).y)) * Basis.from_scale(Vector3(26.0, 1, 1)), Vector3(c.x, y + 0.25, c.y)), Color(0, 0, 0, 0), null, false)
		for k in 9:
			var lat := (k - 4) * 2.75 + (0.7 if r % 2 == 0 else -0.7)
			var p := c + n * lat
			var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.22, 0.22))
			put("schwebe", B.schwebeschirm(), Transform3D(b, Vector3(p.x, y + rng.randf_range(-0.25, 0.25), p.y)), Color(0, 0, 0, (float((k * 3 + r * 5) % 8) + 0.5) / 8.0))
		s += 3.3
		r += 1


func _leinen() -> void:
	_ketten(12.0, 160.0, 24.0, 8.2, false)
	_ketten(1172.0, T.L - 8.0, 20.0, 8.2, false)
	var k := 0
	for s: float in [196.0, 216.0, 258.0, 272.0, 540.0, 556.0, 600.0, 655.0, 765.0, 785.0, 806.0, 826.0, 1022.0, 1062.0, 1086.0, 1142.0]:
		var i := T.idx_at(s)
		if T.GAP[i] or T.TUNNEL[i]:
			continue
		k += 1
		if k % 3 == 0:
			put("lkette", StilNatur.wimpel(25.5, true), xf_n(T.P[i], T.H[i] + 8.0, _f(s)), Color(0, 0, 0, 0), null, false)
		else:
			put("waesche%d" % (k % 4), B.waesche(25.2, k % 4), xf_n(T.P[i], T.H[i] + 8.4, _f(s)), akz())


# ---------- Leben auf den Gehwegen ----------
func _laternen(_stadt: bool, abst: float) -> void:
	var s := 14.0
	var k := 0
	while s < T.L:
		var i := T.idx_at(s)
		s += abst
		k += 1
		var side := -1.0 if k % 2 == 0 else 1.0
		if T.TUNNEL[i] or T.GAP[i] or Scenery.pit_zone(T, i, side) or absf(T.SS[i] - TRAM_S) < 8.0 or _zw(T.SS[i], TOR_A - 9.0, TOR_B + 9.0):
			continue
		var n := T.normal_at(i) * side
		var p := T.P[i] + n * (wand(T, i, side) + 1.05)
		if D.road_clear(p) < 0.2 or not D._free(p, 0.3, 0.0):
			continue
		var kn := Knock.new()
		kn.transform = xf_n(p, T.H[i] + 0.05, n)
		kn.add_to_group("dressing")
		var mi := MeshInstance3D.new()
		mi.mesh = B.laterne()
		kn.add_child(mi)
		race.add_child(kn)
		Solids.post(race, Vector3(p.x, T.H[i], p.y), 0.3, 5.0, true, kn)


func _gehweg() -> void:
	var s := 0.0
	var belegt := {-1.0: -9.0, 1.0: -9.0}
	while s < T.L:
		var i := T.idx_at(s)
		var si := s
		s += rng.randf_range(0.9, 2.6)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		if T.TUNNEL[i] or T.GAP[i] or Scenery.pit_zone(T, i, side) or absf(si - TRAM_S) < 6.0 or _zw(si, TOR_A - 6.0, TOR_B + 6.0):
			continue
		if side > 0.0 and (si < 95.0 or _zw(si, KANAL_A, KANAL_B) and rng.randf() < 0.75):
			continue
		var w := wand(T, i, side)
		var n := T.normal_at(i) * side
		var f := _f(si)
		if rng.randf() < 0.36 and si - belegt[side] > 3.2:
			var v := rng.randi() % 8
			var p := T.P[i] + n * (w + geh - (0.75 if v != 2 else 1.3))
			if D.road_clear(p) > (3.6 if v == 5 else 0.5) and D._free(p, 0.6, 0.0):
				belegt[side] = si
				var rueck := n if v != 6 else n.rotated(0.1)
				put("skram%d" % v, B.strassenkram(v), xf_n(p, T.H[i] + 0.1, rueck, Vector3.ONE * (0.72 if v == 2 else 0.9)), akz())
				if v == 2:
					_fans(p + f * 1.3, T.H[i], n, 0.1)
				continue
		if si - belegt[side] < 1.8:
			continue
		for q in 1 + rng.randi() % 3:
			var p := T.P[i] + n * (w + rng.randf_range(0.8, geh - 1.0)) + f * q * 0.8
			if D.road_clear(p) > 0.25:
				_fans(p, T.H[i], n, 0.1)


# ---------- Katzen ----------
func _katze(p: Vector2, y: float, richt: Vector2, v: int = -1, r: float = 0.0) -> void:
	if v < 0:
		v = rng.randi() % 4
	var kp: Vector3 = Vector3(0.12, 0.58, 0) if v < 3 else (Vector3(0.36, 0.22, 0) if v == 3 else Vector3(0.38, 0.5, 0))
	var mt := Stil.tier_mat("altkatze%d" % mini(v, 3) if v != 4 else "altkatze4", 9, {"kopf": kp, "kopf_tief": 0.25, "huefte": 0.15 if v < 4 else 0.42})
	put("katze%d" % v, B.katze(v), xf(p, y, atan2(-richt.y, richt.x), 1.25), Color(rng.randf(), r, 1.0, 0), mt, true, 130.0)


func _katzen() -> void:
	# auf den Mauern am Straßenrand, Blick zur Strecke
	var s := 20.0
	while s < T.L:
		var i := T.idx_at(s)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var bt := bnd(i, side)
		if not T.TUNNEL[i] and not T.GAP[i] and not Scenery.pit_zone(T, i, side) and bt in ["gebaeude", "mauer"]:
			var n := T.normal_at(i) * side
			for q in 1 + (rng.randi() % 5) / 3:
				var p := T.P[i] + n * (wand(T, i, side) + 0.34) + _f(s) * q * 0.9
				_katze(p, T.H[i] + 0.65, (-n).rotated(rng.randf_range(-0.6, 0.6)))
		s += rng.randf_range(9.0, 20.0)
	# streunen über Platz und Kai
	for k in 9:
		_katze(Vector2(rng.randf_range(10, 78), rng.randf_range(16, 50)), 0.1, Vector2.RIGHT, 4, rng.randf_range(1.5, 3.0))
	for q: float in [872.0, 908.0, 941.0, 968.0]:
		_katze(_pt(q, 13.2), _h(q) + 0.1, Vector2.RIGHT, 4, 1.4)
	# auf Dachfirsten der vorderen Reihe: nur Traufenhäuser haben einen First quer zur Straße
	for key: String in sets.keys():
		if not key.begins_with("alth"):
			continue
		var h := B.haus(int(key.substr(4).split("|")[0]))
		if h.dart != 1:
			continue
		for it: Array in sets[key][1].duplicate():
			var t: Transform3D = it[0]
			if D.road_clear(Vector2(t.origin.x, t.origin.z)) > 6.0 or rng.randf() < 0.35:
				continue
			for q in 1 + rng.randi() % 2:
				var o: Vector3 = t * Vector3(rng.randf_range(-0.38, 0.38) * float(h.w), h.h + h.dh + 0.2, h.d * 0.5 - 0.45)
				var vorn := -t.basis.z
				_katze(Vector2(o.x, o.z), o.y, Vector2(vorn.x, vorn.z).normalized(), rng.randi() % 3)


# ---------- Tauben und Störche ----------
func _tauben() -> void:
	var tm := Stil.tier_mat("alttaube", 10, {"kopf": Vector3(0.12, 0.24, 0), "kopf_tief": 1.0})
	var gruppen: Array = [Vector2(40, 24), Vector2(54, 40), Vector2(30, 30), Vector2(66, 26), Vector2(12, 28), Vector2(47, 45), Vector2(72, 39), Vector2(38, 17)]
	for s: float in [866.0, 888.0, 912.0, 936.0, 958.0, 984.0]:
		gruppen.append(_pt(s, 13.4))
	for g: Vector2 in gruppen:
		for k in 16:
			var p := g + Vector2(rng.randfn(0.0, 1.5), rng.randfn(0.0, 1.2))
			if D.road_clear(p) < 1.2:
				continue
			var y := 0.1 if PLATZ.has_point(g) else _h(888.0) * 0.0 + _naechste_h(p) + 0.1
			put("taube%d" % (0 if rng.randf() < 0.72 else 1), B.taube(0 if rng.randf() < 0.72 else 1), xf(p, y, 0.0, 1.35), Color(rng.randf(), 0.45, rng.randf_range(0.7, 1.4), 0), tm, false, 110.0)
	# Schwärme über Platz, Toren und Kanal
	for q: Array in [[Vector2(47, 40), 16.0, 18.0], [Vector2(47, 62), 34.0, 14.0], [_pt(577.0, 0), 22.0, 16.0], [_pt(925.0, 22.0), 13.0, 20.0], [_pt(1122.0, 0), 20.0, 15.0], [_pt(340.0, 0), 28.0, 22.0], [_pt(700.0, 0), 19.0, 20.0]]:
		var ph := rng.randf()
		for k in 22:
			put("ftaube%d" % (k % 3 / 2), B.flugtaube(k % 3 / 2), xf(q[0] + Vector2(rng.randfn(0, 2.4), rng.randfn(0, 2.4)), q[1] + rng.randfn(0.0, 2.0), 0.0, 1.0), Color(fposmod(ph + rng.randfn(0.0, 0.09), 1.0), q[2] + rng.randfn(0.0, 2.2), 0.5, 0), Stil.tier_mat("altflug", 1, {"schlag": 11.0}), false, 260.0)
	# Storchennester auf hohen Firsten
	var sm := Stil.tier_mat("altstorch", 9, {"kopf": Vector3(0.38, 1.6, 0), "kopf_tief": 0.8, "huefte": 0.0})
	var n := 0
	for key: String in sets.keys():
		if n >= 7 or not key.begins_with("alth"):
			continue
		var h := B.haus(int(key.substr(4).split("|")[0]))
		if h.dart != 0 or h.h < 9.0:
			continue
		var t: Transform3D = sets[key][1][0][0]
		var d := D.road_clear(Vector2(t.origin.x, t.origin.z))
		if d > 6.0 or T.TUNNEL[T.nearest(Vector2(t.origin.x, t.origin.z))[0]] :
			continue
		var o: Vector3 = t * Vector3(0, h.h + h.dh + 0.05, 1.2)
		put("storch", B.storch(), xf(Vector2(o.x, o.z), o.y, rng.randf() * TAU, 1.1), Color(rng.randf(), 0.0, 1.0, 0), sm)
		n += 1


func _naechste_h(p: Vector2) -> float:
	return T.H[T.nearest(p)[0]]


func _himmel() -> void:
	for q: Vector2 in [Vector2(190, -90), Vector2(230, 60), Vector2(-60, 250), Vector2(-300, 40), Vector2(-120, -190), Vector2(60, 300), Vector2(20, -170), Vector2(-20, 60)]:
		put("ballon", StilNatur.ballon(), xf(q, rng.randf_range(58, 105), rng.randf() * TAU, rng.randf_range(1.3, 2.0)), Color(rng.randf(), 12.0, 1.0, rng.randf()), Stil.leben_mat(7))


# ---------- Straßenbahn und Fallen im neuen Look ----------
## Hindernisse entstehen erst nach der Kulisse, darum verzögert. Maße und Fahrlogik bleiben.
func _umbau() -> void:
	if not is_instance_valid(race) or not race.is_inside_tree():
		return
	race.remove_meta("stil_kulisse")
	for o in race.get_tree().get_nodes_in_group("obstacle_tram"):
		_tausche(o, B.tram())
		o.visible = false       # Obstacles zeigt sie, sobald sie fährt
	for kind: String in ["geruest", "werbetafel"]:
		for r in race.get_tree().get_nodes_in_group("trap_" + kind):
			for c in r.get_children():
				var pv: Node3D = c.get_node_or_null("Pivot")
				if pv != null:
					_tausche(pv, B.geruest() if kind == "geruest" else B.werbetafel())


func _tausche(n: Node3D, m: Mesh) -> void:
	for c in n.get_children():
		if c is Node3D:
			c.visible = false
	var mi := MeshInstance3D.new()
	mi.mesh = m
	# rechts der Strecke sind Fallen gespiegelt, Schrift muss trotzdem lesbar bleiben
	if n.global_basis.determinant() < 0.0:
		mi.scale.x = -1.0
	n.add_child(mi)
