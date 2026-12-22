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
var dusk := false   # 19.12.: Abend/Regen: Laternen an (wie nachts, etwas schwächer)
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
	dusk = night or (el is Dictionary and (el.get("time_of_day", "tag") == "abend" or el.get("weather", "klar") == "regen"))
	rng.seed = T.title.hash() + 99
	if Stil.on():
		# 22.12.: stilisierter Look mit eigenem Baukasten (scripts/stil)
		_garage_reserve()
		StilKulisse.build(self)
		if OS.get_environment("SOLCHK") != "":
			_solid_check()
		if night and Visuals.level() >= 1:
			_reflection_probes()
		WarpFx.build(race, T, night)
		Edges.build(race, T, S)
		return
	_garage_reserve()
	_grandstands()
	_tag = "edges"
	for pth in T.paths():
		_edges(pth)
	_tag = "other"
	if bname in ["altstadt", "stadt_nacht", "hauptstadt", "hafen", "kueste"] or bname == "alpin":
		_back_rows()
	if bname in ["stadt_nacht", "hauptstadt"]:
		_city_fill()
	if bname in ["stadt_nacht", "hauptstadt", "altstadt"]:
		_plazas()
	if bname in ["autobahn"]:
		_gantries()
	if bname in ["stadt_nacht", "hauptstadt", "autobahn", "hafen", "altstadt", "kueste"]:
		_street_lights()
	if bname in ["stadt_nacht", "hauptstadt", "altstadt", "hafen"] and Visuals.level() >= 1:
		_reflection_probes()
	if bname == "hafen":
		_harbor()
		_container_yards()
		_ships()
		_container_deck()
		_jump_screens()
	if bname in ["alpin", "wald", "hochgebirge"]:
		_chalets()
	if bname == "kueste":
		_palms()
	_branches()
	if bname in ["stadt_nacht", "hauptstadt", "altstadt"]:
		_tag = "curve"
		_curve_screens()
	_flush_fill()
	WarpFx.build(race, T, night)
	if bname == "hauptstadt":
		WarpFx.finale(race, T, night)
	_flush()
	Edges.build(race, T, S)
	Grass.build(race, T, S, placed)
	if OS.get_environment("SOLCHK") != "":
		_solid_check()


## Test: liegt ein fester Körper auf einer Fahrspur (in Fahrhöhe)?
func _solid_check() -> void:
	var sol = race.get("solids")
	if sol == null:
		return
	print("SOLCHK ", sol.size(), " Körper")
	for pth: Track in T.paths():
		for i in range(0, pth.N, 2):
			for lat: float in [-pth.hw + 1.0, 0.0, pth.hw - 1.0]:
				var q: Vector2 = pth.P[i] + pth.normal_at(i) * lat
				var y: float = pth.H[i]
				for sd: Dictionary in sol:
					var d: Vector2 = q - sd["c"]
					if absf(d.dot(sd["f"])) < sd["hl"] and absf(d.dot(sd["n"])) < sd["hw"] and y <= sd["y1"] and y + 1.4 >= sd["y0"]:
						print("SOLCHK hit path=", "main" if pth.main == null else ("pit" if pth.is_pit else "branch"), " s=", int(pth.SS[i]), " lat=", lat, " H=", snappedf(y, 0.1), " solid c=", sd["c"], " hl=", snappedf(sd["hl"], 0.1), " hw=", snappedf(sd["hw"], 0.1), " y=", snappedf(sd["y0"], 0.1), "..", snappedf(sd["y1"], 0.1))



var _tag := ""
var _tags := {}
func _add_batch(kit: String, name: String, xf: Transform3D) -> void:
	var hd := OS.get_environment("HDBG")
	if hd != "" and kit in ["city", "euro", "towers"]:
		var q := hd.split(",")
		if Vector2(xf.origin.x, xf.origin.z).distance_to(Vector2(q[0].to_float(), q[1].to_float())) < 40.0:
			print("HOUSE ", _tag, " ", kit, " ", name, " at ", xf.origin, " size ", Props.size(kit, name), " scale ", xf.basis.get_scale())
	var key := kit + "|" + name
	if OS.get_environment("CHK") != "":
		_tags[str(xf.origin)] = _tag + "/" + str(xf.basis.get_scale())
	if not batches.has(key):
		batches[key] = []
	batches[key].append(xf)


func _flush() -> void:
	if OS.get_environment("CHK") != "":
		for key: String in batches:
			var parts := key.split("|")
			if not parts[0] in ["city", "euro", "towers", "port"]:
				continue
			var ab: AABB = Props.mesh(parts[0], parts[1]).get_aabb()
			for xf: Transform3D in batches[key]:
				var worst := 1e9
				var wq := Vector2.ZERO
				for a in 7:
					for b in 7:
						var lp := Vector3(ab.position.x + ab.size.x * a / 6.0, 0, ab.position.z + ab.size.z * b / 6.0)
						var wp := xf * lp
						var rc := road_clear(Vector2(wp.x, wp.z))
						if rc < worst:
							worst = rc
							wq = Vector2(wp.x, wp.z)
				if worst < -0.5:
					print("CHK ", _tags.get(str(xf.origin), "?"), " ", parts[1], " at ", xf.origin, " clear=", worst, " worst point ", wq)
	for key: String in batches:
		var parts := key.split("|")
		var m := Props.mesh(parts[0], parts[1])
		if m != null:
			_register_solids(parts[0], parts[1], m.get_aabb(), batches[key])
		var mmi := Props.multi(race, m, batches[key], true, "dressing")
		if mmi != null and night and parts[0] in ["city", "euro", "towers", "mob_highrise", "mob_apartment", "mob_shops", "mob_hotels"]:
			mmi.material_override = null
			_night_windows(m)
		elif mmi != null and dusk and parts[0] == "towers":
			_dusk_windows(m)


## Alles, was neben der Strecke steht, ist fest (race.add_solid): man fährt nicht mehr durch Häuser und Container
const NO_SOLID := ["Quay_Wall", "Crane_STS", "Guardrail", "Street_Light", "Edge_Marker"]
var _nosolid := {}
func _register_solids(kit: String, name: String, ab: AABB, xfs: Array) -> void:
	for skip: String in NO_SOLID:
		if name.contains(skip):
			return
	for xf: Transform3D in xfs:
		var o := xf.origin
		if _nosolid.has(o):
			continue
		# nur was ein Kart erreichen kann: in der Nähe irgendeiner Fahrbahn
		var r := maxf(ab.size.x, ab.size.z) * maxf(xf.basis.get_scale().x, xf.basis.get_scale().z) * 0.6
		if road_clear(Vector2(o.x, o.z)) > r + 14.0:
			continue
		if kit == "pine" or name.begins_with("PalmTree"):
			Solids.post(race, o, 0.35, 6.0)
		elif name.contains("Light_Mast"):
			Solids.post(race, o, 0.5, 20.0)
		elif name.contains("Gantry"):
			# Schilderbrücke: nur die beiden Stützen, die Fahrbahn darunter bleibt frei
			for ex: float in [ab.position.x + 0.5, ab.end.x - 0.5]:
				Solids.post(race, xf * Vector3(ex, 0.0, ab.get_center().z), 0.55, 7.0)
		else:
			Solids.box(race, ab, xf)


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


## 19.12.: Abends brennt in einzelnen Büros der Hochhäuser schon Licht (Emissive-Karte des Bausatzes)
func _dusk_windows(m: Mesh) -> void:
	if _lit.has(m):
		return
	_lit[m] = true
	for si in m.get_surface_count():
		var mat := m.surface_get_material(si)
		if mat is StandardMaterial3D and mat.emission_texture != null:
			mat.emission_enabled = true
			mat.emission = Color.WHITE
			mat.emission_energy_multiplier = 2.2


## 19.12.: Spiegelungen der Stadt (Glasfassaden, nasse Fahrbahn) über Reflexionssonden entlang der Strecke.
## Sie werden einmal beim Laden aufgenommen, kosten im Rennen also kaum Leistung.
func _reflection_probes() -> void:
	var step := 110.0
	var s := 0.0
	while s < T.L:
		var i := T.idx_at(s)
		s += step
		if T.TUNNEL[i] or T.GAP[i] or T.in_warp(i):
			continue
		var rp := ReflectionProbe.new()
		rp.update_mode = ReflectionProbe.UPDATE_ONCE
		rp.size = Vector3(150.0, 90.0, 150.0)
		rp.origin_offset = Vector3.ZERO
		rp.position = Vector3(T.P[i].x, T.H[i] + 5.0, T.P[i].y)
		rp.max_distance = 450.0
		rp.box_projection = false
		rp.enable_shadows = true
		rp.blend_distance = 30.0
		rp.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		rp.add_to_group("dressing")
		race.add_child(rp)


func _hide(group: String) -> void:
	for n in race.get_tree().get_nodes_in_group(group) if race.is_inside_tree() else []:
		n.visible = false
	# vor dem Einhängen in den Baum: direkt unter race suchen
	for c in race.get_children():
		if c.is_in_group(group):
			c.visible = false


func _xf(p: Vector2, y: float, yaw: float, s: Vector3 = Vector3.ONE) -> Transform3D:
	# Skalierung im eigenen Teil-System (Basis.scaled würde in Weltachsen skalieren: schief verzerrte Häuser)
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(s), Vector3(p.x, y, p.y))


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
					_rg[key] = PackedVector3Array()
				# z = Freihaltemaß dieses Punkts: Physik-Wand (oder Fahrbahnrand) + 0,4 m
				var keep := maxf(maxf(p.WL[i], p.WR[i]), p.hw + 1.0) + 0.4
				_rg[key].append(Vector3(q.x, q.y, keep))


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
			for pt: Vector3 in arr:
				best = minf(best, q.distance_squared_to(Vector2(pt.x, pt.y)))
	return sqrt(best)


## Abstand zur nächsten Freihaltezone (negativ = liegt auf Fahrbahn oder innerhalb der Wand)
func road_clear(q: Vector2) -> float:
	_road_grid()
	var cx := floori(q.x / RG)
	var cy := floori(q.y / RG)
	var best := 1e9
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			var arr = _rg.get(Vector2i(cx + dx, cy + dy))
			if arr == null:
				continue
			for pt: Vector3 in arr:
				best = minf(best, q.distance_to(Vector2(pt.x, pt.y)) - pt.z)
	return best


## Liegt das Rechteck (Mitte c, Achsen f/n, Länge along, Tiefe depth) komplett neben der Fahrbahn?
func _fp_ok(c: Vector2, f: Vector2, n: Vector2, along: float, depth: float) -> bool:
	var nu := maxi(2, int(ceilf(along / 2.0)))
	var nv := maxi(2, int(ceilf(depth / 2.0)))
	for a in nu + 1:
		for b in nv + 1:
			var q := c + f * (along * (float(a) / nu - 0.5)) + n * (depth * (float(b) / nv - 0.5))
			if road_clear(q) < 0.0:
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
			if w <= 0.0 or pth.GAP[i] or pth.TUNNEL[i] or pth.in_warp(i):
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
			elif bt == "kai" and have_port and s >= next_s and not pth.is_pit:
				next_s = s + _kai_stack(pth, i, side)
			elif bt == "bande" and s >= next_tire and Props.mesh("race", "TireRack") != null and absf(wrapf(pth.TA[j] - pth.TA[i], -PI, PI)) > 0.02 and not pth.is_pit:
				# Reifenstapel außen in Kurven
				var c2 := base + n * 2.6
				if _free(c2, 2.0, Track.HW + 2.0):
					_add_batch("race", "TireRack", _xf(c2, pth.H[i], _yaw(pth, i)))
				next_tire = s + 18.0


## Hafengelände "kai": neben der Strecke befahrbar (race.gd setzt nach kurzer Zeit zurück),
## locker verteilte Containerstapel mit Lücken dazwischen; die Stapel sind fest (Solids in _flush)
const KAI_NAMES := ["CT_Container_40ft_High_Cube_Blue", "CT_Container_40ft_High_Cube_Orange", "CT_Container_40ft_Standard_Green", "CT_Container_40ft_Reefer_High_Cube"]
func _kai_stack(pth: Track, i: int, side: float) -> float:
	if pth.TUNNEL[i] or pth.GAP[i] or pth.in_warp(i) or pth.H[i] > 1.5:
		return 6.0
	var n := pth.normal_at(i) * side
	var f := Vector2(cos(pth.TA[i]), sin(pth.TA[i]))
	var lat := pth.hw + 4.0 + rng.randf_range(0.0, 5.0)
	var c := pth.P[i] + f * 6.2 + n * (lat + 1.3)
	var yaw := _yaw(pth, i) + rng.randf_range(-0.05, 0.05)
	var cols := 1 + rng.randi() % 2
	# ganze Grundfläche frei von allen Fahrbahnen (Abzweige, Boxengasse) und anderen Bauten?
	if not _fp_ok(c + n * (cols - 1) * 1.25, f, n, 12.6, cols * 2.5 + 0.4) or not _free(c, 4.0, pth.hw + 3.0):
		return 6.0
	for col in cols:
		var cc := c + n * (col * 2.5)
		var y := S.height(cc.x, cc.y) - 0.05 if S != null else pth.H[i]
		var lv := 1 + rng.randi() % 3
		for l in lv:
			var nm: String = KAI_NAMES[rng.randi() % KAI_NAMES.size()]
			_add_batch("port", nm, _xf(cc, y, yaw + rng.randf_range(-0.015, 0.015)))
			y += maxf(Props.size("port", nm).y, 2.5)
	placed.append([c, 7.0])
	# Lücke bis zum nächsten Stapel: 6 bis 16 m
	return 12.5 + rng.randf_range(6.0, 16.0)


## Kein Haus passt in die Bauflucht: hohe verputzte Mauer (Hofmauer/Brandwand), damit die Stadt
## geschlossen bleibt und man nicht in offenes Gelände oder Gruben sieht. Fest wie die Häuser.
var _fill_xf: Array = []
func _fill_wall(pth: Track, i: int, n: Vector2, f: Vector2, w: float) -> void:
	if pth.TUNNEL[i] or pth.GAP[i] or pth.in_warp(i) or pth.is_pit:
		return
	var c := pth.P[i] + n * (w + 0.85) + f * 2.1
	if not _fp_ok(c, f, n, 4.3, 0.6) or _on_other_road(pth, c, pth.H[i]):
		return
	var gy: float = pth.H[i]
	if S != null:
		gy = minf(gy, S.height(c.x, c.y))
	var hgt: float = pth.H[i] - gy + 6.0
	var yaw := atan2(-f.y, f.x)
	_fill_xf.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(4.4, hgt, 0.6)), Vector3(c.x, gy - 0.3 + hgt * 0.5, c.y)))


func _flush_fill() -> void:
	if _fill_xf.is_empty():
		return
	var bm := BoxMesh.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("b9aea0") if bname != "stadt_nacht" else Color("7d7870")
	if ResourceLoader.exists("res://assets/textures/concrete.jpg"):
		m.albedo_texture = load("res://assets/textures/concrete.jpg")
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.25, 0.25, 0.25)
	m.roughness = 0.9
	bm.material = m
	Props.multi(race, bm, _fill_xf, true, "dressing")
	for xf: Transform3D in _fill_xf:
		Solids.box(race, bm.get_aabb(), xf, false, null, 0.0)
	# Mauerkrone (Abdeckung), damit die Mauer nicht wie ein Klotz wirkt
	var cap := BoxMesh.new()
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color("8d8a85")
	cm.roughness = 0.7
	cap.material = cm
	var caps: Array = []
	for xf: Transform3D in _fill_xf:
		var hy: float = xf.basis.get_scale().y
		caps.append(Transform3D(xf.basis.orthonormalized() * Basis.from_scale(Vector3(4.45, 0.18, 0.8)), xf.origin + Vector3(0, hy * 0.5 + 0.05, 0)))
	Props.multi(race, cap, caps, true, "dressing")
	if OS.get_environment("DBG") != "":
		print("Füllmauern ", _fill_xf.size())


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
	var sa := 1.0
	var sd := 1.0
	if not fits:
		# Lücke: schmaleres/flacheres Haus einpassen (Stadtbild geschlossen, sonst sieht man
		# offenen Boden und hält an einer unsichtbaren Wand)
		for tr: Array in [[1.0, 0.6], [0.6, 0.6], [0.6, 0.45], [0.45, 0.45]]:
			var a2: float = along * tr[0]
			var d2: float = depth * tr[1]
			var c3 := pth.P[i] + n * (w + 0.6 + d2 * 0.5) + f * a2 * 0.5
			if _fp_ok(c3, f, n, a2, d2) and _free(c3, minf(a2, d2) * 0.45, 0.0):
				c = c3
				sa = tr[0]
				sd = tr[1]
				along = a2
				depth = d2
				r = minf(a2, d2) * 0.45
				fits = true
				break
	if not fits:
		_fill_wall(pth, i, n, f, w)
		return 4.0
	placed.append([c, r])
	var yaw := _yaw(pth, i) + rot + (PI if side < 0.0 else 0.0)
	var scl := (Vector3(sa, 1.0, sd) if rot == 0.0 else Vector3(sd, 1.0, sa)) * float(pick[2])
	# Fußhöhe: Straße, aber nie über dem Gelände (Haus neben einer Brücke/Rampe würde sonst schweben)
	var gy: float = pth.H[i]
	if S != null:
		for a: float in [-0.5, 0.0, 0.5]:
			for b: float in [-0.5, 0.5]:
				var q: Vector2 = c + f * (a * along) + n * (b * depth)
				gy = minf(gy, S.height(q.x, q.y))
	_add_batch(pick[0], pick[1], _xf(c, gy - 0.3, yaw, scl))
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
	elif false and bname in ["stadt_nacht", "hauptstadt"] and Props.has_kit("mob_apartment"):
		# 19.12.: moderne Großstadt aus dem Mega-Bundle (2K-PBR statt 512-px-Fototexturen)
		for k: String in ["mob_apartment", "mob_shops", "mob_hotels"]:
			for n in Props.names(k):
				var sz := Props.size(k, n)
				if sz.y >= (14.0 if bname == "hauptstadt" else 9.0) and minf(sz.x, sz.z) > 8.0 and minf(sz.x, sz.z) > maxf(sz.x, sz.z) * 0.25:
					out.append([k, n, 1.0])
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


## Hafen: Nach Sprüngen, hinter denen die Straße abbiegt, steht geradeaus eine hohe Containerwand,
## damit es nicht so aussieht, als ginge es geradeaus weiter
func _jump_screens() -> void:
	var names := ["CT_Container_40ft_High_Cube_Blue", "CT_Container_40ft_High_Cube_Orange", "CT_Container_40ft_Standard_Green", "CT_Container_40ft_Reefer_High_Cube"]
	for pth: Track in T.paths():
		for j: Dictionary in pth.jumps:
			var i0 := pth.idx_at(float(j["s1"]))
			var f := Vector2(cos(pth.TA[i0]), sin(pth.TA[i0]))
			var p0: Vector2 = pth.P[i0]
			# Wie weit folgt die Straße der Geraden? Erster Punkt der Geraden außerhalb jeder Fahrbahn
			var hit := Vector2.INF
			var d := 20.0
			while d < 110.0:
				var q := p0 + f * d
				# nur die eigene Fahrbahn zählt (darunter liegende Wege wie der Containertunnel nicht)
				var nr: Array = pth.nearest(q)
				var ww: float = maxf(pth.WL[nr[0]], pth.WR[nr[0]])
				if float(nr[1]) > maxf(ww, pth.hw + 2.0) + 3.0 and road_clear(q) > -6.0:
					hit = q
					break
				d += 2.0
			if OS.get_environment("SDBG") != "":
				print("JUMPSCREEN s1=", j["s1"], " d=", d, " hit=", hit)
			if hit == Vector2.INF or d < 24.0:
				continue
			var n := Vector2(-f.y, f.x)
			var c := hit + f * 2.0
			var yaw := -atan2(f.y, f.x) + PI * 0.5   # Container quer zur Sprungrichtung
			var y := minf(pth.H[i0], S.height(c.x, c.y) if S != null else pth.H[i0])
			# Wand aus 20-Fuß-Containern (6 m) quer zur Flugrichtung; jedes Stück einzeln prüfen
			var made := 0
			for k: int in [0, -1, 1, -2, 2, -3, 3]:
				for push: float in [0.0, 4.0, 8.0]:
					var ck: Vector2 = c + n * (k * 6.3) + f * push
					var yy := y - 0.05
					var ends: Array = [ck, ck + n * 3.1, ck - n * 3.1]
					var ok := true
					for q: Vector2 in ends:
						if road_clear(q) < 0.4:
							ok = false
					if not ok:
						# Darunter verläuft ein tieferer Weg (Containertunnel): Stapel auf dessen Dach setzen
						var top := -1e9
						var blocked := false
						for o: Track in T.paths():
							for q: Vector2 in ends:
								var nr2: Array = o.nearest(q)
								if float(nr2[1]) < maxf(o.WL[nr2[0]], o.WR[nr2[0]]) + 0.5:
									if o != pth and o.H[nr2[0]] < pth.H[i0] - 3.0 and o.TUNNEL[nr2[0]]:
										top = maxf(top, o.H[nr2[0]] + 8.3)
									else:
										blocked = true
						if blocked or top < -1e8:
							continue
						yy = top
					if not _free(ck, 2.5, 0.0):
						continue
					var levels := clampi(int(ceil((pth.H[i0] + 3.0 - yy) / 2.6)), 1 if yy > y else 3, 5)
					if OS.get_environment("SDBG") != "":
						print("  stack k=", k, " at ", ck, " y=", yy, " levels=", levels)
					for lv in levels:
						var nm: String = "CT_Container_20ft_Standard_Red" if (k + lv) % 2 == 0 else names[(k + 4 + lv) % names.size()]
						var sc := Vector3.ONE if nm.contains("20ft") else Vector3(0.5, 1.0, 1.0)
						_add_batch("port", nm, _xf(ck, yy, yaw, sc))
						yy += maxf(Props.size("port", nm).y, 2.6)
					placed.append([ck, 3.0])
					made += 1
					break
				if made >= 5:
					break


## Stadt: In scharfen Kurven geradeaus ein Haus, damit man nicht denkt, es geht geradeaus weiter
## (und nicht vor einer unsichtbaren Wand auf freiem Platz steht)
func _curve_screens() -> void:
	var pool := _house_pool()
	if pool.is_empty():
		return
	for pth: Track in T.paths():
		if pth.is_pit:
			continue
		var i := 0
		while i < pth.N:
			var j := mini(i + 20, pth.N - 1) if not pth.closed else (i + 20) % pth.N
			var turn := absf(angle_difference(pth.TA[i], pth.TA[j]))
			if turn < 0.6 or pth.TUNNEL[i] or pth.in_warp(i):
				i += 4
				continue
			var f := Vector2(cos(pth.TA[i]), sin(pth.TA[i]))
			var n := Vector2(-f.y, f.x)
			var d := 12.0
			while d < 70.0:
				var q := pth.P[i] + f * d
				if road_clear(q) > 0.5:
					break
				d += 2.0
			if d < 70.0:
				for tries in 4:
					var pick: Array = pool[rng.randi() % pool.size()]
					var sz: Vector3 = Props.size(pick[0], pick[1]) * float(pick[2])
					var done := false
					for sc: float in [1.0, 0.7, 0.5]:
						var wid := sz.x * sc
						var dep := sz.z * sc
						var c := pth.P[i] + f * (d + dep * 0.5 + 0.5)
						if _fp_ok(c, n, f, wid, dep) and _free(c, minf(wid, dep) * 0.45, 0.0):
							placed.append([c, minf(wid, dep) * 0.45])
							_add_batch(pick[0], pick[1], _xf(c, pth.H[i] - 0.3, -atan2(n.y, n.x), Vector3(sc, 1.0, sc) * float(pick[2])))
							done = true
							break
					if done:
						break
			i += 12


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
	_tag = "back"
	if S == null:
		return
	var city: bool = bname in ["altstadt", "stadt_nacht", "hauptstadt"]
	var rows := [24.0, 44.0, 70.0] if city else [26.0]
	if bname == "alpin":
		rows = [24.0]
	if bname == "hafen":
		rows = []
	var pool := _house_pool()
	var towers := _tower_list()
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
					if not ok or pth.TUNNEL[i] or pth.in_warp(i):
						s += 15.0
						continue
					var use_tower := bname in ["hauptstadt", "stadt_nacht"] and ri >= 1 and not towers.is_empty() and rng.randf() < 0.55
					var tw: Array = towers[rng.randi() % towers.size()] if not towers.is_empty() else []
					var pick: Array = [tw[0], tw[1], 0.8 if bname == "stadt_nacht" else 1.0] if use_tower else pool[rng.randi() % pool.size()]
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


## 19.12.: Stadt lückenlos auffüllen. Raster über die ganze Umgebung der Strecke: überall, wo Platz ist
## (keine Fahrbahn, kein Wasser, kein anderes Haus), steht ein Gebäude. Nah an der Strecke Stadthäuser,
## weiter weg moderne Hochhäuser mit Glasfassaden, damit die Skyline bis zum Horizont geschlossen ist.
func _city_fill() -> void:
	if S == null:
		return
	_tag = "fill"
	var towers := _tower_list()
	var pool := _house_pool()
	if towers.is_empty() and pool.is_empty():
		return
	# Füllung in zweiter Reihe: moderne Blöcke aus dem Mega-Bundle (vorn an der Strecke bleiben die detailreicheren Häuser)
	var blocks: Array = []
	for k: String in ["mob_apartment", "mob_shops", "mob_hotels"]:
		if Props.has_kit(k):
			for n in Props.names(k):
				var bs := Props.size(k, n)
				if bs.y >= 12.0 and minf(bs.x, bs.z) > 8.0:
					blocks.append([k, n, 1.0])
	var bb := T.bounds().grow(260.0)
	var cell := 28.0
	var n_ok := 0
	var y := bb.position.y
	while y < bb.end.y:
		var x := bb.position.x
		while x < bb.end.x:
			var c := Vector2(x, y) + Vector2(rng.randf_range(-5.0, 5.0), rng.randf_range(-5.0, 5.0))
			x += cell
			var rd := road_dist(c)
			var far := minf(S.dist_at(c.x, c.y), rd)
			if far < 12.0 or far > 300.0 or not S.ni_ok(c.x, c.y):
				continue
			var use_tower := not towers.is_empty() and (far > 70.0 or pool.is_empty() or rng.randf() < 0.35)
			var tw: Array = towers[rng.randi() % towers.size()] if not towers.is_empty() else []
			var pick: Array = [tw[0], tw[1], rng.randf_range(0.9, 1.2)] if use_tower else (blocks[rng.randi() % blocks.size()] if not blocks.is_empty() else pool[rng.randi() % pool.size()])
			var sz0: Vector3 = Props.size(pick[0], pick[1]) * float(pick[2])
			# passt es nicht, Grundfläche verkleinern (Höhe bleibt): Lücken an Abzweigen/Hinterhöfen schließen
			var fp := 0.0
			var r := 0.0
			for k: float in [1.0, 0.7, 0.5]:
				var rk := maxf(sz0.x, sz0.z) * 0.5 * k
				if rk <= cell * 0.9 and road_clear(c) >= rk + 3.0 and _free(c, rk * 0.8, 0.0):
					fp = k
					r = rk
					break
			if fp == 0.0:
				continue
			var h0 := S.height(c.x, c.y)
			var hs := [S.height(c.x + r, c.y), S.height(c.x - r, c.y), S.height(c.x, c.y + r), S.height(c.x, c.y - r)]
			var lo: float = hs.min()
			if absf(float(hs.max()) - lo) > 3.0:
				continue
			# zur nächsten Straße ausgerichtet, leicht versetzt wie echte Blöcke
			var yaw := snappedf(rng.randf() * TAU, PI * 0.5) + rng.randf_range(-0.04, 0.04)
			placed.append([c, r * 0.8])
			_add_batch(pick[0], pick[1], _xf(c, minf(lo, h0) - 0.5, yaw, Vector3(fp, 1.0, fp) * float(pick[2])))
			n_ok += 1
		y += cell
	if OS.get_environment("DBG") != "":
		print("Stadt aufgefüllt: ", n_ok, " Gebäude")


## Hochhäuser: [Bausatz, Name]; Mega-Bundle-Wohntürme bevorzugt, dazu die Glas-Hochhäuser
func _tower_list() -> Array:
	var out: Array = []
	for n in Props.names("towers", "SM_TrimBuilding"):
		out.append(["towers", n])
	if Props.has_kit("mob_highrise"):
		for n in Props.names("mob_highrise"):
			out.append(["mob_highrise", n])
			out.append(["mob_highrise", n])
	return out


## 19.12.: Offene Plätze zwischen Strecke und Häusern beleben: Straßenbäume, Bänke, Mülleimer,
## Verteilerkästen, Hydranten. Nur wo frei ist (keine Fahrbahn, kein Haus), mit Abstand zur Fahrbahn.
func _plazas() -> void:
	if S == null:
		return
	_tag = "plaza"
	var trees := Props.names("maple", "SM_Maple")
	var small: Array[String] = []
	for nm: String in ["bench", "trash_bin", "street_electric_box", "red_water_pump"]:
		if Props.mesh("street", nm) != null:
			small.append(nm)
	if trees.is_empty() and small.is_empty():
		return
	var bb := T.bounds().grow(80.0)
	var cell := 9.0
	var n_ok := 0
	var y := bb.position.y
	while y < bb.end.y:
		var x := bb.position.x
		while x < bb.end.x:
			var c := Vector2(x, y) + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
			x += cell
			var rc := road_clear(c)
			if rc < 2.5 or rc > 40.0 or not S.ni_ok(c.x, c.y) or not _free(c, 2.0, 0.0):
				continue
			var gy := S.height(c.x, c.y)
			if absf(S.height(c.x + 2.0, c.y) - gy) > 0.6:
				continue
			var tree := not trees.is_empty() and (rc > 4.0) and rng.randf() < 0.55
			if tree:
				var tn: String = trees[rng.randi() % trees.size()]
				_add_batch("maple", tn, _xf(c, gy - 0.1, rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.7, 1.0)))
				placed.append([c, 2.5])
			elif not small.is_empty() and rng.randf() < 0.5:
				var sn: String = small[rng.randi() % small.size()]
				_add_batch("street", sn, _xf(c, gy, snappedf(rng.randf() * TAU, PI * 0.5)))
				placed.append([c, 1.2])
			else:
				continue
			n_ok += 1
		y += cell
	if OS.get_environment("DBG") != "":
		print("Plätze belebt: ", n_ok)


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
	lamp_mat.emission_energy_multiplier = 6.0 if night else (5.0 if dusk else 0.6)
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.7, 0.12, 0.35)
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
			if pth.TUNNEL[i] or pth.GAP[i] or pth.in_warp(i):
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
			# eigene Knoten statt MultiMesh: Laternen kippen um, wenn man sie umfährt (Knock)
			var kn := Knock.new()
			kn.transform = _xf(c, pth.H[i], yaw)
			kn.add_to_group("dressing")
			var lm := MeshInstance3D.new()
			lm.mesh = Props.mesh("road", nm)
			kn.add_child(lm)
			var arm := 2.1 if nm.ends_with("Single_Arm") else 0.0
			var hd := MeshInstance3D.new()
			hd.mesh = head_mesh
			hd.material_override = lamp_mat
			hd.position = Vector3(arm, 8.2, 0.0)
			kn.add_child(hd)
			if dusk and lights < MAX_LIGHTS and k % 2 == 0:
				var l := OmniLight3D.new()
				l.light_color = Color("ffd39a")
				l.light_energy = 2.6 if night else 2.0
				l.omni_range = 26.0
				l.omni_attenuation = 1.2
				l.position = Vector3(arm, 7.5, 0.0)
				kn.add_child(l)
				lights += 1
			race.add_child(kn)
			Solids.post(race, Vector3(c.x, pth.H[i], c.y), 0.3, 6.0, true, kn)


# ---------- Autobahn: Schilderbrücken und Leitpfosten ----------
func _gantries() -> void:
	if Props.mesh("road", "RK_Overhead_Sign_Gantry") == null:
		return
	var s := 120.0
	while s < T.L - 80.0:
		var i := T.idx_at(s)
		s += 420.0
		if T.TUNNEL[i] or T.in_warp(i) or T.BRIDGE[i] or absf(T.slope(i)) > 0.04:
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
			if T.TUNNEL[i2] or T.in_warp(i2):
				continue
			for side: float in [-1.0, 1.0]:
				var w: float = T.WL[i2] if side < 0.0 else T.WR[i2]
				if w <= 0.0:
					continue
				var c2 := T.P[i2] + T.normal_at(i2) * side * (w + 1.0)
				if Scenery.pit_zone(T, i2, side) or _on_other_road(T, c2, T.H[i2]):
					continue
				var kp := Knock.new()
				kp.transform = _xf(c2, T.H[i2], _yaw(T, i2))
				kp.add_to_group("dressing")
				var pm := MeshInstance3D.new()
				pm.mesh = Props.mesh("road", "RK_Edge_Marker_Post")
				kp.add_child(pm)
				race.add_child(kp)
				Solids.post(race, Vector3(c2.x, T.H[i2], c2.y), 0.15, 1.2, true, kp)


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
					# Kran ist 94 m lang (quer zur Kante) und 21 m breit: ganze Grundfläche muss frei sein
					var cc := T.P[i] + n * (Track.FALL + 52.0)
					var f2 := Vector2(cos(T.TA[i]), sin(T.TA[i]))
					var ok := true
					for a: float in [-47.0, -30.0, -15.0, 0.0, 15.0, 30.0, 47.0]:
						for b: float in [-11.0, 0.0, 11.0]:
							if not _free(cc + n * a + f2 * b, 0.0, Track.HW + 4.0):
								ok = false
					if ok and _free(cc, 30.0, 0.0):
						_add_batch("port", "CT_Crane_STS_Quay_Crane", _xf(cc, minf(T.H[i], 0.0), _yaw(T, i) + PI / 2.0))
						placed.append([cc, 30.0])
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
		Solids.box(race, mi.mesh.get_aabb(), mi.transform)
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
	_garage_main()
	if bname in ["stadt_nacht", "hauptstadt", "altstadt"]:
		for b: Track in T.branches:
			if not b.is_pit:
				_aprons(b)
	for b: Track in T.branches:
		_barn_over(b)
		_hide_entry(b)
		_garage(b)


## Gehweg-Streifen zwischen Fahrbahnkante und Wand der Abzweige in der Stadt: sonst sieht man
## dort Gras oder Gruben (Hinterhof). Leicht unter der Fahrbahn, an Mündungen ausgespart.
func _aprons(b: Track) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for side: float in [-1.0, 1.0]:
		for i in range(0, b.N - 1):
			var j := i + 1
			if b.GAP[i] or b.GAP[j] or b.in_warp(i):
				continue
			var wi: float = b.WL[i] if side < 0.0 else b.WR[i]
			var wj: float = b.WL[j] if side < 0.0 else b.WR[j]
			if wi <= b.hw + 0.3 or wj <= b.hw + 0.3:
				continue
			var ni := b.normal_at(i) * side
			var nj := b.normal_at(j) * side
			var oi: Vector2 = b.P[i] + ni * (wi + 0.4)
			var oj: Vector2 = b.P[j] + nj * (wj + 0.4)
			if _on_other_road(b, oi, b.H[i]) or _on_other_road(b, oj, b.H[j]):
				continue
			var a0 := Vector3(b.P[i].x + ni.x * (b.hw - 0.1), b.H[i] - 0.025, b.P[i].y + ni.y * (b.hw - 0.1))
			var a1 := Vector3(b.P[j].x + nj.x * (b.hw - 0.1), b.H[j] - 0.025, b.P[j].y + nj.y * (b.hw - 0.1))
			var c0 := Vector3(oi.x, b.H[i] - 0.025, oi.y)
			var c1 := Vector3(oj.x, b.H[j] - 0.025, oj.y)
			for v: Vector3 in [a0, a1, c1, a0, c1, c0]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(v.x, v.z) * 0.35)
				st.add_vertex(v)
			any = true
	if not any:
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("a8a39b") if bname != "stadt_nacht" else Color("6f6c68")
	if ResourceLoader.exists("res://assets/textures/concrete.jpg"):
		m.albedo_texture = load("res://assets/textures/concrete.jpg")
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.add_to_group("dressing")
	race.add_child(mi)


## Tribünen mit Zuschauern an Start/Ziel und Box: gegenüber der Boxengasse und hinter ihr
func _grandstands() -> void:
	if T.pit == null:
		return
	var s0: float = T.SS[T.nearest(T.box_spot)[0]]
	var made := 0
	for side: float in [-T.pit_side, T.pit_side]:
		for ds: float in [0.0, 45.0, -45.0, 90.0, -90.0]:
			if _try_stand(fposmod(s0 + ds, T.L), side, 42.0, 8):
				made += 1
				break
	if made == 0:
		_try_stand(fposmod(s0 + 140.0, T.L), -T.pit_side, 30.0, 6)
	if bname == "hauptstadt":
		_finale_stands()


## Finale (Hauptstadt): Tribünen an Start/Ziel und rund um die Strecke, so viel Platz ist
func _finale_stands() -> void:
	var made := 0
	# Start-Ziel-Bereich dicht: alle 40 m beidseitig vor und hinter der Linie
	for ds: float in [-160.0, -120.0, -80.0, -40.0, 40.0, 80.0, 120.0]:
		for side: float in [-1.0, 1.0]:
			if _try_stand(fposmod(ds, T.L), side, 34.0, 9):
				made += 1
	# danach auf der ganzen Runde verteilt
	var s := 200.0
	while s < T.L - 200.0 and made < 22:
		var i := T.idx_at(s)
		if not (T.TUNNEL[i] or T.GAP[i] or T.in_warp(i) or T.BRIDGE[i]):
			for side: float in [-1.0, 1.0]:
				if _try_stand(s, side, 30.0, 7):
					made += 1
					break
		s += 140.0
	if OS.get_environment("DBG") != "":
		print("Finale: Zusatztribünen ", made)


func _try_stand(s: float, side: float, length: float, rows: int) -> bool:
	var i := T.idx_at(s)
	var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
	var n := T.normal_at(i) * side
	var depth := rows * Grandstand.ROW_D + 0.6
	var w: float = maxf(T.WL[i] if side < 0.0 else T.WR[i], Track.HW + 2.0)
	var off := w + 2.5
	while off < w + 40.0:
		var ok := true
		for a: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
			for dd: float in [0.0, depth * 0.5, depth]:
				var q: Vector2 = T.P[i] + f * (a * length) + n * (off + dd)
				if road_dist(q) < 3.0 or road_clear(q) < 1.0 or not _free(q, 0.5, 0.0):
					ok = false
					break
			if not ok:
				break
		if ok:
			break
		off += 1.5
	if off >= w + 40.0:
		return false
	var c: Vector2 = T.P[i] + n * off
	var y: float = T.H[i]
	if S != null:
		y = S.height(c.x, c.y)
	var z := Vector3(n.x, 0, n.y)
	var x := Vector3.UP.cross(z)
	var xf := Transform3D(Basis(x, Vector3.UP, z), Vector3(c.x, y - 0.05, c.y))
	Grandstand.build(race, xf, length, rows, rng, night)
	for a: float in [-0.4, 0.0, 0.4]:
		placed.append([c + f * (a * length) + n * depth * 0.5, maxf(length * 0.2, depth * 0.6)])
	return true


## Platz für Parkhäuser freihalten, bevor Häuser an der Hauptstraße gesetzt werden
func _garage_reserve() -> void:
	var box := _garage_main_box()
	if box.size.x > 0.0:
		var q := box.position
		while q.x <= box.end.x:
			q.y = box.position.y
			while q.y <= box.end.y:
				placed.append([q, 6.0])
				q.y += 6.0
			q.x += 6.0
	for b: Track in T.branches:
		for i in range(0, b.N, 3):
			if Scenery.garage(b, i):
				placed.append([b.P[i], b.hw + 9.0])


## Parkhaus um eine Beton-Abkürzung (tunnel-Flag in der Stadt): man fährt durchs Erdgeschoss.
## Stützenraster, Geschossdecken mit Brüstung, offene Seiten, Dach, Tore an beiden Einfahrten.
const GAR_FLOOR := 4.0    # Geschosshöhe
const GAR_LEVELS := 3     # Geschosse inkl. Erdgeschoss
func _garage(b: Track) -> void:
	var ids: Array[int] = []
	for i in b.N:
		# noch auf der Hauptstraße (Mündung): dort kein Gebäude, sonst ragt es in die Straße
		var on_main: bool = float(T.nearest(b.P[i])[1]) < Track.HW + b.hw * 0.5 + 1.0
		if Scenery.garage(b, i) and not on_main:
			ids.append(i)
	if ids.size() < 4:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ext := 7.0   # Gebäude reicht so weit über die Fahrbahn hinaus (Parkplätze)
	var wl: Array[float] = []
	var wr: Array[float] = []
	for i: int in ids:
		# nie innerhalb der Physik-Wand (WL/WR), sonst fährt man durch Stützen und Mauern
		wl.append(maxf(_garage_w(b, i, -1.0, b.hw + ext), _wall(b, i, -1.0) + 0.3))
		wr.append(maxf(_garage_w(b, i, 1.0, b.hw + ext), _wall(b, i, 1.0) + 0.3))
	var concrete := Color(0.6, 0.6, 0.58)
	var slab_col := Color(0.52, 0.52, 0.5)
	for lv in range(1, GAR_LEVELS + 1):
		var y := lv * GAR_FLOOR
		for n in ids.size() - 1:
			var i0: int = ids[n]
			var i1: int = ids[n + 1]
			# Decke (Unterseite und Oberseite) als flache Platte
			for yy: float in [y - 0.35, y]:
				var a0 := _bp(b, i0, Vector2(-wl[n], yy))
				var a1 := _bp(b, i0, Vector2(wr[n], yy))
				var c0 := _bp(b, i1, Vector2(-wl[n + 1], yy))
				var c1 := _bp(b, i1, Vector2(wr[n + 1], yy))
				st.set_color(slab_col if yy < y else concrete)
				st.set_normal(Vector3.DOWN if yy < y else Vector3.UP)
				for v: Vector3 in [a0, c0, a1, a1, c0, c1]:
					st.add_vertex(v)
			# Deckenstirn und Brüstung außen (oberhalb der Decke, nicht im Erdgeschoss)
			for side: float in [-1.0, 1.0]:
				var w0: float = wl[n] if side < 0.0 else wr[n]
				var w1: float = wl[n + 1] if side < 0.0 else wr[n + 1]
				var top := 1.0 if lv < GAR_LEVELS else 1.1
				var p0 := _bp(b, i0, Vector2(side * w0, y - 0.35))
				var p1 := _bp(b, i1, Vector2(side * w1, y - 0.35))
				var q0 := _bp(b, i0, Vector2(side * w0, y + top))
				var q1 := _bp(b, i1, Vector2(side * w1, y + top))
				st.set_color(Color(0.72, 0.72, 0.7) if (n / 3) % 2 == 0 else Color(0.68, 0.68, 0.66))
				st.set_normal(Vector3(b.normal_at(i0).x * side, 0, b.normal_at(i0).y * side))
				for v: Vector3 in [p0, p1, q0, q0, p1, q1]:
					st.add_vertex(v)
	# Erdgeschoss: Betonboden neben der Fahrbahn (Parkplätze) statt Gelände, niedrige Außenmauer
	for n in ids.size() - 1:
		var i0: int = ids[n]
		var i1: int = ids[n + 1]
		for side: float in [-1.0, 1.0]:
			var w0: float = wl[n] if side < 0.0 else wr[n]
			var w1: float = wl[n + 1] if side < 0.0 else wr[n + 1]
			var a0 := _bp(b, i0, Vector2(side * (b.hw + 0.2), 0.04))
			var a1 := _bp(b, i0, Vector2(side * w0, 0.04))
			var c0 := _bp(b, i1, Vector2(side * (b.hw + 0.2), 0.04))
			var c1 := _bp(b, i1, Vector2(side * w1, 0.04))
			st.set_color(Color(0.42, 0.42, 0.41))
			st.set_normal(Vector3.UP)
			for v: Vector3 in [a0, c0, a1, a1, c0, c1]:
				st.add_vertex(v)
			var m0 := _bp(b, i0, Vector2(side * w0, 1.1))
			var m1 := _bp(b, i1, Vector2(side * w1, 1.1))
			st.set_color(Color(0.66, 0.66, 0.64))
			st.set_normal(Vector3(b.normal_at(i0).x * side, 0, b.normal_at(i0).y * side))
			for v: Vector3 in [a1 - Vector3(0, 0.3, 0), c1 - Vector3(0, 0.3, 0), m0, m0, c1 - Vector3(0, 0.3, 0), m1]:
				st.add_vertex(v)
	# Stirnseiten über den Toren: Wand vom Erdgeschoss-Sturz bis zum Dach, mit Toröffnung
	for e in [0, ids.size() - 1]:
		var i: int = ids[e]
		var wlx: float = wl[e]
		var wrx: float = wr[e]
		var gate_w := maxf(b.hw + 0.6, maxf(_wall(b, i, -1.0), _wall(b, i, 1.0)) + 0.2)
		var gate_h := 3.2
		var top := GAR_LEVELS * GAR_FLOOR + 1.1
		var quads: Array = [
			[Vector2(-wlx, 0.0), Vector2(-gate_w, 0.0), Vector2(-wlx, gate_h), Vector2(-gate_w, gate_h)],
			[Vector2(gate_w, 0.0), Vector2(wrx, 0.0), Vector2(gate_w, gate_h), Vector2(wrx, gate_h)],
			[Vector2(-wlx, gate_h), Vector2(wrx, gate_h), Vector2(-wlx, GAR_FLOOR), Vector2(wrx, GAR_FLOOR)],
		]
		for lv in range(1, GAR_LEVELS):
			# obere Geschosse an der Stirn: Brüstung
			quads.append([Vector2(-wlx, lv * GAR_FLOOR), Vector2(wrx, lv * GAR_FLOOR), Vector2(-wlx, lv * GAR_FLOOR + 1.0), Vector2(wrx, lv * GAR_FLOOR + 1.0)])
		quads.append([Vector2(-wlx, GAR_LEVELS * GAR_FLOOR), Vector2(wrx, GAR_LEVELS * GAR_FLOOR), Vector2(-wlx, top), Vector2(wrx, top)])
		for qd: Array in quads:
			var v0 := _bp(b, i, qd[0])
			var v1 := _bp(b, i, qd[1])
			var v2 := _bp(b, i, qd[2])
			var v3 := _bp(b, i, qd[3])
			st.set_color(Color(0.66, 0.66, 0.64))
			st.set_normal(Vector3(cos(b.TA[i]), 0, sin(b.TA[i])))
			for v: Vector3 in [v0, v1, v2, v2, v1, v3]:
				st.add_vertex(v)
		# gelb-schwarzer Sturz über dem Tor
		for k in 8:
			var x0 := -gate_w + 2.0 * gate_w * k / 8.0
			var x1 := -gate_w + 2.0 * gate_w * (k + 1) / 8.0
			var d := 0.04 if e == 0 else -0.04
			var off := Vector3(cos(b.TA[i]), 0, sin(b.TA[i])) * -d * (1.0 if e == 0 else -1.0)
			var v0 := _bp(b, i, Vector2(x0, gate_h)) + off
			var v1 := _bp(b, i, Vector2(x1, gate_h)) + off
			var v2 := _bp(b, i, Vector2(x0, gate_h + 0.5)) + off
			var v3 := _bp(b, i, Vector2(x1, gate_h + 0.5)) + off
			st.set_color(Color("f2c200") if k % 2 == 0 else Color("1a1a1a"))
			st.set_normal(Vector3.UP)
			for v: Vector3 in [v0, v1, v2, v2, v1, v3]:
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := Visuals.surface_mat(0.9, 0.2)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.add_to_group("dressing")
	mi.add_to_group("garage")
	race.add_child(mi)
	# Stützen: Raster entlang der Fahrbahn, neben ihr und am Gebäuderand
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.7, 0.7, 0.68)
	cm.roughness = 0.9
	var col_xf: Array[Transform3D] = []
	var acc := 99.0
	for n in ids.size():
		var i: int = ids[n]
		if n > 0:
			acc += b.P[i].distance_to(b.P[ids[n - 1]])
		if acc < 7.5 and n != ids.size() - 1:
			continue
		acc = 0.0
		var inl := _wall(b, i, -1.0) + 0.45
		var inr := _wall(b, i, 1.0) + 0.45
		for lat: float in [-wl[n] + 0.3, -inl, inr, wr[n] - 0.3]:
			if (lat < 0.0 and lat < -wl[n] + 0.5 and lat != -wl[n] + 0.3) or (lat > 0.0 and lat > wr[n] - 0.5 and lat != wr[n] - 0.3):
				continue   # innere Stütze fiele mit der äußeren zusammen
			var p := _bp(b, i, Vector2(lat, 0.0))
			var h := GAR_LEVELS * GAR_FLOOR
			col_xf.append(Transform3D(Basis(Vector3.UP, -b.TA[i]).scaled(Vector3(0.5, h, 0.5)), p + Vector3(0, h * 0.5, 0)))
	var bx := BoxMesh.new()
	bx.size = Vector3.ONE
	bx.material = cm
	Props.multi(race, bx, col_xf, true, "dressing")
	for cx: Transform3D in col_xf:
		Solids.box(race, bx.get_aabb(), cx, false, null, 0.0, 0.0)
	# Licht im Erdgeschoss (Leuchtstreifen unter der Decke)
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color("eef4ff")
	lamp.emission_enabled = true
	lamp.emission = Color("dfe9ff")
	lamp.emission_energy_multiplier = 3.0
	var lamp_xf: Array[Transform3D] = []
	for n in range(0, ids.size(), 3):
		var i: int = ids[n]
		for lv in GAR_LEVELS:
			var p := _bp(b, i, Vector2(0.0, (lv + 1) * GAR_FLOOR - 0.42))
			lamp_xf.append(Transform3D(Basis(Vector3.UP, -b.TA[i] + PI / 2.0) * Basis.from_scale(Vector3(2.4, 0.08, 0.25)), p))
	var lb := BoxMesh.new()
	lb.size = Vector3.ONE
	lb.material = lamp
	Props.multi(race, lb, lamp_xf, true, "dressing")
	if night:
		for n in range(0, ids.size(), 9):
			var l := OmniLight3D.new()
			l.light_color = Color("e6eeff")
			l.light_energy = 1.6
			l.omni_range = 14.0
			l.position = _bp(b, ids[n], Vector2(0.0, GAR_FLOOR - 1.0))
			race.add_child(l)


## Hauptlinie fährt über Rampen durch ein Parkhaus (Hauptstadt): Beton-Abschnitt, der
## Parkhaus-Punkte (beton+tunnel) enthält, samt oberem Deck. Liefert Indizes.
func _garage_main_ids() -> Array[int]:
	var out: Array[int] = []
	var beton := Track.SURF_NAMES.find("beton")
	var hit := false
	var run: Array[int] = []
	for i in T.N + 1:
		var ii := i % T.N
		if i < T.N and T.SURFI[ii] == beton:
			run.append(ii)
			if Scenery.garage(T, ii):
				hit = true
		else:
			if hit:
				out.append_array(run)
			run = []
			hit = false
	return out


func _garage_main_box() -> Rect2:
	var ids := _garage_main_ids()
	if ids.size() < 4:
		return Rect2()
	var r := Rect2(T.P[ids[0]], Vector2.ZERO)
	for i in ids:
		r = r.expand(T.P[i])
	return r.grow(Track.HW + 3.0)


const GM_FLOOR := 5.0
func _garage_main() -> void:
	var ids := _garage_main_ids()
	if ids.size() < 4:
		return
	var box := _garage_main_box()
	var top := 0.0
	var g0 := 1e9
	for i in ids:
		top = maxf(top, T.H[i])
		g0 = minf(g0, T.H[i])
	var levels := int(round((top - g0) / GM_FLOOR))
	if levels < 1:
		return
	var hw := Track.HW
	var cell := 2.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nxc := int(ceil(box.size.x / cell))
	var nzc := int(ceil(box.size.y / cell))
	# Straßenpunkte als Liste [P, H] für schnelle Abfragen
	var pts: Array = []
	for i in ids:
		pts.append([T.P[i], T.H[i]])
	for lv in range(1, levels + 1):
		var y := g0 + lv * GM_FLOOR
		for cx in nxc:
			for cz in nzc:
				var c := box.position + Vector2((cx + 0.5) * cell, (cz + 0.5) * cell)
				var hole := false
				var road_here := false
				for pr: Array in pts:
					var d: float = (pr[0] as Vector2).distance_to(c)
					if d > hw + 1.8:
						continue
					var h: float = pr[1]
					if h > y - GM_FLOOR + 0.4 and h < y - 0.25:
						hole = true   # Rampe stößt hier durch die Decke
						break
					if absf(h - y) <= 0.25:
						road_here = true
				if hole:
					continue
				var yy := y - (0.1 if road_here else 0.0)
				var a := Vector3(c.x - cell * 0.5, yy, c.y - cell * 0.5)
				var b := Vector3(c.x + cell * 0.5, yy, c.y - cell * 0.5)
				var cc := Vector3(c.x - cell * 0.5, yy, c.y + cell * 0.5)
				var d2 := Vector3(c.x + cell * 0.5, yy, c.y + cell * 0.5)
				st.set_color(Color(0.6, 0.6, 0.58))
				st.set_normal(Vector3.UP)
				for v: Vector3 in [a, cc, b, b, cc, d2]:
					st.add_vertex(v)
				var o := Vector3(0, -0.4, 0)
				st.set_color(Color(0.5, 0.5, 0.49))
				st.set_normal(Vector3.DOWN)
				for v: Vector3 in [a + o, b + o, cc + o, b + o, d2 + o, cc + o]:
					st.add_vertex(v)
		# Brüstung am Rand, offen wo die Straße auf dieser Ebene hinausführt
		var edges: Array = [[box.position, Vector2(box.end.x, box.position.y)], [Vector2(box.position.x, box.end.y), box.end],
			[box.position, Vector2(box.position.x, box.end.y)], [Vector2(box.end.x, box.position.y), box.end]]
		for e: Array in edges:
			var p0: Vector2 = e[0]
			var p1: Vector2 = e[1]
			var ln := p0.distance_to(p1)
			var nseg := int(ceil(ln / 2.0))
			for k in nseg:
				var q0 := p0.lerp(p1, float(k) / nseg)
				var q1 := p0.lerp(p1, float(k + 1) / nseg)
				var mid := (q0 + q1) * 0.5
				var exit := false
				for pr: Array in pts:
					if (pr[0] as Vector2).distance_to(mid) < hw + 2.5 and absf(float(pr[1]) - y) < 2.0:
						exit = true
						break
				if exit:
					continue
				var v0 := Vector3(q0.x, y - 0.4, q0.y)
				var v1 := Vector3(q1.x, y - 0.4, q1.y)
				var v2 := Vector3(q0.x, y + 1.1, q0.y)
				var v3 := Vector3(q1.x, y + 1.1, q1.y)
				st.set_color(Color(0.72, 0.72, 0.7) if lv % 2 == 0 else Color(0.68, 0.68, 0.66))
				st.set_normal(Vector3.UP)
				for v: Vector3 in [v0, v1, v2, v2, v1, v3]:
					st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := Visuals.surface_mat(0.9, 0.2)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.add_to_group("dressing")
	mi.add_to_group("garage")
	race.add_child(mi)
	# Stützenraster, nicht auf Fahrbahnen
	var col_xf: Array = []
	var lamp_xf: Array = []
	var x := box.position.x + 0.4
	while x <= box.end.x:
		var z := box.position.y + 0.4
		while z <= box.end.y:
			var c := Vector2(x, z)
			var free := true
			for pr: Array in pts:
				if (pr[0] as Vector2).distance_to(c) < hw + 0.9:
					free = false
					break
			if free:
				var h := levels * GM_FLOOR
				col_xf.append(Transform3D(Basis().scaled(Vector3(0.6, h, 0.6)), Vector3(x, g0 + h * 0.5, z)))
			for lv in range(1, levels + 1):
				# Leuchte nur unter echter Decke: nicht über Rampen-Durchbrüchen, nicht dicht über einer Fahrbahn
				var lp := Vector2(x + 3.7, z + 3.7)
				var ly := g0 + lv * GM_FLOOR - 0.46
				if not box.has_point(lp):
					continue
				var ok := true
				for pr: Array in pts:
					if (pr[0] as Vector2).distance_to(lp) > hw + 2.5:
						continue
					var h: float = pr[1]
					if h > ly - 3.6 and h < ly + 0.6:
						ok = false
						break
				if ok:
					lamp_xf.append(Transform3D(Basis().scaled(Vector3(2.4, 0.08, 0.25)), Vector3(lp.x, ly, lp.y)))
			z += 7.5
		x += 7.5
	var bx := BoxMesh.new()
	bx.size = Vector3.ONE
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.7, 0.7, 0.68)
	cm.roughness = 0.9
	bx.material = cm
	Props.multi(race, bx, col_xf, true, "dressing")
	for cx: Transform3D in col_xf:
		Solids.box(race, bx.get_aabb(), cx, false, null, 0.0, 0.0)
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color("eef4ff")
	lamp.emission_enabled = true
	lamp.emission = Color("dfe9ff")
	lamp.emission_energy_multiplier = 3.0
	var lb := BoxMesh.new()
	lb.size = Vector3.ONE
	lb.material = lamp
	Props.multi(race, lb, lamp_xf, false, "dressing")


## Abstand der Physik-Wand (Track.WL/WR) zur Mitte, ohne Wand die Fahrbahnkante + 1 m
func _wall(pth: Track, i: int, side: float) -> float:
	var w: float = pth.WL[i] if side < 0.0 else pth.WR[i]
	return w if w > 0.0 else pth.hw + 1.0


## Halbe Gebäudebreite an Index i zu einer Seite: bis max, aber nicht über eine andere Fahrbahn
func _garage_w(b: Track, i: int, side: float, mx: float) -> float:
	var n := b.normal_at(i) * side
	var w := b.hw + 1.2
	while w < mx:
		var q := b.P[i] + n * (w + 1.0)
		var hit := false
		for o: Track in T.paths():
			if o == b:
				continue
			var nr: Array = o.nearest(q)
			if nr[1] < o.hw + 2.0:
				hit = true
				break
		if hit:
			break
		w += 1.0
	return w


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
					Solids.box(race, mi.mesh.get_aabb(), mi.transform)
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
				if _blocks_below(pth, c, Vector2(nrm.y, -nrm.x), H):
					continue
				var y := S.height(c.x, c.y) - 0.1
				var guard := 0
				while y < H - 1.0 and guard < 4:
					var nm: String = names[rng.randi() % names.size()]
					var hgt := maxf(Props.size("port", nm).y, 2.5)
					# oberste Lage bündig unter der Fahrbahn
					var yy := minf(y, H - 0.06 - hgt)
					var dxf := _xf(c, yy, yaw + rng.randf_range(-0.01, 0.01))
					_add_batch("port", nm, dxf)
					_nosolid[dxf.origin] = true   # trägt die Fahrbahn: kein fester Körper (Wände des Decks halten)
					y = yy + hgt
					guard += 1


## Ragt ein 40-Fuß-Container (Mitte c, Längsachse f) in eine tiefere Fahrbahn (Containertunnel)?
func _blocks_below(pth: Track, c: Vector2, f: Vector2, H: float) -> bool:
	var n := Vector2(-f.y, f.x)
	for o: Track in T.paths():
		if o == pth:
			continue
		var nr: Array = o.nearest(c)
		var j0: int = nr[0]
		if o.P[j0].distance_to(c) > 40.0:
			continue
		for a in 7:
			for b in 3:
				var q := c + f * (6.4 * (a / 3.0 - 1.0)) + n * (1.4 * (b - 1))
				var r: Array = o.nearest(q, j0)
				var j: int = r[0]
				if o.H[j] > H - 2.5:
					continue
				var keep := maxf(maxf(o.WL[j], o.WR[j]), o.hw) + 0.6
				if q.distance_to(o.P[j]) < keep:
					return true
	return false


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
