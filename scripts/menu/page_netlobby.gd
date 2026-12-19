extends MenuPage
## Private Lobby mit Freunden (Direktverbindung, jeder an seinem eigenen PC).
##   Ohne Verbindung: Spiel eröffnen (Host) oder einem Spiel beitreten (IP-Adresse eingeben).
##   Oder dem dedizierten Kurvenfieber-Server beitreten (Adresse gespeichert, Dreieck = ändern).
##   In der Lobby: Fahrerliste, Renneinstellungen (nur der Host bzw. am Server der Lobby-Leiter), Bereit/Start.
## Netzwerk: scripts/net.gd (Autoload "Net"). Später kommt Steam dazu, die Seite bleibt gleich.

const WEATHERS := [["Abwechselnd", "auto"], ["Tag", "tag"], ["Abend", "abend"], ["Nacht", "nacht"], ["Regen", "regen"]]
const LAPS := [["Kurz", "kurz"], ["Normal", "normal"], ["Lang", "lang"]]

var box: Control
var view := ""           # "start", "connecting", "lobby"
var list_box: VBoxContainer
var rows_box: VBoxContainer
var go_btn: MenuEntry
var status_l: Label
var card_img: TextureRect
var card_t: Label
var card_s: Label
var connect_t := 0.0
var connect_to := ""
var built_lead := false   # Einstellungen wurden als Leiter aufgebaut (bei Wechsel neu bauen)
var built_racing := false


func build() -> void:
	crumb = "ONLINE · MIT FREUNDEN"
	title = "PRIVATE LOBBY"
	shot = "wide"
	blur = true
	show_car = false
	box = Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	Net.lobby_changed.connect(_on_lobby)
	Net.connected_ok.connect(_on_lobby)
	Net.connect_failed.connect(_on_failed)
	Net.disconnected.connect(_on_failed)


func enter(_a) -> void:
	if Net.active:
		# zurück aus Rennen oder Garage: eigene Daten (Fahrzeug, Skins) neu melden
		var me := Net.my_info()
		me["ready"] = false
		Net.update_me(me)
		_show_lobby()
	else:
		_show_start()


func back() -> bool:
	if view == "lobby" or view == "connecting":
		m.ask("Lobby verlassen?", "Du trennst die Verbindung." + (" Alle Mitspieler fliegen raus." if Net.hosting else ""), "VERLASSEN", func() -> void:
			Net.leave()
			_show_start())
		return true
	return false


func prompts() -> Array:
	if view == "lobby":
		return [["ok", "Auswählen"], ["extra", "Fahrzeug"], ["back", "Verlassen"]]
	if view == "start":
		return [["ok", "Auswählen"], ["extra", "Server-Adresse ändern"], ["back", "Zurück"]]
	return [["ok", "Auswählen"], ["back", "Zurück"]]


func on_input(e: InputEvent) -> bool:
	if view == "lobby" and MenuPage.is_extra(e):
		m.open("garage")
		return true
	if view == "start" and MenuPage.is_extra(e):
		_ask_server()
		return true
	return false


func _server_addr() -> String:
	return Game.server_addr if Game.server_addr != "" else Net.DEFAULT_SERVER


func _ask_server() -> void:
	m.keyboard(_server_addr(), "ADRESSE DES SERVERS", func(t: String) -> void:
		var ip := t.strip_edges().replace(",", ".").replace(" ", "")
		Game.server_addr = "" if ip == Net.DEFAULT_SERVER else ip
		Game.save_settings()
		_show_start())


func _clear() -> void:
	for c in box.get_children():
		c.queue_free()
	go_btn = null


# =====================================================================
#  Start: eröffnen oder beitreten
# =====================================================================
func _show_start() -> void:
	_clear()
	view = "start"
	var col := MenuUI.vbox(14)
	col.position = Vector2(92, 262)
	box.add_child(col)
	var srv_b := MenuEntry.make(1, "SERVER", "Kurvenfieber-Server · rund um die Uhr · " + _server_addr(), "", 820, 96)
	srv_b.pressed.connect(func() -> void: _do_join(_server_addr(), false))
	col.add_child(srv_b)
	var host_b := MenuEntry.make(2, "SPIEL ERÖFFNEN", "Du bist Gastgeber auf deinem PC", "", 820, 96)
	host_b.pressed.connect(_do_host)
	col.add_child(host_b)
	var join_b := MenuEntry.make(3, "BEITRETEN", "Adresse eingeben", "", 820, 96)
	join_b.pressed.connect(_ask_ip)
	col.add_child(join_b)
	if Game.last_ip != "" and Game.last_ip != _server_addr():
		var again := MenuEntry.make(4, "LETZTE ADRESSE", Game.last_ip, "", 820, 96)
		again.pressed.connect(func() -> void: _do_join(Game.last_ip))
		col.add_child(again)
	status_l = MenuUI.wrap(MenuUI.lbl("", 22, MenuUI.ORANGE_HI, "b"), 760)
	col.add_child(MenuUI.spacer(10))
	col.add_child(status_l)
	last_focus = srv_b
	# Hilfe rechts
	var card := MenuUI.panel(28, 18)
	card.position = Vector2(960, 262)
	card.custom_minimum_size = Vector2(860, 0)
	box.add_child(card)
	var cv := MenuUI.vbox(10)
	card.add_child(cv)
	cv.add_child(MenuPage.section("So spielt ihr zusammen"))
	for line in [
		"Am einfachsten: SERVER. Kein VPN nötig, wer zuerst in der Lobby ist, wählt Strecke und startet.",
		"Oder auf einem eigenen PC (Radmin VPN):",
		"1.  Alle installieren Radmin VPN (kostenlos) und treten demselben Netzwerk bei.",
		"2.  Einer eröffnet das Spiel. Seine Adresse steht unten (Radmin: beginnt mit 26.).",
		"3.  Die anderen wählen BEITRETEN und geben diese Adresse ein.",
		"4.  Alle drücken BEREIT, der Gastgeber startet. Freie Plätze füllen Bots auf.",
	]:
		cv.add_child(MenuUI.wrap(MenuUI.lbl(line, 21, MenuUI.TEXT, "s"), 800))
	cv.add_child(MenuUI.spacer(8))
	cv.add_child(MenuPage.section("Deine Adressen"))
	var ips := Net.local_addresses()
	if ips.is_empty():
		cv.add_child(MenuUI.lbl("keine Netzwerkadresse gefunden", 21, MenuUI.MUTED, "s"))
	for ip in ips.slice(0, 4):
		var radmin: bool = str(ip).begins_with("26.")
		cv.add_child(MenuUI.lbl(str(ip) + ("   ← Radmin VPN" if radmin else ""), 26 if radmin else 21, MenuUI.ORANGE_HI if radmin else MenuUI.MUTED, "b" if radmin else "s"))
	cv.add_child(MenuUI.lbl("Port %d (UDP) · ohne VPN muss der Gastgeber ihn im Router freigeben" % Net.PORT, 18, MenuUI.FAINT, "s"))
	m.set_prompts(prompts())
	_focus_later()


func _do_host() -> void:
	if Net.host():
		MenuUI.sfx(self, "ok")
		_show_lobby()
	else:
		m.deny(Net.last_error)


func _ask_ip() -> void:
	m.keyboard(Game.last_ip, "ADRESSE DES GASTGEBERS", func(t: String) -> void:
		var ip := t.strip_edges().replace(",", ".").replace(" ", "")
		if ip != "":
			_do_join(ip))


func _do_join(ip: String, remember: bool = true) -> void:
	if remember:
		Game.last_ip = ip
		Game.save_settings()
	connect_to = ip
	if not Net.join(ip):
		m.deny(Net.last_error)
		return
	view = "connecting"
	connect_t = 0.0
	if status_l != null:
		status_l.text = "Verbinde mit %s …" % ip


func _on_failed(reason: String) -> void:
	if not is_visible_in_tree():
		return
	m.toast(reason, MenuUI.RED)
	_show_start()
	if status_l != null:
		status_l.text = reason


func _process(dt: float) -> void:
	if not visible:
		return
	if view == "connecting":
		connect_t += dt
		if status_l != null:
			status_l.text = "Verbinde mit %s … %d s" % [connect_to, int(connect_t)]
		if connect_t > 12.0:
			Net.leave()
			_on_failed("Keine Antwort von %s. Adresse prüfen (eigener PC: VPN an?, Server: läuft er?)." % connect_to)
	elif view == "lobby" and go_btn != null and Net.can_lead():
		if Net.racing():
			go_btn.sub = "Rennen läuft noch, gleich geht's los"
		else:
			go_btn.sub = "Alle bereit: Rennen starten" if Net.all_ready() else "Warte, bis alle BEREIT sind"
		go_btn.queue_redraw()


# =====================================================================
#  Lobby
# =====================================================================
func _on_lobby() -> void:
	if not is_visible_in_tree():
		return
	if view != "lobby":
		_show_lobby()
	else:
		if built_lead != Net.can_lead() or built_racing != Net.racing():
			_build_rows()   # Leiter gewechselt oder Rennen begonnen/beendet
			_focus_later()
		_fill_list()
		_fill_card()


func _show_lobby() -> void:
	if not Net.active:
		_show_start()
		return
	if Net.is_client() and Net.players.is_empty():
		view = "connecting"   # noch keine Lobby-Daten vom Host
		return
	_clear()
	view = "lobby"
	# Fahrerliste links
	var lp := MenuUI.panel(22, 18)
	lp.position = Vector2(92, 250)
	lp.custom_minimum_size = Vector2(800, 640)
	box.add_child(lp)
	var lv := MenuUI.vbox(10)
	lp.add_child(lv)
	lv.add_child(MenuPage.section("Fahrer"))
	list_box = MenuUI.vbox(8)
	lv.add_child(list_box)
	# Einstellungen + Karte rechts
	var right := MenuUI.vbox(10)
	right.position = Vector2(940, 250)
	box.add_child(right)
	var card := Panel.new()
	card.custom_minimum_size = Vector2(880, 250)
	card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	card.add_theme_stylebox_override("panel", MenuUI.box(Color(0.04, 0.06, 0.1, 0.9), 18, 0, Color.TRANSPARENT, 0))
	right.add_child(card)
	card_img = MenuUI.tex_rect(null)
	card_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(card_img)
	var sh := MenuUI.grad_rect(Color(0, 0, 0, 0), Color(0.01, 0.02, 0.04, 0.94))
	sh.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(sh)
	var cv := MenuUI.vbox(0)
	cv.position = Vector2(28, 140)
	card.add_child(cv)
	card_s = MenuUI.lbl("", 20, MenuUI.ORANGE_HI, "b")
	cv.add_child(card_s)
	card_t = MenuUI.lbl("", 48, MenuUI.TEXT, "t")
	cv.add_child(card_t)
	rows_box = MenuUI.vbox(6)
	right.add_child(rows_box)
	_build_rows()
	_fill_list()
	_fill_card()
	m.set_prompts(prompts())
	_focus_later()


func _build_rows() -> void:
	for c in rows_box.get_children():
		c.queue_free()
	var w := 880.0
	var host := Net.can_lead()
	built_lead = host
	built_racing = Net.racing()
	var tn := []
	for i in Track.LAYOUTS.size():
		tn.append(Track.LAYOUTS[i]["name"])
	var rows: Array[MenuRow] = []
	rows.append(MenuRow.option("Strecke", tn, func() -> int: return int(Net.settings.get("track", 0)), func(i: int) -> void: Net.set_setting("track", i), w))
	rows.append(MenuRow.option("Renndauer", LAPS.map(func(x): return x[0]), func() -> int: return maxi(0, LAPS.map(func(x): return x[1]).find(Net.settings.get("laps", "normal"))), func(i: int) -> void: Net.set_setting("laps", LAPS[i][1]), w))
	rows.append(MenuRow.option("Qualifying", ["Aus", "An"], func() -> int: return 1 if Net.settings.get("quali", true) else 0, func(i: int) -> void: Net.set_setting("quali", i == 1), w))
	rows.append(MenuRow.option("Freie Plätze", ["Leer lassen", "Mit Bots auffüllen"], func() -> int: return 1 if Net.settings.get("bots", true) else 0, func(i: int) -> void: Net.set_setting("bots", i == 1), w))
	rows.append(MenuRow.option("Bot-Stärke", ["Einfach", "Normal", "Schwer", "Hardcore"], func() -> int: return int(Net.settings.get("diff", 1)), func(i: int) -> void: Net.set_setting("diff", i), w))
	rows.append(MenuRow.option("Tageszeit und Wetter", WEATHERS.map(func(x): return x[0]), func() -> int: return maxi(0, WEATHERS.map(func(x): return x[1]).find(Net.settings.get("weather", "auto"))), func(i: int) -> void: Net.set_setting("weather", WEATHERS[i][1]), w))
	for r in rows:
		if not host:
			r.disabled = true
			r.focus_mode = Control.FOCUS_NONE
			r.modulate.a = 0.75
		rows_box.add_child(r)
	rows_box.add_child(MenuUI.spacer(8))
	if host:
		go_btn = MenuEntry.make(0, "RENNEN STARTEN", "", "", w, 84)
		go_btn.pressed.connect(_start)
	else:
		go_btn = MenuEntry.make(0, "BEREIT", ("Der Lobby-Leiter" if Net.on_server() else "Der Gastgeber") + " startet das Rennen", "", w, 84)
		go_btn.pressed.connect(_toggle_ready)
	rows_box.add_child(go_btn)
	last_focus = go_btn


func _fill_card() -> void:
	if card_img == null or not is_instance_valid(card_img):
		return
	var tr := clampi(int(Net.settings.get("track", 0)), 0, Track.LAYOUTS.size() - 1)
	var L: Dictionary = Track.LAYOUTS[tr]
	card_img.texture = MenuUI.load_tex("res://assets/ui/tracks/%d.jpg" % tr)
	card_t.text = str(L["name"]).to_upper()
	var n := Net.players.size()
	card_s.text = "%s · %.1f KM · %d %s%s" % [str(L["kind"]).to_upper(), Game.track_len(tr) / 1000.0, n, "SPIELER" if n != 1 else "SPIELER",
		" + %d BOTS" % (Net.MAX_PLAYERS - n) if Net.settings.get("bots", true) and n < Net.MAX_PLAYERS else ""]
	for r in rows_box.get_children():
		if r is MenuRow:
			r.queue_redraw()


func _fill_list() -> void:
	if list_box == null or not is_instance_valid(list_box):
		return
	for c in list_box.get_children():
		c.queue_free()
	var ids := Net.players.keys()
	ids.sort()
	for id in ids:
		var p: Dictionary = Net.players[id]
		list_box.add_child(_player_row(int(id), p))
	for i in range(ids.size(), Net.MAX_PLAYERS):
		var e := PanelContainer.new()
		e.add_theme_stylebox_override("panel", MenuUI.box(Color(1, 1, 1, 0.03), 12, 2, Color(1, 1, 1, 0.08), 12))
		e.custom_minimum_size = Vector2(0, 58)
		var l := MenuUI.lbl("frei" + (" · Bot" if Net.settings.get("bots", true) else ""), 20, MenuUI.FAINT, "s")
		e.add_child(l)
		list_box.add_child(e)
	if go_btn != null and not Net.can_lead() and Net.players.has(Net.my_id):
		var rd: bool = Net.players[Net.my_id].get("ready", false)
		go_btn.ttl = "BEREIT ✓" if rd else "BEREIT"
		go_btn.sub = ("Warte auf den Lobby-Leiter …" if Net.on_server() else "Warte auf den Gastgeber …") if rd else "Drücken, wenn du startklar bist"
		if Net.racing():
			go_btn.sub = "Rennen läuft gerade. Du bist in der nächsten Runde dabei."
		go_btn.queue_redraw()


func _player_row(id: int, p: Dictionary) -> Control:
	var me := id == Net.my_id
	var c := PanelContainer.new()
	var st := MenuUI.box(Color(MenuUI.ORANGE, 0.16) if me else Color(0.03, 0.05, 0.08, 0.8), 12, 2, MenuUI.ORANGE if me else Color(1, 1, 1, 0.1), 12)
	c.add_theme_stylebox_override("panel", st)
	c.custom_minimum_size = Vector2(0, 58)
	var h := MenuUI.hbox(14)
	c.add_child(h)
	var av := MenuUI.tex_rect(ProfilePages.my_avatar() if me else ProfilePages.avatar_tex(int(p.get("avatar", 0))), false)
	av.custom_minimum_size = Vector2(40, 40)
	h.add_child(av)
	var nm := MenuUI.lbl(str(p.get("name", "Spieler")), 24, MenuUI.TEXT, "b")
	nm.custom_minimum_size.x = 260
	h.add_child(nm)
	var vi := clampi(int(p.get("veh", 0)), 0, Vehicles.LIST.size() - 1)
	var vl := MenuUI.lbl(str(Vehicles.LIST[vi]["name"]), 20, MenuUI.MUTED, "s")
	vl.custom_minimum_size.x = 200
	h.add_child(vl)
	if id == 1:
		h.add_child(MenuUI.badge("GASTGEBER", MenuUI.GOLD))
	elif Net.on_server() and id == int(Net.settings.get("_leader", 0)):
		h.add_child(MenuUI.badge("LEITER", MenuUI.GOLD))
	elif bool(p.get("ready", false)):
		h.add_child(MenuUI.badge("BEREIT", MenuUI.GREEN))
	else:
		h.add_child(MenuUI.lbl("nicht bereit", 18, MenuUI.FAINT, "s"))
	return c


func _toggle_ready() -> void:
	if not Net.players.has(Net.my_id):
		return
	var rd: bool = not bool(Net.players[Net.my_id].get("ready", false))
	Net.update_me({"ready": rd})
	MenuUI.sfx(self, "ok")


func _start() -> void:
	if Net.racing():
		m.deny("Auf dem Server läuft noch ein Rennen")
		return
	if not Net.all_ready():
		m.deny("Noch nicht alle Mitspieler sind bereit")
		return
	MenuUI.sfx(self, "ok")
	Net.request_start()


func _focus_later() -> void:
	await get_tree().process_frame
	if is_visible_in_tree():
		focus_default()
