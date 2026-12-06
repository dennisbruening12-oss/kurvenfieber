extends Node3D
## Rennen: Simulation (fester 120-Hz-Takt, deterministisch, getrennt von der Darstellung)
## plus 3D-Aufbau der Strecke. Eingaben kommen als Dictionary {st, th, br, use}:
## heute von Tastatur/Controller oder KI, später auch übers Netzwerk.

const R := 1.4            # Kart-Radius (Kollision)
const MAXSP := 36.0       # m/s (~130 km/h)
const ACC := 31.5
const BRK := 57.0
const PITLIM := 12.75     # Tempolimit Boxengasse (~46 km/h)
const OFFSP := 14.25      # Tempo im Kiesbett
const STRAND_TIME := 5.0  # Strafe bei leerem Tank
const MISSED_STOP_PENALTY := 15.0
const COLORS := [Color("f5c518"), Color("e5482f"), Color("2f7de5"), Color("2fbf71"), Color("b04be0"), Color("ff8a1f"), Color("19c3c9"), Color("f25fa8")]
const NAMES := ["Du", "Funke", "Kolben", "Rost", "Turbine", "Nebel", "Schotter", "Flitz"]
const ITEM_NAMES := {"rakete": "Funkenrakete", "oel": "Ölfleck", "turbo": "Turbo", "schild": "Schild", "mine": "Haftmine", "schock": "Schockwelle", "turbo3": "Dreifach-Turbo"}
const DRIFT_T1 := 0.8     # Driftzeit für kleinen Mini-Turbo
const DRIFT_T2 := 1.8     # Driftzeit für großen Mini-Turbo
const SLIP_TIME := 1.0    # so lange im Windschatten bis zum Mini-Boost
const FLY_SP := 46.0      # Fluggeschwindigkeit aus der Kanone (m/s)
const LAND_SP := 30.0     # Tempo nach der Landung


class Kart:
	var i := 0
	var ai := false
	var nick := ""
	var col := Color.WHITE
	var pos := Vector2.ZERO
	var py := 0.0
	var a := 0.0
	var vel := Vector2.ZERO
	var sp := 0.0
	var fuel := 100.0
	var dmg := 0.0
	var lap := 0
	var s := 0.0
	var ti := 0
	var cp := true
	var item := ""
	var item_t := 0.0
	var shield := 0.0
	var boost := 0.0
	var spin := 0.0
	var spin_dir := 1.0
	var off := false
	var in_pit := false
	var hold := false
	var pit_t := 0.0
	var serviced := false
	var stops := 0
	var strands := 0
	var item_n := 0
	var falls := 0
	var veh := 0
	var vs: Dictionary = {}   # Fahrzeugwerte (Vehicles.stats)
	var drift := false
	var drift_dir := 1.0
	var drift_t := 0.0
	var slip_t := 0.0
	var fall := 0.0
	var fly := -1.0       # Kanonenflug: Fortschritt 0..1, sonst -1
	var fly_c := 0
	var fly_off := 0.0
	var fly_h0 := 0.0
	var flights := 0
	var wet := false      # fährt unter Wasser
	var y := 0.0
	var pad_cd := 0.0
	var sb_press := false
	var sb_tap := false
	var sb_hold := false
	var skip_time := false
	var strand := 0.0
	var ghost := 0.0
	var done := false
	var place := 0
	var ftime := 0.0
	var penalty := 0.0
	var lap_start := 0.0
	var best := -1.0
	var last := -1.0
	var lane := 0.0
	var skill := 0.93
	var mode := "race"
	var wp := 0
	var stuck := 0.0
	var rev := 0.0
	var msg := ""
	var msg_t := 0.0
	var prev_use := false
	var node: Node3D
	var shield_n: Node3D
	var flame_n: Node3D
	var smoke_n: CPUParticles3D
	var spark_n: CPUParticles3D
	var spark_mat: StandardMaterial3D
	var body_n: Node3D


class Shot:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var t := 1.6
	var ti := 0
	var o: Kart
	var node: Node3D


class Oil:
	var kind := "oel"
	var pos := Vector2.ZERO
	var y := 0.0
	var t := 25.0
	var arm := 0.0
	var node: Node3D


class IBox:
	var pos := Vector2.ZERO
	var y := 0.0
	var cd := 0.0
	var node: Node3D


var T: Track
var karts: Array[Kart] = []
var shots: Array[Shot] = []
var oils: Array[Oil] = []
var boxes: Array[IBox] = []
var state := "count"   # count, race, done
var count := 3.0
var t := 0.0
var fin := 0
var res_t := 0.0
var fr := 1.0
var laps := 12
var track_id := 0
var awarded := false
var record := false
var me: Kart
var autopilot := false
var box_s := 0.0
var cam: Camera3D
var cam_yaw := 0.0
var cam_pos := Vector3.ZERO
var hud: Hud
var sfx: Visuals
var pit_block: Node3D
var rng := RandomNumberGenerator.new()
var shot_frames := 0
var laps_per_tank := 2.0


func _ready() -> void:
	if Game.is_cup() and Game.cup_points.size() != Game.race_bots() + 1:
		Game.start_cup()
	track_id = Game.current_track()
	T = Track.new(track_id)
	laps = Game.laps_for(track_id)
	autopilot = Game.autopilot
	box_s = T.SS[T.nearest(T.box_spot)[0]]
	build_world()
	for i in Game.race_bots() + 1:
		karts.append(make_kart(i))
	me = karts[0]
	# Tank reicht für ca. 42 % des Rennens; bei wenigen Runden (lange Strecken) etwas mehr,
	# damit ein Stopp zur Halbzeit reicht statt in jeder Runde
	laps_per_tank = maxf(1.2, laps * 0.42 if laps >= 7 else laps * 0.5 + 0.25)
	fr = 100.0 / (laps_per_tank * T.L / (MAXSP * 0.82))
	if "--fueltest" in OS.get_cmdline_user_args():
		fr *= 2.2  # nur Test: Tank leert sich schnell, prüft Liegenbleiben + Respawn
	cam = Camera3D.new()
	cam.far = 800.0
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	cam_yaw = me.a
	cam_pos = Vector3(me.pos.x, 0, me.pos.y) - Vector3(cos(me.a), 0, sin(me.a)) * 7.4 + Vector3.UP * 3.0
	sfx = Visuals.new(self)
	add_child(sfx)
	hud = Hud.new()
	hud.race = self
	add_child(hud)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if Game.autotest > 0.0:
		_autotest.call_deferred()
	elif Game.shot > 0.0:
		_warp()


## Nur Tests: Simulation schnell bis zum Foto-Zeitpunkt vorspulen
func _warp() -> void:
	var n := 0
	while n < 120 * 900 and not (t >= Game.shot and _shot_cond()):
		step(1.0 / 120.0)
		n += 1
	cam_yaw = me.a
	cam_pos = Vector3(me.pos.x, me.y, me.pos.y) - Vector3(cos(me.a), 0, sin(me.a)) * 7.4 + Vector3.UP * 3.0
	set_physics_process(false)   # Bild einfrieren, Foto im nächsten Frame


func _shot_cond() -> bool:
	if Game.shot_when == "fly":
		return me.fly > 0.45
	if Game.shot_when == "wet":
		return me.wet and T.H[me.ti] + 4.0 < T.WATER_Y[me.ti]
	return true


func _autotest() -> void:
	set_physics_process(false)
	var steps := int(Game.autotest * 120.0)
	var n := 0
	while n < steps and state != "done":
		step(1.0 / 120.0)
		n += 1
	print("AUTOTEST Strecke=%s t=%.1f s, Status=%s, Laenge=%.0f m, Runden=%d" % [T.title, t, state, T.L, laps])
	for k in rank_order():
		print("%-9s Runde %2d fertig=%s Zeit=%s beste=%s Stopps=%d Liegenbl=%d Stuerze=%d Sprit=%3.0f Schaden=%3.0f Strafe=%.0f Kanone=%d" % [k.nick, k.lap, k.done, fmt(k.ftime), fmt(k.best), k.stops, k.strands, k.falls, k.fuel, k.dmg, k.penalty, k.flights])
	if Game.is_cup():
		print("CUP Rennen %d Punkte=%s Wertung=%s" % [Game.cup_idx + 1, str(Game.cup_points), str(Game.standings())])
	get_tree().quit()


func _physics_process(delta: float) -> void:
	if state == "count" or state == "race":
		step(delta)


# =====================================================================
#  Simulation
# =====================================================================
func step(dt: float) -> void:
	if state == "count":
		_start_boost_watch(me)
		count -= dt
		if count <= 0.0:
			state = "race"
			t = 0.0
			for k in karts:
				if (k.ai and rng.randf() < 0.4) or (not k.ai and k.sb_tap and k.sb_hold):
					k.boost = 1.6
					say(k, "Startboost!", 1.4)
	var go := state == "race"
	if go:
		t += dt
	for k in karts:
		var inp := {"st": 0.0, "th": 0.0, "br": 0.0, "use": false, "dr": false}
		if go and k.strand <= 0.0 and not air(k):
			if k.ai or k.done:
				inp = ai_in(k, dt)
			else:
				inp = player_in()
		if k == me and not k.ai and not k.done:
			if inp["use"] and not k.prev_use:
				use_item(k)
			k.prev_use = inp["use"]
		elif inp["use"]:
			use_item(k)
		physics(k, inp, dt)
	collide()
	for k in karts:
		track_upd(k, dt)
		if k.msg_t > 0.0:
			k.msg_t -= dt
		if k.ghost > 0.0:
			k.ghost -= dt
		_slipstream(k, dt)
		if k.pad_cd > 0.0:
			k.pad_cd -= dt
		elif not air(k):
			for pd in T.pads:
				if k.pos.distance_to(pd) < 2.2:
					k.boost = maxf(k.boost, 1.0)
					k.pad_cd = 0.6
					say(k, "Boost-Panel!", 0.8)
		if k.item == "" and not k.done and k.strand <= 0.0 and not air(k) and not Game.is_time_trial():
			for b in boxes:
				if b.cd <= 0.0 and k.pos.distance_to(b.pos) < 2.4:
					b.cd = 3.0
					k.item = roll_item(k)
					k.item_n = 3 if k.item == "turbo3" else 1
					k.item_t = 0.0
					burst(b.pos, T.height_at(b.pos, T.nearest(b.pos, k.ti)[0]) + 1.0, Color("7ff0e6"), 14)
					break
	for b in boxes:
		if b.cd > 0.0:
			b.cd -= dt
	_update_shots(dt)
	for o in oils:
		o.t -= dt
		o.arm -= dt
		for k in karts:
			if o.t <= 0.0 or k.ghost > 0.0 or air(k) or o.arm > 0.0:
				continue
			if o.kind == "oel" and k.spin <= 0.0 and k.pos.distance_to(o.pos) < 2.0:
				hit(k, 4.0, 0.7)
				o.t = 0.0
			elif o.kind == "mine" and k.pos.distance_to(o.pos) < 2.6:
				var away := (k.pos - o.pos).normalized() if k.pos.distance_to(o.pos) > 0.1 else Vector2.RIGHT
				hit(k, 12.0, 0.8, away * 11.0)
				burst(o.pos, o.y + 0.5, Color("ff4a2f"), 24)
				o.t = 0.0
	for idx in range(oils.size() - 1, -1, -1):
		if oils[idx].t <= 0.0:
			oils[idx].node.queue_free()
			oils.remove_at(idx)
	if res_t > 0.0:
		res_t -= dt
		if res_t <= 0.0:
			state = "done"
			if Game.is_cup() and not awarded:
				awarded = true
				var order := []
				for k in rank_order():
					order.append(k.i)
				Game.award(order)
			hud.show_results()


func player_in() -> Dictionary:
	var st := Input.get_axis("steer_left", "steer_right")
	st = signf(st) * pow(absf(st), 1.4)
	return {"st": st, "th": Input.get_action_strength("gas"), "br": Input.get_action_strength("brake"), "use": Input.is_action_pressed("item"), "dr": Input.is_action_pressed("drift")}


## Startboost: bei "2" kurz Gas tippen und loslassen, ab "1" Gas halten bis "0".
func _start_boost_watch(k: Kart) -> void:
	if k.ai:
		return
	var gas := Input.get_action_strength("gas") > 0.5
	var phase := ceili(count)
	if phase >= 3:
		k.sb_press = false
		k.sb_tap = false
		k.sb_hold = false
	elif phase == 2:
		if gas:
			k.sb_press = true
		elif k.sb_press:
			k.sb_tap = true
		k.sb_hold = false
	else:
		if gas and k.sb_tap:
			k.sb_hold = true
		elif not gas:
			k.sb_hold = false


## Windschatten: 1 s dicht hinter einem Gegner = Mini-Boost
func _slipstream(k: Kart, dt: float) -> void:
	if state != "race" or k.done or k.sp < 15.0 or air(k):
		k.slip_t = 0.0
		return
	var inside := false
	for q in karts:
		if q == k or air(q):
			continue
		var rel := q.pos - k.pos
		var d := rel.length()
		if d > 2.5 and d < 12.0 and absf(ad(rel.angle(), k.a)) < 0.25 and absf(ad(q.a, k.a)) < 0.6:
			inside = true
			break
	if inside:
		k.slip_t += dt
		if k.slip_t >= SLIP_TIME:
			k.slip_t = 0.0
			k.boost = maxf(k.boost, 0.8)
			say(k, "Windschatten-Boost!", 1.0)
	else:
		k.slip_t = maxf(0.0, k.slip_t - dt * 2.0)


## In der Luft (Absturz oder Kanonenflug): keine Kollisionen, Gadgets, Panels
func air(k: Kart) -> bool:
	return k.fall > 0.0 or k.fly >= 0.0


## Punkt auf der Mittellinie bei Streckenposition s (interpoliert)
func center_at(s: float) -> Vector2:
	s = fposmod(s, T.L)
	var i := T.idx_at(s)
	var j := (i + 1) % T.N
	var seg := T.P[i].distance_to(T.P[j])
	return T.P[i].lerp(T.P[j], clampf((s - T.SS[i]) / maxf(0.001, seg), 0.0, 1.0))


func start_flight(k: Kart, c: int) -> void:
	var cn: Array = T.cannons[c]
	k.fly = 0.0
	k.fly_c = c
	k.flights += 1
	var i0: int = cn[0]
	k.fly_off = (k.pos - T.P[i0]).dot(Vector2(-sin(T.TA[i0]), cos(T.TA[i0])))
	k.fly_h0 = T.H[i0]
	k.drift = false
	k.spin = 0.0
	say(k, "Kanone! Festhalten!", 1.6)
	if sfx:
		sfx.impact(k, 6.0)
	burst(k.pos, T.H[i0] + 1.0, Color("ffb347"), 26)
	if k == me:
		Game.rumble(0.6, 1.0, 0.35)


func _fly(k: Kart, dt: float) -> void:
	var cn: Array = T.cannons[k.fly_c]
	var s0: float = cn[2]
	var s1: float = cn[3]
	var dist := fposmod(s1 - s0, T.L)
	k.fly = minf(1.0, k.fly + dt * FLY_SP / maxf(1.0, dist))
	var u := k.fly
	var s := s0 + dist * u
	var c := center_at(s)
	var ahead := center_at(s + 1.0)
	var ta := (ahead - c).angle()
	var np := c + Vector2(-sin(ta), cos(ta)) * k.fly_off * (1.0 - u)
	k.vel = (np - k.pos) / dt
	k.py = k.pos.y
	k.pos = np
	k.a = ta
	k.sp = FLY_SP
	if k.fly >= 1.0:
		k.fly = -1.0
		k.sp = LAND_SP
		k.vel = Vector2(cos(ta), sin(ta)) * LAND_SP
		k.boost = maxf(k.boost, 0.6)
		k.ghost = maxf(k.ghost, 0.4)
		say(k, "Gelandet!", 1.0)
		if k == me:
			Game.rumble(0.7, 0.5, 0.25)


func fly_height_next(k: Kart) -> float:
	var f := k.fly
	k.fly = minf(1.0, f + 0.02)
	var h := fly_height(k)
	k.fly = f
	return h


## Flughöhe über Grund für die Darstellung (Parabel zwischen Abschuss und Landung)
func fly_height(k: Kart) -> float:
	var cn: Array = T.cannons[k.fly_c]
	var u := k.fly
	var h1: float = T.H[cn[1]]
	return lerpf(k.fly_h0, h1, u) + 4.0 * float(cn[4]) * u * (1.0 - u)


func physics(k: Kart, inp: Dictionary, dt: float) -> void:
	if k.fly >= 0.0:
		_fly(k, dt)
		return
	if k.fall > 0.0:
		# Absturz: rutscht weiter nach außen und fällt, dann Neustart an gleicher Stelle
		k.fall -= dt
		k.pos += k.vel * dt
		k.vel *= exp(-0.8 * dt)
		if k.fall <= 0.0:
			respawn_on_track(k)
		return
	if k.strand > 0.0:
		k.strand -= dt
		k.sp = 0.0
		k.vel = Vector2.ZERO
		if k.strand <= 0.0:
			respawn_in_box(k)
		return
	if k.hold:
		k.sp = 0.0
		k.vel = Vector2.ZERO
		return
	var th: float = inp["th"]
	var br: float = inp["br"]
	var st: float = inp["st"]
	var dr: bool = inp.get("dr", false)
	if k.fuel <= 0.0:
		th = 0.0  # Motor aus: ausrollen
	var mx: float = MAXSP * k.vs["top"] * (1.0 - 0.4 * k.dmg / 100.0)
	if k.off:
		mx = minf(mx, OFFSP)
	if k.boost > 0.0:
		mx *= 1.35
		k.boost -= dt
	if k.in_pit:
		mx = minf(mx, PITLIM)
	# Unter Wasser: weniger Endtempo, träger, weniger Grip
	k.wet = T.WATER[k.ti] and T.H[k.ti] < T.WATER_Y[k.ti] - 0.6
	if k.wet:
		mx *= 0.8
	# Drift: L1 halten + lenken bei Tempo. Loslassen gibt Mini-Turbo je nach Driftdauer.
	if not k.drift and dr and absf(st) > 0.3 and k.sp > 12.0 and not k.off and k.spin <= 0.0:
		k.drift = true
		k.drift_dir = signf(st)
		k.drift_t = 0.0
	if k.drift and (not dr or k.sp < 8.0 or k.off or k.spin > 0.0):
		if k.drift_t >= DRIFT_T2 and not k.off:
			k.boost = maxf(k.boost, 1.1)
			say(k, "Super-Mini-Turbo!", 0.8)
		elif k.drift_t >= DRIFT_T1 and not k.off:
			k.boost = maxf(k.boost, 0.55)
			say(k, "Mini-Turbo!", 0.6)
		k.drift = false
		k.drift_t = 0.0
	if k.drift:
		k.drift_t += dt
		mx *= 0.97
		st = k.drift_dir * (0.55 + 0.45 * st * k.drift_dir)
	var acc: float = ACC * k.vs["acc"] * (2.0 if k.boost > 0.0 else 1.0) * (0.85 if k.wet else 1.0)
	if k.spin > 0.0:
		k.spin -= dt
		k.a += 9.0 * dt * k.spin_dir
		k.sp *= exp(-2.4 * dt)
	else:
		if th > 0.0 and k.sp < mx:
			k.sp = minf(mx, k.sp + acc * th * dt * (1.0 - 0.55 * maxf(0.0, k.sp) / mx))
		if k.sp > mx:
			k.sp = maxf(mx, k.sp - 39.0 * dt)
		if br > 0.0:
			if k.sp > 0.0:
				k.sp = maxf(0.0, k.sp - BRK * br * dt)
			else:
				k.sp = maxf(-9.75, k.sp - 19.5 * br * dt)
		if th == 0.0 and br == 0.0:
			k.sp -= signf(k.sp) * minf(absf(k.sp), (5.25 + absf(k.sp) * 0.4) * dt)
		var f := clampf(absf(k.sp) / 9.0, 0.0, 1.0)
		var tr := 2.9 * (1.0 - 0.3 * minf(1.0, absf(k.sp) / MAXSP))
		tr *= k.vs["handling"]
		if k.drift:
			tr *= 1.25
		k.a += st * tr * f * (-1.0 if k.sp < 0.0 else 1.0) * dt
		# Steigung: bergauf bremst, bergab beschleunigt
		var sl := T.slope(k.ti) * cos(ad(k.a, T.TA[k.ti]))
		k.sp -= 9.81 * sl * 0.8 * dt
	var dir := Vector2(cos(k.a), sin(k.a))
	var g := minf(1.0, (1.5 if k.spin > 0.0 else (5.0 if k.off else (3.2 if k.drift else 9.0))) * (0.7 if k.wet else 1.0) * dt)
	k.vel += (dir * k.sp - k.vel) * g
	k.py = k.pos.y
	k.pos += k.vel * dt
	if state == "race" and not k.done:
		k.fuel = maxf(0.0, k.fuel - fr * k.vs["fuel"] * (0.25 + 0.75 * th) * dt)
		if k.fuel <= 0.0 and absf(k.sp) < 0.8:
			k.strand = STRAND_TIME
			say(k, "Tank leer! 5 Sekunden Strafe", 2.0)
			if k == me:
				Game.rumble(0.3, 0.6, 0.4)
	if k.shield > 0.0:
		k.shield -= dt


func respawn_in_box(k: Kart) -> void:
	# Zurück in die Box, langsam einblenden, Sprit voll. Zählt nicht als Pflichtstopp, kein Boost.
	k.strands += 1
	if k.s < box_s:
		k.lap -= 1   # Linie rückwärts überquert
		k.skip_time = true
	k.cp = true
	k.pos = T.box_spot
	k.py = k.pos.y
	k.a = 0.0
	k.vel = Vector2.ZERO
	k.sp = 0.0
	k.fuel = 100.0
	k.ti = T.nearest(k.pos)[0]
	k.s = box_s
	k.ghost = 2.0
	k.serviced = true
	k.in_pit = true
	k.mode = "pit"
	k.wp = 2
	say(k, "Neu in der Box: vollgetankt", 1.6)


func respawn_on_track(k: Kart) -> void:
	var i := k.ti
	var guard := 0
	while T.GAP[i] and guard < T.N:
		i = (i + 1) % T.N   # in der Schlucht: hinter der Landung neu starten
		guard += 1
	k.ti = i
	k.s = T.SS[i]
	k.pos = T.P[i]
	k.py = k.pos.y
	k.a = T.TA[i]
	k.vel = Vector2.ZERO
	k.sp = 0.0
	k.spin = 0.0
	k.drift = false
	k.ghost = 1.5
	say(k, "Zurück auf der Strecke", 1.2)


func wall_hit(k: Kart, vn: float) -> void:
	k.sp *= 0.72
	var d := maxf(0.0, vn - 10.5) * 0.4
	if d > 0.0:
		hit(k, d, 0.0)
		burst(k.pos, 0.6, Color("ffd27a"), 8)


func hit(k: Kart, d: float, spin: float, knock: Vector2 = Vector2.ZERO) -> void:
	if k.shield > 0.0:
		k.shield = 0.0
		say(k, "Schild hat gehalten!")
		return
	var w: float = k.vs.get("weight", 1.0)
	k.dmg = minf(100.0, k.dmg + d / w)
	if sfx:
		sfx.impact(k, d)
	k.vel += knock / w
	k.drift = false
	if spin > 0.0:
		k.spin = spin
		k.spin_dir = -1.0 if rng.randf() < 0.5 else 1.0
	if k == me:
		Game.rumble(0.5, 0.9, 0.25)
		say(k, "Treffer! Schaden +%d" % roundi(d))


func say(k: Kart, m: String, dur: float = 1.6) -> void:
	if k == me:
		k.msg = m
		k.msg_t = dur


func track_upd(k: Kart, dt: float) -> void:
	var nr := T.nearest(k.pos, k.ti)
	var i: int = nr[0]
	var d: float = nr[1]
	k.ti = i
	var p := T.P[i]
	var pit_r := T.in_pit_rect(k.pos)
	k.off = d > Track.HW and not pit_r
	if k.fly >= 0.0:
		_laps(k, i, p)
		return
	if ((T.OPEN[i] and d > Track.FALL) or T.GAP[i]) and k.fall <= 0.0 and (k.ghost <= 0.0 or T.GAP[i]):
		k.fall = 1.3
		k.falls += 1
		k.drift = false
		if not T.GAP[i]:
			k.vel = (k.pos - p).normalized() * maxf(4.0, k.vel.length() * 0.5)
		say(k, "Runtergefallen!", 1.3)
		if k == me:
			Game.rumble(0.4, 0.8, 0.3)
		return
	if k.fall > 0.0:
		return
	if d > Track.WALL and not pit_r and not T.OPEN[i]:
		var n := (k.pos - p) / d
		k.pos = p + n * Track.WALL
		var vn := k.vel.dot(n)
		if vn > 0.0:
			k.vel -= n * vn * 1.3
			wall_hit(k, vn)
	# Trennwand Boxengasse (letzte Runde: Einfahrt zu)
	var closed := k.lap >= laps and not k.done
	var xa := Track.PX0 - 2.0 if closed else Track.PD0
	var wy := Track.PY0
	if k.pos.x > xa and k.pos.x < Track.PD1:
		if k.py <= wy and k.pos.y > wy - R:
			k.pos.y = wy - R
			if k.vel.y > 0.0:
				wall_hit(k, k.vel.y)
				k.vel.y *= -0.3
		elif k.py > wy and k.pos.y < wy + R:
			k.pos.y = wy + R
			if k.vel.y < 0.0:
				wall_hit(k, -k.vel.y)
				k.vel.y *= -0.3
	if pit_r and k.pos.y > Track.PY1 - R and k.pos.x > Track.PX0 and k.pos.x < Track.PX1:
		k.pos.y = Track.PY1 - R
		if k.vel.y > 0.0:
			wall_hit(k, k.vel.y)
			k.vel.y *= -0.3
	# Boxenstopp
	var was := k.in_pit
	k.in_pit = pit_r and k.pos.y > Track.PY0
	if k.in_pit:
		var in_box := k.pos.x > Track.PB0 and k.pos.x < Track.PB1
		if in_box and k.lap >= laps and not k.done:
			say(k, "Letzte Runde: Box geschlossen", 0.5)
		elif in_box and not k.serviced and state == "race" and k.lap >= 1 and not k.done and (k.hold or absf(k.sp) < 2.6):
			if not k.hold:
				k.hold = true
				k.pit_t = 0.0
			k.pit_t += dt
			k.fuel = minf(100.0, k.fuel + 55.0 * dt)
			k.dmg = maxf(0.0, k.dmg - 60.0 * dt)
			say(k, "Service läuft …", 0.3)
			if k.pit_t > 0.5 and k.fuel >= 100.0 and k.dmg <= 0.0:
				k.hold = false
				k.serviced = true
				k.stops += 1
				k.pit_t = -1.0
				say(k, "Fertig! Raus mit Boost")
		elif in_box and not k.serviced and k.lap >= 1 and not k.done:
			say(k, "Anhalten zum Tanken", 0.3)
	if was and not k.in_pit:
		k.hold = false
		if k.serviced:
			if k.pit_t < 0.0:
				k.boost = 1.5
				say(k, "Boost!", 1.0)
			k.serviced = false
			k.pit_t = 0.0
	var ps := _laps(k, i, p)
	# Kanone: beim Überfahren der Abschusslinie geht's in die Luft
	if state == "race" and k.fall <= 0.0 and d < Track.WALL:
		for c in T.cannons.size():
			var s0: float = T.cannons[c][2]
			if ps < s0 and k.s >= s0 and k.s - ps < 20.0:
				start_flight(k, c)
				break


## Streckenposition und Rundenzählung. Gibt die vorige Position zurück.
func _laps(k: Kart, i: int, p: Vector2) -> float:
	var ta := T.TA[i]
	var along := (k.pos - p).dot(Vector2(cos(ta), sin(ta)))
	var s := fposmod(T.SS[i] + along, T.L)
	var ps := k.s
	k.s = s
	if ps > T.L * 0.75 and s < T.L * 0.25:
		if k.cp:
			k.lap += 1
			k.cp = false
			lap_done(k)
	elif ps < T.L * 0.25 and s > T.L * 0.75:
		k.lap -= 1
		k.cp = true
	if s > T.L * 0.4 and s < T.L * 0.6:
		k.cp = true
	return ps


func lap_done(k: Kart) -> void:
	if k.lap >= 2 and not k.skip_time:
		k.last = t - k.lap_start
		if k.best < 0.0 or k.last < k.best:
			k.best = k.last
	k.skip_time = false
	k.lap_start = t
	if k.lap > laps and not k.done:
		k.done = true
		fin += 1
		k.place = fin
		k.penalty = MISSED_STOP_PENALTY if k.stops == 0 and laps >= 2 else 0.0
		k.ftime = t + k.penalty
		k.item = ""
		if k == me:
			res_t = 2.5
			if Game.is_time_trial():
				var prev: float = Game.best_times.get(track_id, -1.0)
				record = prev < 0.0 or k.ftime < prev
				if record:
					Game.best_times[track_id] = k.ftime
					Game.save_settings()
			say(k, "Ziel!" + (" +15 s: Pflichtstopp fehlt" if k.penalty > 0.0 else ""), 3.0)
	elif k.lap == laps:
		say(k, "Letzte Runde! Box geschlossen", 2.2)
	elif k.lap > 1:
		say(k, "Runde %d  ·  %s" % [k.lap, fmt(k.last)], 1.4)


func collide() -> void:
	for ai in karts.size():
		for bi in range(ai + 1, karts.size()):
			var A := karts[ai]
			var B := karts[bi]
			if A.ghost > 0.0 or B.ghost > 0.0 or A.strand > 0.0 or B.strand > 0.0 or air(A) or air(B):
				continue
			var dv := B.pos - A.pos
			var d := dv.length()
			if d < 2.0 * R and d > 0.0:
				var n := dv / d
				var ov := (2.0 * R - d) / 2.0
				if not A.hold:
					A.pos -= n * ov
				if not B.hold:
					B.pos += n * ov
				var rv := (B.vel - A.vel).dot(n)
				if rv < 0.0:
					var im := -1.3 * rv / 2.0
					var wa: float = A.vs.get("weight", 1.0)
					var wb: float = B.vs.get("weight", 1.0)
					A.vel -= n * im * 2.0 * wb / (wa + wb)
					B.vel += n * im * 2.0 * wa / (wa + wb)
					A.sp = A.vel.dot(Vector2(cos(A.a), sin(A.a)))
					B.sp = B.vel.dot(Vector2(cos(B.a), sin(B.a)))
					var dm := maxf(0.0, -rv - 5.25) * 0.67
					if dm > 0.0:
						hit(A, dm, 0.0)
						hit(B, dm, 0.0)
						burst(A.pos + n * R, 0.7, Color("ffd27a"), 10)


# ---------- Gadgets ----------
func rank_order() -> Array[Kart]:
	var arr: Array[Kart] = karts.duplicate()
	arr.sort_custom(func(a: Kart, b: Kart) -> bool:
		if a.done and b.done:
			return a.ftime < b.ftime
		if a.done != b.done:
			return a.done
		return a.lap * T.L + a.s > b.lap * T.L + b.s)
	return arr


func roll_item(k: Kart) -> String:
	var ord := rank_order()
	var n := ord.size()
	var f := float(ord.find(k)) / float(n - 1) if n > 1 else 0.5
	var w := {"rakete": 1.0 + 3.0 * f, "oel": 4.0 - 3.0 * f, "turbo": 1.0 + 2.0 * f, "schild": 3.0 - 2.0 * f,
		"mine": 3.0 - 2.0 * f, "schock": 0.5 + 2.5 * f, "turbo3": 0.2 + 2.5 * f}
	var sum := 0.0
	for key in w:
		sum += w[key]
	var r := rng.randf() * sum
	for key in w:
		r -= w[key]
		if r <= 0.0:
			return key
	return "turbo"


func use_item(k: Kart) -> void:
	if k.item == "":
		return
	var dir := Vector2(cos(k.a), sin(k.a))
	match k.item:
		"rakete":
			var sh := Shot.new()
			sh.pos = k.pos + dir * 2.4
			sh.vel = dir * 67.5 + k.vel * 0.3
			sh.o = k
			sh.ti = k.ti
			sh.node = make_shot_node()
			add_child(sh.node)
			shots.append(sh)
		"oel", "mine":
			var o := Oil.new()
			o.kind = k.item
			o.pos = k.pos - dir * 2.8
			o.y = T.height_at(o.pos, k.ti)
			if o.kind == "oel":
				o.node = mesh_inst(_cyl(1.8, 1.8, 0.03), mat(Color("0d0d12"), 0.1, 0.4), Vector3(o.pos.x, o.y + 0.06, o.pos.y))
			else:
				o.arm = 0.6
				o.t = 30.0
				o.node = Node3D.new()
				o.node.position = Vector3(o.pos.x, o.y + 0.25, o.pos.y)
				o.node.add_child(mesh_inst(_sphere(0.45), mat(Color("2a2a30"), 0.4, 0.6)))
				o.node.add_child(mesh_inst(_sphere(0.15), mat(Color("ff3a2f"), 0.4, 0.0, 4.0), Vector3(0, 0.42, 0)))
			add_child(o.node)
			oils.append(o)
		"turbo", "turbo3":
			k.boost = maxf(k.boost, 1.3 if k.item == "turbo" else 1.0)
			say(k, "Turbo!", 1.0)
		"schild":
			k.shield = 6.0
			say(k, "Schild aktiv", 1.0)
		"schock":
			for q in karts:
				var d := q.pos.distance_to(k.pos)
				if q != k and d < 14.0 and q.fall <= 0.0 and q.ghost <= 0.0:
					var away := (q.pos - k.pos) / maxf(0.1, d)
					hit(q, 8.0, 0.5, away * (16.0 - d * 0.6))
			burst(k.pos, k.y + 0.8, Color("8fd3ff"), 40)
			say(k, "Schockwelle!", 1.0)
	k.item_n -= 1
	if k.item_n <= 0:
		k.item = ""
	k.item_t = 0.0


func _update_shots(dt: float) -> void:
	for sh in shots:
		sh.t -= dt
		var va := sh.vel.angle()
		var tg: Kart = null
		var td := 32.0
		for k in karts:
			if k != sh.o and k.ghost <= 0.0:
				var d := k.pos.distance_to(sh.pos)
				if d < td and absf(ad((k.pos - sh.pos).angle(), va)) < 0.6:
					td = d
					tg = k
		if tg != null:
			var na := va + clampf(ad((tg.pos - sh.pos).angle(), va), -2.2 * dt, 2.2 * dt)
			sh.vel = Vector2.from_angle(na) * sh.vel.length()
		sh.pos += sh.vel * dt
		var nr := T.nearest(sh.pos, sh.ti)
		sh.ti = nr[0]
		if nr[1] > (Track.WALL if not T.OPEN[sh.ti] else Track.FALL + 2.0) + 0.5:
			sh.t = 0.0
			burst(sh.pos, 0.8, Color("ff7a2f"), 12)
		for k in karts:
			if k != sh.o and sh.t > 0.0 and k.ghost <= 0.0 and not air(k) and k.pos.distance_to(sh.pos) < 2.0:
				hit(k, 18.0, 0.9, sh.vel.normalized() * 7.0)
				sh.t = 0.0
				burst(sh.pos, 0.8, Color("ff7a2f"), 20)
	for idx in range(shots.size() - 1, -1, -1):
		if shots[idx].t <= 0.0:
			shots[idx].node.queue_free()
			shots.remove_at(idx)


# ---------- KI ----------
func ad(a: float, b: float) -> float:
	return wrapf(a - b, -PI, PI)


func ai_in(k: Kart, dt: float) -> Dictionary:
	var o := {"st": 0.0, "th": 0.0, "br": 0.0, "use": false}
	var needs_stop := k.stops == 0 and laps >= 2 and k.lap >= laps - 1
	if k.mode == "race" and not k.done and k.lap >= 1 and k.lap < laps and (k.fuel < maxf(30.0, 108.0 / laps_per_tank) or k.dmg > 55.0 or needs_stop):
		var ds := T.L - k.s
		if ds > 58.0 and ds < 80.0:
			k.mode = "pit"
			k.wp = 0
	var tgt: Vector2
	var tsp := 0.0
	var curv := 0.0
	if k.mode == "pit":
		tgt = T.pit_wp[k.wp]
		var d := k.pos.distance_to(tgt)
		if k.wp == 1:
			tsp = minf(PITLIM, d * 1.125)
			if d < 2.8:
				tsp = 0.0
			if k.serviced:
				k.wp = 2
		else:
			tsp = PITLIM
			if d < 4.5:
				k.wp += 1
				if k.wp >= T.pit_wp.size():
					k.mode = "race"
					k.wp = 0
		if k.wp == 0 and k.lap >= laps:
			k.mode = "race"
	else:
		var look := 9.0 + absf(k.sp) * 0.373
		var j := T.idx_at(k.s + look)
		var a := T.TA[j]
		tgt = T.P[j] + Vector2(-sin(a), cos(a)) * k.lane
		curv = absf(ad(T.TA[T.idx_at(k.s + look + 23.0)], T.TA[k.ti]))
		tsp = MAXSP * k.skill * (1.0 - minf(0.55, curv * 0.5))
		if k.done:
			tsp *= 0.6
		if rng.randf() < dt * 0.3:
			k.lane = clampf(k.lane + rng.randf_range(-2.0, 2.0), -3.5, 3.5)
	var da := ad((tgt - k.pos).angle(), k.a)
	o["st"] = clampf(da * 2.6, -1.0, 1.0)
	if k.sp < tsp:
		o["th"] = 1.0
	elif k.sp > tsp + 2.25:
		o["br"] = 1.0
	# festgefahren? kurz zurücksetzen
	if state == "race" and not k.hold and k.sp < 1.9 and tsp > 3.0:
		k.stuck += dt
	else:
		k.stuck = 0.0
	if k.stuck > 1.5:
		k.rev = 0.9
		k.stuck = 0.0
	if k.rev > 0.0:
		k.rev -= dt
		o["th"] = 0.0
		o["br"] = 1.0
		o["st"] = -o["st"]
	if k.item != "" and not k.done:
		k.item_t += dt
		match k.item:
			"schild":
				o["use"] = k.item_t > 0.6
			"turbo", "turbo3":
				o["use"] = k.item_t > 1.0 and curv < 0.25 and k.mode == "race" and k.boost <= 0.0
			"schock":
				for q in karts:
					if q != k and q.pos.distance_to(k.pos) < 11.0:
						o["use"] = true
				if k.item_t > 10.0:
					o["use"] = true
			"rakete":
				for q in karts:
					if q != k and q.pos.distance_to(k.pos) < 45.0 and absf(ad((q.pos - k.pos).angle(), k.a)) < 0.22:
						o["use"] = true
				if k.item_t > 9.0:
					o["use"] = true
			"oel", "mine":
				for q in karts:
					if q != k and q.pos.distance_to(k.pos) < 23.0 and absf(ad((q.pos - k.pos).angle(), k.a)) > 2.4:
						o["use"] = true
				if k.item_t > 7.0:
					o["use"] = true
	return o


static func fmt(x: float) -> String:
	if x < 0.0:
		return "–"
	return "%d:%05.2f" % [int(x / 60.0), fmod(x, 60.0)]


# =====================================================================
#  Darstellung
# =====================================================================
func _process(delta: float) -> void:
	shot_frames += 1
	if Game.shot > 0.0 and t >= Game.shot and shot_frames > 20:
		Game.shot = 0.0
		get_viewport().get_texture().get_image().save_png(Game.shot_path)
		get_tree().quit()
	var tt := Time.get_ticks_msec() / 1000.0
	for k in karts:
		var pitch := 0.0
		if k.fly >= 0.0:
			k.y = fly_height(k)
			pitch = clampf((fly_height_next(k) - k.y) * 0.25, -0.5, 0.5)
		elif k.fall > 0.0:
			k.y = maxf(T.H[k.ti] - 14.0, k.y - (1.4 - k.fall) * 14.0 * delta)
		else:
			k.y = T.height_at(k.pos, k.ti)
			pitch = atan(T.slope(k.ti) * cos(ad(k.a, T.TA[k.ti])))
		k.node.position = Vector3(k.pos.x, k.y, k.pos.y)
		k.node.rotation = Vector3(0.0, -k.a, lerpf(k.node.rotation.z, pitch, 0.3))
		k.spark_n.emitting = k.drift and k.drift_t >= 0.25
		if k.drift:
			var sc := Color("8fd3ff") if k.drift_t < DRIFT_T1 else (Color("4aa8ff") if k.drift_t < DRIFT_T2 else Color("ff8a1f"))
			k.spark_mat.albedo_color = sc
			k.spark_mat.emission = sc
			k.spark_n.position.z = 0.9 * k.drift_dir
		k.body_n.rotation.x = lerpf(k.body_n.rotation.x, clampf(-k.vel.dot(Vector2(-sin(k.a), cos(k.a))) * 0.02, -0.12, 0.12), 0.2)
		k.shield_n.visible = k.shield > 0.0
		k.flame_n.visible = k.boost > 0.0
		k.flame_n.scale = Vector3.ONE * (0.8 + randf() * 0.5)
		k.smoke_n.emitting = k.dmg > 45.0 or k.strand > 0.0
		k.node.visible = k.ghost <= 0.0 or fmod(tt * 8.0, 1.0) < 0.6
	for b in boxes:
		b.node.visible = b.cd <= 0.0 and not Game.is_time_trial()
		b.node.rotation = Vector3(0.4, tt * 1.5, 0.3)
		b.node.position.y = b.y + 1.0 + sin(tt * 2.0 + b.pos.x) * 0.15
	for sh in shots:
		sh.node.position = Vector3(sh.pos.x, T.height_at(sh.pos, sh.ti) + 0.7, sh.pos.y)
	pit_block.visible = me.lap >= laps and not me.done
	# Verfolgerkamera
	if me.spin <= 0.0 and me.strand <= 0.0 and me.fall <= 0.0:
		var yaw_target := me.a if me.sp >= -1.0 else me.a
		cam_yaw = lerp_angle(cam_yaw, yaw_target, 1.0 - exp(-5.0 * delta))
	var fwd := Vector3(cos(cam_yaw), 0, sin(cam_yaw))
	var kp := Vector3(me.pos.x, me.y if me.fall <= 0.0 else maxf(me.y, T.H[me.ti] + 2.0), me.pos.y)
	var target := kp - fwd * 7.4 + Vector3.UP * 3.0
	if me.fall > 0.0:
		target = cam_pos
	cam_pos = cam_pos.lerp(target, 1.0 - exp(-8.0 * delta))
	cam.global_position = cam_pos
	cam.look_at(kp + fwd * 3.0 + Vector3.UP * 0.8)
	var want_fov := 68.0 + absf(me.sp) / MAXSP * 10.0 + (8.0 if me.boost > 0.0 else 0.0)
	cam.fov = lerpf(cam.fov, want_fov, 1.0 - exp(-4.0 * delta))


func mat(c: Color, rough: float = 0.8, metal: float = 0.0, emis: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emis
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func mesh_inst(mesh: Mesh, m: Material, p: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = p
	return mi


func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	return c


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


func make_kart(i: int) -> Kart:
	var k := Kart.new()
	k.i = i
	k.ai = i > 0 or autopilot
	k.nick = NAMES[i]
	k.col = Game.paint if i == 0 else COLORS[i]
	var s := T.L - 6.0 - floorf(i / 2.0) * 4.8
	var j := T.idx_at(s)
	var a := T.TA[j]
	var off := 3.0 if i % 2 == 1 else -3.0
	k.pos = T.P[j] + Vector2(-sin(a), cos(a)) * off
	k.py = k.pos.y
	k.a = a
	k.s = s
	k.ti = j
	k.lane = rng.randf_range(-2.6, 2.6)
	k.skill = rng.randf_range(0.9, 0.97)
	k.veh = Game.vehicle if i == 0 else rng.randi_range(0, Vehicles.LIST.size() - 1)
	k.vs = Vehicles.stats(k.veh)
	_make_kart_node(k, "" if i == 0 else k.nick)
	return k


func _make_kart_node(k: Kart, tag: String) -> void:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var paint := mat(k.col, 0.3, 0.35)
	var dark := mat(Color("1a1d22"), 0.6)
	var has_car := Visuals.make_car(body, k.col, Vehicles.LIST[k.veh]["model"])
	if not has_car:
		body.add_child(mesh_inst(_box(2.5, 0.42, 1.3), paint, Vector3(0, 0.5, 0)))
		body.add_child(mesh_inst(_box(0.9, 0.3, 1.0), paint, Vector3(1.45, 0.42, 0)))
		body.add_child(mesh_inst(_box(0.3, 0.25, 1.9), dark, Vector3(1.95, 0.32, 0)))      # Frontflügel
		body.add_child(mesh_inst(_box(0.35, 0.08, 1.9), paint, Vector3(-1.35, 1.1, 0)))   # Heckflügel
		body.add_child(mesh_inst(_box(0.12, 0.45, 0.12), dark, Vector3(-1.3, 0.85, 0.5)))
		body.add_child(mesh_inst(_box(0.12, 0.45, 0.12), dark, Vector3(-1.3, 0.85, -0.5)))
		body.add_child(mesh_inst(_box(0.5, 0.5, 0.9), dark, Vector3(-0.75, 0.85, 0)))     # Sitzlehne
		body.add_child(mesh_inst(_sphere(0.36), mat(Color.WHITE, 0.25), Vector3(-0.25, 1.15, 0)))  # Helm
		body.add_child(mesh_inst(_box(0.12, 0.16, 0.44), mat(Color("1b2b3a"), 0.1, 0.6), Vector3(0.06, 1.18, 0)))  # Visier
		var tyre := mat(Color("121212"), 0.9)
		for wp in [Vector3(0.95, 0.38, 0.85), Vector3(0.95, 0.38, -0.85), Vector3(-0.9, 0.42, 0.9), Vector3(-0.9, 0.42, -0.9)]:
			var w := mesh_inst(_cyl(0.42 if wp.x < 0 else 0.38, 0.42 if wp.x < 0 else 0.38, 0.4), tyre, wp)
			w.rotation.x = PI / 2.0
			body.add_child(w)
	var shield := mesh_inst(_sphere(2.1), mat(Color(0.5, 0.95, 0.9, 0.28), 0.1, 0.0, 0.6), Vector3(0, 0.7, 0))
	shield.visible = false
	root.add_child(shield)
	var flame := mesh_inst(_cyl(0.0, 0.32, 1.2), mat(Color("ff9a2f"), 0.5, 0.0, 3.0), Vector3(-2.3 if has_car else -1.9, 0.45 if has_car else 0.55, 0))
	flame.rotation.z = PI / 2.0
	flame.visible = false
	root.add_child(flame)
	var smoke := CPUParticles3D.new()
	smoke.position = Vector3(-1.0, 0.9, 0)
	smoke.emitting = false
	smoke.amount = 24
	smoke.lifetime = 1.2
	smoke.mesh = _sphere(0.25)
	smoke.material_override = mat(Color(0.25, 0.25, 0.25, 0.55))
	smoke.direction = Vector3(-1, 1, 0)
	smoke.spread = 25.0
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 2.5
	smoke.gravity = Vector3(0, 1.2, 0)
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 2.0
	smoke.local_coords = false
	root.add_child(smoke)
	var spark := CPUParticles3D.new()
	spark.position = Vector3(-1.1, 0.2, 0.9)
	spark.emitting = false
	spark.amount = 30
	spark.lifetime = 0.35
	spark.mesh = _sphere(0.08)
	var smat := mat(Color("8fd3ff"), 0.4, 0.0, 4.0)
	spark.material_override = smat
	spark.direction = Vector3(-1, 0.6, 0)
	spark.spread = 35.0
	spark.initial_velocity_min = 3.0
	spark.initial_velocity_max = 6.0
	spark.gravity = Vector3(0, -9, 0)
	spark.local_coords = false
	root.add_child(spark)
	k.spark_n = spark
	k.spark_mat = smat
	if tag != "":
		var l := Label3D.new()
		l.text = tag
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.font_size = 40
		l.pixel_size = 0.0007
		l.fixed_size = true
		l.outline_size = 10
		l.position = Vector3(0, 2.2, 0)
		l.modulate = Color(1, 1, 1, 0.9)
		root.add_child(l)
	add_child(root)
	k.node = root
	k.body_n = body
	k.shield_n = shield
	k.flame_n = flame
	k.smoke_n = smoke


func make_shot_node() -> Node3D:
	var n := Node3D.new()
	n.add_child(mesh_inst(_sphere(0.35), mat(Color("ff7a2f"), 0.4, 0.0, 4.0)))
	var l := OmniLight3D.new()
	l.light_color = Color("ff9a2f")
	l.light_energy = 2.0
	l.omni_range = 5.0
	n.add_child(l)
	return n


func burst(p: Vector2, h: float, c: Color, n: int) -> void:
	var ps := CPUParticles3D.new()
	ps.position = Vector3(p.x, h, p.y)
	ps.one_shot = true
	ps.amount = n
	ps.lifetime = 0.6
	ps.explosiveness = 1.0
	ps.mesh = _sphere(0.09)
	ps.material_override = mat(c, 0.5, 0.0, 3.0)
	ps.direction = Vector3.UP
	ps.spread = 180.0
	ps.initial_velocity_min = 3.0
	ps.initial_velocity_max = 8.0
	ps.gravity = Vector3(0, -12, 0)
	ps.emitting = true
	add_child(ps)
	get_tree().create_timer(1.5, false).timeout.connect(ps.queue_free)


# ---------- Strecke in 3D aufbauen ----------
func _pt(i: int, off: float, h: float) -> Vector3:
	var n := T.normal_at(posmod(i, T.N))
	var p := T.P[posmod(i, T.N)] + n * off
	return Vector3(p.x, h, p.y)


## Band entlang der Strecke. o_in/o_out: Callable(i) -> Versatz, dh: Höhe über der Fahrbahn
func ribbon(o_in: Callable, o_out: Callable, dh: float, colfn: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in T.N:
		var j := (i + 1) % T.N
		if T.GAP[i] or T.GAP[j]:
			continue   # Schlucht: hier fliegt man aus der Kanone
		var c: Color = colfn.call(i)
		st.set_color(c)
		var a := _pt(i, o_in.call(i), T.H[i] + dh)
		var b := _pt(i, o_out.call(i), T.H[i] + dh)
		var c2 := _pt(j, o_in.call(j), T.H[j] + dh)
		var d := _pt(j, o_out.call(j), T.H[j] + dh)
		st.add_vertex(a)
		st.add_vertex(c2)
		st.add_vertex(b)
		st.add_vertex(b)
		st.add_vertex(c2)
		st.add_vertex(d)
	return st.commit()


func _vmat(rough: float = 0.9) -> StandardMaterial3D:
	return Visuals.surface_mat(rough)


## Kanonen (Platzhalter): Rohr über der Fahrbahn vor der Schlucht, Landezone dahinter
func _build_cannons() -> void:
	var metal := mat(Color("2b2f36"), 0.35, 0.8)
	var brass := mat(Color("c9962e"), 0.3, 0.9)
	var warn := mat(Color("f5c518"), 0.6, 0.0, 0.25)
	for cn in T.cannons:
		var s0: float = cn[2]
		var s1: float = cn[3]
		# Kanonenrohr: offenes, leicht angestelltes Rohr, durch das man hineinfährt
		var sm := s0 - 6.0
		var c := center_at(sm)
		var ta := (center_at(sm + 1.0) - c).angle()
		var i := T.idx_at(sm)
		var fwd := Vector3(cos(ta), 0.22, sin(ta)).normalized()
		var base := Vector3(c.x, T.H[i] + 4.6, c.y)
		var tube := CylinderMesh.new()
		tube.top_radius = 8.6
		tube.bottom_radius = 9.4
		tube.height = 15.0
		tube.cap_top = false
		tube.cap_bottom = false
		tube.radial_segments = 40
		var tm := metal.duplicate()
		tm.cull_mode = BaseMaterial3D.CULL_DISABLED
		var barrel := mesh_inst(tube, tm, base)
		barrel.basis = _basis_y_to(fwd)
		add_child(barrel)
		for k in 3:
			var ring := TorusMesh.new()
			ring.inner_radius = 9.0 - k * 0.25
			ring.outer_radius = 10.3 - k * 0.25
			ring.rings = 40
			var r := mesh_inst(ring, brass, base + fwd * (-6.5 + k * 6.5))
			r.basis = _basis_y_to(fwd)
			add_child(r)
		# glühender Ring an der Mündung
		var glow := TorusMesh.new()
		glow.inner_radius = 8.3
		glow.outer_radius = 8.8
		glow.rings = 40
		var gm := mesh_inst(glow, mat(Color("ff8a1f"), 0.4, 0.0, 4.0), base + fwd * 7.4)
		gm.basis = _basis_y_to(fwd)
		add_child(gm)
		var gl := OmniLight3D.new()
		gl.light_color = Color("ff9a3f")
		gl.light_energy = 3.0
		gl.omni_range = 18.0
		gl.position = base + fwd * 7.0
		add_child(gl)
		# Stützen
		for side in [-1.0, 1.0]:
			var nrm: Vector3 = Vector3(-sin(ta), 0, cos(ta)) * side * 10.5
			var leg := mesh_inst(_box(2.0, base.y + 6.0, 2.0), metal, base + nrm + Vector3(0, -(base.y + 6.0) / 2.0 + 3.0, 0))
			leg.rotation.y = -ta
			add_child(leg)
		# Warnstreifen vor dem Abschuss und an der Landung
		for pair in [[s0 - 8.0, s0], [s1 - 1.0, s1 + 6.0]]:
			var a := center_at(pair[0])
			var b := center_at(pair[1])
			var mid := (a + b) / 2.0
			var strip := mesh_inst(_box(a.distance_to(b), 0.05, Track.HW * 2.0), warn, Vector3(mid.x, T.H[T.idx_at((pair[0] + pair[1]) / 2.0)] + 0.05, mid.y))
			strip.rotation.y = -(b - a).angle()
			add_child(strip)
		var lbl := Label3D.new()
		lbl.text = "KANONE"
		lbl.font_size = 160
		lbl.pixel_size = 0.02
		lbl.modulate = Color("f5c518")
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		var lp := center_at(s0 - 10.0)
		lbl.position = Vector3(lp.x, T.H[T.idx_at(s0)] + 14.0, lp.y)
		add_child(lbl)


func _basis_y_to(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.UP).normalized()
	if x.length() < 0.01:
		x = Vector3.RIGHT
	var z := x.cross(y)
	return Basis(x, y, z)


## Wasseroberfläche (Platzhalter, wird im Grafik-Thread ersetzt): Band über den Unterwasser-Abschnitten
func _build_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for i in T.N:
		var j := (i + 1) % T.N
		if not T.WATER[i] or not T.WATER[j]:
			continue
		any = true
		var w := T.WATER_Y[i]
		st.set_normal(Vector3.UP)
		var a := _pt(i, -26.0, w)
		var b := _pt(i, 26.0, w)
		var c := _pt(j, -26.0, w)
		var d := _pt(j, 26.0, w)
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)
		st.add_vertex(b)
		st.add_vertex(c)
		st.add_vertex(d)
	if not any:
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.45, 0.62, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.08
	m.metallic = 0.3
	var wm := mesh_inst(st.commit(), m)
	wm.name = "WaterPlaceholder"
	add_child(wm)


## Kamera unter Wasser? (für das blaue HUD-Overlay)
func cam_underwater() -> bool:
	return T.WATER[me.ti] and cam_pos.y < T.WATER_Y[me.ti]


func build_world() -> void:
	# Licht, Himmel, Spiegelungen pro Strecke (siehe visuals.gd)
	Visuals.setup_environment(self, T.layout)

	# Boden
	var ground := PlaneMesh.new()
	ground.size = Vector2(900, 900)
	add_child(mesh_inst(ground, Visuals.grass_mat(Color(T.layout["grass"])), Vector3(115, -60, 75)))

	# Kiesbett, Curbs, Asphalt
	var kerb := func(i): return Color("d8392a") if (i / 2) % 2 == 0 else Color.WHITE
	add_child(mesh_inst(ribbon(func(i): return -T.EDGE[i], func(i): return T.EDGE[i], 0.01, func(i): return Color("6f6f72") if T.OPEN[i] else Color("e6dccb")), Visuals.gravel_mat()))
	add_child(mesh_inst(ribbon(func(_i): return -Track.HW - 0.9, func(_i): return -Track.HW + 0.05, 0.02, kerb), _vmat()))
	add_child(mesh_inst(ribbon(func(_i): return Track.HW - 0.05, func(_i): return Track.HW + 0.9, 0.02, kerb), _vmat()))
	add_child(mesh_inst(ribbon(func(_i): return -Track.HW, func(_i): return Track.HW, 0.03, func(i): return Color("4b4c4f") if i % 2 == 0 else Color("4d4e51")), Visuals.asphalt_mat()))
	add_child(mesh_inst(ribbon(func(_i): return -0.12, func(_i): return 0.12, 0.035, func(i): return Color(1, 1, 1, 1) if (i / 3) % 2 == 0 else Color("464a51")), _vmat()))

	# Seitenwände unter erhöhten Abschnitten (Damm/Brücke)
	var sk := SurfaceTool.new()
	sk.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		for i in T.N:
			var j := (i + 1) % T.N
			if (T.H[i] < 0.05 and T.H[j] < 0.05) or T.GAP[i] or T.GAP[j]:
				continue
			var a := _pt(i, side * T.EDGE[i], T.H[i] + 0.01)
			var b := _pt(j, side * T.EDGE[j], T.H[j] + 0.01)
			sk.set_color(Color("8d8f93") if (i / 6) % 2 == 0 else Color("85878b"))
			sk.set_normal(Vector3(T.normal_at(i).x, 0, T.normal_at(i).y) * side)
			sk.add_vertex(a)
			sk.add_vertex(b)
			sk.add_vertex(Vector3(a.x, 0, a.z))
			sk.add_vertex(b)
			sk.add_vertex(Vector3(b.x, 0, b.z))
			sk.add_vertex(Vector3(a.x, 0, a.z))
	add_child(mesh_inst(sk.commit(), _vmat(0.9)))

	# Reifenstapel links und rechts (nicht an offenen Abschnitten und nicht an der Boxengasse)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		for i in T.N:
			var j := (i + 1) % T.N
			if T.OPEN[i] or T.OPEN[j] or T.GAP[i] or T.GAP[j]:
				continue
			var a := _pt(i, side * (Track.WALL + 0.4), T.H[i])
			var b := _pt(j, side * (Track.WALL + 0.4), T.H[j])
			if side > 0.0 and a.x > Track.PX0 - 1.5 and a.x < Track.PX1 + 1.5 and a.z > Track.PY0 - 2.0:
				continue
			st.set_color(Color("d8392a") if (i / 3) % 2 == 0 else Color("eeeeee"))
			var up := Vector3.UP * 0.9
			st.set_normal(Vector3(-T.normal_at(i).x, 0, -T.normal_at(i).y) * side)
			st.add_vertex(a)
			st.add_vertex(b)
			st.add_vertex(a + up)
			st.add_vertex(b)
			st.add_vertex(b + up)
			st.add_vertex(a + up)
	add_child(mesh_inst(st.commit(), _vmat(0.7)))

	_build_cannons()
	# Wasseroberfläche baut Scenery (Grafik-Thread); _build_water() bleibt als Platzhalter ohne Scenery

	# Boxengasse
	var pw := Track.PX1 - Track.PX0
	var ph := Track.PY1 - Track.PY0
	var pcx := (Track.PX0 + Track.PX1) / 2.0
	add_child(mesh_inst(_box(pw, 0.06, ph), mat(Color("3c4046"), 0.85), Vector3(pcx, 0.005, Track.PY0 + ph / 2.0)))
	add_child(mesh_inst(_box(Track.PB1 - Track.PB0, 0.02, ph - 1.4), mat(Color(0.96, 0.77, 0.09, 0.55), 0.6, 0.0, 0.4), Vector3((Track.PB0 + Track.PB1) / 2.0, 0.045, Track.PY0 + ph / 2.0)))
	var box_l := Label3D.new()
	box_l.text = "BOX"
	box_l.font_size = 200
	box_l.pixel_size = 0.012
	box_l.rotation_degrees = Vector3(-90, 0, 0)
	box_l.modulate = Color("f5c518")
	box_l.position = Vector3((Track.PB0 + Track.PB1) / 2.0, 0.07, Track.PY0 + ph / 2.0)
	add_child(box_l)
	add_child(mesh_inst(_box(Track.PD1 - Track.PD0, 0.8, 0.4), mat(Color("e9e9e9"), 0.6), Vector3((Track.PD0 + Track.PD1) / 2.0, 0.4, Track.PY0)))
	add_child(mesh_inst(_box(pw + 3.0, 1.2, 0.5), mat(Color("dcd5c2"), 0.8), Vector3(pcx, 0.6, Track.PY1 + 0.25)))
	var gx := Track.PX0 + 6.0
	var gi := 1
	while gx < Track.PX1 - 6.0:
		add_child(mesh_inst(_box(8.5, 4.0, 6.0), mat(Color("2a2e33"), 0.7), Vector3(gx + 4.25, 2.0, Track.PY1 + 3.6)))
		add_child(mesh_inst(_box(8.5, 0.6, 6.2), mat(COLORS[gi % 8], 0.4), Vector3(gx + 4.25, 4.2, Track.PY1 + 3.6)))
		gx += 9.5
		gi += 1
	pit_block = Node3D.new()
	for bx in range(int(Track.PX0 - 2.0), int(Track.PD0), 2):
		pit_block.add_child(mesh_inst(_box(1.9, 0.9, 0.5), mat(Color("e5482f") if bx % 4 == 0 else Color.WHITE, 0.6), Vector3(bx + 1.0, 0.45, Track.PY0)))
	pit_block.visible = false
	add_child(pit_block)

	# Boxeneinfahrt: Schild über der Strecke und Pfeile auf dem Asphalt
	var sx := Track.PX0 - 12.0
	var post := mat(Color("2a2e33"), 0.5, 0.5)
	add_child(mesh_inst(_box(0.5, 6.0, 0.5), post, Vector3(sx, 3.0, 130.0 - Track.WALL - 0.6)))
	add_child(mesh_inst(_box(0.5, 6.0, 0.5), post, Vector3(sx, 3.0, Track.PY1 + 1.0)))
	add_child(mesh_inst(_box(0.6, 2.0, Track.PY1 - 130.0 + Track.WALL + 1.6), mat(Color("13241a"), 0.6), Vector3(sx, 6.6, (Track.PY1 + 1.0 + 130.0 - Track.WALL - 0.6) / 2.0)))
	var sign_l := Label3D.new()
	sign_l.text = "BOX  ↘"
	sign_l.font_size = 180
	sign_l.pixel_size = 0.012
	sign_l.modulate = Color("f5c518")
	sign_l.outline_size = 0
	sign_l.rotation_degrees = Vector3(0, -90, 0)
	sign_l.position = Vector3(sx - 0.35, 6.6, Track.PY0)
	add_child(sign_l)
	for ax in [Track.PX0 + 4.0, Track.PX0 + 16.0, Track.PX0 + 28.0]:
		var ar := Label3D.new()
		ar.text = "»"
		ar.font_size = 260
		ar.pixel_size = 0.014
		ar.modulate = Color("f5c518")
		ar.rotation_degrees = Vector3(-90, 0, -35)
		ar.position = Vector3(ax, 0.07, Track.PY0 + 2.5)
		add_child(ar)
	add_child(mesh_inst(_box(Track.PD0 - Track.PX0, 0.03, 0.25), mat(Color("f5c518"), 0.6), Vector3((Track.PX0 + Track.PD0) / 2.0, 0.05, Track.PY0 - 0.3)))

	# Boost-Panels
	var pad_m := mat(Color("ff8a1f"), 0.4, 0.0, 2.2)
	for n in T.pads.size():
		var j: int = T.pad_idx[n]
		var pd := T.pads[n]
		var node := Node3D.new()
		node.position = Vector3(pd.x, T.H[j] + 0.045, pd.y)
		node.rotation.y = -T.TA[j]
		node.rotation.z = atan(T.slope(j))
		node.add_child(mesh_inst(_box(3.2, 0.03, 2.6), pad_m))
		var chev := Label3D.new()
		chev.text = "»»"
		chev.font_size = 200
		chev.pixel_size = 0.01
		chev.modulate = Color("fff1c2")
		chev.rotation_degrees = Vector3(-90, 0, 0)
		chev.position = Vector3(0, 0.03, 0)
		node.add_child(chev)
		add_child(node)

	# Start/Ziel (Schachbrett)
	var img := Image.create(2, 22, false, Image.FORMAT_RGB8)
	for y in 22:
		for x in 2:
			img.set_pixel(x, y, Color.WHITE if (x + y) % 2 == 0 else Color("111111"))
	var cm := StandardMaterial3D.new()
	cm.albedo_texture = ImageTexture.create_from_image(img)
	cm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.0, Track.PY1 - (130.0 - Track.HW))
	add_child(mesh_inst(plane, cm, Vector3(Track.START_X, 0.05, ((130.0 - Track.HW) + Track.PY1) / 2.0)))
	# Startportal
	var gantry := mat(Color("2a2e33"), 0.5, 0.5)
	add_child(mesh_inst(_box(0.6, 6.0, 0.6), gantry, Vector3(Track.START_X, 3.0, 130.0 - Track.WALL - 0.8)))
	add_child(mesh_inst(_box(0.6, 6.0, 0.6), gantry, Vector3(Track.START_X, 3.0, Track.PY0 + 0.2)))
	add_child(mesh_inst(_box(1.0, 1.4, Track.PY0 - (130.0 - Track.WALL) + 1.4), mat(Color("f5c518"), 0.5), Vector3(Track.START_X, 6.4, (Track.PY0 + 130.0 - Track.WALL) / 2.0)))

	# Tribüne
	for r in 5:
		add_child(mesh_inst(_box(50.0, 1.0 + r, 1.6), mat(Color("55606a").lightened(r * 0.04), 0.8), Vector3(120, (1.0 + r) / 2.0, 115.5 - r * 1.6)))
	add_child(mesh_inst(_box(52.0, 0.3, 9.0), mat(Color("e5482f"), 0.5), Vector3(120, 7.0, 112.5)))

	# Berge, Tunnel, Felsen, Bäume (siehe scenery.gd)
	Scenery.build(self, T)

	# Überraschungsboxen: drei Reihen à vier
	var bm := mat(Color(0.1, 0.76, 0.79, 0.85), 0.2, 0.0, 1.2)
	for f in T.layout["boxes"]:
		var i := T.idx_at(f * T.L)
		var a := T.TA[i]
		for o in [-4.5, -1.5, 1.5, 4.5]:
			var b := IBox.new()
			b.pos = T.P[i] + Vector2(-sin(a), cos(a)) * o
			b.y = T.H[i]
			b.node = Node3D.new()
			b.node.position = Vector3(b.pos.x, b.y + 1.0, b.pos.y)
			b.node.add_child(mesh_inst(_box(1.1, 1.1, 1.1), bm))
			var q := Label3D.new()
			q.text = "!"
			q.font_size = 96
			q.pixel_size = 0.01
			q.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			q.no_depth_test = false
			b.node.add_child(q)
			add_child(b.node)
			boxes.append(b)
