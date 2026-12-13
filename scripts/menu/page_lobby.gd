extends MenuPage
## Online-Suche und Startraum (Vorschau ohne Server: Mitspieler werden simuliert).
##   Suche: Zeit läuft, gefundene Spieler zählen hoch, "Rennen gefunden" mit Annehmen.
##   Startraum: Plätze füllen sich, Timer läuft. Casual: danach füllen Bots auf, Abstimmung
##   über 2 Karten + "Zufällige andere Karte" (Gleichstand = Zufall). Ranked: keine Bots, keine Abstimmung.
##   Ende: Probefahrt offline gegen Bots auf der gewählten Strecke.

const ROOM_TIME := 30.0
const NAMES := ["NitroNina", "Kurvenkaiser", "DriftDoc", "Asphaltpilot", "Turbotom", "LenaLaunch", "Boxenluder", "Schikanenfuchs",
	"ApexAnna", "Vollgasvicky", "Rasender_Rolf", "GripGregor", "Windschatten", "Kiesbett_Karl", "Zielflagge99", "Startnummer8",
	"Ölwechsel", "PolePaula", "Heckflosse", "Ventilator"]

var kind := "casual"
var md: Dictionary = {}
var phase := "search"
var t := 0.0
var need := 8
var found := 0
var slots: Array = []      # [{name, rank, ping, bot, ready, ui}]
var votes := [0, 0, 0]
var my_vote := -1
var vote_tracks: Array = []
var rng := RandomNumberGenerator.new()
var box: Control
var search_ui := {}
var room_ui := {}
var vote_tiles: Array[MenuTile] = []
var winner := -1
var end_ui: Control


func build() -> void:
	crumb = "ONLINE"
	shot = "wide"
	blur = true
	show_car = false
	box = Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)


func enter(a) -> void:
	rng.randomize()
	kind = a.get("kind", "casual") if a is Dictionary else "casual"
	md = a.get("mode", {}) if a is Dictionary else {}
	need = int(md.get("n", 8))
	title = ("CASUAL · " if kind == "casual" else "RANKED · ") + str(md.get("t", ""))
	_start_search()


func leave() -> void:
	phase = "off"


func back() -> bool:
	if phase == "search" or phase == "found":
		m.toast("Suche abgebrochen", MenuUI.BLUE)
		phase = "off"
		return false
	if phase == "room":
		m.ask("Startraum verlassen?", "Du verlässt die Gruppe. In Ranked zählt das später als Abbruch.", "VERLASSEN", func() -> void:
			phase = "off"
			m.back_to("online_modes"))
		return true
	return false


func _clear() -> void:
	for c in box.get_children():
		c.queue_free()
	vote_tiles.clear()


# =====================================================================
#  Suche
# =====================================================================
func _start_search() -> void:
	_clear()
	phase = "search"
	t = 0.0
	found = 1
	var p := MenuUI.panel(36, 24)
	p.custom_minimum_size = Vector2(760, 0)
	box.add_child(p)
	var v := MenuUI.vbox(10)
	p.add_child(v)
	var spin := Control.new()
	spin.custom_minimum_size = Vector2(120, 120)
	spin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	spin.draw.connect(func() -> void:
		var c := Vector2(60, 60)
		spin.draw_arc(c, 50, 0, TAU, 64, Color(1, 1, 1, 0.08), 8.0, true)
		var a0 := t * 4.0
		spin.draw_arc(c, 50, a0, a0 + 1.6, 32, MenuUI.ORANGE, 8.0, true)
		spin.draw_arc(c, 36, -a0 * 0.7, -a0 * 0.7 + 1.0, 24, MenuUI.BLUE, 5.0, true))
	v.add_child(spin)
	var hl := MenuUI.title("SUCHE SPIELER", 54)
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hl)
	var tl := MenuUI.lbl("0:00", 40, MenuUI.TEXT, "t")
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	var sub := MenuUI.lbl("", 21, MenuUI.MUTED, "s")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(680, 10)
	bar.show_percentage = false
	bar.max_value = need
	bar.add_theme_stylebox_override("background", MenuUI.box(Color(1, 1, 1, 0.08), 5, 0, Color.TRANSPARENT, 0))
	bar.add_theme_stylebox_override("fill", MenuUI.box(MenuUI.ORANGE, 5, 0, Color.TRANSPARENT, 0))
	v.add_child(bar)
	var win := "Suchfenster wird nach 30 und 90 Sekunden weiter" if kind == "ranked" else "Geschätzte Wartezeit 0:30 · danach füllen Bots auf"
	var wl := MenuUI.lbl(win, 18, MenuUI.FAINT, "s")
	wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(wl)
	p.reset_size()
	p.position = Vector2(960, 560) - p.size * 0.5
	search_ui = {"spin": spin, "time": tl, "sub": sub, "bar": bar, "panel": p, "head": hl}
	m.set_prompts([["back", "Suche abbrechen"]])


func _found() -> void:
	phase = "found"
	t = 0.0
	(search_ui["head"] as Label).text = "RENNEN GEFUNDEN!"
	(search_ui["sub"] as Label).text = "Annehmen innerhalb von 10 Sekunden"
	MenuUI.sfx(self, "buy")
	m.flash(MenuUI.ORANGE, 0.25)
	m.set_prompts([["ok", "Annehmen"], ["back", "Ablehnen"]])


# =====================================================================
#  Startraum
# =====================================================================
func _start_room() -> void:
	_clear()
	phase = "room"
	t = 0.0
	slots.clear()
	slots.append({"name": Game.player_name(), "rank": Game.RANKS[0], "ping": 18, "bot": false, "ready": true, "me": true})
	var start := mini(need - 1, rng.randi_range(1, maxi(1, need / 3)))
	for i in start:
		_add_player(false)
	# Plätze
	var cols := 2 if need <= 8 else 4
	var sw := 520.0 if need <= 8 else 300.0
	var sh := 80.0 if need <= 8 else 64.0
	if need == 2:
		cols = 2
		sw = 520.0
		sh = 160.0
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 12)
	g.position = Vector2(92, 262)
	box.add_child(g)
	room_ui["grid"] = g
	room_ui["slot_size"] = Vector2(sw, sh)
	_fill_grid()
	# Timer rechts oben
	var tp := MenuUI.panel(20, 16)
	tp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tp.offset_right = -64
	tp.offset_top = 124
	box.add_child(tp)
	var tv := MenuUI.vbox(-4)
	tp.add_child(tv)
	tv.add_child(MenuUI.lbl("START IN", 18, MenuUI.MUTED, "b"))
	var tl := MenuUI.title("0:30", 64)
	tv.add_child(tl)
	var tsub := MenuUI.lbl("", 17, MenuUI.FAINT, "s")
	tv.add_child(tsub)
	room_ui["timer"] = tl
	room_ui["tsub"] = tsub
	# Abstimmung (nur Casual)
	if kind == "casual":
		var pool: Array = range(Track.LAYOUTS.size())
		pool.shuffle()
		vote_tracks = [pool[0], pool[1], -1]
		var vh := MenuUI.hbox(18)
		vh.position = Vector2(92, 700)
		box.add_child(vh)
		var vl := MenuUI.lbl("STRECKE WÄHLEN", 20, MenuUI.MUTED, "b")
		vl.position = vh.position + Vector2(0, -34)
		box.add_child(vl)
		for i in 3:
			var tr: int = vote_tracks[i]
			var tt := MenuTile.make(Vector2(340, 236), Track.LAYOUTS[tr]["name"] if tr >= 0 else "ZUFÄLLIG", "Strecke" if tr >= 0 else "eine andere Karte", MenuUI.BLUE)
			tt.title_l.add_theme_font_size_override("font_size", 24)
			if tr >= 0:
				tt.set_image(MenuUI.load_tex("res://assets/ui/tracks/%d.jpg" % tr))
			else:
				tt.set_bg(Color("141b28"))
				tt.set_glyph("search", Color(1, 1, 1, 0.8), 0.4)
			var cnt := MenuUI.lbl("0", 44, MenuUI.TEXT, "t")
			cnt.position = Vector2(16, 8)
			cnt.add_theme_constant_override("outline_size", 8)
			cnt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
			tt.content.add_child(cnt)
			tt.set_meta("cnt", cnt)
			var idx := i
			tt.pressed.connect(func() -> void: _vote(idx))
			vh.add_child(tt)
			vote_tiles.append(tt)
		vote_tiles[0].grab_focus.call_deferred()
		m.set_prompts([["stick", "Strecke"], ["ok", "Abstimmen"], ["back", "Verlassen"]])
	else:
		var pool2: Array = range(Track.LAYOUTS.size() - 1)
		vote_tracks = [pool2[rng.randi() % pool2.size()]]
		var note := MenuUI.wrap(MenuUI.lbl("Ranked: Die Strecke wird zufällig gewählt. Keine Bots: Das Rennen startet, sobald genug Spieler da sind.", 21, MenuUI.MUTED, "s"), 640)
		note.position = Vector2(1160, 330)
		box.add_child(note)
		m.set_prompts([["back", "Verlassen"]])
	var chat := MenuUI.hbox(10)
	chat.position = Vector2(92, 960 - 60)
	box.add_child(chat)


func _add_player(bot: bool) -> void:
	var used := []
	for s in slots:
		used.append(s["name"])
	var nm: String = "Bot " + str(ProfilePages.NAMES[rng.randi() % ProfilePages.NAMES.size()]) if bot else NAMES[rng.randi() % NAMES.size()]
	var tries := 0
	while used.has(nm) and tries < 30:
		nm = NAMES[rng.randi() % NAMES.size()] if not bot else "Bot %d" % (slots.size() + 1)
		tries += 1
	slots.append({"name": nm, "rank": Game.RANKS[rng.randi() % 4], "ping": rng.randi_range(12, 85), "bot": bot, "ready": bot or rng.randf() < 0.6, "me": false})


func _fill_grid() -> void:
	var g: GridContainer = room_ui["grid"]
	for c in g.get_children():
		c.queue_free()
	var sz: Vector2 = room_ui["slot_size"]
	for i in need:
		var p := PanelContainer.new()
		p.custom_minimum_size = sz
		var has := i < slots.size()
		var s: Dictionary = slots[i] if has else {}
		var st := MenuUI.box(Color(0.03, 0.05, 0.08, 0.82 if has else 0.4), 12, 0, Color.TRANSPARENT, 10)
		if has and s.get("me", false):
			st.border_width_left = 5
			st.border_color = MenuUI.ORANGE
		p.add_theme_stylebox_override("panel", st)
		var h := MenuUI.hbox(12)
		p.add_child(h)
		var small := sz.y < 70
		if has:
			var av := MenuUI.tex_rect(ProfilePages.avatar_tex(i if not s.get("me", false) else int(Game.profile.get("avatar", 0))), false)
			av.custom_minimum_size = Vector2(sz.y - 22, sz.y - 22)
			h.add_child(av)
			var v := MenuUI.vbox(-4)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.alignment = BoxContainer.ALIGNMENT_CENTER
			v.add_child(MenuUI.lbl(s["name"], 18 if small else 22, MenuUI.TEXT, "b"))
			var sub := MenuUI.hbox(8)
			if s["bot"]:
				sub.add_child(MenuUI.badge("BOT", MenuUI.BLUE, false))
			else:
				var ri: int = Game.RANKS.find(s["rank"])
				sub.add_child(MenuUI.lbl(str(s["rank"]), 15 if small else 17, Color(Game.RANK_COLS[maxi(0, ri)]), "b"))
				sub.add_child(MenuUI.lbl("%d ms" % s["ping"], 15 if small else 17, MenuUI.FAINT, "s"))
			v.add_child(sub)
			h.add_child(v)
			h.add_child(MenuGlyph.make("check" if s["ready"] else "clock", 26 if small else 32, MenuUI.GREEN if s["ready"] else MenuUI.FAINT))
		else:
			var l := MenuUI.lbl("Suche …" if kind == "ranked" or t < ROOM_TIME else "", 18, MenuUI.FAINT, "s")
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			h.add_child(l)
		g.add_child(p)


func _vote(i: int) -> void:
	if phase != "room" or winner >= 0:
		return
	if my_vote >= 0:
		votes[my_vote] -= 1
	my_vote = i
	votes[i] += 1
	MenuUI.sfx(self, "ok")
	_show_votes()


func _show_votes() -> void:
	for i in vote_tiles.size():
		var tl: MenuTile = vote_tiles[i]
		(tl.get_meta("cnt") as Label).text = str(votes[i])
		tl.set_accent(MenuUI.ORANGE if i == my_vote else MenuUI.BLUE)


func _process(dt: float) -> void:
	if not visible or m.cur != self:
		return
	t += dt
	match phase:
		"search":
			(search_ui["spin"] as Control).queue_redraw()
			(search_ui["time"] as Label).text = "%d:%02d" % [int(t) / 60, int(t) % 60]
			if rng.randf() < dt * 1.6 and found < need:
				found += 1
			(search_ui["bar"] as ProgressBar).value = found
			(search_ui["sub"] as Label).text = "%d von %d Spielern gefunden · Region Europa" % [found, need]
			if t > (4.0 if kind == "casual" else 5.5):
				_found()
		"found":
			(search_ui["spin"] as Control).queue_redraw()
			if t > 10.0:
				m.toast("Nicht angenommen: Suche beendet", MenuUI.RED)
				phase = "off"
				m.back()
		"room":
			var left := maxf(0.0, ROOM_TIME - t)
			(room_ui["timer"] as Label).text = "0:%02d" % ceili(left)
			var changed := false
			# echte Spieler kommen nach und nach dazu
			if slots.size() < need and rng.randf() < dt * 0.35:
				_add_player(false)
				changed = true
			for s in slots:
				if not s["ready"] and rng.randf() < dt * 0.3:
					s["ready"] = true
					changed = true
			# andere stimmen ab
			if kind == "casual" and rng.randf() < dt * 0.5 and votes[0] + votes[1] + votes[2] < slots.size():
				votes[rng.randi() % 3] += 1
				_show_votes()
			if kind == "casual":
				(room_ui["tsub"] as Label).text = "Danach füllen Bots die freien Plätze" if slots.size() < need else "Alle Plätze belegt"
			else:
				(room_ui["tsub"] as Label).text = "%d von %d Spielern" % [slots.size(), need]
			if left <= 0.0:
				if kind == "casual":
					while slots.size() < need:
						_add_player(true)
					changed = true
					_decide()
				elif slots.size() >= mini(need, 6) or need == 2 and slots.size() == 2:
					_decide()
			if changed:
				_fill_grid()


func _decide() -> void:
	phase = "decided"
	if kind == "casual":
		var best := maxi(votes[0], maxi(votes[1], votes[2]))
		var cands := []
		for i in 3:
			if votes[i] == best:
				cands.append(i)
		winner = cands[rng.randi() % cands.size()]   # Gleichstand: Zufall
		var tr: int = vote_tracks[winner]
		if tr < 0:
			var pool := []
			for i in Track.LAYOUTS.size():
				if i != vote_tracks[0] and i != vote_tracks[1]:
					pool.append(i)
			tr = pool[rng.randi() % pool.size()]
		vote_tracks.append(tr)
		for i in vote_tiles.size():
			vote_tiles[i].modulate.a = 1.0 if i == winner else 0.35
		var wt := vote_tiles[winner]
		wt.pivot_offset = wt.size * 0.5
		wt.create_tween().tween_property(wt, "scale", Vector2(1.12, 1.12), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_end_panel(vote_tracks[-1])


func _end_panel(tr: int) -> void:
	MenuUI.sfx(self, "buy")
	m.flash(MenuUI.ORANGE, 0.3)
	var p := MenuUI.panel(30, 20)
	p.custom_minimum_size = Vector2(760, 0)
	box.add_child(p)
	var v := MenuUI.vbox(10)
	p.add_child(v)
	v.add_child(MenuUI.lbl("STRECKE", 20, MenuUI.MUTED, "b"))
	v.add_child(MenuUI.title(str(Track.LAYOUTS[tr]["name"]).to_upper(), 56))
	v.add_child(MenuUI.wrap(MenuUI.lbl("Hier würde jetzt %s starten. Die Online-Server folgen später. Willst du die Strecke offline gegen Bots probefahren?" % ("das Qualifying" if md.get("quali", false) else "das Rennen"), 21, MenuUI.MUTED, "s"), 700))
	var go := MenuEntry.make(0, "PROBEFAHRT STARTEN", "Offline", "", 700, 66)
	go.pressed.connect(func() -> void:
		Game.mode = "single"
		Game.track_sel = tr
		Game.bots = 1 if need == 2 else 7
		Game.players = []
		m.start_race())
	v.add_child(go)
	var bk := MenuEntry.make(0, "ZURÜCK ZU ONLINE", "", "", 700, 66)
	bk.pressed.connect(func() -> void: m.back_to("online"))
	v.add_child(bk)
	p.reset_size()
	p.position = Vector2(960, 640) - p.size * 0.5 + (Vector2(0, 120) if need > 8 else Vector2.ZERO)
	go.grab_focus.call_deferred()
	m.set_prompts([["ok", "Auswählen"], ["back", "Zurück"]])


func on_input(e: InputEvent) -> bool:
	if phase == "found" and e.is_action_pressed("ui_accept"):
		_start_room()
		return true
	return false


func focus_default() -> void:
	if phase == "room" and not vote_tiles.is_empty():
		vote_tiles[maxi(0, my_vote)].grab_focus()
	elif phase == "search" or phase == "found":
		get_viewport().gui_release_focus()


func prompts() -> Array:
	return [["back", "Suche abbrechen"]]


## Nur Tests: direkt in den Startraum springen (mit Abstimmung)
func test_room(sec: float) -> void:
	_start_room()
	t = sec
	votes = [2, 1, 1]
	my_vote = 0
	_show_votes()
