extends RefCounted
## Neue Gadgets (20.12., Dennis' Auswahl aus der Vorschlagsliste). Gehört zu race.gd:
## Wahrscheinlichkeit nach Platz, Wirkung beim Benutzen, Zeitwerte je Kart, KI-Entscheidung,
## Kollisions-Sonderfälle (Rammen, Zeitbombe weitergeben) und die Effekte am Auto.
##
## Platzhalter-Optik aus einfachen Formen. Werte ohne Vorgabe von Dennis sind Claude-Annahmen
## (Konstanten unten), damit sie beim Testen leicht angepasst werden können.

var r   # race.gd

# --- Schienenfahrt (Kometenfahrt, Taxi, Heli-Lift): das Auto fährt automatisch die Hauptlinie entlang
const RAIL_KOMET := 1
const RAIL_TAXI := 2
const RAIL_HELI := 3
const KOMET_SP := 58.0       # m/s (normales Höchsttempo 36)
const KOMET_MAX := 12.0      # spätestens nach so vielen Sekunden vorbei, auch ohne 4 Plätze
const KOMET_PLACES := 4      # Dennis: holt 4 Plätze auf
const KOMET_MIN_PLACE := 5   # Dennis: nur wer nicht unter den ersten 5 ist (Platz 6+)
const TAXI_SP := 48.0
const TAXI_T := 6.0
const HELI_H := 9.0          # Flughöhe über der Strecke
# --- Zeiten und Werte
const STAR_T := 7.0          # Schutzblase (Superkraft)
const STAR_SP := 1.12        # so viel schneller in der Schutzblase
const FEVER_T := 8.0         # Fieberanfall
const EMP_T := 7.0           # Dennis: 4 s ist zu wenig
const EMP_RANGE := 80.0      # m vor dir
const FREEZE_T := 1.5        # Blitzer: Stillstand
const BOMB_T := 15.0         # Dennis: 8 s ist zu wenig
const SAT_T := 3.0           # Satellitenschlag: Zielmarkierung folgt so lange
const SAT_WARN := 0.6        # dann bleibt sie stehen, bis der Strahl einschlägt (Zeit zum Ausweichen)
const SAT_R := 4.5
const TANK_STEAL := 25.0     # Spritschlauch
const REIFEN_SP := 26.0
const REIFEN_T := 9.0

## Gadgets, die eine Runde, das Rennen oder bis zum Auslösen halten (Badge im HUD)
const BADGES := {"box_pass": "BOX-PASS", "armor": "PANZER", "dbl": "DOPPELBOX", "heck": "HECKSCHILD",
	"mirror": "SPIEGEL", "decoy": "KÖDER"}


func _init(race) -> void:
	r = race


# =====================================================================
#  Verteilung nach Platz
# =====================================================================
## Zusätzliche Gewichte für roll_item. idx = Platz-Index (0 = Führender), n = Fahrer, f = 0 vorne .. 1 hinten
func weights(k, idx: int, n: int, f: float) -> Dictionary:
	var last_lap: bool = k.lap >= r.laps
	return {
		# Aufholen (hinten)
		"komet": 1.3 * f * f if idx >= KOMET_MIN_PLACE else 0.0,
		"heli": 1.1 * f * f if idx >= 4 and n >= 6 else 0.0,
		"taxi": maxf(0.0, f - 0.35) * 2.0,
		"fieber": 0.3 + 1.4 * f,
		# Boxenstopp / Sprit
		"boxpass": 0.0 if last_lap else 0.3 + 1.0 * f,
		"schlauch": 0.3 + 1.4 * f if idx > 0 else 0.0,
		"panzer": 1.8 - 1.4 * f,
		# Angriff nach vorne
		"emp": maxf(0.0, f - 0.3) * 2.4 if idx > 0 else 0.0,
		"sat": 1.6 * f * f if idx > 0 else 0.0,
		"blitzer": 1.6 * f * f if idx > 0 else 0.0,
		# Verteidigung / Fallen (vorne)
		"heck": 2.0 - 1.6 * f,
		"spiegel": 1.8 - 1.4 * f,
		"koeder": 1.6 - 1.2 * f,
		"fakebox": 2.0 - 1.6 * f,
		"reifen": 1.8 - 1.4 * f,
		# für alle
		"blase": 0.9,
		"doppel": 0.0 if k.dbl else 0.6,
		"bombe": 0.7 if n > 1 else 0.0,
	}


# =====================================================================
#  Benutzen. Rückgabe: 0 = kein neues Gadget, 1 = benutzt, 2 = (noch) nicht benutzbar, bleibt
# =====================================================================
func use(k) -> int:
	match k.item:
		"komet", "taxi":
			if k.path.is_pit or k.rail > 0.0 or r.air(k):
				r.say(k, "Jetzt nicht möglich", 1.0)
				return 2
			if k.item == "komet":
				var idx: int = r.rank_order().find(k)
				if idx == 0:
					k.boost = maxf(k.boost, 1.3)
					r.say(k, "Du führst schon: Turbo statt Komet!", 1.2)
					return 1
				k.rail_goal = maxi(0, idx - KOMET_PLACES)
				_start_rail(k, RAIL_KOMET, KOMET_MAX, KOMET_SP)
				r.say(k, "Kometenfahrt!", 1.4)
			else:
				_start_rail(k, RAIL_TAXI, TAXI_T, TAXI_SP)
				r.say(k, "Taxi! Festhalten!", 1.4)
			r.burst(k.pos, k.y + 1.0, Color("ffd36f"), 30)
			return 1
		"heli":
			if k.path.is_pit or k.rail > 0.0 or r.air(k):
				r.say(k, "Jetzt nicht möglich", 1.0)
				return 2
			var ord: Array = r.rank_order()
			var idx2: int = ord.find(k)
			var dist := -1.0
			if idx2 >= 4:
				dist = r._prog(ord[3]) - 12.0 - r._prog(k)
			if dist < 12.0:
				# inzwischen schon vorne: statt Heli ein Turbo
				k.boost = maxf(k.boost, 1.3)
				r.say(k, "Heli nicht nötig: Turbo!", 1.2)
				return 1
			var dur: float = clampf(dist / 90.0, 2.2, 4.5)
			_start_rail(k, RAIL_HELI, dur, dist / dur)
			k.rail_goal = ord[3].i   # Heli: hinter diesem Fahrer absetzen (folgt ihm)
			r.say(k, "Heli-Lift hinter Platz 4!", 1.6)
			return 1
		"fieber":
			k.fever = FEVER_T
			k.fever_cd = 0.0
			r.say(k, "Fieberanfall! Jede Kurve gibt Turbo", 1.4)
			return 1
		"boxpass":
			k.box_pass = true
			r.say(k, "Box-Pass: nächster Stopp ohne Anhalten", 1.6)
			return 1
		"schlauch":
			var v = _victim_ahead(k, 200.0)
			if v == null:
				r.say(k, "Spritschlauch: niemand vor dir", 1.4)
				return 2
			var take: float = clampf(minf(TANK_STEAL, v.fuel - 5.0), 0.0, 100.0 - k.fuel)
			v.fuel -= take
			k.fuel += take
			k.magnet_tgt = v
			k.mag_fx = 0.9
			r.say(k, "%d %% Sprit von %s abgezapft!" % [roundi(take), v.nick], 1.6)
			r.say(v, "%s zapft deinen Tank an!" % k.nick, 1.6)
			return 1
		"panzer":
			k.armor_end = r._prog(k) + r.T.L
			r.say(k, "Panzerplatten: eine Runde halber Schaden", 1.6)
			return 1
		"emp":
			var n := 0
			for q in r.karts:
				var d: float = r._prog(q) - r._prog(k)
				if q != k and not q.done and d > 0.0 and d < EMP_RANGE:
					q.emp = EMP_T
					q.boost = 0.0
					n += 1
					r.burst(q.pos, q.y + 1.2, Color("6fb8ff"), 18)
					r.say(q, "EMP! %d s keine Gadgets und kein Turbo" % int(EMP_T), 1.8)
			r.burst(k.pos, k.y + 1.0, Color("6fb8ff"), 30)
			r.say(k, "EMP-Puls: %d getroffen" % n if n > 0 else "EMP-Puls: niemand in Reichweite", 1.4)
			return 1
		"sat", "blitzer":
			var lead = r.rank_order()[0]
			if lead == k:
				r.say(k, "Du führst schon, %s wartet" % r.ITEM_NAMES[k.item], 1.2)
				return 2
			if k.item == "sat":
				var sh = r.Shot.new()
				sh.nid = r.next_nid
				r.next_nid += 1
				sh.kind = "sat"
				sh.tgt = lead
				sh.o = k
				sh.t = SAT_T + SAT_WARN
				sh.pos = lead.pos
				sh.path = lead.path
				sh.ti = lead.ti
				sh.node = r.make_shot_node("sat")
				r.add_child(sh.node)
				r.shots.append(sh)
				r.say(k, "Satellit zielt auf %s" % lead.nick, 1.4)
				r.say(lead, "Satellit zielt auf dich! Gleich ausweichen", 2.2)
			else:
				_blitz(k, lead)
			return 1
		"heck":
			k.heck = true
			r.say(k, "Heckschild bereit", 1.2)
			return 1
		"spiegel":
			k.mirror = true
			r.say(k, "Spiegel: nächstes Geschoss geht zurück", 1.4)
			return 1
		"koeder":
			k.decoy = true
			r.say(k, "Köder-Hologramm aktiv", 1.2)
			return 1
		"fakebox":
			var dir := Vector2(cos(k.a), sin(k.a))
			var o = r.Oil.new()
			o.kind = "fakebox"
			o.pos = k.pos - dir * 3.4
			o.y = k.path.height_at(o.pos, k.ti)
			o.a = k.a
			o.arm = 0.5
			o.t = 40.0
			o.nid = r.next_nid
			r.next_nid += 1
			o.node = r.oil_node(o.kind, o.pos, o.y, o.a)
			r.add_child(o.node)
			r.oils.append(o)
			return 1
		"reifen":
			var sh2 = r.Shot.new()
			sh2.nid = r.next_nid
			r.next_nid += 1
			sh2.kind = "reifen"
			sh2.o = k
			sh2.t = REIFEN_T
			sh2.path = k.path
			sh2.s = k.bs - 4.0
			sh2.lat = k.lat
			sh2.pos = k.pos - Vector2(cos(k.a), sin(k.a)) * 4.0
			sh2.ti = k.ti
			sh2.node = r.make_shot_node("reifen")
			r.add_child(sh2.node)
			r.shots.append(sh2)
			r.say(k, "Riesenreifen rollt!", 1.0)
			return 1
		"blase":
			k.star = STAR_T
			r.say(k, "Schutzblase! Unverwundbar", 1.4)
			return 1
		"doppel":
			k.dbl = true
			r.say(k, "Doppelbox: jetzt zwei Gadgets halten", 1.6)
			return 1
		"bombe":
			var tg = _victim_ahead(k, 80.0)
			if tg == null:
				tg = _nearest(k)
			if tg == null:
				return 2
			_give_bomb(k, tg, BOMB_T)
			return 1
	return 0


func _blitz(k, lead) -> void:
	r.burst(lead.pos, lead.y + 2.0, Color.WHITE, 40)
	if lead.decoy:
		lead.decoy = false
		r.say(k, "Blitzer hat nur den Köder erwischt", 1.4)
		r.say(lead, "Köder hat den Blitzer abgelenkt", 1.4)
		return
	if lead.star > 0.0 or lead.rail > 0.0:
		r.say(k, "%s ist gerade unverwundbar" % lead.nick, 1.4)
		return
	lead.frozen = FREEZE_T
	lead.drift = false
	k.hits_dealt += 1
	r.say(k, "%s geblitzt!" % lead.nick, 1.4)
	r.say(lead, "Geblitzt! Strafzettel", 1.8)
	if lead == r.me:
		Game.rumble(0.4, 0.6, 0.3)


func _give_bomb(from, to, rest: float) -> void:
	to.bomb = rest
	to.bomb_cd = 1.0
	from.bomb = 0.0
	r.say(to, "Zeitbombe! Durch Rammen weitergeben (%d s)" % ceili(rest), 2.0)
	if from != to:
		r.say(from, "Zeitbombe an %s" % to.nick, 1.4)


## nächster Fahrer vor dir (Streckenabstand), sonst der direkt vor dir im Klassement
func _victim_ahead(k, maxd: float):
	var v = r._kart_ahead(k, maxd)
	if v != null:
		return v
	var ord: Array = r.rank_order()
	var idx: int = ord.find(k)
	return ord[idx - 1] if idx > 0 and not ord[idx - 1].done else null


func _nearest(k):
	var best = null
	var bd := 1e9
	for q in r.karts:
		if q != k and not q.done:
			var d: float = q.pos.distance_to(k.pos)
			if d < bd:
				bd = d
				best = q
	return best


# =====================================================================
#  Schienenfahrt
# =====================================================================
func _start_rail(k, kind: int, dur: float, v: float) -> void:
	var T: Track = r.T
	k.rail = dur
	k.rail_t0 = dur
	k.rail_kind = kind
	k.rail_v = v
	k.rail_s = r._prog(k)
	var i := T.idx_at(k.s)
	k.rail_lat = clampf((k.pos - T.point_at(k.s)).dot(T.normal_at(i)), -25.0, 25.0)
	k.path = T
	k.drift = false
	k.spin = 0.0
	k.hold = false
	k.hop = false
	k.hv = 0.0


func rail_step(k, dt: float) -> void:
	var T: Track = r.T
	k.rail -= dt
	var v: float = k.rail_v
	if k.rail_kind == RAIL_HELI:
		if k.rail > 0.2:
			# hinter dem aktuellen Viertplatzierten (ohne dich) absetzen
			var others: Array = r.rank_order().filter(func(q) -> bool: return q != k)
			if others.size() >= 4:
				k.rail_end = maxf(k.rail_s, r._prog(others[3]) - 6.0)
		v = maxf(20.0, (k.rail_end - k.rail_s) / maxf(k.rail, dt))
	k.rail_s += v * dt
	var s: float = fposmod(k.rail_s, T.L)
	var idx := T.idx_at(s)
	k.rail_lat *= exp(-2.5 * dt)
	var c: Vector2 = r.center_at(s)
	var ta: float = (r.center_at(s + 1.0) - c).angle()
	var np: Vector2 = c + Vector2(-sin(ta), cos(ta)) * k.rail_lat
	k.vel = (np - k.pos) / maxf(dt, 0.001)
	k.py = k.pos.y
	k.pos = np
	k.a = lerp_angle(k.a, ta, minf(1.0, 12.0 * dt))
	k.sp = v
	k.path = T
	k.hop = false
	k.hv = 0.0
	var gh: float = T.height_at(np, idx) + T.jump_h(s, k.rail_lat)
	k.phy = k.hy
	if k.rail_kind == RAIL_HELI:
		var u: float = clampf(1.0 - k.rail / maxf(0.01, k.rail_t0), 0.0, 1.0)
		k.hy = gh + HELI_H * sin(PI * u)
	elif T.GAP[idx]:
		k.hy = maxf(k.hy - 2.0 * dt, gh)   # über Lücken/Schluchten geradeaus weiter
	else:
		k.hy = gh
	var done: bool = k.rail <= 0.0
	if k.rail_kind == RAIL_KOMET and r.rank_order().find(k) <= k.rail_goal:
		done = true
	var hz := _hazard(T, s)
	if OS.get_environment("GADLOG") == "3" and fmod(k.rail, 0.5) < dt:
		print("RAIL %s kind=%d rest=%.1f platz=%d ziel=%d hz=%d gap=%s s=%.0f" % [k.nick, k.rail_kind, k.rail, r.rank_order().find(k), k.rail_goal, hz, T.GAP[idx], s])
	if hz == 2 and k.rail_kind != RAIL_HELI:
		done = true   # Looping/Röhre: dort gelten eigene Regeln, vorher aussteigen
	elif done and (hz >= 1 or T.GAP[idx]):
		# nicht vor einer Schanze, Kanone oder über einer Lücke absetzen: ein Stück weiter
		k.rail = 0.1
		k.rail_t0 = maxf(k.rail_t0, 0.3)
		k.rail_end = k.rail_s + 6.0
		done = false
	if done:
		end_rail(k)


## Was liegt auf den nächsten 45 m? 0 = nichts, 1 = Lücke, Schanze oder Kanone, 2 = Looping/Röhre
func _hazard(T: Track, s: float) -> int:
	var out := 0
	for d in [3.0, 12.0, 22.0, 33.0, 45.0]:
		var ia := T.idx_at(s + d)
		if ia < T.WARP.size() and T.WARP[ia] >= 0:
			return 2
		if T.GAP[ia] or (ia < T.JUMP.size() and T.JUMP[ia] > 0.0):
			out = 1
	for cn in T.cannons:
		if fposmod(float(cn[2]) - s, T.L) < 50.0:
			out = 1
	return out


func end_rail(k) -> void:
	if OS.get_environment("GADLOG") != "":
		print("GAD-ENDE %s Art %d nach %.1f s, jetzt Platz %d, s=%.0f rail_s=%.0f end=%.0f prog=%.0f" % [k.nick, k.rail_kind, k.rail_t0 - k.rail, r.rank_order().find(k) + 1, k.s, k.rail_s, k.rail_end, r._prog(k)])
	k.rail = 0.0
	k.rail_kind = 0
	k.sp = minf(k.sp, r.MAXSP * 1.1)
	k.vel = Vector2(cos(k.a), sin(k.a)) * k.sp
	k.ghost = maxf(k.ghost, 0.8)
	k.boost = maxf(k.boost, 0.5)
	r._ground(k)


func rams(k) -> bool:
	return k.star > 0.0 or (k.rail > 0.0 and k.rail_kind != RAIL_HELI)


# =====================================================================
#  Pro Simulationsschritt je Kart
# =====================================================================
func tick(k, dt: float) -> void:
	if k.star > 0.0:
		k.star -= dt
	if k.emp > 0.0:
		k.emp -= dt
		k.boost = 0.0
	if k.ram_cd > 0.0:
		k.ram_cd -= dt
	if k.armor_end > 0.0 and r._prog(k) >= k.armor_end:
		k.armor_end = -1.0
		r.say(k, "Panzerplatten sind ab", 1.0)
	if k.fever > 0.0:
		k.fever -= dt
		k.fever_cd -= dt
		if k.fever_cd <= 0.0 and not r.air(k) and k.sp > 12.0 and k.emp <= 0.0:
			var pth: Track = k.path
			var ahead := pth.idx_at(minf(k.bs + 14.0, pth.L) if not pth.closed else k.bs + 14.0)
			if absf(r.ad(pth.TA[ahead], pth.TA[k.ti])) > 0.22:
				k.boost = maxf(k.boost, 0.6)
				k.fever_cd = 0.9
				r.say(k, "Fieber-Turbo!", 0.5)
	if k.bomb > 0.0:
		k.bomb -= dt
		k.bomb_cd -= dt
		if k.done:
			k.bomb = 0.0
		elif k.bomb <= 0.0:
			_explode(k)


func _explode(k) -> void:
	r.burst(k.pos, k.y + 1.0, Color("ff7a2f"), 50)
	r.hit(k, 30.0, 1.4)
	r.say(k, "BUMM! Die Zeitbombe ist hochgegangen", 2.0)
	for q in r.karts:
		var d: float = q.pos.distance_to(k.pos)
		if q != k and d < 7.0 and absf(q.hy - k.hy) < 2.0 and not r.air(q):
			r.hit(q, 8.0, 0.4, (q.pos - k.pos).normalized() * 10.0)


## Kollision zweier Karts vor der normalen Rechnung. true = erledigt (normale Kollision überspringen)
func collide_pre(A, B) -> bool:
	if r.air(A) or r.air(B) or A.strand > 0.0 or B.strand > 0.0:
		return false
	if A.pos.distance_squared_to(B.pos) > 16.0 or absf(A.hy - B.hy) > 1.8:
		return false
	# Zeitbombe durch Rammen weitergeben
	if A.bomb > 0.0 and B.bomb <= 0.0 and A.bomb_cd <= 0.0 and B.ghost <= 0.0:
		_give_bomb(A, B, A.bomb)
	elif B.bomb > 0.0 and A.bomb <= 0.0 and B.bomb_cd <= 0.0 and A.ghost <= 0.0:
		_give_bomb(B, A, B.bomb)
	var ra := rams(A)
	var rb := rams(B)
	if not ra and not rb:
		return false
	if ra and rb:
		return true
	var big = A if ra else B
	var small = B if ra else A
	if small.ram_cd <= 0.0 and small.ghost <= 0.0:
		var away: Vector2 = (small.pos - big.pos).normalized() if small.pos.distance_to(big.pos) > 0.1 else Vector2(-sin(big.a), cos(big.a))
		r.hit(small, 8.0, 0.6, away * 14.0 + big.vel * 0.25)
		small.ram_cd = 1.0
		big.hits_dealt += 1
		r.burst((A.pos + B.pos) * 0.5, maxf(A.y, B.y) + 0.8, Color("ffd27a"), 14)
	return true


## Schaden abwehren (true = Treffer zählt nicht)
func blocks(k, knock: Vector2) -> bool:
	if k.star > 0.0 or k.rail > 0.0:
		return true
	if k.heck and knock.length() > 0.001 and knock.normalized().dot(Vector2(cos(k.a), sin(k.a))) > 0.3:
		k.heck = false
		r.burst(k.pos - Vector2(cos(k.a), sin(k.a)) * 2.4, k.y + 0.8, Color("8fd3ff"), 20)
		r.say(k, "Heckschild hat gehalten!", 1.2)
		return true
	return false


func dmg_scale(k) -> float:
	return 0.5 if k.armor_end > 0.0 and r._prog(k) < k.armor_end else 1.0


## Geschoss (Rakete, Jagdrakete) trifft k: Spiegel wirft es zurück, Köder fängt es ab.
## true = abgefangen, kein Treffer
func intercept(sh, k) -> bool:
	if k.mirror and sh.o != null and sh.o != k:
		k.mirror = false
		var back = sh.o
		sh.o = k
		if sh.kind == "jagd":
			sh.tgt = back
			sh.direct = true
			sh.t = 12.0
		else:
			sh.vel = -sh.vel
			sh.pos += sh.vel.normalized() * 3.0
		r.burst(k.pos, k.y + 1.2, Color("dfe8ff"), 20)
		r.say(k, "Gespiegelt!", 1.2)
		r.say(back, "Dein Geschoss kommt zurück!", 1.6)
		return true
	if k.decoy:
		k.decoy = false
		sh.t = 0.0
		r.burst(k.pos + Vector2(-sin(k.a), cos(k.a)) * 2.8, k.y + 0.8, Color("7ff0e6"), 24)
		r.say(k, "Köder hat abgelenkt!", 1.2)
		return true
	return false


# =====================================================================
#  Geschosse: Satellitenschlag und Riesenreifen. true = von hier bewegt
# =====================================================================
func shot_step(sh, dt: float) -> bool:
	if sh.kind == "sat":
		_sat_step(sh)
		return true
	if sh.kind == "reifen":
		_reifen_step(sh, dt)
		return true
	return false


func _sat_step(sh) -> void:
	var tg = sh.tgt
	if tg == null or tg.done:
		sh.t = 0.0
		return
	if sh.t > SAT_WARN:
		sh.pos = tg.pos
		sh.path = tg.path
		sh.ti = tg.ti
	elif not sh.direct:
		# Ziel festhalten, wo der Führende gleich sein wird: lenken oder bremsen weicht aus
		sh.direct = true
		sh.pos = tg.pos + tg.vel * SAT_WARN
		r.say(tg, "Ausweichen!", SAT_WARN)
	if sh.t <= 0.0:
		r.burst(sh.pos, tg.y + 1.0, Color("ff3a6a"), 60)
		for q in r.karts:
			if q.pos.distance_to(sh.pos) < SAT_R and not r.air(q) and absf(q.hy - tg.hy) < 3.0:
				if q.decoy:
					q.decoy = false
					r.say(q, "Köder hat den Satelliten abgelenkt", 1.4)
					continue
				r.hit(q, 22.0, 1.2)
				if sh.o != null and q != sh.o:
					sh.o.hits_dealt += 1


func _reifen_step(sh, dt: float) -> void:
	var pth: Track = sh.path
	sh.s -= REIFEN_SP * dt
	if pth.closed:
		sh.s = fposmod(sh.s, pth.L)
	elif sh.s < 0.0:
		sh.t = 0.0
		return
	var idx := pth.idx_at(sh.s)
	var old: Vector2 = sh.pos
	sh.pos = pth.point_at(sh.s) + pth.normal_at(idx) * sh.lat
	sh.ti = idx
	sh.vel = (sh.pos - old) / maxf(dt, 0.001)
	for q in r.karts:
		if q == sh.o or q.ram_cd > 0.0 or q.ghost > 0.0 or r.air(q) or q.pos.distance_to(sh.pos) > 2.6:
			continue
		r.hit(q, 15.0, 0.9, sh.vel.normalized() * 9.0)
		q.ram_cd = 1.0
		sh.hits += 1
		if sh.o != null:
			sh.o.hits_dealt += 1
		r.burst(sh.pos, q.y + 1.0, Color("ffb347"), 16)
		if sh.hits >= 3:
			sh.t = 0.0
			break


# =====================================================================
#  KI
# =====================================================================
func ai_use(k, curv: float) -> bool:
	match k.item:
		"komet", "taxi", "heli":
			return k.item_t > 1.0 and not k.path.is_pit and not k.in_pit and k.rail <= 0.0
		"fieber":
			return k.item_t > 1.0 and curv > 0.2
		"boxpass", "panzer", "heck", "spiegel", "koeder", "doppel":
			return k.item_t > 0.8
		"schlauch":
			return k.item_t > 1.0 and (k.fuel < 80.0 or k.item_t > 6.0) and _victim_ahead(k, 200.0) != null
		"emp":
			for q in r.karts:
				var d: float = r._prog(q) - r._prog(k)
				if q != k and d > 0.0 and d < EMP_RANGE * 0.8:
					return k.item_t > 0.8
			return k.item_t > 10.0
		"sat", "blitzer":
			return k.item_t > 1.0 and r.rank_order()[0] != k
		"fakebox", "reifen":
			for q in r.karts:
				if q != k and q.pos.distance_to(k.pos) < 28.0 and absf(r.ad((q.pos - k.pos).angle(), k.a)) > 2.4:
					return true
			return k.item_t > 7.0
		"blase":
			for sh in r.shots:
				if sh.o != k and sh.pos.distance_to(k.pos) < 35.0:
					return true
			return k.item_t > 5.0
		"bombe":
			for q in r.karts:
				if q != k and q.pos.distance_to(k.pos) < 40.0:
					return k.item_t > 0.8
			return k.item_t > 6.0
	return false


## KI mit Zeitbombe: auf den nächsten Gegner zulenken, um sie loszuwerden
func ai_bomb_steer(k, o: Dictionary) -> void:
	if k.bomb <= 0.0 or k.bomb_cd > 0.0:
		return
	var best = null
	var bd := 30.0
	for q in r.karts:
		if q == k or q.done or q.bomb > 0.0:
			continue
		var d: float = q.pos.distance_to(k.pos)
		if d < bd and absf(r.ad((q.pos - k.pos).angle(), k.a)) < 0.9:
			bd = d
			best = q
	if best != null:
		o["st"] = clampf(r.ad((best.pos - k.pos).angle(), k.a) * 2.6, -1.0, 1.0)
		o["th"] = 1.0
		o["br"] = 0.0


# =====================================================================
#  Optik am Auto (Platzhalter aus einfachen Formen)
# =====================================================================
func build_fx(k, root: Node3D) -> void:
	var fx := {}
	# Köder: durchscheinendes Doppel neben dem Auto
	var dm: StandardMaterial3D = r.mat(Color(0.5, 1.0, 0.95, 0.35), 0.2, 0.0, 1.5)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var decoy := Node3D.new()
	decoy.add_child(r.mesh_inst(r._box(4.2, 0.9, 1.9), dm, Vector3(0, 0.6, 0)))
	decoy.add_child(r.mesh_inst(r._box(2.0, 0.6, 1.6), dm, Vector3(-0.3, 1.3, 0)))
	decoy.position = Vector3(0, 0, 2.9)
	fx["decoy"] = decoy
	# Heckschild: Platte hinten
	var hm: StandardMaterial3D = r.mat(Color(0.55, 0.85, 1.0, 0.55), 0.2, 0.0, 3.0)
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var heck := Node3D.new()
	heck.add_child(r.mesh_inst(r._box(0.08, 0.16, 2.1), hm, Vector3(-2.45, 0.35, 0)))   # leuchtende Leiste am Heck
	heck.add_child(r.mesh_inst(r._box(0.08, 0.16, 2.1), hm, Vector3(-2.45, 0.75, 0)))
	fx["heck"] = heck
	# Spiegel: drehende Scheibe über dem Dach
	var sm: StandardMaterial3D = r.mat(Color("e8eef8"), 0.05, 1.0, 0.4)
	var mir: MeshInstance3D = r.mesh_inst(r._cyl(0.7, 0.7, 0.05), sm, Vector3(0, 2.1, 0))
	mir.rotation.x = PI / 2.0
	var mir_p := Node3D.new()
	mir_p.add_child(mir)
	fx["mirror"] = mir_p
	# Taxi-Schild
	var tx := Node3D.new()
	tx.add_child(r.mesh_inst(r._box(0.9, 0.35, 0.5), r.mat(Color("ffd21f"), 0.4, 0.0, 1.5), Vector3(0, 1.75, 0)))
	var tl := Label3D.new()
	tl.text = "TAXI"
	tl.font_size = 64
	tl.pixel_size = 0.006
	tl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tl.modulate = Color("1a1a1a")
	tl.outline_modulate = Color("ffd21f")
	tl.outline_size = 12
	tl.position = Vector3(0, 2.25, 0)
	tx.add_child(tl)
	fx["taxi"] = tx
	# Komet: glühende Hülle
	var km: StandardMaterial3D = r.mat(Color(1.0, 0.75, 0.3, 0.4), 0.1, 0.0, 4.0)
	km.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var kom: MeshInstance3D = r.mesh_inst(r._sphere(2.4), km, Vector3(0.3, 0.8, 0))
	kom.scale = Vector3(1.6, 0.9, 1.0)
	fx["komet"] = kom
	# Heli: Rotor über dem Auto
	var heli := Node3D.new()
	heli.position = Vector3(0, 3.2, 0)
	heli.add_child(r.mesh_inst(r._cyl(0.08, 0.08, 1.6), r.mat(Color("333840"), 0.6, 0.5), Vector3(0, -0.8, 0)))
	var rot := Node3D.new()
	rot.add_child(r.mesh_inst(r._box(7.0, 0.06, 0.3), r.mat(Color("22262c"), 0.5, 0.4)))
	rot.add_child(r.mesh_inst(r._box(0.3, 0.06, 7.0), r.mat(Color("22262c"), 0.5, 0.4)))
	heli.add_child(rot)
	fx["heli"] = heli
	fx["rotor"] = rot
	# Zeitbombe: schwarze Kugel mit rotem Licht auf dem Dach
	var bomb := Node3D.new()
	bomb.position = Vector3(-0.3, 1.9, 0)
	bomb.add_child(r.mesh_inst(r._sphere(0.45), r.mat(Color("15161a"), 0.4, 0.3)))
	var bl: MeshInstance3D = r.mesh_inst(r._sphere(0.14), r.mat(Color("ff2f2f"), 0.3, 0.0, 5.0), Vector3(0, 0.45, 0))
	bomb.add_child(bl)
	fx["bomb"] = bomb
	fx["bomb_l"] = bl
	# EMP: blaue Funken
	var emp := CPUParticles3D.new()
	emp.amount = 16
	emp.lifetime = 0.4
	emp.mesh = r._sphere(0.06)
	emp.material_override = r.mat(Color("6fb8ff"), 0.3, 0.0, 5.0)
	emp.spread = 180.0
	emp.initial_velocity_min = 2.0
	emp.initial_velocity_max = 4.0
	emp.gravity = Vector3.ZERO
	emp.position = Vector3(0, 1.0, 0)
	emp.emitting = false
	fx["emp"] = emp
	# Panzerplatten: Metallplatten an den Seiten
	var pm: StandardMaterial3D = r.mat(Color("8a9099"), 0.35, 0.9)
	var arm := Node3D.new()
	arm.add_child(r.mesh_inst(r._box(3.0, 0.5, 0.08), pm, Vector3(0, 0.6, 1.02)))
	arm.add_child(r.mesh_inst(r._box(3.0, 0.5, 0.08), pm, Vector3(0, 0.6, -1.02)))
	fx["armor"] = arm
	for key in ["decoy", "heck", "mirror", "taxi", "komet", "heli", "bomb", "emp", "armor"]:
		fx[key].visible = false
		root.add_child(fx[key])
	k.fx = fx


func update_fx(k, tt: float, delta: float) -> void:
	var fx: Dictionary = k.fx
	if fx.is_empty():
		return
	fx["decoy"].visible = k.decoy
	if k.decoy:
		fx["decoy"].position.y = 0.15 * sin(tt * 3.0)
	fx["heck"].visible = k.heck
	fx["mirror"].visible = k.mirror
	if k.mirror:
		fx["mirror"].rotation.y += delta * 4.0
	var on_rail: bool = k.rail > 0.0
	fx["taxi"].visible = on_rail and k.rail_kind == RAIL_TAXI
	fx["komet"].visible = on_rail and k.rail_kind == RAIL_KOMET
	if fx["komet"].visible:
		fx["komet"].scale = Vector3(1.6, 0.9, 1.0) * (1.0 + 0.08 * sin(tt * 30.0))
	fx["heli"].visible = on_rail and k.rail_kind == RAIL_HELI
	if fx["heli"].visible:
		fx["rotor"].rotation.y += delta * 30.0
	fx["bomb"].visible = k.bomb > 0.0
	if k.bomb > 0.0:
		var rate: float = 2.0 + 10.0 * clampf(1.0 - k.bomb / BOMB_T, 0.0, 1.0)
		fx["bomb_l"].visible = fmod(tt * rate, 1.0) < 0.5
	fx["emp"].emitting = k.emp > 0.0
	fx["armor"].visible = k.armor_end > 0.0 and r._prog(k) < k.armor_end


## Badges im HUD: [[Text, Farbe], …]
func badges(k) -> Array:
	var out := []
	if k.box_pass:
		out.append([BADGES["box_pass"], r.ITEM_COLS["boxpass"]])
	if k.armor_end > 0.0 and r._prog(k) < k.armor_end:
		var rest: int = clampi(roundi((k.armor_end - r._prog(k)) / r.T.L * 100.0), 0, 100)
		out.append(["%s %d %%" % [BADGES["armor"], rest], r.ITEM_COLS["panzer"]])
	if k.dbl:
		out.append([BADGES["dbl"], r.ITEM_COLS["doppel"]])
	if k.item2 != "":
		out.append(["2.: " + str(r.ITEM_NAMES.get(k.item2, k.item2)).to_upper(), r.ITEM_COLS.get(k.item2, Color.WHITE)])
	if k.heck:
		out.append([BADGES["heck"], r.ITEM_COLS["heck"]])
	if k.mirror:
		out.append([BADGES["mirror"], r.ITEM_COLS["spiegel"]])
	if k.decoy:
		out.append([BADGES["decoy"], r.ITEM_COLS["koeder"]])
	if k.bomb > 0.0:
		out.append(["ZEITBOMBE %d s" % ceili(k.bomb), Color("ff5a3c")])
	if k.emp > 0.0:
		out.append(["EMP %d s" % ceili(k.emp), Color("6fb8ff")])
	if k.star > 0.0:
		out.append(["SCHUTZBLASE %d s" % ceili(k.star), r.ITEM_COLS["blase"]])
	if k.fever > 0.0:
		out.append(["FIEBER %d s" % ceili(k.fever), r.ITEM_COLS["fieber"]])
	return out
