class_name PlayerSelect
extends MenuPage
## Spielerauswahl für Einzelrennen, Cup und Zeitrennen (1 bis 4 Spieler am selben Bildschirm).
##   Controller: Touchpad (ohne Touchpad: Options/Start) = beitreten, lang halten = verlassen
##   Tastatur + Maus: STRG = beitreten, lang halten = verlassen
## Jeder wählt sein Fahrzeug (links/rechts), Name per Bildschirmtastatur (Viereck/R) oder
## zufällig (Dreieck/F) und drückt Bereit (Kreuz/Enter). Sind alle bereit, folgt die
## Renneinstellung, die nur Spieler 1 bedient.
## Aufteilung wie später im Rennen: 1 Spieler = ganzer Bildschirm, 2 = geteilt, 3-4 = vier Fenster.

const COLS := [Color("ff6a1f"), Color("3fb4ff"), Color("37d67a"), Color("b46bff")]
const HOLD := 1.5
const AREA := Rect2(64, 240, 1792, 730)

var mode := "single"
var slots: Array = []        # [{dev, name, veh, ready, hold, armed, ui:{}, osk}]
var panels: Control
var hint_bar: HBoxContainer
var axis_state := {}         # dev -> letzte Stickrichtung
var go_t := -1.0
var rng := RandomNumberGenerator.new()


func build() -> void:
	crumb = "LOKALES SPIEL · SPIELERAUSWAHL"
	shot = "select"
	blur = true
	show_car = false
	rng.randomize()
	panels = Control.new()
	panels.set_anchors_preset(Control.PRESET_FULL_RECT)
	panels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panels)


func enter(a) -> void:
	mode = str(a) if a != null else "single"
	title = {"single": "EINZELRENNEN", "cup": "CUP", "time": "ZEITRENNEN"}.get(mode, "RENNEN")
	go_t = -1.0
	# Rückkehr aus der Renneinstellung: Spieler bleiben, aber nicht mehr bereit
	if not slots.is_empty():
		for s in slots:
			s["ready"] = false
	else:
		_join(m.last_device)   # wer die Seite geöffnet hat, ist Spieler 1
	_layout()


func leave() -> void:
	for s in slots:
		_close_osk(s)


func first_focus() -> Control:
	return null


func focus_default() -> void:
	get_viewport().gui_release_focus()   # hier steuert jedes Gerät sein eigenes Feld


func prompts() -> Array:
	return [["touch", "Beitreten  ·  lang halten: Verlassen"], ["ok", "Bereit"], ["extra", "Name würfeln"], ["alt", "Name eingeben"], ["back", "Zurück"]]


# =====================================================================
#  Spieler beitreten / verlassen
# =====================================================================
func _slot_of(dev: String) -> Dictionary:
	for s in slots:
		if s["dev"] == dev:
			return s
	return {}


func _join(dev: String) -> void:
	if slots.size() >= 4 or not _slot_of(dev).is_empty():
		return
	var i := slots.size()
	var nm := Game.player_name() if i == 0 else _random_name()
	var veh: int = Game.vehicle if i == 0 else Game.veh_owned[rng.randi() % Game.veh_owned.size()]
	slots.append({"dev": dev, "name": nm, "veh": veh, "ready": false, "hold": 0.0, "armed": false, "ui": {}, "osk": null})
	MenuUI.sfx(self, "ok")
	if is_inside_tree() and built:
		_layout()


func _leave(s: Dictionary) -> void:
	_close_osk(s)
	slots.erase(s)
	MenuUI.sfx(self, "back")
	if slots.is_empty():
		m.back()
		return
	_layout()


func _random_name() -> String:
	var used := []
	for s in slots:
		used.append(s["name"])
	for k in 20:
		var n: String = ProfilePages.NAMES[rng.randi() % ProfilePages.NAMES.size()]
		if not used.has(n):
			return n
	return "Gast %d" % (slots.size() + 1)


# =====================================================================
#  Eingabe pro Gerät
# =====================================================================
func on_input(e: InputEvent) -> bool:
	var dev := ""
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		dev = "pad:%d" % e.device
	elif e is InputEventKey:
		dev = "kbm"
	else:
		return e is InputEventMouseButton   # Maus: nichts tun, aber nicht an die Seite weiterreichen
	var s := _slot_of(dev)
	# Beitreten
	if s.is_empty():
		if e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_TOUCHPAD, JOY_BUTTON_START]:
			_join(dev)
		elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_CTRL:
			_join(dev)
		return true
	# Bildschirmtastatur dieses Spielers
	if s["osk"] != null:
		(s["osk"] as Osk).feed(e)
		return true
	if e is InputEventJoypadMotion:
		if e.axis == JOY_AXIS_LEFT_X:
			var d := 0
			if e.axis_value > 0.6:
				d = 1
			elif e.axis_value < -0.6:
				d = -1
			if d != axis_state.get(dev, 0):
				axis_state[dev] = d
				if d != 0:
					_veh(s, d)
		return true
	if not e.is_pressed() or e.is_echo():
		return true
	var btn := -1
	if e is InputEventJoypadButton:
		btn = e.button_index
	else:
		match e.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				btn = JOY_BUTTON_A
			KEY_ESCAPE, KEY_BACKSPACE:
				btn = JOY_BUTTON_B
			KEY_F:
				btn = JOY_BUTTON_Y
			KEY_R:
				btn = JOY_BUTTON_X
			KEY_LEFT, KEY_A:
				btn = JOY_BUTTON_DPAD_LEFT
			KEY_RIGHT, KEY_D:
				btn = JOY_BUTTON_DPAD_RIGHT
	match btn:
		JOY_BUTTON_A:
			s["ready"] = not s["ready"]
			MenuUI.sfx(self, "ok" if s["ready"] else "back")
			_refresh(s)
			_check_all()
		JOY_BUTTON_B:
			if s["ready"]:
				s["ready"] = false
				_refresh(s)
			elif slots.find(s) == 0:
				slots.clear()
				m.back()
		JOY_BUTTON_Y:
			if not s["ready"]:
				s["name"] = _random_name()
				MenuUI.sfx(self, "move")
				_refresh(s)
		JOY_BUTTON_X:
			if not s["ready"]:
				_open_osk(s)
		JOY_BUTTON_DPAD_LEFT:
			_veh(s, -1)
		JOY_BUTTON_DPAD_RIGHT:
			_veh(s, 1)
	return true


func _veh(s: Dictionary, d: int) -> void:
	if s["ready"]:
		return
	# Gäste dürfen jedes Fahrzeug fahren, das Spieler 1 besitzt
	var owned: Array = Game.veh_owned.duplicate()
	owned.sort()
	var i := owned.find(s["veh"])
	s["veh"] = owned[posmod(i + d, owned.size())]
	MenuUI.sfx(self, "move")
	_refresh(s)


func _process(dt: float) -> void:
	if not visible or m.cur != self:
		return
	# lang halten = verlassen
	for s in slots.duplicate():
		var dev: String = s["dev"]
		var held := false
		if dev == "kbm":
			held = Input.is_key_pressed(KEY_CTRL)
		else:
			var id := dev.substr(4).to_int()
			held = Input.is_joy_button_pressed(id, JOY_BUTTON_TOUCHPAD) or Input.is_joy_button_pressed(id, JOY_BUTTON_START)
		if not held:
			s["armed"] = true
			s["hold"] = 0.0
		elif s["armed"]:
			s["hold"] += dt
			if s["hold"] >= HOLD:
				_leave(s)
				return
		var ring: Control = s["ui"].get("ring")
		if ring != null:
			ring.set_meta("v", s["hold"] / HOLD)
			ring.queue_redraw()
	if go_t >= 0.0:
		go_t -= dt
		if go_t < 0.0:
			_continue()


func _check_all() -> void:
	for s in slots:
		if not s["ready"]:
			go_t = -1.0
			return
	go_t = 0.7


func _continue() -> void:
	Game.players = []
	for i in slots.size():
		var s: Dictionary = slots[i]
		Game.players.append({"dev": s["dev"], "name": s["name"], "vehicle": s["veh"], "color": i})
	Game.set_vehicle(slots[0]["veh"])
	if slots[0]["name"] != Game.player_name():
		Game.profile["name"] = slots[0]["name"]
	Game.save_settings()
	m.open("setup", mode)


# =====================================================================
#  Darstellung
# =====================================================================
func _rects(n: int) -> Array:
	var r := AREA
	var g := 18.0
	if n <= 1:
		return [r]
	if n == 2:
		var w := (r.size.x - g) * 0.5
		return [Rect2(r.position, Vector2(w, r.size.y)), Rect2(r.position + Vector2(w + g, 0), Vector2(w, r.size.y))]
	var w4 := (r.size.x - g) * 0.5
	var h4 := (r.size.y - g) * 0.5
	return [Rect2(r.position, Vector2(w4, h4)), Rect2(r.position + Vector2(w4 + g, 0), Vector2(w4, h4)),
		Rect2(r.position + Vector2(0, h4 + g), Vector2(w4, h4)), Rect2(r.position + Vector2(w4 + g, h4 + g), Vector2(w4, h4))]


func _layout() -> void:
	for c in panels.get_children():
		c.queue_free()
	var n := slots.size()
	var rects := _rects(n)
	for i in rects.size():
		if i < n:
			_build_panel(slots[i], i, rects[i])
		else:
			_build_empty(i, rects[i])
	# Hinweis unten, solange noch Plätze frei sind und keine leeren Felder zu sehen sind
	if n < 4 and n <= 2:
		var h := MenuUI.hbox(14)
		h.position = Vector2(AREA.position.x, AREA.end.y + 14)
		h.add_child(MenuGlyph.make("gamepad", 30, MenuUI.MUTED))
		h.add_child(MenuUI.lbl("Weitere Spieler: Touchpad am Controller", 21, MenuUI.MUTED, "s"))
		h.add_child(MenuUI.spacer(0, 20))
		h.add_child(MenuGlyph.make("keyboard", 30, MenuUI.MUTED))
		h.add_child(MenuUI.lbl("oder STRG auf der Tastatur", 21, MenuUI.MUTED, "s"))
		panels.add_child(h)


func _build_empty(i: int, r: Rect2) -> void:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	var st := MenuUI.box(Color(0.03, 0.05, 0.08, 0.5), 18, 2, Color(1, 1, 1, 0.1), 0)
	p.add_theme_stylebox_override("panel", st)
	panels.add_child(p)
	var v := MenuUI.vbox(12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_child(v)
	var pl := MenuGlyph.make("plus", 64, Color(COLS[i], 0.8))
	pl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pl)
	var t := MenuUI.lbl("SPIELER %d" % (i + 1), 30, MenuUI.TEXT, "t")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var h := MenuUI.hbox(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(MenuGlyph.make("gamepad", 28, MenuUI.MUTED))
	h.add_child(MenuUI.lbl("Touchpad  ·", 20, MenuUI.MUTED, "s"))
	h.add_child(MenuGlyph.make("keyboard", 28, MenuUI.MUTED))
	h.add_child(MenuUI.lbl("STRG", 20, MenuUI.MUTED, "s"))
	v.add_child(h)
	# sanftes Pulsieren
	var tw := p.create_tween().set_loops()
	tw.tween_property(p, "modulate:a", 0.6, 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_property(p, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)


func _build_panel(s: Dictionary, i: int, r: Rect2) -> void:
	var col: Color = COLS[i]
	var small := r.size.y < 500
	var k := 0.78 if small else 1.0
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	p.add_theme_stylebox_override("panel", MenuUI.box(Color(0.03, 0.045, 0.07, 0.86), 18, 0, Color.TRANSPARENT, 0))
	panels.add_child(p)
	# Lichtkegel in Spielerfarbe hinter dem Auto
	var glow := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.55)
	gt.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, Color(col, 0.38))
	gr.set_color(1, Color(col, 0.0))
	gt.gradient = gr
	glow.texture = gt
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(glow)
	var top := ColorRect.new()
	top.color = col
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 6
	p.add_child(top)
	# Kopf: Spielernummer, Gerät
	var head := MenuUI.hbox(12)
	head.position = Vector2(26, 22)
	p.add_child(head)
	head.add_child(MenuUI.badge("SPIELER %d" % (i + 1), col))
	head.add_child(MenuGlyph.make("keyboard" if s["dev"] == "kbm" else "gamepad", 30 * k, MenuUI.MUTED))
	if i == 0:
		head.add_child(MenuUI.lbl("steuert die Renneinstellung", 17, MenuUI.FAINT, "s"))
	# Name
	var nm := MenuUI.lbl("", int(56 * k), MenuUI.TEXT, "t")
	nm.position = Vector2(26, 58 * k + 8)
	p.add_child(nm)
	# Auto-Bild
	var img := MenuUI.tex_rect(null, false)
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ih := r.size.y * (0.5 if not small else 0.48)
	img.size = Vector2(minf(r.size.x - 120, ih * 1.5), ih)
	img.position = Vector2(r.size.x * 0.5 - img.size.x * 0.5, r.size.y * 0.5 - ih * 0.42)
	p.add_child(img)
	# Pfeile + Fahrzeugname
	var vrow := MenuUI.hbox(18)
	vrow.alignment = BoxContainer.ALIGNMENT_CENTER
	vrow.position = Vector2(0, r.size.y - (150 if not small else 118) * k)
	vrow.size = Vector2(r.size.x, 50)
	p.add_child(vrow)
	var la := MenuUI.lbl("‹", int(54 * k), col, "t")
	var vn := MenuUI.lbl("", int(36 * k), MenuUI.TEXT, "t")
	var ra := MenuUI.lbl("›", int(54 * k), col, "t")
	vrow.add_child(la)
	vrow.add_child(vn)
	vrow.add_child(ra)
	var vs := MenuUI.lbl("", 19, MenuUI.MUTED, "s")
	vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs.position = Vector2(0, vrow.position.y + 52 * k)
	vs.size = Vector2(r.size.x, 24)
	p.add_child(vs)
	# Tastenhinweise im Feld
	var pr := MenuUI.hbox(18)
	p.add_child(pr)
	pr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pr.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pr.offset_right = -84
	pr.offset_top = 28
	for x in [["ok", "Bereit"], ["extra", "Würfeln"], ["alt", "Name"]]:
		var ph := MenuUI.hbox(6)
		ph.add_child(MenuGlyph.make(x[0], 24))
		ph.add_child(MenuUI.lbl(x[1], 17, MenuUI.MUTED, "s"))
		pr.add_child(ph)
	# Halte-Ring (Verlassen)
	var ring := Control.new()
	ring.size = Vector2(44, 44)
	ring.position = Vector2(r.size.x - 66, 18)
	ring.set_meta("v", 0.0)
	ring.draw.connect(func() -> void:
		var v: float = ring.get_meta("v")
		if v > 0.01:
			ring.draw_arc(Vector2(22, 22), 18, -PI / 2, -PI / 2 + TAU * v, 40, MenuUI.RED, 5.0, true)
			ring.draw_string(MenuUI.font("b"), Vector2(-150, 28), "VERLASSEN", HORIZONTAL_ALIGNMENT_RIGHT, 140, 16, MenuUI.RED))
	p.add_child(ring)
	# Bereit-Stempel
	var rd := PanelContainer.new()
	var rst := MenuUI.box(Color(MenuUI.GREEN, 0.92), 10, 0, Color.TRANSPARENT, 10)
	rst.content_margin_left = 34
	rst.content_margin_right = 34
	rd.add_theme_stylebox_override("panel", rst)
	var rl := MenuUI.lbl("BEREIT", int(60 * k), MenuUI.INK, "t")
	rd.add_child(rl)
	p.add_child(rd)
	rd.reset_size()
	rd.position = Vector2(r.size.x * 0.5 - rd.size.x * 0.5, r.size.y * 0.42 - rd.size.y * 0.5)
	rd.pivot_offset = rd.size * 0.5
	rd.rotation_degrees = -6
	s["ui"] = {"panel": p, "name": nm, "img": img, "veh": vn, "vsub": vs, "ready": rd, "ring": ring, "arrows": [la, ra]}
	# Einblenden
	p.modulate.a = 0.0
	p.scale = Vector2(0.96, 0.96)
	p.pivot_offset = r.size * 0.5
	var tw := p.create_tween().set_parallel(true)
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_property(p, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_refresh(s)


func _refresh(s: Dictionary) -> void:
	var ui: Dictionary = s["ui"]
	if ui.is_empty():
		return
	(ui["name"] as Label).text = str(s["name"]).to_upper()
	var vd: Dictionary = Vehicles.LIST[int(s["veh"])]
	(ui["veh"] as Label).text = str(vd["name"]).to_upper()
	(ui["vsub"] as Label).text = vd.get("desc", "")
	var rd: Control = ui["ready"]
	var was: bool = rd.visible
	rd.visible = s["ready"]
	if s["ready"] and not was:
		rd.scale = Vector2(1.6, 1.6)
		rd.create_tween().tween_property(rd, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for a in ui["arrows"]:
		(a as Label).visible = not s["ready"]
	(ui["img"] as TextureRect).modulate = Color(1, 1, 1, 0.55 if s["ready"] else 1.0)
	var img: TextureRect = ui["img"]
	var veh: int = s["veh"]
	m.thumbs.request(veh, Game.skins_for(veh), func(t: Texture2D) -> void:
		if is_instance_valid(img) and int(s["veh"]) == veh:
			img.texture = t)


# ---------- Bildschirmtastatur im eigenen Feld ----------
func _open_osk(s: Dictionary) -> void:
	var p: Panel = s["ui"]["panel"]
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.05, 0.92)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_child(bg)
	var kw := clampf((p.size.x - 60) / 12.4, 30.0, 64.0)
	kw = minf(kw, (p.size.y - 40) / 8.6)
	var o := Osk.make(s["name"], "NAME SPIELER %d" % (slots.find(s) + 1), COLS[slots.find(s)], kw)
	o.position = p.size * 0.5 - o.size * 0.5
	bg.add_child(o)
	s["osk"] = o
	o.done.connect(func(t: String) -> void:
		if t != "":
			s["name"] = t
		_close_osk(s)
		_refresh(s))
	o.cancelled.connect(func() -> void: _close_osk(s))


func _close_osk(s: Dictionary) -> void:
	var o: Osk = s.get("osk")
	if o != null and is_instance_valid(o):
		o.get_parent().queue_free()
	s["osk"] = null


## Kleiner Spieler-Chip (Renneinstellung)
static func chip(i: int, p: Dictionary) -> PanelContainer:
	var c := PanelContainer.new()
	var st := MenuUI.box(Color(0.03, 0.05, 0.08, 0.85), 12, 0, Color.TRANSPARENT, 10)
	st.border_width_left = 5
	st.border_color = COLS[i % 4]
	c.add_theme_stylebox_override("panel", st)
	var v := MenuUI.vbox(-4)
	c.add_child(v)
	var h := MenuUI.hbox(8)
	h.add_child(MenuUI.lbl("P%d" % (i + 1), 18, COLS[i % 4], "b"))
	h.add_child(MenuGlyph.make("keyboard" if str(p.get("dev", "")) == "kbm" else "gamepad", 22, MenuUI.MUTED))
	v.add_child(h)
	v.add_child(MenuUI.lbl(str(p.get("name", "")), 22, MenuUI.TEXT, "b"))
	v.add_child(MenuUI.lbl(str(Vehicles.LIST[int(p.get("vehicle", 0))]["name"]), 17, MenuUI.MUTED, "s"))
	return c


## Nur Tests: n Spieler eintragen, teils bereit
func test_fill(n: int) -> void:
	slots.clear()
	var devs := ["pad:0", "kbm", "pad:1", "pad:2"]
	for i in n:
		_join(devs[i])
	Game.veh_owned = [0, 1, 2, 3, 4, 5, 6]
	for i in slots.size():
		slots[i]["veh"] = [0, 6, 2, 4][i]
		slots[i]["ready"] = i % 2 == 1
	_layout()
