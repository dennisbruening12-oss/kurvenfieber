extends MenuPage
## Hauptmenü: sieben große Einträge links, rechts das eigene Fahrzeug auf dem Podest,
## oben rechts die Closed-Alpha-Karte.

var entries: Array[MenuEntry] = []
var veh_card: PanelContainer
var veh_name: Label
var veh_sub: Label
var news_time: Label


func build() -> void:
	shot = "main"
	var col := MenuUI.vbox(10)
	col.position = Vector2(80, 250)
	add_child(col)
	var items := [
		["LOKALES SPIEL", "Story · Rennen · Cup", "flag", func() -> void: m.open("local")],
		["ONLINE", "Mit Freunden · Server-Lobby", "globe", func() -> void: m.open("online")],
		["GARAGE", "Fahrzeuge · Upgrades · Skins", "wrench", func() -> void: m.open("garage")],
		["PROFIL", "Bild · Banner · Titel", "person", func() -> void: m.open("profile")],
		["SHOP", "Skins · Loot-Boxen", "cart", func() -> void: m.open("shop")],
		["FEEDBACK", "Fehler melden · Ideen · Status", "flag", func() -> void: m.open("feedback")],
		["EINSTELLUNGEN", "Video · Audio · Steuerung · Konto", "gear", func() -> void: m.open("settings")],
		["BEENDEN", "", "exit", func() -> void: m.ask("Spiel beenden?", "Kurvenfieber wird geschlossen. Dein Fortschritt ist gespeichert.", "BEENDEN", func() -> void: get_tree().quit())],
	]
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


func enter(_a) -> void:
	m.stage.show_vehicle(Game.vehicle)
	var vd: Dictionary = Vehicles.LIST[Game.vehicle]
	veh_name.text = str(vd["name"]).to_upper()
	(veh_name.material as ShaderMaterial).set_shader_parameter("width", 54 * 0.6 * maxf(4.0, veh_name.text.length()))
	veh_sub.text = ("MOTORRAD" if vd.get("type", "") == "motorrad" else "RENNWAGEN") + " · DEIN FAHRZEUG"


func _process(_dt: float) -> void:
	if not visible:
		return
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
