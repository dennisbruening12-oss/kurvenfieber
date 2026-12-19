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
	if not xfs.is_empty() and _real_crowd(root, xfs, rng, night):
		xfs.clear()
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


## 19.12.: echte Zuschauer aus Mixamo-Figuren (assets/crowd, in Posen gebacken: jubeln, klatschen, stehen).
## Je Tribüne eine Auswahl von Figur/Pose-Paaren, jedes als MultiMesh (wenige Zeichenaufrufe).
static var _crowd_meshes: Array = []
static var _crowd_mats := {}
static var _real_shader: Shader
static func _crowd_list() -> Array:
	if _crowd_meshes.is_empty() and DirAccess.dir_exists_absolute("res://assets/crowd"):
		for f in ResourceLoader.list_directory("res://assets/crowd"):
			if f.ends_with(".res"):
				_crowd_meshes.append("res://assets/crowd/" + f)
		_crowd_meshes.sort()
	return _crowd_meshes


static func _crowd_mat(tex_name: String, night: bool) -> Material:
	var key := tex_name + ("_n" if night else "")
	if _crowd_mats.has(key):
		return _crowd_mats[key]
	if _real_shader == null:
		_real_shader = Shader.new()
		_real_shader.code = """
shader_type spatial;
render_mode cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float night = 0.0;
void vertex() {
	float ph = float(INSTANCE_ID) * 1.73;
	float cheer = smoothstep(0.8, 1.0, sin(TIME * 0.6 + ph * 0.37));
	VERTEX.y += sin(TIME * 4.0 + ph) * 0.015 + cheer * abs(sin(TIME * 8.0 + ph)) * 0.18;
}
void fragment() {
	ALBEDO = texture(tex, UV).rgb * mix(1.0, 0.8, night);
	ROUGHNESS = 0.8;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _real_shader
	var p := "res://assets/crowd/" + tex_name
	if ResourceLoader.exists(p):
		m.set_shader_parameter("tex", load(p))
	m.set_shader_parameter("night", 1.0 if night else 0.0)
	_crowd_mats[key] = m
	return m


static func _real_crowd(root: Node3D, seats: Array[Transform3D], rng: RandomNumberGenerator, night: bool) -> bool:
	var all := _crowd_list()
	if all.is_empty():
		return false
	var pick: Array = []
	for i in mini(12, all.size()):
		pick.append(all[rng.randi() % all.size()])
	var buckets := {}
	for xf: Transform3D in seats:
		var mp: String = pick[rng.randi() % pick.size()]
		# Sitzplatz-Transform zeigt auf die Körpermitte einer sitzenden Figur: stehend auf die Stufe stellen, zur Strecke drehen
		var o := xf.origin
		o.y -= 0.55 * xf.basis.get_scale().y
		var b := Basis(Vector3.UP, PI + rng.randf_range(-0.3, 0.3)) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.94, 1.06))
		if not buckets.has(mp):
			buckets[mp] = []
		buckets[mp].append(Transform3D(b, o))
	for mp: String in buckets:
		var mesh: Mesh = load(mp)
		if mesh == null:
			continue
		var arr: Array = buckets[mp]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = arr.size()
		for i in arr.size():
			mm.set_instance_transform(i, arr[i])
		var cm := MultiMeshInstance3D.new()
		cm.multimesh = mm
		cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cm.visibility_range_end = 220.0
		root.add_child(cm)
		# Materialien je Fläche (Flächenname = Texturdatei)
		if mesh is ArrayMesh:
			var am: ArrayMesh = mesh
			for si in am.get_surface_count():
				var tn := am.surface_get_name(si)
				if tn != "none" and am.surface_get_material(si) == null:
					am.surface_set_material(si, _crowd_mat(tn, night))
	return true


## Figur (19.12. überarbeitet): sitzend mit Oberschenkeln, Schultern, Armen, Hals, Kopf.
## Bereiche erkennt der Shader an der Lage der Ecken (Hose, Arme, Haut, Haare). Blick zur Strecke = -Z.
static func _person() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var torso := CapsuleMesh.new()
	torso.radius = 0.16
	torso.height = 0.62
	torso.radial_segments = 10
	torso.rings = 3
	st.append_from(torso, 0, Transform3D(Basis.from_scale(Vector3(1.3, 1.0, 0.75)), Vector3(0, 0.02, 0)))
	var thigh := BoxMesh.new()
	thigh.size = Vector3(0.15, 0.15, 0.42)
	for sx: float in [-0.09, 0.09]:
		st.append_from(thigh, 0, Transform3D(Basis(), Vector3(sx, -0.3, -0.16)))
	var arm := CapsuleMesh.new()
	arm.radius = 0.052
	arm.height = 0.56
	arm.radial_segments = 6
	arm.rings = 2
	for sx: float in [-0.255, 0.255]:
		st.append_from(arm, 0, Transform3D(Basis(Vector3.FORWARD, -sx * 0.25), Vector3(sx, 0.0, -0.02)))
	var neck := CylinderMesh.new()
	neck.top_radius = 0.045
	neck.bottom_radius = 0.05
	neck.height = 0.1
	neck.radial_segments = 6
	st.append_from(neck, 0, Transform3D(Basis(), Vector3(0, 0.34, 0)))
	var head := SphereMesh.new()
	head.radius = 0.105
	head.height = 0.25
	head.radial_segments = 10
	head.rings = 6
	st.append_from(head, 0, Transform3D(Basis(), Vector3(0, 0.46, 0)))
	st.generate_normals()
	return st.commit()


static func _shader() -> Shader:
	if _crowd_shader == null:
		_crowd_shader = Shader.new()
		_crowd_shader.code = """
shader_type spatial;
render_mode cull_back;
uniform float night = 0.0;
varying float skinm;
varying float hairm;
varying float pantm;
varying vec3 skin;
varying vec3 hair;
varying vec3 pants;
float h1(float x) { return fract(sin(x * 91.17) * 43758.55); }
void vertex() {
	float id = float(INSTANCE_ID);
	vec3 v = VERTEX;
	bool is_arm = abs(v.x) > 0.205 && v.y < 0.3;
	skinm = step(0.29, v.y);
	hairm = step(0.5, v.y + max(v.z, 0.0) * 0.9) * step(0.29, v.y);
	pantm = step(v.y, -0.22) * (1.0 - float(is_arm));
	// Hände hautfarben
	if (is_arm && v.y < -0.22) { skinm = 1.0; pantm = 0.0; }
	float ph = id * 1.73;
	float cheer = smoothstep(0.75, 1.0, sin(TIME * 0.7 + ph * 0.37));
	// Arme hochreißen beim Jubeln (Drehung um die Schulter)
	if (is_arm) {
		float sgn = sign(v.x);
		float ang = cheer * 2.6 * (0.8 + 0.2 * h1(id + 3.0));
		vec2 pv = vec2(v.x - sgn * 0.24, v.y - 0.22);
		float c = cos(ang), s = sin(ang);
		pv = vec2(pv.x * c - pv.y * s * sgn, pv.x * s * sgn + pv.y * c);
		v.x = pv.x + sgn * 0.24;
		v.y = pv.y + 0.22;
	}
	v.y += (sin(TIME * 5.0 + ph) * 0.02 + cheer * abs(sin(TIME * 9.0 + ph)) * 0.12) * step(-0.25, VERTEX.y);
	VERTEX = v;
	float r = h1(id);
	skin = mix(vec3(0.93, 0.74, 0.62), vec3(0.42, 0.28, 0.2), pow(h1(id + 7.0), 2.5));
	hair = mix(vec3(0.08, 0.06, 0.05), vec3(0.55, 0.4, 0.22), pow(h1(id + 11.0), 2.0));
	if (h1(id + 13.0) > 0.85) hair = vec3(0.75, 0.74, 0.72);
	pants = mix(vec3(0.1, 0.12, 0.18), vec3(0.32, 0.3, 0.27), h1(id + 17.0));
}
void fragment() {
	vec3 c = COLOR.rgb;
	c = mix(c, skin, skinm);
	c = mix(c, hair, hairm);
	c = mix(c, pants, pantm);
	ALBEDO = c * mix(1.0, 0.75, night);
	ROUGHNESS = 0.85;
}
"""
	return _crowd_shader


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, n: Vector3) -> void:
	st.set_color(col)
	st.set_normal(n)
	for v: Vector3 in [a, c, b, b, c, d]:
		st.add_vertex(v)
