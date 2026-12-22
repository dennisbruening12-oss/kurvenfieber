class_name Traffic
extends RefCounted
## Normalverkehr (08.12.): langsame Autos fahren dauerhaft auf der Hauptlinie mit (Kreislauf,
## tauchen nie aus dem Nichts auf). Wer sie rammt, nimmt Schaden und dreht sich.
## Layout-Key "traffic": {"n": Anzahl, "speed": m/s, "lane": Querversatz, "lanes": [..],
## "n_back"/"speed_back"/"back_lane": Gegenverkehr} (Autobahn).
## Simulation im festen Takt (step), Darstellung über update_nodes().

const CAR_HX := 2.3      # halbe Länge
const CAR_HY := 1.0      # halbe Breite
const TRAFFIC_MODELS := ["shc_a02", "shc_a06", "shc_a07", "shc_a09", "shc_b03", "shc_b04"]
const COLORS := ["9aa0a6", "c9ccd1", "2b3550", "3a3d42", "6b7178", "1f2a3a", "8a8f96"]

class Car:
	var s := 0.0
	var dir := 1.0        # +1 mit dem Rennen, -1 Gegenverkehr
	var lat := 0.0
	var lat_goal := 0.0
	var speed := 15.0
	var sp := 15.0
	var pos := Vector2.ZERO
	var y := 0.0
	var vy := 0.0
	var a := 0.0
	var pp := Vector2.ZERO   # vorheriger Schritt (für flüssige Darstellung)
	var py := 0.0
	var pa := 0.0
	var hidden := false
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
	var lanes: Array = d.get("lanes", [lane, -lane])
	var nb := int(d.get("n_back", 0))
	var back_lane := float(d.get("back_lane", -lane))
	var q := 0
	for m in n:
		var c := Car.new()
		# gleichmäßig verteilt, aber nicht in der Startaufstellung (die steht vor s = 0)
		c.s = 80.0 + (T.L - 260.0) * (m + 0.5) / n
		c.lat = float(lanes[m % lanes.size()])
		c.speed = float(d.get("speed", 15.0)) * race.rng.randf_range(0.9, 1.1)
		_add(c, q)
		q += 1
	# 13.12. (Dennis): Gegenverkehr auf der linken Spur
	for m in nb:
		var c := Car.new()
		c.dir = -1.0
		c.s = 40.0 + (T.L - 200.0) * (m + 0.25) / nb
		c.lat = back_lane
		c.speed = float(d.get("speed_back", d.get("speed", 15.0))) * race.rng.randf_range(0.9, 1.1)
		_add(c, q)
		q += 1


func _add(c: Car, q: int) -> void:
	c.lat_goal = c.lat
	c.sp = c.speed
	_place(c)
	c.y = _ground(c)
	c.pp = c.pos
	c.py = c.y
	c.pa = c.a
	_make_node(c, q)
	cars.append(c)


## Lage aus der geglätteten Mittellinie (Tangente über ±3 m), sonst springt die Richtung
## an jedem Stützpunkt und die Autos ruckeln in Kurven
func _place(c: Car) -> void:
	var p := T.point_at(c.s)
	var tg := T.point_at(c.s + 3.0) - T.point_at(c.s - 3.0)
	if tg.length_squared() < 0.0001:
		tg = Vector2(cos(T.TA[T.idx_at(c.s)]), sin(T.TA[T.idx_at(c.s)]))
	tg = tg.normalized()
	var n := Vector2(-tg.y, tg.x)
	c.pos = p + n * c.lat
	c.a = atan2(tg.y, tg.x) + (PI if c.dir < 0.0 else 0.0)


func _ground(c: Car) -> float:
	var i := T.idx_at(c.s)
	return T.height_at(c.pos, i) + T.jump_h(c.s, c.lat)


## Schanze mit Lücke voraus? Dann Anlauf nehmen (sonst kämen die Autos nicht rüber)
func _jump_ahead(c: Car) -> float:
	if c.dir < 0.0:
		return 0.0
	for j in T.jumps:
		if float(j["gap"]) <= 0.0:
			continue
		var dj := fposmod(float(j["s0"]) - c.s, T.L)
		var past := fposmod(c.s - float(j["s0"]), T.L)
		if dj < 120.0 or past < float(j["s1"]) - float(j["s0"]) + float(j["gap"]) + 6.0:
			return 27.0
	return 0.0


## Gegenverkehr kann Schanzen nicht rückwärts fahren: dort kurz ausgeblendet (fährt "unten durch")
func _behind_ramp(c: Car) -> bool:
	if c.dir > 0.0:
		return false
	for j in T.jumps:
		if absf(c.lat - float(j["lat"])) > float(j["w"]) * 0.5 + CAR_HY:
			continue
		var past := fposmod(c.s - float(j["s0"]) + 6.0, T.L)
		if past < float(j["s1"]) - float(j["s0"]) + float(j["gap"]) + 12.0:
			return true
	return false


func step(dt: float) -> void:
	for c in cars:
		c.pp = c.pos
		c.py = c.y
		c.pa = c.a
	if race.state != "race":
		return
	for c in cars:
		var want := maxf(c.speed, _jump_ahead(c))
		c.sp = move_toward(c.sp, want, 6.0 * dt)
		c.s = fposmod(c.s + c.dir * c.sp * dt, T.L)
		c.lat = move_toward(c.lat, c.lat_goal, 1.2 * dt)
		var i := T.idx_at(c.s)
		_place(c)
		var g := _ground(c)
		c.hidden = _behind_ramp(c)
		if T.GAP[i] and c.dir > 0.0:
			# über die Lücke: einfache Flugbahn statt Absturz
			c.vy -= 20.0 * dt
			c.y = maxf(c.y + c.vy * dt, T.H[i] - 2.0)
		elif g < c.y - 0.1 and not c.hidden:
			# Schanzen-Ende: kurz fliegen statt auf den Boden zu springen
			c.vy -= 20.0 * dt
			c.y = maxf(g, c.y + c.vy * dt)
			if c.y <= g:
				c.vy = 0.0
		else:
			c.vy = clampf((g - c.y) / maxf(dt, 0.001), -2.0, 12.0) if not c.hidden else 0.0
			c.y = g
		for kk in c.cd.keys():
			c.cd[kk] -= dt
		if not c.hidden:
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
		if OS.get_environment("DBG") != "":
			print("VERKEHR %s dir=%d s=%.0f clat=%.1f klat=%.1f lane=%.1f rel=%.0f" % [k.nick, c.dir, c.s, c.lat, k.lat, k.lane, rel])
		race.bump_hit(k, clampf(rel * 0.7, 6.0, 18.0), 0.8, (k.pos - c.pos).normalized() * 8.0)
		race.say(k, "Unfall mit dem Verkehr!", 1.4)
		k.sp *= 0.45


## KI: vor einem Verkehrsauto auf die andere Spur ausweichen, sonst abbremsen.
## Gegenverkehr: rechtzeitig zur Seite (Annäherung mit Summe beider Tempi).
func ai_limit(k, tsp: float) -> float:
	if k.path != T:
		return tsp
	for j in T.jumps:
		if float(j["gap"]) > 0.0 and fposmod(float(j["s0"]) - k.s, T.L) < 120.0:
			return tsp   # Anlauf zur Lücke: nicht für den Verkehr bremsen
	var best := 1e9
	for c in cars:
		if c.hidden:
			continue
		var ds := fposmod(c.s - k.s, T.L)
		if ds < 1.0:
			continue
		if c.dir < 0.0:
			if ds > 170.0 or ds >= best:
				continue
			if absf(k.lat - c.lat) < 4.6 or ds < 90.0:
				best = ds
				k.lane = c.lat + 5.0 if c.lat < 0.0 else c.lat - 5.0
				k.lane_wide = true
			continue
		if ds > 70.0 or ds >= best:
			continue
		var closing: float = absf(k.sp) - c.sp
		if closing <= 0.0:
			continue
		if absf(k.lat - c.lat) < 4.0 or ds < 35.0:
			best = ds
			k.lane = c.lat - 5.0 if c.lat > 0.5 else c.lat + 5.0
			k.lane_wide = true
			# Lücke daneben belegt (Gegenverkehr oder zweite Spur)? dann dahinter bleiben
			for o in cars:
				if o == c or o.hidden:
					continue
				var dso := absf(fposmod(o.s - c.s + 30.0, T.L) - 30.0)
				if dso < (30.0 if o.dir < 0.0 else 12.0) and absf(o.lat - k.lane) < 2.6:
					tsp = minf(tsp, c.sp + sqrt(2.0 * race.BRK * 0.5 * maxf(0.0, ds - 9.0)))
	return tsp


## Online (19.12.): der Host schickt den Verkehr mit, Clients rechnen ihn nicht mehr selbst
## (sonst laufen die Autos auseinander und man prallt gegen unsichtbare Autos).
## Je Auto: s, lat, sp, y, hidden
func net_state() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for c in cars:
		out.append_array([c.s, c.lat, c.sp, c.y, 1.0 if c.hidden else 0.0])
	return out


## Client: Zustand übernehmen und um age Sekunden vorausrechnen (gleiche Zeit wie das eigene Auto)
func net_apply(st: PackedFloat32Array, age: float, moving: bool) -> void:
	if st.size() != cars.size() * 5:
		return
	for i in cars.size():
		var c := cars[i]
		var o := i * 5
		var s := st[o] + c.dir * st[o + 2] * (age if moving else 0.0)
		var ns := fposmod(s, T.L)
		var jump := absf(ns - c.s) > 12.0 and absf(ns - c.s) < T.L - 12.0
		# weich nachführen, große Sprünge (Neustart, Lücke) direkt
		c.s = ns if jump else fposmod(c.s + clampf(wrapf(ns - c.s, -T.L * 0.5, T.L * 0.5), -6.0, 6.0) * 0.35, T.L)
		c.lat = lerpf(c.lat, st[o + 1], 0.35)
		c.sp = st[o + 2]
		c.y = st[o + 3] if jump else lerpf(c.y, st[o + 3], 0.4)
		c.hidden = st[o + 4] > 0.5
		_place(c)
		c.pp = c.pos
		c.py = c.y
		c.pa = c.a


func update_nodes() -> void:
	var fr := Engine.get_physics_interpolation_fraction()
	for c in cars:
		c.node.visible = not c.hidden
		var p := c.pp.lerp(c.pos, fr) if c.pp.distance_squared_to(c.pos) < 25.0 else c.pos
		c.node.position = Vector3(p.x, lerpf(c.py, c.y, fr), p.y)
		c.node.rotation = Vector3(0.0, -lerp_angle(c.pa, c.a, fr), 0.0)


func _make_node(c: Car, q: int) -> void:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var col := Color(COLORS[q % COLORS.size()])
	var ok := false
	if Stil.art == "autobahn":
		# Stil: rundliche Camper, Laster und Kleinwagen passend zur Landschaft
		var v := q % StilLand.AUTO_N
		Stil.viele(body, StilLand.auto(v), [[Transform3D.IDENTITY, Color(0, 0, 0, fposmod(q * 0.375 + 0.06, 1.0))]])
		ok = true
	var path := "res://assets/obstacles/verkehr_%d.tscn" % (q % 3)
	if not ok and ResourceLoader.exists(path):
		body.add_child((load(path) as PackedScene).instantiate())
		ok = true
	if not ok:
		# Modelle, die kein Spielerfahrzeug nutzt: klar als Verkehr erkennbar
		ok = Visuals.make_car(body, col, TRAFFIC_MODELS[q % TRAFFIC_MODELS.size()], {})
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
