class_name Grandstand
## Tribüne mit Zuschauern (prozedural, Biom-unabhängig): Betonstufen, Stahldach auf Stützen,
## Zuschauer als bunte Figuren, die leicht wippen und jubeln (Shader, keine Skript-Kosten).
## Lokale Achsen: x = Länge (mittig), z = Tiefe (0 = Vorderkante zur Strecke, + nach hinten), y = oben.

const ROW_D := 0.95
const ROW_H := 0.5
const SEAT := 0.62

static var _crowd_shader: Shader


static func build(parent: Node, xf: Transform3D, length: float, rows: int, rng: RandomNumberGenerator, night: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "Tribuene"
	root.transform = xf
	root.add_to_group("dressing")
	parent.add_child(root)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hl := length * 0.5
	var base := 1.2   # erste Reihe über der Vorderwand
	# Stufen
	for r in rows:
		var z0 := r * ROW_D
		var y0 := base + r * ROW_H
		var col := Color(0.62, 0.62, 0.6) if r % 2 == 0 else Color(0.58, 0.58, 0.56)
		_quad(st, Vector3(-hl, y0, z0), Vector3(hl, y0, z0), Vector3(-hl, y0, z0 + ROW_D), Vector3(hl, y0, z0 + ROW_D), col, Vector3.UP)
		# Setzstufe
		_quad(st, Vector3(-hl, y0 - ROW_H, z0), Vector3(hl, y0 - ROW_H, z0), Vector3(-hl, y0, z0), Vector3(hl, y0, z0), col.darkened(0.15), Vector3.BACK)
	var top := base + (rows - 1) * ROW_H
	var depth := rows * ROW_D
	# Vorderwand mit Werbebanden-Streifen (ohne Marken: nur Farbflächen)
	_quad(st, Vector3(-hl, 0, 0), Vector3(hl, 0, 0), Vector3(-hl, base - ROW_H, 0), Vector3(hl, base - ROW_H, 0), Color(0.55, 0.55, 0.53), Vector3.FORWARD)
	var cols: Array[Color] = [Color("c8281e"), Color("f2f2f2"), Color("1d4e9e"), Color("f2c200")]
	var seg := 6.0
	var x := -hl
	var k := 0
	while x < hl - 0.01:
		var x1 := minf(x + seg, hl)
		_quad(st, Vector3(x, 0.15, -0.02), Vector3(x1, 0.15, -0.02), Vector3(x, base - ROW_H - 0.1, -0.02), Vector3(x1, base - ROW_H - 0.1, -0.02), cols[k % cols.size()], Vector3.FORWARD)
		x = x1
		k += 1
	# Rückwand und Seitenwände
	_quad(st, Vector3(-hl, 0, depth), Vector3(hl, 0, depth), Vector3(-hl, top + 2.6, depth), Vector3(hl, top + 2.6, depth), Color(0.5, 0.5, 0.49), Vector3.BACK)
	for sx: float in [-hl, hl]:
		var n := Vector3(signf(sx), 0, 0)
		for r in rows:
			var y1 := base + r * ROW_H
			_quad(st, Vector3(sx, 0, r * ROW_D), Vector3(sx, 0, (r + 1) * ROW_D), Vector3(sx, y1, r * ROW_D), Vector3(sx, y1, (r + 1) * ROW_D), Color(0.52, 0.52, 0.5), n)
	# Dach: leicht geneigt, ragt nach vorn über die erste Reihe
	var ry := top + 3.4
	_quad(st, Vector3(-hl - 0.5, ry + 0.6, depth + 0.3), Vector3(hl + 0.5, ry + 0.6, depth + 0.3), Vector3(-hl - 0.5, ry, -1.2), Vector3(hl + 0.5, ry, -1.2), Color(0.78, 0.8, 0.82), Vector3.UP)
	_quad(st, Vector3(-hl - 0.5, ry - 0.2, -1.2), Vector3(hl + 0.5, ry - 0.2, -1.2), Vector3(-hl - 0.5, ry, -1.2), Vector3(hl + 0.5, ry, -1.2), Color(0.85, 0.12, 0.1), Vector3.FORWARD)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := Visuals.surface_mat(0.85, 0.2)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	root.add_child(mi)
	# Dachstützen hinten
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.35, 0.37, 0.4)
	sm.metallic = 0.6
	sm.roughness = 0.45
	var px := -hl
	while px <= hl + 0.01:
		var p := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.3, ry + 0.4, 0.3)
		p.mesh = bm
		p.material_override = sm
		p.position = Vector3(px, (ry + 0.4) * 0.5, depth - 0.2)
		root.add_child(p)
		px += 8.0
	# Zuschauer
	var xfs: Array[Transform3D] = []
	var tints: Array[Color] = []
	var shirts: Array[Color] = [Color("c8281e"), Color("1d4e9e"), Color("f2c200"), Color("2e8b57"), Color("f2f2f2"), Color("222222"), Color("e07020"), Color("7a3fa0"), Color("4aa3df")]
	for r in rows:
		var y := base + r * ROW_H
		var sx := -hl + 0.4
		while sx < hl - 0.3:
			if rng.randf() < 0.82:
				var h := rng.randf_range(0.92, 1.1)
				var b := Basis(Vector3.UP, rng.randf_range(-0.25, 0.25)).scaled(Vector3(1.0, h, 1.0))
				xfs.append(Transform3D(b, Vector3(sx + rng.randf_range(-0.08, 0.08), y + 0.55 * h, r * ROW_D + 0.45)))
				tints.append(shirts[rng.randi() % shirts.size()].darkened(rng.randf_range(0.0, 0.25)))
			sx += SEAT
	if not xfs.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _person()
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
			mm.set_instance_color(i, tints[i])
		var cm := MultiMeshInstance3D.new()
		cm.multimesh = mm
		cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cm.visibility_range_end = 260.0
		var smat := ShaderMaterial.new()
		smat.shader = _shader()
		smat.set_shader_parameter("night", 1.0 if night else 0.0)
		cm.material_override = smat
		root.add_child(cm)
	if night:
		for lx in [-hl * 0.5, hl * 0.5]:
			var l := SpotLight3D.new()
			l.position = Vector3(lx, ry - 0.4, -0.8)
			l.rotation_degrees = Vector3(-60, 0, 0)
			l.light_energy = 3.0
			l.spot_range = 30.0
			l.spot_angle = 55.0
			root.add_child(l)
	# Tribüne ist fest (race.add_solid)
	Solids.box(parent, AABB(Vector3(-hl, 0.0, 0.0), Vector3(length, top + 1.0, depth)), xf)
	return root


## Figur: Körper (Kapsel) mit Kopf, ein Mesh; Kopf hautfarben über UV.y
static func _person() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := CapsuleMesh.new()
	body.radius = 0.2
	body.height = 0.75
	body.radial_segments = 8
	body.rings = 2
	st.append_from(body, 0, Transform3D(Basis(), Vector3(0, 0.0, 0)))
	var head := SphereMesh.new()
	head.radius = 0.12
	head.height = 0.24
	head.radial_segments = 8
	head.rings = 4
	st.append_from(head, 0, Transform3D(Basis(), Vector3(0, 0.5, 0)))
	return st.commit()


static func _shader() -> Shader:
	if _crowd_shader == null:
		_crowd_shader = Shader.new()
		_crowd_shader.code = """
shader_type spatial;
render_mode cull_back;
uniform float night = 0.0;
varying float headm;
void vertex() {
	headm = step(0.38, VERTEX.y);
	float ph = float(INSTANCE_ID) * 1.73;
	// wippen, ab und zu aufspringen (jubeln)
	float cheer = smoothstep(0.85, 1.0, sin(TIME * 0.7 + ph * 0.37));
	VERTEX.y += (sin(TIME * 5.0 + ph) * 0.03 + cheer * abs(sin(TIME * 9.0 + ph)) * 0.25) * step(-0.3, VERTEX.y);
	COLOR.a = 1.0;
}
void fragment() {
	vec3 skin = vec3(0.86, 0.66, 0.52);
	ALBEDO = mix(COLOR.rgb, skin, headm) * mix(1.0, 0.75, night);
	ROUGHNESS = 0.85;
}
"""
	return _crowd_shader


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, n: Vector3) -> void:
	st.set_color(col)
	st.set_normal(n)
	for v: Vector3 in [a, c, b, b, c, d]:
		st.add_vertex(v)
