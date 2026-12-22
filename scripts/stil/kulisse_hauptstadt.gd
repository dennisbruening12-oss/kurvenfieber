extends StilKulisse
## Hauptstadt-Finale: königliche Boulevards mit kupfergrünen Mansarddächern und Gold, Kapitol über der Zielgeraden,
## Schlosspark mit Schwanenteich, Triumphbogen, Riesenrad, Aquariumtunnel unter dem Fluss, Tauben, Pferde, Hunde.

const M := StilMesh.MATT
const W := StilMesh.WAND
const G := StilMesh.GLAS
const N := StilMesh.NEON
const A := StilMesh.AKZENT
const LK := StilMesh.LACK
const L := StilMesh.LAUB
const STEIN := Color("fff4df")
const KUPFER := Color("3fa596")
const GOLD := Color("ffc845")
const HAUS_N := 9


static func stil() -> Dictionary:
	return {
		"pal": {
			"wand": ["fbeacb", "f6dcb4", "fff5e4", "f3cdb0", "f7d9c9", "ece2f0", "fae3b8", "e8edf2", "f5c9b8"],
			"akzent": ["c2304a", "1f7f8c", "ffc845", "2b56b0", "e8708f", "2f9a6b", "ff8a3d", "fff4df"],
			"holz": "a86b42", "stein": "f4e6cc",
		},
		"geh": 3.0,
		"strasse": {"belag": Color("77767f"), "belag2": Color("868590")},
		"boden": {"pflaster_a": Color("f1dfc6"), "pflaster_b": Color("d9bfa6"), "beton": Color("d8cfc6"), "sand_a": Color("f6dfb4"), "sand_b": Color("e4c08c")},
		"gelaende": {"gras_a": Color("58b04a"), "gras_b": Color("86cc58"), "platz_a": Color("ecd9c0"), "platz_b": Color("dcc2a8")},
		"himmel": {
			"tag": {"oben": Color("2768d4"), "mitte": Color("86c2f4"), "rand": Color("ffe9cf"), "wolke": Color("fffaf2"), "wolke_s": Color("c6b6e4"), "dunst": Color("f4e3dc")},
		},
		"env_tag": {"fog_depth_begin": 160.0, "ambient_light_color": Color("cfcbe6")},
		"sonne": {"light_color": Color("ffe6bd"), "light_energy": 1.85},
		"sockel": Color("ecd6b8"), "felswand": Color("e2c9ac"), "hof": Color("fff4df"), "tribuene": Color("f0dcc0"),
		"lade": {
			"farbe": ["3a1f4e", "ffc845"],
			"tipps": ["Unter dem Fluss fährst du durch das Aquarium der Hauptstadt.", "Durch den Looping kommst du nur mit genug Tempo.", "Der Hinterhof ist eine Abkürzung, aber eng und voller Kisten."],
		},
	}


static func kante(bt: String, k: int, n: int, u: float) -> Array:
	var oben := k > 1 and k < n - 1
	match bt:
		"hecke":
			return [Color("3f9a4a"), L, 0.0]
		"bande":
			if k >= 3 and k <= 5:
				return [Color("c2304a") if int(u / 2.2) % 2 == 0 else STEIN, LK, 0.0]
			return [STEIN, M, 0.0]
		"boxenmauer":
			return [Color("1f7f8c") if int(u / 3.0) % 2 == 0 else STEIN, M, 0.0]
	return [Color("fffaf0") if oben else Color("e6cba6"), M, 0.0]


func _strecke() -> void:
	# Reihenfolge = Vorrang beim Platz
	_kapitol_setzen()
	_schlosspark()
	_triumphbogen()
	_riesenrad()
	for side: float in [-1.0, 1.0]:
		zeile(T, side, "gebaeude", _hh, HAUS_N, geh)
	for b: Track in T.branches:
		for side: float in [-1.0, 1.0]:
			zeile(b, side, "gebaeude", _hh, HAUS_N, 0.5)
	_stadion()
	_tunnel_innen()
	_wasserfaelle()
	_allee()
	_laternen(false, 27.0)
	_ketten(1545.0, 2040.0, 30.0, 8.6, false)
	_ketten(945.0, 1125.0, 24.0, 8.4, false)
	_ketten(345.0, 505.0, 26.0, 8.4, false)
	_stadtfuellung()
	_leute()
	_tiere()
	_luft()


# =====================================================================
#                               FORMEN
# =====================================================================
func _hh(v: int) -> Dictionary:
	var h := haus(v)
	h["key"] = "hh%d" % v
	return h


## Mansarddach über Grundfläche w x d ab Höhe y
static func mansarde(b: StilMesh, w: float, y: float, d: float, h: float, ton: Color) -> void:
	var ein := h * 0.38
	var st := 5
	for q in st:
		var t0 := float(q) / st
		var t1 := float(q + 1) / st
		b.set_col(ton.lightened(0.10) if q % 2 == 0 else ton.darkened(0.06), LK)
		var y0 := y + h * t0
		var y1 := y + h * t1
		var e0 := ein * t0 - 0.12
		var e1 := ein * t1
		b.quad(Vector3(-w * 0.5, y0, e0), Vector3(w * 0.5, y0, e0), Vector3(w * 0.5, y1, e1), Vector3(-w * 0.5, y1, e1), Vector3(0, 0.35, -1).normalized())
		b.quad(Vector3(-w * 0.5, y0, d - e0), Vector3(w * 0.5, y0, d - e0), Vector3(w * 0.5, y1, d - e1), Vector3(-w * 0.5, y1, d - e1), Vector3(0, 0.35, 1).normalized())
	for sx: float in [-1.0, 1.0]:
		b.set_col(Color.WHITE, W)
		var x := sx * w * 0.5
		var nn := Vector3(sx, 0, 0)
		b.quad(Vector3(x, y, 0), Vector3(x, y, d), Vector3(x, y + h, d - ein), Vector3(x, y + h, ein), nn)
	b.set_col(ton.darkened(0.2), LK)
	b.quad(Vector3(-w * 0.5, y + h, ein), Vector3(w * 0.5, y + h, ein), Vector3(w * 0.5, y + h, d - ein), Vector3(-w * 0.5, y + h, d - ein), Vector3.UP)
	b.set_col(GOLD, LK)
	b.box(Vector3(0, y + h + 0.05, ein), Vector3(w, 0.18, 0.2), 0.0, true)
	b.box(Vector3(0, y + h + 0.05, d - ein), Vector3(w, 0.18, 0.2), 0.0, true)


## Kuppel mit goldenen Rippen und Laterne
static func kuppel(b: StilMesh, o: Vector3, r: float, h: float, ton: Color, seg: int = 20, rippen: int = 10) -> void:
	var prof: Array = []
	for q in 9:
		var a := PI * 0.5 * q / 8.0
		prof.append(Vector2(maxf(cos(a) * r, 0.12 * r), sin(a) * h))
	b.set_col(ton, LK)
	b.lathe(o, prof, seg)
	b.set_col(GOLD, LK)
	for k in rippen:
		var a := k * TAU / rippen
		for q in 8:
			var p0: Vector2 = prof[q]
			var p1: Vector2 = prof[q + 1]
			b.tube(o + Vector3(cos(a) * p0.x, p0.y, sin(a) * p0.x), o + Vector3(cos(a) * p1.x, p1.y, sin(a) * p1.x), r * 0.035, r * 0.03, 5, false)
	b.lathe(o + Vector3(0, -0.05 * r, 0), [Vector2(r * 1.06, 0), Vector2(r * 1.06, r * 0.08), Vector2(r * 0.96, r * 0.12)], seg)
	b.set_col(STEIN)
	b.lathe(o + Vector3(0, h * 0.97, 0), [Vector2(r * 0.2, 0), Vector2(r * 0.2, r * 0.3), Vector2(r * 0.26, r * 0.34), Vector2(0, r * 0.36)], 10)
	b.set_col(GOLD, LK)
	b.lathe(o + Vector3(0, h * 0.97 + r * 0.34, 0), [Vector2(r * 0.2, 0), Vector2(r * 0.13, r * 0.14), Vector2(r * 0.03, r * 0.24), Vector2(r * 0.02, r * 0.6), Vector2(0, r * 0.62)], 10)
	b.ball(o + Vector3(0, h * 0.97 + r * 0.72, 0), Vector3.ONE * r * 0.07, 8, 6)


static func _fensterreihe(b: StilMesh, w: float, y: float, z: float, nf: int, br: float, ho: float, r: RandomNumberGenerator, balkon: bool, giebel: bool) -> void:
	for k in nf:
		var x := -w * 0.5 + w * (k + 0.5) / nf
		b.set_col(Color.WHITE, G, r.randf())
		b.quad(Vector3(x - br * 0.5, y, z - 0.03), Vector3(x + br * 0.5, y, z - 0.03), Vector3(x + br * 0.5, y + ho, z - 0.03), Vector3(x - br * 0.5, y + ho, z - 0.03), Vector3(0, 0, -1))
		b.set_col(STEIN)
		for sx: float in [-1.0, 1.0]:
			b.box(Vector3(x + sx * (br * 0.5 + 0.08), y + ho * 0.5, z - 0.07), Vector3(0.18, ho + 0.1, 0.16))
		b.box(Vector3(x, y + ho * 0.55, z - 0.06), Vector3(br, 0.07, 0.07))
		b.box(Vector3(x, y + ho * 0.5, z - 0.055), Vector3(0.07, ho, 0.06))
		b.box(Vector3(x, y - 0.08, z - 0.14), Vector3(br + 0.5, 0.15, 0.34), 0.03, true)
		if giebel:
			b.tri(Vector3(x - br * 0.75, y + ho + 0.12, z - 0.22), Vector3(x + br * 0.75, y + ho + 0.12, z - 0.22), Vector3(x, y + ho + 0.62, z - 0.22), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1))
			b.box(Vector3(x, y + ho + 0.12, z - 0.12), Vector3(br * 1.5, 0.13, 0.28), 0.0, true)
		else:
			b.box(Vector3(x, y + ho + 0.12, z - 0.1), Vector3(br + 0.4, 0.2, 0.22), 0.03, true)
		if balkon:
			b.nur_fein = true
			b.set_col(Color("33415e"))
			b.box(Vector3(x, y + 0.85, z - 0.55), Vector3(br + 0.55, 0.06, 0.06))
			for q in 6:
				b.box(Vector3(x - (br + 0.5) * 0.5 + (br + 0.5) * q / 5.0, y + 0.42, z - 0.55), Vector3(0.04, 0.85, 0.04))
			b.nur_fein = false
			if r.randf() < 0.55:
				b.set_col([Color("e8456f"), Color("ff8f3f"), Color("ffffff"), Color("c05be0")][r.randi() % 4], L)
				for q in 3:
					b.ball(Vector3(x - 0.4 + q * 0.4, y + 0.32, z - 0.62), Vector3(0.27, 0.22, 0.2), 6, 4)


## Boulevard-Haus: Arkaden oder Läden unten, Balkone, Gesims, Mansarde mit Gauben
static func haus(v: int) -> Dictionary:
	var key := "hs%d" % v
	if StilHaus._cache.has(key):
		return StilHaus._cache[key]
	var r := RandomNumberGenerator.new()
	r.seed = 4100 + v * 17
	var b := StilMesh.new()
	var w: float = [12.0, 10.0, 14.0, 11.0, 9.0, 13.0, 12.0, 10.0, 15.0][v]
	var et: int = [4, 3, 4, 5, 3, 4, 3, 5, 4][v]
	var d := 11.0
	var gh := 4.2
	var eh := 3.2
	var h := gh + eh * (et - 1)
	var ton: Color = [KUPFER, Color("5b7fb0"), KUPFER, Color("4a93a8"), Color("c8624e"), Color("5b7fb0"), KUPFER, Color("7a6cb0"), KUPFER][v]
	b.set_col(Color.WHITE, W)
	b.box(Vector3(0, (h - 26.0) * 0.5, d * 0.5), Vector3(w, h + 26.0, d), 0.1)   # tief gegründet: steht auch an Sprungkanten
	b.set_col(Color("e3cba6"))
	b.box(Vector3(0, -2.7, d * 0.5), Vector3(w + 0.14, 6.6, d + 0.14), 0.06)
	b.set_col(STEIN)
	b.box(Vector3(0, gh, -0.12), Vector3(w, 0.34, 0.5), 0.07, true)
	b.box(Vector3(0, h - 0.12, -0.2), Vector3(w + 0.05, 0.5, 0.75), 0.1, true)
	for q in int(w / 0.8):       # Zahnfries
		b.box(Vector3(-w * 0.5 + 0.4 + q * 0.8, h - 0.5, -0.12), Vector3(0.3, 0.3, 0.3), 0.0, true)
	for sx: float in [-1.0, 1.0]:      # Lisenen
		b.box(Vector3(sx * (w * 0.5 - 0.3), gh + (h - gh) * 0.5, -0.06), Vector3(0.6, h - gh, 0.2), 0.04)
	# Erdgeschoss
	if v % 3 == 2:
		var nb := int(w / 3.4)
		for k in nb:
			var x := -w * 0.5 + w * (k + 0.5) / nb
			b.set_col(STEIN)
			b.poly(StilMesh.bogen(x, 0.0, 2.7, 2.2, 10), -0.06, -1.0)
			b.set_col(Color.WHITE, G, r.randf())
			b.poly(StilMesh.bogen(x, 0.0, 2.2, 2.2, 10), -0.1, -1.0)
			b.set_col(GOLD, LK)
			b.ball(Vector3(x, 3.75, -0.16), Vector3(0.22, 0.26, 0.12), 8, 6)
	else:
		StilHaus.laden(b, 0.0, w - 1.6, gh - 0.5, r, v % 2 == 0)
		StilHaus.markise(b, 0.0, gh - 0.25, w - 1.4, 1.5, 0.6)
	# Obergeschosse
	var nf := maxi(3, int(w / 2.6))
	for e in range(1, et):
		_fensterreihe(b, w - 1.0, gh + eh * (e - 1) + 0.6, 0.0, nf, 1.15, 2.05 if e == 1 else 1.8, r, e == 1 or (e == et - 1 and v % 2 == 0), e == 1)
	# Rückseite
	for e in range(0, et):
		for k in nf:
			var x := -w * 0.5 + w * (k + 0.5) / nf
			b.set_col(Color.WHITE, G, r.randf())
			var y := 1.0 + e * 3.3
			b.quad(Vector3(x - 0.5, y, d + 0.03), Vector3(x + 0.5, y, d + 0.03), Vector3(x + 0.5, y + 1.6, d + 0.03), Vector3(x - 0.5, y + 1.6, d + 0.03), Vector3(0, 0, 1))
	mansarde(b, w, h + 0.1, d, 3.4, ton)
	# Gauben
	var ng := maxi(2, nf - 1)
	for k in ng:
		var x := -w * 0.5 + w * (k + 0.5) / ng
		b.set_col(STEIN)
		b.box(Vector3(x, h + 1.25, 0.75), Vector3(1.35, 2.0, 1.5), 0.04)
		b.set_col(Color.WHITE, G, r.randf())
		b.poly(StilMesh.bogen(x, h + 0.6, 0.85, 0.85, 6), -0.03, -1.0)
		b.set_col(ton.darkened(0.12), LK)
		b.tube(Vector3(x, h + 2.2, -0.15), Vector3(x, h + 2.2, 1.7), 0.74, 0.74, 10)
	StilHaus.kamin(b, w * 0.34, h + 3.2, d * 0.55)
	if v in [0, 5, 8]:      # Eckturm mit Kuppel
		var tx := (w * 0.5 - 2.0) * (-1.0 if v == 5 else 1.0)
		b.set_col(Color.WHITE, W)
		b.lathe(Vector3(tx, gh + 0.2, 0.9), [Vector2(1.95, 0), Vector2(1.95, h - gh + 2.6)], 14)
		b.set_col(STEIN)
		b.lathe(Vector3(tx, h + 2.6, 0.9), [Vector2(1.95, 0), Vector2(2.3, 0.2), Vector2(2.3, 0.5), Vector2(1.9, 0.6)], 14)
		for q in et:
			for a: float in [-0.75, 0.0, 0.75]:
				b.m = Transform3D(Basis(Vector3.UP, a), Vector3(tx, 0, 0.9))
				b.set_col(STEIN)
				b.box(Vector3(0, gh + 1.6 + q * eh, -1.93), Vector3(0.95, 2.1, 0.1))
				b.set_col(Color.WHITE, G, r.randf())
				b.quad(Vector3(-0.36, gh + 0.7 + q * eh, -2.0), Vector3(0.36, gh + 0.7 + q * eh, -2.0), Vector3(0.36, gh + 2.5 + q * eh, -2.0), Vector3(-0.36, gh + 2.5 + q * eh, -2.0), Vector3(0, 0, -1))
		b.m = Transform3D.IDENTITY
		kuppel(b, Vector3(tx, h + 3.1, 0.9), 2.0, 2.7, ton, 14, 7)
	StilHaus._cache[key] = {"mesh": b.done(), "w": w, "d": d, "h": h}
	return StilHaus._cache[key]


static func _saeule(b: StilMesh, p: Vector3, r: float, h: float, seg: int = 10) -> void:
	b.set_col(Color("fffaf0"))
	b.lathe(p, [Vector2(r * 1.5, 0), Vector2(r * 1.5, r * 0.5), Vector2(r * 1.05, r * 0.9), Vector2(r * 0.85, h - r * 1.6), Vector2(r * 1.3, h - r * 0.8), Vector2(r * 1.6, h - r * 0.7), Vector2(r * 1.6, h)], seg)


## Kapitol: Freitreppe, Säulenhalle, große Kuppel. Front bei -z
static func kapitol() -> ArrayMesh:
	return StilNatur._hol("hs_kapitol", func(b: StilMesh) -> void:
		var r := StilNatur._rng(61)
		b.set_col(Color("efdcbc"))
		for q in 7:
			b.box(Vector3(0, 0.25 + q * 0.45 - 1.0, 0), Vector3(58.0 - q * 1.6, 0.5 + 2.0, 32.0 - q * 1.6), 0.05)
		b.set_col(STEIN)
		b.box(Vector3(0, 8.2, 2), Vector3(44, 11.5, 22), 0.2)
		b.box(Vector3(0, 14.3, 2), Vector3(45.6, 0.9, 23.6), 0.2, true)
		b.set_col(KUPFER, LK)
		b.box(Vector3(0, 15.3, 2), Vector3(43.5, 1.4, 21.5), 0.3)
		for sx: float in [-1.0, 1.0]:        # Seitenflügel mit kleinen Kuppeln
			b.set_col(STEIN)
			b.box(Vector3(sx * 20.0, 9.5, 0.5), Vector3(9, 14.5, 23), 0.2)
			b.box(Vector3(sx * 20.0, 16.9, 0.5), Vector3(10, 0.8, 24), 0.2, true)
			kuppel(b, Vector3(sx * 20.0, 17.3, 0.5), 4.4, 5.4, KUPFER, 18, 8)
		for k in 12:
			var x := -14.3 + k * 2.6
			_saeule(b, Vector3(x, 2.6, -11.4), 0.62, 9.6)
		b.set_col(STEIN)
		b.box(Vector3(0, 12.8, -10.6), Vector3(31.5, 1.3, 4.4), 0.12, true)
		var gz := -12.75
		var nz := Vector3(0, 0, -1)
		b.tri(Vector3(-15.8, 13.5, gz), Vector3(15.8, 13.5, gz), Vector3(0, 18.6, gz), nz, nz, nz)
		b.set_col(KUPFER, LK)
		b.quad(Vector3(-16.4, 13.5, gz - 0.4), Vector3(0, 18.9, gz - 0.4), Vector3(0, 18.9, -4), Vector3(-16.4, 13.5, -4), Vector3(-0.3, 1, 0).normalized())
		b.quad(Vector3(16.4, 13.5, gz - 0.4), Vector3(0, 18.9, gz - 0.4), Vector3(0, 18.9, -4), Vector3(16.4, 13.5, -4), Vector3(0.3, 1, 0).normalized())
		b.set_col(GOLD, LK)
		b.tube(Vector3(-16.2, 13.6, gz - 0.3), Vector3(0, 18.9, gz - 0.3), 0.2, 0.2, 6)
		b.tube(Vector3(16.2, 13.6, gz - 0.3), Vector3(0, 18.9, gz - 0.3), 0.2, 0.2, 6)
		b.m = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 15.4, gz - 0.05))
		b.lathe(Vector3.ZERO, [Vector2(1.3, -0.1), Vector2(1.3, 0.1), Vector2(0, 0.15)], 18)
		b.m = Transform3D.IDENTITY
		b.set_col(Color("c2304a"))       # rote Teppichbahn auf der Treppe
		for q in 7:
			b.box(Vector3(0, 0.52 + q * 0.45 - 1.0 + 0.02, -16.05 + q * 0.8), Vector3(5, 2.52, 0.9))
		# Fenster an den Flügeln und hinten
		for sx: float in [-1.0, 1.0]:
			for y: float in [4.2, 9.6]:
				b.m = Transform3D(Basis.IDENTITY, Vector3(sx * 20.0, 0, -11.0))
				_fensterreihe(b, 8.0, y, 0.0, 3, 1.3, 3.3, r, false, y < 5.0)
			b.m = Transform3D.IDENTITY
		b.m = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 13.0))
		for y: float in [4.2, 9.6]:
			_fensterreihe(b, 40.0, y, 0.0, 13, 1.3, 3.0, r, false, false)
		b.m = Transform3D.IDENTITY
		# Tambour und Hauptkuppel
		b.set_col(STEIN)
		b.lathe(Vector3(0, 15.5, 2), [Vector2(11.4, 0), Vector2(11.4, 2.2), Vector2(10.2, 2.4), Vector2(8.8, 2.4), Vector2(8.8, 11.0), Vector2(10.6, 11.2), Vector2(10.6, 12.2), Vector2(9.2, 12.4), Vector2(9.2, 13.6)], 32)
		for k in 20:
			var a := k * TAU / 20
			_saeule(b, Vector3(cos(a) * 9.9, 17.8, 2 + sin(a) * 9.9), 0.42, 8.9, 8)
			b.m = Transform3D(Basis(Vector3.UP, a + PI / 20.0), Vector3(0, 0, 2))
			b.set_col(Color.WHITE, G, r.randf())
			b.poly(StilMesh.bogen(0, 19.0, 1.3, 4.2, 6), -8.9, -1.0)
		b.m = Transform3D.IDENTITY
		kuppel(b, Vector3(0, 29.0, 2), 9.2, 11.5, KUPFER, 32, 16)
		# Fahnen auf dem Dach
		for sx: float in [-1.0, 1.0]:
			b.set_col(Color("fffaf0"))
			b.tube(Vector3(sx * 13.0, 15.5, -8), Vector3(sx * 13.0, 24.0, -8), 0.12, 0.09, 6)
			b.set_col(Color("c2304a"))
			StilNatur._fahne(b, Vector3(sx * 13.0, 23.8, -8), 4.2, 2.4)
	)


## Königsschloss: langer Flügelbau mit Mittelpavillon und Ecktürmen. Front bei -z, Breite 78
static func schloss() -> ArrayMesh:
	return StilNatur._hol("hs_schloss", func(b: StilMesh) -> void:
		var r := StilNatur._rng(71)
		var creme := Color("ffe3b0")
		b.set_col(Color("efdcbc"))
		b.box(Vector3(0, -1.2, 7), Vector3(80, 4.4, 18), 0.1)
		for sx: float in [-1.0, 1.0]:
			b.m = Transform3D(Basis.IDENTITY, Vector3(sx * 21.0, 1.0, 0))
			b.set_col(creme)
			b.box(Vector3(0, 5.0, 7), Vector3(26, 10, 14), 0.1)
			b.set_col(STEIN)
			b.box(Vector3(0, 5.0, -0.1), Vector3(26, 0.4, 0.5), 0.06, true)
			b.box(Vector3(0, 10.0, -0.15), Vector3(26.4, 0.6, 0.9), 0.1, true)
			_fensterreihe(b, 25.0, 1.0, 0.0, 8, 1.5, 3.1, r, false, true)
			_fensterreihe(b, 25.0, 6.1, 0.0, 8, 1.4, 2.7, r, true, false)
			for k in 9:
				b.set_col(STEIN)
				b.box(Vector3(-12.5 + k * 3.125, 5.0, -0.12), Vector3(0.45, 10.0, 0.3), 0.05)
			mansarde(b, 26, 10.2, 14, 4.4, Color("4f79b8"))
			for k in 6:
				var x := -10.8 + k * 4.3
				b.set_col(STEIN)
				b.box(Vector3(x, 11.7, 0.7), Vector3(1.6, 2.6, 1.6), 0.05)
				b.set_col(Color.WHITE, G, r.randf())
				b.poly(StilMesh.bogen(x, 10.8, 1.0, 1.1, 6), -0.15, -1.0)
				b.set_col(GOLD, LK)
				b.tube(Vector3(x, 13.0, -0.2), Vector3(x, 13.0, 1.8), 0.9, 0.9, 10)
			# Eckturm
			b.m = Transform3D(Basis.IDENTITY, Vector3(sx * 37.0, 1.0, 4.5))
			b.set_col(creme)
			b.lathe(Vector3(0, -2, 0), [Vector2(5.4, 0), Vector2(5.4, 18.0)], 24)
			b.set_col(STEIN)
			for y: float in [5.0, 15.6]:
				b.lathe(Vector3(0, y, 0), [Vector2(5.4, 0), Vector2(5.9, 0.2), Vector2(5.9, 0.6), Vector2(5.4, 0.8)], 24)
			for a in 10:
				b.m = Transform3D(Basis(Vector3.UP, a * TAU / 10), Vector3(sx * 37.0, 1.0, 4.5))
				for y: float in [1.2, 6.6, 11.2]:
					b.set_col(STEIN)
					b.poly(StilMesh.bogen(0, y - 0.2, 1.8, 2.1, 6), -5.36, -1.0)
					b.set_col(Color.WHITE, G, r.randf())
					b.poly(StilMesh.bogen(0, y, 1.3, 1.9, 6), -5.42, -1.0)
			b.m = Transform3D(Basis.IDENTITY, Vector3(sx * 37.0, 1.0, 4.5))
			b.set_col(Color("4f79b8"), LK)
			b.lathe(Vector3(0, 16.4, 0), [Vector2(6.2, 0), Vector2(4.6, 3.2), Vector2(2.6, 7.6), Vector2(1.0, 11.6), Vector2(0.0, 13.6)], 24)
			b.set_col(GOLD, LK)
			b.tube(Vector3(0, 29.6, 0), Vector3(0, 32.4, 0), 0.12, 0.08, 6)
			b.ball(Vector3(0, 30.4, 0), Vector3.ONE * 0.45, 10, 7)
		b.m = Transform3D(Basis.IDENTITY, Vector3(0, 1.0, -2.0))
		b.set_col(creme)
		b.box(Vector3(0, 7.0, 8), Vector3(16, 14, 16), 0.12)
		for k in 6:
			_saeule(b, Vector3(-6.5 + k * 2.6, 0.0, -1.2), 0.5, 9.4)
		b.set_col(STEIN)
		b.box(Vector3(0, 9.9, -0.9), Vector3(15.6, 1.0, 2.6), 0.1, true)
		b.box(Vector3(0, 14.0, 7.9), Vector3(17, 0.7, 17), 0.15, true)
		StilHaus.tuer(b, 0, 2.8, 4.4)
		_fensterreihe(b, 15.0, 10.6, 0.0, 5, 1.4, 2.5, r, true, false)
		b.m = Transform3D(Basis.IDENTITY, Vector3(0, 15.2, 6.0))
		kuppel(b, Vector3.ZERO, 7.0, 7.6, Color("4f79b8"), 28, 14)
		b.m = Transform3D.IDENTITY
	)


## Triumphbogen quer über die Straße, lichte Weite 27 m, Fahrtrichtung z
static func bogentor() -> ArrayMesh:
	return StilNatur._hol("hs_bogen", func(b: StilMesh) -> void:
		var li := 13.2
		var pf := 6.0
		var hb := 4.0           # Kämpfer
		var ho := 21.0
		var tz := 3.6
		for sx: float in [-1.0, 1.0]:
			b.set_col(Color("fbeacb"))
			b.box(Vector3(sx * (li + pf * 0.5), 6.0, 0), Vector3(pf, 16.0, tz * 2.0), 0.15)
			b.set_col(STEIN)
			b.box(Vector3(sx * (li + pf * 0.5), 0.6, 0), Vector3(pf + 0.6, 2.4, tz * 2.0 + 0.7), 0.15)
			for z: float in [-1.0, 1.0]:
				for q: float in [0.18, 0.82]:
					_saeule(b, Vector3(sx * (li + pf * q), 1.8, z * (tz + 0.5)), 0.5, 11.6)
				b.set_col(GOLD, LK)
				b.ball(Vector3(sx * (li + pf * 0.5), 8.4, z * tz), Vector3(1.0, 1.35, 0.35), 12, 9)
				b.set_col(Color("e9d2ac"))
				b.box(Vector3(sx * (li + pf * 0.5), 4.2, z * tz), Vector3(2.2, 3.2, 0.3), 0.08)
		# Bogenzwickel: von der Bogenlinie bis zum Gebälk
		var seg := 22
		for k in seg:
			var a0 := PI * k / seg
			var a1 := PI * (k + 1) / seg
			var p0 := Vector2(cos(a0) * li, hb + sin(a0) * 9.0)
			var p1 := Vector2(cos(a1) * li, hb + sin(a1) * 9.0)
			for z: float in [-1.0, 1.0]:
				b.set_col(Color("fbeacb"))
				b.quad(Vector3(p0.x, p0.y, z * tz), Vector3(p1.x, p1.y, z * tz), Vector3(p1.x, 14.2, z * tz), Vector3(p0.x, 14.2, z * tz), Vector3(0, 0, z))
				b.set_col(GOLD, LK)
				b.tube(Vector3(p0.x, p0.y, z * (tz + 0.05)), Vector3(p1.x, p1.y, z * (tz + 0.05)), 0.24, 0.24, 6, false)
			b.set_col(Color("f3d9c0") if k % 2 == 0 else Color("e6b9a6"))
			b.quad(Vector3(p0.x, p0.y, -tz), Vector3(p1.x, p1.y, -tz), Vector3(p1.x, p1.y, tz), Vector3(p0.x, p0.y, tz), Vector3(-cos(a0), -sin(a0), 0))
		var br := (li + pf) * 2.0
		b.set_col(STEIN)
		b.box(Vector3(0, 14.3, 0), Vector3(br + 1.6, 1.1, tz * 2.0 + 1.8), 0.18, true)
		b.set_col(Color("fbeacb"))
		b.box(Vector3(0, 17.2, 0), Vector3(br - 1.0, 5.0, tz * 2.0 - 0.4), 0.15)
		b.set_col(STEIN)
		b.box(Vector3(0, 19.9, 0), Vector3(br, 0.7, tz * 2.0 + 0.6), 0.15, true)
		b.set_col(Color("c2304a"))
		for z: float in [-1.0, 1.0]:
			b.box(Vector3(0, 17.3, z * (tz - 0.1)), Vector3(19, 3.0, 0.3), 0.08, true)
			b.set_col(GOLD, N, 1.1)
			b.m = Transform3D(Basis(Vector3.UP, 0.0 if z < 0.0 else PI), Vector3.ZERO)
			StilHaus.schrift(b, "GRAND FINALE", Vector3(0, 17.3, -tz - 0.12), 2.0)
			b.m = Transform3D.IDENTITY
			b.set_col(Color("c2304a"))
		# Goldenes Viergespann
		for k in 4:
			b.m = Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * 1.9), Vector3(-4.8 + k * 3.2, 20.2, -1.6))
			_pferd_formen(b, GOLD, GOLD, GOLD, false)
		b.m = Transform3D(Basis.IDENTITY, Vector3(0, 20.2, 2.0))
		b.set_col(GOLD, LK)
		b.lathe(Vector3.ZERO, [Vector2(1.7, 0), Vector2(1.9, 1.6), Vector2(1.5, 1.7), Vector2(0, 1.2)], 14)
		b.lathe(Vector3(0, 1.2, 0), [Vector2(0.8, 0), Vector2(0.5, 1.6), Vector2(0.6, 2.4), Vector2(0.2, 2.9), Vector2(0, 3.0)], 10)
		b.ball(Vector3(0, 4.4, 0), Vector3.ONE * 0.42, 10, 8)
		b.tube(Vector3(0.6, 3.4, 0), Vector3(1.4, 5.6, -0.4), 0.14, 0.1, 6)
		b.m = Transform3D.IDENTITY
	)


# ---------- Park ----------
static func brunnen(gross: bool) -> ArrayMesh:
	return StilNatur._hol("hs_brunnen%s" % gross, func(b: StilMesh) -> void:
		var R := 6.0 if gross else 3.2
		b.set_col(STEIN)
		b.lathe(Vector3.ZERO, [Vector2(R + 0.5, -0.6), Vector2(R + 0.5, 0.75), Vector2(R + 0.65, 0.8), Vector2(R + 0.65, 1.0), Vector2(R, 1.0), Vector2(R, 0.3)], 32)
		b.set_col(Color("58d0e0"), LK)
		b.lathe(Vector3.ZERO, [Vector2(R, 0.7), Vector2(0, 0.72)], 32)
		b.set_col(STEIN)
		var y := 0.4
		var et := 3 if gross else 2
		for q in et:
			var rr := R * (0.55 - q * 0.17)
			b.lathe(Vector3(0, y, 0), [Vector2(0.45, 0), Vector2(0.32, 1.2), Vector2(rr * 0.5, 1.7), Vector2(rr, 2.05), Vector2(rr, 2.25), Vector2(rr - 0.2, 2.2)], 22)
			b.set_col(Color("8fe6ee"), LK)
			b.lathe(Vector3(0, y + 2.15, 0), [Vector2(rr - 0.15, 0), Vector2(0, 0.05)], 20)
			b.set_col(STEIN)
			y += 1.9
		b.set_col(GOLD, LK)
		b.ball(Vector3(0, y + 0.7, 0), Vector3(0.45, 0.6, 0.45), 10, 8)
		# Wasserbögen
		b.set_col(Color("e4fbff"), N, 0.55)
		for k in (16 if gross else 10):
			var a := k * TAU / (16 if gross else 10)
			var e := Vector3(cos(a), 0, sin(a))
			for q in 7:
				var t0 := q / 7.0
				var t1 := (q + 1) / 7.0
				var p0 := e * lerpf(R * 0.95, R * 0.3, t0) + Vector3(0, 0.8 + sin(PI * t0) * R * 0.55 + t0 * 0.8, 0)
				var p1 := e * lerpf(R * 0.95, R * 0.3, t1) + Vector3(0, 0.8 + sin(PI * t1) * R * 0.55 + t1 * 0.8, 0)
				b.tube(p0, p1, 0.07, 0.07, 4, false)
		for q in 6:
			b.ball(Vector3(0, y + 1.4 + q * 0.42, 0), Vector3(0.3 - q * 0.035, 0.36, 0.3 - q * 0.035), 7, 5)
	)


## Alleebaum: 0 und 1 Kirschblüte, 2 und 3 grün
static func alleebaum(v: int) -> ArrayMesh:
	return StilNatur._hol("hs_baum%d" % v, func(b: StilMesh) -> void:
		var r := StilNatur._rng(210 + v)
		b.set_col(Color("7a5240"))
		b.tube(Vector3(0, -0.4, 0), Vector3(0.05, 3.2, 0), 0.26, 0.17, 8)
		for q in 3:
			var a := q * 2.1 + v
			b.tube(Vector3(0.03, 2.5, 0), Vector3(cos(a) * 1.1, 3.9, sin(a) * 1.1), 0.12, 0.07, 6)
		var gr: Color = [Color("ff9ec4"), Color("ffc2da"), Color("4fae4a"), Color("7cc452")][v]
		var nz := FastNoiseLite.new()
		nz.seed = 31 + v
		for k in 8:
			var a := k * 0.9
			var p := Vector3(cos(a) * 1.25, 4.3 + sin(k * 2.3) * 0.5, sin(a) * 1.25) if k > 0 else Vector3(0, 5.5, 0)
			b.set_col(gr.lightened(r.randf() * 0.25).darkened(0.08 if k % 3 == 0 else 0.0), L)
			b.ball(p, Vector3(1.4, 1.2, 1.4), 12, 8, func(d: Vector3) -> float: return 1.0 + nz.get_noise_3dv(d * 70.0 + Vector3(k * 9, 0, 0)) * 0.35)
	)


## Formschnitt: 0 Kugel auf Stamm, 1 Spirale, 2 Kegel, 3 Elefant
static func formschnitt(v: int) -> ArrayMesh:
	return StilNatur._hol("hs_form%d" % v, func(b: StilMesh) -> void:
		var gr := Color("3f9a4a")
		if v < 3:
			b.set_col(STEIN)
			b.lathe(Vector3.ZERO, [Vector2(0.5, 0), Vector2(0.6, 0.7), Vector2(0.72, 0.75), Vector2(0.72, 0.9), Vector2(0, 0.85)], 12)
		b.set_col(gr, L)
		match v:
			0:
				b.ball(Vector3(0, 1.5, 0), Vector3.ONE * 0.8, 12, 8)
				b.ball(Vector3(0, 2.65, 0), Vector3.ONE * 0.58, 12, 8)
				b.ball(Vector3(0, 3.5, 0), Vector3.ONE * 0.4, 10, 7)
			1:
				for q in 26:
					var t := q / 26.0
					var a := t * TAU * 3.2
					var rr := 0.62 * (1.0 - t)
					b.set_col(gr.lightened(0.15 * float(q % 2)), L)
					b.ball(Vector3(cos(a) * rr, 1.05 + t * 3.0, sin(a) * rr), Vector3.ONE * (0.42 - t * 0.24), 7, 5)
			2:
				b.lathe(Vector3(0, 0.8, 0), [Vector2(0.85, 0), Vector2(0.9, 0.3), Vector2(0.45, 2.2), Vector2(0, 3.4)], 14)
			3:
				b.ball(Vector3(0, 2.3, 0), Vector3(1.8, 1.4, 1.2), 14, 10)
				b.ball(Vector3(1.9, 3.0, 0), Vector3(0.95, 0.95, 0.85), 12, 8)
				for q: Vector2 in [Vector2(-1, -0.6), Vector2(-1, 0.6), Vector2(1, -0.6), Vector2(1, 0.6)]:
					b.tube(Vector3(q.x, -0.2, q.y), Vector3(q.x, 1.8, q.y), 0.42, 0.5, 9)
				for q in 6:
					var t0 := q / 6.0
					b.ball(Vector3(2.7 + sin(t0 * 2.0) * 0.6, 2.8 - t0 * 1.7 + pow(t0, 3.0) * 0.9, 0), Vector3.ONE * (0.36 - t0 * 0.15), 8, 6)
				for sg: float in [-1.0, 1.0]:
					b.ball(Vector3(1.6, 3.2, sg * 1.0), Vector3(0.6, 0.8, 0.2), 9, 7)
				b.set_col(Color("ff8fb8"), L)
				for q in 14:
					b.ball(Vector3(cos(q * 1.1) * 1.5, 0.15, sin(q * 1.1) * 1.3), Vector3(0.3, 0.22, 0.3), 6, 4)
	)


## Blumenbeet, rund in Ringen
static func beet(v: int) -> ArrayMesh:
	return StilNatur._hol("hs_beet%d" % v, func(b: StilMesh) -> void:
		var r := StilNatur._rng(5 + v)
		b.set_col(STEIN)
		b.lathe(Vector3.ZERO, [Vector2(2.9, -0.3), Vector2(2.9, 0.25), Vector2(2.65, 0.25), Vector2(2.6, 0.1)], 22)
		b.set_col(Color("4a9a42"), L)
		b.lathe(Vector3.ZERO, [Vector2(2.65, 0.12), Vector2(1.4, 0.35), Vector2(0, 0.6)], 18)
		var far: Array = [[Color("ff4f7a"), Color("ffffff"), Color("ffc845")], [Color("8a5be0"), Color("ffd84a"), Color("ff7ab0")]][v]
		for ring in 3:
			var rr := 2.3 - ring * 0.85
			for k in int(rr * 9.0) + 1:
				var a := k * TAU / (int(rr * 9.0) + 1)
				b.set_col(far[ring], L)
				b.ball(Vector3(cos(a) * rr, 0.42 + ring * 0.2 + r.randf() * 0.1, sin(a) * rr), Vector3(0.2, 0.17, 0.2), 6, 4)
	)


static func statue() -> ArrayMesh:
	return StilNatur._hol("hs_statue", func(b: StilMesh) -> void:
		b.set_col(STEIN)
		b.box(Vector3(0, 1.0, 0), Vector3(3.6, 2.6, 2.0), 0.12)
		b.box(Vector3(0, 2.4, 0), Vector3(4.0, 0.35, 2.4), 0.08, true)
		b.set_col(GOLD, LK)
		b.m = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.35), Vector3(0, 2.55, 0))
		_pferd_formen(b, GOLD, GOLD, GOLD, false)
		b.lathe(Vector3(0.0, 1.6, 0), [Vector2(0.3, 0), Vector2(0.34, 0.6), Vector2(0.14, 0.85), Vector2(0, 0.86)], 9)
		b.ball(Vector3(0.0, 2.65, 0), Vector3.ONE * 0.2, 9, 7)
		b.tube(Vector3(0.05, 2.3, 0.3), Vector3(0.75, 2.9, 0.35), 0.08, 0.06, 6)
		b.m = Transform3D.IDENTITY
	)


static func riesenrad() -> ArrayMesh:
	return StilNatur._hol("hs_rad", func(b: StilMesh) -> void:
		var R := 24.0
		var nk := 20
		for z: float in [-1.6, 1.6]:
			for k in 40:
				var a0 := k * TAU / 40
				var a1 := (k + 1) * TAU / 40
				b.set_col(Color("fffaf0"), LK)
				b.tube(Vector3(cos(a0) * R, sin(a0) * R, z), Vector3(cos(a1) * R, sin(a1) * R, z), 0.28, 0.28, 6, false)
				b.tube(Vector3(cos(a0) * R * 0.86, sin(a0) * R * 0.86, z), Vector3(cos(a1) * R * 0.86, sin(a1) * R * 0.86, z), 0.16, 0.16, 5, false)
				b.set_col(GOLD, N, 1.4)
				b.ball(Vector3(cos(a0) * R, sin(a0) * R, z * 1.25), Vector3.ONE * 0.24, 6, 4)
			for k in nk:
				var a := k * TAU / nk
				b.set_col(Color("ffe3ea"), LK)
				b.tube(Vector3.ZERO + Vector3(0, 0, z), Vector3(cos(a) * R, sin(a) * R, z), 0.12, 0.12, 5, false)
		b.set_col(GOLD, LK)
		b.m = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
		b.lathe(Vector3.ZERO, [Vector2(2.0, -2.6), Vector2(2.4, -2.2), Vector2(2.4, 2.2), Vector2(2.0, 2.6), Vector2(0, 2.7)], 20)
		b.m = Transform3D.IDENTITY
		var far := [Color("c2304a"), Color("1f7f8c"), Color("ffc845"), Color("e8708f"), Color("2b56b0")]
		for k in nk:
			var a := k * TAU / nk
			var p := Vector3(cos(a) * R, sin(a) * R, 0)
			b.set_col(far[k % 5], LK)
			b.ball(p, Vector3(1.5, 1.5, 1.35), 14, 10)
			b.set_col(Color("dff6ff"), LK)
			b.ball(p, Vector3(1.2, 1.2, 1.5), 12, 8)
	)


static func radstand() -> ArrayMesh:
	return StilNatur._hol("hs_radstand", func(b: StilMesh) -> void:
		b.set_col(Color("fffaf0"), LK)
		for z: float in [-1.0, 1.0]:
			for x: float in [-1.0, 1.0]:
				b.tube(Vector3(x * 11.0, -0.5, z * 6.0), Vector3(0, 28.0, z * 2.6), 0.75, 0.5, 10)
			b.tube(Vector3(-5.6, 13.6, z * 4.35), Vector3(5.6, 13.6, z * 4.35), 0.3, 0.3, 7)
		b.set_col(Color("c2304a"))
		b.box(Vector3(0, 0.6, 0), Vector3(13, 1.8, 10), 0.2)
		b.set_col(GOLD, LK)
		b.box(Vector3(0, 1.55, 0), Vector3(13.4, 0.25, 10.4), 0.08, true)
	)


## Luftschiff mit Spruchband (Länge 30)
static func luftschiff() -> ArrayMesh:
	return StilNatur._hol("hs_luftschiff", func(b: StilMesh) -> void:
		var prof: Array = []
		for q in 15:
			var t := q / 14.0
			prof.append(Vector2(4.6 * pow(sin(PI * clampf(t * 0.94 + 0.03, 0.0, 1.0)), 0.62), -15.0 + t * 30.0))
		b.m = Transform3D(Basis(Vector3(0, 0, 1), -PI * 0.5), Vector3.ZERO)
		b.set_col(Color("c2304a"), LK)
		b.lathe(Vector3.ZERO, prof, 24)
		b.set_col(GOLD, LK)
		for k in 8:
			var a := k * TAU / 8
			for q in 14:
				var p0: Vector2 = prof[q]
				var p1: Vector2 = prof[q + 1]
				b.tube(Vector3(cos(a) * p0.x, p0.y, sin(a) * p0.x), Vector3(cos(a) * p1.x, p1.y, sin(a) * p1.x), 0.12, 0.12, 4, false)
		b.m = Transform3D.IDENTITY
		b.set_col(STEIN, LK)
		b.box(Vector3(1.5, -5.3, 0), Vector3(7.5, 1.9, 2.4), 0.5, true)
		b.set_col(Color("7fd0f0"), LK)
		for sz: float in [-1.0, 1.0]:
			for k in 5:
				b.box(Vector3(-1.2 + k * 1.35, -5.1, sz * 1.21), Vector3(0.9, 0.8, 0.06), 0.02)
		b.set_col(GOLD, LK)
		for a: float in [0.0, PI * 0.5, PI, PI * 1.5]:
			b.m = Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO)
			b.box(Vector3(-13.0, 3.6, 0), Vector3(4.4, 4.6, 0.3), 0.1, true)
		b.m = Transform3D.IDENTITY
		for sz: float in [-1.0, 1.0]:
			b.set_col(STEIN)
			b.box(Vector3(0.8, 0.2, sz * 4.55), Vector3(16.5, 2.9, 0.12), 0.0, true)
			b.set_col(Color("c2304a"))
			b.m = Transform3D(Basis(Vector3.UP, 0.0 if sz < 0.0 else PI), Vector3(0.8, 0.2, 0))
			StilHaus.schrift(b, "KURVENFIEBER", Vector3(0, 0, -4.68), 2.1)
			b.m = Transform3D.IDENTITY
	)


# ---------- Tiere ----------
## Teil-Nummer (UV.x) für alles ab Ecke i0 setzen, auch in der Fernfassung
static func _teil(b: StilMesh, i0: int, f0: int, nr: float) -> void:
	for i in range(i0, b.v.size()):
		b.uv[i] = Vector2(nr, b.uv[i].y)
	if b.fern != null:
		for i in range(f0, b.fern.v.size()):
			b.fern.uv[i] = Vector2(nr, b.fern.uv[i].y)


static func _koerper_null(b: StilMesh) -> void:
	_teil(b, 0, 0, 0.0)


static func _pferd_formen(b: StilMesh, fell: Color, maehne: Color, huf: Color, teile: bool) -> void:
	var kd := LK if fell == GOLD else M
	b.set_col(fell, kd)
	b.ball(Vector3(0, 1.25, 0), Vector3(0.85, 0.4, 0.34), 14, 10)
	b.ball(Vector3(0.55, 1.35, 0), Vector3(0.38, 0.42, 0.31), 10, 8)
	b.ball(Vector3(-0.55, 1.32, 0), Vector3(0.42, 0.4, 0.34), 10, 8)
	if teile:
		_koerper_null(b)
	var i0 := b.v.size()
	var f0 := b.fern.v.size() if b.fern != null else 0
	b.tube(Vector3(0.65, 1.4, 0), Vector3(1.1, 2.1, 0), 0.27, 0.16, 9)
	b.ball(Vector3(1.22, 2.12, 0), Vector3(0.26, 0.19, 0.15), 10, 8)
	b.tube(Vector3(1.25, 2.1, 0), Vector3(1.58, 1.88, 0), 0.14, 0.1, 8)
	b.ball(Vector3(1.6, 1.87, 0), Vector3(0.12, 0.11, 0.1), 7, 5)
	for sg: float in [-1.0, 1.0]:
		b.tube(Vector3(1.08, 2.24, sg * 0.08), Vector3(1.06, 2.44, sg * 0.1), 0.05, 0.0, 5)
	b.set_col(maehne, kd)
	for q in 6:
		b.ball(Vector3(0.56 + q * 0.105, 1.68 + q * 0.13, 0), Vector3(0.14, 0.17, 0.09), 6, 5)
	if fell != GOLD:
		b.set_col(Color("20202c"))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(1.3, 2.17, sg * 0.13), Vector3(0.035, 0.045, 0.03), 5, 4)
	if teile:
		_teil(b, i0, f0, 1.0)
	for q: Array in [[0.55, -0.18, 2.0], [0.55, 0.18, 3.0], [-0.6, -0.18, 3.0], [-0.6, 0.18, 2.0]]:
		i0 = b.v.size()
		f0 = b.fern.v.size() if b.fern != null else 0
		b.set_col(fell, kd)
		b.tube(Vector3(q[0], 0.12, q[1]), Vector3(q[0], 1.15, q[1]), 0.075, 0.15, 8)
		b.set_col(huf, kd)
		b.tube(Vector3(q[0], 0.0, q[1]), Vector3(q[0], 0.14, q[1]), 0.11, 0.09, 8)
		if teile:
			_teil(b, i0, f0, q[2])
	i0 = b.v.size()
	f0 = b.fern.v.size() if b.fern != null else 0
	b.set_col(maehne, kd)
	for q in 5:
		b.ball(Vector3(-0.92 - sin(q * 0.5) * 0.18, 1.4 - q * 0.17, 0), Vector3(0.11, 0.16, 0.1), 6, 5)
	if teile:
		_teil(b, i0, f0, 4.0)


static func pferd(v: int) -> ArrayMesh:
	return StilNatur._hol("hs_pferd%d" % v, func(b: StilMesh) -> void:
		_pferd_formen(b, [Color("fffaf2"), Color("9a5f3c"), Color("4b3a40")][v], [Color("e9dcc8"), Color("4a2c22"), Color("251d26")][v], Color("4a4048"), true)
		# Schabracke und Gardereiter
		var i0 := b.v.size()
		var f0 := b.fern.v.size()
		b.set_col(Color("c2304a"))
		b.ball(Vector3(-0.05, 1.33, 0), Vector3(0.42, 0.38, 0.38), 10, 7)
		if v != 1:
			b.set_col(Color.WHITE, A)
			b.lathe(Vector3(0, 1.62, 0), [Vector2(0.2, 0), Vector2(0.24, 0.35), Vector2(0.14, 0.6), Vector2(0, 0.62)], 10)
			b.set_col(Color("e0a578"))
			b.ball(Vector3(0.02, 2.4, 0), Vector3.ONE * 0.19, 9, 7)
			b.set_col(GOLD, LK)
			b.ball(Vector3(0, 2.5, 0), Vector3(0.21, 0.17, 0.21), 9, 6)
			b.set_col(Color("c2304a"))
			b.ball(Vector3(-0.05, 2.74, 0), Vector3(0.14, 0.12, 0.05), 6, 5)
			b.set_col(Color("f7f3e8"))
			for sg: float in [-1.0, 1.0]:
				b.tube(Vector3(0.02, 1.65, sg * 0.2), Vector3(0.14, 1.0, sg * 0.42), 0.1, 0.075, 7)
		_teil(b, i0, f0, 0.0)
	)


static func hund(v: int) -> ArrayMesh:
	return StilNatur._hol("hs_hund%d" % v, func(b: StilMesh) -> void:
		var fell: Color = [Color("e8a457"), Color("fff8ee"), Color("5a4650")][v]
		var hell := Color("fff4e2")
		b.set_col(fell)
		b.ball(Vector3(0, 0.42, 0), Vector3(0.42, 0.2, 0.18), 11, 8)
		b.set_col(hell)
		b.ball(Vector3(0.26, 0.38, 0), Vector3(0.19, 0.19, 0.165), 9, 7)
		b.set_col(Color("c2304a"))
		b.tube(Vector3(0.33, 0.52, 0), Vector3(0.38, 0.58, 0), 0.15, 0.14, 8)
		_koerper_null(b)
		var i0 := b.v.size()
		var f0 := b.fern.v.size()
		b.set_col(fell)
		b.ball(Vector3(0.45, 0.7, 0), Vector3(0.19, 0.18, 0.17), 10, 8)
		b.set_col(hell)
		b.ball(Vector3(0.61, 0.65, 0), Vector3(0.14, 0.085, 0.085), 8, 6)
		b.set_col(Color("20202c"))
		b.ball(Vector3(0.74, 0.68, 0), Vector3(0.035, 0.03, 0.035), 5, 4)
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(0.58, 0.77, sg * 0.09), Vector3(0.025, 0.032, 0.022), 5, 4)
			b.set_col(fell.darkened(0.15))
			b.tube(Vector3(0.4, 0.8, sg * 0.1), Vector3(0.38, 1.0, sg * 0.13), 0.07, 0.0, 5)
			b.set_col(Color("20202c"))
		_teil(b, i0, f0, 1.0)
		for q: Array in [[0.27, -0.1, 2.0], [0.27, 0.1, 3.0], [-0.27, -0.1, 3.0], [-0.27, 0.1, 2.0]]:
			i0 = b.v.size()
			f0 = b.fern.v.size()
			b.set_col(hell)
			b.tube(Vector3(q[0], 0.0, q[1]), Vector3(q[0], 0.36, q[1]), 0.06, 0.07, 7)
			_teil(b, i0, f0, q[2])
		i0 = b.v.size()
		f0 = b.fern.v.size()
		b.set_col(fell)
		b.tube(Vector3(-0.38, 0.5, 0), Vector3(-0.56, 0.72, 0), 0.07, 0.03, 6)
		_teil(b, i0, f0, 4.0)
	)


## Podest, damit die Hunde über die Mauer schauen
static func hundebank() -> ArrayMesh:
	return StilNatur._hol("hs_hundebank", func(b: StilMesh) -> void:
		b.set_col(Color.WHITE, A)
		b.box(Vector3(0, 0.42, 0), Vector3(1.9, 0.84, 1.5), 0.08)
		b.set_col(GOLD, LK)
		b.box(Vector3(0, 0.88, 0), Vector3(2.05, 0.12, 1.65), 0.05, true)
	)


static func taube(v: int) -> ArrayMesh:
	return StilNatur._hol("hs_taube%d" % v, func(b: StilMesh) -> void:
		var fell: Color = [Color("9fb0cc"), Color("ffffff")][v]
		b.set_col(fell)
		b.ball(Vector3(0, 0.2, 0), Vector3(0.2, 0.12, 0.11), 9, 7)
		b.set_col(fell.darkened(0.18))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(-0.05, 0.22, sg * 0.085), Vector3(0.17, 0.08, 0.04), 7, 5)
		b.tube(Vector3(-0.15, 0.2, 0), Vector3(-0.34, 0.17, 0), 0.07, 0.05, 6)
		b.set_col(Color("ff8a5c"))
		for sg: float in [-1.0, 1.0]:
			b.tube(Vector3(0, 0.0, sg * 0.05), Vector3(0, 0.12, sg * 0.05), 0.014, 0.014, 4)
		_koerper_null(b)
		var i0 := b.v.size()
		var f0 := b.fern.v.size()
		b.set_col(Color("4f9a90") if v == 0 else Color("ffffff"))
		b.tube(Vector3(0.12, 0.24, 0), Vector3(0.19, 0.38, 0), 0.075, 0.055, 7)
		b.set_col(fell)
		b.ball(Vector3(0.21, 0.41, 0), Vector3(0.075, 0.07, 0.065), 8, 6)
		b.set_col(Color("ffb35c"))
		b.tube(Vector3(0.27, 0.41, 0), Vector3(0.34, 0.39, 0), 0.022, 0.0, 5)
		_teil(b, i0, f0, 1.0)
	)


## 0 Schwan, 1 Ente
static func schwan(v: int) -> ArrayMesh:
	return StilNatur._hol("hs_schwan%d" % v, func(b: StilMesh) -> void:
		var s := 1.0 if v == 0 else 0.5
		var fell := Color("ffffff") if v == 0 else Color("a8744a")
		b.m = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), Vector3.ZERO)
		b.set_col(fell)
		b.ball(Vector3(0, 0.22, 0), Vector3(0.75, 0.32, 0.42), 14, 9)
		b.tube(Vector3(-0.55, 0.3, 0), Vector3(-0.95, 0.62, 0), 0.22, 0.03, 8)
		b.set_col(fell.darkened(0.07))
		for sg: float in [-1.0, 1.0]:
			b.ball(Vector3(-0.12, 0.42, sg * 0.3), Vector3(0.62, 0.26, 0.14), 10, 7)
			b.tube(Vector3(-0.5, 0.5, sg * 0.28), Vector3(-0.9, 0.74, sg * 0.2), 0.14, 0.0, 6)
		_koerper_null(b)
		var i0 := b.v.size()
		var f0 := b.fern.v.size()
		b.set_col(fell if v == 0 else Color("2f8f6a"))
		if v == 0:
			var pt := [Vector3(0.55, 0.3, 0), Vector3(0.82, 0.62, 0), Vector3(0.72, 1.02, 0), Vector3(0.68, 1.35, 0), Vector3(0.86, 1.55, 0)]
			for q in 4:
				b.tube(pt[q], pt[q + 1], 0.15 - q * 0.02, 0.13 - q * 0.02, 8, false)
				b.ball(pt[q + 1], Vector3.ONE * (0.13 - q * 0.02), 7, 5)
			b.ball(Vector3(0.93, 1.55, 0), Vector3(0.17, 0.12, 0.11), 9, 7)
			b.set_col(Color("ff8a2b"))
			b.tube(Vector3(1.05, 1.53, 0), Vector3(1.3, 1.45, 0), 0.07, 0.02, 7)
			b.set_col(Color("20202c"))
			b.ball(Vector3(1.05, 1.58, 0), Vector3(0.05, 0.045, 0.09), 6, 5)
		else:
			b.tube(Vector3(0.5, 0.35, 0), Vector3(0.7, 0.8, 0), 0.2, 0.15, 8)
			b.ball(Vector3(0.76, 0.92, 0), Vector3(0.24, 0.2, 0.19), 9, 7)
			b.set_col(Color("ffc845"))
			b.ball(Vector3(1.05, 0.87, 0), Vector3(0.2, 0.06, 0.12), 7, 5)
		_teil(b, i0, f0, 1.0)
		b.m = Transform3D.IDENTITY
	)


static func pfau() -> ArrayMesh:
	return StilNatur._hol("hs_pfau", func(b: StilMesh) -> void:
		b.set_col(Color("1f6fd0"), LK)
		b.ball(Vector3(0, 0.62, 0), Vector3(0.36, 0.24, 0.2), 11, 8)
		b.set_col(Color("8a6a50"))
		for sg: float in [-1.0, 1.0]:
			b.tube(Vector3(0, 0, sg * 0.08), Vector3(0, 0.45, sg * 0.08), 0.025, 0.03, 5)
		# Rad
		for ring in 2:
			var nk := 17 - ring * 4
			for k in nk:
				var a := lerpf(-0.15, PI + 0.15, float(k) / (nk - 1))
				var l := 1.75 - ring * 0.5
				var d := Vector3(-0.32 + ring * 0.05, sin(a), cos(a))
				var p1 := Vector3(-0.2, 0.7, 0) + Vector3(d.x * 0.5, d.y * l, d.z * l)
				b.set_col(Color("2fae78") if k % 2 == 0 else Color("3fc490"), LK)
				b.tube(Vector3(-0.2, 0.7, 0), p1, 0.03, 0.12, 5, false)
				b.set_col(Color("ffc845"), LK)
				b.ball(p1, Vector3(0.04, 0.17, 0.17), 8, 6)
				b.set_col(Color("2b3fb8"), LK)
				b.ball(p1 + Vector3(0.03, 0, 0), Vector3(0.04, 0.1, 0.1), 7, 5)
		_koerper_null(b)
		var i0 := b.v.size()
		var f0 := b.fern.v.size()
		b.set_col(Color("1f6fd0"), LK)
		b.tube(Vector3(0.22, 0.7, 0), Vector3(0.42, 1.2, 0), 0.13, 0.07, 8)
		b.ball(Vector3(0.45, 1.25, 0), Vector3(0.12, 0.1, 0.09), 8, 6)
		b.set_col(Color("ffc845"))
		b.tube(Vector3(0.54, 1.24, 0), Vector3(0.66, 1.2, 0), 0.035, 0.0, 5)
		for q in 3:
			b.set_col(Color("3fc490"))
			b.tube(Vector3(0.42, 1.33, 0), Vector3(0.36 + q * 0.06, 1.56, 0), 0.012, 0.03, 4)
		_teil(b, i0, f0, 1.0)
	)


# =====================================================================
#                              PLATZIERUNG
# =====================================================================
func _t2(p: Vector2) -> float:
	return S.height(p.x, p.y)


## Freie Stelle für ein großes Bauwerk suchen: möglichst nah an wunsch, überall mindestens abst von den Fahrbahnen
func _platz(wunsch: Vector2, w: float, d: float, n: Vector2, abst: float, umkreis: float) -> Vector2:
	var best := 1e9
	var o := Vector2.INF
	var f := Vector2(-n.y, n.x)
	var q := -umkreis
	while q <= umkreis:
		var z := -umkreis
		while z <= umkreis:
			var c := wunsch + Vector2(q, z)
			z += 6.0
			if c.distance_to(wunsch) >= best:
				continue
			var ok := D._free(c, minf(w, d) * 0.5, 0.0)
			for a: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
				for b: float in [-0.5, 0.0, 0.5]:
					if ok and D.road_clear(c + f * w * a + n * d * b) < abst:
						ok = false
			if ok:
				best = c.distance_to(wunsch)
				o = c
		q += 6.0
	return o


func _belege(c: Vector2, n: Vector2, w: float, d: float) -> void:
	var f := Vector2(-n.y, n.x)
	var r := minf(w, d) * 0.5
	var u := -w * 0.5 + r
	while u <= w * 0.5 - r + 0.1:
		D.placed.append([c + f * u, r])
		u += maxf(r, 4.0)


var kap := Vector2.INF
var hof: Array[Vector2] = []
func _kapitol_setzen() -> void:
	# Blick von der Zielgeraden: Front zur Straße (n zeigt von der Straße weg)
	var n := Vector2(0, 1)
	kap = _platz(Vector2(70, 48), 58, 34, n, 9.0, 60.0)
	print("STIL Kapitol ", kap)
	if kap == Vector2.INF:
		return
	put("kapitol", kapitol(), xf_n(kap, _t2(kap) + 0.4, n))
	_belege(kap, n, 60, 34)


func _schlosspark() -> void:
	var n := Vector2(1, 0)
	var c := _platz(Vector2(88, 182), 84, 22, n, 8.0, 70.0)
	print("STIL Schloss ", c)
	if c == Vector2.INF:
		return
	put("schloss", schloss(), xf_n(c - n * 7.0, _t2(c) + 0.3, n))
	_belege(c, n, 84, 20)
	# Achse vor dem Schloss: Teich, Brunnen, Beete
	var a := c - n * 40.0
	var tw := _t2(a)
	if D.road_clear(a) > 16.0:
		var b := StilMesh.new()
		b.set_col(STEIN)
		b.lathe(Vector3.ZERO, [Vector2(14.6, -1.5), Vector2(14.6, 0.55), Vector2(14.8, 0.6), Vector2(14.8, 0.85), Vector2(13.8, 0.85), Vector2(13.8, 0.2)], 48)
		put("teichrand", b.done(), xf(a, tw, 0))
		var g := StilMesh.new()
		g.lathe(Vector3.ZERO, [Vector2(13.9, 0), Vector2(0, 0.001)], 48)
		var w := MeshInstance3D.new()
		var wm: ShaderMaterial = Stil.wasser()      # flaches Becken: kein Uferschaum
		wm.set_shader_parameter("schaum", Color("7fe3e6"))
		wm.set_shader_parameter("flach", Color("3cc4d6"))
		w.mesh = g.done(wm)
		w.position = Vector3(a.x, tw + 0.5, a.y)
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_to_group("water")
		race.add_child(w)
		put("brunnen1", brunnen(true), xf(a, tw + 0.1, 0))
		D.placed.append([a, 16.0])
		var ms := Stil.tier_mat("schwan", 11, {"kopf": Vector3(0.6, 0.5, 0), "kopf_tief": 1.1})
		for k in 7:
			put("schwan", schwan(0), xf(a, tw + 0.5, 0, 1.15), Color(k / 7.0, 8.2 + (k % 3) * 1.7, 0.8, 0), ms)
		for k in 9:
			put("ente", schwan(1), xf(a, tw + 0.5, 0, 1.0), Color(fposmod(k * 0.035 + (k / 5) * 0.5, 1.0), 7.3 + (k / 5) * 5.0, 1.1, 0), ms)
	# Hof bleibt frei von Häusern
	for x: float in [-20.0, -40.0, -58.0]:
		for z: float in [-30.0, -12.0, 12.0, 30.0]:
			hof.append(c + Vector2(x, z))
	# Symmetrisch gestreute Beete, Formschnitt, Brunnen
	var i := 0
	for x: float in [-26.0, -18.0, -58.0, -66.0, -48.0]:
		for z: float in [-34.0, -24.0, -14.0, 14.0, 24.0, 34.0]:
			i += 1
			var p := c + Vector2(x, z)
			if D.road_clear(p) < 5.0 or not D._free(p, 3.2, 0.0):
				continue
			var y := _t2(p)
			if absf(z) < 20.0:
				put("beet%d" % (i % 2), beet(i % 2), xf(p, y, 0))
			else:
				put("form%d" % (i % 4), formschnitt(i % 4), xf(p, y, PI if z > 0.0 else 0.0, 1.25))
			D.placed.append([p, 3.2])
	# Reiter der Garde, Pfauen
	var mp := Stil.tier_mat("pferd", 9, {"kopf": Vector3(0.65, 1.4, 0), "kopf_tief": 0.95, "huefte": 1.1})
	for k in 6:
		var p := c - n * 14.0 + Vector2(0, -26.0 + k * 10.4)
		if D.road_clear(p) > 3.0:
			put("pferd%d" % (k % 3), pferd(k % 3), xf(p, _t2(p), PI), Color(k * 0.17, 0.0, 1.0, 0.06), mp)
	for k in 6:
		put("pferd%d" % (0 if k % 2 == 0 else 2), pferd(0 if k % 2 == 0 else 2), xf(a, tw, 0), Color(k * 0.033, 17.8, 1.5, 0.06), mp)
	var mf := Stil.tier_mat("pfau", 10, {"kopf": Vector3(0.25, 0.75, 0), "kopf_tief": 1.0})
	for k in 14:
		var p := c + Vector2(rng.randf_range(-70, -14), rng.randf_range(-44, 44))
		if D.road_clear(p) > 4.0 and D._free(p, 1.5, 0.0):
			put("pfau", pfau(), xf(p, _t2(p), rng.randf() * TAU, 1.2), Color(rng.randf(), 1.2, 0.25, 0), mf)


func _triumphbogen() -> void:
	for q: float in [330.0, 1548.0, 2075.0]:
		var i := T.idx_at(q)
		var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
		var n := T.normal_at(i)
		var ok := not T.TUNNEL[i] and not T.GAP[i]
		for sd: float in [-1.0, 1.0]:
			for o: float in [13.4, 19.4]:
				for z: float in [-3.6, 3.6]:
					var p := T.P[i] + n * sd * o + f * z
					if D.road_clear(p) < 0.3 or wand(T, i, sd) > 13.0 or not D._free(p, 0.5, 0.0):
						ok = false
		print("STIL Triumphbogen ", q, " ", ok)
		if not ok:
			continue
		var t3 := xf_n(T.P[i], T.H[i], f)
		put("bogentor", bogentor(), t3)
		for sd: float in [-1.0, 1.0]:
			var p := T.P[i] + n * sd * 16.3
			D.placed.append([p, 4.0])
			Solids.box(race, AABB(Vector3(-3.0, -1, -3.8), Vector3(6, 14, 7.6)), xf_n(p, T.H[i], f))


func _riesenrad() -> void:
	var c := _platz(Vector2(-175, 330), 30, 30, Vector2(1, 0), 12.0, 60.0)
	print("STIL Riesenrad ", c)
	if c == Vector2.INF:
		return
	var y := _t2(c)
	# Scheibe zeigt zur Straße (Blickrichtung +x)
	var yaw := PI * 0.5
	put("radstand", radstand(), xf(c, y, yaw))
	_belege(c, Vector2(1, 0), 30, 30)
	var mi := MeshInstance3D.new()
	mi.mesh = riesenrad()
	mi.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x, y + 28.0, c.y))
	mi.add_to_group("dressing")
	race.add_child(mi)
	var tw := mi.create_tween().set_loops()
	tw.tween_property(mi, "rotation:z", TAU, 90.0).from(0.0)


## Zielgerade und Gegengerade: große überdachte Tribünen, dazwischen Statuen und Fahnen
func _stadion() -> void:
	var s := 2060.0
	while s < T.L + 320.0:
		for side: float in [-1.0, 1.0]:
			var st := fposmod(s, T.L)
			var i := T.idx_at(st)
			if T.in_warp(i) or T.TUNNEL[i] or T.GAP[i] or Scenery.pit_zone(T, i, side):
				continue
			var ziel := s > T.L - 260.0 or s < 2060.0
			if not _tribuene(st, side, 25.0, 9 if ziel else 6):
				_tribuene(st, side, 15.0, 5)
		s += 28.0
	for q: float in [675.0, 960.0, 1410.0, 1440.0]:
		for side: float in [-1.0, 1.0]:
			_tribuene(q, side, 20.0, 5)


func _tunnel_innen() -> void:
	for lauf: Array in [[0.2221, 0.2839, false], [0.4308, 0.4617, true]]:
		var wasser_t: bool = lauf[2]
		var b := StilMesh.new()
		b.fern = null
		var s := float(lauf[0]) * T.L + 1.0
		var ende := float(lauf[1]) * T.L - 1.0
		var arch: PackedVector2Array = []
		for q in 13:
			var a := PI * q / 12.0
			arch.append(Vector2(-cos(a) * (Scenery.TUN_W - 0.25), 1.2 + sin(a) * (Scenery.TUN_H - 1.6)))
		arch[0].y = -0.1
		arch[12].y = -0.1
		var k := 0
		while s < ende:
			var i0 := T.idx_at(s)
			var i1 := T.idx_at(minf(s + 3.0, ende))
			k += 1
			s += 3.0
			if not T.TUNNEL[i0] or not T.TUNNEL[i1]:
				continue
			for q in 12:
				var p00 := _tp(i0, arch[q])
				var p01 := _tp(i0, arch[q + 1])
				var p10 := _tp(i1, arch[q])
				var p11 := _tp(i1, arch[q + 1])
				var m := (arch[q] + arch[q + 1]) * 0.5
				var nn2 := Vector2(-m.x, 1.0 - m.y).normalized()
				var nr := T.normal_at(i0)
				var nn := Vector3(nr.x * nn2.x, nn2.y, nr.y * nn2.x)
				if wasser_t:
					var hoch := sin(PI * (q + 0.5) / 12.0)
					b.set_col(Color("0a4f8f").lerp(Color("38d6e0"), hoch), N, 0.35 + hoch * 0.45)
				else:
					var hell := (q + k) % 2 == 0
					b.set_col(Color("fff1d8") if hell else Color("f0c9b4"), LK)
				b.quad(p00, p10, p11, p01, nn)
			# Von außen ein Glashaus aus Kupfer und Gold (der erste Tunnel steht teilweise frei)
			for q in 12:
				var m2 := (arch[q] + arch[q + 1]) * 0.5
				var nr2 := T.normal_at(i0)
				var na := Vector2(m2.x, m2.y - 1.0).normalized()
				b.set_col(Color("9fe0dc") if q % 2 == 0 else Color("7fcac8"), LK)
				var g0 := arch[q] * 1.09 - Vector2(0, 0.6 if q == 0 else 0.0)
				var g1 := arch[q + 1] * 1.09 - Vector2(0, 0.6 if q == 11 else 0.0)
				b.quad(_tp(i0, g0), _tp(i1, g0), _tp(i1, g1), _tp(i0, g1), Vector3(nr2.x * na.x, na.y, nr2.y * na.x))
				if k % 2 == 0:
					b.set_col(Color("fffaf0"), LK)
					b.tube(_tp(i0, g0), _tp(i0, g1), 0.16, 0.16, 5, false)
			for sd: float in [-1.0, 1.0]:      # Gehweg bis an die Wand
				b.set_col(Color("f1dfc6") if k % 2 == 0 else Color("e2caae"))
				var x0 := sd * (T.hw + 0.9)
				var x1 := sd * (Scenery.TUN_W - 0.1)
				b.quad(_tp(i0, Vector2(x0, 0.04)), _tp(i1, Vector2(x0, 0.04)), _tp(i1, Vector2(x1, 0.04)), _tp(i0, Vector2(x1, 0.04)), Vector3.UP)
			if k % 3 == 0:
				b.set_col(GOLD, LK if not wasser_t else N, 0.7)
				for q in 12:
					b.tube(_tp(i0, arch[q] * Vector2(0.985, 0.985)), _tp(i0, arch[q + 1] * Vector2(0.985, 0.985)), 0.2, 0.2, 6, false)
				if not wasser_t:
					b.set_col(Color("fff0c9"), N, 2.2)
					for q: int in [3, 9]:
						b.ball(_tp(i0, arch[q] * 0.95), Vector3(0.3, 0.3, 0.3), 8, 6)
		var mi := MeshInstance3D.new()
		mi.mesh = b.done()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_to_group("dressing")
		race.add_child(mi)
		if not wasser_t:
			continue
		# Fische schwimmen in der gefluteten Röhre über und neben den Karts
		var um := Stil.leben_mat(2, true)
		for sw in 16:
			var i := T.idx_at(lerpf(float(lauf[0]), float(lauf[1]), (sw + 0.5) / 16.0) * T.L)
			if T.H[i] > -3.0:
				continue
			var seite := -1.0 if sw % 2 == 0 else 1.0
			var p := T.P[i] + T.normal_at(i) * seite * rng.randf_range(4.0, 7.0)
			var farb := rng.randf()
			for q in 14:
				put("fisch%d" % (sw % 2), StilNatur.fisch(sw % 2), xf(p, T.H[i] + 3.1, 0.0, rng.randf_range(0.7, 1.1)), Color(fposmod(farb + q * 0.024, 1.0), rng.randf_range(1.8, 3.0), rng.randf_range(0.6, 0.9), farb), um, false, 130.0)
		for q in 14:
			var i := T.idx_at(lerpf(float(lauf[0]) + 0.004, float(lauf[1]) - 0.004, q / 13.0) * T.L)
			if T.H[i] < -3.0:
				var p := T.P[i] + T.normal_at(i) * (8.7 if q % 2 == 0 else -8.7)
				put("kor%d" % (q % 6), StilNatur.koralle(q % 6), xf(p, T.H[i], q * 1.7, 0.9), akz(), Stil.mat(true))


## Sprungschlucht: Fluss am Grund, Wasserfälle neben beiden Kanten
func _wasserfaelle() -> void:
	var spg: Array = T.layout.get("cannons", [])
	if spg.is_empty():
		return
	var s0 := float(spg[0][0]) * T.L
	var s1 := float(spg[0][1]) * T.L
	var im := T.idx_at((s0 + s1) * 0.5)
	var fluss := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(150, 150)
	fluss.mesh = pm
	fluss.material_override = Stil.wasser()
	fluss.position = Vector3(T.P[im].x, FLUSS, T.P[im].y)
	fluss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fluss.add_to_group("water")
	race.add_child(fluss)
	var mb := Stil.tier_mat("flussschwan", 11, {"kopf": Vector3(0.6, 0.5, 0), "kopf_tief": 1.1})
	for k in 8:
		var a := k * TAU / 8.0
		var p := T.P[im] + Vector2(cos(a), sin(a)) * (16.0 + (k % 3) * 5.0)
		if _t2(p) > FLUSS - 2.0:
			continue
		if k % 2 == 0:
			put("boot%d" % (k / 2 % 3), StilNatur.boot(k / 2 % 3), xf(p, FLUSS, a * 2.0, 1.2), Color(rng.randf(), 0.0, 1.0, rng.randf()), Stil.leben_mat(5))
		else:
			for w in 3:
				put("schwan", schwan(0), xf(p, FLUSS, 0, 1.5), Color(w * 0.05 + k * 0.1, 5.0, 0.9, 0), mb)
	for q: Array in [[s1, -1.0], [s0, 1.0]]:
		var i := T.idx_at(float(q[0]) + 1.0 * -float(q[1]))
		var rein := Vector2(cos(T.TA[i]), sin(T.TA[i])) * float(q[1])      # in die Schlucht hinein
		for sd: float in [-1.0, 1.0]:
			var br := 9.0
			var p := T.P[i] + T.normal_at(i) * sd * 20.0 + rein * 6.6
			var oben := T.H[i] - 0.6
			var tief := oben - FLUSS
			var b := StilMesh.new()
			b.fern = null
			var nz := Vector3(0, 0, -1)
			var seg := 10
			for k in seg:
				var t0 := float(k) / seg
				var t1 := float(k + 1) / seg
				# oben waagerecht über die Kante, dann senkrecht
				var z0 := 4.0 * pow(1.0 - minf(t0 * 5.0, 1.0), 2.0) - t0 * 0.8
				var z1 := 4.0 * pow(1.0 - minf(t1 * 5.0, 1.0), 2.0) - t1 * 0.8
				var a := Vector3(-br * 0.5, -tief * t0, z0)
				var c := Vector3(br * 0.5, -tief * t0, z0)
				var d := Vector3(br * 0.5, -tief * t1, z1)
				var e := Vector3(-br * 0.5, -tief * t1, z1)
				b.tri(a, c, d, nz, nz, nz, Vector2(0, t0), Vector2(1, t0), Vector2(1, t1))
				b.tri(a, d, e, nz, nz, nz, Vector2(0, t0), Vector2(1, t1), Vector2(0, t1))
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/stil/wasserfall.gdshader")
			m.set_shader_parameter("noise_a", Stil.rausch())
			m.set_shader_parameter("laenge", tief)
			var mi := MeshInstance3D.new()
			mi.mesh = b.done(m)
			mi.transform = xf_n(p, oben, -rein)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.add_to_group("dressing")
			race.add_child(mi)
			# Fassung aus Stein mit goldenen Kugeln, Gischt am Fuß
			var g := StilMesh.new()
			for sx: float in [-1.0, 1.0]:
				g.set_col(STEIN)
				g.box(Vector3(sx * (br * 0.5 + 0.8), -1.6, 2.4), Vector3(1.7, 5.4, 5.0), 0.15)
				g.set_col(GOLD, LK)
				g.ball(Vector3(sx * (br * 0.5 + 0.8), 1.8, 1.2), Vector3.ONE * 0.85, 14, 10)
			g.set_col(STEIN)
			g.box(Vector3(0, -1.3, 3.6), Vector3(br + 1.0, 1.4, 5.0), 0.1, true)
			g.set_col(Color("f2ffff"), L)
			for k in 12:
				g.ball(Vector3(-br * 0.55 + k * br * 0.1, -tief + 0.3, -1.6 - (k % 3) * 0.8), Vector3(1.3, 0.8 + (k % 2) * 0.5, 1.2), 9, 6)
			put("fallrand%d%d" % [int(sd), int(q[1])], g.done(), xf_n(p, oben, -rein), Color(0, 0, 0, 0), null, false)
			D.placed.append([p - rein * 3.0, 6.5])


const FLUSS := -21.0


func _tp(i: int, a: Vector2) -> Vector3:
	var n := T.normal_at(i)
	var p := T.P[i] + n * a.x
	return Vector3(p.x, T.H[i] + a.y, p.y)


## Baumreihen, Statuen und Formschnitt entlang von Mauern, Hecken und Banden
func _allee() -> void:
	var k := 0
	var s := 4.0
	while s < T.L:
		var i := T.idx_at(s)
		s += 9.0
		k += 1
		if T.TUNNEL[i] or T.GAP[i] or T.in_warp(i):
			continue
		for side: float in [-1.0, 1.0]:
			var bt := bnd(i, side)
			if bt == "fels" or Scenery.pit_zone(T, i, side):
				continue
			var n := T.normal_at(i) * side
			var p := T.P[i] + n * (wand(T, i, side) + 2.3)
			if bt == "gebaeude":
				if k % 3 == 0 and D.road_clear(p - n * 0.8) > 1.1:
					put("form0", formschnitt(0), xf(p - n * 0.8, T.H[i] + 0.1, 0, 0.62))
				continue
			if D.road_clear(p) < 1.6 or not D._free(p, 1.4, 0.0):
				continue
			var y := minf(_t2(p), T.H[i] + 0.3)
			if y < T.H[i] - 4.0:
				continue
			var rosa := (int(s / 130.0) % 2 == 0)
			if k % 7 == 0:
				put("statue", statue(), xf_n(p + n * 1.2, y, Vector2(cos(T.TA[i]), sin(T.TA[i])).rotated(PI * 0.5)))
				D.placed.append([p + n * 1.2, 2.4])
			elif k % 2 == 0:
				var v := (rng.randi() % 2) + (0 if rosa else 2)
				put("abaum%d" % v, alleebaum(v), xf(p + n * 0.6, y, rng.randf() * TAU, rng.randf_range(0.95, 1.25)))
				D.placed.append([p + n * 0.6, 1.8])
			else:
				put("form%d" % (k / 2 % 3), formschnitt(k / 2 % 3), xf(p, y, 0, 1.0))
				D.placed.append([p, 1.0])
			# zweite Baumreihe
			var p2 := p + n * 6.5
			if D.road_clear(p2) > 4.0 and D._free(p2, 2.0, 0.0) and rng.randf() < 0.75:
				var v2 := (rng.randi() % 2) + (2 if rosa else 0)
				put("abaum%d" % v2, alleebaum(v2), xf(p2, _t2(p2), rng.randf() * TAU, rng.randf_range(1.1, 1.5)))
				D.placed.append([p2, 2.0])


## Häuserblocks hinter der ersten Reihe: Karrees mit Innenhöfen, dazwischen kleine Parks
func _stadtfuellung() -> void:
	var bb := T.bounds().grow(230.0)
	var y := bb.position.y
	var zz := 0
	while y < bb.end.y:
		var x := bb.position.x
		zz += 1
		var xx := 0
		while x < bb.end.x:
			xx += 1
			var v := rng.randi() % HAUS_N
			var h := _hh(v)
			var nn: Vector2 = [Vector2(0, 1), Vector2(0, -1)][zz % 2]
			var c := Vector2(x + h.w * 0.5, y)
			x += h.w + (7.0 if xx % 6 == 0 else 0.0)
			var nah := D.road_clear(c)
			if nah > 1e4:
				nah = S.dist_at(c.x, c.y)
			if nah < 11.0 or not D._free(c, 5.4, 0.0):
				continue
			var ok := true
			for a: float in [-0.5, 0.5]:
				for b: float in [-0.5, 0.5]:
					if D.road_clear(c + Vector2(h.w * a, h.d * b)) < 5.0:
						ok = false
			if not ok:
				continue
			var y0 := _t2(c)
			for a: float in [-0.5, 0.5]:
				for b: float in [-0.5, 0.5]:
					if absf(_t2(c + Vector2(h.w * a, h.d * b)) - y0) > 2.5:
						ok = false      # Schlucht und steile Hänge
			for q in hof:
				if c.distance_to(q) < 19.0:
					ok = false
			if not ok or y0 < -4.0:
				continue
			if nah > 62.0 and (h.mesh as ArrayMesh).has_meta("fern"):
				put(str(h.key) + "f", h.mesh.get_meta("fern"), xf_n(c - nn * h.d * 0.5, y0, nn), hausfarbe())
				D.placed.append([c, 5.0])
				continue
			put(h.key, h.mesh, xf_n(c - nn * h.d * 0.5, y0, nn), hausfarbe())
			D.placed.append([c, 5.0])
		y += 15.0 if zz % 2 == 0 else 24.0
	# Lücken: Bäume und Beete
	for t in 5000:
		var p := Vector2(rng.randf_range(bb.position.x, bb.end.x), rng.randf_range(bb.position.y, bb.end.y))
		if D.road_dist(p) > 130.0 or D.road_clear(p) < 4.0 or not D._free(p, 2.2, 0.0):
			continue
		var r := rng.randf()
		if r < 0.75:
			var v := rng.randi() % 4
			put("abaum%d" % v, alleebaum(v), xf(p, _t2(p), r * 90.0, rng.randf_range(1.0, 1.6)))
		elif r < 0.9:
			put("busch%d" % (t % 4), StilNatur.busch(t % 4), xf(p, _t2(p), r * 80.0, rng.randf_range(1.0, 1.6)))
		elif D._free(p, 3.2, 0.0):
			put("beet%d" % (t % 2), beet(t % 2), xf(p, _t2(p), 0))
		D.placed.append([p, 2.2])


func _leute() -> void:
	var s := 0.0
	while s < T.L:
		var i := T.idx_at(s)
		s += rng.randf_range(0.8, 2.6)
		if T.TUNNEL[i] or T.GAP[i] or T.in_warp(i):
			continue
		for side: float in [-1.0, 1.0]:
			if Scenery.pit_zone(T, i, side) or rng.randf() > 0.7:
				continue
			var bt := bnd(i, side)
			if bt != "gebaeude" and bt != "mauer" and bt != "bande":
				continue
			var n := T.normal_at(i) * side
			var p := T.P[i] + n * (wand(T, i, side) + rng.randf_range(0.8, geh - 0.9))
			if D.road_clear(p) > 0.3 and D._free(p, 0.3, 0.0) and absf(_t2(p) - T.H[i]) < 1.2:
				_fans(p, T.H[i], n, 0.08)


func _tiere() -> void:
	var mt := Stil.tier_mat("taube", 10, {"kopf": Vector3(0.13, 0.26, 0), "kopf_tief": 1.5})
	var mh := Stil.tier_mat("hund", 9, {"kopf": Vector3(0.35, 0.55, 0), "kopf_tief": 0.5, "huefte": 0.36})
	var s := 0.0
	var k := 0
	while s < T.L:
		var i := T.idx_at(s)
		s += rng.randf_range(16.0, 30.0)
		k += 1
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		if T.TUNNEL[i] or T.GAP[i] or T.in_warp(i) or Scenery.pit_zone(T, i, side) or bnd(i, side) == "fels":
			continue
		var n := T.normal_at(i) * side
		var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
		var p := T.P[i] + n * (wand(T, i, side) + 1.5)
		if D.road_clear(p) < 1.0 or absf(_t2(p) - T.H[i]) > 1.2:
			continue
		if OS.get_environment("DBG") != "":
			print("STIL Tier ", "Hund" if k % 3 == 0 else "Tauben", " s ", roundi(s), " bei ", p)
		if k % 3 == 0:
			put("hund%d" % (k % 9 / 3), hund(k % 9 / 3), xf(p, T.H[i] + 1.0, -atan2(-n.y, -n.x) + rng.randf_range(-0.7, 0.7), 1.6), Color(rng.randf(), 0.0, 0.5, 0), mh, true, 160.0)
			put("hundebank", hundebank(), xf_n(p, T.H[i] + 0.05, n), akz())
		else:
			# sitzen in Reihen auf der Mauer, ein paar laufen dahinter
			for q in rng.randi_range(7, 14):
				var v := 0 if q % 4 > 0 else 1
				var lang := rng.randf_range(-5.0, 5.0)
				var j := T.idx_at(fposmod(T.SS[i] + lang, T.L))
				if bnd(j, side) in ["mauer", "gebaeude"]:
					var pm := T.P[j] + T.normal_at(j) * side * (wand(T, j, side) + 0.2)
					put("taube%d" % v, taube(v), xf_n(pm, T.H[j] + (1.42 if bnd(j, side) == "mauer" else 0.66), T.normal_at(j) * (1.0 if rng.randf() < 0.5 else -1.0), Vector3.ONE * 1.5) * Transform3D(Basis(Vector3.UP, PI * 0.5 + rng.randf_range(-0.6, 0.6)), Vector3.ZERO), Color(rng.randf(), 0.0, 0.0, 0), mt, true, 130.0)
				else:
					put("taube%d" % v, taube(v), xf(p + f * lang + n * rng.randf_range(-0.5, 1.0), T.H[i] + 0.1, rng.randf() * TAU, 1.5), Color(rng.randf(), 0.35, rng.randf_range(0.6, 1.3), 0), mt, true, 130.0)


func _luft() -> void:
	# Weiße Tauben in Schwärmen, Ballons, Luftschiffe
	var mv := Stil.tier_mat("flugtaube", 1, {"schlag": 11.0})
	for k in 16:
		var i := T.idx_at(k * T.L / 16.0 + 20.0)
		var p := T.P[i] + T.normal_at(i) * rng.randf_range(-20, 20)
		var ra := rng.randf_range(12.0, 24.0)
		var ph := rng.randf()
		var y := T.H[i] + rng.randf_range(15.0, 26.0)
		for q in 9:
			put("flugtaube", StilNatur.moewe(), xf(p + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2)), y + rng.randf_range(-1.5, 1.5), 0, 0.62), Color(fposmod(ph + q * 0.013, 1.0), ra + rng.randf_range(-1.5, 1.5), 0.55, 0), mv, true, 320.0)
	for k in 12:
		var p := Vector2(rng.randf_range(-300, 300), rng.randf_range(-230, 560))
		put("ballon", StilNatur.ballon(), xf(p, rng.randf_range(60, 105), rng.randf() * TAU, rng.randf_range(1.3, 2.0)), Color(rng.randf(), 12.0, 1.0, rng.randf()), Stil.leben_mat(7))
	put("luftschiff", luftschiff(), xf(Vector2(60, -60), 62.0, 0.0, 1.25), Color(0.1, 14.0, 1.0, 0), Stil.leben_mat(7))
	put("luftschiff", luftschiff(), xf(Vector2(-150, 260), 66.0, 1.4, 1.25), Color(0.6, 14.0, 1.0, 0), Stil.leben_mat(7))
