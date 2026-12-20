extends Node
## Zwei-Instanzen-Test fürs Online-Spiel (headless):
##   Host:   godot --headless --path . res://tests/net_test.tscn -- --nethost [--autopilot] [--track=N]
##   Client: godot --headless --path . res://tests/net_test.tscn -- --netjoin=127.0.0.1 [--autopilot]
## Dedizierter Server: godot --headless --path . res://scenes/server.tscn, dann Clients mit --netjoin;
##   der Lobby-Leiter startet, sobald NETWANT (Standard 2) Spieler da und alle bereit sind.
##   NETAGAIN=N: Clients kehren nach dem Ergebnis in die Lobby zurück und fahren N Rennen.
## Der Host startet, sobald ein Mitspieler bereit ist (2 Runden, Quali an, Bots auffüllen).
## Freundesraum (Standard am Server): Clients brauchen NETCODE=<code>, der erste legt ihn fest.
## Casual-Raum: Server mit --room=casual, Clients mit NETCASUAL=<modus> NETPORT=<port>.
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
	if Net.active and not host:
		print("NETTEST zurück in der Lobby (Rennen %d)" % int(Net.get_meta("nt_round", 1)))
		Net.update_me({"ready": true})
		_watchdog()
		return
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
		Net.want_mode = OS.get_environment("NETCASUAL")   # Casual-Raum: Modus (einzel, gesamt, chaos, cup)
		var port := int(OS.get_environment("NETPORT")) if OS.get_environment("NETPORT") != "" else Net.PORT
		Net.join(ip, port, OS.get_environment("NETCODE"))   # Freundesraum: Raumcode
		print("NETTEST verbinde mit ", ip, ":", port)
	_watchdog()


func _watchdog() -> void:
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
	if not host and str(Net.settings.get("_room", "")) == "casual":
		if Net.racing():
			started = true
		print("NETTEST Casual-Raum: Modus %s, Phase %s, noch %.0f s, Strecken %s" % [Net.settings.get("mode"), Net.settings.get("_phase"), Net.room_end - Time.get_ticks_msec() / 1000.0, str(Net.settings.get("_vote_tracks"))])
		if not Net.has_meta("voted"):
			Net.set_meta("voted", true)
			Net.vote(1)
		return
	if not host and str(Net.settings.get("_room", "")) == "tour":
		started = true
		var ph := str(Net.settings.get("_phase", ""))
		var alive := 0
		for e in Net.settings.get("_ents", []):
			if int(e["out"]) == 0:
				alive += 1
		print("NETTEST Turnier: Phase %s, Stufe %d, noch %d im Turnier, %d Spieler im Raum" % [ph, int(Net.settings.get("_stage", 0)) + 1, alive, Net.players.size()])
		if ph == "done" and not Net.has_meta("tour_done"):
			Net.set_meta("tour_done", true)
			print("NETTEST Turnier-Endstand: ", Net.settings.get("_tour_res", []))
			print("NETTEST Preis: claimed=%s titel=%s skin=%s boxen=%d credits=%d" % [str(Game.tour_claimed), str(Game.titles_unlocked.has("testturnier_sieger")), str(Game.owns_skin("lack_turniersieger", 0)), Game.loot_boxes, Game.credits])
			get_tree().create_timer(1.0).timeout.connect(get_tree().quit)
		return
	if not host and Net.on_server():
		var want := int(OS.get_environment("NETWANT")) if OS.get_environment("NETWANT") != "" else 2
		if not started and Net.can_lead() and not Net.racing() and Net.players.size() >= want and Net.all_ready():
			started = true
			print("NETTEST ich bin Lobby-Leiter und starte")
			if Game.track_sel != int(Net.settings.get("track", 0)):
				Net.set_setting("track", Game.track_sel)
				await get_tree().create_timer(0.5).timeout
			Net.request_start()
		elif Net.racing():
			started = true
	elif not host and Net.players.size() >= 2:
		started = true
