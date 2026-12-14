extends Node
## Dedizierter Server (ohne eigenen Spieler, ohne Fenster).
## Start:  godot --headless --path . res://scenes/server.tscn [-- --port=24680]
## Diese Szene ist die "Wartehalle": hier wartet der Server, bis der Lobby-Leiter ein Rennen startet.
## Das Rennen läuft dann in race.tscn (Server rechnet, Spieler bekommen Snapshots),
## danach kommt der Server hierher zurück. Logik der Lobby: scripts/net.gd.


func _ready() -> void:
	Engine.max_fps = 60            # headless würde sonst so schnell wie möglich laufen (100 % CPU)
	AudioServer.set_bus_mute(0, true)
	if Net.dedicated and Net.active:
		print("SERVER Wartehalle: %d Spieler in der Lobby" % Net.players.size())
		return
	var port := Net.PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = int(a.get_slice("=", 1))
	if not Net.host_dedicated(port):
		printerr("SERVER Start fehlgeschlagen: ", Net.last_error)
		get_tree().quit(1)
		return
	print("SERVER Kurvenfieber-Server läuft auf UDP-Port %d (Netzwerk-Version %d, Spiel %s)" % [port, Net.PROTO, ProjectSettings.get_setting("application/config/version", "?")])
