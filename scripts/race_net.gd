class_name RaceNet
extends Node
## Online-Teil des Rennens (gehört zu race.gd, nur aktiv bei Game.is_online()).
##
## Host:   rechnet das Rennen wie offline, nimmt die Eingaben der Mitspieler aus Net.inputs
##         und schickt 30-mal pro Sekunde einen Zustand (Snapshot) an alle.
## Client: rechnet nicht selbst, sondern schickt seine Eingaben und zeigt den neuesten Snapshot,
##         um die seitdem vergangene Zeit vorausgerechnet. Das gilt für ALLE Autos gleich (23.12.):
##         vorher liefen die Mitspieler 80 ms hinter dem eigenen Auto her (bei 130 km/h rund 3 m daneben)
##         und blieben stehen, sobald ein paar Pakete zu spät kamen.

const SNAP_HZ := 60.0        # 19.12.: 60 statt 30 (weniger Verzögerung, flüssiger übers Internet)
const AHEAD := 0.25          # Autos und Verkehr höchstens so weit vorausrechnen (s), danach stehen sie
const CLK_FENSTER := 0.5     # Uhrenabgleich: Länge eines Zeitfensters (s), es zählen die letzten zwei
const CLK_NACH := 0.2        # Uhrenabgleich: höchstens so schnell nachgeben (s je s)
const KORR_WEG := 14.0       # so schnell verschwindet eine Korrektur (1/s, ca. 0,15 s)
const KORR_MAX := 6.0        # größere Abweichung (m) = Neustart/Teleport: direkt setzen
const INPUT_EVERY := 2       # Eingabe jede 2. Physik-Runde senden (60 Hz)
const USE_HOLD := 3          # Gadget-Druck so viele Sendungen lang halten (geht nicht verloren)
const VER := 3               # 2: Verkehr im Snapshot, 3: neue Gadgets (20.12.)

## Fließkomma-Felder je Kart (nach pos/vel/Pfad)
const KF := ["a", "hy", "hv", "sp", "s", "bs", "lat", "fuel", "dmg", "boost", "shield", "spin", "spin_dir",
	"drift_t", "drift_dir", "steer", "slip", "fly", "fly_off", "fly_h0", "fall", "air_t", "ghost", "strand",
	"roll", "slip_t", "wrong_t", "box_hold", "ftime", "penalty", "best", "last", "msg_t", "wroll", "fog",
	"slow", "pit_t", "magnet", "mag_fx", "lap_start", "qtime",
	"rail", "rail_t0", "star", "fever", "emp", "frozen", "bomb", "armor_end"]
## Ganzzahl-Felder
const KI := ["place", "lap", "ti", "stops", "item_n", "item_max", "fly_c", "strands", "falls", "rail_kind"]
## Ja/Nein-Felder (als Bits)
const KB := ["drift", "hop", "done", "box_short", "wet", "in_pit", "hold", "off", "off_soft", "aim_back", "ai",
	"box_pass", "heck", "mirror", "decoy", "dbl"]
const STATES := ["loading", "wait", "preview", "count", "race", "qdone", "done", "ceremony"]
## Zähler für Herausforderungen (Ganzzahl, nach KI)
const KX := ["hits_dealt", "ghits", "pickups", "branches"]

var race   # race.gd
var host := false
var snap_acc := 0.0
var tick := 0
var seq := 0
var use_hold := 0
var box_prev := false
var buf: Array = []          # Client: empfangene Zustände (alt -> neu)
var last_rx := 0.0           # Client: Zeit des letzten Snapshots (für Verbindungsabbruch)
var rx_frames := 0           # Client: Bildnummer des letzten Snapshots (eigene Ruckler zählen nicht als Abbruch)
var prev_dmg := {}           # Client: Schaden je Kart (Aufprall-Geräusch, Rumble)
var prev_spin := {}
var traffic_synced := false  # Client: Host schickt den Verkehr mit
var shown := {}              # Client: je Kart zuletzt gezeigter Stand und Korrektur, die weich abgebaut wird
var shown_ht := -1.0         # Client: Snapshot, aus dem die Karts zuletzt gesetzt wurden
var clk_off := 1e9           # Client: (Ankunftszeit - Host-Zeit), Minimum der letzten Sekunde
var clk_a := 1e9             # Minimum im laufenden / im vorigen Zeitfenster
var clk_b := 1e9
var clk_t := 0.0
var own_korr := 0.0          # nur Tests: größte Korrektur seit letzter Ausgabe (m)
var perf_t := 0.0            # Server: Messwerte fürs Protokoll
var perf_n := 0
var perf_max := 0.0
var perf_sum := 0.0
var perf_bytes := 0
var shot_nodes := {}         # Client: nid -> Node3D
var oil_nodes := {}
var trap_state: PackedByteArray = PackedByteArray()
var was_done := false


func setup(r, is_host: bool) -> void:
	race = r
	host = is_host
	if not host:
		Net.snapshot.connect(_on_snapshot)


# =====================================================================
#  Host
# =====================================================================
func host_tick(dt: float) -> void:
	snap_acc += dt
	if snap_acc >= 1.0 / SNAP_HZ:
		snap_acc = fmod(snap_acc, 1.0 / SNAP_HZ)
		if multiplayer.get_peers().size() > 0:
			var pk := pack()
			perf_bytes = maxi(perf_bytes, pk.size())
			if OS.get_environment("NETLOG") != "" and tick % 300 == 0:
				print("NET Snapshot-Größe %d Bytes" % pk.size())
			tick += 1
			Net.send_snapshot(pk)
		race.fx_out.clear()


## Eingabe eines Mitspielers (oder neutral, wenn noch nichts da ist)
static func remote_in(peer: int) -> Dictionary:
	var e: Dictionary = Net.inputs.get(peer, {})
	var inp: Dictionary = e.get("inp", {})
	return {"st": float(inp.get("st", 0.0)), "th": float(inp.get("th", 0.0)), "br": float(inp.get("br", 0.0)),
		"use": bool(inp.get("use", false)), "dr": bool(inp.get("dr", false)), "back": bool(inp.get("back", false)),
		"box": bool(inp.get("box", false))}


func _path_id(pth) -> int:
	return race.all_paths.find(pth)


func pack() -> PackedByteArray:
	var r = race
	# Zeitstempel aus gerechneten Schritten statt der Uhr: der Server rechnet je Bild mal 1, mal 3 Schritte,
	# mit der Uhr passten Zeit und Weg nicht zusammen (Zittern beim Vorausrechnen)
	var ms := Engine.get_physics_frames() * 1000.0 / Engine.physics_ticks_per_second
	var head := [VER, ms, STATES.find(r.state), 1 if r.phase == "quali" else 0, r.count, r.t, r.fin, r.res_t, r.laps, r.end_t, r.quali_wait]
	var kf := PackedFloat32Array()
	var strs := []
	for k in r.karts:
		kf.append(k.pos.x)
		kf.append(k.pos.y)
		kf.append(k.vel.x)
		kf.append(k.vel.y)
		kf.append(_path_id(k.path))
		kf.append(k.magnet_tgt.i if k.magnet_tgt != null else -1)
		for f in KF:
			kf.append(float(k.get(f)))
		for f in KI + KX:
			kf.append(float(k.get(f)))
		var bits := 0
		for j in KB.size():
			if k.get(KB[j]):
				bits |= 1 << j
		kf.append(bits)
		strs.append([k.item, k.msg if k.msg_t > 0.0 else "", k.box_why, k.item2])
	var sh := []
	for s in r.shots:
		sh.append([s.nid, s.kind, s.pos.x, s.pos.y, s.ti, _path_id(s.path)])
	var oi := []
	for o in r.oils:
		oi.append([o.nid, o.kind, o.pos.x, o.pos.y, o.y, o.a])
	var bx := PackedByteArray()
	bx.resize(r.boxes.size())
	for i in r.boxes.size():
		bx[i] = 1 if r.boxes[i].cd > 0.0 else 0
	var tr := PackedByteArray()
	if r.obst != null:
		for t in r.obst.traps:
			tr.append(["ready", "falling", "down"].find(t.state))
	var tf: PackedFloat32Array = r.traffic.net_state() if r.traffic != null else PackedFloat32Array()
	var data := [head, kf, strs, sh, oi, bx, tr, r.fx_out.duplicate(), tf]
	var raw := var_to_bytes(data)
	var out := PackedByteArray()
	out.resize(4)
	out.encode_u32(0, raw.size())
	out.append_array(raw.compress(FileAccess.COMPRESSION_ZSTD))
	return out


# =====================================================================
#  Client
# =====================================================================
func _on_snapshot(data: PackedByteArray) -> void:
	if data.size() < 5:
		return
	var n := data.decode_u32(0)
	var raw := data.slice(4).decompress(n, FileAccess.COMPRESSION_ZSTD)
	var d = bytes_to_var(raw)
	if not (d is Array) or d.size() < 9 or int(d[0][0]) != VER:
		return
	var ht := float(d[0][1]) / 1000.0
	if not buf.is_empty() and ht <= buf[-1]["ht"]:
		return
	buf.append({"ht": ht, "d": d})
	while buf.size() > 12:
		buf.pop_front()
	last_rx = Time.get_ticks_msec() / 1000.0
	# Uhrenabstand Host -> hier: kleinster Wert = Paket mit der geringsten Laufzeit. Damit hängt das
	# Vorausrechnen nicht davon ab, wie unregelmäßig die Pakete ankommen (Schwankung im Internet).
	# Nur die letzte Sekunde zählt: hängt der Server kurz, geht seine Uhr danach nach, und mit einem
	# alten Minimum würden alle Autos dauerhaft zu weit vorausgerechnet.
	var off := last_rx - ht
	if last_rx - clk_t > CLK_FENSTER:
		clk_t = last_rx
		clk_b = clk_a
		clk_a = off
	clk_a = minf(clk_a, off)
	clk_off = minf(clk_off, off)
	rx_frames = Engine.get_process_frames()
	# Effekte sofort zeigen (nicht erst nach dem Puffer)
	for fx in d[7]:
		race.play_fx(fx)


## Client: Eingabe senden (aus _physics_process)
func client_tick(_dt: float) -> void:
	if not Net.active:
		return
	tick += 1
	var inp: Dictionary = race.player_in()
	if OS.get_environment("NETFAKEINPUT") != "":
		# nur Tests: Vollgas, leicht der Strecke nach lenken, jede Sekunde Gadget drücken
		var k = race.me
		var ta: float = k.path.TA[k.ti]
		inp["th"] = 1.0
		inp["st"] = clampf(race.ad(ta, k.a) * 2.0 - k.path.lateral(k.pos, k.ti) * 0.08, -1.0, 1.0)
		inp["use"] = fmod(race.t, 1.0) < 0.1
	if inp["use"] and use_hold <= 0 and not race.me.prev_use:
		use_hold = USE_HOLD
	race.me.prev_use = inp["use"]
	if tick % INPUT_EVERY != 0:
		return
	if use_hold > 0:
		inp["use"] = true
		use_hold -= 1
	elif not inp["use"]:
		inp["use"] = false
	seq += 1
	Net.send_input(seq, inp)


## Client: Zustand für das aktuelle Bild anwenden (aus _process, vor dem Zeichnen)
func client_apply(delta: float) -> void:
	if buf.is_empty():
		return
	var newest: Dictionary = buf[-1]
	var d: Array = newest["d"]
	var now := Time.get_ticks_msec() / 1000.0
	# nach oben zügig, aber ohne Sprung nachziehen
	clk_off = move_toward(clk_off, maxf(clk_off, minf(clk_a, clk_b)), delta * CLK_NACH)
	var age := clampf(now - (float(newest["ht"]) + clk_off), 0.0, AHEAD)
	_apply_global(d, age)
	_apply_karts(d, age, delta)
	_apply_objects(d)
	# Verkehr: gleiche Zeit wie die Autos (keine Geisterautos)
	if race.traffic != null:
		traffic_synced = true
		race.traffic.net_apply(d[8], age, race.state == "race")


func _apply_global(d: Array, age: float) -> void:
	var h: Array = d[0]
	var st: String = STATES[clampi(int(h[2]), 0, STATES.size() - 1)]
	var r = race
	if r.state in ["loading", "preview"]:
		return   # erst fertig laden; der Host wartet so lange
	var ph := "quali" if int(h[3]) == 1 else "race"
	if ph != r.phase:
		r.client_phase(ph)
	if st != r.state:
		r.client_state(st)
	r.count = float(h[4])
	r.t = float(h[5]) + (age if st == "race" else 0.0)
	r.fin = int(h[6])
	r.res_t = float(h[7])
	r.laps = int(h[8])
	r.end_t = float(h[9])
	r.quali_wait = float(h[10])


## Alle Autos: neuester Zustand, um age vorausgerechnet. Kommt ein neuer Zustand an, springt das Auto
## nicht, sondern der Unterschied zum bisher gezeigten Weg wird über ca. 0,15 s weich abgebaut.
func _apply_karts(d: Array, age: float, delta: float) -> void:
	var r = race
	var src: PackedFloat32Array = d[1]
	var per := 6 + KF.size() + KI.size() + KX.size() + 1
	if src.size() != per * r.karts.size():
		return
	# Tempo aus den letzten beiden Zuständen (stimmt auch auf Schienen, im Flug und beim Schleudern)
	var old: PackedFloat32Array = src
	var gap := 0.0
	if buf.size() > 1:
		gap = float(buf[-1]["ht"]) - float(buf[-2]["ht"])
		old = buf[-2]["d"][1]
	var known := gap > 0.001 and gap < 0.12 and old.size() == src.size()
	var fresh: bool = buf[-1]["ht"] != shown_ht
	shown_ht = buf[-1]["ht"]
	var dec := exp(-delta * KORR_WEG)
	for k in r.karts:
		var o: int = k.i * per
		var p := Vector2(src[o], src[o + 1])
		var ang := src[o + 6]
		var hy := src[o + 7]
		var v := Vector2(src[o + 2], src[o + 3])
		var va := 0.0
		var vh := 0.0
		if known:
			var step := p - Vector2(old[o], old[o + 1])
			if step.length() < 100.0 * gap + 0.5:
				v = step / gap
				va = clampf(wrapf(ang - old[o + 6], -PI, PI) / gap, -12.0, 12.0)
				vh = clampf((hy - old[o + 7]) / gap, -25.0, 25.0)
			else:
				v = Vector2.ZERO   # gerade neu aufgesetzt
		p += v * age
		ang += va * age
		hy += vh * age
		var e: Dictionary = shown.get(k.i, {})
		if e.is_empty():
			e = {"p": p, "a": ang, "h": hy, "op": Vector2.ZERO, "oa": 0.0, "oh": 0.0}
			shown[k.i] = e
		elif fresh:
			# wo das Auto ohne neuen Zustand jetzt wäre (letztes Bild + Bewegung seitdem)
			var op: Vector2 = e["p"] + v * delta - p
			if op.length() < KORR_MAX:
				e["op"] = op
				e["oa"] = wrapf(float(e["a"]) + va * delta - ang, -PI, PI)
				e["oh"] = clampf(float(e["h"]) + vh * delta - hy, -1.0, 1.0)
			else:
				e["op"] = Vector2.ZERO
				e["oa"] = 0.0
				e["oh"] = 0.0
		if k == r.me:
			own_korr = maxf(own_korr, e["op"].length())
		e["op"] *= dec
		e["oa"] *= dec
		e["oh"] *= dec
		p += e["op"]
		ang += e["oa"]
		hy += e["oh"]
		e["p"] = p
		e["a"] = ang
		e["h"] = hy
		# Felder übernehmen
		var j := o + 6
		for f in KF:
			k.set(f, src[j])
			j += 1
		for f in KI + KX:
			k.set(f, int(src[j]))
			j += 1
		var bits := int(src[j])
		for q in KB.size():
			k.set(KB[q], (bits >> q) & 1 == 1)
		k.vel = Vector2(src[o + 2], src[o + 3])
		var pid := int(src[o + 4])
		if pid >= 0 and pid < r.all_paths.size():
			k.path = r.all_paths[pid]
		var mt := int(src[o + 5])
		k.magnet_tgt = r.karts[mt] if mt >= 0 and mt < r.karts.size() else null
		k.pos = p
		k.a = ang
		k.hy = hy
		k.ti = clampi(k.ti, 0, k.path.N - 1)
		var st: Array = d[2][k.i]
		k.item = st[0]
		k.msg = st[1]
		k.box_why = st[2]
		k.item2 = st[3] if st.size() > 3 else ""
		# Aufprall: Geräusch und Rumble aus dem Schadenssprung
		var pd: float = prev_dmg.get(k.i, k.dmg)
		if k.dmg > pd + 2.5 and r.sfx != null:
			r.sfx.impact(k, k.dmg - pd)
			if k == r.me:
				Game.rumble(0.5, 0.9, 0.25)
		prev_dmg[k.i] = k.dmg
		if k == r.me and k.spin > 0.0 and prev_spin.get(k.i, 0.0) <= 0.0:
			Game.rumble(0.4, 0.7, 0.3)
		prev_spin[k.i] = k.spin
	if r.me.done and not was_done:
		was_done = true
		r.client_finished()


func _apply_objects(d: Array) -> void:
	var r = race
	# Raketen
	var seen := {}
	for s in d[3]:
		var nid: int = s[0]
		seen[nid] = true
		var nd: Node3D = shot_nodes.get(nid)
		if nd == null:
			nd = r.make_shot_node(str(s[1]))
			r.add_child(nd)
			shot_nodes[nid] = nd
		var pth = r.all_paths[clampi(int(s[5]), 0, r.all_paths.size() - 1)]
		var p := Vector2(s[2], s[3])
		var target := Vector3(p.x, pth.height_at(p, clampi(int(s[4]), 0, pth.N - 1)) + 0.7, p.y)
		nd.position = nd.position.lerp(target, 0.5) if nd.position.distance_to(target) < 8.0 else target
	for nid in shot_nodes.keys():
		if not seen.has(nid):
			shot_nodes[nid].queue_free()
			shot_nodes.erase(nid)
	# Öl, Minen, Nagelbänder, Nebel
	seen.clear()
	for o in d[4]:
		var nid: int = o[0]
		seen[nid] = true
		if not oil_nodes.has(nid):
			var nd: Node3D = r.oil_node(str(o[1]), Vector2(o[2], o[3]), float(o[4]), float(o[5]))
			r.add_child(nd)
			oil_nodes[nid] = nd
	for nid in oil_nodes.keys():
		if not seen.has(nid):
			oil_nodes[nid].queue_free()
			oil_nodes.erase(nid)
	# Geschenkboxen
	var bx: PackedByteArray = d[5]
	for i in mini(bx.size(), r.boxes.size()):
		r.boxes[i].cd = 1.0 if bx[i] == 1 else 0.0
	# Fallen
	var tr: PackedByteArray = d[6]
	if r.obst != null:
		for i in mini(tr.size(), r.obst.traps.size()):
			var t = r.obst.traps[i]
			var ns: String = ["ready", "falling", "down"][clampi(tr[i], 0, 2)]
			if ns != t.state:
				if ns == "falling" and t.model != null and t.model.has_method("trigger"):
					t.model.trigger()
				elif ns == "ready" and t.model != null and t.model.has_method("reset"):
					t.model.reset()
				t.state = ns
				t.t = 0.0


## Server: alle 10 s Messwerte ins Protokoll (Bildzeit, Snapshot-Größe), zum Finden von Rucklern
func perf_tick(dt: float) -> void:
	perf_t += dt
	var ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	perf_sum += ms
	perf_n += 1
	perf_max = maxf(perf_max, ms)
	if perf_t >= 10.0:
		print("SERVER Leistung: %d FPS, Rechenzeit Ø %.1f ms / max %.1f ms, Snapshot max %d Bytes, %d Spieler, Zustand %s" % [
			Engine.get_frames_per_second(), perf_sum / maxi(perf_n, 1), perf_max, perf_bytes, multiplayer.get_peers().size(), race.state])
		perf_t = 0.0
		perf_n = 0
		perf_max = 0.0
		perf_sum = 0.0
		perf_bytes = 0


## Client: keine Daten mehr vom Host?
func host_silent() -> bool:
	return last_rx > 0.0 and Time.get_ticks_msec() / 1000.0 - last_rx > 20.0 and Engine.get_process_frames() - rx_frames > 300
