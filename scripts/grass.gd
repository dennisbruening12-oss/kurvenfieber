class_name Grass
extends Node3D
## Dichter Grasteppich um die Kamera: ein festes Raster aus Grasbüscheln wandert mit der Kamera mit
## (in Rasterschritten, damit nichts flimmert). Höhe und "Hier darf Gras wachsen" liest der Shader aus
## zwei Texturen, die einmal aus dem Gelände (Scenery) gebaut werden.
## Dichte/Radius aus Visuals.q("grass") und q("grass_r"); 0 = aus.

const SHADER := "res://shaders/grass.gdshader"

var race: Node3D
var S: Scenery
var spacing := 0.42
var radius := 38.0
var mmi: MultiMeshInstance3D
var mat: ShaderMaterial


static func build(r: Node3D, track: Track, scen: Scenery, houses: Array) -> void:
	var dens: float = Visuals.q("grass")
	if dens <= 0.0 or scen == null or track.layout.get("biome", "") == "canyon":
		return
	var g := Grass.new()
	g.name = "Grass"
	g.race = r
	g.S = scen
	g.radius = Visuals.q("grass_r")
	g.spacing = 0.42 / sqrt(dens)
	g._setup(track, houses)
	r.add_child(g)


func _setup(T: Track, houses: Array) -> void:
	# --- Texturen: Höhe (RF) und Wuchs (R8) pro Geländezelle ---
	var nx := S.nx
	var nz := S.nz
	var him := Image.create(nx, nz, false, Image.FORMAT_RF)
	var gim := Image.create(nx, nz, false, Image.FORMAT_R8)
	var bname: String = T.layout.get("biome", "alpin")
	var base := 1.0
	if bname == "canyon":
		base = 0.0
	elif bname in ["stadt_nacht", "hauptstadt", "hafen"]:
		base = 0.7
	for z in nz:
		for x in nx:
			var k := z * nx + x
			var h: float = S.hgt[k]
			him.set_pixel(x, z, Color(h, 0, 0))
			var ok := base
			var m: Color = S.mask[k]
			ok *= 1.0 - smoothstep(0.2, 0.45, m.r)          # Pflaster
			ok *= 1.0 - smoothstep(0.3, 0.55, m.g)          # Sand
			ok *= 1.0 - smoothstep(0.45, 0.75, m.b) * 0.6   # Waldboden / Acker: lichter
			var d: float = S.dist[k]
			ok *= smoothstep(Track.HW + 1.6, Track.HW + 3.4, d)
			if (S.nflag[k] & (Scenery.F_SEA | Scenery.F_TUNNEL | Scenery.F_WARP)) != 0:
				ok = 0.0
			if not is_nan(S.nwat[k]) and h < S.nwat[k] + 0.3:
				ok = 0.0
			# zu steil (Fels)
			var hr: float = S.hgt[z * nx + mini(x + 1, nx - 1)]
			var hu: float = S.hgt[mini(z + 1, nz - 1) * nx + x]
			var sl := Vector2(hr - h, hu - h).length() / Scenery.CELL
			ok *= 1.0 - smoothstep(0.45, 0.75, sl)
			gim.set_pixel(x, z, Color(ok, 0, 0))
	# unter Häusern kein Gras
	for b: Array in houses:
		var c: Vector2 = b[0]
		var rr: float = b[1] * 1.15
		var x0 := int((c.x - rr - S.x0) / Scenery.CELL)
		var x1 := int((c.x + rr - S.x0) / Scenery.CELL) + 1
		var z0 := int((c.y - rr - S.z0) / Scenery.CELL)
		var z1 := int((c.y + rr - S.z0) / Scenery.CELL) + 1
		for z in range(maxi(z0, 0), mini(z1, nz)):
			for x in range(maxi(x0, 0), mini(x1, nx)):
				var wp := Vector2(S.x0 + x * Scenery.CELL, S.z0 + z * Scenery.CELL)
				if wp.distance_to(c) < rr:
					gim.set_pixel(x, z, Color(0, 0, 0))
	mat = ShaderMaterial.new()
	mat.shader = load(SHADER)
	mat.set_shader_parameter("hmap", ImageTexture.create_from_image(him))
	mat.set_shader_parameter("gmap", ImageTexture.create_from_image(gim))
	mat.set_shader_parameter("map_origin", Vector2(S.x0, S.z0))
	mat.set_shader_parameter("map_size", Vector2((nx - 1) * Scenery.CELL, (nz - 1) * Scenery.CELL))
	mat.set_shader_parameter("map_cells", Vector2(nx, nz))
	mat.set_shader_parameter("radius", radius)
	var gc := Color(T.layout.get("grass", "3f8f3c"))
	if bname == "canyon":
		gc = Color("a8954f")
	var night: bool = race.get("env_layout") is Dictionary and race.env_layout.get("night", false)
	mat.set_shader_parameter("base_col", gc.darkened(0.6))
	mat.set_shader_parameter("tip_col", gc.lightened(0.12).lerp(Color("b8b860"), 0.15))
	mat.set_shader_parameter("dry_col", Color("b9a35c"))
	mat.set_shader_parameter("night", 1.0 if night else 0.0)
	# --- Raster aus Büscheln (Kreis), leicht verwürfelt ---
	var mesh := _clump_mesh()
	mesh.surface_set_material(0, mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var xfs: Array[Transform3D] = []
	var n := int(radius / spacing)
	for iz in range(-n, n + 1):
		for ix in range(-n, n + 1):
			var p := Vector2(ix, iz) * spacing + Vector2(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.45, 0.45)) * spacing
			if p.length() > radius:
				continue
			var sc := rng.randf_range(0.75, 1.3)
			xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.8, 1.3), sc)), Vector3(p.x, 0, p.y)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	mmi = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-radius, -500, -radius), Vector3(radius * 2, 1500, radius * 2))
	add_child(mmi)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var c := cam.global_position
	# in Rasterschritten mitwandern, damit die Büschel nicht über den Boden rutschen
	var step := spacing
	position = Vector3(floorf(c.x / step) * step, 0.0, floorf(c.z / step) * step)
	mat.set_shader_parameter("cam_pos", c)
	# Karts: Gras um die Autos flachdrücken (sonst wächst es durch die Karosserie)
	var ks := PackedVector4Array()
	ks.resize(8)
	var list = race.get("karts") if race != null else null
	if list is Array:
		for i in mini(8, list.size()):
			var k = list[i]
			var p: Vector2 = k.rpos if "rpos" in k else k.pos
			ks[i] = Vector4(p.x, float(k.y), p.y, 1.0)
	mat.set_shader_parameter("karts", ks)


## Ein Büschel aus 7 gebogenen Halmen (je 2 Abschnitte)
func _clump_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var blades := 7
	for b in blades:
		var ang := r.randf() * TAU
		var base := Vector3(cos(ang), 0, sin(ang)) * r.randf() * 0.2
		var face := r.randf() * TAU
		var side := Vector3(cos(face), 0, sin(face))
		var lean := Vector3(-side.z, 0, side.x) * r.randf_range(0.06, 0.25)
		var h := r.randf_range(0.28, 0.6)
		var wdt := r.randf_range(0.03, 0.055)
		var segs := 2
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		var nrm := Vector3.UP.lerp(-lean.normalized(), 0.25).normalized()
		for sgi in segs + 1:
			var t := float(sgi) / segs
			var cpos := base + Vector3.UP * h * t + lean * t * t
			var ww := wdt * (1.0 - t * 0.95)
			var lp := cpos - side * ww
			var rp := cpos + side * ww
			if sgi > 0:
				var t0 := float(sgi - 1) / segs
				for v in [[prev_l, t0], [prev_r, t0], [rp, t], [prev_l, t0], [rp, t], [lp, t]]:
					st.set_normal(nrm)
					st.set_uv(Vector2(float(b) / blades, v[1]))
					st.add_vertex(v[0])
			prev_l = lp
			prev_r = rp
	return st.commit()
