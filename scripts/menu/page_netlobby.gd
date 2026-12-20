extends MenuPage
## Mit Freunden (Dennis 20.12.): nur noch über den Kurvenfieber-Server, in einem privaten Raum mit Raumcode.
##   Ohne Verbindung: RAUM ERSTELLEN (Homepage gibt freien Freundesraum + Code) oder MIT CODE BEITRETEN.
##   In der Lobby: Raumcode groß, EINLADEN per Fahrername, Fahrerliste, Renneinstellungen (nur der
##   Lobby-Leiter = wer den Raum erstellt hat bzw. danach der am längsten Anwesende), Bereit/Start.
##   Einladungen und Party-Folgen kommen über main_menu.gd (_on_social) mit {"port", "code"} hierher.
## Netzwerk: scripts/net.gd (Autoload "Net"), Räume: homepage/app/social.php.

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
var code_l: Label


func build() -> void:
	crumb = "ONLINE · MIT FREUNDEN"
	title = "MIT FREUNDEN"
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


func enter(a) -> void:
	var in_room := Net.active and Net.room_code != ""
	if a is Dictionary and a.has("code") and not (in_room and Net.room_code == str(a["code"])):
		if Net.active:
			Net.leave()
		_clear()
		view = "start"
		_build_start()
		if a.has("port"):
			_connect(int(a["port"]), str(a["code"]))   # Einladung angenommen oder Party folgt
		else:
			_join_code(str(a["code"]))
		return
	if Net.active and Net.on_server() and str(Net.settings.get("_room", "")) == "friends":
		# zurück aus Rennen oder Garage: eigene Daten (Fahrzeug, Skins) neu melden
		var me := Net.my_info()
		me["ready"] = false
		Net.update_me(me)
		_show_lobby()
	else:
		if Net.active:
			Net.leave()   # z. B. noch in einem Casual-Raum
		_show_start()


func leave() -> void:
	if view == "busy":
		view = "start"   # laufende Anfrage an die Homepage verwerfen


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
	return [["ok", "Auswählen"], ["back", "Zurück"]]


func on_input(e: InputEvent) -> bool:
	if view == "lobby" and MenuPage.is_extra(e):
		m.open("garage")
		return true
	return false


func _server_addr() -> String:
	return Game.server_addr if Game.server_addr != "" else Net.DEFAULT_SERVER


func _clear() -> void:
	for c in box.get_children():
		c.queue_free()
	go_btn = null


# =====================================================================
#  Start: Raum erstellen oder mit Code beitreten
# =====================================================================
func _show_start() -> void:
	_clear()
	view = "start"
	_build_start()
	m.set_prompts(prompts())
	_focus_later()


func _build_start() -> void:
	var col := MenuUI.vbox(14)
	col.position = Vector2(92, 262)
	box.add_child(col)
	var make_b := MenuEntry.make(1, "RAUM ERSTELLEN", "Privat · du bist Leiter", "", 820, 96)
	make_b.pressed.connect(_create)
	col.add_child(make_b)
	var code_b := MenuEntry.make(2, "MIT CODE BEITRETEN", "Code eingeben", "", 820, 96)
	code_b.pressed.connect(_ask_code)
	col.add_child(code_b)
	status_l = MenuUI.wrap(MenuUI.lbl("", 22, MenuUI.ORANGE_HI, "b"), 760)
	col.add_child(MenuUI.spacer(10))
	col.add_child(status_l)
	last_focus = make_b
	# Hilfe rechts
	var card := MenuUI.panel(28, 18)
	card.position = Vector2(960, 262)
	card.custom_minimum_size = Vector2(860, 0)
	box.add_child(card)
	var cv := MenuUI.vbox(10)
	card.add_child(cv)
	cv.add_child(MenuPage.section("So spielt ihr zusammen"))
	for line in [
		"1.  Einer drückt RAUM ERSTELLEN. Der Raum läuft auf dem Kurvenfieber-Server, kein VPN und keine Portfreigabe nötig.",
		"2.  In der Lobby steht groß der Raumcode. Gib ihn deinen Freunden, oder drücke EINLADEN und gib ihren Fahrernamen ein.",
		"3.  Freunde wählen MIT CODE BEITRETEN oder nehmen die Einladung im Spiel an.",
		"4.  Alle drücken BEREIT, der Lobby-Leiter wählt Strecke und startet. Freie Plätze füllen Bots auf.",
		"Bist du in einer Party, kommen deine Party-Mitglieder automatisch mit in deinen Raum.",
	]:
		cv.add_child(MenuUI.wrap(MenuUI.lbl(line, 21, MenuUI.TEXT, "s"), 800))


func _need_login() -> bool:
	if Account.logged_in():
		return false
	m.deny("Für Mit Freunden musst du angemeldet sein")
	return true


func _set_status(txt: String) -> void:
	if status_l != null and is_instance_valid(status_l):
		status_l.text = txt


func _create() -> void:
	if _need_login() or view != "start":
		return
	MenuUI.sfx(self, "ok")
	view = "busy"
	_set_status("Raum wird auf dem Server angelegt …")
	var r: Dictionary = await Account.friends("create")
	if view != "busy":
		return
	view = "start"
	if r.has("error"):
		_set_status(str(r["error"]))
		m.deny(str(r["error"]))
		return
	_connect(int(r["port"]), str(r["code"]))


func _ask_code() -> void:
	if _need_login():
		return
	m.keyboard("", "RAUMCODE", func(t: String) -> void:
		var c := t.strip_edges().to_upper().replace(" ", "").replace("-", "")
		if c != "":
			_join_code(c), 8)


func _join_code(code: String) -> void:
	if _need_login():
		return
	view = "busy"
	_set_status("Suche Raum %s …" % code)
	var r: Dictionary = await Account.friends("join", code)
	if view != "busy":
		return
	view = "start"
	if r.has("error"):
		_set_status(str(r["error"]))
		m.deny(str(r["error"]))
		return
	_connect(int(r["port"]), str(r["code"]))


func _connect(port: int, code: String) -> void:
	Net.want_mode = ""
	connect_to = code
	if not Net.join(_server_addr(), port, code):
		m.deny(Net.last_error)
		return
	view = "connecting"
	connect_t = 0.0
	_set_status("Verbinde mit Raum %s …" % code)


func _invite() -> void:
	m.keyboard("", "FAHRERNAME EINLADEN", func(t: String) -> void:
		var nm := t.strip_edges()
		if nm == "":
			return
		var r: Dictionary = await Account.friends("invite", [nm, str(Net.settings.get("_code", Net.room_code))])
		if r.has("error"):
			m.deny(str(r["error"]))
		else:
			m.toast("Einladung an %s geschickt" % nm, MenuUI.GREEN), 16)


func _on_failed(reason: String) -> void:
	if not is_visible_in_tree():
		return
	m.toast(reason, MenuUI.RED)
	_show_start()
	_set_status(reason)


func _process(dt: float) -> void:
	if not visible:
		return
	if view == "connecting":
		connect_t += dt
		if status_l != null:
			status_l.text = "Verbinde mit Raum %s … %d s" % [connect_to, int(connect_t)]
		if connect_t > 12.0:
			Net.leave()
			_on_failed("Der Kurvenfieber-Server antwortet nicht. Bitte gleich nochmal versuchen.")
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
		if code_l != null and is_instance_valid(code_l):
			code_l.text = str(Net.settings.get("_code", Net.room_code))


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
	if Net.on_server():
		var ch := MenuUI.hbox(18)
		ch.add_child(MenuUI.lbl("RAUMCODE", 22, MenuUI.MUTED, "b"))
		code_l = MenuUI.title(str(Net.settings.get("_code", Net.room_code)), 56)
		code_l.custom_minimum_size.x = 200
		ch.add_child(code_l)
		var inv := MenuEntry.make(0, "EINLADEN", "", "", 205, 64)
		inv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		inv.pressed.connect(_invite)
		ch.add_child(inv)
		var fr := MenuEntry.make(0, "FREUNDE", "", "", 205, 64)
		fr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fr.pressed.connect(func() -> void:
			MenuUI.sfx(fr, "ok")
			m.open("friends"))
		ch.add_child(fr)
		lv.add_child(ch)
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
	_send_pending_invite()


## Aus der Freundesliste "Zum Rennen einladen" ohne eigenen Raum: Raum ist jetzt da, Einladung schicken
func _send_pending_invite() -> void:
	var nm: String = m.pending_invite
	if nm == "" or not Net.on_server():
		return
	m.pending_invite = ""
	var r: Dictionary = await Account.friends("invite", [nm, str(Net.settings.get("_code", Net.room_code))])
	if r.has("error"):
		m.deny(str(r["error"]))
	else:
		m.toast("Einladung an %s geschickt" % nm, MenuUI.GREEN)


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
	var fo := get_viewport().gui_get_focus_owner()
	var had := str(fo.get_meta("key", "")) if fo != null and list_box.is_ancestor_of(fo) else ""
	for c in list_box.get_children():
		c.queue_free()
	var ids := Net.players.keys()
	ids.sort()
	var refocus: Control = null
	for id in ids:
		var p: Dictionary = Net.players[id]
		var row := _player_row(int(id), p)
		list_box.add_child(row)
		if had != "" and str(row.get_meta("key", "")) == had:
			refocus = row
	if had != "":
		(func() -> void:
			if refocus != null and is_instance_valid(refocus):
				refocus.grab_focus()
			else:
				focus_default()).call_deferred()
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
	var h := MenuUI.hbox(14)
	var c: Control
	if me or not Net.on_server():
		c = PanelContainer.new()
		var st := MenuUI.box(Color(MenuUI.ORANGE, 0.16) if me else Color(0.03, 0.05, 0.08, 0.8), 12, 2, MenuUI.ORANGE if me else Color(1, 1, 1, 0.1), 12)
		c.add_theme_stylebox_override("panel", st)
		c.custom_minimum_size = Vector2(0, 58)
		c.add_child(h)
	else:
		# andere Fahrer: auswählbar -> Freundschaftsanfrage / meiden (Dennis 20.12.)
		var pname := str(p.get("name", ""))
		c = FriendsUI.row(h)
		c.set_meta("key", "p:%d" % id)
		(c as Button).pressed.connect(func() -> void: FriendsUI.player_menu(m, pname))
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
	if not me and Account.is_friend(str(p.get("name", ""))):
		h.add_child(MenuUI.badge("FREUND", MenuUI.BLUE))
	return c


func social_changed() -> void:
	if view == "lobby":
		_fill_list()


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
