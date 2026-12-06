class_name Track
extends RefCounted
## Streckendaten: Mittellinie, Breiten, Boxengasse. Alles in Metern, Ebene x/z (hier als Vector2 x/y).

const HW := 7.0        # halbe Fahrbahnbreite
const WALL := 11.5     # Abstand Mittellinie -> Reifenstapel
const START_X := 120.0 # Start/Ziel-Linie (auf der unteren Geraden)
# Boxengasse: Streifen neben der Start-Ziel-Geraden, Trennwand mit Ein- und Ausfahrt
const PX0 := 70.0
const PX1 := 156.0
const PY0 := 137.0
const PY1 := 144.0
const PD0 := 83.0
const PD1 := 143.0
const PB0 := 96.0
const PB1 := 106.0

# Kontrollpunkte (Entwurf in 1/10 m), werden per Catmull-Rom geglättet
const CP := [[1200, 1300], [1500, 1300], [1780, 1285], [2000, 1180], [2080, 980], [1980, 800], [1760, 760], [1560, 640], [1560, 450], [1720, 300], [1650, 160], [1350, 140], [1100, 260], [900, 180], [600, 160], [380, 280], [420, 520], [650, 640], [600, 860], [350, 950], [250, 1150], [380, 1280], [600, 1300], [900, 1300]]

var P := PackedVector2Array()
var SS := PackedFloat32Array()
var TA := PackedFloat32Array()
var N := 0
var L := 0.0
var pit_wp: Array[Vector2] = [Vector2(78, 140.5), Vector2(101, 140.5), Vector2(149, 140.5), Vector2(164, 132.5)]
var box_spot := Vector2(101, 140.5)


func _init() -> void:
	var n := CP.size()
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


func _cp(i: int) -> Vector2:
	var c: Array = CP[posmod(i, CP.size())]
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


func normal_at(i: int) -> Vector2:
	var a := (TA[posmod(i - 1, N)] + wrapf(TA[i] - TA[posmod(i - 1, N)], -PI, PI) * 0.5)
	return Vector2(-sin(a), cos(a))


func in_pit_rect(p: Vector2) -> bool:
	return p.x >= PX0 and p.x <= PX1 and p.y >= PY0 - 0.4 and p.y <= PY1 + 2.0
