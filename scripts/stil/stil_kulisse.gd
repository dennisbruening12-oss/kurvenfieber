class_name StilKulisse
extends RefCounted
## Setzt die stilisierte Welt an die Strecke: geschlossene Häuserzeilen, Hangdorf, Hafenbucht, Strand, Riff,
## Tiere und Zuschauer (Küste) bzw. Neonstraßen, Skyline und Lichterbögen (Innenstadt).
## Wird von Dressing statt der Bausatz-Ausstattung aufgerufen. Fahrlogik bleibt unverändert.

const KACHEL := 72.0
const GEH := {"kueste": 2.4, "stadt": 3.0}   # Gehweg zwischen Streckenwand und Hausfront (m)

var D: Dressing
var race: Node3D
var T: Track
var S: Scenery
var rng := RandomNumberGenerator.new()
var sets := {}      # Schlüssel -> [Mesh, Items, Material, Schatten, Sichtweite]
var geh: float
var weg: StilMesh   # Gehwege (eigenes Material)


static func build(d: Dressing) -> void:
	var k: StilKulisse = Stil.skript.new() if Stil.skript != null else StilKulisse.new()
	k.D = d
	k.race = d.race
	k.T = d.T
	k.S = d.S
	k.rng.seed = 2212
	k.geh = Stil.info("geh", GEH.get(Stil.art, 2.4))
	k.weg = StilMesh.new()
	k._run()


func _run() -> void:
	for g in ["buildings", "bounds_gebaeude", "start_gantry", "bounds_leitplanke"]:
		D._hide(g)
	for n in race.get_children():
		if n.name == "Pit":
			for c in n.get_children():
				if c is MeshInstance3D and c.mesh is BoxMesh and (c.mesh as BoxMesh).size.y > 0.3:
					c.visible = false
	_start_tor()
	_box()
	_strecke()
	if not weg.v.is_empty():
		var mi := MeshInstance3D.new()
		mi.mesh = weg.done(Stil.boden())
		mi.add_to_group("dressing")
		race.add_child(mi)
	var n := 0
	for k in sets:
		var q: Array = sets[k]
		Stil.viele(race, q[0], q[1], q[2], q[3], q[4])
		n += q[1].size()
	print("STIL ", Stil.art, " Teile ", n, " Sorten ", sets.size())


## Ausstattung der Strecke; eigene Strecken (kulisse_<id>.gd) überschreiben das
func _strecke() -> void:
	if Stil.art == "kueste":
		_kueste()
	else:
		_stadt()


## Aussehen eines Hindernisses oder einer Falle anpassen (n = fertiger Knoten, Ablauf bleibt gleich)
static func hindernis(_art: String, _n: Node3D) -> void:
	pass


## Farben und Einstellungen, siehe Stil.setup
static func stil() -> Dictionary:
	return {}


## Farbe eines Bandenabschnitts wie Stil.kante, [] = Standard
static func kante(_bt: String, _k: int, _n: int, _u: float) -> Array:
	return []


## Gelände der Strecke verändern (S.hgt, S.mask), bevor das Netz gebaut wird
static func gelaende_formen(_s: Scenery) -> void:
	pass


# ---------- Helfer ----------
func put(key: String, mesh: Mesh, xf: Transform3D, cu: Color = Color(0, 0, 0, 0), mat: Material = null, schatten := true, weit := 0.0) -> void:
	# in Kacheln, damit nur Sichtbares gezeichnet wird
	var kk := "%s|%d|%d" % [key, floori(xf.origin.x / KACHEL), floori(xf.origin.z / KACHEL)]
	if not sets.has(kk):
		sets[kk] = [mesh, [], mat, schatten, weit]
	sets[kk][1].append([xf, cu])


func xf(p: Vector2, y: float, yaw: float, s: float = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Vector3(p.x, y, p.y))


## Lage mit Rückseite in Richtung n (weg von der Straße), Skalierung im eigenen System
func xf_n(p: Vector2, y: float, n: Vector2, s: Vector3 = Vector3.ONE) -> Transform3D:
	var z := Vector3(n.x, 0, n.y)
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z) * Basis.from_scale(s), Vector3(p.x, y, p.y))


func hausfarbe() -> Color:
	var p := Stil.palette("wand")
	var c := p[rng.randi() % p.size()]
	return Color(c.r, c.g, c.b, (rng.randi() % 8 + 0.5) / 8.0)


func akz() -> Color:
	return Color(0, 0, 0, (rng.randi() % 8 + 0.5) / 8.0)


func bnd(i: int, side: float) -> String:
	return T.BL[i] if side < 0.0 else T.BR[i]


func wand(p: Track, i: int, side: float) -> float:
	return p.WL[i] if side < 0.0 else p.WR[i]


# ---------- Geschlossene Häuserzeile ----------
## Folgt der Streckenwand: jedes Haus steht mit beiden Vorderecken auf der Bauflucht, dadurch keine Lücken.
func zeile(p: Track, side: float, art: String, haus: Callable, anzahl: int, off0: float) -> void:
	var lauf: Array = []
	var last := p.N if p.closed else p.N - 1
	for i in last + 1:
		var ii := i % p.N
		var ok: bool = i < last and (p.BL[ii] if side < 0.0 else p.BR[ii]) == art and not p.TUNNEL[ii] and not p.GAP[ii]
		if ok and Scenery.pit_zone(p, ii, side):
			ok = false
		if ok:
			var w := maxf(wand(p, ii, side), p.hw + 1.0)
			var q := p.P[ii] + p.normal_at(ii) * side * (w + off0)
			# Bauflucht einer Innenkurve faltet sich: solche Punkte auslassen
			if D.road_clear(q) > off0 - 0.75:
				if lauf.is_empty() or (q - (lauf[-1][0] as Vector2)).dot(Vector2(cos(p.TA[ii]), sin(p.TA[ii]))) > 0.3:
					lauf.append([q, p.H[ii], ii, p.P[ii] + p.normal_at(ii) * side * (w + 0.3)])
			elif lauf.size() > 3 and (q - (lauf[-1][0] as Vector2)).length() > 25.0:
				_zeile_bauen(lauf, side, haus, anzahl)
				lauf = []
		elif not lauf.is_empty():
			_zeile_bauen(lauf, side, haus, anzahl)
			lauf = []
	if not lauf.is_empty():
		_zeile_bauen(lauf, side, haus, anzahl)


func _punkt(l: Array, len: PackedFloat32Array, u: float) -> Array:
	var i := clampi(len.bsearch(u) - 1, 0, l.size() - 2)
	var t := clampf((u - len[i]) / maxf(0.01, len[i + 1] - len[i]), 0.0, 1.0)
	return [(l[i][0] as Vector2).lerp(l[i + 1][0], t), lerpf(l[i][1], l[i + 1][1], t)]


var _letzt := -1
func _zeile_bauen(l: Array, side: float, haus: Callable, anzahl: int) -> void:
	if l.size() < 3:
		return
	var len := PackedFloat32Array([0.0])
	for i in range(1, l.size()):
		len.append(len[i - 1] + (l[i][0] as Vector2).distance_to(l[i - 1][0]))
	# Gehweg
	weg.kind = 0.0
	for i in l.size() - 1:
		var a: Vector2 = l[i][3]
		var b: Vector2 = l[i + 1][3]
		if a.distance_to(b) > 8.0:
			continue
		var c: Vector2 = l[i][0]
		var d: Vector2 = l[i + 1][0]
		var ab := (c - a).normalized() * 1.2
		var ha: float = l[i][1] + 0.1
		var hb: float = l[i + 1][1] + 0.1
		weg.quad(Vector3(a.x, ha, a.y), Vector3(b.x, hb, b.y), Vector3(d.x + ab.x, hb, d.y + ab.y), Vector3(c.x + ab.x, ha, c.y + ab.y), Vector3.UP)
	var total := len[-1]
	var u := 0.0
	while u < total - 3.0:
		var v := rng.randi() % anzahl
		if v == _letzt:
			v = (v + 1) % anzahl
		_letzt = v
		var h: Dictionary = haus.call(v)
		var w: float = h.w
		if total - u - w < 5.0:
			w = total - u      # letztes Haus füllt bis zum Ende
		var A := _punkt(l, len, u)
		var B := _punkt(l, len, u + w)
		u += w
		var a: Vector2 = A[0]
		var b: Vector2 = B[0]
		var L := a.distance_to(b)
		if L < 2.0:
			continue
		var f := (b - a) / L
		var n := Vector2(-f.y, f.x) * side
		var m := (a + b) * 0.5
		var tief := 0.0
		for t: float in [1.0, 0.75, 0.5, 0.3]:
			var ok := true
			for x: float in [-0.48, -0.25, 0.0, 0.25, 0.48]:
				for z: float in [0.5, 1.0]:
					if D.road_clear(m + f * L * x + n * h.d * t * z) < 0.3:
						ok = false
			if ok:
				tief = t
				break
		if tief == 0.0:
			_hof(a, b, n, minf(A[1], B[1]))
			continue
		var y := minf(A[1], B[1]) + 0.08
		var t3 := xf_n(m, y, n, Vector3(L / float(h.w) * 1.002, 1.0, tief))
		put(h.key, h.mesh, t3, hausfarbe())
		D.placed.append([m + n * h.d * tief * 0.5, minf(L, h.d * tief) * 0.5])
		Solids.box(race, AABB(Vector3(-h.w * 0.5, -1, 0), Vector3(h.w, h.h, h.d)), t3)


## Kein Platz für ein Haus: begrünte Gartenmauer
func _hof(a: Vector2, b: Vector2, n: Vector2, y: float) -> void:
	var m := (a + b) * 0.5
	var L := a.distance_to(b)
	if D.road_clear(m) < 0.6:
		return
	var key := "hofmauer"
	if not _mesh.has(key):
		var g := StilMesh.new()
		g.set_col(Color.WHITE, StilMesh.WAND)
		g.box(Vector3(0, 0.9, 0.2), Vector3(1, 4.0, 0.4), 0.0)
		g.set_col(Stil.info("hof", Color("fff4e2") if not Stil.dunkel() else Color("8c86b8")))
		g.box(Vector3(0, 2.95, 0.2), Vector3(1, 0.18, 0.6), 0.0, true)
		_mesh[key] = g.done()
	put(key, _mesh[key], xf_n(m, y, n, Vector3(L, 1, 1)), hausfarbe())
	var k := 0.8
	while k < L:
		var q := a.lerp(b, k / L) + n * 0.3
		put("busch%d" % (0 if not Stil.dunkel() else 1), StilNatur.busch(0 if not Stil.dunkel() else 1), xf(q, y + 2.6, rng.randf() * TAU, 0.75))
		k += 1.7


var _mesh := {}


func _kh(v: int) -> Dictionary:
	var h := StilHaus.kueste(v)
	h["key"] = "kh%d" % v
	return h


func _sh(v: int) -> Dictionary:
	var h := StilHaus.stadt(v)
	h["key"] = "sh%d" % v
	return h


# ---------- Start/Ziel-Tor ----------
func _start_tor() -> void:
	var b := StilMesh.new()
	var stadt := Stil.dunkel()
	var W := 11.6
	var rahmen := Color("fffaf0") if not stadt else Color("2f2b50")
	for sx: float in [-1.0, 1.0]:
		b.set_col(rahmen)
		b.lathe(Vector3(sx * W, -0.3, 0), [Vector2(0.95, 0), Vector2(0.95, 0.9), Vector2(0.6, 1.2), Vector2(0.5, 7.2), Vector2(0.75, 7.5), Vector2(0.75, 7.9), Vector2(0, 7.9)], 16)
		b.set_col(Color("f25f4c") if not stadt else Color("ff3f8e"), StilMesh.MATT if not stadt else StilMesh.NEON, 2.6)
		for q in 4:
			b.tube(Vector3(sx * W, 1.8 + q * 1.4, 0), Vector3(sx * W, 2.35 + q * 1.4, 0), 0.58, 0.57, 16, false)
	# gewölbter Balken
	var nn := 24
	for k in nn:
		var t0 := float(k) / nn
		var t1 := float(k + 1) / nn
		var y := func(t: float) -> float: return 6.9 + sin(PI * t) * 1.5
		var x0 := lerpf(-W, W, t0)
		var x1 := lerpf(-W, W, t1)
		var y0: float = y.call(t0)
		var y1: float = y.call(t1)
		for z: float in [-0.55, 0.55]:
			b.set_col(Color("1fa6b8") if not stadt else Color("3a3272"))
			b.quad(Vector3(x0, y0, z), Vector3(x1, y1, z), Vector3(x1, y1 + 2.0, z), Vector3(x0, y0 + 2.0, z), Vector3(0, 0, signf(z)))
		b.set_col(rahmen)
		b.quad(Vector3(x0, y0 + 2.0, -0.7), Vector3(x1, y1 + 2.0, -0.7), Vector3(x1, y1 + 2.0, 0.7), Vector3(x0, y0 + 2.0, 0.7), Vector3.UP)
		b.quad(Vector3(x0, y0, -0.7), Vector3(x1, y1, -0.7), Vector3(x1, y1, 0.7), Vector3(x0, y0, 0.7), Vector3.DOWN)
		for z: float in [-0.7, 0.7]:
			for yy: float in [0.0, 1.8]:
				b.set_col(Color("ffb627") if not stadt else Color("21d4fd"), StilMesh.MATT if not stadt else StilMesh.NEON, 3.0)
				b.quad(Vector3(x0, y0 + yy, z), Vector3(x1, y1 + yy, z), Vector3(x1, y1 + yy + 0.2, z), Vector3(x0, y0 + yy + 0.2, z), Vector3(0, 0, signf(z)))
	b.set_col(Color("fffaf0"), StilMesh.NEON, 1.3 if not stadt else 2.4)
	var wort := "KURVENFIEBER"
	for li in wort.length():
		var t := 0.5 + (li - (wort.length() - 1) * 0.5) * 0.058
		for z: float in [-1.0, 1.0]:
			b.m = Transform3D(Basis(Vector3.UP, 0.0 if z < 0.0 else PI), Vector3(0, 6.9 + sin(PI * t) * 1.5 + 1.05, 0))
			StilHaus.schrift(b, wort[li], Vector3(-(t - 0.5) * 2.0 * W, 0, -0.62), 1.05)
	b.m = Transform3D.IDENTITY
	# Tor: Fahrtrichtung = +z des Bauteils
	var f := Vector2(cos(T.TA[0]), sin(T.TA[0]))
	put("tor", b.done(), xf_n(T.P[0], T.H[0], f))


## Boxengasse: Garagen im Stil der Strecke
func _box() -> void:
	var pit := T.pit
	if pit == null:
		return
	var b := StilMesh.new()
	var stadt := Stil.dunkel()
	b.set_col(Color.WHITE, StilMesh.WAND)
	b.box(Vector3(0, 2.1, 3.4), Vector3(9.4, 4.6, 6.6), 0.12)
	b.set_col(Color("20243c"))
	b.poly(StilMesh.bogen(0, 0, 7.4, 1.2) if false else [Vector2(-3.7, 0), Vector2(3.7, 0), Vector2(3.7, 3.0), Vector2(-3.7, 3.0)], 0.06, -1.0)
	b.set_col(Color("fff0c9"), StilMesh.NEON, 1.4)
	b.box(Vector3(0, 2.75, 0.02), Vector3(7.0, 0.12, 0.08))
	for k in 5:    # Reifenstapel und Werkzeug
		b.set_col(Color("2c2f42"))
		b.tube(Vector3(-2.9 + k * 0.62, 0, -0.1), Vector3(-2.9 + k * 0.62, 0.3 + (k % 3) * 0.3, -0.1), 0.29, 0.29, 10)
	b.set_col(Color("f25f4c"), StilMesh.LACK)
	b.box(Vector3(2.7, 0.55, -0.1), Vector3(1.2, 1.1, 0.5), 0.06)
	b.set_col(Color("fff4e2") if not stadt else Color("3a3272"))
	b.box(Vector3(0, 3.75, -0.05), Vector3(9.3, 1.15, 0.35), 0.08, true)
	b.set_col(Color.WHITE, StilMesh.AKZENT if not stadt else StilMesh.NEON_AKZENT, 2.6)
	b.box(Vector3(0, 4.45, 3.3), Vector3(9.6, 0.24, 7.2), 0.06, true)
	StilHaus.schrift(b, "BOXENSTOPP", Vector3(0, 3.75, -0.26), 0.62)
	if not stadt:
		StilHaus.markise(b, 0, 3.15, 8.4, 1.3, 0.35)
	var m := b.done()
	var u := pit.join + 4.0
	while u < pit.L - pit.join - 8.0:
		var i := pit.idx_at(u)
		var n := pit.normal_at(i) * T.pit_side
		var p := pit.P[i] + n * (Track.PIT_HW + 1.6)
		put("garage", m, xf_n(p, pit.H[i], n), hausfarbe())
		D.placed.append([p + n * 3.4, 4.5])
		u += 9.4
	_boxschild()


## Schild an der Einfahrt der Boxengasse, statt der schwebenden Schrift
func _boxschild() -> void:
	for l in race.find_children("*", "Label3D", false, false):
		if str(l.text).contains("BOX") and l.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
			l.visible = false
	var i := T.idx_at(fposmod(T.pit.s0 - 25.0, T.L))
	var n := T.normal_at(i) * T.pit_side
	var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
	var z := Vector3(f.x, 0, f.y)
	var aussen := signf(Vector3.UP.cross(z).dot(Vector3(n.x, 0, n.y)))   # Außenseite im Bauteil: +x oder -x
	var stadt := Stil.dunkel()
	var b := StilMesh.new()
	b.set_col(Color("0e6f80") if not stadt else Color("2f2b50"))
	b.lathe(Vector3.ZERO, [Vector2(0.32, 0), Vector2(0.32, 0.5), Vector2(0.14, 0.7), Vector2(0.12, 6.6), Vector2(0, 6.7)], 12)
	b.tube(Vector3(0, 6.2, 0), Vector3(-aussen * 4.4, 6.2, 0), 0.08, 0.08, 8)
	b.set_col(Color("fffaf0") if not stadt else Color("21d4fd"), StilMesh.MATT if not stadt else StilMesh.NEON, 2.0)
	b.box(Vector3(-aussen * 2.7, 5.0, 0.02), Vector3(3.9, 1.7, 0.2), 0.12)
	b.set_col(Color("f25f4c") if not stadt else Color("2a2450"))
	b.box(Vector3(-aussen * 2.7, 5.0, 0.0), Vector3(3.65, 1.45, 0.26), 0.1)
	b.set_col(Color("fffaf0"), StilMesh.NEON, 1.2 if not stadt else 2.2)
	StilHaus.schrift(b, ("BOX >" if T.pit_side > 0.0 else "< BOX"), Vector3(-aussen * 2.7, 5.0, -0.17), 1.0)
	put("boxschild", b.done(), xf_n(T.P[i] + n * (maxf(wand(T, i, T.pit_side), Track.HW + 1.0) + 0.95), T.H[i], f))


func _fans(p: Vector2, y: float, n: Vector2, stufe := 0.0) -> void:
	# n zeigt von der Strecke weg; Figur schaut zur Strecke
	var v := rng.randi() % 4
	put("figur%d" % v, StilNatur.figur(v), xf_n(p, y + stufe, n, Vector3.ONE * rng.randf_range(0.95, 1.12)), Color(rng.randf(), 1.0, rng.randf_range(0.7, 1.2), rng.randf()), Stil.leben_mat(6), false, 260.0)


## Holztribüne mit Fans hinter der Streckenwand, Länge l
func _tribuene(s: float, side: float, l: float, reihen: int) -> bool:
	var i := T.idx_at(s)
	var n := T.normal_at(i) * side
	var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
	var w := maxf(wand(T, i, side), Track.HW + 2.0) + 1.0
	var c := T.P[i] + n * w
	var tief := reihen * 1.0
	for x: float in [-0.5, 0.0, 0.5]:
		for z: float in [0.0, 1.0]:
			if D.road_clear(c + f * l * x + n * tief * z) < 0.3 or not D._free(c + f * l * x + n * tief * z, 0.5, 0.0):
				return false
	var key := "trib%d_%d" % [int(l), reihen]
	if not _mesh.has(key):
		var b := StilMesh.new()
		var ho: Color = Stil.info("tribuene", Color("d99a62") if not Stil.dunkel() else Color("4a4486"))
		for r in reihen:
			b.set_col(ho.lightened(0.08 * (r % 2)))
			b.box(Vector3(0, 0.3 + r * 0.32 - 1.5, r + 0.5), Vector3(l, 0.8 + r * 0.64 + 1.5, 1.0), 0.05)
		b.set_col(Color.WHITE, StilMesh.AKZENT)
		b.box(Vector3(0, 0.45, -0.08), Vector3(l, 0.9, 0.14), 0.03)
		b.set_col(Color("fffaf0"))
		for k in int(l / 5.0) + 1:
			b.tube(Vector3(-l * 0.5 + k * 5.0, 0, tief + 0.1), Vector3(-l * 0.5 + k * 5.0, reihen * 0.64 + 4.0, tief + 0.1), 0.09, 0.09, 7)
		# Sonnensegel in Streifen
		var ns := int(l / 1.25)
		for k in ns:
			b.set_col(Color("fff6e6") if k % 2 == 0 else Color.WHITE, StilMesh.STOFF if k % 2 == 0 else StilMesh.AKZENT)
			var x0 := -l * 0.5 + l * k / ns
			var x1 := x0 + l / ns
			for q in 5:
				var t0 := q / 5.0
				var t1 := (q + 1) / 5.0
				var yy := reihen * 0.64 + 4.0
				b.quad(Vector3(x0, yy - sin(PI * t0) * 0.35 - t0 * 0.7, tief + 0.1 - t0 * (tief + 0.6)), Vector3(x1, yy - sin(PI * t0) * 0.35 - t0 * 0.7, tief + 0.1 - t0 * (tief + 0.6)), Vector3(x1, yy - sin(PI * t1) * 0.35 - t1 * 0.7, tief + 0.1 - t1 * (tief + 0.6)), Vector3(x0, yy - sin(PI * t1) * 0.35 - t1 * 0.7, tief + 0.1 - t1 * (tief + 0.6)), Vector3(0, 1, -0.2).normalized())
		_mesh[key] = b.done()
	var y := T.H[i]
	put(key, _mesh[key], xf_n(c, y, n), akz())
	D.placed.append([c + n * tief * 0.5, tief * 0.6])
	for x: float in [-0.3, 0.3]:
		D.placed.append([c + n * tief * 0.5 + f * l * x, tief * 0.6])
	for r in reihen:
		var x := -l * 0.5 + 0.6
		while x < l * 0.5 - 0.4:
			if rng.randf() < 0.86:
				_fans(c + f * x + n * (r + 0.5), y, n, 0.7 + r * 0.64)
			x += rng.randf_range(0.7, 0.95)
	return true


## Wimpel oder Lichterketten quer über die Straße
func _ketten(s0: float, s1: float, abst: float, hoch: float, licht: bool) -> void:
	var s := s0
	while s < s1:
		var i := T.idx_at(fposmod(s, T.L))
		s += abst
		if T.TUNNEL[i] or T.GAP[i]:
			continue
		var l := maxf(wand(T, i, -1.0), 9.8) + maxf(wand(T, i, 1.0), 9.8) + geh * 2.0 + 0.6
		l = snappedf(l, 0.5)
		var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
		put("kette%.1f%s" % [l, licht], StilNatur.wimpel(l, licht), xf_n(T.P[i], T.H[i] + hoch, f), Color(0, 0, 0, 0), null, not licht)


func _laternen(stadt: bool, abst: float) -> void:
	var s := 10.0
	var k := 0
	while s < T.L:
		var i := T.idx_at(s)
		s += abst
		k += 1
		var side := -1.0 if k % 2 == 0 else 1.0
		if T.TUNNEL[i] or T.GAP[i] or T.in_warp(i) or Scenery.pit_zone(T, i, side):
			continue
		var bt := bnd(i, side)
		if not bt in ["gebaeude", "bande", "mauer", "zaun", "leitplanke"]:
			continue
		var n := T.normal_at(i) * side
		var p := T.P[i] + n * (wand(T, i, side) + 0.95)
		if D.road_clear(p) < 0.2:
			continue
		var kn := Knock.new()
		kn.transform = xf_n(p, T.H[i], n)
		kn.add_to_group("dressing")
		var mi := MeshInstance3D.new()
		mi.mesh = StilNatur.laterne(stadt)
		kn.add_child(mi)
		if Stil.nacht and k % 2 == 0 and D.lights < Dressing.MAX_LIGHTS:
			var l := OmniLight3D.new()
			l.light_color = [Color("ffcf9a"), Color("ff7ab8"), Color("7ad8ff")][k / 2 % 3]
			l.light_energy = 3.2
			l.omni_range = 24.0
			l.position = Vector3(0, 6.4, -3.0)
			kn.add_child(l)
			D.lights += 1
		race.add_child(kn)
		Solids.post(race, Vector3(p.x, T.H[i], p.y), 0.3, 5.0, true, kn)


# =====================================================================
#                               KÜSTE
# =====================================================================
func _kueste() -> void:
	# Hafenstädtchen
	for side: float in [-1.0, 1.0]:
		zeile(T, side, "gebaeude", _kh, StilHaus.KUESTE_N, geh)
	if T.pit != null:
		_hinter_box()
	_tribuene(40.0, 1.0, 30.0, 5)
	_tribuene(78.0, 1.0, 30.0, 5)
	_tribuene(T.L - 25.0, 1.0, 25.0, 5)
	_hangdorf()
	_ketten(1475.0, T.L + 105.0, 21.0, 7.8, false)
	_laternen(false, 26.0)
	_buerger()
	_bucht()
	_strand()
	_klippen()
	_riff()
	_gruen()
	_himmelsleben()


func _hinter_box() -> void:
	var pit := T.pit
	var u := 8.0
	while u < pit.L - 8.0:
		var i := pit.idx_at(u)
		var h := _kh(rng.randi() % StilHaus.KUESTE_N)
		var n := pit.normal_at(i) * T.pit_side
		var c := pit.P[i] + n * (Track.PIT_HW + 1.6 + 8.5)
		u += h.w
		var f := Vector2(cos(pit.TA[i]), sin(pit.TA[i]))
		if not D._fp_ok(c + n * h.d * 0.5, f, n, h.w, h.d) or not D._free(c + n * h.d * 0.5, 3.5, 0.0):
			continue
		put(h.key, h.mesh, xf_n(c, pit.H[i], n), hausfarbe())
		D.placed.append([c + n * h.d * 0.5, 4.5])


## Zweite bis fünfte Reihe: Häuser staffeln sich den Hang hinauf
func _hangdorf() -> void:
	for ri in 6:
		var off := 17.0 + ri * 13.5
		for side: float in [-1.0, 1.0]:
			var s := rng.randf() * 6.0
			while s < T.L:
				var i := T.idx_at(s)
				var h := _kh(rng.randi() % StilHaus.KUESTE_N)
				s += h.w + rng.randf_range(0.0, 2.5 + ri * 1.2)
				if bnd(i, side) != "gebaeude":
					continue
				var n := T.normal_at(i) * side
				var c := T.P[i] + n * (wand(T, i, side) + geh + off)
				var m: Vector2 = c + n * h.d * 0.5
				if D.road_clear(m) < 8.0 or not D._free(m, 4.0, 0.0) or not S.ni_ok(m.x, m.y):
					continue
				var y0 := S.height(c.x, c.y)
				var y1 := S.height(m.x + n.x * 4.5, m.y + n.y * 4.5)
				if absf(y1 - y0) > 6.5 or y0 < 0.0:
					continue
				var ausr := n.rotated(rng.randf_range(-0.12, 0.12))
				put(h.key, h.mesh, xf_n(c, maxf(minf(y0, y1), y0 - 3.0) + 0.3, ausr), hausfarbe())
				D.placed.append([m, 5.0])
	# Kirche oberhalb des Ortes
	for vs: Array in [[1700.0, -1.0, 46.0], [1640.0, -1.0, 50.0], [60.0, -1.0, 60.0], [1560.0, -1.0, 45.0]]:
		var i := T.idx_at(vs[0])
		var n: Vector2 = T.normal_at(i) * vs[1]
		var c: Vector2 = T.P[i] + n * vs[2]
		if S.ni_ok(c.x, c.y) and D.road_clear(c) > 20.0:
			var weg_d := []
			var y := S.height(c.x, c.y)
			# Häuser an der Stelle entfernen
			for k in sets:
				if str(k).begins_with("kh"):
					var it: Array = sets[k][1]
					for q in range(it.size() - 1, -1, -1):
						var o: Vector3 = it[q][0].origin
						if Vector2(o.x, o.z).distance_to(c + n * 8.0) < 17.0 and D.road_clear(Vector2(o.x, o.z)) > 8.0:
							it.remove_at(q)
			var ki := StilHaus.kirche()
			put("kirche", ki.mesh, xf_n(c, y + 0.5, n), Color(1, 1, 1, 0.1))
			D.placed.append([c + n * 9.0, 12.0])
			break


## Leute auf den Gehwegen des Städtchens
func _buerger() -> void:
	var s := 0.0
	while s < T.L:
		var i := T.idx_at(s)
		s += rng.randf_range(1.2, 5.0)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		if bnd(i, side) != "gebaeude" or Scenery.pit_zone(T, i, side) or T.TUNNEL[i]:
			continue
		var n := T.normal_at(i) * side
		for q in 1 + rng.randi() % 3:
			var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
			var p := T.P[i] + n * (wand(T, i, side) + rng.randf_range(0.8, geh - 0.7)) + f * q * 0.8
			if D.road_clear(p) > 0.25:
				_fans(p, T.H[i], n, 0.1)


func _tief(p: Vector2) -> float:
	return S.height(p.x, p.y)


## Lagune im Inneren der Runde: Leuchtturminsel, Segelboote, Delfine; am Ufer Fischerboote
func _bucht() -> void:
	var mitte := Vector2(330, 10)
	# offene Stelle mit größtem Abstand zur Strecke suchen
	var best := -1.0
	for x in range(150, 470, 15):
		for z in range(-120, 130, 15):
			var p := Vector2(x, z)
			var d := minf(D.road_dist(p), 60.0) - absf(_tief(p) + 9.0) * 2.0 - p.distance_to(Vector2(340, 0)) * 0.12
			if D.road_dist(p) > 45.0 and d > best:
				best = d
				mitte = p
	print("STIL Leuchtturm bei ", mitte)
	for k in 26:
		var a := k * 2.4
		var r := sqrt(k / 26.0) * 15.0
		var p := mitte + Vector2(cos(a), sin(a)) * r
		var g := lerpf(5.2, 2.6, k / 26.0)
		put("fels%d" % (k % 3), StilNatur.fels(k % 3), xf(p, -1.2 + (1.0 - k / 26.0) * 1.3, a * 3.0, g))
	put("leucht", StilNatur.leuchtturm(), xf(mitte, 4.6, 0.6))
	for k in 8:
		var a := k * 0.8
		put("busch%d" % (k % 4), StilNatur.busch(k % 4), xf(mitte + Vector2(cos(a), sin(a)) * rng.randf_range(6.0, 9.0), 4.2, a, 1.2))
	D.placed.append([mitte, 20.0])
	# Boote
	var n := 0
	for t in 900:
		var p := Vector2(rng.randf_range(-60, 520), rng.randf_range(-190, 240))
		var h := _tief(p)
		if h > -8.4 or D.road_dist(p) < 17.0 or not D._free(p, 8.0, 0.0):
			continue
		var weit := D.road_dist(p) > 32.0
		var v := 0 if weit and rng.randf() < 0.75 else 1 + rng.randi() % 2
		put("boot%d" % v, StilNatur.boot(v), xf(p, Scenery.SEA_Y, rng.randf() * TAU, rng.randf_range(1.0, 1.35)), Color(rng.randf(), 0.0, 1.0, rng.randf()), Stil.leben_mat(5))
		D.placed.append([p, 8.0])
		n += 1
		if n > 44:
			break
	# Delfine
	n = 0
	for t in 300:
		var p := Vector2(rng.randf_range(120, 480), rng.randf_range(-130, 140))
		if _tief(p) > -9.5 or D.road_dist(p) < 24.0 or p.distance_to(mitte) < 26.0:
			continue
		var yaw := rng.randf() * TAU
		var ph := rng.randf()
		for q in 3:
			put("delfin", StilNatur.delfin(), xf(p + Vector2(q * 1.8, q * 2.4), Scenery.SEA_Y, yaw + q * 0.12, 1.25), Color(fposmod(ph + q * 0.035, 1.0), 9.0, 1.4, 0), Stil.leben_mat(4))
		n += 1
		if n > 7:
			break


func _strand() -> void:
	var s := 0.0
	var k := 0
	while s < T.L:
		var i := T.idx_at(s)
		s += rng.randf_range(3.2, 5.6)
		for side: float in [-1.0, 1.0]:
			if bnd(i, side) != "strand":
				continue
			k += 1
			var n := T.normal_at(i) * side
			# Palmen in lockeren Gruppen
			if rng.randf() < 0.42:
				for q in 1 + rng.randi() % 3:
					var p := T.P[i] + n * rng.randf_range(12.0, 27.0) + Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4))
					if _tief(p) < 0.1 or not D._free(p, 1.6, 0.0) or D.road_clear(p) < -20.0 or D.road_dist(p) < 11.5:
						continue
					var v := rng.randi() % 3
					var sc := rng.randf_range(0.95, 1.3)
					var gy := _tief(p)
					put("palme%d" % v, StilNatur.palme(v), xf(p, gy, rng.randf() * TAU, sc))
					put("ros1", StilNatur.rosette(1), xf(p + Vector2(0.5, 0.3), gy, rng.randf() * TAU, 0.9), akz(), null, false)
					Solids.post(race, Vector3(p.x, gy, p.y), 0.4, 6.0)
					D.placed.append([p, 1.6])
			var r := rng.randf()
			var p2 := T.P[i] + n * rng.randf_range(14.0, 27.0)
			var y := _tief(p2)
			if D.road_dist(p2) < 13.0 or y < -0.9 or not D._free(p2, 2.4, 0.0):
				continue
			var yaw := rng.randf() * TAU
			if r < 0.42:
				put("schirm", StilNatur.schirm(), xf(p2, y, yaw), akz())
				D.placed.append([p2, 2.4])
				for q in rng.randi() % 3:
					_fans(p2 + Vector2(rng.randf_range(-2.4, 2.4), rng.randf_range(-2.4, 2.4)), y, n)
			elif r < 0.55:
				put("kram3", StilNatur.strandkram(3), xf(p2, y, yaw), akz())
			elif r < 0.63:
				put("kram0", StilNatur.strandkram(0), xf(p2, y - 0.05, yaw), akz())
			elif r < 0.7:
				put("kram1", StilNatur.strandkram(1), xf(p2, y, yaw))
			elif r < 0.77:
				put("kram2", StilNatur.strandkram(2), xf(p2, y - 0.2, yaw), akz())
			elif r < 0.95:
				for q in 3:
					var p3 := p2 + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3))
					put("krabbe", StilNatur.krabbe(), xf(p3, _tief(p3), rng.randf() * TAU, rng.randf_range(0.9, 1.5)), Color(rng.randf(), 1.6, rng.randf_range(0.8, 1.6), 0), Stil.leben_mat(3), true, 160.0)
	# Rettungsturm und Strandbars
	for q: Array in [[1040.0, 1.0, 4], [1130.0, -1.0, 5], [1215.0, 1.0, 5], [1270.0, -1.0, 4], [1085.0, -1.0, 4]]:
		var i := T.idx_at(q[0])
		var n: Vector2 = T.normal_at(i) * q[1]
		for off: float in [17.0, 20.0, 23.0]:
			var p := T.P[i] + n * off
			if D._free(p, 3.4, 0.0) and _tief(p) > -0.9:
				put("kram%d" % q[2], StilNatur.strandkram(q[2]), xf_n(p, _tief(p), n), akz())
				D.placed.append([p, 4.0])
				Solids.box(race, AABB(Vector3(-2, 0, -0.5), Vector3(4, 3, 3)), xf_n(p, _tief(p), n))
				for m in 5:
					_fans(p - n * rng.randf_range(1.8, 3.0) + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2)), _tief(p), n)
				break


## Felsen an Klippen und Ufern, hängende Blüten
func _klippen() -> void:
	var s := 0.0
	while s < T.L:
		var i := T.idx_at(s)
		s += rng.randf_range(2.2, 4.2)
		for side: float in [-1.0, 1.0]:
			var bt := bnd(i, side)
			var n := T.normal_at(i) * side
			if bt == "fels":
				var p := T.P[i] + n * (wand(T, i, side) + rng.randf_range(0.9, 1.8))
				var g := rng.randf_range(0.8, 1.7)
				if D.road_clear(p) > 0.1:
					put("fels%d" % (rng.randi() % 3), StilNatur.fels(rng.randi() % 3), xf(p, T.H[i] - 0.2, rng.randf() * TAU, g))
				if rng.randf() < 0.55:
					var p2 := p + n * rng.randf_range(1.6, 6.0)
					put("busch%d" % (rng.randi() % 4), StilNatur.busch(rng.randi() % 4), xf(p2, _tief(p2) - 0.1, rng.randf() * TAU, rng.randf_range(0.9, 1.7)))
			elif bt == "offen" or bt == "wasser":
				if rng.randf() < 0.75:
					# Felsen am Fuß der Klippe im Wasser
					var p := T.P[i] + n * rng.randf_range(15.0, 25.0)
					var h := _tief(p)
					if D.road_dist(p) > 13.0 and h < T.H[i] - 1.5:
						var v := 3 if rng.randf() < 0.22 else rng.randi() % 3
						var g := rng.randf_range(1.6, 4.0)
						put("fels%d" % v, StilNatur.fels(v), xf(p, maxf(h, -3.0) + 0.2, rng.randf() * TAU, g))
			elif bt == "mauer" and rng.randf() < 0.7:
				var p := T.P[i] + n * (wand(T, i, side) + rng.randf_range(1.6, 3.0))
				if D.road_clear(p) > 0.8 and D._free(p, 0.8, 0.0):
					put("busch%d" % (0 if rng.randf() < 0.6 else 3), StilNatur.busch(0 if rng.randf() < 0.6 else 3), xf(p, _tief(p), rng.randf() * TAU, rng.randf_range(1.0, 1.4)))


## Unterwasserwelt: Riff, versunkener Tempel, Fischschwärme
func _riff() -> void:
	if T.water_regions.is_empty():
		return
	var i0: float = float(T.layout["water"][0][0]) * T.L
	var i1: float = float(T.layout["water"][0][1]) * T.L
	var um := Stil.mat(true)
	var s := i0
	while s < i1:
		var i := T.idx_at(s)
		s += 1.0
		for side: float in [-1.0, 1.0]:
			for q in 3:
				var n := T.normal_at(i) * side
				var off := 9.6 + absf(rng.randfn(0.0, 7.0))
				var p := T.P[i] + n * off
				var h := _tief(p)
				if D.road_dist(p) < 9.4 or h > -3.4:
					continue
				var r := rng.randf()
				var v := 4 if r < 0.3 else (rng.randi() % 6)
				var g := rng.randf_range(0.8, 1.6)
				if off > 13.0:
					g *= rng.randf_range(1.0, 2.0)
				put("kor%d" % v, StilNatur.koralle(v), xf(p, h - 0.1, rng.randf() * TAU, g), akz(), um)
				if rng.randf() < 0.22:
					put("ufels%d" % (q % 3), StilNatur.fels(q % 3), xf(p + n * 1.2, h - 0.2, rng.randf() * TAU, rng.randf_range(0.7, 2.2)), akz(), um)
	var mi := (i0 + i1) * 0.5
	for ds: float in [-22.0, 0.0, 22.0]:
		var i := T.idx_at(mi + ds)
		var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
		put("ruine2", StilNatur.ruine(2), xf_n(T.P[i], T.H[i] - 0.3, f), akz(), um)
	for k in 26:
		var i := T.idx_at(mi + rng.randf_range(-45, 45))
		var side := -1.0 if k % 2 == 0 else 1.0
		var p := T.P[i] + T.normal_at(i) * side * rng.randf_range(12.5, 26.0)
		if D.road_dist(p) < 12.0 or _tief(p) > -4.0:
			continue
		put("ruine%d" % (k % 3 % 2), StilNatur.ruine(k % 3 % 2), xf(p, _tief(p), rng.randf() * TAU, rng.randf_range(0.8, 1.2)), akz(), um)
	# Schwärme kreisen über und neben der Fahrbahn
	for k in 24:
		var i := T.idx_at(mi + rng.randf_range(-48, 48))
		var p := T.P[i] + T.normal_at(i) * rng.randf_range(-17.0, 17.0)
		var boden := maxf(_tief(p), T.H[i])
		var y := clampf(boden + rng.randf_range(2.6, 4.6), -7.0, -2.6)
		if boden > -4.5:
			continue
		var farb := rng.randf()
		var ra := rng.randf_range(2.5, 6.5)
		var te := rng.randf_range(0.5, 1.0) * (1.0 if k % 2 == 0 else 1.0)
		for q in 16:
			put("fisch%d" % (k % 2), StilNatur.fisch(k % 2), xf(p, y, 0.0, rng.randf_range(0.7, 1.15)), Color(fposmod(farb + q * 0.022 + rng.randf() * 0.02, 1.0), ra, te, farb), Stil.leben_mat(2, true), false, 130.0)
	for k in 18:
		var i := T.idx_at(mi + rng.randf_range(-45, 45))
		var p := T.P[i] + T.normal_at(i) * (1.0 if k % 2 == 0 else -1.0) * rng.randf_range(9.5, 20.0)
		if _tief(p) < -5.0:
			put("qualle", StilNatur.qualle(), xf(p, clampf(_tief(p) + rng.randf_range(2.0, 4.5), -7.5, -3.2), 0, rng.randf_range(0.8, 1.6)), Color(rng.randf(), 0, 1, rng.randf()), Stil.leben_mat(8, true), false, 130.0)


## Wiesen und Hänge: Büsche, Blumen, Palmen, Felsen
func _gruen() -> void:
	var bb := T.bounds().grow(210.0)
	for t in 9000:
		var p := Vector2(rng.randf_range(bb.position.x, bb.end.x), rng.randf_range(bb.position.y, bb.end.y))
		var d := D.road_dist(p)
		if d < 13.0:
			continue
		var fern := S.dist_at(p.x, p.y)
		if fern > 200.0 and rng.randf() < 0.7:
			continue
		var h := _tief(p)
		if h < 0.4 or not D._free(p, 1.5, 0.0) or D.road_clear(p) < 1.5:
			continue
		var sl := absf(_tief(p + Vector2(2, 0)) - _tief(p - Vector2(2, 0))) + absf(_tief(p + Vector2(0, 2)) - _tief(p - Vector2(0, 2)))
		var r := rng.randf()
		if sl > 4.6:
			if r < 0.3:
				put("fels%d" % (t % 3), StilNatur.fels(t % 3), xf(p, h - 0.5, r * 60.0, rng.randf_range(1.2, 3.6)))
			continue
		if r < 0.2:
			var v := t % 3
			put("palme%d" % v, StilNatur.palme(v), xf(p, h, r * 80.0, rng.randf_range(0.9, 1.35)))
			D.placed.append([p, 1.6])
			if d < 40.0:
				Solids.post(race, Vector3(p.x, h, p.y), 0.4, 6.0)
		elif r < 0.75:
			var v := t % 4
			put("busch%d" % v, StilNatur.busch(v), xf(p, h - 0.15, r * 80.0, rng.randf_range(0.9, 2.1)))
		elif r < 0.9:
			put("ros0", StilNatur.rosette(0), xf(p, h, r * 80.0, rng.randf_range(0.9, 1.6)))
		else:
			put("fels%d" % (t % 3), StilNatur.fels(t % 3), xf(p, h - 0.4, r * 60.0, rng.randf_range(0.7, 2.0)))


func _himmelsleben() -> void:
	for k in 26:
		var i := T.idx_at(rng.randf() * T.L)
		var p := T.P[i] + Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40))
		put("moewe", StilNatur.moewe(), xf(p, T.H[i] + rng.randf_range(9.0, 20.0), 0.0, rng.randf_range(1.1, 1.6)), Color(rng.randf(), rng.randf_range(8.0, 26.0), rng.randf_range(0.25, 0.5), 0), Stil.leben_mat(1), true)
	for k in 9:
		var p := Vector2(rng.randf_range(-150, 620), rng.randf_range(-260, 320))
		put("ballon", StilNatur.ballon(), xf(p, rng.randf_range(48, 95), rng.randf() * TAU, rng.randf_range(1.2, 1.9)), Color(rng.randf(), 12.0, 1.0, rng.randf()), Stil.leben_mat(7))


# =====================================================================
#                          INNENSTADT BEI NACHT
# =====================================================================
func _stadt() -> void:
	for side: float in [-1.0, 1.0]:
		zeile(T, side, "gebaeude", _sh, StilHaus.STADT_N, geh)
	for b: Track in T.branches:
		D._garage(b)
	_skyline()
	_laternen(true, 24.0)
	_ketten(12.0, T.L - 20.0, 34.0, 8.6, true)
	_boegen()
	_stadtleben()


func _skyline() -> void:
	var bb := T.bounds().grow(250.0)
	var y := bb.position.y
	while y < bb.end.y:
		var x := bb.position.x
		while x < bb.end.x:
			var p := Vector2(x, y) + Vector2(rng.randf_range(-5, 5), rng.randf_range(-5, 5))
			x += 27.0
			var d := D.road_dist(p)
			if d > 1e4:
				d = S.dist_at(p.x, p.y)
			var nah := D.road_clear(p)
			if nah < 14.0:
				continue
			var h0 := S.height(p.x, p.y)
			if h0 < -3.0:
				continue
			if nah < 40.0:
				var h := _sh(rng.randi() % StilHaus.STADT_N)
				var r: float = maxf(h.w, h.d) * 0.5
				if nah > r + 3.0 and D._free(p, r * 0.75, 0.0):
					var yaw := (rng.randi() % 4) * PI * 0.5
					var nn := Vector2(sin(yaw), cos(yaw))
					put(h.key, h.mesh, xf_n(p - nn * h.d * 0.5, h0, nn), hausfarbe())
					D.placed.append([p, r * 0.8])
				continue
			var v := rng.randi() % StilHaus.TURM_N
			var t := StilHaus.turm(v)
			if D._free(p, t.w * 0.55, 0.0) and nah > t.w * 0.75 + 4.0:
				put("turm%d" % v, t.mesh, Transform3D(Basis(Vector3.UP, (rng.randi() % 4) * PI * 0.5 + rng.randf_range(-0.1, 0.1)) * Basis.from_scale(Vector3(1, rng.randf_range(0.75, 1.35), 1)), Vector3(p.x, h0, p.y)), hausfarbe())
				D.placed.append([p, t.w * 0.55])
		y += 27.0


## Lichtbögen über der Straße an markanten Stellen
func _boegen() -> void:
	var key := "bogen"
	var b := StilMesh.new()
	var R := 13.4
	var seg := 28
	for ring in 3:
		var rr := R - ring * 0.55
		for k in seg:
			var a0 := PI * k / seg
			var a1 := PI * (k + 1) / seg
			var p0 := Vector3(cos(a0) * rr, sin(a0) * rr * 0.72, ring * 0.35)
			var p1 := Vector3(cos(a1) * rr, sin(a1) * rr * 0.72, ring * 0.35)
			b.set_col([Color("ff3f8e"), Color("9b5cff"), Color("21d4fd")][ring], StilMesh.NEON, 3.4)
			b.tube(p0, p1, 0.09, 0.09, 6, false)
	b.set_col(Color("2f2b50"))
	for sx: float in [-1.0, 1.0]:
		b.box(Vector3(sx * (R - 0.55), 0.5, 0.35), Vector3(1.9, 1.4, 1.5), 0.2)
	var m := b.done()
	for q: Array in [[205.0, 6], [860.0, 6], [1255.0, 6]]:
		for k in int(q[1]):
			var i := T.idx_at(float(q[0]) + k * 7.0)
			if T.TUNNEL[i] or T.H[i] < -1.0:
				continue
			var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
			put(key, m, xf_n(T.P[i], T.H[i], f), akz(), null, false)


func _stadtleben() -> void:
	var s := 0.0
	var k := 0
	while s < T.L:
		var i := T.idx_at(s)
		s += rng.randf_range(0.9, 2.6)
		k += 1
		for side: float in [-1.0, 1.0]:
			if bnd(i, side) != "gebaeude" or Scenery.pit_zone(T, i, side) or T.TUNNEL[i] or T.H[i] < -2.0:
				continue
			var n := T.normal_at(i) * side
			var w := wand(T, i, side)
			if k % 13 == 0:
				var p := T.P[i] + n * (w + 1.45)
				if D.road_clear(p) > 0.8:
					put("baum%d" % (k / 13 % 3), StilNatur.baum(k / 13 % 3), xf(p, T.H[i] + 0.1, rng.randf() * TAU, 0.8))
			elif rng.randf() < 0.72:
				var p := T.P[i] + n * (w + rng.randf_range(0.8, geh - 0.6))
				if D.road_clear(p) > 0.25:
					_fans(p, T.H[i], n, 0.1)
