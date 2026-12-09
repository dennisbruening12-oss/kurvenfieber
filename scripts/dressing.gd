class_name Dressing
extends RefCounted
## Ausstattung entlang der Strecke aus den Bausätzen (assets/props, siehe props.gd):
## echte Häuser statt Klötzen (gebaeude), Containerstapel (container), Stahl-Leitplanken (leitplanke),
## Straßenlaternen, Schilderbrücken (Autobahn), Kräne/Kaimauer (Hafen), Palmen (Küste), Reifenstapel.
## Ersetzt die Platzhalter-Gruppen aus world.gd nur, wenn der passende Bausatz vorhanden ist.

var race: Node3D
var T: Track
var S: Scenery
var bname := ""
var night := false
var rng := RandomNumberGenerator.new()
var placed: Array = []          # [Vector2 Mitte, Radius] aller Gebäude (gegen Überlappung)
var lights := 0                 # Zahl der echten Lichtquellen (Nacht), begrenzt
const MAX_LIGHTS := 48
var batches := {}               # "kit|name" -> Array[Transform3D]


static func build(r: Node3D, track: Track, scenery: Scenery) -> Dressing:
	var d := Dressing.new()
	d.race = r
	d.T = track
	d.S = scenery
	d._run()
	return d


func _run() -> void:
	bname = T.layout.get("biome", "alpin")
	var el = race.get("env_layout")
	night = (el is Dictionary and el.get("night", false)) or T.layout.get("night", false)
	rng.seed = T.title.hash() + 99
	for pth in T.paths():
		_edges(pth)
	if bname in ["altstadt", "stadt_nacht", "hauptstadt", "hafen", "kueste"] or bname == "alpin":
		_back_rows()
	if bname in ["autobahn"]:
		_gantries()
	if bname in ["stadt_nacht", "hauptstadt", "autobahn", "hafen", "altstadt", "kueste"]:
		_street_lights()
	if bname == "hafen":
		_harbor()
		_container_yards()
		_ships()
		_container_deck()
	if bname in ["alpin", "wald", "hochgebirge"]:
		_chalets()
	if bname == "kueste":
		_palms()
	_branches()
	_flush()
	Edges.build(race, T, S)
	Grass.build(race, T, S, placed)


func _add_batch(kit: String, name: String, xf: Transform3D) -> void:
	var key := kit + "|" + name
	if not batches.has(key):
		batches[key] = []
	batches[key].append(xf)


func _flush() -> void:
	for key: String in batches:
		var parts := key.split("|")
		var m := Props.mesh(parts[0], parts[1])
		var mmi := Props.multi(race, m, batches[key], true, "dressing")
		if mmi != null and night and parts[0] in ["city", "euro", "towers"]:
			mmi.material_override = null
			_night_windows(m)


## Nachts leuchten die Fassaden schwach (Fenster), damit die Stadt nicht schwarz ist
var _lit := {}
func _night_windows(m: Mesh) -> void:
	if _lit.has(m):
		return
	_lit[m] = true
	var sh: Shader = load("res://shaders/building_night.gdshader")
	for s in m.get_surface_count():
		var mat := m.surface_get_material(s)
		if mat is StandardMaterial3D and mat.albedo_texture != null:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("albedo_tex", mat.albedo_texture)
			sm.set_shader_parameter("albedo_col", mat.albedo_color)
			m.surface_set_material(s, sm)


func _hide(group: String) -> void:
	for n in race.get_tree().get_nodes_in_group(group) if race.is_inside_tree() else []:
		n.visible = false
	# vor dem Einhängen in den Baum: direkt unter race suchen
	for c in race.get_children():
		if c.is_in_group(group):
			c.visible = false


func _xf(p: Vector2, y: float, yaw: float, s: Vector3 = Vector3.ONE) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(s), Vector3(p.x, y, p.y))


func _yaw(pth: Track, i: int) -> float:
	return -pth.TA[i]


## Genaues Abstandsraster aller Fahrbahnen (Hauptstrecke, Abzweige, Boxengasse), Punkte alle 1,5 m
const RG := 8.0
const ROAD_KEEP := Track.HW + 0.6   # Gebäude bleiben mindestens so weit von der Mittellinie weg
var _rg := {}
func _road_grid() -> void:
	if not _rg.is_empty():
		return
	for p: Track in T.paths():
		var last := p.N if p.closed else p.N - 1
		for i in last:
			var a: Vector2 = p.P[i]
			var b: Vector2 = p.P[(i + 1) % p.N]
			var steps := maxi(1, int(ceilf(a.distance_to(b) / 1.5)))
			for k in steps:
				var q := a.lerp(b, float(k) / steps)
				var key := Vector2i(floori(q.x / RG), floori(q.y / RG))
				if not _rg.has(key):
					_rg[key] = PackedVector2Array()
				_rg[key].append(q)


func road_dist(q: Vector2) -> float:
	_road_grid()
	var cx := floori(q.x / RG)
	var cy := floori(q.y / RG)
	var best := 1e9
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			var arr = _rg.get(Vector2i(cx + dx, cy + dy))
			if arr == null:
				continue
			for pt: Vector2 in arr:
				best = minf(best, q.distance_squared_to(pt))
	return sqrt(best)


## Liegt das Rechteck (Mitte c, Achsen f/n, Länge along, Tiefe depth) komplett neben der Fahrbahn?
func _fp_ok(c: Vector2, f: Vector2, n: Vector2, along: float, depth: float) -> bool:
	var nu := maxi(2, int(ceilf(along / 2.0)))
	var nv := maxi(2, int(ceilf(depth / 2.0)))
	for a in nu + 1:
		for b in nv + 1:
			var q := c + f * (along * (float(a) / nu - 0.5)) + n * (depth * (float(b) / nv - 0.5))
			if road_dist(q) < ROAD_KEEP:
				return false
	return true


## Ist an dieser Stelle Platz (keine Fahrbahn, kein anderes Gebäude)?
func _free(c: Vector2, r: float, min_road: float) -> bool:
	if S != null and S.dist_at(c.x, c.y) < min_road:
		return false
	for q: Array in placed:
		if c.distance_to(q[0]) < r + q[1]:
			return false
	return true


# ---------- Begrenzungen ----------
func _edges(pth: Track) -> void:
	var have_city := Props.has_kit("city") or Props.has_kit("euro")
	var have_port := Props.has_kit("port")
	var have_rail := Props.has_kit("road")
	if have_city or have_port:
		_hide("buildings")
	if have_rail:
		_hide("bounds_leitplanke")
	for side: float in [-1.0, 1.0]:
		var next_s := -1.0
		var next_rail := -1.0
		var next_tire := -1.0
		for i in pth.N:
			var j := (i + 1) % pth.N if pth.closed else i + 1
			if j >= pth.N:
				break
			var w: float = pth.WL[i] if side < 0.0 else pth.WR[i]
			var bt: String = pth.BL[i] if side < 0.0 else pth.BR[i]
			if w <= 0.0 or pth.GAP[i] or pth.TUNNEL[i]:
				continue
			if bt != "boxenmauer" and Scenery.pit_zone(pth, i, side):
				continue   # Ein-/Ausfahrt der Boxengasse frei lassen (keine Leitplanke quer davor)
			var s := pth.SS[i]
			var n := pth.normal_at(i) * side
			var f := Vector2(cos(pth.TA[i]), sin(pth.TA[i]))
			var base := pth.P[i] + n * w
			if bt == "leitplanke" and have_rail and s >= next_rail:
				var m := Props.mesh("road", "RK_Guardrail_W_Beam_4m")
				if m != null:
					var c := base + n * 0.25 + f * 2.0
					if _on_other_road(pth, c, pth.H[i]) or _on_other_road(pth, base + n * 0.25, pth.H[i]) or _on_other_road(pth, base + n * 0.25 + f * 4.0, pth.H[i]):
						continue   # Mündung eines Abzweigs / der Boxengasse: keine Planke quer davor
					_add_batch("road", "RK_Guardrail_W_Beam_4m", _xf(c, pth.height_at(c, i) - 0.02, _yaw(pth, i) + (PI if side < 0.0 else 0.0)))
					next_rail = s + 3.95
			elif bt == "gebaeude" and have_city and s >= next_s:
				next_s = s + _house(pth, i, side, w)
			elif bt == "container" and have_port and s >= next_s:
				next_s = s + _containers(pth, i, side, w)
			elif bt == "bande" and s >= next_tire and Props.mesh("race", "TireRack") != null and absf(wrapf(pth.TA[j] - pth.TA[i], -PI, PI)) > 0.02 and not pth.is_pit:
				# Reifenstapel außen in Kurven
				var c2 := base + n * 2.6
				if _free(c2, 2.0, Track.HW + 2.0):
					_add_batch("race", "TireRack", _xf(c2, pth.H[i], _yaw(pth, i)))
				next_tire = s + 18.0


## Ein Haus an die Bauflucht setzen, gibt die belegte Länge zurück
func _house(pth: Track, i: int, side: float, w: float) -> float:
	var pool := _house_pool()
	if pool.is_empty():
		return 12.0
	var pick: Array = pool[rng.randi() % pool.size()]
	var sz: Vector3 = Props.size(pick[0], pick[1]) * float(pick[2])
	# Bausatz-Teile: Länge entlang X, Tiefe entlang Z
	var along := sz.x
	var depth := sz.z
	var rot := 0.0
	if depth > along * 1.4:
		var t := along
		along = depth
		depth = t
		rot = PI / 2.0
	var n := pth.normal_at(i) * side
	var f := Vector2(cos(pth.TA[i]), sin(pth.TA[i]))
	var c := pth.P[i] + n * (w + 0.6 + depth * 0.5) + f * along * 0.5
	var r := minf(along, depth) * 0.45
	var fits := false
	for push: float in [0.0, 1.5, 3.0, 5.0]:
		var c2: Vector2 = c + n * push
		if _fp_ok(c2, f, n, along, depth) and _free(c2, r, 0.0):
			c = c2
			fits = true
			break
	if not fits:
		return 4.0
	placed.append([c, r])
	var yaw := _yaw(pth, i) + rot + (PI if side < 0.0 else 0.0)
	_add_batch(pick[0], pick[1], _xf(c, pth.H[i] - 0.3, yaw, Vector3.ONE * pick[2]))
	return along + rng.randf_range(0.4, 2.5)


## Häuser je Landschaft: [Bausatz, Name, Skalierung]
var _pool_cache: Array = []
func _house_pool() -> Array:
	if not _pool_cache.is_empty():
		return _pool_cache
	var out: Array = []
	var euro := Props.names("euro", "BAKED-BUILDING")
	var city := Props.names("city")
	if bname in ["alpin", "kueste", "wald"]:
		# Dorf: nur Altbauten (keine modernen Bürohäuser)
		for n in euro:
			out.append(["euro", n, 0.85])
	elif bname == "altstadt":
		for n in euro:
			out.append(["euro", n, 1.0])
		# kleine Stadthäuser (bis 18 m hoch) dazu
		for n in city:
			var sz := Props.size("city", n)
			if not _good_house(n, sz):
				continue
			if sz.y > 6.0 and sz.y < 18.0 and sz.x > 7.0 and sz.z > 7.0:
				out.append(["city", n, 1.0])
	else:
		for n in city:
			var sz := Props.size("city", n)
			var hi := sz.y
			if not _good_house(n, sz):
				continue
			if sz.x < 8.0 or sz.z < 8.0:
				continue
			if bname == "hafen" and hi > 20.0:
				continue
			if bname in ["stadt_nacht", "hauptstadt"] and hi < 10.0:
				continue
			out.append(["city", n, 1.0])
		if out.is_empty():
			for n in euro:
				out.append(["euro", n, 1.0])
	_pool_cache = out
	return out


## Bausatz-Teile, die keine Häuser sind (Baum, dünne Scheiben), aussortieren
func _good_house(n: String, sz: Vector3) -> bool:
	if n in ["01", "02", "03"]:
		return false
	var lo := minf(sz.x, sz.z)
	var hi := maxf(sz.x, sz.z)
	return lo > 6.0 and lo > hi * 0.22


## Containerstapel (1-3 hoch) an der Begrenzung
func _containers(pth: Track, i: int, side: float, w: float) -> float:
	var names := ["CT_Container_40ft_High_Cube_Blue", "CT_Container_40ft_High_Cube_Orange", "CT_Container_40ft_Standard_Green", "CT_Container_40ft_Reefer_High_Cube", "CT_Container_20ft_Standard_Red"]
	var n := pth.normal_at(i) * side
	var f := Vector2(cos(pth.TA[i]), sin(pth.TA[i]))
	var c := pth.P[i] + n * (w + 1.6) + f * 6.2
	if not _free(c, 2.0, 0.0) or not _fp_ok(c, f, n, 12.6, 2.6 + 2.7 * 2.0):
		return 4.0
	var hgt := 1 + rng.randi() % 3
	var yb := pth.H[i] - 0.05
	for lv in hgt:
		var nm: String = names[rng.randi() % names.size()]
		var sz := Props.size("port", nm)
		var jitter := Vector2(rng.randf_range(-0.15, 0.15), rng.randf_range(-0.1, 0.1))
		_add_batch("port", nm, _xf(c + jitter, yb, _yaw(pth, i) + rng.randf_range(-0.02, 0.02)))
		yb += sz.y
	# zweite Reihe dahinter
	if rng.randf() < 0.6:
		var c2 := c + n * 2.7
		var nm2: String = names[rng.randi() % names.size()]
		for lv in 1 + rng.randi() % 3:
			_add_batch("port", nm2, _xf(c2, pth.H[i] - 0.05 + lv * 2.9, _yaw(pth, i)))
	placed.append([c, 3.0])
	return 12.6


# ---------- Häuser in zweiter und dritter Reihe (Stadtbild) ----------
func _back_rows() -> void:
	if S == null:
		return
	var city: bool = bname in ["altstadt", "stadt_nacht", "hauptstadt"]
	var rows := [24.0, 44.0, 70.0] if city else [26.0]
	if bname == "alpin":
		rows = [24.0]
	if bname == "hafen":
		rows = []
	var pool := _house_pool()
	var towers := Props.names("towers", "SM_TrimBuilding")
	if pool.is_empty():
		return
	for pth: Track in [T]:
		for ri in rows.size():
			var off: float = rows[ri]
			for side: float in [-1.0, 1.0]:
				var s := rng.randf() * 10.0
				while s < pth.L:
					var i := pth.idx_at(s)
					var bt: String = pth.BL[i] if side < 0.0 else pth.BR[i]
					var w: float = pth.WL[i] if side < 0.0 else pth.WR[i]
					var ok := bt == "gebaeude" or (city and bt in ["mauer", "hecke"]) or (bname == "kueste" and bt == "gebaeude")
					if not ok or pth.TUNNEL[i]:
						s += 15.0
						continue
					var use_tower := bname in ["hauptstadt", "stadt_nacht"] and ri >= 1 and not towers.is_empty() and rng.randf() < 0.55
					var pick: Array = ["towers", towers[rng.randi() % towers.size()], 0.8 if bname == "stadt_nacht" else 1.0] if use_tower else pool[rng.randi() % pool.size()]
					var sz: Vector3 = Props.size(pick[0], pick[1]) * float(pick[2])
					var n := pth.normal_at(i) * side
					var c := pth.P[i] + n * (w + off + maxf(sz.x, sz.z) * 0.5)
					var r := maxf(sz.x, sz.z) * 0.5
					var flat_ok := absf(S.height(c.x + r * 0.7, c.y) - S.height(c.x - r * 0.7, c.y)) < 2.5 and absf(S.height(c.x, c.y + r * 0.7) - S.height(c.x, c.y - r * 0.7)) < 2.5
					var fd := Vector2(cos(pth.TA[i]), sin(pth.TA[i]))
					if flat_ok and _free(c, r * 0.85, 0.0) and _fp_ok(c, fd, n, sz.x, sz.z) and S.ni_ok(c.x, c.y):
						placed.append([c, r * 0.85])
						var y := minf(minf(S.height(c.x + r * 0.7, c.y), S.height(c.x - r * 0.7, c.y)), minf(S.height(c.x, c.y + r * 0.7), S.height(c.x, c.y - r * 0.7))) - 0.4
						_add_batch(pick[0], pick[1], _xf(c, y, _yaw(pth, i) + (PI if side < 0.0 else 0.0) + rng.randf_range(-0.08, 0.08), Vector3.ONE * pick[2]))
					s += maxf(sz.x, 8.0) + rng.randf_range(1.0, 6.0)


# ---------- Straßenlaternen ----------
func _street_lights() -> void:
	var nm := "RK_Street_Light_Double_Arm" if bname == "autobahn" else "RK_Street_Light_Single_Arm"
	if Props.mesh("road", nm) == null:
		return
	var spacing := 38.0 if bname != "autobahn" else 55.0
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color("fff2d0")
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color("ffd9a0")
	lamp_mat.emission_energy_multiplier = 6.0 if night else 0.6
	var heads: Array = []
	for pth: Track in [T]:
		var s := 6.0
		var k := 0
		while s < pth.L:
			var i := pth.idx_at(s)
			var side := 1.0 if k % 2 == 0 else -1.0
			if bname == "autobahn":
				side = 1.0
			k += 1
			s += spacing
			if pth.TUNNEL[i] or pth.GAP[i]:
				continue
			var w: float = pth.WL[i] if side < 0.0 else pth.WR[i]
			if w <= 0.0:
				w = Track.HW + 2.0
			var n := pth.normal_at(i) * side
			var c := pth.P[i] + n * (w + 0.5)
			if S != null and S.dist_at(c.x, c.y) < Track.HW + 1.5:
				continue
			# Arm zeigt zur Fahrbahn (Arm liegt im Bausatz entlang +X)
			var to_road := -n
			var yaw := atan2(-to_road.y, to_road.x)
			if bname == "autobahn":
				c = pth.P[i] + n * (w + 0.6)
			_add_batch("road", nm, _xf(c, pth.H[i], yaw))
			var head := c + to_road * (2.1 if nm.ends_with("Single_Arm") else 0.0)
			heads.append(Vector3(head.x, pth.H[i] + 8.2, head.y))
			if night and lights < MAX_LIGHTS and k % 2 == 0:
				var l := OmniLight3D.new()
				l.light_color = Color("ffd39a")
				l.light_energy = 2.6
				l.omni_range = 26.0
				l.omni_attenuation = 1.2
				l.position = Vector3(head.x, pth.H[i] + 7.5, head.y)
				race.add_child(l)
				lights += 1
	# leuchtende Lampenköpfe
	var bm := BoxMesh.new()
	bm.size = Vector3(0.7, 0.12, 0.35)
	var xfs: Array = []
	for h: Vector3 in heads:
		xfs.append(Transform3D(Basis(), h))
	var mmi := Props.multi(race, bm, xfs, false, "dressing")
	if mmi != null:
		mmi.material_override = lamp_mat


# ---------- Autobahn: Schilderbrücken und Leitpfosten ----------
func _gantries() -> void:
	if Props.mesh("road", "RK_Overhead_Sign_Gantry") == null:
		return
	var s := 120.0
	while s < T.L - 80.0:
		var i := T.idx_at(s)
		s += 420.0
		if T.TUNNEL[i] or T.BRIDGE[i] or absf(T.slope(i)) > 0.04:
			continue
		var wl: float = T.WL[i] if T.WL[i] > 0.0 else Track.HW + 3.0
		var wr: float = T.WR[i] if T.WR[i] > 0.0 else Track.HW + 3.0
		var span := wl + wr + 1.6
		var sc := span / 17.4
		var c := T.P[i] + T.normal_at(i) * (wr - wl) * 0.5
		# Brücke quer zur Fahrbahn: Teil-X entlang der Normalen
		var nrm := T.normal_at(i)
		var yaw := atan2(-nrm.y, nrm.x)
		_add_batch("road", "RK_Overhead_Sign_Gantry", _xf(c, T.H[i], yaw, Vector3(sc, 1.0, 1.0)))
	# Leitpfosten am Rand alle 25 m
	if Props.mesh("road", "RK_Edge_Marker_Post") != null:
		var s2 := 0.0
		while s2 < T.L:
			var i2 := T.idx_at(s2)
			s2 += 25.0
			if T.TUNNEL[i2]:
				continue
			for side: float in [-1.0, 1.0]:
				var w: float = T.WL[i2] if side < 0.0 else T.WR[i2]
				if w <= 0.0:
					continue
				var c2 := T.P[i2] + T.normal_at(i2) * side * (w + 1.0)
				if Scenery.pit_zone(T, i2, side) or _on_other_road(T, c2, T.H[i2]):
					continue
				_add_batch("road", "RK_Edge_Marker_Post", _xf(c2, T.H[i2], _yaw(T, i2)))


# ---------- Hafen: Kräne, Kaimauer, Poller, Lichtmasten ----------
func _harbor() -> void:
	var cranes := 0
	var next_q := -1.0
	var next_mast := 0.0
	for i in T.N:
		for side: float in [-1.0, 1.0]:
			var bt: String = T.BL[i] if side < 0.0 else T.BR[i]
			if bt != "offen" and bt != "wasser":
				continue
			if T.H[i] > 1.5:
				continue   # Deck/Rampe: keine Kaimauer und Poller in der Luft
			var s := T.SS[i]
			var n := T.normal_at(i) * side
			if s >= next_q:
				# Kaimauer an der offenen Kante (12-m-Stücke)
				var c := T.P[i] + n * (Track.FALL + 2.4)
				var yaw := _yaw(T, i) + (PI if side < 0.0 else 0.0)
				_add_batch("port", "CT_Quay_Quay_Wall_Segment_12m", _xf(c + Vector2(cos(T.TA[i]), sin(T.TA[i])) * 6.0, minf(T.H[i], 0.0) - 4.3 + 0.2, yaw))
				_add_batch("port", "CT_Quay_Mooring_Bollard", _xf(T.P[i] + n * (Track.FALL + 0.8), T.H[i], 0.0))
				next_q = s + 12.0
				if cranes < 3 and rng.randf() < 0.12:
					var cc := T.P[i] + n * (Track.FALL + 24.0)
					if _free(cc, 10.0, Track.HW + 10.0):
						_add_batch("port", "CT_Crane_STS_Quay_Crane", _xf(cc, T.H[i], _yaw(T, i) + PI / 2.0))
						placed.append([cc, 12.0])
						cranes += 1
	# Lichtmasten auf dem Gelände
	var s3 := 40.0
	while s3 < T.L:
		var i3 := T.idx_at(s3)
		s3 += 160.0
		for side: float in [1.0]:
			var c3 := T.P[i3] + T.normal_at(i3) * side * 30.0
			if _free(c3, 3.0, Track.HW + 12.0) and S != null and S.ni_ok(c3.x, c3.y):
				_add_batch("port", "CT_Props_Light_Mast_30m", _xf(c3, S.height(c3.x, c3.y), 0.0))


# ---------- Almhütten und Scheunen auf den Wiesen (Berg-Strecken) ----------
func _chalets() -> void:
	if S == null:
		return
	var want := 14 if bname == "alpin" else 9
	var got := 0
	var tries := 0
	while got < want and tries < 600:
		tries += 1
		var s := rng.randf() * T.L
		var i := T.idx_at(s)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var off := rng.randf_range(24.0, 95.0)
		var c := T.P[i] + T.normal_at(i) * side * off
		var v := rng.randi() % Chalet.VARIANTS
		var sz := Chalet.size(v)
		var r := maxf(sz.x, sz.z) * 0.6
		if not _free(c, r, Track.HW + 14.0) or not S.ni_ok(c.x, c.y):
			continue
		var h0 := S.height(c.x, c.y)
		var hs: Array[float] = []
		for d: Vector2 in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
			hs.append(S.height(c.x + d.x, c.y + d.y))
		var lo: float = hs.min()
		var hi: float = hs.max()
		if hi - lo > 3.2 or h0 > 60.0:
			continue   # zu steil oder zu hoch (Fels/Schnee)
		var yaw := _yaw(T, i) + (0.0 if rng.randf() < 0.5 else PI) + rng.randf_range(-0.4, 0.4)
		var mi := MeshInstance3D.new()
		mi.mesh = Chalet.mesh(v)
		mi.transform = _xf(c, lo - 0.25, yaw)
		mi.add_to_group("dressing")
		mi.add_to_group("buildings_extra")
		race.add_child(mi)
		placed.append([c, r])
		got += 1


# ---------- Hafen: Containerlager auf den freien Flächen ----------
func _container_yards() -> void:
	if S == null:
		return
	var names := ["CT_Container_40ft_High_Cube_Blue", "CT_Container_40ft_High_Cube_Orange", "CT_Container_40ft_Standard_Green", "CT_Container_40ft_Reefer_High_Cube", "CT_Container_20ft_Standard_Red", "CT_Container_20ft_Open_Top_Tarp"]
	var blocks := 0
	var tries := 0
	while blocks < 40 and tries < 1500:
		tries += 1
		var s := rng.randf() * T.L
		var i := T.idx_at(s)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var c := T.P[i] + T.normal_at(i) * side * rng.randf_range(22.0, 110.0)
		var yaw := _yaw(T, i) + rng.randf_range(-0.05, 0.05)
		var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
		var n := Vector2(-f.y, f.x)
		var rows := 2 + rng.randi() % 3
		var cols := 2 + rng.randi() % 3
		var rad := maxf(cols * 12.6, rows * 2.6) * 0.6 + 2.0
		if not _free(c, rad, Track.HW + 10.0) or not S.ni_ok(c.x, c.y):
			continue
		var ok := true
		var h0 := S.height(c.x, c.y)
		for d: Vector2 in [f * rad, -f * rad, n * rad, -n * rad]:
			var q := c + d
			if absf(S.height(q.x, q.y) - h0) > 1.0 or S.dist_at(q.x, q.y) < Track.HW + 8.0 or not S.ni_ok(q.x, q.y):
				ok = false
		if not ok or h0 < -0.5:
			continue
		for ci in cols:
			for ri in rows:
				var p := c + f * ((ci - (cols - 1) * 0.5) * 12.9) + n * ((ri - (rows - 1) * 0.5) * 2.75)
				var lv := rng.randi() % 4
				var y := h0 - 0.05
				for k in lv + 1:
					var nm: String = names[rng.randi() % names.size()]
					_add_batch("port", nm, _xf(p, y, yaw + rng.randf_range(-0.015, 0.015)))
					y += Props.size("port", nm).y
		placed.append([c, rad])
		blocks += 1


# ---------- Küste: Palmen am Strand ----------
func _palms() -> void:
	var palms := Props.names("race", "PalmTree")
	if palms.is_empty():
		return
	var s := 0.0
	while s < T.L:
		var i := T.idx_at(s)
		s += rng.randf_range(9.0, 22.0)
		for side: float in [-1.0, 1.0]:
			var bt: String = T.BL[i] if side < 0.0 else T.BR[i]
			if bt != "strand" and bt != "mauer" and bt != "zaun":
				continue
			var c := T.P[i] + T.normal_at(i) * side * rng.randf_range(Track.HW + 6.0, Track.HW + 16.0)
			if not _free(c, 2.0, Track.HW + 4.0) or (S != null and not S.ni_ok(c.x, c.y)):
				continue
			var y := S.height(c.x, c.y) if S != null else T.H[i]
			_add_batch("race", palms[rng.randi() % palms.size()], _xf(c, y - 0.2, rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.45, 0.65)))


# ---------- Abkürzungen: Scheune über Holzabschnitten, Sichtschutz an der Einfahrt ----------
func _branches() -> void:
	for b: Track in T.branches:
		_barn_over(b)
		_hide_entry(b)
		if b.SURFI.size() > 0 and b.SURFI[b.N / 2] == Track.SURF_NAMES.find("beton"):
			_parking(b)


## Erhöhter Beton-Abzweig (Parkhausdach): Fahrbahnplatte mit Brüstungen, Stützen und
## einem Zwischendeck darunter, damit es wie ein Parkhaus aussieht statt wie ein Erdhügel
func _parking(b: Track) -> void:
	if S == null:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := b.hw + 0.9
	# Querschnitt: Unterseite der Platte, Brüstungen links/rechts
	var prof: Array[Vector2] = [Vector2(-w, 0.9), Vector2(-w, -0.6), Vector2(w, -0.6), Vector2(w, 0.9)]
	var inner: Array[Vector2] = [Vector2(-w + 0.25, 0.9), Vector2(-w + 0.25, -0.02)]
	var inner_r: Array[Vector2] = [Vector2(w - 0.25, -0.02), Vector2(w - 0.25, 0.9)]
	var col_acc := 99.0
	var cols: Array = []
	var mids: Array = []
	var prev := -1
	for i in b.N:
		var g := S.height(b.P[i].x, b.P[i].y)
		var up: float = b.H[i] - g
		if up < 0.7 or _other_below(b, b.P[i], b.H[i]) and up > 6.0:
			prev = -1
			continue
		if prev >= 0:
			for shape: Array in [prof, inner, inner_r]:
				for k in shape.size() - 1:
					var a0 := _bp(b, prev, shape[k])
					var a1 := _bp(b, prev, shape[k + 1])
					var c0 := _bp(b, i, shape[k])
					var c1 := _bp(b, i, shape[k + 1])
					st.set_color(Color(0.62, 0.62, 0.6) if shape == prof else Color(0.7, 0.7, 0.68))
					st.set_normal((a1 - a0).cross(c0 - a0).normalized())
					for v: Vector3 in [a0, c0, a1, a1, c0, c1]:
						st.add_vertex(v)
			# Brüstungskrone
			for sx: float in [-1.0, 1.0]:
				var t0 := _bp(b, prev, Vector2(sx * w, 0.9))
				var t1 := _bp(b, prev, Vector2(sx * (w - 0.25), 0.9))
				var t2 := _bp(b, i, Vector2(sx * w, 0.9))
				var t3 := _bp(b, i, Vector2(sx * (w - 0.25), 0.9))
				st.set_color(Color(0.78, 0.78, 0.76))
				st.set_normal(Vector3.UP)
				for v: Vector3 in [t0, t2, t1, t1, t2, t3]:
					st.add_vertex(v)
		col_acc += b.P[i].distance_to(b.P[maxi(i - 1, 0)])
		if col_acc > 7.5 and up > 1.6:
			col_acc = 0.0
			for sx: float in [-1.0, 1.0]:
				var c := b.P[i] + b.normal_at(i) * sx * (w - 0.6)
				if not _other_below(b, c, b.H[i]):
					var gc := S.height(c.x, c.y)
					cols.append([Vector3(c.x, gc, c.y), b.H[i] - 0.6 - gc, -b.TA[i]])
		prev = i
		if up > 3.2 and not _other_below(b, b.P[i], b.H[i]) and not _on_other_road(b, b.P[i] + b.normal_at(i) * (w + 3.0), 0.0) and not _on_other_road(b, b.P[i] - b.normal_at(i) * (w + 3.0), 0.0):
			mids.append(i)
	# Zwischendeck (Parkebene) unter hohen Abschnitten, etwas breiter als die Fahrbahn
	for i: int in mids:
		var g := S.height(b.P[i].x, b.P[i].y)
		var y := g + 2.6
		var slab := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.0 * w + 6.0, 0.35, b.P[i].distance_to(b.P[maxi(i - 1, 0)]) + 0.3)
		slab.mesh = bm
		slab.position = Vector3(b.P[i].x, y, b.P[i].y)
		slab.rotation.y = -b.TA[i] + PI / 2.0
		slab.material_override = Visuals.surface_mat(0.9, 0.2)
		(slab.material_override as StandardMaterial3D).vertex_color_use_as_albedo = false
		(slab.material_override as StandardMaterial3D).albedo_color = Color(0.58, 0.58, 0.56)
		slab.add_to_group("dressing")
		race.add_child(slab)
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.66, 0.66, 0.64)
	cm.roughness = 0.9
	for c: Array in cols:
		if c[1] < 0.5:
			continue
		var mi := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.6, c[1], 0.6)
		mi.mesh = bx
		mi.material_override = cm
		mi.position = c[0] + Vector3(0, c[1] * 0.5, 0)
		mi.rotation.y = c[2]
		mi.add_to_group("dressing")
		race.add_child(mi)
	var deck := MeshInstance3D.new()
	deck.mesh = st.commit()
	var dm := Visuals.surface_mat(0.9, 0.25)
	dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	deck.material_override = dm
	deck.add_to_group("dressing")
	race.add_child(deck)


## Holz-Abschnitt einer Abkürzung = Durchfahrt durch eine Scheune (Bretterwände + Satteldach)
func _barn_over(b: Track) -> void:
	var holz := Track.SURF_NAMES.find("holz")
	var ids: Array[int] = []
	for i in b.N:
		if b.SURFI[i] == holz:
			ids.append(i)
	if ids.size() < 3:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := b.hw + 1.2
	var wall_h := 4.4
	var ridge := 7.2
	# Querschnitt von links unten über den Giebel nach rechts unten
	var prof: Array[Vector2] = [Vector2(-w, -0.3), Vector2(-w, wall_h), Vector2(-w - 0.8, wall_h - 0.4), Vector2(0.0, ridge),
		Vector2(w + 0.8, wall_h - 0.4), Vector2(w, wall_h), Vector2(w, -0.3)]
	var cols: Array[Color] = [Color("7a4f2e"), Color("5b3a22"), Color("6e6a64"), Color("6e6a64"), Color("5b3a22"), Color("7a4f2e")]
	for n in ids.size() - 1:
		var i0: int = ids[n]
		var i1: int = ids[n + 1]
		for k in prof.size() - 1:
			if k == 1 or k == 4:
				continue   # Traufkante innen überspringen (Dachüberstand ist eigene Fläche)
			var a0 := _bp(b, i0, prof[k])
			var a1 := _bp(b, i0, prof[k + 1])
			var c0 := _bp(b, i1, prof[k])
			var c1 := _bp(b, i1, prof[k + 1])
			st.set_color(cols[k].darkened(0.08 if (i0 / 2) % 2 == 0 else 0.0))
			st.set_normal((a1 - a0).cross(c0 - a0).normalized())
			for v: Vector3 in [a0, c0, a1, a1, c0, c1]:
				st.add_vertex(v)
	# Giebelwände an beiden Enden oberhalb der Durchfahrt
	for e: int in [ids[0], ids[ids.size() - 1]]:
		var g0 := _bp(b, e, Vector2(-w, wall_h))
		var g1 := _bp(b, e, Vector2(w, wall_h))
		var g2 := _bp(b, e, Vector2(0.0, ridge))
		st.set_color(Color("6b4428"))
		st.set_normal((g1 - g0).cross(g2 - g0).normalized())
		for v: Vector3 in [g0, g1, g2]:
			st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Visuals._noise_tex("wood_a", 0.08, 3, false, 0.0, Visuals._ramp(Color(0.75, 0.68, 0.6), Color(1.0, 0.95, 0.9)))
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.4, 0.1, 0.4)
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.add_to_group("dressing")
	mi.add_to_group("branch_barn")
	race.add_child(mi)


func _bp(pth: Track, i: int, o: Vector2) -> Vector3:
	var p := pth.P[i] + pth.normal_at(i) * o.x
	return Vector3(p.x, pth.H[i] + o.y, p.y)


## Sichtschutz vor der Einfahrt einer Abkürzung: Hütte/Fels/Bäume/Hecke auf der Abzweig-Seite,
## damit die Abkürzung erst im letzten Moment zu sehen ist
func _hide_entry(b: Track) -> void:
	if b.N < 8:
		return
	var i0 := T.idx_at(b.s0)
	var probe: Vector2 = b.P[mini(12, b.N - 1)] - T.P[i0]
	var side := signf(probe.dot(T.normal_at(i0)))
	if side == 0.0:
		return
	for d: float in [-9.0, -17.0, -25.0]:
		var i := T.idx_at(fposmod(b.s0 + d, T.L))
		var off := Track.HW + 5.0 + rng.randf_range(0.0, 2.0)
		var c := T.P[i] + T.normal_at(i) * side * off
		if road_dist(c) < Track.HW + 3.0:
			continue
		var y := (S.height(c.x, c.y) if S != null else T.H[i]) - 0.2
		var yaw := _yaw(T, i)
		match bname:
			"alpin", "wald", "hochgebirge":
				if d == -17.0 and road_dist(c) > Track.HW + 4.5:
					var mi := MeshInstance3D.new()
					mi.mesh = Chalet.mesh(2 if bname != "wald" else 0)
					mi.transform = _xf(c + T.normal_at(i) * side * 2.0, y, yaw)
					mi.add_to_group("dressing")
					race.add_child(mi)
					placed.append([c, 5.0])
				else:
					_entry_trees(c, y)
			"canyon":
				_entry_rock(c, y, 3.2)
			_:
				_entry_trees(c, y)


func _entry_trees(c: Vector2, y: float) -> void:
	var pines := Props.names("pine", "Pine_Sylvestris")
	if pines.is_empty():
		_entry_rock(c, y, 2.0)
		return
	for k in 3:
		var q := c + Vector2(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5))
		var sc := rng.randf_range(0.8, 1.15)
		_add_batch("pine", pines[rng.randi() % pines.size()], _xf(q, y, rng.randf() * TAU, Vector3.ONE * sc))


func _entry_rock(c: Vector2, y: float, size: float) -> void:
	if not ResourceLoader.exists(Scenery.ROCK_PATH):
		return
	var root: Node3D = (load(Scenery.ROCK_PATH) as PackedScene).instantiate()
	var ext := 1.6
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var bb := mi.mesh.get_aabb()
		ext = maxf(bb.size.x, bb.size.z) * maxf(mi.scale.x, 0.001)
		break
	var sc := size / maxf(ext, 0.01)
	root.transform = _xf(c, y - size * 0.25, rng.randf() * TAU, Vector3(sc * 2.2, sc * 1.6, sc * 2.0))
	root.add_to_group("dressing")
	race.add_child(root)


# ---------- Hafen: Containerschiffe im Becken ----------
func _ships() -> void:
	if S == null or not S.sea:
		return
	var got := 0
	var tries := 0
	var lvl := Scenery.SEA_Y
	var cand: Array[int] = []
	for k0 in S.nx * S.nz:
		if (S.nflag[k0] & Scenery.F_SEA) != 0 and S.dist[k0] > 35.0 and S.dist[k0] < 400.0 and S.hgt[k0] < lvl - 2.5:
			cand.append(k0)
	if cand.is_empty():
		return
	# Schiffe bevorzugt dort, wo die Kanone über das Hafenbecken schießt
	if not T.cannons.is_empty():
		var cm := T.point_at((float(T.cannons[0][2]) + float(T.cannons[0][3])) * 0.5)
		var ox := S.x0
		var oz := S.z0
		var w := S.nx
		cand.sort_custom(func(p, q): return Vector2(ox + (p % w) * Scenery.CELL, oz + (p / w) * Scenery.CELL).distance_squared_to(cm) < Vector2(ox + (q % w) * Scenery.CELL, oz + (q / w) * Scenery.CELL).distance_squared_to(cm))
	var ci := 0
	while got < 3 and tries < 1600 and ci < cand.size():
		tries += 1
		var k: int = cand[ci] if not T.cannons.is_empty() else cand[rng.randi() % cand.size()]
		ci += 3 if not T.cannons.is_empty() else 0
		var c := Vector2(S.x0 + (k % S.nx) * Scenery.CELL, S.z0 + (k / S.nx) * Scenery.CELL)
		# parallel zur nächsten Kaikante (= Richtung der nächsten Fahrbahn)
		var best := 1e9
		var bi := 0
		for i in range(0, T.N, 3):
			var d := c.distance_squared_to(T.P[i])
			if d < best:
				best = d
				bi = i
		var yaw := _yaw(T, bi)
		var f := Vector2(cos(-yaw), sin(-yaw))
		var n := Vector2(-f.y, f.x)
		var ok := true
		for a: float in [-0.55, -0.25, 0.0, 0.25, 0.55]:
			for b: float in [-0.6, 0.0, 0.6]:
				var q := c + f * a * Ship.LEN + n * b * Ship.BEAM
				if S.height(q.x, q.y) > lvl - 2.5 or S.dist_at(q.x, q.y) < Track.HW + 14.0:
					ok = false
		for q2: Array in placed:
			if c.distance_to(q2[0]) < Ship.LEN * 0.6 + q2[1]:
				ok = false
		if not ok:
			continue
		Ship.build(race, Vector3(c.x, lvl - 0.6, c.y), yaw, rng)
		placed.append([c, Ship.LEN * 0.6])
		got += 1
	if OS.get_environment("DBG") != "":
		var ns := 0
		var deep := 0
		for k2 in S.nx * S.nz:
			if (S.nflag[k2] & Scenery.F_SEA) != 0:
				ns += 1
				if S.hgt[k2] < lvl - 2.5 and S.dist[k2] > 35.0:
					deep += 1
		print("Schiffe: ", got, " Versuche: ", tries, " Meerpunkte ", ns, " tief+weit ", deep, " gesamt ", S.nx * S.nz)


# ---------- Hafen: erhöhte Fahrbahn liegt auf Containerstapeln ----------
func _container_deck() -> void:
	if S == null:
		return
	var names := ["CT_Container_40ft_High_Cube_Blue", "CT_Container_40ft_High_Cube_Orange", "CT_Container_40ft_Standard_Green", "CT_Container_40ft_Reefer_High_Cube", "CT_Container_40ft_High_Cube_Blue"]
	for pth: Track in T.paths():
		var acc := 99.0
		for i in range(1, pth.N):
			acc += pth.P[i].distance_to(pth.P[i - 1])
			if acc < 12.3:
				continue
			if pth.GAP[i] or pth.TUNNEL[i]:
				continue
			var H: float = pth.H[i]
			var g0 := S.height(pth.P[i].x, pth.P[i].y)
			if H - g0 < 3.5:
				continue
			acc = 0.0
			var yaw := _yaw(pth, i)
			var nrm := pth.normal_at(i)
			# Stapel über die ganze Breite bis hinter die Wände: oben sieht man links und rechts Containerdächer
			var wl := maxf(pth.WL[i], pth.hw) + 2.8
			var wr := maxf(pth.WR[i], pth.hw) + 2.8
			var lat := -wl
			var slot := 0
			while lat <= wr + 0.01:
				var c := pth.P[i] + nrm * lat
				var edge := lat < -wl + 2.0 or lat > wr - 2.0
				lat += 2.5
				if _other_below(pth, c, H):
					continue
				if edge and (slot + i) % 3 != 0:
					# äußere Reihe: hier und da ein Container obenauf (Begrenzung, wirkt wie Containerlager)
					var en: String = names[rng.randi() % names.size()]
					_add_batch("port", en, _xf(c, H - 0.06, yaw + rng.randf_range(-0.02, 0.02)))
				slot += 1
				var y := S.height(c.x, c.y) - 0.1
				var guard := 0
				while y < H - 1.0 and guard < 4:
					var nm: String = names[rng.randi() % names.size()]
					var hgt := maxf(Props.size("port", nm).y, 2.5)
					# oberste Lage bündig unter der Fahrbahn
					var yy := minf(y, H - 0.06 - hgt)
					_add_batch("port", nm, _xf(c, yy, yaw + rng.randf_range(-0.01, 0.01)))
					y = yy + hgt
					guard += 1


## Liegt c auf (oder direkt neben) einer anderen Fahrbahn in gleicher Höhe (Abzweig, Boxengasse)?
func _on_other_road(pth: Track, c: Vector2, h: float) -> bool:
	for o: Track in T.paths():
		if o == pth:
			continue
		var nr: Array = o.nearest(c)
		if nr[1] < o.hw + 1.5 and absf(o.H[nr[0]] - h) < 2.5:
			return true
	return false


## Liegt bei c eine andere, tiefere Fahrbahn (Containertunnel unter dem Deck)?
func _other_below(pth: Track, c: Vector2, H: float) -> bool:
	for o: Track in T.paths():
		if o == pth:
			continue
		for j in range(0, o.N, 2):
			if o.H[j] < H - 2.5 and o.P[j].distance_to(c) < o.hw + 2.5:
				return true
	return false
