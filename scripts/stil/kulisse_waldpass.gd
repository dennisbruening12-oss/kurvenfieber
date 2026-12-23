class_name KulisseWaldpass
extends StilKulisse
## Waldpass & Stausee, stilisiert: Forstdorf am Start, Zauberwald mit Baumriesen und Wurzeltor, Staumauer zwischen
## Oberem See und Burgsee, Kristalltunnel, Wasserfall mit Bären, Campingplatz am Ufer, Herbstwald mit Baumhäusern.
## Streckenmeter: 0-141 Start, 141-661 Wald (Erde), 661-947 Felshang, 865-1010 Staumauer, 1049-1211 Tunnel,
## 1211-1382 Fels, 1382-1453 Seeufer, 1453-1594 Camping, 1594-1895 Herbstwald (Erde), 1895-2059 Dorf.

const SEE_U := -2.0      # Burgsee (innen, unterhalb der Mauer)
const SEE_O := 16.2      # Oberer Stausee
const KREISE_U := [[335.0, 105.0, 78.0], [335.0, 190.0, 48.0], [350.0, 35.0, 55.0], [275.0, 15.0, 45.0], [245.0, -35.0, 42.0], [200.0, -62.0, 30.0], [395.0, 90.0, 42.0], [402.0, 45.0, 34.0], [395.0, 132.0, 34.0]]
const KREISE_O := [[498.0, 92.0, 44.0], [545.0, 80.0, 70.0], [620.0, 60.0, 80.0], [610.0, 165.0, 70.0], [520.0, 150.0, 38.0], [690.0, 130.0, 60.0]]
const DAMM := [26.0, 152.0]      # z-Bereich der Mauer
const INSEL := Vector2(318, 112)

var K: StilKulisse = self
var _m := {}


static func stil() -> Dictionary:
	return {
		"pal": {
			"wand": ["c98a52", "b5713f", "d9a066", "a8623a", "e0b27a", "8f5a3c", "c27a4a", "d18f5a"],
			"akzent": ["e8743b", "f2b53a", "d9483b", "2f9a8a", "4f9f45", "3f7fc0", "f0923a", "fff0d6"],
			"holz": "9a6a42", "stein": "a8a4ac",
		},
		"geh": 2.4,
		"heckenblatt": false,
		"tribuene": Color("d99a62"),
		"lade": {"farbe": ["123a2c", "ffb347"], "tipps": ["Auf der Staumauer lohnt ein Blick nach links: Dort liegt die Burg im See.", "Der Holzfällerweg ist kürzer, aber eng.", "Im Wald ist der Boden rutschig. Früh bremsen, sauber herausbeschleunigen."]},
		"strasse": {"belag": Color("77767f"), "belag2": Color("86858c")},
		# Waldwege: warme Erde statt Holzbohlen, Moosränder
		"boden": {"weg": 1.0, "sand_a": Color("c99a66"), "sand_b": Color("a87448"), "gras": Color("7fb03e"), "fels": Color("a5a2aa")},
		"gelaende": {"meer": SEE_U, "gras_a": Color("4f9a3a"), "gras_b": Color("93c648"), "sand_a": Color("e8d2a4"), "sand_b": Color("c4a47a"),
			"fels_a": Color("b3afb4"), "fels_b": Color("9a98a6"), "fels_c": Color("777990"), "waldboden": 0.75, "schicht": 0.45},
		"sockel": Color("9a8f8a"),
		"felswand": Color("8f8d98"),
	}


## Umstürzender Baum und rollender Felsbrocken als stilisierte Formen
static func hindernis(art: String, n: Node3D) -> void:
	if n.get_child_count() == 0:
		return
	if art == "baum":
		var pv: Node3D = n.get_child(0).get("pivot")
		if pv != null and pv.get_child_count() > 0 and pv.get_child(0) is MeshInstance3D:
			var mi: MeshInstance3D = pv.get_child(0)
			mi.mesh = NaturWald.laub(2)
			mi.material_override = null
			mi.scale = Vector3.ONE * (10.5 / mi.mesh.get_aabb().end.y)
	elif art == "geruest":
		var pv: Node3D = n.get_child(0).get("pivot")
		if pv == null:
			return
		for c in pv.get_children():
			if c is Node3D:
				c.visible = false
		var mi := MeshInstance3D.new()
		mi.mesh = NaturWald.geruest()
		pv.add_child(mi)
		var tg: Node3D = n.get_child(0).get_node_or_null("Trigger")
		if tg != null:
			for c in tg.get_children():
				if c is Node3D:
					c.visible = false
			var mt := MeshInstance3D.new()
			mt.mesh = NaturWald.geruestpfosten()
			tg.add_child(mt)
	elif art == "felsbrocken":
		for c in n.get_child(0).get_children():
			if c is Node3D and not c is GPUParticles3D:
				c.visible = false
		var mi := MeshInstance3D.new()
		mi.mesh = NaturWald.kugelfels()
		mi.scale = Vector3.ONE * 0.88
		mi.position = Vector3(0, 1.7, 0)
		n.get_child(0).add_child(mi)


## Farben der Begrenzungen: grüne Hecken, Holzbanden mit orange-weißem Streifen
static func kante(bt: String, k: int, _n: int, u: float) -> Array:
	match bt:
		"hecke":
			return [Color("4f9a3c").lerp(Color("86b83e"), 0.45 + 0.12 * sin(u * 0.31)), StilMesh.LAUB, 0.0]
		"bande", "leitplanke":
			if k >= 3 and k <= 5:
				return [Color("e8743b") if int(u / 2.2) % 2 == 0 else Color("fff6e2"), StilMesh.LACK, 0.0]
			return [Color("a8744a"), StilMesh.MATT, 0.0]
		"boxenmauer":
			return [Color("2f8a7a") if int(u / 3.0) % 2 == 0 else Color("fff6e2"), StilMesh.MATT, 0.0]
	return []


static func _sdf(p: Vector2, kreise: Array) -> float:
	var e := 0.0
	for k: Array in kreise:
		e += exp(-(p.distance_to(Vector2(k[0], k[1])) - float(k[2])) / 9.0)
	return -9.0 * log(maxf(e, 1e-30))


# ---------- Gelände: Seebecken und Staumauer (von Scenery aufgerufen, bevor das Netz entsteht) ----------
static func gelaende_formen(s: Scenery) -> void:
	var tr := s.T
	for z in s.nz:
		var wz := s.z0 + z * Scenery.CELL
		for x in s.nx:
			var wx := s.x0 + x * Scenery.CELL
			var k := z * s.nx + x
			var d := s.dist[k]
			var h := s.hgt[k]
			var p := Vector2(wx, wz)
			var mk := s.mask[k]
			var hat := d < 1e5
			var dd := d if hat else 150.0
			# Berge am Horizont höher: der Pass liegt in einem Kessel
			if dd > 90.0:
				h += smoothstep(90.0, 330.0, s.far[k]) * (30.0 + 45.0 * (s.noise.get_noise_2d(wx * 1.7 + 300.0, wz * 1.7) * 0.5 + 0.5))
			var f_boden := 0.55
			if wx > 130.0 and wx < 460.0 and wz > -130.0 and wz < 290.0:
				var f := _sdf(p, KREISE_U)
				if f < 45.0 and (s.nflag[k] & Scenery.F_TUNNEL) == 0:
					var ro := s.nh[k] if hat else 5.0
					var hin := lerpf(ro - 0.35, SEE_U + 0.9, smoothstep(12.0, 38.0, dd)) + s.detail.get_noise_2d(wx, wz) * 1.6 * smoothstep(13.0, 26.0, dd)
					h = lerpf(h, minf(h, hin), 1.0 - smoothstep(10.0, 45.0, f))
					if f < 4.0:
						h = minf(h, lerpf(SEE_U - 0.5, SEE_U + 0.9, smoothstep(0.0, 4.0, f)) if dd > 15.0 else h)
					if f < 0.0:
						var tief := smoothstep(0.0, 22.0, -f) * smoothstep(9.0, 24.0, dd)
						h = minf(h, lerpf(minf(ro - 0.4, SEE_U + 0.6), SEE_U - 1.0, smoothstep(9.5, 14.0, dd)) - tief * 7.5)
						mk.g = maxf(mk.g, 1.0 - smoothstep(0.2, 2.0, h - SEE_U))
					mk.g = maxf(mk.g, (1.0 - smoothstep(0.4, 1.3, h - SEE_U)) * (1.0 - smoothstep(4.0, 9.0, f)))
					# Burginsel
					var di := p.distance_to(INSEL)
					if di < 34.0:
						h = maxf(h, lerpf(4.6, -9.0, smoothstep(12.0, 32.0, di + s.detail.get_noise_2d(wx * 3.0, wz * 3.0) * 4.0)))
						mk.g = 0.0 if h > SEE_U + 0.7 else 1.0
			if wx > 436.0 and wz > -60.0 and wz < 270.0:
				var f := _sdf(p, KREISE_O)
				if f < 60.0:
					var ro := s.nh[k] if d < 60.0 else SEE_O + 1.5
					var hin := lerpf(ro - 0.35, SEE_O + 1.2, smoothstep(12.0, 24.0, dd)) + maxf(0.0, f - 14.0) * 0.35
					h = lerpf(h, hin if h > hin else h, 1.0 - smoothstep(18.0, 60.0, f))
					if f < 0.0:
						h = minf(h, SEE_O + 0.7 - smoothstep(0.0, 6.0, -f) * 1.6 - smoothstep(4.0, 26.0, -f) * 9.0)
					mk.g = maxf(mk.g, (1.0 - smoothstep(0.4, 1.4, h - SEE_O)) * (1.0 - smoothstep(4.0, 9.0, f)))
			if wz > DAMM[0] and wz < DAMM[1] and absf(wx - 441.0) < 34.0:
				var i: int = tr.nearest(p)[0]
				var l := tr.lateral(p, i)
				var hr := tr.H[i]
				if l < 0.0:
					h = minf(h, lerpf(hr - 0.6, -10.0, clampf((-l - 7.0) / 12.0, 0.0, 1.0)))
				else:
					h = minf(h, lerpf(hr - 0.6, 8.0, clampf((l - 7.5) / 5.0, 0.0, 1.0)))
			# Waldboden aus Nadeln und Laub, Lichtungen bleiben Wiese
			mk.b = clampf(smoothstep(-0.25, 0.3, s.detail.get_noise_2d(wx * 0.8, wz * 0.8)) * f_boden + 0.3, 0.0, 1.0) * (1.0 - smoothstep(150.0, 260.0, s.far[k]) * 0.6)
			s.hgt[k] = h
			s.mask[k] = mk
	# Tunnelberg: senkrechte Kanten zu Hängen abflachen, Fahrbahnränder bleiben unberührt
	for lauf in 14:
		for z in range(1, s.nz - 1):
			var wz := s.z0 + z * Scenery.CELL
			if wz < -110.0 or wz > 75.0:
				continue
			for x in range(1, s.nx - 1):
				var wx := s.x0 + x * Scenery.CELL
				var k := z * s.nx + x
				if wx < 300.0 or wx > 500.0 or s.dist[k] < 21.0:
					continue
				var m := (s.hgt[k - 1] + s.hgt[k + 1] + s.hgt[k - s.nx] + s.hgt[k + s.nx]) * 0.25
				s.hgt[k] = lerpf(s.hgt[k], m, 0.7 * smoothstep(21.0, 30.0, s.dist[k]))


func _start_tor() -> void:
	_tor()


func _strecke() -> void:
	_wasser()
	_damm()
	_burginsel()
	_dorf()
	_schauplaetze()
	_wasserfall()
	_felshang()
	_tunnel()
	_camping()
	_herbst()
	_seilbahn()
	_tiere()
	_hecken()
	_waldrand()
	_wald()
	_unterwuchs()
	_luft()
	_berge()
	if OS.get_environment("SOLCHK") != "":
		_pruefe()


## Prüflauf (SOLCHK=1): ragt eine Form oder ein fester Körper in Fahrhöhe in eine Fahrbahn?
func _pruefe() -> void:
	D._solid_check()
	var vz := {}
	for key: String in sets:
		var mm: Mesh = sets[key][0]
		if not vz.has(mm):
			vz[mm] = [key, mm.surface_get_array_len(0), 0]
		vz[mm][2] += (sets[key][1] as Array).size()
	var vl: Array = vz.values()
	vl.sort_custom(func(x: Array, y: Array) -> bool: return x[1] * x[2] > y[1] * y[2])
	var su := 0
	for q: Array in vl:
		su += q[1]
	print("ECKEN gesamt ", su, " teuerste ", vl.slice(0, 14))
	var pj: Array = T.pit.nearest(T.P[0])
	print("PIT Abstand am Start ", pj, " hw ", T.pit.hw, " Straße ", T.HW)
	for key: String in sets:
		if key.begins_with("strahl") or key.begins_with("blatt") or key.begins_with("gluehw") or key.begins_with("falter") or key.begins_with("F"):
			continue
		var m: Mesh = sets[key][0]
		var v: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var ab := m.get_aabb()
		var schritt := maxi(1, v.size() / 400)
		var treffer := 0
		var bsp := ""
		for it: Array in sets[key][1]:
			var x: Transform3D = it[0]
			if ab.size.length() < 60.0 and D.road_clear(Vector2(x.origin.x, x.origin.z)) > ab.size.length() * x.basis.get_scale().x:
				continue
			for q in range(0, v.size(), schritt):
				var w := x * v[q]
				var p := Vector2(w.x, w.z)
				if D.road_clear(p) > -0.4:
					continue
				var drin := false
				for t: Track in T.paths():
					var ni: Array = t.nearest(p)
					if float(ni[1]) < t.hw - 0.4 and w.y > t.H[ni[0]] + 0.25 and w.y < t.H[ni[0]] + 3.0:
						drin = true
						bsp = "%s s=%d quer=%.1f y=%.1f" % ["main" if t.main == null else ("pit" if t.is_pit else "branch"), int(t.SS[ni[0]]), t.lateral(p, ni[0]), w.y - t.H[ni[0]]]
						break
				if drin:
					treffer += 1
					break
		if treffer > 0:
			print("FORMCHK ", key, " ", treffer, "x, z. B. ", bsp)


# ---------- Helfer ----------
func h(p: Vector2) -> float:
	return S.height(p.x, p.y)


func _f(i: int) -> Vector2:
	return Vector2(cos(T.TA[i]), sin(T.TA[i]))


## Punkt neben der Strecke: s Meter, a Meter hinter der Wand
func _pt(s: float, side: float, a: float) -> Vector2:
	var i := T.idx_at(fposmod(s, T.L))
	return T.P[i] + T.normal_at(i) * side * (maxf(K.wand(T, i, side), Track.HW + 1.5) + a)


func _steil(p: Vector2) -> float:
	return absf(h(p + Vector2(2, 0)) - h(p - Vector2(2, 0))) + absf(h(p + Vector2(0, 2)) - h(p - Vector2(0, 2)))


func _nass(p: Vector2) -> bool:
	var y := h(p)
	return y < SEE_U + 0.35 or (y < SEE_O + 0.35 and p.x > 452.0 and _sdf(p, KREISE_O) < 3.0)


func _platz(p: Vector2, r: float) -> bool:
	return D.road_clear(p) > r and D._free(p, r, 0.0)


var _lm := {}
func leb(a: int, extra: Dictionary = {}) -> ShaderMaterial:
	var key := "%d%s" % [a, extra]
	if not _lm.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/stil/leben_wald.gdshader")
		m.set_shader_parameter("art", a)
		m.set_shader_parameter("nacht", 1.0 if Stil.nacht else 0.0)
		m.set_shader_parameter("akzent", Stil._lin(Stil.palette("akzent")))
		for e in extra:
			m.set_shader_parameter(e, extra[e])
		_lm[key] = m
	return _lm[key]


func nassmat(a: int, farbe: Color = Color.WHITE, staerke: float = 1.0) -> ShaderMaterial:
	var key := "w%d%s%.2f" % [a, farbe, staerke]
	if not _lm.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/stil/wald_wasser.gdshader")
		m.set_shader_parameter("art", a)
		m.set_shader_parameter("noise_a", Stil.rausch())
		m.set_shader_parameter("nacht", 1.0 if Stil.nacht else 0.0)
		m.set_shader_parameter("farbe", farbe)
		m.set_shader_parameter("staerke", staerke)
		_lm[key] = m
	return _lm[key]


func _netz(m: Mesh, mat: Material, schatten := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	if not schatten:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("dressing")
	race.add_child(mi)
	return mi


## Wasserband entlang einer Punktliste, Breite b (quer = Richtung q)
func _band(pts: Array, q: Vector3, breite: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := 0.0
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var u1 := u + a.distance_to(b)
		var nn := (b - a).cross(q).normalized()
		if nn.y < 0.0:
			nn = -nn
		st.set_normal(nn)
		var wa := q * float(breite[i]) * 0.5
		var wb := q * float(breite[i + 1]) * 0.5
		for v: Array in [[a - wa, 0.0, u], [a + wa, 1.0, u], [b + wb, 1.0, u1], [a - wa, 0.0, u], [b + wb, 1.0, u1], [b - wb, 0.0, u1]]:
			st.set_uv(Vector2(v[1], v[2]))
			st.add_vertex(v[0])
		u = u1
	_netz(st.commit(), nassmat(0))


## Gischt oder Rauch: Wölkchen an Punkt p
func _gischt(p: Vector3, n: int, hoch: float, gross: float, streu: float, farbe: Color = Color.WHITE, staerke := 1.0, tempo := 0.22) -> void:
	if not _m.has("quad"):
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		_m["quad"] = q
	var it: Array = []
	for k in n:
		it.append([Transform3D(Basis.IDENTITY, p + Vector3(rng.randf_range(-streu, streu), 0, rng.randf_range(-streu, streu))), Color(rng.randf(), hoch * rng.randf_range(0.7, 1.3), tempo * rng.randf_range(0.7, 1.3), gross * rng.randf_range(0.7, 1.3))])
	var mi := Stil._multi(race, _m["quad"], it, nassmat(1, farbe, staerke))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(p - Vector3(streu + gross * 2.0, gross * 2.0, streu + gross * 2.0), Vector3(streu * 2.0 + gross * 4.0, hoch * 1.5 + gross * 4.0, streu * 2.0 + gross * 4.0))
	mi.visibility_range_end = 320.0


func tier(key: String, m: Mesh, p: Vector2, y: float, yaw: float, g: float, inst: Color, mat: Material, weit := 200.0) -> void:
	K.put(key, m, K.xf(p, y, yaw, g), inst, mat, true, weit)


# ---------- Wasserflächen ----------
func _wasser() -> void:
	for q: Array in [[SEE_U, KREISE_U, Rect2(130, -130, 312, 420)], [SEE_O, KREISE_O, Rect2(449, -60, 330, 330)]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		var r: Rect2 = q[2]
		var c := Scenery.CELL * 2.0
		var x := r.position.x
		while x < r.end.x:
			var z := r.position.y
			while z < r.end.y:
				if _sdf(Vector2(x + c * 0.5, z + c * 0.5), q[1]) < 9.0:
					for v: Vector2 in [Vector2(0, 0), Vector2(c, 0), Vector2(0, c), Vector2(c, 0), Vector2(c, c), Vector2(0, c)]:
						st.set_uv(Vector2(x + v.x, z + v.y) * 0.05)
						st.add_vertex(Vector3(x + v.x, q[0], z + v.y))
				z += c
			x += c
		var m := Stil.wasser()
		m.set_shader_parameter("flach", Color("7fe3c4"))
		m.set_shader_parameter("mittel", Color("1fa39c") if q[0] < 0.0 else Color("2a9fc0"))
		m.set_shader_parameter("tief", Color("0d5a74") if q[0] < 0.0 else Color("12589a"))
		_netz(st.commit(), m).add_to_group("water")


# ---------- Starttor aus Baumstämmen ----------
func _tor() -> void:
	var b := StilMesh.new()
	# Pfosten stehen genau auf der Boxenmauer, damit die Boxengasse frei bleibt
	var W := 9.75
	for sx: float in [-1.0, 1.0]:
		for dz: float in [-0.75, 0.75]:
			b.set_col(NaturWald.RINDE)
			NaturWald._strang(b, [Vector3(sx * W, -1.0, dz), Vector3(sx * W, 0.6, dz), Vector3(sx * W, 9.6, dz)], [0.44, 0.43, 0.4], 14, 0.07)
			b.set_col(Color("f0c78a"))
			b.lathe(Vector3(sx * W, 9.6, dz), [Vector2(0.5, 0), Vector2(0, 0.03)], 12)
		b.set_col(Color("e8d2a0"))
		for y: float in [6.6, 8.9]:
			for dz: float in [-0.75, 0.75]:
				for k in 3:
					b.lathe(Vector3(sx * W, y + (k - 1) * 0.19 - 0.09, dz), [Vector2(0.42, 0), Vector2(0.54, 0.05), Vector2(0.54, 0.13), Vector2(0.42, 0.18)], 14)
		b.set_col(Color("5fa83e"), StilMesh.LAUB)
		for k in 6:
			b.ball(Vector3(sx * (W + 0.12), 3.4 + k * 0.55, -1.1 + (k % 3) * 0.25), Vector3(0.4, 0.42, 0.32), 8, 5)
	for y: float in [6.6, 8.9]:
		b.set_col(NaturWald.RINDE.lightened(0.05))
		NaturWald._strang(b, [Vector3(-W - 1.6, y, 0), Vector3(0, y + 0.1, 0), Vector3(W + 1.6, y, 0)], [0.46, 0.42, 0.46], 12, 0.05)
	b.set_col(Color("d9a05e"))
	for k in 5:
		b.box(Vector3(0, 7.03 + k * 0.4, 0), Vector3(W * 2.0 - 1.2, 0.38, 0.5), 0.05, true)
	b.set_col(Color("fff6df"), StilMesh.NEON, 1.35)
	for z: float in [0.0, 1.0]:
		b.m = Transform3D(Basis(Vector3.UP, PI * z), Vector3(0, 7.85, 0))
		StilHaus.schrift(b, "KURVENFIEBER", Vector3(0, 0, -0.34), 1.55)
	b.m = Transform3D.IDENTITY
	# Geweih und Laternen
	b.set_col(Color("f3ddb0"))
	for sx: float in [-1.0, 1.0]:
		var pts: Array[Vector3] = [Vector3(sx * 0.3, 9.3, 0), Vector3(sx * 1.5, 10.1, 0), Vector3(sx * 2.5, 11.3, 0), Vector3(sx * 2.7, 12.7, 0)]
		for k in 3:
			b.tube(pts[k], pts[k + 1], 0.23 - k * 0.05, 0.18 - k * 0.05, 9)
			b.tube(pts[k + 1] if k < 2 else pts[2], (pts[k + 1] if k < 2 else pts[2]) + Vector3(sx * -0.5 + k * sx * 0.75, 1.35, 0), 0.13, 0.03, 7)
		b.set_col(Color("ffd27a"), StilMesh.NEON, 2.0)
		for x: float in [4.2, 8.4]:
			b.ball(Vector3(sx * x, 5.5, 0), Vector3(0.3, 0.38, 0.3), 10, 7)
		b.set_col(Color("4a3226"))
		for x: float in [4.2, 8.4]:
			b.tube(Vector3(sx * x, 5.8, 0), Vector3(sx * x, 6.4, 0), 0.05, 0.05, 5)
		b.set_col(Color("f3ddb0"))
	K.put("tor", b.done(), K.xf_n(T.P[0], T.H[0], _f(0)))
	for sx: float in [-1.0, 1.0]:
		tier("eule0", NaturWald.eule(0), T.P[0] + T.normal_at(0) * sx * 9.0, T.H[0] + 9.3, PI, 1.7, Color(rng.randf(), 0, 1, 0), leb(4))


# ---------- Staumauer ----------
func _damm() -> void:
	var b := StilMesh.new()
	var hell := Color("e9e2d6")
	var ids: Array[int] = []
	for i in T.N:
		if T.P[i].x > 420.0 and T.P[i].y > DAMM[0] and T.P[i].y < DAMM[1] and T.SS[i] > 700.0 and T.SS[i] < 1040.0:
			ids.append(i)
	# Querschnitt: [Abstand, Tiefe unter Krone] Talseite (links)
	var tal := [Vector2(11.3, -0.3), Vector2(11.3, 1.4), Vector2(11.9, 3.6), Vector2(13.4, 7.5), Vector2(16.4, 13.0), Vector2(21.0, 20.0), Vector2(28.5, 31.0)]
	var fall := [Vector2(11.6, 2.2), Vector2(12.6, 3.4), Vector2(14.2, 7.0), Vector2(17.2, 12.7), Vector2(21.8, 19.6), Vector2(24.0, 23.0)]
	var pp := func(i: int, q: Vector2) -> Vector3:
		var p := T.P[i] - T.normal_at(i) * q.x
		return Vector3(p.x, T.H[i] - q.y, p.y)
	for n in ids.size() - 1:
		var i := ids[n]
		var j := ids[n + 1]
		for q in tal.size() - 1:
			var a: Vector3 = pp.call(i, tal[q])
			var c: Vector3 = pp.call(j, tal[q])
			var d: Vector3 = pp.call(j, tal[q + 1])
			var e: Vector3 = pp.call(i, tal[q + 1])
			var nn := (c - a).cross(e - a).normalized()
			if nn.x > 0.0:
				nn = -nn
			b.set_col(hell.darkened(0.05 * (q % 2) + (0.03 if (n / 3) % 2 == 0 else 0.0) + 0.02 * q))
			b.quad(a, c, d, e, nn)
		# Seeseite und Krone
		var o0: Vector3 = pp.call(i, Vector2(-11.5, -0.3))
		var o1: Vector3 = pp.call(j, Vector2(-11.5, -0.3))
		b.set_col(hell.darkened(0.06))
		b.quad(o0, o1, o1 - Vector3(0, 14, 0), o0 - Vector3(0, 14, 0), Vector3.RIGHT)
		for sg: float in [-1.0, 1.0]:
			b.set_col(Color("d6ccbc") if (n / 2) % 2 == 0 else Color("cbbfae"))
			b.quad(pp.call(i, Vector2(sg * 7.2, -0.05)), pp.call(j, Vector2(sg * 7.2, -0.05)), pp.call(j, Vector2(sg * 11.4, -0.05)), pp.call(i, Vector2(sg * 11.4, -0.05)), Vector3.UP)
			# Brüstung
			b.set_col(hell)
			b.quad(pp.call(i, Vector2(sg * 10.7, 0)), pp.call(j, Vector2(sg * 10.7, 0)), pp.call(j, Vector2(sg * 10.7, -0.95)), pp.call(i, Vector2(sg * 10.7, -0.95)), Vector3(sg, 0, 0))
			b.quad(pp.call(i, Vector2(sg * 11.45, 0.6)), pp.call(j, Vector2(sg * 11.45, 0.6)), pp.call(j, Vector2(sg * 11.45, -0.95)), pp.call(i, Vector2(sg * 11.45, -0.95)), Vector3(-sg, 0, 0))
			b.set_col(Color("e8743b") if (n / 2) % 2 == 0 else Color("fff6e2"))
			b.quad(pp.call(i, Vector2(sg * 10.55, -1.0)), pp.call(j, Vector2(sg * 10.55, -1.0)), pp.call(j, Vector2(sg * 11.6, -1.0)), pp.call(i, Vector2(sg * 11.6, -1.0)), Vector3.UP)
			b.quad(pp.call(i, Vector2(sg * 10.55, -0.78)), pp.call(j, Vector2(sg * 10.55, -0.78)), pp.call(j, Vector2(sg * 10.55, -1.0)), pp.call(i, Vector2(sg * 10.55, -1.0)), Vector3(sg, 0, 0))
	# Strebepfeiler, Überläufe mit Wasserfällen, Laternen
	var s0 := T.SS[ids[0]]
	var s1 := T.SS[ids[-1]]
	var stellen: Array[float] = []
	for u: float in [0.12, 0.225, 0.775, 0.88]:
		stellen.append(lerpf(s0, s1, u))
	for k in 17:
		var i := T.idx_at(lerpf(s0 + 1.5, s1 - 1.5, k / 16.0))
		var n3 := Vector3(T.normal_at(i).x, 0, T.normal_at(i).y)
		var f3 := Vector3(_f(i).x, 0, _f(i).y)
		b.set_col(hell.lightened(0.15))
		for q in (tal.size() - 1 if k < 4 or k > 12 else 2):   # Mitte frei für den Schriftzug
			var a: Vector3 = pp.call(i, tal[q])
			var c: Vector3 = pp.call(i, tal[q + 1])
			var au := -n3 * 1.1 + Vector3(0, 0.3, 0)
			b.quad(a + au - f3 * 0.8, a + au + f3 * 0.8, c + au + f3 * 0.8, c + au - f3 * 0.8, (-n3 + Vector3(0, 0.4, 0)).normalized())
			for sg: float in [-1.0, 1.0]:
				b.quad(a + f3 * 0.8 * sg, a + au + f3 * 0.8 * sg, c + au + f3 * 0.8 * sg, c + f3 * 0.8 * sg, f3 * sg)
		if k % 2 == 0:
			for sg: float in [-1.0, 1.0]:
				var o: Vector3 = pp.call(i, Vector2(sg * 11.1, -1.0))
				b.set_col(Color("3f5a66"))
				b.lathe(o, [Vector2(0.24, 0), Vector2(0.1, 0.4), Vector2(0.08, 3.4), Vector2(0, 3.45)], 9)
				b.set_col(Color("ffe2a0"), StilMesh.NEON, 1.7)
				b.ball(o + Vector3(0, 3.7, 0), Vector3(0.32, 0.36, 0.32), 10, 7)
		elif k % 4 == 1:
			var o: Vector3 = pp.call(i, Vector2(-11.2, -1.0))
			b.set_col(Color("fff6e2"))
			b.tube(o, o + Vector3(0, 6.5, 0), 0.07, 0.05, 6)
			StilNatur._fahne(b, o + Vector3(0, 6.4, 0), 2.6, 1.5)
	for u in stellen:
		var i := T.idx_at(u)
		var n3 := Vector3(T.normal_at(i).x, 0, T.normal_at(i).y)
		var f3 := Vector3(_f(i).x, 0, _f(i).y)
		b.set_col(Color("2f4a5a"))
		var m: Vector3 = pp.call(i, Vector2(11.25, 1.7))
		b.box(m, Vector3(0.9, 2.2, 6.4), 0.05, true)
		b.set_col(hell.lightened(0.2))
		b.box(m + Vector3(-0.35, 1.3, 0), Vector3(1.1, 0.5, 7.4), 0.08, true)
		var pts: Array = []
		for q in fall:
			pts.append((pp.call(i, q) as Vector3) - n3 * 0.5)
		pts[-1].y = SEE_U - 0.2
		_band(pts, f3, [5.6, 5.8, 6.2, 6.8, 7.6, 8.4])
		for x: float in [-3.0, 0.0, 3.0]:
			_gischt((pts[-1] as Vector3) + f3 * x + Vector3(0, 0.5, 0), 9, 7.0, 2.6, 1.6)
	# Schriftzug auf der Talseite, der Neigung angepasst
	var im := T.idx_at((s0 + s1) * 0.5)
	var ne := Vector3(T.normal_at(im).x, 0, T.normal_at(im).y)
	var a0: Vector3 = pp.call(im, tal[3])
	var a1: Vector3 = pp.call(im, tal[4])
	var hochv := (a0 - a1).normalized()
	var quer := hochv.cross(ne).normalized()
	b.set_col(Color("e2521f"), StilMesh.NEON, 0.95)
	b.m = Transform3D(Basis(hochv.cross(quer.cross(hochv)), hochv, quer.cross(hochv)).orthonormalized(), a0.lerp(a1, 0.55) - ne * 0.35 + Vector3(0, 0.1, 0))
	var bz := b.m.basis.z
	if bz.dot(ne) < 0.0:
		b.m.basis = Basis(-b.m.basis.x, b.m.basis.y, -bz)
	StilHaus.schrift(b, "STAUSEE VELARIA", Vector3(0, 0, -0.1), 5.7)
	b.m = Transform3D.IDENTITY
	# Entnahmetürme im Oberen See
	for u: float in [0.3, 0.7]:
		var i := T.idx_at(lerpf(s0, s1, u))
		var o: Vector3 = pp.call(i, Vector2(-18.5, 0))
		b.set_col(hell)
		b.lathe(o + Vector3(0, -10, 0), [Vector2(2.6, 0), Vector2(2.5, 11.2), Vector2(3.1, 11.8), Vector2(3.1, 12.5), Vector2(0, 12.5)], 18)
		b.set_col(Color.WHITE.darkened(0.03))
		b.lathe(o + Vector3(0, 2.5, 0), [Vector2(2.2, 0), Vector2(2.2, 2.9)], 18)
		for q in 5:
			b.m = Transform3D(Basis(Vector3.UP, q * TAU / 5), o + Vector3(0, 2.5, 0))
			b.set_col(Color("ffd27a"), StilMesh.NEON, 1.1)
			b.poly(StilMesh.bogen(0, 0.6, 0.9, 1.1), -2.24, -1.0)
		b.m = Transform3D.IDENTITY
		b.set_col(Color("2f8a8a"))
		b.lathe(o + Vector3(0, 5.3, 0), [Vector2(2.9, 0), Vector2(1.6, 1.4), Vector2(0.3, 2.2), Vector2(0, 3.4)], 18)
		b.set_col(hell)
		b.box(o + Vector3(-3.6, 2.2, 0), Vector3(7.4, 0.35, 1.6), 0.05, true)
	var am := b.done()
	K.put("damm", am, Transform3D.IDENTITY, Color(0, 0, 0, 0.1))
	# Felsen an den Widerlagern
	for q: Array in [[DAMM[0], -1.0], [DAMM[1], 1.0]]:
		for k in 22:
			var l := rng.randf_range(11.5, 31.0)
			var i: int = ids[-1] if q[1] < 0.0 else ids[0]
			var p := T.P[i] - T.normal_at(i) * l + Vector2(0, q[1] * rng.randf_range(-1.0, 6.0))
			if D.road_clear(p) > 2.0:
				K.put("wf%d" % (k % 3), NaturWald.fels(k % 3), K.xf(p, maxf(h(p), T.H[i] - (l - 9.0) * 1.35) - 0.5, rng.randf() * TAU, rng.randf_range(2.0, 4.6)))
	# Regenbogen über dem Burgsee vor der Mauer
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c0 := Vector3(404, -6, 88)
	for k in 40:
		for v: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var t: float = (k + v[0]) / 40.0
			var rr: float = 38.0 + v[1] * 5.0
			st.set_uv(Vector2(t, v[1]))
			st.add_vertex(c0 + Vector3(sin(PI * t) * 3.0, sin(PI * t) * rr, -cos(PI * t) * rr))
	_netz(st.commit(), nassmat(3))


func _burginsel() -> void:
	K.put("burg", NaturWald.burg(), Transform3D(Basis(Vector3.UP, -0.5).scaled(Vector3.ONE * 1.15), Vector3(INSEL.x, 4.4, INSEL.y)), Color(1, 1, 1, 0.3))
	D.placed.append([INSEL, 15.0])
	for k in 46:
		var a := k * 2.4
		var r := rng.randf_range(15.0, 25.0)
		var p := INSEL + Vector2(cos(a), sin(a)) * r
		var y := h(p)
		if y > SEE_U + 1.0 and k % 3 != 0:
			if k % 2 == 0:
				K.put("tanne%d" % (k % 3), NaturWald.tanne(k % 3), K.xf(p, y, a, rng.randf_range(0.5, 0.8)))
			else:
				K.put("laub%d" % (k % 6), NaturWald.laub(k % 6), K.xf(p, y, a, rng.randf_range(0.6, 0.9)))
		else:
			K.put("wf%d" % (k % 3), NaturWald.fels(k % 3), K.xf(p, y - 0.3, a, rng.randf_range(1.4, 3.2)))
	# Burgbrücke und Boote
	for k in 26:
		var p := Vector2(rng.randf_range(210, 420), rng.randf_range(-60, 225))
		if h(p) > SEE_U - 2.0 or D.road_dist(p) < 17.0 or not D._free(p, 6.0, 0.0):
			continue
		var v := 0 if k % 3 == 0 else 2
		K.put("boot%d" % v, StilNatur.boot(v), K.xf(p, SEE_U, rng.randf() * TAU, 1.1), Color(rng.randf(), 0, 1, rng.randf()), Stil.leben_mat(5))
		D.placed.append([p, 6.0])
	for k in 9:
		var p := Vector2(rng.randf_range(475, 660), rng.randf_range(20, 190))
		if h(p) < SEE_O - 3.0 and D._free(p, 8.0, 0.0) and D.road_dist(p) > 26.0:
			K.put("boot0", StilNatur.boot(0), K.xf(p, SEE_O, rng.randf() * TAU, 1.25), Color(rng.randf(), 0, 1, rng.randf()), Stil.leben_mat(5))
			D.placed.append([p, 8.0])


# ---------- Forstdorf am Start ----------
func _haus(s: float, side: float, a: float, v: int, dreh := 0.0) -> bool:
	var i := T.idx_at(fposmod(s, T.L))
	var n := (T.normal_at(i) * side).rotated(dreh)
	var hs := NaturWald.haus(v)
	var c := _pt(s, side, a)
	var m: Vector2 = c + n * hs.d * 0.5
	if not D._fp_ok(m, Vector2(-n.y, n.x), n, hs.w + 1.5, hs.d) or not D._free(m, maxf(hs.w, hs.d) * 0.5, 0.0):
		return false
	var y := minf(h(c), h(c + n * hs.d))
	if maxf(h(c), h(c + n * hs.d)) - y > 6.0 or _nass(c) or _nass(c + n * hs.d):
		return false
	y = maxf(h(c), y + 0.2) + 0.1
	var x := K.xf_n(c, y, n)
	K.put(hs.key, hs.mesh, x, K.hausfarbe())
	D.placed.append([m, maxf(hs.w, hs.d) * 0.55])
	Solids.box(race, AABB(Vector3(-hs.w * 0.5, -1, 0), Vector3(hs.w, hs.h, hs.d)), x)
	_gischt(x * (hs.rauch as Vector3), 6, 9.0, 0.9, 0.1, Color("e9e6ee"), 0.8, 0.12)
	return true


func _dorf() -> void:
	K._tribuene(34.0, 1.0, 25.0, 5)
	K._tribuene(66.0, 1.0, 25.0, 5)
	K._tribuene(T.L - 24.0, 1.0, 25.0, 5)
	var s := T.L - 170.0
	var k := 0
	while s < T.L + 175.0:
		for side: float in [-1.0, 1.0]:
			for a: float in [2.4, 17.0, 32.0]:
				if rng.randf() < 0.9:
					_haus(s + rng.randf_range(-2, 2) + a * 0.3, side, a + rng.randf_range(0, 2.0), (k * 2 + int(a)) % NaturWald.HAUS_N, rng.randf_range(-0.12, 0.12))
				k += 1
		s += 15.5
	K._ketten(T.L - 110.0, T.L + 130.0, 24.0, 8.4, true)
	_waldlaternen(T.L - 150.0, T.L + 150.0)
	# Leute am Zaun
	s = T.L - 150.0
	while s < T.L + 150.0:
		s += rng.randf_range(1.0, 3.4)
		for side: float in [-1.0, 1.0]:
			var p := _pt(s, side, rng.randf_range(1.1, 2.2))
			if rng.randf() < 0.6 and D.road_clear(p) > 0.35 and D._free(p, 0.3, 0.0):
				var i := T.idx_at(fposmod(s, T.L))
				K._fans(p, h(p), T.normal_at(i) * side)


func _waldlaternen(s0: float, s1: float) -> void:
	var s := s0
	var k := 0
	while s < s1:
		var side := -1.0 if k % 2 == 0 else 1.0
		var p := _pt(s, side, 1.0)
		var i := T.idx_at(fposmod(s, T.L))
		k += 1
		s += 22.0
		if Scenery.pit_zone(T, i, side) or D.road_clear(p) < 0.2:
			continue
		var kn := Knock.new()
		kn.transform = K.xf_n(p, T.H[i], T.normal_at(i) * side)
		kn.add_to_group("dressing")
		var mi := MeshInstance3D.new()
		mi.mesh = _laterne()
		kn.add_child(mi)
		if Stil.nacht and D.lights < Dressing.MAX_LIGHTS:
			var l := OmniLight3D.new()
			l.light_color = Color("ffc07a")
			l.light_energy = 3.0
			l.omni_range = 22.0
			l.position = Vector3(0, 4.6, -1.6)
			kn.add_child(l)
			D.lights += 1
		race.add_child(kn)
		Solids.post(race, Vector3(p.x, T.H[i], p.y), 0.3, 5.0, true, kn)


func _laterne() -> ArrayMesh:
	return NaturWald._hol("laterne", func(b: StilMesh) -> void:
		b.set_col(NaturWald.RINDE)
		NaturWald._strang(b, [Vector3(0, -0.4, 0), Vector3(0, 2.0, 0), Vector3(0.05, 5.0, 0)], [0.22, 0.16, 0.13], 9, 0.06)
		b.tube(Vector3(0, 4.7, 0.2), Vector3(0, 5.1, -1.5), 0.09, 0.07, 7)
		b.tube(Vector3(0, 3.9, 0), Vector3(0, 4.8, -0.8), 0.07, 0.06, 6)
		b.set_col(Color("4a3226"))
		b.tube(Vector3(0, 5.0, -1.3), Vector3(0, 4.6, -1.3), 0.03, 0.03, 4)
		b.lathe(Vector3(0, 4.45, -1.3), [Vector2(0.36, 0), Vector2(0.1, 0.3), Vector2(0, 0.32)], 9)
		b.lathe(Vector3(0, 3.75, -1.3), [Vector2(0.0, 0), Vector2(0.24, 0.0), Vector2(0.24, 0.08)], 9)
		b.set_col(Color("ffd27a"), StilMesh.NEON, 2.0)
		b.lathe(Vector3(0, 3.83, -1.3), [Vector2(0.2, 0), Vector2(0.27, 0.3), Vector2(0.25, 0.62)], 9)
	)


# ---------- Zauberwald (141-661) ----------
func _quer(key: String, m: Mesh, s: float) -> void:
	var i := T.idx_at(s)
	K.put(key, m, K.xf_n(T.P[i], T.H[i], _f(i)))


func _riese(s: float, side: float, a: float, v: int) -> bool:
	var p := _pt(s, side, a)
	if D.road_clear(p) < 3.0 or not D._free(p, 4.0, 0.0) or _nass(p):
		return false
	var i := T.idx_at(s)
	var y := h(p) - 0.3
	K.put("riese%d" % v, NaturWald.riese(v), K.xf_n(p, y, T.normal_at(i) * side, Vector3.ONE * rng.randf_range(0.9, 1.15)))
	Solids.post(race, Vector3(p.x, y, p.y), 3.0, 20.0)
	D.placed.append([p, 4.5])
	return true


func _schauplaetze() -> void:
	for s: float in [214.0, 428.0, 592.0]:
		_quer("wtor", NaturWald.wurzeltor(), s)
		var i := T.idx_at(s)
		for sg: float in [-1.0, 1.0]:
			var p := T.P[i] + T.normal_at(i) * sg * 15.6
			D.placed.append([p, 5.0])
			Solids.post(race, Vector3(p.x, T.H[i], p.y), 2.6, 12.0)
	var k := 0
	for s in range(156, 655, 19):
		k += 1
		for side: float in [-1.0, 1.0]:
			if rng.randf() < 0.72:
				_riese(s + rng.randf_range(-5, 5), side, rng.randf_range(4.5, 11.0), 1 if (k + int(side)) % 4 == 0 else 0)
	# Sägewerk/Holzfällerlager an der Abkürzung
	for b: Track in T.branches:
		if b.is_pit:
			continue
		var s := 12.0
		var q := 0
		while s < b.L - 12.0:
			var i := b.idx_at(s)
			q += 1
			for side: float in [-1.0, 1.0]:
				var n := b.normal_at(i) * side
				var p := b.P[i] + n * (maxf(K.wand(b, i, side), b.hw) + 3.4)
				var v := [2, 1, 0, 2, 3, 1][(q + (3 if side > 0.0 else 0)) % 6] as int
				if _platz(p, 2.4 if v in [0, 2] else 1.4) and not _nass(p):
					K.put("holz%d" % v, NaturWald.holz(v), K.xf(p, h(p), -b.TA[i] + (PI * 0.5 if v == 2 else 0.2)))
					D.placed.append([p, 3.4 if v in [0, 2] else 1.8])
					Solids.post(race, Vector3(p.x, h(p), p.y), 1.2, 3.0)
			s += 11.0
	# Riesenpilze, Wegweiser, Stämme, Hochsitze
	for q in 60:
		var s := rng.randf_range(150, 655)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var p := _pt(s, side, rng.randf_range(2.6, 8.0))
		if _nass(p) or not _platz(p, 1.6):
			continue
		var i := T.idx_at(s)
		var v := q % 8
		if v < 4:
			K.put("pilz1", NaturWald.pilz(1), K.xf(p, h(p) - 0.1, rng.randf() * TAU, rng.randf_range(0.55, 1.15)))
		elif v < 6:
			K.put("holz0", NaturWald.holz(0), K.xf(p, h(p), -T.TA[i] + rng.randf_range(-0.4, 0.4)))
		elif v == 6:
			K.put("holz4", NaturWald.holz(4), K.xf_n(p, h(p), T.normal_at(i) * side))
		else:
			K.put("holz3", NaturWald.holz(3), K.xf(p, h(p), rng.randf() * TAU))
		D.placed.append([p, 2.8])
	# Lichtstrahlen in Sonnenrichtung
	if not Stil.nacht and race.weather in ["tag", "klar"]:
		var az := Basis.from_euler(Vector3(deg_to_rad(-46.0), deg_to_rad(-42.0), 0)).z
		for q in 74:
			var s := rng.randf_range(150, 655) if q < 46 else rng.randf_range(1600, 1890)
			var i := T.idx_at(s)
			var p := T.P[i] + T.normal_at(i) * rng.randf_range(-17.0, 17.0)
			var br := rng.randf_range(1.6, 4.4)
			var bs := Basis(Vector3(br, 0, 0), az * 27.0, Vector3(0, 0, br))
			K.put("strahl", NaturWald.strahl(), Transform3D(bs, Vector3(p.x, T.H[i] - 1.0, p.y)), Color(rng.randf(), 0, 0, 0), nassmat(2, Color("ffe9a8")), false, 150.0)


# ---------- Felshang (661-947, 1211-1382) ----------
func _felshang() -> void:
	var s := 655.0
	while s < 1384.0:
		s += rng.randf_range(1.9, 3.2)
		if s > 1040.0 and s < 1215.0:
			continue
		var i := T.idx_at(s)
		for side: float in [-1.0, 1.0]:
			if T.P[i].x > 430.0 and T.P[i].y > DAMM[0] - 1.0 and T.P[i].y < DAMM[1] + 1.0:
				continue
			if K.bnd(i, side) != "fels":
				continue
			var p := _pt(s, side, rng.randf_range(0.9, 1.7))
			var tief := s > 1318.0 and s < 1352.0 and side > 0.0   # Blick auf Wasserfall und Bären
			if D.road_clear(p) > 0.1:
				K.put("wf%d" % (rng.randi() % 3), NaturWald.fels(rng.randi() % 3), K.xf(p, T.H[i] - 0.15, rng.randf() * TAU, rng.randf_range(0.75, 1.35) * (0.55 if tief else 1.0)))
			if tief:
				continue
			var berg := h(_pt(s, side, 12.0)) > T.H[i] + 3.0
			if rng.randf() < 0.5:
				var p2 := _pt(s, side, rng.randf_range(3.0, 9.0))
				if D.road_clear(p2) > 1.8 and D._free(p2, 1.0, 0.0):
					K.put("wf%d" % (3 if berg and rng.randf() < 0.35 else rng.randi() % 3), NaturWald.fels(3 if rng.randf() < 0.0 else rng.randi() % 3), K.xf(p2, h(p2) - 0.4, rng.randf() * TAU, rng.randf_range(1.3, 3.0)))
			if rng.randf() < 0.06:
				var p3 := _pt(s, side, rng.randf_range(2.6, 6.0))
				if D.road_clear(p3) > 1.5 and D._free(p3, 1.2, 0.0):
					K.put("nadel", NaturWald.fels(3), K.xf(p3, h(p3) - 0.6, rng.randf() * TAU, rng.randf_range(1.2, 2.2)))
					D.placed.append([p3, 1.6])


# ---------- Tunnel: Portal und Kristalle ----------
func _tunnel() -> void:
	var i0 := -1
	var i1 := -1
	for i in T.N:
		if T.TUNNEL[i]:
			if i0 < 0:
				i0 = i
			i1 = i
	if i0 < 0:
		return
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("d8c4c8")
	fm.albedo_texture = Visuals._noise_tex("waldfels", 0.03, 3, false, 0.0, Visuals._ramp(Color(0.42, 0.38, 0.5), Color(1.15, 1.08, 1.0)))
	fm.normal_enabled = true
	fm.normal_texture = Visuals._noise_tex("waldfels_n", 0.03, 3, true, 18.0)
	fm.normal_scale = 1.4
	fm.uv1_triplanar = true
	fm.uv1_world_triplanar = true
	fm.uv1_scale = Vector3(0.028, 0.028, 0.028)
	fm.emission_enabled = true
	fm.emission = Color("5a4658")
	fm.emission_energy_multiplier = 0.45
	fm.roughness = 0.9
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.vertex_color_use_as_albedo = true
	for c in race.get_children():
		if c is MeshInstance3D and c.is_in_group("tunnel") and c.material_override != S._rf_mat:
			c.material_override = fm
	var m := NaturWald.ufer(2)
	var i := i0 + 3
	while i < i1 - 2:
		for side: float in [-1.0, 1.0]:
			if i % 2 == 0:
				var pf := T.P[i] + T.normal_at(i) * side * (Scenery.TUN_W + 0.2)
				if D.road_clear(pf) > 1.2:
					K.put("wf%d" % (i % 3), NaturWald.fels(i % 3), K.xf(pf, T.H[i] - 0.2, rng.randf() * TAU, rng.randf_range(0.7, 1.5)))
			if rng.randf() < 0.6:
				# am Gewölbe: Fußpunkt an der Wand, Spitze zur Mitte
				var y := rng.randf_range(0.0, 1.4) if rng.randf() < 0.55 else rng.randf_range(2.5, 6.8)
				var x := Scenery.TUN_W * (1.0 if y < 4.5 else sqrt(maxf(0.05, 1.0 - pow((y - 4.5) / 4.0, 2.0)))) - 0.2
				var p := T.P[i] + T.normal_at(i) * side * x
				var inn := Vector3(-T.normal_at(i).x * side, 0.0, -T.normal_at(i).y * side)
				var auf := (inn * smoothstep(0.0, 3.0, y) + Vector3(0, 1.0 - y / 5.0, 0)).normalized()
				var zz := Vector3(_f(i).x, 0, _f(i).y)
				var g := rng.randf_range(0.7, 1.35)
				if y < 2.5 and D.road_clear(p) < g * 1.1:
					g = 0.5
				K.put("krist", m, Transform3D(Basis(auf.cross(zz).normalized() * g, auf * g, zz * g), Vector3(p.x, T.H[i] + y, p.y)), Color(0, 0, 0, 0), null, false)
		if (i - i0) % 8 == 4:
			K.put("stuetze", _stuetze(), K.xf_n(T.P[i], T.H[i], _f(i)), Color(0, 0, 0, 0), null, false)
			var w := OmniLight3D.new()
			w.light_color = Color("ffb566")
			w.light_energy = 7.0
			w.omni_range = 20.0
			w.position = Vector3(T.P[i].x, T.H[i] + 5.6, T.P[i].y)
			w.add_to_group("dressing")
			race.add_child(w)
		if (i - i0) % 8 == 0:
			var l := OmniLight3D.new()
			l.light_color = [Color("6fe8ff"), Color("b58aff"), Color("8affd0")][(i / 8) % 3]
			l.light_energy = 5.0
			l.omni_range = 20.0
			l.position = Vector3(T.P[i].x, T.H[i] + 4.5, T.P[i].y)
			l.add_to_group("dressing")
			race.add_child(l)
		i += 1
	# Portale aus großen Steinen
	for e: Array in [[i0, -1.0], [i1, 1.0]]:
		var b := StilMesh.new()
		var r := RandomNumberGenerator.new()
		r.seed = 5
		for k in 15:
			var a := PI * k / 14.0
			b.set_col(Color("c9c4c6").lerp(Color("9a97a8"), r.randf()))
			b.m = Transform3D(Basis(Vector3(0, 0, 1), a - PI * 0.5), Vector3(cos(a) * 13.2, 2.2 + sin(a) * 8.6, 0))
			b.box(Vector3.ZERO, Vector3(3.0, 2.5, 2.6), 0.3, true)
		b.m = Transform3D.IDENTITY
		for sx: float in [-1.0, 1.0]:
			for k in 2:
				b.box(Vector3(sx * 13.2, 0.2 + k * 1.5 - 0.6, 0), Vector3(2.7, 1.5, 2.7), 0.25)
			b.set_col(Color("ffd27a"), StilMesh.NEON, 2.0)
			b.ball(Vector3(sx * 11.3, 5.0, -1.4), Vector3(0.4, 0.5, 0.4), 10, 7)
			b.set_col(Color("c9c4c6"))
		b.set_col(Color("5fa83e"), StilMesh.LAUB)
		for k in 18:
			var a := lerpf(0.3, PI - 0.3, k / 17.0)
			b.ball(Vector3(cos(a) * 14.2, 3.0 + sin(a) * 9.0, -0.6), Vector3(1.5, 0.8, 1.1) * r.randf_range(0.6, 1.1), 9, 6)
		var ii: int = e[0]
		var au := _f(ii) * float(e[1])
		K.put("portal", b.done(), K.xf_n(T.P[ii] + au * 0.9, T.H[ii], -au))


## Stollenrahmen aus Baumstämmen mit Grubenlampen (Fahrtrichtung z)
func _stuetze() -> ArrayMesh:
	return NaturWald._hol("stuetze", func(b: StilMesh) -> void:
		for sx: float in [-1.0, 1.0]:
			b.set_col(NaturWald.RINDE.lightened(0.12))
			NaturWald._strang(b, [Vector3(sx * 11.35, -0.4, 0), Vector3(sx * 11.3, 2.5, 0), Vector3(sx * 11.2, 5.0, 0)], [0.45, 0.38, 0.36], 10, 0.07)
			NaturWald._strang(b, [Vector3(sx * 11.3, 4.6, 0), Vector3(sx * 8.6, 6.4, 0), Vector3(sx * 5.4, 7.7, 0)], [0.32, 0.34, 0.3], 9, 0.07)
			b.set_col(Color("e8d2a0"))
			b.lathe(Vector3(sx * 11.25, 4.4, 0), [Vector2(0.4, 0), Vector2(0.48, 0.05), Vector2(0.48, 0.5), Vector2(0.4, 0.55)], 12)
			b.set_col(Color("4a3226"))
			b.tube(Vector3(sx * 6.4, 7.2, 0), Vector3(sx * 6.4, 6.2, 0), 0.04, 0.04, 5)
			b.lathe(Vector3(sx * 6.4, 6.05, 0), [Vector2(0.42, 0), Vector2(0.1, 0.3), Vector2(0, 0.32)], 9)
			b.set_col(Color("ffd27a"), StilMesh.NEON, 2.0)
			b.ball(Vector3(sx * 6.4, 5.75, 0), Vector3(0.28, 0.36, 0.28), 10, 7)
		b.set_col(NaturWald.RINDE.lightened(0.18))
		NaturWald._strang(b, [Vector3(-7.6, 7.35, 0), Vector3(0, 7.75, 0), Vector3(7.6, 7.35, 0)], [0.42, 0.38, 0.42], 11, 0.06)
	)


# ---------- Natürlicher Wasserfall mit Bären (rechts, m 1335) ----------
func _wasserfall() -> void:
	var s := 1335.0
	var i := T.idx_at(s)
	var n := T.normal_at(i)
	var f := _f(i)
	var pts: Array = []
	var br: Array = []
	var a := 13.5
	var y := T.H[i] - 0.1
	pts.append(Vector3(0, y, 0))
	while a < 78.0:
		var p := T.P[i] + n * a
		var hh := maxf(h(p), h(p + f * 3.0)) + 0.5
		# Stufen: Wasser fällt in Absätzen
		var st := maxf(y, floorf(hh / 5.0) * 5.0 + smoothstep(0.55, 1.0, fposmod(hh, 5.0) / 5.0) * 5.0 + 0.5)
		pts.append(Vector3(p.x, maxf(st, hh), p.y))
		y = maxf(st, hh)
		br.append(lerpf(13.0, 7.0, (a - 13.5) / 64.0))
		a += 1.5
	var p0 := T.P[i] + n * 13.5
	pts[0] = Vector3(p0.x, T.H[i] - 0.1, p0.y)
	br.append(7.0)
	pts.reverse()
	br.reverse()
	_band(pts, Vector3(f.x, 0, f.y), br)
	for k in pts.size():
		var q: Vector3 = pts[k]
		var p := Vector2(q.x, q.z)
		D.placed.append([p, 9.5])
		for sg: float in [-1.0, 1.0]:
			var g := rng.randf_range(1.3, 2.8) if k < pts.size() - 6 else rng.randf_range(0.6, 0.9)
			var pf := p + f * sg * (float(br[k]) * 0.5 + g * 0.55)
			if D.road_clear(pf) > g * 0.7:
				K.put("wf%d" % (k % 3), NaturWald.fels(k % 3), K.xf(pf, minf(q.y, h(pf)) + 0.1, rng.randf() * TAU, g))
		if k % 7 == 3:
			_gischt(q + Vector3(0, 0.6, 0), 7, 3.5, 1.7, 2.2)
	_gischt(Vector3(p0.x, T.H[i] + 0.4, p0.y) + Vector3(n.x, 0, n.y) * 2.0, 16, 4.5, 2.0, 3.0)
	# Bärenfamilie
	var bm := leb(1, {"kopf": Vector3(0.75, 1.2, 0), "huefte": 0.95, "nicken": 0.75})
	for q: Array in [[-10.0, 4.6, 1.3, 0.6], [-13.5, 4.2, 0.75, 0.2], [11.0, 4.6, 1.2, 2.6]]:
		var p: Vector2 = T.P[i] + f * q[0] + n * (11.5 + float(q[1]))
		tier("baer", NaturWald.baer(), p, h(p) + 0.05, q[3], q[2], Color(rng.randf(), 0, 1.0, 0), bm)
		D.placed.append([p, 2.5])


# ---------- Ufer und Camping (1382-1594) ----------
func _camping() -> void:
	# Steg und Bootshaus am Ufer (links)
	for q: Array in [[1396.0, 3], [1436.0, 3]]:
		var i := T.idx_at(q[0])
		var n := -T.normal_at(i)
		var p := T.P[i] + n * 12.0
		var l := 12.0
		while l < 30.0 and h(T.P[i] + n * l) > SEE_U + 0.6:
			l += 1.0
		p = T.P[i] + n * (l - 1.0)
		K.put("camp3", NaturWald.camp(3), K.xf_n(p, SEE_U + 0.9, n))
		for k in 5:
			D.placed.append([p + n * k * 4.0, 3.0])
		for k in 3:
			var pb := p + n * (7.0 + k * 4.0) + _f(i) * (3.6 if k % 2 == 0 else -3.6)
			if h(pb) < SEE_U - 0.6:
				K.put("boot2", StilNatur.boot(2), K.xf(pb, SEE_U, -atan2(n.y, n.x) + 0.1), Color(rng.randf(), 0, 1, rng.randf()), Stil.leben_mat(5))
	var gebaut := 0
	for s in range(1462, 1590, 9):
		for side: float in [-1.0, 1.0]:
			for a: float in [3.6, 11.0, 18.5]:
				var p := _pt(s + rng.randf_range(-2, 2), side, a + rng.randf_range(-0.6, 1.2))
				if _nass(p) or not _platz(p, 2.5) or _steil(p) > 3.0:
					continue
				var i := T.idx_at(s)
				var n := T.normal_at(i) * side
				gebaut += 1
				var v := gebaut % 6
				if v == 2:
					K.put("camp1", NaturWald.camp(1), K.xf(p, h(p), rng.randf()))
					_gischt(Vector3(p.x, h(p) + 1.4, p.y), 5, 7.0, 0.7, 0.1, Color("e9e6ee"), 0.6, 0.14)
					for k in 5:
						var e := k * 1.25 + 0.3
						K._fans(p + Vector2(cos(e), sin(e)) * 3.2, h(p), Vector2(cos(e), sin(e)))
				elif v == 5:
					K.put("camp2", NaturWald.camp(2), K.xf(p, h(p), rng.randf() * TAU), K.akz())
				else:
					K.put("camp0", NaturWald.camp(0), K.xf_n(p, h(p), n.rotated(rng.randf_range(-0.5, 0.5))), K.akz())
				D.placed.append([p, 3.2])
	K._ketten(1462.0, 1592.0, 26.0, 8.0, true)
	for s in range(1458, 1594, 3):
		for side: float in [-1.0, 1.0]:
			var p := _pt(s, side, rng.randf_range(1.0, 1.9))
			if rng.randf() < 0.5 and D.road_clear(p) > 0.3 and D._free(p, 0.3, 0.0):
				K._fans(p, h(p), T.normal_at(T.idx_at(s)) * side)
	# Seerosen, Schilf rund um beide Seen
	for t in 5200:
		var ob := t % 4 == 0
		var p := Vector2(rng.randf_range(150, 440), rng.randf_range(-115, 270)) if not ob else Vector2(rng.randf_range(452, 740), rng.randf_range(-50, 260))
		var tiefe := (SEE_O if ob else SEE_U) - h(p)
		if tiefe < -0.35 or tiefe > 2.6 or D.road_clear(p) < 1.5 or not D._free(p, 1.0, 0.0):
			continue
		if ob and p.x < 452.0:
			continue
		if tiefe < 0.9:
			if rng.randf() < 0.55:
				K.put("ufer1", NaturWald.ufer(1), K.xf(p, (SEE_O if ob else SEE_U) + 0.1, rng.randf() * TAU, rng.randf_range(0.8, 1.25)), Color(0, 0, 0, 0), null, false, 220.0)
		elif rng.randf() < 0.3:
			K.put("ufer0", NaturWald.ufer(0), K.xf(p, (SEE_O if ob else SEE_U) + 0.02, rng.randf() * TAU, rng.randf_range(0.9, 1.5)), Color(0, 0, 0, 0), null, false, 220.0)


# ---------- Herbstwald (1594-1895) ----------
func _herbst() -> void:
	var paare := 0
	for s: float in [1628.0, 1668.0, 1748.0, 1800.0, 1862.0]:
		var ps: Array[Vector2] = []
		for side: float in [-1.0, 1.0]:
			for a: float in [4.8, 6.0, 7.5]:
				var p := _pt(s, side, a)
				if _platz(p, 3.6) and not _nass(p):
					ps.append(p)
					break
		if ps.size() < 2:
			continue
		var i := T.idx_at(s)
		var ho := maxf(T.H[i], maxf(h(ps[0]), h(ps[1])) - 0.5)
		for p in ps:
			K.put("bhaus", NaturWald.baumhaus(), K.xf_n(p, ho, (p - T.P[i]).normalized()), K.akz())
			Solids.post(race, Vector3(p.x, h(p), p.y), 1.2, 9.0)
			D.placed.append([p, 4.0])
		var l := snappedf(ps[0].distance_to(ps[1]) - 6.6, 0.5)
		var q := (ps[1] - ps[0]).normalized()
		var mi := (ps[0] + ps[1]) * 0.5
		K.put("hbr%.1f" % l, NaturWald.haengebruecke(l), K.xf(mi, ho + 7.95, -atan2(q.y, q.x)))
		paare += 1
	print("WALD Baumhauspaare ", paare)
	for s in range(1600, 1895, 27):
		_riese(s, -1.0 if (s / 27) % 2 == 0 else 1.0, rng.randf_range(5.0, 10.0), (s / 27) % 2)


## nächste Stelle mit genug Abstand zu jeder Fahrbahn und zum Wasser
func _mastplatz(m: Vector2) -> Vector2:
	for k in 900:
		var p := m + Vector2.from_angle(k * 2.4) * sqrt(k) * 2.2
		if D.road_clear(p) > 7.0 and not _nass(p) and D._free(p, 4.0, 0.0):
			return p
	return m


# ---------- Seilbahn vom Dorf über den Burgsee auf den Berg ----------
func _seilbahn() -> void:
	var a := _mastplatz(Vector2(176, 78))
	var b := _mastplatz(Vector2(520, 255))
	# Talstation innen im Wald, Bergstation oberhalb des Oberen Sees
	var ya := h(a) + 15.0
	var yb := h(b) + 14.0
	var d := b - a
	var l := d.length()
	var yaw := -atan2(d.y, d.x)
	var st := (yb - ya) / l
	var seil := StilMesh.new()
	seil.set_col(Color("3a3a4a"))
	var n := Vector2(-d.y, d.x) / l
	for sg: float in [-1.0, 1.0]:
		var o := n * sg * 2.4
		seil.tube(Vector3(a.x + o.x, ya, a.y + o.y), Vector3(b.x + o.x, yb, b.y + o.y), 0.09, 0.09, 5, false)
		for k in 4:
			var c := (a + b) * 0.5 + o
			K.put("gondel", NaturWald.gondel(), Transform3D(Basis(Vector3.UP, yaw + (0.0 if sg > 0.0 else PI)), Vector3(c.x, (ya + yb) * 0.5, c.y)), Color(k / 4.0, l * 0.5, 1.0, rng.randf()), leb(10, {"steigung": st * sg}))
	K.put("seil", seil.done(), Transform3D.IDENTITY)
	for u: float in [0.0, 1.0]:
		var p := a.lerp(b, u)
		K.put("mast", NaturWald.mast(), Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, lerpf(ya, yb, u) - 0.4, p.y)))
		D.placed.append([p, 3.0])


# ---------- Tiere ----------
func _tiere() -> void:
	var steht := [leb(1, {"kopf": Vector3(0.72, 1.45, 0), "huefte": 1.2, "nicken": 1.5}), leb(1, {"kopf": Vector3(0.4, 0.66, 0), "huefte": 0.53, "nicken": 0.6})]
	var renn := leb(2, {"kopf": Vector3(0.4, 0.66, 0), "huefte": 0.53})
	var hirsche := 0
	# Rudel auf den Lichtungen direkt hinter der Hecke
	for q in 420:
		if hirsche > 21:
			break
		var s := rng.randf_range(150, 930) if q % 3 != 0 else rng.randf_range(1220, 1890)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var p := _pt(s, side, rng.randf_range(2.6, 8.5))
		if not _platz(p, 2.4) or _nass(p) or _steil(p) > 4.0:
			continue
		hirsche += 1
		var i := T.idx_at(s)
		for k in 1 + rng.randi() % 3:
			var pk := p + _f(i) * k * 2.7 + T.normal_at(i) * side * rng.randf_range(-0.6, 1.4)
			if D.road_clear(pk) < 1.6 or _nass(pk):
				continue
			var v := k if k > 0 else 0
			tier("hirsch%d" % v, NaturWald.hirsch(v), pk, h(pk), rng.randf() * TAU, [1.12, 1.0, 0.62][v], Color(rng.randf(), 0, rng.randf_range(0.7, 1.2), 0), steht[0], 240.0)
			D.placed.append([pk, 1.7])
	# Hirsche springen über die Straße (weit über den Karts)
	var sp := leb(3, {"kopf": Vector3(0.72, 1.45, 0), "huefte": 1.2})
	for q: Array in [[700.0, 0.0], [1262.0, 0.45], [545.0, 0.7]]:
		var i := T.idx_at(q[0])
		var n := T.normal_at(i)
		var y := T.H[i] + 4.0
		for k in 3:
			var p := T.P[i] + _f(i) * (k * 3.2)
			K.put("spr%d" % (k % 2), NaturWald.hirsch(k % 2), Transform3D(Basis(Vector3.UP, -atan2(n.y, n.x)).scaled(Vector3.ONE * 1.15), Vector3(p.x, y, p.y)), Color(float(q[1]) + k * 0.05, 14.5, 1.0, 0), sp, true, 260.0)
	# Füchse: sitzen am Weg oder rennen im Kreis
	var fu := 0
	for q in 300:
		if fu > 24:
			break
		var s := rng.randf_range(1600, 1890) if q % 2 == 0 else rng.randf_range(150, 650)
		var p := _pt(s, -1.0 if q % 4 < 2 else 1.0, rng.randf_range(2.0, 6.5))
		if not _platz(p, 2.0) or _nass(p):
			continue
		fu += 1
		if fu % 3 == 0 and _steil(p) < 1.2 and D.road_clear(p) > 4.2:
			tier("fuchsr", NaturWald.fuchs(), p, h(p) + 0.1, 0.0, 1.35, Color(rng.randf(), 2.6, 1.0, 0), renn)
			tier("fuchsr", NaturWald.fuchs(), p, h(p) + 0.1, 0.0, 1.1, Color(rng.randf(), 2.6, 1.0, 0), renn)
		else:
			tier("fuchs", NaturWald.fuchs(), p, h(p), rng.randf() * TAU, 1.4, Color(rng.randf(), 0, 1.4, 0), steht[1])
		D.placed.append([p, 2.0])
	# Hasen und Eichhörnchen
	for q in 130:
		var s := rng.randf() * T.L
		var p := _pt(s, -1.0 if q % 2 == 0 else 1.0, rng.randf_range(1.6, 6.0))
		if _nass(p) or D.road_clear(p) < 1.5 or not D._free(p, 0.7, 0.0) or T.TUNNEL[T.idx_at(s)]:
			continue
		if _steil(p) < 1.4:
			tier("klein%d" % (q % 2), NaturWald.klein(q % 2), p, h(p) + 0.05, 0.0, 1.35, Color(rng.randf(), rng.randf_range(0.3, 1.0), rng.randf_range(0.8, 1.3), 0), leb(11, {"kopf": Vector3(0.12, 0.35, 0)}), 110.0)
	# Eulen: auf Pfosten am Weg und im Flug
	for q in 46:
		var s := rng.randf_range(150, 655) if q % 3 != 0 else rng.randf_range(1600, 1890)
		var side := -1.0 if q % 2 == 0 else 1.0
		var p := _pt(s, side, 2.0)
		if D.road_clear(p) < 0.9 or not D._free(p, 0.7, 0.0) or _nass(p):
			continue
		var i := T.idx_at(s)
		if not _m.has("ast"):
			var b := StilMesh.new()
			b.set_col(NaturWald.RINDE)
			NaturWald._strang(b, [Vector3(0, -1, 0), Vector3(0.05, 1.4, 0), Vector3(-0.1, 3.1, 0.1)], [0.42, 0.25, 0.17], 10, 0.09)
			b.tube(Vector3(0, 2.2, 0), Vector3(0.9, 3.0, 0.2), 0.12, 0.05, 6)
			b.tube(Vector3(-0.05, 2.7, 0), Vector3(-0.7, 3.4, -0.3), 0.09, 0.03, 6)
			NaturWald._moos(b, 0, 0, 0.4)
			_m["ast"] = b.done()
		K.put("ast", _m["ast"], K.xf(p, h(p), -T.TA[i]))
		D.placed.append([p, 1.0])
		var n := -T.normal_at(i) * side
		tier("eule0", NaturWald.eule(0), p + Vector2(-0.1, 0.1), h(p) + 3.08, -atan2(n.y, n.x), 1.25, Color(rng.randf(), 0, rng.randf_range(0.7, 1.3), 0), leb(4), 170.0)
	for q in 16:
		var i := T.idx_at(rng.randf_range(150, 660) if q % 2 == 0 else rng.randf_range(1595, 1895))
		var p := T.P[i] + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6))
		tier("eule1", NaturWald.eule(1), p, T.H[i] + rng.randf_range(6.5, 10.0), 0.0, 1.4, Color(rng.randf(), rng.randf_range(6.0, 14.0), rng.randf_range(0.35, 0.6), 0), leb(5))
	# Greifvögel über den Seen
	for q in 9:
		var c := Vector2(rng.randf_range(240, 640), rng.randf_range(-20, 200))
		tier("adler", NaturWald.eule(1), c, rng.randf_range(34, 60), 0.0, 2.2, Color(rng.randf(), rng.randf_range(18, 34), 0.25, 0), leb(5), 0.0)
	# Enten mit Küken, Schwäne, Reiher
	var nv := 0
	for q in 900:
		if nv > 52:
			break
		var ob := q % 4 == 0
		var p := Vector2(rng.randf_range(160, 430), rng.randf_range(-110, 250)) if not ob else Vector2(rng.randf_range(456, 640), rng.randf_range(0, 200))
		var se := SEE_O if ob else SEE_U
		var ti := se - h(p)
		if D.road_dist(p) > 70.0 or D.road_clear(p) < 5.0 or not D._free(p, 3.0, 0.0):
			continue
		if ti > 0.15 and ti < 0.6 and q % 3 == 0:
			tier("vogel2", NaturWald.vogel(2), p, se + 0.1, rng.randf() * TAU, 1.35, Color(rng.randf(), 0, 0.8, 0), leb(1, {"kopf": Vector3(0.2, 1.3, 0), "nicken": 1.2}))
			nv += 1
		elif ti > 1.3:
			nv += 1
			var v := 1 if nv % 3 == 0 else 0
			var ph := rng.randf()
			var ra := rng.randf_range(2.5, 6.0)
			for k in (2 if v == 1 else 5):
				tier("vogel%d" % v, NaturWald.vogel(v), p, se + 0.02, 0.0, 1.35 if k == 0 or v == 1 else 0.7, Color(fposmod(ph - k * (1.3 if v == 0 else 2.6) / (ra * TAU), 1.0), ra, 1.0, 0), leb(6))
	# springende Fische (Delfinbogen in klein)
	for q in 22:
		var p := Vector2(rng.randf_range(200, 420), rng.randf_range(-60, 220))
		if h(p) < SEE_U - 3.0 and D.road_dist(p) > 20.0 and p.distance_to(INSEL) > 34.0:
			K.put("sprfisch", StilNatur.fisch(1), K.xf(p, SEE_U - 0.3, rng.randf() * TAU, 1.1), Color(rng.randf(), 5.0, 2.2, rng.randf()), Stil.leben_mat(4), false, 170.0)


# ---------- Wald ----------
func _baum(p: Vector2, g: float, art: int, fest: bool, fern: bool) -> void:
	var y := h(p) - 0.15
	var v := 0
	var m: Mesh
	var key := ""
	if art == 0:
		v = [0, 1, 2, 3, 1, 0][rng.randi() % 6]
		key = "tanne%d" % v
		m = NaturWald.tanne(v)
	else:
		v = [3, 4, 0, 3, 5, 1, 4][rng.randi() % 7] if art == 1 else [0, 1, 2, 5, 1, 0, 2, 3][rng.randi() % 8]
		key = "laub%d" % v
		m = NaturWald.laub(v)
	var x := K.xf(p, y, rng.randf() * TAU, g)
	if fern:
		# weit weg von jeder Fahrbahn reicht immer die einfache Form, große Kacheln
		var kk := "F%s|%d|%d" % [key, floori(p.x / 190.0), floori(p.y / 190.0)]
		if not K.sets.has(kk):
			K.sets[kk] = [m.get_meta("fern") if m.has_meta("fern") else m, [], null, false, 0.0]
		K.sets[kk][1].append([x, Color(0, 0, 0, 0)])
	else:
		K.put(key, m, x)
	if fest:
		Solids.post(race, Vector3(p.x, y, p.y), 0.4, 7.0)


func _herbstlich(p: Vector2) -> bool:
	return p.x < 60.0 or (p.y < -95.0 and p.x < 260.0)


## Runde Büsche, Blüten und Blätter auf den Hecken am Weg
func _hecken() -> void:
	var pfade: Array[Track] = [T]
	for b: Track in T.branches:
		if not b.is_pit:
			pfade.append(b)
	for t in pfade:
		for side: float in [-1.0, 1.0]:
			var s := 0.0
			while s < t.L:
				s += rng.randf_range(0.9, 1.6)
				var i := t.idx_at(minf(s, t.L - 0.1))
				var bt := K.bnd(i, side) if t == T else "hecke"
				if bt != "hecke" or t.TUNNEL[i]:
					continue
				var p := t.P[i] + t.normal_at(i) * side * (K.wand(t, i, side) + rng.randf_range(0.55, 0.95))
				if D.road_clear(p) < 0.35:
					continue
				var v := 2 if t == T and s > 1590.0 and rng.randf() < 0.6 else rng.randi() % 2
				var r := rng.randf_range(0.4, 0.6)
				K.put("busch%d" % v, _busch(v), K.xf(p, t.H[i] + rng.randf_range(1.45, 1.8), rng.randf() * TAU, r), Color(0, 0, 0, 0), null, false, 190.0)


func _busch(v: int) -> ArrayMesh:
	return NaturWald._hol("busch%d" % v, func(b: StilMesh) -> void:
		var r := NaturWald._rng(700 + v)
		var nz := FastNoiseLite.new()
		nz.seed = v
		nz.frequency = 1.6
		var gr: Color = [Color("4f9a3c"), Color("7ab03c"), Color("dc8a30")][v]
		b.set_col(gr, StilMesh.LAUB)
		b.ball(Vector3.ZERO, Vector3(1.5, 0.95, 1.1), 11, 7, func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 1.5) * 0.35)
		b.nur_fein = true
		for k in 42:
			var d := Vector3(r.randfn(), absf(r.randfn()) + 0.05, r.randfn()).normalized()
			var p := d * Vector3(1.5, 0.95, 1.1)
			var q := d.cross(Vector3(r.randf(), r.randf(), r.randf())).normalized() * 0.2
			b.set_col(gr.lightened(r.randf_range(0.08, 0.4)), StilMesh.LAUB)
			b.tri(p - q, p + q, p + d * 0.42, d, d, d, Vector2(0, 0.4), Vector2(0, 0.4), Vector2(0, 0.7))
		for k in 9:
			var d := Vector3(r.randfn(), absf(r.randfn()) + 0.2, r.randfn()).normalized()
			b.set_col([Color("fff4fb"), Color("ff8fc4"), Color("e8443a")][v], StilMesh.LAUB)
			b._ball(d * Vector3(1.58, 1.02, 1.18), Vector3(0.13, 0.1, 0.13), 6, 4)
		b.nur_fein = false
	)


## Dichte Reihen direkt hinter der Begrenzung
func _waldrand() -> void:
	for reihe in 5:
		var s := rng.randf() * 3.0
		while s < T.L:
			s += rng.randf_range(2.6, 4.4) + reihe * 0.5
			var i := T.idx_at(s)
			if T.TUNNEL[i]:
				continue
			for side: float in [-1.0, 1.0]:
				var bt := K.bnd(i, side)
				var wald := bt == "hecke"
				if not wald and (reihe < 2 or rng.randf() < 0.45):
					continue
				var p := _pt(s, side, 4.6 + reihe * 4.1 + rng.randf_range(-0.7, 1.2))
				# Blick auf See und Mauer frei halten
				if side < 0.0 and s > 800.0 and s < 1030.0:
					continue
				if wald and s > 455.0 and s < 655.0 and _seeblick(p) and rng.randf() < 0.8:
					continue
				if _nass(p) or not _platz(p, 1.7) or _steil(p) > 7.5:
					continue
				var herbst := s > 1590.0 and s < 1900.0 or _herbstlich(p)
				_baum(p, minf(rng.randf_range(0.8, 1.2), (D.road_clear(p) + 0.6) / 4.2), (2 if herbst else 1) if rng.randf() < (0.75 if herbst else 0.3) else 0, reihe < 3, false)
				D.placed.append([p, 1.5])


## Liegt p zwischen Straße und Burgsee (Panorama auf Burg und Staumauer)?
func _seeblick(p: Vector2) -> bool:
	return _sdf(p, KREISE_U) < 34.0


func _wald() -> void:
	var bb := T.bounds().grow(330.0)
	var n := 0
	var y := bb.position.y
	while y < bb.end.y:
		var x := bb.position.x
		while x < bb.end.x:
			var p := Vector2(x, y) + Vector2(rng.randf_range(-3.4, 3.4), rng.randf_range(-3.4, 3.4))
			x += 7.6
			var d := S.dist_at(p.x, p.y)
			var weit := d > 125.0
			if weit and rng.randf() < 0.45:
				continue
			# Lichtungen
			if S.detail.get_noise_2d(p.x * 0.55 + 90.0, p.y * 0.55) > 0.27:
				continue
			if D.road_clear(p) < 9.0 or _nass(p) or not D._free(p, 1.9, 0.0):
				continue
			if not weit and _seeblick(p) and d < 60.0 and rng.randf() < 0.75:
				continue
			if _steil(p) > (14.0 if weit else 8.0):
				if rng.randf() < 0.16:
					K.put("wf%d" % (n % 3), NaturWald.fels(n % 3), K.xf(p, h(p) - 0.8, rng.randf() * TAU, rng.randf_range(1.8, 4.2)))
				continue
			var he := _herbstlich(p)
			var misch := S.noise.get_noise_2d(p.x * 3.0, p.y * 3.0)
			_baum(p, rng.randf_range(0.85, 1.35), (2 if he else 1) if misch > (-0.15 if he else 0.18) else 0, d < 34.0, weit)
			n += 1
		y += 7.6
	print("WALD Bäume ", n)


func _unterwuchs() -> void:
	var n := 0
	for t in 30000:
		var s := rng.randf() * T.L
		var i := T.idx_at(s)
		if T.TUNNEL[i]:
			continue
		var side := -1.0 if t % 2 == 0 else 1.0
		var a := absf(rng.randfn(0.0, 8.0)) + 0.75
		var p := _pt(s, side, a)
		var bt := K.bnd(i, side)
		if D.road_clear(p) < 0.35 or _nass(p) or (bt == "hecke" and a < 1.5):
			continue
		if side < 0.0 and T.P[i].x > 430.0 and T.P[i].y > DAMM[0] - 2.0 and T.P[i].y < DAMM[1] + 2.0:
			continue
		n += 1
		var y := h(p) - 0.04
		var r := rng.randf()
		var g := rng.randf_range(0.8, 1.5)
		var yaw := rng.randf() * TAU
		var frei := D._free(p, 0.5, 0.0)
		if r < 0.5 or not frei:
			K.put("gras0", NaturWald.gras(0), K.xf(p, y, yaw, g), Color(0, 0, 0, 0), null, false, 75.0)
		elif r < 0.72:
			var v := 1 + (int(s / 60.0) + (0 if side > 0.0 else 1)) % 3
			K.put("gras%d" % v, NaturWald.gras(v), K.xf(p, y, yaw, g), Color(0, 0, 0, 0), null, false, 85.0)
		elif r < 0.86:
			K.put("farn%d" % (t % 4 / 2), NaturWald.farn(t % 4 / 2), K.xf(p, y, yaw, g), Color(0, 0, 0, 0), null, false, 130.0)
		elif r < 0.93 and a > 1.8:
			var v := 2 if s > 1590.0 and s < 1900.0 else t % 2
			K.put("strauch%d" % v, NaturWald.strauch(v), K.xf(p, y - 0.1, yaw, g * 0.9))
		elif r < 0.975:
			var v := [0, 2, 3, 0][t / 2 % 4] as int
			K.put("pilz%d" % v, NaturWald.pilz(v), K.xf(p, y, yaw, g * 0.75), Color(0, 0, 0, 0), null, false, 110.0)
		elif a > 2.0:
			K.put("wf%d" % (t % 3), NaturWald.fels(t % 3), K.xf(p, y - 0.2, yaw, rng.randf_range(0.4, 1.0)))
	print("WALD Unterwuchs ", n)


## Falter, Glühwürmchen, fallende Blätter, Ballons
func _luft() -> void:
	for q in 170:
		var s := rng.randf() * T.L
		var i := T.idx_at(s)
		if T.TUNNEL[i]:
			continue
		var p := _pt(s, -1.0 if q % 2 == 0 else 1.0, rng.randf_range(0.8, 5.0))
		if not Stil.nacht:
			K.put("falter", NaturWald.falter(), K.xf(p, maxf(h(p), T.H[i]) + rng.randf_range(1.3, 2.6), 0, 1.5), Color(rng.randf(), rng.randf_range(0.7, 1.8), rng.randf_range(0.6, 1.2), rng.randf()), leb(7), false, 80.0)
	for q in (700 if Stil.nacht else 260):
		var s := rng.randf_range(145, 660) if q % 3 != 0 else rng.randf_range(1595, 1895)
		var i := T.idx_at(s)
		var p := _pt(s, -1.0 if q % 2 == 0 else 1.0, rng.randf_range(-1.0, 9.0))
		K.put("gluehw", NaturWald.flug(1), K.xf(p, maxf(h(p), T.H[i]) + rng.randf_range(1.0, 5.0), 0), Color(rng.randf(), rng.randf_range(0.6, 2.0), 1.0, 0), leb(9), false, 120.0)
	for q in 1500:
		var s := rng.randf_range(1590, 1900) if q % 5 != 0 else rng.randf_range(145, 660)
		var i := T.idx_at(s)
		var p := T.P[i] + T.normal_at(i) * rng.randf_range(-16.0, 16.0)
		K.put("blatt", NaturWald.flug(0), K.xf(p, T.H[i] + 11.0, 0, 1.0), Color(rng.randf(), 11.5, rng.randf_range(0.7, 1.4), [0.06, 0.2, 0.31, 0.06][q % 4]), leb(8), false, 75.0)
	for q in 7:
		var p := Vector2(rng.randf_range(120, 640), rng.randf_range(-120, 300))
		K.put("ballon", StilNatur.ballon(), K.xf(p, rng.randf_range(62, 105), rng.randf() * TAU, rng.randf_range(1.2, 1.8)), Color(rng.randf(), 12.0, 1.0, rng.randf()), Stil.leben_mat(7))


## Schneeberge am Horizont
func _berge() -> void:
	var c := T.bounds().get_center()
	for ring in 2:
		var n := 15 + ring * 4
		for k in n:
			var a := (k + rng.randf_range(-0.25, 0.25) + ring * 0.5) * TAU / n
			var r := (690.0 + ring * 170.0) * rng.randf_range(0.95, 1.1)
			var v := k % 3
			K.put("berg%d" % v, _berg(v), K.xf(c + Vector2(cos(a) * 1.15, sin(a)) * r, 10.0, rng.randf() * TAU, rng.randf_range(0.8, 1.25) * (1.0 + ring * 0.35)), Color(0, 0, 0, 0), null, false)


func _berg(v: int) -> ArrayMesh:
	return NaturWald._hol("berg%d" % v, func(b: StilMesh) -> void:
		b.fern = null
		var nz := FastNoiseLite.new()
		nz.seed = 60 + v
		nz.frequency = 0.011
		nz.fractal_type = FastNoiseLite.FRACTAL_RIDGED
		nz.fractal_octaves = 3
		var hh: float = [215.0, 170.0, 250.0][v]
		var ho := func(x: float, z: float) -> float:
			var d := Vector2(x, z).length() / 190.0
			var rund := maxf(0.0, 1.05 - sqrt(d * d + 0.0025))
			return pow(rund, 1.12) * hh * (0.55 + 0.62 * (nz.get_noise_2d(x + 517.0, z + 283.0) * 0.5 + 0.5)) - 12.0 * d
		var g := 36
		var c := 380.0 / g
		for z in g:
			for x in g:
				var p: Array[Vector3] = []
				var nn: Array[Vector3] = []
				for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
					var wx := (x + q.x) * c - 190.0
					var wz := (z + q.y) * c - 190.0
					p.append(Vector3(wx, ho.call(wx, wz), wz))
					nn.append(Vector3(ho.call(wx - 6, wz) - ho.call(wx + 6, wz), 12.0, ho.call(wx, wz - 6) - ho.call(wx, wz + 6)).normalized())
				if maxf(p[0].y, p[2].y) < -8.0:
					continue
				b.quad_n(p[0], p[1], p[2], p[3], nn[0], nn[1], nn[2], nn[3])
		for i in b.v.size():
			var q := b.v[i]
			var w := q.y + nz.get_noise_2d(q.x * 3.0, q.z * 3.0) * 26.0
			var fels := Color("8d93b4").lerp(Color("6d7299"), smoothstep(0.75, 0.45, b.n[i].y))
			var col := Color("4f8a5e").lerp(fels, smoothstep(38.0, 74.0, w))
			b.c[i] = col.lerp(Color("fbfdff"), smoothstep(112.0, 134.0, w) * smoothstep(0.32, 0.56, b.n[i].y))
	)
