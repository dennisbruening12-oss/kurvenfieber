class_name PageTournament
extends MenuPage
## Online-Rennturnier (nur Oberfläche, Server folgt): alle 2 Stunden, Anmeldung 15 Minuten vorher,
## 10 Fahrer, 5 Strecken mit Quali + Rennen: 10 -> 8 -> 6 -> 5 -> Halbfinale -> 3 im Finale (Hauptstadt).

const STAGES := [
	{"n": 10, "out": 2, "name": "RUNDE 1"},
	{"n": 8, "out": 2, "name": "RUNDE 2"},
	{"n": 6, "out": 1, "name": "RUNDE 3"},
	{"n": 5, "out": 2, "name": "HALBFINALE"},
	{"n": 3, "out": 0, "name": "FINALE"},
]
const PRIZES := [
	["1", "3 Loot-Boxen · 5.000 Credits · Titel", "ffc93c"],
	["2", "2 Loot-Boxen · 2.500 Credits", "d8e1ea"],
	["3", "1 Loot-Box · 1.000 Credits", "d0894a"],
]

var count_l: Label
var start_l: Label
var state_l: Label
var join: MenuEntry
var cards: Array[MenuTile] = []


## Nächstes Turnier: volle gerade Stunde. {start "18:00", left "1:02:03", secs, open}
static func next_info() -> Dictionary:
	var now := Time.get_datetime_dict_from_system()
	var secs_today: int = int(now["hour"]) * 3600 + int(now["minute"]) * 60 + int(now["second"])
	var next_h: int = (int(now["hour"]) / 2 + 1) * 2
	var left: int = next_h * 3600 - secs_today
	var hh: int = next_h % 24
	return {"start": "%02d:00" % hh, "left": "%d:%02d:%02d" % [left / 3600, (left / 60) % 60, left % 60],
		"secs": left, "open": left <= 15 * 60, "signup": "%02d:45" % ((hh + 23) % 24)}


func build() -> void:
	title = "RENNTURNIER"
	crumb = "ONLINE"
	shot = "wide"
	blur = true
	show_car = false
	# Countdown-Karte
	var card := MenuUI.panel(30, 20)
	card.position = Vector2(92, 250)
	card.custom_minimum_size = Vector2(760, 0)
	add_child(card)
	var v := MenuUI.vbox(6)
	card.add_child(v)
	var tier := MenuUI.hbox(12)
	tier.add_child(MenuUI.badge(str(Game.RANKS[Game.tour_tier]).to_upper() + "-TURNIER", Color(Game.RANK_COLS[Game.tour_tier])))
	start_l = MenuUI.lbl("", 22, MenuUI.MUTED, "b")
	tier.add_child(start_l)
	v.add_child(tier)
	count_l = MenuUI.title("0:00:00", 110)
	v.add_child(count_l)
	state_l = MenuUI.lbl("", 22, MenuUI.TEXT, "s")
	v.add_child(state_l)
	v.add_child(MenuUI.spacer(6))
	join = MenuEntry.make(0, "ANMELDEN", "", "", 520, 68)
	join.pressed.connect(_join)
	v.add_child(join)
	# Preise
	var pr := MenuUI.panel(26, 20)
	pr.position = Vector2(900, 250)
	pr.custom_minimum_size = Vector2(920, 0)
	add_child(pr)
	var pv := MenuUI.vbox(10)
	pr.add_child(pv)
	pv.add_child(section("Siegerehrung für die Top 3"))
	for p in PRIZES:
		var h := MenuUI.hbox(16)
		var b := Panel.new()
		b.custom_minimum_size = Vector2(54, 54)
		b.add_theme_stylebox_override("panel", MenuUI.box(Color(p[2]), 27, 0, Color.TRANSPARENT, 0))
		var nl := MenuUI.lbl(p[0], 32, MenuUI.INK, "t")
		nl.set_anchors_preset(Control.PRESET_FULL_RECT)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(nl)
		h.add_child(b)
		h.add_child(MenuUI.lbl(p[1], 24, MenuUI.TEXT, "s"))
		pv.add_child(h)
	pv.add_child(MenuUI.wrap(MenuUI.lbl("Titel nur für den Sieger: \"%s\". Danach spielst du das nächste Turnier eine Stufe höher." % Game.TITLES["turnier_%d" % Game.tour_tier], 19, MenuUI.MUTED, "s"), 860))
	var lad := MenuUI.hbox(8)
	for i in Game.RANKS.size():
		var b := MenuUI.badge(str(Game.RANKS[i]).to_upper(), Color(Game.RANK_COLS[i]))
		b.modulate.a = 1.0 if i == Game.tour_tier else 0.4
		lad.add_child(b)
	pv.add_child(lad)
	pv.add_child(MenuUI.lbl("Bei weniger als 10 Anmeldungen füllen Bots auf. Bei vielen Anmeldungen laufen beliebig viele Gruppen parallel.", 17, MenuUI.FAINT, "s"))
	# Ablauf: 5 Karten
	var row := MenuUI.hbox(0)
	row.position = Vector2(92, 640)
	add_child(row)
	var pool := [0, 3, 6, 4, 9]   # Vorschau-Strecken (das Finale ist immer die Hauptstadt)
	for i in STAGES.size():
		var s: Dictionary = STAGES[i]
		var fin := i == STAGES.size() - 1
		var semi := i == 3
		var ac := MenuUI.GOLD if fin else (MenuUI.RED if semi else MenuUI.ORANGE)
		var sub := "%d Fahrer · Quali + Rennen" % s["n"]
		if fin:
			sub = "3 Fahrer · 4 Runden · 2 Pflichtstopps"
		var t := MenuTile.make(Vector2(300, 300), "KARTE %d · %s" % [i + 1, Track.LAYOUTS[pool[i]]["name"]] if not fin else "HAUPTSTADT", sub, ac)
		t.set_image(MenuUI.load_tex("res://assets/ui/tracks/%d.jpg" % pool[i]))
		t.focus_mode = Control.FOCUS_ALL
		var big := MenuUI.title(s["name"], 40 if not fin else 48, false)
		big.position = Vector2(16, 52)
		t.content.add_child(big)
		if s["out"] > 0:
			t.add_badge("%d SCHEIDEN AUS" % s["out"], MenuUI.RED, false)
		else:
			t.add_badge("NACH RUNDE 3 FLIEGT DER LETZTE", MenuUI.GOLD)
		t.pressed.connect(func() -> void: m.toast(_stage_text(i)))
		row.add_child(t)
		cards.append(t)
		if not fin:
			var arr := MenuUI.vbox(0)
			arr.alignment = BoxContainer.ALIGNMENT_CENTER
			arr.custom_minimum_size = Vector2(48, 300)
			var nl := MenuUI.lbl("%d" % STAGES[i + 1]["n"], 30, MenuUI.ORANGE_HI, "t")
			nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			arr.add_child(nl)
			var al := MenuUI.lbl("›", 54, MenuUI.ORANGE, "t")
			al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			arr.add_child(al)
			row.add_child(arr)


func _stage_text(i: int) -> String:
	var s: Dictionary = STAGES[i]
	if i == 4:
		return "Finale Hauptstadt: 4 Runden, 2 Pflichtstopps. Nach Runde 3 scheidet der Letzte aus."
	return "%s: %d Fahrer, Quali und Rennen, die letzten %d scheiden aus." % [s["name"].capitalize(), s["n"], s["out"]]


func _process(_dt: float) -> void:
	if not visible:
		return
	var t := next_info()
	start_l.text = "NÄCHSTES TURNIER · %s UHR" % t["start"]
	count_l.text = t["left"]
	if t["open"]:
		state_l.text = "Anmeldung offen · Gruppen à 10, Bots füllen auf"
		state_l.add_theme_color_override("font_color", MenuUI.GREEN)
	else:
		state_l.text = "Anmeldung öffnet um %s Uhr (15 Minuten vorher)" % t["signup"]
		state_l.add_theme_color_override("font_color", MenuUI.MUTED)


func _join() -> void:
	if not next_info()["open"]:
		m.deny("Die Anmeldung öffnet 15 Minuten vor dem Start")
		return
	m.toast("Online-Server folgt: Anmeldung ist noch eine Vorschau", MenuUI.BLUE)


func first_focus() -> Control:
	return join
