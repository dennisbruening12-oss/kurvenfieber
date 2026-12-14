extends MenuPage
## Online-Hub (nur Oberfläche, Server folgt): Party-Leiste, Spielerkarte, drei große Karten.

var tiles: Array[MenuTile] = []
var tour_badge: Label


func build() -> void:
	title = "ONLINE"
	crumb = "HAUPTMENÜ"
	shot = "wide"
	blur = true
	show_car = false
	# Party-Leiste
	var party := MenuUI.hbox(12)
	party.position = Vector2(96, 232)
	add_child(party)
	party.add_child(MenuUI.lbl("PARTY", 20, MenuUI.MUTED, "b"))
	var me := PanelContainer.new()
	me.add_theme_stylebox_override("panel", MenuUI.box(Color(MenuUI.ORANGE, 0.22), 24, 2, MenuUI.ORANGE, 6))
	var mh := MenuUI.hbox(8)
	me.add_child(mh)
	var av := MenuUI.tex_rect(ProfilePages.avatar_tex(int(Game.profile.get("avatar", 0))), false)
	av.custom_minimum_size = Vector2(34, 34)
	mh.add_child(av)
	mh.add_child(MenuUI.lbl(Game.player_name(), 20, MenuUI.TEXT, "b"))
	mh.add_child(MenuUI.spacer(0, 6))
	party.add_child(me)
	for i in 3:
		var b := Button.new()
		b.custom_minimum_size = Vector2(46, 46)
		b.focus_mode = Control.FOCUS_NONE
		MenuUI.flat_button(b)
		b.add_theme_stylebox_override("normal", MenuUI.box(Color(1, 1, 1, 0.05), 23, 2, Color(1, 1, 1, 0.15), 0))
		var g := MenuGlyph.make("plus", 26, MenuUI.MUTED)
		g.position = Vector2(10, 10)
		b.add_child(g)
		b.pressed.connect(func() -> void: m.toast("Freunde einladen kommt mit Steam", MenuUI.BLUE))
		party.add_child(b)
	party.add_child(MenuUI.lbl("Freunde über Steam einladen (bis 4)", 18, MenuUI.FAINT, "s"))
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
	for r in [["Ranked 1 gegen 1", "Platzierung 0/5"], ["Ranked Standard", "Platzierung 0/5"], ["Turnier-Stufe", Game.RANKS[Game.tour_tier]]]:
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
		["MIT FREUNDEN", "Private Lobby · jeder an seinem PC", "tracks/2", MenuUI.GREEN, "friends"],
		["CASUAL", "Einzelrennen · Gesamtrennen · Chaos · Cup", "tracks/4", MenuUI.BLUE, "casual"],
		["RANKED", "1 gegen 1 · Standard · nur allein", "tracks/7", MenuUI.ORANGE, "ranked"],
		["RENNTURNIERE", "Alle 2 Stunden · 10 Fahrer · K.-o.", "tracks/9", MenuUI.GOLD, "tour"],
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
		if d[4] == "friends":
			t.add_badge("SPIELBAR", MenuUI.GREEN)
		if d[4] == "tour":
			t.add_badge(Game.RANKS[Game.tour_tier].to_upper() + "-TURNIER", Color(Game.RANK_COLS[Game.tour_tier]))
			tour_badge = MenuUI.lbl("", 22, MenuUI.TEXT, "b")
			tour_badge.position = Vector2(22, 20)
			tour_badge.add_theme_constant_override("outline_size", 6)
			tour_badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
			t.content.add_child(tour_badge)
		var key: String = d[4]
		t.pressed.connect(func() -> void:
			MenuUI.sfx(t, "ok")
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
	st.add_child(MenuUI.lbl("Mit Freunden: echtes Online-Spiel per Direktverbindung. Casual, Ranked und Turniere sind noch Vorschau (Server kommen mit Steam).", 19, MenuUI.MUTED, "s"))
	add_child(st)


func _process(_dt: float) -> void:
	if visible and tour_badge != null:
		var t := PageTournament.next_info()
		tour_badge.text = "%s UHR · IN %s" % [t["start"], t["left"]]


func first_focus() -> Control:
	return tiles[0]
