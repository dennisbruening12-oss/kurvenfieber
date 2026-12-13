extends MenuPage
## Lokales Spiel: vier hohe Karten. Story nur allein, die anderen Modi mit 1 bis 4 Spielern
## (geteilter Bildschirm) über die Spielerauswahl.

var cards: Array[MenuTile] = []

const MODES := [
	{"id": "story", "t": "STORY", "s": "Das Fieber von Velaria: 10 Kapitel bis zum Großen Preis", "img": "res://assets/story/werkstatt.jpg", "n": 1},
	{"id": "single", "t": "EINZELRENNEN", "s": "Eine Strecke, bis zu 8 Fahrer", "img": "res://assets/ui/tracks/6.jpg", "n": 4},
	{"id": "cup", "t": "CUP", "s": "3 Strecken, Punkte 10-8-6-5-4-3-2-1", "img": "res://assets/ui/tracks/8.jpg", "n": 4},
	{"id": "time", "t": "ZEITRENNEN", "s": "Gegen die Uhr, ohne Gadgets", "img": "res://assets/ui/tracks/5.jpg", "n": 4},
]


func build() -> void:
	title = "LOKALES SPIEL"
	crumb = "HAUPTMENÜ"
	shot = "side"
	var row := MenuUI.hbox(28)
	row.position = Vector2(92, 262)
	add_child(row)
	for i in MODES.size():
		var md: Dictionary = MODES[i]
		var t := MenuTile.make(Vector2(400, 620), md["t"], md["s"], MenuUI.ORANGE if i == 0 else MenuUI.BLUE)
		t.set_image(MenuUI.load_tex(md["img"]))
		t.title_l.add_theme_font_size_override("font_size", 44)
		# Personen-Symbole oben: 1 bzw. 1-4
		var ppl := MenuUI.hbox(2)
		ppl.position = Vector2(18, 60)
		for k in md["n"]:
			ppl.add_child(MenuGlyph.make("person", 40, Color(1, 1, 1, 1.0 if k == 0 else 0.75)))
		var pl := MenuUI.lbl("1 SPIELER" if md["n"] == 1 else "1–4 SPIELER", 20, MenuUI.TEXT, "b")
		pl.add_theme_constant_override("outline_size", 6)
		pl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		ppl.add_child(MenuUI.spacer(0, 8))
		ppl.add_child(pl)
		t.content.add_child(ppl)
		if md["id"] == "story":
			t.add_badge("KAPITEL %d/10" % mini(Game.story_open + 1, 10), MenuUI.ORANGE)
		elif md["id"] != "time":
			t.add_badge("SPLITSCREEN", MenuUI.BLUE)
		t.pressed.connect(_pick.bind(md["id"]))
		track_focus(t)
		row.add_child(t)
		cards.append(t)


func _pick(id: String) -> void:
	MenuUI.sfx(self, "ok")
	if id == "story":
		Game.players = []
		m.open("story")
	else:
		Game.mode = id
		m.open("players", id)


func first_focus() -> Control:
	return cards[0]
