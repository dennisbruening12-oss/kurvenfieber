extends Node
## Misst, wie flüssig die Autos online beim Spieler ankommen (headless, eigener Prozess je Rolle):
##   Server: godot --headless --path . res://tests/net_mess.tscn -- --server [--port=…]
##   Client: wie tests/net_test.tscn (NETCODE, NETPORT, NETWANT …), nur mit net_mess.tscn und --netjoin=…
## Umgebung: NETMESS=<Datei.csv> (je Bild eine Zeile), NETMESS_S = Messdauer im Rennen (Standard 30 s),
##   NETMESS_FPS = Bildrate des Clients (Standard 60).
## Dazwischen kommt für echte Internet-Bedingungen ein UDP-Proxy (tools/netz/udp_lag.py).
## Auswertung: tools/netz/auswerten.py


func _ready() -> void:
	var w := Watch.new()
	w.name = "NetMess"
	get_tree().root.add_child.call_deferred(w)
	var server := "--server" in OS.get_cmdline_user_args()
	if not server:
		Engine.max_fps = int(OS.get_environment("NETMESS_FPS")) if OS.get_environment("NETMESS_FPS") != "" else 60
	get_tree().change_scene_to_file.call_deferred("res://scenes/server.tscn" if server else "res://tests/net_test.tscn")


class Watch extends Node:
	var f: FileAccess
	var t0 := -1.0
	var rx := 0
	var dauer := 30.0

	func _ready() -> void:
		process_priority = 1000   # nach race.gd
		process_mode = Node.PROCESS_MODE_ALWAYS
		var p := OS.get_environment("NETMESS")
		if p != "":
			f = FileAccess.open(p, FileAccess.WRITE)
		if OS.get_environment("NETMESS_S") != "":
			dauer = float(OS.get_environment("NETMESS_S"))
		# Messung ohne Quali (kommt vor net_test dran, der danach das Rennen startet)
		Net.lobby_changed.connect(func() -> void:
			if not Net.hosting and Net.can_lead() and bool(Net.settings.get("quali", false)):
				Net.set_setting("quali", false))
		Net.snapshot.connect(func(_d: PackedByteArray) -> void: rx += 1)

	func _process(_dt: float) -> void:
		var r := get_tree().current_scene
		if f == null or r == null or not "karts" in r or r.state != "race" or r.phase != "race":
			return
		var now := Time.get_ticks_usec() / 1e6
		if t0 < 0.0:
			t0 = now
		if now - t0 > dauer:
			f.close()
			f = null
			if not Net.hosting:
				print("NETMESS fertig")
				get_tree().quit()
			return
		# Drossel und Laufzeit laut ENet (Server: Verbindung zum ersten Mitspieler)
		var thr := -1.0
		var rtt := -1.0
		var ep := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		var ids := multiplayer.get_peers()
		if ep != null and not ids.is_empty():
			var pp := ep.get_peer(ids[0])
			if pp != null:
				thr = pp.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE)
				rtt = pp.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
		var row := PackedStringArray(["%.6f" % Time.get_unix_time_from_system(), "%.4f" % r.t, str(rx), "%.0f" % thr, "%.0f" % rtt, str(r.me.i if r.me != null and not Net.hosting else -1)])
		for k in r.karts:
			row.append("%.3f;%.3f;%.2f;%d" % [k.rpos.x, k.rpos.y, k.sp, 1 if k.fall > 0.0 or k.strand > 0.0 else 0])
		f.store_line(",".join(row))
