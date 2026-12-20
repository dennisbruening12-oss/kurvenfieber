extends MenuPage
## Freunde (Dennis 20.12.): Freundesliste mit Status, Anfragen annehmen/ablehnen, Freund hinzufügen
## (Fahrername), Freunde zum Rennen oder in die Party einladen, gemiedene Spieler verwalten.
## Gleiche Daten wie auf kurvenfieber.eu (Konto > Freunde). Bausteine: friends_ui.gd.

var list: VBoxContainer
var scroll: ScrollContainer
var add_btn: MenuEntry
var count_l: Label
var _sig := ""


func build() -> void:
	crumb = "ONLINE"
	title = "FREUNDE"
	shot = "wide"
	blur = true
	show_car = false
	var left := MenuUI.panel(22, 18)
	left.position = Vector2(92, 250)
	left.custom_minimum_size = Vector2(900, 650)
	add_child(left)
	var lv := MenuUI.vbox(12)
	left.add_child(lv)
	var top := MenuUI.hbox(18)
	add_btn = MenuEntry.make(0, "FREUND HINZUFÜGEN", "", "plus", 520, 66)
	add_btn.pressed.connect(_add)
	track_focus(add_btn)
	top.add_child(add_btn)
	count_l = MenuUI.lbl("", 20, MenuUI.MUTED, "b")
	count_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(count_l)
	lv.add_child(top)
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(856, 540)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.follow_focus = true
	lv.add_child(scroll)
	list = MenuUI.vbox(8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	# rechts: kurze Erklärung
	var info := MenuUI.panel(26, 18)
	info.position = Vector2(1040, 250)
	info.custom_minimum_size = Vector2(780, 0)
	add_child(info)
	var iv := MenuUI.vbox(10)
	info.add_child(iv)
	iv.add_child(MenuPage.section("So funktioniert's"))
	for t in [
		"Freund hinzufügen: Fahrername eingeben. Sobald die Anfrage angenommen ist, steht ihr gegenseitig in der Liste.",
		"In jeder Lobby (Mit Freunden, Casual, Party) kannst du einen Fahrer auswählen und direkt eine Anfrage schicken.",
		"Freund antippen: zum Rennen einladen (dein Raum wird bei Bedarf erstellt) oder in deine Party holen.",
		"Spieler meiden: Mit diesem Fahrer landest du in Casual-Spielen möglichst nicht mehr im selben Raum.",
		"Alles gilt auch auf kurvenfieber.eu unter Konto > Freunde.",
	]:
		iv.add_child(MenuUI.wrap(MenuUI.lbl("•  " + t, 21, MenuUI.TEXT, "s"), 720))


func enter(_a) -> void:
	_sig = ""
	_fill()


func social_changed() -> void:
	_fill()


func account_changed() -> void:
	_fill()


func prompts() -> Array:
	return [["ok", "Auswählen"], ["alt", "Hinzufügen"], ["back", "Zurück"]]


func on_input(e: InputEvent) -> bool:
	if is_alt(e):
		_add()
		return true
	return false


func first_focus() -> Control:
	for c in list.get_children():
		if c is Button:
			return c
	return add_btn


func _add() -> void:
	if not Account.logged_in():
		m.deny("Melde dich an, um Freunde hinzuzufügen")
		return
	MenuUI.sfx(self, "ok")
	m.keyboard("", "FAHRERNAME DEINES FREUNDES", func(n: String) -> void:
		n = n.strip_edges()
		if n != "":
			FriendsUI.act(m, "request", n), 20)


# ---------------------------------------------------------------- Liste
func _fill() -> void:
	if list == null:
		return
	var d := Account.friends_data()
	var sig := JSON.stringify(d)
	if sig == _sig:
		return
	_sig = sig
	var had_focus := ""
	var fo := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if fo != null and list.is_ancestor_of(fo):
		had_focus = str(fo.get_meta("key", ""))
	for c in list.get_children():
		c.queue_free()
	var friends: Array = d.get("list", [])
	var reqs: Array = d.get("requests", [])
	var sent: Array = d.get("sent", [])
	var avoid: Array = d.get("avoid", [])
	var online := 0
	for f in friends:
		if str(f.get("state", "offline")) != "offline":
			online += 1
	count_l.text = "%d Freunde · %d online" % [friends.size(), online] if Account.logged_in() else ""
	if not Account.logged_in():
		list.add_child(MenuUI.wrap(MenuUI.lbl("Melde dich unter Einstellungen > Konto an, um Freunde zu sehen.", 22, MenuUI.MUTED, "s"), 820))
		return
	var focus_to: Control = null
	if not reqs.is_empty():
		var sh := MenuPage.section("Anfragen an dich")
		sh.add_child(FriendsUI.bubble(reqs.size(), 18))
		list.add_child(sh)
		for r in reqs:
			var b := _req_row(r)
			list.add_child(b)
			if str(b.get_meta("key")) == had_focus:
				focus_to = b
	list.add_child(MenuPage.section("Deine Freunde"))
	if friends.is_empty():
		list.add_child(MenuUI.wrap(MenuUI.lbl("Noch keine Freunde. Füge jemanden per Fahrername hinzu oder schick in einer Lobby eine Anfrage.", 20, MenuUI.FAINT, "s"), 820))
	for f in friends:
		var b := _friend_row(f)
		list.add_child(b)
		if str(b.get_meta("key")) == had_focus:
			focus_to = b
	if not sent.is_empty():
		list.add_child(MenuUI.spacer(6))
		list.add_child(MenuPage.section("Deine offenen Anfragen"))
		for s in sent:
			var b := _sent_row(s)
			list.add_child(b)
			if str(b.get_meta("key")) == had_focus:
				focus_to = b
	if not avoid.is_empty():
		list.add_child(MenuUI.spacer(6))
		list.add_child(MenuPage.section("Gemiedene Spieler"))
		for a in avoid:
			var b := _avoid_row(str(a))
			list.add_child(b)
			if str(b.get_meta("key")) == had_focus:
				focus_to = b
	if had_focus != "":
		(func() -> void:
			if focus_to != null and is_instance_valid(focus_to):
				focus_to.grab_focus()
			else:
				focus_default()).call_deferred()


func _line(dot: Color, name: String, sub: String, sub_col: Color = MenuUI.MUTED) -> HBoxContainer:
	var h := MenuUI.hbox(14)
	var p := Panel.new()
	p.custom_minimum_size = Vector2(14, 14)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", MenuUI.box(dot, 7, 0, Color.TRANSPARENT, 0))
	h.add_child(p)
	var n := MenuUI.lbl(name, 24, MenuUI.TEXT, "b")
	n.custom_minimum_size.x = 300
	n.clip_text = true
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(n)
	var s := MenuUI.lbl(sub, 19, sub_col, "s")
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	return h


func _friend_row(f: Dictionary) -> Button:
	var nm := str(f.get("name", ""))
	var st := str(f.get("state", "offline"))
	var b := FriendsUI.row(_line(FriendsUI.state_color(st), nm, FriendsUI.state_text(st), FriendsUI.state_color(st) if st != "offline" else MenuUI.FAINT))
	b.set_meta("key", "f:" + nm)
	b.pressed.connect(func() -> void: _friend_menu(nm, st))
	track_focus(b)
	return b


func _friend_menu(nm: String, st: String) -> void:
	MenuUI.sfx(self, "ok")
	var opts := []
	if st != "offline":
		var in_room := Net.active and str(Net.settings.get("_room", "")) == "friends"
		opts.append(["ZUM RENNEN EINLADEN" if not in_room else "IN MEINEN RAUM EINLADEN", func() -> void: FriendsUI.invite_room(m, nm)])
		opts.append(["IN MEINE PARTY EINLADEN", func() -> void: FriendsUI.invite_party(m, nm)])
	opts.append(["AUS FREUNDESLISTE ENTFERNEN", func() -> void:
		m.ask("%s entfernen?" % nm, "Ihr seid dann keine Freunde mehr. Du kannst jederzeit eine neue Anfrage schicken.", "ENTFERNEN", func() -> void: FriendsUI.act(m, "remove", nm))])
	var body := "%s ist gerade %s." % [nm, FriendsUI.state_text(st)]
	if st == "offline":
		body = "%s ist offline. Einladen geht, sobald %s im Spiel ist." % [nm, nm]
	elif st == "race":
		body = "%s fährt gerade ein Rennen. Die Einladung erscheint danach im Menü." % nm
	m.choose(nm, body, opts)


func _req_row(r: Dictionary) -> Button:
	var nm := str(r.get("from", ""))
	var id := int(r.get("id", 0))
	var b := FriendsUI.row(_line(MenuUI.GOLD, nm, "möchte dein Freund sein", MenuUI.GOLD), 58, Color(MenuUI.GOLD, 0.1), Color(MenuUI.GOLD, 0.5))
	b.set_meta("key", "r:%d" % id)
	b.pressed.connect(func() -> void:
		MenuUI.sfx(self, "ok")
		m.choose(nm, "%s möchte dein Freund sein." % nm, [
			["ANNEHMEN", func() -> void: FriendsUI.act(m, "accept", id)],
			["ABLEHNEN", func() -> void: FriendsUI.act(m, "decline", id)],
		], "SPÄTER"))
	track_focus(b)
	return b


func _sent_row(s: Dictionary) -> Button:
	var nm := str(s.get("to", ""))
	var id := int(s.get("id", 0))
	var b := FriendsUI.row(_line(Color(1, 1, 1, 0.2), nm, "Anfrage gesendet, wartet auf Antwort", MenuUI.FAINT), 52)
	b.set_meta("key", "s:%d" % id)
	b.pressed.connect(func() -> void:
		MenuUI.sfx(self, "ok")
		m.choose(nm, "Deine Anfrage an %s wartet noch auf Antwort." % nm, [
			["ANFRAGE ZURÜCKZIEHEN", func() -> void: FriendsUI.act(m, "withdraw", id)],
		]))
	track_focus(b)
	return b


func _avoid_row(nm: String) -> Button:
	var b := FriendsUI.row(_line(MenuUI.RED, nm, "gemieden: nicht im selben Casual-Raum", MenuUI.FAINT), 52)
	b.set_meta("key", "a:" + nm)
	b.pressed.connect(func() -> void:
		MenuUI.sfx(self, "ok")
		m.choose(nm, "Du meidest %s in Casual-Spielen." % nm, [
			["NICHT MEHR MEIDEN", func() -> void: FriendsUI.act(m, "unavoid", nm)],
		]))
	track_focus(b)
	return b
