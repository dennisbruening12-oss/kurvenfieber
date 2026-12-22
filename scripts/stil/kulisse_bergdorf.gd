extends StilKulisse
## Bergdorf im stilisierten Look: Fachwerkdorf mit Brunnenplatz und Maibaum, Almwiesen, Bergsee mit Inselkapelle,
## Dampfzug über das Viadukt, Seilbahn, Wasserfall und Schneegipfel. Formen in bergdorf_formen.gd.

const F := preload("res://scripts/stil/bergdorf_formen.gd")
const LEBEN := preload("res://scripts/stil/bergdorf_leben.gd")

# Bergsee im Inneren der Runde: Kreise [Mitte x, Mitte z, Radius]
const SEE := [[92.0, 172.0, 58.0], [186.0, 216.0, 60.0], [140.0, 190.0, 50.0]]
const SEE_Y := -1.4
const INSEL := Vector2(98, 172)
const INSEL_R := 17.0
# Plätze: Streckenmeter von/bis auf der linken (äußeren) Seite, Tiefe
const PLATZ := [[1788.0, 1842.0, 27.0], [128.0, 172.0, 25.0]]
const FALL_S := 706.0        # Wasserfall: Streckenmeter, rechte Seite
const FALL_H := 44.0
const BAHN_VON := -58.0      # Tunnelportale der Bahn, quer zum Übergang
const BAHN_BIS := 164.0


static func stil() -> Dictionary:
	var wiese_a := Color("6cb83c")
	var wiese_b := Color("a4d64e")
	return {
		"pal": {
			"wand": ["fff8ea", "fdebc4", "ffe3a0", "f8d6b8", "eef3e0", "ffffff", "f5c9a4", "dcebf0"],
			"akzent": ["dc4030", "2f9058", "2f74c0", "f5a82a", "b83a48", "1f8078", "e8683a", "7a56b0"],
			"holz": "a5673b", "stein": "c9c0b4",
		},
		"geh": 2.6,
		"eigener_zaun": true,
		"strasse": {"belag": Color("7e8088"), "belag2": Color("8d8e95")},
		"boden": {
			"pflaster_a": Color("d8cdbf"), "pflaster_b": Color("b3a69b"),
			"sand_a": Color("d3a56e"), "sand_b": Color("b07c4a"),
			"holz_a": Color("c08a55"), "holz_b": Color("935f38"),
			"gras": Color("83c444"), "fels": Color("a9a9b8"),
		},
		"gelaende": {
			"gras_a": wiese_a, "gras_b": wiese_b,
			"sand_a": Color("e4d7b4"), "sand_b": Color("c0ae8c"),
			"fels_a": Color("bfc1d0"), "fels_b": Color("9496ac"), "fels_c": Color("7d8f8a"),
			"platz_a": Color("d8cdbf"), "platz_b": Color("b3a69b"),
		},
		"wasser": {"flach": Color("7ff0dc"), "mittel": Color("1fb0c4"), "tief": Color("0f5f9c")},
		"himmel": {"tag": {"oben": Color("1a62cc"), "mitte": Color("55b4f4"), "rand": Color("dbf3ff"), "dunst": Color("d2ecff")}},
		"env": {"fog_depth_begin": 130.0, "fog_depth_end": 1300.0, "fog_density": 0.6},
		"sockel": Color("b5ada6"), "felswand": Color("a9abbc"), "hof": Color("fff4e2"), "tribuene": Color("b87a48"),
		"lade": {
			"tipps": ["Auf der Geraden zum Brunnenplatz erst spät bremsen: Die Außenkurve ist breit.", "Der Dampfzug fährt alle 14 Sekunden. Wer die Schanze davor sauber nimmt, springt einfach drüber.", "Die Abkürzung durch die Scheune ist eng, spart aber eine ganze Kurve."],
			"farbe": ["1c4a3a", "ffcf4a"],
		},
	}


static func kante(bt: String, k: int, n: int, u: float) -> Array:
	var oben := k > 1 and k < n - 1
	match bt:
		"gebaeude":
			var q := absi(hash(int(u / 1.1))) % 3
			return [Color("e9e2d6") if oben else [Color("b3aba4"), Color("a59d99"), Color("bfb6ad")][q], StilMesh.MATT, 0.0]
		"boxenmauer":
			return [Color("dc4030") if int(u / 3.0) % 2 == 0 else Color("fffaf0"), StilMesh.MATT, 0.0]
	return []


# =====================================================================
#                               GELÄNDE
# =====================================================================
static func _see_abstand(p: Vector2) -> float:
	var d := 1e9
	for q: Array in SEE:
		var e: float = p.distance_to(Vector2(q[0], q[1])) - float(q[2])
		# weiche Vereinigung der Kreise
		var h := clampf(0.5 + 0.5 * (d - e) / 22.0, 0.0, 1.0) if d < 1e8 else 1.0
		d = lerpf(d, e, h) - 22.0 * h * (1.0 - h) if d < 1e8 else e
	return d


static func _bahn(T: Track) -> Array:
	for o in T.layout.get("obstacles", []):
		if o["kind"] == "zug":
			var s: float = float(o["at"]) * T.L
			var i := T.idx_at(s)
			return [T.point_at(s), T.normal_at(i), T.H[i]]
	return []


static func gelaende_formen(S: Scenery) -> void:
	var T := S.T
	var ring := PackedVector2Array()
	for i in range(0, T.N, 3):
		ring.append(T.P[i])
	var bahn := _bahn(T)
	var fi := T.idx_at(FALL_S)
	var fn := T.normal_at(fi)
	var fp := T.P[fi]
	var fh := T.H[fi]
	var plaetze: Array = []
	for q: Array in PLATZ:
		var i := T.idx_at((float(q[0]) + float(q[1])) * 0.5)
		plaetze.append([T.P[i] - T.normal_at(i) * 24.0, T.H[i]])
	for z in S.nz:
		for x in S.nx:
			var k := z * S.nx + x
			var p := Vector2(S.x0 + x * Scenery.CELL, S.z0 + z * Scenery.CELL)
			var h := S.hgt[k]
			var d := S.far[k]
			# Innenraum der Runde: flaches Seebecken
			if p.x > -140.0 and p.x < 330.0 and p.y > 0.0 and p.y < 350.0 and d > 11.0 and Geometry2D.is_point_in_polygon(p, ring):
				var sd := _see_abstand(p) + S.detail.get_noise_2d(p.x, p.y) * 7.0
				var ziel := SEE_Y + 0.35 + sd * 0.035 + maxf(0.0, S.detail.get_noise_2d(p.x * 0.6 + 80.0, p.y * 0.6)) * 3.0 * smoothstep(4.0, 30.0, sd)
				if sd < 0.0:
					ziel = SEE_Y + 0.35 - minf(-sd * 0.3, 8.0)
					var di := p.distance_to(INSEL) + S.detail.get_noise_2d(p.x * 2.0, p.y * 2.0) * 3.0
					if di < INSEL_R + 12.0:
						ziel = maxf(ziel, SEE_Y + 3.0 - maxf(0.0, di - INSEL_R * 0.72) * 0.75)
					S.mask[k].g = smoothstep(-9.0, -1.0, sd)
				else:
					S.mask[k].g = maxf(S.mask[k].g, 1.0 - smoothstep(1.0, 4.5, sd))
				h = lerpf(minf(h, S.nh[k] - 0.1 if S.dist[k] < 1e5 else h), ziel, smoothstep(12.0, 52.0, d))
			# Klippe mit Wasserfall
			var rel := p - fp
			var a := rel.dot(fn)
			var l := absf(rel.cross(fn))
			if a > 9.0 and a < 190.0 and l < 95.0 and d > 11.0:
				var env := smoothstep(92.0, 34.0, l + S.detail.get_noise_2d(p.x, p.y) * 9.0)
				var kl := a - 34.0 - S.detail.get_noise_2d(p.x * 1.4, p.y * 1.4) * 5.0 * smoothstep(6.0, 16.0, l) - l * l * 0.006
				var hoch := fh + FALL_H * smoothstep(0.0, 8.0, kl) + maxf(0.0, kl - 8.0) * 0.22
				var flach := fh - 0.5
				if l < 15.0 and a > 17.0 and kl < 0.5:
					flach = fh - 2.6 * smoothstep(15.0, 10.0, l) * smoothstep(17.0, 21.0, a) - 0.4
				h = lerpf(h, flach if kl <= 0.0 else hoch, env * smoothstep(190.0, 120.0, a))
			# Dorfplätze eben
			for q: Array in plaetze:
				var e: float = p.distance_to(q[0])
				if e < 62.0:
					h = minf(h, float(q[1]) - 0.35 + maxf(0.0, e - 34.0) * 0.55)
			# Bahntrasse: Einschnitt bis zum Portal, Hügel über den Tunneln
			if not bahn.is_empty():
				var r2: Vector2 = p - bahn[0]
				var lat := r2.dot(bahn[1])
				var q2 := absf(r2.cross(bahn[1]))
				var yb: float = bahn[2]
				if lat > BAHN_VON and lat < BAHN_BIS and q2 < 26.0:
					h = minf(h, yb - 0.45 + maxf(0.0, q2 - 4.0) * 0.8)
				for e: float in [BAHN_VON, BAHN_BIS]:
					var hin := (lat - e) * signf(e)
					var m := Vector2(maxf(0.0, hin - 24.0), q2)
					if hin > 1.5 and hin < 80.0 and d > 14.0:
						h = maxf(h, yb + 15.0 - m.length() * 0.62 - maxf(0.0, 6.0 - hin) * 0.9)
			S.hgt[k] = h


# =====================================================================
#                               AUFBAU
# =====================================================================
var leben: Node3D
var holz_nz := FastNoiseLite.new()


func _strecke() -> void:
	holz_nz.seed = 11
	holz_nz.frequency = 0.012
	leben = LEBEN.new()
	leben.name = "BergdorfLeben"
	leben.race = race
	leben.baum = F.tanne(0)
	race.add_child(leben)
	if race.get("cam") is Camera3D:
		race.cam.far = maxf(race.cam.far, 2600.0)
	_garagendach()
	_gipfel()
	_see()
	_eisenbahn()
	_wasserfall()
	_seilbahn()
	_tribuene(40.0, 1.0, 30.0, 5)
	_tribuene(T.L - 25.0, 1.0, 25.0, 5)
	_plaetze_an = true
	for side: float in [-1.0, 1.0]:
		zeile(T, side, "gebaeude", _haus, F.HAUS_N, geh)
	_plaetze_an = false
	for b: Track in T.branches:
		if not b.is_pit:
			_scheune(b)
			for side: float in [-1.0, 1.0]:
				zeile(b, side, "gebaeude", _haus, F.HAUS_N, 0.7)
	_hinter_der_box()
	_dorfrand()
	_ketten(1450.0, T.L - 34.0, 24.0, 8.2, false)      # nicht vor dem Schriftzug am Tor
	_ketten(T.L + 34.0, T.L + 340.0, 24.0, 8.2, false)
	_laternen(false, 27.0)
	_dorfleben()
	_zaeune()
	_almen()
	_tiere()
	_wegrand()
	_wald()
	_luft()


func _haus(v: int) -> Dictionary:
	return F.haus(v)


# Kleinteile: Sichtweite in Metern, und ob sie Schatten werfen
const KLEIN := {"blumen": [130.0, false], "gras": [110.0, false], "huhn": [150.0, false], "falter": [70.0, false], "pfosten": [240.0, false], "zaun": [240.0, true],
	"almkram": [260.0, true], "biertisch": [240.0, true], "sschirm": [300.0, true], "hund": [220.0, true], "kette": [320.0, false], "tracht": [240.0, false], "busch": [260.0, true], "ros": [200.0, false]}
const FERN_AB := 100.0      # so weit neben der Strecke genügt die einfache Form in großen Kacheln


## Weniger Zeichenaufrufe: Kleinteile enden früher, der ferne Wald steht in großen Kacheln
func put(key: String, mesh: Mesh, t: Transform3D, cu: Color = Color(0, 0, 0, 0), mat: Material = null, schatten := true, weit := 0.0) -> void:
	for k: String in KLEIN:
		if key.begins_with(k):
			weit = KLEIN[k][0] if weit <= 0.0 else minf(weit, KLEIN[k][0])
			schatten = schatten and KLEIN[k][1]
			break
	if mat == null and mesh.has_meta("fern") and S.dist_at(t.origin.x, t.origin.z) > FERN_AB:
		var kk := "%s~|%d|%d" % [key, floori(t.origin.x / 240.0), floori(t.origin.z / 240.0)]
		if not sets.has(kk):
			sets[kk] = [mesh.get_meta("fern"), [], null, false, weit]
		sets[kk][1].append([t, cu])
		return
	super.put(key, mesh, t, cu, mat, schatten, weit)


## Start/Ziel: zwei Fachwerktürmchen mit geschwungenem Holzbalken und Blumengirlande
func _start_tor() -> void:
	var b := StilMesh.new()
	var r := F._rng(12)
	var W := 11.9
	var bk := Color("5b3827")
	for sx: float in [-1.0, 1.0]:
		b.set_col(Color("b3aba4"))
		b.box(Vector3(sx * W, 0.9, 0), Vector3(2.6, 2.8, 2.6), 0.12)
		b.set_col(Color("fff8ea"))
		b.box(Vector3(sx * W, 5.0, 0), Vector3(2.3, 6.0, 2.3), 0.04)
		b.set_col(bk)
		for q in 4:
			b.m = Transform3D(Basis(Vector3.UP, q * PI * 0.5), Vector3(sx * W, 0, 0))
			for y: float in [2.35, 5.1, 7.9]:
				F.balken(b, Vector2(-1.2, y), Vector2(1.2, y), 0.26, -1.2)
			for x: float in [-1.06, 1.06]:
				F.balken(b, Vector2(x, 2.3), Vector2(x, 8.0), 0.24, -1.21)
			F.balken(b, Vector2(-0.95, 2.5), Vector2(0.95, 5.0), 0.2, -1.19)
			F.balken(b, Vector2(-0.95, 5.0), Vector2(0.95, 2.5), 0.2, -1.185)
			StilHaus.fenster(b, 0, 5.75, 0.9, 1.3, r, 0, false)
			b.set_col(bk)
		b.m = Transform3D.IDENTITY
		b.set_col(Color("b8553c"))
		b.lathe(Vector3(sx * W, 8.0, 0), [Vector2(2.2, -0.15), Vector2(1.5, 0.8), Vector2(0.7, 2.5), Vector2(0.12, 4.2), Vector2(0, 4.3)], 4)
		b.set_col(Color("ffcf5c"), StilMesh.LACK)
		b.ball(Vector3(sx * W, 12.5, 0), Vector3(0.26, 0.26, 0.26), 9, 6)
	var hoehe := func(t: float) -> float: return 6.6 + sin(PI * t) * 1.5
	var nn := 26
	var x_i := W - 1.1
	for k in nn:
		var t0 := float(k) / nn
		var t1 := float(k + 1) / nn
		var x0 := lerpf(-x_i, x_i, t0)
		var x1 := lerpf(-x_i, x_i, t1)
		var y0: float = hoehe.call(t0)
		var y1: float = hoehe.call(t1)
		for z: float in [-0.45, 0.45]:
			b.set_col(Color("a5673b"))
			b.quad(Vector3(x0, y0, z), Vector3(x1, y1, z), Vector3(x1, y1 + 1.9, z), Vector3(x0, y0 + 1.9, z), Vector3(0, 0, signf(z)))
			b.set_col(Color("5b3827"))
			for yy: float in [-0.05, 1.75]:
				b.quad(Vector3(x0, y0 + yy, z * 1.2), Vector3(x1, y1 + yy, z * 1.2), Vector3(x1, y1 + yy + 0.24, z * 1.2), Vector3(x0, y0 + yy + 0.24, z * 1.2), Vector3(0, 0, signf(z)))
		b.set_col(Color("b8553c"))
		b.quad(Vector3(x0, y0 + 1.95, -0.95), Vector3(x1, y1 + 1.95, -0.95), Vector3(x1, y1 + 2.45, 0), Vector3(x0, y0 + 2.45, 0), Vector3(0, 0.8, -0.5).normalized())
		b.quad(Vector3(x0, y0 + 1.95, 0.95), Vector3(x1, y1 + 1.95, 0.95), Vector3(x1, y1 + 2.45, 0), Vector3(x0, y0 + 2.45, 0), Vector3(0, 0.8, 0.5).normalized())
		b.set_col(Color("5b3827"))
		b.quad(Vector3(x0, y0, -0.5), Vector3(x1, y1, -0.5), Vector3(x1, y1, 0.5), Vector3(x0, y0, 0.5), Vector3.DOWN)
		# Blumengirlande an der Unterkante
		for q in 2:
			var t := lerpf(t0, t1, q * 0.5)
			var gp := Vector3(lerpf(-x_i, x_i, t), hoehe.call(t) - 0.1 - absf(sin(t * PI * 6.0)) * 0.3, -0.6)
			b.set_col(Color("4c9a3c").lightened(r.randf() * 0.2), StilMesh.LAUB)
			b.ball(gp, Vector3(0.34, 0.24, 0.26), 6, 4)
			b.set_col(F.BLUETE[(k + q) % 5], StilMesh.LAUB)
			b.ball(gp + Vector3(0.05, 0.02, -0.18), Vector3(0.17, 0.16, 0.13), 6, 4)
	b.set_col(Color("fff1c9"), StilMesh.NEON, 1.35)
	var wort := "KURVENFIEBER"
	for li in wort.length():
		var t := 0.5 + (li - (wort.length() - 1) * 0.5) * 0.062
		for z: float in [-1.0, 1.0]:
			b.m = Transform3D(Basis(Vector3.UP, 0.0 if z < 0.0 else PI), Vector3(0, float(hoehe.call(t)) + 0.98, 0))
			StilHaus.schrift(b, wort[li], Vector3(-(t - 0.5) * 2.0 * x_i, 0, -0.52), 1.05)
	b.m = Transform3D.IDENTITY
	var f := Vector2(cos(T.TA[0]), sin(T.TA[0]))
	put("tor", b.done(), xf_n(T.P[0], T.H[0], f))


## Giebeldächer auf die Garagen der Boxengasse
func _garagendach() -> void:
	var b := StilMesh.new()
	var r := F._rng(13)
	F.giebeldach(b, 9.3, 4.5, -0.7, 7.0, 2.7, 0.05, Color("b8553c"), r, Color("fff6e4"))
	b.set_col(Color("a5673b"))
	b.tri(Vector3(-4.6, 4.5, -0.02), Vector3(4.6, 4.5, -0.02), Vector3(0, 7.15, -0.02), Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
	F.geranien(b, -4.2, 4.2, 4.65, -0.25, r, 0.4)
	var m := b.done()
	for k: String in sets.keys():
		if k.begins_with("garage|"):
			for it: Array in sets[k][1].duplicate():
				put("garagendach", m, it[0])


# ---------- Schneegipfel rundum ----------
func _gipfel() -> void:
	var bb := T.bounds()
	var c := bb.get_center()
	var ex := bb.size * 0.5 + Vector2(330, 330)
	var r := F._rng(77)
	# [Winkel, Lage 0..1, Höhe, Breite, Grate]
	var sp: Array = [[-0.16, 0.42, 430.0, 330.0, 4], [PI * 0.86, 0.45, 390.0, 340.0, 5], [PI * 1.32, 0.5, 330.0, 320.0, 3]]
	for k in 34:
		sp.append([k * TAU / 34 + r.randf_range(-0.07, 0.07), r.randf_range(0.25, 0.8), r.randf_range(150.0, 285.0), r.randf_range(170.0, 280.0), 3 + r.randi() % 4])
	var pk: Array = []
	for q: Array in sp:
		var di := Vector2(cos(q[0]), sin(q[0]))
		pk.append([c + di * ex + di * float(q[1]) * 520.0, q[2], q[3], q[4], r.randf() * TAU])
	var nz := FastNoiseLite.new()
	nz.seed = 5
	nz.frequency = 0.006
	nz.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	nz.fractal_octaves = 4
	var na := 480
	var nr := 38
	var v := PackedVector3Array()
	for j in nr + 1:
		var t := float(j) / nr
		for i in na:
			var a := i * TAU / na
			var di := Vector2(cos(a), sin(a))
			var p := c + di * ex * 0.94 + di * t * 760.0
			var h := 20.0
			for q: Array in pk:
				var rel: Vector2 = p - q[0]
				var e := rel.length() / float(q[2])
				if e > 1.35:
					continue
				var w := rel.angle() * float(q[3]) * 0.5 + float(q[4])
				e *= 1.0 + 0.38 * absf(sin(w))         # scharfe Grate, dazwischen Kare
				var g: float = float(q[1]) * maxf(0.0, 1.0 - e) * (1.0 + 0.35 * maxf(0.0, 0.35 - e))
				h = maxf(h, g)
			h += (nz.get_noise_2d(p.x, p.y) * 0.5 + 0.5) * minf(h, 230.0) * 0.5
			h = lerpf(-40.0, h, smoothstep(0.0, 0.16, t)) * smoothstep(1.0, 0.8, t)
			v.append(Vector3(p.x, h, p.y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in v:
		st.add_vertex(q)
	for j in nr:
		for i in na:
			var i1 := (i + 1) % na
			for id: int in [j * na + i, j * na + i1, (j + 1) * na + i, j * na + i1, (j + 1) * na + i1, (j + 1) * na + i]:
				st.add_index(id)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stil/gebirge.gdshader")
	m.set_shader_parameter("noise_a", Stil.rausch())
	var lay: Dictionary = race.env_layout if race.get("env_layout") is Dictionary else {}
	if Stil.nacht:
		m.set_shader_parameter("dunst", Color("3a2f78"))
		m.set_shader_parameter("hell", 0.5)
	elif lay.get("weather", "klar") == "regen":
		m.set_shader_parameter("dunst", Color("b3c5d6"))
	elif lay.get("time_of_day", "tag") == "abend":
		m.set_shader_parameter("dunst", Color("f2a58e"))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	# Normalen zeigen je nach Wicklung nach unten: umdrehen
	var arr := (mi.mesh as ArrayMesh).surface_get_arrays(0)
	var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	if nn[na * 12].y < 0.0:
		for i in nn.size():
			nn[i] = -nn[i]
		arr[Mesh.ARRAY_NORMAL] = nn
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mi.mesh = am
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("dressing")
	race.add_child(mi)


# ---------- Bergsee ----------
func _see() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var g := 5.0
	for zi in 40:
		for xi in 52:
			var p := Vector2(10 + xi * g, 95 + zi * g)
			if _see_abstand(p + Vector2(g, g) * 0.5) > 14.0:
				continue
			for q: Vector2 in [Vector2(0, 0), Vector2(g, 0), Vector2(0, g), Vector2(g, 0), Vector2(g, g), Vector2(0, g)]:
				st.add_vertex(Vector3(p.x + q.x, SEE_Y, p.y + q.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Stil.wasser()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("dressing")
	race.add_child(mi)
	# Insel mit Kapelle
	var y := S.height(INSEL.x, INSEL.y)
	put("kapelle", F.kirche(true), xf(INSEL + Vector2(-2, -4), y - 0.3, 2.4), Color(1, 1, 1, 0.1))
	D.placed.append([INSEL, INSEL_R])
	for k in 22:
		var a := k * 2.4
		var p := INSEL + Vector2(cos(a), sin(a)) * rng.randf_range(10.0, 16.5)
		var h := S.height(p.x, p.y)
		if h < SEE_Y + 0.3:
			continue
		if k % 3 == 0:
			put("lbaum%d" % (k % 4), F.laubbaum(k % 4), xf(p, h, a, rng.randf_range(0.8, 1.1)))
		elif k % 3 == 1:
			put("tanne2", F.tanne(2), xf(p, h, a, rng.randf_range(0.7, 1.0)))
		else:
			put("bfels%d" % (k % 3), F.felsen(k % 3), xf(p, h - 0.3, a, rng.randf_range(0.8, 1.6)))
	# Boote, Schwäne, Enten
	var n := 0
	for t in 400:
		var p := Vector2(rng.randf_range(30, 250), rng.randf_range(110, 280))
		if S.height(p.x, p.y) > SEE_Y - 1.6 or not D._free(p, 6.0, 0.0) or p.distance_to(INSEL) < 27.0:
			continue
		n += 1
		if n < 13:
			var v := 0 if n % 3 == 0 else 2
			put("boot%d" % v, StilNatur.boot(v), xf(p, SEE_Y, rng.randf() * TAU, 1.1), Color(rng.randf(), 0.0, 1.0, rng.randf()), Stil.leben_mat(5))
			D.placed.append([p, 7.0])
		elif n < 40:
			var v := 0 if n % 2 == 0 else 1
			put("schwan%d" % v, F.schwan(v), xf(p, SEE_Y, 0.0, 1.35), Color(rng.randf(), rng.randf_range(2.0, 5.0), rng.randf_range(0.6, 1.1), 0), Stil.tier_mat("bd_schwan", 11, F.SCHWAN_WERTE), true)
	# Ufer: Schilf, Felsen, Mühle
	for t in 1100:
		var p := Vector2(rng.randf_range(20, 262), rng.randf_range(100, 290))
		var h := S.height(p.x, p.y)
		if h < SEE_Y - 0.5 or h > SEE_Y + 0.9 or D.road_clear(p) < 8.0:
			continue
		if rng.randf() < 0.75:
			put("ros1", StilNatur.rosette(1), xf(p, h, rng.randf() * TAU, rng.randf_range(1.2, 2.0)), akz(), null, false, 220.0)
		else:
			put("bfels%d" % (t % 3), F.felsen(t % 3), xf(p, h - 0.2, rng.randf() * TAU, rng.randf_range(0.5, 1.5)))
	# Mühle am Ufer, von der Holzstrecke aus zu sehen
	var best := Vector2(75, 235)
	for k in 60:
		var p := Vector2(60, 300).lerp(Vector2(90, 200), k / 60.0)
		if _see_abstand(p) < 5.0:
			best = p
			break
	var zu := (Vector2(60, 330) - best).normalized()
	var y2 := S.height(best.x, best.y)
	var al := F.alm(1)
	put("alm1", al.mesh, xf_n(best + zu * 4.0, y2 + 0.4, -zu))
	D.placed.append([best, 9.0])
	var rad := MeshInstance3D.new()
	rad.mesh = F.wasserrad()
	var ha := Node3D.new()
	ha.transform = xf_n(best + zu * 0.5 + Vector2(-zu.y, zu.x) * 7.1, SEE_Y + 2.3, Vector2(-zu.y, zu.x))
	ha.add_child(rad)
	race.add_child(ha)
	leben.rad = rad


# ---------- Bergbahn ----------
func _eisenbahn() -> void:
	var q := _bahn(T)
	if q.is_empty():
		return
	var c: Vector2 = q[0]
	var n: Vector2 = q[1]
	var y: float = q[2]
	leben.von = BAHN_VON
	leben.bis = BAHN_BIS
	var yaw := -atan2(n.y, n.x)
	var x := BAHN_VON - 6.0
	while x < BAHN_BIS + 8.0:
		var p := c + n * x
		if absf(x) > 11.5:
			put("gleis", F.gleis(), xf(p, y, yaw))
		x += 6.0
	# Bahnübergang: Schienen bündig in der Straße
	var b := StilMesh.new()
	b.set_col(Color("8d8790"))
	b.box(Vector3(0, -0.12, 0), Vector3(24.0, 0.26, 3.2))
	b.set_col(Color("d9dee8"), StilMesh.LACK)
	for sz: float in [-0.78, 0.78]:
		b.box(Vector3(0, 0.0, sz), Vector3(24.0, 0.06, 0.12))
	put("uebergang", b.done(), xf(c, y + 0.03, yaw))
	# Viadukt, sobald das Gelände tief genug liegt
	x = 20.0
	while x < BAHN_BIS - 4.0:
		var p := c + n * (x + 6.0)
		if S.height(p.x, p.y) < y - 2.2:
			put("viadukt", F.viadukt(), xf(p, y - 0.42, yaw))
		D.placed.append([p, 7.0])
		x += 12.0
	x = BAHN_VON
	while x < 20.0:
		D.placed.append([c + n * x, 5.0])
		x += 6.0
	for e: float in [BAHN_VON, BAHN_BIS]:
		put("portal", F.portal(), xf_n(c + n * e, y - 0.2, n * signf(e)))
		D.placed.append([c + n * (e + signf(e) * 4.0), 10.0])
	for sx: float in [-1.0, 1.0]:       # feste Portale und Pfeiler nahe der Strecke
		var pp := c + n * BAHN_VON + Vector2(-n.y, n.x) * sx * 6.0
		Solids.add(race, pp, n, 1.5, 3.0, y - 3.0, y + 8.0)
	for k in 4:
		var mi := MeshInstance3D.new()
		mi.mesh = F.lok() if k == 0 else F.wagen()
		mi.extra_cull_margin = 4.0
		var nd := Node3D.new()
		nd.add_child(mi)
		if k == 0:
			_dampf(nd, Vector3(3.5, 5.0, 0), 9, 7.0, 0.55, -9.0, 1.0)
		race.add_child(nd)
		leben.zug.append(nd)


func _dampf(parent: Node, p: Vector3, nn: int, hoch: float, tempo: float, drift: float, g: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stil/dampf.gdshader")
	m.set_shader_parameter("nacht", 1.0 if Stil.nacht else 0.0)
	var it: Array = []
	for k in nn:
		it.append([Transform3D(Basis.from_scale(Vector3.ONE * g), p), Color(float(k) / nn, hoch / g, tempo, drift / g)])
	var mi := Stil._multi(parent, F.wolke(), it, m)
	mi.extra_cull_margin = 14.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 420.0


# ---------- Wasserfall ----------
func _wasserfall() -> void:
	var i := T.idx_at(FALL_S)
	var n := T.normal_at(i)
	var q := Vector2(-n.y, n.x)
	var c := T.P[i]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lauf: Array = []
	var a := 120.0
	var py := 1e9
	while a > 26.0:
		var p := c + n * a
		var y := S.height(p.x, p.y) + (0.35 if a > 46.0 else 0.9)
		y = minf(y, py)
		py = y
		lauf.append([a, y])
		a -= 1.25 if a < 52.0 else 4.0
	var fuss := T.H[i] - 0.75
	var u := 0.0
	for k in lauf.size() - 1:
		var a0: float = lauf[k][0]
		var a1: float = lauf[k + 1][0]
		var y0: float = maxf(lauf[k][1], fuss)
		var y1: float = maxf(lauf[k + 1][1], fuss)
		var du := Vector2(a0 - a1, y0 - y1).length()
		var b0 := lerpf(4.4, 3.0, clampf((a0 - 30.0) / 30.0, 0.0, 1.0)) + sin(a0 * 0.4) * 0.4
		var b1 := lerpf(4.4, 3.0, clampf((a1 - 30.0) / 30.0, 0.0, 1.0)) + sin(a1 * 0.4) * 0.4
		var w := smoothstep(12.0, 0.0, y1 - fuss)
		var pt := func(aa: float, yy: float, s: float) -> Vector3:
			var o := c + n * aa + q * s
			return Vector3(o.x, yy, o.y)
		st.set_normal(Vector3(-n.x, 0.6, -n.y).normalized())
		st.set_color(Color(w * 0.45, 0, 0))
		for e: Array in [[a0, y0, -b0, 0.0, u], [a0, y0, b0, 1.0, u], [a1, y1, -b1, 0.0, u + du], [a0, y0, b0, 1.0, u], [a1, y1, b1, 1.0, u + du], [a1, y1, -b1, 0.0, u + du]]:
			st.set_uv(Vector2(e[3], e[4]))
			st.add_vertex(pt.call(e[0], e[1], e[2]))
		u += du
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stil/bergfall.gdshader")
	m.set_shader_parameter("noise_a", Stil.rausch())
	m.set_shader_parameter("nacht", 1.0 if Stil.nacht else 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.add_to_group("dressing")
	race.add_child(mi)
	# Becken
	var bm := PlaneMesh.new()
	bm.size = Vector2(34, 34)
	var be := MeshInstance3D.new()
	be.mesh = bm
	be.material_override = Stil.wasser()
	var bp := c + n * 27.0
	be.transform = xf_n(bp, fuss, n)
	be.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	be.add_to_group("dressing")
	race.add_child(be)
	D.placed.append([bp, 13.0])
	for k in 5:
		var o := c + n * (31.0 + k % 2) + q * (k - 2) * 1.9
		_dampf(race, Vector3(o.x, fuss, o.y), 4, 5.0, 0.45, 0.0, 1.5)
	for k in 26:
		var s := (k - 12.5) * 1.7
		var o := c + n * (20.0 + absf(s) * 0.55 + rng.randf_range(-2, 2)) + q * s
		if D.road_clear(o) > 3.0:
			put("bfels%d" % (k % 4), F.felsen(k % 4), xf(o, S.height(o.x, o.y) - 0.1, rng.randf() * TAU, rng.randf_range(0.9, 2.2)))
	for k in 12:
		var s := (1.0 if k % 2 == 0 else -1.0) * rng.randf_range(7.0, 30.0)
		var o := c + n * rng.randf_range(47.0, 70.0) + q * s
		put("tanne%d" % (k % 3), F.tanne(k % 3), xf(o, S.height(o.x, o.y), rng.randf() * TAU, rng.randf_range(0.9, 1.3)))


# ---------- Seilbahn ----------
func _seilbahn() -> void:
	var a := Vector2(268, 236)
	var e := Vector2(640, 20)
	var d := (e - a).normalized()
	var L := a.distance_to(e)
	var ya := S.height(a.x, a.y)
	var ye := S.height(e.x, e.y)
	var yaw := -atan2(d.y, d.x)
	put("station", F.station(), xf(a, ya - 0.5, yaw))
	put("station", F.station(), xf(e, ye - 0.5, yaw + PI))
	D.placed.append([a, 12.0])
	D.placed.append([e, 12.0])
	var seil := Curve3D.new()
	var pts: Array[Vector3] = [Vector3(a.x, ya + 7.2, a.y)]
	for k: float in [0.17, 0.42, 0.62, 0.82]:
		# Stütze an der nächsten freien Stelle
		var best := -1.0
		var bp := a
		for o in range(-24, 25, 4):
			var p := a + d * (L * k + o)
			var cl := D.road_clear(p)
			if cl > 5.0 and S.ni_ok(p.x, p.y) and D._free(p, 3.0, 0.0) and 100.0 - absf(o) > best:
				best = 100.0 - absf(o)
				bp = p
		if best < 0.0:
			continue
		var h := 26.0 if k < 0.6 else 20.0
		var y := S.height(bp.x, bp.y)
		put("stuetze%d" % int(h), F.stuetze(h), xf(bp, y, yaw))
		D.placed.append([bp, 3.5])
		Solids.post(race, Vector3(bp.x, y, bp.y), 1.6, h)
		pts.append(Vector3(bp.x, y + h, bp.y))
	pts.append(Vector3(e.x, ye + 7.2, e.y))
	var b := StilMesh.new()
	b.set_col(Color("3a3f55"))
	for k in pts.size() - 1:
		var p0 := pts[k]
		var p1 := pts[k + 1]
		for q in 12:
			var t := q / 12.0
			var t1 := (q + 1) / 12.0
			var h := p0.distance_to(p1) * 0.025
			var v0 := p0.lerp(p1, t) - Vector3(0, sin(PI * t) * h, 0)
			var v1 := p0.lerp(p1, t1) - Vector3(0, sin(PI * t1) * h, 0)
			seil.add_point(v0)
			for s: float in [-3.0, 3.0]:
				var o := Vector3(-d.y, 0, d.x) * s
				b.tube(v0 + o, v1 + o, 0.06, 0.06, 4, false)
	seil.add_point(pts[-1])
	var mi := MeshInstance3D.new()
	mi.mesh = b.done()
	mi.add_to_group("dressing")
	race.add_child(mi)
	leben.seil = seil
	for k in 14:
		var g := Stil._multi(race, F.gondel(), [[Transform3D.IDENTITY, akz()]], null)
		leben.gondeln.append([g, k / 14.0])


# ---------- Dorf ----------
var _plaetze_an := false


## Häuserzeile; an den Plätzen springt sie zurück
func _zeile_bauen(l: Array, side: float, haus: Callable, anzahl: int) -> void:
	if not _plaetze_an or side > 0.0:
		super._zeile_bauen(l, side, haus, anzahl)
		return
	var stueck: Array = []
	var akt := -2
	for e: Array in l:
		var s: float = T.SS[e[2]]
		var nr := -1
		for q in PLATZ.size():
			if s >= float(PLATZ[q][0]) and s <= float(PLATZ[q][1]):
				nr = q
		if nr != akt:
			if stueck.size() > 2:
				_stueck(stueck, side, haus, anzahl, akt)
			stueck = [stueck[-1]] if not stueck.is_empty() else []
			akt = nr
		stueck.append(e)
	if stueck.size() > 2:
		_stueck(stueck, side, haus, anzahl, akt)


func _stueck(l: Array, side: float, haus: Callable, anzahl: int, platz: int) -> void:
	if platz < 0:
		super._zeile_bauen(l, side, haus, anzahl)
		return
	var tief: float = PLATZ[platz][2]
	var o: Array = []
	for e: Array in l:
		var n: Vector2 = T.normal_at(e[2]) * side
		o.append([(e[0] as Vector2) + n * tief, e[1], e[2], e[3]])
	super._zeile_bauen(o, side, haus, anzahl)
	var m: Array = l[l.size() / 2]
	var n: Vector2 = T.normal_at(m[2]) * side
	var f := Vector2(-n.y, n.x)
	var c: Vector2 = (m[0] as Vector2) + n * (tief * 0.42)
	var y: float = m[1] + 0.1
	if platz == 0:
		put("brunnen", F.brunnen(), xf_n(c, y, n))
		Solids.post(race, Vector3(c.x, y, c.y), 3.9, 5.0)
		for k in 14:
			var a := k * TAU / 14
			_dorf_fan(c + Vector2(cos(a), sin(a)) * rng.randf_range(5.8, 6.6), y, n)
	else:
		put("maibaum", F.maibaum(), xf_n(c, y, n))
		Solids.post(race, Vector3(c.x, y, c.y), 0.7, 20.0)
		var pv := c + n * 7.5 - f * 11.0
		put("pavillon", F.pavillon(), xf_n(pv, y + 0.4, -n))
		for k in 7:
			var a := k * TAU / 7
			_figur("tracht%d" % (2 + k % 2), F.tracht(2 + k % 2), pv + Vector2(cos(a), sin(a)) * (2.2 if k > 0 else 0.0), y + 1.0, n, 0.45)
	# Biertische, Schirme, Bäume
	for k in 9:
		var p := c + f * (k - 4) * 5.2 + n * (tief * 0.32 + (k % 2) * 3.4)
		if absf(k - 4) < 2 and platz == 0:
			p += n * 1.5
		if p.distance_to(c) < 6.5 or D.road_clear(p) < 3.0 or not _platz_frei(p):
			continue
		put("biertisch", F.biertisch(), xf_n(p, y, n.rotated(rng.randf_range(-0.3, 0.3))))
		put("sschirm", F.sonnenschirm(), xf_n(p + f * 1.9, y, n), akz())
		for q in 4:
			_dorf_fan(p + f * rng.randf_range(-1.2, 1.2) + n * (1.35 if q % 2 == 0 else -1.35), y, n)
	for k: int in [-1, 1]:
		for q in 3:
			var p := c + f * k * (9.0 + q * 6.5) - n * (tief * 0.42 - 3.2 - q * 0.8)
			if D.road_clear(p) > 2.2:
				put("lbaum2", F.laubbaum(2), xf(p, y, rng.randf() * TAU, 0.95))
				Solids.post(race, Vector3(p.x, y, p.y), 0.4, 5.0)
	# große Dorfkirche hinter dem Brunnenplatz
	if platz == 0:
		for off: float in [20.0, 26.0, 32.0, 40.0]:
			var p := c + n * (tief * 0.58 + off)
			if D.road_clear(p + n * 10.0) > 12.0:
				put("kirche", F.kirche(false), xf_n(p, S.height(p.x, p.y) + 1.5, n), Color(1, 1, 1, 0.1))
				for z in 3:
					D.placed.append([p + n * z * 9.0, 9.0])
				break


func _platz_frei(p: Vector2) -> bool:
	return D._free(p, 1.5, 0.0)


func _figur(key: String, mesh: Mesh, p: Vector2, y: float, n: Vector2, hub: float) -> void:
	put(key, mesh, xf_n(p, y, n, Vector3.ONE * rng.randf_range(0.95, 1.12)), Color(rng.randf(), hub, rng.randf_range(0.7, 1.2), rng.randf()), Stil.leben_mat(6), false, 260.0)


func _dorf_fan(p: Vector2, y: float, n: Vector2) -> void:
	if rng.randf() < 0.55:
		var v := rng.randi() % 2
		_figur("tracht%d" % v, F.tracht(v), p, y, n, 1.0)
	else:
		_fans(p, y, n)


func _hinter_der_box() -> void:
	var pit := T.pit
	if pit == null:
		return
	var u := 8.0
	while u < pit.L - 8.0:
		var i := pit.idx_at(u)
		var h := F.haus(rng.randi() % F.HAUS_N)
		var n := pit.normal_at(i) * T.pit_side
		var c := pit.P[i] + n * (Track.PIT_HW + 1.6 + 8.8)
		u += h.w + 0.3
		var f := Vector2(cos(pit.TA[i]), sin(pit.TA[i]))
		if not D._fp_ok(c + n * h.d * 0.5, f, n, h.w, h.d) or not D._free(c + n * h.d * 0.5, 3.5, 0.0):
			continue
		put(h.key, h.mesh, xf_n(c, pit.H[i], n), hausfarbe())
		D.placed.append([c + n * h.d * 0.5, 4.6])


## Weitere Häuser, lockerer den Hang hinauf und zum See hin
func _dorfrand() -> void:
	for ri in 5:
		var off := 18.0 + ri * 15.0
		for side: float in [-1.0, 1.0]:
			var s := rng.randf() * 6.0
			while s < T.L:
				var i := T.idx_at(s)
				var h := F.haus(rng.randi() % F.HAUS_N)
				s += h.w + rng.randf_range(1.0, 5.0 + ri * 5.0)
				if bnd(i, side) != "gebaeude":
					continue
				var n := T.normal_at(i) * side
				var c := T.P[i] + n * (wand(T, i, side) + geh + off)
				var m: Vector2 = c + n * h.d * 0.5
				if D.road_clear(m) < 9.0 or not D._free(m, 5.2, 0.0) or _see_abstand(m) < 9.0:
					continue
				var y0 := S.height(c.x, c.y)
				var y1 := S.height(m.x + n.x * 5.0, m.y + n.y * 5.0)
				if absf(y1 - y0) > 5.5 or not _eben(c, n, h.w, h.d, 6.0):
					continue
				put(h.key, h.mesh, xf_n(c, maxf(minf(y0, y1), y0 - 3.0) + 0.35, n.rotated(rng.randf_range(-0.2, 0.2))), hausfarbe())
				D.placed.append([m, 5.6])
				if rng.randf() < 0.35:
					_dampf(race, Vector3(m.x, y0 + h.h + 4.5, m.y), 5, 6.0, 0.16, 3.0, 0.5)


## Durchfahrt durch die Scheune (Abkürzung)
func _scheune(b: Track) -> void:
	var holz := Track.SURF_NAMES.find("holz")
	var ids: Array[int] = []
	for i in b.N:
		if b.SURFI[i] == holz:
			ids.append(i)
	if ids.size() < 3:
		return
	var g := StilMesh.new()
	var w := b.hw + 1.25
	var hh := 4.6
	var first := 8.0
	var r := F._rng(61)
	var rot := Color("a8412f")
	var pt := func(i: int, x: float, y: float) -> Vector3: return D._bp(b, i, Vector2(x, y))
	for n in ids.size() - 1:
		var i0 := ids[n]
		var i1 := ids[n + 1]
		var fw: Vector3 = ((pt.call(i1, 0, 0) as Vector3) - pt.call(i0, 0, 0)).normalized()
		var q := Vector3(-fw.z, 0, fw.x)
		for sg: float in [-1.0, 1.0]:
			g.set_col(rot.lightened(0.07 * (n % 2)).darkened(r.randf() * 0.08))
			g.quad(pt.call(i0, sg * (w + 0.12), -0.5), pt.call(i1, sg * (w + 0.12), -0.5), pt.call(i1, sg * (w + 0.12), hh), pt.call(i0, sg * (w + 0.12), hh), q * sg)
			g.set_col(Color("b98352").darkened(r.randf() * 0.12))
			g.quad(pt.call(i0, sg * w, -0.3), pt.call(i1, sg * w, -0.3), pt.call(i1, sg * w, hh), pt.call(i0, sg * w, hh), -q * sg)
			var nd := (q * sg * (first - hh) + Vector3.UP * (w + 0.9)).normalized()
			for k in 5:
				var t0 := k / 5.0
				var t1 := (k + 1) / 5.0
				g.set_col(Color("8d5140").lightened(r.randf() * 0.16))
				g.quad(pt.call(i0, sg * lerpf(w + 0.9, 0, t0), lerpf(hh - 0.4, first, t0) + 0.1), pt.call(i1, sg * lerpf(w + 0.9, 0, t0), lerpf(hh - 0.4, first, t0) + 0.1), pt.call(i1, sg * lerpf(w + 0.9, 0, t1), lerpf(hh - 0.4, first, t1)), pt.call(i0, sg * lerpf(w + 0.9, 0, t1), lerpf(hh - 0.4, first, t1)), nd)
			g.set_col(Color("9a6640"))
			g.quad(pt.call(i0, sg * (w + 0.9), hh - 0.42), pt.call(i1, sg * (w + 0.9), hh - 0.42), pt.call(i1, 0, first - 0.05), pt.call(i0, 0, first - 0.05), -nd)
			if n % 3 == 0:
				g.set_col(Color("6d4630"))
				g.tube(pt.call(i0, sg * (w - 0.08), -0.2), pt.call(i0, sg * (w - 0.08), hh), 0.15, 0.15, 6)
				g.tube(pt.call(i0, sg * (w - 0.1), hh - 1.1), pt.call(i0, sg * (w - 1.4), hh + 0.05), 0.11, 0.11, 6)
		if n % 3 == 0:
			g.set_col(Color("6d4630"))
			g.tube(pt.call(i0, -w, hh), pt.call(i0, w, hh), 0.17, 0.17, 6)
		if n % 4 == 2:
			g.set_col(Color("ffd98a"), StilMesh.NEON, 2.6)
			g.ball(pt.call(i0, 0, hh - 0.55), Vector3(0.24, 0.3, 0.24), 8, 6)
	for e: int in [0, 1]:
		var i := ids[0] if e == 0 else ids[-1]
		var fw := Vector3(cos(b.TA[i]), 0, sin(b.TA[i])) * (-1.0 if e == 0 else 1.0)
		g.set_col(rot)
		g.tri(pt.call(i, -w - 0.3, hh - 0.1), pt.call(i, w + 0.3, hh - 0.1), pt.call(i, 0, first), fw, fw, fw)
		g.set_col(Color("fff6e4"))
		g.tube(pt.call(i, -w - 0.12, -0.3), pt.call(i, -w - 0.12, hh), 0.2, 0.2, 6)
		g.tube(pt.call(i, w + 0.12, -0.3), pt.call(i, w + 0.12, hh), 0.2, 0.2, 6)
		g.tube(pt.call(i, -w - 0.12, hh), pt.call(i, w + 0.12, hh), 0.2, 0.2, 6)
		for sg: float in [-1.0, 1.0]:
			g.tube((pt.call(i, sg * (w + 0.95), hh - 0.35) as Vector3) + fw * 0.15, (pt.call(i, 0, first + 0.1) as Vector3) + fw * 0.15, 0.17, 0.17, 6)
	var mi := MeshInstance3D.new()
	mi.mesh = g.done()
	mi.add_to_group("dressing")
	race.add_child(mi)


func _dorfleben() -> void:
	var s := 0.0
	while s < T.L:
		var i := T.idx_at(s)
		s += rng.randf_range(1.0, 4.0)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		if bnd(i, side) != "gebaeude" or Scenery.pit_zone(T, i, side) or T.TUNNEL[i]:
			continue
		var n := T.normal_at(i) * side
		var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
		for q in 1 + rng.randi() % 3:
			var p := T.P[i] + n * (wand(T, i, side) + rng.randf_range(0.8, geh - 0.7)) + f * q * 0.8
			if D.road_clear(p) > 0.25:
				_dorf_fan(p, T.H[i] + 0.1, n)
		if rng.randf() < 0.12:
			var p := T.P[i] + n * (wand(T, i, side) + 1.5) - f * 1.2
			if D.road_clear(p) > 0.4:
				put("hund", F.hund(), xf(p, T.H[i] + 0.1, rng.randf() * TAU, 1.15), Color(rng.randf(), 0.0, 1.0, 0), Stil.tier_mat("bd_hund", 9, F.HUND_WERTE), true, 220.0)


# ---------- Almwiesen ----------
func _zaeune() -> void:
	for side: float in [-1.0, 1.0]:
		var vor := Vector3.INF
		var s := 0.0
		while s < T.L:
			var i := T.idx_at(s)
			s += 2.7
			var w := wand(T, i, side)
			var bt := bnd(i, side)
			var p := T.P[i] + T.normal_at(i) * side * (w + 0.3)
			if not bt in ["zaun", "feld"] or w <= 0.0 or T.wall_hidden(i, side) or T.GAP[i] or Scenery.pit_zone(T, i, side) or D.road_clear(p) < -0.7:
				vor = Vector3.INF
				continue
			var y := T.H[i]
			var v := Vector3(p.x, y, p.y)
			put("pfosten", F.pfosten(), xf(p, y, 0.0), Color(0, 0, 0, 0), null, true, 260.0)
			if vor != Vector3.INF and vor.distance_to(v) < 5.0:
				var d := v - vor
				var x := d.normalized()
				var z := x.cross(Vector3.UP).normalized()
				put("zaun", F.zaun(), Transform3D(Basis(x * d.length(), z.cross(x), z), (v + vor) * 0.5), Color(0, 0, 0, 0), null, true, 260.0)
			vor = v


func _wiese(i: int, side: float) -> bool:
	return bnd(i, side) in ["zaun", "feld", "fels"] and not Scenery.pit_zone(T, i, side)


func _almen() -> void:
	var s := 352.0
	var k := 0
	while s < 1425.0:
		var i := T.idx_at(s)
		s += rng.randf_range(24.0, 40.0)
		k += 1
		for side: float in [-1.0, 1.0]:
			if not _wiese(i, side) or rng.randf() < 0.25:
				continue
			var n := T.normal_at(i) * side
			var al := F.alm(k % 2)
			for off: float in [15.0, 20.0, 27.0]:
				var c := T.P[i] + n * off
				var m: Vector2 = c + n * al.d * 0.5
				var y := S.height(c.x, c.y)
				if D.road_clear(c) < 4.0 or D.road_clear(m) < 8.0 or not D._free(m, 6.5, 0.0) or not _eben(c, n, al.w, al.d, 3.4) or _see_abstand(m) < 10.0:
					continue
				var t := xf_n(c, y + 0.25, n.rotated(rng.randf_range(-0.4, 0.4)))
				put("alm%d" % (k % 2), al.mesh, t)
				D.placed.append([m, 7.0])
				Solids.box(race, AABB(Vector3(-al.w * 0.5, -1, 0), Vector3(al.w, al.h, al.d)), t)
				if k % 2 == 0:
					_dampf(race, t * Vector3(1.9, al.h + 1.6, 4.2), 5, 6.0, 0.16, 3.0, 0.5)
				# Hof: Hühner, Hund, Kannen, Trog
				var f := Vector2(-n.y, n.x)
				for q in 7:
					var p := c - n * rng.randf_range(1.5, 4.0) + f * rng.randf_range(-6, 6)
					if D.road_clear(p) > 2.0:
						put("huhn%d" % (q % 2), F.huhn(q % 2), xf(p, S.height(p.x, p.y), 0, 1.5), Color(rng.randf(), 0.8, rng.randf_range(0.6, 1.2), 0), Stil.tier_mat("bd_huhn", 10, F.HUHN_WERTE), true, 150.0)
				var hp := c - n * 2.2 + f * 3.4
				if D.road_clear(hp) > 1.0:
					put("hund", F.hund(), xf(hp, S.height(hp.x, hp.y), rng.randf() * TAU, 1.25), Color(rng.randf(), 0.0, 1.0, 0), Stil.tier_mat("bd_hund", 9, F.HUND_WERTE), true, 220.0)
				for q in 3:
					var v: int = [2, 3, 5][q]
					var p := c - n * 1.4 + f * (-4.5 - q * 2.9) * (1.0 if k % 2 == 0 else -1.0)
					if D.road_clear(p) > 1.5 and D._free(p, 1.0, 0.0):
						put("almkram%d" % v, F.almkram(v), xf_n(p, S.height(p.x, p.y), n))
				break
	# Heu, Wegweiser
	for t in 260:
		var i := T.idx_at(rng.randf_range(352.0, 1425.0))
		var side := -1.0 if t % 2 == 0 else 1.0
		if not _wiese(i, side):
			continue
		var p := T.P[i] + T.normal_at(i) * side * rng.randf_range(12.5, 40.0)
		if D.road_clear(p) < 1.8 or not D._free(p, 2.2, 0.0) or _see_abstand(p) < 5.0 or _steil(p) > 1.6:
			continue
		var v: int = [0, 0, 1, 1, 5, 4][rng.randi() % 6]
		put("almkram%d" % v, F.almkram(v), xf(p, S.height(p.x, p.y), rng.randf() * TAU, 1.15))
		D.placed.append([p, 1.8])
		if D.road_clear(p) < 14.0:
			Solids.post(race, Vector3(p.x, S.height(p.x, p.y), p.y), 0.8 if v != 4 else 0.2, 2.0)


## Passt die Grundfläche (Vorderkante c, Tiefe nach n) samt Vorplatz auf den Hang?
func _eben(c: Vector2, n: Vector2, w: float, d: float, tol: float) -> bool:
	var f := Vector2(-n.y, n.x)
	var lo := 1e9
	var hi := -1e9
	for a: float in [-3.5, 0.0, d * 0.5, d]:
		for q: float in [-0.5, 0.0, 0.5]:
			var h := _tief(c + n * a + f * q * w)
			lo = minf(lo, h)
			hi = maxf(hi, h)
	return hi - lo < tol


func _steil(p: Vector2) -> float:
	return absf(_tief(p + Vector2(2, 0)) - _tief(p - Vector2(2, 0))) + absf(_tief(p + Vector2(0, 2)) - _tief(p - Vector2(0, 2)))


func _kuh(p: Vector2, v: int, R: float) -> void:
	put("kuh%d" % v, F.kuh(v), xf(p, _tief(p) - 0.03, rng.randf() * TAU, rng.randf_range(1.15, 1.35)), Color(rng.randf(), R, 0.55, 0), Stil.tier_mat("bd_kuh", 9, F.KUH_WERTE), true, 340.0)


func _tiere() -> void:
	var herden := 0
	for t in 900:
		var i := T.idx_at(rng.randf_range(345.0, 1430.0))
		var side := -1.0 if t % 2 == 0 else 1.0
		if not _wiese(i, side):
			continue
		var c := T.P[i] + T.normal_at(i) * side * rng.randf_range(15.0, 34.0)
		if D.road_clear(c) < 4.5 or not D._free(c, 6.0, 0.0) or _see_abstand(c) < 7.0:
			continue
		var st := _steil(c)
		if st < 1.7 and herden < 34:
			herden += 1
			for q in 3 + rng.randi() % 4:
				var p := c + Vector2(rng.randf_range(-7, 7), rng.randf_range(-7, 7))
				if D.road_clear(p) > 2.4 and _steil(p) < 2.2:
					_kuh(p, rng.randi() % 3, 0.0)
			if herden % 2 == 0 and D.road_clear(c) > 10.0:   # Hofhund umrundet die Herde
				put("hund", F.hund(), xf(c, _tief(c), 0, 1.25), Color(rng.randf(), 7.5, 2.4, 0), Stil.tier_mat("bd_hund", 9, F.HUND_WERTE), true, 220.0)
			D.placed.append([c, 7.0])
		elif st >= 1.7 and st < 4.6 and rng.randf() < 0.5:
			for q in 4:
				var p := c + Vector2(rng.randf_range(-5, 5), rng.randf_range(-5, 5))
				if D.road_clear(p) < 2.0:
					continue
				var auf := q % 2 == 0
				if auf:      # Ziege oben auf dem Felsen
					put("bfels0", F.felsen(0), xf(p, _tief(p) - 0.2, 0, 1.3))
				put("ziege%d" % (q % 2), F.ziege(q % 2), xf(p, _tief(p) + (1.1 if auf else 0.0), rng.randf() * TAU, 1.3), Color(rng.randf(), 0.0, 1.0, 0), Stil.tier_mat("bd_ziege", 9, F.ZIEGE_WERTE), true, 260.0)
			D.placed.append([c, 5.0])
	print("STIL Bergdorf Herden ", herden)


## Dicht am Streckenrand: Gras, Blumen, kleine Felsen, Schmetterlinge, Zuschauer am Zaun
func _wegrand() -> void:
	var s := 340.0
	while s < 1432.0:
		var i := T.idx_at(s)
		s += 0.8
		for side: float in [-1.0, 1.0]:
			var bt := bnd(i, side)
			if bt == "gebaeude" or T.GAP[i]:
				continue
			var n := T.normal_at(i) * side
			for q in 3:
				var off := wand(T, i, side) + 0.5 + absf(rng.randfn(0.0, 6.0))
				var p := T.P[i] + n * off + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
				if D.road_clear(p) < 0.35 or _see_abstand(p) < 3.0:
					continue
				var y := _tief(p)
				if (y < T.H[i] - 7.0 and bt == "offen") or _steil(p) > 3.4:
					continue
				var v := int(clampf((holz_nz.get_noise_2d(p.x * 3.0, p.y * 3.0) + 0.6) * 3.4, 0.0, 3.0))
				if rng.randf() < 0.5:
					put("blumen%d" % v, F.blumen(v), xf(p, y - 0.03, rng.randf() * TAU, rng.randf_range(0.9, 1.4)), Color(0, 0, 0, 0), null, false, 130.0)
				else:
					put("gras%d" % (q % 2), F.gras(q % 2), xf(p, y - 0.03, rng.randf() * TAU, rng.randf_range(0.9, 1.5)), Color(0, 0, 0, 0), null, false, 110.0)
			if rng.randf() < 0.05:
				var p := T.P[i] + n * (wand(T, i, side) + rng.randf_range(2.0, 6.0))
				if D.road_clear(p) > 1.0:
					put("falter", F.falter(), xf(p, _tief(p) + 1.1, 0, 1.6), Color(rng.randf(), rng.randf_range(0.8, 2.0), rng.randf_range(0.9, 1.6), rng.randf()), Stil.tier_mat("bd_falter", 1, {"schlag": 17.0}), false, 70.0)
			if bt == "fels" and rng.randf() < 0.3:
				var p := T.P[i] + n * (wand(T, i, side) + rng.randf_range(1.2, 2.2))
				if D.road_clear(p) > 0.9:
					put("bfels%d" % (rng.randi() % 3), F.felsen(rng.randi() % 3), xf(p, T.H[i] - 0.2, rng.randf() * TAU, rng.randf_range(0.7, 1.3)))
	# Zuschauergruppen am Zaun
	for t in 46:
		var i := T.idx_at(rng.randf_range(350.0, 1430.0))
		var side := -1.0 if t % 2 == 0 else 1.0
		if not bnd(i, side) in ["zaun", "feld"]:
			continue
		var n := T.normal_at(i) * side
		var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
		for q in 5:
			var p := T.P[i] + n * (wand(T, i, side) + rng.randf_range(1.1, 2.0)) + f * (q - 2) * 0.95
			if D.road_clear(p) > 0.6 and absf(_tief(p) - T.H[i]) < 0.8:
				_dorf_fan(p, _tief(p), n)


## Tannenwald an den Hängen, Laubbäume und Blumen auf den Wiesen
func _wald() -> void:
	var bb := T.bounds().grow(330.0)
	for t in 21000:
		var p := Vector2(rng.randf_range(bb.position.x, bb.end.x), rng.randf_range(bb.position.y, bb.end.y))
		var fern := S.dist_at(p.x, p.y)
		var d := D.road_clear(p)
		if d < 5.0 or not D._free(p, 1.8, 0.0) or _see_abstand(p) < 6.0:
			continue
		var h := _tief(p)
		var st := _steil(p)
		var r := rng.randf()
		if st > 5.0:
			if st < 7.0 and r < 0.3:       # Krüppeltannen und Blöcke im Steilhang
				if r < 0.2:
					put("tanne%d" % (t % 3), F.tanne(t % 3), xf(p, h - 0.7, r * 60.0, rng.randf_range(0.5, 0.95)))
				else:
					put("bfels%d" % (t % 3), F.felsen(t % 3), xf(p, h - 1.0, r * 60.0, rng.randf_range(1.2, 2.6)))
			continue
		var wald := holz_nz.get_noise_2d(p.x, p.y) + clampf((h - 14.0) * 0.012, -0.15, 0.4) + (0.12 if fern > 60.0 else -0.1)
		if wald > 0.06:
			var v := 3 if r > 0.9 else t % 3
			put("tanne%d" % v, F.tanne(v), xf(p, h, r * 80.0, rng.randf_range(0.85, 1.4)))
			if d < 14.0:
				Solids.post(race, Vector3(p.x, h, p.y), 0.4, 6.0)
			D.placed.append([p, 0.7])
		elif r < 0.05 and st < 2.5:
			put("lbaum%d" % (t % 4), F.laubbaum(t % 4), xf(p, h, r * 900.0, rng.randf_range(0.85, 1.25)))
			D.placed.append([p, 2.4])
			if d < 14.0:
				Solids.post(race, Vector3(p.x, h, p.y), 0.4, 5.0)
		elif r < 0.34 and fern < 100.0:
			var v := int(clampf((holz_nz.get_noise_2d(p.x * 3.0, p.y * 3.0) + 0.6) * 3.4, 0.0, 3.0))
			put("blumen%d" % v, F.blumen(v), xf(p, h, r * 80.0, rng.randf_range(1.2, 2.0)), Color(0, 0, 0, 0), null, false, 170.0)
		elif r < 0.37:
			put("busch1", StilNatur.busch(1), xf(p, h - 0.1, r * 80.0, rng.randf_range(0.8, 1.5)))
		elif r < 0.385:
			put("bfels%d" % (t % 3), F.felsen(t % 3), xf(p, h - 0.4, r * 60.0, rng.randf_range(0.6, 1.6)))


func _luft() -> void:
	for k in 9:
		var i := T.idx_at(rng.randf_range(400.0, 1500.0))
		var p := T.P[i] + Vector2(rng.randf_range(-50, 50), rng.randf_range(-50, 50))
		put("adler", F.adler(), xf(p, T.H[i] + rng.randf_range(17.0, 34.0), 0.0, rng.randf_range(1.5, 2.0)), Color(rng.randf(), rng.randf_range(12.0, 30.0), rng.randf_range(0.16, 0.3), 0), Stil.tier_mat("bd_adler", 1, {"schlag": 2.4}), true)
	for k in 7:
		var p := Vector2(rng.randf_range(-60, 460), rng.randf_range(20, 330))
		put("gleitschirm", F.gleitschirm(), xf(p, rng.randf_range(38, 78), rng.randf() * TAU, 1.2), Color(rng.randf(), 26.0, 1.0, rng.randf()), Stil.leben_mat(7))
	for k in 7:
		var p := Vector2(rng.randf_range(-220, 620), rng.randf_range(-230, 480))
		put("ballon", StilNatur.ballon(), xf(p, rng.randf_range(55, 110), rng.randf() * TAU, rng.randf_range(1.2, 1.9)), Color(rng.randf(), 12.0, 1.0, rng.randf()), Stil.leben_mat(7))
