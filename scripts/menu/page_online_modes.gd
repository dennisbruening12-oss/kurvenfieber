extends MenuPage
## Casual- bzw. Ranked-Untermodi als Kacheln. Auswahl öffnet Suche und Startraum (page_lobby).

const CASUAL := [
	{"id": "einzel", "t": "EINZELRENNEN", "s": "8 Fahrer · nur Rennen", "img": 6, "n": 8, "quali": false},
	{"id": "gesamt", "t": "GESAMTRENNEN", "s": "8 Fahrer · Quali + Rennen", "img": 3, "n": 8, "quali": true},
	{"id": "chaos", "t": "CHAOS", "s": "16 Starter · Quali + Rennen", "img": 5, "n": 16, "quali": true},
	{"id": "cup", "t": "CUP", "s": "3 Karten · je Quali + Rennen", "img": 8, "n": 8, "quali": true},
]
const RANKED := [
	{"id": "duell", "t": "1 GEGEN 1", "s": "Nebeneinander · nur Rennen", "img": 7, "n": 2, "quali": false},
	{"id": "standard", "t": "STANDARD", "s": "8 Fahrer · Quali + Rennen", "img": 9, "n": 8, "quali": true},
]

var kind := "casual"
var row: HBoxContainer
var tiles: Array[MenuTile] = []
var ladder: HBoxContainer
var info: Label


func build() -> void:
	crumb = "ONLINE"
	shot = "wide"
	blur = true
	show_car = false
	row = MenuUI.hbox(36)
	row.position = Vector2(92, 262)
	add_child(row)
	ladder = MenuUI.hbox(10)
	ladder.position = Vector2(96, 800)
	add_child(ladder)
	info = MenuUI.wrap(MenuUI.lbl("", 20, MenuUI.MUTED, "s"), 1500)
	info.position = Vector2(96, 880)
	add_child(info)


func enter(a) -> void:
	kind = str(a) if a != null else "casual"
	title = "CASUAL" if kind == "casual" else "RANKED"
	for t in tiles:
		t.queue_free()
	tiles.clear()
	for c in ladder.get_children():
		c.queue_free()
	var defs: Array = CASUAL if kind == "casual" else RANKED
	var w := 410.0 if kind == "casual" else 600.0
	for d in defs:
		var t := MenuTile.make(Vector2(w, 500), d["t"], d["s"], MenuUI.BLUE if kind == "casual" else MenuUI.ORANGE)
		t.set_image(MenuUI.load_tex("res://assets/ui/tracks/%d.jpg" % d["img"]))
		t.img.modulate = Color(0.75, 0.77, 0.83)
		t.title_l.add_theme_font_size_override("font_size", 44)
		var ppl := MenuUI.hbox(4)
		ppl.position = Vector2(18, 16)
		ppl.add_child(MenuGlyph.make("person", 34))
		var nl := MenuUI.lbl("%d" % d["n"], 26, MenuUI.TEXT, "t")
		nl.add_theme_constant_override("outline_size", 6)
		nl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		ppl.add_child(nl)
		t.content.add_child(ppl)
		if d["quali"]:
			t.add_badge("QUALI", MenuUI.GOLD)
		if kind == "casual":
			t.add_badge("BOTS FÜLLEN AUF", MenuUI.BLUE, false)
		var dd: Dictionary = d
		t.pressed.connect(func() -> void:
			MenuUI.sfx(t, "ok")
			if kind == "casual":
				if not Account.party_leader():
					m.deny("In der Party sucht der Party-Leiter das Rennen aus")
					return
				m.open("casual", {"mode": str(dd["id"])})
			else:
				m.open("lobby", {"kind": kind, "mode": dd}))
		track_focus(t)
		row.add_child(t)
		tiles.append(t)
	last_focus = tiles[0]
	if kind == "ranked":
		ladder.add_child(MenuUI.lbl("RÄNGE", 20, MenuUI.MUTED, "b"))
		for i in Game.RANKS.size():
			ladder.add_child(MenuUI.badge(str(Game.RANKS[i]).to_upper(), Color(Game.RANK_COLS[i])))
		info.text = "Ranked spielst du allein. Die ersten 5 Rennen sind Platzierungsrennen. Wer besser abschneidet als erwartet, gewinnt Punkte, sonst verliert er welche. Keine Bots: Die Suche wird nach und nach weiter."
	else:
		info.text = "Läuft auf dem Kurvenfieber-Server, auch in der Closed Alpha. Im Startraum läuft ein Timer. Danach füllen Bots die freien Plätze auf. Alle stimmen über die Strecke ab: zwei Karten oder eine zufällige andere. Bei Gleichstand entscheidet der Zufall."


func first_focus() -> Control:
	return tiles[0] if not tiles.is_empty() else null
