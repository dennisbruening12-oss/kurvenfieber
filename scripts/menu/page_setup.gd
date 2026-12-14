extends MenuPage
## Renneinstellung: nur Spieler 1 darf ändern. Links die Einstellungen, rechts die Strecken-
## bzw. Cup-Karte, darunter die angemeldeten Spieler.

const WEATHERS := [["Abwechselnd", "auto"], ["Tag", "tag"], ["Abend", "abend"], ["Nacht", "nacht"], ["Regen", "regen"]]
const BOTS := [0, 1, 3, 5, 7]

var rows_box: VBoxContainer
var go_btn: MenuEntry
var card_img: TextureRect
var card_imgs: HBoxContainer
var card_t: Label
var card_s: Label
var card_info: Label
var players_box: HBoxContainer
var note: Label
var mode := "single"


func build() -> void:
	crumb = "LOKALES SPIEL"
	shot = "side"
	rows_box = MenuUI.vbox(8)
	rows_box.position = Vector2(92, 262)
	add_child(rows_box)
	# Streckenkarte rechts
	var card := Panel.new()
	card.position = Vector2(980, 262)
	card.size = Vector2(860, 560)
	card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	card.add_theme_stylebox_override("panel", MenuUI.box(Color(0.04, 0.06, 0.1, 0.9), 18, 0, Color.TRANSPARENT, 0))
	add_child(card)
	card_img = MenuUI.tex_rect(null)
	card_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(card_img)
	card_imgs = MenuUI.hbox(0)
	card_imgs.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(card_imgs)
	var sh := MenuUI.grad_rect(Color(0, 0, 0, 0), Color(0.01, 0.02, 0.04, 0.94))
	sh.set_anchors_preset(Control.PRESET_FULL_RECT)
	sh.anchor_top = 0.35
	card.add_child(sh)
	var cv := MenuUI.vbox(2)
	cv.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	cv.offset_left = 30
	cv.offset_right = -30
	cv.offset_top = -210
	cv.offset_bottom = -24
	cv.alignment = BoxContainer.ALIGNMENT_END
	card.add_child(cv)
	card_s = MenuUI.lbl("", 20, MenuUI.ORANGE_HI, "b")
	cv.add_child(card_s)
	card_t = MenuUI.title("", 60)
	cv.add_child(card_t)
	card_info = MenuUI.wrap(MenuUI.lbl("", 21, MenuUI.MUTED, "s"), 790)
	cv.add_child(card_info)
	# Spieler
	players_box = MenuUI.hbox(14)
	players_box.position = Vector2(980, 846)
	add_child(players_box)
	note = MenuUI.wrap(MenuUI.lbl("", 18, MenuUI.FAINT, "s"), 860)
	note.position = Vector2(980, 912)
	add_child(note)


func enter(a) -> void:
	mode = str(a) if a != null else Game.mode
	Game.mode = mode
	if mode == "cup" and not Game.cup_unlocked(Game.cup_sel):
		Game.cup_sel = 0
	title = {"story": "STORY", "single": "EINZELRENNEN", "cup": "CUP", "time": "ZEITRENNEN"}.get(mode, "RENNEN")
	if mode == "story":
		crumb = "KAPITEL %d" % (Game.story_ch + 1)
	else:
		crumb = "LOKALES SPIEL · RENNEINSTELLUNG"
	m.title_l.text = title
	m.crumb_l.text = crumb
	if Game.players.is_empty():
		Game.players = [{"dev": m.last_device, "name": Game.player_name(), "vehicle": Game.vehicle, "color": 0}]
	var np := Game.players.size()
	if mode in ["single", "cup"]:
		Game.bots = mini(Game.bots, 8 - np)
	_build_rows()
	_refresh_card()
	_fill_players()


func _build_rows() -> void:
	for c in rows_box.get_children():
		c.queue_free()
	var w := 820.0
	var rows: Array[Control] = []
	if mode == "single" or mode == "time":
		var tn := []
		for i in Track.LAYOUTS.size():
			tn.append(Track.LAYOUTS[i]["name"])
		rows.append(MenuRow.option("Strecke", tn, func() -> int: return Game.track_sel, func(i: int) -> void:
			Game.track_sel = i
			_refresh_card(), w))
	if mode == "cup":
		var cn := []
		for c in Game.cups():
			cn.append(c["name"])
		rows.append(MenuRow.option("Cup", cn, func() -> int: return Game.cup_sel, func(i: int) -> void:
			Game.cup_sel = i
			_refresh_card(), w))
	if mode == "single" or mode == "cup":
		var np := Game.players.size()
		var opts := []
		var vals := []
		for b in BOTS:
			if b + np <= 8:
				opts.append("Keine" if b == 0 else ("1 Bot" if b == 1 else "%d Bots" % b))
				vals.append(b)
		if not vals.has(8 - np):
			opts.append("%d Bots" % (8 - np))
			vals.append(8 - np)
		rows.append(MenuRow.option("Gegner", opts, func() -> int: return maxi(0, vals.find(Game.bots)), func(i: int) -> void:
			Game.bots = vals[i]
			_refresh_card(), w))
	if mode != "time" and mode != "story":
		rows.append(MenuRow.option("Renndauer", ["Kurz", "Normal", "Lang"], func() -> int: return Game.laps_adj + 1, func(i: int) -> void:
			Game.laps_adj = i - 1
			_refresh_card(), w))
	if mode == "single" or mode == "cup":
		rows.append(MenuRow.option("Qualifying", ["Aus", "An: 1 Runde allein, Zeit = Startplatz"], func() -> int: return 1 if Game.quali else 0, func(i: int) -> void: Game.quali = i == 1, w))
	if mode != "time":
		rows.append(MenuRow.option("Gegner-Stärke", ["Einfach", "Normal", "Schwer", "Hardcore"], func() -> int: return Game.difficulty, func(i: int) -> void: Game.difficulty = i, w))
	if mode != "story":
		var wn := []
		for x in WEATHERS:
			wn.append(x[0])
		rows.append(MenuRow.option("Tageszeit und Wetter", wn, func() -> int:
			for i in WEATHERS.size():
				if WEATHERS[i][1] == Game.weather:
					return i
			return 0, func(i: int) -> void: Game.weather = WEATHERS[i][1], w))
	for r in rows:
		rows_box.add_child(r)
	rows_box.add_child(MenuUI.spacer(14))
	go_btn = MenuEntry.make(0, "LOS GEHT'S", "Start", "", w, 84)
	go_btn.pressed.connect(func() -> void: m.start_race())
	rows_box.add_child(go_btn)
	last_focus = go_btn


func _refresh_card() -> void:
	for c in card_imgs.get_children():
		c.queue_free()
	card_img.visible = true
	if Game.is_story():
		var c := Game.story_ch
		var tr := Story.track(c)
		card_img.texture = MenuUI.load_tex("res://assets/ui/tracks/%d.jpg" % tr)
		card_s.text = "KAPITEL %d · %s" % [c + 1, str(Track.LAYOUTS[tr]["name"]).to_upper()]
		card_t.text = Story.title(c).to_upper()
		card_info.text = "%d Runden · 8 Fahrer · Ziel: mindestens Platz %d\nBonusziel: %s" % [Game.laps_for(tr), Story.PASS, Story.bonus_text(c)]
	elif Game.is_cup():
		card_img.visible = false
		var tracks: Array = Game.cup_tracks()
		for i in tracks:
			var tx := MenuUI.tex_rect(MenuUI.load_tex("res://assets/ui/tracks/%d.jpg" % i))
			tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tx.custom_minimum_size = Vector2(286, 560)
			card_imgs.add_child(tx)
		var parts := PackedStringArray()
		for i in tracks:
			parts.append("%s (%d Runden)" % [Track.LAYOUTS[i]["name"], Game.laps_for(i)])
		var cd: Dictionary = Game.cups()[Game.cup_sel]
		card_s.text = "CUP · 3 STRECKEN · %d FAHRER" % (Game.players.size() + Game.bots)
		card_t.text = str(cd["name"]).to_upper()
		var txt := ", ".join(parts)
		if not Game.cup_unlocked(Game.cup_sel):
			txt = "Noch gesperrt: im Story-Modus freischalten (zum Testen trotzdem fahrbar).\n" + txt
		card_info.text = txt
	else:
		var L: Dictionary = Track.LAYOUTS[Game.track_sel]
		card_img.texture = MenuUI.load_tex("res://assets/ui/tracks/%d.jpg" % Game.track_sel)
		card_t.text = str(L["name"]).to_upper()
		var km := Game.track_len(Game.track_sel) / 1000.0
		if mode == "time":
			var bt: float = Game.best_times.get(Game.track_sel, -1.0)
			card_s.text = "ZEITRENNEN · %.1f KM · %d RUNDEN" % [km, Game.laps_for(Game.track_sel)]
			card_info.text = "Bestzeit: " + (m.fmt_time(bt) if bt >= 0.0 else "noch keine")
		else:
			card_s.text = "%s · %.1f KM · %d RUNDEN · %d FAHRER" % [str(L["kind"]).to_upper(), km, Game.laps_for(Game.track_sel), Game.players.size() + Game.bots]
			card_info.text = str(L.get("story", ""))
	(card_t.material as ShaderMaterial).set_shader_parameter("width", 60 * 0.6 * maxf(4.0, card_t.text.length()))


func _fill_players() -> void:
	for c in players_box.get_children():
		c.queue_free()
	for i in Game.players.size():
		var p: Dictionary = Game.players[i]
		players_box.add_child(PlayerSelect.chip(i, p))
	if Game.players.size() > 1:
		note.text = "Geteilter Bildschirm im Rennen folgt im nächsten Schritt. Bis dahin fährt Spieler 1, die anderen sind schon gespeichert."
	elif mode == "story":
		note.text = "Story: 1 Spieler"
	else:
		note.text = ""


## Nur Spieler 1 bedient diese Seite
func on_input(e: InputEvent) -> bool:
	if Game.players.size() <= 1:
		return false
	var p1: String = Game.players[0]["dev"]
	var dev := ""
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		dev = "pad:%d" % e.device
	elif e is InputEventKey or e is InputEventMouse:
		dev = "kbm"
	return dev != "" and dev != p1


func _input(e: InputEvent) -> void:
	# Eingaben anderer Spieler schon vor der Fokus-Steuerung verwerfen
	if visible and m.cur == self and m.dialog == null and on_input(e):
		get_viewport().set_input_as_handled()


func first_focus() -> Control:
	return go_btn


func prompts() -> Array:
	var l := [["stick", "Ändern"], ["ok", "Starten"], ["back", "Zurück"]]
	if Game.players.size() > 1:
		l.append(["touch", "Nur Spieler 1"])
	return l
