class_name FriendsUI
## Freundesystem (Dennis 20.12.): gemeinsame Bausteine für Lobbys und die Freunde-Seite.
##   player_menu(): Fahrer in einer Lobby antippen -> Freundschaftsanfrage / Spieler meiden
##   invite():      Freund in den eigenen Raum einladen (Raum wird bei Bedarf erstellt) oder in die Party
##   row():         fokussierbare Zeile (Controller), Inhalt beliebig
##   bubble():      rote Zahl für offene Anfragen
## Daten: Account.social["friends"] (kommt mit jeder Anwesenheitsmeldung), Aktionen: Account.buddies().


## Auswahl für einen anderen Fahrer (Lobby, Casual-Raum)
static func player_menu(m, name: String) -> void:
	if name == "" or name == Game.player_name():
		return
	if not Account.logged_in():
		m.deny("Melde dich an, um Freunde hinzuzufügen")
		return
	MenuUI.sfx(m, "ok")
	var opts := []
	var body := ""
	if Account.is_friend(name):
		body = "%s ist schon dein Freund." % name
	elif Account.request_sent(name):
		body = "Deine Freundschaftsanfrage an %s ist unterwegs." % name
	else:
		opts.append(["FREUNDSCHAFTSANFRAGE SENDEN", func() -> void: act(m, "request", name)])
	if Account.is_avoided(name):
		opts.append(["NICHT MEHR MEIDEN", func() -> void: act(m, "unavoid", name)])
	else:
		opts.append(["SPIELER MEIDEN", func() -> void: act(m, "avoid", name)])
		if body == "":
			body = "Meiden: In Casual-Spielen landest du möglichst nicht mehr im selben Raum."
	m.choose(name, body, opts)


## Aktion an den Server schicken und das Ergebnis als Meldung zeigen
static func act(m, action: String, arg: Variant) -> void:
	var r: Dictionary = await Account.buddies(action, arg)
	if r.has("error"):
		m.deny(str(r["error"]))
	elif str(r.get("msg", "")) != "":
		m.toast(str(r["msg"]), MenuUI.GREEN)


## Freund zum Rennen einladen: im eigenen Freundesraum direkt, sonst erst einen Raum erstellen
static func invite_room(m, name: String) -> void:
	var code := ""
	if Net.active and str(Net.settings.get("_room", "")) == "friends":
		code = str(Net.settings.get("_code", Net.room_code))
	if code != "":
		var r: Dictionary = await Account.friends("invite", [name, code])
		if r.has("error"):
			m.deny(str(r["error"]))
		else:
			m.toast("Einladung an %s geschickt" % name, MenuUI.GREEN)
		return
	# noch kein Raum: erstellen, beitreten, dann einladen, sobald der Raum steht
	var c: Dictionary = await Account.friends("create")
	if c.has("error"):
		m.deny(str(c["error"]))
		return
	m.pending_invite = name
	m.open("netlobby", c)


static func invite_party(m, name: String) -> void:
	var e: String = await Account.party("invite", name)
	if e != "":
		m.deny(e)
	else:
		m.toast("Party-Einladung an %s geschickt" % name, MenuUI.GREEN)


## Fokussierbare Zeile: Knopf mit Rahmen, Inhalt (HBox) wird hineingelegt
static func row(content: Control, h: float = 58.0, base: Color = Color(0.03, 0.05, 0.08, 0.8), border: Color = Color(1, 1, 1, 0.1)) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, h)
	b.focus_mode = Control.FOCUS_ALL
	MenuUI.flat_button(b)
	b.add_theme_stylebox_override("normal", MenuUI.box(base, 12, 2, border, 12))
	b.add_theme_stylebox_override("hover", MenuUI.box(base.lightened(0.08), 12, 2, MenuUI.ORANGE_HI, 12))
	b.add_theme_stylebox_override("focus", MenuUI.box(Color(MenuUI.ORANGE, 0.22), 12, 3, MenuUI.ORANGE_HI, 12))
	b.add_theme_stylebox_override("pressed", MenuUI.box(Color(MenuUI.ORANGE, 0.3), 12, 3, MenuUI.ORANGE_HI, 12))
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 12
	content.offset_right = -12
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in content.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(content)
	b.focus_entered.connect(func() -> void: MenuUI.sfx(b, "move"))
	b.mouse_entered.connect(func() -> void:
		if not b.has_focus():
			b.grab_focus())
	return b


## Rote Zahl (offene Anfragen); unsichtbar bei 0
static func bubble(n: int, size: int = 22) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", MenuUI.box(MenuUI.RED, 99, 2, Color(1, 1, 1, 0.85), 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := MenuUI.lbl(str(n), size, Color.WHITE, "b")
	l.name = "N"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(size * 1.35, size * 1.35)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.visible = n > 0
	return p


static func set_bubble(p: PanelContainer, n: int) -> void:
	if p == null or not is_instance_valid(p):
		return
	(p.get_node("N") as Label).text = str(n) if n < 100 else "99+"
	p.visible = n > 0


## Statuspunkt + Text für einen Freund
static func state_text(st: String) -> String:
	return {"menu": "online", "race": "fährt gerade"}.get(st, "offline")


static func state_color(st: String) -> Color:
	return {"menu": MenuUI.GREEN, "race": MenuUI.ORANGE_HI}.get(st, Color(1, 1, 1, 0.25))
