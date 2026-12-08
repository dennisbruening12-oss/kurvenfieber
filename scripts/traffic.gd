class_name Traffic
extends RefCounted
## Normalverkehr (08.12.): langsame Autos fahren dauerhaft auf der Hauptlinie mit (Kreislauf,
## tauchen nie aus dem Nichts auf). Wer sie rammt, nimmt Schaden und dreht sich.
## Layout-Key "traffic": {"n": Anzahl, "speed": m/s, "lane": Querversatz} (Autobahn).
## Simulation im festen Takt (step), Darstellung über update_nodes().

const CAR_HX := 2.3      # halbe Länge
const CAR_HY := 1.0      # halbe Breite
const COLORS := ["9aa0a6", "c9ccd1", "2b3550", "3a3d42", "6b7178", "1f2a3a", "8a8f96"]

class Car:
	var s := 0.0
	var lat := 0.0
	var lat_goal := 0.0
	var speed := 15.0
	var sp := 15.0
	var pos := Vector2.ZERO
	var y := 0.0
	var a := 0.0
	var node: Node3D
	var cd := {}
	var hits := 0

var race
var T: Track
var cars: Array[Car] = []


func _init(r, track: Track) -> void:
	race = r
	T = track
	var d: Dictionary = T.layout.get("traffic", {})
	var n := int(d.get("n", 0))
	if n <= 0 or Game.is_time_trial() or OS.get_environment("NOTRAFFIC") != "":
		return
	var lane := float(d.get("lane", 4.2))
	for q in n:
		var c := Car.new()
		# gleichmäßig verteilt, aber nicht in der Startaufstellung (die steht vor s = 0)
		c.s = 80.0 + (T.L - 260.0) * (q + 0.5) / n
		c.lat = lane if q % 2 == 0 else -lane
		c.lat_goal = c.lat
		c.speed = float(d.get("speed", 15.0)) * race.rng.randf_range(0.9, 1.1)
		c.sp = c.speed
		_place(c)
		_make_node(c, q)
		cars.append(c)


func _place(c: Car) -> void:
	var i := T.idx_at(c.s)
	var n := T.normal_at(i)
	c.pos = T.point_at(c.s) + n * c.lat
	c.a = T.TA[i]
	c.y = T.height_at(c.pos, i) + T.JUMP[i]


## Schanze mit Lücke voraus? Dann Anlauf nehmen (sonst kämen die Autos nicht rüber)
func _jump_ahead(c: Car) -> float:
	for j in T.jumps:
		if float(j["gap"]) <= 0.0:
			continue
		var dj := fposmod(float(j["s0"]) - c.s, T.L)
		var past := fposmod(c.s - float(j["s0"]), T.L)
		if dj < 120.0 or past < float(j["s1"]) - float(j["s0"]) + float(j["gap"]) + 6.0:
			return 27.0
	return 0.0


func step(dt: float) -> void:
	if race.state != "race":
		return
	for c in cars:
		var want := maxf(c.speed, _jump_ahead(c))
		c.sp = move_toward(c.sp, want, 6.0 * dt)
		c.s = fposmod(c.s + c.sp * dt, T.L)
		c.lat = move_toward(c.lat, c.lat_goal, 1.2 * dt)
		var i := T.idx_at(c.s)
		var py := c.y
		_place(c)
		if T.GAP[i]:
			# über die Lücke: einfache Flugbahn statt Absturz
			c.y = maxf(py - 4.0 * dt, T.H[i] - 2.0)
		for kk in c.cd.keys():
			c.cd[kk] -= dt
		_collide(c)


func _collide(c: Car) -> void:
	if _jump_ahead(c) > 0.0:
		return   # an Sprüngen über Lücken kein Unfall (sonst fällt man ohne Tempo in die Lücke)
	var f := Vector2(cos(c.a), sin(c.a))
	var nn := Vector2(-f.y, f.x)
	for k in race.karts:
		if k.ghost > 0.0 or k.path.is_pit or absf(k.hy - c.y) > 2.2:
			continue
		var d: Vector2 = k.pos - c.pos
		var lx := d.dot(f)
		var ly := d.dot(nn)
		var px: float = CAR_HX + race.R - absf(lx)
		var py: float = CAR_HY + race.R - absf(ly)
		if px <= 0.0 or py <= 0.0:
			continue
		if px < py:
			k.pos += f * signf(lx) * px
			var vn: float = k.vel.dot(f * signf(lx))
			if vn < c.sp * (1.0 if lx > 0.0 else -1.0):
				k.vel += f * signf(lx) * absf(vn - c.sp) * 0.6
		else:
			k.pos += nn * signf(ly) * py
			var vm: float = k.vel.dot(nn * signf(ly))
			if vm < 0.0:
				k.vel -= nn * signf(ly) * vm * 1.4
		if c.cd.get(k.i, 0.0) > 0.0:
			continue
		var rel: float = (k.vel - f * c.sp).length()
		if rel < 4.0:
			continue   # nur leicht angestupst
		c.cd[k.i] = 1.5
		c.hits += 1
		race.hit(k, clampf(rel * 0.7, 6.0, 18.0), 0.8, (k.pos - c.pos).normalized() * 8.0)
		race.say(k, "Unfall mit dem Verkehr!", 1.4)
		k.sp *= 0.45


## KI: vor einem Verkehrsauto auf die andere Spur ausweichen, sonst abbremsen.
func ai_limit(k, tsp: float) -> float:
	if k.path != T:
		return tsp
	for j in T.jumps:
		if float(j["gap"]) > 0.0 and fposmod(float(j["s0"]) - k.s, T.L) < 120.0:
			return tsp   # Anlauf zur Lücke: nicht für den Verkehr bremsen
	for c in cars:
		var ds := fposmod(c.s - k.s, T.L)
		if ds > 70.0 or ds < 1.0:
			continue
		var closing: float = absf(k.sp) - c.sp
		if closing <= 0.0:
			continue
		if absf(k.lat - c.lat) < 3.2 or ds < 35.0:
			k.lane = -signf(c.lat) * 4.4 if absf(c.lat) > 0.5 else 4.4
			k.lane_wide = true
			# andere Spur auch belegt? dann dahinter bleiben
			for o in cars:
				if o != c and absf(fposmod(o.s - c.s + 15.0, T.L) - 15.0) < 15.0 and signf(o.lat) != signf(c.lat):
					tsp = minf(tsp, c.sp + sqrt(2.0 * race.BRK * 0.5 * maxf(0.0, ds - 9.0)))
	return tsp


func update_nodes() -> void:
	for c in cars:
		c.node.position = Vector3(c.pos.x, c.y, c.pos.y)
		c.node.rotation = Vector3(0.0, -c.a, 0.0)


func _make_node(c: Car, q: int) -> void:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var col := Color(COLORS[q % COLORS.size()])
	var ok := false
	var path := "res://assets/obstacles/verkehr_%d.tscn" % (q % 3)
	if ResourceLoader.exists(path):
		body.add_child((load(path) as PackedScene).instantiate())
		ok = true
	if not ok:
		# SHC-B-Modelle nutzt kein Spielerfahrzeug: klar als Verkehr erkennbar (Grafik-Thread)
		ok = Visuals.make_car(body, col, "shc_b0%d" % (q % 5 + 1), {})
	if not ok:
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(CAR_HX * 2.0, 1.3, CAR_HY * 2.0)
		mi.mesh = bm
		mi.material_override = m
		mi.position.y = 0.75
		body.add_child(mi)
	# Warnblinker oben, damit man den Verkehr früh erkennt
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffb020")
	lamp.omni_range = 6.0
	lamp.light_energy = 1.5
	lamp.position = Vector3(-CAR_HX, 1.2, 0)
	root.add_child(lamp)
	root.add_to_group("traffic")
	race.add_child(root)
	c.node = root


func summary() -> String:
	var n := 0
	for c in cars:
		n += c.hits
	return "Verkehr:%d " % n if not cars.is_empty() else ""
