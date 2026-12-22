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

## Auslösbare Falle: Pfosten am Rand umfahren -> Gerüst/Kranarm/Container/Baum kippt quer auf die Fahrbahn
## und sperrt sie zum Teil, bis sie nach RESET_T wieder aufgestellt ist.
class Trap:
	var kind := ""
	var s := 0.0
	var i := 0
	var side := 1.0
	var post := Vector2.ZERO   # Pfosten (Auslöser)
	var c := Vector2.ZERO      # Mitte der Sperrfläche
	var f := Vector2.RIGHT
	var n := Vector2.DOWN
	var h := 0.0
	var block_w := 6.0
	var block_len := 4.0
	var state := "ready"       # ready, falling, down
	var t := 0.0
	var by := ""               # wer ausgelöst hat
	var node: Node3D
	var pivot: Node3D          # Platzhalter: kippender Teil
	var model: Node            # Modell vom Grafik-Thread (trigger()/reset())
	var cd := {}
	var stuck := {}            # Kart -> Sekunden eingeklemmt
	var org := Vector2.ZERO    # Fuß der Falle am Straßenrand
	var hits := 0
	var triggers := 0

const TRAP_BLOCK := {"geruest": [7.0, 5.2], "baum": [2.5, 10.5], "container_stapel": [2.6, 6.4], "werbetafel": [6.0, 5.0]}  # [Länge, Breite quer]
const TRAP_NAMES := {"geruest": "Baugerüst", "container_stapel": "Containerstapel", "baum": "Baum", "werbetafel": "Werbetafel"}
const FALL_T := 0.8
const RESET_T := 25.0
const EDGE_LAT := 8.0      # Ursprung der Falle: Straßenrand (Fahrbahn 7 m halbe Breite + Bankett)
const POST_LAT := 8.0      # Pfosten am Straßenrand (nur wer den Rand berührt, löst aus)
const POST_R := 0.9
const KART_HALF := 1.05   # halbe Autobreite

var race
var T: Track
var list: Array[Obst] = []
var traps: Array[Trap] = []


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
	for td in T.traps:
		var tr := Trap.new()
		tr.kind = td["kind"]
		tr.s = td["s"]
		tr.i = td["i"]
		tr.side = signf(td["side"]) if td["side"] != 0.0 else 1.0
		tr.f = Vector2(cos(T.TA[tr.i]), sin(T.TA[tr.i]))
		tr.n = T.normal_at(tr.i)
		tr.h = T.H[tr.i]
		var base := T.point_at(tr.s)
		var sz: Array = TRAP_BLOCK.get(tr.kind, [4.0, 6.0])
		tr.block_len = sz[0]
		tr.block_w = sz[1]
		var org := base + tr.n * tr.side * EDGE_LAT
		tr.org = org
		var inward := -tr.n * tr.side
		# Auslöser (Pfosten) kurz vor der Falle, 0,6 m in die Fahrbahn hinein (wie im Modell)
		var trig := Vector3(-tr.block_len * 0.5 - 0.8, 0.0, 0.6)
		_make_trap_node(tr, org)
		if tr.model != null:
			if tr.model.has_method("block_w"):
				tr.block_w = tr.model.block_w()
				tr.block_len = tr.model.block_len()
				trig = Vector3(-tr.block_len * 0.5 - 0.8, 0.0, 0.6)
			var tn: Node3D = tr.model.get_node_or_null("Trigger")
			if tn != null:
				trig = tn.position
		tr.post = org + tr.f * trig.x + inward * trig.z
		# Sperrfläche: vom Rand über block_w nach innen, block_len lang
		tr.c = org + inward * tr.block_w * 0.5
		traps.append(tr)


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
				o.hx = 2.1
				o.hy = 2.1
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
	for tr in traps:
		_trap_step(tr, dt)


func _trap_step(tr: Trap, dt: float) -> void:
	for kk in tr.cd.keys():
		tr.cd[kk] -= dt
	match tr.state:
		"ready":
			for k in race.karts:
				if race.air(k) or k.ghost > 0.0 or k.path != T or k.hy > tr.h + 2.0:
					continue
				if _trap_touch(tr, k):
					tr.state = "falling"
					tr.t = 0.0
					tr.by = k.nick
					tr.triggers += 1
					k.sp *= 0.8
					k.dmg = minf(100.0, k.dmg + 3.0)
					race.say(k, TRAP_NAMES.get(tr.kind, "Falle") + " umgefahren!", 1.4)
					race.burst(tr.post, tr.h + 1.0, Color("ffd27a"), 16)
					if race.sfx:
						race.sfx.impact(k, 4.0)
					if tr.model != null and tr.model.has_method("trigger"):
						tr.model.trigger()
					break
		"falling":
			tr.t += dt
			if tr.t >= FALL_T:
				tr.state = "down"
				tr.t = 0.0
				tr.stuck.clear()
				race.burst(tr.c, tr.h + 0.5, Color("c8b89a"), 30)
				# wer beim Umfallen darunter ist: Treffer, aber nicht eingeklemmt (fährt durch)
				for k in race.karts:
					if _in_block(tr, k, 0.0):
						race.bump_hit(k, 9.0, 0.5)
						race.say(k, "Erwischt!", 1.0)
						k.ghost = maxf(k.ghost, 1.0)
						tr.cd[k.i] = 1.5
		"down":
			tr.t += dt
			_trap_collide(tr)
			if tr.t >= RESET_T:
				tr.state = "ready"
				tr.t = 0.0
				if tr.model != null and tr.model.has_method("reset"):
					tr.model.reset()


func _trap_collide(tr: Trap) -> void:
	var hx := tr.block_len * 0.5
	var hy := tr.block_w * 0.5
	for k in race.karts:
		if race.air(k) or k.ghost > 0.0 or k.path != T or k.hy > tr.h + 1.8:
			continue
		var d: Vector2 = k.pos - tr.c
		var lx := d.dot(tr.f)
		var ly := d.dot(tr.n)
		var px: float = hx + race.R - absf(lx)
		var py: float = hy + race.R - absf(ly)
		if px <= 0.0 or py <= 0.0:
			tr.stuck.erase(k.i)
			continue
		# eingeklemmt (z. B. zwischen Falle und Wand): kurz durchlassen statt festhängen
		tr.stuck[k.i] = tr.stuck.get(k.i, 0.0) + 1.0 / 120.0
		if tr.stuck[k.i] > 0.5:
			k.ghost = maxf(k.ghost, 0.8)
			tr.stuck.erase(k.i)
			continue
		if px < py:
			k.pos += tr.f * signf(lx) * px
			var vn: float = k.vel.dot(tr.f * signf(lx))
			if vn < 0.0:
				k.vel -= tr.f * signf(lx) * vn * 1.3
		else:
			k.pos += tr.n * signf(ly) * py
			var vm: float = k.vel.dot(tr.n * signf(ly))
			if vm < 0.0:
				k.vel -= tr.n * signf(ly) * vm * 1.3
		if tr.cd.get(k.i, 0.0) > 0.0:
			continue
		tr.cd[k.i] = 1.2
		tr.hits += 1
		race.bump_hit(k, 7.0, 0.4)
		race.say(k, "In die Falle gekracht!", 1.2)
		k.sp *= 0.45


## Berührt das Kart die stehende Falle (Pfosten oder Aufbau am Rand)?
func _trap_touch(tr: Trap, k) -> bool:
	# nur echte Berührung: Autobreite statt Kollisionskreis, sonst kippt die Falle schon,
	# wenn jemand nur am Fahrbahnrand vorbeifährt
	if k.pos.distance_to(tr.post) < POST_R + KART_HALF:
		return true
	var d: Vector2 = k.pos - tr.org
	var along := absf(d.dot(tr.f))
	var inward := d.dot(-tr.n * tr.side)   # > 0: Richtung Fahrbahn
	return along < tr.block_len * 0.5 + KART_HALF and inward < KART_HALF + 0.15 and inward > -8.0


func _in_block(tr: Trap, k, pad: float) -> bool:
	if race.air(k) or k.path != T:
		return false
	var d: Vector2 = k.pos - tr.c
	return absf(d.dot(tr.f)) < tr.block_len * 0.5 + race.R + pad and absf(d.dot(tr.n)) < tr.block_w * 0.5 + race.R + pad


## Liegt eine ausgelöste Falle in der Nähe (für Testfotos)?
func trap_fallen_near(k, dist: float) -> bool:
	for tr in traps:
		if tr.state == "down" and tr.t > 0.3:
			var ds := fposmod(tr.s - k.s, T.L)
			if ds < dist and ds > 15.0:
				return true
	return false


func center(o: Obst) -> Vector2:
	return o.c + o.n * o.lat + o.f * o.along


func _collide(o: Obst) -> void:
	var c := center(o)
	for k in race.karts:
		if race.air(k) or k.ghost > 0.0 or k.path != T and k.path.is_branch:
			continue
		# im Sprung drüber weg (Schanze vor dem Zug)
		if k.hop and k.hy - T.height_at(c, T.idx_at(o.s)) > (2.6 if o.kind in ["zug", "tram", "bus"] else 1.4):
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
				race.bump_hit(k, 16.0, 0.9, o.n * 14.0)
				race.say(k, {"zug": "Vom Zug erwischt!", "tram": "Straßenbahn!", "bus": "Bus!"}[o.kind], 1.4)
			"kran":
				race.bump_hit(k, 10.0, 0.6, o.n * signf(ly) * 9.0)
			"felsbrocken":
				race.bump_hit(k, 22.0, 1.3, o.n * 12.0)
				race.say(k, "Felsbrocken!", 1.4)
				k.sp *= 0.5
			"schranke":
				race.bump_hit(k, 5.0, 0.0)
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
				if _ramp_before(o, k, ds):
					tsp = maxf(tsp, 27.0)   # über die Rampe drüberspringen statt warten
					continue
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
	k.trap_go = false
	for tr in traps:
		var ds := fposmod(tr.s - k.s, T.L)
		if ds > 110.0 or k.path != T:
			continue
		if tr.state != "ready":
			# liegt quer (oder fällt gerade): auf die freie Seite, etwas langsamer
			k.lane = -tr.side * 4.2
			k.lane_wide = true
			if ds < 40.0:
				tsp = minf(tsp, 24.0)
			continue
		if ds < 70.0 and ds > 4.0 and k.trap_for != tr.s:
			# Falle auslösen, wenn jemand dicht dahinter ist (gute Fahrer öfter)
			k.trap_for = tr.s
			var behind := false
			for q in race.karts:
				var db := fposmod(k.s - q.s, T.L)
				if q != k and db > 3.0 and db < 45.0:
					behind = true
			k.trap_aim = behind and race.rng.randf() < 0.25 + 1.5 * (k.skill - 0.9)
		if k.trap_aim and k.trap_for == tr.s and ds < 70.0 and ds > 0.5:
			k.trap_go = true
			k.lane = tr.side * (POST_LAT - 0.4)
			tsp = minf(tsp, 28.0)
	return tsp


## Liegt kurz vor dem Hindernis eine Schanze, die das Kart noch erreicht? (Sprung über den Zug)
func _ramp_before(o: Obst, k, ds: float) -> bool:
	for j in T.jumps:
		var lip_to_o := fposmod(o.s - float(j["s1"]), T.L)
		var to_ramp := fposmod(float(j["s0"]) - k.s, T.L)
		var on_it := fposmod(k.s - float(j["s0"]), T.L) < float(j["s1"]) - float(j["s0"]) + lip_to_o
		if lip_to_o < 25.0 and (to_ramp < ds or on_it):
			return true
	return false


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
	if Stil.skript != null:
		Stil.skript.call("hindernis", o.kind, root)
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


func _make_trap_node(tr: Trap, org: Vector2) -> void:
	var root := Node3D.new()
	root.position = Vector3(org.x, tr.h, org.y)
	# Modell-Achsen: +X entlang der Fahrtrichtung, +Z zur Fahrbahn hin (rechts gespiegelt)
	var z3 := Vector3(-tr.n.x, 0, -tr.n.y) * tr.side
	var x3 := Vector3(tr.f.x, 0, tr.f.y)
	root.basis = Basis(x3, Vector3.UP, z3)
	var path := MODEL_DIR + "trap_" + tr.kind + ".tscn"
	if ResourceLoader.exists(path):
		var sc: PackedScene = load(path)
		if sc != null:
			tr.model = sc.instantiate()
			root.add_child(tr.model)
	if tr.model == null:
		# Platzhalter: Pfosten + Gerüstwand, die um die Randkante auf die Fahrbahn kippt
		root.add_child(_box(0.5, 3.0, 0.5, Color("ff8a1f"), Vector3(-tr.block_len * 0.5 - 0.8, 1.5, 0.6)))
		tr.pivot = Node3D.new()
		var col: Color = {"geruest": Color("b8b8c0"), "kran_arm": Color("e5b62f"), "container_stapel": Color("2f7de5"), "baum": Color("4f7a3a")}.get(tr.kind, Color.GRAY)
		var w: float = tr.block_w
		match tr.kind:
			"geruest":
				for q in 4:
					tr.pivot.add_child(_box(0.18, w, 0.18, col, Vector3(-tr.block_len * 0.4 + q * tr.block_len * 0.8 / 3.0, w * 0.5, 0)))
				for q in 4:
					tr.pivot.add_child(_box(tr.block_len, 0.16, 0.9, Color("a0703a"), Vector3(0, 1.5 + q * (w - 2.0) / 3.0, 0)))
			"baum":
				tr.pivot.add_child(_box(0.9, w * 0.7, 0.9, Color("6b4a2b"), Vector3(0, w * 0.35, 0)))
				tr.pivot.add_child(_box(4.0, w * 0.45, 4.0, col, Vector3(0, w * 0.75, 0)))
			_:
				tr.pivot.add_child(_box(tr.block_len, w, 1.2, col, Vector3(0, w * 0.5, 0)))
		root.add_child(tr.pivot)
	root.add_to_group("trap_" + tr.kind)
	race.add_child(root)
	if Stil.skript != null:
		Stil.skript.call("hindernis", tr.kind, root)
	tr.node = root


func update_nodes(t: float) -> void:
	for tr in traps:
		if tr.pivot != null:
			var ang := 0.0
			if tr.state == "falling":
				var u := tr.t / FALL_T
				ang = u * u * PI * 0.5
			elif tr.state == "down":
				ang = PI * 0.5 if tr.t < RESET_T - 1.0 else lerpf(PI * 0.5, 0.0, tr.t - (RESET_T - 1.0))
			tr.pivot.rotation.x = ang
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
	for tr in traps:
		out += "Falle-%s:%dx/%d " % [tr.kind, tr.triggers, tr.hits]
	return out
