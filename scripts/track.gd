class_name Track
extends RefCounted
## Streckendaten: Mittellinie, Höhenprofil, offene Kanten, Boost-Panels, Boxengasse.
## Simulation läuft in der Ebene (x/z als Vector2), Höhe kommt aus dem Profil.

const HW := 7.0        # halbe Fahrbahnbreite
const WALL := 11.5     # Abstand Mittellinie -> Reifenstapel
const FALL := 8.8      # auf offenen Abschnitten: ab hier fällt man runter
const START_X := 120.0 # Start/Ziel-Linie (auf der unteren Geraden)
# Boxengasse: Streifen neben der Start-Ziel-Geraden, Trennwand mit langer Einfahrt
const PX0 := 50.0
const PX1 := 156.0
const PY0 := 137.0
const PY1 := 144.0
const PD0 := 90.0
const PD1 := 143.0
const PB0 := 98.0
const PB1 := 108.0

# Strecken-Layouts. Alle teilen sich die Start-Ziel-Gerade mit Boxengasse (y = 130 m).
# cp: Kontrollpunkte in 1/10 m (Catmull-Rom), profile: [Anteil der Runde, Höhe m] (auch negativ = abgesenkt),
# open: Abschnitte ohne Bande, pads: [Anteil, Versatz], boxes: Anteile der Gadget-Reihen.
# biome: Landschaftstyp (alpin, canyon, hochgebirge), tunnels: [von, bis],
# water: [von, bis, Wasserspiegel m] (Fahrbahn darunter = Unterwasserfahrt),
# cannons: [Abschuss, Landung, Flughöhe m] (dazwischen ist keine Fahrbahn: Schlucht).
const LAYOUTS := [
	{
		"name": "Kurvenfieber-Ring", "kind": "kurz", "biome": "alpin",
		"cp": [[1200, 1300], [1500, 1300], [1780, 1285], [2000, 1180], [2080, 980], [1980, 800], [1760, 760], [1560, 640], [1560, 450], [1720, 300], [1650, 160], [1350, 140], [1100, 260], [900, 180], [600, 160], [380, 280], [420, 520], [650, 640], [600, 860], [350, 950], [250, 1150], [380, 1280], [600, 1300], [900, 1300]],
		"profile": [[0.0, 0.0], [0.09, 0.0], [0.19, 6.0], [0.34, 6.0], [0.44, 0.0], [0.53, 0.0], [0.59, 3.5], [0.66, 0.0], [1.0, 0.0]],
		"open": [[0.2, 0.33], [0.575, 0.605]],
		"pads": [[0.115, 0.0], [0.27, -3.5], [0.455, 3.0], [0.715, -3.0], [0.9, 0.0]],
		"boxes": [0.2, 0.5, 0.77],
		"tunnels": [[0.445, 0.53]], "water": [], "cannons": [],
		"sky": "3d7fd6", "horizon": "bfe0f5", "grass": "3f8f3c", "sun": -52.0, "sun_energy": 1.2,
	},
	{
		"name": "Felsenschlucht", "kind": "mittel", "biome": "canyon",
		"cp": [[1200, 1300], [1692, 1300], [2348, 1284], [3168, 1136], [4152, 1054], [5136, 1218], [6120, 1136], [6940, 726], [7268, -12], [6940, -750], [6120, -1160], [5300, -996], [4808, -422], [4152, -176], [3496, -504], [3004, -1160], [2184, -1570], [1200, -1488], [544, -996], [708, -340], [380, 234], [-276, 316], [-768, 644], [-604, 1054], [-145, 1267], [216, 1300], [708, 1300]],
		"profile": [[0.0, 0.0], [0.06, 0.0], [0.12, 8.0], [0.25, 12.0], [0.33, 12.0], [0.38, 6.0], [0.44, 14.0], [0.5, 20.0], [0.555, 20.0], [0.605, 18.0], [0.66, 10.0], [0.75, 4.0], [0.85, 4.0], [0.92, 0.0], [1.0, 0.0]],
		"open": [[0.25, 0.33], [0.62, 0.7]],
		"pads": [[0.08, 0.0], [0.3, 3.0], [0.53, 0.0], [0.71, -3.0], [0.88, 0.0]],
		"boxes": [0.15, 0.35, 0.64, 0.8],
		"tunnels": [[0.4, 0.52]], "water": [], "cannons": [[0.555, 0.605, 14.0]],
		"sky": "4f8fcf", "horizon": "f0c79a", "grass": "9a7a4a", "sun": -38.0, "sun_energy": 1.3,
	},
	{
		"name": "Gipfelsturm", "kind": "lang", "biome": "hochgebirge",
		"cp": [[1200, 1300], [1740, 1300], [2640, 1282], [4080, 1210], [5520, 1390], [6960, 1300], [8400, 760], [9480, -140], [9840, -1400], [9120, -2480], [7860, -2840], [6780, -2300], [6060, -1400], [4980, -1040], [4080, -1760], [3900, -3020], [3000, -3920], [1560, -4100], [300, -3560], [-240, -2480], [-1320, -1940], [-2580, -2300], [-3660, -1580], [-3840, -320], [-2940, 580], [-1680, 400], [-960, 760], [-780, 1120], [-276, 1264], [120, 1300], [660, 1300]],
		"profile": [[0.0, 0.0], [0.05, 0.0], [0.12, 10.0], [0.2, 16.0], [0.26, 22.0], [0.3, 22.0], [0.36, 8.0], [0.4, 0.0], [0.42, -4.0], [0.45, -9.0], [0.53, -9.0], [0.56, -3.0], [0.58, 0.0], [0.62, 6.0], [0.7, 18.0], [0.76, 24.0], [0.8, 24.0], [0.84, 16.0], [0.87, 12.0], [0.93, 3.0], [0.97, 0.0], [1.0, 0.0]],
		"open": [[0.26, 0.3], [0.77, 0.83]],
		"pads": [[0.03, 0.0], [0.22, 2.5], [0.38, 0.0], [0.6, 0.0], [0.79, -2.5], [0.9, 3.0], [0.96, 0.0]],
		"boxes": [0.1, 0.3, 0.48, 0.68, 0.9],
		"tunnels": [[0.14, 0.19], [0.62, 0.76]], "water": [[0.405, 0.565, 0.0]], "cannons": [[0.84, 0.87, 16.0]],
		"sky": "6a9fd8", "horizon": "e4eef8", "grass": "5b7f4a", "sun": -30.0, "sun_energy": 1.15,
	},
]

var layout: Dictionary
var title := ""
var P := PackedVector2Array()
var SS := PackedFloat32Array()
var TA := PackedFloat32Array()
var H := PackedFloat32Array()
var OPEN: Array[bool] = []
var EDGE := PackedFloat32Array()  # sichtbare Breite (Kiesbett bzw. Kante), geglättet
var N := 0
var L := 0.0
var pit_wp: Array[Vector2] = [Vector2(72, 140.5), Vector2(103, 140.5), Vector2(149, 140.5), Vector2(164, 132.5)]
var box_spot := Vector2(103, 140.5)
var pads: Array[Vector2] = []
var pad_idx: Array[int] = []
var TUNNEL: Array[bool] = []   # pro Punkt: im Tunnel
var WATER: Array[bool] = []    # pro Punkt: Fahrbahn unter Wasser
var WATER_Y := PackedFloat32Array()  # Wasserspiegel (nur wo WATER)
var GAP: Array[bool] = []      # pro Punkt: keine Fahrbahn (Schlucht zwischen Kanone und Landung)
var cannons: Array = []        # [Index Abschuss, Index Landung, s0, s1, Flughöhe]


func _init(id: int = 0) -> void:
	layout = LAYOUTS[clampi(id, 0, LAYOUTS.size() - 1)]
	title = layout["name"]
	var n: int = layout["cp"].size()
	for i in n:
		var p0 := _cp(i - 1)
		var p1 := _cp(i)
		var p2 := _cp(i + 1)
		var p3 := _cp(i + 2)
		for k in 30:
			var t := k / 30.0
			var t2 := t * t
			var t3 := t2 * t
			var v := 0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3)
			P.append(v * 0.1)
	N = P.size()
	for i in N:
		var a := P[i]
		var b := P[(i + 1) % N]
		SS.append(L)
		TA.append(atan2(b.y - a.y, b.x - a.x))
		L += a.distance_to(b)
	var raw := PackedFloat32Array()
	for i in N:
		var f := SS[i] / L
		H.append(_profile(f))
		var o := false
		for r in layout["open"]:
			if f >= r[0] and f <= r[1]:
				o = true
		OPEN.append(o)
		TUNNEL.append(_in(f, "tunnels") >= 0)
		var w := _in(f, "water")
		WATER.append(w >= 0)
		WATER_Y.append(float(layout["water"][w][2]) if w >= 0 else -1000.0)
		var g := _in(f, "cannons")
		GAP.append(g >= 0 and SS[i] > layout["cannons"][g][0] * L + 4.0 and SS[i] < layout["cannons"][g][1] * L - 4.0)
		raw.append(0.0 if GAP[i] else (FALL - 0.2 if o else WALL))
	for i in N:
		var sum := 0.0
		for d in range(-8, 9):
			sum += raw[posmod(i + d, N)]
		EDGE.append(sum / 17.0)
	for c in layout.get("cannons", []):
		var s0: float = c[0] * L
		var s1: float = c[1] * L
		cannons.append([idx_at(s0), idx_at(s1), s0, s1, float(c[2])])
	for pd in layout["pads"]:
		var j := idx_at(pd[0] * L)
		pad_idx.append(j)
		pads.append(P[j] + Vector2(-sin(TA[j]), cos(TA[j])) * pd[1])


## Index des Abschnitts (tunnels/water/cannons), in dem der Rundenanteil f liegt, sonst -1
func _in(f: float, key: String) -> int:
	var arr: Array = layout.get(key, [])
	for k in arr.size():
		if f >= arr[k][0] and f <= arr[k][1]:
			return k
	return -1


func _profile(f: float) -> float:
	var prof: Array = layout["profile"]
	for k in prof.size() - 1:
		var a: Array = prof[k]
		var b: Array = prof[k + 1]
		if f >= a[0] and f <= b[0]:
			var u: float = (f - a[0]) / maxf(0.0001, b[0] - a[0])
			return lerpf(a[1], b[1], u * u * (3.0 - 2.0 * u))
	return 0.0


func _cp(i: int) -> Vector2:
	var cps: Array = layout["cp"]
	var c: Array = cps[posmod(i, cps.size())]
	return Vector2(c[0], c[1])


func idx_at(s: float) -> int:
	s = fposmod(s, L)
	var lo := 0
	var hi := N - 1
	while lo < hi:
		var m := (lo + hi + 1) >> 1
		if SS[m] <= s:
			lo = m
		else:
			hi = m - 1
	return lo


## Begrenzung der Strecke (für Minikarte und Bäume): Rect2 in Metern
func bounds() -> Rect2:
	var r := Rect2(P[0], Vector2.ZERO)
	for p in P:
		r = r.expand(p)
	return r


## Nächster Mittellinienpunkt. Gibt [index, abstand] zurück.
func nearest(p: Vector2, from: int = -1) -> Array:
	var best := 1e18
	var bi := 0
	if from < 0:
		for i in N:
			var q := p.distance_squared_to(P[i])
			if q < best:
				best = q
				bi = i
	else:
		for d in range(-30, 31):
			var i := posmod(from + d, N)
			var q := p.distance_squared_to(P[i])
			if q < best:
				best = q
				bi = i
		if best > 18.0 * 18.0:
			return nearest(p, -1)
	return [bi, sqrt(best)]


## Höhe der Fahrbahn an einer Position (Index als Startwert für die Suche)
func height_at(p: Vector2, i: int) -> float:
	var j := (i + 1) % N
	var seg := P[j] - P[i]
	var u := clampf((p - P[i]).dot(seg) / maxf(0.0001, seg.length_squared()), 0.0, 1.0)
	return lerpf(H[i], H[j], u)


## Steigung (Höhe pro Meter) in Fahrtrichtung der Strecke
func slope(i: int) -> float:
	var j := (i + 1) % N
	return (H[j] - H[i]) / maxf(0.01, P[i].distance_to(P[j]))


func normal_at(i: int) -> Vector2:
	var a := (TA[posmod(i - 1, N)] + wrapf(TA[i] - TA[posmod(i - 1, N)], -PI, PI) * 0.5)
	return Vector2(-sin(a), cos(a))


func in_pit_rect(p: Vector2) -> bool:
	return p.x >= PX0 and p.x <= PX1 and p.y >= PY0 - 0.4 and p.y <= PY1 + 2.0
