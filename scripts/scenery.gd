class_name Scenery
extends RefCounted
## Landschaft um die Strecke: Berge (Gelände mit Gras, Fels, Schnee), Tunnel, Felsen, Nadelbäume.
## Wird pro Strecke aus der Mittellinie erzeugt, nichts davon beeinflusst die Fahrphysik.

const CELL := 5.0          # Rasterweite des Geländes (m)
const MARGIN := 420.0      # so weit reicht das Gelände über die Strecke hinaus
const CORRIDOR := 13.0     # bis hierhin (ab Mittellinie) bleibt das Gelände offen (Fahrbahn, Kiesbett)
const FLAT := 20.0         # bis hierhin flach, danach steigen die Berge an
const RAMP := 80.0         # über diese Strecke wachsen die Berge auf volle Höhe
const TUN_W := 11.8        # halbe Tunnelbreite
const TUN_H := 8.5         # Tunnelhöhe in der Mitte
const ROCK_PATH := "res://assets/scenery/rock_1.glb"
const TEX_ROCK := "res://assets/textures/rock.png"
const TEX_GRASS := "res://assets/textures/grass.png"

## Tunnel pro Strecke: Abschnitte als Anteil der Runde (nur auf flachen Stücken mit Bande)
const TUNNELS := {
	"Kurvenfieber-Ring": [[0.445, 0.53]],
	"Panorama-Runde": [[0.42, 0.53]],
	"Kiesgrube": [[0.38, 0.56]],
}

## Gebirgsarten: Farben, Höhe, Schneegrenze, Terrassen (Canyon), Baumdichte
const BIOMES := {
	"alpin": {"rock": Color(1.0, 1.0, 1.0), "grass": "", "height": 1.0, "snow": 78.0, "terrace": 0.0, "trees": 0.55, "ridge": 0.0045},
	"canyon": {"rock": Color(1.25, 0.72, 0.5), "grass": "a08c52", "height": 0.85, "snow": 999.0, "terrace": 9.0, "trees": 0.06, "ridge": 0.006},
	"hochgebirge": {"rock": Color(0.92, 0.95, 1.0), "grass": "4f7a45", "height": 1.7, "snow": 52.0, "terrace": 0.0, "trees": 0.35, "ridge": 0.0035},
}

var T: Track
var biome: Dictionary
var water := PackedFloat32Array()   # pro Streckenpunkt: Wasserspiegel oder NAN
var gap := PackedByteArray()        # pro Streckenpunkt: 1 = Kanonen-Sprung (Schlucht)
var parent: Node3D
var nx := 0
var nz := 0
var x0 := 0.0
var z0 := 0.0
var hgt := PackedFloat32Array()
var dist := PackedFloat32Array()
var near := PackedInt32Array()
var tunnel := PackedByteArray()   # pro Streckenpunkt: 1 = im Tunnel
var noise := FastNoiseLite.new()
var detail := FastNoiseLite.new()


static func build(p: Node3D, track: Track) -> void:
	var s := Scenery.new()
	s.T = track
	s.parent = p
	s._run()


func _run() -> void:
	biome = BIOMES.get(T.layout.get("biome", "alpin"), BIOMES["alpin"])
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 5
	noise.frequency = biome.ridge
	noise.seed = T.title.hash()
	detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	detail.frequency = 0.03
	detail.fractal_octaves = 3
	detail.seed = T.title.hash() + 7
	_mark_tunnels()
	_mark_ranges()
	_distance_field()
	_heights()
	_terrain_mesh()
	_tunnels()
	_water()
	_rocks_and_trees()


# ---------- Tunnelabschnitte ----------
func _mark_tunnels() -> void:
	tunnel.resize(T.N)
	tunnel.fill(0)
	for r in _tunnel_ranges():
		for i in _range_ids(r[0], r[1]):
			tunnel[i] = 1


func _tunnel_ranges() -> Array:
	return T.layout.get("tunnels", TUNNELS.get(T.title, []))


## Streckenpunkte zwischen zwei Rundenanteilen (mit Umlauf über die Ziellinie)
func _range_ids(f0: float, f1: float) -> Array[int]:
	var ids: Array[int] = []
	var a := T.idx_at(f0 * T.L)
	var b := T.idx_at(f1 * T.L)
	var i := a
	while i != b:
		ids.append(i)
		i = (i + 1) % T.N
	ids.append(b)
	return ids


func _mark_ranges() -> void:
	water.resize(T.N)
	water.fill(NAN)
	gap.resize(T.N)
	gap.fill(0)
	for r in T.layout.get("water", []):
		for i in _range_ids(r[0], r[1]):
			water[i] = r[2]
	for r in T.layout.get("cannons", []):
		for i in _range_ids(r[0], r[1]):
			gap[i] = 1


# ---------- Abstand jedes Rasterpunkts zur Strecke ----------
func _distance_field() -> void:
	var mn := Vector2(1e9, 1e9)
	var mx := Vector2(-1e9, -1e9)
	for p in T.P:
		mn = Vector2(minf(mn.x, p.x), minf(mn.y, p.y))
		mx = Vector2(maxf(mx.x, p.x), maxf(mx.y, p.y))
	x0 = floorf((mn.x - MARGIN) / CELL) * CELL
	z0 = floorf((mn.y - MARGIN) / CELL) * CELL
	nx = int((mx.x + MARGIN - x0) / CELL) + 1
	nz = int((mx.y + MARGIN - z0) / CELL) + 1
	dist.resize(nx * nz)
	dist.fill(1e6)
	near.resize(nx * nz)
	near.fill(-1)
	var R := FLAT + RAMP + 10.0
	var rc := int(ceilf(R / CELL))
	for i in range(0, T.N, 2):
		var p := T.P[i]
		var cx := int(roundf((p.x - x0) / CELL))
		var cz := int(roundf((p.y - z0) / CELL))
		for dz in range(-rc, rc + 1):
			var z := cz + dz
			if z < 0 or z >= nz:
				continue
			var wz := z0 + z * CELL
			for dx in range(-rc, rc + 1):
				var x := cx + dx
				if x < 0 or x >= nx:
					continue
				var wx := x0 + x * CELL
				var d := Vector2(wx - p.x, wz - p.y).length()
				var k := z * nx + x
				if d < dist[k]:
					dist[k] = d
					near[k] = i


func _flat_zone(wx: float, wz: float) -> bool:
	# Boxengasse, Tribüne und Start-Ziel bleiben flach
	return wx > Track.PX0 - 25.0 and wx < Track.PX1 + 25.0 and wz > 95.0 and wz < Track.PY1 + 18.0


func _heights() -> void:
	hgt.resize(nx * nz)
	var hm: float = biome.height
	var terr: float = biome.terrace
	for z in nz:
		for x in nx:
			var k := z * nx + x
			var wx := x0 + x * CELL
			var wz := z0 + z * CELL
			var d := dist[k]
			var ni := near[k]
			var ridge := noise.get_noise_2d(wx, wz) * 0.5 + 0.5        # 0..1, Grate
			var mountain := (18.0 + ridge * ridge * 95.0 + minf(d, 400.0) * 0.12) * hm
			if terr > 0.0:
				# Canyon: Tafelberge mit Stufen
				mountain = floorf(mountain / terr) * terr + smoothstep(0.0, 1.0, fposmod(mountain, terr) / terr) * terr * 0.35
			mountain += detail.get_noise_2d(wx, wz) * 4.0
			var f := smoothstep(FLAT, FLAT + RAMP, d)
			var in_tunnel := ni >= 0 and tunnel[ni] == 1
			if in_tunnel and d < FLAT + RAMP:
				f = 1.0
				mountain = maxf(mountain, TUN_H + 10.0 + (d - CORRIDOR) * 0.6)
			if _flat_zone(wx, wz) and not in_tunnel:
				f = 0.0
			var h := f * mountain - 0.06
			if ni >= 0 and not is_nan(water[ni]):
				# Seebecken: Grund folgt der abgesenkten Fahrbahn, Ufer steigt langsam an
				var bed: float = minf(T.H[ni], water[ni] - 2.0) - 0.4
				var shore := smoothstep(CORRIDOR, CORRIDOR + 70.0, d)
				h = lerpf(bed, maxf(h, water[ni] + 1.5), shore)
			if ni >= 0 and gap[ni] == 1 and d < 60.0:
				# Schlucht unter dem Kanonen-Sprung
				h = lerpf(-48.0, h, smoothstep(22.0, 60.0, d))
			hgt[k] = h


## Geländehöhe an einer Weltposition (bilinear)
func height(wx: float, wz: float) -> float:
	var fx := clampf((wx - x0) / CELL, 0.0, nx - 1.001)
	var fz := clampf((wz - z0) / CELL, 0.0, nz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var ux := fx - ix
	var uz := fz - iz
	var a := lerpf(hgt[iz * nx + ix], hgt[iz * nx + ix + 1], ux)
	var b := lerpf(hgt[(iz + 1) * nx + ix], hgt[(iz + 1) * nx + ix + 1], ux)
	return lerpf(a, b, uz)


## keine Bäume im See oder in der Schlucht
func ni_ok(wx: float, wz: float) -> bool:
	var x := clampi(int(roundf((wx - x0) / CELL)), 0, nx - 1)
	var z := clampi(int(roundf((wz - z0) / CELL)), 0, nz - 1)
	var ni := near[z * nx + x]
	if ni < 0:
		return true
	if not is_nan(water[ni]) and height(wx, wz) < water[ni] + 0.5:
		return false
	return gap[ni] == 0 or dist[z * nx + x] > 60.0


func _dist_at(wx: float, wz: float) -> float:
	var x := clampi(int(roundf((wx - x0) / CELL)), 0, nx - 1)
	var z := clampi(int(roundf((wz - z0) / CELL)), 0, nz - 1)
	return dist[z * nx + x]


# ---------- Geländenetz ----------
func _terrain_mesh() -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	verts.resize(nx * nz)
	norms.resize(nx * nz)
	uvs.resize(nx * nz)
	for z in nz:
		for x in nx:
			var k := z * nx + x
			verts[k] = Vector3(x0 + x * CELL, hgt[k], z0 + z * CELL)
			var hl := hgt[z * nx + maxi(x - 1, 0)]
			var hr := hgt[z * nx + mini(x + 1, nx - 1)]
			var hd := hgt[maxi(z - 1, 0) * nx + x]
			var hu := hgt[mini(z + 1, nz - 1) * nx + x]
			norms[k] = Vector3(hl - hr, 2.0 * CELL, hd - hu).normalized()
			uvs[k] = Vector2(verts[k].x, verts[k].z) * 0.05
	var idx := PackedInt32Array()
	for z in nz - 1:
		for x in nx - 1:
			var a := z * nx + x
			var b := a + 1
			var c := a + nx
			var d := c + 1
			# Fahrbahn-Korridor freilassen (dort liegen Strecke und Boden)
			if (dist[a] < CORRIDOR or dist[b] < CORRIDOR or dist[c] < CORRIDOR or dist[d] < CORRIDOR) and maxf(maxf(hgt[a], hgt[b]), maxf(hgt[c], hgt[d])) > _road_top(a, b, c, d):
				continue
			idx.append_array([a, b, c, b, d, c])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _terrain_mat()
	parent.add_child(mi)


## Höchster Fahrbahnpunkt in der Nähe der vier Ecken (+1 m): darüber würde Gelände die Strecke verdecken
func _road_top(a: int, b: int, c: int, d: int) -> float:
	var top := -1e9
	for k in [a, b, c, d]:
		if near[k] >= 0:
			top = maxf(top, T.H[near[k]])
	return top + 1.0


func _terrain_mat() -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/terrain.gdshader")
	sm.set_shader_parameter("noise_a", Visuals._noise_tex("terrain_n", 0.02, 5, false))
	var gc: String = biome.grass if biome.grass != "" else T.layout.get("grass", "3f8f3c")
	sm.set_shader_parameter("grass_col", Color(gc))
	sm.set_shader_parameter("rock_tint", biome.rock)
	sm.set_shader_parameter("snow_h", biome.snow)
	if ResourceLoader.exists(TEX_ROCK):
		sm.set_shader_parameter("rock_tex", load(TEX_ROCK))
		sm.set_shader_parameter("use_rock_tex", true)
	if ResourceLoader.exists(TEX_GRASS):
		sm.set_shader_parameter("grass_tex", load(TEX_GRASS))
		sm.set_shader_parameter("use_grass_tex", true)
	return sm


# ---------- Tunnel ----------
func _arch() -> Array[Vector2]:
	# Querschnitt: [seitlicher Versatz, Höhe], von links unten über die Decke nach rechts unten
	var a: Array[Vector2] = [Vector2(-TUN_W, 0.0), Vector2(-TUN_W, 4.5)]
	for s in range(1, 8):
		var t := s / 8.0 * PI
		a.append(Vector2(-cos(t) * TUN_W, 4.5 + sin(t) * (TUN_H - 4.5)))
	a.append(Vector2(TUN_W, 4.5))
	a.append(Vector2(TUN_W, 0.0))
	return a


func _tunnels() -> void:
	var arch := _arch()
	var concrete := Visuals.surface_mat(0.85, 0.35)
	for r in _tunnel_ranges():
		var ids := _range_ids(r[0], r[1])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for n in ids.size() - 1:
			var i0 := ids[n]
			var i1 := ids[n + 1]
			for s in arch.size() - 1:
				var p00 := _pt(i0, arch[s])
				var p01 := _pt(i0, arch[s + 1])
				var p10 := _pt(i1, arch[s])
				var p11 := _pt(i1, arch[s + 1])
				var shade := 0.62 if arch[s].y < 4.4 else 0.75
				if s == 0 or s == arch.size() - 2:
					shade = 0.55 if (i0 / 4) % 2 == 0 else 0.6
				st.set_color(Color(shade, shade, shade * 1.02))
				var nrm := (p01 - p00).cross(p10 - p00).normalized()
				st.set_normal(-nrm)
				st.add_vertex(p00)
				st.add_vertex(p10)
				st.add_vertex(p01)
				st.add_vertex(p01)
				st.add_vertex(p10)
				st.add_vertex(p11)
		# Portale an beiden Enden: Betonrahmen
		for e in [ids[0], ids[ids.size() - 1]]:
			for s in arch.size() - 1:
				var o0 := arch[s] * Vector2(1.25, 1.0) + Vector2(0, arch[s].y * 0.3 + (0.0 if arch[s].y < 0.1 else 1.2))
				var o1 := arch[s + 1] * Vector2(1.25, 1.0) + Vector2(0, arch[s + 1].y * 0.3 + (0.0 if arch[s + 1].y < 0.1 else 1.2))
				st.set_color(Color(0.78, 0.77, 0.74))
				var q0 := _pt(e, arch[s])
				var q1 := _pt(e, arch[s + 1])
				var q2 := _pt(e, o0)
				var q3 := _pt(e, o1)
				st.set_normal((q1 - q0).cross(q2 - q0).normalized())
				st.add_vertex(q0)
				st.add_vertex(q2)
				st.add_vertex(q1)
				st.add_vertex(q1)
				st.add_vertex(q2)
				st.add_vertex(q3)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = concrete
		parent.add_child(mi)
		# Lichter in der Decke
		var lamp := StandardMaterial3D.new()
		lamp.albedo_color = Color("ffe2a8")
		lamp.emission_enabled = true
		lamp.emission = Color("ffd38a")
		lamp.emission_energy_multiplier = 4.0
		var step := 0
		var acc := 0.0
		for n in range(1, ids.size()):
			acc += T.P[ids[n]].distance_to(T.P[ids[n - 1]])
			if acc < 7.0:
				continue
			acc = 0.0
			step += 1
			var c := _pt(ids[n], Vector2(0, TUN_H - 0.15))
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(2.2, 0.12, 0.35)
			bar.mesh = bm
			bar.material_override = lamp
			bar.position = c
			bar.rotation.y = -T.TA[ids[n]]
			parent.add_child(bar)
			if step % 3 == 0:
				var l := OmniLight3D.new()
				l.light_color = Color("ffd9a0")
				l.light_energy = 2.2
				l.omni_range = 22.0
				l.position = c - Vector3(0, 0.6, 0)
				parent.add_child(l)


# ---------- Wasser ----------
func _water() -> void:
	# Wasserfläche nur über den Rasterzellen, die zu einem See-Abschnitt gehören
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for z in nz - 1:
		for x in nx - 1:
			var k := z * nx + x
			var lvl := NAN
			for q in [k, k + 1, k + nx, k + nx + 1]:
				var ni := near[q]
				if ni >= 0 and not is_nan(water[ni]) and dist[q] < CORRIDOR + 90.0:
					lvl = water[ni]
			if is_nan(lvl):
				continue
			if minf(minf(hgt[k], hgt[k + 1]), minf(hgt[k + nx], hgt[k + nx + 1])) > lvl:
				continue
			any = true
			var wx := x0 + x * CELL
			var wz := z0 + z * CELL
			var e := CELL * 0.5   # leicht überlappen, damit keine Ritzen entstehen
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(wx, wz) * 0.05)
			st.add_vertex(Vector3(wx - e * 0.1, lvl, wz - e * 0.1))
			st.set_uv(Vector2(wx + CELL, wz) * 0.05)
			st.add_vertex(Vector3(wx + CELL + e * 0.1, lvl, wz - e * 0.1))
			st.set_uv(Vector2(wx, wz + CELL) * 0.05)
			st.add_vertex(Vector3(wx - e * 0.1, lvl, wz + CELL + e * 0.1))
			st.set_uv(Vector2(wx + CELL, wz) * 0.05)
			st.add_vertex(Vector3(wx + CELL + e * 0.1, lvl, wz - e * 0.1))
			st.set_uv(Vector2(wx + CELL, wz + CELL) * 0.05)
			st.add_vertex(Vector3(wx + CELL + e * 0.1, lvl, wz + CELL + e * 0.1))
			st.set_uv(Vector2(wx, wz + CELL) * 0.05)
			st.add_vertex(Vector3(wx - e * 0.1, lvl, wz + CELL + e * 0.1))
	if not any:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _water_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _water_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.38, 0.5, 0.62)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.04
	m.metallic = 0.15
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.normal_enabled = true
	m.normal_texture = Visuals._noise_tex("water_n", 0.05, 3, true, 3.0)
	m.normal_scale = 0.35
	m.uv1_scale = Vector3(1, 1, 1)
	return m


func _pt(i: int, o: Vector2) -> Vector3:
	var n := T.normal_at(i)
	var p := T.P[i] + n * o.x
	return Vector3(p.x, T.H[i] + o.y, p.y)


# ---------- Felsen und Bäume ----------
func _rock_mesh(seed_v: int) -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 14
	sm.rings = 8
	var arr := sm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = 0.9
	var sq := Vector3(1.0 + (seed_v % 3) * 0.2, 0.85, 0.95)
	for i in v.size():
		var p := v[i]
		var dsp := 1.0 + n.get_noise_3dv(p * 1.3) * 0.35
		v[i] = Vector3(p.x * sq.x, p.y * sq.y, p.z * sq.z) * dsp
	arr[Mesh.ARRAY_VERTEX] = v
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.set_smooth_group(-1)
	st.generate_normals()
	return st.commit()


func _rocks_and_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = T.title.hash()
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color("c9c4bc") * biome.rock
	rock_mat.roughness = 0.92
	rock_mat.uv1_triplanar = true
	rock_mat.uv1_scale = Vector3(0.25, 0.25, 0.25)
	rock_mat.albedo_texture = load(TEX_ROCK) if ResourceLoader.exists(TEX_ROCK) else Visuals._noise_tex("rockdetail", 0.08, 5, false, 0.0, Visuals._ramp(Color(0.55, 0.55, 0.55), Color(1.1, 1.1, 1.1)))
	var rock_scene: PackedScene = load(ROCK_PATH) if ResourceLoader.exists(ROCK_PATH) else null
	# Felsen: prozedurale Varianten per MultiMesh
	var variants: Array[MultiMesh] = []
	for vi in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _rock_mesh(11 + vi * 17)
		variants.append(mm)
	var rock_xf: Array = [[], [], [], []]
	var big_rocks: Array[Transform3D] = []
	var tree_xf: Array[Transform3D] = []
	var w := (nx - 1) * CELL
	var dpt := (nz - 1) * CELL
	for n in 6000:
		var wx := x0 + rng.randf() * w
		var wz := z0 + rng.randf() * dpt
		var d := _dist_at(wx, wz)
		if d < Track.WALL + 4.0 or _flat_zone(wx, wz):
			continue
		var h := height(wx, wz)
		var sl := absf(height(wx + 2.0, wz) - height(wx - 2.0, wz)) / 4.0 + absf(height(wx, wz + 2.0) - height(wx, wz - 2.0)) / 4.0
		var r := rng.randf()
		if h < biome.snow - 18.0 and sl < 0.7 and r < biome.trees and d < 330.0 and (ni_ok(wx, wz)):
			var s := rng.randf_range(0.8, 1.6)
			tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.25), s)), Vector3(wx, h - 0.2, wz)))
		elif (sl > 0.25 and r < 0.68) or (d < 45.0 and r < 0.8):
			var s := rng.randf_range(0.9, 3.0) * (2.0 if d > 60.0 else 1.0)
			var xf := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))).scaled(Vector3.ONE * s), Vector3(wx, h - 0.45 * s, wz))
			if rock_scene and d < 120.0 and rng.randf() < 0.12:
				big_rocks.append(xf)
			else:
				rock_xf[n % 4].append(xf)
	for vi in 4:
		var mm := variants[vi]
		mm.instance_count = rock_xf[vi].size()
		for k in rock_xf[vi].size():
			mm.set_instance_transform(k, rock_xf[vi][k])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = rock_mat
		parent.add_child(mmi)
	for xf in big_rocks:
		var rk: Node3D = rock_scene.instantiate()
		rk.transform = xf.scaled_local(Vector3.ONE * 2.2)
		parent.add_child(rk)
	_trees(tree_xf)


## Nadelbaum aus drei Kegeln + Stamm (ein Mesh, Vertexfarben)
func _tree_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 9
	var _cone := func(y0: float, y1: float, r: float, c: Color):
		for s in seg:
			var a0 := s * TAU / seg
			var a1 := (s + 1) * TAU / seg
			var p0 := Vector3(cos(a0) * r, y0, sin(a0) * r)
			var p1 := Vector3(cos(a1) * r, y0, sin(a1) * r)
			var tip := Vector3(0, y1, 0)
			st.set_color(c)
			st.set_normal((Vector3(cos(a0), 0.55, sin(a0))).normalized())
			st.add_vertex(p0)
			st.set_normal((Vector3(cos(a1), 0.55, sin(a1))).normalized())
			st.add_vertex(p1)
			st.set_normal(Vector3.UP)
			st.add_vertex(tip)
			st.set_color(c.darkened(0.4))
			st.set_normal(Vector3.DOWN)
			st.add_vertex(p1)
			st.add_vertex(p0)
			st.add_vertex(Vector3(0, y0, 0))
	_cone.call(0.0, 2.2, 0.28, Color("5a3d26"))
	_cone.call(1.6, 6.5, 2.4, Color("1f4d2b"))
	_cone.call(3.6, 8.2, 1.85, Color("25593a"))
	_cone.call(5.4, 9.8, 1.25, Color("2c6640"))
	return st.commit()


func _trees(xfs: Array[Transform3D]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _tree_mesh()
	mm.instance_count = xfs.size()
	for k in xfs.size():
		mm.set_instance_transform(k, xfs[k])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	m.albedo_texture = Visuals._noise_tex("needles", 0.2, 3, false, 0.0, Visuals._ramp(Color(0.7, 0.75, 0.7), Color(1.15, 1.15, 1.1)))
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.6, 0.6, 0.6)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = m
	parent.add_child(mmi)
