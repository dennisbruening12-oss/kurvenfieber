class_name KulisseHafen
extends StilKulisse
## Stilisierter Hafen (Strecke "hafen"): Hafenbecken mit Kaimauern in der Mitte der Runde, Kanal zum Meer unter dem
## Kanonenflug, Containerbrücken, Schiffe, Speicherstadt mit Fischhalle, Hafenrad, Wellenhaus, Tiere.
## Fahrlogik und Lage der festen Container bleiben wie im alten Look (gleiche Verteilung, neue Bauteile).
## Der Wasserstand ist auf dieser Strecke fest (keine Gezeiten): Schiffe, Bojen und Tiere liegen auf Scenery.SEA_Y.

const SEE := Scenery.SEA_Y

## Wasserfläche (Hafenbecken, Kanal, Meer) als Vieleck (x, z). Die Kanten KAI_VON..KAI_BIS bekommen Kaimauern.
const WASSER: Array[Vector2] = [
	Vector2(2400, -210), Vector2(215, -210), Vector2(215, 38), Vector2(345, 38), Vector2(345, 150), Vector2(315, 172),
	Vector2(315, 240), Vector2(262, 240), Vector2(262, 196), Vector2(175, 196), Vector2(150, 208), Vector2(25, 208),
	Vector2(25, 338), Vector2(125, 338), Vector2(148, 314), Vector2(395, 314), Vector2(395, 440), Vector2(335, 470),
	Vector2(190, 470), Vector2(190, 560), Vector2(2400, 560)]

static var _m := {}
static var _nacht := false


## Material für bewegte Teile (siehe leben_hafen.gdshader)
static func mat(a: int) -> ShaderMaterial:
	if _nacht != Stil.nacht:
		_m.clear()
		_nacht = Stil.nacht
	if not _m.has(a):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/stil/leben_hafen.gdshader")
		m.set_shader_parameter("art", a)
		m.set_shader_parameter("nacht", 1.0 if Stil.nacht else 0.0)
		m.set_shader_parameter("akzent", PackedColorArray(Stil.palette("akzent")))
		_m[a] = m
	return _m[a]


static func stil() -> Dictionary:
	return {
		"pal": {
			"wand": ["c9573f", "b8483a", "d9704a", "a84a48", "c4654f", "cf7a52", "9c4a4e", "d1603f", "b85a3c"],
			"akzent": ["f25f3a", "1d8fd6", "17a89a", "ffb627", "e23d4f", "3cab5e", "7a5cd0", "fdf6e6"],
			"holz": "b9794c", "stein": "d9d0c4",
		},
		"geh": 2.6,
		"strasse": {"belag": Color("6d7480"), "belag2": Color("7a818c")},
		"boden": {"rand_pflaster": 1.0, "beton": Color("c4beb4"), "pflaster_a": Color("c98d72"), "pflaster_b": Color("a86f5e"),
			"sand_a": Color("d9b08c"), "sand_b": Color("c4916f")},
		"gelaende": {"platz_a": Color("c8c1b5"), "platz_b": Color("b5aea3")},
		"sockel": Color("b9b2a8"),
		"lade": {"tipps": ["Die Robben auf den Pontons schauen jedem Kanonenflug zu.",
			"Pelikane fischen am liebsten dort, wo die Schlepper ihre Fontänen drehen.",
			"In der Fischhalle duftet es nach Fischbrötchen. Anhalten lohnt sich trotzdem nicht."], "farbe": ["123a5e", "ffb627"]},
	}


# =====================================================================
#                              GELÄNDE
# =====================================================================
static func im_wasser(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, PackedVector2Array(WASSER))


static func kai_abstand(p: Vector2) -> float:
	var best := 1e9
	for i in range(1, WASSER.size() - 1):
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, WASSER[i], WASSER[i + 1]) if i < WASSER.size() - 2 else p + Vector2(1e6, 0)))
	return best


## Wird von Scenery vor dem Bau des Geländenetzes aufgerufen
static func hafen_gelaende(s: Scenery) -> void:
	var poly := PackedVector2Array(WASSER)
	for z in s.nz:
		for x in s.nx:
			var k := z * s.nx + x
			var p := Vector2(s.x0 + x * Scenery.CELL, s.z0 + z * Scenery.CELL)
			var d := s.dist[k]
			var h := s.hgt[k]
			var nh: float = s.nlow[k] if s.nlow[k] < 1e5 else s.nh[k]
			var luecke := (s.nflag[k] & Scenery.F_GAP) != 0
			if p.x > -260.0 and p.x < 60.0 and p.y > 60.0 and p.y < 500.0 and d < 1e4:
				# Containerplatz um Deck und Containertunnel: eben, ohne Resthügel und Löcher
				var fuss := nh if nh < 3.1 else 0.0
				h = clampf(h, -0.15, maxf(fuss, 0.0) - 0.12 + clampf((d - 28.0) * 0.05, 0.0, 1.3))
				if nh < 3.1 and not luecke:
					h = maxf(h, lerpf(nh - 0.4, h, smoothstep(26.0, 36.0, d)))     # bis an die Randstreifen heran
				s.hgt[k] = h
				if d < 60.0:
					s.mask[k].r = 1.0
					s.mask[k].g = 0.0
			if p.x < 0.0 or p.x > 440.0 or p.y < -230.0 or p.y > 580.0:
				# Umland: Zipfel aus dem Meer zuschütten, die mitten im Gelände lagen
				if p.x < 0.0 and h < -0.1:
					s.hgt[k] = -0.1
					s.mask[k].r = 1.0
					s.mask[k].g = 0.0
				if p.x > 440.0 and p.y > -210.0 and p.y < 560.0:
					s.hgt[k] = minf(h, Scenery.SEA_BED)
				continue
			if Geometry2D.is_point_in_polygon(p, poly):
				if d > 15.0 or luecke:
					s.hgt[k] = lerpf(SEE - 0.6, Scenery.SEA_BED, smoothstep(0.0, 2.6, kai_abstand(p)))
				continue
			if s.nflag[k] & Scenery.F_TUNNEL and d < 100.0:
				h = minf(h, nh - 0.12)      # kein Hügel: hier stehen Speicherstadt und Fischhalle
			var w := kai_abstand(p)
			if p.y < -210.0 or p.y > 560.0:
				s.hgt[k] = h
				continue
			h = maxf(h, -0.1)
			# Kaifläche: am Wasser überall 1,2 m hoch, an der Kanonenrampe bis unter die Fahrbahn
			h = lerpf(h, 1.2, smoothstep(46.0, 12.0, w) * smoothstep(24.0, 36.0, d))
			if p.x > 240.0 and p.y > 160.0 and p.y < 350.0 and nh < 1e4:
				var an := T_hoehe(s, p)
				h = lerpf(an - 0.15, h, smoothstep(17.0, 34.0, d))
			s.hgt[k] = h
			var pf := smoothstep(62.0, 46.0, w)
			s.mask[k].r = maxf(s.mask[k].r, pf)
			s.mask[k].g *= 1.0 - pf


## Höhe der Fahrbahn neben der Kanonenrampe (ohne den Flugbogen)
static func T_hoehe(s: Scenery, p: Vector2) -> float:
	var nr: Array = s.T.nearest(p)
	var i: int = nr[0]
	var n := 0
	while s.T.GAP[i] and n < 200:
		i = (i + (-1 if p.y < 275.0 else 1) + s.T.N) % s.T.N
		n += 1
	return s.T.H[i]


# =====================================================================
#                              ABLAUF
# =====================================================================
func _strecke() -> void:
	_reservieren()
	_kaimauern()
	_container()
	_fischhalle()
	_speicherstadt()
	_grosses()
	_schiffe()
	_kraene()
	_lager()
	_markierungen()
	_start()
	_kaikram()
	_tiere()
	_stadt_am_hang()
	_umland()
	_hindernisse.call_deferred()


func put(key: String, mesh: Mesh, t: Transform3D, cu: Color = Color(0, 0, 0, 0), m: Material = null, schatten := true, weit := 0.0) -> void:
	if m != null and m in _m.values() and not mesh.has_meta("raum"):
		# bewegt sich in der Grafikkarte aus seinem Rahmen heraus: Rahmen vergrößern, sonst verschwindet es am Bildrand
		mesh.set_meta("raum", true)
		var g: float = {1: 26.0, 2: 27.0, 3: 16.0, 4: 72.0, 6: 6.0, 8: 68.0, 9: 22.0}.get(_m.find_key(m), 1.5)
		for q: ArrayMesh in [mesh, mesh.get_meta("fern") if mesh.has_meta("fern") else mesh]:
			q.custom_aabb = q.get_aabb().grow(g)
	var o := Vector2(t.origin.x, t.origin.z)
	if D.road_dist(o) > 75.0:
		# weit weg von der Strecke: größere Kacheln, weniger Zeichenaufrufe
		var kk := "hf_%s|weit|%d|%d" % [key, floori(o.x / 220.0), floori(o.y / 220.0)]
		if not sets.has(kk):
			sets[kk] = [mesh, [], m, schatten, weit]
		sets[kk][1].append([t, cu])
		return
	super.put("hf_" + key, mesh, t, cu, m, schatten, weit)


func frei(p: Vector2, r: float, strasse: float) -> bool:
	return D.road_clear(p) > strasse and D._free(p, r, 0.0)


func hoehe(p: Vector2) -> float:
	return S.height(p.x, p.y)


## Plätze der großen Bauten freihalten, bevor Container verteilt werden
func _reservieren() -> void:
	for q: Array in [[Vector2(52, 92), 26.0], [Vector2(322, 408), 36.0], [Vector2(176, 175), 14.0], [Vector2(330, 60), 14.0]]:
		D.placed.append(q)
	for x in range(35, 150, 14):
		D.placed.append([Vector2(x, 196), 11.0])
	for z in range(45, 150, 12):
		D.placed.append([Vector2(334, z), 11.0])
	for x in range(160, 262, 10):
		D.placed.append([Vector2(x, 329), 9.0])
	for z in range(-160, 30, 12):
		D.placed.append([Vector2(205, z), 9.0])


# ---------- Kaimauern ----------
func _kaimauern() -> void:
	var mauer := StilMesh.new()
	var n_poly := WASSER.size()
	for e in range(1, n_poly - 2):
		var a := WASSER[e]
		var b := WASSER[e + 1]
		var L := a.distance_to(b)
		var f := (b - a) / L
		# Seite zum Land
		var n := Vector2(-f.y, f.x)
		if im_wasser((a + b) * 0.5 + n * 1.0):
			n = -n
		var st := maxi(1, int(ceilf(L / 4.0)))
		for q in st:
			var p0 := a + f * L * q / st
			var p1 := a + f * L * (q + 1) / st
			var h0 := maxf(hoehe(p0 + n * 3.0), 0.4) + 0.14
			var h1 := maxf(hoehe(p1 + n * 3.0), 0.4) + 0.14
			var w3 := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x, y, p.y)
			var nn := Vector3(-n.x, 0, -n.y)
			# Mauer in drei Lagen: Backstein, helle Kante, dunkler nasser Fuß
			var d0 := -n * 0.25
			mauer.set_col(Color("b5705a") if q % 2 == 0 else Color("a9654f"))
			mauer.quad(w3.call(p0, -0.5), w3.call(p1, -0.5), w3.call(p1, h1 - 0.5), w3.call(p0, h0 - 0.5), nn)
			mauer.set_col(Color("5d6b62"))
			mauer.quad(w3.call(p0, -9.0), w3.call(p1, -9.0), w3.call(p1, -0.5), w3.call(p0, -0.5), nn)
			mauer.set_col(Color("e6ddcf"))
			mauer.quad(w3.call(p0 + d0, h0 - 0.55), w3.call(p1 + d0, h1 - 0.55), w3.call(p1 + d0, h1), w3.call(p0 + d0, h0), nn)
			mauer.quad(w3.call(p0 + d0, h0), w3.call(p1 + d0, h1), w3.call(p1 + n * 4.2, h1), w3.call(p0 + n * 4.2, h0), Vector3.UP)
			mauer.quad(w3.call(p0 + n * 4.2, h0), w3.call(p1 + n * 4.2, h1), w3.call(p1 + n * 4.2, h1 - 1.5), w3.call(p0 + n * 4.2, h0 - 1.5), -nn)
			mauer.set_col(Color("ffc233"))
			mauer.quad(w3.call(p0 + n * 0.35, h0 + 0.015), w3.call(p1 + n * 0.35, h1 + 0.015), w3.call(p1 + n * 0.75, h1 + 0.015), w3.call(p0 + n * 0.75, h0 + 0.015), Vector3.UP)
			# Reifenfender, Poller, Leitern
			if q % 2 == 0:
				var c := p0 - n * 0.45
				var bs := Basis(Vector3.UP.cross(nn), Vector3.UP, nn)
				put("fender", _fender(), Transform3D(bs, Vector3(c.x, 0.1, c.y)), Color(), null, false, 200.0)
			if q % 4 == 1 and D.road_clear(p0 + n * 1.7) > 0.3:
				put("kram0", StilHafen.kram(0), xf(p0 + n * 1.7, h0, 0.0, 0.9))
				if rng.randf() < 0.3 and D.road_dist(p0) < 90.0:
					put("moewes", StilHafen.moewe_sitzt(), xf(p0 + n * 1.7, h0 + 1.15, rng.randf() * TAU, 1.1), _tier(), mat(7), true, 160.0)
				elif rng.randf() < 0.32:
					put("pelikan", StilHafen.pelikan(), xf(p0 + n * 1.7, h0 + 1.15, rng.randf() * TAU, 1.1), _tier(), mat(7), true, 240.0)
	var mi := MeshInstance3D.new()
	mi.mesh = mauer.done()
	mi.add_to_group("dressing")
	race.add_child(mi)


func _fender() -> ArrayMesh:
	return StilHafen._hol("fender", func(b: StilMesh) -> void:
		b.set_col(Color("2c3147"))
		b.m = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
		b.lathe(Vector3.ZERO, [Vector2(0.35, -0.2), Vector2(0.75, -0.2), Vector2(0.85, 0), Vector2(0.75, 0.2), Vector2(0.35, 0.2)], 14)
		b.m = Transform3D.IDENTITY
	)


func _tier() -> Color:
	return Color(rng.randf(), 0.0, rng.randf_range(0.8, 1.3), rng.randf())


# ---------- Container: Verteilung wie bisher, neue Bauteile ----------
const NAMEN := {"CT_Container_40ft_High_Cube_Blue": 0, "CT_Container_40ft_High_Cube_Orange": 1, "CT_Container_40ft_Standard_Green": 2,
	"CT_Container_40ft_Reefer_High_Cube": 5, "CT_Container_20ft_Standard_Red": 6, "CT_Container_20ft_Open_Top_Tarp": 7}

func _container() -> void:
	for pth: Track in T.paths():
		for side: float in [-1.0, 1.0]:
			var next_s := -1.0
			for i in pth.N - (0 if pth.closed else 1):
				var w: float = pth.WL[i] if side < 0.0 else pth.WR[i]
				var bt: String = pth.BL[i] if side < 0.0 else pth.BR[i]
				if w <= 0.0 or pth.GAP[i] or pth.TUNNEL[i] or pth.in_warp(i) or pth.SS[i] < next_s:
					continue
				if Scenery.pit_zone(pth, i, side):
					continue
				if bt == "container":
					next_s = pth.SS[i] + D._containers(pth, i, side, w)
				elif bt == "kai" and not pth.is_pit:
					next_s = pth.SS[i] + D._kai_stack(pth, i, side)
	D._container_deck()
	D._jump_screens()
	D._container_yards()
	for nm: String in S.stil_container:
		for t: Transform3D in S.stil_container[nm]:
			_belegen(t, 12.2 if NAMEN[nm] < 6 else 6.1)
	for key: String in D.batches:
		var nm := key.get_slice("|", 1)
		var m := Props.mesh("port", nm)
		if m == null or not NAMEN.has(nm):
			continue
		D.batches[key] = (D.batches[key] as Array).filter(_nehmen.bind(12.2 if NAMEN[nm] < 6 else 6.1))
		D._register_solids("port", nm, m.get_aabb(), D.batches[key])
		_setze(nm, D.batches[key])
	for nm: String in S.stil_container:
		_setze(nm, S.stil_container[nm])
	D.batches.clear()


## Steht ein Container auf Fahrbahnhöhe in einer Fahrspur (Kurven, Abzweige)? Dann weglassen
func _neben_fahrbahn(t: Transform3D) -> bool:
	for lx: float in [-6.1, -3.0, 0.0, 3.0, 6.1]:
		for lz: float in [-1.25, 1.25]:
			var q := t * Vector3(lx, 0.0, lz)
			for pth: Track in T.paths():
				var i: int = pth.nearest(Vector2(q.x, q.z), -1, q.y)[0]
				if not pth.GAP[i] and absf(pth.H[i] - q.y) < 1.1 and pth.P[i].distance_to(Vector2(q.x, q.z)) < pth.hw + 0.2:
					return false
	return true


## Deck-Container liegen waagerecht unter der Fahrbahn: auf den Rampen so weit absenken, dass keine Ecke herausschaut
func _unter_fahrbahn(t: Transform3D) -> Transform3D:
	var tief := 0.0
	for lx: float in [-6.1, -3.0, 0.0, 3.0, 6.1]:
		for lz: float in [-1.2, 1.2]:
			var q := t * Vector3(lx, 2.9, lz)
			for pth: Track in T.paths():
				var nr: Array = pth.nearest(Vector2(q.x, q.z))
				var i: int = nr[0]
				if pth.GAP[i] or pth.P[i].distance_to(Vector2(q.x, q.z)) > pth.hw + 3.0 or t.origin.y > pth.H[i] - 1.2:
					continue
				tief = maxf(tief, q.y + 0.12 - pth.H[i])
	if tief > 0.0 and tief < 3.0:
		t.origin.y -= tief
	return t


## Belegte Stellen aller Container (Stützpunkte im 3-m-Raster), damit sich keine zwei durchdringen
var _belegt := {}
var _doppelt := 0
func _platz_frei(t: Transform3D, lang: float) -> bool:
	for lx: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for lz: float in [-0.8, 0.8]:
			var q := t * Vector3(lx * (lang * 0.5 - 0.4), 1.4, lz)
			var z := Vector3i((q / 3.0).floor())
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					for dz in range(-1, 2):
						for o: Array in _belegt.get(z + Vector3i(dx, dy, dz), []):
							# liegt der Punkt im anderen Container?
							var l: Vector3 = (o[0] as Transform3D).affine_inverse() * q
							if absf(l.x) < float(o[1]) * 0.5 and absf(l.z) < 1.2 and l.y > 0.1 and l.y < 2.6:
								return false
	return true


func _belegen(t: Transform3D, lang: float) -> void:
	for k in 5:
		var q := t * Vector3((k - 2) * lang * 0.24, 1.4, 0.0)
		_belegt.get_or_add(Vector3i((q / 3.0).floor()), []).append([t, lang])


func _nehmen(t: Transform3D, lang: float) -> bool:
	if not _neben_fahrbahn(t):
		return false
	if not _platz_frei(t, lang):
		_doppelt += 1
		return false
	_belegen(t, lang)
	return true


func _setze(nm: String, lagen: Array) -> void:
	for t0: Transform3D in lagen:
		var t := _unter_fahrbahn(t0)
		var v: int = NAMEN[nm]
		if v < 5:
			v = v if rng.randf() < 0.6 else ([3, 0, 1][rng.randi() % 3] if v != 2 else 4)
		put("cont%d" % v, StilHafen.container(v), t, akz())


# ---------- Fischhalle: Glas- und Eisenhalle über der Straße (Tunnelabschnitt) ----------
func _fischhalle() -> void:
	var ids: Array[int] = []
	for i in T.N:
		if T.TUNNEL[i]:
			ids.append(i)
	if ids.size() < 8:
		return
	var b := StilMesh.new()
	var B := 14.4                    # halbe Breite der Halle
	var y0 := 6.4                    # Traufe
	var prof: Array[Vector2] = []
	for q in 13:
		var a := PI * q / 12.0
		prof.append(Vector2(-cos(a) * B, y0 + sin(a) * 6.2))
	var pk := func(i: int, o: Vector2) -> Vector3:
		var p := T.P[i] + T.normal_at(i) * o.x
		return Vector3(p.x, T.H[i] + o.y, p.y)
	var letzte := ids[0]
	var acc := 0.0
	var takt := 0
	_portal(b, ids[0], -1.0, pk, prof)
	_portal(b, ids[-1], 1.0, pk, prof)
	for n in range(1, ids.size()):
		acc += T.P[ids[n]].distance_to(T.P[ids[n - 1]])
		if acc < 5.4 and n < ids.size() - 1:
			continue
		acc = 0.0
		takt += 1
		var i0 := letzte
		var i1 := ids[n]
		letzte = i1
		# Eisenbogen
		b.set_col(Color("1c8f86"))
		for q in 12:
			b.tube(pk.call(i1, prof[q]), pk.call(i1, prof[q + 1]), 0.24, 0.24, 7, false)
			b.tube(pk.call(i1, prof[q] * Vector2(0.93, 1.0) - Vector2(0, 0.75)), pk.call(i1, prof[q + 1] * Vector2(0.93, 1.0) - Vector2(0, 0.75)), 0.13, 0.13, 5, false)
			b.tube(pk.call(i1, prof[q]), pk.call(i1, prof[q + 1] * Vector2(0.93, 1.0) - Vector2(0, 0.75)), 0.08, 0.08, 4, false)
		for sg: float in [-1.0, 1.0]:
			b.tube(pk.call(i1, Vector2(sg * B, -0.3)), pk.call(i1, Vector2(sg * B, y0)), 0.34, 0.28, 10)
			b.set_col(Color("ffc233"))
			b.tube(pk.call(i1, Vector2(sg * B, y0 - 0.5)), pk.call(i1, Vector2(sg * B, y0)), 0.42, 0.5, 10)
			b.set_col(Color("1c8f86"))
			# Zierbogen mit Lampe
			b.tube(pk.call(i1, Vector2(sg * B, y0 - 1.8)), pk.call(i1, Vector2(sg * (B - 2.6), y0 - 0.2)), 0.1, 0.1, 5, false)
			b.set_col(Color("ffe2a0"), StilMesh.NEON, 2.6)
			b.ball(pk.call(i1, Vector2(sg * (B - 2.6), y0 - 0.75)), Vector3(0.34, 0.42, 0.34), 9, 7)
		# Dachhaut: bunte Streifen am Rand, Mitte offen mit Pfetten (Licht fällt auf die Straße)
		for q in 12:
			b.set_col(Color("1c8f86"))
			b.tube(pk.call(i0, prof[q]), pk.call(i1, prof[q]), 0.1, 0.1, 5, false)
			if q in [5, 6] or (takt % 3 == 0 and q in [3, 4, 7, 8]):
				continue
			var c := Color("fff6e4") if (takt + q) % 2 == 0 else (Color("f2674a") if q in [0, 1, 10, 11] else Color("bfe9ee"))
			b.set_col(c)
			var m: Vector2 = (prof[q] + prof[q + 1]) * 0.5 - Vector2(0, 6.0)
			var p0: Vector3 = pk.call(i0, prof[q] + Vector2(0, 0.15))
			var p1: Vector3 = pk.call(i1, prof[q] + Vector2(0, 0.15))
			var p2: Vector3 = pk.call(i1, prof[q + 1] + Vector2(0, 0.15))
			var p3: Vector3 = pk.call(i0, prof[q + 1] + Vector2(0, 0.15))
			var nn := (p1 - p0).cross(p3 - p0).normalized()
			b.quad(p0, p1, p2, p3, nn if nn.y > 0.0 or absf(nn.y) < 0.01 else -nn)
			if m.y < -99.0:
				continue
		# Rückwand mit Rundfenstern über den Ständen
		for sg: float in [-1.0, 1.0]:
			var n3 := T.normal_at(i1) * -sg
			b.set_col(Color("c9573f") if takt % 2 == 0 else Color("bd4f39"))
			b.quad(pk.call(i0, Vector2(sg * B, -0.5)), pk.call(i1, Vector2(sg * B, -0.5)), pk.call(i1, Vector2(sg * B, 3.4)), pk.call(i0, Vector2(sg * B, 3.4)), Vector3(n3.x, 0, n3.y))
			b.set_col(Color("fff6e4"))
			b.tube(pk.call(i0, Vector2(sg * B, 3.45)), pk.call(i1, Vector2(sg * B, 3.45)), 0.22, 0.22, 6, false)
			b.set_col(Color.WHITE, StilMesh.GLAS, rng.randf())
			b.quad(pk.call(i0, Vector2(sg * B, 3.7)), pk.call(i1, Vector2(sg * B, 3.7)), pk.call(i1, Vector2(sg * B, 6.2)), pk.call(i0, Vector2(sg * B, 6.2)), Vector3(n3.x, 0, n3.y))
			# Pflaster zwischen Straße und Wand
			b.set_col(Color("c98d72") if takt % 2 == 0 else Color("b97d64"))
			b.quad(pk.call(i0, Vector2(sg * (T.hw - 0.2), -0.03)), pk.call(i1, Vector2(sg * (T.hw - 0.2), -0.03)), pk.call(i1, Vector2(sg * B, -0.03)), pk.call(i0, Vector2(sg * B, -0.03)), Vector3.UP)
			# Bordkante an der Streckenwand
			b.set_col(Color("fff6e4") if takt % 2 == 0 else Color("f2674a"))
			b.quad(pk.call(i0, Vector2(sg * 9.9, 0.0)), pk.call(i1, Vector2(sg * 9.9, 0.0)), pk.call(i1, Vector2(sg * 9.9, 0.7)), pk.call(i0, Vector2(sg * 9.9, 0.7)), Vector3(n3.x, 0, n3.y))
			b.quad(pk.call(i0, Vector2(sg * 9.9, 0.7)), pk.call(i1, Vector2(sg * 9.9, 0.7)), pk.call(i1, Vector2(sg * 10.25, 0.7)), pk.call(i0, Vector2(sg * 10.25, 0.7)), Vector3.UP)
			# Stände und Leute
			var im := (i0 + i1) / 2
			var n2 := T.normal_at(im) * sg
			var pp := T.P[im] + n2 * 11.7
			if D.road_clear(pp) > -1.2:
				if takt % 2 == 0:
					put("kram8", StilHafen.kram(8), xf_n(pp, T.H[im], n2, Vector3(0.9, 0.9, 0.9)), akz())
				else:
					put("kram%d" % [1, 7, 3][takt / 2 % 3], StilHafen.kram([1, 7, 3][takt / 2 % 3]), xf_n(pp + n2 * 0.8, T.H[im], n2), akz())
					for q in 3:
						_fans(pp + T.normal_at(im).orthogonal() * (q - 1.0) * 1.1 - n2 * 0.5, T.H[im], n2)
		# Hängende Fischschilder
		if takt % 4 == 2:
			var z := T.P[i1]
			var f := Vector2(cos(T.TA[i1]), sin(T.TA[i1]))
			put("hschild", _hallenschild(), xf_n(z, T.H[i1] + 9.3, f), akz())
	var mi := MeshInstance3D.new()
	mi.mesh = b.done()
	mi.add_to_group("dressing")
	race.add_child(mi)
	for i in range(0, ids.size(), 3):
		D.placed.append([T.P[ids[i]], B + 0.5])


## Schaugiebel der Fischhalle; sg = Richtung nach außen entlang der Strecke
func _portal(b: StilMesh, i: int, sg: float, pk: Callable, prof: Array[Vector2]) -> void:
	var f := Vector2(cos(T.TA[i]), sin(T.TA[i])) * sg
	var v := Vector3(f.x, 0, f.y)
	for q in 12:
		var a := prof[q]
		var e := prof[q + 1]
		b.set_col(Color("c9573f"))
		var a2 := Vector2(a.x * 1.12, a.y + 2.2)
		var e2 := Vector2(e.x * 1.12, e.y + 2.2)
		b.quad(pk.call(i, a) + v * 0.5, pk.call(i, e) + v * 0.5, pk.call(i, e2) + v * 0.5, pk.call(i, a2) + v * 0.5, v)
		b.quad(pk.call(i, a2) + v * 0.5, pk.call(i, e2) + v * 0.5, pk.call(i, e2) - v * 0.7, pk.call(i, a2) - v * 0.7, Vector3.UP)
		b.set_col(Color("fff6e4"))
		b.tube(pk.call(i, a) + v * 0.55, pk.call(i, e) + v * 0.55, 0.3, 0.3, 7, false)
		b.tube(pk.call(i, a2) + v * 0.4, pk.call(i, e2) + v * 0.4, 0.36, 0.36, 7, false)
		b.set_col([Color("ffc233"), Color("fff6e4")][q % 2], StilMesh.NEON, 2.2)
		b.ball(pk.call(i, (a + a2) * 0.5) + v * 0.65, Vector3(0.26, 0.26, 0.26), 7, 5)
	for s: float in [-1.0, 1.0]:
		for q in 5:
			b.set_col(Color("c9573f") if q % 2 == 0 else Color("fff6e4"))
			b.tube(pk.call(i, Vector2(s * 15.4, -0.5 + q * 1.95)) + v * 0.2, pk.call(i, Vector2(s * 15.4, 1.45 + q * 1.95)) + v * 0.2, 1.15, 1.15, 10)
		b.set_col(Color("5cc2a4"))
		var sp: Vector3 = pk.call(i, Vector2(s * 15.4, 9.2)) + v * 0.2
		b.tube(sp, sp + Vector3(0, 3.6, 0), 1.45, 0.05, 10)
	var x := Vector3.UP.cross(-v)
	b.m = Transform3D(Basis(x, Vector3.UP, -v), pk.call(i, Vector2(0, 0)))
	b.set_col(Color("223a6b"))
	b.box(Vector3(0, 13.9, -1.0), Vector3(15.0, 2.5, 0.5), 0.2, true)
	b.set_col(Color("ffc233"))
	b.box(Vector3(0, 13.9, -0.9), Vector3(15.6, 3.0, 0.4), 0.2, true)
	b.set_col(Color("fff6e4"), StilMesh.NEON, 1.8)
	StilHaus.schrift(b, "FISCHHALLE", Vector3(0, 13.9, -1.28), 1.9)
	b.m = Transform3D.IDENTITY


func _hallenschild() -> ArrayMesh:
	return StilHafen._hol("hschild", func(b: StilMesh) -> void:
		for sx: float in [-1.0, 1.0]:
			b.set_col(Color("3d4a63"))
			b.tube(Vector3(sx * 1.6, 0.6, 0), Vector3(sx * 1.6, 3.0, 0), 0.05, 0.05, 5, false)
		b.set_col(Color.WHITE, StilMesh.AKZENT)
		b.ball(Vector3(0.2, 0, 0), Vector3(2.4, 0.95, 0.35), 18, 10)
		b.tri(Vector3(-1.9, 0, 0), Vector3(-3.4, 1.0, 0), Vector3(-2.9, 0, 0), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
		b.tri(Vector3(-1.9, 0, 0), Vector3(-3.4, -1.0, 0), Vector3(-2.9, 0, 0), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
		b.set_col(Color("fff6e4"))
		for sz: float in [-1.0, 1.0]:
			b.ball(Vector3(1.6, 0.25, sz * 0.26), Vector3(0.25, 0.25, 0.1), 10, 7)
			b.set_col(Color("1c2233"))
			b.ball(Vector3(1.65, 0.25, sz * 0.34), Vector3(0.12, 0.13, 0.06), 8, 5)
			b.set_col(Color("fff6e4"))
	)


# ---------- Speicherstadt ----------
func _sp(v: int) -> Dictionary:
	return StilHafen.speicher(v)


func _gi(v: int) -> Dictionary:
	return StilHafen.giebel(v)


const BUNT := ["ffd9a8", "8fc7d9", "ff9c8a", "ffe08f", "fff1da", "9fd3b0", "f2a7b8", "f7b267", "b9c7ee"]
func _bunt() -> Color:
	var c := Color(BUNT[rng.randi() % BUNT.size()])
	return Color(c.r, c.g, c.b, (rng.randi() % 8 + 0.5) / 8.0)


func _speicherstadt() -> void:
	for side: float in [-1.0, 1.0]:
		zeile(T, side, "gebaeude", _sp, StilHafen.SPEICHER_N, geh)
	# Reihe am Fleet, Front zum Hafenbecken
	var x := 158.0
	var v := 0
	while x < 262.0:
		var h := _sp(v % StilHafen.SPEICHER_N)
		v += 1
		var c := Vector2(x + h.w * 0.5, 321.0)
		x += h.w
		if D.road_clear(c + Vector2(0, h.d)) < 1.0 or D.road_clear(c) < 1.0:
			continue
		put(h.key, h.mesh, xf_n(c, 1.2, Vector2(0, 1)), hausfarbe())
		D.placed.append([c + Vector2(0, h.d * 0.5), 7.0])
	# weitere Speicher auf der Halbinsel, zwei Reihen hinter der Straße
	for ri in 3:
		for side: float in [-1.0, 1.0]:
			var s := 590.0
			while s < 850.0:
				var i := T.idx_at(s)
				var h := _sp(rng.randi() % StilHafen.SPEICHER_N) if ri < 2 else _gi(rng.randi() % StilHafen.GIEBEL_N)
				s += h.w + 0.8
				var n := T.normal_at(i) * side
				var c := T.P[i] + n * (15.5 + ri * 19.0 + (4.0 if T.TUNNEL[i] else 12.0))
				var m: Vector2 = c + n * h.d * 0.5
				if im_wasser(m + n * 8.0) or im_wasser(m - n * 6.0) or im_wasser(m) or not frei(m, 6.4, 6.5):
					continue
				put(h.key, h.mesh, xf_n(c, hoehe(m) - 0.1, n), hausfarbe() if ri < 2 else _bunt())
				D.placed.append([m, 6.4])


# ---------- Wahrzeichen ----------
func _grosses() -> void:
	# Wellenhaus geradeaus in der Flugrichtung der Kanone
	put("welle", StilHafen.wellenhaus(), xf(Vector2(322, 412), 1.0, 0.0), Color(0.8, 0.35, 0.25, 0.1))
	# Hafenrad
	var m := Vector2(52, 92)
	var y := hoehe(m)
	var yaw := 0.72
	put("radg", StilHafen.radgestell(), xf(m, y, yaw), Color())
	put("rad", StilHafen.rad(), xf(m, y + StilHafen.RAD_R + 5.0, yaw), Color(0.0, 0.0, 0.12, 0.0), mat(1))
	for k in 16:
		put("gondel", StilHafen.gondel(), xf(m, y + StilHafen.RAD_R + 5.0, yaw), Color(k / 16.0, StilHafen.RAD_R, 0.12, (k % 8 + 0.5) / 8.0), mat(2))
	# Buden rund ums Rad
	for k in 11:
		var a := k * TAU / 11.0
		var p := m + Vector2(cos(a), sin(a)) * 27.0
		if D.road_clear(p) < 3.0:
			continue
		put("kram8", StilHafen.kram(8), xf_n(p, hoehe(p), Vector2(cos(a), sin(a))), akz())
		for q in 4:
			var p2 := p - Vector2(cos(a), sin(a)).rotated(rng.randf_range(-0.1, 0.1)) * rng.randf_range(2.0, 5.0)
			_fans(p2, hoehe(p2), Vector2(cos(a), sin(a)))
	# Anker am Kai
	put("kram4", StilHafen.kram(4), xf(Vector2(330, 160), hoehe(Vector2(330, 160)), 0.6, 1.3))
	# Tanks
	var n := 0
	for q: Array in [[Vector2(-160, 40), 0], [Vector2(-168, 70), 1], [Vector2(-150, 262), 2], [Vector2(-152, 292), 0], [Vector2(-190, 52), 2], [Vector2(-180, 280), 1], [Vector2(-140, 205), 1], [Vector2(-168, 190), 0], [Vector2(-150, 340), 0], [Vector2(-155, 372), 1]]:
		var p: Vector2 = q[0]
		if not frei(p, 12.5, 14.0):
			continue
		n += 1
		put("tank%d" % q[1], StilHafen.tank(q[1]), xf(p, hoehe(p) - 0.2, rng.randf() * TAU))
		D.placed.append([p, 12.5])
	# Leuchtturm auf der Mole
	for k in 46:
		var t := k / 45.0
		var p := Vector2(396 + t * 92.0, 334 + sin(t * 2.4) * 16.0)
		for q in 2:
			var o := Vector2(rng.randf_range(-3, 3), (q * 2 - 1) * rng.randf_range(2.0, 6.0))
			put("fels%d" % ((k + q) % 3), StilNatur.fels((k + q) % 3), xf(p + o, SEE + 0.1, rng.randf() * TAU, rng.randf_range(2.0, 3.0)))
		if k % 2 == 0:
			put("mole", _molenstein(), xf(p, SEE + 0.3, -cos(t * 2.4) * 0.38))
	var lt := Vector2(490, 345)
	for k in 14:
		var a := k * 2.4
		put("fels%d" % (k % 3), StilNatur.fels(k % 3), xf(lt + Vector2(cos(a), sin(a)) * (6.0 + k * 0.5), SEE + 0.2, a, 3.4))
	put("leucht", StilNatur.leuchtturm(), xf(lt, SEE + 2.4, PI, 1.0))
	put("molenkopf", _molenkopf(), xf(lt, SEE, 0.0))
	# Windpark draußen
	for k in 9:
		var p := Vector2(720 + (k % 3) * 120 + (k / 3) * 30, -60 + (k / 3) * 190 + (k % 3) * 40)
		put("wmast", StilHafen.windmast(), xf(p, SEE, PI * 0.5))
		put("rotor", StilHafen.rotor(), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(p.x - 4.2, SEE + 62.6, p.y)), Color(rng.randf(), 0, rng.randf_range(0.7, 1.0), 0), mat(1))


func _molenstein() -> ArrayMesh:
	return StilHafen._hol("mole", func(b: StilMesh) -> void:
		b.set_col(Color("e0d6c6"))
		b.box(Vector3(0, 0.6, 0), Vector3(4.6, 3.6, 5.0), 0.2)
	)


func _molenkopf() -> ArrayMesh:
	return StilHafen._hol("molenkopf", func(b: StilMesh) -> void:
		b.set_col(Color("e0d6c6"))
		b.lathe(Vector3(0, -4, 0), [Vector2(9.5, 0), Vector2(8.8, 6.0), Vector2(8.4, 6.4), Vector2(0, 6.4)], 24)
		b.box(Vector3(-7.5, 1.0, 0), Vector3(9.0, 2.8, 8.0), 0.2)
	)


# ---------- Schiffe ----------
func _beladen(c: Vector2, yaw: float, voll: float) -> void:
	var bs := Basis(Vector3.UP, yaw)
	for bay in 5:
		for r in 6:
			var lv := int(rng.randf_range(1.0, 5.6) * voll)
			var y := SEE + 8.2
			for l in lv:
				var v := [0, 1, 2, 3, 4, 5][rng.randi() % 6] as int
				var o := bs * Vector3(-27.9 + bay * 13.4, 0, (r - 2.5) * 2.62)
				put("cont%d" % v, StilHafen.container(v), Transform3D(bs, Vector3(c.x + o.x, y, c.y + o.z)), akz())
				y += 2.9


func _schiffe() -> void:
	# Kreuzfahrtschiff geradeaus hinter der Startgeraden
	put("kreuz", StilHafen.kreuzfahrer(), xf(Vector2(231, -72), SEE, PI * 0.5), Color())
	# Frachter unter den Containerbrücken
	put("frachter0", StilHafen.frachter(0), xf(Vector2(88, 219), SEE, 0.0))
	_beladen(Vector2(88, 219), 0.0, 1.0)
	put("frachter1", StilHafen.frachter(1), xf(Vector2(357, 94), SEE, -PI * 0.5))
	_beladen(Vector2(357, 94), -PI * 0.5, 1.0)
	# einer läuft weit draußen
	put("frachter2", StilHafen.frachter(2), xf(Vector2(610, 60), SEE, 1.9))
	_beladen(Vector2(610, 60), 1.9, 1.0)
	# Dreimaster vor der Speicherstadt
	put("windj", StilHafen.windjammer(), xf(Vector2(208, 305), SEE, PI), Color(0, 0, 0, 0.05))
	# Schlepper, Löschboote mit Fontänen links und rechts vom Kanonenflug
	for q: Array in [[Vector2(362, 266), 2.6, true], [Vector2(228, 268), 0.5, true], [Vector2(425, 240), 1.2, true], [Vector2(60, 262), 0.2, false], [Vector2(420, 60), 1.8, false]]:
		put("schlepper", StilHafen.schlepper(), xf(q[0], SEE, q[1]), Color(rng.randf(), 0.03, 1, 0), mat(11))
		if q[2]:
			put("font", StilHafen.fontaene(), xf(q[0], SEE, q[1]), Color(rng.randf(), 0, 1, 0), mat(10), false)
	# Fischerboote an den Kais, Segler draußen
	for q in 11:
		var p := Vector2(32.0, 222.0 + q * 10.2)
		put("boot%d" % (1 + q % 2), StilNatur.boot(1 + q % 2), xf(p, SEE, rng.randf_range(-0.1, 0.1), 1.35), Color(rng.randf(), 0.0, 1.0, rng.randf()), Stil.leben_mat(5))
	for q in 8:
		var p := Vector2(42.0 + q * 10.5, 332.0)
		put("boot%d" % (1 + (q + 1) % 2), StilNatur.boot(1 + (q + 1) % 2), xf(p, SEE, PI * 0.5 + rng.randf_range(-0.1, 0.1), 1.35), Color(rng.randf(), 0.0, 1.0, rng.randf()), Stil.leben_mat(5))
	for q in 26:
		var p := Vector2(rng.randf_range(440, 760), rng.randf_range(-200, 540))
		if p.distance_to(Vector2(610, 60)) < 75.0 or p.distance_to(Vector2(490, 345)) < 30.0:
			continue
		put("boot0", StilNatur.boot(0), xf(p, SEE, rng.randf() * TAU, rng.randf_range(1.3, 1.9)), Color(rng.randf(), 0.0, 1.0, rng.randf()), Stil.leben_mat(5))
	# Fahrwasser: Bojen, Pfahlgruppen
	for q in 7:
		for sz in 2:
			put("boje%d" % sz, StilHafen.boje(sz), xf(Vector2(400 + q * 34, 246 + sz * 50 + q * 2), SEE, 0, 1.2), Color(rng.randf(), 0.09, 1, 0), mat(11))
	for p: Vector2 in [Vector2(325, 236), Vector2(256, 246), Vector2(256, 306), Vector2(330, 308), Vector2(345, 232), Vector2(20 + 130, 214), Vector2(140, 331)]:
		if im_wasser(p):
			put("kram12", StilHafen.kram(12), xf(p, SEE + 0.4, rng.randf() * TAU))
			put("pelikan", StilHafen.pelikan(), xf(p, SEE + 4.0, rng.randf() * TAU, 1.3), _tier(), mat(7), true, 240.0)


# ---------- Kräne und fahrende Lasten ----------
func _bruecke(p: Vector2, n: Vector2, hoch: bool, farbe: float) -> void:
	var y := hoehe(p)
	put("sts%s" % hoch, StilHafen.bruecke(hoch), xf_n(p, y, n), Color(0, 0, 0, farbe))
	if not hoch:
		put("katze", StilHafen.katze(true), xf_n(p + n * 17.0, y + 32.0, n), Color(rng.randf(), 13.0, 0.32, rng.randf()), mat(3))


func _kraene() -> void:
	for q: Array in [[46.0, false, 0.06], [80.0, false, 0.2], [114.0, true, 0.06]]:
		_bruecke(Vector2(q[0], 199.5), Vector2(0, 1), q[1], q[2])
	for q: Array in [[56.0, false, 0.2], [90.0, false, 0.32], [124.0, false, 0.06]]:
		_bruecke(Vector2(336.5, q[0]), Vector2(1, 0), q[1], q[2])
	# am Kreuzfahrtkai und an der Halbinsel, Ausleger oben
	_bruecke(Vector2(206.5, 24), Vector2(1, 0), true, 0.32)
	# Transportwagen mit Containern auf festen Runden
	for q: Array in [[Vector2(88, 180), 0.0, 44.0, 4], [Vector2(318, 95), PI * 0.5, 38.0, 4], [Vector2(192, -60), PI * 0.5, 60.0, 4]]:
		var c: Vector2 = q[0]
		var ok := true
		var f := Vector2(cos(q[1]), -sin(q[1]))
		for a: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			if D.road_clear(c + f * (q[2] + 12.0) * a) < 7.0:
				ok = false
		if not ok:
			print("STIL Hafen: Wagenrunde entfällt ", c)
			continue
		for k in int(q[3]):
			put("wagen", StilHafen.wagen(), xf(c, hoehe(c) + 0.05, q[1]), Color(k / float(q[3]), q[2], 5.5, rng.randf()), mat(4))


# ---------- Geordnete Containerfelder mit Stapelkränen ----------
func _lager() -> void:
	for q: Array in [[Vector2(20, 142), 0.0, 4, 6], [Vector2(80, 142), 0.0, 3, 6], [Vector2(-10, 60), 0.0, 2, 6], [Vector2(292, 74), PI * 0.5, 4, 6], [Vector2(190, 90), PI * 0.5, 3, 6], [Vector2(-10, 250), PI * 0.5, 5, 6], [Vector2(20, 372), 0.0, 1, 6], [Vector2(110, -70), 0.0, 5, 6], [Vector2(20, -72), 0.0, 5, 6], [Vector2(-70, -66), 0.0, 4, 6], [Vector2(165, -110), PI * 0.5, 4, 6], [Vector2(60, 455), 0.0, 5, 6], [Vector2(-40, 480), 0.0, 5, 6], [Vector2(135, 440), PI * 0.5, 3, 6]]:
		var c: Vector2 = q[0]
		var yaw: float = q[1]
		var f := Vector2(cos(yaw), -sin(yaw))
		var n := Vector2(-f.y, f.x)
		var spalten: int = q[2]
		var reihen: int = q[3]
		var gebaut := 0
		for a in spalten:
			for r in reihen:
				var p := c + f * (a - (spalten - 1) * 0.5) * 13.0 + n * (r - (reihen - 1) * 0.5) * 2.75
				if D.road_clear(p + f * 6.2) < 3.0 or D.road_clear(p - f * 6.2) < 3.0 or not D._free(p, 1.0, 0.0) or im_wasser(p + f * 8.0) or im_wasser(p - f * 8.0):
					continue
				var y := minf(hoehe(p + f * 6.0), hoehe(p - f * 6.0)) - 0.06
				if absf(hoehe(p + f * 6.0) - hoehe(p - f * 6.0)) > 1.2:
					continue
				if not _platz_frei(xf(p, y, yaw), 12.2) or not _platz_frei(xf(p, y + 2.9, yaw), 12.2):
					_doppelt += 1
					continue
				_belegen(xf(p, y, yaw), 12.2)
				gebaut += 1
				var farb := akz()
				for l in 1 + rng.randi() % 4:
					if rng.randf() < 0.5:
						farb = akz()
					var v := rng.randi() % 6
					put("cont%d" % v, StilHafen.container(v), xf(p, y, yaw + rng.randf_range(-0.008, 0.008)), farb)
					y += 2.9
				if D.road_clear(p) < 16.0:
					Solids.add(race, p, f, 6.1, 1.2, y - 14.0, y)
		if gebaut > spalten * reihen * 0.6:
			D.placed.append([c, maxf(spalten * 6.5, reihen * 1.4)])
			# Stapelkran überspannt die Reihen
			var pc := c + f * rng.randf_range(-0.3, 0.3) * spalten * 13.0
			if D.road_clear(pc + n * 14.0) > 2.0 and D.road_clear(pc - n * 14.0) > 2.0 and D._free(pc + n * 13.0, 0.5, 0.0):
				var t := xf(pc, hoehe(pc), yaw + PI * 0.5)
				put("rtg", StilHafen.portal(23.0), t, akz())


# ---------- Bodenmarkierungen ----------
func _markierungen() -> void:
	print("STIL Hafen: Container ausgelassen (Platz belegt) ", _doppelt)
	var b := StilMesh.new()
	var st := func(a: Vector2, e: Vector2, br: float, c: Color) -> void:
		var L := a.distance_to(e)
		var f := (e - a) / L
		var n := Vector2(-f.y, f.x) * br * 0.5
		var k := maxi(1, int(L / 3.0))
		for q in k:
			var p0 := a + f * L * q / k
			var p1 := a + f * L * (q + 1) / k
			if D.road_clear(p0) < 0.2 or D.road_clear(p1) < 0.2 or im_wasser(p0) or im_wasser(p1):
				continue
			b.set_col(c)
			var y0 := hoehe(p0) + 0.05
			var y1 := hoehe(p1) + 0.05
			b.quad(Vector3(p0.x - n.x, y0, p0.y - n.y), Vector3(p1.x - n.x, y1, p1.y - n.y), Vector3(p1.x + n.x, y1, p1.y + n.y), Vector3(p0.x + n.x, y0, p0.y + n.y), Vector3.UP)
	var gelb := Color("ffc233")
	var weiss := Color("fffaf0")
	# Kranschienen
	for z: float in [190.5, 205.5]:
		st.call(Vector2(26, z), Vector2(148, z), 0.5, Color("5a6274"))
	for x: float in [327.5, 342.5]:
		st.call(Vector2(x, 40), Vector2(x, 150), 0.5, Color("5a6274"))
	# Fahrspuren der Wagen
	for q: Array in [[Vector2(88, 180), Vector2(1, 0), 50.0], [Vector2(318, 95), Vector2(0, 1), 44.0], [Vector2(192, -60), Vector2(0, 1), 66.0]]:
		var c: Vector2 = q[0]
		var f: Vector2 = q[1]
		var n := Vector2(-f.y, f.x)
		for o: float in [-7.2, -2.8, 2.8, 7.2]:
			st.call(c + n * o - f * q[2], c + n * o + f * q[2], 0.22, weiss)
	# Schraffuren an den Seiten der Strecke im Kaigelände
	var s := 0.0
	while s < T.L:
		var i := T.idx_at(s)
		s += 34.0
		for side: float in [-1.0, 1.0]:
			if bnd(i, side) != "kai" or Scenery.pit_zone(T, i, side):
				continue
			var n := T.normal_at(i) * side
			var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
			for q in 6:
				var p := T.P[i] + n * 28.0 + f * (q * 1.6 - 4.0)
				st.call(p, p + n * 4.5 + f * 2.5, 0.45, gelb)
			st.call(T.P[i] + n * 27.6 - f * 5.0, T.P[i] + n * 27.6 + f * 6.0, 0.3, gelb)
			st.call(T.P[i] + n * 33.0 - f * 2.5, T.P[i] + n * 33.0 + f * 8.5, 0.3, gelb)
	if not b.v.is_empty():
		var mi := MeshInstance3D.new()
		mi.mesh = b.done()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_to_group("dressing")
		race.add_child(mi)


# ---------- Start, Zuschauer ----------
func _start() -> void:
	for q: Array in [[8.0, 1.0], [40.0, 1.0], [72.0, 1.0], [T.L - 26.0, 1.0], [160.0, -1.0], [905.0, 1.0], [960.0, -1.0], [340.0, 1.0]]:
		_tribuene(q[0], q[1], 30.0, 5)
	# Speicher hinter der Boxengasse
	if T.pit != null:
		var pit := T.pit
		var u := 6.0
		while u < pit.L - 6.0:
			var i := pit.idx_at(u)
			var h := _gi(rng.randi() % StilHafen.GIEBEL_N)
			var n := pit.normal_at(i) * T.pit_side
			var c := pit.P[i] + n * (Track.PIT_HW + 1.6 + 9.5)
			u += h.w
			var f := Vector2(cos(pit.TA[i]), sin(pit.TA[i]))
			if not D._fp_ok(c + n * h.d * 0.5, f, n, h.w, h.d) or not D._free(c + n * h.d * 0.5, 3.0, 0.0):
				continue
			put(h.key, h.mesh, xf_n(c, pit.H[i], n), _bunt())
			D.placed.append([c + n * h.d * 0.5, 4.5])
	# Banner und Leute entlang des Kaigeländes
	var s := 0.0
	while s < T.L:
		var i := T.idx_at(s)
		s += 3.1
		for side: float in [-1.0, 1.0]:
			if bnd(i, side) != "kai" or Scenery.pit_zone(T, i, side) or T.GAP[i]:
				continue
			var n := T.normal_at(i) * side
			var p := T.P[i] + n * (wand(T, i, side) + 0.6)
			if D.road_clear(p) < 0.0 or im_wasser(p) or not D._free(p, 0.6, 0.0):
				continue
			put("kram9", StilHafen.kram(9), xf_n(p, hoehe(p), n), akz(), null, true, 260.0)
			if rng.randf() < 0.5:
				for q in 1 + rng.randi() % 3:
					var p2 := p + n * rng.randf_range(0.8, 2.2) + n.orthogonal() * rng.randf_range(-1.4, 1.4)
					_fans(p2, hoehe(p2), n)
	_ketten(772.0, 835.0, 15.0, 8.4, false)
	_laternen(false, 28.0)


# ---------- Hafenkram neben der Strecke ----------
func _kaikram() -> void:
	var s := 4.0
	while s < T.L:
		var i := T.idx_at(s)
		s += rng.randf_range(3.0, 7.0)
		for side: float in [-1.0, 1.0]:
			if Scenery.pit_zone(T, i, side) or T.GAP[i] or T.TUNNEL[i] or T.H[i] > 4.9:
				continue
			var bt := bnd(i, side)
			if bt in ["gebaeude", "bande", "leitplanke"]:
				continue
			var n := T.normal_at(i) * side
			var p := T.P[i] + n * (wand(T, i, side) + rng.randf_range(3.5, 13.0))
			if bt == "offen":
				p = T.P[i] + n * rng.randf_range(16.0, 26.0)
			if D.road_clear(p) < 2.5 or im_wasser(p) or im_wasser(p + n * 2.0) or not D._free(p, 2.2, 0.0):
				continue
			var v: int = [1, 2, 3, 5, 6, 7, 11, 11, 10, 1][rng.randi() % 10]
			put("kram%d" % v, StilHafen.kram(v), xf(p, hoehe(p), rng.randf() * TAU, rng.randf_range(1.0, 1.25)), akz(), null, true, 300.0)
			D.placed.append([p, 1.6])
	# entlang aller Kaikanten
	for e in range(2, WASSER.size() - 3):
		var a := WASSER[e]
		var b := WASSER[e + 1]
		var f := (b - a).normalized()
		var n := Vector2(-f.y, f.x)
		if im_wasser((a + b) * 0.5 + n):
			n = -n
		var u := 5.0
		while u < a.distance_to(b) - 4.0:
			var p := a + f * u + n * rng.randf_range(4.6, 8.0)
			u += rng.randf_range(5.0, 12.0)
			if D.road_clear(p) < 2.0 or not D._free(p, 0.6, 0.0):
				continue
			var v: int = [1, 2, 3, 5, 7, 11, 10][rng.randi() % 7]
			put("kram%d" % v, StilHafen.kram(v), xf(p, hoehe(p) + 0.05, rng.randf() * TAU, 1.15), akz(), null, true, 300.0)


# ---------- Tiere ----------
func _robben(c: Vector2, y: float, r: Vector2, anzahl: int, yaw: float) -> void:
	for k in anzahl:
		var o := Vector2(rng.randf_range(-r.x, r.x), rng.randf_range(-r.y, r.y))
		if k > 0:
			o = Vector2(-r.x + 2.0 * r.x * (k + 0.5) / anzahl, rng.randf_range(-r.y, r.y))
		var p := c + o.rotated(-yaw)
		put("robbe%d" % (k % 3), StilHafen.robbe(k % 3), xf(p, y, rng.randf() * TAU, rng.randf_range(1.25, 1.7)), _tier(), mat(5), true, 320.0)


func _tiere() -> void:
	# Robbenpontons: neben der Kanonenrampe, im Kanal, vor der Speicherstadt
	for q: Array in [[Vector2(323, 190), PI * 0.5], [Vector2(323, 212), PI * 0.5], [Vector2(322, 282), 0.2], [Vector2(279, 272), -0.2], [Vector2(40, 214.5), 0.0], [Vector2(152, 300), 0.4], [Vector2(405, 300), 0.8]]:
		var c: Vector2 = q[0]
		if not im_wasser(c):
			continue
		put("kram13", StilHafen.kram(13), xf(c, SEE + 0.15, q[1]), Color())
		_robben(c, SEE + 0.55, Vector2(4.6, 2.1), 6, q[1])
		for k in 3:
			var p := c + Vector2(rng.randf_range(-8, 8), rng.randf_range(-8, 8))
			if im_wasser(p):
				put("robbes", StilHafen.robbe(k), xf(p, SEE, 0.0, 1.4), Color(rng.randf(), rng.randf_range(2.0, 4.0), rng.randf_range(0.8, 1.3), 0), mat(6), false, 260.0)
	# auf den Molensteinen
	for k in 9:
		var t := (k + 0.5) / 9.0
		put("robbe%d" % (k % 3), StilHafen.robbe(k % 3), xf(Vector2(396 + t * 86.0, 334 + sin(t * 2.4) * 16.0), SEE + 2.7, rng.randf() * TAU, 1.7), _tier(), mat(5), true, 360.0)
	# Pelikane fliegen in Ketten über Becken und Strecke
	for q: Array in [[Vector2(300, 262), 60.0, 16.0, 0.22], [Vector2(120, 270), 48.0, 21.0, 0.2], [Vector2(70, 20), 60.0, 24.0, 0.18], [Vector2(-70, 230), 55.0, 23.0, 0.2], [Vector2(230, 130), 50.0, 25.0, 0.19]]:
		var a := rng.randf()
		for k in 6:
			put("pelflug", StilHafen.pelikan_flug(), xf(q[0], q[2] + absf(k - 2.5) * 0.5, 0.0, 1.5), Color(fposmod(a + k * 0.011, 1.0), float(q[1]) + absf(k - 2.5) * 1.6, q[3], a), mat(8), true)
	# Möwen
	for k in 46:
		var i := T.idx_at(rng.randf() * T.L)
		var p := T.P[i] + Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40))
		if k > 34:
			p = Vector2(rng.randf_range(40, 380), rng.randf_range(215, 310))
		put("moewe", StilNatur.moewe(), xf(p, maxf(T.H[i], 0.0) + rng.randf_range(10.0, 22.0), 0.0, rng.randf_range(1.1, 1.7)), Color(rng.randf(), rng.randf_range(8.0, 26.0), rng.randf_range(0.25, 0.5), 0), Stil.leben_mat(1), true)
	# Wale draußen, einer nah am Kanal
	for q: Array in [[Vector2(455, 215), 0.1, 0.4], [Vector2(560, 400), 0.55, 2.2], [Vector2(480, 20), 0.8, 1.2]]:
		put("wal", StilHafen.wal(), xf(q[0], SEE, q[2], 1.25), Color(q[1], 0, 1.0, 0), mat(9))
	for k in 9:
		put("delfin", StilNatur.delfin(), xf(Vector2(415 + (k % 3) * 2.2 + (k / 3) * 40, 180 + (k % 3) * 2.5 + (k / 3) * 30), SEE, 0.5 + k / 3, 1.4), Color(fposmod((k / 3) * 0.37 + (k % 3) * 0.035, 1.0), 9.0, 1.4, 0), Stil.leben_mat(4))


# ---------- Bunte Hafenstadt an den Hängen ringsum ----------
func _stadt_am_hang() -> void:
	var y := -330.0
	var n := 0
	while y < 700.0:
		var x := -420.0
		while x < 250.0:
			var p := Vector2(x, y) + Vector2(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.0, 2.0))
			x += 11.0
			var d := D.road_dist(p)
			if d > 1e4:
				d = S.dist_at(p.x, p.y)
			if D.road_clear(p) < 24.0 or im_wasser(p) or kai_abstand(p) < 16.0 or Rect2(-60, 20, 340, 330).has_point(p):
				continue
			# nah nur vereinzelt (dort liegt das Hafengelände), zum Hang hin dicht
			var rand := _randabstand(p)
			if rand < 62.0 or rand > 250.0 or rng.randf() > (0.92 if rand < 170.0 else 0.6):
				continue
			var h0 := hoehe(p)
			if h0 < 0.0 or absf(hoehe(p + Vector2(5, 0)) - hoehe(p - Vector2(5, 0))) > 5.0:
				continue
			var h := _gi(rng.randi() % StilHafen.GIEBEL_N) if rng.randf() < 0.85 else _sp(rng.randi() % StilHafen.SPEICHER_N)
			if not D._free(p, 4.6, 0.0):
				continue
			# Front zur Strecke
			var nr: Array = T.nearest(p)
			var zu := (p - T.P[nr[0]]).normalized()
			var c: Vector2 = p - zu * h.d * 0.5
			put(h.key, h.mesh, xf_n(c, minf(h0, hoehe(c)) + 0.2, zu), _bunt() if str(h.key).contains("gi") else hausfarbe())
			D.placed.append([p, 4.6])
			n += 1
		y += 17.0
	print("STIL Hafen Häuser am Hang ", n)


func _randabstand(p: Vector2) -> float:
	return T.P[T.nearest(p)[0]].distance_to(p)


# ---------- Bäume, Büsche, Felsen ----------
func _umland() -> void:
	for t in 5200:
		var p := Vector2(rng.randf_range(-480, 260), rng.randf_range(-400, 780))
		if D.road_clear(p) < 6.0 or im_wasser(p) or kai_abstand(p) < 9.0:
			continue
		var h := hoehe(p)
		var weit := S.dist_at(p.x, p.y)
		var gruen := S.mask_at(p.x, p.y).r < 0.4
		if h < -0.5 or not D._free(p, 1.4, 0.0) or (not gruen and rng.randf() < 0.93):
			continue
		var r := rng.randf()
		if r < 0.5:
			put("baum%d" % (t % 3), _hafenbaum(t % 3), xf(p, h - 0.1, r * 80.0, rng.randf_range(0.9, 1.7)))
			D.placed.append([p, 1.6])
			if weit < 45.0:
				Solids.post(race, Vector3(p.x, h, p.y), 0.4, 6.0)
		elif r < 0.9:
			put("busch%d" % (t % 4), StilNatur.busch(t % 4), xf(p, h - 0.15, r * 80.0, rng.randf_range(0.9, 2.2)))
		else:
			put("fels%d" % (t % 3), StilNatur.fels(t % 3), xf(p, h - 0.4, r * 60.0, rng.randf_range(0.7, 1.8)))


## Laubbaum ohne Lichterkette, drei Grüntöne
func _hafenbaum(v: int) -> ArrayMesh:
	return StilHafen._hol("baum%d" % v, func(b: StilMesh) -> void:
		var r := StilHafen._rng(610 + v)
		b.set_col(Color("8a5f42"))
		b.tube(Vector3(0, -0.4, 0), Vector3(0.1, 3.0, 0), 0.3, 0.18, 8)
		var gr: Color = [Color("4fae4a"), Color("7cc24a"), Color("3a9a5c")][v]
		var nz := FastNoiseLite.new()
		nz.seed = 19 + v
		for k in 6:
			var a := k * 1.25
			var p := Vector3(cos(a) * 1.15, 3.9 + sin(k * 2.0) * 0.5, sin(a) * 1.15) if k > 0 else Vector3(0, 5.2, 0)
			b.set_col(gr.lightened(r.randf() * 0.2), StilMesh.LAUB)
			b.ball(p, Vector3(1.5, 1.3, 1.5), 11, 7, func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 60.0 + Vector3(k * 9, 0, 0)) * 0.3)
	)


# ---------- Hindernisse: gleiche Bewegung, neue Modelle ----------
func _hindernisse() -> void:
	if not is_instance_valid(race):
		return
	for n: Node in race.get_children():
		if n.is_in_group("obstacle_zug") or n.is_in_group("obstacle_kran"):
			for c in n.get_children():
				if c is Node3D:
					c.visible = false
			var mi := MeshInstance3D.new()
			mi.mesh = StilHafen.zug() if n.is_in_group("obstacle_zug") else StilHafen.kranlast()
			n.add_child(mi)
	for o: Dictionary in T.layout.get("obstacles", []):
		var i := T.idx_at(float(o["at"]) * T.L)
		var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
		var n := T.normal_at(i)
		if o["kind"] == "kran":
			var mi := MeshInstance3D.new()
			mi.mesh = StilHafen.werftkran()
			mi.transform = xf_n(T.P[i], T.H[i], f)
			mi.add_to_group("dressing")
			race.add_child(mi)
			for sg: float in [-1.0, 1.0]:
				Solids.add(race, T.P[i] + n * sg * 28.0, f, 9.0, 1.2, T.H[i] - 2.0, T.H[i] + 22.0)
		else:
			_gleise(i, f, n)


func _gleise(i: int, f: Vector2, n: Vector2) -> void:
	var b := StilMesh.new()
	var y := 0.035
	for q in 46:
		var l := -30.0 + q * 1.3
		if absf(l) < T.hw + 0.2:
			continue
		b.set_col(Color("9a6a48"))
		b.box(Vector3(0, y, l), Vector3(2.6, 0.1, 0.4))
	for sg: float in [-1.0, 1.0]:
		b.set_col(Color("5a6274"))
		b.box(Vector3(sg * 0.75, y + 0.03, 0), Vector3(0.14, 0.12, 60.0))
	var mi := MeshInstance3D.new()
	mi.mesh = b.done()
	mi.transform = xf_n(T.P[i], T.H[i], n)
	mi.add_to_group("dressing")
	race.add_child(mi)
