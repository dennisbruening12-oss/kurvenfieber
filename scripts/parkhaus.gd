class_name Parkhaus
## Mehrstöckiges Parkhaus (prozedural): offene Etagen mit Brüstung, Stützenraster, Parkplatz-
## markierungen, gerade Rampen zwischen den Etagen an einer Längsseite, Treppenhaus, Dachleuchten.
## Lokale Achsen: x = Länge (mittig), z = Breite (mittig), y = oben (0 = Boden).
## Für die Hauptstadt: das Rennen fährt später per Layout (Strecken-Teil) über die Rampen aufs Dach;
## dann passt man `ramp_side`/`ramp_x` an die Fahrlinie an.

const FLOOR_H := 3.4
const SLAB := 0.35


static func build(parent: Node, xf: Transform3D, size: Vector2, levels: int, rng: RandomNumberGenerator, night := false, ramp_side := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Parkhaus"
	root.transform = xf
	root.add_to_group("dressing")
	parent.add_child(root)
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var ramp_w := 7.0
	var ramp_len := FLOOR_H / 0.12   # 12 % Steigung
	var rz0 := ramp_side * (hz - ramp_w)   # Rampenstreifen entlang einer Längsseite
	var rz1 := ramp_side * hz
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slab_c := Color(0.6, 0.6, 0.58)
	var under_c := Color(0.5, 0.5, 0.49)
	for lv in range(1, levels + 1):
		var y := lv * FLOOR_H
		# Deckenplatte mit Aussparung für die Rampe (abwechselnd links/rechts der Mitte)
		var hole_x0 := -hx + 2.0 if lv % 2 == 1 else hx - 2.0 - ramp_len
		var hole_x1 := hole_x0 + ramp_len
		var top_lv := lv == levels
		var parts: Array = []
		var zmin := minf(rz0, rz1)
		var zmax := maxf(rz0, rz1)
		# Hauptfläche ohne Rampenstreifen
		if ramp_side > 0.0:
			parts.append([Vector2(-hx, -hz), Vector2(hx, zmin)])
		else:
			parts.append([Vector2(-hx, zmax), Vector2(hx, hz)])
		# Rampenstreifen außerhalb des Lochs
		if hole_x0 > -hx:
			parts.append([Vector2(-hx, zmin), Vector2(hole_x0, zmax)])
		if hole_x1 < hx:
			parts.append([Vector2(hole_x1, zmin), Vector2(hx, zmax)])
		for pr: Array in parts:
			var a: Vector2 = pr[0]
			var b: Vector2 = pr[1]
			_box(st, Vector3(a.x, y - SLAB, a.y), Vector3(b.x, y, b.y), slab_c, under_c)
		# Rampe von der Etage darunter herauf in das Loch
		var rx0 := hole_x0
		var rx1 := hole_x1
		var up_right := lv % 2 == 1
		var ya := y - FLOOR_H
		var p0 := Vector3(rx0, ya if up_right else y, zmin)
		var p1 := Vector3(rx1, y if up_right else ya, zmin)
		var p2 := Vector3(rx0, ya if up_right else y, zmax)
		var p3 := Vector3(rx1, y if up_right else ya, zmax)
		_quad(st, p0, p1, p2, p3, Color(0.55, 0.55, 0.53), Vector3.UP)
		_quad(st, p0 - Vector3(0, SLAB, 0), p1 - Vector3(0, SLAB, 0), p2 - Vector3(0, SLAB, 0), p3 - Vector3(0, SLAB, 0), under_c, Vector3.DOWN)
		# Brüstung ringsum
		var ph := 1.1 if not top_lv else 1.25
		for e: Array in [[Vector3(-hx, y, -hz), Vector3(hx, y, -hz)], [Vector3(-hx, y, hz), Vector3(hx, y, hz)], [Vector3(-hx, y, -hz), Vector3(-hx, y, hz)], [Vector3(hx, y, -hz), Vector3(hx, y, hz)]]:
			var a3: Vector3 = e[0]
			var b3: Vector3 = e[1]
			_quad(st, a3 - Vector3(0, SLAB + 0.25, 0), b3 - Vector3(0, SLAB + 0.25, 0), a3 + Vector3(0, ph, 0), b3 + Vector3(0, ph, 0), Color(0.72, 0.72, 0.7) if lv % 2 == 0 else Color(0.68, 0.68, 0.66), Vector3.FORWARD)
	# Erdgeschoss-Boden (Asphalt) und Parkplatzlinien auf allen Ebenen
	_quad(st, Vector3(-hx, 0.02, -hz), Vector3(hx, 0.02, -hz), Vector3(-hx, 0.02, hz), Vector3(hx, 0.02, hz), Color(0.28, 0.28, 0.29), Vector3.UP)
	for lv in levels + 1:
		var y := lv * FLOOR_H + 0.03
		var px := -hx + 1.5
		while px < hx - 2.0:
			for zz: float in [-hz + 1.0, (hz - ramp_w - 1.0) if ramp_side > 0.0 else (hz - 1.0)]:
				var zl := zz if ramp_side > 0.0 else zz
				_quad(st, Vector3(px, y, zl), Vector3(px + 0.12, y, zl), Vector3(px, y, zl + 4.8 * (1.0 if zz < 0.0 else -1.0)), Vector3(px + 0.12, y, zl + 4.8 * (1.0 if zz < 0.0 else -1.0)), Color(0.92, 0.92, 0.9), Vector3.UP)
			px += 2.6
	# Treppenhaus (geschlossener Turm an einer Ecke)
	var tw := Vector3(4.0, levels * FLOOR_H + 2.5, 4.0)
	var tc := Vector3(-hx - 2.0, 0, -ramp_side * (hz - 2.0))
	_box(st, tc - Vector3(2.0, 0, 2.0), tc + Vector3(2.0, tw.y, 2.0), Color(0.45, 0.5, 0.58), Color(0.4, 0.45, 0.52))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := Visuals.surface_mat(0.88, 0.2)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	root.add_child(mi)
	# Stützenraster (nicht im Rampenstreifen)
	var col_xf: Array = []
	var cx := -hx + 0.4
	while cx <= hx - 0.39:
		for cz: float in [-hz + 0.4, 0.0, hz - 0.4, (hz - ramp_w) * ramp_side]:
			col_xf.append(Transform3D(Basis().scaled(Vector3(0.5, levels * FLOOR_H, 0.5)), Vector3(cx, levels * FLOOR_H * 0.5, cz)))
		cx += 7.8
	var bx := BoxMesh.new()
	bx.size = Vector3.ONE
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.7, 0.7, 0.68)
	cm.roughness = 0.9
	bx.material = cm
	Props.multi(root, bx, col_xf, true)
	# Leuchtstreifen unter jeder Decke, Mastleuchten auf dem Dach
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color("eef4ff")
	lamp.emission_enabled = true
	lamp.emission = Color("dfe9ff")
	lamp.emission_energy_multiplier = 3.0
	var lx: Array = []
	for lv in range(1, levels + 1):
		var x := -hx + 4.0
		while x < hx - 3.0:
			for z: float in [-hz * 0.5, hz * 0.3]:
				lx.append(Transform3D(Basis().scaled(Vector3(2.4, 0.08, 0.25)), Vector3(x, lv * FLOOR_H - SLAB - 0.06, z)))
			x += 7.8
	var lb := BoxMesh.new()
	lb.size = Vector3.ONE
	lb.material = lamp
	Props.multi(root, lb, lx, false)
	if night:
		var x2 := -hx + 6.0
		while x2 < hx:
			var l := OmniLight3D.new()
			l.position = Vector3(x2, levels * FLOOR_H + 4.0, 0)
			l.omni_range = 18.0
			l.light_energy = 1.6
			l.light_color = Color("ffe6b0")
			root.add_child(l)
			x2 += 16.0
	# ein paar geparkte "Autos" (schlichte Kästen, keine Marken)
	var car_xf: Array = []
	var car_cols: Array = []
	for lv in levels + 1:
		for k in 6:
			if rng.randf() < 0.55:
				var x := rng.randf_range(-hx + 3.0, hx - 4.0)
				var z := -hz + 3.4 if rng.randf() < 0.6 else (hz - ramp_w - 3.4 if ramp_side > 0.0 else hz - 3.4)
				car_xf.append(Transform3D(Basis().scaled(Vector3(1.8, 1.3, 4.2)), Vector3(x, lv * FLOOR_H + 0.7, z)))
	if not car_xf.is_empty():
		var cb := BoxMesh.new()
		cb.size = Vector3.ONE
		var carm := StandardMaterial3D.new()
		carm.albedo_color = Color(0.3, 0.33, 0.38)
		carm.metallic = 0.5
		carm.roughness = 0.35
		cb.material = carm
		Props.multi(root, cb, car_xf, true)
	return root


static func _box(st: SurfaceTool, a: Vector3, b: Vector3, top_c: Color, side_c: Color) -> void:
	var p := [Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z),
		Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z)]
	_quad(st, p[4], p[5], p[6], p[7], top_c, Vector3.UP)
	_quad(st, p[0], p[1], p[2], p[3], side_c, Vector3.DOWN)
	_quad(st, p[0], p[1], p[4], p[5], side_c, Vector3.FORWARD)
	_quad(st, p[2], p[3], p[6], p[7], side_c, Vector3.BACK)
	_quad(st, p[0], p[2], p[4], p[6], side_c, Vector3.LEFT)
	_quad(st, p[1], p[3], p[5], p[7], side_c, Vector3.RIGHT)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, n: Vector3) -> void:
	st.set_color(col)
	st.set_normal(n)
	for v: Vector3 in [a, c, b, b, c, d]:
		st.add_vertex(v)
