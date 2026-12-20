extends MenuPage
## Statistik im Profil (Dennis 19.12.): Spielzeit, alle Modi (lokal, Casual, Freunde, Turniere, Ranked),
## Platzierungen, Strecken, Fahrzeuge und besondere Fakten. Daten: Game.stats (wird mit dem Konto
## auf kurvenfieber.eu gespeichert). Reiter: Überblick / Modi / Strecken & Fahrzeuge.

var tabs: MenuPage.Tabs
var body: Control


func build() -> void:
	crumb = "PROFIL"
	title = "STATISTIK"
	shot = "side"
	blur = true
	show_car = false
	tabs = MenuPage.Tabs.new().setup(["Überblick", "Modi", "Strecken & Fahrzeuge"])
	tabs.position = Vector2(96, 226)
	add_child(tabs)
	body = Control.new()
	body.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)


func enter(a) -> void:
	if a != null and str(a).is_valid_int():   # Test: --menupage=stats:2 öffnet den Reiter direkt
		tabs.set_idx(int(str(a)))
	_fill()


func on_input(e: InputEvent) -> bool:
	if is_lb(e) or is_rb(e):
		tabs.set_idx(tabs.idx + (-1 if is_lb(e) else 1))
		MenuUI.sfx(self, "whoosh")
		_fill()
		return true
	return false


func prompts() -> Array:
	return [["tabs", "Reiter"], ["back", "Zurück"]]


func _fill() -> void:
	for c in body.get_children():
		c.queue_free()
	match tabs.idx:
		0:
			_overview()
		1:
			_modes()
		2:
			_tracks()


# ---------------------------------------------------------------- Hilfen
static func dur(sec: float) -> String:
	var s := int(sec)
	if s >= 3600:
		return "%d Std. %02d Min." % [s / 3600, (s % 3600) / 60]
	return "%d Min." % (s / 60)


func _totals() -> Dictionary:
	var t := {"races": 0, "wins": 0, "podiums": 0, "place_sum": 0}
	var modes: Dictionary = Game.stats.get("modes", {})
	for k in modes:
		for f in t:
			t[f] = int(t[f]) + int(modes[k].get(f, 0))
	return t


func _big(parent: Control, value: String, label: String, col: Color = MenuUI.TEXT) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", MenuUI.glass(22, 16))
	p.custom_minimum_size = Vector2(318, 150)
	var v := MenuUI.vbox(0)
	p.add_child(v)
	v.add_child(MenuUI.lbl(label.to_upper(), 18, MenuUI.MUTED, "b"))
	var l := MenuUI.title(value, 60)
	if col != MenuUI.TEXT:
		l.material = null
		l.add_theme_color_override("font_color", col)
	v.add_child(l)
	parent.add_child(p)


## label_w: Breite der Beschriftung. In der schmalen Seitenspalte (Strecken & Fahrzeuge) kleiner,
## der Wert steht dann rechtsbündig und bleibt im Kasten.
func _fact_row(parent: Control, label: String, value: String, label_w: float = 520.0, val_col: Color = MenuUI.ORANGE_HI) -> void:
	var h := MenuUI.hbox(10)
	var l := MenuUI.lbl(label, 22, MenuUI.TEXT, "s")
	l.custom_minimum_size.x = label_w
	l.clip_text = true
	h.add_child(l)
	var vl := MenuUI.lbl(value, 22, val_col, "b")
	if label_w < 520.0:
		vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(vl)
	parent.add_child(h)


# ---------------------------------------------------------------- Überblick
func _overview() -> void:
	var t := _totals()
	var f: Dictionary = Game.stats.get("facts", {})
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	grid.position = Vector2(80, 290)
	body.add_child(grid)
	var races := int(t["races"])
	_big(grid, dur(float(Game.stats.get("playtime", 0.0))), "Spielzeit")
	_big(grid, MenuUI.num(races), "Rennen")
	_big(grid, MenuUI.num(int(t["wins"])), "Siege", MenuUI.GOLD)
	_big(grid, MenuUI.num(int(t["podiums"])), "Podeste")
	_big(grid, ("%d %%" % roundi(100.0 * int(t["wins"]) / races)) if races > 0 else "–", "Siegquote")
	var card := MenuUI.panel(26, 16)
	card.position = Vector2(80, 488)
	card.custom_minimum_size = Vector2(1680, 0)
	body.add_child(card)
	var cols := MenuUI.hbox(60)
	card.add_child(cols)
	var a := MenuUI.vbox(8)
	var b := MenuUI.vbox(8)
	cols.add_child(a)
	cols.add_child(b)
	a.add_child(MenuUI.lbl("BESONDERE FAKTEN", 20, MenuUI.ORANGE_HI, "b"))
	_fact_row(a, "Ø Platz", ("%.1f" % (float(t["place_sum"]) / races)).replace(".", ",") if races > 0 else "–")
	_fact_row(a, "Überholungen", MenuUI.num(int(f.get("overtakes", 0))))
	_fact_row(a, "Gadget-Treffer an Gegnern", MenuUI.num(int(f.get("hits", 0))))
	_fact_row(a, "Boxenstopps", MenuUI.num(int(f.get("stops", 0))))
	_fact_row(a, "Gefahrene Kilometer", ("%.1f km" % float(f.get("km", 0.0))).replace(".", ","))
	_fact_row(a, "Gefahrene Runden", MenuUI.num(int(f.get("laps", 0))))
	_fact_row(a, "Zeit auf der Strecke", dur(float(f.get("race_time", 0.0))))
	b.add_child(MenuUI.lbl("REKORDE", 20, MenuUI.ORANGE_HI, "b"))
	_fact_row(b, "Längste Siegesserie", "%d Siege" % int(f.get("best_streak", 0)))
	_fact_row(b, "Aktuelle Siegesserie", "%d" % int(f.get("streak", 0)))
	_fact_row(b, "Meiste Plätze in einem Rennen gutgemacht", "%d" % int(f.get("max_gain", 0)))
	_fact_row(b, "Vom letzten Startplatz zum Sieg", "%d×" % int(f.get("from_last_to_first", 0)))
	_fact_row(b, "Abstürze / Stürze", MenuUI.num(int(f.get("falls", 0))))
	_fact_row(b, "Verdiente Credits", MenuUI.num(int(f.get("credits", 0))))
	_fact_row(b, "Geöffnete Fieber-Boxen", MenuUI.num(int(f.get("boxes", 0))))


# ---------------------------------------------------------------- Modi
func _modes() -> void:
	var card := MenuUI.panel(26, 16)
	card.position = Vector2(80, 290)
	card.custom_minimum_size = Vector2(1680, 0)
	body.add_child(card)
	var v := MenuUI.vbox(6)
	card.add_child(v)
	var head := [["MODUS", 520], ["RENNEN", 180], ["SIEGE", 180], ["PODESTE", 180], ["Ø PLATZ", 180], ["BESTER", 180], ["SIEGQUOTE", 180]]
	v.add_child(_row(head, MenuUI.MUTED, 18, "b"))
	var modes: Dictionary = Game.stats.get("modes", {})
	for k in Game.STAT_MODES:
		var md: Dictionary = modes.get(k, {})
		var r := int(md.get("races", 0))
		var vals := [[Game.STAT_MODES[k], 520], [str(r), 180], [str(int(md.get("wins", 0))), 180], [str(int(md.get("podiums", 0))), 180],
			[("%.1f" % (float(md.get("place_sum", 0)) / r)).replace(".", ",") if r > 0 else "–", 180],
			[("%d." % int(md.get("best", 0))) if r > 0 else "–", 180],
			[("%d %%" % roundi(100.0 * int(md.get("wins", 0)) / r)) if r > 0 else "–", 180]]
		var row := _row(vals, MenuUI.TEXT if r > 0 else MenuUI.FAINT, 22, "s")
		if k == "ranked":
			(row.get_child(0) as Label).text += "  (nach der Closed Alpha)"
		v.add_child(row)


func _row(cells: Array, col: Color, size: int, font: String) -> HBoxContainer:
	var h := MenuUI.hbox(0)
	for c in cells:
		var l := MenuUI.lbl(str(c[0]), size, col, font)
		l.custom_minimum_size.x = c[1]
		h.add_child(l)
	return h


# ---------------------------------------------------------------- Strecken & Fahrzeuge
func _tracks() -> void:
	var card := MenuUI.panel(26, 16)
	card.position = Vector2(80, 290)
	card.custom_minimum_size = Vector2(1080, 0)
	body.add_child(card)
	var v := MenuUI.vbox(6)
	card.add_child(v)
	v.add_child(_row([["STRECKE", 420], ["RENNEN", 160], ["SIEGE", 160], ["BESTZEIT", 300]], MenuUI.MUTED, 18, "b"))
	var tracks: Dictionary = Game.stats.get("tracks", {})
	var fav := -1
	var fav_n := 0
	for i in Track.LAYOUTS.size():
		var td: Dictionary = tracks.get(str(i), {})
		var n := int(td.get("races", 0))
		if n > fav_n:
			fav_n = n
			fav = i
		var bt := _best_time(i)
		v.add_child(_row([[str(Track.LAYOUTS[i]["name"]), 420], [str(n), 160], [str(int(td.get("wins", 0))), 160], [bt, 300]], MenuUI.TEXT if n > 0 else MenuUI.FAINT, 22, "s"))
	var side := MenuUI.panel(26, 16)
	side.position = Vector2(1200, 290)
	side.custom_minimum_size = Vector2(560, 0)
	body.add_child(side)
	var sv := MenuUI.vbox(8)
	side.add_child(sv)
	sv.add_child(MenuUI.lbl("LIEBLINGSSTRECKE", 18, MenuUI.MUTED, "b"))
	sv.add_child(MenuUI.title(str(Track.LAYOUTS[fav]["name"]).to_upper() if fav >= 0 else "–", 44))
	sv.add_child(MenuUI.spacer(10))
	sv.add_child(MenuUI.lbl("FAHRZEUGE (RENNEN)", 18, MenuUI.MUTED, "b"))
	var vehs: Dictionary = Game.stats.get("vehicles", {})
	for i in Vehicles.LIST.size():
		var n := int(vehs.get(str(i), 0))
		var owned: bool = Game.owns_vehicle(i) or n > 0
		_fact_row(sv, str(Vehicles.LIST[i]["name"]), str(n) if owned else "nicht gekauft", 250.0, MenuUI.ORANGE_HI if owned else MenuUI.FAINT)


func _best_time(track: int) -> String:
	var b = Game.best_times.get(track, Game.best_times.get(str(track), null))
	if b == null:
		return "–"
	var best := float(b)
	return "%d:%05.2f" % [int(best) / 60, fmod(best, 60.0)]
