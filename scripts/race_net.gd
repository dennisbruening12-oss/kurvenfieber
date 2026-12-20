class_name RaceNet
extends Node
## Online-Teil des Rennens (gehört zu race.gd, nur aktiv bei Game.is_online()).
##
## Host:   rechnet das Rennen wie offline, nimmt die Eingaben der Mitspieler aus Net.inputs
##         und schickt 30-mal pro Sekunde einen Zustand (Snapshot) an alle.
## Client: rechnet nicht selbst, sondern schickt seine Eingaben und zeigt die Snapshots
##         mit ca. 100 ms Puffer an (flüssig zwischen zwei Zuständen interpoliert).
##         Das eigene Auto wird aus dem neuesten Zustand vorausgerechnet (weniger Verzögerung).

const SNAP_HZ := 60.0        # 19.12.: 60 statt 30 (weniger Verzögerung, flüssiger übers Internet)
const DELAY := 0.08          # Interpolationspuffer der Clients (s)
const OWN_AHEAD := 0.15      # eigenes Auto höchstens so weit vorausrechnen (s)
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
var rt := -1.0               # Client: Darstellungszeit (Host-Uhr)
var last_rx := 0.0           # Client: Zeit des letzten Snapshots (für Verbindungsabbruch)
var rx_frames := 0           # Client: Bildnummer des letzten Snapshots (eigene Ruckler zählen nicht als Abbruch)
var prev_dmg := {}           # Client: Schaden je Kart (Aufprall-Geräusch, Rumble)
var prev_spin := {}
var traffic_synced := false  # Client: Host schickt den Verkehr mit
var own_off := Vector2.ZERO  # Client: Korrektur des eigenen Autos, wird weich abgebaut
var own_off_a := 0.0
var own_ht := -1.0           # Client: Snapshot, aus dem das eigene Auto zuletzt gesetzt wurde
var clk_off := 1e9           # Client: (Ankunftszeit - Host-Zeit), Minimum
var own_korr := 0.0          # nur Tests: größte Korrektur seit letzter Ausgabe (m)
var own_prev := Vector2.ZERO
var own_prev_a := 0.0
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
	var head := [VER, Time.get_ticks_msec(), STATES.find(r.state), 1 if r.phase == "quali" else 0, r.count, r.t, r.fin, r.res_t, r.laps, r.end_t, r.quali_wait]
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
	var off := last_rx - ht
	clk_off = off if clk_off > 1e8 or off < clk_off else clk_off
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
	var newest: float = buf[-1]["ht"]
	var target := newest - DELAY
	if rt < 0.0 or absf(rt - target) > 0.35:
		rt = target
	else:
		rt += delta
		rt += (target - rt) * 0.06
	# zwei Zustände um rt suchen
	var a: Dictionary = buf[0]
	var b: Dictionary = buf[0]
	for i in buf.size():
		if buf[i]["ht"] <= rt:
			a = buf[i]
			b = buf[mini(i + 1, buf.size() - 1)]
	var span: float = b["ht"] - a["ht"]
	var u := clampf((rt - a["ht"]) / span, 0.0, 1.0) if span > 0.0001 else 0.0
	_apply_global(a["d"], b["d"], u, rt - a["ht"])
	var now := Time.get_ticks_msec() / 1000.0
	clk_off += delta * 0.002   # langsam nachgeben, falls sich die Laufzeit dauerhaft ändert
	var age := now - (newest + clk_off)
	_apply_karts(a["d"], b["d"], u, buf[-1]["d"], age, delta)
	_apply_objects(b["d"])
	# Verkehr: neuester Stand, so weit vorausgerechnet wie das eigene Auto (gleiche Zeit, keine Geisterautos)
	if race.traffic != null:
		traffic_synced = true
		race.traffic.net_apply(buf[-1]["d"][8], clampf(age, 0.0, OWN_AHEAD), race.state == "race")


func _apply_global(da: Array, db: Array, u: float, since: float) -> void:
	var h: Array = db[0]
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
	var ta: float = float(da[0][5])
	r.t = ta + (since if st == "race" else 0.0)
	r.fin = int(h[6])
	r.res_t = float(h[7])
	r.laps = int(h[8])
	r.end_t = float(h[9])
	r.quali_wait = float(h[10])


func _apply_karts(da: Array, db: Array, u: float, dn: Array, age: float, delta: float) -> void:
	var r = race
	var fa: PackedFloat32Array = da[1]
	var fb: PackedFloat32Array = db[1]
	var fn: PackedFloat32Array = dn[1]
	var per := 6 + KF.size() + KI.size() + KX.size() + 1
	if fb.size() != per * r.karts.size() or fa.size() != fb.size():
		return
	for k in r.karts:
		var o: int = k.i * per
		var src: PackedFloat32Array = fb
		var pa := Vector2(fa[o], fa[o + 1])
		var pb := Vector2(fb[o], fb[o + 1])
		var aa := fa[o + 6]
		var ab := fb[o + 6]
		if k == r.me:
			# eigenes Auto: neuester Zustand, vorausgerechnet. Kommt ein neuer Zustand an, springt das
			# Auto nicht, sondern der Unterschied wird über ca. 0,15 s weich abgebaut (19.12.).
			src = fn
			pb = Vector2(fn[o], fn[o + 1]) + Vector2(fn[o + 2], fn[o + 3]) * clampf(age, 0.0, OWN_AHEAD)
			ab = fn[o + 6]
			var nh: float = buf[-1]["ht"]
			if nh != own_ht:
				# wo das Auto ohne neuen Zustand jetzt wäre (letztes Bild + Bewegung seitdem)
				var exp_pos := own_prev + Vector2(fn[o + 2], fn[o + 3]) * delta
				if own_ht >= 0.0 and exp_pos.distance_squared_to(pb) < 36.0:
					own_off = exp_pos - pb
					own_off_a = wrapf(own_prev_a - ab, -PI, PI)
				else:
					own_off = Vector2.ZERO
					own_off_a = 0.0
				own_ht = nh
			own_korr = maxf(own_korr, own_off.length())
			var dec := exp(-delta * 14.0)
			own_off *= dec
			own_off_a *= dec
			pb += own_off
			ab += own_off_a
			own_prev = pb
			own_prev_a = ab
			pa = pb
			aa = ab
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
		# Position und Winkel weich
		if pa.distance_squared_to(pb) < 100.0:
			k.pos = pa.lerp(pb, u)
			k.a = lerp_angle(aa, ab, u)
			if k != r.me:
				k.hy = lerpf(fa[o + 7], fb[o + 7], u)
		else:
			k.pos = pb
			k.a = ab
		k.ti = clampi(k.ti, 0, k.path.N - 1)
		var st: Array = (dn if k == r.me else db)[2][k.i]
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
