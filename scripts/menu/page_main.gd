extends MenuPage
## Hauptmenü: sieben große Einträge links, rechts das eigene Fahrzeug auf dem Podest,
## oben rechts die Closed-Alpha-Karte.

var entries: Array[MenuEntry] = []
var veh_card: PanelContainer
var veh_name: Label
var veh_sub: Label
var news_time: Label
# Herausforderungs-Fenster (Dennis 20.12.)
var ch_btn: Button
var ch_chest: LevelUI.ChestTrack
var ch_cards: Array[ChallengeCard] = []
var ch_timer: Label
var ch_count: Label
var ch_badge: PanelContainer
var ch_chest_l: Label


func build() -> void:
	shot = "main"
	var col := MenuUI.vbox(10)
	col.position = Vector2(80, 250)
	add_child(col)
	var items := [
		["LOKALES SPIEL", "Story · Rennen · Cup", "flag", func() -> void: m.open("local")],
		["ONLINE", "Mit Freunden · Raumcode", "globe", func() -> void: m.open("online")],
		["GARAGE", "Fahrzeuge · Upgrades · Skins", "wrench", func() -> void: m.open("garage")],
		["PROFIL", "Bild · Banner · Titel", "person", func() -> void: m.open("profile")],
		["SHOP", "Skins · Loot-Boxen", "cart", func() -> void: m.open("shop")],
		["FEEDBACK", "Fehler melden · Ideen · Status", "flag", func() -> void: m.open("feedback")],
		["EINSTELLUNGEN", "Video · Audio · Steuerung · Konto", "gear", func() -> void: m.open("settings")],
		["BEENDEN", "", "exit", func() -> void: m.ask("Spiel beenden?", "Kurvenfieber wird geschlossen. Dein Fortschritt ist gespeichert.", "BEENDEN", func() -> void: get_tree().quit())],
	]
	Account.rewards_changed.connect(_upd_counts)
	for i in items.size():
		var it: Array = items[i]
		var e := MenuEntry.make(i + 1, it[0], it[1], it[2], 640, 76)
		e.pressed.connect(func() -> void:
			MenuUI.sfx(e, "ok")
			it[3].call())
		track_focus(e)
		col.add_child(e)
		entries.append(e)
		# Einflug beim ersten Aufbau
		e.modulate.a = 0.0
		var tw := e.create_tween()
		tw.tween_interval(0.08 * i + 0.1)
		tw.tween_property(e, "modulate:a", 1.0, 0.3)
	# Fahrzeugkarte unten rechts
	veh_card = MenuUI.panel(22, 16)
	veh_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	veh_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	veh_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	veh_card.offset_right = -64
	veh_card.offset_bottom = -110
	add_child(veh_card)
	var v := MenuUI.vbox(0)
	veh_card.add_child(v)
	veh_sub = MenuUI.lbl("", 18, MenuUI.ORANGE_HI, "b")
	v.add_child(veh_sub)
	veh_name = MenuUI.title("", 54)
	v.add_child(veh_name)
	var hint := MenuUI.hbox(8)
	hint.add_child(MenuGlyph.make("rstick", 26))
	hint.add_child(MenuUI.lbl("Drehen", 18, MenuUI.MUTED, "s"))
	v.add_child(hint)
	# Closed-Alpha-Karte oben rechts (mit Hinweis auf die Testturniere)
	var news := MenuUI.panel(20, 16)
	news.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	news.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	news.offset_right = -64
	news.offset_top = 124
	news.add_theme_stylebox_override("panel", MenuUI.box(Color(0.06, 0.07, 0.11, 0.86), 16, 2, Color(MenuUI.ORANGE, 0.7), 20))
	add_child(news)
	var nh := MenuUI.hbox(16)
	news.add_child(nh)
	nh.add_child(MenuGlyph.make("flag", 52, MenuUI.ORANGE_HI))
	var nv := MenuUI.vbox(-2)
	nv.add_child(MenuUI.lbl("WILLKOMMEN ZUR", 18, MenuUI.MUTED, "b"))
	news_time = MenuUI.title("CLOSED ALPHA", 40)
	nv.add_child(news_time)
	nv.add_child(MenuUI.lbl("Online: Casual (alle Modi) und Mit Freunden", 17, MenuUI.TEXT, "s"))
	nv.add_child(MenuUI.lbl("Testturniere So. 27.12. · 18 und 20 Uhr", 17, MenuUI.GOLD, "b"))
	nv.add_child(MenuUI.lbl("Feedback im Menü oder auf kurvenfieber.eu", 17, MenuUI.FAINT, "s"))
	nh.add_child(nv)
	news.modulate.a = 0.0
	news.create_tween().tween_property(news, "modulate:a", 1.0, 0.5).set_delay(0.5)
	_build_challenges()


## Fenster rechts: Daily-Truhe (x/5), die nächsten Aufgaben, Knopf zu allen Herausforderungen
func _build_challenges() -> void:
	ch_btn = Button.new()
	MenuUI.flat_button(ch_btn)
	ch_btn.focus_mode = Control.FOCUS_ALL
	ch_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ch_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ch_btn.offset_left = -64 - 540
	ch_btn.offset_right = -64
	ch_btn.offset_top = 346
	ch_btn.offset_bottom = 346 + 444
	add_child(ch_btn)
	var bg := Panel.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := MenuUI.box(Color(0.04, 0.06, 0.1, 0.88), 20, 2, Color(1, 1, 1, 0.1), 0)
	bg.add_theme_stylebox_override("panel", st)
	ch_btn.add_child(bg)
	# Kopf mit schrägem Verlauf
	var head := MenuUI.grad_rect(Color(MenuUI.ORANGE, 0.55), Color(MenuUI.ORANGE, 0.0), true)
	head.position = Vector2(2, 2)
	head.size = Vector2(536, 70)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch_btn.add_child(head)
	var hb := MenuUI.hbox(12)
	hb.position = Vector2(22, 12)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch_btn.add_child(hb)
	hb.add_child(MenuGlyph.make("trophy", 42, MenuUI.GOLD))
	var hv := MenuUI.vbox(-6)
	hv.add_child(MenuUI.title("HERAUSFORDERUNGEN", 30))
	ch_timer = MenuUI.lbl("", 16, MenuUI.TEXT, "s")
	hv.add_child(ch_timer)
	hb.add_child(hv)
	ch_badge = MenuUI.badge("0 ABHOLBEREIT", MenuUI.GREEN)
	ch_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ch_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ch_badge.offset_right = -24
	ch_badge.offset_top = 84
	ch_btn.add_child(ch_badge)
	ch_count = ch_badge.get_child(0) as Label
	# Daily-Truhe
	var cl := MenuUI.lbl("DAILY-TRUHE", 16, MenuUI.MUTED, "b")
	cl.position = Vector2(24, 86)
	ch_btn.add_child(cl)
	ch_chest_l = MenuUI.lbl("", 16, MenuUI.GOLD, "b")
	ch_chest_l.position = Vector2(150, 86)
	ch_btn.add_child(ch_chest_l)
	ch_chest = LevelUI.chest(492, 64)
	ch_chest.position = Vector2(24, 108)
	ch_btn.add_child(ch_chest)
	# nächste Aufgaben
	for i in 3:
		var c := ChallengeCard.make(492, 62)
		c.compact = true
		c.focus_mode = Control.FOCUS_NONE
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.position = Vector2(24, 188 + i * 70)
		c.size = Vector2(492, 62)
		ch_btn.add_child(c)
		ch_cards.append(c)
	var foot := MenuUI.hbox(8)
	foot.position = Vector2(24, 444 - 46)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(MenuGlyph.make("ok", 26))
	foot.add_child(MenuUI.lbl("ALLE HERAUSFORDERUNGEN  ·  DAILY + SEASON", 18, MenuUI.TEXT, "b"))
	ch_btn.add_child(foot)
	ch_btn.focus_entered.connect(func() -> void:
		st.border_color = MenuUI.ORANGE
		st.shadow_color = Color(MenuUI.ORANGE, 0.35)
		st.shadow_size = 18
		MenuUI.sfx(ch_btn, "move"))
	ch_btn.focus_exited.connect(func() -> void:
		st.border_color = Color(1, 1, 1, 0.1)
		st.shadow_size = 0)
	ch_btn.mouse_entered.connect(func() -> void: ch_btn.grab_focus())
	ch_btn.pressed.connect(func() -> void:
		MenuUI.sfx(ch_btn, "ok")
		m.open("challenges"))
	track_focus(ch_btn)
	ch_btn.modulate.a = 0.0
	ch_btn.create_tween().tween_property(ch_btn, "modulate:a", 1.0, 0.5).set_delay(0.7)


func _fill_challenges() -> void:
	var d := Challenges.daily()
	var done := Challenges.daily_done_count()
	ch_chest.count = done
	ch_chest.is_ready = Challenges.chest_ready()
	ch_chest.opened = bool(d.get("chest", false))
	ch_chest_l.text = "GEÖFFNET" if ch_chest.opened else ("%d/5 · BEREIT ZUM ÖFFNEN!" % done if ch_chest.is_ready else "%d/5 abgeholt" % done)
	# fertige zuerst, dann nach Fortschritt
	var tasks: Array = (d["tasks"] as Array).duplicate()
	tasks.sort_custom(func(a, b) -> bool:
		var ra := 2 if bool(a["done"]) and not bool(a["claimed"]) else (0 if bool(a["claimed"]) else 1)
		var rb := 2 if bool(b["done"]) and not bool(b["claimed"]) else (0 if bool(b["claimed"]) else 1)
		if ra != rb:
			return ra > rb
		var da: Array = Challenges.DAILY[a["id"]]
		var db: Array = Challenges.DAILY[b["id"]]
		return float(a["n"]) / float(da[2]) > float(b["n"]) / float(db[2]))
	for i in ch_cards.size():
		var t: Dictionary = tasks[i]
		var def: Array = Challenges.DAILY[t["id"]]
		var stt := "claimed" if bool(t["claimed"]) else ("ready" if bool(t["done"]) else "open")
		ch_cards[i].setup(str(def[1]), int(def[0]), int(t["n"]), int(def[2]), Challenges.reward_text(def[4]), stt)
	var nc := Challenges.claimable()
	ch_badge.visible = nc > 0
	ch_count.text = "%d ABHOLBEREIT" % nc


func _tick_timer() -> void:
	var s := Challenges.daily_left()
	ch_timer.text = "Neue Dailys in %02d:%02d:%02d" % [s / 3600, (s % 3600) / 60, s % 60]


## rote Hinweis-Zahlen: ONLINE = offene Freundschaftsanfragen, SHOP = ungeöffnete Loot-Boxen,
## FEEDBACK = Belohnungen zum Abholen
func _upd_counts() -> void:
	entries[1].set_count(Account.friend_requests().size())
	entries[4].set_count(Game.loot_boxes)
	entries[5].set_count(Account.fb_rewards)


func social_changed() -> void:
	_upd_counts()


func enter(_a) -> void:
	_upd_counts()
	if Account.logged_in():
		Account.feedback_list()   # Zahl der offenen Belohnungen sofort holen (danach mit jeder Anwesenheitsmeldung)
	m.stage.show_vehicle(Game.vehicle)
	var vd: Dictionary = Vehicles.LIST[Game.vehicle]
	veh_name.text = str(vd["name"]).to_upper()
	(veh_name.material as ShaderMaterial).set_shader_parameter("width", 54 * 0.6 * maxf(4.0, veh_name.text.length()))
	_fill_challenges()
	_tick_timer()
	veh_sub.text = ("MOTORRAD" if vd.get("type", "") == "motorrad" else "RENNWAGEN") + " · DEIN FAHRZEUG"


var _tick := 0.0


func _process(dt: float) -> void:
	if not visible:
		return
	_tick -= dt
	if _tick <= 0.0:
		_tick = 1.0
		_tick_timer()
		if int(Challenges.daily()["day"]) != int(ch_chest.get_meta("day", -1)):
			ch_chest.set_meta("day", int(Challenges.daily()["day"]))
			_fill_challenges()
	# rechter Stick dreht das Auto
	var rx := 0.0
	for d in Input.get_connected_joypads():
		var x := Input.get_joy_axis(d, JOY_AXIS_RIGHT_X)
		if absf(x) > 0.2:
			rx = x
	m.stage.manual = rx * 2.2


func leave() -> void:
	m.stage.manual = 0.0


func first_focus() -> Control:
	return entries[0]


func prompts() -> Array:
	return [["ok", "Auswählen"], ["back", "Beenden"]]
