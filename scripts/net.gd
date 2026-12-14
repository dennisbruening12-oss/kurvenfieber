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
const PROTO := 1               # Netzwerk-Version: Host und Client müssen gleich sein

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


func join(address: String, port: int = PORT) -> bool:
	leave()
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
		"banner": Game.profile.get("banner", "f5c518"), "avatar": Game.profile.get("avatar", 0), "ready": false, "proto": PROTO}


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
	_relax_timeout(id)
	if hosting:
		_lobby_sync.rpc_id(id, players, settings)


func _on_peer_disconnected(id: int) -> void:
	players.erase(id)
	inputs.erase(id)
	loaded.erase(id)
	peer_left.emit(id)
	if hosting:
		_lobby_sync.rpc(players, settings)
	lobby_changed.emit()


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
	if players.size() >= MAX_PLAYERS:
		_kick.rpc_id(id, "Lobby ist voll")
		return
	players[id] = info
	_lobby_sync.rpc(players, settings)
	lobby_changed.emit()


@rpc("authority", "reliable")
func _kick(reason: String) -> void:
	leave()
	connect_failed.emit(reason)


@rpc("authority", "reliable", "call_local")
func _lobby_sync(p: Dictionary, s: Dictionary) -> void:
	players = p
	settings = s
	lobby_changed.emit()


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
	_lobby_sync.rpc(players, settings)


func set_setting(key: String, val) -> void:
	if not hosting:
		return
	settings[key] = val
	_lobby_sync.rpc(players, settings)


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
func make_session() -> Dictionary:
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
		while roster.size() < MAX_PLAYERS:
			roster.append({"bot": true, "veh": rnd.randi_range(0, Vehicles.LIST.size() - 1)})
	return {"track": tr, "laps": laps, "weather": w, "diff": int(settings.get("diff", 1)), "seed": rnd.randi(),
		"quali": bool(settings.get("quali", true)) and roster.size() > 1, "roster": roster, "grid": []}


## Host: alle bereit? (der Host selbst zählt nicht)
func all_ready() -> bool:
	for id in players:
		if id != 1 and not bool(players[id].get("ready", false)):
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
	for id in players:
		if not loaded.has(id):
			return false
	return true


## Client -> Host: Eingabe (unzuverlässig, die neueste zählt)
func send_input(seq: int, inp: Dictionary) -> void:
	_inp.rpc_id(1, seq, inp)


@rpc("any_peer", "unreliable_ordered")
func _inp(seq: int, inp: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	var cur: Dictionary = inputs.get(id, {})
	if seq >= int(cur.get("seq", -1)):
		inputs[id] = {"seq": seq, "inp": inp}


## Host -> alle Clients: Zustand
func send_snapshot(data: PackedByteArray) -> void:
	_snap.rpc(data)


@rpc("authority", "unreliable_ordered")
func _snap(data: PackedByteArray) -> void:
	snapshot.emit(data)


## Host -> alle: Ereignis, das zuverlässig ankommen muss (Ziel, Ergebnis, zurück in die Lobby)
signal race_event(ev: Dictionary)


func send_event(ev: Dictionary) -> void:
	_event.rpc(ev)


@rpc("authority", "reliable", "call_local")
func _event(ev: Dictionary) -> void:
	race_event.emit(ev)
