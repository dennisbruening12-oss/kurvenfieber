extends MenuPage
## Story: zehn Kapitel als Kacheln (Streckenbild, Nummer, Ergebnis). Unten die Karte zum
## gewählten Kapitel mit Ziel und Bonusziel.

var grid: GridContainer
var tiles: Array[MenuTile] = []
var info_t: Label
var info_s: Label
var info_b: Label
var prog: Label


func build() -> void:
	title = "STORY"
	crumb = "LOKALES SPIEL"
	shot = "side"
	blur = true
	show_car = false
	prog = MenuUI.lbl("", 22, MenuUI.MUTED, "s")
	prog.position = Vector2(96, 224)
	add_child(prog)
	grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 22)
	grid.position = Vector2(92, 270)
	add_child(grid)
	var info := MenuUI.panel(26, 18)
	info.position = Vector2(92, 772)
	info.custom_minimum_size = Vector2(1736, 0)
	add_child(info)
	var iv := MenuUI.vbox(4)
	info.add_child(iv)
	info_t = MenuUI.lbl("", 34, MenuUI.TEXT, "t")
	iv.add_child(info_t)
	info_s = MenuUI.lbl("", 22, MenuUI.MUTED, "s")
	iv.add_child(info_s)
	info_b = MenuUI.lbl("", 22, MenuUI.ORANGE_HI, "s")
	iv.add_child(info_b)


func enter(_a) -> void:
	for t in tiles:
		t.queue_free()
	tiles.clear()
	var done := Game.story_open >= Story.count()
	prog.text = "Fieberroute geschafft!" if done else "Mindestens Platz %d schaltet das nächste Kapitel frei · %d von %d geschafft" % [Story.PASS, mini(Game.story_open, Story.count()), Story.count()]
	var focus_t: MenuTile = null
	for c in Story.count():
		var tr := Story.track(c)
		var lockd := c > Game.story_open
		var t := MenuTile.make(Vector2(330, 220), str(Story.chapter(c).get("title", "")).to_upper(), Track.LAYOUTS[tr]["name"], MenuUI.GOLD if c == Story.count() - 1 else MenuUI.ORANGE)
		t.set_image(MenuUI.load_tex("res://assets/ui/tracks/%d.jpg" % tr))
		t.title_l.add_theme_font_size_override("font_size", 26)
		var num := MenuUI.title("%d" % (c + 1), 64)
		num.position = Vector2(16, 2)
		t.content.add_child(num)
		if lockd:
			t.set_locked(true)
			num.position.x = 60
		elif Game.story_best.has(c) and int(Game.story_best[c]) <= Story.PASS:
			t.add_badge("PLATZ %d" % int(Game.story_best[c]), MenuUI.GREEN)
			if Game.story_bonus.has(c):
				t.add_badge("BONUS", MenuUI.GOLD)
		else:
			t.add_badge("NEU", MenuUI.ORANGE)
		t.focus_entered.connect(_show_info.bind(c))
		t.pressed.connect(_pick.bind(c))
		grid.add_child(t)
		tiles.append(t)
		if c == mini(Game.story_open, Story.count() - 1):
			focus_t = t
	last_focus = focus_t
	_show_info(mini(Game.story_open, Story.count() - 1))


func _show_info(c: int) -> void:
	var tr := Story.track(c)
	info_t.text = "KAPITEL %d · %s" % [c + 1, str(Story.chapter(c).get("title", "")).to_upper()]
	info_s.text = "%s · %d Runden · 8 Fahrer · Ziel: mindestens Platz %d" % [Track.LAYOUTS[tr]["name"], Game.laps_for(tr), Story.PASS]
	info_b.text = "Bonusziel: " + Story.bonus_text(c) if c <= Game.story_open else "Gesperrt: erst Kapitel %d schaffen" % c


func _pick(c: int) -> void:
	if c > Game.story_open:
		m.deny("Erst das Kapitel davor schaffen (mindestens Platz %d)" % Story.PASS)
		return
	MenuUI.sfx(self, "ok")
	Game.story_ch = c
	Game.mode = "story"
	Game.bots = 7
	Game.players = []
	m.open("setup", "story")
