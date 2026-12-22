class_name KulisseGipfelsturm
extends StilKulisse
## Gipfelsturm im stilisierten Look: ein großer Berg in der Mitte der Runde mit Sternwarte und Gletscher,
## Almtal am Start, Schneewände am Pass, Eistunnel, Wasserfälle, Bergsee mit versunkenem Dorf, Seilbahn,
## Steinböcke, Adler und Murmeltiere. Formen: natur_gipfelsturm.gd, Shader: shaders/stil/gipfel_*.

const GIPFEL := Vector2(-12.0, 325.0)       # Hauptgipfel (Sternwarte)
const NEBEN := Vector2(20.0, 205.0)         # Nebengipfel mit Kreuz
const OST := Vector2(322.0, 322.0)          # Gipfel über dem Eistunnel
const PASS := Vector2(180.0, 330.0)         # hier liegt die Schneegrenze am tiefsten (siehe gipfel.gdshaderinc)

static var _n1: FastNoiseLite
static var _n2: FastNoiseLite


# =====================================================================
#            Gelände, Licht und Materialien (aus stil.gd / scenery.gd)
# =====================================================================
static func stil() -> Dictionary:
	return {
		"pal": {
			"wand": ["fff3df", "f6dcb8", "f3e9dc", "e9c9a0", "fbe6d2", "d9b28c", "f1d3c0", "ffffff"],
			"akzent": ["d8352f", "1f7fc4", "ffb627", "2f9a68", "e8567c", "7a4fc0", "ff7a2f", "f7f3e8"],
			"holz": "8a5634", "stein": "b4aec2",
		},
		"geh": 2.4,
		"strasse": {"belag": Color("6f7488"), "belag2": Color("7f8498")},
		"sockel": Color("a39db8"), "felswand": Color("9d97b4"), "tribuene": Color("d99a62"),
		"lade": {
			"tipps": ["Im Eistunnel steckt seit der Eiszeit ein Mammut fest. Es schaut dir beim Driften zu.", "Auf dem Schnee am Pass früher bremsen: In Kehre 3 rutscht alles.", "Vor dem Eistunnel steht ein angesägter Baum. Wer ihn antippt, sperrt die Straße für die anderen."],
			"farbe": ["16305e", "8fe3ff"],
		},
	}


static func mat(art: String) -> ShaderMaterial:
	var key := "gipfel_" + art
	if not Stil._mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/stil/gipfel_%s.gdshader" % art)
		if art != "eis" and art != "leben":
			m.set_shader_parameter("noise_a", Stil.rausch())
		if art in ["gelaende", "fall", "leben"]:
			m.set_shader_parameter("nacht", 1.0 if Stil.nacht else 0.0)
		Stil._mats[key] = m
	return Stil._mats[key]


static func tier_mat(a: int) -> ShaderMaterial:
	var key := "gipfel_l%d" % a
	if not Stil._mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/stil/gipfel_leben.gdshader")
		m.set_shader_parameter("art", a)
		m.set_shader_parameter("nacht", 1.0 if Stil.nacht else 0.0)
		m.set_shader_parameter("akzent", PackedColorArray(Stil.palette("akzent")))
		Stil._mats[key] = m
	return Stil._mats[key]


static func _spitze(q: Vector2, c: Vector2, r: float, h: float, p: float) -> float:
	return h * pow(maxf(0.0, 1.0 - q.distance_to(c) / r), p)


static var _tun: PackedVector2Array
static var _mund: PackedVector2Array      # Tunnelöffnungen


## Vor dem Geländebau: Verlauf des Eistunnels merken, darüber liegt ein eigener Bergrücken
static func vorbereiten(t: Track) -> void:
	_tun = PackedVector2Array()
	_mund = PackedVector2Array()
	for i in t.N:
		if t.TUNNEL[i] and i % 5 == 0:
			_tun.append(t.P[i])
		if t.TUNNEL[i] != t.TUNNEL[(i + 1) % t.N]:
			_mund.append(t.P[i])


## Über den Öffnungen steigt der Berg flach an, sonst ragt die Stirnwand wie ein Turm heraus
static func deckel(q: Vector2) -> float:
	var h := 1e9
	for p in _mund:
		h = minf(h, 19.0 + maxf(0.0, q.distance_to(p) - 13.0) * 0.8)
	return h


## 1 = direkt über dem Tunnel, 0 = weit weg (weich)
static func tunnelberg(q: Vector2) -> float:
	if q.distance_squared_to(OST) > 260.0 * 260.0:
		return 0.0
	var m := 1e9
	for p in _tun:
		m = minf(m, q.distance_squared_to(p))
	return 1.0 - smoothstep(24.0, 125.0, sqrt(m))


## Berghöhe über der Fahrbahn (scenery.gd blendet sie mit dem Abstand d zur Strecke ein)
static func hoehe(wx: float, wz: float, d: float) -> float:
	if _n1 == null:
		_n1 = FastNoiseLite.new()
		_n1.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_n1.fractal_type = FastNoiseLite.FRACTAL_RIDGED
		_n1.fractal_octaves = 3
		_n1.fractal_gain = 0.32
		_n1.frequency = 0.0034
		_n1.seed = 21
		_n2 = FastNoiseLite.new()
		_n2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_n2.fractal_octaves = 2
		_n2.frequency = 0.007
		_n2.seed = 5
	var q := Vector2(wx, wz)
	var grat := _n1.get_noise_2d(wx, wz) * 0.5 + 0.5
	grat -= 0.6 * maxf(0.0, grat - 0.66)      # keine Nadelspitzen
	var sanft := _n2.get_noise_2d(wx, wz) * 0.5 + 0.5
	# außen: Almhügel, dahinter breite Bergrücken
	var h := 8.0 + sanft * 18.0 + smoothstep(80.0, 330.0, d) * (18.0 + 165.0 * pow(grat, 1.7))
	# Täler, durch die man zu den fernen Gipfeln sieht: Startgerade nach Osten, Talfahrt nach Norden, Pass nach Südosten
	var tal := maxf(exp(-pow((wz + 5.0) / 95.0, 2.0)) * smoothstep(215.0, 300.0, wx), exp(-pow((wx + 170.0) / 95.0, 2.0)) * smoothstep(-20.0, -110.0, wz))
	h = lerpf(h, 7.0 + sanft * 9.0, tal * 0.9)
	var so := smoothstep(190.0, 60.0, q.distance_to(Vector2(270.0, 540.0)))
	h = lerpf(h, -8.0 + sanft * 10.0, so)
	# Bergkessel mit Gletscher zwischen Pass und Hauptgipfel
	var kar := smoothstep(85.0, 25.0, q.distance_to(Vector2(178.0, 318.0)))
	h = lerpf(h, -2.0 + sanft * 6.0, kar)
	# die Gipfel; der Hauptgipfel ist oben flach für die Sternwarte
	var f := 0.82 + 0.4 * grat
	h += _spitze(q, GIPFEL, 165.0, 150.0, 1.15) * f
	h += _spitze(q, NEBEN, 95.0, 58.0, 1.1) * f
	h += _spitze(q, OST, 130.0, 74.0, 1.1) * f
	h += _spitze(q, Vector2(5.0, 455.0), 95.0, 60.0, 1.1) * f
	h = lerpf(h, 134.0, smoothstep(62.0, 27.0, q.distance_to(GIPFEL)))
	return maxf(h, 34.0 * tunnelberg(q))


## Steilstufen abseits der Fahrbahn (Grenze zweier Streckenteile auf verschiedener Höhe) zu Hängen ausrunden
static func glaetten(s: Scenery) -> void:
	var nx := s.nx
	var hg := s.hgt
	var an := PackedByteArray()
	an.resize(hg.size())
	for z in range(10, s.nz - 10):
		for x in range(10, nx - 10):
			var k := z * nx + x
			if absf(hg[k] - hg[k + 1]) > 4.2 or absf(hg[k] - hg[k + nx]) > 4.2:
				for dz: int in [-6, -3, 0, 3, 6]:
					for dx in range(-6, 7):
						for q in 3:
							an[k + (dz + q - 1) * nx + dx] = 1
	var l := PackedInt32Array()
	for k in an.size():
		if an[k] == 1 and s.far[k] > 23.0 and (s.nflag[k] & Scenery.F_GAP) == 0 and is_nan(s.nwat[k]):
			l.append(k)
	for t in 9:
		for k in l:
			hg[k] = hg[k] * 0.2 + (hg[k - 2] + hg[k + 2] + hg[k - 2 * nx] + hg[k + 2 * nx]) * 0.2
	s.hgt = hg


static func schneegrenze(q: Vector2) -> float:
	return lerpf(9.0, 52.0, smoothstep(130.0, 330.0, q.distance_to(PASS)))


static func umgebung(env: Environment, sm: ShaderMaterial, layout: Dictionary) -> void:
	var regen: bool = layout.get("weather", "klar") == "regen"
	var abend: bool = layout.get("time_of_day", "tag") == "abend"
	env.fog_depth_begin = 160.0
	env.fog_depth_end = 2600.0 if not regen else 900.0
	env.fog_density = 0.8
	if Stil.nacht:
		for kv in [["oben", "071038"], ["mitte", "15306e"], ["rand", "4a7fb0"], ["wolke", "4a6aa8"], ["wolke_s", "1c2c5e"]]:
			sm.set_shader_parameter(kv[0], Color(kv[1]))
		sm.set_shader_parameter("polarlicht", 1.0)
		sm.set_shader_parameter("menge", 0.2)
		env.fog_light_color = Color("28508a")
		env.ambient_light_color = Color("7fa0e6")
	elif not regen and not abend:
		# dünne, klare Höhenluft
		for kv in [["oben", "0d4fb5"], ["mitte", "3f9fec"], ["rand", "cbeaff"]]:
			sm.set_shader_parameter(kv[0], Color(kv[1]))
		sm.set_shader_parameter("menge", 0.38)
		env.fog_light_color = Color("a9d2f5")
		env.ambient_light_color = Color("a3c4f5")
		env.ambient_light_energy = 0.7


static func kante(bt: String, k: int, n: int, u: float) -> Array:
	var oben := k > 1 and k < n - 1
	match bt:
		"bande", "leitplanke":
			if k >= 3 and k <= 5:
				return [Color("d8352f") if int(u / 2.2) % 2 == 0 else Color("fffaf0"), StilMesh.LACK, 0.0]
			return [Color("a8683c"), StilMesh.MATT, 0.0]
		"boxenmauer":
			return [Color("a8683c") if int(u / 3.0) % 2 == 0 else Color("bf7f4a"), StilMesh.MATT, 0.0]
	return [Color("fbfdff") if oben else Color("b4aec2"), StilMesh.MATT, 0.0]


# =====================================================================
#                              Aufbau
# =====================================================================
func _strecke() -> void:
	_tunnel()
	_schneewaende()
	_felswaende()
	_gipfel()
	_huetten()
	_see()
	_schlucht()
	_wasserfaelle()
	_rand()
	_tribuene(48.0, 1.0, 30.0, 5)
	_tribuene(86.0, 1.0, 30.0, 5)
	_tribuene(T.L - 32.0, 1.0, 30.0, 5)
	_ketten(20.0, 140.0, 24.0, 8.4, false)
	_ketten(T.L - 130.0, T.L - 20.0, 24.0, 8.4, false)
	_ketten(1905.0, 1985.0, 20.0, 8.2, false)
	_tiere()
	_wald()
	_fern()
	_himmel_leben()
	_flocken()


func _h(p: Vector2) -> float:
	return S.height(p.x, p.y)


func _steil(p: Vector2, e := 2.0) -> float:
	return (absf(_h(p + Vector2(e, 0)) - _h(p - Vector2(e, 0))) + absf(_h(p + Vector2(0, e)) - _h(p - Vector2(0, e)))) / (2.0 * e)


func _verschneit(p: Vector2, y: float) -> bool:
	return y > schneegrenze(p)


## Platz um die Baumfalle am Tunneleingang bleibt frei
func _falle(p: Vector2, r := 4.5) -> bool:
	for td in T.traps:
		if p.distance_to(T.P[td["i"]] + T.normal_at(td["i"]) * signf(td["side"]) * 9.0) < r:
			return true
	return false


func _vor(i: int) -> Vector2:
	return Vector2(cos(T.TA[i]), sin(T.TA[i]))


## Tierlage: vorwärts (+X des Bauteils) in Richtung f
func xf_f(p: Vector2, y: float, f: Vector2, s := 1.0) -> Transform3D:
	var x := Vector3(f.x, 0, f.y)
	return Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)) * Basis.from_scale(Vector3.ONE * s), Vector3(p.x, y, p.y))


func _netz(b: StilMesh, m: Material, weit := 0.0) -> void:
	if b.v.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = b.done(m)
	mi.visibility_range_end = weit
	mi.add_to_group("dressing")
	race.add_child(mi)


# ---------- Tor und Boxengasse in Holz ----------
func _start_tor() -> void:
	put("tor", NaturGipfel.starttor(11.9), xf_n(T.P[0], T.H[0], _vor(0)))


func _box() -> void:
	super._box()
	# Garagen bekommen Schneedächer und Eiszapfen
	for k in sets.keys():
		if str(k).begins_with("garage"):
			for it: Array in sets[k][1].duplicate():
				put("gdach", _garagendach(), it[0])


func _garagendach() -> ArrayMesh:
	return StilNatur._hol("g_gdach", func(b: StilMesh) -> void:
		b.set_col(NaturGipfel.SCHNEE)
		b.box(Vector3(0, 4.75, 3.3), Vector3(9.5, 0.45, 7.1), 0.2)
		b.set_col(Color("a8683c"))
		for x: float in [-4.5, 4.5]:
			b.box(Vector3(x, 2.0, -0.12), Vector3(0.36, 4.4, 0.36), 0.06)
		for k in 16:
			b.set_col(Color("bfeeff"), StilMesh.LACK)
			b.tube(Vector3(-4.4 + k * 0.58, 4.35, -0.35), Vector3(-4.4 + k * 0.58, 3.95 - 0.35 * absf(sin(k * 1.9)), -0.35), 0.07, 0.0, 5, false)
	)


# ---------- Eistunnel ----------
func _tunnel() -> void:
	var eis := mat("eis")
	var lampe := StandardMaterial3D.new()
	lampe.albedo_color = Color("9ff2ff")
	lampe.emission_enabled = true
	lampe.emission = Color("7fe6ff")
	lampe.emission_energy_multiplier = 2.6
	for c in race.get_children():
		if c is MeshInstance3D and c.is_in_group("tunnel") and c.material_override != S._rf_mat:
			c.material_override = eis
		elif c is MeshInstance3D and c.is_in_group("tunnel"):
			c.material_override = mat("gelaende")
		elif c is MeshInstance3D and c.mesh is BoxMesh and (c.mesh as BoxMesh).size.is_equal_approx(Vector3(2.2, 0.12, 0.35)):
			c.material_override = lampe
		elif c is OmniLight3D and is_equal_approx(c.omni_range, 22.0) and T.TUNNEL[T.nearest(Vector2(c.position.x, c.position.z))[0]]:
			c.light_color = [Color("7fdcff"), Color("a58bff"), Color("6ff5e0")][rng.randi() % 3]
			c.light_energy = 2.6
	var von := -1
	var bis := -1
	for i in T.N:
		if Scenery.tube(T, i):
			if von < 0:
				von = i
			bis = i
	if von < 0:
		return
	# Zapfen an der Decke, Kristalle und Eisbrocken am Rand
	var s: float = T.SS[von] + 3.0
	var k := 0
	while s < T.SS[bis] - 2.0:
		var i := T.idx_at(s)
		var n := T.normal_at(i)
		var f := _vor(i)
		k += 1
		s += rng.randf_range(2.0, 3.4)
		for side: float in [-1.0, 1.0]:
			if rng.randf() < 0.75:
				var x := rng.randf_range(6.5, 10.4)
				var y := 4.5 + sqrt(maxf(0.0, 1.0 - pow(x / Scenery.TUN_W, 2.0))) * (Scenery.TUN_H - 4.5)
				var p := T.P[i] + n * side * x
				put("zapfen%d" % (k % 3), NaturGipfel.zapfen(k % 3), xf_n(p, T.H[i] + y, n * side), Color(0, 0, 0, 0), null, false, 130.0)
			var r := rng.randf()
			var p2 := T.P[i] + n * side * rng.randf_range(10.7, 11.5)
			if r < 0.3:
				var v := rng.randi() % 3
				put("kris%d" % v, NaturGipfel.kristall(v), xf(p2, T.H[i], rng.randf() * TAU, rng.randf_range(0.5, 1.15)), Color(0, 0, 0, 0), null, false, 170.0)
			elif r < 0.62:
				put("eisfels%d" % (k % 3), NaturGipfel.fels(k % 3, false), xf(p2, T.H[i] - 0.1, rng.randf() * TAU, rng.randf_range(0.5, 0.95)), Color(0, 0, 0, 0), eis, false, 150.0)
	# Mammut im Eisblock, dazu weitere kleine Funde
	var im := T.idx_at(lerpf(T.SS[von], T.SS[bis], 0.36))
	var nm := T.normal_at(im)
	var side_m := 1.0 if T.WR[im] >= T.WL[im] else -1.0
	var pm := T.P[im] + nm * side_m * 10.6
	put("mammut", NaturGipfel.mammut(), xf_f(pm, T.H[im] + 0.35, -_vor(im), 1.12), Color(0, 0, 0, 0), null, false)
	var block := MeshInstance3D.new()
	var b := StilMesh.new()
	b.set_col(Color.WHITE)
	b.box(Vector3(0.8, 3.1, 0), Vector3(10.4, 6.3, 3.3), 0.5)
	block.mesh = b.done()
	var em := eis.duplicate() as ShaderMaterial
	em.set_shader_parameter("deck", 0.2)
	em.set_shader_parameter("glut", 0.22)
	block.material_override = em
	block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.transform = xf_f(pm, T.H[im], _vor(im))
	block.add_to_group("dressing")
	race.add_child(block)
	Solids.box(race, AABB(Vector3(-4.2, 0, -1.5), Vector3(10.0, 5, 3.0)), block.transform)
	var li := OmniLight3D.new()
	li.light_color = Color("bff4ff")
	li.light_energy = 3.0
	li.omni_range = 11.0
	var lp := pm - nm * side_m * 4.0
	li.position = Vector3(lp.x, T.H[im] + 4.5, lp.y)
	race.add_child(li)
	# Portale: Eisbogen mit Zapfen, gerahmt von Felsen
	for e: int in [von, bis]:
		var f := _vor(e) * (1.0 if e == von else -1.0)      # zeigt in den Tunnel
		put("portal", _portal(), xf_n(T.P[e] - f * 0.6, T.H[e], f))
		var n := T.normal_at(e)
		# Felsen verkleiden die glatte Stirnwand über dem Portal
		for q in range(-4, 5):
			var x := q * 5.2
			var bogen := 0.0 if absf(x) > Scenery.TUN_W + 3.0 else (Scenery.TUN_H + 2.4) * sqrt(maxf(0.0, 1.0 - pow(x / (Scenery.TUN_W + 5.0), 2.0)))
			for st in 6:
				var y := bogen + st * 5.0 + absf(sin(q * 2.3)) * 1.5
				var p := T.P[e] + n * x + f * (st * 0.45 - 1.9)
				if y > 21.0 - q * q * 0.8 or bogen == 0.0 and D.road_clear(p - f * 2.0) < 2.0:
					continue
				put("wand%dtrue" % ((q + st + 8) % 3), NaturGipfel.wand((q + st + 8) % 3, true), xf_n(p, T.H[e] + y, f, Vector3(0.95, 1.1, 1.0)))
		for side: float in [-1.0, 1.0]:
			for q in 5:
				var p := T.P[e] + n * side * (15.5 + q * 2.6) + f * (0.5 + q * 0.6)
				if D.road_clear(p) > 1.2:
					put("nadel%d" % (q % 4), NaturGipfel.fels(q % 4, true), xf(p, _h(p) - 0.8, q * 2.1 + side, 3.6 - q * 0.25))


func _portal() -> ArrayMesh:
	return StilNatur._hol("g_portal", func(b: StilMesh) -> void:
		var r := NaturGipfel._rng(8)
		var W := Scenery.TUN_W + 0.9
		var seg := 22
		var pt := func(t: float, a: float) -> Vector3:
			var w := PI * t
			return Vector3(-cos(w) * (W + a), maxf(0.0, sin(w)) * (Scenery.TUN_H + 0.6 + a), 0)
		for k in seg:
			var p: Vector3 = pt.call((k + 0.5) / seg, 0.8)
			var g := r.randf_range(1.15, 1.7)
			b.set_col(Color("9fdcf7").lerp(Color("e8f8ff"), r.randf()), StilMesh.LACK)
			NaturGipfel._brocken(b, r, p + Vector3(0, 0, r.randf_range(-0.4, 0.3)), Vector3(g, g, g * 0.8), k > 3 and k < seg - 4)
		for k in 26:
			var t := lerpf(0.13, 0.87, (k + 0.5) / 26)
			var p: Vector3 = pt.call(t, -0.5)
			b.set_col(Color("c9f0ff").lerp(Color("7fd0f5"), r.randf()), StilMesh.LACK)
			var l := r.randf_range(0.7, 2.0) * (1.25 - sin(PI * t) * 0.45)
			b.tube(p + Vector3(0, 0.5, -0.7), p + Vector3(0, -l, -0.7), 0.24, 0.0, 6, false)
	)


# ---------- Schneewände wie an einer geräumten Passstraße ----------
func _schneewaende() -> void:
	for ab: Array in [[612.0, 829.0], [1126.0, 1262.0]]:
		for side: float in [-1.0, 1.0]:
			var lauf: Array[int] = []
			for i in T.N + 1:
				var ok: bool = i < T.N and T.SS[i] >= ab[0] and T.SS[i] <= ab[1] and bnd(i, side) == "fels" and not T.TUNNEL[i] and not T.GAP[i]
				if ok:
					lauf.append(i)
				if (not ok or lauf.size() >= 16) and lauf.size() > 1:
					_schneewand(lauf, side)
					var ende := lauf[-1]
					lauf.clear()
					if ok:
						lauf.append(ende)
				elif not ok:
					lauf.clear()


func _wandhoehe(s: float) -> float:
	var e := minf(smoothstep(608.0, 640.0, s), 1.0 - smoothstep(1225.0, 1262.0, s))
	return (3.1 + sin(s * 0.09) * 0.7 + sin(s * 0.31 + 1.0) * 0.35) * lerpf(0.3, 1.0, e)


func _schneewand(l: Array[int], side: float) -> void:
	var b := StilMesh.new()
	b.fern = null
	var sch := [Color("e4f0fc"), Color("cfe4f8"), Color("f2f8ff"), Color("bcd9f3"), Color("eaf4ff"), Color("d6e8fa")]
	for q in l.size() - 1:
		var i := l[q]
		var j := l[q + 1]
		var ni := T.normal_at(i) * side
		var nj := T.normal_at(j) * side
		var pi := T.P[i] + ni * (wand(T, i, side) + 0.25)
		var pj := T.P[j] + nj * (wand(T, j, side) + 0.25)
		if D.road_clear(pi + ni * 0.6) < 0.2 or D.road_clear(pj + nj * 0.6) < 0.2:
			continue
		var hi := _wandhoehe(T.SS[i])
		var hj := _wandhoehe(T.SS[j])
		var nn := Vector3(-ni.x, 0.08, -ni.y).normalized()
		var P := func(p: Vector2, n: Vector2, y: float, a: float, u: float) -> Vector3:
			var z := a + sin(u * 0.7 + y * 2.0) * 0.07
			return Vector3(p.x + n.x * z, 0, p.y + n.y * z) + Vector3(0, y, 0)
		for k in 6:
			var t0 := k / 6.0
			var t1 := (k + 1) / 6.0
			b.set_col(sch[k])
			b.quad(P.call(pi, ni, T.H[i] - 0.3 + (hi + 0.3) * t0, t0 * 0.3, T.SS[i]), P.call(pj, nj, T.H[j] - 0.3 + (hj + 0.3) * t0, t0 * 0.3, T.SS[j]),
				P.call(pj, nj, T.H[j] - 0.3 + (hj + 0.3) * t1, t1 * 0.3, T.SS[j]), P.call(pi, ni, T.H[i] - 0.3 + (hi + 0.3) * t1, t1 * 0.3, T.SS[i]), nn)
		# Wechte: überhängende runde Kante, dann Schneedecke bis an den Hang
		var pr: Array[Vector2] = [Vector2(0.3, 0.0), Vector2(-0.12, 0.12), Vector2(-0.1, 0.4), Vector2(0.4, 0.62), Vector2(1.6, 0.7), Vector2(4.2, 0.35), Vector2(8.0, -1.6)]
		var eng := D.road_clear(pi + ni * 8.0) < 5.0 or D.road_clear(pj + nj * 8.0) < 5.0
		for k in (4 if eng else pr.size() - 1):
			b.set_col(Color("fbfdff") if k > 0 else Color("a9cdef"))
			var u: Vector3 = Vector3(-ni.x, 0, -ni.y) * [0.3, 1.0, 0.7, 0.2, 0.0, -0.2][k] + Vector3.UP * [-1.0, 0.2, 0.8, 1.0, 1.0, 1.0][k]
			b.quad(P.call(pi, ni, T.H[i] + hi + pr[k].y, pr[k].x, 0.0), P.call(pj, nj, T.H[j] + hj + pr[k].y, pr[k].x, 0.0), P.call(pj, nj, T.H[j] + hj + pr[k + 1].y, pr[k + 1].x, 0.0), P.call(pi, ni, T.H[i] + hi + pr[k + 1].y, pr[k + 1].x, 0.0), u.normalized())
	_netz(b, Stil.mat())


# ---------- Felswände an allen übrigen Fels-Abschnitten ----------
func _felswaende() -> void:
	var s := 0.0
	while s < T.L:
		var i := T.idx_at(s)
		s += rng.randf_range(3.6, 5.2)
		var pass_ := (T.SS[i] > 605.0 and T.SS[i] < 832.0) or (T.SS[i] > 1122.0 and T.SS[i] < 1250.0)
		for side: float in [-1.0, 1.0]:
			if bnd(i, side) != "fels" or T.TUNNEL[i] or T.GAP[i] or Scenery.pit_zone(T, i, side):
				continue
			var n := T.normal_at(i) * side
			var w := wand(T, i, side)
			var off := w + (0.3 if not pass_ else rng.randf_range(3.5, 6.0))
			var p := T.P[i] + n * off
			if D.road_clear(p + n * 2.2) < 0.4 or D.road_clear(p) < (-0.6 if not pass_ else 4.5) or _falle(p):
				continue
			var weiss := pass_ or _verschneit(p, T.H[i] + 3.0)
			var unten := T.H[i] < -1.5
			var v := rng.randi() % 4
			var y := T.H[i] - 0.3 + (1.2 if pass_ else 0.0)
			put("wand%d%s" % [v, weiss], NaturGipfel.wand(v, weiss), xf_n(p, y, n, Vector3(0.95, rng.randf_range(0.75, 1.15), 0.9)), Color(0, 0, 0, 0), Stil.mat(true) if unten else null)
			if not unten and not pass_ and rng.randf() < 0.5:
				var p2 := p + n * rng.randf_range(4.0, 7.0)
				if D.road_clear(p2) > 3.0:
					_baum(p2, 0.8)


func _baum(p: Vector2, g := 1.0) -> void:
	var y := _h(p)
	var weiss := _verschneit(p, y + 4.0)
	var r := rng.randf()
	var gold := not weiss and _n2.get_noise_2d(p.x * 2.0 + 300.0, p.y * 2.0) > 0.12
	if gold and r < 0.7:
		put("laerche%d" % (rng.randi() % 3), NaturGipfel.laerche(rng.randi() % 3), xf(p, y, r * 90.0, g * rng.randf_range(0.85, 1.25)))
	else:
		var v := rng.randi() % 4 + (4 if weiss else 0)
		put("tanne%d" % v, NaturGipfel.tanne(v), xf(p, y - 0.1, r * 90.0, g * rng.randf_range(0.8, 1.3)))


# ---------- Hauptgipfel, Sternwarte, Seilbahn ----------
func _hoechster(c: Vector2, r: float) -> Vector2:
	var best := c
	var h := -1e9
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			var y := _h(c + Vector2(x, z))
			if y > h:
				h = y
				best = c + Vector2(x, z)
			z += 2.5
		x += 2.5
	return best


func _gipfel() -> void:
	var g := GIPFEL
	var gy := _h(g) - 3.0
	put("sternwarte", NaturGipfel.sternwarte(), xf(g, gy, 0.9, 1.35))
	D.placed.append([g, 20.0])
	var k := _hoechster(NEBEN, 30.0)
	put("kreuz", NaturGipfel.gipfelkreuz(), xf_n(k, _h(k) - 0.4, Vector2(0, 1), Vector3.ONE * 1.7))
	D.placed.append([k, 7.0])
	var o := _hoechster(OST, 35.0)
	put("kreuz", NaturGipfel.gipfelkreuz(), xf_n(o, _h(o) - 0.4, Vector2(1, 0), Vector3.ONE * 1.5))
	print("GIPFEL Haupt ", g, " ", gy, " Neben ", k, " ", _h(k), " Ost ", o, " ", _h(o))
	# Talstation an der Startgeraden, Bergstation am Hauptgipfel
	var tal := Vector2(-62.0, 62.0)
	_bahn(tal, _h(tal), g + (tal - g).normalized() * 19.0, gy, 5, 7.0)
	# zweite Bahn: über den Gletscher zum Gipfel am Eistunnel
	var o2 := o + (g - o).normalized() * 9.0
	_bahn(o2, _h(o2) + 0.5, g + (o - g).normalized() * 19.0, gy, 5, 8.0)


func _bahn(a: Vector2, ya: float, b: Vector2, yb: float, n: int, tempo: float) -> void:
	var f := (b - a).normalized()
	put("station", NaturGipfel.station(), xf_f(a, ya, f))
	put("station", NaturGipfel.station(), xf_f(b, yb, -f))
	D.placed.append([a - f * 3.0, 11.0])
	D.placed.append([b - f * -3.0, 11.0])
	var y0 := ya + 11.0
	var y1 := yb + 11.0
	var L := a.distance_to(b)
	var R := L * 0.5
	var st := (y1 - y0) / L
	var m := (a + b) * 0.5
	var q := Vector2(-f.y, f.x)
	var seil := StilMesh.new()
	seil.fern = null
	for sd: float in [-1.0, 1.0]:
		var c := m + q * sd * 2.0
		var ri := f * sd
		for k in n:
			put("gondel%d" % int(R), NaturGipfel._weit(NaturGipfel.gondel().duplicate(), R + 6.0, absf(y1 - y0) * 0.5 + 20.0), xf_f(c, (y0 + y1) * 0.5, ri), Color((k + 0.5) / n, R, tempo, st * sd), tier_mat(4))
		seil.set_col(Color("2f3348"))
		var N := 26
		for k in N:
			var u0 := lerpf(-1.0, 1.0, float(k) / N)
			var u1 := lerpf(-1.0, 1.0, (k + 1.0) / N)
			var P := func(u: float) -> Vector3:
				var p := c + f * u * R
				return Vector3(p.x, (y0 + y1) * 0.5 + u * R * st - (1.0 - u * u) * R * 0.09, p.y)
			seil.tube(P.call(u0), P.call(u1), 0.075, 0.075, 4, false)
	_netz(seil, Stil.mat())


# ---------- Berghäuser ----------
func _chalet(p: Vector2, n: Vector2, v: int, y := INF) -> bool:
	var yy := _h(p)
	var h := NaturGipfel.chalet(v, _verschneit(p, yy + 5.0))
	var f := Vector2(-n.y, n.x)
	var c: Vector2 = p + n * h.d * 0.5
	if not D._fp_ok(c, f, n, h.w, h.d) or not D._free(c, maxf(h.w, h.d) * 0.52, 0.0) or not S.ni_ok(c.x, c.y):
		return false
	if absf(_h(p) - _h(p + n * h.d)) > 7.0:
		return false
	yy = maxf(yy, _h(c) - 1.8) if y == INF else y
	var t := xf_n(p, yy + 0.15, n)
	put(h.key, h.mesh, t, hausfarbe())
	D.placed.append([c, maxf(h.w, h.d) * 0.55])
	Solids.box(race, AABB(Vector3(-h.w * 0.42, -2, 0), Vector3(h.w * 0.84, h.h, h.d - 1.5)), t)
	return true


func _huetten() -> void:
	# Bergdorf rund um Start und Ziel und entlang der Talfahrt
	var n_h := 0
	for ab: Array in [[T.L - 330.0, T.L + 330.0, 15.0], [1700.0, T.L - 330.0, 26.0]]:
		for reihe in 4:
			for side: float in [-1.0, 1.0]:
				var s: float = ab[0] + rng.randf() * 12.0
				while s < ab[1]:
					var i := T.idx_at(fposmod(s, T.L))
					s += rng.randf_range(ab[2], ab[2] * 1.9) * (1.0 + reihe * 0.25)
					if T.in_warp(i) or bnd(i, side) != "bande":
						continue
					var n := T.normal_at(i) * side
					var off := 19.0 + reihe * 17.0 + rng.randf_range(0.0, 5.0)
					if Scenery.pit_zone(T, i, side):
						off += 13.0
					var p := T.P[i] + n * off
					if D.road_clear(p) > 3.0 and _chalet(p, n.rotated(rng.randf_range(-0.3, 0.3)), rng.randi() % NaturGipfel.CHALET_N):
						n_h += 1
	# Almhütten am Hang
	for t in 90:
		var p := Vector2(rng.randf_range(-420, 520), rng.randf_range(-300, 760))
		var d := S.dist_at(p.x, p.y)
		if d < 45.0 or _steil(p, 4.0) > 0.38 or _h(p) > 75.0:
			continue
		if _chalet(p, Vector2.from_angle(rng.randf() * TAU), [0, 2, 5][rng.randi() % 3]):
			n_h += 1
	# Gipfelhütte an der Passhöhe, mit Terrasse
	for s: float in [795.0, 785.0, 805.0, 775.0]:
		var i := T.idx_at(s)
		var n := T.normal_at(i)
		var p := T.P[i] + n * 19.0
		if _chalet(p, n, 3, T.H[i]):
			var b := StilMesh.new()
			b.set_col(Color("bf7f4a"))
			b.box(Vector3(0, -0.12, -3.2), Vector3(17, 0.3, 5.6), 0.05, true)
			b.set_col(Color("8a5634"))
			for x: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
				b.box(Vector3(x, -5.0, -5.6), Vector3(0.4, 10, 0.4))
				b.box(Vector3(x, 0.55, -5.9), Vector3(0.18, 1.2, 0.18))
			b.box(Vector3(0, 1.1, -5.9), Vector3(17, 0.14, 0.2), 0.03, true)
			b.set_col(Color("fff3df"), StilMesh.NEON, 0.7)
			StilHaus.schrift(b, "GIPFELHÜTTE", Vector3(0, 6.05, -1.45), 0.95)
			put("terrasse", b.done(), xf_n(p, T.H[i] + 0.15, n))
			var f := _vor(i)
			for x: float in [-6.0, -2.0, 2.5, 6.5]:
				put("schirm", StilNatur.schirm(), xf_n(p + f * x - n * 3.4, T.H[i] + 0.15, n, Vector3.ONE * 0.85), akz())
			for k in 12:
				_fans(p + f * rng.randf_range(-7.5, 7.5) - n * rng.randf_range(4.4, 5.4), T.H[i] + 0.15, n)
			put("bernhard", NaturGipfel.bernhardiner(), xf_f(p - n * 5.0 + f * 8.0, T.H[i] + 0.15, -n, 1.15), Color(0.2, 0.0, 0.8, 0), tier_mat(2))
			break
	print("GIPFEL Häuser ", n_h)


# ---------- Bergsee ----------
func _see() -> void:
	var um := Stil.mat(true)
	var i0 := T.idx_at(1350.0)
	# versunkenes Dorf: der Kirchturm ragt aus dem Wasser
	for q: Array in [[1448.0, 1.0, 24.0], [1448.0, -1.0, 24.0], [1470.0, 1.0, 22.0], [1430.0, 1.0, 24.0]]:
		var i := T.idx_at(q[0])
		var n: Vector2 = T.normal_at(i) * q[1]
		var p: Vector2 = T.P[i] + n * q[2]
		if _h(p) < -3.0 and D.road_dist(p) > 18.0:
			put("seeturm", NaturGipfel.seeturm(), xf_n(p, -1.2, n.rotated(0.3)))
			D.placed.append([p, 6.0])
			print("GIPFEL Seeturm ", p, " Grund ", _h(p))
			break
	var s := 1335.0
	var k := 0
	while s < 1535.0:
		var i := T.idx_at(s)
		s += rng.randf_range(1.0, 2.0)
		k += 1
		for side: float in [-1.0, 1.0]:
			var n := T.normal_at(i) * side
			var p := T.P[i] + n * (wand(T, i, side) + rng.randf_range(4.0, 34.0))
			var h := _h(p)
			if D.road_dist(p) < 13.0:
				continue
			if h < -2.2:
				if k % 14 == 0 and h < -4.5 and D._free(p, 4.5, 0.0):
					put("seehaus", NaturGipfel.seehaus(), xf(p, h, rng.randf() * TAU, 1.0), Color(0, 0, 0, 0), um)
					D.placed.append([p, 4.5])
				elif rng.randf() < 0.55:
					put("tang", StilNatur.koralle(4), xf(p, h - 0.1, rng.randf() * TAU, clampf(-h / 5.5, 0.3, 1.2) * rng.randf_range(0.7, 1.0)), Color(0, 0, 0, 0), um)
				else:
					put("ufels%d" % (k % 3), NaturGipfel.fels(k % 3, false), xf(p, h, rng.randf() * TAU, rng.randf_range(0.6, 1.5)), Color(0, 0, 0, 0), um)
			elif h < 1.4 and rng.randf() < 0.6:
				# Uferkiesel und Schilf
				put("gfels%d" % (k % 3), NaturGipfel.fels(k % 3, false), xf(p, h - 0.2, rng.randf() * TAU, rng.randf_range(0.4, 1.1)))
				put("ros1", StilNatur.rosette(1), xf(p + Vector2(1.2, 0.4), h, rng.randf() * TAU, 1.3), akz(), null, false)
	# Forellenschwärme direkt neben und über der Fahrbahn
	for q in 26:
		var i := T.idx_at(rng.randf_range(1385.0, 1515.0))
		if T.H[i] > -4.0:
			continue
		var p := T.P[i] + T.normal_at(i) * rng.randf_range(-13.0, 13.0)
		var y := clampf(T.H[i] + rng.randf_range(2.8, 5.0), -7.0, -1.6)
		var ra := rng.randf_range(2.5, 6.0)
		var ph := rng.randf()
		for m in 11:
			put("forelle", NaturGipfel.forelle(), xf(p, y, 0.0, rng.randf_range(0.8, 1.5)), Color(fposmod(ph + m * 0.03 + rng.randf() * 0.02, 1.0), ra, rng.randf_range(0.6, 0.9), 0.5), Stil.leben_mat(2, true), false, 130.0)
	Stil.pegel(race, 0.0, 0.0)
	# Ruderboote auf dem See
	var nb := 0
	for t in 260:
		var i := T.idx_at(rng.randf_range(1345.0, 1530.0))
		var p := T.P[i] + T.normal_at(i) * rng.randf_range(-48.0, 48.0)
		if D.road_dist(p) < 15.0 or _h(p) > -2.0 or not D._free(p, 5.0, 0.0):
			continue
		put("boot2", StilNatur.boot(2), xf(p, 0.0, rng.randf() * TAU, 1.1), Color(rng.randf(), 0.0, 1.0, rng.randf()), Stil.leben_mat(5))
		D.placed.append([p, 5.0])
		nb += 1
		if nb > 8:
			break


# ---------- Schlucht unter der Kanone ----------
func _schlucht() -> void:
	# Hängebrücke mit Gebetsfahnen parallel zum Flug, Felsnadeln im Abgrund
	var i := T.idx_at(1646.0)
	var n := T.normal_at(i)
	var f := _vor(i)
	for side: float in [-1.0, 1.0]:
		var c := T.P[i] + n * side * 34.0
		var L := 0.0
		# Rand der Schlucht suchen
		var a := c - f * 20.0
		var b := c + f * 20.0
		for k in 40:
			if _h(a) < T.H[i] - 14.0:
				a -= f * 2.0
			if _h(b) < T.H[i] - 14.0:
				b += f * 2.0
		L = a.distance_to(b)
		var ya := maxf(_h(a), -14.0) + 1.2
		var yb := maxf(_h(b), -14.0) + 1.2
		if L > 30.0 and L < 150.0 and side > 0.0:
			_haengebruecke(a, ya, b, yb)
	for k in 46:
		var p := T.P[i] + f * rng.randf_range(-42.0, 42.0) + n * rng.randf_range(-46.0, 46.0)
		var h := _h(p)
		if h < -18.0:
			var g := rng.randf_range(2.0, 5.5)
			put("gfels%d" % (k % 4), NaturGipfel.fels(k % 4, false), xf(p, h, k * 1.7, g))
			if k % 3 == 0:
				_baum(p + Vector2(5, 2), 1.1)


func _haengebruecke(a: Vector2, ya: float, b: Vector2, yb: float) -> void:
	var f := (b - a).normalized()
	var q := Vector2(-f.y, f.x)
	var L := a.distance_to(b)
	var m := StilMesh.new()
	m.fern = null
	var P := func(u: float, z: float, dy: float, h: float) -> Vector3:
		var p := a + f * L * u + q * z
		return Vector3(p.x, lerpf(ya, yb, u) - sin(PI * u) * h + dy, p.y)
	var nn := int(L / 0.7)
	for k in nn:
		var u := (k + 0.5) / nn
		m.set_col(Color("a8683c") if k % 3 != 0 else Color("bf7f4a"))
		var d := 0.27 / L
		m.quad(P.call(u - d, -1.0, 0.0, 6.0), P.call(u + d, -1.0, 0.0, 6.0), P.call(u + d, 1.0, 0.0, 6.0), P.call(u - d, 1.0, 0.0, 6.0), Vector3.UP)
	var ns := int(L / 2.4)
	for k in ns:
		var u0 := float(k) / ns
		var u1 := (k + 1.0) / ns
		for z: float in [-1.05, 1.05]:
			m.set_col(Color("e0c890"))
			m.tube(P.call(u0, z, 1.2, 5.6), P.call(u1, z, 1.2, 5.6), 0.06, 0.06, 5, false)
			m.tube(P.call(u0, z, 0.0, 6.0), P.call(u1, z, 0.0, 6.0), 0.05, 0.05, 4, false)
			m.tube(P.call(u0, z, 0.0, 6.0), P.call(u0, z, 1.2, 5.6), 0.03, 0.03, 4, false)
			for w in 3:
				var u := lerpf(u0, u1, (w + 0.5) / 3.0)
				var c: Vector3 = P.call(u, z, 1.15, 5.6)
				var fx := Vector3(f.x, 0, f.y) * 0.3
				m.set_col([Color("2f7dd1"), Color("fffaf0"), Color("e23a2e"), Color("2f9a68"), Color("ffc21f")][(k * 3 + w) % 5], StilMesh.STOFF)
				var nz := Vector3(q.x, 0, q.y)
				m.tri(c - fx, c + fx, c + fx * 0.9 - Vector3(0, 0.62, 0), nz, nz, nz, Vector2.ZERO, Vector2.ZERO, Vector2(0, 0.7))
				m.tri(c - fx, c + fx * 0.9 - Vector3(0, 0.62, 0), c - fx * 0.9 - Vector3(0, 0.62, 0), nz, nz, nz, Vector2.ZERO, Vector2(0, 0.7), Vector2(0, 0.7))
	for u: float in [0.0, 1.0]:
		for z: float in [-1.3, 1.3]:
			m.set_col(Color("8a5634"))
			var c: Vector3 = P.call(u, z, 0.0, 0.0)
			m.tube(c - Vector3(0, 4, 0), c + Vector3(0, 3.0, 0), 0.24, 0.2, 8)
	_netz(m, Stil.mat(), 420.0)


# ---------- Wasserfälle ----------
func _wasserfaelle() -> void:
	# [oben, unten, Breite]: folgt dem Gelände, an Steilstufen löst sich das Wasser vom Fels
	_fall(Vector2(-22.0, 492.0), Vector2(-26.0, 592.0), 9.0)
	_fall(Vector2(-30.0, 470.0), Vector2(-88.0, 478.0), 10.0)
	_fall(Vector2(-22.0, 410.0), Vector2(-90.0, 455.0), 6.0)
	_fall(Vector2(-205.0, 470.0), Vector2(-138.0, 482.0), 8.0)


func _fall(a: Vector2, b: Vector2, br: float) -> void:
	var L := a.distance_to(b)
	var f := (b - a) / L
	var n := Vector2(-f.y, f.x)
	var N := int(L / 2.0)
	var pts: Array[Vector3] = []
	var y := INF
	for k in N + 1:
		var p := a + f * L * k / N + n * sin(k * 0.35) * 2.2
		var h := maxf(maxf(_h(p + n * br * 0.35), _h(p - n * br * 0.35)), _h(p)) + 0.35
		if D.road_clear(p) < 1.0:
			break
		y = minf(y, h) if k > 0 else h
		if k > 0:
			y = maxf(y, h - 0.6)       # nicht im Gelände verschwinden
		pts.append(Vector3(p.x, maxf(y, -0.2 if b.y > 560.0 else -60.0), p.y))
	if pts.size() < 4:
		return
	var m := StilMesh.new()
	m.fern = null
	var weg_m := 0.0
	var tief := 0
	var fall_max := 0.0
	for k in pts.size() - 1:
		var p0 := pts[k]
		var p1 := pts[k + 1]
		var st := clampf((p0.y - p1.y) / maxf(0.5, Vector2(p1.x - p0.x, p1.z - p0.z).length()) - 0.35, 0.0, 1.0)
		if p0.y - p1.y > fall_max:
			fall_max = p0.y - p1.y
			tief = k + 1
		var w0 := br * 0.5 * (0.75 + 0.25 * float(k) / N)
		var w1 := br * 0.5 * (0.75 + 0.25 * float(k + 1) / N)
		var l := p0.distance_to(p1)
		var q := Vector3(n.x, 0, n.y)
		var vor := Vector3(f.x, 0, f.y) * st * 0.6
		var nn := (p1 - p0).cross(q).normalized()
		if nn.y < 0.0:
			nn = -nn
		m.set_col(Color(st, 0, 0))
		var e := [p0 - q * w0 + vor, p0 + q * w0 + vor, p1 + q * w1 + vor, p1 - q * w1 + vor]
		m.tri(e[0], e[1], e[2], nn, nn, nn, Vector2(0, weg_m), Vector2(1, weg_m), Vector2(1, weg_m + l))
		m.tri(e[0], e[2], e[3], nn, nn, nn, Vector2(0, weg_m), Vector2(1, weg_m + l), Vector2(0, weg_m + l))
		weg_m += l
	_netz(m, mat("fall"))
	# Felsen am Ufer
	for k in range(1, pts.size() - 1):
		for sd: float in [-1.0, 1.0]:
			if rng.randf() < 0.6:
				var p := Vector2(pts[k].x, pts[k].z) + n * sd * (br * 0.5 + rng.randf_range(0.0, 1.4))
				if D.road_clear(p) > 1.0:
					var ve := _verschneit(p, _h(p))
					put("fels%d%s" % [k % 3, ve], NaturGipfel.fels(k % 3, ve), xf(p, _h(p) - 0.2, k * 1.9, rng.randf_range(0.7, 1.9)))
	# Gischt am Fuß
	_gischt(pts[-1], br)
	if fall_max > 1.5:
		_gischt(pts[tief], br * 0.8)
	print("GIPFEL Wasserfall ", pts[0], " -> ", pts[-1], " steilste Stufe ", fall_max)


func _gischt(p: Vector3, br: float) -> void:
	var g := CPUParticles3D.new()
	g.amount = 40
	g.lifetime = 2.6
	g.preprocess = 2.5
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	g.emission_box_extents = Vector3(br * 0.5, 0.4, br * 0.5)
	g.direction = Vector3.UP
	g.spread = 40.0
	g.gravity = Vector3(0, -0.6, 0)
	g.initial_velocity_min = 1.0
	g.initial_velocity_max = 3.0
	g.scale_amount_min = 2.0
	g.scale_amount_max = 5.5
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.0))
	gr.set_color(1, Color(1, 1, 1, 0.0))
	gr.add_point(0.25, Color(1, 1, 1, 0.34))
	g.color_ramp = gr
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.material = _wolke()
	g.mesh = q
	g.position = p + Vector3(0, 0.6, 0)
	g.visibility_range_end = 320.0
	g.add_to_group("dressing")
	race.add_child(g)


var _wolke_m: StandardMaterial3D
func _wolke() -> StandardMaterial3D:
	if _wolke_m == null:
		_wolke_m = StandardMaterial3D.new()
		_wolke_m.albedo_texture = Visuals._soft_dot()
		_wolke_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_wolke_m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_wolke_m.vertex_color_use_as_albedo = true
		_wolke_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_wolke_m.albedo_color = Color("ffffff") if not Stil.nacht else Color("8fb0e0")
	return _wolke_m


# ---------- Straßenrand ----------
func _rand() -> void:
	# Laternen im Tal, Schneestangen auf dem Pass
	var s := 12.0
	var k := 0
	while s < T.L:
		var i := T.idx_at(s)
		k += 1
		var side := -1.0 if k % 2 == 0 else 1.0
		var oben := T.H[i] > 9.0 and s < 1500.0
		s += 13.0 if oben else 25.0
		if T.TUNNEL[i] or T.GAP[i] or T.in_warp(i) or Scenery.pit_zone(T, i, side) or T.H[i] < -0.5:
			continue
		var n := T.normal_at(i) * side
		if oben:
			for sd: float in [-1.0, 1.0]:
				var w := wand(T, i, sd)
				if w > 0.0 and w < 9.0 or bnd(i, sd) == "offen":
					var pz := T.P[i] + T.normal_at(i) * sd * (Track.HW + 1.3)
					put("stange", NaturGipfel.stange(), xf(pz, T.H[i], 0.0), Color(0, 0, 0, 0), null, true, 260.0)
			continue
		if bnd(i, side) != "bande":
			continue
		var p := T.P[i] + n * (wand(T, i, side) + 1.1)
		if D.road_clear(p) < 0.2:
			continue
		var kn := Knock.new()
		kn.transform = xf_n(p, T.H[i], n)
		kn.add_to_group("dressing")
		var mi := MeshInstance3D.new()
		mi.mesh = NaturGipfel.laterne()
		mi.visibility_range_end = 300.0
		kn.add_child(mi)
		if (Stil.nacht or D.dusk) and D.lights < Dressing.MAX_LIGHTS:
			var l := OmniLight3D.new()
			l.light_color = Color("ffc27a")
			l.light_energy = 3.4 if Stil.nacht else 1.6
			l.omni_range = 22.0
			l.position = Vector3(0, 4.4, -2.6)
			kn.add_child(l)
			D.lights += 1
		race.add_child(kn)
		Solids.post(race, Vector3(p.x, T.H[i], p.y), 0.3, 4.0, true, kn)
	# Kehrentafeln außen in den drei Haarnadeln
	var nr := 0
	for q: Array in [[461.0, -1.0], [595.0, 1.0], [739.0, -1.0]]:
		nr += 1
		var kurve: float = q[1]        # -1 = Linkskurve
		for ds: float in [-13.0, 0.0, 13.0]:
			var i := T.idx_at(q[0] + ds)
			var n := T.normal_at(i) * -kurve
			var p := T.P[i] + n * (wand(T, i, -kurve) + 0.1)
			# Pfeile zeigen in Fahrtrichtung: Bauteil-x gegen Fahrtrichtung prüfen
			var x3 := Vector3.UP.cross(Vector3(n.x, 0, n.y))
			var ri := signf(Vector2(x3.x, x3.z).dot(_vor(i)))
			var y := T.H[i] + (_wandhoehe(T.SS[i]) + 0.4 if T.SS[i] > 612.0 else 0.2)
			put("kehre%d%d" % [nr, int(ri)], NaturGipfel.kehre(nr, ri), xf_n(p, y, n))
	# Fans mit Zelten in den Kehren und an der Talfahrt
	var zs: Array = [[330.0, 1.0], [470.0, 1.0], [585.0, -1.0], [610.0, -1.0], [1330.0, 1.0], [1720.0, 1.0], [1745.0, -1.0], [1800.0, 1.0], [1845.0, -1.0], [1900.0, 1.0], [1930.0, -1.0], [170.0, -1.0], [215.0, 1.0], [260.0, -1.0], [290.0, 1.0]]
	for q: Array in zs:
		var i := T.idx_at(q[0])
		var n: Vector2 = T.normal_at(i) * q[1]
		var f := _vor(i)
		for m in 4:
			var p: Vector2 = T.P[i] + n * (wand(T, i, q[1]) + rng.randf_range(6.0, 12.0)) + f * (m - 1.5) * 5.0
			if D._free(p, 2.2, 0.0) and D.road_clear(p) > 2.0 and _steil(p) < 0.45:
				put("zelt", NaturGipfel.zelt(), xf_n(p, _h(p), n.rotated(rng.randf_range(-0.6, 0.6))), akz())
				D.placed.append([p, 2.2])
		for m in 16:
			var p: Vector2 = T.P[i] + n * (wand(T, i, q[1]) + rng.randf_range(1.6, 4.5)) + f * rng.randf_range(-12.0, 12.0)
			if D.road_clear(p) > 0.8 and D._free(p, 0.4, 0.0) and absf(_h(p) - T.H[i]) < 4.0:
				_fans(p, _h(p), n)
	# Zuschauer dicht an der Bande im Dorf
	s = 0.0
	while s < T.L:
		var i := T.idx_at(s)
		s += rng.randf_range(1.0, 3.6)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		if bnd(i, side) != "bande" or Scenery.pit_zone(T, i, side) or T.in_warp(i) or T.GAP[i] or (T.SS[i] > 320.0 and T.SS[i] < T.L - 260.0 and rng.randf() < 0.6):
			continue
		var n := T.normal_at(i) * side
		var p := T.P[i] + n * (wand(T, i, side) + rng.randf_range(1.5, 3.4))
		if D.road_clear(p) > 0.7 and D._free(p, 0.4, 0.0):
			_fans(p, _h(p), n)
	# Wegweiser
	for q: Array in [[305.0, -1.0, 0], [640.0, 1.0, 1], [1310.0, -1.0, 0], [1712.0, -1.0, 1]]:
		var i := T.idx_at(q[0])
		var n: Vector2 = T.normal_at(i) * q[1]
		var p: Vector2 = T.P[i] + n * (wand(T, i, q[1]) + 0.9)
		put("weg%d" % q[2], NaturGipfel.wegweiser(q[2]), xf_n(p, T.H[i] + (_wandhoehe(q[0]) if q[0] > 612.0 and q[0] < 830.0 else 0.0), n, Vector3.ONE * 1.25))
	# Schneemänner, Iglus und der Yeti
	for q: Array in [[700.0, -1.0], [770.0, 1.0], [782.0, 1.0], [820.0, 1.0], [1140.0, -1.0], [1160.0, -1.0]]:
		var i := T.idx_at(q[0])
		var n: Vector2 = T.normal_at(i) * q[1]
		for m in 3:
			var p: Vector2 = T.P[i] + n * (12.5 + m * 4.0 + rng.randf() * 2.0) + _vor(i) * rng.randf_range(-5, 5)
			if D.road_clear(p) > 1.0 and D._free(p, 2.5, 0.0) and _steil(p) < 0.5:
				if m == 1:
					put("iglu", NaturGipfel.iglu(), xf_n(p, _h(p) - 0.1, n))
				else:
					put("schneemann", NaturGipfel.schneemann(), xf_n(p, _h(p) - 0.1, n), akz())
				D.placed.append([p, 2.5])
	for sy: float in [1148.0, 1136.0, 1160.0]:
		var iy := T.idx_at(sy)
		var ny := T.normal_at(iy)
		var py := T.P[iy] + ny * (wand(T, iy, 1.0) + 2.0)
		if D.road_clear(py) > 0.5:
			put("yeti", NaturGipfel.yeti(), xf_n(py, T.H[iy] + _wandhoehe(sy) + 0.6, ny.rotated(-0.5), Vector3.ONE * 1.35), Color(0.3, 1.6, 0.55, 0.2), Stil.leben_mat(6))
			print("GIPFEL Yeti ", py)
			break


# ---------- Tiere ----------
func _tiere() -> void:
	# Steinbock-Rudel auf Felsabsätzen nahe der Strecke
	var n_b := 0
	for t in 2600:
		var s := rng.randf_range(300.0, 1700.0)
		var i := T.idx_at(s)
		if T.TUNNEL[i] or T.H[i] < 0.0:
			continue
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var n := T.normal_at(i) * side
		var c := T.P[i] + n * rng.randf_range(14.0, 34.0)
		if D.road_clear(c) < 2.5 or not D._free(c, 4.0, 0.0) or _steil(c) > 0.55 or _h(c) < 1.0 or _h(c) < T.H[i] - 5.0:
			continue
		var m := 2 + rng.randi() % 4
		for k in m:
			var p := c + Vector2.from_angle(k * 2.4 + t) * (0.8 + k * 0.85)
			if D.road_clear(p) < 1.5:
				continue
			var v: int = 0 if k == 0 else (1 if k < 3 else 2)
			var g := (1.3 if v < 2 else 0.8) * rng.randf_range(0.95, 1.1)
			put("bock%d" % v, NaturGipfel.steinbock(v), xf_f(p, _h(p) - 0.04, Vector2.from_angle(rng.randf() * TAU), g), Color(rng.randf(), 1.0, rng.randf_range(0.7, 1.2), 0), tier_mat(2), true, 280.0)
		# Leitbock auf einem Felsen, schaut zur Straße
		var pf := c + n * 2.6
		if D.road_clear(pf) > 2.0:
			var ve := _verschneit(pf, _h(pf))
			put("fels2%s" % ve, NaturGipfel.fels(2, ve), xf(pf, _h(pf), rng.randf() * TAU, 1.5))
			put("bock0", NaturGipfel.steinbock(0), xf_f(pf, _h(pf) + (1.18 if not ve else 1.5), -n.rotated(0.5), 1.4), Color(rng.randf(), 0.0, 1.0, 0), tier_mat(2), true, 300.0)
		D.placed.append([c, 5.0])
		n_b += 1
		if n_b >= 24:
			break
	# Murmeltiere auf den Almwiesen, Schneehasen im Schnee
	var n_m := 0
	for t in 4000:
		var i := T.idx_at(rng.randf() * T.L)
		if T.TUNNEL[i] or T.in_warp(i):
			continue
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var n := T.normal_at(i) * side
		var c := T.P[i] + n * rng.randf_range(12.8, 24.0)
		var h := _h(c)
		if D.road_clear(c) < 1.2 or not D._free(c, 2.0, 0.0) or _steil(c) > 0.35 or h < 0.7 and T.WATER[i] or h < T.H[i] - 4.0 or not S.ni_ok(c.x, c.y):
			continue
		if _verschneit(c, h):
			for k in 2:
				put("hase", NaturGipfel.hase(), xf(c, h, 0.0, rng.randf_range(1.1, 1.5)), Color(rng.randf(), rng.randf_range(1.0, 1.8), rng.randf_range(0.8, 1.3), 0), tier_mat(7), true, 170.0)
		else:
			for k in 1 + rng.randi() % 3:
				var p := c + Vector2.from_angle(k * 2.1 + t) * 1.5
				put("bau", NaturGipfel.bau(), xf(p, _h(p), 0.0, 1.0), Color(0, 0, 0, 0), null, false, 120.0)
				put("murmel", NaturGipfel.murmel(), xf_f(p, _h(p), -n.rotated(rng.randf_range(-0.8, 0.8)), rng.randf_range(1.2, 1.6)), Color(rng.randf(), 0.0, rng.randf_range(0.7, 1.4), 0), tier_mat(3), true, 170.0)
		D.placed.append([c, 2.0])
		n_m += 1
		if n_m >= 95:
			break
	# Skifahrer: gerade, gleichmäßige Hänge suchen
	var n_s := 0
	for t in 9000:
		var c := Vector2(rng.randf_range(60, 330), rng.randf_range(170, 420))
		if not _verschneit(c, _h(c) - 4.0) or D.road_dist(c) < 30.0:
			continue
		var g := Vector2(_h(c - Vector2(6, 0)) - _h(c + Vector2(6, 0)), _h(c - Vector2(0, 6)) - _h(c + Vector2(0, 6)))
		if g.length() < 1.5:
			continue
		var f := g.normalized()
		var R := 17.0
		var st := (_h(c + f * R) - _h(c - f * R)) / (2.0 * R)
		var y := (_h(c + f * R) + _h(c - f * R)) * 0.5
		var ok := st < -0.12 and st > -0.75
		for k in 9:
			var u := lerpf(-1, 1, k / 8.0)
			if absf(_h(c + f * R * u) - (y + u * R * st)) > 0.55 or D.road_dist(c + f * R * u) < 16.0:
				ok = false
		if ok and D._free(c, 7.0, 0.0):
			for k in 3:
				put("ski", NaturGipfel._weit(NaturGipfel.skifahrer(), 22.0, 16.0), xf_f(c + f.orthogonal() * (k - 1) * 1.8, y + 0.1, f, 1.2), Color((k + rng.randf() * 0.5) / 3.0, R, rng.randf_range(6.0, 9.0), st), tier_mat(5), true)
			D.placed.append([c, 7.0])
			n_s += 1
			if n_s >= 9:
				break
	print("GIPFEL Steinbock-Rudel ", n_b, " Murmel/Hase ", n_m, " Skihänge ", n_s)


# ---------- Wald, Wiesen, Felsen ----------
func _wald() -> void:
	var bb := T.bounds().grow(330.0)
	var baeume := 0
	for t in 26000:
		var p := Vector2(rng.randf_range(bb.position.x, bb.end.x), rng.randf_range(bb.position.y, bb.end.y))
		var fern := S.dist_at(p.x, p.y)
		if fern > 1e5 and rng.randf() < 0.45:
			continue
		if D.road_dist(p) < 14.0 or not D._free(p, 1.6, 0.0) or D.road_clear(p) < 2.0 or not S.ni_ok(p.x, p.y):
			continue
		var h := _h(p)
		var sl := _steil(p)
		var r := rng.randf()
		var oben := h - schneegrenze(p)
		if sl > 0.95:
			if r < 0.035 and sl < 2.4:
				var ve := oben > 0.0
				var g := rng.randf_range(1.8, 4.2)
				put("fels%d%s" % [t % 4, ve], NaturGipfel.fels(t % 4, ve), xf(p, h - g * minf(0.9, 0.35 * sl), r * 600.0, g))
			continue
		# Waldflecken, nach oben hin lichter
		var wald := _n2.get_noise_2d(p.x * 1.6 - 200.0, p.y * 1.6) + 0.12 - smoothstep(-6.0, 34.0, oben) * 0.75
		if wald > 0.0 and r < 0.8:
			_baum(p)
			D.placed.append([p, 1.1])
			baeume += 1
			if fern < 40.0:
				Solids.post(race, Vector3(p.x, h, p.y), 0.35, 6.0)
		elif oben > 0.0:
			if r < 0.03:
				put("fels%dtrue" % (t % 4), NaturGipfel.fels(t % 4, true), xf(p, h - 0.2, r * 60.0, rng.randf_range(0.7, 2.6)))
		elif r < 0.055:
			put("fels%dfalse" % (t % 3), NaturGipfel.fels(t % 3, false), xf(p, h - 0.3, r * 60.0, rng.randf_range(0.5, 1.8)))
		elif r < 0.25 and fern < 90.0:
			put("busch1", StilNatur.busch(1), xf(p, h - 0.2, r * 80.0, rng.randf_range(0.6, 1.3)))
	print("GIPFEL Bäume ", baeume)
	# Blumen dicht an der Strecke
	var s := 0.0
	while s < T.L:
		var i := T.idx_at(s)
		s += 1.1
		if T.TUNNEL[i] or T.GAP[i] or T.in_warp(i) or T.H[i] < -0.5:
			continue
		for side: float in [-1.0, 1.0]:
			for q in 2:
				var p := T.P[i] + T.normal_at(i) * side * (maxf(wand(T, i, side), 8.0) + 1.0 + absf(rng.randfn(0.0, 5.0)))
				var h := _h(p)
				if D.road_clear(p) < 0.6 or _steil(p) > 0.8 or _verschneit(p, h + 3.0) or not D._free(p, 0.6, 0.0) or not S.ni_ok(p.x, p.y):
					continue
				var v := int(fposmod(_n2.get_noise_2d(p.x * 5.0, p.y * 5.0) * 6.0 + 8.0, 4.0))
				put("blumen%d" % v, NaturGipfel.blumen(v), xf(p, h - 0.05, rng.randf() * TAU, rng.randf_range(1.0, 1.7)), Color(0, 0, 0, 0), null, false, 95.0)


# ---------- Bergkette am Horizont ----------
func _fern() -> void:
	var c := Vector2(40.0, 310.0)
	var gm := mat("gelaende")
	# Hauptberge genau in den Blickachsen: Startgerade (Osten), Talfahrt (Norden), Abfahrt zum See (Südosten)
	for q: Array in [[Vector2(1080, -20), 520.0, 470.0, 0], [Vector2(-330, -720), 480.0, 420.0, 1], [Vector2(420, 1330), 560.0, 430.0, 3], [Vector2(980, 760), 470.0, 330.0, 2]]:
		_berg(q[0], q[1], q[2], q[3], gm)
	for ring in 2:
		var n := 11 + ring * 4
		for k in n:
			var a := (k + rng.randf_range(-0.25, 0.25)) * TAU / n + ring * 0.2
			var r := 930.0 + ring * 420.0 + rng.randf_range(-60, 60)
			_berg(c + Vector2.from_angle(a) * r, rng.randf_range(290, 420) + ring * 90.0, rng.randf_range(190, 300) + ring * 120.0, rng.randi() % 4, gm)


func _berg(p: Vector2, r: float, h: float, v: int, gm: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = NaturGipfel.berg(v)
	mi.material_override = gm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, h, r)), Vector3(p.x, -14.0, p.y))
	mi.add_to_group("dressing")
	race.add_child(mi)


# ---------- Luft ----------
func _himmel_leben() -> void:
	var am := tier_mat(1)
	for q: Array in [[60.0, 26.0], [300.0, 22.0], [420.0, 18.0], [560.0, 20.0], [800.0, 24.0], [1160.0, 20.0], [1230.0, 26.0], [1440.0, 24.0], [1650.0, 24.0], [1780.0, 20.0], [2150.0, 26.0]]:
		var i := T.idx_at(q[0])
		var p := T.P[i] + _vor(i) * 26.0 + T.normal_at(i) * rng.randf_range(-12, 12)
		for k in 1 + rng.randi() % 2:
			put("adler", NaturGipfel._weit(NaturGipfel.adler(), 22.0, 6.0), xf(p, T.H[i] + rng.randf_range(11.0, 21.0), 0.0, rng.randf_range(1.5, 2.1)), Color(rng.randf(), q[1] * rng.randf_range(0.7, 1.1), rng.randf_range(0.22, 0.36), 0), am)
	for k in 5:     # Dohlenschwärme um die Gipfel und die Hütte
		var c: Vector2 = [Vector2(180, 275), NEBEN, Vector2(100, 450), GIPFEL, Vector2(-100, 480)][k]
		var y := _h(c) + 16.0
		for m in 14:
			put("dohle", NaturGipfel._weit(NaturGipfel.dohle(), 20.0, 8.0), xf(c + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6)), y + rng.randf_range(-4, 5), 0.0, 1.5), Color(rng.randf(), rng.randf_range(8.0, 22.0), rng.randf_range(0.45, 0.8), 0), Stil.leben_mat(1))
	for k in 9:
		var p := Vector2(rng.randf_range(-160, 420), rng.randf_range(-60, 640))
		var y := maxf(_h(p), 20.0) + rng.randf_range(38, 70)
		put("gleit", NaturGipfel._weit(NaturGipfel.gleitschirm(), 44.0, 12.0), xf(p, y, 0.0, 1.25), Color(rng.randf(), rng.randf_range(26, 48), rng.randf_range(0.14, 0.22), rng.randf()), tier_mat(6))
	for p: Vector2 in [Vector2(330, 520), Vector2(270, 600), Vector2(400, 440), Vector2(360, 10), Vector2(-260, 60), Vector2(-240, 560), Vector2(420, -90)]:
		put("ballon", StilNatur.ballon(), xf(p, maxf(_h(p), 0.0) + rng.randf_range(34, 70), rng.randf() * TAU, rng.randf_range(1.2, 1.8)), Color(rng.randf(), 12.0, 1.0, rng.randf()), Stil.leben_mat(7))


## Schneegestöber am Pass
func _flocken() -> void:
	for s: float in [640.0, 690.0, 740.0, 790.0, 1140.0, 1190.0]:
		var i := T.idx_at(s)
		var g := GPUParticles3D.new()
		g.amount = 420
		g.lifetime = 6.0
		g.preprocess = 6.0
		g.visibility_aabb = AABB(Vector3(-40, -14, -40), Vector3(80, 30, 80))
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(32, 7, 32)
		pm.direction = Vector3(1, -0.4, 0.3)
		pm.spread = 20.0
		pm.initial_velocity_min = 1.0
		pm.initial_velocity_max = 2.6
		pm.gravity = Vector3(0.1, -0.35, 0)
		pm.scale_min = 0.5
		pm.scale_max = 1.3
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.8
		g.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(0.09, 0.09)
		q.material = _wolke()
		g.draw_pass_1 = q
		g.position = Vector3(T.P[i].x, T.H[i] + 7.0, T.P[i].y)
		g.visibility_range_end = 90.0
		g.add_to_group("dressing")
		race.add_child(g)
