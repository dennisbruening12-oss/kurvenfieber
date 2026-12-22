extends StilKulisse
## Felsenschlucht im stilisierten Look: enge Canyons mit geschichteten Klippen und Felsbögen, Westernstadt am Start,
## Saurierskelett, Fluss-Schlucht mit Wasserfällen und Dampfzug unter der Kanone, Kristallmine im Tunnel,
## Steppe mit Wildpferden und Oase. Bauteile: schlucht_teile.gd, Farben/Schichten: shaders/stil/schlucht.gdshader.
## Alles hier ist nur Optik; die Fahrlogik (Wände, Höhen der Fahrbahn) bleibt unverändert.

const Teile := preload("res://scripts/stil/schlucht_teile.gd")

# ---------- Landschaftsplan (Welt x/z in m) ----------
const FLUSS: Array[Vector2] = [Vector2(318, 232), Vector2(395, 243), Vector2(475, 237), Vector2(560, 246), Vector2(660, 288), Vector2(780, 268), Vector2(920, 300)]
const FLUSS_Y := -20.5          # Wasserspiegel
const FLUSS_BETT := -25.0
const SPALT := [Vector2(262, 372), Vector2(237, 402), Vector2(212, 436), Vector2(196, 470)]   # Bachspalte unter dem Sprung bei m 1175
const SPALT_Y := -13.0
const GLEIS_X := 534.0
const GLEIS_Z := Vector2(-40.0, 500.0)
const GLEIS_Y := 15.4
const STEPPE := Vector2(12, 238)      # Mitte der offenen Ebene in der Runde
const STEPPE_R := Vector2(150, 118)
const STEPPE_Y := 3.0
const TEICH := Vector2(-62, 236)
const TEICH_R := 19.0
const TEICH_Y := 2.1
## freie, flache Stellen: [Mitte, Radius]
const LICHTUNG := [[Vector2(196, 24), 26.0], [Vector2(206, 60), 20.0]]

static var _n1: FastNoiseLite
static var _n2: FastNoiseLite

var leben := {}      # Schlüssel -> [Mesh, Art, Items, Rand]
var lichter := 0


# =====================================================================
#                    Gelände (Aufruf aus scenery.gd)
# =====================================================================
static func _linie(p: Vector2, l: Array) -> float:
	var best := 1e9
	for i in l.size() - 1:
		var a: Vector2 = l[i]
		var b: Vector2 = l[i + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_squared_to(a + ab * t))
	return sqrt(best)


static func _fluss_breite(x: float) -> float:
	return 24.0 + 11.0 * (1.0 - smoothstep(40.0, 95.0, absf(x - 485.0)))


## Höhe eines Geländepunkts. d = Abstand zur Fahrbahnmitte, base = Fahrbahnhöhe dort (weiter weg Mittelwert)
static func landschaft(wx: float, wz: float, d: float, base: float) -> float:
	if _n1 == null:
		_n1 = FastNoiseLite.new()
		_n1.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_n1.fractal_octaves = 3
		_n1.frequency = 0.0062
		_n1.seed = 77
		_n2 = FastNoiseLite.new()
		_n2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_n2.fractal_octaves = 2
		_n2.frequency = 0.028
		_n2.seed = 5
	var p := Vector2(wx, wz)
	var e := ((p - STEPPE) / STEPPE_R).length()
	var ebene := 1.0 - smoothstep(0.82, 1.06, e)
	# Tafelland: Stufen mit steilen Kanten. Nah an der Strecke dichter (enge Schlucht), in der Runde offener
	var innen := 1.0 - smoothstep(0.8, 1.1, ((p - Vector2(155, 215)) / Vector2(300, 205)).length())
	var q := _n1.get_noise_2d(wx, wz) * 0.62 + 0.5 + _n2.get_noise_2d(wx, wz) * 0.05
	q += 0.16 * (1.0 - smoothstep(24.0, 48.0, d)) - 0.1 * innen + 0.04 * (1.0 - innen)
	var frei := ebene
	for l: Array in LICHTUNG:
		frei = maxf(frei, 1.0 - smoothstep(float(l[1]) - 6.0, float(l[1]) + 4.0, p.distance_to(l[0])))
	# Westernstadt am Start: flach
	var stadt := smoothstep(-92.0, -80.0, wx) * (1.0 - smoothstep(133.0, 143.0, wx)) * smoothstep(-66.0, -54.0, wz) * (1.0 - smoothstep(46.0, 58.0, wz))
	frei = maxf(frei, stadt)
	q -= frei * 0.9
	var stufen := 7.0 * smoothstep(0.40, 0.435, q) + 8.0 * smoothstep(0.52, 0.555, q) + 11.0 * smoothstep(0.63, 0.67, q) + 16.0 * smoothstep(0.75, 0.80, q)
	stufen += 26.0 * smoothstep(120.0, 330.0, d) * smoothstep(0.45, 0.6, q)
	var r := smoothstep(14.0, 17.6, d)      # Raster 2,5 m: früher ansteigend stünden Zacken vor der Klippe
	var h := base + r * (stufen + 0.35 + (_n2.get_noise_2d(wx * 0.8, wz * 0.8) + 0.3) * 1.3 * (1.0 - frei)) - 0.12
	h = lerpf(h, STEPPE_Y, ebene * smoothstep(14.0, 42.0, d))
	var dt := p.distance_to(TEICH)
	if dt < TEICH_R + 8.0:
		h = lerpf(TEICH_Y - 2.4, h, smoothstep(TEICH_R - 9.0, TEICH_R + 3.0, dt))
	# Bahndamm und Einschnitt
	var gx := absf(wx - GLEIS_X)
	if gx < 60.0 and wz > GLEIS_Z.x - 20.0 and wz < GLEIS_Z.y + 20.0:
		var damm := GLEIS_Y - 0.75
		h = clampf(h, damm - maxf(0.0, gx - 3.0) * 0.8, damm + maxf(0.0, gx - 4.5) * 1.5)
	# Fluss-Schlucht: zwei Wandstufen, senkrechte Kanten
	if wx > 270.0:
		var a := _linie(p, FLUSS) + _n2.get_noise_2d(wx * 1.4, wz * 1.4) * 4.0
		var w := _fluss_breite(wx)
		if a < w + 22.0:
			var ob := maxf(h, base - 1.0) if d < 20.0 else h
			var sims := lerpf(FLUSS_Y, ob, 0.45)
			h = lerpf(FLUSS_BETT, sims, smoothstep(w - 7.0, w - 1.0, a))
			h = lerpf(h, ob, smoothstep(w + 2.5, w + 7.0, a))
	elif wx > 170.0 and wz > 350.0:
		var a := _linie(p, SPALT) + _n2.get_noise_2d(wx * 2.0, wz * 2.0) * 1.2
		if a < 14.0:
			h = lerpf(SPALT_Y - 2.0, h, smoothstep(5.0, 8.6, a))
	return h


# =====================================================================
#                        Farben und Licht
# =====================================================================
static func stil() -> Dictionary:
	Teile._cache.clear()      # Formen merken sich ihr Material: beim Streckenwechsel neu bauen
	return {
		"pal": {
			"wand": ["e8b06a", "d9705a", "f3dcae", "7fb0a8", "e2c26a", "c98a6a", "a9b87a", "f0c9a0"],
			"akzent": ["1fa6a8", "d5373d", "ffc23a", "3f6fb8", "4f9a5c", "b45cff", "ff8a3d", "fff1d8"],
			"holz": "b98250", "stein": "e8b084",
		},
		"geh": 2.4,
		"strasse": {"belag": Color("8a7076"), "belag2": Color("9c7f7e"), "linie": Color("fff0d8"), "linie_mitte": Color("ffc23a")},
		"boden": {"sand_a": Color("fcc67c"), "sand_b": Color("e89a56"), "fels": Color("e2955c"), "beton": Color("d9a27a"),
			"holz_a": Color("c48a58"), "holz_b": Color("9a6238"), "pflaster_a": Color("e8b084"), "pflaster_b": Color("cf8a60")},
		"himmel": {
			"tag": {"oben": Color("0f6fc4"), "mitte": Color("4cc0ea"), "rand": Color("ffe6bf"), "wolke": Color("fffaf0"), "wolke_s": Color("e8b9a8"), "menge": 0.42, "dunst": Color("ffd9b0")},
			"abend": {"oben": Color("3a3a9a"), "mitte": Color("e8688a"), "rand": Color("ffbf6a"), "wolke": Color("ffd0a0"), "wolke_s": Color("b04a80"), "dunst": Color("ff9f78")},
			"nacht": {"oben": Color("0a1040"), "mitte": Color("2a2f7a"), "rand": Color("b8608a"), "wolke": Color("7a5aa8"), "wolke_s": Color("2c2a62"), "dunst": Color("5a4488")},
		},
		"env": {"fog_depth_begin": 130.0, "fog_density": 0.62},
		"gelaende_mat": func() -> Material: return Teile.fels_mat("boden"),
		"sockel_mat": func() -> Material: return Teile.fels_mat(),
		"einschnitt": 5.0,      # senkrechte Schluchtwände, davor stehen die Klippen
		"lade": {
			"tipps": ["Im Treibsand sinkst du ein. Der Felssims daneben ist schmal, aber trocken.", "Die Kanone schießt dich über die Schlucht. Schau nach unten: Dort fährt der Dampfzug.", "In der Kristallmine wird es eng. Wer innen bleibt, spart Zeit."],
			"farbe": ["5a1f2a", "ffc23a"],
		},
	}


# =====================================================================
#                             Aufbau
# =====================================================================
func _strecke() -> void:
	rng.seed = 1848
	for g in ["bounds_fels", "bounds_zaun"]:
		D._hide(g)
	_westernstadt()
	_felsboegen()
	_felsklippen(T)
	for b: Track in T.branches:
		_felsklippen(b)
	_saurier()
	_treibsand()
	_mine()
	_fluss()
	_bahn()
	_kanone()
	_tafelberge()
	_steppe()
	_wildnis()
	_tiere()
	_angleichen.call_deferred(race)      # Rampen und Fallen entstehen erst nach der Kulisse
	for key in leben:
		var q: Array = leben[key]
		var mi := Stil._multi(race, q[0], q[2], Teile.leben_mat(q[1]))
		mi.extra_cull_margin = q[3]     # Bewegung liegt außerhalb der ruhenden Form
		if q[1] in [2, 6, 7, 9, 10, 11, 12, 13]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 170.0 if q[1] != 6 else 600.0
	var n := 0
	for key in leben:
		n += leben[key][2].size()
	print("STIL Felsenschlucht Tiere/Bewegtes ", n)


## art = Bewegung im Shader leben_schlucht, rand = wie weit sich das Teil von seinem Platz entfernt
func tier(key: String, mesh: Mesh, art: int, lage: Transform3D, daten: Color, rand: float) -> void:
	var kk := "%s|%d|%d" % [key, floori(lage.origin.x / 110.0), floori(lage.origin.z / 110.0)]
	if not leben.has(kk):
		leben[kk] = [mesh, art, [], rand]
	leben[kk][2].append([lage, daten])


func h(p: Vector2) -> float:
	return S.height(p.x, p.y)


func _dir(s: float) -> Vector2:
	var i := T.idx_at(fposmod(s, T.L))
	return Vector2(cos(T.TA[i]), sin(T.TA[i]))


func _licht(p: Vector3, c: Color, e: float, r: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.position = p
	l.distance_fade_enabled = true
	l.distance_fade_begin = 90.0
	l.distance_fade_length = 30.0
	l.add_to_group("dressing")
	race.add_child(l)
	lichter += 1


func _cowboy(p: Vector2, y: float, weg: Vector2) -> void:
	var v := rng.randi() % 4
	put("cowboy%d" % v, Teile.cowboy(v), xf_n(p, y, weg, Vector3.ONE * rng.randf_range(0.98, 1.14)), Color(rng.randf(), 1.0, rng.randf_range(0.7, 1.2), rng.randf()), Stil.leben_mat(6), false, 260.0)


# ---------- Westernstadt ----------
func _in_stadt(s: float) -> bool:
	s = fposmod(s, T.L)
	return s < 126.0 or s > T.L - 84.0


func _westernstadt() -> void:
	var n := Vector2(0, 1)      # rechts der Startgeraden (die liegt genau auf der x-Achse)
	var x := -80.0
	var v := 0
	var farben := [Color("e8b06a"), Color("d9705a"), Color("f3dcae"), Color("7fb0a8"), Color("e2c26a"), Color("c98a6a"), Color("a9b87a"), Color("f0c9a0")]
	while x < 124.0:
		var hs := Teile.haus(v % Teile.HAUS_N)
		if x + float(hs.w) > 128.0:
			break
		var c := Vector2(x + float(hs.w) * 0.5, 15.6)
		var lage := xf_n(c, T.H[T.idx_at(fposmod(c.x, T.L))] + 0.15, n)
		var f: Color = farben[(v * 3) % farben.size()]
		put("whaus%d" % (v % Teile.HAUS_N), hs.mesh, lage, Color(f.r, f.g, f.b, (v * 5 % 8 + 0.5) / 8.0))
		Solids.box(race, AABB(Vector3(-hs.w * 0.5, -1, -2.6), Vector3(hs.w, hs.h, hs.d + 2.6)), lage)
		D.placed.append([c + n * 5.0, float(hs.w) * 0.6])
		# Leute auf dem Gehsteig
		for q in 5:
			_cowboy(c + Vector2(rng.randf_range(-0.45, 0.45) * float(hs.w), -rng.randf_range(0.7, 2.1)), lage.origin.y + 0.27, n)
		x += float(hs.w) + (0.5 if v % 4 != 3 else 5.0)
		if v % 4 == 3:       # Gasse mit Heu, Fässern, Wagen
			put("wkram%d" % (v % 3), Teile.kram(v % 3), xf(Vector2(x - 2.6, 17.5), 0.2, 0.4 if v % 3 != 0 else 1.5), akz())
		v += 1
	# zweite Reihe und Straßenzug hinter der Box
	for q: Array in [[-68.0, 34.0, 3], [-50.0, 37.0, 0], [-31.0, 34.0, 6], [-12.0, 38.0, 8], [9.0, 35.0, 2], [30.0, 37.0, 5], [50.0, 34.0, 3], [72.0, 37.0, 0], [94.0, 35.0, 6], [114.0, 36.0, 4],
			[-70.0, -40.0, 0], [-54.0, -43.0, 5], [-37.0, -40.0, 3], [-20.0, -42.0, 2], [-4.0, -40.0, 7], [12.0, -43.0, 0], [28.0, -40.0, 6], [46.0, -42.0, 3], [63.0, -40.0, 8], [80.0, -42.0, 5], [97.0, -34.0, 0], [114.0, -32.0, 2]]:
		var p := Vector2(q[0], q[1])
		var nn := Vector2(0, signf(q[1]))
		if D.road_clear(p) < 4.0 or D.road_clear(p + nn * 8.0) < 2.0:
			continue
		var hs := Teile.haus(q[2])
		var f: Color = farben[int(absf(q[0])) % farben.size()]
		put("whaus%d" % q[2], hs.mesh, xf_n(p, h(p) + 0.2, nn), Color(f.r, f.g, f.b, rng.randf()))
		D.placed.append([p + nn * 5.0, 7.0])
	# Zaun an der Streckenwand
	x = -82.0
	while x < 126.0:
		put("wkram7", Teile.kram(7), xf(Vector2(x, 11.25), T.H[T.idx_at(fposmod(x, T.L))], 0.0))
		x += 4.0
	x = 101.0
	while x < 126.0:
		put("wkram7", Teile.kram(7), xf(Vector2(x, -11.25), T.H[T.idx_at(x)], 0.0))
		if int(x) % 3 == 0:
			_cowboy(Vector2(x, -12.6), T.H[T.idx_at(x)], Vector2(0, -1))
		x += 4.0
	# Wasserturm, Windräder
	for q: Array in [[Vector2(116, -18), 0.0], [Vector2(-74, 26), 0.4]]:
		if D.road_clear(q[0]) > 3.0:
			put("wturm", Teile.wasserturm(), xf_n(q[0], h(q[0]) + 0.1, Vector2(0, signf(q[0].y))))
			D.placed.append([q[0], 3.5])
	for q: Vector2 in [Vector2(104, 26), Vector2(-40, 29), Vector2(88, -52), Vector2(-86, -30), Vector2(20, 47), Vector2(-20, 170), Vector2(70, 300)]:
		_windrad(q, 1.15)
	# Wimpel über der Hauptstraße
	for xx: float in [22.0, 46.0, 70.0, 94.0, 116.0, -22.0, -44.0, -66.0]:
		var i := T.idx_at(fposmod(xx, T.L))
		put("wimpelw", StilNatur.wimpel(29.0, Stil.nacht), xf_n(T.P[i], T.H[i] + 8.0, Vector2(1, 0)))
	for q: Vector2 in [Vector2(-88, 13.5), Vector2(129, 13.8)]:
		put("wkram4", Teile.kram(4), xf_n(q, h(q), Vector2(1, 0)))


func _windrad(p: Vector2, s: float) -> void:
	if D.road_clear(p) < 3.0 or not D._free(p, 1.6, 0.0):
		return
	var yaw := rng.randf_range(-0.6, 0.6)
	var lage := xf(p, h(p), yaw, s)
	put("windturm", Teile.windrad(0), lage)
	tier("windfluegel", Teile.windrad(1), 8, lage, Color(rng.randf(), 11.0, rng.randf_range(1.2, 2.2), 0), 4.0)
	D.placed.append([p, 2.2])


# ---------- Klippen entlang der Streckenwand ----------
const STUFEN := 8
func _felsklippen(p: Track) -> void:
	var last := p.N if p.closed else p.N - 1
	for side: float in [-1.0, 1.0]:
		var lauf: Array = []
		for i in last + 1:
			var ii := i % p.N
			var bt: String = p.BL[ii] if side < 0.0 else p.BR[ii]
			var w: float = p.WL[ii] if side < 0.0 else p.WR[ii]
			var ok := i < last and bt == "fels" and w > 0.0 and not p.TUNNEL[ii] and not p.GAP[ii] and not p.wall_hidden(ii, side) and not Scenery.pit_zone(p, ii, side)
			if ok and p == T and _in_stadt(p.SS[ii]):
				ok = false
			var o := 0.0
			if ok:
				o = _platz(p, ii, side, w)
				ok = o > 0.9
			if ok:
				lauf.append([p.P[ii], p.normal_at(ii) * side, p.H[ii], w, o, p.SS[ii]])
			if (not ok or i == last) and not lauf.is_empty():
				if lauf.size() > 2:
					_klippe_bauen(lauf, side)
				lauf = []


## Wie weit darf die Klippe nach hinten ausgreifen, ohne eine andere Fahrbahn zu berühren?
func _platz(p: Track, i: int, side: float, w: float) -> float:
	var n := p.normal_at(i) * side
	var o := 0.0
	for t: float in [0.8, 1.6, 2.6, 3.8, 5.0, 6.4, 7.8]:
		if D.road_clear(p.P[i] + n * (w + t)) < t * 0.62 - 0.75:
			break
		o = t
	return o


func _klippe_bauen(roh: Array, side: float) -> void:
	# Platz, Lage und Wandhöhe entlang der Strecke glätten, dann auf 1,25 m verfeinern
	var n := roh.size()
	var ziel := PackedFloat32Array()
	for q: Array in roh:
		var a: Vector2 = q[0] + (q[1] as Vector2) * (float(q[3]) + float(q[4]) + 1.0)
		var b: Vector2 = q[0] + (q[1] as Vector2) * (float(q[3]) + float(q[4]) + 3.5)
		ziel.append(maxf(h(a), h(b)) - float(q[2]))
	var st: Array = []
	for i in n:
		var o := 0.0
		var z := 0.0
		var c := 0
		for k in range(-3, 4):
			var j := clampi(i + k, 0, n - 1)
			o += roh[j][4]
			z += ziel[j]
			c += 1
		st.append([roh[i][0], roh[i][1], roh[i][2], roh[i][3], minf(o / c, float(roh[i][4]) + 0.8), clampf(z / c, 0.0, 60.0), roh[i][5]])
	var fein: Array = []
	for i in n - 1:
		for q in 2:
			var t := q * 0.5
			var a: Array = st[i]
			var b: Array = st[i + 1]
			if (a[0] as Vector2).distance_to(b[0]) > 6.0:
				continue
			fein.append([(a[0] as Vector2).lerp(b[0], t), (a[1] as Vector2).lerp(b[1], t).normalized(), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t), lerpf(a[4], b[4], t), lerpf(a[5], b[5], t), lerpf(a[6], b[6], t)])
	fein.append(st[n - 1])
	var nz := FastNoiseLite.new()
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.seed = 12 + int(side)
	nz.frequency = 0.05
	var reihen: Array = []
	for i in fein.size():
		var q: Array = fein[i]
		var u: float = q[6]
		var hz: float = q[5]
		var o: float = q[4]
		var ende := clampf(minf(i, fein.size() - 1 - i) / 5.0, 0.0, 1.0)      # Enden laufen in Brocken aus
		var hoch := maxf(hz + 0.35, 1.05 + 0.9 * (nz.get_noise_2d(u * 1.6, 40.0) + 0.45))
		var stark := clampf(hoch / 7.0, 0.22, 1.0)
		# senkrechte Pfeiler und Kamine
		var pf := absf(nz.get_noise_2d(u * 1.5, 3.0)) * 2.0
		var kamin := smoothstep(0.12, 0.0, absf(nz.get_noise_2d(u * 0.8, 90.0))) * 1.6
		var zeile: Array[Vector3] = []
		var P: Vector2 = q[0]
		var N: Vector2 = q[1]
		var basis: float = q[3] + 0.3
		var pt := func(off: float, y: float) -> Vector3:
			var c := P + N * (basis + clampf(off, 0.0, maxf(o, 0.6)))
			return Vector3(c.x, y, c.y)
		zeile.append(pt.call(0.0, float(q[2]) - 1.2))
		for k in STUFEN:
			# ungleich hohe Stufen, deren Kanten auf und ab wandern
			var t0 := clampf((k + (0.0 if k == 0 else nz.get_noise_2d(u * 0.35, k * 53.0) * 1.1)) / STUFEN, 0.0, 1.0)
			var t1 := clampf((k + 0.93 + (0.0 if k == STUFEN - 1 else nz.get_noise_2d(u * 0.35, (k + 1) * 53.0) * 1.1)) / STUFEN, t0 + 0.01, 1.0)
			var sims := nz.get_noise_2d(u * 0.55 + k * 31.0, k * 17.0) * 1.5
			var grund := t0 * o * 0.42 * clampf((hoch - 1.5) / 6.0, 0.0, 1.0) + (0.5 + pf * 0.75 + kamin + sims * 0.8) * stark * minf(1.0, o / 3.0) + 0.1 * nz.get_noise_2d(u * 6.0, k * 9.0)
			# Schutt am Fuß tritt vor
			if k == 0:
				grund *= 0.35
			var yy := float(q[2]) - 0.3
			var hh := hoch * lerpf(0.55, 1.0, ende)
			zeile.append(pt.call(grund + 0.16 * stark, yy + hh * t0 + 0.02))
			zeile.append(pt.call(grund - 0.12 * stark, yy + hh * t1))
		var top := zeile[-1].y
		var c1: Vector2 = P + N * (basis + maxf(o, 0.9) * 0.75)
		zeile.append(Vector3(c1.x, maxf(top + 0.12, h(c1) + 0.05), c1.y))
		var c2: Vector2 = P + N * (basis + maxf(o, 0.9) + 1.6)
		zeile.append(Vector3(c2.x, minf(h(c2) - 0.5, top + 1.5), c2.y))
		reihen.append([zeile, N])
	# in Abschnitte teilen, damit nur Sichtbares gezeichnet wird
	var a := 0
	while a < reihen.size() - 1:
		var e := mini(a + 36, reihen.size() - 1)
		if reihen.size() - 1 - e < 10:
			e = reihen.size() - 1
		_netz(reihen, a, e)
		a = e
	_klippen_leben(fein, side)


func _netz(reihen: Array, von: int, bis: int) -> void:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var idx := PackedInt32Array()
	var zahl: int = reihen[0][0].size()
	for k in zahl - 1:
		var start := v.size()
		for i in range(von, bis + 1):
			var z: Array = reihen[i][0]
			var l: Array = reihen[maxi(i - 1, 0)][0]
			var r: Array = reihen[mini(i + 1, reihen.size() - 1)][0]
			var N: Vector2 = reihen[i][1]
			var hin := Vector3(-N.x, 0.8, -N.y)
			var g: Vector3 = ((r[k] as Vector3) + r[k + 1] - l[k] - l[k + 1]).cross((z[k + 1] as Vector3) - z[k])
			if g.length_squared() < 1e-9:
				g = hin
			if g.dot(hin) < 0.0:
				g = -g
			g = g.normalized()
			v.append(z[k])
			v.append(z[k + 1])
			nn.append(g)
			nn.append(g)
		for i in bis - von:
			var a := start + i * 2
			idx.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = Teile.fels_mat("klippe")
	mi.add_to_group("dressing")
	race.add_child(mi)


## Bewuchs auf den Kanten, Geröll am Fuß
func _klippen_leben(fein: Array, _side: float) -> void:
	var i := 2
	while i < fein.size() - 2:
		var q: Array = fein[i]
		i += 1 + rng.randi() % 4
		var N: Vector2 = q[1]
		var o: float = q[4]
		var p: Vector2 = (q[0] as Vector2) + N * (float(q[3]) + 0.3 + o + rng.randf_range(1.2, 4.0))
		if D.road_clear(p) < 1.6 or not D._free(p, 1.0, 0.0):
			continue
		var y := h(p)
		var r := rng.randf()
		var g := rng.randf_range(0.8, 1.3)
		if absf(h(p + N * 1.5) - y) > 1.6:
			put("brocken%d" % (i % 4), Teile.brocken(i % 4), xf(p, y, r * 60.0, g * 0.9))
		elif r < 0.2:
			put("sag%d" % (i % 4), Teile.saguaro(i % 4), xf(p, y, r * 60.0, g * 0.85), Color(0, 0, 0, 0))
		elif r < 0.38:
			put("ohr%d" % (i % 2), Teile.ohrenkaktus(i % 2), xf(p, y, r * 60.0, g * 1.2))
		elif r < 0.72:
			put("strauch%d" % (i % 3), Teile.strauch(i % 3), xf(p, y - 0.05, r * 60.0, g * 1.5), Color(0, 0, 0, 0), null, false, 180.0)
		elif r < 0.8:
			put("kugelk", Teile.kugelkaktus(), xf(p, y, r * 60.0, g))
		else:
			put("brocken%d" % (i % 4), Teile.brocken(i % 4), xf(p, y, r * 60.0, g * 0.8))


# ---------- Felsbögen über der Straße ----------
func _felsboegen() -> void:
	for q: Array in [[158.0, 1], [166.0, 0], [286.0, 0], [452.0, 3], [522.0, 0], [622.0, 2], [634.0, 1], [1236.0, 1], [1335.0, 2], [1424.0, 3], [1560.0, 0], [1668.0, 1], [1738.0, 3], [1868.0, 0], [1962.0, 2], [2040.0, 1], [2050.0, 0]]:
		var i := T.idx_at(q[0])
		if T.TUNNEL[i] or T.GAP[i]:
			continue
		var f := _dir(q[0])
		var spiegel := 1.0 if int(q[0]) % 2 == 0 else -1.0
		put("fbogen%d" % q[1], Teile.felsbogen(q[1]), xf_n(T.P[i], T.H[i] - 0.4, f * spiegel))
		for sd: float in [-1.0, 1.0]:
			D.placed.append([T.P[i] + T.normal_at(i) * sd * 16.0, 4.5])
		if q[1] == 1:       # Geier sitzen oben
			var n := T.normal_at(i)
			for k in 2:
				var c := T.P[i] + n * (-1.5 + k * 2.6)
				tier("geier_sitzt", Teile.geier(true), 4, xf(c, T.H[i] + 18.35, atan2(f.y, -f.x), 1.5), Color(rng.randf(), 0, 1, 0), 2.0)


# ---------- Saurierskelett ----------
func _saurier() -> void:
	for k in 9:
		var s := 204.0 + k * 4.6
		var i := T.idx_at(s)
		var gr := 0.86 + 0.14 * sin(PI * (k + 1.5) / 10.0)
		var f := _dir(s)
		var z := Vector3(f.x, 0, f.y)
		put("saurier0", Teile.saurier(0), Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z) * Basis.from_scale(Vector3(1.0, gr, 1.45)), Vector3(T.P[i].x, T.H[i] - 0.3, T.P[i].y)))
	# Schädel neben der Einfahrt, schaut den Fahrern entgegen
	var i := T.idx_at(188.0)
	var n := T.normal_at(i)
	var c := T.P[i] + n * 18.5
	var f := _dir(188.0)
	put("saurier1", Teile.saurier(1), xf_n(c, h(c) - 0.5, (f * 0.75 + n * 0.65).normalized(), Vector3.ONE * 1.25))
	D.placed.append([c, 6.0])
	tier("geier_sitzt", Teile.geier(true), 4, xf(c + n * 1.5, h(c) + 7.9, 2.4, 1.4), Color(0.3, 0, 1, 0), 2.0)
	for k in 6:
		var i2 := T.idx_at(196.0 + k * 1.4)
		var c2 := T.P[i2] + T.normal_at(i2) * (15.6 - k * 0.3)
		put("saurier2", Teile.saurier(2), xf_n(c2, h(c2) + 0.2, _dir(196.0 + k * 1.4), Vector3.ONE * 1.1))
	var c3 := T.P[i] + n * 26.0 + f * 8.0
	put("saurier3", Teile.saurier(3), xf_n(c3, h(c3), f, Vector3.ONE * 1.3))
	D.placed.append([c3, 3.0])


# ---------- Treibsand ----------
func _treibsand() -> void:
	for q: Array in [[281.0, 1.0], [281.0, -1.0]]:
		var i := T.idx_at(q[0])
		var n: Vector2 = T.normal_at(i) * q[1]
		put("wkram9", Teile.kram(9), xf_n(T.P[i] + n * 9.6, T.H[i], _dir(q[0])))
	# versinkender Planwagen und Fässer am Rand
	for q: Array in [[318.0, -9.0, 0, 0.35], [352.0, 9.3, 2, 0.5], [372.0, -9.4, 5, 0.0], [392.0, -9.1, 2, 0.3]]:
		var i := T.idx_at(q[0])
		var p := T.P[i] + T.normal_at(i) * float(q[1])
		var b := Basis(Vector3.UP, -T.TA[i] + 0.2) * Basis(Vector3(0, 0, 1), float(q[3]))
		put("wkram%d" % q[2], Teile.kram(q[2]), Transform3D(b, Vector3(p.x, T.H[i] - (0.75 if q[2] == 0 else 0.3), p.y)), akz())


# ---------- Kristallmine im Tunnel ----------
func _mine() -> void:
	for c in race.get_children():
		if c is MeshInstance3D:
			if c.is_in_group("tunnel") and c.material_override != S._rf_mat:
				c.visible = false      # Betonröhre; die Felswand um das Portal bleibt
			elif c.is_in_group("tunnel"):
				c.material_override = Teile.fels_mat()
			elif c.mesh is BoxMesh and (c.mesh as BoxMesh).size.is_equal_approx(Vector3(2.2, 0.12, 0.35)):
				c.visible = false
	var ids: Array[int] = []
	for i in T.N:
		if T.TUNNEL[i]:
			ids.append(i)
	if ids.size() < 8:
		return
	var nz := FastNoiseLite.new()
	nz.frequency = 0.13
	nz.seed = 8
	var reihen: Array = []
	var KN := 20
	for k in ids.size():
		var i: int = ids[k]
		var rand := clampf(minf(k, ids.size() - 1 - k) / 2.0, 0.0, 1.0)
		var z: Array[Vector3] = []
		for q in KN + 1:
			var a := lerpf(-0.12, PI + 0.12, float(q) / KN)
			var p := Vector2(-cos(a) * 14.4, sin(a) * 9.6)
			p.x = signf(p.x) * pow(absf(p.x) / 14.4, 0.8) * 14.4
			var v := Vector3(p.x, p.y, T.SS[i])
			var g := 1.0 + nz.get_noise_3dv(v) * 0.2 + 0.05 * nz.get_noise_3dv(v * 3.1)
			p *= g
			p = p.lerp(Vector2(-cos(a) * 15.2, sin(a) * 12.6), 1.0 - rand)
			var c := T.P[i] + T.normal_at(i) * p.x
			z.append(Vector3(c.x, T.H[i] + p.y, c.y))
		reihen.append(z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for k in reihen.size() - 1:
		for q in KN:
			for v: Vector3 in [reihen[k][q], reihen[k + 1][q], reihen[k][q + 1], reihen[k][q + 1], reihen[k + 1][q], reihen[k + 1][q + 1]]:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	_flaeche(st.commit(), Teile.fels_mat("hoehle"))
	# Boden der Nischen
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for k in ids.size() - 1:
		for sd: float in [-1.0, 1.0]:
			var e: Array[Vector3] = []
			for i: int in [ids[k], ids[k + 1]]:
				for x: float in [6.8, 17.5]:
					var c := T.P[i] + T.normal_at(i) * sd * x
					e.append(Vector3(c.x, T.H[i] - 0.04, c.y))
			for v: Vector3 in [e[0], e[2], e[1], e[1], e[2], e[3]]:
				st.add_vertex(v)
	_flaeche(st.commit(), Teile.fels_mat("hoehle"))
	# Balken, Laternen, Kristalle, Loren
	var acc := 0.0
	var nr := 0
	for k in range(1, ids.size() - 1):
		var i: int = ids[k]
		acc += T.P[ids[k]].distance_to(T.P[ids[k - 1]])
		var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
		for sd: float in [-1.0, 1.0]:
			var n := T.normal_at(i) * sd
			if sd > 0.0:
				put("minengleis", Teile.gleis(), xf_n(T.P[i] + n * 12.55, T.H[i], f))
			if rng.randf() < 0.8:
				var v := (nr / 2 + (0 if sd < 0.0 else 1) + (1 if rng.randf() < 0.2 else 0)) % 4
				var hoch := rng.randf() < 0.32
				var p := T.P[i] + n * (rng.randf_range(12.4, 13.6) if not hoch else 11.6) + f * rng.randf_range(-1, 1)
				if sd > 0.0 and not hoch:
					p += n * 0.9
				var g := rng.randf_range(0.5, 1.35)
				if hoch:      # aus Wand und Decke wachsend
					var z3 := Vector3(f.x, 0, f.y)
					var achse := (Vector3(-n.x, 0, -n.y) * 0.8 + Vector3(0, -0.8, 0)).normalized()
					var x3 := achse.cross(z3).normalized()
					put("kristall%d" % v, Teile.kristall(v), Transform3D(Basis(x3, achse, x3.cross(achse)) * Basis.from_scale(Vector3.ONE * g), Vector3(p.x, T.H[i] + rng.randf_range(6.6, 7.6), p.y)), Color(0, 0, 0, 0), null, false)
				else:
					put("kristall%d" % v, Teile.kristall(v), xf(p, T.H[i] - 0.1, rng.randf() * TAU, g), Color(0, 0, 0, 0), null, false)
		if acc > 8.6:
			acc = 0.0
			nr += 1
			put("stollen", Teile.stollenrahmen(false), xf_n(T.P[i], T.H[i], f), Color(0, 0, 0, 0), null, false)
			if nr % 2 == 0:
				var sd := 1.0 if nr % 4 == 0 else -1.0
				var p := T.P[i] + T.normal_at(i) * sd * 10.0
				_licht(Vector3(p.x, T.H[i] + 3.0, p.y), [Color("b45cff"), Color("2fd8e0"), Color("ff5fa8"), Color("ffb52e")][(nr / 2) % 4], 5.0, 17.0)
			if nr % 3 == 1:
				put("wkram6", Teile.kram(6), xf_n(T.P[i] + T.normal_at(i) * 12.55 + f * 3.0, T.H[i] + 0.18, Vector2(-f.y, f.x)))
			for q in 3:
				var p := T.P[i] + f * rng.randf_range(-4, 4)
				tier("fledermaus", Teile.fledermaus(), 10, xf(p, T.H[i] + 6.0, 0.0, 1.5), Color(rng.randf(), rng.randf_range(3.0, 7.0), rng.randf_range(0.9, 1.6), 0), 10.0)
	for e: Array in [[ids[0], -1.0], [ids[-1], 1.0]]:
		var i: int = e[0]
		var f := Vector2(cos(T.TA[i]), sin(T.TA[i])) * float(e[1])
		put("stollenportal", Teile.stollenrahmen(true), xf_n(T.P[i] + f * 0.8, T.H[i], -f))
		var q := T.P[i] + f * 5.0 + Vector2(-f.y, f.x) * 21.0
		if D.road_clear(q) > 3.0:
			put("wkram8", Teile.kram(8), xf_n(q, h(q), -f), Color("c4553a"))
			D.placed.append([q, 5.0])
	_portalwangen(ids[0], -1.0)
	_portalwangen(ids[-1], 1.0)
	# Kristalle auch vor den Portalen
	for s: float in [T.SS[ids[0]] - 5.0, T.SS[ids[0]] - 11.0, T.SS[ids[-1]] + 5.0, T.SS[ids[-1]] + 10.0]:
		var i := T.idx_at(s)
		for sd: float in [-1.0, 1.0]:
			put("kristall%d" % (int(s) % 4), Teile.kristall(int(s) % 4), xf(T.P[i] + T.normal_at(i) * sd * 11.4, T.H[i] - 0.1, s, 0.9))


## Felswangen neben dem Stollenmund: schließen die Lücke zwischen Portal, Gelände und Klippe
func _portalwangen(i0: int, richtung: float) -> void:
	var nz := FastNoiseLite.new()
	nz.frequency = 0.11
	for sd: float in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		var netz: Array = []
		for k in 8:
			var i := T.idx_at(fposmod(T.SS[i0] + richtung * (k * 1.8 - 2.0), T.L))
			var z: Array[Vector3] = []
			for q in 7:
				var y := q * 1.9 - 1.6
				var x := 13.6 + maxf(0.0, k - 1) * 0.35 + q * 0.12 + nz.get_noise_2d(k * 7.0 + sd * 40.0, q * 9.0) * 1.1
				var c := T.P[i] + T.normal_at(i) * sd * x
				z.append(Vector3(c.x, T.H[i] + y, c.y))
			netz.append(z)
		for k in 7:
			for q in 6:
				for v: Vector3 in [netz[k][q], netz[k + 1][q], netz[k][q + 1], netz[k][q + 1], netz[k + 1][q], netz[k + 1][q + 1]]:
					st.add_vertex(v)
		st.index()
		st.generate_normals()
		_flaeche(st.commit(), Teile.fels_mat("klippe"))


## Was die Fahrlogik an Grundkörpern mitbringt (Dammseiten, Sprungschanze, Felsbrocken), bekommt den Fels der Schlucht
static func _angleichen(race: Node3D) -> void:
	for c: MeshInstance3D in race.find_children("*", "MeshInstance3D", true, false):
		if c.is_in_group("stil") or c.mesh == null:
			continue
		var m: Material = c.material_override if c.material_override != null else (c.mesh.surface_get_material(0) if c.mesh.get_surface_count() > 0 else null)
		if not m is StandardMaterial3D:
			continue
		var tex: Texture2D = (m as StandardMaterial3D).albedo_texture
		var pfad := tex.resource_path if tex != null else ""
		if c.is_in_group("skirts") or pfad.contains("rock") or (c.is_in_group("jump_ramp") and pfad.contains("concrete")):
			c.material_override = Teile.fels_mat("klippe")
		elif c.mesh is PlaneMesh and c.position.y < -40.0:
			c.material_override = Teile.fels_mat("boden")


func _flaeche(m: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.add_to_group("dressing")
	race.add_child(mi)
	return mi


# ---------- Fluss, Wasserfälle, Hängebrücke ----------
func _wasserband(l: Array, breite: float, y: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in l.size() - 1:
		var a: Vector2 = l[i]
		var b: Vector2 = l[i + 1]
		var da: Vector2 = (b - (l[maxi(i - 1, 0)] as Vector2)).normalized().orthogonal() * breite
		var db: Vector2 = ((l[mini(i + 2, l.size() - 1)] as Vector2) - a).normalized().orthogonal() * breite
		if i == 0:
			a -= (b - a).normalized() * breite
		for v: Vector2 in [a - da, b - db, a + da, a + da, b - db, b + db]:
			st.add_vertex(Vector3(v.x, y, v.y))
	var mi := _flaeche(st.commit(), Stil.wasser())
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Wasserfall folgt der Felswand von oben (p) in Richtung r (waagerecht, talwärts) bis zum Wasserspiegel
func _wasserfall(p: Vector2, r: Vector2, breite: float, y1: float, lang: float) -> void:
	var n := 26
	var quer := r.orthogonal()
	var pts: Array[Vector3] = []
	var oben := h(p) + 0.35
	var letzte := oben
	for i in n + 1:
		var c := p + r * lang * i / n
		var y := y1 - 0.5
		for u: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:      # vor jeder Felskante bleiben
			for t: float in [-1.3, 0.0]:
				y = maxf(y, h(c + quer * breite * u + r * t) + 0.7)
		y = minf(y, letzte)
		letzte = y
		pts.append(Vector3(c.x, y, c.y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var q3 := Vector3(quer.x, 0, quer.y) * breite * 0.5
	var weg := 0.0
	for i in n:
		var a := pts[i]
		var b := pts[i + 1]
		var l := a.distance_to(b)
		var nn := (Vector3(r.x, 0, r.y) * 0.8 + Vector3.UP * 0.6).normalized()
		for k in 6:
			var u0 := k / 6.0
			var u1 := (k + 1) / 6.0
			for e: Array in [[a, u0, 0.0], [b, u0, l], [a, u1, 0.0], [a, u1, 0.0], [b, u0, l], [b, u1, l]]:
				st.set_normal(nn)
				st.set_uv(Vector2(e[1], weg + e[2]))
				st.add_vertex((e[0] as Vector3) + q3 * (float(e[1]) * 2.0 - 1.0))
		weg += l
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stil/schlucht_fall.gdshader")
	m.set_shader_parameter("noise_a", Stil.rausch())
	m.set_shader_parameter("nacht", 1.0 if Stil.nacht else 0.0)
	m.set_shader_parameter("hoehe", weg)
	var mi := _flaeche(st.commit(), m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Fußpunkt suchen, Gischt
	var fuss := pts[n]
	for v in pts:
		if v.y < y1 + 1.0:
			fuss = v
			break
	for k in int(breite * 2.2):
		var c := fuss + q3 * rng.randf_range(-1.1, 1.1) + Vector3(r.x, 0, r.y) * rng.randf_range(-0.5, 3.0)
		tier("gischt", Teile.rauch(), 13, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.7, 1.5)), Vector3(c.x, y1, c.z)), Color(rng.randf(), rng.randf_range(2.0, 5.0), 1, 0), 8.0)


func _fluss() -> void:
	_wasserband(FLUSS, 46.0, FLUSS_Y)
	_wasserband(SPALT, 9.0, SPALT_Y)
	var w := _fluss_breite(475.0)
	# Fernseite links und rechts der Landung, Kopf der Schlucht im Westen, weitere flussabwärts
	_wasserfall(Vector2(443, 241 + w + 9.0), Vector2(0, -1), 13.0, FLUSS_Y, 22.0)
	_wasserfall(Vector2(503, 239 + w + 9.0), Vector2(0, -1), 11.0, FLUSS_Y, 22.0)
	_wasserfall(Vector2(318 - 24.0 - 9.0, 228), Vector2(1, 0.08).normalized(), 20.0, FLUSS_Y, 22.0)
	_wasserfall(Vector2(592, 259 + 24.0 + 12.0), Vector2(0.25, -1).normalized(), 12.0, FLUSS_Y, 24.0)
	_wasserfall(Vector2(420, 240 - 27.0 - 10.0), Vector2(0, 1), 9.0, FLUSS_Y, 22.0)
	# Felsen im Fluss
	for t in 90:
		var x := rng.randf_range(310, 690)
		var k := 0
		while k < FLUSS.size() - 2 and FLUSS[k + 1].x < x:
			k += 1
		var c := FLUSS[k].lerp(FLUSS[k + 1], clampf((x - FLUSS[k].x) / (FLUSS[k + 1].x - FLUSS[k].x), 0, 1))
		var p := c + Vector2(0, rng.randf_range(-1, 1) * _fluss_breite(x) * 0.95)
		var y := h(p)
		if y > FLUSS_Y + 3.0:
			continue
		if t % 9 == 0:
			put("hoodoo%d" % (t % 3), Teile.hoodoo(t % 3), xf(p, maxf(y, FLUSS_Y - 2.0), t, rng.randf_range(1.0, 2.0)))
		else:
			put("brocken%d" % (t % 4), Teile.brocken(t % 4), xf(p, FLUSS_Y - 0.3, t * 2.0, rng.randf_range(0.9, 2.8)))
	_haengebruecke(Vector2(398, 243 - 33.0), Vector2(398, 243 + 33.0))
	for q: Vector2 in [Vector2(250, 384), Vector2(214, 428)]:
		put("brocken1", Teile.brocken(1), xf(q, SPALT_Y, 1.0, 1.6))


func _haengebruecke(a: Vector2, b: Vector2) -> void:
	# Ufer suchen: von der Mitte nach außen, bis das Gelände oben ist
	var m := (a + b) * 0.5
	var r := (b - a).normalized()
	var ya := 0.0
	var enden: Array[Vector2] = []
	for sg: float in [-1.0, 1.0]:
		var t := 14.0
		while t < 60.0 and h(m + r * sg * t) < 4.0:
			t += 1.0
		enden.append(m + r * sg * (t + 1.5))
	a = enden[0]
	b = enden[1]
	ya = h(a) + 0.4
	var yb := h(b) + 0.4
	var st := StilMesh.new()
	var l := a.distance_to(b)
	var n := int(l / 0.55)
	var quer := Vector3(-r.y, 0, r.x)
	var f := func(t: float) -> Vector3:
		var c := a.lerp(b, t)
		return Vector3(c.x, lerpf(ya, yb, t) - sin(PI * t) * l * 0.1, c.y)
	for k in n:
		var t := (k + 0.5) / n
		var p: Vector3 = f.call(t)
		st.set_col(Color("b98250").darkened(0.12 * (k % 3)))
		st.m = Transform3D(Basis(quer, Vector3.UP, quer.cross(Vector3.UP)), p)
		st.box(Vector3.ZERO, Vector3(2.2, 0.1, 0.42), 0.0, true)
		st.m = Transform3D.IDENTITY
		var q: Vector3 = f.call((k + 1.5) / n)
		st.set_col(Color("e8c890"))
		for sg: float in [-1.0, 1.0]:
			st.tube(p + quer * sg * 1.1 + Vector3(0, 1.1, 0), q + quer * sg * 1.1 + Vector3(0, 1.1, 0), 0.06, 0.06, 5, false)
			if k % 3 == 0:
				st.tube(p + quer * sg * 1.1, p + quer * sg * 1.1 + Vector3(0, 1.1, 0), 0.04, 0.04, 4, false)
	st.set_col(Color("9a6238"))
	for t: float in [0.0, 1.0]:
		for sg: float in [-1.0, 1.0]:
			var p: Vector3 = f.call(t)
			st.tube(p + quer * sg * 1.15 - Vector3(0, 1.5, 0), p + quer * sg * 1.15 + Vector3(0, 2.2, 0), 0.2, 0.17, 8)
	put("hbruecke", st.done(), Transform3D.IDENTITY)


# ---------- Dampfzug auf dem Holzviadukt ----------
func _bahn() -> void:
	var z := GLEIS_Z.x
	while z < GLEIS_Z.y:
		var y := minf(h(Vector2(GLEIS_X, z)), h(Vector2(GLEIS_X, z + 4.0)))
		var hh := GLEIS_Y - y
		var stufe := 1.0
		if hh > 2.0:
			stufe = ceilf((hh + 1.0) / 4.0) * 4.0
		put("geruest%d" % int(stufe), Teile.geruest(stufe), Transform3D(Basis.IDENTITY, Vector3(GLEIS_X, GLEIS_Y, z + 4.0)))
		z += 8.0
	# Zug fährt durch, verschwindet an beiden Enden in Tafelbergen
	var lang := GLEIS_Z.y - GLEIS_Z.x + 60.0
	var start := Vector3(GLEIS_X, GLEIS_Y, GLEIS_Z.x - 5.0)
	var tempo := 15.0
	for ph: float in [0.0, 0.5]:
		tier("zug", Teile.zug(), 5, Transform3D(Basis.IDENTITY, start), Color(ph, lang, tempo, 0), lang)
		for k in 14:
			tier("rauch%d" % int(ph * 2.0), Teile.rauch(), 6, Transform3D(Basis.IDENTITY, start + Vector3(0, 4.9, -1.7)), Color(ph, lang, tempo, (k + 0.5) / 14.0), lang)
	for q: Array in [[GLEIS_Z.x - 22.0, 1.55, 1.0], [GLEIS_Z.y + 22.0, 1.7, -1.0]]:
		var p := Vector2(GLEIS_X, q[0])
		put("tafel1", Teile.tafelberg(1), Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(q[1], 1.3, q[1])), Vector3(p.x, 6.0, p.y)))
		D.placed.append([p, 44.0])
		# dunkles Tunnelloch mit Holzrahmen
		var b := StilMesh.new()
		b.set_col(Color("1c1420"))
		b.box(Vector3(0, 2.4, 0.4), Vector3(5.0, 5.6, 1.2))
		b.set_col(Color("b87a48"))
		for sg: float in [-1.0, 1.0]:
			b.box(Vector3(sg * 2.7, 2.4, 0), Vector3(0.6, 6.4, 0.9), 0.06, true)
		b.box(Vector3(0, 5.5, 0), Vector3(7.0, 0.7, 1.0), 0.06, true)
		put("bahntunnel%d" % int(q[2]), b.done(), xf_n(Vector2(GLEIS_X, GLEIS_Z.x + 14.0 if q[2] > 0.0 else GLEIS_Z.y - 14.0), GLEIS_Y - 0.4, Vector2(0, -q[2])))


# ---------- Zirkuskanone ----------
func _kanone() -> void:
	for cn in T.cannons:
		var s0: float = float(cn[2]) - 6.0
		var i := T.idx_at(s0)
		var f := _dir(s0)
		var fwd := Vector3(f.x, 0.22, f.y).normalized()
		var base := Vector3(T.P[i].x, T.H[i] + 4.6, T.P[i].y)
		for c in race.get_children():
			if c is MeshInstance3D and c.position.distance_to(base) < 22.0 and (c.mesh is CylinderMesh or c.mesh is TorusMesh or (c.mesh is BoxMesh and is_equal_approx((c.mesh as BoxMesh).size.x, 2.0) and is_equal_approx((c.mesh as BoxMesh).size.z, 2.0))):
				c.visible = false
			elif c is Label3D and c.text == "KANONE":
				c.visible = false
		put("kanone", Teile.kanone(), Transform3D(race._basis_y_to(fwd), base))
		# Speichenräder, Sockel, Leuchtschild
		var b := StilMesh.new()
		for sg: float in [-1.0, 1.0]:
			var x := sg * 12.4
			for k in 28:
				var a0 := k * TAU / 28
				var a1 := (k + 1) * TAU / 28
				b.set_col(Color("2f9fa8"))
				b.tube(Vector3(x, cos(a0) * 6.2, sin(a0) * 6.2), Vector3(x, cos(a1) * 6.2, sin(a1) * 6.2), 0.55, 0.55, 8, false)
				if k % 2 == 0:
					b.set_col(Color("fff1d8"))
					b.tube(Vector3(x, 0, 0), Vector3(x, cos(a0) * 5.8, sin(a0) * 5.8), 0.24, 0.2, 7, false)
			b.set_col(Color("ffc23a"), StilMesh.LACK)
			b.tube(Vector3(x - sg * 1.6, 0, 0), Vector3(x + sg * 0.9, 0, 0), 1.1, 0.9, 14)
			b.set_col(Color("9a6238"))
			b.box(Vector3(sg * 11.2, -5.6, 0), Vector3(1.4, 6.5, 13.0), 0.1)
		b.set_col(Color("3c2a30"))
		b.box(Vector3(0, 12.6, -5.4), Vector3(12.0, 3.4, 0.5), 0.15, true)
		for sg: float in [-1.0, 1.0]:
			b.box(Vector3(sg * 4.5, 10.4, -5.3), Vector3(0.5, 2.6, 0.5), 0.05)
		b.set_col(Color("ffc23a"), StilMesh.NEON, 2.0)
		StilHaus.schrift(b, "KANONE", Vector3(0, 12.6, -5.72), 2.5)
		for k in 22:
			for y: float in [11.15, 14.05]:
				b.set_col(Color("fff0c0") if k % 2 == 0 else Color("ff5a3a"), StilMesh.NEON, 3.0)
				b.ball(Vector3(-5.7 + k * 0.543, y, -5.75), Vector3.ONE * 0.15, 6, 4)
		put("kanone2", b.done(), xf_n(T.P[i], base.y - 1.0, f))


# ---------- Tafelberge und Säulen ----------
func _tafelberge() -> void:
	# feste Blickpunkte
	for q: Array in [[Vector2(178, 232), 0, 0.95], [Vector2(214, 300), 4, 1.1], [Vector2(118, 322), 2, 0.8], [Vector2(150, 150), 3, 1.0], [Vector2(255, 268), 5, 1.0], [Vector2(365, 160), 2, 0.8], [Vector2(400, 305), 3, 1.1], [Vector2(340, 300), 1, 0.7], [Vector2(-58, 316), 4, 0.8]]:
		_berg(q[0], q[1], q[2], 0.0)
	var bb := T.bounds().grow(400.0)
	var n := 0
	for t in 1500:
		var p := Vector2(rng.randf_range(bb.position.x, bb.end.x), rng.randf_range(bb.position.y, bb.end.y))
		var v := rng.randi() % 6
		var weit := D.road_dist(p)
		if weit > 1e4:
			weit = S.dist_at(p.x, p.y)
			if weit > 1e4:
				weit = 200.0
		var g := rng.randf_range(0.8, 1.35) if weit < 150.0 else rng.randf_range(1.4, 2.6)
		if _berg(p, v, g, 20.0):
			n += 1
			if n > 58:
				break
	for t in 900:
		var p := Vector2(rng.randf_range(bb.position.x + 280, bb.end.x - 280), rng.randf_range(bb.position.y + 280, bb.end.y - 280))
		if D.road_clear(p) < 5.0 or not D._free(p, 3.0, 0.0) or _tabu(p) or h(p) < -1.0 or absf(h(p + Vector2(3, 0)) - h(p - Vector2(3, 0))) > 2.5:
			continue
		if D.road_dist(p) > 80.0 and t % 3 != 0:
			continue
		var g := rng.randf_range(0.8, 1.5)
		put("hoodoo%d" % (t % 3), Teile.hoodoo(t % 3), xf(p, h(p), t, g))
		D.placed.append([p, 2.5 * g])
		if t % 5 == 0:
			tier("geier_sitzt", Teile.geier(true), 4, xf(p, h(p) + g * [6.5, 10.3, 5.1][t % 3], rng.randf() * TAU, 1.3), Color(rng.randf(), 0, 1, 0), 2.0)


## Flächen, die frei bleiben: Fluss, Bahn, Teich, Mitte der Steppe
func _tabu(p: Vector2) -> bool:
	if absf(p.x - GLEIS_X) < 9.0 or p.distance_to(TEICH) < TEICH_R + 2.0:
		return true
	if p.x > 270.0 and _linie(p, FLUSS) < _fluss_breite(p.x) + 6.0:
		return true
	if p.x > 170.0 and p.x < 280.0 and _linie(p, SPALT) < 11.0:
		return true
	return ((p - Vector2(28, 238)) / Vector2(78, 62)).length() < 1.0


func _berg(p: Vector2, v: int, g: float, abst: float) -> bool:
	var r: float = [20.0, 27.0, 18.0, 9.5, 11.0, 8.0][v] * g * 1.25
	if D.road_clear(p) < r + 5.0 or not D._free(p, r + abst, 0.0) or absf(p.x - GLEIS_X) < r + 8.0:
		return false
	if p.x > 270.0 and _linie(p, FLUSS) < _fluss_breite(p.x) + r + 4.0:
		return false
	if abst > 0.0 and ((p - STEPPE) / STEPPE_R).length() < 1.0:
		return false
	var y := minf(h(p + Vector2(r, 0)), minf(h(p - Vector2(r, 0)), minf(h(p + Vector2(0, r)), h(p - Vector2(0, r)))))
	put("tafel%d" % v, Teile.tafelberg(v), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(g, g * rng.randf_range(0.8, 1.15), g)), Vector3(p.x, y, p.y)))
	D.placed.append([p, r])
	return true


# ---------- Steppe, Oase, Pueblo ----------
func _steppe() -> void:
	# Teich
	_wasserband([TEICH - Vector2(TEICH_R, 0), TEICH, TEICH + Vector2(TEICH_R, 0)], TEICH_R + 2.0, TEICH_Y)
	for k in 26:
		var a := k * 2.4
		var p := TEICH + Vector2(cos(a), sin(a)) * rng.randf_range(TEICH_R - 1.0, TEICH_R + 9.0)
		var y := h(p)
		if y < TEICH_Y + 0.1:
			continue
		if k % 2 == 0:
			put("palme%d" % (k % 3), StilNatur.palme(k % 3), xf(p, y, a, rng.randf_range(0.8, 1.15)))
			D.placed.append([p, 1.4])
		else:
			put("busch%d" % (k % 4), StilNatur.busch(k % 4), xf(p, y - 0.1, a, rng.randf_range(0.8, 1.3)))
	for k in 60:
		var a := k * 2.4
		var p := TEICH + Vector2(cos(a), sin(a)) * rng.randf_range(TEICH_R - 5.0, TEICH_R - 1.5)
		put("ros1", StilNatur.rosette(1), xf(p, maxf(h(p), TEICH_Y - 0.6), a, rng.randf_range(1.0, 1.7)), akz(), null, false, 200.0)
	# Pferde trinken und grasen
	for k in 9:
		var a := 0.35 * k - 1.2
		var p := TEICH + Vector2(cos(a), sin(a)) * (TEICH_R + 2.2)
		tier("pferd_grast", Teile.pferd(), 4, xf(p, h(p), PI - a + rng.randf_range(-0.3, 0.3), 1.25), Color(rng.randf(), 0, 1, rng.randf()), 3.0)
	for k in 14:
		var p := STEPPE + Vector2(rng.randf_range(-95, -20), rng.randf_range(-85, 80))
		if p.distance_to(TEICH) > TEICH_R + 4.0 and D.road_clear(p) > 4.0:
			tier("pferd_grast", Teile.pferd(), 4, xf(p, h(p), rng.randf() * TAU, 1.25), Color(rng.randf(), 0, 1, rng.randf()), 3.0)
	# Pueblo am Südrand, Blick zur Strecke
	for q: Array in [[Vector2(-34, 336), 2], [Vector2(-20, 342), 0], [Vector2(-6, 336), 1], [Vector2(8, 343), 2], [Vector2(22, 337), 0], [Vector2(36, 344), 1], [Vector2(-14, 326), 1], [Vector2(14, 325), 2], [Vector2(-28, 322), 0], [Vector2(30, 327), 2]]:
		var p: Vector2 = q[0]
		if D.road_clear(p) < 12.0 or not D._free(p, 4.0, 0.0):
			continue
		put("pueblo%d" % q[1], Teile.pueblo(q[1]), xf_n(p, h(p), Vector2(rng.randf_range(-0.15, 0.15), -1).normalized(), Vector3.ONE * 1.2), akz())
		D.placed.append([p + Vector2(0, -3), 5.0])
	# Lager mit Feuer und Planwagen
	for c: Vector2 in [Vector2(-78, 178), Vector2(-88, 282), Vector2(64, 92)]:
		if D.road_clear(c) < 5.0:
			continue
		put("wkram3", Teile.kram(3), xf(c, h(c), 0.0, 1.2), Color(0, 0, 0, 0), null, false)
		if Stil.nacht:
			_licht(Vector3(c.x, h(c) + 1.6, c.y), Color("ff9a4a"), 5.0, 22.0)
		for k in 4:
			var a := k * 1.6 + 0.4
			var p := c + Vector2(cos(a), sin(a)) * 7.5
			if D.road_clear(p) > 3.0:
				put("wkram0", Teile.kram(0), xf(p, h(p), -a + PI * 0.5, 1.1))
				D.placed.append([p, 3.0])
			var p2 := c + Vector2(cos(a + 0.8), sin(a + 0.8)) * 2.6
			_cowboy(p2, h(p2), Vector2(cos(a + 0.8), sin(a + 0.8)))
		D.placed.append([c, 4.0])


# ---------- Bewuchs und Kleinteile ----------
func _wildnis() -> void:
	var bb := T.bounds().grow(230.0)
	for t in 11000:
		var p := Vector2(rng.randf_range(bb.position.x, bb.end.x), rng.randf_range(bb.position.y, bb.end.y))
		var d := D.road_dist(p)
		if d < 13.5 or D.road_clear(p) < 1.6:
			continue
		if d > 1e4 and rng.randf() < 0.45:
			continue
		if absf(p.x - GLEIS_X) < 4.0 or not D._free(p, 1.1, 0.0):
			continue
		var y := h(p)
		if y < FLUSS_Y + 0.6 or p.distance_to(TEICH) < TEICH_R:
			continue
		if p.x > 270.0 and _linie(p, FLUSS) < _fluss_breite(p.x) - 3.0:
			continue
		var sl := absf(h(p + Vector2(2, 0)) - h(p - Vector2(2, 0))) + absf(h(p + Vector2(0, 2)) - h(p - Vector2(0, 2)))
		var r := rng.randf()
		var v := t % 4
		if sl > 3.2:
			if r < 0.4:
				put("brocken%d" % v, Teile.brocken(v), xf(p, y - 0.4, r * 60.0, rng.randf_range(1.0, 3.0)))
			continue
		var mitte := ((p - Vector2(28, 238)) / Vector2(66, 52)).length() < 1.0      # Laufbahn der Wildpferde
		if mitte and r < 0.62:
			continue
		if r < 0.13:
			put("sag%d" % v, Teile.saguaro(v), xf(p, y, r * 90.0, rng.randf_range(0.85, 1.4)))
			D.placed.append([p, 1.2])
		elif r < 0.2:
			put("josua%d" % (v % 2), Teile.josua(v % 2), xf(p, y, r * 90.0, rng.randf_range(0.9, 1.5)), Color(0, 0, 0, 0), null, true, 420.0)
			D.placed.append([p, 1.6])
		elif r < 0.62:
			put("strauch%d" % (v % 3), Teile.strauch(v % 3), xf(p, y - 0.05, r * 90.0, rng.randf_range(1.0, 2.1)), Color(0, 0, 0, 0), null, false, 260.0)
		elif r < 0.74:
			put("ohr%d" % (v % 2), Teile.ohrenkaktus(v % 2), xf(p, y, r * 90.0, rng.randf_range(1.0, 1.8)), Color(0, 0, 0, 0), null, true, 300.0)
		elif r < 0.8:
			put("kugelk", Teile.kugelkaktus(), xf(p, y, r * 90.0, rng.randf_range(0.9, 1.5)), Color(0, 0, 0, 0), null, true, 260.0)
		elif r < 0.84:
			put("ros0", StilNatur.rosette(0), xf(p, y, r * 90.0, rng.randf_range(0.9, 1.6)), Color(0, 0, 0, 0), null, false, 260.0)
		elif r < 0.855:
			put("totholz", Teile.totholz(), xf(p, y, r * 900.0, rng.randf_range(0.9, 1.5)))
			tier("geier_sitzt", Teile.geier(true), 4, xf(p + Vector2(0.15, 0), y + 1.7, r * 700.0, 1.1), Color(rng.randf(), 0, 1, 0), 2.0)
			D.placed.append([p, 1.5])
		elif r < 0.862:
			put("wkram5", Teile.kram(5), xf(p, y, r * 900.0, 1.2))
		else:
			put("brocken%d" % v, Teile.brocken(v), xf(p, y - 0.3, r * 90.0, rng.randf_range(0.5, 1.7)))


# ---------- Tiere ----------
func _tiere() -> void:
	# Geier kreisen über der Strecke und den Schluchten
	for k in 22:
		var i := T.idx_at(k * T.L / 22.0 + rng.randf_range(-20, 20))
		var p := T.P[i] + Vector2(rng.randf_range(-25, 25), rng.randf_range(-25, 25))
		for q in 1 + k % 3:
			tier("geier", Teile.geier(false), 1, xf(p, T.H[i] + rng.randf_range(20.0, 34.0) + q * 3.0, 0.0, rng.randf_range(1.5, 2.1)), Color(rng.randf(), rng.randf_range(12.0, 28.0), rng.randf_range(0.22, 0.4), 0), 34.0)
	# Wildpferde galoppieren im Kreis über die Steppe
	for herde: Array in [[Vector2(28, 238), 58.0, 15, 0.0], [Vector2(28, 238), 40.0, 9, 0.45]]:
		for k in int(herde[2]):
			var ph := float(herde[3]) + k * 0.018 + rng.randf() * 0.012
			tier("pferd%d" % int(herde[1]), Teile.pferd(), 3, xf(herde[0], STEPPE_Y, 0.0, 1.3), Color(ph, float(herde[1]) / 1.3, 9.0, rng.randf()), 75.0)
	# Echsen, Rennkuckucke, Schlangen, Präriehunde neben der Strecke
	var s := 130.0
	while s < T.L - 90.0:
		var i := T.idx_at(s)
		s += rng.randf_range(9.0, 19.0)
		if T.TUNNEL[i] or T.GAP[i]:
			continue
		var sd := 1.0 if rng.randf() < 0.5 else -1.0
		var bt: String = T.BL[i] if sd < 0.0 else T.BR[i]
		if bt != "fels":
			continue
		var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
		var n := T.normal_at(i) * sd
		var w: float = T.WL[i] if sd < 0.0 else T.WR[i]
		var r := rng.randf()
		var p := T.P[i] + n * (w - 0.35)
		if D.road_clear(T.P[i] + n * (w + 0.4)) < -0.6:
			continue
		if r < 0.6:
			var v := rng.randi() % 3
			tier("echse%d" % v, Teile.echse(v), 2, xf(p, T.H[i] + 0.02, -T.TA[i], rng.randf_range(1.3, 2.0)), Color(rng.randf(), rng.randf_range(2.5, 4.5), rng.randf_range(0.8, 1.5), 0), 8.0)
		elif r < 0.78:
			tier("kuckuck", Teile.rennkuckuck(), 11, xf(p, T.H[i] + 0.02, -T.TA[i], 1.25), Color(rng.randf(), rng.randf_range(6.0, 9.0), 1.1, 0), 10.0)
		else:
			tier("schlange", Teile.schlange(), 12, xf(p, T.H[i] + 0.02, atan2(n.y, -n.x), 1.0), Color(rng.randf(), 0, 1, 0), 2.0)
	for t in 2600:
		var p := Vector2(rng.randf_range(-130, 170), rng.randf_range(20, 390))
		var d := D.road_dist(p)
		if d > 34.0 or D.road_clear(p) < 1.6 or not D._free(p, 0.8, 0.0):
			continue
		if absf(h(p + Vector2(1.5, 0)) - h(p - Vector2(1.5, 0))) > 0.7 or absf(h(p + Vector2(0, 1.5)) - h(p - Vector2(0, 1.5))) > 0.7:
			continue
		for q in 3:
			var p2 := p + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2))
			tier("phund", Teile.praeriehund(), 9, xf(p2, h(p2), rng.randf() * TAU, rng.randf_range(1.0, 1.35)), Color(rng.randf(), 0, rng.randf_range(0.8, 1.5), 0), 2.0)
		D.placed.append([p, 9.0])
	# Steppenroller treiben über Straße und Ebene
	for q: Array in [[96.0, 0.0], [470.0, 0.0], [690.0, 0.0], [1210.0, 0.0], [1500.0, 0.0], [1900.0, 0.0]]:
		var i := T.idx_at(q[0])
		for k in 1:
			tier("roller", Teile.steppenroller(), 7, xf(T.P[i], T.H[i] + 0.05, -T.TA[i] + (0.0 if k == 0 else PI), rng.randf_range(0.7, 0.95)), Color(rng.randf(), 30.0, rng.randf_range(2.5, 4.5), 0), 22.0)
	# Heißluftballons
	for k in 8:
		var p := Vector2(rng.randf_range(-150, 640), rng.randf_range(-160, 480))
		put("ballon", StilNatur.ballon(), xf(p, rng.randf_range(62, 115), rng.randf() * TAU, rng.randf_range(1.2, 1.9)), Color(rng.randf(), 12.0, 1.0, rng.randf()), Stil.leben_mat(7))
