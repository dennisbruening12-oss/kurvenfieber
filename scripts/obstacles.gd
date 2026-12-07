class_name Obstacles
extends RefCounted
## Bewegte Hindernisse: Zug, Tram, Bus (queren die Strecke), Kran (schwingende Last), Welle (Strand),
## Felsbrocken (rollen über die Fahrbahn), Schranke (Baustelle, sperrt abwechselnd eine Hälfte).
## Simulation im festen Takt (step), Darstellung über update_nodes().

const MODEL_DIR := "res://assets/obstacles/"

class Obst:
	var kind := ""
	var s := 0.0          # Position auf der Hauptlinie
	var i := 0
	var period := 10.0
	var phase := 0.0
	var c := Vector2.ZERO  # Mittelpunkt des Streckenquerschnitts
	var f := Vector2.RIGHT # Fahrtrichtung der Strecke
	var n := Vector2.DOWN  # Normale (rechts)
	var h := 0.0
	var lat := 0.0         # aktuelle Querposition des Hindernisses
	var along := 0.0       # Versatz entlang der Strecke
	var hx := 1.0          # halbe Ausdehnung entlang der Strecke
	var hy := 1.0          # halbe Ausdehnung quer
	var active := false
	var soon := 0.0        # Sekunden bis aktiv (für KI und Warnlicht)
	var node: Node3D
	var warn: Node3D
	var cd := {}           # Treffer-Abklingzeit pro Kart
	var hits := 0

var race
var T: Track
var list: Array[Obst] = []


func _init(r, track: Track) -> void:
	race = r
	T = track
	for d in T.layout.get("obstacles", []):
		var o := Obst.new()
		o.kind = d["kind"]
		o.s = float(d["at"]) * T.L
		o.period = float(d.get("period", 10.0))
		o.phase = float(d.get("phase", 0.0))
		o.i = T.idx_at(o.s)
		o.c = T.point_at(o.s)
		o.f = Vector2(cos(T.TA[o.i]), sin(T.TA[o.i]))
		o.n = T.normal_at(o.i)
		o.h = T.H[o.i]
		list.append(o)
		_make_node(o)


## Querfahrt: Zeit für eine Überquerung bei Länge len und Tempo v über die Breite w
func _cross(o: Obst, u: float, v: float, len: float, w: float) -> void:
	var dur := (w + len) / v
	o.active = u < dur
	o.soon = 0.0 if o.active else o.period - u
	o.lat = -w * 0.5 - len * 0.5 + v * u
	o.hx = 1.9
	o.hy = len * 0.5


func step(t: float, dt: float) -> void:
	for o in list:
		var u := fposmod(t + o.phase, o.period)
		match o.kind:
			"zug":
				_cross(o, u, 30.0, 46.0, 36.0)
			"tram":
				_cross(o, u, 14.0, 28.0, 34.0)
			"bus":
				_cross(o, u, 14.0, 12.0, 34.0)
			"kran":
				o.active = true
				o.lat = _kran_lat(o, u)
				o.hx = 1.4
				o.hy = 1.4
			"welle":
				# Welle läuft vom Meer (rechts) über die Fahrbahn und zieht sich zurück
				var k := u / 3.0
				o.active = k < 1.0
				o.soon = 0.0 if o.active else o.period - u
				o.lat = lerpf(28.0, -12.0, sin(clampf(k, 0.0, 1.0) * PI * 0.5)) if k < 0.6 else lerpf(-12.0, 28.0, (k - 0.6) / 0.4)
				o.hx = 6.0
				o.hy = 4.0
			"felsbrocken":
				var dur := 3.0
				o.active = u < dur
				o.soon = 0.0 if o.active else o.period - u
				o.lat = lerpf(-28.0, 28.0, u / dur)
				o.along = lerpf(-6.0, 6.0, u / dur)
				o.hx = 1.7
				o.hy = 1.7
			"schranke":
				# sperrt abwechselnd die linke und rechte Fahrbahnhälfte; beim Wechsel kurz offen (Schranke hoch)
				o.lat = _schranke_lat(o, u)
				o.active = fmod(u, o.period * 0.5) > 0.6
				o.hx = 0.7
				o.hy = 3.5
		for kk in o.cd.keys():
			o.cd[kk] -= dt
		if o.active:
			_collide(o)


func center(o: Obst) -> Vector2:
	return o.c + o.n * o.lat + o.f * o.along


func _collide(o: Obst) -> void:
	var c := center(o)
	for k in race.karts:
		if race.air(k) or k.ghost > 0.0 or k.path != T and k.path.is_branch:
			continue
		var d: Vector2 = k.pos - c
		var lx := d.dot(o.f)
		var ly := d.dot(o.n)
		var px: float = o.hx + race.R - absf(lx)
		var py: float = o.hy + race.R - absf(ly)
		if px <= 0.0 or py <= 0.0:
			continue
		if o.kind == "welle":
			k.sp *= exp(-1.6 / 120.0 * 60.0 * 0.016)
			k.vel += o.n * (-6.0 if fposmod(race.t + o.phase, o.period) < 1.8 else 6.0) * (1.0 / 120.0)
			if o.cd.get(k.i, 0.0) <= 0.0:
				o.cd[k.i] = 2.0
				race.say(k, "Welle!", 1.0)
			continue
		# aus dem Hindernis schieben (kürzere Achse)
		if px < py:
			k.pos += o.f * signf(lx) * px
			var vn: float = k.vel.dot(o.f * signf(lx))
			if vn < 0.0:
				k.vel -= o.f * signf(lx) * vn * 1.4
		else:
			k.pos += o.n * signf(ly) * py
			var vm: float = k.vel.dot(o.n * signf(ly))
			if vm < 0.0:
				k.vel -= o.n * signf(ly) * vm * 1.4
		if o.cd.get(k.i, 0.0) > 0.0:
			continue
		o.cd[k.i] = 1.2
		o.hits += 1
		match o.kind:
			"zug", "tram", "bus":
				var dir := signf(o.lat) if absf(o.lat) > 0.1 else 1.0
				race.hit(k, 16.0, 0.9, o.n * 14.0)
				race.say(k, {"zug": "Vom Zug erwischt!", "tram": "Straßenbahn!", "bus": "Bus!"}[o.kind], 1.4)
			"kran":
				race.hit(k, 10.0, 0.6, o.n * signf(ly) * 9.0)
			"felsbrocken":
				race.hit(k, 12.0, 0.7, o.n * 8.0)
			"schranke":
				race.hit(k, 5.0, 0.0)
		k.sp *= 0.5


func _kran_lat(o: Obst, u: float) -> float:
	return 8.5 * sin(TAU * u / o.period)


func _schranke_lat(o: Obst, u: float) -> float:
	return (-3.6 if u < o.period * 0.5 else 3.6)


## KI: Tempo-Grenze vor einem Hindernis (Zug/Tram/Bus: warten), Spurwahl bei Kran und Schranke.
## Liefert die Zielgeschwindigkeit; setzt k.lane, wenn ausgewichen werden muss.
func ai_limit(k, tsp: float) -> float:
	for o in list:
		var ds := fposmod(o.s - k.s, T.L)
		if ds > 130.0 or ds < -2.0:
			continue
		var arrive: float = ds / maxf(5.0, absf(k.sp))
		match o.kind:
			"zug", "tram", "bus":
				var busy := o.active and absf(o.lat) < o.hy + 9.0 + 6.0
				var coming := not o.active and o.soon < arrive + 1.2
				if busy or coming:
					var stop := maxf(0.0, ds - 12.0)
					tsp = minf(tsp, sqrt(2.0 * race.BRK * 0.5 * stop))
			"kran":
				if ds > 60.0:
					continue
				# Spur wählen, die zur Ankunftszeit am weitesten von der Last entfernt ist
				var best := 0.0
				var bestd := -1.0
				for lane: float in [-3.4, 0.0, 3.4]:
					var dmin := 99.0
					for j in 5:
						var tt: float = race.t + arrive + (j - 2) * 0.15
						var u := fposmod(tt + o.phase, o.period)
						dmin = minf(dmin, absf(_kran_lat(o, u) - lane))
					if dmin > bestd:
						bestd = dmin
						best = lane
				k.lane = best
				if bestd < 3.0:
					tsp = minf(tsp, maxf(14.0, absf(k.sp) * 0.85))
			"schranke":
				if ds > 80.0:
					continue
				var u2 := fposmod(race.t + arrive + o.phase, o.period)
				k.lane = -signf(_schranke_lat(o, u2)) * 3.6
	return tsp


func _make_node(o: Obst) -> void:
	var path := MODEL_DIR + o.kind + ".tscn"
	var root := Node3D.new()
	if ResourceLoader.exists(path):
		var sc: PackedScene = load(path)
		if sc != null:
			root.add_child(sc.instantiate())
	else:
		root.add_child(_placeholder(o.kind))
	root.add_to_group("obstacle_" + o.kind)
	race.add_child(root)
	o.node = root
	# Warnlicht an Bahnübergängen
	if o.kind in ["zug", "tram", "bus"]:
		var wl := Node3D.new()
		for side in [-1.0, 1.0]:
			var p: Vector2 = o.c - o.f * 6.0 + o.n * side * 9.5
			var post := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.3, 3.2, 0.3)
			post.mesh = bm
			post.material_override = _mat(Color("e9e9e9"))
			post.position = Vector3(p.x, o.h + 1.6, p.y)
			wl.add_child(post)
			var lamp := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.35
			sm.height = 0.7
			lamp.mesh = sm
			lamp.material_override = _mat(Color("ff2a1f"), 5.0)
			lamp.position = Vector3(p.x, o.h + 3.3, p.y)
			lamp.name = "Lamp"
			wl.add_child(lamp)
		race.add_child(wl)
		o.warn = wl


func _mat(c: Color, emis: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emis
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _box(sx: float, sy: float, sz: float, c: Color, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(sx, sy, sz)
	mi.mesh = bm
	mi.material_override = _mat(c)
	mi.position = pos
	return mi


## Platzhalter-Modelle (Länge entlang +X, Ursprung in der Mitte am Boden)
func _placeholder(kind: String) -> Node3D:
	var n := Node3D.new()
	match kind:
		"zug":
			for k in 3:
				n.add_child(_box(14.5, 3.8, 3.4, Color("b03a2e") if k == 0 else Color("5d6d7e"), Vector3(-15.5 + k * 15.5, 2.2, 0)))
		"tram":
			n.add_child(_box(27.0, 3.4, 2.6, Color("f4d03f"), Vector3(0, 2.0, 0)))
			n.add_child(_box(27.0, 0.8, 2.7, Color("2e4053"), Vector3(0, 2.6, 0)))
		"bus":
			n.add_child(_box(11.5, 3.2, 2.6, Color("2e86c1"), Vector3(0, 1.9, 0)))
		"kran":
			n.add_child(_box(2.8, 2.2, 2.8, Color("e67e22"), Vector3(0, 1.6, 0)))
			n.add_child(_box(0.15, 14.0, 0.15, Color("333333"), Vector3(0, 9.7, 0)))
		"welle":
			var w := _box(12.0, 1.2, 8.0, Color(0.85, 0.95, 1.0, 0.55), Vector3(0, 0.5, 0))
			n.add_child(w)
		"felsbrocken":
			var mi := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 1.8
			sm.height = 3.4
			mi.mesh = sm
			mi.material_override = _mat(Color("7a6a58"))
			mi.position = Vector3(0, 1.7, 0)
			n.add_child(mi)
		"schranke":
			for k in 5:
				n.add_child(_box(1.0, 1.1, 1.4, Color("e5482f") if k % 2 == 0 else Color.WHITE, Vector3(0, 0.55, -2.8 + k * 1.4)))
	return n


func update_nodes(t: float) -> void:
	for o in list:
		var c := center(o)
		var show := o.active or o.kind in ["kran", "schranke"]
		o.node.visible = show
		if not show:
			if o.warn:
				_blink(o, t, o.soon < 3.0)
			continue
		var y := o.h
		var ang := -atan2(o.f.y, o.f.x)
		if o.kind in ["zug", "tram", "bus"]:
			ang -= PI / 2.0   # fährt quer zur Strecke
		if o.kind == "felsbrocken":
			o.node.rotation = Vector3(0, ang, -o.lat * 0.6)
		else:
			o.node.rotation = Vector3(0, ang, 0)
		if o.kind == "schranke" and not o.active:
			y += 2.5   # Schranke hoch während des Seitenwechsels
		o.node.position = Vector3(c.x, y, c.y)
		if o.warn:
			_blink(o, t, true)


func _blink(o: Obst, t: float, on: bool) -> void:
	for ch in o.warn.get_children():
		if ch.name.begins_with("Lamp"):
			ch.visible = on and fmod(t * 3.0, 1.0) < 0.5


func summary() -> String:
	var out := ""
	for o in list:
		out += "%s:%d " % [o.kind, o.hits]
	return out
