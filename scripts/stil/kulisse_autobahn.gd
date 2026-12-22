class_name KulisseAutobahn
extends StilKulisse
## Autobahnkreuz im stilisierten Look: Hügelland aus bunten Feldern, Fluss unter Schrägseil- und Bogenbrücke,
## Eisenbahnviadukt, Windräder, Höfe, Baustelle, Sternentunnel und Rastplatz. Bauteile: stil_land.gd.
## gelaende_formen() formt das Gelände (Aufruf aus scenery.gd), _strecke() stellt alles auf.

const WASSER := -1.6
const ZELLE := 60.0
const BAHN_Z := -76.0        # Eisenbahn läuft parallel zur Startgeraden
const BAHN_Y := 12.5
const BAHN_X := Vector2(-430.0, 640.0)
const VIADUKT := [[232.0, 540.0], [1286.0, 1356.0]]      # Abschnitte der Hauptstrecke auf Stützen (m)
const VIA_AST := [0.42, 0.80]                            # Rastplatz-Ast über den Fluss (Anteil seiner Länge)
const PYLON := [288.0, 342.0]
const BOGEN := [1292.0, 1350.0]

# Feldarten: 0 Weide, 1 Raps, 2 Weizen, 3 Lavendel, 4 Mais, 5 Tulpen, 6 Sonnenblumen, 7 Weinreben
static var f_org := Vector2.ZERO
static var f_nx := 0
static var f_nz := 0
static var f_dat := PackedFloat32Array()
static var f_tex: ImageTexture
static var fluss := PackedVector3Array()      # x, z, halbe Breite


static func stil() -> Dictionary:
	return {
		"pal": {
			"wand": ["fff6e6", "ffe9c9", "fbd9b0", "f7c7a0", "ffffff", "f3e2b8", "e9efe0", "ffdcc4"],
			"akzent": ["e23b36", "ffc52e", "f2709c", "fff6e6", "ff8a2b", "2a9fc4", "3aa655", "7b4fd0"],
			"holz": "b27a4a", "stein": "eac9a0",
		},
		"geh": 2.4,
		"gelaende_mat": KulisseAutobahn.boden_mat,
		"lade": {
			"tipps": ["Der Bergpfad umgeht den Sternentunnel. Er ist kürzer, aber nur eine Spur breit.", "In der Baustelle schwenkt ein Kran über die Strecke. Achte auf seinen Schatten.", "Im Gegenverkehr gilt: früh ausweichen. Camper und Laster bremsen nicht.", "Am Rastplatz führt eine zweite Spur an der Tankstelle vorbei."],
			"farbe": ["1f4a2c", "ffc52e"],
		},
	}


# =====================================================================
#                              GELÄNDE
# =====================================================================
static func _fluss_bauen(T: Track) -> void:
	var m := T.P[T.idx_at(1322.0)]
	var q: Array = [[760, -60, 15], [560, 30, 15], [420, 78, 14], [320, 92, 13], [246, 92, 13], [190, 78, 12], [138, 72, 12], [100, 92, 15], [84, 140, 24], [80, 195, 32], [66, 245, 27], [38, 268, 15],
		[m.x, m.y, 11], [m.x - 32.0, m.y - 6.0, 11], [-80, 268, 13], [-140, 285, 18], [-220, 300, 20], [-330, 285, 18], [-560, 330, 20]]
	fluss.clear()
	for i in q.size() - 1:
		var a: Array = q[maxi(i - 1, 0)]
		var b: Array = q[i]
		var c: Array = q[i + 1]
		var d: Array = q[mini(i + 2, q.size() - 1)]
		var n := maxi(2, int(Vector2(b[0], b[1]).distance_to(Vector2(c[0], c[1])) / 7.0))
		for k in n:
			var t := float(k) / n
			fluss.append(Vector3(cubic_interpolate(b[0], c[0], a[0], d[0], t), cubic_interpolate(b[1], c[1], a[1], d[1], t), lerpf(b[2], c[2], smoothstep(0.0, 1.0, t))))


static func fluss_abstand(p: Vector2) -> float:      # negativ = im Wasser
	var d := 1e9
	for f in fluss:
		d = minf(d, Vector2(f.x, f.y).distance_to(p) - f.z)
	return d


static func _felder_bauen(s: Scenery) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	f_org = Vector2(s.x0, s.z0)
	f_nx = int(ceilf(s.nx * Scenery.CELL / ZELLE)) + 1
	f_nz = int(ceilf(s.nz * Scenery.CELL / ZELLE)) + 1
	f_dat.resize(f_nx * f_nz * 4)
	for z in f_nz:
		for x in f_nx:
			var o := (z * f_nx + x) * 4
			f_dat[o] = f_org.x + (x + 0.5 + r.randf_range(-0.3, 0.3)) * ZELLE
			f_dat[o + 1] = f_org.y + (z + 0.5 + r.randf_range(-0.3, 0.3)) * ZELLE
			# Nachbarfelder sollen sich unterscheiden
			var art := 0
			for v in 8:
				art = [0, 0, 1, 1, 2, 2, 3, 3, 4, 5, 6, 6, 7, 0][r.randi() % 14]
				if (x == 0 or f_dat[o - 2] != art) and (z == 0 or f_dat[o - f_nx * 4 + 2] != art):
					break
			f_dat[o + 2] = art
			f_dat[o + 3] = [0.0, 0.35, 0.9, 1.4, 1.95, 2.6][r.randi() % 6]
	f_tex = ImageTexture.create_from_image(Image.create_from_data(f_nx, f_nz, false, Image.FORMAT_RGBAF, f_dat.to_byte_array()))


## [Feldart, Reihenrichtung, Abstand zur Feldgrenze]
static func feld_an(p: Vector2) -> Array:
	var zx := floori((p.x - f_org.x) / ZELLE)
	var zz := floori((p.y - f_org.y) / ZELLE)
	var d1 := 1e9
	var d2 := 1e9
	var a := 0
	var b := 0
	for y in range(-1, 2):
		for x in range(-1, 2):
			var o := (clampi(zz + y, 0, f_nz - 1) * f_nx + clampi(zx + x, 0, f_nx - 1)) * 4
			var d := Vector2(f_dat[o], f_dat[o + 1]).distance_to(p)
			if d < d1:
				d2 = d1
				b = a
				d1 = d
				a = o
			elif d < d2:
				d2 = d
				b = o
	var ca := Vector2(f_dat[a], f_dat[a + 1])
	var cb := Vector2(f_dat[b], f_dat[b + 1])
	return [int(f_dat[a + 2]), f_dat[a + 3], ((ca + cb) * 0.5 - p).dot((cb - ca).normalized())]


## Lage des Rastplatz-Asts und der Fläche daneben
static func _rast(T: Track) -> Track:
	for b in T.branches:
		if b.title == "Rastplatz" or str(b.kind) == "alternativ":
			return b
	return null


static func gelaende_formen(s: Scenery) -> void:
	var T := s.T
	_fluss_bauen(T)
	_felder_bauen(s)
	var C := Scenery.CELL
	var cnt := s.nx * s.nz
	# 1. Brückenabschnitte: Damm durch flaches Tal ersetzen
	var dv := PackedFloat32Array()
	dv.resize(cnt)
	dv.fill(1e6)
	var wv := PackedFloat32Array()
	wv.resize(cnt)
	var pkt: Array = []      # [Ort, Gewicht]
	for v: Array in VIADUKT:
		for i in range(T.idx_at(v[0]), T.idx_at(v[1]), 3):
			pkt.append([T.P[i], smoothstep(v[0], v[0] + 12.0, T.SS[i]) * (1.0 - smoothstep(v[1] - 12.0, v[1], T.SS[i]))])
	var ast := _rast(T)
	if ast != null:
		for i in range(0, ast.N, 3):
			var u := ast.SS[i] / ast.L
			if u > VIA_AST[0] and u < VIA_AST[1]:
				pkt.append([ast.P[i], smoothstep(VIA_AST[0], VIA_AST[0] + 0.07, u) * (1.0 - smoothstep(VIA_AST[1] - 0.07, VIA_AST[1], u))])
	var rc := int(92.0 / C)
	for q: Array in pkt:
		var p: Vector2 = q[0]
		var cx := int(roundf((p.x - s.x0) / C))
		var cz := int(roundf((p.y - s.z0) / C))
		for z in range(maxi(0, cz - rc), mini(s.nz, cz + rc + 1)):
			var dz := s.z0 + z * C - p.y
			for x in range(maxi(0, cx - rc), mini(s.nx, cx + rc + 1)):
				var dx := s.x0 + x * C - p.x
				var d := sqrt(dx * dx + dz * dz)
				var k := z * s.nx + x
				if d < dv[k]:
					dv[k] = d
					wv[k] = q[1]
	for k in cnt:
		if dv[k] > 100.0 or s.dist[k] > 1e5:
			continue
		var w := wv[k] * (1.0 - smoothstep(1.5, 24.0, dv[k] - s.dist[k])) * (1.0 - smoothstep(72.0, 92.0, dv[k]))
		var tief: float = s.nlow[k] if s.nlow[k] < 1e5 else s.nh[k]
		if w > 0.0 and tief > 0.8:
			var b := lerpf(tief, s.avg_h, smoothstep(Scenery.REACH - 45.0, Scenery.REACH, s.dist[k]))
			s.hgt[k] -= maxf(0.0, b - 0.4) * w
	# 2. Flussbett
	var fd := PackedFloat32Array()
	fd.resize(cnt)
	fd.fill(1e6)
	rc = int(58.0 / C)
	for f in fluss:
		var cx := int(roundf((f.x - s.x0) / C))
		var cz := int(roundf((f.y - s.z0) / C))
		for z in range(maxi(0, cz - rc), mini(s.nz, cz + rc + 1)):
			var dz := s.z0 + z * C - f.y
			for x in range(maxi(0, cx - rc), mini(s.nx, cx + rc + 1)):
				var dx := s.x0 + x * C - f.x
				var k := z * s.nx + x
				var d := sqrt(dx * dx + dz * dz) - f.z
				if d < fd[k]:
					fd[k] = d
	var rast: Rect2 = rast_flaeche(T)
	var bau0 := T.SS[T.idx_at(738.0)]
	for z in s.nz:
		var wz := s.z0 + z * C
		for x in s.nx:
			var k := z * s.nx + x
			var wx := s.x0 + x * C
			var h := s.hgt[k]
			if fd[k] < 55.0:
				var cap := (-1.9 - minf(-fd[k], 9.0) * 0.32) if fd[k] < 0.0 else (-1.9 + fd[k] * 0.24 + fd[k] * fd[k] * 0.008)
				h = minf(h, cap)
			# 3. Bahntrasse: Einschnitt durch die Hügel
			var bd := absf(wz - BAHN_Z)
			if bd < 60.0 and wx > BAHN_X.x and wx < BAHN_X.y:
				h = minf(h, BAHN_Y - 0.9 + maxf(0.0, bd - 4.5) * 0.85)
			s.hgt[k] = h
			var d := s.dist[k]
			var feld := smoothstep(16.0, 19.0, d) * smoothstep(5.0, 9.0, fd[k]) * smoothstep(7.0, 10.0, bd)
			var sand := 1.0 - smoothstep(-0.2, 2.6, fd[k])
			var bau := 0.0
			var pl := 0.0
			var p := Vector2(wx, wz)
			if rast.has_point(p):
				pl = 1.0
				feld = 0.0
			elif rast.grow(8.0).has_point(p):
				feld = 0.0
			if wx > 150.0 and wx < 290.0 and wz > 215.0 and wz < 345.0:
				bau = smoothstep(46.0, 34.0, absf(wx - 222.0 - (wz - 280.0) * 0.12)) * smoothstep(218.0, 232.0, wz) * smoothstep(342.0, 326.0, wz)
				feld *= 1.0 - bau
			s.mask[k] = Color(pl, sand, feld, bau)


## Fläche des Rastplatzes: westlich des Rastplatz-Asts, vor der Brücke
static func rast_flaeche(T: Track) -> Rect2:
	var ast := _rast(T)
	if ast == null:
		return Rect2()
	var a := ast.P[ast.idx_at(ast.L * 0.2)]
	return Rect2(a.x - 68.0, a.y - 44.0, 62.0, 52.0)


static func boden_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stil/gelaende_land.gdshader")
	m.set_shader_parameter("noise_a", Stil.rausch())
	m.set_shader_parameter("felder", f_tex)
	m.set_shader_parameter("f_org", f_org)
	m.set_shader_parameter("f_zelle", ZELLE)
	m.set_shader_parameter("f_n", Vector2i(f_nx, f_nz))
	m.set_shader_parameter("nacht", 1.0 if Stil.nacht else 0.0)
	return m


# =====================================================================
#                              AUFSTELLEN
# =====================================================================
func _strecke() -> void:
	for g in ["skirts", "bridge_pillars"]:
		D._hide(g)
	var t0 := Time.get_ticks_msec()
	_wasser()
	_gabelungen()
	_bruecken()
	_tunnel()
	_baustelle()
	_rastplatz()
	_startgerade()
	_schilder()
	_leitpfosten()
	_licht()
	_eisenbahn()
	_felsen()
	_windpark()
	_hoefe()
	_tiere()
	_fruechte()
	_baeume()
	_randstreifen()
	_himmel()
	for k in leb:
		_leben_setzen(leb[k])
	if OS.get_environment("SOLCHK") != "":
		_spur_pruefen()
	print("STIL autobahn Leben ", leb.size(), " in ", Time.get_ticks_msec() - t0, " ms")


## Test (SOLCHK=1): ragt ein aufgestelltes Teil mit seinem Fuß in eine Fahrspur?
func _spur_pruefen() -> void:
	var n := 0
	for k: String in sets:
		if k.begins_with("sbr") or k.begins_with("portal") or k.begins_with("kette") or k.begins_with("wimpel") or k.begins_with("widerlager") or k.begins_with("ballon") or k.begins_with("viadukt") or k.begins_with("tor"):
			continue      # überspannen die Strecke absichtlich
		var ab: AABB = (sets[k][0] as Mesh).get_aabb()
		for q: Array in sets[k][1]:
			var x: Transform3D = q[0]
			for e: Vector2 in [Vector2(0.5, 0.5), Vector2(0.06, 0.06), Vector2(0.94, 0.06), Vector2(0.06, 0.94), Vector2(0.94, 0.94), Vector2(0.5, 0.06), Vector2(0.5, 0.94), Vector2(0.06, 0.5), Vector2(0.94, 0.5)]:
				var w := x * Vector3(ab.position.x + ab.size.x * e.x, 0.0, ab.position.z + ab.size.z * e.y)
				var p := Vector2(w.x, w.z)
				var hit := false
				for o: Track in T.paths():
					var i: int = o.nearest(p)[0]
					var rel := p - o.P[i]
					if absf(rel.dot(o.normal_at(i))) < o.hw - 0.3 and absf(rel.dot(Vector2(cos(o.TA[i]), sin(o.TA[i])))) < 3.0 and absf(w.y - o.H[i]) < 1.2:
						hit = true
				if hit:
					n += 1
					print("SPUR ", k, " bei ", Vector2i(p))
					break
	print("SPUR Teile auf der Fahrbahn: ", n)


# ---------- Helfer ----------
var leb := {}      # Schlüssel -> [Mesh, Items, Art, Schatten, Sichtweite, Bewegungsraum]
static var _lm := {}


static func leben_mat(a: int) -> ShaderMaterial:
	var key := "%d%s" % [a, Stil.nacht]
	if not _lm.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/stil/leben_land.gdshader")
		m.set_shader_parameter("art", a)
		m.set_shader_parameter("nacht", 1.0 if Stil.nacht else 0.0)
		m.set_shader_parameter("akzent", Stil._lin(Stil.palette("akzent")))
		_lm[key] = m
	return _lm[key]


## Bewegtes Teil. raum = wie weit es sich höchstens vom Standort entfernt (sonst verschwindet es am Bildrand)
func lebt(key: String, mesh: Mesh, x: Transform3D, cu: Color, a: int, raum: float, weit := 0.0, schatten := true) -> void:
	var kk := "%s|%d|%d|%d" % [key, a, floori(x.origin.x / 144.0), floori(x.origin.z / 144.0)]
	if not leb.has(kk):
		leb[kk] = [mesh, [], a, schatten, weit, raum]
	leb[kk][1].append([x, cu])


func _leben_setzen(q: Array) -> void:
	var mi := Stil._multi(race, q[0], q[1], leben_mat(q[2]))
	mi.custom_aabb = mi.multimesh.get_aabb().grow(q[5])
	mi.visibility_range_end = q[4]
	if not q[3]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func h_an(p: Vector2) -> float:
	return S.height(p.x, p.y)


func hang(p: Vector2, r: float = 2.0) -> float:
	return absf(h_an(p + Vector2(r, 0)) - h_an(p - Vector2(r, 0))) + absf(h_an(p + Vector2(0, r)) - h_an(p - Vector2(0, r)))


func richt(i: int) -> Vector2:
	return Vector2(cos(T.TA[i]), sin(T.TA[i]))


## Fahrzeug/Tier: vorne +X in Richtung f
func xf_f(p: Vector2, y: float, f: Vector2, s: float = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -atan2(f.y, f.x)).scaled(Vector3.ONE * s), Vector3(p.x, y, p.y))


func frei(p: Vector2, r: float, strasse: float = 1.0) -> bool:
	return D.road_clear(p) > r + strasse and D._free(p, r, 0.0) and absf(p.y - BAHN_Z) > r + 4.0


func platz(p: Vector2, r: float) -> void:
	D.placed.append([p, r])


func welt(b: StilMesh, schatten := true) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = b.done()
	mi.add_to_group("dressing")
	if not schatten:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	race.add_child(mi)


func _haus_an(v: int) -> Dictionary:
	var h := StilLand.haus(v)
	h["key"] = "lh%d" % v
	return h


# ---------- Wasser ----------
func _wasser() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := fluss.size()
	var l: Array[Vector3] = []
	var r: Array[Vector3] = []
	for i in n:
		var a := fluss[maxi(i - 1, 0)]
		var b := fluss[mini(i + 1, n - 1)]
		var f := Vector2(b.x - a.x, b.y - a.y).normalized()
		var w := fluss[i].z + 5.0
		l.append(Vector3(fluss[i].x + f.y * w, WASSER, fluss[i].y - f.x * w))
		r.append(Vector3(fluss[i].x - f.y * w, WASSER, fluss[i].y + f.x * w))
	st.set_normal(Vector3.UP)
	for i in n - 1:
		for v: Vector3 in [l[i], l[i + 1], r[i], r[i], l[i + 1], r[i + 1]]:
			st.set_uv(Vector2(v.x, v.z) * 0.05)
			st.add_vertex(v)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Stil.wasser()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("water")
	race.add_child(mi)
	# Ufer: Schilf, Steine, Enten
	for k in range(0, n):
		for sg: float in [-1.0, 1.0]:
			var e := l[k] if sg < 0 else r[k]
			var c := Vector2(fluss[k].x, fluss[k].y)
			var aus := (Vector2(e.x, e.z) - c).normalized()
			for q in 3:
				var p := c + aus * (fluss[k].z + rng.randf_range(-0.6, 1.8)) + Vector2(-aus.y, aus.x) * rng.randf_range(-3, 3)
				if D.road_clear(p) < -4.0 and D.road_dist(p) < 9.0 or S.dist_at(p.x, p.y) > 220.0:
					continue
				if D.road_clear(p) < 0.5 and _ueber(p) < 3.0:      # nur unter hohen Brücken darf es unter der Fahrbahn wachsen
					continue
				if rng.randf() < 0.62:
					put("halm7", StilLand.halm(7), xf(p, h_an(p) - 0.1, rng.randf() * TAU, rng.randf_range(0.8, 1.25)), akz(), null, false, 230.0)
				elif rng.randf() < 0.5:
					put("fels%d" % (k % 3), StilNatur.fels(k % 3), xf(p, h_an(p) - 0.15, rng.randf() * TAU, rng.randf_range(0.35, 0.95)))
		if k % 3 == 0 and S.dist_at(fluss[k].x, fluss[k].y) < 130.0:
			var c := Vector2(fluss[k].x, fluss[k].y) + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3))
			var ra := rng.randf_range(1.6, maxf(2.0, fluss[k].z - 6.0))
			var ph := rng.randf()
			var te := rng.randf_range(0.12, 0.25)
			for q in 2 + rng.randi() % 5:
				var v := 0 if q == 0 else (1 if q == 1 else 2)
				lebt("ente%d" % v, StilLand.ente(v), xf(c, WASSER, 0.0, 1.35), Color(fposmod(ph - q * 0.75 / (TAU * ra), 1.0), ra, te, 0), 8, ra + 2.0, 170.0)


## Wie hoch die nächste Fahrbahn über dem Gelände liegt
func _ueber(p: Vector2) -> float:
	var best := 1e9
	var h := 0.0
	for o: Track in T.paths():
		var i: int = o.nearest(p)[0]
		var d := o.P[i].distance_to(p)
		if d < best:
			best = d
			h = o.H[i]
	return h - h_an(p)


# ---------- Brücken ----------
## Höhe der Fahrbahn unter einem Punkt, wenn dort ein tieferer Streckenteil liegt (sonst -99)
func _unten(p: Vector2, h: float, r: float) -> bool:
	for o: Track in T.paths():
		for i in range(0, o.N, 2):
			if h - o.H[i] > 3.5 and o.P[i].distance_to(p) < o.hw + r:
				return true
	return false


func _deck(pth: Track, i0: int, i1: int, pfeiler: float) -> void:
	var b := StilMesh.new()
	var naechst := pth.SS[i0] + 9.0
	for i in range(i0, i1):
		if pth.GAP[i] or pth.GAP[i + 1]:
			continue
		for sg: float in [-1.0, 1.0]:
			var q: Array = []
			for j: int in [i, i + 1]:
				var e: float = (pth.WL[j] if sg < 0.0 else pth.WR[j]) + 0.75
				var n := pth.normal_at(j) * sg
				var P := func(lat: float, y: float) -> Vector3: return Vector3(pth.P[j].x + n.x * lat, pth.H[j] + y, pth.P[j].y + n.y * lat)
				q.append([P.call(e, -0.25), P.call(e + 0.25, -0.05), P.call(e + 0.25, -0.55), P.call(e + 0.25, -0.95), P.call(e - 0.5, -1.0), P.call(e * 0.5, -2.5), P.call(0.0, -2.5), P.call(pth.hw - 0.5, -0.3)])
			var n3 := Vector3(pth.normal_at(i).x, 0, pth.normal_at(i).y) * sg
			for v: Array in [[7, 0, Vector3.UP, "d9cbb8"], [0, 1, Vector3.UP, "fff6e6"], [1, 2, n3, "fff6e6"], [2, 3, n3, "ff8a2b"], [3, 4, Vector3.DOWN, "e8dcc8"], [4, 5, (n3 + Vector3.DOWN).normalized(), "efe3cf"], [5, 6, Vector3.DOWN, "dccfba"]]:
				b.set_col(Color(v[3]))
				b.quad(q[0][v[0]], q[1][v[0]], q[1][v[1]], q[0][v[1]], v[2])
		if pth.SS[i] >= naechst:
			naechst = pth.SS[i] + pfeiler
			var c := pth.P[i]
			var h := pth.H[i] - 2.4
			if _unten(c, h + 2.4, 3.5):
				naechst = pth.SS[i] + 4.0
				continue
			var u := h_an(c)
			if u < h - 0.8:      # Y-Stütze
				var n := pth.normal_at(i)
				b.set_col(Color("fff1dc"))
				var f := Vector3(c.x, minf(u, WASSER) - 2.5, c.y)
				var kn := Vector3(c.x, lerpf(u, h, 0.35), c.y)
				b.tube(f, kn, 1.25, 1.0, 14, false)
				var br := pth.hw * 0.62
				for sg: float in [-1.0, 1.0]:
					b.tube(kn - Vector3(0, 0.4, 0), Vector3(c.x + n.x * br * sg, h + 0.1, c.y + n.y * br * sg), 0.85, 0.7, 12, false)
				b.ball(kn - Vector3(0, 0.1, 0), Vector3(1.05, 0.9, 1.05), 14, 8)
				b.set_col(Color("ff8a2b"))
				b.tube(Vector3(c.x, u + 0.6, c.y), Vector3(c.x, u + 1.1, c.y), 1.3, 1.29, 14, false)
	welt(b)
	# Widerlager
	for e: int in [i0, i1]:
		var n := pth.normal_at(e)
		var f := Vector2(cos(pth.TA[e]), sin(pth.TA[e]))
		if pth.H[e] < 1.2:
			continue
		var w := StilMesh.new()
		w.set_col(Color("eccfa8"))
		w.box(Vector3(0, -4.2, 0), Vector3((pth.hw + 4.4) * 2.0, 7.4, 2.6), 0.15)
		put("widerlager%d%.0f" % [e, pth.L], w.done(), xf_n(pth.P[e], pth.H[e], f))


func _bruecken() -> void:
	for v: Array in VIADUKT:
		_deck(T, T.idx_at(v[0]), T.idx_at(v[1]), 24.0)
	var ast := _rast(T)
	if ast != null:
		_deck(ast, ast.idx_at(ast.L * VIA_AST[0]), ast.idx_at(ast.L * VIA_AST[1]), 18.0)
	for s: float in PYLON:
		_pylon(s)
	_bogenbruecke()


## Schrägseilbrücke: A-Pylon über der Fahrbahn, Seilfächer zu beiden Fahrbahnkanten
func _pylon(s: float) -> void:
	var i := T.idx_at(s)
	var c := T.P[i]
	var n := T.normal_at(i)
	var H := 44.0
	var b := StilMesh.new()
	var y0 := T.H[i]
	var P := func(lat: float, y: float) -> Vector3: return Vector3(c.x + n.x * lat, y, c.y + n.y * lat)
	var fuss := 13.6
	for sg: float in [-1.0, 1.0]:
		b.set_col(Color("fffaf0"))
		var u := h_an(c + n * sg * fuss) - 3.0
		var knie: Vector3 = P.call(sg * fuss, y0 + 4.0)
		b.tube(P.call(sg * (fuss + 0.8), u), knie, 1.5, 1.2, 16)
		b.ball(knie, Vector3(1.22, 1.3, 1.22), 14, 9)
		b.tube(knie, P.call(sg * 0.9, y0 + H * 0.74), 1.2, 0.85, 16)
		b.set_col(Color("ff8a2b"))
		b.tube(P.call(sg * (fuss + 0.2), y0 + 1.6), P.call(sg * (fuss + 0.1), y0 + 2.6), 1.4, 1.36, 16, false)
	b.set_col(Color("fffaf0"))
	b.tube(P.call(0.0, y0 + H * 0.7), P.call(0.0, y0 + H), 1.35, 0.7, 16)
	b.set_col(Color("ff8a2b"))
	b.tube(P.call(0.0, y0 + H), P.call(0.0, y0 + H + 3.6), 0.72, 0.05, 14)
	for k in 3:
		b.tube(P.call(0.0, y0 + H * (0.78 + k * 0.07)), P.call(0.0, y0 + H * (0.79 + k * 0.07)), 1.32 - k * 0.15, 1.3 - k * 0.15, 16, false)
	b.set_col(Color("ff4a3a"), StilMesh.NEON, 3.0)
	b.ball(P.call(0.0, y0 + H + 3.7), Vector3(0.35, 0.4, 0.35), 8, 6)
	b.set_col(Color("fffaf0"))      # Querriegel unter der Fahrbahn
	b.tube(P.call(-fuss, y0 - 3.2), P.call(fuss, y0 - 3.2), 1.0, 1.0, 12)
	# Seile
	for k in 9:
		for r: float in [-1.0, 1.0]:
			var j := T.idx_at(s + r * (7.0 + k * 6.0))
			var yo := y0 + H * (0.72 + 0.027 * k)
			for sg: float in [-1.0, 1.0]:
				var e: float = (T.WL[j] if sg < 0.0 else T.WR[j]) + 0.85
				var m := T.normal_at(j) * sg
				var a := Vector3(T.P[j].x + m.x * e, T.H[j] - 0.2, T.P[j].y + m.y * e)
				b.set_col(Color("fff2d8") if k % 3 != 1 else Color("ffb45c"))
				b.tube(P.call(sg * 0.6, yo), a, 0.085, 0.085, 6, false)
				b.set_col(Color("3f5f78"))
				b.tube(a, a + Vector3(0, 0.9, 0), 0.16, 0.12, 7)
	welt(b)
	for sg: float in [-1.0, 1.0]:
		var p := c + n * sg * fuss
		Solids.post(race, Vector3(p.x, y0, p.y), 1.2, 6.0)


## Rote Stabbogenbrücke über den Fluss
func _bogenbruecke() -> void:
	var b := StilMesh.new()
	var s0: float = BOGEN[0]
	var s1: float = BOGEN[1]
	var n := 26
	var hoch := 13.5
	var weit := 0.0
	for i in range(T.idx_at(s0), T.idx_at(s1)):
		weit = maxf(weit, maxf(T.WL[i], T.WR[i]))
	var P := func(t: float, sg: float, y: float, rein: float) -> Vector3:
		var i := T.idx_at(lerpf(s0, s1, t))
		var e: float = minf(weit, 12.5) + 1.35 - rein
		var m := T.normal_at(i) * sg
		return Vector3(T.P[i].x + m.x * e, T.H[i] + y, T.P[i].y + m.y * e)
	var Y := func(t: float) -> float: return -1.6 + (hoch + 1.6) * (1.0 - pow(2.0 * t - 1.0, 2.0))
	for sg: float in [-1.0, 1.0]:
		for k in n:
			var t0 := float(k) / n
			var t1 := float(k + 1) / n
			var y0: float = Y.call(t0)
			var y1: float = Y.call(t1)
			b.set_col(Color("e2402f"), StilMesh.LACK)
			b.tube(P.call(t0, sg, y0, maxf(0.0, y0) * 0.17), P.call(t1, sg, y1, maxf(0.0, y1) * 0.17), 0.55, 0.55, 12, false)
			b.tube(P.call(t0, sg, y0 - 1.5, maxf(0.0, y0 - 1.5) * 0.17), P.call(t1, sg, y1 - 1.5, maxf(0.0, y1 - 1.5) * 0.17), 0.28, 0.28, 8, false)
			b.tube(P.call(t0, sg, y0, maxf(0.0, y0) * 0.17), P.call(t1, sg, y1 - 1.5, maxf(0.0, y1 - 1.5) * 0.17), 0.12, 0.12, 6, false)
			if k % 2 == 1 and y0 > 2.2:
				b.set_col(Color("fff2d8"))
				b.tube(P.call(t0, sg, y0 - 1.5, (y0 - 1.5) * 0.17), P.call(t0, sg, -0.1, 0.0), 0.075, 0.075, 6, false)
			b.set_col(Color("ffe2a8"), StilMesh.NEON, 2.0)
			b.ball(P.call(t0, sg, y0 + 0.62, maxf(0.0, y0) * 0.17), Vector3(0.14, 0.14, 0.14), 7, 5)
	b.set_col(Color("e2402f"), StilMesh.LACK)
	for k in range(6, n - 5, 2):
		var t := float(k) / n
		var y: float = Y.call(t)
		b.tube(P.call(t, -1.0, y, y * 0.17), P.call(t, 1.0, y, y * 0.17), 0.24, 0.24, 8, false)
		if k + 2 < n - 5:
			var t2 := float(k + 2) / n
			var y2: float = Y.call(t2)
			b.tube(P.call(t, -1.0, y, y * 0.17), P.call(t2, 1.0, y2, y2 * 0.17), 0.12, 0.12, 6, false)
			b.tube(P.call(t, 1.0, y, y * 0.17), P.call(t2, -1.0, y2, y2 * 0.17), 0.12, 0.12, 6, false)
	welt(b)


# ---------- Sternentunnel ----------
func _tunnel() -> void:
	var alt: Array = []
	for c in race.get_children():
		if c.is_in_group("tunnel"):
			alt.append(c)
	var arch := S._arch()
	for ids: Array in S._runs(T):
		if ids.size() < 3:
			continue
		var b := StilMesh.new()
		var r := StilNatur._rng(12)
		var naechst := 0.0
		for n in ids.size() - 1:
			var i0: int = ids[n]
			var i1: int = ids[n + 1]
			var nahe := S._other_near(T, i0)
			var t := float(n) / (ids.size() - 1)
			for sd: float in [-1.0, 1.0]:
				var f0 := S._ptp(T, i0, Vector2(sd * (T.hw - 0.3), -0.03))
				var f1 := S._ptp(T, i0, Vector2(sd * Scenery.TUN_W, -0.03))
				var f2 := S._ptp(T, i1, Vector2(sd * Scenery.TUN_W, -0.03))
				var f3 := S._ptp(T, i1, Vector2(sd * (T.hw - 0.3), -0.03))
				if nahe and S._opening(T, i0, (f0 + f2) * 0.5 + Vector3.UP * 0.5):
					continue
				b.set_col(Color("8d86b8"))
				b.quad(f0, f1, f2, f3, Vector3.UP)
			for q in arch.size() - 1:
				var p0 := S._ptp(T, i0, arch[q])
				var p1 := S._ptp(T, i0, arch[q + 1])
				var p2 := S._ptp(T, i1, arch[q + 1])
				var p3 := S._ptp(T, i1, arch[q])
				var m := (p0 + p2) * 0.5
				if nahe and S._opening(T, i0, m):
					continue
				var mitte := S._ptp(T, i0, Vector2(0, 3.5))
				var nn := (mitte - m).normalized()
				if arch[q].y < 0.1 or arch[q + 1].y < 0.1:
					# Wand: drei Farbbänder
					var fb := [Color("2b3f8f"), Color("ff8a2b"), Color("fff6e6"), Color("3a57b8")]
					var hh := [0.0, 1.0, 1.45, 1.75, 4.5]
					var sd := -1.0 if q == 0 else 1.0
					for k in 4:
						b.set_col(fb[k], StilMesh.NEON if k == 2 else StilMesh.MATT, 1.2)
						b.quad(S._ptp(T, i0, Vector2(sd * Scenery.TUN_W, hh[k])), S._ptp(T, i1, Vector2(sd * Scenery.TUN_W, hh[k])), S._ptp(T, i1, Vector2(sd * Scenery.TUN_W, hh[k + 1])), S._ptp(T, i0, Vector2(sd * Scenery.TUN_W, hh[k + 1])), nn)
				else:
					var tt := absf(float(q) - (arch.size() - 2) * 0.5) / 4.0
					b.set_col(Color("151a4a").lerp(Color("4a3a9e"), tt))
					b.quad(p0, p1, p2, p3, nn)
					for k in 2:      # Sterne
						var u := r.randf()
						var v := r.randf()
						var p := p0.lerp(p1, u).lerp(p3.lerp(p2, u), v) + nn * 0.08
						var g := r.randf_range(0.035, 0.11)
						b.set_col([Color("ffffff"), Color("ffe08a"), Color("9fd8ff")][r.randi() % 3], StilMesh.NEON, 3.2)
						b.ball(p, Vector3(g, g, g), 4, 3)
			# Leuchtbögen im Farbverlauf
			if T.SS[i0] >= naechst:
				naechst = T.SS[i0] + 7.0
				var f := Color("ff7a3c").lerp(Color("ff3f9a"), clampf(t * 2.0, 0, 1)).lerp(Color("3cc8ff"), clampf(t * 2.0 - 1.0, 0, 1))
				b.set_col(f, StilMesh.NEON, 3.2)
				for q in arch.size() - 1:
					var a := S._ptp(T, i0, arch[q] * Vector2(0.985, 0.985))
					var c := S._ptp(T, i0, arch[q + 1] * Vector2(0.985, 0.985))
					if not (nahe and S._opening(T, i0, (a + c) * 0.5)):
						b.tube(a, c, 0.11, 0.11, 6, false)
		welt(b, false)
		if not alt.is_empty():
			for c: Node3D in alt:
				if c is MeshInstance3D and c.material_override == S._rock_face_mat():
					c.visible = false      # Stirnwand: dafür _tunnelhuegel()
				elif c is MeshInstance3D:
					c.visible = false
		# Portale: Bogensteine und Name
		for e: int in [ids[0], ids[-1]]:
			var vor: bool = e == ids[0]
			var g := StilMesh.new()
			var f := richt(e) * (1.0 if vor else -1.0)
			for sd: float in [-1.0, 1.0]:
				g.set_col(Color("f6ddba"))
				for k in 5:
					g.set_col(Color("f6ddba") if k % 2 == 0 else Color("e6b98a"))
					g.box(Vector3(sd * (Scenery.TUN_W + 1.0), 0.45 + k * 0.92, -0.1), Vector3(2.0, 0.9, 2.2), 0.1, true)
			for k in 15:
				var a := PI * (k + 0.5) / 15
				g.set_col(Color("f6ddba") if k % 2 == 0 else Color("e6b98a"))
				var rx := Scenery.TUN_W + 1.0
				var ry := Scenery.TUN_H - 4.5 + 1.0
				var ta := Vector2(-sin(a) * rx, cos(a) * ry)
				g.m = Transform3D(Basis(Vector3(0, 0, 1), atan2(ta.y, ta.x)), Vector3(cos(a) * rx, 4.7 + sin(a) * ry, -0.1))
				g.box(Vector3.ZERO, Vector3(ta.length() * PI / 15.0 * 1.05, 2.0, 2.2), 0.12, true)
			g.m = Transform3D.IDENTITY
			g.set_col(Color("2b3f8f"))
			g.box(Vector3(0, 11.4, -0.4), Vector3(13.0, 2.2, 0.5), 0.2, true)
			g.set_col(Color("ffcf4a"), StilMesh.NEON, 2.2)
			StilLand._schrift(g, "STERNENTUNNEL", Vector3(0, 11.4, -0.75), 1.35, 11.4)
			g.set_col(Color("fff6e6"))
			for sx: float in [-6.7, 6.7]:
				g.lathe(Vector3(sx, 9.4, -0.3), [Vector2(0.5, 0), Vector2(0.5, 3.6), Vector2(0.75, 3.8), Vector2(0, 4.6)], 12)
			put("portal%d" % e, g.done(), xf_n(T.P[e], T.H[e], f))
			_tunnelhuegel(e, ids, f)


## Am Portal ist das Gelände ausgeschnitten: Hügelkappe mit Felsstirn darüberlegen, damit niemand in den Berg hineinsieht
func _tunnelhuegel(e: int, ids: Array, f: Vector2) -> void:
	const TIEF := 21
	const BREIT := 17
	const M := 1.9
	var q := T.normal_at(e)
	var w := Scenery.TUN_W + 2.6
	var ho := T.H[e]
	var P := func(a: int, k: int) -> Vector3:      # a = quer, k = in den Berg hinein
		var lat := (a - BREIT) * M
		var tief := maxf(k * M - 0.4, -0.4)
		var i: int = clampi(T.idx_at(T.SS[e] + tief * (1.0 if f.dot(richt(e)) > 0.0 else -1.0)), mini(ids[0], ids[-1]), maxi(ids[0], ids[-1]))
		var c := T.P[i] + T.normal_at(i) * lat
		if k == 0:
			c = T.P[e] + q * lat - f * 0.4
		var g := h_an(c)
		var kuppe := lerpf(3.4, 1.4, clampf(k / 6.0, 0.0, 1.0)) + S.detail.get_noise_2d(c.x * 2.0, c.y * 2.0) * 0.9
		var y: float
		if absf(lat) < w:
			y = T.H[i] + 4.6 + (Scenery.TUN_H - 4.6 + kuppe) * sqrt(1.0 - pow(lat / w, 2.0) * 0.75)
		else:
			y = T.H[i] + 4.6 + (Scenery.TUN_H - 4.6 + kuppe) * 0.5 - (absf(lat) - w) * 1.35
		y = maxf(g + 0.05, y)
		# Abzweig neben dem Tunnel nicht zudecken
		for b in T.branches:
			var n: Array = b.nearest(c)
			var bd: float = b.P[n[0]].distance_to(c)
			if bd < b.hw + 6.0:
				y = minf(y, b.H[n[0]] - 0.35 + maxf(0.0, bd - b.hw - 2.6) * 1.6)
		if k >= TIEF - 1 or a == 0 or a == BREIT * 2:
			y = minf(y, g - 0.4)
		return Vector3(c.x, y, c.y)
	var g: Array = []
	for k in TIEF:
		var z: Array = []
		for a in BREIT * 2 + 1:
			z.append(P.call(a, k))
		g.append(z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(0, 0, 0, 0))
	st.set_smooth_group(0)
	for k in TIEF - 1:
		for a in BREIT * 2:
			var v := [g[k][a], g[k][a + 1], g[k + 1][a + 1], g[k + 1][a]]
			var o := [0, 1, 2, 0, 2, 3]
			if (v[1] - v[0]).cross(v[2] - v[0]).y > 0.0:      # im Uhrzeigersinn = Vorderseite
				o = [0, 2, 1, 0, 3, 2]
			for m: int in o:
				st.add_vertex(v[m])
	st.generate_normals()
	var kappe := MeshInstance3D.new()
	kappe.mesh = st.commit()
	kappe.material_override = boden_mat()
	kappe.add_to_group("dressing")
	race.add_child(kappe)
	# Felsstirn
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(0, 0, 0, 0))
	st.set_normal(Vector3(-f.x, 0.15, -f.y).normalized())
	var unten := func(p: Vector3, lat: float) -> Vector3:
		var rr := Scenery.TUN_W + 1.4
		var y := h_an(Vector2(p.x, p.z)) - 1.0
		if absf(lat) < rr:
			y = ho + 4.6 + (Scenery.TUN_H - 4.6 + 1.2) * sqrt(1.0 - pow(lat / rr, 2.0))
		elif absf(lat) < rr + 9.0:      # neben dem Bogen fehlt das Gelände: bis unter die Fahrbahn schließen
			y = minf(y, ho - 1.0)
		return Vector3(p.x, minf(y, p.y), p.z)
	for a in BREIT * 2:
		for t in 4:
			var l0 := (a - BREIT + t * 0.25) * M
			var l1 := (a - BREIT + (t + 1) * 0.25) * M
			var o0: Vector3 = g[0][a].lerp(g[0][a + 1], t * 0.25)
			var o1: Vector3 = g[0][a].lerp(g[0][a + 1], (t + 1) * 0.25)
			var u0: Vector3 = unten.call(o0, l0)
			var u1: Vector3 = unten.call(o1, l1)
			# Vorderseite zeigt aus dem Berg heraus (gegen f), egal ob Ein- oder Ausgang
			var vorn := (o1 - o0).cross(u1 - o0).dot(Vector3(f.x, 0, f.y)) > 0.0
			for v: Vector3 in ([o0, o1, u1, o0, u1, u0] if vorn else [o0, u1, o1, o0, u0, u1]):
				st.add_vertex(v)
	var stirn := MeshInstance3D.new()
	stirn.mesh = st.commit()
	var fm := boden_mat()
	fm.set_shader_parameter("nur_fels", 1.0)
	stirn.material_override = fm
	stirn.add_to_group("dressing")
	race.add_child(stirn)
	# Felsbrocken und Büsche an der Kante
	for a in range(1, BREIT * 2):
		var lat := (a - BREIT) * M
		var p: Vector3 = g[0][a]
		var c := Vector2(p.x, p.z)
		if D.road_dist(c) > 8.0 and absf(lat) > w + 1.0 and D.road_clear(c - f * 1.2) > 1.6:
			var u := h_an(c - f * 1.2)
			put("fels%d" % (a % 3), StilNatur.fels(a % 3), xf(c - f * 0.8, u - 0.3, a * 1.7, rng.randf_range(1.0, 1.9)))
		if absf(lat) < w - 1.0 and a % 3 == 0:
			var p2: Vector3 = g[2][a]
			put("busch%d" % (1 + a % 2), StilNatur.busch(1 + a % 2), xf(Vector2(p2.x, p2.z), p2.y - 0.2, a, rng.randf_range(0.9, 1.4)))
	for k in range(0, TIEF, 4):      # hier keine Pflanzen aus dem Zufallsstreuer (Gelände fehlt)
		var m: Vector3 = g[k][BREIT]
		platz(Vector2(m.x, m.z), 17.0)


## Randsteine und Gehwege, die an den Gabelungen in die Fahrbahn des anderen Astes ragen, herausschneiden
func _gabelungen() -> void:
	var ras := {}
	for o: Track in T.paths():
		for i in o.N:
			var k := Vector2i(floori(o.P[i].x / 8.0), floori(o.P[i].y / 8.0))
			if not ras.has(k):
				ras[k] = []
			ras[k].append([o, i])
	# Abstand zur Fahrbahnkante eines nahen Astes, negativ = liegt auf der Fahrbahn
	var sd := func(v: Vector3) -> float:
		var p := Vector2(v.x, v.z)
		var z := Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))
		var best := 9.0
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				for q: Array in ras.get(z + Vector2i(dx, dy), []):
					var o: Track = q[0]
					var i: int = q[1]
					var rel := p - o.P[i]
					if rel.length_squared() < 81.0 and absf(v.y - o.H[i]) < 1.0 and absf(rel.dot(Vector2(cos(o.TA[i]), sin(o.TA[i])))) < o.L / o.N * 0.5 + 0.12:
						best = minf(best, absf(rel.dot(o.normal_at(i))) - o.hw + 0.3)
		return best
	var weg_n := 0
	for c in race.get_children():
		if not (c is MeshInstance3D and (c.is_in_group("kerbs") or c.is_in_group("road_edge")) and c.mesh is ArrayMesh):
			continue
		var neu := ArrayMesh.new()
		for sf in c.mesh.get_surface_count():
			var md := MeshDataTool.new()
			if md.create_from_surface(c.mesh, sf) != OK:
				continue
			var ecken: Array = []
			for i in md.get_vertex_count():
				ecken.append([md.get_vertex(i), md.get_vertex_normal(i), md.get_vertex_uv(i), md.get_vertex_color(i), md.get_vertex_uv2(i), sd.call(md.get_vertex(i))])
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var stapel: Array = []
			for t in md.get_face_count():
				stapel.append([ecken[md.get_face_vertex(t, 0)], ecken[md.get_face_vertex(t, 1)], ecken[md.get_face_vertex(t, 2)], 0])
			while not stapel.is_empty():
				var d: Array = stapel.pop_back()
				var naechste := minf(d[0][5], minf(d[1][5], d[2][5]))
				var lang := maxf((d[0][0] - d[1][0]).length(), maxf((d[1][0] - d[2][0]).length(), (d[2][0] - d[0][0]).length()))
				if naechste > lang or naechste >= 8.9:      # weit weg von jeder fremden Fahrbahn
					_ecken(st, d[0], d[1], d[2])
					continue
				if lang > 1.1 and d[3] < 5:      # lange Dreiecke erst teilen
					var m: Array = []
					for k in 3:
						var h := _mitte(d[k], d[(k + 1) % 3], 0.5)
						h[5] = sd.call(h[0])
						m.append(h)
					for u: Array in [[d[0], m[0], m[2]], [m[0], d[1], m[1]], [m[2], m[1], d[2]], [m[0], m[1], m[2]]]:
						stapel.append([u[0], u[1], u[2], d[3] + 1])
					continue
				# an der Fahrbahnkante abschneiden
				var poly: Array = []
				for k in 3:
					var a: Array = d[k]
					var b: Array = d[(k + 1) % 3]
					if a[5] >= 0.0:
						poly.append(a)
					if (a[5] >= 0.0) != (b[5] >= 0.0):
						poly.append(_mitte(a, b, a[5] / (a[5] - b[5])))
				if poly.size() < 3:
					weg_n += 1
				for k in range(1, poly.size() - 1):
					_ecken(st, poly[0], poly[k], poly[k + 1])
			st.index()
			st.commit(neu)
			if neu.get_surface_count() > 0:
				neu.surface_set_material(neu.get_surface_count() - 1, c.mesh.surface_get_material(sf))
		c.mesh = neu
	print("STIL autobahn Gabelungen bereinigt ", weg_n)


func _mitte(a: Array, b: Array, t: float) -> Array:
	return [a[0].lerp(b[0], t), a[1].lerp(b[1], t), a[2].lerp(b[2], t), a[3].lerp(b[3], t), a[4].lerp(b[4], t), lerpf(a[5], b[5], t)]


func _ecken(st: SurfaceTool, a: Array, b: Array, c: Array) -> void:
	for v: Array in [a, b, c]:
		st.set_normal(v[1])
		st.set_uv(v[2])
		st.set_color(v[3])
		st.set_uv2(v[4])
		st.add_vertex(v[0])


# ---------- Baustelle ----------
func _baustelle() -> void:
	var s := 748.0
	var k := 0
	while s < 848.0:
		for side: float in [-1.0, 1.0]:
			var i := T.idx_at(s)
			if bnd(i, side) != "container":
				continue
			var n := T.normal_at(i) * side
			var p := T.P[i] + n * wand(T, i, side)
			var j := T.idx_at(s + 1.5)
			put("bau0", StilLand.bau(0), xf_n(T.P[j] + T.normal_at(j) * side * wand(T, j, side), T.H[j], T.normal_at(j) * side))
			if k % 3 == 0:
				lebt("bau2", StilLand.bau(2), xf_n(p + n * 0.4 - richt(i) * 0.1, T.H[i] + 0.95, richt(i), Vector3.ONE * 0.8), Color(k * 0.09, 0, 0, 0), 12, 0.0, 200.0)
			if k % 8 == 2:
				_arbeiter(p + n * rng.randf_range(1.6, 3.4), n)
		s += 3.0
		k += 1
	# Container, Maschinen, Material hinter der Wand
	var teile := [["bau9", 9, 3.6], ["bau7", 7, 3.2], ["bau4", 4, 4.6], ["bau8", 8, 5.0], ["bau10", 10, 4.4], ["bau6", 6, 4.4], ["bau5", 5, 2.8]]
	s = 744.0
	k = 0
	while s < 856.0:
		for side: float in [-1.0, 1.0]:
			var t: Array = teile[(k * 3 + (2 if side > 0 else 0)) % teile.size()]
			var i := T.idx_at(s + side * 4.0)
			var n := T.normal_at(i) * side
			var off: float = wand(T, i, side) + float(t[2]) + 1.6
			var p := T.P[i] + n * off
			if not frei(p, float(t[2]) * 0.8, 0.4):
				continue
			var y := h_an(p)
			var x := xf_n(p - n * (1.2 if t[1] in [9, 10] else 0.0), y, n.rotated(rng.randf_range(-0.15, 0.15)))
			if t[1] in [4, 5, 6]:
				x = xf_f(p, y, richt(i).rotated(rng.randf_range(-0.5, 0.5)) * (1.0 if k % 2 == 0 else -1.0), 1.15)
			put(t[0], StilLand.bau(t[1]), x, akz())
			platz(p, float(t[2]))
			_arbeiter(p - n * (float(t[2]) + 0.2) + richt(i) * 2.0, n)
		s += 10.5
		k += 1
	# zweite Reihe: Krane, Mischturm
	for q: Array in [[768.0, 1.0, 31.0, 0.1], [828.0, -1.0, 30.0, 0.55], [706.0, 1.0, 34.0, 0.8]]:
		var i := T.idx_at(q[0])
		var p: Vector2 = T.P[i] + T.normal_at(i) * float(q[1]) * float(q[2])
		if D.road_clear(p) < 6.0:
			continue
		var y := h_an(p)
		put("kran0", StilLand.kran(0), xf(p, y, 0.3))
		lebt("kran1", StilLand.kran(1), xf(p, y + 30.6, 0.0), Color(q[3], 0.9, 0.16, 0), 11, 26.0)
		platz(p, 4.0)
	for q: Array in [[800.0, 1.0, 34.0]]:
		var i := T.idx_at(q[0])
		var n: Vector2 = T.normal_at(i) * float(q[1])
		var p: Vector2 = T.P[i] + n * float(q[2])
		if frei(p, 7.0, 2.0):
			put("bau11", StilLand.bau(11), xf_n(p, h_an(p), n))
			platz(p, 8.0)
	# Ankündigung: Pfeiltafel und Leitkegel
	for q: Array in [[728.0, 1.0], [738.0, -1.0], [858.0, 1.0]]:
		var i := T.idx_at(q[0])
		var n: Vector2 = T.normal_at(i) * float(q[1])
		var p := T.P[i] + n * (wand(T, i, q[1]) + 2.8)
		if frei(p, 1.5, 0.2):
			lebt("bau3", StilLand.bau(3), xf_n(p, h_an(p), richt(i)), Color(0.2, 0, 0, 0), 12, 0.0)
			platz(p, 2.4)
	for m in 26:
		var i := T.idx_at(720.0 + m * 1.6)
		for side: float in [-1.0, 1.0]:
			var p := T.P[i] + T.normal_at(i) * side * (wand(T, i, side) + 1.1)
			if D.road_clear(p) > 0.3:
				put("bau1", StilLand.bau(1), xf(p, T.H[i] - 0.05, m * 0.7), Color(0, 0, 0, 0), null, false, 160.0)


func _arbeiter(p: Vector2, n: Vector2) -> void:
	if D.road_clear(p) > 0.4:
		put("arbeiter", StilLand.arbeiter(), xf_n(p, h_an(p), n.rotated(rng.randf_range(-1.2, 1.2))), Color(rng.randf(), 0.35, 0.6, 0.3), Stil.leben_mat(6), true, 200.0)


# ---------- Rastplatz ----------
func _rastplatz() -> void:
	var ast := _rast(T)
	if ast == null:
		return
	var r := rast_flaeche(T)
	# eigenes Achsensystem: f entlang der langen Seite (Nord-Süd), Rasthaus an der Westkante, Blick nach Osten zur Strecke
	var mitte := r.get_center()
	var y := h_an(mitte)
	var W2 := Vector2(-1, 0)
	var dinge := [
		["diner0", StilLand.diner(0), Vector2(r.position.x + 12.0, mitte.y - 12.0), 9.0],
		["diner1", StilLand.diner(1), Vector2(r.position.x + 12.0, mitte.y + 12.0), 9.0]]
	for q: Array in dinge:
		put(q[0], q[1], xf_n(q[2], h_an(q[2]) + 0.05, W2), akz())
		platz(q[2] + W2 * 4.5, q[3])
	# Tankstelle: so weit von der Spur wegrücken, bis Dach und Säulen sicher daneben stehen
	var tk := Vector2(r.end.x - 15.0, mitte.y - 8.0)
	for v in 30:
		var eng := 99.0
		for dz: float in [-14.0, -7.0, 0.0, 7.0, 14.0]:
			for dx: float in [-5.5, 5.5]:
				eng = minf(eng, D.road_clear(tk + Vector2(dx, dz)))
		if eng > 2.5:
			break
		tk.x -= 1.5
	put("tanke", StilLand.tankstelle(), xf_n(tk, h_an(tk) + 0.05, W2), akz())
	platz(tk, 9.0)
	for k in 3:
		if D.road_clear(tk + Vector2(3.4 if k < 2 else -3.4, -5.0 + k * 5.0)) < 3.0:
			continue
		var p := tk + Vector2(3.4 if k < 2 else -3.4, -5.0 + k * 5.0)
		put("auto%d" % [3, 6, 0][k], StilLand.auto([3, 6, 0][k]), xf_f(p, h_an(p) + 0.05, Vector2(0, 1 if k % 2 == 0 else -1)), akz())
	var to := Vector2(r.end.x - 3.0, r.end.y - 4.0)
	put("totem", StilLand.totem(), xf_n(to, h_an(to), richt(T.idx_at(1240.0))))
	platz(to, 2.5)
	# Laster und Camper in Reihe
	for k in 6:
		var p := Vector2(r.position.x + 27.0 + (k % 6) * 0.0, r.position.y + 5.0 + k * 4.2)
		if k < 3 and frei(p + Vector2(4, 0), 4.5, 2.0):
			put("laster%d" % (k % 2), StilLand.laster(k % 2), xf_f(p + Vector2(4, 0), h_an(p) + 0.05, Vector2(1, 0.12).normalized()), akz())
			platz(p + Vector2(2, 0), 4.0)
			platz(p + Vector2(8, 0), 4.0)
	for k in 8:
		var p := Vector2(r.position.x + 24.0 + k * 3.6, r.end.y - 5.0)
		if p.x > to.x - 5.0:
			break
		if not frei(p, 2.4, 1.5):
			continue
		var v: int = [0, 4, 6, 0, 1, 3, 0, 2][k]
		put("auto%d" % v, StilLand.auto(v), xf_f(p, h_an(p) + 0.05, Vector2(0.1, -1).normalized()), akz())
		platz(p, 2.0)
	# Picknick und Gäste
	for k in 40:
		var p := Vector2(rng.randf_range(r.position.x + 14.0, r.end.x - 2.0), rng.randf_range(r.position.y + 2.0, r.end.y - 2.0))
		if not frei(p, 1.8, 1.0):
			continue
		if k % 3 == 0:
			put("picknick", StilLand.picknick(), xf(p, h_an(p) + 0.03, rng.randf() * TAU), akz())
			platz(p, 2.2)
		for m in 1 + rng.randi() % 3:
			_fans(p + Vector2(rng.randf_range(-1.8, 1.8), rng.randf_range(-1.8, 1.8)), h_an(p) + 0.03, Vector2.RIGHT.rotated(rng.randf() * TAU))
	# Zaungäste an der Strecke
	for m in 34:
		var i := ast.idx_at(ast.L * rng.randf_range(0.08, 0.4))
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var n := ast.normal_at(i) * side
		var p := ast.P[i] + n * (wand(ast, i, side) + rng.randf_range(0.9, 2.2))
		if D.road_clear(p) > 0.3:
			_fans(p, h_an(p), n)


# ---------- Startgerade: Tribünen, Festwiese ----------
func _startgerade() -> void:
	for s: float in [-150.0, -118.0, -86.0, -50.0, -18.0, 16.0, 50.0, 84.0]:
		_tribuene(fposmod(s, T.L), -1.0, 30.0, 6)
	# Festwiese hinter den Tribünen: Imbisswagen, Ballons am Boden
	for k in 13:
		var p := Vector2(-150.0 + k * 21.0 + rng.randf_range(-3, 3), -36.0 - rng.randf_range(0.0, 14.0))
		if not frei(p, 4.0, 2.0):
			continue
		if k % 3 == 1:
			var y := h_an(p)
			put("ballon", StilNatur.ballon(), xf(p, y + 4.2, rng.randf() * TAU, 1.35), Color(rng.randf(), 0.0, 1.0, (k + 0.5) / 13.0), Stil.leben_mat(7))
			platz(p, 6.0)
		else:
			var v: int = [4, 1, 0, 4][k % 4]
			put("auto%d" % v, StilLand.auto(v), xf_f(p, h_an(p), Vector2(1, rng.randf_range(-0.3, 0.3)).normalized()), akz())
			platz(p, 3.0)
			for m in 5:
				_fans(p + Vector2(rng.randf_range(-3.5, 3.5), rng.randf_range(1.8, 4.0)), h_an(p), Vector2(0, 1).rotated(rng.randf_range(-0.8, 0.8)))
			if k % 2 == 0:
				var p2 := p + Vector2(4.8, 3.0)
				put("picknick", StilLand.picknick(), xf(p2, h_an(p2), rng.randf()), akz())
	_ketten(T.L - 170.0, T.L + 130.0, 30.0, 8.6, false)
	# hinter der Boxengasse: Teamlaster und Zuschauer
	var pit := T.pit
	if pit != null:
		var u := 14.0
		var k := 0
		while u < pit.L - 14.0:
			var i := pit.idx_at(u)
			var n := pit.normal_at(i) * T.pit_side
			var p := pit.P[i] + n * (Track.PIT_HW + 13.5)
			u += 17.5
			k += 1
			if frei(p, 3.0, 1.0):
				put("laster%d" % (k % 2), StilLand.laster(k % 2), xf_f(p, h_an(p), Vector2(cos(pit.TA[i]), sin(pit.TA[i])) * (1.0 if k % 2 == 0 else -1.0)), akz())
				platz(p, 5.0)


# ---------- Schilder ----------
func _schilder() -> void:
	var bl := StilLand.BLAU
	var gr := Color("1f8f5a")
	var ze := [
		[192.0, [[-3.9, 7.4, "VELARIA", "ZENTRUM  12", 0.0, bl], [4.2, 7.4, "KÜSTE", "HAFEN  8", -0.8, bl]]],
		[412.0, [[-3.6, 7.0, "HAUPTSTADT", "3 KM", 0.0, bl], [4.2, 7.0, "BAUSTELLE", "GAS WEG!", null, Color("f08a1c")]]],
		[884.0, [[-4.0, 7.6, "BERGPFAD", "EINSPURIG", 0.8, Color("8a5a34")], [4.2, 7.4, "TUNNEL", "LICHT AN", 0.0, bl]]],
		[1172.0, [[-3.9, 7.4, "RASTPLATZ", "LUNA BAR", 0.8, gr], [4.2, 7.0, "VELARIA", "ZENTRUM  4", 0.0, bl]]],
		[1452.0, [[0.0, 9.0, "START UND ZIEL", "VOLLGAS!", null, Color("d9483b")]]],
	]
	for q: Array in ze:
		# Beide Füße müssen frei von jeder Fahrspur stehen (an Gabelungen rückt die Brücke zurück)
		var i := T.idx_at(q[0])
		var l := wand(T, i, -1.0) + 1.2
		var r := wand(T, i, 1.0) + 1.2
		for v in 20:
			if minf(D.road_clear(T.P[i] - T.normal_at(i) * l), D.road_clear(T.P[i] + T.normal_at(i) * r)) > 0.6 and bnd(i, -1.0) == "leitplanke" and bnd(i, 1.0) == "leitplanke" and T.WR[i] > 5.0 and T.WL[i] > 5.0:
				break
			i = T.idx_at(T.SS[i] - 2.0)
			l = wand(T, i, -1.0) + 1.2
			r = wand(T, i, 1.0) + 1.2
		print("STIL autobahn Schilderbrücke bei ", snappedf(T.SS[i], 0.1), " links ", snappedf(l, 0.1), " rechts ", snappedf(r, 0.1))
		put("sbr%d" % int(q[0]), StilLand.schilderbruecke(str(int(q[0])), r, l, q[1]), xf_n(T.P[i], T.H[i], richt(i)))
		for sg: float in [-1.0, 1.0]:
			var p := T.P[i] + T.normal_at(i) * sg * (l if sg < 0 else r)
			Solids.post(race, Vector3(p.x, T.H[i], p.y), 0.5, 7.0)
			platz(p, 1.5)
	# Werbetafeln
	var w := 0
	for q: Array in [[158.0, -1.0, 17.0], [224.0, -1.0, 17.0], [470.0, -1.0, 19.0], [650.0, 1.0, 18.0], [1165.0, 1.0, 17.0], [1216.0, 1.0, 17.0], [1425.0, 1.0, 17.0], [1478.0, -1.0, 17.0], [1600.0, 1.0, 18.0]]:
		var i := T.idx_at(q[0])
		var n: Vector2 = T.normal_at(i) * float(q[1])
		for off: float in [q[2], q[2] + 4.0, q[2] + 9.0]:
			var p: Vector2 = T.P[i] + n * off
			var blick := (richt(i) * 0.9 + n * 0.45).normalized()
			if frei(p, 5.2, 0.5) and h_an(p) > WASSER + 0.5:
				put("werbung%d" % (w % 4), StilLand.werbetafel(w % 4), xf_n(p, h_an(p), blick))
				platz(p, 6.0)
				w += 1
				break
	# Kurventafeln außen in engen Kurven
	var s := 0.0
	while s < T.L:
		var i := T.idx_at(s)
		var j := T.idx_at(fposmod(s + 16.0, T.L))
		s += 7.0
		var dreh := wrapf(T.TA[j] - T.TA[i], -PI, PI)
		if absf(dreh) < 0.5 or T.TUNNEL[i] or T.GAP[i]:
			continue
		var side := -signf(dreh)      # Kurvenaußenseite
		if bnd(i, side) != "leitplanke" or Scenery.pit_zone(T, i, side):
			continue
		var p := T.P[i] + T.normal_at(i) * side * (wand(T, i, side) + 1.6)
		if D.road_clear(p) < 0.6 or not D._free(p, 0.8, 0.0):
			continue
		var z := richt(i)
		var x := xf_n(p, T.H[i], z)
		if dreh > 0.0:      # Rechtskurve: Pfeil spiegeln (halbe Drehung um die Blickachse)
			x = x * Transform3D(Basis(Vector3(0, 0, 1), PI), Vector3(0, 3.5, 0))
		put("ktafel%s" % (dreh > 0.0), StilLand.kurventafel(), x)


func _leitpfosten() -> void:
	var s := 0.0
	while s < T.L:
		var i := T.idx_at(s)
		s += 22.0
		if T.TUNNEL[i] or T.GAP[i]:
			continue
		for side: float in [-1.0, 1.0]:
			if bnd(i, side) != "leitplanke" or Scenery.pit_zone(T, i, side) or T.wall_hidden(i, side):
				continue
			var p := T.P[i] + T.normal_at(i) * side * (wand(T, i, side) + 0.35)
			if D.road_clear(p) > -0.6:
				put("pfosten", StilLand.leitpfosten(), xf_n(p, T.H[i] + 0.4, richt(i)), Color(0, 0, 0, 0), null, false, 180.0)


func _licht() -> void:
	var s := 24.0
	var k := 0
	while s < T.L:
		var i := T.idx_at(s)
		s += 44.0
		k += 1
		var side := -1.0 if k % 2 == 0 else 1.0
		if T.TUNNEL[i] or T.GAP[i] or Scenery.pit_zone(T, i, side) or bnd(i, side) != "leitplanke" or (T.SS[i] > PYLON[0] - 60.0 and T.SS[i] < PYLON[1] + 60.0):
			continue
		var n := T.normal_at(i) * side
		var p := T.P[i] + n * (wand(T, i, side) + 1.15)
		if D.road_clear(p) < 0.3 or not D._free(p, 0.6, 0.0):
			continue
		var kn := Knock.new()
		kn.transform = xf_n(p, T.H[i], n)
		kn.add_to_group("dressing")
		var mi := MeshInstance3D.new()
		mi.mesh = StilLand.laterne()
		kn.add_child(mi)
		if Stil.nacht and k % 2 == 0 and D.lights < Dressing.MAX_LIGHTS:
			var l := OmniLight3D.new()
			l.light_color = Color("ffd9a0")
			l.light_energy = 3.2
			l.omni_range = 24.0
			l.position = Vector3(0, 8.2, -2.4)
			kn.add_child(l)
			D.lights += 1
		race.add_child(kn)
		Solids.post(race, Vector3(p.x, T.H[i], p.y), 0.3, 6.0, true, kn)


# ---------- Eisenbahn ----------
func _eisenbahn() -> void:
	var x := BAHN_X.x + 7.0
	while x < BAHN_X.y:
		put("viadukt", StilLand.viaduktbogen(), Transform3D(Basis.IDENTITY, Vector3(x, BAHN_Y, BAHN_Z)))
		x += 14.0
	for sg: float in [-1.0, 1.0]:
		var e := BAHN_X.x if sg < 0.0 else BAHN_X.y
		put("bahnportal", StilLand.tunnelportal(), Transform3D(Basis(Vector3.UP, 0.0 if sg > 0 else PI), Vector3(e, BAHN_Y, BAHN_Z)))
	var R := (BAHN_X.y - BAHN_X.x) * 0.5 - 2.0
	var m := Vector3((BAHN_X.x + BAHN_X.y) * 0.5, BAHN_Y + 0.1, BAHN_Z)
	for k in 8:
		var v := 0 if k == 0 else (2 if k == 7 else 1)
		# Phase * 1000 = Startmeter: Wagen fahren mit festem Abstand hintereinander
		lebt("zug%d" % v, StilLand.zug(v), Transform3D(Basis.IDENTITY, m), Color(0.62 - k * 0.0164, R, 44.0, 0), 4, R + 10.0)


# ---------- Felsen an den Einschnitten ----------
func _felsen() -> void:
	for pth: Track in [T] + T.branches:
		var s := 0.0
		while s < pth.L:
			var i := pth.idx_at(s)
			s += rng.randf_range(2.0, 3.4)
			for side: float in [-1.0, 1.0]:
				if (pth.BL[i] if side < 0.0 else pth.BR[i]) != "fels" or pth.TUNNEL[i]:
					continue
				var n := pth.normal_at(i) * side
				var g := rng.randf_range(0.8, 1.6)
				var p := pth.P[i] + n * (wand(pth, i, side) + 0.4 + g * 0.8)
				if D.road_clear(p) < 0.1:
					continue
				put("fels%d" % (rng.randi() % 3), StilNatur.fels(rng.randi() % 3), xf(p, pth.H[i] - 0.25, rng.randf() * TAU, g))
				var p2 := p + n * rng.randf_range(2.0, 7.0)
				if frei(p2, 0.9, 1.4):
					var q := rng.randf()
					if q < 0.3:
						put("lbaum5", StilLand.baum(5), xf(p2, h_an(p2), rng.randf() * TAU, rng.randf_range(0.6, 1.1)))
						platz(p2, 1.6)
					elif q < 0.7:
						put("busch%d" % (rng.randi() % 3), StilNatur.busch(1 + rng.randi() % 2), xf(p2, h_an(p2) - 0.1, rng.randf() * TAU, rng.randf_range(0.8, 1.5)))
					elif q < 0.8:
						put("fels3", StilNatur.fels(3), xf(p2, h_an(p2) - 0.3, rng.randf() * TAU, rng.randf_range(1.0, 2.0)))


# ---------- Windräder und Mühle ----------
func _windpark() -> void:
	var orte := [Vector2(330, -40), Vector2(372, 20), Vector2(350, 170), Vector2(392, 235), Vector2(345, 300), Vector2(310, 400), Vector2(-160, 190), Vector2(-205, 60), Vector2(-150, 395), Vector2(-215, 465), Vector2(-60, 520), Vector2(60, 575), Vector2(200, 560), Vector2(90, 370), Vector2(120, -170), Vector2(-40, -185), Vector2(260, -160)]
	for k in orte.size():
		var p: Vector2 = orte[k]
		if not frei(p, 4.0, 14.0) or fluss_abstand(p) < 8.0:
			continue
		var y := h_an(p)
		var yaw := 0.55 + rng.randf_range(-0.12, 0.12)
		var g := rng.randf_range(0.92, 1.12)
		var x := xf(p, y, yaw, g)
		put("windrad", StilLand.windrad(), x)
		lebt("rotor", StilLand.rotor(), x * Transform3D(Basis.IDENTITY, Vector3(0, 44, -2.7)), Color(rng.randf(), 0, rng.randf_range(0.9, 1.25), 0), 1, 24.0)
		platz(p, 5.0)
	for q: Array in [[Vector2(258, -28), 2.2], [Vector2(28, 160), 0.4], [Vector2(-128, 150), 1.2]]:
		for v in 14:
			var p: Vector2 = q[0] + Vector2(cos(v * 2.4), sin(v * 2.4)) * v * 2.4
			if not frei(p, 6.0, 9.0) or h_an(p) < 0.5 or hang(p, 4.0) > 4.0:
				continue
			var blick := _zur_strecke(p)
			var x := xf_n(p, h_an(p), -blick)
			put("muehle", StilLand.muehle(), x)
			lebt("mfluegel", StilLand.muehlfluegel(), x * Transform3D(Basis.IDENTITY, Vector3(0, 13, -3.9)), Color(rng.randf(), 0, 0.7, 0), 1, 12.0)
			platz(p, 7.0)
			break


## Richtung vom Punkt zur nächsten Stelle der Hauptstrecke
func _zur_strecke(p: Vector2) -> Vector2:
	var i: int = T.nearest(p)[0]
	return (T.P[i] - p).normalized()


# ---------- Höfe und Dörfer ----------
func _hoefe() -> void:
	var n := 0
	for q: Vector2 in [Vector2(248, -62), Vector2(306, 60), Vector2(160, 30), Vector2(20, 90), Vector2(150, 262), Vector2(292, 330), Vector2(60, 345), Vector2(110, 420), Vector2(-95, 200), Vector2(-120, 70), Vector2(20, 520), Vector2(212, 470)]:
		for v in 16:
			var p: Vector2 = q + Vector2(cos(v * 2.4), sin(v * 2.4)) * v * 2.6
			if not frei(p, 15.0, 5.0) or h_an(p) < 0.4 or hang(p, 8.0) > 5.0:
				continue
			_hof_setzen(p, n)
			n += 1
			break
	# Dörfer mit Kirche
	for q: Array in [[Vector2(-190, 120), 30], [Vector2(345, -90), 26], [Vector2(170, 545), 24], [Vector2(-130, 330), 18]]:
		var m: Vector2 = q[0]
		if D.road_clear(m) > 26.0:
			put("kirche", StilHaus.kirche().mesh, xf_n(m, h_an(m) + 0.2, -_zur_strecke(m)), Color(1, 1, 1, 0.1))
			platz(m - _zur_strecke(m) * 9.0, 11.0)
		for k in int(q[1]) * 4:
			var a := k * 2.4
			var p := m + Vector2(cos(a), sin(a)) * (12.0 + sqrt(k) * 6.2)
			if not frei(p, 6.5, 5.0) or hang(p, 5.0) > 4.5 or h_an(p) < 0.8 or fluss_abstand(p) < 11.0:
				continue
			var h := _haus_an(rng.randi() % StilLand.HAUS_N)
			var nn := -_zur_strecke(p).rotated((rng.randi() % 4) * PI * 0.5 + rng.randf_range(-0.2, 0.2))
			put(h.key, h.mesh, xf_n(p - nn * h.d * 0.5, h_an(p) + 0.1, nn), hausfarbe())
			platz(p, 6.2)
			if k > int(q[1]) and rng.randf() < 0.3:
				break


## Bauernhof: Scheune, Wohnhaus, Silo, Storchennest auf dem First, Heu
func _hof_setzen(p: Vector2, k: int) -> void:
	var z := _zur_strecke(p)
	var s := Vector2(-z.y, z.x)
	var y := h_an(p)
	put("scheune", StilLand.scheune(), xf_n(p + z * 7.0, y, -z.rotated(0.35)))
	platz(p - z * 1.0, 10.0)
	var ph := p + s * 17.0 + z * 6.0
	if frei(ph, 5.0, 3.0):
		var h := _haus_an(k % StilLand.HAUS_N)
		put(h.key, h.mesh, xf_n(ph, h_an(ph) + 0.1, -z.rotated(-0.25)), hausfarbe())
		platz(ph - z * 4.0, 6.0)
	var ps := p - s * 12.5
	if frei(ps, 4.0, 3.0):
		put("silo", StilLand.silo(), xf_n(ps, h_an(ps), -z))
		platz(ps, 5.0)
	# Nest auf dem Scheunendach
	var dach := xf_n(p + z * 7.0, y, -z.rotated(0.35)) * Transform3D(Basis.IDENTITY, Vector3(0, 1.75, 1.2))
	put("nestD", StilLand.nest(false), dach)
	_nest_storch(dach * Transform3D(Basis.IDENTITY, Vector3(0, 8.95, 0)))
	for m in 3:
		var q := p + z * rng.randf_range(12.0, 18.0) + s * rng.randf_range(-12, 12)
		if frei(q, 1.6, 2.0):
			put("heu%d" % (m % 2), StilLand.heu(m % 2), xf(q, h_an(q), rng.randf() * TAU))
			platz(q, 2.6)


func _nest_storch(x: Transform3D) -> void:
	lebt("storch2", StilLand.storch(2), x * Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(0.1, 0, 0)), Color(rng.randf(), 0, 1, 0), 13, 1.5)
	if rng.randf() < 0.6:
		lebt("storch0n", StilLand.storch(0), x * Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(-0.45, 0, 0.2)), Color(rng.randf(), 0, 1, 0), 13, 1.5)


# ---------- Tiere ----------
func _tiere() -> void:
	# Schafweiden: alle Stellen mit Platz nahe der Strecke, bevorzugt auf Weide-Feldern
	var herden := 0
	for t in 900:
		if herden >= 15:
			break
		var i := T.idx_at(rng.randf() * T.L)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var p := T.P[i] + T.normal_at(i) * side * rng.randf_range(24.0, 40.0)
		var f := feld_an(p)
		if (f[0] != 0 and t < 600) or not frei(p, 9.0, 2.0) or fluss_abstand(p) < 14.0 or hang(p, 5.0) > 5.0 or S.mask_at(p.x, p.y).a > 0.1 or S.mask_at(p.x, p.y).b < 0.5:
			continue
		herden += 1
		_herde(p, 9 + rng.randi() % 8)
		platz(p, 11.0)
	# Störche: stolzieren am Ufer und auf Wiesen
	for t in 260:
		var f := fluss[rng.randi() % fluss.size()]
		var a := rng.randf() * TAU
		var p := Vector2(f.x, f.y) + Vector2(cos(a), sin(a)) * (f.z + rng.randf_range(4.0, 9.0))
		if S.dist_at(p.x, p.y) > 90.0 or not frei(p, 2.5, 2.0) or fluss_abstand(p) < 3.2:
			continue
		lebt("storch0", StilLand.storch(0), xf(p, h_an(p) + 0.02, 0.0, 1.25), Color(rng.randf(), rng.randf_range(0.8, 1.8), rng.randf_range(0.12, 0.22), 0), 5, 3.0, 220.0)
		platz(p, 2.4)
	# Nester auf Masten nahe der Strecke
	var masten := 0
	for t in 200:
		var i := T.idx_at(rng.randf() * T.L)
		var p := T.P[i] + T.normal_at(i) * (-1.0 if t % 2 == 0 else 1.0) * rng.randf_range(15.0, 24.0)
		if not frei(p, 2.5, 1.0) or T.TUNNEL[i] or fluss_abstand(p) < 3.0:
			continue
		var x := xf(p, h_an(p), rng.randf() * TAU)
		put("nestM", StilLand.nest(true), x)
		_nest_storch(x * Transform3D(Basis.IDENTITY, Vector3(0, 8.95, 0)))
		platz(p, 14.0 if masten < 8 else 2.0)
		masten += 1
		if masten > 11:
			break
	# Hasen und Schmetterlinge am Straßenrand
	for t in 190:
		var i := T.idx_at(rng.randf() * T.L)
		var side := -1.0 if t % 2 == 0 else 1.0
		var p := T.P[i] + T.normal_at(i) * side * (wand(T, i, side) + rng.randf_range(2.6, 6.5))
		if D.road_clear(p) < 1.8 or T.TUNNEL[i] or absf(h_an(p) - T.H[i]) > 2.5 or not D._free(p, 1.0, 0.0):
			continue
		if t % 4 == 0:
			for q in 1 + rng.randi() % 3:
				var p2 := p + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2))
				if D.road_clear(p2) > 1.7:
					lebt("hase", StilLand.hase(), xf(p2, h_an(p2) + 0.05, 0.0, 1.5), Color(rng.randf(), rng.randf_range(0.7, 1.2), rng.randf_range(0.7, 1.1), 0), 6, 2.0, 120.0)
		else:
			for q in 4:
				lebt("falter", StilLand.falter(), xf(p, h_an(p) + 0.5, 0.0, 1.5), Color(rng.randf(), rng.randf_range(0.6, 1.8), rng.randf_range(0.6, 1.1), rng.randf()), 7, 3.0, 70.0, false)


func _herde(p: Vector2, n: int) -> void:
	# Koppel aus weißem Zaun, Schafe, Lämmer, Hütehund
	var R := 9.6
	var ecken := 20
	for k in ecken:
		var a0 := k * TAU / ecken
		var a1 := (k + 1) * TAU / ecken
		var a := p + Vector2(cos(a0), sin(a0)) * R
		var b := p + Vector2(cos(a1), sin(a1)) * R
		var m := (a + b) * 0.5
		var ya := h_an(a)
		var yb := h_an(b)
		var x := (Vector3(b.x, yb, b.y) - Vector3(a.x, ya, a.y))
		var ex := x.normalized()
		var ez := ex.cross(Vector3.UP).normalized()
		put("koppel", StilLand.zaun(), Transform3D(Basis(ex, Vector3.UP, ez) * Basis.from_scale(Vector3(x.length() / 3.0, 1, 1)), Vector3(m.x, (ya + yb) * 0.5, m.y)), Color(0, 0, 0, 0), null, true, 260.0)
	for k in n:
		var a := k * 2.4
		var q := p + Vector2(cos(a), sin(a)) * sqrt((k + 0.4) / n) * 7.4
		var v := 2 if k % 4 == 3 else (1 if k % 5 == 1 else 0)
		lebt("schaf%d" % v, StilLand.schaf(v), xf(q, h_an(q) - 0.02, rng.randf() * TAU, rng.randf_range(1.15, 1.4)), Color(rng.randf(), 1.0 if v == 2 else 0.0, rng.randf_range(0.7, 1.3), 0), 3, 2.0, 260.0)
	var h := p + Vector2(R + 2.0, 0).rotated(rng.randf() * TAU)
	if D.road_clear(h) > 2.0:
		lebt("hund", StilLand.hund(), xf(h, h_an(h), rng.randf() * TAU, 1.3), Color(rng.randf(), 0.7, 1.4, 0), 3, 2.0, 200.0)


# ---------- Feldfrüchte ----------
## [Reihenabstand, Pflanzabstand, Mesh, Skalierung]
func _frucht(a: int) -> Array:
	match a:
		1: return [1.6, 0.95, "halm2", 1.15]
		2: return [1.05, 0.95, "halm1", 1.1]
		3: return [1.6, 0.85, "halm0", 1.15]
		4: return [1.6, 0.9, "halm3", 1.0]
		5: return [0.8, 0.8, "halm4", 1.15]
		6: return [1.6, 1.0, "sonne", 1.05]
		7: return [3.2, 4.0, "reben", 1.0]
	return []


func _fruechte() -> void:
	var weit := 48.0 if Visuals.level() >= 1 else 34.0      # so tief ins Feld stehen echte Pflanzen, dahinter reicht die Farbe
	for z in f_nz:
		for x in f_nx:
			var o := (z * f_nx + x) * 4
			var c := Vector2(f_dat[o], f_dat[o + 1])
			if S.dist_at(c.x, c.y) > weit + 58.0:
				continue
			var a := int(f_dat[o + 2])
			var fr := _frucht(a)
			if fr.is_empty():
				continue
			var ri := Vector2(cos(f_dat[o + 3]), sin(f_dat[o + 3]))
			var qu := Vector2(-ri.y, ri.x)
			# Reihen am Weltraster ausrichten wie im Shader (Maximum von sin(q * 3.927))
			var q0 := c.dot(qu)
			var rn := int(56.0 / fr[0])
			var pn := int(56.0 / fr[1])
			for r in range(-rn, rn + 1):
				var q := (roundf(q0 / 1.6) + r * float(fr[0]) / 1.6) * 1.6 + 0.4
				for m in range(-pn, pn + 1):
					var p := qu * q + ri * (c.dot(ri) + m * float(fr[1]))
					var d := S.dist_at(p.x, p.y)
					if d < 17.0 or d > weit:
						continue
					if S.mask_at(p.x, p.y).b < 0.6:
						continue
					p += Vector2(rng.randf_range(-0.16, 0.16), rng.randf_range(-0.16, 0.16))
					var f := feld_an(p)
					if hang(p) > 3.2:
						continue
					if f[2] < 2.9 or f[0] != a or absf(f[1] - f_dat[o + 3]) > 0.01 or p.distance_to(c) > 60.0:
						continue
					if not _platz_frei(p):
						continue
					var cu := Color(0, 0, 0, 0)
					var key: String = fr[2]
					var me: Mesh
					var yaw := rng.randf() * TAU
					if a == 6:
						var v := rng.randi() % 3
						key += str(v)
						me = StilLand.sonnenblume(v)
						yaw = 2.4 + rng.randf_range(-0.3, 0.3)      # alle schauen zur Sonne
					elif a == 7:
						me = StilLand.reben()
						yaw = -f_dat[o + 3]
					else:
						me = StilLand.halm(int(key.substr(4)))
					if a == 5:
						cu.a = ([0.06, 0.19, 0.31, 0.44, 0.56][posmod(int(floorf(q / 6.4 + 0.5)), 5)])
					put(key, me, xf(p, h_an(p) - 0.04, yaw, float(fr[3]) * rng.randf_range(0.88, 1.12)), cu, null, a in [6, 7, 4], 150.0 if a != 7 else 260.0)
	# Traktoren und Heuballen draußen auf den Feldern
	var tr := 0
	for t in 500:
		var o := (rng.randi() % (f_nx * f_nz)) * 4
		var c := Vector2(f_dat[o], f_dat[o + 1])
		var a := int(f_dat[o + 2])
		var d := S.dist_at(c.x, c.y)
		if d < 36.0 or d > 105.0 or not frei(c, 5.0, 10.0) or S.mask_at(c.x, c.y).b < 0.5 or hang(c, 9.0) > 6.5:
			continue
		if tr < 7 and a in [2, 0, 4]:
			var ri := Vector2(cos(f_dat[o + 3]), sin(f_dat[o + 3]))
			var e0 := c - ri * 16.0
			var e1 := c + ri * 16.0
			var dy := (h_an(e1) - h_an(e0)) / 32.0
			if absf(dy) > 0.2 or absf(h_an(c) - (h_an(e0) + h_an(e1)) * 0.5) > 0.8:
				continue
			var ex := Vector3(ri.x, dy, ri.y).normalized()
			var ez := ex.cross(Vector3.UP).normalized()
			lebt("traktor", StilLand.traktor(), Transform3D(Basis(ex, ez.cross(ex), ez), Vector3(c.x, (h_an(e0) + h_an(e1)) * 0.5 + 0.1, c.y)), Color(rng.randf(), 16.0, 2.6, 0), 9, 20.0)
			platz(c, 8.0)
			tr += 1
		elif a in [2, 0]:
			for k in 6:
				var p := c + Vector2(cos(k * 2.4), sin(k * 2.4)) * k * 3.6
				if frei(p, 1.2, 8.0):
					put("heu%d" % (1 if k == 0 else 0), StilLand.heu(1 if k == 0 else 0), xf(p, h_an(p), rng.randf() * TAU, 1.15))
					platz(p, 1.6)


## Schnelle Platzprüfung für die vielen Pflanzen (Raster statt Liste)
var _pg := {}
func _platz_frei(p: Vector2) -> bool:
	if _pg.is_empty():
		_pg[Vector2i(1 << 20, 0)] = []
		for q: Array in D.placed:
			var r: float = q[1]
			var c: Vector2 = q[0]
			for x in range(floori((c.x - r) / 8.0), floori((c.x + r) / 8.0) + 1):
				for y in range(floori((c.y - r) / 8.0), floori((c.y + r) / 8.0) + 1):
					var k := Vector2i(x, y)
					if not _pg.has(k):
						_pg[k] = []
					_pg[k].append(q)
	for q: Array in _pg.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), []):
		if p.distance_squared_to(q[0]) < float(q[1]) * float(q[1]):
			return false
	return true


# ---------- Bäume, Büsche ----------
func _baeume() -> void:
	_pg.clear()
	var bb := T.bounds().grow(330.0)
	var n := 0
	for t in 15000:
		var p := Vector2(rng.randf_range(bb.position.x, bb.end.x), rng.randf_range(bb.position.y, bb.end.y))
		var d := S.dist_at(p.x, p.y)
		if d < 15.0 or (d > 110.0 and rng.randf() < 0.45):
			continue
		var m := S.mask_at(p.x, p.y)
		if m.r > 0.3 or m.a > 0.3 or absf(p.y - BAHN_Z) < 9.0:
			continue
		var h := h_an(p)
		if h < WASSER + 0.7:
			continue
		var f := feld_an(p)
		var am_rand: bool = f[2] < 4.2 and f[2] > 1.9
		var wald := S.detail.get_noise_2d(p.x * 0.35 + 400.0, p.y * 0.35) > 0.32 and d > 34.0
		var ufer := fluss_abstand(p) < 11.0 if d < 130.0 else false
		var hg := hang(p)
		if hg > 6.0:
			continue
		var steil := hg > 2.6
		if not (am_rand or wald or ufer or steil or m.b < 0.3) or (not wald and rng.randf() < 0.35):
			continue
		if D.road_clear(p) < 2.6 or not D._free(p, 1.5 if not wald else 1.2, 0.0):
			continue
		var r := rng.randf()
		var yaw := rng.randf() * TAU
		if d < 24.0 and r > 0.4 or r > 0.82:
			var v := 1 + rng.randi() % 2
			put("busch%d" % v, StilNatur.busch(v), xf(p, h - 0.15, yaw, rng.randf_range(0.8, 1.6)))
			continue
		var v := 0
		if wald:
			v = [5, 5, 0, 1, 6][rng.randi() % 5]
		elif am_rand:
			v = 4 if int(absf(f[1] * 7.0)) % 2 == 0 else [0, 2, 3, 7][int(absf(f_dat[0] + f[1] * 13.0)) % 4]
		elif ufer:
			v = [6, 1, 4][rng.randi() % 3]
		else:
			v = [0, 1, 2, 3, 7, 6][rng.randi() % 6]
		put("lbaum%d" % v, StilLand.baum(v), xf(p, h, yaw, rng.randf_range(0.85, 1.3)))
		D.placed.append([p, 2.0 if v == 4 else 3.0])
		n += 1
		if d < 24.0:
			Solids.post(race, Vector3(p.x, h, p.y), 0.4, 6.0)
	print("STIL autobahn Bäume ", n)


## Blumen und Gras gleich hinter der Leitplanke
func _randstreifen() -> void:
	for pth: Track in [T] + T.branches:
		var s := 0.0
		while s < pth.L:
			var i := pth.idx_at(s)
			s += 0.75
			if pth.TUNNEL[i] or pth.GAP[i]:
				continue
			for side: float in [-1.0, 1.0]:
				var bt: String = pth.BL[i] if side < 0.0 else pth.BR[i]
				if bt == "container" or (pth == T and Scenery.pit_zone(T, i, side)):
					continue
				var n := pth.normal_at(i) * side
				for q in 3:
					var p := pth.P[i] + n * (wand(pth, i, side) + 0.9 + absf(rng.randfn(0.0, 2.6))) + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4))
					var h := h_an(p)
					if absf(h - pth.H[i]) > 3.0 or D.road_clear(p) < 0.35 or not _platz_frei(p):
						continue
					var m := S.mask_at(p.x, p.y)
					if m.r > 0.3 or m.a > 0.3 or hang(p) > 6.0:
						continue
					var blume := S.detail.get_noise_2d(p.x * 1.4, p.y * 1.4) > 0.05
					put("halm%d" % (5 if blume else 6), StilLand.halm(5 if blume else 6), xf(p, h - 0.03, rng.randf() * TAU, rng.randf_range(0.8, 1.35)), Color(0, 0, 0, 0), null, false, 75.0)


# ---------- Himmel ----------
func _himmel() -> void:
	# Rotmilane kreisen über der Strecke
	for k in 14:
		var i := T.idx_at((k + rng.randf()) * T.L / 14.0)
		var p := T.P[i] + Vector2(rng.randf_range(-30, 30), rng.randf_range(-30, 30))
		var ra := rng.randf_range(12.0, 26.0)
		lebt("milan", StilLand.milan(), xf(p, T.H[i] + rng.randf_range(15.0, 27.0), 0.0, rng.randf_range(1.5, 2.0)), Color(rng.randf(), ra / 1.7, rng.randf_range(0.2, 0.32), 0), 2, ra + 6.0)
	# Storchenzug in V-Form
	for q: Array in [[Vector2(60, 60), 95.0, 34.0, 0.1], [Vector2(110, 330), 120.0, 40.0, 0.6]]:
		for k in 9:
			var arm := (k + 1) / 2
			var sg := -1.0 if k % 2 == 0 else 1.0
			lebt("storch1", StilLand.storch(1), xf(q[0], q[2] + arm * 0.5, 0.0, 1.7), Color(fposmod(float(q[3]) - arm * 4.0 / (TAU * float(q[1])), 1.0), (float(q[1]) + sg * arm * 3.6) / 1.7, 0.1, 0), 2, float(q[1]) * 1.2 + 20.0)
	for k in 13:
		var p := Vector2(rng.randf_range(-240, 420), rng.randf_range(-190, 580))
		put("ballon", StilNatur.ballon(), xf(p, rng.randf_range(50, 105), rng.randf() * TAU, rng.randf_range(1.2, 2.0)), Color(rng.randf(), 12.0, 1.0, rng.randf()), Stil.leben_mat(7))
	lebt("zeppelin", StilLand.zeppelin(), xf(Vector2(110, 200), 82.0, 0.0), Color(0.72, 235.0, 0.03, 0), 10, 270.0)
	lebt("flieger", StilLand.flieger(), xf(Vector2(70, 130), 40.0, 0.0), Color(0.55, 150.0, 0.16, 0), 10, 190.0)
