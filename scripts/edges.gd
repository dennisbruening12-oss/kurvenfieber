class_name Edges
extends RefCounted
## Echte Streckenbegrenzungen statt farbiger Platzhalter-Wände aus world.gd:
## Hecke (Blätter), Steinmauer, Boxenmauer (Beton), Holzzaun (Feld), Felsbrocken (Fels), Dünenzaun (Strand),
## Bande (Beton-Leitwand mit Rot-Weiß). Die Fahrlogik (Wandabstand) bleibt unverändert.

const TYPES := ["hecke", "mauer", "boxenmauer", "zaun", "feld", "fels", "strand", "bande"]

var race: Node3D
var T: Track
var S: Scenery
var rng := RandomNumberGenerator.new()
var posts: Array = []        # Zaunpfosten-Transforms
var rails: Array = []        # Zaunlatten-Transforms
var rocks: Array = []        # Felsbrocken
var cards: Array = []        # Blätterbüschel der Hecken
var tools := {}              # Material -> SurfaceTool


static func build(r: Node3D, track: Track, scen: Scenery) -> void:
	var e := Edges.new()
	e.race = r
	e.T = track
	e.S = scen
	e.rng.seed = track.title.hash() + 31
	e._run()


func _run() -> void:
	for t in TYPES:
		_hide("bounds_" + t)
	_surfaces()
	_build_hash()
	for pth: Track in T.paths():
		for side: float in [-1.0, 1.0]:
			_side(pth, side)
	for key in tools:
		var st: SurfaceTool = tools[key][0]
		st.generate_normals()
		st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = tools[key][1]
		mi.add_to_group("dressing")
		race.add_child(mi)
	_flush_multi()
	_jumps()
	_step_solids()
	_debug_hide()


## Strecken, deren Abkürzung gleich an der Einfahrt steil ansteigt: Böschung lückenlos fest, Auffahrt nur von vorn.
## Andere Strecken vor dem Eintragen mit tests/stil_fahrt prüfen: auf Hafen und Autobahn blieben Bots hängen.
static func steile_rampe(t: Track) -> bool:
	return str(t.layout.get("id", "")) == "felsenschlucht"


## Höhere Fahrbahn neben einer tieferen (Abzweig am Hang, Felssims, Bergpfad): die Böschung dazwischen
## ist fest. Ein Quader entlang der Kante der höheren Bahn, wirksam nur unterhalb ihrer Oberfläche,
## also nur für Karts auf der tieferen Bahn. Unter Brücken/Decks (Gelände tief) bleibt alles frei.
func _step_solids() -> void:
	if S == null:
		return
	var n_add := 0
	for pth: Track in T.paths():
		var i := 0
		while i < pth.N:
			var i0 := i
			i += 2
			if pth.GAP[i0] or pth.TUNNEL[i0] or pth.in_warp(i0):
				continue
			var frei := 4.0 if steile_rampe(T) else 6.0
			if pth.main != null and (pth.SS[i0] < frei or pth.L - pth.SS[i0] < frei):
				continue   # Ein-/Ausfahrt des Abzweigs frei lassen
			var fwd := Vector2(cos(pth.TA[i0]), sin(pth.TA[i0]))
			var i1 := mini(i0 + 2, pth.N - 1)
			var seg := maxf(pth.P[i0].distance_to(pth.P[i1]), 1.0)
			for side: float in [-1.0, 1.0]:
				var e: Vector2 = pth.P[i0] + pth.normal_at(i0) * side * (pth.hw + 0.8)
				var lower := _lower_road_at(pth, e, pth.H[i0])
				if lower > 9000.0:
					continue
				# Brücke/Deck: die tiefere Bahn läuft unter der Mitte der höheren durch -> frei lassen
				if _lower_road_at(pth, pth.P[i0], pth.H[i0], true) < 9000.0:
					continue
				# Deck auf Stützen/Containern (Gelände weit unter der Fahrbahn): darunter ist Platz
				if pth.H[i0] - S.height(pth.P[i0].x, pth.P[i0].y) > 3.5 and pth.H[i0] - lower > 3.5:
					continue
				var top := pth.H[i0] - 0.35
				if top < lower + 0.3:
					continue
				var c := e + fwd * seg * 0.5
				var vorher: int = race.solids.size()
				Solids.add(race, c, fwd, seg * 0.5 + 0.3, 0.45, lower - 1.5, top)
				# Rampe steigt: das Wandstück ragt am Anfang über die Fahrbahn, wer oben fährt, darf nicht dagegen stoßen
				if steile_rampe(T) and race.solids.size() > vorher:
					race.solids[-1]["oben"] = pth
				n_add += 1
				if OS.get_environment("DBG") == "2":
					print("  Böschung ", "abzweig" if pth.main != null else "main", " s=", int(pth.SS[i0]), " H=", snappedf(pth.H[i0], 0.1), " unten=", snappedf(lower, 0.1))
	if OS.get_environment("DBG") != "":
		print("Edges: Böschungen fest ", n_add)


## Höhe einer anderen, mindestens 0,6 m tieferen Fahrbahn, auf deren befahrbarer Fläche p liegt (sonst 9999)
func _lower_road_at(pth: Track, p: Vector2, h: float, core: bool = false) -> float:
	var c := Vector2i(floori(p.x / HCELL), floori(p.y / HCELL))
	var best := 99999.0
	# Eine Zelle reicht nur sicher 8 m, die Wand liegt bis zu 11 m neben der Mitte
	var weit := 2 if steile_rampe(T) else 1
	for dz in range(-weit, weit + 1):
		for dx in range(-weit, weit + 1):
			for e: Array in _hash.get(c + Vector2i(dx, dz), []):
				var o: Track = e[0]
				var j: int = e[1]
				if o == pth:
					continue
				var oh: float = o.H[j]
				if o.TUNNEL[j]:
					continue   # Containertunnel unter dem Deck: hat eigene Wände
				if h - oh < 0.6 or h - oh > 12.0:
					continue
				var rel: Vector2 = p - o.P[j]
				var along := absf(rel.dot(Vector2(cos(o.TA[j]), sin(o.TA[j]))))
				if along > 1.6:
					continue
				var lat := rel.dot(o.normal_at(j))
				var ow: float = o.WR[j] if lat > 0.0 else o.WL[j]
				if ow <= 0.0:
					ow = o.hw + 2.0
				if core:
					ow = o.hw * 0.5
				if absf(lat) < ow:
					best = minf(best, oh)
	return best


## Sprungschanzen: Track.JUMP[i] = Zusatzhöhe (vom Strecken-Thread). Seitenwände aus Beton,
## gelb-schwarze Kante am Absprung, Pfeile auf der Rampe.
func _jumps() -> void:
	if not ("JUMP" in T):
		return
	var side_st := SurfaceTool.new()
	side_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lip_st := SurfaceTool.new()
	lip_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for pth: Track in T.paths():
		if not ("JUMP" in pth) or pth.JUMP.size() != pth.N:
			continue
		for i in pth.N:
			var j := (i + 1) % pth.N
			if not pth.closed and j == 0:
				break
			var ji: float = pth.JUMP[i]
			var jj: float = pth.JUMP[j]
			if ji < 0.02 and jj < 0.02:
				continue
			any = true
			var hw := Track.HW + 0.3
			for sd: float in [-1.0, 1.0]:
				# world.gd hebt die Fahrbahn um JUMP über H an
				var ti := _pp(pth, i, sd * hw, pth.H[i] + ji)
				var tj := _pp(pth, j, sd * hw, pth.H[j] + jj)
				var bi := _pp(pth, i, sd * hw, pth.H[i] - 0.4)
				var bj := _pp(pth, j, sd * hw, pth.H[j] - 0.4)
				for v: Vector3 in [ti, tj, bi, tj, bj, bi]:
					side_st.set_uv(Vector2(pth.SS[i] if v == ti or v == bi else pth.SS[j], v.y) * 0.25)
					side_st.add_vertex(v)
			# Absprungkante: letzter Punkt mit Höhe, danach fällt JUMP ab
			if ji > 0.3 and jj < ji * 0.5:
				for k in 8:
					var x0 := -hw + 2.0 * hw * k / 8.0
					var x1 := -hw + 2.0 * hw * (k + 1) / 8.0
					var c := Color("f5c518") if k % 2 == 0 else Color("161616")
					lip_st.set_color(c)
					var hb: float = pth.H[i] + ji + 0.07
					var back := maxi(i - 1, 0)
					var hk: float = pth.H[back] + pth.JUMP[back] + 0.07
					for v: Vector3 in [_pp(pth, back, x0, hk), _pp(pth, i, x0, hb), _pp(pth, back, x1, hk),
							_pp(pth, i, x0, hb), _pp(pth, i, x1, hb), _pp(pth, back, x1, hk)]:
						lip_st.add_vertex(v)
	if not any:
		return
	side_st.generate_normals()
	var con := StandardMaterial3D.new()
	con.albedo_color = Color("9a9892")
	if ResourceLoader.exists("res://assets/textures/concrete.jpg"):
		con.albedo_texture = load("res://assets/textures/concrete.jpg")
	con.roughness = 0.85
	con.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = side_st.commit()
	mi.material_override = con
	mi.add_to_group("jump_ramp")
	race.add_child(mi)
	lip_st.generate_normals()
	var lm := StandardMaterial3D.new()
	lm.vertex_color_use_as_albedo = true
	lm.roughness = 0.5
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var li := MeshInstance3D.new()
	li.mesh = lip_st.commit()
	li.material_override = lm
	li.add_to_group("jump_ramp")
	race.add_child(li)


func _pp(pth: Track, i: int, lat: float, y: float) -> Vector3:
	var n := pth.normal_at(i)
	var p := pth.P[i] + n * lat
	return Vector3(p.x, y, p.y)


## Nur zum Testen: KF_HIDE=gruppe1,gruppe2 blendet Gruppen aus, KF_HIDE=multi alle MultiMeshes
func _debug_hide() -> void:
	var h := OS.get_environment("KF_HIDE")
	if h == "":
		return
	for c in race.get_children():
		for g in h.split(","):
			if (g == "multi" and c is MultiMeshInstance3D) or c.is_in_group(g):
				c.visible = false


## Weiche Fahrbahnen und Randstreifen: echte Texturen statt Vertexfarbe
func _surfaces() -> void:
	if Stil.on():
		for c in race.get_children():
			if c is MeshInstance3D and (c.is_in_group("road_soft") or c.is_in_group("road_edge")):
				_encode_kinds(c)
				c.material_override = Stil.boden()
			elif c is GeometryInstance3D and c.is_in_group("skirts"):
				c.material_override = Stil.sockel()
			elif c is GeometryInstance3D and c.is_in_group("kerbs"):
				c.material_override = Stil.kerb()
		return
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/ground_surf.gdshader")
	var tex := {"cobble_tex": "cobble.jpg", "dirt_tex": "forest_floor.jpg", "gravel_tex": "gravel.png", "sand_tex": "sand.jpg", "grass_tex": "grass.png", "concrete_tex": "concrete.jpg"}
	for k in tex:
		var p: String = "res://assets/textures/" + tex[k]
		if ResourceLoader.exists(p):
			sm.set_shader_parameter(k, load(p))
	sm.set_shader_parameter("detail_n", Visuals._noise_tex("terrain_dn", 0.05, 5, true, 6.0))
	if T.layout.get("biome", "") == "canyon":
		sm.set_shader_parameter("soil_tint", Vector3(1.3, 0.72, 0.5))
	sm.set_shader_parameter("noise_a", Visuals._noise_tex("terrain_n", 0.02, 5, false))
	if ResourceLoader.exists("res://assets/textures/rock.png"):
		sm.set_shader_parameter("rock_tex", load("res://assets/textures/rock.png"))
	for c in race.get_children():
		if c is MeshInstance3D and (c.is_in_group("road_soft") or c.is_in_group("road_edge")):
			_encode_kinds(c)
			c.material_override = sm


## Untergrund-Art je Vertex fest kodieren (UV2.x = Art), damit der Shader nicht raten muss
const KIND_OF := {
	"pflaster": 0, "erde": 1, "holz": 1, "kies": 2, "sand": 3, "gras": 4, "beton": 5, "schnee": 6, "asphalt": 5, "treibsand": 8,
	"bande": 2, "zaun": 4, "fels": 7, "gebaeude": 0, "container": 5, "kai": 5, "leitplanke": 5, "mauer": 0,
	"hecke": 4, "feld": 4, "strand": 3, "offen": 2, "wasser": 2, "boxenmauer": 5,
}


## Prüft, ob die Vertexfarben linear statt sRGB vorliegen (je nach Godot-Version)
func _colors_linear(cols: PackedColorArray, refs: Array) -> bool:
	var es := 0.0
	var el := 0.0
	for i in range(0, cols.size(), maxi(1, cols.size() / 64)):
		var c: Color = cols[i]
		var bs := 1e9
		var bl := 1e9
		for r in refs:
			var rc: Color = r[0]
			var rl := rc.srgb_to_linear()
			bs = minf(bs, Vector3(c.r - rc.r, c.g - rc.g, c.b - rc.b).length_squared())
			bl = minf(bl, Vector3(c.r - rl.r, c.g - rl.g, c.b - rl.b).length_squared())
		es += bs
		el += bl
	return el < es


func _encode_kinds(mi: MeshInstance3D) -> void:
	var refs: Array = []
	for tbl: Dictionary in [TrackWorld.SURF_COL, TrackWorld.EDGE_COL]:
		for k in tbl:
			refs.append([tbl[k], KIND_OF.get(k, 2)])
	var am := ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var arr: Array = mi.mesh.surface_get_arrays(s)
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var cache := {}
		var lin := _colors_linear(cols, refs)
		var kinds := PackedVector2Array()
		kinds.resize(cols.size())
		for i in cols.size():
			var c: Color = cols[i]
			var kind: int = cache.get(c, -1)
			if kind < 0:
				var best := 1e9
				kind = 2
				for r in refs:
					var rc: Color = r[0]
					if lin:
						rc = rc.srgb_to_linear()
					var dd := Vector3(c.r - rc.r, c.g - rc.g, c.b - rc.b).length_squared()
					if dd < best:
						best = dd
						kind = r[1]
				cache[c] = kind
			kinds[i] = Vector2(float(kind), 0.0)
		arr[Mesh.ARRAY_TEX_UV2] = kinds
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.mesh = am
	if Stil.on():
		return
	# Dämme/Brückenseiten: Naturstein
	var rock := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/rock.png"):
		rock.albedo_texture = load("res://assets/textures/rock.png")
	rock.uv1_triplanar = true
	rock.uv1_world_triplanar = true
	rock.uv1_scale = Vector3(0.12, 0.12, 0.12)
	rock.normal_enabled = true
	rock.normal_texture = Visuals._noise_tex("wall_n", 0.12, 4, true, 6.0)
	rock.roughness = 0.9
	rock.cull_mode = BaseMaterial3D.CULL_DISABLED
	var damm: Material = Stil.sockel() if Stil.on() else rock
	for c in race.get_children():
		if c is GeometryInstance3D and c.is_in_group("skirts"):
			c.material_override = damm if Stil.art != "gipfelsturm" else KulisseGipfelsturm.mat("gelaende")


func _hide(group: String) -> void:
	for c in race.get_children():
		if c.is_in_group(group):
			c.visible = false


# ---------- Wandprofile entlang der Strecke ----------
## Profil: Punkte (x = nach außen ab Wandlinie, y = Höhe), von innen unten über oben nach außen unten
const PROFILES := {
	"hecke": [Vector2(0.0, -0.3), Vector2(0.05, 0.9), Vector2(0.2, 1.55), Vector2(0.6, 1.8), Vector2(1.0, 1.55), Vector2(1.15, 0.9), Vector2(1.2, -0.3)],
	"mauer": [Vector2(0.0, -0.3), Vector2(0.0, 1.25), Vector2(-0.06, 1.25), Vector2(-0.06, 1.42), Vector2(0.56, 1.42), Vector2(0.56, 1.25), Vector2(0.5, 1.25), Vector2(0.5, -0.3)],
	# Stil: niedrige Mauer mit Blumenkasten-Profil vor dem Gehweg
	"gebaeude": [Vector2(0.0, -0.3), Vector2(0.0, 0.42), Vector2(-0.05, 0.42), Vector2(-0.05, 0.6), Vector2(0.0, 0.66), Vector2(0.36, 0.66), Vector2(0.41, 0.6), Vector2(0.41, 0.42), Vector2(0.36, 0.42), Vector2(0.36, -0.3)],
	"leitplanke": [Vector2(-0.05, -0.2), Vector2(-0.05, 0.12), Vector2(0.06, 0.34), Vector2(0.08, 0.84), Vector2(0.08, 0.95), Vector2(0.4, 0.95), Vector2(0.46, 0.34), Vector2(0.6, 0.12), Vector2(0.6, -0.2)],
	"boxenmauer": [Vector2(0.0, -0.3), Vector2(0.0, 1.2), Vector2(0.35, 1.2), Vector2(0.35, -0.3)],
	"bande": [Vector2(-0.05, -0.2), Vector2(-0.05, 0.08), Vector2(0.08, 0.3), Vector2(0.16, 0.95), Vector2(0.44, 0.95), Vector2(0.52, 0.3), Vector2(0.65, 0.08), Vector2(0.65, -0.2)],
}


func _side(pth: Track, side: float) -> void:
	var run: Array = []   # Indizes einer zusammenhängenden Wand gleichen Typs
	var run_t := ""
	var last := pth.N if pth.closed else pth.N - 1
	for i in last + 1:
		var ii := i % pth.N
		var bt: String = pth.BL[ii] if side < 0.0 else pth.BR[ii]
		if bt != "boxenmauer" and Scenery.pit_zone(pth, ii, side):
			bt = "offen"   # Ein-/Ausfahrt der Boxengasse frei lassen
		var w: float = pth.WL[ii] if side < 0.0 else pth.WR[ii]
		# Hecke der Hauptlinie bleibt vor einer Abkürzungs-Einfahrt stehen: man fährt durch sie hindurch (Sichtschutz)
		var screen := bt == "hecke" and pth.main == null and _near_branch_end(pth, ii, side)
		var hid := pth.wall_hidden(ii, side) and not screen
		# Wand läge mitten auf einer anderen befahrbaren Fläche (Nachbarstück derselben Strecke, Boxengasse,
		# Abzweig): dort hält einen die Physik nicht auf, also auch keine Wand zeigen
		if not hid and not screen and w > 0.0 and bt != "boxenmauer" and _inside_other(pth, ii, side):
			hid = true
		var ok := i < last + 1 and w > 0.0 and not pth.GAP[ii] and not pth.TUNNEL[ii] and not pth.in_warp(ii) and (bt in TYPES or (Stil.on() and bt in ["gebaeude", "leitplanke"])) and not hid
		if ok and bt == run_t:
			run.append(ii)
			continue
		_finish(pth, side, run_t, run)
		run = [ii] if ok else []
		run_t = bt if ok else ""
	_finish(pth, side, run_t, run)


## Raster aller Fahrbahnpunkte (8-m-Zellen) für schnelle Nachbarsuche
const HCELL := 8.0
var _hash := {}

func _build_hash() -> void:
	for pth: Track in T.paths():
		for j in pth.N:
			var key := Vector2i(floori(pth.P[j].x / HCELL), floori(pth.P[j].y / HCELL))
			if not _hash.has(key):
				_hash[key] = []
			_hash[key].append([pth, j])


func _inside_other(pth: Track, i: int, side: float) -> bool:
	var wp: Array = _wall_point(pth, i, side)
	var p: Vector2 = wp[0]
	var h: float = wp[2]
	var c := Vector2i(floori(p.x / HCELL), floori(p.y / HCELL))
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			for e: Array in _hash.get(c + Vector2i(dx, dz), []):
				var o: Track = e[0]
				var j: int = e[1]
				if o == pth:
					# dasselbe Stück der eigenen Strecke zählt nicht
					var ds := absf(pth.SS[j] - pth.SS[i])
					if pth.closed:
						ds = minf(ds, pth.L - ds)
					if ds < 40.0:
						continue
				if absf(o.H[j] - h) > 2.5:
					continue
				var rel: Vector2 = p - o.P[j]
				var lat := rel.dot(o.normal_at(j))
				var along := absf(rel.dot(Vector2(cos(o.TA[j]), sin(o.TA[j]))))
				if along > 1.6:
					continue
				var ow: float = o.WR[j] if lat > 0.0 else o.WL[j]
				if ow <= 0.0:
					ow = o.hw + 2.0
				if absf(lat) < ow - 0.4:
					return true
	return false


func _near_branch_end(pth: Track, i: int, side: float) -> bool:
	var wp: Vector2 = _wall_point(pth, i, side)[0]
	for b: Track in pth.branches:
		if b.is_pit or b.N < 2:
			continue
		var nr: Array = b.nearest(wp)
		var bj: int = nr[0]
		# ganze Mündung abdecken (bis zu den Abzweig-Wänden), sonst bleibt eine Lücke in der Hecke
		if nr[1] > maxf(maxf(b.WL[bj], b.WR[bj]), b.hw + 2.0) + 1.5:
			continue
		var sb: float = b.SS[nr[0]]
		if sb < 55.0 or b.L - sb < 55.0:
			return true
	return false


func _finish(pth: Track, side: float, bt: String, run: Array) -> void:
	if run.size() < 2:
		return
	match bt:
		"gebaeude", "leitplanke":
			_extrude(pth, side, bt, run)
		"hecke", "mauer", "boxenmauer", "bande":
			_extrude(pth, side, bt, run)
			if bt == "hecke" and Stil.info("heckenblatt", true):
				_hedge_cards(pth, side, run)
		"zaun", "feld", "strand":
			if not Stil.info("eigener_zaun", false):
				_fence(pth, side, run, bt == "strand")
		"fels":
			if not Stil.on():
				_rocks(pth, side, run)


func _wall_point(pth: Track, i: int, side: float) -> Array:
	var w: float = pth.WL[i] if side < 0.0 else pth.WR[i]
	var n := pth.normal_at(i) * side
	var p: Vector2 = pth.P[i] + n * w
	return [p, n, pth.H[i]]


func _extrude(pth: Track, side: float, bt: String, run: Array) -> void:
	var prof: Array = Stil.info("profil", {}).get(bt, PROFILES[bt]) if Stil.on() else PROFILES[bt]
	var key := bt
	if not tools.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[key] = [st, _mat(bt)]
	var st: SurfaceTool = tools[key][0]
	var stil := Stil.on()
	# Profil-Länge für v-Koordinate
	var vlen: Array[float] = [0.0]
	for k in range(1, prof.size()):
		vlen.append(vlen[k - 1] + (prof[k] as Vector2).distance_to(prof[k - 1]))
	var rows: Array = []
	var u := 0.0
	var prev := Vector2.INF
	# Wandlinie glätten (gleitender Mittelwert): sonst wird die Bande durch kleine Sprünge im
	# Wandabstand wellig
	var raw: Array = []
	for idx in run.size():
		raw.append(_wall_point(pth, run[idx], side))
	var smooth: Array = []
	var win := 4
	for idx in raw.size():
		var sp := Vector2.ZERO
		var sn := Vector2.ZERO
		var sh := 0.0
		var cnt := 0
		for o in range(-win, win + 1):
			var j := idx + o
			if j < 0 or j >= raw.size():
				continue
			sp += raw[j][0]
			sn += raw[j][1]
			sh += raw[j][2]
			cnt += 1
		# Enden nicht verschieben (Anschluss an andere Begrenzungen)
		var keep_w := clampf(minf(idx, raw.size() - 1 - idx) / float(win), 0.0, 1.0)
		smooth.append([(raw[idx][0] as Vector2).lerp(sp / cnt, keep_w), (sn / cnt).normalized(), lerpf(raw[idx][2], sh / cnt, keep_w)])
	for idx in run.size():
		var wp: Array = smooth[idx]
		var p: Vector2 = wp[0]
		var n: Vector2 = wp[1]
		var h: float = wp[2]
		if prev != Vector2.INF:
			u += p.distance_to(prev)
		prev = p
		var row: Array = []
		for k in prof.size():
			var q: Vector2 = prof[k]
			var jitter := 0.0
			if bt == "hecke" and k > 0 and k < prof.size() - 1:
				jitter = (sin(u * 1.7 + k * 2.1) + sin(u * 0.53 + k)) * 0.07
			var xz := p + n * (q.x + jitter)
			row.append([Vector3(xz.x, h + q.y + jitter * 0.6, xz.y), u, vlen[k]])
		rows.append(row)
	for r in range(1, rows.size()):
		var a: Array = rows[r - 1]
		var b: Array = rows[r]
		var stripe := int(floor(a[0][1] / 2.0)) % 2 == 0
		for k in range(1, prof.size()):
			var v00: Array = a[k - 1]
			var v01: Array = a[k]
			var v10: Array = b[k - 1]
			var v11: Array = b[k]
			var col := Color.WHITE
			if bt == "bande" and k >= 3 and k <= 5:
				col = Color("c8281e") if stripe else Color("f2f2f2")
			var sk: Array = Stil.kante(bt, k, prof.size() - 1, a[0][1]) if stil else []
			# Dreiecke so orientieren, dass die Außenseite zur Fahrbahn zeigt (Richtung egal: beidseitiges Material)
			for vv: Array in [v00, v10, v11, v00, v11, v01]:
				if stil:
					st.set_color(sk[0])
					st.set_uv2(Vector2(sk[1], sk[2]))
				else:
					st.set_color(col)
				# Laub: UV.y ist die Beweglichkeit im Wind (0..1). Mit Metern statt 0..1 wehte die Hecke auf die Fahrbahn
				st.set_uv(Vector2(vv[1], minf(vv[2] * 0.12, 0.45) if stil and sk[1] == StilMesh.LAUB else vv[2]))
				st.add_vertex(vv[0])


func _mat(bt: String) -> Material:
	if Stil.on():
		return Stil.mat()
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	match bt:
		"hecke":
			m.albedo_texture = _leaf_tex(false)
			m.albedo_color = Color(0.55, 0.7, 0.45)
			m.normal_enabled = true
			m.normal_texture = Visuals._noise_tex("hedge_n", 0.25, 4, true, 10.0)
			m.uv1_scale = Vector3(0.7, 0.7, 0.7)
			m.roughness = 0.85
		"mauer":
			if ResourceLoader.exists("res://assets/textures/rock.png"):
				m.albedo_texture = load("res://assets/textures/rock.png")
			m.albedo_color = Color(0.86, 0.82, 0.76)
			m.normal_enabled = true
			m.normal_texture = Visuals._noise_tex("wall_n", 0.12, 4, true, 6.0)
			m.uv1_scale = Vector3(0.45, 0.45, 0.45)
			m.roughness = 0.9
		"boxenmauer", "bande":
			if ResourceLoader.exists("res://assets/textures/concrete.jpg"):
				m.albedo_texture = load("res://assets/textures/concrete.jpg")
			m.albedo_color = Color(0.92, 0.92, 0.9)
			m.uv1_scale = Vector3(0.35, 0.35, 0.35)
			m.roughness = 0.8
	return m


# ---------- Hecke: Blätterbüschel auf der Oberfläche ----------
func _hedge_cards(pth: Track, side: float, run: Array) -> void:
	for idx in run.size():
		var wp: Array = _wall_point(pth, run[idx], side)
		var p: Vector2 = wp[0]
		var n: Vector2 = wp[1]
		var f := Vector2(-n.y, n.x)
		for c in 5:
			var t := rng.randf()
			# Punkt auf der Außenhaut der Hecke (Profil)
			var px: float
			var py: float
			if t < 0.4:
				px = rng.randf_range(-0.05, 0.15)
				py = rng.randf_range(0.1, 1.5)
			elif t < 0.75:
				px = rng.randf_range(0.1, 1.1)
				py = rng.randf_range(1.45, 1.85)
			else:
				px = rng.randf_range(1.0, 1.25)
				py = rng.randf_range(0.1, 1.5)
			var q := p + n * px + f * rng.randf_range(-1.3, 1.3)
			var sc := rng.randf_range(0.5, 0.85)
			var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.6, 0.6))
			cards.append(Transform3D(b.scaled(Vector3.ONE * sc), Vector3(q.x, wp[2] + py, q.y)))


# ---------- Zaun ----------
func _fence(pth: Track, side: float, run: Array, beach: bool) -> void:
	var next := -1.0
	var prev_top := Vector3.INF
	for idx in run.size():
		var i: int = run[idx]
		var s: float = pth.SS[i]
		if s < next:
			continue
		next = s + (2.0 if beach else 2.6)
		var wp: Array = _wall_point(pth, i, side)
		var p: Vector2 = wp[0] + (wp[1] as Vector2) * 0.3
		var h: float = wp[2]
		var hh := 0.9 if beach else 1.15
		posts.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)).scaled(Vector3(1, hh + 0.35, 1)), Vector3(p.x, h - 0.35, p.y)))
		var top := Vector3(p.x, h, p.y)
		if prev_top != Vector3.INF and prev_top.distance_to(top) < 4.0:
			for ry: float in ([0.45, 0.85] if not beach else [0.6]):
				var a := prev_top + Vector3.UP * ry
				var b := top + Vector3.UP * ry
				var mid := (a + b) * 0.5
				var dir := (b - a)
				var len := dir.length()
				var basis := Basis.looking_at(dir.normalized(), Vector3.UP) * Basis.from_scale(Vector3(1, 1, len))
				rails.append(Transform3D(basis, mid))
		prev_top = top


# ---------- Felsbrocken ----------
func _rocks(pth: Track, side: float, run: Array) -> void:
	var next := -1.0
	for idx in run.size():
		var i: int = run[idx]
		var s: float = pth.SS[i]
		if s < next:
			continue
		next = s + rng.randf_range(2.5, 4.5)
		var wp: Array = _wall_point(pth, i, side)
		var p: Vector2 = wp[0] + (wp[1] as Vector2) * rng.randf_range(0.6, 1.4)
		var sc := rng.randf_range(0.9, 1.9)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3))
		rocks.append(Transform3D(b.scaled(Vector3(sc, sc * rng.randf_range(0.6, 1.0), sc)), Vector3(p.x, wp[2] - sc * 0.35, p.y)))


func _flush_multi() -> void:
	if not cards.is_empty():
		var cm := _card_mesh()
		var lm := StandardMaterial3D.new()
		lm.albedo_texture = _leaf_tex(true)
		lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		lm.alpha_scissor_threshold = 0.4
		lm.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		lm.cull_mode = BaseMaterial3D.CULL_DISABLED
		lm.roughness = 0.8
		lm.backlight_enabled = true
		lm.backlight = Color(0.25, 0.35, 0.12)
		cm.surface_set_material(0, lm)
		Props.multi(race, cm, cards, true, "dressing", 220.0)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("6b4f36")
	wood.albedo_texture = Visuals._noise_tex("wood_a", 0.08, 3, false, 0.0, Visuals._ramp(Color(0.75, 0.68, 0.6), Color(1.0, 0.95, 0.9)))
	wood.uv1_scale = Vector3(1.0, 6.0, 1.0)
	wood.roughness = 0.85
	if not posts.is_empty():
		var pm := BoxMesh.new()
		pm.size = Vector3(0.12, 1.0, 0.12)
		pm.material = wood
		# Pfosten: Ursprung unten
		var pmesh := _shift(pm, Vector3(0, 0.5, 0))
		Props.multi(race, pmesh, posts, true, "dressing", 200.0)
	if not rails.is_empty():
		var rm := BoxMesh.new()
		rm.size = Vector3(0.05, 0.1, 1.0)
		rm.material = wood
		Props.multi(race, rm, rails, true, "dressing", 200.0)
	if not rocks.is_empty() and ResourceLoader.exists(Scenery.ROCK_PATH):
		var scn: PackedScene = load(Scenery.ROCK_PATH)
		var root := scn.instantiate()
		var meshes := root.find_children("*", "MeshInstance3D", true, false)
		if not meshes.is_empty():
			var mi: MeshInstance3D = meshes[0]
			var m: Mesh = mi.mesh
			# Fels auf ca. 1,6 m normieren
			var bb := m.get_aabb()
			var k := 1.6 / maxf(0.01, maxf(bb.size.x, bb.size.z))
			var xs: Array = []
			for xf: Transform3D in rocks:
				xs.append(xf * Transform3D(Basis().scaled(Vector3.ONE * k), -bb.get_center() * k + Vector3(0, bb.size.y * 0.5 * k, 0)))
			Props.multi(race, m, xs, true, "dressing", 260.0)
		root.free()


func _shift(bm: PrimitiveMesh, off: Vector3) -> ArrayMesh:
	var arr := bm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i] += off
	arr[Mesh.ARRAY_VERTEX] = v
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.surface_set_material(0, bm.material)
	return am


## Zwei gekreuzte Blätterkarten, 1 m groß, Mitte im Ursprung
func _card_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in 2:
		var ax := Vector3(1, 0, 0) if r == 0 else Vector3(0, 0, 1)
		var nr := Vector3(0, 0, 1) if r == 0 else Vector3(1, 0, 0)
		var c := [-ax * 0.5 + Vector3.DOWN * 0.5, ax * 0.5 + Vector3.DOWN * 0.5, ax * 0.5 + Vector3.UP * 0.5, -ax * 0.5 + Vector3.UP * 0.5]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(nr.lerp(Vector3.UP, 0.5).normalized())
			st.set_uv(uv[k])
			st.add_vertex(c[k])
	return st.commit()


## Blättertextur, prozedural: viele kleine Blätter in Grüntönen (mit Alpha für Karten, ohne für den Heckenkörper)
static var _leaf_cache := {}
static func _leaf_tex(alpha: bool) -> Texture2D:
	if _leaf_cache.has(alpha):
		return _leaf_cache[alpha]
	var sz := 256
	var img := Image.create(sz, sz, true, Image.FORMAT_RGBA8)
	img.fill(Color(0.1, 0.18, 0.07, 0.0 if alpha else 1.0))
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var count := 300 if alpha else 520
	for n in count:
		var cx := r.randf() * sz
		var cy := r.randf() * sz
		if alpha and Vector2(cx, cy).distance_to(Vector2(sz, sz) * 0.5) > sz * 0.46:
			continue
		var ang := r.randf() * TAU
		var ln := r.randf_range(7.0, 13.0)
		var wd := ln * r.randf_range(0.35, 0.5)
		var col := Color.from_hsv(r.randf_range(0.22, 0.3), r.randf_range(0.55, 0.8), r.randf_range(0.25, 0.6))
		var ca := cos(ang)
		var sa := sin(ang)
		for yy in range(int(cy - ln), int(cy + ln) + 1):
			for xx in range(int(cx - ln), int(cx + ln) + 1):
				var dx := xx - cx
				var dy := yy - cy
				var u := (dx * ca + dy * sa) / ln
				var v := (-dx * sa + dy * ca) / wd
				var d := u * u + v * v
				if d <= 1.0:
					var px := posmod(xx, sz)
					var py := posmod(yy, sz)
					# heller zur Mitte, Blattader
					var shade := 1.0 - d * 0.35 + (0.12 if absf(v) < 0.08 else 0.0)
					img.set_pixel(px, py, Color(col.r * shade, col.g * shade, col.b * shade, 1.0))
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_leaf_cache[alpha] = t
	return t
