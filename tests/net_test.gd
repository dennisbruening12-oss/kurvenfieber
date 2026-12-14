extends Node
## Zwei-Instanzen-Test fürs Online-Spiel (headless):
##   Host:   godot --headless --path . res://tests/net_test.tscn -- --nethost [--autopilot] [--track=N]
##   Client: godot --headless --path . res://tests/net_test.tscn -- --netjoin=127.0.0.1 [--autopilot]
## Der Host startet, sobald ein Mitspieler bereit ist (2 Runden, Quali an, Bots auffüllen).
## Im Rennen schreibt NETLOG=1 regelmäßig den Zustand, NETQUIT=1 beendet nach dem Ergebnis.

var host := false
var started := false


func _ready() -> void:
	var ip := ""
	for a in OS.get_cmdline_user_args():
		if a == "--nethost":
			host = true
		elif a.begins_with("--netjoin="):
			ip = a.split("=")[1]
	Net.lobby_changed.connect(_on_lobby)
	if host:
		if not Net.host():
			print("NETTEST host fehlgeschlagen: ", Net.last_error)
			get_tree().quit(1)
			return
		Net.settings["track"] = Game.track_sel
		Net.settings["laps_fixed"] = int(OS.get_environment("NETLAPS")) if OS.get_environment("NETLAPS") != "" else 2
		Net.settings["quali"] = OS.get_environment("NETQUALI") != "0"
		print("NETTEST Host offen, Port ", Net.PORT)
	else:
		Net.connect_failed.connect(func(r: String) -> void:
			print("NETTEST Verbindung fehlgeschlagen: ", r)
			get_tree().quit(1))
		Net.join(ip)
		print("NETTEST verbinde mit ", ip)
	get_tree().create_timer(60.0).timeout.connect(func() -> void:
		if not started:
			print("NETTEST Zeitüberschreitung in der Lobby")
			get_tree().quit(1))


func _on_lobby() -> void:
	print("NETTEST Lobby: ", Net.players.size(), " Spieler")
	if not host and Net.players.has(Net.my_id) and not Net.players[Net.my_id].get("ready", false):
		Net.update_me({"ready": true})
	if host and not started and Net.players.size() >= 2 and Net.all_ready():
		started = true
		Net.start(Net.make_session())
	if not host and Net.players.size() >= 2:
		started = true
