class_name Grass
extends RefCounted
## Echte Grashalme neben der Strecke: Büschel als MultiMesh in 40-m-Kacheln, Wind im Shader.
## Dichte aus Visuals.q("grass") (0 = aus). Steht nur auf Wiese (nicht auf Pflaster, Sand, Fels, Wasser, unter Häusern).

const CHUNK := 40.0
const BAND := 42.0          # so weit neben die Fahrbahn
const SHADER := "res://shaders/grass.gdshader"

var race: Node3D
var T: Track
var S: Scenery
var blocked: Array = []     # [Vector2, Radius] (Häuser aus Dressing)
var rng := RandomNumberGenerator.new()
var chunks := {}            # Vector2i -> Array[Transform3D]


static func build(r: Node3D, track: Track, scen: Scenery, houses: Array) -> void:
	var dens: float = Visuals.q("grass")
	if dens <= 0.0 or scen == null:
		return
	var g := Grass.new()
	g.race = r
	g.T = track
	g.S = scen
	g.blocked = houses
	g.rng.seed = track.title.hash() + 7
	g._scatter(dens)
	g._emit()


func _scatter(dens: float) -> void:
	var bname: String = T.layout.get("biome", "alpin")
	var per_m := 5.0 * dens
	if bname in ["stadt_nacht", "hauptstadt", "hafen"]:
		per_m *= 0.4
	elif bname == "canyon":
		per_m *= 0.35
	for pth: Track in T.paths():
		var s := 0.0
		while s < pth.L:
			var i := pth.idx_at(s)
			s += 1.0
			if pth.TUNNEL[i] or pth.GAP[i] or pth.BRIDGE[i] or pth.WATER[i]:
				continue
			var cnt := int(per_m) + (1 if rng.randf() < fmod(per_m, 1.0) else 0)
			for c in cnt:
				var side := -1.0 if rng.randf() < 0.5 else 1.0
				var edge := maxf(Track.HW + 1.2, 0.0)
				# dichter am Rand, lockerer nach außen
				var off := edge + pow(rng.randf(), 1.6) * BAND
				var q: Vector2 = pth.P[i] + pth.normal_at(i) * side * off + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
				if not _ok(q):
					continue
				var y := S.height(q.x, q.y)
				var sc := rng.randf_range(0.7, 1.3)
				var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.8, 1.25), sc)), Vector3(q.x, y - 0.03, q.y))
				var key := Vector2i(floori(q.x / CHUNK), floori(q.y / CHUNK))
				if not chunks.has(key):
					chunks[key] = []
				chunks[key].append(xf)


func _ok(q: Vector2) -> bool:
	if S.dist_at(q.x, q.y) < Track.HW + 1.0:
		return false
	var m := S.mask_at(q.x, q.y)
	if m.r > 0.35 or m.g > 0.45:
		return false
	var c := S._cell(q.x, q.y)
	if (S.nflag[c] & (Scenery.F_SEA | Scenery.F_TUNNEL)) != 0:
		return false
	if not is_nan(S.nwat[c]) and S.height(q.x, q.y) < S.nwat[c] + 0.2:
		return false
	# Fels: zu steil
	var h0 := S.height(q.x, q.y)
	var dx := S.height(q.x + 1.5, q.y) - h0
	var dz := S.height(q.x, q.y + 1.5) - h0
	if Vector2(dx, dz).length() / 1.5 > 0.55:
		return false
	for b: Array in blocked:
		if q.distance_squared_to(b[0]) < b[1] * b[1] * 1.6:
			return false
	return true


func _emit() -> void:
	var mesh := _clump_mesh()
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER)
	var gc := Color(T.layout.get("grass", "3f8f3c"))
	var bname: String = T.layout.get("biome", "alpin")
	if bname == "canyon":
		gc = Color("a8954f")
	var night: bool = race.get("env_layout") is Dictionary and race.env_layout.get("night", false)
	mat.set_shader_parameter("base_col", gc.darkened(0.55))
	mat.set_shader_parameter("tip_col", gc.lightened(0.18).lerp(Color("c9c26a"), 0.18))
	mat.set_shader_parameter("dry_col", Color("b9a35c"))
	mat.set_shader_parameter("night", 1.0 if night else 0.0)
	mesh.surface_set_material(0, mat)
	var far := 80.0 if Visuals.quality >= 3 else 60.0
	for key: Vector2i in chunks:
		var mmi := Props.multi(race, mesh, chunks[key], Visuals.quality >= 3, "grass", far)
		if mmi:
			mmi.position = Vector3.ZERO


## Ein Büschel aus 9 gebogenen Halmen (je 3 Abschnitte), ca. 0,6 m Durchmesser
func _clump_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for b in 9:
		var ang := r.randf() * TAU
		var base := Vector3(cos(ang), 0, sin(ang)) * r.randf() * 0.28
		var face := r.randf() * TAU
		var side := Vector3(cos(face), 0, sin(face))
		var lean := Vector3(-side.z, 0, side.x) * r.randf_range(0.08, 0.3)
		var h := r.randf_range(0.3, 0.68)
		var wdt := r.randf_range(0.035, 0.06)
		var segs := 3
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		for sgi in segs + 1:
			var t := float(sgi) / segs
			var cpos := base + Vector3.UP * h * t + lean * t * t
			var ww := wdt * (1.0 - t * 0.92)
			var lp := cpos - side * ww
			var rp := cpos + side * ww
			if sgi > 0:
				var t0 := float(sgi - 1) / segs
				var nrm := Vector3.UP.lerp(-lean.normalized() if lean.length() > 0.0 else Vector3.UP, 0.3).normalized()
				for v in [[prev_l, t0], [prev_r, t0], [rp, t], [prev_l, t0], [rp, t], [lp, t]]:
					st.set_normal(nrm)
					st.set_uv(Vector2(float(b) / 9.0, v[1]))
					st.add_vertex(v[0])
			prev_l = lp
			prev_r = rp
	return st.commit()
