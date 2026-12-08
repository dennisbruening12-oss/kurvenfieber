class_name Ship
## Prozedurales Containerschiff (eigenes Modell): Rumpf mit Bug, Brücke am Heck, Containerstapel aus dem port-Kit.
## Ship.build(parent, pos, yaw, rng) setzt ein Schiff mit Wasserlinie auf Höhe pos.y.

const LEN := 96.0
const BEAM := 17.0
const DECK := 7.0     # Deck über der Wasserlinie
const DRAFT := 6.0    # Tiefgang


static func build(parent: Node, pos: Vector3, yaw: float, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	root.name = "Schiff"
	root.position = pos
	root.rotation.y = yaw
	root.add_to_group("dressing")
	root.add_to_group("ship")
	parent.add_child(root)
	var hull_col: Color = [Color("1f3a5f"), Color("7a1f1f"), Color("1d4a3a"), Color("2b2d31")][rng.randi() % 4]
	var mi := MeshInstance3D.new()
	mi.mesh = _hull(hull_col)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.6
	m.metallic = 0.3
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	root.add_child(mi)
	# Brücke (Deckshaus) am Heck
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("eceae4")
	white.roughness = 0.5
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("1a2229")
	dark.roughness = 0.1
	dark.metallic = 0.5
	_box(root, Vector3(10.0, 15.0, BEAM - 2.0), Vector3(-LEN * 0.5 + 9.0, DECK + 7.5, 0), white)
	_box(root, Vector3(10.3, 1.4, BEAM - 1.6), Vector3(-LEN * 0.5 + 9.0, DECK + 13.0, 0), dark)   # Fensterband
	_box(root, Vector3(4.0, 2.0, BEAM + 4.0), Vector3(-LEN * 0.5 + 9.0, DECK + 14.6, 0), white)   # Brückennock
	_box(root, Vector3(3.0, 8.0, 3.0), Vector3(-LEN * 0.5 + 4.0, DECK + 19.0, 0), dark)           # Schornstein
	# Containerstapel auf dem Deck
	var names := ["CT_Container_40ft_High_Cube_Blue", "CT_Container_40ft_High_Cube_Orange", "CT_Container_40ft_Standard_Green", "CT_Container_40ft_Reefer_High_Cube"]
	var batches := {}
	var bays := 5
	var rows := 6
	for b in bays:
		var x := -LEN * 0.5 + 20.0 + b * 13.0
		for r in rows:
			var z := (r - (rows - 1) * 0.5) * 2.55
			var lv := 1 + rng.randi() % 4
			var y := DECK
			for k in lv:
				var nm: String = names[rng.randi() % names.size()]
				if not batches.has(nm):
					batches[nm] = []
				batches[nm].append(Transform3D(Basis(), Vector3(x, y, z)))
				y += maxf(Props.size("port", nm).y, 2.5)
	for nm in batches:
		var mesh := Props.mesh("port", nm)
		if mesh != null:
			Props.multi(root, mesh, batches[nm], true, "dressing", 600.0)
	return root


static func _box(parent: Node3D, size: Vector3, p: Vector3, mat: Material) -> void:
	var b := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	b.mesh = bm
	b.material_override = mat
	b.position = p
	parent.add_child(b)


## Rumpf: Querschnitt mit leicht gerundetem Boden, Bug läuft spitz zu; roter Unterwasseranstrich
static func _hull(col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sec := [Vector2(-1.0, DECK), Vector2(-1.0, 0.0), Vector2(-0.9, -DRAFT * 0.85), Vector2(-0.5, -DRAFT), Vector2(0.5, -DRAFT),
		Vector2(0.9, -DRAFT * 0.85), Vector2(1.0, 0.0), Vector2(1.0, DECK)]
	var steps := 24
	var prev: Array = []
	for k in steps + 1:
		var t := float(k) / steps
		var x := -LEN * 0.5 + t * LEN
		# Breite: hinten voll, ab 75 % zum Bug spitz
		var w := BEAM * 0.5 * (1.0 if t < 0.72 else cos((t - 0.72) / 0.28 * PI * 0.5) * 0.95 + 0.05)
		var sheer := (DECK + 1.6 * maxf(0.0, t - 0.8) / 0.2)
		var row: Array = []
		for q: Vector2 in sec:
			var y: float = q.y if q.y < DECK else sheer
			row.append(Vector3(x, y, q.x * w))
		if not prev.is_empty():
			for s in sec.size() - 1:
				var a: Vector3 = prev[s]
				var b: Vector3 = prev[s + 1]
				var c: Vector3 = row[s]
				var d: Vector3 = row[s + 1]
				var below := maxf(a.y, b.y) <= 0.01
				st.set_color(Color("8a2a22") if below else col)
				st.set_normal((b - a).cross(c - a).normalized())
				for v: Vector3 in [a, b, c, b, d, c]:
					st.add_vertex(v)
			# Deck
			st.set_color(Color("3d4a3f"))
			st.set_normal(Vector3.UP)
			for v: Vector3 in [prev[0], row[0], prev[sec.size() - 1], prev[sec.size() - 1], row[0], row[sec.size() - 1]]:
				st.add_vertex(v)
		prev = row
	# Heckspiegel
	var first: Array = []
	for q: Vector2 in sec:
		first.append(Vector3(-LEN * 0.5, q.y, q.x * BEAM * 0.5))
	st.set_color(col)
	st.set_normal(Vector3.LEFT)
	for s in range(1, sec.size() - 1):
		for v: Vector3 in [first[0], first[s], first[s + 1]]:
			st.add_vertex(v)
	return st.commit()
