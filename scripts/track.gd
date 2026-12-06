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
# cp: Kontrollpunkte in 1/10 m (Catmull-Rom), profile: [Anteil der Runde, Höhe m],
# open: Abschnitte ohne Bande, pads: [Anteil, Versatz], boxes: Anteile der Gadget-Reihen.
const LAYOUTS := [
	{
		"name": "Kurvenfieber-Ring", "kind": "kurz",
		"cp": [[1200, 1300], [1500, 1300], [1780, 1285], [2000, 1180], [2080, 980], [1980, 800], [1760, 760], [1560, 640], [1560, 450], [1720, 300], [1650, 160], [1350, 140], [1100, 260], [900, 180], [600, 160], [380, 280], [420, 520], [650, 640], [600, 860], [350, 950], [250, 1150], [380, 1280], [600, 1300], [900, 1300]],
		"profile": [[0.0, 0.0], [0.09, 0.0], [0.19, 6.0], [0.34, 6.0], [0.44, 0.0], [0.53, 0.0], [0.59, 3.5], [0.66, 0.0], [1.0, 0.0]],
		"open": [[0.2, 0.33], [0.575, 0.605]],
		"pads": [[0.115, 0.0], [0.27, -3.5], [0.455, 3.0], [0.715, -3.0], [0.9, 0.0]],
		"boxes": [0.2, 0.5, 0.77],
		"sky": "3d7fd6", "horizon": "bfe0f5", "grass": "3f8f3c", "sun": -52.0, "sun_energy": 1.2,
	},
	{
		"name": "Panorama-Runde", "kind": "lang",
		"cp": [[1200, 1300], [1500, 1300], [1850, 1290], [2250, 1200], [2600, 1000], [2750, 700], [2650, 400], [2350, 250], [2050, 350], [1850, 600], [1600, 750], [1350, 650], [1300, 400], [1450, 150], [1520, -150], [1350, -420], [950, -480], [650, -320], [700, -50], [650, 200], [450, 400], [150, 300], [-100, 350], [-200, 650], [-50, 900], [200, 950], [250, 1150], [380, 1280], [600, 1300], [900, 1300]],
		"profile": [[0.0, 0.0], [0.08, 0.0], [0.16, 7.0], [0.32, 7.0], [0.4, 0.0], [0.55, 0.0], [0.62, 4.0], [0.7, 4.0], [0.76, 0.0], [1.0, 0.0]],
		"open": [[0.17, 0.31], [0.63, 0.69]],
		"pads": [[0.1, 0.0], [0.25, 3.0], [0.45, -3.0], [0.58, 0.0], [0.8, 3.0], [0.92, 0.0]],
		"boxes": [0.2, 0.45, 0.66, 0.85],
		"sky": "2b4a8a", "horizon": "f2a65a", "grass": "4a8a3a", "sun": -22.0, "sun_energy": 1.0,
	},
	{
		"name": "Kiesgrube", "kind": "kurz",
		"cp": [[1200, 1300], [1500, 1300], [1750, 1270], [1900, 1100], [1850, 900], [1650, 850], [1500, 700], [1600, 500], [1500, 300], [1250, 280], [1050, 450], [1100, 700], [900, 850], [650, 800], [500, 600], [300, 650], [250, 900], [300, 1150], [400, 1280], [600, 1300], [900, 1300]],
		"profile": [[0.0, 0.0], [0.1, 0.0], [0.2, 4.0], [0.28, 4.0], [0.36, 0.0], [0.6, 0.0], [0.68, 5.0], [0.78, 5.0], [0.86, 0.0], [1.0, 0.0]],
		"open": [[0.205, 0.275], [0.69, 0.77]],
		"pads": [[0.13, 0.0], [0.42, -3.0], [0.6, 2.5], [0.9, 0.0]],
		"boxes": [0.24, 0.5, 0.74],
		"sky": "7a9ab8", "horizon": "d9d2c0", "grass": "7f944f", "sun": -60.0, "sun_energy": 1.1,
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
		raw.append(FALL - 0.2 if o else WALL)
	for i in N:
		var sum := 0.0
		for d in range(-8, 9):
			sum += raw[posmod(i + d, N)]
		EDGE.append(sum / 17.0)
	for pd in layout["pads"]:
		var j := idx_at(pd[0] * L)
		pad_idx.append(j)
		pads.append(P[j] + Vector2(-sin(TA[j]), cos(TA[j])) * pd[1])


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
