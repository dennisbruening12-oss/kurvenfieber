class_name TrackWorld
extends RefCounted
## Baut die Fahrbahn in 3D: Asphalt/Pflaster/Erde je nach Untergrund, Randstreifen, Curbs,
## Begrenzungen (Bande, Zaun, Fels, Gebäude, Container ...), Brücken, Boxengasse, Start/Ziel
## und Startaufstellung. Gilt für alle Pfade (Hauptlinie, Abzweigungen, Boxengasse).
## Platzhalter-Optik: Der Grafik-Thread kann über die Gruppen (bounds_<art>, buildings, grid_marks,
## pit_<stil>) Materialien tauschen oder Modelle ersetzen.

const ROAD_SHADER := true   # 19.12.: Fahrbahn mit shaders/road.gdshader (Markierungen, Reifenspuren, Pfützen)
const SURF_COL := {
	"asphalt": Color("4b4c4f"), "beton": Color("8a8a86"), "pflaster": Color("7d6e63"), "holz": Color("8a6440"),
	"erde": Color("7a5a3a"), "kies": Color("9a9184"), "sand": Color("d8c08a"), "schnee": Color("e8eef4"), "gras": Color("5f8f45"),
	"treibsand": Color("b8955a"),
}
const EDGE_COL := {
	"bande": Color("e6dccb"), "zaun": Color("6f8f4a"), "fels": Color("8a8378"), "gebaeude": Color("b9b4ab"),
	"container": Color("9a9690"), "leitplanke": Color("7a7a78"), "mauer": Color("a39c90"), "hecke": Color("5d8a48"),
	"feld": Color("6f9a4e"), "strand": Color("dcc48e"), "offen": Color("6f6f72"), "wasser": Color("6f6f72"), "boxenmauer": Color("8f8f8f"),
}
const FACADES := [Color("e8d9c0"), Color("d9b48f"), Color("c97c5d"), Color("efe6d2"), Color("b9c7d4"), Color("d6cfa3"), Color("a8b89a"), Color("e3c1b4")]
const CONT_COL := [Color("c0392b"), Color("2e86c1"), Color("27ae60"), Color("f39c12"), Color("7d3c98"), Color("16a085")]

var race: Node3D
var T: Track
var pit_block: Node3D


static func build(r: Node3D, track: Track) -> TrackWorld:
	var w := TrackWorld.new()
	w.race = r
	w.T = track
	w._run()
	return w


func _run() -> void:
	for pth in T.paths():
		_road(pth)
		_walls(pth)
		_skirts(pth)
		_part_ramps(pth)
	_pit()
	_start()


## Teilrampen (nur über einen Teil der Breite, jumps[].lat/w): Keil aus Beton mit
## Asphalt-Oberseite, gelb-schwarzer Kante und Seitenwänden. Physik: Track.jump_h + race._ramp_sides.
func _part_ramps(pth: Track) -> void:
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side_st := SurfaceTool.new()
	side_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for j in pth.jumps:
		var w: float = float(j["w"])
		if w >= 2.0 * Track.HW:
			continue
		any = true
		var l0: float = float(j["lat"]) - w * 0.5
		var l1: float = float(j["lat"]) + w * 0.5
		var s0: float = j["s0"]
		var ln: float = j["s1"] - j["s0"]
		var n := maxi(4, int(ln / 1.0))
		for q in n:
			var sa := s0 + ln * q / n
			var sb := s0 + ln * (q + 1) / n
			var ha: float = float(j["h"]) * q / n
			var hb: float = float(j["h"]) * (q + 1) / n
			var ia := pth.idx_at(sa)
			var ib := pth.idx_at(sb)
			var ca := pth.point_at(sa)
			var cb := pth.point_at(sb)
			var na := pth.normal_at(ia)
			var nb := pth.normal_at(ib)
			var ga := pth.H[ia] + 0.04
			var gb := pth.H[ib] + 0.04
			var p := func(c: Vector2, nn: Vector2, lat: float, y: float) -> Vector3:
				var xz := c + nn * lat
				return Vector3(xz.x, y, xz.y)
			top.set_color(Color("3c3d40") if q % 2 == 0 else Color("37383b"))
			if q == n - 1:
				top.set_color(Color("f5c518"))
			_quad(top, p.call(ca, na, l0, ga + ha), p.call(cb, nb, l0, gb + hb), p.call(ca, na, l1, ga + ha), p.call(cb, nb, l1, gb + hb))
			for lat in [l0, l1]:
				_quad(side_st, p.call(ca, na, lat, ga - 0.3), p.call(cb, nb, lat, gb - 0.3), p.call(ca, na, lat, ga + ha), p.call(cb, nb, lat, gb + hb))
		# Stirnseite an der Kante
		var se: float = j["s1"]
		var ie := pth.idx_at(se)
		var ce := pth.point_at(se)
		var ne := pth.normal_at(ie)
		var ge := pth.H[ie] + 0.04
		var a0 := Vector3(ce.x + ne.x * l0, ge - 0.3, ce.y + ne.y * l0)
		var a1 := Vector3(ce.x + ne.x * l1, ge - 0.3, ce.y + ne.y * l1)
		var hj: float = float(j["h"])
		_quad(side_st, a0, a1, a0 + Vector3(0, hj + 0.3, 0), a1 + Vector3(0, hj + 0.3, 0))
	if not any:
		return
	top.generate_normals()
	var tm := _vmat(0.85)
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	tm.vertex_color_is_srgb = true   # Farben oben sind sRGB-Werte, sonst wirkt die Rampe viel zu hell
	if Stil.art == "autobahn":
		tm.albedo_color = Color(2.6, 1.55, 0.75)      # Stil: orangefarbene Sprungrampe statt fast schwarzer
	_add(top.commit(), tm, "jump_ramp")
	side_st.generate_normals()
	var cm := _mat(Color("9a9892"), 0.85)
	cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ResourceLoader.exists("res://assets/textures/concrete.jpg"):
		cm.albedo_texture = load("res://assets/textures/concrete.jpg")
		cm.uv1_triplanar = true
		cm.uv1_scale = Vector3(0.25, 0.25, 0.25)
	_add(side_st.commit(), cm, "jump_ramp")


func _add(mesh: Mesh, m: Material, group: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	if group != "":
		mi.add_to_group(group)
	race.add_child(mi)
	return mi


func _vmat(rough: float = 0.9) -> StandardMaterial3D:
	return Visuals.surface_mat(rough)


func _mat(c: Color, rough: float = 0.8, metal: float = 0.0, emis: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emis
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func pt(pth: Track, i: int, off: float, h: float) -> Vector3:
	if pth.in_warp(i):   # 09.12.: Looping / Röhre verformt die Fahrbahn
		var w: Dictionary = pth.warps[pth.WARP[i]]
		var u := fposmod(pth.SS[i] - float(w["s0"]), pth.L)
		return Track.warp_xf(w, u, off, h - pth.H[i]).origin
	var n := pth.normal_at(i)
	var p := pth.P[i] + n * off
	return Vector3(p.x, h, p.y)


## Fahrbahn-Viereck mit UV: x = Querlage in Metern, y = Streckenmeter (für road.gdshader)
func _quad_uv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, l0: float, l1: float, s0: float, s1: float) -> void:
	st.set_uv(Vector2(l0, s0))
	st.add_vertex(a)
	st.set_uv(Vector2(l1, s0))
	st.add_vertex(c)
	st.set_uv(Vector2(l0, s1))
	st.add_vertex(b)
	st.set_uv(Vector2(l0, s1))
	st.add_vertex(b)
	st.set_uv(Vector2(l1, s0))
	st.add_vertex(c)
	st.set_uv(Vector2(l1, s1))
	st.add_vertex(d)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	# a-b vorne, c-d hinten (a/c innen)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(d)


func _next(pth: Track, i: int) -> int:
	if pth.closed:
		return (i + 1) % pth.N
	return i + 1


## Wird der Punkt von einem anderen Pfad befahren? (dann keine Wand / kein Rand)
func _covered(pth: Track, p: Vector2) -> bool:
	for o in T.paths():
		if o == pth:
			continue
		var hw := Track.PIT_HW + 1.0 if o.is_pit else o.hw + 1.5
		for j in range(0, o.N, 2):
			if o.P[j].distance_squared_to(p) < hw * hw:
				return true
	return false


# ---------- Fahrbahn ----------
func _road(pth: Track) -> void:
	var hw := Track.PIT_HW if pth.is_pit else pth.hw
	var dh := 0.03 + 0.004 * pth.idx
	var hard := SurfaceTool.new()
	hard.begin(Mesh.PRIMITIVE_TRIANGLES)
	hard.set_normal(Vector3.UP)
	var soft := SurfaceTool.new()
	soft.begin(Mesh.PRIMITIVE_TRIANGLES)
	soft.set_normal(Vector3.UP)
	var edge := SurfaceTool.new()
	edge.begin(Mesh.PRIMITIVE_TRIANGLES)
	edge.set_normal(Vector3.UP)
	var kerb := SurfaceTool.new()
	kerb.begin(Mesh.PRIMITIVE_TRIANGLES)
	kerb.set_normal(Vector3.UP)
	var line := SurfaceTool.new()
	line.begin(Mesh.PRIMITIVE_TRIANGLES)
	line.set_normal(Vector3.UP)
	var nh := 0
	var ns := 0
	for i in pth.N:
		var j := _next(pth, i)
		if j >= pth.N:
			break
		if pth.GAP[i] or pth.GAP[j]:
			continue
		var sname: String = Track.SURF_NAMES[pth.SURFI[i]]
		var c: Color = SURF_COL.get(sname, SURF_COL["asphalt"])
		if i % 2 == 0:
			c = c.darkened(0.03)
		var hi := pth.H[i] + pth.JUMP[i] + dh   # Sprungschanze hebt die Fahrbahn an
		var hj := pth.H[j] + pth.JUMP[j] + dh
		var warp := pth.in_warp(i) or pth.in_warp(j)
		var st := hard if sname == "asphalt" or sname == "beton" or warp else soft   # Looping/Röhre immer Asphalt
		st.set_color(c)
		if warp:
			# Sonderabschnitt: Normale aus der Verformung, im Looping nur eine Spur breit
			var hw0 := hw
			if pth.in_warp(i) and str(pth.warps[pth.WARP[i]]["kind"]) == "loop":
				hw = Track.LOOP_HW
			# in der Röhre quer unterteilen, sonst liegt die Fahrbahn als flache Sehne in der Röhre
			var nq := 10 if str(pth.warps[pth.WARP[i if pth.in_warp(i) else j]]["kind"]) == "tube" else 1
			for q in nq:
				var l0 := -hw + 2.0 * hw * q / nq
				var l1 := -hw + 2.0 * hw * (q + 1) / nq
				var pa := pt(pth, i, l0, hi)
				var pb := pt(pth, j, l0, hj)
				var pc := pt(pth, i, l1, hi)
				st.set_normal((pb - pa).cross(pc - pa).normalized() * -1.0)
				_quad_uv(st, pa, pb, pc, pt(pth, j, l1, hj), l0, l1, pth.SS[i], pth.SS[i] + 2.5)
			st.set_normal(Vector3.UP)
			_quad_line_warp(line, pth, i, j, hi, hj)
			hw = hw0
			if st == hard:
				nh += 1
			else:
				ns += 1
			continue
		_quad_uv(st, pt(pth, i, -hw, hi), pt(pth, j, -hw, hj), pt(pth, i, hw, hi), pt(pth, j, hw, hj), -hw, hw, pth.SS[i], pth.SS[i] + pth.P[i].distance_to(pth.P[j]))
		if st == hard:
			nh += 1
		else:
			ns += 1
		# Randstreifen links und rechts
		for side: float in [-1.0, 1.0]:
			var e_i: float = pth.EDGE_L[i] if side < 0.0 else pth.EDGE_R[i]
			var e_j: float = pth.EDGE_L[j] if side < 0.0 else pth.EDGE_R[j]
			if e_i <= hw + 0.05:
				continue
			var bt: String = pth.BL[i] if side < 0.0 else pth.BR[i]
			edge.set_color(EDGE_COL.get(bt, EDGE_COL["bande"]))
			_quad(edge, pt(pth, i, side * hw, hi - 0.02), pt(pth, j, side * hw, hj - 0.02), pt(pth, i, side * e_i, hi - 0.02), pt(pth, j, side * e_j, hj - 0.02))
			# Curbs an Rennstrecken-Begrenzungen
			if not pth.is_pit and bt in ["bande", "leitplanke", "offen", "fels", "zaun"] and sname in ["asphalt", "beton"]:
				kerb.set_color(Color("d8392a") if (i / 2) % 2 == 0 else Color.WHITE)
				_quad(kerb, pt(pth, i, side * (hw - 0.05), hi + 0.005), pt(pth, j, side * (hw - 0.05), hj + 0.005), pt(pth, i, side * (hw + 0.9), hi + 0.005), pt(pth, j, side * (hw + 0.9), hj + 0.005))
		# Mittellinie (19.12.: Fahrbahn-Shader zeichnet Spur- und Randlinien selbst, nur noch ohne Shader)
		if not ROAD_SHADER and not pth.is_pit and sname in ["asphalt", "beton"] and (i / 3) % 2 == 0:
			line.set_color(Color.WHITE)
			_quad(line, pt(pth, i, -0.12, hi + 0.006), pt(pth, j, -0.12, hj + 0.006), pt(pth, i, 0.12, hi + 0.006), pt(pth, j, 0.12, hj + 0.006))
	if nh > 0:
		var am: Material = Visuals.road_mat(hw, pth.is_pit) if ROAD_SHADER else Visuals.asphalt_mat()
		_add(hard.commit(), am, "road")
	if ns > 0:
		_add(soft.commit(), _vmat(0.95), "road_soft")
	_add(edge.commit(), Visuals.gravel_mat(), "road_edge")
	_add(kerb.commit(), _vmat(0.7), "kerbs")
	_add(line.commit(), _vmat(0.6), "road_lines")


func _quad_line_warp(line: SurfaceTool, pth: Track, i: int, j: int, hi: float, hj: float) -> void:
	if (i / 3) % 2 != 0:
		return
	var a := pt(pth, i, -0.12, hi + 0.006)
	var b := pt(pth, j, -0.12, hj + 0.006)
	var c := pt(pth, i, 0.12, hi + 0.006)
	line.set_color(Color.WHITE)
	line.set_normal((b - a).cross(c - a).normalized() * -1.0)
	_quad(line, a, b, c, pt(pth, j, 0.12, hj + 0.006))
	line.set_normal(Vector3.UP)


# ---------- Begrenzungen ----------
func _walls(pth: Track) -> void:
	var by_type := {}
	var bld := SurfaceTool.new()
	bld.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nb := 0
	var cov := PackedByteArray()
	cov.resize(pth.N)
	for i in pth.N:
		cov[i] = 0
	for side: float in [-1.0, 1.0]:
		var next_bld := 0.0
		for i in pth.N:
			var j := _next(pth, i)
			if j >= pth.N:
				break
			var w: float = pth.WL[i] if side < 0.0 else pth.WR[i]
			var bt: String = pth.BL[i] if side < 0.0 else pth.BR[i]
			if w <= 0.0 or pth.GAP[i] or pth.GAP[j] or pth.in_warp(i) or pth.in_warp(j):
				continue
			var a2: Vector2 = pth.P[i] + pth.normal_at(i) * side * w
			if _covered(pth, a2):
				continue
			var hi := pth.H[i]
			var hj := pth.H[j]
			var a := pt(pth, i, side * (w + 0.3), hi)
			var b := pt(pth, j, side * (w + 0.3), hj)
			if bt == "gebaeude" or bt == "container":
				# Gebäude-/Containerreihe: alle ~14 m ein Block
				if pth.SS[i] >= next_bld:
					var rng := (i * 7919 + int(side) * 104729) % 1000
					var wid := 11.0 + float(rng % 7) if bt == "gebaeude" else 6.1
					var hgt := 7.0 + float(rng % 9) if bt == "gebaeude" else 2.6 * float(1 + rng % 3)
					var dep := 10.0 + float(rng % 5) if bt == "gebaeude" else 2.5
					var col: Color = FACADES[rng % FACADES.size()] if bt == "gebaeude" else CONT_COL[rng % CONT_COL.size()]
					_building(bld, pth, i, side, w + 0.3, wid, dep, hgt, col)
					nb += 1
					next_bld = pth.SS[i] + wid + (0.6 if bt == "gebaeude" else 0.3)
				continue
			var spec := _wall_spec(bt)
			if spec.is_empty():
				continue
			if not by_type.has(bt):
				var st0 := SurfaceTool.new()
				st0.begin(Mesh.PRIMITIVE_TRIANGLES)
				by_type[bt] = st0
			var st: SurfaceTool = by_type[bt]
			var col: Color = spec["col"]
			if bt == "bande":
				col = Color("d8392a") if (i / 3) % 2 == 0 else Color("eeeeee")
			elif (i / 4) % 2 == 0:
				col = col.darkened(0.06)
			st.set_color(col)
			var nrm := pth.normal_at(i)
			st.set_normal(Vector3(-nrm.x, 0, -nrm.y) * side)
			var up: Vector3 = Vector3.UP * spec["h"]
			st.add_vertex(a)
			st.add_vertex(b)
			st.add_vertex(a + up)
			st.add_vertex(b)
			st.add_vertex(b + up)
			st.add_vertex(a + up)
	for bt in by_type:
		_add(by_type[bt].commit(), _vmat(0.75), "bounds_" + bt)
	if nb > 0:
		bld.generate_normals()
		_add(bld.commit(), _vmat(0.85), "buildings")


func _wall_spec(bt: String) -> Dictionary:
	match bt:
		"bande":
			return {"h": 0.9, "col": Color("d8392a")}
		"leitplanke":
			return {"h": 0.8, "col": Color("b8bcc2")}
		"zaun", "feld":
			return {"h": 1.1, "col": Color("8a6440")}
		"strand":
			return {"h": 0.7, "col": Color("c8a46a")}
		"fels":
			return {"h": 2.2, "col": Color("7d7468")}
		"mauer":
			return {"h": 1.5, "col": Color("a39c90")}
		"hecke":
			return {"h": 1.8, "col": Color("3f6f35")}
		"boxenmauer":
			return {"h": 1.2, "col": Color("d0d0cc")}
	return {}


func _building(st: SurfaceTool, pth: Track, i: int, side: float, off: float, wid: float, dep: float, hgt: float, col: Color) -> void:
	var p := pth.P[i] + pth.normal_at(i) * side * off
	var ta := pth.TA[i]
	var f := Vector2(cos(ta), sin(ta))
	var n := pth.normal_at(i) * side
	var y0 := pth.H[i] - 3.0
	var y1 := pth.H[i] + hgt
	var c := [p, p + f * wid, p + f * wid + n * dep, p + n * dep]
	st.set_color(col)
	for k in 4:
		var q0: Vector2 = c[k]
		var q1: Vector2 = c[(k + 1) % 4]
		var v0 := Vector3(q0.x, y0, q0.y)
		var v1 := Vector3(q1.x, y0, q1.y)
		st.add_vertex(v0)
		st.add_vertex(Vector3(q0.x, y1, q0.y))
		st.add_vertex(v1)
		st.add_vertex(v1)
		st.add_vertex(Vector3(q0.x, y1, q0.y))
		st.add_vertex(Vector3(q1.x, y1, q1.y))
	st.set_color(col.darkened(0.35))
	var r := [Vector3(c[0].x, y1, c[0].y), Vector3(c[1].x, y1, c[1].y), Vector3(c[2].x, y1, c[2].y), Vector3(c[3].x, y1, c[3].y)]
	st.add_vertex(r[0])
	st.add_vertex(r[2])
	st.add_vertex(r[1])
	st.add_vertex(r[0])
	st.add_vertex(r[3])
	st.add_vertex(r[2])


# ---------- Dämme und Brücken ----------
func _skirts(pth: Track) -> void:
	var sk := SurfaceTool.new()
	sk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	var pillars: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		for i in pth.N:
			var j := _next(pth, i)
			if j >= pth.N:
				break
			if (pth.H[i] < 0.05 and pth.H[j] < 0.05) or pth.GAP[i] or pth.GAP[j] or pth.in_warp(i) or pth.in_warp(j):
				continue
			var e_i: float = pth.EDGE_L[i] if side < 0.0 else pth.EDGE_R[i]
			var e_j: float = pth.EDGE_L[j] if side < 0.0 else pth.EDGE_R[j]
			var a := pt(pth, i, side * e_i, pth.H[i] + 0.01)
			var b := pt(pth, j, side * e_j, pth.H[j] + 0.01)
			var bottom := -6.0
			if pth.BRIDGE[i] or pth.BRIDGE[j]:
				bottom = 1.2   # Brücke: nur dünne Platte, darunter frei
				if side > 0.0 and i % 8 == 0:
					pillars.append(pt(pth, i, 0.0, pth.H[i]))
			sk.set_color(Color("8d8f93") if (i / 6) % 2 == 0 else Color("85878b"))
			var nrm := pth.normal_at(i)
			sk.set_normal(Vector3(nrm.x, 0, nrm.y) * side)
			var a0 := Vector3(a.x, a.y - 1.2, a.z)
			var b0 := Vector3(b.x, b.y - 1.2, b.z)
			if bottom < 0.0:
				a0.y = minf(-6.0, a.y - 8.0)
				b0.y = minf(-6.0, b.y - 8.0)
			sk.add_vertex(a)
			sk.add_vertex(b)
			sk.add_vertex(a0)
			sk.add_vertex(b)
			sk.add_vertex(b0)
			sk.add_vertex(a0)
			n += 1
	if n > 0:
		_add(sk.commit(), _vmat(0.9), "skirts")
	# Brückenpfeiler (Platzhalter)
	var pm := _mat(Color("9a9a96"), 0.8)
	for p in pillars:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.2
		cyl.bottom_radius = 1.4
		cyl.height = p.y + 20.0
		var mi := _add(cyl, pm, "bridge_pillars")
		mi.position = Vector3(p.x, (p.y - 1.2) - cyl.height / 2.0, p.z)


# ---------- Boxengasse ----------
func _pit() -> void:
	var pit := T.pit
	if pit == null:
		return
	var style: String = T.layout.get("pit", {}).get("style", "rennstrecke")
	var root := Node3D.new()
	root.name = "Pit"
	root.add_to_group("pit_" + style)
	race.add_child(root)
	var cols := {"rennstrecke": [Color("2a2e33"), Color("e5482f")], "dorf": [Color("8a6440"), Color("c0392b")],
		"hafen": [Color("5a6570"), Color("2e86c1")], "stadt": [Color("4a4f57"), Color("f5c518")],
		"strand": [Color("e8d9c0"), Color("19c3c9")], "autobahn": [Color("6a6f75"), Color("f39c12")],
		"berg": [Color("6b5a4a"), Color("2fbf71")], "canyon": [Color("9a6a40"), Color("e5482f")]}
	var cc: Array = cols.get(style, cols["rennstrecke"])
	# Garagen an der Außenseite
	var side := T.pit_side
	var u := pit.join + 4.0
	var gi := 0
	while u < pit.L - pit.join - 8.0:
		var i := pit.idx_at(u)
		var p := pit.P[i] + pit.normal_at(i) * side * (Track.PIT_HW + 1.6 + 3.0)
		var g := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(8.5, 4.2, 6.0)
		g.mesh = bm
		g.material_override = _mat(cc[0], 0.7)
		g.position = Vector3(p.x, pit.H[i] + 2.1, p.y)
		g.rotation.y = -pit.TA[i]
		root.add_child(g)
		var roof := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(8.5, 0.5, 6.4)
		roof.mesh = rm
		roof.material_override = _mat(cc[1] if gi % 2 == 0 else cc[1].lightened(0.25), 0.5)
		roof.position = Vector3(p.x, pit.H[i] + 4.45, p.y)
		roof.rotation.y = -pit.TA[i]
		root.add_child(roof)
		u += 9.4
		gi += 1
	# Boxenfeld
	var bi := pit.idx_at(T.pit_box_s)
	var bx := MeshInstance3D.new()
	var bxm := BoxMesh.new()
	bxm.size = Vector3(10.0, 0.02, Track.PIT_HW * 2.0 - 0.6)
	bx.mesh = bxm
	bx.material_override = _mat(Color(0.96, 0.77, 0.09, 0.6), 0.6, 0.0, 0.4)
	bx.position = Vector3(T.box_spot.x, pit.H[bi] + 0.06, T.box_spot.y)
	bx.rotation.y = -pit.TA[bi]
	root.add_child(bx)
	var lb := Label3D.new()
	lb.text = "BOX"
	lb.font_size = 200
	lb.pixel_size = 0.012
	lb.modulate = Color("f5c518")
	lb.rotation = Vector3(-PI / 2.0, -pit.TA[bi] - PI / 2.0, 0)
	lb.position = Vector3(T.box_spot.x, pit.H[bi] + 0.08, T.box_spot.y)
	root.add_child(lb)
	# Sperre der Einfahrt in der letzten Runde
	pit_block = Node3D.new()
	var e0 := pit.idx_at(Track.PIT_RAMP * 0.85)
	for k in 5:
		var off := -Track.PIT_HW + k * 1.9
		var q: Vector2 = pit.P[e0] + pit.normal_at(e0) * off
		var blk := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(0.5, 0.9, 1.8)
		blk.mesh = bb
		blk.material_override = _mat(Color("e5482f") if k % 2 == 0 else Color.WHITE, 0.6)
		blk.position = Vector3(q.x, pit.H[e0] + 0.45, q.y)
		blk.rotation.y = -pit.TA[e0]
		pit_block.add_child(blk)
	pit_block.visible = false
	race.add_child(pit_block)
	# Schild an der Einfahrt
	var si := pit.idx_at(4.0)
	var sl := Label3D.new()
	sl.text = "BOX ▸" if side > 0.0 else "◂ BOX"
	sl.font_size = 120
	sl.pixel_size = 0.02
	sl.modulate = Color("f5c518")
	sl.outline_size = 16
	sl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	# 10.12.: über dem Fahrbahnrand statt hinter der Wand (stand sonst in Häusern/Felsen)
	var sp := T.P[T.idx_at(pit.s0 - 25.0)] + T.normal_at(T.idx_at(pit.s0 - 25.0)) * side * (Track.HW - 2.0)
	sl.position = Vector3(sp.x, T.H[T.idx_at(pit.s0 - 25.0)] + 5.2, sp.y)
	race.add_child(sl)


# ---------- Start/Ziel und Startaufstellung ----------
func _start() -> void:
	var img := Image.create(2, 14, false, Image.FORMAT_RGB8)
	for y in 14:
		for x in 2:
			img.set_pixel(x, y, Color.WHITE if (x + y) % 2 == 0 else Color("111111"))
	var cm := StandardMaterial3D.new()
	cm.albedo_texture = ImageTexture.create_from_image(img)
	cm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.0, Track.HW * 2.0)
	var sl := MeshInstance3D.new()
	sl.mesh = plane
	sl.material_override = cm
	sl.position = Vector3(T.P[0].x, T.H[0] + 0.05, T.P[0].y)
	sl.rotation.y = -T.TA[0]
	sl.add_to_group("start_line")
	race.add_child(sl)
	# Startportal
	var gm := _mat(Color("2a2e33"), 0.5, 0.5)
	var n := T.normal_at(0)
	for side: float in [-1.0, 1.0]:
		var w: float = T.WL[0] if side < 0.0 else T.WR[0]
		w = clampf(w if w > 0.0 else Track.HW + 2.0, Track.HW + 1.0, Track.HW + 4.0)
		var q := T.P[0] + n * side * (w + 0.4)
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.6, 7.0, 0.6)
		post.mesh = pm
		post.material_override = gm
		post.position = Vector3(q.x, T.H[0] + 3.5, q.y)
		post.add_to_group("start_gantry")
		race.add_child(post)
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 1.4, Track.HW * 2.0 + 6.0)
	beam.mesh = bm
	beam.material_override = _mat(Color("f5c518"), 0.5)
	beam.position = Vector3(T.P[0].x, T.H[0] + 7.4, T.P[0].y)
	beam.rotation.y = -T.TA[0]
	beam.add_to_group("start_gantry")
	race.add_child(beam)
	var lbl := Label3D.new()
	lbl.text = "KURVENFIEBER"
	lbl.font_size = 96
	lbl.pixel_size = 0.012
	lbl.modulate = Color("13241a")
	lbl.position = Vector3(T.P[0].x, T.H[0] + 7.4, T.P[0].y) - Vector3(cos(T.TA[0]), 0, sin(T.TA[0])) * 0.55
	lbl.rotation.y = -T.TA[0] - PI / 2.0
	lbl.add_to_group("start_gantry")
	race.add_child(lbl)
	# Startplätze: weiße Winkel, versetzt wie in der Formel 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_color(Color.WHITE)
	for i in 8:
		var s: float = race.grid_s(i)
		var j := T.idx_at(s)
		var c: Vector2 = T.point_at(s) + T.normal_at(j) * race.grid_lat(i)
		var f := Vector2(cos(T.TA[j]), sin(T.TA[j]))
		var nn := T.normal_at(j)
		var h := T.height_at(c, j) + 0.045
		var front: Vector2 = c + f * 2.6
		_flat_rect(st, front, f, nn, 0.25, 2.6, h)               # Querbalken vorne
		_flat_rect(st, front - f * 1.4 + nn * 1.25, f, nn, 2.8, 0.22, h)  # Seiten
		_flat_rect(st, front - f * 1.4 - nn * 1.25, f, nn, 2.8, 0.22, h)
		var num := Label3D.new()
		num.text = str(i + 1)
		num.font_size = 140
		num.pixel_size = 0.01
		num.modulate = Color(1, 1, 1, 0.85)
		num.rotation = Vector3(-PI / 2.0, -T.TA[j] - PI / 2.0, 0)
		var np: Vector2 = front + f * 1.3
		num.position = Vector3(np.x, h + 0.01, np.y)
		num.add_to_group("grid_marks")
		race.add_child(num)
	var gmi := _add(st.commit(), _vmat(0.6), "grid_marks")
	gmi.name = "GridMarks"


func _flat_rect(st: SurfaceTool, c: Vector2, f: Vector2, n: Vector2, along: float, across: float, h: float) -> void:
	var a := c - f * along * 0.5 - n * across * 0.5
	var b := c + f * along * 0.5 - n * across * 0.5
	var d := c + f * along * 0.5 + n * across * 0.5
	var e := c - f * along * 0.5 + n * across * 0.5
	st.add_vertex(Vector3(a.x, h, a.y))
	st.add_vertex(Vector3(b.x, h, b.y))
	st.add_vertex(Vector3(d.x, h, d.y))
	st.add_vertex(Vector3(a.x, h, a.y))
	st.add_vertex(Vector3(d.x, h, d.y))
	st.add_vertex(Vector3(e.x, h, e.y))
