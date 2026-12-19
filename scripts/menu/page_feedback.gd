extends MenuPage
## Feedback im Spiel (Dennis 19.12.): links neue Rückmeldung (Kategorie, Titel, Beschreibung),
## rechts die eigenen Rückmeldungen mit Status und Belohnung. Gleiche Datenbank wie auf
## kurvenfieber.eu (Konto-Seite), Dennis gibt sie in der Verwaltung frei.

const CATS := [["bug", "Fehler / Bug"], ["strecke", "Strecke"], ["steuerung", "Steuerung & Fahrgefühl"], ["grafik", "Grafik & Sound"],
	["online", "Online & Verbindung"], ["idee", "Idee / Wunsch"], ["sonstiges", "Sonstiges"]]

var form: VBoxContainer
var list_sc: ScrollContainer
var list_box: VBoxContainer
var cat_i := 0
var f_title := ""
var f_body := ""
var e_title: MenuEntry
var e_body: MenuEntry
var e_send: MenuEntry
var cat_row: MenuRow
var sending := false


func build() -> void:
	crumb = "CLOSED ALPHA"
	title = "FEEDBACK"
	shot = "side"
	blur = true
	show_car = false
	var left := MenuUI.panel(26, 16)
	left.position = Vector2(80, 262)
	left.custom_minimum_size = Vector2(820, 0)
	add_child(left)
	form = MenuUI.vbox(10)
	left.add_child(form)
	form.add_child(MenuUI.lbl("NEUE RÜCKMELDUNG", 20, MenuUI.ORANGE_HI, "b"))
	form.add_child(MenuUI.wrap(MenuUI.lbl("Bugs, Ideen, Lob oder Kritik: alles hilft. Je genauer (Strecke, Runde, was ist passiert), desto besser. Freigegebenes Feedback wird im Spiel belohnt.", 20, MenuUI.MUTED, "s"), 760))
	var names := []
	for c in CATS:
		names.append(c[1])
	cat_row = MenuRow.option("Kategorie", names, func() -> int: return cat_i, func(i: int) -> void: cat_i = i, 768)
	form.add_child(cat_row)
	track_focus(cat_row)
	e_title = MenuEntry.make(0, "TITEL", "z. B. Hafen: Kran schiebt mich durch die Wand", "", 768, 70)
	e_title.pressed.connect(func() -> void:
		MenuUI.sfx(self, "ok")
		m.keyboard(f_title, "TITEL (3 BIS 120 ZEICHEN)", func(t: String) -> void:
			f_title = t
			_upd(), 120))
	e_title.show_sub = true
	form.add_child(e_title)
	track_focus(e_title)
	e_body = MenuEntry.make(0, "BESCHREIBUNG", "Was ist passiert? Wo genau?", "", 768, 70)
	e_body.pressed.connect(func() -> void:
		MenuUI.sfx(self, "ok")
		m.keyboard(f_body, "BESCHREIBUNG (MIND. 10 ZEICHEN)", func(t: String) -> void:
			f_body = t
			_upd(), 1000))
	e_body.show_sub = true
	form.add_child(e_body)
	track_focus(e_body)
	e_send = MenuEntry.make(0, "SENDEN", "", "", 768, 70)
	e_send.pressed.connect(_send)
	form.add_child(e_send)
	track_focus(e_send)
	# rechts: eigene Rückmeldungen
	var right := MenuUI.panel(26, 16)
	right.position = Vector2(940, 262)
	right.custom_minimum_size = Vector2(900, 690)
	add_child(right)
	var rv := MenuUI.vbox(10)
	right.add_child(rv)
	rv.add_child(MenuUI.lbl("DEINE RÜCKMELDUNGEN", 20, MenuUI.ORANGE_HI, "b"))
	list_sc = ScrollContainer.new()
	list_sc.custom_minimum_size = Vector2(848, 610)
	list_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(list_sc)
	list_box = MenuUI.vbox(10)
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_sc.add_child(list_box)


func enter(_a) -> void:
	_upd()
	_load()


func _upd() -> void:
	e_title.sub = f_title if f_title != "" else "z. B. Hafen: Kran schiebt mich durch die Wand"
	e_body.sub = (f_body.left(46) + ("…" if f_body.length() > 46 else "")) if f_body != "" else "Was ist passiert? Wo genau?"
	e_title.queue_redraw()
	e_body.queue_redraw()


func _load() -> void:
	_set_list_msg("Lade deine Rückmeldungen …")
	var r: Dictionary = await Account.feedback_list()
	if r.has("error"):
		_set_list_msg(str(r["error"]))
		return
	_show_items(r.get("items", []))


func _set_list_msg(t: String) -> void:
	for c in list_box.get_children():
		c.queue_free()
	list_box.add_child(MenuUI.wrap(MenuUI.lbl(t, 21, MenuUI.MUTED, "s"), 820))


func _show_items(items: Array) -> void:
	for c in list_box.get_children():
		c.queue_free()
	if items.is_empty():
		list_box.add_child(MenuUI.wrap(MenuUI.lbl("Noch keine Rückmeldungen. Deine erste kannst du links schreiben.", 21, MenuUI.MUTED, "s"), 820))
		return
	for it in items:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", MenuUI.box(Color(1, 1, 1, 0.05), 12, 1, Color(1, 1, 1, 0.08), 16))
		var v := MenuUI.vbox(4)
		p.add_child(v)
		var h := MenuUI.hbox(10)
		var st := str(it.get("status", "offen"))
		var col: Color = {"offen": MenuUI.BLUE, "belohnt": MenuUI.GREEN, "abgelehnt": MenuUI.RED}.get(st, MenuUI.BLUE)
		h.add_child(MenuUI.badge(str(it.get("status_name", st)).to_upper(), col))
		h.add_child(MenuUI.lbl(str(it.get("category_name", "")), 18, MenuUI.FAINT, "s"))
		h.add_child(MenuUI.lbl(str(it.get("created_at", "")).left(10), 18, MenuUI.FAINT, "s"))
		v.add_child(h)
		v.add_child(MenuUI.wrap(MenuUI.lbl(str(it.get("title", "")), 24, MenuUI.TEXT, "b"), 800))
		v.add_child(MenuUI.wrap(MenuUI.lbl(str(it.get("body", "")).left(240), 18, MenuUI.MUTED, "s"), 800))
		if str(it.get("reward", "")) != "":
			v.add_child(MenuUI.wrap(MenuUI.lbl("Belohnung: " + str(it["reward"]), 19, MenuUI.GOLD, "b"), 800))
		if str(it.get("reply", "")) != "":
			v.add_child(MenuUI.wrap(MenuUI.lbl("Antwort: " + str(it["reply"]), 19, MenuUI.TEXT, "s"), 800))
		list_box.add_child(p)


func _send() -> void:
	if sending:
		return
	if f_title.strip_edges().length() < 3:
		m.deny("Der Titel braucht mindestens 3 Zeichen")
		return
	if f_body.strip_edges().length() < 10:
		m.deny("Die Beschreibung braucht mindestens 10 Zeichen")
		return
	sending = true
	MenuUI.sfx(self, "ok")
	m.toast("Wird gesendet …")
	var r: Dictionary = await Account.feedback_send(CATS[cat_i][0], f_title.strip_edges(), f_body.strip_edges())
	sending = false
	if r.has("error"):
		m.deny(str(r["error"]))
		return
	MenuUI.sfx(self, "buy")
	m.toast("Danke für dein Feedback!", MenuUI.GREEN)
	f_title = ""
	f_body = ""
	_upd()
	_show_items(r.get("items", []))


func first_focus() -> Control:
	return cat_row
