extends MenuPage
## Einstellungen: Reiter Video / Audio / Steuerung (L1/R1). Alles mit dem Controller bedienbar:
## hoch/runter wählt die Zeile, links/rechts ändert den Wert (MenuRow), Steuerung: ✕ = neu belegen.

const RESOLUTIONS := [[1280, 720], [1600, 900], [1920, 1080], [2560, 1440], [3840, 2160]]
const QUAL := ["niedrig", "mittel", "hoch", "ultra"]
const ROW_W := 980.0

var tabs: MenuPage.Tabs
var sc: ScrollContainer
var list: VBoxContainer
var hint_t: Label
var hint_b: Label
var ctl_dev := "pad"
var listen := {}
var dirty := false


func build() -> void:
	crumb = "OPTIONEN"
	title = "EINSTELLUNGEN"
	shot = "side"
	blur = true
	show_car = true
	tabs = MenuPage.Tabs.new().setup(["Video", "Audio", "Steuerung", "Konto"])
	tabs.position = Vector2(96, 226)
	add_child(tabs)
	sc = ScrollContainer.new()
	sc.position = Vector2(80, 282)
	sc.size = Vector2(ROW_W + 30, 680)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.follow_focus = true
	add_child(sc)
	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_left", 12)
	mc.add_theme_constant_override("margin_top", 6)
	mc.add_theme_constant_override("margin_bottom", 40)
	sc.add_child(mc)
	list = MenuUI.vbox(8)
	mc.add_child(list)
	# Erklärung zur gewählten Zeile rechts
	var card := MenuUI.panel(26, 16)
	card.position = Vector2(1180, 270)
	card.custom_minimum_size = Vector2(560, 0)
	add_child(card)
	var v := MenuUI.vbox(10)
	card.add_child(v)
	hint_t = MenuUI.lbl("", 30, MenuUI.TEXT, "t")
	v.add_child(hint_t)
	hint_b = MenuUI.wrap(MenuUI.lbl("", 21, MenuUI.MUTED, "s"), 508)
	v.add_child(hint_b)


func enter(a) -> void:
	if a != null and str(a).is_valid_int():
		tabs.set_idx(int(str(a)))
	_fill()


func leave() -> void:
	listen = {}
	if dirty:
		Game.save_settings()
		dirty = false


func on_input(e: InputEvent) -> bool:
	if not listen.is_empty():
		return true
	if is_lb(e) or is_rb(e):
		tabs.set_idx(tabs.idx + (-1 if is_lb(e) else 1))
		MenuUI.sfx(self, "whoosh")
		last_focus = null
		_fill()
		return true
	if is_extra(e) and tabs.idx == 2:
		_reset_binds()
		return true
	return false


func prompts() -> Array:
	if tabs != null and tabs.idx == 2:
		return [["tabs", "Reiter"], ["ok", "Neu belegen"], ["extra", "Standard"], ["back", "Zurück"]]
	if tabs != null and tabs.idx == 3:
		return [["tabs", "Reiter"], ["ok", "Auswählen"], ["back", "Zurück"]]
	return [["tabs", "Reiter"], ["stick", "Wert ändern"], ["back", "Zurück"]]


# ---------------------------------------------------------------- Aufbau
func _clear() -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()


func _fill(focus_key: String = "") -> void:
	_clear()
	match tabs.idx:
		0:
			_video()
		1:
			_audio()
		2:
			_controls(focus_key)
		3:
			_account()
	m.set_prompts(prompts())
	if focus_key == "":
		var first: Control = null
		for c in list.get_children():
			if c is BaseButton:
				first = c
				break
		last_focus = first
		if first != null and is_visible_in_tree():
			first.grab_focus.call_deferred()


func _row_hint(r: Control, t: String, b: String) -> void:
	r.focus_entered.connect(func() -> void:
		hint_t.text = t.to_upper()
		hint_b.text = b)


func _opt(t: String, opts: Array, g: Callable, s: Callable, hint: String = "") -> MenuRow:
	var r := MenuRow.option(t, opts, g, func(i: int) -> void:
		s.call(i)
		dirty = true, ROW_W)
	_row_hint(r, t, hint)
	list.add_child(r)
	track_focus(r)
	return r


func _head(t: String) -> void:
	var h := section(t)
	list.add_child(MenuUI.spacer(6))
	list.add_child(h)


func _gfx_idx(key: String, vals: Array) -> int:
	return maxi(0, vals.find(Game.gfx[key]))


func _gfx_set(key: String, vals: Array, i: int) -> void:
	Game.gfx[key] = vals[i]
	if key != "quality" and Game.QUALITY.has(Game.gfx["quality"]) and Game.QUALITY[Game.gfx["quality"]].has(key):
		Game.gfx["quality"] = "eigene"
		_refresh_rows()
	Game.apply_video()


func _refresh_rows() -> void:
	for c in list.get_children():
		if c is CanvasItem:
			c.queue_redraw()


func _onoff(t: String, key: String, hint: String) -> void:
	_opt(t, ["An", "Aus"], func() -> int: return 0 if Game.gfx[key] else 1, func(i: int) -> void: _gfx_set(key, [true, false], i), hint)


func _video() -> void:
	_head("Anzeige")
	_opt("Grafikqualität", ["Niedrig", "Mittel", "Hoch", "Ultra", "Eigene"], func() -> int:
		var i := QUAL.find(Game.gfx["quality"])
		return i if i >= 0 else 4, func(i: int) -> void:
			if i < 4:
				Game.set_quality(QUAL[i])
				_refresh_rows(), "Setzt alle Werte darunter auf eine Voreinstellung. Änderst du einen einzelnen Wert, steht hier „Eigene“.")
	_opt("Anzeigemodus", ["Vollbild", "Randloses Fenster", "Fenster"], func() -> int: return _gfx_idx("window", ["vollbild", "randlos", "fenster"]),
		func(i: int) -> void: _gfx_set("window", ["vollbild", "randlos", "fenster"], i), "Vollbild hat die geringste Eingabeverzögerung. Randlos wechselt schneller zu anderen Programmen.")
	var rn := []
	for r in RESOLUTIONS:
		rn.append("%d × %d" % r)
	_opt("Fenstergröße", rn, func() -> int:
		for i in RESOLUTIONS.size():
			if int(RESOLUTIONS[i][0]) == int(Game.gfx["res"][0]):
				return i
		return 2, func(i: int) -> void: _gfx_set("res", RESOLUTIONS, i), "Gilt im Fenstermodus. Im Vollbild nutzt das Spiel die Auflösung des Monitors.")
	_opt("VSync", ["An", "Aus"], func() -> int: return 0 if Game.gfx["vsync"] else 1, func(i: int) -> void: _gfx_set("vsync", [true, false], i), "Verhindert Bildrisse. Aus = etwas geringere Verzögerung.")
	_opt("Bildrate begrenzen", ["Frei", "60", "120", "144", "165", "240"], func() -> int: return _gfx_idx("fps", [0, 60, 120, 144, 165, 240]),
		func(i: int) -> void: _gfx_set("fps", [0, 60, 120, 144, 165, 240], i), "Obergrenze für Bilder pro Sekunde, spart Strom und hält die Lüfter leise.")
	_head("Bildqualität")
	_opt("Kantenglättung", ["TAA", "MSAA 4×", "FXAA", "Aus"], func() -> int: return _gfx_idx("aa", ["taa", "msaa", "fxaa", "aus"]),
		func(i: int) -> void: _gfx_set("aa", ["taa", "msaa", "fxaa", "aus"], i), "TAA glättet am saubersten, FXAA ist am schnellsten.")
	_opt("Render-Auflösung", ["100 %", "85 % (FSR)", "75 % (FSR)", "60 % (FSR)"], func() -> int: return _gfx_idx("scale", [1.0, 0.85, 0.75, 0.6]),
		func(i: int) -> void: _gfx_set("scale", [1.0, 0.85, 0.75, 0.6], i), "Rendert intern kleiner und skaliert mit AMD FSR hoch. Bringt viel Leistung bei wenig Verlust.")
	_opt("Schatten", ["Niedrig", "Mittel", "Hoch", "Ultra"], func() -> int: return clampi(int(Game.gfx["shadows"]), 0, 3),
		func(i: int) -> void: _gfx_set("shadows", [0, 1, 2, 3], i), "Auflösung und Weichheit der Schatten.")
	_onoff("Umgebungsverdeckung", "ssao", "Dunkelt Ecken und Kontaktstellen ab (SSAO). Wirkt deutlich realistischer.")
	_onoff("Spiegelungen", "ssr", "Spiegelungen auf Lack, nassem Asphalt und Wasser (SSR).")
	_onoff("Leuchteffekte", "glow", "Lichtschein um helle Flächen, Boost-Flammen und Scheinwerfer.")
	_onoff("Indirektes Licht", "gi", "Licht wird von Flächen zurückgeworfen (SDFGI). Sehr schön, aber teuer.")
	_onoff("Volumennebel", "fog", "Nebel und Lichtstrahlen in der Luft.")
	_opt("Sichtweite", ["Nah", "Mittel", "Weit", "Sehr weit"], func() -> int: return _gfx_idx("view", [0.6, 0.8, 1.0, 1.3]),
		func(i: int) -> void: _gfx_set("view", [0.6, 0.8, 1.0, 1.3], i), "Wie weit Gebäude, Bäume und Deko gezeigt werden.")


func _audio() -> void:
	_head("Lautstärke")
	for kv in [["master", "Gesamtlautstärke", "Regelt alles gemeinsam."], ["music", "Musik", "Menü- und Streckenmusik."],
			["sfx", "Effekte und Motoren", "Motoren, Gadgets, Kollisionen, Menütöne."], ["voice", "Sprecher", "Der Kommentator im Rennen und bei der Siegerehrung."]]:
		var key: String = kv[0]
		var r := MenuRow.slider(kv[1], 0, 100, 5, func() -> float: return roundf(float(Game.vol[key]) * 100.0), func(x: float) -> void:
			Game.vol[key] = x / 100.0
			Game.apply_audio()
			dirty = true, ROW_W)
		_row_hint(r, kv[1], kv[2] + " Links/rechts ändert den Wert in 5er-Schritten.")
		list.add_child(r)
		track_focus(r)


# ---------------------------------------------------------------- Konto
var _login_name := ""
func _account() -> void:
	_head("Konto bei kurvenfieber.eu")
	if Account.logged_in():
		var st: String = {"bestaetigt": "Closed Alpha: bestätigt", "offen": "Closed Alpha: wird geprüft", "abgelehnt": "Closed Alpha: nicht freigegeben"}.get(Account.alpha_status, "")
		var info := MenuEntry.make(0, "ANGEMELDET ALS %s" % Account.user_name.to_upper(), (st + " · " if st != "" else "") + "Profil wird abgeglichen", "", ROW_W, 70)
		info.pressed.connect(func() -> void:
			MenuUI.sfx(self, "ok")
			Account.sync()
			m.toast("Profil wird mit kurvenfieber.eu abgeglichen", MenuUI.GREEN))
		_row_hint(info, "Konto verbunden", "Name, Profilbild, Banner und Titel gelten im Spiel und auf kurvenfieber.eu gleich. Änderst du sie hier, siehst du sie auf der Homepage, und umgekehrt. ✕ gleicht sofort ab.")
		list.add_child(info)
		track_focus(info)
		var lo := MenuEntry.make(0, "ABMELDEN", "Profil bleibt im Spiel gespeichert", "", ROW_W, 70)
		lo.pressed.connect(func() -> void:
			m.ask("Abmelden?", "Dein Profil bleibt im Spiel. Änderungen werden erst nach erneutem Anmelden wieder abgeglichen.", "ABMELDEN", func() -> void:
				Account.logout()
				_fill()))
		_row_hint(lo, "Abmelden", "Trennt das Spiel von deinem Konto auf kurvenfieber.eu.")
		list.add_child(lo)
		track_focus(lo)
	else:
		var li := MenuEntry.make(0, "ANMELDEN", "Mit deinem Konto von kurvenfieber.eu", "", ROW_W, 70)
		li.pressed.connect(_login)
		_row_hint(li, "Anmelden", "Melde dich mit Fahrername oder E-Mail und Passwort deines Kontos von kurvenfieber.eu an. Danach gelten Name, Profilbild, Banner und Titel im Spiel und auf der Homepage gleich.")
		list.add_child(li)
		track_focus(li)
	_head("Spielstand")
	var rs := MenuEntry.make(0, "PROFIL ZURÜCKSETZEN", "Neu starten wie ein neuer Spieler", "gear", ROW_W, 70)
	rs.pressed.connect(_reset_profile)
	_row_hint(rs, "Profil zurücksetzen", "Löscht Credits, Fahrzeuge, Skins, Upgrades, Titel, Story-Fortschritt und Bestzeiten. Grafik, Ton und Steuerung bleiben.")
	list.add_child(rs)
	track_focus(rs)


func _login() -> void:
	MenuUI.sfx(self, "ok")
	m.keyboard(_login_name, "FAHRERNAME ODER E-MAIL", func(n: String) -> void:
		if n == "":
			return
		_login_name = n
		m.keyboard("", "PASSWORT", func(pw: String) -> void:
			if pw == "":
				return
			m.toast("Anmelden …")
			await Account.login(n, pw)
			if Account.logged_in():
				m.stage.show_vehicle(Game.vehicle, {}, true)
			if is_visible_in_tree() and tabs.idx == 3:
				_fill(), 64, true), 60)


func account_changed() -> void:
	if tabs != null and tabs.idx == 3 and not Account.busy:
		_fill()


func _reset_profile() -> void:
	m.ask("Profil zurücksetzen?", "Credits, Fahrzeuge, Skins, Upgrades, Titel, Story-Fortschritt und Bestzeiten werden gelöscht. Das lässt sich nicht rückgängig machen.", "ZURÜCKSETZEN", func() -> void:
		Game.reset_profile()
		m.refresh_top()
		m.stage.show_vehicle(Game.vehicle, {}, true)
		m.toast("Profil zurückgesetzt. Willkommen, neuer Fahrer!")
		_fill())


# ---------------------------------------------------------------- Steuerung
func _controls(focus_key: String) -> void:
	var dev_r := _opt("Gerät", ["Controller", "Tastatur"], func() -> int: return 0 if ctl_dev == "pad" else 1, func(i: int) -> void:
		ctl_dev = "pad" if i == 0 else "key"
		_fill.call_deferred("dev"), "Belegung für Controller und Tastatur getrennt. Jede Aktion hat eine Haupt- und eine Alternativtaste.")
	var head := MenuUI.hbox(0)
	head.add_child(MenuUI.spacer(0, 26))
	for h in [["AKTION", 400], ["HAUPT", 270], ["ALTERNATIV", 270]]:
		var hl := MenuUI.lbl(h[0], 17, MenuUI.FAINT, "b")
		hl.custom_minimum_size = Vector2(h[1], 0)
		head.add_child(hl)
	list.add_child(MenuUI.spacer(4))
	list.add_child(head)
	var focus_b: Control = dev_r if focus_key == "dev" else null
	for a in Controls.ACTIONS:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", MenuUI.box(Color(1, 1, 1, 0.035), 12, 0, Color.TRANSPARENT, 0))
		row.custom_minimum_size = Vector2(ROW_W, 60)
		var h := MenuUI.hbox(14)
		row.add_child(h)
		h.add_child(MenuUI.spacer(0, 12))
		var l := MenuUI.lbl(a[1], 22, MenuUI.TEXT, "s")
		l.custom_minimum_size = Vector2(388, 0)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(l)
		for slot in 2:
			var b := _bind_btn(a[0], slot)
			h.add_child(b)
			_row_hint(b, a[1], "✕ drücken, dann die neue Taste. Wird eine Taste neu vergeben, verliert die alte Aktion sie. Dreieck/F stellt den Standard wieder her.")
			track_focus(b)
			if focus_key == "%s:%d" % [a[0], slot]:
				focus_b = b
		list.add_child(row)
	var rs := MenuEntry.make(0, "STANDARD WIEDERHERSTELLEN", "Belegung dieses Geräts zurücksetzen", "gear", ROW_W, 64)
	rs.pressed.connect(_reset_binds)
	_row_hint(rs, "Standard", "Setzt die Belegung des gewählten Geräts auf Werkseinstellung zurück.")
	list.add_child(MenuUI.spacer(6))
	list.add_child(rs)
	# Fokus: Zeilen in der Liste sind PanelContainer, darum ersten Knopf direkt setzen
	if focus_b == null and focus_key == "":
		focus_b = dev_r
	last_focus = focus_b
	if focus_b != null and is_visible_in_tree():
		focus_b.grab_focus.call_deferred()


func _bind_btn(action: String, slot: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(256, 46)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_ALL
	b.clip_text = true
	b.add_theme_font_override("font", MenuUI.font("b"))
	b.add_theme_font_size_override("font_size", 20)
	var bnd: Dictionary = Game.binds[ctl_dev][action][slot]
	b.text = Controls.label(bnd)
	var empty := bnd.is_empty()
	b.add_theme_color_override("font_color", MenuUI.FAINT if empty else MenuUI.TEXT)
	b.add_theme_color_override("font_focus_color", MenuUI.INK)
	b.add_theme_color_override("font_hover_color", MenuUI.INK)
	b.add_theme_stylebox_override("normal", MenuUI.box(Color(1, 1, 1, 0.07), 10, 1, MenuUI.LINE, 8.0))
	var foc := MenuUI.box(MenuUI.ORANGE_HI, 10, 0, Color.TRANSPARENT, 8.0)
	b.add_theme_stylebox_override("focus", foc)
	b.add_theme_stylebox_override("hover", foc)
	b.add_theme_stylebox_override("pressed", foc)
	b.focus_entered.connect(func() -> void: MenuUI.sfx(b, "move"))
	b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(func() -> void:
		MenuUI.sfx(b, "ok")
		listen = {"action": action, "slot": slot, "t": 0.0, "b": b}
		b.text = "Taste drücken …")
	return b


func _process(dt: float) -> void:
	if listen.is_empty():
		return
	listen["t"] = float(listen["t"]) + dt
	var left := 5.0 - float(listen["t"])
	(listen["b"] as Button).text = "Taste drücken … %d" % ceili(left)
	if left <= 0.0:
		var key := "%s:%d" % [listen["action"], listen["slot"]]
		listen = {}
		_fill(key)


func _input(e: InputEvent) -> void:
	if listen.is_empty() or not is_visible_in_tree():
		return
	get_viewport().set_input_as_handled()
	if float(listen["t"]) < 0.3:
		return
	var bnd := Controls.from_event(e, ctl_dev)
	if bnd.is_empty():
		return
	var key := "%s:%d" % [listen["action"], listen["slot"]]
	Controls.assign(Game.binds, ctl_dev, listen["action"], listen["slot"], bnd)
	Controls.apply(Game.binds)
	Game.save_settings()
	listen = {}
	MenuUI.sfx(self, "buy")
	_fill(key)


func _reset_binds() -> void:
	m.ask("Standard wiederherstellen?", "Die Belegung für %s wird auf die Werkseinstellung zurückgesetzt." % ("den Controller" if ctl_dev == "pad" else "die Tastatur"), "ZURÜCKSETZEN", func() -> void:
		Game.binds[ctl_dev] = Controls.defaults()[ctl_dev]
		Controls.apply(Game.binds)
		Game.save_settings()
		m.toast("Standardbelegung wiederhergestellt")
		_fill())
