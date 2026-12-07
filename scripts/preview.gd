class_name Preview
extends RefCounted
## Vorschauflug vor dem Rennen: Die Kamera zeigt in schnellen Schnitten die Höhepunkte der Strecke
## (Kanone, Tunnel, Wasser, Hindernisse, Abzweigungen) und schwenkt dann auf die Startaufstellung.
## Punkte kommen aus dem Layout-Key "showcase" [[t, höhe]] (Grafik-Thread) oder automatisch.

const SHOT_TIME := 2.1
const GRID_TIME := 2.2

var T: Track
var shots: Array = []      # [{s, h, side, len}]
var t := 0.0
var total := 0.0
var idx := -1
var grid_from := Vector3.ZERO
var grid_look_from := Vector3.ZERO
var _sm_pos := Vector3.ZERO     # geglättete Kamera (gegen Restzittern aus der Streckengeometrie)
var _sm_look := Vector3.ZERO
var _sm_k := -1


func _init(track: Track) -> void:
	T = track
	var pts: Array = []   # [s, höhe]
	for sc in T.layout.get("showcase", []):
		pts.append([float(sc[0]) * T.L, float(sc[1]) if sc.size() > 1 else 10.0])
	if pts.is_empty():
		pts = _auto_points()
	var side := 1.0
	for p in pts:
		shots.append({"s": p[0], "h": p[1], "side": side, "len": 46.0})
		side = -side
	total = shots.size() * SHOT_TIME + GRID_TIME


## Höhepunkte automatisch: Kanone, Tunnel, Wasser, Hindernisse, Abzweigungen; sonst die engste Kurve
func _auto_points() -> Array:
	var cand: Array = []   # [s, höhe, Gewicht]
	for c in T.cannons:
		cand.append([fposmod(c[2] - 75.0, T.L), 17.0, 5.0])
	var in_t := false
	for i in T.N:
		if T.TUNNEL[i] and not in_t:
			cand.append([fposmod(T.SS[i] - 35.0, T.L), 7.0, 3.0])
		in_t = T.TUNNEL[i]
	var in_w := false
	for i in T.N:
		if T.WATER[i] and not in_w:
			cand.append([fposmod(T.SS[i] - 20.0, T.L), 9.0, 4.0])
		in_w = T.WATER[i]
	for o in T.layout.get("obstacles", []):
		cand.append([fposmod(float(o["at"]) * T.L - 30.0, T.L), 11.0, 4.0])
	for b in T.branches:
		cand.append([fposmod(b.s0 - 25.0, T.L), 16.0, 3.0])
	# engste Kurve als Ergänzung
	var best_i := 0
	var best_c := 0.0
	for i in range(0, T.N, 4):
		var j := (i + 8) % T.N
		var c := absf(angle_difference(T.TA[i], T.TA[j]))
		if c > best_c and T.SS[i] > 120.0 and T.SS[i] < T.L - 150.0:
			best_c = c
			best_i = i
	cand.append([T.SS[best_i] - 20.0, 12.0, 2.0])
	cand.sort_custom(func(a, b): return a[2] > b[2])
	# höchstens 3 Schnitte, nicht zu nah beieinander, in Fahrtrichtung sortiert
	var out: Array = []
	for c in cand:
		var ok := true
		for o in out:
			if absf(angle_difference(c[0] / T.L * TAU, o[0] / T.L * TAU)) / TAU * T.L < 160.0:
				ok = false
		if ok:
			out.append(c)
		if out.size() >= 3:
			break
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


func _p3(s: float, lat: float, up: float) -> Vector3:
	# stufenlos: Normale und Höhe zwischen den Stützpunkten interpolieren (sonst ruckelt die Kamera)
	s = fposmod(s, T.L)
	var i := T.idx_at(s)
	var j := (i + 1) % T.N
	var seg := fposmod(T.SS[j] - T.SS[i], T.L)
	var f := clampf((s - T.SS[i]) / seg, 0.0, 1.0) if seg > 0.001 else 0.0
	var nrm: Vector2 = T.normal_at(i).lerp(T.normal_at(j), f).normalized()
	var c: Vector2 = T.point_at(s)
	var p: Vector2 = c + nrm * lat
	return Vector3(p.x, T.height_at(c, i) + up, p.y)


## 1 im Tunnel, steigt in den 30 m davor von 0 auf 1
func _tunnel_f(s: float) -> float:
	for d in [0.0, 6.0, 12.0, 18.0, 24.0, 30.0]:
		if T.TUNNEL[T.idx_at(fposmod(s + d, T.L))]:
			return clampf(1.0 - (d - 6.0) / 24.0, 0.0, 1.0)
	# kurz hinter dem Tunnel noch unten bleiben
	if T.TUNNEL[T.idx_at(fposmod(s - 6.0, T.L))]:
		return 1.0
	return 0.0


## Kamera für Zeitpunkt t setzen. Gibt true zurück, wenn der Flug fertig ist.
func update(cam: Camera3D, dt: float, grid_pos: Vector3, grid_look: Vector3) -> bool:
	t += dt
	var n := shots.size()
	var k := int(t / SHOT_TIME)
	if k < n:
		var sh: Dictionary = shots[k]
		var u := fmod(t, SHOT_TIME) / SHOT_TIME
		var e := u * u * (3.0 - 2.0 * u) * 0.5 + u * 0.5
		var s0: float = sh["s"] + e * sh["len"]
		# seitlich versetzt fliegen, Blick auf die Strecke voraus
		var lat: float = sh["side"] * 6.0 * (1.0 - 0.5 * e)
		var up: float = sh["h"] + 4.0 - 4.0 * e
		# Tunnel: rechtzeitig auf die Mitte und knapp über die Fahrbahn, damit die Kamera durch
		# die Röhre fliegt statt durch Decke oder Wand
		var tf := _tunnel_f(s0)
		lat = lerpf(lat, 0.0, tf)
		up = lerpf(up, 2.8, tf)
		var pos := _p3(s0, lat, up)
		var look := _p3(s0 + 38.0, 0.0, 1.0)
		if _sm_k != k:
			_sm_k = k
			_sm_pos = pos
			_sm_look = look
		var w := 1.0 - exp(-6.0 * dt)
		_sm_pos = _sm_pos.lerp(pos, w)
		_sm_look = _sm_look.lerp(look, 1.0 - exp(-3.5 * dt))
		pos = _sm_pos
		look = _sm_look
		cam.global_position = pos
		cam.look_at(look)
		cam.fov = 62.0 + 10.0 * e
		idx = k
		grid_from = pos
		grid_look_from = look
		return false
	var g := clampf((t - n * SHOT_TIME) / GRID_TIME, 0.0, 1.0)
	var ge := 1.0 - pow(1.0 - g, 3.0)
	# Schnitt: hoch über der Startaufstellung, dann hinter den Spieler absenken
	var back := (grid_look - grid_pos)
	back.y = 0.0
	back = back.normalized()
	var high := grid_look + back * 30.0 + Vector3.UP * 26.0
	var c1 := grid_pos - back * 25.0 + Vector3.UP * 14.0
	var a := high.lerp(c1, ge)
	var b := c1.lerp(grid_pos, ge)
	cam.global_position = a.lerp(b, ge)
	cam.look_at(grid_look.lerp(grid_look, ge) - back * 18.0 * (1.0 - ge))
	cam.fov = lerpf(60.0, 70.0, ge)
	return g >= 1.0



## Schwarzblende an den Schnitten (0 bis 1), für die Einblendung
func fade() -> float:
	var n := shots.size()
	var d := 9.0
	for k in range(1, n + 1):
		d = minf(d, absf(t - k * SHOT_TIME))
	d = minf(d, t)
	return clampf(1.0 - d / 0.14, 0.0, 1.0)
