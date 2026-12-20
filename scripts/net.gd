extends Node
## Online-Mehrspieler (Autoload "Net").
##
## Aufbau:
##   - Transport: Godot-MultiplayerPeer. Jetzt ENet (Direktverbindung über IP, z. B. im Radmin-VPN),
##     später SteamMultiplayerPeer (GodotSteam) – nur make_host()/make_client() ändern sich.
##   - Der Host ist die Autorität: er rechnet das Rennen (race.gd) und schickt Zustände (Snapshots).
##   - Clients schicken nur Eingaben {st, th, br, use, dr, back, box} mit laufender Nummer.
##   - Lobby: Spielerliste und Renneinstellungen liegen beim Host und werden an alle verteilt.
##
## Ablauf: Lobby -> (Qualifying) -> Rennen -> Ergebnis -> zurück in die Lobby.
##
## Dedizierter Server (14.12.): `godot --headless --path . res://scenes/server.tscn`
##   Der Server fährt selbst nicht mit (kein Eintrag für Peer 1 in players). Der erste Spieler in der
##   Lobby ist Lobby-Leiter (settings["_leader"]): er ändert die Einstellungen und startet das Rennen.
##   Geht er, wird der nächste Leiter. Ist die Lobby leer, setzt der Server alles zurück.

signal lobby_changed
signal connected_ok
signal connect_failed(reason: String)
signal disconnected(reason: String)
signal race_start(cfg: Dictionary)
signal snapshot(data: PackedByteArray)
signal peer_left(id: int)
signal chat(txt: String)

const PORT := 24680
const MAX_PLAYERS := 8
const PROTO := 5               # Netzwerk-Version: Host und Client müssen gleich sein

var active := false            # Online-Sitzung läuft (Host oder Client)
var hosting := false
var my_id := 1
## Spieler in der Lobby: peer_id -> {name, veh, skin, upg, title, banner, ready}
var players: Dictionary = {}
## Renneinstellungen (nur der Host ändert sie): track, laps, bots, quali, diff, weather
var settings := {"track": 0, "laps": "normal", "bots": true, "quali": true, "diff": 1, "weather": "auto"}
## Eingaben der Clients beim Host: peer_id -> {seq, inp}
var inputs: Dictionary = {}
## Host: welche Clients die Rennszene geladen haben
var loaded: Dictionary = {}
var last_error := ""
## Dieser Rechner ist ein dedizierter Server (ohne eigenen Spieler)
var dedicated := false
## Host: Peers, die im laufenden Rennen mitfahren
var race_peers: Array = []
## Raumart am Server: "friends" (Lobby-Leiter wählt) oder "casual" (Modus, Timer, Abstimmung, Bots)
var room_kind := "friends"
var ded_port := PORT
var rooms_dir := ""            # Server: Statusdatei je Raum für die Homepage (Matchmaking)
## Client: gewünschter Casual-Modus beim Beitritt
var want_mode := ""
## Mit Freunden: Raumcode des privaten Server-Raums (vom Homepage-Server, Dennis 20.12.)
var room_code := ""
## Client: lokale Zeit (s), zu der der Casual-Timer abläuft
var room_end := 0.0
var _status_t := 0.0
var _room_end_srv := 0.0       # Server: Ablaufzeit des Timers (Sekunden seit Start)
var _last_roster: Array = []
## Adresse des Kurvenfieber-Servers (Hetzner, läuft rund um die Uhr). Im Menü änderbar (Game.server_addr).
const DEFAULT_SERVER := "46.224.24.254"
const DEFAULT_SETTINGS := {"track": 0, "laps": "normal", "bots": true, "quali": true, "diff": 1, "weather": "auto"}
## Einstellungen, die der Lobby-Leiter ändern darf
const LEADER_KEYS := ["track", "laps", "bots", "quali", "diff", "weather"]


# =====================================================================
#  Verbindung
# =====================================================================
func host(port: int = PORT) -> bool:
	leave()
	var p := ENetMultiplayerPeer.new()
	var err := p.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		last_error = "Port %d ist belegt oder gesperrt (Fehler %d)" % [port, err]
		return false
	_use_peer(p)
	hosting = true
	active = true
	my_id = 1
	players = {1: my_info()}
	lobby_changed.emit()
	return true


## Dedizierter Server: Lobby eröffnen, ohne selbst mitzufahren
func host_dedicated(port: int = PORT) -> bool:
	if not host(port):
		return false
	dedicated = true
	ded_port = port
	players.clear()
	_reset_lobby()
	return true


func _reset_lobby() -> void:
	settings = DEFAULT_SETTINGS.duplicate()
	settings["_ded"] = true
	settings["_leader"] = 0
	settings["_racing"] = false
	settings["_room"] = room_kind
	if room_kind == "casual":
		settings["mode"] = ""
		settings["_phase"] = "idle"
		settings["_votes"] = {}
		settings["_vote_tracks"] = []
		settings["_cup_i"] = 0
		settings["_cup_tracks"] = []
		settings["_cup_pts"] = {}
		settings["_cup_res"] = []
	elif room_kind == "tour":
		_tour_reset()
	elif room_kind == "friends":
		settings["_code"] = ""      # erster Spieler legt den Code fest, leerer Raum gibt ihn frei
	if OS.get_environment("NETLAPS") != "":
		settings["laps_fixed"] = int(OS.get_environment("NETLAPS"))   # nur Tests
	race_peers.clear()
	inputs.clear()
	loaded.clear()


## Lobby-Leiter neu bestimmen: der am längsten anwesende Spieler (Dictionary behält die Beitritts-Reihenfolge)
func _pick_leader() -> void:
	if not dedicated:
		return
	var cur := int(settings.get("_leader", 0))
	if players.has(cur):
		return
	settings["_leader"] = int(players.keys()[0]) if not players.is_empty() else 0
	if cur != int(settings["_leader"]):
		print("SERVER Lobby-Leiter: ", settings["_leader"])


## Ist dieser Rechner der, der Einstellungen ändert und startet? (Gastgeber oder Lobby-Leiter am Server)
func can_lead() -> bool:
	if not active:
		return false
	if hosting:
		return not dedicated
	return int(settings.get("_leader", 0)) == my_id


## Läuft die Lobby auf einem dedizierten Server?
func on_server() -> bool:
	return bool(settings.get("_ded", false))


## Server: läuft gerade ein Rennen?
func racing() -> bool:
	return bool(settings.get("_racing", false))


func join(address: String, port: int = PORT, code: String = "") -> bool:
	leave()
	room_code = code
	var p := ENetMultiplayerPeer.new()
	var err := p.create_client(address.strip_edges(), port)
	if err != OK:
		last_error = "Adresse ungültig (Fehler %d)" % err
		return false
	_use_peer(p)
	hosting = false
	active = true
	return true


func leave() -> void:
	if multiplayer.multiplayer_peer != null and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	active = false
	hosting = false
	my_id = 1
	players.clear()
	inputs.clear()
	loaded.clear()
	race_peers.clear()
	dedicated = false
	if settings.has("_ded"):
		settings = DEFAULT_SETTINGS.duplicate()   # Server-Lobby verlassen: eigene Einstellungen wieder normal


func is_client() -> bool:
	return active and not hosting


func _use_peer(p: MultiplayerPeer) -> void:
	multiplayer.multiplayer_peer = p
	for s in [["peer_connected", _on_peer_connected], ["peer_disconnected", _on_peer_disconnected],
			["connected_to_server", _on_connected], ["connection_failed", _on_failed], ["server_disconnected", _on_server_gone]]:
		if not multiplayer.is_connected(s[0], s[1]):
			multiplayer.connect(s[0], s[1])


## Eigene Daten für die Lobby (Name, Fahrzeug, Skins, Upgrades, Profil)
func my_info() -> Dictionary:
	return {"name": Game.player_name(), "veh": Game.vehicle, "col": Game.paint, "auto": Game.autopilot, "skin": Game.skins_for(Game.vehicle).duplicate(),
		"upg": Game.veh_upgrades(Game.vehicle).duplicate(), "title": Game.profile.get("title", ""),
		"banner": Game.profile.get("banner", "f5c518"), "banner_id": Game.profile.get("banner_id", ""), "avatar": Game.profile.get("avatar", 0), "ready": false, "proto": PROTO, "want": want_mode, "code": room_code}


## Lokale IP-Adressen zum Weitergeben (Radmin-VPN: 26.x.x.x, Heimnetz: 192.168.x.x)
static func local_addresses() -> Array:
	var out := []
	for a in IP.get_local_addresses():
		if a.contains(":") or a.begins_with("127.") or a.begins_with("169.254."):
			continue
		out.append(a)
	out.sort_custom(func(x, y) -> bool: return x.begins_with("26.") and not y.begins_with("26."))
	return out


## Großzügige Zeitüberschreitung: beim Laden der Strecke (Shader) kann ein PC einige Sekunden hängen
func _relax_timeout(id: int) -> void:
	var ep := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if ep != null:
		var pp := ep.get_peer(id)
		if pp != null:
			pp.set_timeout(64, 30000, 120000)


func _on_peer_connected(id: int) -> void:
	if hosting:
		_relax_timeout(id)   # Clients haben nur eine ENet-Verbindung (zum Server), die gibt's in _on_connected
		_lobby_sync.rpc_id(id, players, settings)


func _on_peer_disconnected(id: int) -> void:
	players.erase(id)
	inputs.erase(id)
	loaded.erase(id)
	race_peers.erase(id)
	peer_left.emit(id)
	if dedicated:
		print("SERVER Spieler %d getrennt, noch %d in der Lobby" % [id, players.size()])
		_pick_leader()
		if players.is_empty():
			_server_empty()
	if hosting:
		_sync_all()
	lobby_changed.emit()


## Dedizierter Server: niemand mehr da -> Rennen abbrechen, Lobby zurücksetzen
func _server_empty() -> void:
	print("SERVER Lobby leer: zurücksetzen")
	_reset_lobby()
	if get_tree().current_scene == null or get_tree().current_scene.scene_file_path != SERVER_SCENE:
		get_tree().paused = false
		get_tree().change_scene_to_file.call_deferred(SERVER_SCENE)


const SERVER_SCENE := "res://scenes/server.tscn"

## Dedizierter Server: Rennen ist vorbei (Ergebnis verschickt). Neue Runde in der Lobby möglich,
## der Server selbst geht nach kurzer Zeit zurück in die Wartezene (spart Speicher und CPU).
func race_finished(order: Array = []) -> void:
	if not dedicated or not racing():
		return
	settings["_racing"] = false
	if room_kind == "casual":
		_casual_after(order)
	elif room_kind == "tour":
		_tour_after(order)
	race_peers.clear()
	for id in players:
		players[id]["ready"] = false
	_sync_all()
	print("SERVER Rennen beendet, zurück zur Lobby")
	await get_tree().create_timer(5.0).timeout
	if not racing() and get_tree().current_scene != null and get_tree().current_scene.scene_file_path != SERVER_SCENE:
		get_tree().change_scene_to_file(SERVER_SCENE)


func _on_connected() -> void:
	my_id = multiplayer.get_unique_id()
	_relax_timeout(1)
	_hello.rpc_id(1, my_info())
	connected_ok.emit()


func _on_failed() -> void:
	last_error = "Keine Verbindung zum Host"
	leave()
	connect_failed.emit(last_error)


func _on_server_gone() -> void:
	print("Net: Verbindung zum Host getrennt")
	leave()
	disconnected.emit("Der Host hat das Spiel beendet")


# =====================================================================
#  Lobby
# =====================================================================
@rpc("any_peer", "reliable")
func _hello(info: Dictionary) -> void:
	if not hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	if int(info.get("proto", 0)) != PROTO:
		_kick.rpc_id(id, "Andere Spielversion als der Host")
		return
	if players.size() >= (TOUR_FIELD if room_kind == "tour" else MAX_PLAYERS):
		_kick.rpc_id(id, "Lobby ist voll")
		return
	if dedicated and room_kind == "tour":
		var why := _tour_admit(id, info)
		if why != "":
			_kick.rpc_id(id, why)
			return
	if dedicated and room_kind == "friends":
		var code := str(info.get("code", "")).strip_edges().to_upper()
		if code.length() < 4:
			_kick.rpc_id(id, "Dieser Raum braucht einen Raumcode")
			return
		if str(settings.get("_code", "")) == "":
			settings["_code"] = code
			print("SERVER Freundesraum geöffnet, Code ", code)
		elif str(settings["_code"]) != code:
			_kick.rpc_id(id, "Falscher Raumcode")
			return
	if dedicated and room_kind == "casual":
		var want := str(info.get("want", ""))
		if not CASUAL_MODES.has(want):
			_kick.rpc_id(id, "Unbekannter Modus")
			return
		if str(settings.get("_phase", "idle")) == "idle":
			_casual_open(want)
		elif str(settings.get("mode", "")) != want:
			_kick.rpc_id(id, "RAUM_BELEGT")
			return
	players[id] = info
	if dedicated:
		print("SERVER Spieler %d beigetreten: %s (%d in der Lobby)" % [id, str(info.get("name", "?")), players.size()])
		_pick_leader()
	_sync_all()
	lobby_changed.emit()


@rpc("authority", "reliable")
func _kick(reason: String) -> void:
	leave()
	connect_failed.emit(reason)


@rpc("authority", "reliable", "call_local")
func _lobby_sync(p: Dictionary, s: Dictionary) -> void:
	players = p
	settings = s
	if s.has("_left"):
		room_end = Time.get_ticks_msec() / 1000.0 + float(s["_left"])
	if str(s.get("_room", "")) == "tour" and not hosting:
		Game.claim_tour(s)
	lobby_changed.emit()


## Server/Host: Lobby an alle schicken (Casual: mit Restzeit des Timers)
func _sync_all() -> void:
	if dedicated and room_kind != "friends":
		settings["_left"] = maxf(0.0, _room_end_srv - Time.get_ticks_msec() / 1000.0)
	_lobby_sync.rpc(players, settings)


## Eigene Daten ändern (Fahrzeug, Bereit)
func update_me(changes: Dictionary) -> void:
	if not active:
		return
	if hosting:
		_apply_update(1, changes)
	else:
		_update.rpc_id(1, changes)


@rpc("any_peer", "reliable")
func _update(changes: Dictionary) -> void:
	if hosting:
		_apply_update(multiplayer.get_remote_sender_id(), changes)


func _apply_update(id: int, changes: Dictionary) -> void:
	if not players.has(id):
		return
	for k in changes:
		players[id][k] = changes[k]
	_sync_all()


func set_setting(key: String, val) -> void:
	if hosting:
		settings[key] = val
		_sync_all()
	elif can_lead():
		settings[key] = val          # sofort anzeigen, der Server bestätigt mit _lobby_sync
		_req_setting.rpc_id(1, key, val)


## Lobby-Leiter -> Server: Einstellung ändern
@rpc("any_peer", "reliable")
func _req_setting(key: String, val) -> void:
	if not dedicated or multiplayer.get_remote_sender_id() != int(settings.get("_leader", 0)):
		return
	if not key in LEADER_KEYS or racing():
		return
	settings[key] = val
	_sync_all()


## Start drücken: Gastgeber startet direkt, der Lobby-Leiter bittet den Server darum
func request_start() -> void:
	if hosting and not dedicated:
		start(make_session())
	elif can_lead():
		_req_start.rpc_id(1)


@rpc("any_peer", "reliable")
func _req_start() -> void:
	if not dedicated or racing() or multiplayer.get_remote_sender_id() != int(settings.get("_leader", 0)):
		return
	if not all_ready():
		return
	start(make_session())


func say(txt: String) -> void:
	_chat.rpc(Game.player_name() + ": " + txt)


@rpc("any_peer", "reliable", "call_local")
func _chat(txt: String) -> void:
	chat.emit(txt)


# =====================================================================
#  Rennen
# =====================================================================
## Host: Rennen (oder Qualifying) für alle starten. cfg enthält alles, was jeder für
## einen identischen Aufbau braucht (Strecke, Runden, Seed, Fahrerliste, Startaufstellung).
func start(cfg: Dictionary) -> void:
	if not hosting:
		return
	loaded.clear()
	inputs.clear()
	race_peers.clear()
	for e in cfg.get("roster", []):
		if not bool(e.get("bot", false)):
			race_peers.append(int(e.get("peer", 0)))
	# Bereit gilt nur für ein Rennen: nach dem Rennen muss jeder neu bestätigen
	for id in players:
		players[id]["ready"] = false
	if dedicated:
		settings["_racing"] = true
		_last_roster = cfg.get("roster", [])
		print("SERVER Rennen startet: Strecke %d, %d Runden, %d Spieler" % [int(cfg.get("track", 0)), int(cfg.get("laps", 0)), race_peers.size()])
	_sync_all()
	if dedicated and room_kind == "tour":
		# Turnier: nur wer noch dabei ist, fährt (Ausgeschiedene bleiben in der Turnier-Übersicht)
		for id in race_peers:
			if players.has(id):
				_start.rpc_id(id, cfg)
		_start(cfg)
	else:
		_start.rpc(cfg)


@rpc("authority", "reliable", "call_local")
func _start(cfg: Dictionary) -> void:
	race_start.emit(cfg)
	Game.session = cfg
	Game.mode = "online"
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/race.tscn")


const LAPS_ADJ := {"kurz": -1, "normal": 0, "lang": 1}

## Host: Sitzung für ein Rennen zusammenstellen (gleicher Aufbau auf allen Rechnern)
func make_session(field: int = MAX_PLAYERS) -> Dictionary:
	var tr: int = clampi(int(settings.get("track", 0)), 0, Track.LAYOUTS.size() - 1)
	var L: Dictionary = Track.LAYOUTS[tr]
	var laps := clampi(int(L.get("laps", 3)) + int(LAPS_ADJ.get(str(settings.get("laps", "normal")), 0)), 2, 6)
	if settings.has("laps_fixed"):
		laps = int(settings["laps_fixed"])   # nur Tests
	var w := str(settings.get("weather", "auto"))
	if w == "auto":
		w = "nacht" if L.get("night", false) else str(L.get("weather", ["tag", "tag", "abend", "tag", "regen"][tr % 5]))
	var ids := players.keys()
	ids.sort()
	var roster := []
	for id in ids:
		var p: Dictionary = players[id]
		roster.append({"name": p.get("name", "Spieler"), "veh": int(p.get("veh", 0)), "col": p.get("col", Color("f5c518")),
			"skin": p.get("skin", {}), "upg": p.get("upg", {}), "peer": int(id), "bot": false, "auto": bool(p.get("auto", false))})
	var rnd := RandomNumberGenerator.new()
	rnd.randomize()
	if bool(settings.get("bots", true)):
		while roster.size() < field:
			roster.append({"bot": true, "veh": rnd.randi_range(0, Vehicles.LIST.size() - 1)})
	return {"track": tr, "laps": laps, "weather": w, "diff": int(settings.get("diff", 1)), "seed": rnd.randi(),
		"quali": bool(settings.get("quali", true)) and roster.size() > 1, "roster": roster, "grid": []}


## Host: alle bereit? (der Host und der Lobby-Leiter zählen nicht, sie starten ja selbst)
func all_ready() -> bool:
	if on_server() and players.is_empty():
		return false
	for id in players:
		if id != 1 and id != int(settings.get("_leader", 0)) and not bool(players[id].get("ready", false)):
			return false
	return true


## Client -> Host: Rennszene ist geladen
func report_loaded() -> void:
	if hosting:
		loaded[1] = true
	else:
		_loaded.rpc_id(1)


@rpc("any_peer", "reliable")
func _loaded() -> void:
	loaded[multiplayer.get_remote_sender_id()] = true


func all_loaded() -> bool:
	for id in (race_peers if not race_peers.is_empty() else players.keys()):
		if id != 1 and not loaded.has(id) and players.has(id):
			return false
	return true


## Client -> Host: Eingabe (unzuverlässig, die neueste zählt)
func send_input(seq: int, inp: Dictionary) -> void:
	_inp.rpc_id(1, seq, inp)


## 19.12.: Eingaben (Kanal 1) und Snapshots (Kanal 2) auf eigenen ENet-Kanälen. Auf Kanal 0 hielt
## ein verlorenes zuverlässiges Paket (Lobby, Ereignisse) alle folgenden Snapshots auf (Ruckler bis ~1 s).
@rpc("any_peer", "unreliable_ordered", "call_remote", 1)
func _inp(seq: int, inp: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	var cur: Dictionary = inputs.get(id, {})
	if seq >= int(cur.get("seq", -1)):
		inputs[id] = {"seq": seq, "inp": inp}


## Host -> alle Clients: Zustand
func send_snapshot(data: PackedByteArray) -> void:
	_snap.rpc(data)


@rpc("authority", "unreliable_ordered", "call_remote", 2)
func _snap(data: PackedByteArray) -> void:
	snapshot.emit(data)


## Host -> alle: Ereignis, das zuverlässig ankommen muss (Ziel, Ergebnis, zurück in die Lobby)
signal race_event(ev: Dictionary)


func send_event(ev: Dictionary) -> void:
	_event.rpc(ev)


@rpc("authority", "reliable", "call_local")
func _event(ev: Dictionary) -> void:
	race_event.emit(ev)


# =====================================================================
#  Casual-Räume am Server (Dennis 19.12.: in der Closed Alpha spielbar)
#  Erster Spieler bestimmt den Modus, dann läuft ein Timer. Alle stimmen über 2 Strecken oder
#  "zufällig" ab. Bei Ablauf (oder voller Lobby) füllen Bots auf und das Rennen startet.
#  Cup: 3 Strecken hintereinander mit Punkten, danach Endstand und neue Runde.
# =====================================================================
const CASUAL_MODES := {
	"einzel": {"name": "Einzelrennen", "field": 8, "quali": false},
	"gesamt": {"name": "Gesamtrennen", "field": 8, "quali": true},
	"chaos": {"name": "Chaos", "field": 16, "quali": true},
	"cup": {"name": "Cup", "field": 8, "quali": true},
}
const ROOM_TIME := 30.0
const CUP_NEXT_TIME := 15.0
const CUP_POINTS := [10, 8, 6, 5, 4, 3, 2, 1]


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _casual_open(mode: String) -> void:
	settings["mode"] = mode
	settings["quali"] = bool(CASUAL_MODES[mode]["quali"])
	settings["_cup_i"] = 0
	settings["_cup_pts"] = {}
	settings["_cup_res"] = []
	settings["_cup_tracks"] = []
	_casual_wait(ROOM_TIME)
	print("SERVER Casual-Raum geöffnet: ", mode)


## Neue Wartephase mit Abstimmung (Cup ab Rennen 2: feste Strecke, keine Abstimmung)
func _casual_wait(secs: float) -> void:
	settings["_phase"] = "wait"
	settings["_votes"] = {}
	_room_end_srv = _now() + secs
	var cup_next := str(settings.get("mode", "")) == "cup" and int(settings.get("_cup_i", 0)) > 0
	if cup_next:
		settings["_vote_tracks"] = []
		settings["track"] = int(settings["_cup_tracks"][int(settings["_cup_i"])])
	else:
		var all := range(Track.LAYOUTS.size())
		all.shuffle()
		settings["_vote_tracks"] = [all[0], all[1]]


@rpc("any_peer", "reliable")
func _vote(i: int) -> void:
	if not dedicated or str(settings.get("_phase", "")) != "wait":
		return
	var id := multiplayer.get_remote_sender_id()
	if players.has(id) and i >= 0 and i <= 2:
		settings["_votes"][id] = i
		_sync_all()


func vote(i: int) -> void:
	if active and not hosting:
		_vote.rpc_id(1, i)


func _casual_tick() -> void:
	if str(settings.get("_phase", "")) != "wait" or racing() or players.is_empty():
		return
	if _now() >= _room_end_srv or players.size() >= MAX_PLAYERS:
		_casual_start()


func _casual_start() -> void:
	var mode := str(settings.get("mode", "einzel"))
	if mode != "cup" or int(settings.get("_cup_i", 0)) == 0:
		var cnt := [0, 0, 0]
		for id in settings["_votes"]:
			cnt[int(settings["_votes"][id])] += 1
		var best := maxi(cnt[0], maxi(cnt[1], cnt[2]))
		var top := []
		for i in 3:
			if cnt[i] == best:
				top.append(i)
		var pick: int = top[randi() % top.size()]
		var vt: Array = settings["_vote_tracks"]
		var tr := 0
		if pick < 2:
			tr = int(vt[pick])
		else:
			var others := []
			for k in Track.LAYOUTS.size():
				if not vt.has(k):
					others.append(k)
			tr = others[randi() % others.size()]
		settings["track"] = tr
		if mode == "cup":
			var rest := []
			for k in Track.LAYOUTS.size():
				if k != tr:
					rest.append(k)
			rest.shuffle()
			settings["_cup_tracks"] = [tr, rest[0], rest[1]]
			settings["_cup_pts"] = {}
			settings["_cup_res"] = []
	settings["_phase"] = "race"
	settings["bots"] = true
	if OS.get_environment("NETLAPS") != "":
		settings["laps_fixed"] = int(OS.get_environment("NETLAPS"))   # nur Tests
	start(make_session(int(CASUAL_MODES[mode]["field"])))


## Nach dem Rennen: Cup-Punkte zählen, nächste Runde vorbereiten
func _casual_after(order: Array) -> void:
	var mode := str(settings.get("mode", ""))
	if mode == "cup" and not _last_roster.is_empty():
		var pts: Dictionary = settings.get("_cup_pts", {})
		for pos in order.size():
			var e: Dictionary = _last_roster[int(order[pos])] if int(order[pos]) < _last_roster.size() else {}
			if e.is_empty() or bool(e.get("bot", false)):
				continue
			var nm := str(e.get("name", "?"))
			pts[nm] = int(pts.get(nm, 0)) + (CUP_POINTS[pos] if pos < CUP_POINTS.size() else 0)
		settings["_cup_pts"] = pts
		settings["_cup_i"] = int(settings.get("_cup_i", 0)) + 1
		if int(settings["_cup_i"]) >= 3:
			var res := []
			for nm in pts:
				res.append([nm, int(pts[nm])])
			res.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
			settings["_cup_res"] = res
			settings["_cup_i"] = 0
			_casual_wait(ROOM_TIME)
		else:
			_casual_wait(CUP_NEXT_TIME)
	else:
		_casual_wait(ROOM_TIME)


func _process(dt: float) -> void:
	if not dedicated:
		return
	if room_kind == "casual":
		_casual_tick()
	elif room_kind == "tour":
		_tour_tick()
	_status_t -= dt
	if _status_t <= 0.0:
		_status_t = 2.0
		_write_status()


## Statusdatei für die Homepage (Matchmaking): <rooms_dir>/<port>.json
func _write_status() -> void:
	if rooms_dir == "":
		return
	var names := []
	for id in players:
		names.append(str(players[id].get("name", "")))
	var st := {"port": ded_port, "room": room_kind, "mode": str(settings.get("mode", "")),
		"phase": ("race" if racing() else str(settings.get("_phase", "wait" if not players.is_empty() else "idle"))) if not players.is_empty() else "idle",
		"players": players.size(), "cap": MAX_PLAYERS, "names": names, "code": str(settings.get("_code", "")), "t": int(Time.get_unix_time_from_system())}
	var tmp := rooms_dir.path_join("%d.json.tmp" % ded_port)
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(st))
	f.close()
	DirAccess.rename_absolute(tmp, rooms_dir.path_join("%d.json" % ded_port))


# =====================================================================
#  Testturnier (Server-Raum "tour", eigener Port)
#  Anmeldung = 15 Minuten vor dem Start den Raum betreten. Start: Bots füllen auf 10 auf.
#  5 Stufen mit Quali + Rennen: 10 -> 8 -> 6 -> 5 -> 3, Finale in der Hauptstadt (4 Runden,
#  2 Pflichtstopps, nach Runde 3 scheidet der Letzte aus). Ausgeschiedene schauen in der Übersicht zu.
# =====================================================================
const TOUR_PORT := 24690
const TOUR_FIELD := 10
const TOUR_STAGES := [10, 8, 6, 5, 3]
const TOUR_FINAL_TRACK := 9          # Hauptstadt-Finale
const TOUR_CHECKIN := 15 * 60
const TOUR_BREAK := 25.0             # Pause zwischen den Stufen (Ergebnis ansehen)
const TOUR_DONE_TIME := 10 * 60      # Endstand bleibt so lange sichtbar
## Termine (UTC): So. 27.12.2026 18:00 und 20:00 Uhr deutscher Zeit
const TOUR_TIMES := [1798390800, 1798398000]
const TOUR_BOT_NAMES := ["Rosa Rakete", "Kurt Kurbel", "Mia Motor", "Ole Ölfleck", "Bea Bremse", "Tim Turbo",
	"Lia Leitplanke", "Udo Umleitung", "Zoe Zündung", "Fritz Felge", "Nina Nitro", "Paul Pylone"]

var _tour_test_at := -1


## Termine der Testturniere (Unix-Zeit). Test: TOUR_START=<Sekunden ab jetzt>, TOUR_CHECKIN=<Sekunden>
func tour_times() -> Array:
	if OS.get_environment("TOUR_START") != "":
		if _tour_test_at < 0:
			_tour_test_at = int(Time.get_unix_time_from_system()) + int(OS.get_environment("TOUR_START"))
		return [_tour_test_at]
	return TOUR_TIMES


func tour_checkin() -> int:
	return int(OS.get_environment("TOUR_CHECKIN")) if OS.get_environment("TOUR_CHECKIN") != "" else TOUR_CHECKIN


## Nächstes Turnier, das noch nicht begonnen hat: Startzeit oder 0
func tour_next(now: int) -> int:
	for t in tour_times():
		if now < int(t):
			return int(t)
	return 0


func _tour_reset() -> void:
	var now := int(Time.get_unix_time_from_system())
	settings["_phase"] = "closed"
	settings["_tour_at"] = tour_next(now)
	settings["_checkin"] = tour_checkin()
	settings["_stage"] = 0
	settings["_ents"] = []
	settings["_tracks"] = []
	settings["_stage_res"] = []
	settings["_tour_res"] = []
	settings["quali"] = true
	settings["bots"] = true


## Darf dieser Spieler in den Turnier-Raum? "" = ja, sonst Grund
func _tour_admit(id: int, info: Dictionary) -> String:
	var ph := str(settings.get("_phase", "closed"))
	if ph == "checkin" or ph == "done":
		return ""
	if ph == "closed":
		return "Die Anmeldung öffnet 15 Minuten vor dem Turnier"
	# läuft schon: nur wer angemeldet war, kommt wieder rein (z. B. nach einem Absturz)
	var nm := str(info.get("name", ""))
	for e in settings["_ents"]:
		if not bool(e["bot"]) and str(e["name"]) == nm:
			e["peer"] = id
			return ""
	return "Das Turnier läuft schon. Anmeldung nur 15 Minuten vorher."


func _tour_tick() -> void:
	var now := int(Time.get_unix_time_from_system())
	var at := int(settings.get("_tour_at", 0))
	var ph := str(settings.get("_phase", "closed"))
	match ph:
		"closed":
			if at > 0 and now >= at - tour_checkin() and now < at:
				settings["_phase"] = "checkin"
				_room_end_srv = _now() + float(at - now)
				print("SERVER Turnier: Anmeldung offen (Start in %d s)" % (at - now))
				_sync_all()
			elif at == 0 or now >= at:
				var nx := tour_next(now)
				if nx != at:
					settings["_tour_at"] = nx
					_sync_all()
		"checkin":
			if now >= at:
				if players.is_empty():
					print("SERVER Turnier: niemand angemeldet")
					settings["_phase"] = "closed"
					settings["_tour_at"] = tour_next(now)
				else:
					_tour_begin()
		"break":
			if _now() >= _room_end_srv and not racing():
				_tour_stage()
		"done":
			if _now() >= _room_end_srv:
				_tour_reset()
				_sync_all()


func _tour_begin() -> void:
	var ents := []
	for id in players:
		var p: Dictionary = players[id]
		ents.append({"name": str(p.get("name", "Spieler")), "bot": false, "peer": int(id), "out": 0})
	var names := TOUR_BOT_NAMES.duplicate()
	names.shuffle()
	var k := 0
	while ents.size() < TOUR_FIELD:
		ents.append({"name": names[k % names.size()], "bot": true, "peer": 0, "out": 0, "veh": randi() % Vehicles.LIST.size()})
		k += 1
	settings["_ents"] = ents
	var pool := []
	for i in Track.LAYOUTS.size():
		if i != TOUR_FINAL_TRACK:
			pool.append(i)
	pool.shuffle()
	settings["_tracks"] = [pool[0], pool[1], pool[2], pool[3], TOUR_FINAL_TRACK]
	settings["_stage"] = 0
	if OS.get_environment("TOUR_SKIP") != "":   # nur Tests: gleich bei einer späteren Stufe anfangen
		var sk := clampi(int(OS.get_environment("TOUR_SKIP")), 0, TOUR_STAGES.size() - 1)
		settings["_stage"] = sk
		for i in range(TOUR_STAGES[sk], ents.size()):
			ents[i]["out"] = i + 1
	print("SERVER Turnier startet: %d Menschen, Strecken %s" % [players.size(), str(settings["_tracks"])])
	_tour_stage()


## Nächste Stufe fahren (alle, die noch dabei sind)
func _tour_stage() -> void:
	var st := int(settings["_stage"])
	var fin := st == TOUR_STAGES.size() - 1
	settings["_phase"] = "race"
	settings["track"] = int(settings["_tracks"][st])
	var cfg := make_session(0)
	var roster := []
	var rnd := RandomNumberGenerator.new()
	rnd.randomize()
	var ents: Array = settings["_ents"]
	for ei in ents.size():
		var e: Dictionary = ents[ei]
		if int(e["out"]) > 0:
			continue
		var pid := int(e["peer"])
		if not bool(e["bot"]) and players.has(pid):
			var p: Dictionary = players[pid]
			roster.append({"name": e["name"], "veh": int(p.get("veh", 0)), "col": p.get("col", Color("f5c518")),
				"skin": p.get("skin", {}), "upg": p.get("upg", {}), "peer": pid, "bot": false, "auto": bool(p.get("auto", false)), "ent": ei})
		else:
			# Bot oder Spieler nicht mehr da: ein Bot fährt unter seinem Namen weiter
			roster.append({"bot": true, "name": e["name"], "veh": int(e.get("veh", rnd.randi_range(0, Vehicles.LIST.size() - 1))), "ent": ei})
	cfg["roster"] = roster
	cfg["quali"] = true
	if fin:
		cfg["laps"] = 4 if not settings.has("laps_fixed") else maxi(2, int(settings["laps_fixed"]))   # Tests: kürzer
		cfg["stops"] = 2
		cfg["elim_lap"] = int(cfg["laps"]) - 1
	cfg["tour_stage"] = st
	print("SERVER Turnier Stufe %d: %d Fahrer auf Strecke %d" % [st + 1, roster.size(), int(cfg["track"])])
	start(cfg)


## Nach einer Stufe: die Letzten scheiden aus, nächste Stufe oder Endstand
func _tour_after(order: Array) -> void:
	var st := int(settings.get("_stage", 0))
	var ents: Array = settings["_ents"]
	var keep: int = TOUR_STAGES[st + 1] if st + 1 < TOUR_STAGES.size() else 0
	var res := []
	for pos in order.size():
		var ri := int(order[pos])
		if ri >= _last_roster.size():
			continue
		var ei := int(_last_roster[ri].get("ent", -1))
		if ei < 0 or ei >= ents.size():
			continue
		res.append(ei)
		if pos >= keep:
			ents[ei]["out"] = pos + 1   # Gesamtplatz (alle davor sind noch im Rennen)
	settings["_stage_res"] = res
	if st + 1 >= TOUR_STAGES.size():
		var top := []
		for ei in res:
			top.append([str(ents[ei]["name"]), int(ents[ei]["out"]), bool(ents[ei]["bot"]), int(ents[ei]["peer"])])
		settings["_tour_res"] = top
		settings["_phase"] = "done"
		_room_end_srv = _now() + TOUR_DONE_TIME
		print("SERVER Turnier beendet: ", top.slice(0, 3))
	else:
		settings["_stage"] = st + 1
		settings["_phase"] = "break"
		_room_end_srv = _now() + TOUR_BREAK
		var gone := []
		for ei in res.slice(keep):
			gone.append(str(ents[ei]["name"]))
		print("SERVER Turnier: Stufe %d fertig, weiter mit %d Fahrern, raus: %s" % [st + 1, keep, ", ".join(gone)])
