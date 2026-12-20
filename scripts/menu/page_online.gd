extends MenuPage
## Online-Hub im Closed-Alpha-Zustand: "Mit Freunden" (privater Raum auf dem Server mit Raumcode) ist spielbar,
## Casual, Ranked und Turniere sind sichtbar, starten aber erst nach der Closed Alpha (Dennis 19.12.).

const ALPHA_TXT := "STARTET NACH DER CLOSED ALPHA"

var tiles: Array[MenuTile] = []
var tour_badge: Label
var party: HBoxContainer
var friends_btn: MenuEntry
var friends_bub: PanelContainer


func build() -> void:
	title = "ONLINE"
	crumb = "HAUPTMENÜ"
	shot = "wide"
	blur = true
	show_car = false
	# Party-Leiste (Freunde per Fahrername einladen, bis 4)
	party = MenuUI.hbox(12)
	party.position = Vector2(96, 232)
	add_child(party)
	_party_bar()
	# Freunde (Dennis 20.12.): Liste, Anfragen, Einladen; rote Zahl = offene Anfragen
	friends_btn = MenuEntry.make(0, "FREUNDE", "", "players", 330, 62)
	friends_btn.position = Vector2(1080, 226)
	friends_btn.pressed.connect(func() -> void:
		MenuUI.sfx(friends_btn, "ok")
		m.open("friends"))
	track_focus(friends_btn)
	add_child(friends_btn)
	friends_bub = FriendsUI.bubble(0, 20)
	friends_bub.position = Vector2(300, -10)
	friends_btn.add_child(friends_bub)
	_friends_info()
	# Spielerkarte rechts
	var card := MenuUI.panel(22, 18)
	card.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	card.offset_right = -64
	card.offset_top = 124
	add_child(card)
	var cv := MenuUI.vbox(6)
	card.add_child(cv)
	cv.add_child(MenuUI.lbl("DEINE RÄNGE", 18, MenuUI.MUTED, "b"))
	for r in [["Ranked 1 gegen 1", "nach der Alpha"], ["Ranked Standard", "nach der Alpha"], ["Turnier-Stufe", Game.RANKS[Game.tour_tier]]]:
		var h := MenuUI.hbox(14)
		var l := MenuUI.lbl(r[0], 19, MenuUI.TEXT, "s")
		l.custom_minimum_size.x = 210
		h.add_child(l)
		h.add_child(MenuUI.lbl(r[1], 19, MenuUI.ORANGE_HI, "b"))
		cv.add_child(h)
	# Drei Karten
	var row := MenuUI.hbox(26)
	row.position = Vector2(92, 326)
	add_child(row)
	var defs := [
		["MIT FREUNDEN", "Privater Raum · Raumcode oder Einladung", "tracks/2", MenuUI.GREEN, "friends"],
		["CASUAL", "Einzelrennen · Gesamtrennen · Chaos · Cup", "tracks/4", MenuUI.BLUE, "casual"],
		["RANKED", "1 gegen 1 · Standard · nur allein", "tracks/7", MenuUI.ORANGE, "ranked"],
		["TESTTURNIERE", "So. 27.12. · 18 und 20 Uhr · 10 Fahrer · K.-o.", "tracks/9", MenuUI.GOLD, "tour"],
	]
	for d in defs:
		var t := MenuTile.make(Vector2(416, 530), d[0], d[1], d[3])
		t.set_image(MenuUI.load_tex("res://assets/ui/%s.jpg" % d[2]))
		t.img.modulate = Color(0.72, 0.74, 0.8)
		t.title_l.add_theme_font_size_override("font_size", 44)
		var icon: String = {"friends": "players", "casual": "globe", "ranked": "ranked", "tour": "trophy"}[d[4]]
		t.set_glyph(icon, Color(1, 1, 1, 0.92), 0.26)
		if d[4] == "ranked":
			t.add_badge("SOLO", MenuUI.ORANGE)
		if d[4] == "friends" or d[4] == "casual":
			t.add_badge("JETZT SPIELBAR", MenuUI.GREEN)
		elif d[4] == "ranked":
			t.set_soon(ALPHA_TXT)
		if d[4] == "tour":
			t.add_badge("SIEGER-SKIN + TITEL", MenuUI.GOLD)
			tour_badge = MenuUI.lbl("", 22, MenuUI.TEXT, "b")
			tour_badge.position = Vector2(22, 20)
			tour_badge.add_theme_constant_override("outline_size", 6)
			tour_badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
			t.content.add_child(tour_badge)
		var key: String = d[4]
		t.pressed.connect(func() -> void:
			MenuUI.sfx(t, "ok")
			if key == "ranked":
				_alpha_note(key)
				return
			if key == "tour":
				m.open("tournament")
			elif key == "friends":
				m.open("netlobby")
			else:
				m.open("online_modes", key))
		track_focus(t)
		row.add_child(t)
		tiles.append(t)
	var st := MenuUI.hbox(10)
	st.position = Vector2(96, 884)
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(12, 12)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", MenuUI.box(MenuUI.ORANGE_HI, 6, 0, Color.TRANSPARENT, 0))
	st.add_child(dot)
	st.add_child(MenuUI.lbl("Closed Alpha: Casual und Mit Freunden laufen auf dem Kurvenfieber-Server. Testturniere am 27.12. um 18 und 20 Uhr. Ranked startet danach.", 19, MenuUI.MUTED, "s"))
	add_child(st)


func enter(_a) -> void:
	_party_bar()
	_friends_info()


func social_changed() -> void:
	_party_bar()
	_friends_info()


func _friends_info() -> void:
	if friends_btn == null:
		return
	var on := 0
	for f in Account.friend_list():
		if str(f.get("state", "offline")) != "offline":
			on += 1
	friends_btn.sub = "%d online" % on if on > 0 else ""
	friends_btn.show_sub = on > 0
	friends_btn.queue_redraw()
	FriendsUI.set_bubble(friends_bub, Account.friend_requests().size())


func _party_bar() -> void:
	if party == null:
		return
	for c in party.get_children():
		c.queue_free()
	party.add_child(MenuUI.lbl("PARTY", 20, MenuUI.MUTED, "b"))
	var members: Array = []
	var p = Account.social.get("party")
	if p is Dictionary:
		members = p.get("members", [])
	if members.is_empty():
		members = [{"name": Game.player_name(), "online": true, "leader": true}]
	for mem in members:
		var me_chip := str(mem.get("name", "")) == Game.player_name()
		var chip := PanelContainer.new()
		var col := MenuUI.ORANGE if me_chip else (MenuUI.GREEN if bool(mem.get("online", false)) else Color(1, 1, 1, 0.25))
		chip.add_theme_stylebox_override("panel", MenuUI.box(Color(col, 0.2), 24, 2, col, 6))
		var mh := MenuUI.hbox(8)
		chip.add_child(mh)
		if me_chip:
			var av := MenuUI.tex_rect(ProfilePages.my_avatar(), false)
			av.custom_minimum_size = Vector2(34, 34)
			mh.add_child(av)
		mh.add_child(MenuUI.lbl(("★ " if bool(mem.get("leader", false)) and members.size() > 1 else "") + str(mem.get("name", "")), 20, MenuUI.TEXT, "b"))
		mh.add_child(MenuUI.spacer(0, 6))
		party.add_child(chip)
	for i in maxi(0, 4 - members.size()):
		var b := Button.new()
		b.custom_minimum_size = Vector2(46, 46)
		b.focus_mode = Control.FOCUS_NONE
		MenuUI.flat_button(b)
		b.add_theme_stylebox_override("normal", MenuUI.box(Color(1, 1, 1, 0.05), 23, 2, Color(1, 1, 1, 0.15), 0))
		var g := MenuGlyph.make("plus", 26, MenuUI.MUTED)
		g.position = Vector2(10, 10)
		b.add_child(g)
		b.pressed.connect(_invite)
		party.add_child(b)
	if members.size() > 1:
		party.add_child(MenuUI.lbl("Party: zusammen in Casual-Räume", 18, MenuUI.FAINT, "s"))
	else:
		party.add_child(MenuUI.lbl("Freunde per Fahrername einladen (bis 4)", 18, MenuUI.FAINT, "s"))


func _invite() -> void:
	MenuUI.sfx(self, "ok")
	m.keyboard("", "FAHRERNAME DEINES FREUNDES", func(n: String) -> void:
		if n == "":
			return
		var e: String = await Account.party("invite", n)
		if e != "":
			m.deny(e)
		else:
			m.toast("Einladung an %s geschickt" % n, MenuUI.GREEN), 20)


func on_input(e: InputEvent) -> bool:
	if is_alt(e):
		_invite()
		return true
	if is_rb(e):
		MenuUI.sfx(self, "ok")
		m.open("friends")
		return true
	if is_extra(e) and Account.in_party():
		m.ask("Party verlassen?", "Du fährst dann wieder allein.", "VERLASSEN", func() -> void:
			await Account.party("leave")
			m.toast("Party verlassen"))
		return true
	return false


func prompts() -> Array:
	var p := [["ok", "Auswählen"], ["alt", "Einladen"], ["rb", "Freunde"]]
	if Account.in_party():
		p.append(["extra", "Party verlassen"])
	p.append(["back", "Zurück"])
	return p


func _alpha_note(key: String) -> void:
	var what: String = {"casual": "Casual-Matchmaking", "ranked": "Ranked", "tour": "Rennturniere"}.get(key, "Dieser Modus")
	m.ask(what + " startet nach der Closed Alpha", "In der Closed Alpha fährst du Casual (alle Modi) oder mit Freunden. Ranked-Punkte schalten wir danach frei.", "ZU CASUAL", func() -> void:
		m.open("online_modes", "casual"), "OK")


func _process(_dt: float) -> void:
	if visible and tour_badge != null:
		tour_badge.text = PageTournament.tile_text()


func first_focus() -> Control:
	return tiles[0]
