class_name Trailer
extends Node
## Nur für Trailer-Aufnahmen (Godot Movie Maker): springt ohne Lade-/Vorschauflug an eine
## Rennstelle und führt eine Filmkamera. Start: race.tscn -- --trailer --tr_cam=... (siehe tools/trailer/README.md)

var R: Node
var mode := "chase"
var at := ""            # Bedingung wie --shotwhen (s:<m>, fly, wet, jump, ...)
var at_t := 8.0         # frühestens nach x s Rennzeit
var follow := -1        # Kart-Index (-1 = Spieler)
var slow := 1.0
var fov := 0.0
var fuel := -1.0
var dmg := -1.0
var item := ""
var dist := 1.0         # Kameraabstand-Faktor
var side_sign := 1.0
var t := 0.0
var k
var pos := Vector3.ZERO
var yaw := 0.0
var fix_pos := Vector3.ZERO
var started := false
var use_at := -1.0
var skip := 0.0
var predmg := -1.0
var used := false
var cv := {}


var skin_dt := 0.0
var skin_next := 0.0
var skin_i := 0
const SKIN_SHOW := ["lack_flammen", "lack_karo", "lack_gold", "lack_zickzack", "lack_camo", "lack_sterne", "lack_graffiti_bunt", "lack_tribal", "lack_chrom_blau", "lack_waben", "lack_pixel", "lack_verlauf_sonne", "lack_flammen_blau", "lack_rennstreifen_rot", "lack_blitze", "lack_wellen"]
const TYRE_SHOW := ["reifen_gold", "reifen_neon", "reifen_chrom", "reifen_pink", "reifen_lila", "reifen_weisswand"]
const SPUR_SHOW := ["spur_regenbogen", "spur_gold", "spur_lila", "spur_blau", "spur_gruen", "spur_tuerkis"]


## Trailer: Skin des verfolgten Karts reihum wechseln (--tr_skins=Sekunden)
func _next_skin() -> void:
	var body: Node3D = k.body_n
	if body == null:
		return
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	var sk := {"lack": SKIN_SHOW[skin_i % SKIN_SHOW.size()], "reifen": TYRE_SHOW[skin_i % TYRE_SHOW.size()], "spur": SPUR_SHOW[skin_i % SPUR_SHOW.size()]}
	skin_i += 1
	Visuals.make_car(body, Skins.color_of(sk["lack"]), Vehicles.LIST[k.veh]["model"], sk)


func _init(race: Node) -> void:
	R = race


func _ready() -> void:
	process_priority = 1000
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		var v: String = kv[1] if kv.size() > 1 else ""
		match kv[0]:
			"--tr_cam": mode = v
			"--tr_at": at = v
			"--tr_t": at_t = v.to_float()
			"--tr_follow": follow = v.to_int()
			"--tr_slow": slow = v.to_float()
			"--tr_fov": fov = v.to_float()
			"--tr_fuel": fuel = v.to_float()
			"--tr_dmg": dmg = v.to_float()
			"--tr_item": item = v
			"--tr_dist": dist = v.to_float()
			"--tr_side": side_sign = v.to_float()
			"--tr_use": use_at = v.to_float()
			"--tr_skip": skip = v.to_float()
			"--tr_predmg": predmg = v.to_float()
			"--tr_skins": skin_dt = v.to_float()
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Musik"), true)
	if R.hud != null:
		R.hud.visible = false
	_go.call_deferred()


func _go() -> void:
	k = R.me if follow < 0 else R.karts[clampi(follow, 0, R.karts.size() - 1)]
	if R.loader != null:
		R.loader.queue_free()
		R.loader = null
	R.state = "count"
	var old: String = Game.shot_when
	Game.shot_when = at
	var n := 0
	if predmg >= 0.0:
		k.dmg = predmg
	while n < 120 * 900 and not (R.t >= at_t and R.state == "race" and _cond()):
		for kk in R.karts:
			kk.ppos = kk.pos
			kk.pa = kk.a
			kk.phy = kk.hy
		R.step(1.0 / 120.0)
		n += 1
	Game.shot_when = old
	if fuel >= 0.0:
		k.fuel = fuel
	if dmg >= 0.0:
		k.dmg = dmg
	if item != "":
		k.item = item
		k.item_n = 1
	for j in int(skip * 120.0):
		for kk in R.karts:
			kk.ppos = kk.pos
			kk.pa = kk.a
			kk.phy = kk.hy
		R.step(1.0 / 120.0)
	print("TRAILER start t=%.1f s=%.0f lap=%d karts=%d" % [R.t, k.s, k.lap, R.karts.size()])
	for kk in R.karts:
		print("  kart %d %s s=%.0f lap=%d vis=%s" % [kk.i, kk.nick, kk.s, kk.lap, kk.node.visible])
	yaw = k.a
	var f := Vector3(cos(k.a), 0, sin(k.a))
	pos = Vector3(k.pos.x, k.hy, k.pos.y) - f * 6.0 + Vector3.UP * 2.3
	R.cam_yaw = k.a
	R.cam_pos = Vector3(k.pos.x, k.hy, k.pos.y) - f * R.CAM_BACK + Vector3.UP * R.CAM_UP
	# feste Streckenkamera: 3 s voraus neben der Fahrbahn
	var c2: Vector2 = R.center_at(k.s + maxf(30.0, absf(k.sp) * 2.2))
	var c3: Vector2 = R.center_at(k.s + maxf(30.0, absf(k.sp) * 2.2) + 2.0)
	var dir: Vector2 = (c3 - c2).normalized()
	var nrm: Vector2 = Vector2(-dir.y, dir.x) * side_sign
	var fp: Vector2 = c2 + nrm * (R.T.hw + 2.5)
	var ci: Array = R.T.nearest(c2)
	fix_pos = Vector3(fp.x, float(R.T.H[ci[0]]) + 1.6, fp.y)
	if mode == "box" and R.T.pit != null:
		var pt: Track = R.T.pit
		var bi: int = pt.idx_at(R.T.pit_box_s)
		var p0: Vector2 = pt.P[bi]
		var p1: Vector2 = pt.P[mini(bi + 3, pt.N - 1)]
		var bd: Vector2 = (p1 - p0).normalized()
		var bn: Vector2 = Vector2(-bd.y, bd.x) * side_sign
		var bp: Vector2 = p0 + bd * 9.0 * dist + bn * (Track.PIT_HW + 1.0)
		fix_pos = Vector3(bp.x, float(pt.H[bi]) + 1.5, bp.y)
		mode = "fixed"
	Engine.time_scale = slow
	started = true


func _cond() -> bool:
	if at == "pit":
		return k.in_pit
	if at == "near":
		for o in R.karts:
			if o != k and o.pos.distance_to(k.pos) < 9.0:
				return true
		return false
	if at.begins_with("prepit:"):
		var m := at.substr(7).to_float()
		var de := fposmod(R.T.pit.s0 - k.s, R.T.L)
		return k.lap >= 1 and k.path == R.T and de < m and de > m - 6.0
	if at.begins_with("behind:"):
		# anderes Kart 8..x m vor uns (Gadget-Schuss)
		var m2 := at.substr(7).to_float()
		for o in R.karts:
			if o != k and o.lap >= 1:
				var d2: float = fposmod(o.s - k.s, R.T.L)
				if d2 > 8.0 and d2 < m2 and o.pos.distance_to(k.pos) < m2:
					return true
		return false
	if at.begins_with("pitin:"):
		var m3 := at.substr(6).to_float()
		var dd: float = R.T.pit_box_s - k.bs
		return k.path.is_pit and dd < m3 and dd > m3 - 4.0
	if at == "pitout":
		return k.path.is_pit and k.bs > R.T.pit_box_s + 4.0
	if at == "spin":
		return k.spin > 0.0
	if at == "boost":
		return k.boost > 0.0
	var m = R.me
	R.me = k
	var ok: bool = R._shot_cond()
	R.me = m
	return ok


func _process(delta: float) -> void:
	if not started or k == null:
		return
	t += delta
	if skin_dt > 0.0 and t >= skin_next:
		skin_next = t + skin_dt
		_next_skin()
	if use_at >= 0.0 and not used and t >= use_at:
		used = true
		R.use_item(k)
	var c: Camera3D = R.cam
	if OS.get_environment("TRDBG") != "" and fmod(t, 0.5) < delta:

		print("TR t=%.1f s=%.0f sp=%.0f pit=%s hold=%s path=%s spin=%.1f boost=%.1f fly=%.2f wet=%s warp=%s item=%s" % [t, k.s, k.sp, k.in_pit, k.hold, k.path.kind, k.spin, k.boost, k.fly, k.wet, k.in_warp, k.item])
	if fov > 0.0:
		c.fov = fov
	if mode == "chase" or (k.in_warp and mode != "fixed"):
		if k != R.me:
			if cv.is_empty():
				cv = {"k": k, "cam": c, "yaw": k.a, "pos": R.cam_pos, "look": 0.0, "dev": "-"}
			R._chase_cam(cv, delta)
		return
	var dt := minf(delta, 1.0 / 20.0)
	yaw = lerp_angle(yaw, k.ra, 1.0 - exp(-4.0 * dt))
	var fwd := Vector3(cos(yaw), 0, sin(yaw))
	var right := Vector3(-sin(yaw), 0, cos(yaw))
	var kp := Vector3(k.rpos.x, k.y, k.rpos.y)
	var target := pos
	var look := kp + Vector3.UP * 0.7
	var hard := 10.0
	match mode:
		"front":
			target = kp + fwd * 6.5 * dist + right * 1.2 + Vector3.UP * 1.1
			look = kp + Vector3.UP * 0.6
		"side":
			target = kp + right * 5.0 * dist * side_sign + fwd * 0.5 + Vector3.UP * 1.0
			look = kp + fwd * 1.5 + Vector3.UP * 0.6
		"low":
			target = kp - fwd * 4.2 * dist + right * 0.8 + Vector3.UP * 0.55
			look = kp + fwd * 6.0 + Vector3.UP * 0.8
		"orbit":
			var ang := t * 0.55 + 0.6
			var o := (fwd * cos(ang) + right * sin(ang)) * 6.5 * dist
			target = kp + o + Vector3.UP * 1.6
			look = kp + Vector3.UP * 0.6
			hard = 30.0
		"drone":
			target = kp - fwd * 13.0 * dist + Vector3.UP * 8.0
			look = kp + fwd * 10.0
			hard = 5.0
		"wheel":
			target = kp + right * 2.3 * side_sign - fwd * 1.4 + Vector3.UP * 0.35
			look = kp + fwd * 8.0 + Vector3.UP * 0.5
			hard = 40.0
		"fixed":
			target = fix_pos
			look = kp + Vector3.UP * 0.6
			hard = 1000.0
	pos = pos.lerp(target, 1.0 - exp(-hard * dt)) if t > 0.05 else target
	c.global_position = pos
	if pos.distance_to(look) > 0.1:
		c.look_at(look)
