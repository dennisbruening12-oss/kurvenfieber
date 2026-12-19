class_name Hud
extends CanvasLayer
## Anzeige im Rennen: Runde, Platz, Zeit, Sprit, Schaden, Gadget, Minikarte, Pause, Ergebnis.

var race  # race.gd
## Splitscreen: diese Anzeige gehört zu einem Fahrer (null = race.me) und hat keine Menüs (view_only)
var kart = null
var view_only := false
var items: Control   # Rennanzeigen (ohne Pause/Ergebnis), im Splitscreen auf der Hauptanzeige aus
var lap_l: Label
var pos_l: Label
var time_l: Label
var best_l: Label
var stop_l: Label
var item_l: Label
var item_icon: TextureRect
var icons := {}          # Gadget-Symbole (assets/ui/items/<item>.png vom Grafik-Thread)
var roll_last := -1
var item_p: PanelContainer
var fuel_bar: ProgressBar
var dmg_bar: ProgressBar
var fuel_v: Label
var dmg_v: Label
var speed_l: Label
var msg_l: Label
var wrong_l: Label
var count_l: Label
var hint_l: Label
var hint_p: PanelContainer
var mini: MiniMap
var pause_p: Control
var res_p: Control
var res_grid: GridContainer
var res_title: Label
var pause_first: Button
var res_first: Button
var gift_p: Control
var gift_list: VBoxContainer
var gift_ok: Button
var cup_title: Label
var cup_grid: GridContainer
var res_mode := "again"
var res_menu: Button
var quali_p: Control
var quali_sub: Label
var quali_grid: GridContainer
var quali_info: Label   # again, next, final, newcup

const DARK := Color(0.04, 0.08, 0.055, 0.78)


class MiniMap extends Control:
	var race
	var who = null
	func _draw() -> void:
		if race == null:
			return
		var tr = race.T
		var bb: Rect2 = tr.bounds().grow(6.0)
		var sc := minf(size.x / bb.size.x, size.y / bb.size.y)
		var off := -bb.position * sc + (size - bb.size * sc) / 2.0
		var pts := PackedVector2Array()
		for i in range(0, tr.N, 4):
			pts.append(tr.P[i] * sc + off)
		pts.append(pts[0])
		draw_polyline(pts, Color(0.62, 0.66, 0.7), 6.0, true)
		for b in tr.branches:
			# Abkürzungen hell gestrichelt, Alternativwege dünn
			var short: bool = b.kind == "abkuerzung"
			var col := Color(0.55, 0.95, 0.75, 0.75) if short else Color(0.62, 0.66, 0.7, 0.75)
			for i in range(0, b.N - 3, 3):
				if short and (i / 3) % 2 == 1:
					continue
				draw_line(b.P[i] * sc + off, b.P[mini(i + 3, b.N - 1)] * sc + off, col, 3.0, true)
		# Geschenke (Reihen, die gerade bereitliegen)
		var seen := {}
		for bx in race.boxes:
			if bx.cd > 0.0:
				continue
			var key := Vector2i(int(bx.pos.x / 12.0), int(bx.pos.y / 12.0))
			if seen.has(key):
				continue
			seen[key] = true
			var q: Vector2 = bx.pos * sc + off
			draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 8)), Color("7ff0e6"))
			draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 8)), Color(0, 0, 0, 0.6), false, 1.0)
		# Fallen, die noch nicht ausgelöst wurden
		if race.obst != null:
			for trp in race.obst.traps:
				if trp.state != "ready":
					continue
				var q2: Vector2 = trp.post * sc + off
				draw_colored_polygon(PackedVector2Array([q2 + Vector2(0, -7), q2 + Vector2(6.5, 5), q2 + Vector2(-6.5, 5)]), Color("ff8a1f"))
				draw_polyline(PackedVector2Array([q2 + Vector2(0, -7), q2 + Vector2(6.5, 5), q2 + Vector2(-6.5, 5), q2 + Vector2(0, -7)]), Color(0, 0, 0, 0.7), 1.0)
		# Sprungschanzen
		for jd in tr.jumps:
			var q3: Vector2 = tr.point_at(float(jd["s1"])) * sc + off
			draw_circle(q3, 3.5, Color("f5c518"))
		if tr.pit != null:
			var pp := PackedVector2Array()
			for i in range(0, tr.pit.N, 3):
				pp.append(tr.pit.P[i] * sc + off)
			draw_polyline(pp, Game.YEL, 3.0, true)
		var n0: Vector2 = tr.normal_at(0) * 9.0 * sc
		draw_line(tr.P[0] * sc + off - n0, tr.P[0] * sc + off + n0, Color.WHITE, 3.0)
		var me_k = who if who != null else race.me
		for k in race.karts:
			if k != me_k and race.phase != "quali":
				draw_circle(k.pos * sc + off, 6.0, k.col)
		draw_circle(me_k.pos * sc + off, 9.0, Color.WHITE)
		draw_circle(me_k.pos * sc + off, 6.5, me_k.col)
		# Jagdraketen: blinkendes Dreieck in Flugrichtung
		var blink := fmod(race.t, 0.3) < 0.18
		for sh in race.shots:
			if sh.kind != "jagd":
				continue
			var q4: Vector2 = sh.pos * sc + off
			var fwd: Vector2 = (race.center_at(sh.s + 4.0) - race.center_at(sh.s)).normalized()
			var side: Vector2 = Vector2(-fwd.y, fwd.x)
			var tri := PackedVector2Array([q4 + fwd * 9.0, q4 - fwd * 5.0 + side * 6.0, q4 - fwd * 5.0 - side * 6.0])
			draw_colored_polygon(tri, Color("ff2f6d") if blink else Color.WHITE)
			draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(0, 0, 0, 0.8), 1.5)


## Gadget-Anzeige mit Drehrad: nach dem Einsammeln laufen die Gadgets durch und werden langsamer,
## bis das echte stehen bleibt (race.ROLL_TIME)
func _item_display(me) -> void:
	var it: String = me.item
	if it == "":
		item_l.text = "kein Gadget"
		item_l.modulate = Color(1, 1, 1, 0.45)
		item_icon.texture = null
		item_icon.visible = false
		item_p.scale = Vector2.ONE
		return
	var keys: Array = race.ITEM_NAMES.keys()
	var show := it
	var rolling: bool = me.roll > 0.28
	if rolling:
		var e: float = 1.0 - (me.roll - 0.28) / (race.ROLL_TIME - 0.28)
		var p := 16.0 * (1.0 - pow(1.0 - clampf(e, 0.0, 1.0), 2.2))
		var idx := int(p)
		show = keys[(idx * 5 + me.i * 3 + keys.find(it)) % keys.size()]
		if idx == 15:
			show = it
		if idx != roll_last:
			roll_last = idx
			item_p.scale = Vector2(1.06, 1.06)
	else:
		if roll_last >= 0:
			roll_last = -1
			item_p.scale = Vector2(1.18, 1.18)   # einrasten
	item_p.pivot_offset = item_p.size * 0.5
	item_p.scale = item_p.scale.lerp(Vector2.ONE, 0.15)
	var tex := _icon(show)
	item_icon.texture = tex
	item_icon.visible = tex != null
	item_l.text = race.ITEM_NAMES.get(show, "–") + (" ×%d" % me.item_n if me.item_max > 1 and not rolling else "")
	var c: Color = race.ITEM_COLS.get(show, Color("7ff0e6"))
	item_l.add_theme_color_override("font_color", c)
	item_l.modulate = Color(1, 1, 1, 0.75 if rolling else 1.0)


func _icon(item: String) -> Texture2D:
	if not icons.has(item):
		var p := "res://assets/ui/items/%s.png" % item
		if not ResourceLoader.exists(p) and race.ITEM_PACKS.has(item):
			p = "res://assets/ui/items/%s.png" % race.ITEM_PACKS[item][0]
		icons[item] = load(p) if ResourceLoader.exists(p) else null
	return icons[item]


var water_o: ColorRect
var hud_root: Control
var prev_o: Control
var prev_title: Label
var prev_sub: Label
var prev_fade: ColorRect


## Einblendung beim Vorschauflug: Kinobalken, Streckenname, Kapitel, Hinweis zum Überspringen
func _build_preview() -> void:
	prev_o = Control.new()
	prev_o.set_anchors_preset(Control.PRESET_FULL_RECT)
	prev_o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prev_o.theme = Game.make_theme()
	add_child(prev_o)
	prev_fade = ColorRect.new()
	prev_fade.color = Color(0, 0, 0, 0)
	prev_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prev_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	prev_o.add_child(prev_fade)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0, 0, 0, 0.92)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size = Vector2(0, 110)
		if top:
			bar.offset_bottom = 110
		else:
			bar.offset_top = -110
		prev_o.add_child(bar)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	box.position = Vector2(80, -330)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prev_o.add_child(box)
	var cup_l := Game.label("", 26, Color(1, 1, 1, 0.85), 4)
	box.add_child(cup_l)
	prev_title = Game.label(race.T.title.to_upper(), 84, Game.YEL, 10)
	box.add_child(prev_title)
	var stripe := ColorRect.new()
	stripe.color = Game.RED
	stripe.custom_minimum_size = Vector2(0, 8)
	box.add_child(stripe)
	prev_sub = Game.label("", 26, Color.WHITE, 5)
	prev_sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	prev_sub.custom_minimum_size = Vector2(1100, 0)
	box.add_child(prev_sub)
	var L: Dictionary = race.T.layout
	var wname: String = {"tag": "Tag", "abend": "Abend", "nacht": "Nacht", "regen": "Regen"}.get(race.weather, "")
	prev_sub.text = "%s · %.1f km · %d Runden · %s\n%s" % [str(L.get("kind", "")).capitalize(), race.T.L / 1000.0, race.laps, wname, L.get("story", "")]
	if Game.is_cup():
		var c: Dictionary = Game.cups()[Game.cup_sel]
		cup_l.text = "%s · Rennen %d von %d" % [c["name"], Game.cup_idx + 1, Game.cup_tracks().size()]
		if Game.is_story():
			cup_l.text = c["sub"] + " · " + cup_l.text
	elif Game.is_story():
		cup_l.text = Story.title(Game.story_ch) + " · Ziel: mindestens Platz %d" % Story.PASS
	elif Game.is_time_trial():
		cup_l.text = "Zeitrennen"
	else:
		cup_l.text = "Einzelrennen"
	var skip := Game.label("Kreuz / Leertaste: Überspringen", 22, Color(1, 1, 1, 0.6), 0)
	skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.position += Vector2(-420, -72)
	prev_o.add_child(skip)
	# Titel fährt von links herein
	box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(0.3)
	tw.tween_property(box, "modulate:a", 1.0, 0.4)
	stripe.custom_minimum_size.x = 0
	tw.parallel().tween_property(stripe, "custom_minimum_size:x", 900.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	hud_root = root
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Game.make_theme()
	add_child(root)
	items = Control.new()
	items.set_anchors_preset(Control.PRESET_FULL_RECT)
	items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(items)

	# oben links: Runde, Platz, Zeit
	var tl := _panel(items)
	var v := VBoxContainer.new()
	tl.add_child(v)
	lap_l = Game.label("", 46, Game.YEL)
	pos_l = Game.label("", 30)
	time_l = Game.label("", 26)
	best_l = Game.label("", 26)
	stop_l = Game.label("", 24)
	for l in [lap_l, pos_l, time_l, best_l, stop_l]:
		v.add_child(l)
	tl.position = Vector2(28, 28)

	# oben rechts: Gadget
	item_p = _panel(items)
	item_p.custom_minimum_size = Vector2(280, 150)
	var iv := VBoxContainer.new()
	iv.alignment = BoxContainer.ALIGNMENT_CENTER
	item_p.add_child(iv)
	item_icon = TextureRect.new()
	item_icon.custom_minimum_size = Vector2(92, 92)
	item_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	iv.add_child(item_icon)
	item_l = Game.label("", 30, Color("7ff0e6"))
	item_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	iv.add_child(item_l)
	item_p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	item_p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 28)

	# unten links: Sprit und Schaden, Tempo
	var bl := _panel(items)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 14)
	bl.add_child(g)
	fuel_bar = _bar(Game.GRN)
	dmg_bar = _bar(Game.RED)
	fuel_v = Game.label("", 24)
	dmg_v = Game.label("", 24)
	g.add_child(Game.label("Sprit", 26))
	g.add_child(fuel_bar)
	g.add_child(fuel_v)
	g.add_child(Game.label("Schaden", 26))
	g.add_child(dmg_bar)
	g.add_child(dmg_v)
	bl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 28)

	var sp := _panel(items)
	speed_l = Game.label("0", 64)
	speed_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sv := VBoxContainer.new()
	sv.add_child(speed_l)
	var kmh := Game.label("km/h", 22)
	kmh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sv.add_child(kmh)
	sp.add_child(sv)
	sp.custom_minimum_size = Vector2(170, 0)
	sp.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 28)
	sp.position.x = 600

	# unten rechts: Minikarte
	var mp := _panel(items)
	mini = MiniMap.new()
	mini.race = race
	mini.who = kart
	mini.custom_minimum_size = Vector2(300, 190)
	mp.add_child(mini)
	mp.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 28)

	# Mitte: Meldungen, Countdown, Hinweis
	msg_l = Game.label("", 46, Color.WHITE, 10)
	msg_l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	msg_l.offset_top = 210
	msg_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	items.add_child(msg_l)
	# 09.12. (Dennis): Warnung beim Falschfahren
	wrong_l = Game.label("FALSCHE RICHTUNG!", 72, Color(1.0, 0.25, 0.2), 14)
	wrong_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	wrong_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wrong_l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	wrong_l.offset_top = -140
	wrong_l.visible = false
	items.add_child(wrong_l)
	count_l = Game.label("", 220, Game.YEL, 18)
	count_l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	count_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	items.add_child(count_l)
	hint_p = PanelContainer.new()
	hint_p.add_theme_stylebox_override("panel", Game.sb(Game.YEL, 12, 0, Color.TRANSPARENT, 12.0))
	hint_l = Game.label("", 30, Color("13241a"), 0)
	hint_p.add_child(hint_l)
	items.add_child(hint_p)
	hint_p.visible = false

	if view_only:
		set_process_unhandled_input(false)
		return
	# Pause
	pause_p = _overlay(root)
	var pv := _menu_box(pause_p, "Pause")
	pause_first = _btn(pv, "Weiter", resume)
	var rs := _btn(pv, "Neu starten", restart)
	rs.visible = not race.online
	_btn(pv, "Vollbild an/aus", Game.toggle_fullscreen)
	_btn(pv, "Online-Spiel verlassen" if race.online else "Zum Hauptmenü", leave_online if race.online else to_menu)

	# Qualifying-Ergebnis
	quali_p = _overlay(root)
	var qv := _menu_box(quali_p, "Qualifying")
	quali_sub = Game.label("", 28, Color.WHITE, 0)
	qv.add_child(quali_sub)
	quali_grid = GridContainer.new()
	quali_grid.columns = 3
	quali_grid.add_theme_constant_override("h_separation", 40)
	qv.add_child(quali_grid)
	quali_info = Game.label("", 26, Game.YEL, 0)
	qv.add_child(quali_info)

	# Ergebnis
	res_p = _overlay(root)
	var rv := _menu_box(res_p, "Ergebnis")
	res_title = rv.get_child(0)
	res_grid = GridContainer.new()
	res_grid.columns = 5
	res_grid.add_theme_constant_override("h_separation", 36)
	rv.add_child(res_grid)
	cup_title = Game.label("", 30, Game.YEL, 0)
	rv.add_child(cup_title)
	cup_grid = GridContainer.new()
	cup_grid.columns = 3
	cup_grid.add_theme_constant_override("h_separation", 36)
	rv.add_child(cup_grid)
	res_first = _btn(rv, "Nochmal", _res_primary)
	res_menu = _btn(rv, "Zum Hauptmenü", leave_online if race.online else to_menu)


func _panel(parent: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Game.sb(DARK, 14, 0, Color.TRANSPARENT, 16.0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


func _bar(c: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(300, 26)
	b.show_percentage = false
	b.max_value = 100.0
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("background", Game.sb(Color("2b3b30"), 6, 0, Color.TRANSPARENT, 0.0))
	b.add_theme_stylebox_override("fill", Game.sb(c, 6, 0, Color.TRANSPARENT, 0.0))
	return b


func _overlay(parent: Control) -> Control:
	var o := ColorRect.new()
	o.color = Color(0.03, 0.06, 0.04, 0.6)
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.visible = false
	parent.add_child(o)
	return o


func _menu_box(o: Control, title: String) -> VBoxContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.add_child(cc)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(620, 0)
	cc.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	pc.add_child(v)
	v.add_child(Game.label(title, 56, Game.YEL, 8))
	return v


func _btn(parent: Control, txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size.y = 64
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _unhandled_input(e: InputEvent) -> void:
	if race != null and race.note_box != null:
		return
	if quali_p.visible and not race.online and (e.is_action_pressed("ui_accept") or e.is_action_pressed("item")):
		race.quali_wait = 0.0   # offline: Quali-Ergebnis wegdrücken
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("pause"):
		if pause_p.visible:
			resume()
		elif race.state == "count" or race.state == "race":
			pause_p.visible = true
			get_tree().paused = not race.online   # online läuft das Rennen weiter
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			pause_first.grab_focus()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("ui_cancel") and pause_p.visible:
		resume()
		get_viewport().set_input_as_handled()


func resume() -> void:
	pause_p.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


## Online: Sitzung verlassen und ins Menü
func leave_online() -> void:
	Net.leave()
	Game.session = {}
	Game.menu_return = "online"
	to_menu()


## Online: zurück in die Lobby (Verbindung bleibt)
func to_lobby() -> void:
	Game.session = {}
	var rk := str(Net.settings.get("_room", ""))
	Game.menu_return = "casual" if rk == "casual" else ("tournament" if rk == "tour" else "netlobby")
	Net.update_me({"ready": false})
	to_menu()


func show_quali() -> void:
	_clear(quali_grid)
	for h in ["Startplatz", "Fahrer", "Rundenzeit"]:
		quali_grid.add_child(Game.label(h, 24, Color("9fc2a8"), 0))
	for i in race.quali_res.size():
		var e: Array = race.quali_res[i]
		var k = race.karts[int(e[0])]
		var col := Game.YEL if k == race.me else (Color("7fd8ff") if k.human and k.dev != "" else Color.WHITE)
		quali_grid.add_child(Game.label(str(i + 1), 28, col, 0))
		quali_grid.add_child(Game.label(k.nick, 28, col, 0))
		quali_grid.add_child(Game.label(race.fmt(float(e[1])) if float(e[1]) < 900.0 else "keine Zeit", 28, col, 0))
	var mine := 0
	for i in race.quali_res.size():
		if int(race.quali_res[i][0]) == race.me.i:
			mine = i + 1
	quali_sub.text = "%s · Du startest von Platz %d" % [race.T.title, mine]
	quali_p.visible = true


func hide_quali() -> void:
	quali_p.visible = false


func show_results() -> void:
	var me = race.me
	var ord: Array = race.rank_order()
	var cup := Game.is_cup()
	_clear(res_grid)
	res_grid.columns = 5 if cup else 4
	var heads := ["Platz", "Fahrer", "Zeit", "Beste Runde"]
	if cup:
		heads.append("Punkte")
	for h in heads:
		res_grid.add_child(Game.label(h, 24, Color("9fc2a8"), 0))
	for i in ord.size():
		var k = ord[i]
		var col := Game.YEL if k == me else (Color("7fd8ff") if k.human and k.dev != "" else Color.WHITE)
		res_grid.add_child(Game.label(str(i + 1), 28, col, 0))
		res_grid.add_child(Game.label(k.nick, 28, col, 0))
		var tm: String = "Runde %d" % clampi(k.lap, 1, race.laps)
		if k.elim:
			tm = "Ausgeschieden"
		elif k.done:
			tm = race.fmt(k.ftime) + (" (+%d s)" % int(k.penalty) if k.penalty > 0.0 else "")
		res_grid.add_child(Game.label(tm, 28, col, 0))
		res_grid.add_child(Game.label(race.fmt(k.best), 28, col, 0))
		if cup:
			res_grid.add_child(Game.label("+%d" % (Game.POINTS[i] if i < Game.POINTS.size() else 0), 28, col, 0))
	var place: int = ord.find(me) + 1
	var head: String = ("Platz %d von %d" % [place, ord.size()]) if ord.size() > 1 else "Zeit: " + race.fmt(me.ftime)
	if cup:
		res_title.text = "%s · Rennen %d/%d · %s · %s" % [Game.cups()[Game.cup_sel]["name"], Game.cup_idx + 1, Game.cup_tracks().size(), race.T.title, head]
		cup_title.text = "Gesamtwertung"
		_fill_standings(false)
		if Game.cup_idx < Game.cup_tracks().size() - 1:
			res_mode = "next"
			var nxt: int = Game.cup_tracks()[Game.cup_idx + 1]
			res_first.text = "Nächstes Rennen: %s (%s)" % [Track.LAYOUTS[nxt]["name"], Track.LAYOUTS[nxt]["kind"]]
		else:
			res_mode = "final"
			res_first.text = "Zur Siegerehrung"
	else:
		res_title.text = race.T.title + " · " + head
		if Game.is_time_trial():
			var bt: float = Game.best_times.get(race.track_id, -1.0)
			res_title.text = "Zeitrennen · %s · %s" % [race.T.title, race.fmt(me.ftime)]
			cup_title.text = "Neue Bestzeit!" if race.record else "Bestzeit: " + race.fmt(bt)
		if not Game.is_time_trial():
			cup_title.text = ""
		if Game.is_story():
			res_title.text = Story.title(Game.story_ch) + " · " + head
			var ok := place <= Story.PASS
			var bt := Story.bonus_text(Game.story_ch)
			var bon := Game.story_bonus.has(Game.story_ch)
			cup_title.text = ("Geschafft!" if ok else "Nicht weitergekommen: Platz %d oder besser nötig." % Story.PASS) + ("\nBonusziel: %s · %s" % [bt, "erfüllt" if bon else "offen"] if bt != "" else "")
		_clear(cup_grid)
		if ord.size() > 1 and not Game.is_time_trial():
			res_mode = "ceremony"
			res_first.text = "Zur Siegerehrung"
		else:
			res_mode = "again"
			res_first.text = "Nochmal"
	if race.online:
		res_title.text = "Online · %s · %s" % [race.T.title, head]
		cup_title.text = ""
		_clear(cup_grid)
		res_mode = "ceremony" if ord.size() > 1 else "lobby"
		res_first.text = "Zur Siegerehrung" if ord.size() > 1 else "Zurück zur Lobby"
		res_menu.text = "Online-Spiel verlassen"
	if Game.last_credits > 0:
		res_title.text += "  ·  +%d Credits" % Game.last_credits
	res_p.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	res_first.grab_focus()
	_show_gifts()


# ---------- Geschenk-Fenster: Belohnungen nach dem Rennen ----------
class GiftIcon extends Control:
	var t := 0.0
	var col := Color("e5482f")
	func _process(dt: float) -> void:
		t += dt
		queue_redraw()
	func _draw() -> void:
		var c := size / 2.0
		var pop := clampf(t / 0.5, 0.0, 1.0)
		var bob := sin(t * 3.0) * 4.0
		var w := 150.0
		var h := 110.0
		var body := Rect2(c.x - w / 2.0, c.y - h / 2.0 + 30.0, w, h)
		# Strahlen
		for i in 12:
			var a := t * 0.6 + i * TAU / 12.0
			var p1 := c + Vector2(cos(a), sin(a)) * 60.0
			var p2 := c + Vector2(cos(a + 0.12), sin(a + 0.12)) * 190.0
			var p3 := c + Vector2(cos(a - 0.12), sin(a - 0.12)) * 190.0
			draw_colored_polygon(PackedVector2Array([p1, p2, p3]), Color(1.0, 0.85, 0.2, 0.10 * pop))
		draw_rect(body, col)
		draw_rect(Rect2(c.x - 13.0, body.position.y, 26.0, h), Game.YEL)
		# Deckel springt auf
		var lid_y := body.position.y - 26.0 - 46.0 * pop + bob
		var lid := Rect2(c.x - w / 2.0 - 10.0, lid_y, w + 20.0, 28.0)
		draw_rect(lid, col.lightened(0.15))
		draw_rect(Rect2(c.x - 13.0, lid_y, 26.0, 28.0), Game.YEL)
		draw_circle(Vector2(c.x - 22.0, lid_y - 8.0), 16.0, Game.YEL)
		draw_circle(Vector2(c.x + 22.0, lid_y - 8.0), 16.0, Game.YEL)
		draw_circle(Vector2(c.x, lid_y - 4.0), 9.0, Game.YEL.darkened(0.2))
		# Funken
		for i in 10:
			var a2 := i * 2.39 + 0.5
			var r := 40.0 + fmod(t * 90.0 + i * 37.0, 120.0)
			var q := Vector2(c.x, body.position.y) + Vector2(cos(a2) * r * 0.8, -absf(sin(a2)) * r)
			draw_circle(q, 3.0, Color(1, 1, 1, pop * (1.0 - r / 160.0)))


func _build_gifts() -> void:
	gift_p = ColorRect.new()
	(gift_p as ColorRect).color = Color(0.02, 0.03, 0.05, 0.78)
	gift_p.set_anchors_preset(Control.PRESET_FULL_RECT)
	gift_p.visible = false
	res_p.get_parent().add_child(gift_p)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	gift_p.add_child(cc)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(700, 0)
	pc.add_theme_stylebox_override("panel", Game.sb(Color(0.07, 0.09, 0.12, 0.96), 18, 3, Game.YEL, 26.0))
	cc.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	pc.add_child(v)
	var ic := GiftIcon.new()
	ic.custom_minimum_size = Vector2(640, 260)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ic)
	var tl := Game.label("BELOHNUNG", 54, Game.YEL, 6)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	gift_list = VBoxContainer.new()
	gift_list.add_theme_constant_override("separation", 10)
	v.add_child(gift_list)
	gift_ok = _btn(v, "Weiter", _close_gifts)


func _show_gifts() -> void:
	if Game.rewards.is_empty():
		return
	if gift_p == null:
		_build_gifts()
	_clear(gift_list)
	var first_eq: Button = null
	for rw in Game.rewards:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = {"credits": Game.YEL, "box": Color("a35bff"), "titel": Color("1fd1c1"), "veh": Color("e5482f"), "skin": Color("2fbf71")}.get(rw["kind"], Color.WHITE)
		row.add_child(dot)
		var l := Game.label(str(rw["text"]), 30, Color.WHITE, 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if rw["kind"] in ["titel", "veh"]:
			var b := Button.new()
			b.text = "Ausrüsten"
			b.custom_minimum_size = Vector2(190, 54)
			b.pressed.connect(_equip_reward.bind(rw, b))
			row.add_child(b)
			if first_eq == null:
				first_eq = b
		gift_list.add_child(row)
	Game.rewards.clear()
	res_p.visible = false   # sonst springt der Fokus auf die Knöpfe dahinter
	gift_p.visible = true
	gift_p.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(gift_p, "modulate:a", 1.0, 0.25)
	gift_ok.grab_focus.call_deferred()
	Game.rumble(0.3, 0.4, 0.25)


func _equip_reward(rw: Dictionary, b: Button) -> void:
	match str(rw["kind"]):
		"titel":
			Game.profile["title"] = rw["id"]
		"veh":
			Game.set_vehicle(int(rw["id"]))
	Game.save_settings()
	b.text = "Ausgerüstet"
	b.disabled = true
	gift_ok.grab_focus()


func _close_gifts() -> void:
	gift_p.visible = false
	res_p.visible = true
	res_first.grab_focus()


func _clear(c: Node) -> void:
	for ch in c.get_children():
		c.remove_child(ch)
		ch.queue_free()


func _fill_standings(big: bool) -> void:
	_clear(cup_grid)
	var st: Array = Game.standings()
	for h in ["Platz", "Fahrer", "Punkte"]:
		cup_grid.add_child(Game.label(h, 24, Color("9fc2a8"), 0))
	for p in st.size():
		var ki: int = st[p]
		var col := Game.YEL if ki == 0 else Color.WHITE
		var sz := 34 if big and p == 0 else (28 if big else 24)
		cup_grid.add_child(Game.label(str(p + 1), sz, col, 0))
		cup_grid.add_child(Game.label(race.karts[ki].nick if ki < race.karts.size() else race.NAMES[ki % 8], sz, col, 0))
		cup_grid.add_child(Game.label(str(Game.cup_points[ki]), sz, col, 0))


## Siegerehrung: Ergebnis ausblenden, Show abspielen, danach weiter mit after
func _run_ceremony(order: Array, ttl: String, after: Callable) -> void:
	res_p.visible = false
	hud_root.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var c: Ceremony = race.start_ceremony(order, ttl)
	c.finished.connect(func() -> void:
		hud_root.visible = true
		for ch in hud_root.get_children():
			if ch != res_p:
				ch.visible = false
		res_p.visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		after.call()
		res_first.grab_focus(), CONNECT_ONE_SHOT)


func _res_primary() -> void:
	match res_mode:
		"ceremony":
			var ord := []
			for k in race.rank_order():
				ord.append(k.i)
			_run_ceremony(ord, race.T.title, func() -> void:
				if race.online:
					res_mode = "lobby"
					res_first.text = "Zurück zur Lobby"
				elif Game.is_story():
					res_mode = "story"
					res_first.text = "Weiter zur Story"
				else:
					res_mode = "again"
					res_first.text = "Nochmal")
		"next":
			Game.cup_idx += 1
			restart()
		"final":
			_run_ceremony(Game.standings(), Game.cups()[Game.cup_sel]["name"], func() -> void:
				res_mode = "final2"
				_res_primary())
		"final2":
			_clear(res_grid)
			var st: Array = Game.standings()
			var winner: int = st[0]
			var place: int = st.find(0) + 1
			Game.rewards.clear()
			var unlocked := Game.finish_cup(place)
			var cname: String = Game.cups()[Game.cup_sel]["name"]
			res_title.text = ("Du gewinnst den %s!" % cname) if winner == 0 else "%s: Sieg für %s" % [cname, race.karts[winner].nick if winner < race.karts.size() else "?"]
			cup_title.text = "Endstand nach %d Rennen" % Game.cup_tracks().size()
			if Game.is_story():
				var story_t: String = Game.STORY_OUT[Game.cup_sel] if place <= 3 else Game.STORY_FAIL
				if unlocked:
					story_t += "\nNeu freigeschaltet: " + Game.cups()[Game.cup_sel + 1]["name"]
				cup_title.text = story_t
			_fill_standings(true)
			if Game.is_story() and place <= 3 and Game.cup_sel + 1 < Game.cups().size():
				res_mode = "nextcup"
				res_first.text = "Weiter: " + Game.cups()[Game.cup_sel + 1]["name"]
			elif Game.is_story() and place <= 3:
				res_mode = "menu"
				res_first.text = "Zum Menü"
			else:
				res_mode = "newcup"
				res_first.text = "Cup nochmal"
			res_first.grab_focus()
			_show_gifts()
		"nextcup":
			Game.cup_sel += 1
			Game.start_cup()
			Game.save_settings()
			restart()
		"newcup":
			Game.start_cup()
			restart()
		"menu":
			to_menu()
		"lobby":
			to_lobby()
		"story":
			get_tree().paused = false
			Game.story_phase = "out"
			get_tree().change_scene_to_file("res://scenes/story.tscn")
		_:
			restart()


func _process(_d: float) -> void:
	if race == null or race.me == null:
		return
	if view_only:
		_update_items(kart)
		return
	if water_o == null:
		water_o = ColorRect.new()
		water_o.color = Color(0.05, 0.3, 0.5, 0.35)
		water_o.mouse_filter = Control.MOUSE_FILTER_IGNORE
		water_o.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(water_o)
		move_child(water_o, 0)
	water_o.visible = race.cam_underwater()
	if race.state == "preview":
		if prev_o == null:
			_build_preview()
		hud_root.visible = false
		prev_fade.color.a = race.preview.fade()
		return
	if prev_o != null:
		prev_o.queue_free()
		prev_o = null
		hud_root.visible = true
	if race.views.size() > 1:
		water_o.visible = false
	_update_items(race.me)


## Rennanzeigen für einen Fahrer (Hauptanzeige: race.me, Splitscreen: je Fenster)
func _update_items(me) -> void:
	if me == null:
		return
	if race.state == "preview" or race.state == "loading":
		items.visible = false
		return
	items.visible = view_only or race.views.size() <= 1
	var laps: int = race.laps
	lap_l.text = "Runde %d/%d" % [clampi(me.lap, 1, laps), laps]
	if race.phase == "quali":
		lap_l.text = "Qualifying"
	pos_l.visible = race.karts.size() > 1 and race.phase != "quali"
	pos_l.text = "Platz %d von %d" % [race.rank_order().find(me) + 1, race.karts.size()]
	time_l.text = "Zeit  " + race.fmt(race.t)
	best_l.text = "Beste  " + race.fmt(me.best)
	best_l.visible = race.phase != "quali"
	if race.phase == "quali":
		time_l.text = "Runde  " + race.fmt(me.qtime if me.done else (race.t - me.lap_start if me.lap >= 1 else 0.0))
	stop_l.visible = laps >= 2 and race.phase != "quali"
	var sreq: int = race.stops_req
	if sreq > 1:
		stop_l.text = "Pflichtstopps: %d/%d" % [mini(me.stops, sreq), sreq]
	else:
		stop_l.text = "Pflichtstopp: erledigt" if me.stops > 0 else "Pflichtstopp: offen"
	stop_l.add_theme_color_override("font_color", Game.GRN if me.stops >= sreq else Color("ffb3a6"))
	_item_display(me)
	var blink := fmod(race.t * 3.0, 1.0) < 0.5
	fuel_bar.value = me.fuel
	dmg_bar.value = me.dmg
	fuel_v.text = "%d%%" % roundi(me.fuel)
	dmg_v.text = "%d%%" % roundi(me.dmg)
	fuel_bar.modulate = Color(1.6, 1.6, 1.6) if me.fuel < 25.0 and blink else Color.WHITE
	dmg_bar.modulate = Color(1.6, 1.6, 1.6) if me.dmg > 70.0 and blink else Color.WHITE
	speed_l.text = str(roundi(absf(me.sp) * 3.6))
	msg_l.text = me.msg if me.msg_t > 0.0 else ""
	wrong_l.visible = me.wrong_t > 1.2 and race.state == "race" and blink
	if race.state == "count":
		msg_l.text = (("Rennen %d/%d · " % [Game.cup_idx + 1, Game.cup_tracks().size()]) if Game.is_cup() else "") + race.T.title + " · %d Runden" % laps
		if race.phase == "quali":
			msg_l.text = race.T.title + " · Qualifying: eine Runde, keine Gadgets"
	if race.state == "wait":
		msg_l.text = "Warte auf die anderen Spieler …"
	if quali_p != null and quali_p.visible:
		quali_info.text = ("Rennen startet in %d s" % ceili(maxf(0.0, race.quali_wait))) + ("" if race.online else "  ·  %s = sofort los" % Game.bind_name("item"))
	if race.online and me.done and race.state == "race" and race.phase == "race" and race.end_t >= 0.0:
		msg_l.text = "Im Ziel! Warte auf die anderen: noch %d s" % ceili(maxf(0.0, race.ONLINE_END_WAIT - race.end_t))
	elif race.phase == "quali" and me.done and race.state == "race":
		msg_l.text = "Quali-Zeit %s · warte auf die anderen" % race.fmt(me.qtime)
	if me.slip_t > 0.05 and msg_l.text == "":
		msg_l.text = "Windschatten " + "▮".repeat(int(me.slip_t / race.SLIP_TIME * 5.0) + 1)
	if me.strand > 0.0:
		msg_l.text = ("Zurück zur Box: Neustart in %d s" if me.box_why == "box" else "Tank leer! Neustart in der Box in %d s") % ceili(me.strand)
	elif me.box_hold > 0.05:
		msg_l.text = "Zur Box zurück " + "▮".repeat(int(me.box_hold / race.BOX_HOLD * 6.0) + 1)
	if race.state == "count":
		count_l.text = str(clampi(ceili(race.count), 1, 3))
	elif race.t < 0.9 and race.state == "race":
		count_l.text = "0"
	else:
		count_l.text = ""
	var hint := ""
	if race.phase == "quali":
		hint = ""
	elif me.lap >= laps and not me.done:
		hint = "Letzte Runde: Box geschlossen"
	elif me.box_short:
		hint = "Sprit reicht nicht bis zur Box: %s lang halten = zurück in die Box" % Game.bind_name("box_return")
	elif me.fuel < 25.0:
		hint = "Sprit knapp: Box anfahren"
	elif me.dmg > 70.0:
		hint = "Schwer beschädigt: Box anfahren"
	elif me.stops < race.stops_req and laps >= 2 and me.lap >= laps - race.stops_req + me.stops:
		hint = "Pflichtstopp noch offen: diese Runde in die Box"
	hint_p.visible = hint != "" and not me.done
	hint_l.text = hint
	hint_p.reset_size()
	hint_p.position = Vector2((hint_p.get_parent().size.x - hint_p.size.x) / 2.0, hint_p.get_parent().size.y - hint_p.size.y - 150.0)
	mini.queue_redraw()
