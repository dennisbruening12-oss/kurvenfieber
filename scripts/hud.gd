class_name Hud
extends CanvasLayer
## Anzeige im Rennen: Runde, Platz, Zeit, Sprit, Schaden, Gadget, Minikarte, Pause, Ergebnis.
## 19.12. (Dennis): komplett neu im Stil des Hauptmenüs: schräge Glasflächen, Racing-Schrift,
## Tacho, Segmentbalken, Einblendungen, Ergebnis mit einlaufenden Zeilen, Belohnungs-Show.
## Bausteine: scripts/hud_ui.gd (HudUI).

var race  # race.gd
## Splitscreen: diese Anzeige gehört zu einem Fahrer (null = race.me) und hat keine Menüs (view_only)
var kart = null
var view_only := false
var items: Control   # Rennanzeigen (ohne Pause/Ergebnis), im Splitscreen auf der Hauptanzeige aus
var lap_l: Label
var lap_cap: Label
var pos_l: Label
var pos_of: Label
var time_l: Label
var best_l: Label
var stop_l: Label
var stop_p: HudUI.Skew
var top_p: HudUI.Skew
var time_p: HudUI.Skew
var pips: HudUI.Pips
var item_l: Label
var item_icon: TextureRect
var item_cap: Label
var icons := {}          # Gadget-Symbole (assets/ui/items/<item>.png vom Grafik-Thread)
var roll_last := -1
var item_p: HudUI.Skew
var item_box: Control
var badge_p: Array = []   # kleine Chips unter dem Gadget: Gadgets, die eine Runde/das Rennen halten (20.12.)
var fuel_bar: HudUI.Bar
var dmg_bar: HudUI.Bar
var fuel_v: Label
var dmg_v: Label
var speedo: HudUI.Speedo
var msg_l: Label
var msg_p: HudUI.Skew
var wrong_p: HudUI.Skew
var wrong_l: Label
var count_l: Label
var hint_l: Label
var hint_p: HudUI.Skew
var banner: HudUI.Banner
var mini: MiniMap
var pause_p: Control
var res_p: Control
var res_rows: VBoxContainer
var res_title: Label
var res_crumb: Label
var res_sub: Label
var res_xp: HBoxContainer   # Level-Abzeichen + XP-Leiste im Ergebnis
var res_xp_badge: LevelUI.Badge
var res_xp_bar: LevelUI.Bar
var res_xp_l: Label
var pause_first: Button
var res_first: MenuEntry
var gift_p: Control
var gift_row: HBoxContainer
var gift_ok: MenuEntry
var gift_rays: ColorRect
var gift_title: Label
var cup_title: Label
var cup_box: VBoxContainer
var cup_panel: PanelContainer
var res_mode := "again"
var res_menu: MenuEntry
var res_cer: MenuEntry
var quali_p: Control
var quali_sub: Label
var quali_rows: VBoxContainer
var quali_info: Label   # again, next, final, newcup

var _last_place := 0
var _last_lap := 0
var _last_done := false
var _last_count := ""
var _last_msg := ""

const DARK := Color(0.04, 0.08, 0.055, 0.78)
const REF := Vector2(1920, 1080)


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
		draw_polyline(pts, Color(0.01, 0.02, 0.04, 0.85), 11.0, true)
		draw_polyline(pts, Color(0.86, 0.9, 0.95, 0.9), 5.0, true)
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
			draw_polyline(pp, MenuUI.ORANGE_HI, 3.0, true)
		var n0: Vector2 = tr.normal_at(0) * 9.0 * sc
		draw_line(tr.P[0] * sc + off - n0, tr.P[0] * sc + off + n0, Color.WHITE, 3.0)
		var me_k = who if who != null else race.me
		for k in race.karts:
			if k != me_k and race.phase != "quali":
				draw_circle(k.pos * sc + off, 7.5, Color(0, 0, 0, 0.75))
				draw_circle(k.pos * sc + off, 5.5, k.col)
		var mp: Vector2 = me_k.pos * sc + off
		var pul := 0.5 + 0.5 * sin(race.t * 6.0)
		draw_circle(mp, 15.0 + 4.0 * pul, Color(MenuUI.ORANGE, 0.25 * (1.0 - pul)))
		draw_circle(mp, 10.0, Color.WHITE)
		draw_circle(mp, 7.0, MenuUI.ORANGE)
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
	var bad: Array = race.gad.badges(me)
	for bi in badge_p.size():
		var bp: HudUI.Skew = badge_p[bi][0]
		bp.visible = bi < bad.size()
		if bp.visible:
			var bl: Label = badge_p[bi][1]
			bl.text = bad[bi][0]
			bp.accent = bad[bi][1]
			bl.add_theme_color_override("font_color", Color(bad[bi][1]).lightened(0.3))
	var it: String = me.item
	item_box.pivot_offset = item_box.size * 0.5
	if it == "":
		item_l.text = "KEIN GADGET"
		item_l.add_theme_color_override("font_color", MenuUI.FAINT)
		item_icon.texture = null
		item_icon.visible = false
		item_box.scale = Vector2.ONE
		item_p.accent = Color(1, 1, 1, 0.25)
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
			item_box.scale = Vector2(1.08, 1.08)
	else:
		if roll_last >= 0:
			roll_last = -1
			item_box.scale = Vector2(1.3, 1.3)   # einrasten
			item_p.flash = 1.0
			item_p.flash_col = race.ITEM_COLS.get(it, MenuUI.ORANGE)
	item_box.scale = item_box.scale.lerp(Vector2.ONE, 0.15)
	var tex := _icon(show)
	item_icon.texture = tex
	item_icon.visible = tex != null
	item_l.text = str(race.ITEM_NAMES.get(show, "–")).to_upper() + (" ×%d" % me.item_n if me.item_max > 1 and not rolling else "")
	var c: Color = race.ITEM_COLS.get(show, Color("7ff0e6"))
	item_l.add_theme_color_override("font_color", c.lightened(0.25))
	item_l.modulate = Color(1, 1, 1, 0.75 if rolling else 1.0)
	item_p.accent = c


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
	var cup_l := HudUI.lbl("", 26, MenuUI.MUTED, "b", 4)
	box.add_child(cup_l)
	prev_title = HudUI.big(race.T.title.to_upper(), 96)
	box.add_child(prev_title)
	var stripe := ColorRect.new()
	stripe.color = MenuUI.ORANGE
	stripe.custom_minimum_size = Vector2(0, 8)
	box.add_child(stripe)
	prev_sub = HudUI.lbl("", 26, MenuUI.TEXT, "s", 5)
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
	items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	items.size = REF
	root.add_child(items)
	_build_race_hud()
	if view_only:
		set_process_unhandled_input(false)
		return
	_build_pause(root)
	_build_quali(root)
	_build_results(root)


## Rennanzeige (Bezugsgröße 1920×1080, im Splitscreen verkleinert)
func _build_race_hud() -> void:
	# ---- oben links: Platz | Runde
	top_p = HudUI.Skew.new()
	top_p.position = Vector2(36, 32)
	top_p.size = Vector2(500, 132)
	items.add_child(top_p)
	var cap := HudUI.lbl("PLATZ", 18, MenuUI.MUTED, "b")
	cap.position = Vector2(42, 14)
	top_p.add_child(cap)
	pos_l = HudUI.big("1", 96)
	pos_l.position = Vector2(34, 18)
	pos_l.size = Vector2(120, 110)
	pos_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_p.add_child(pos_l)
	pos_of = HudUI.lbl("/8", 30, MenuUI.TEXT, "t", 5)
	pos_of.position = Vector2(150, 70)
	top_p.add_child(pos_of)
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.12)
	sep.position = Vector2(222, 22)
	sep.size = Vector2(2, 88)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_p.add_child(sep)
	lap_cap = HudUI.lbl("RUNDE", 18, MenuUI.MUTED, "b")
	lap_cap.position = Vector2(248, 14)
	top_p.add_child(lap_cap)
	lap_l = HudUI.lbl("1/3", 64, MenuUI.TEXT, "t", 6)
	lap_l.position = Vector2(244, 30)
	top_p.add_child(lap_l)
	pips = HudUI.Pips.new()
	pips.position = Vector2(250, 106)
	pips.size = Vector2(220, 10)
	top_p.add_child(pips)
	# ---- darunter: Zeit + beste Runde
	time_p = HudUI.Skew.new()
	time_p.position = Vector2(24, 172)
	time_p.size = Vector2(500, 54)
	time_p.accent = Color(1, 1, 1, 0.3)
	time_p.edge = 4.0
	items.add_child(time_p)
	time_l = HudUI.lbl("", 26, MenuUI.TEXT, "b")
	time_l.position = Vector2(34, 10)
	time_p.add_child(time_l)
	best_l = HudUI.lbl("", 22, MenuUI.MUTED, "s")
	best_l.position = Vector2(270, 13)
	time_p.add_child(best_l)
	# ---- Pflichtstopp-Chip
	stop_p = HudUI.Skew.new()
	stop_p.position = Vector2(12, 234)
	stop_p.size = Vector2(300, 42)
	stop_p.edge = 4.0
	items.add_child(stop_p)
	stop_l = HudUI.lbl("", 20, MenuUI.TEXT, "b")
	stop_l.position = Vector2(28, 8)
	stop_p.add_child(stop_l)

	# ---- oben rechts: Gadget
	item_p = HudUI.Skew.new()
	item_p.mirror = true
	item_p.size = Vector2(300, 176)
	item_p.position = Vector2(REF.x - 36 - 300, 32)
	items.add_child(item_p)
	item_cap = HudUI.lbl("GADGET", 18, MenuUI.MUTED, "b")
	item_cap.position = Vector2(30, 12)
	item_p.add_child(item_cap)
	item_box = Control.new()
	item_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item_box.position = Vector2(0, 30)
	item_box.size = Vector2(290, 140)
	item_p.add_child(item_box)
	item_icon = TextureRect.new()
	item_icon.position = Vector2(97, 0)
	item_icon.size = Vector2(96, 96)
	item_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item_box.add_child(item_icon)
	item_l = HudUI.lbl("", 26, MenuUI.TEXT, "t", 5)
	item_l.position = Vector2(0, 98)
	item_l.size = Vector2(290, 36)
	item_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_box.add_child(item_l)
	for bi in 6:
		var bp := HudUI.Skew.new()
		bp.mirror = true
		bp.size = Vector2(240, 34)
		bp.edge = 4.0
		bp.position = Vector2(REF.x - 36 - 240, 32 + 176 + 8 + bi * 40)
		bp.visible = false
		items.add_child(bp)
		var bl := HudUI.lbl("", 17, MenuUI.TEXT, "b")
		bl.position = Vector2(26, 6)
		bl.size = Vector2(200, 24)
		bp.add_child(bl)
		badge_p.append([bp, bl])

	# ---- unten links: Tacho, Sprit, Schaden
	speedo = HudUI.Speedo.new()
	speedo.size = Vector2(250, 250)
	speedo.position = Vector2(28, REF.y - 278)
	items.add_child(speedo)
	var bars := HudUI.Skew.new()
	bars.position = Vector2(270, REF.y - 168)
	bars.size = Vector2(460, 130)
	items.add_child(bars)
	var fcap := HudUI.lbl("SPRIT", 18, MenuUI.MUTED, "b")
	fcap.position = Vector2(36, 12)
	bars.add_child(fcap)
	fuel_v = HudUI.lbl("", 22, MenuUI.TEXT, "b")
	fuel_v.position = Vector2(360, 8)
	fuel_v.size = Vector2(70, 30)
	fuel_v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bars.add_child(fuel_v)
	fuel_bar = HudUI.Bar.new()
	fuel_bar.position = Vector2(30, 40)
	fuel_bar.size = Vector2(400, 20)
	bars.add_child(fuel_bar)
	var dcap := HudUI.lbl("SCHADEN", 18, MenuUI.MUTED, "b")
	dcap.position = Vector2(26, 68)
	bars.add_child(dcap)
	dmg_v = HudUI.lbl("", 22, MenuUI.TEXT, "b")
	dmg_v.position = Vector2(350, 64)
	dmg_v.size = Vector2(70, 30)
	dmg_v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bars.add_child(dmg_v)
	dmg_bar = HudUI.Bar.new()
	dmg_bar.col = Color("ffb437")
	dmg_bar.col2 = Color("ff2a1a")
	dmg_bar.position = Vector2(20, 96)
	dmg_bar.size = Vector2(400, 20)
	bars.add_child(dmg_bar)

	# ---- unten rechts: Minikarte
	var mp := PanelContainer.new()
	var gs := MenuUI.glass(12, 18)
	gs.border_width_top = 3
	gs.border_color = Color(MenuUI.ORANGE, 0.8)
	mp.add_theme_stylebox_override("panel", gs)
	mp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	items.add_child(mp)
	mini = MiniMap.new()
	mini.race = race
	mini.who = kart
	mini.custom_minimum_size = Vector2(320, 210)
	mp.add_child(mini)
	mp.position = REF - Vector2(36, 36) - Vector2(344, 234)

	# ---- Mitte oben: Meldungen
	msg_p = HudUI.Skew.new()
	msg_p.sk = 20.0
	msg_p.col = Color(0.03, 0.045, 0.075, 0.84)
	items.add_child(msg_p)
	msg_l = HudUI.lbl("", 32, MenuUI.TEXT, "t", 6)
	msg_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_p.add_child(msg_l)
	msg_p.visible = false
	# ---- Falschfahrer (09.12. Dennis)
	wrong_p = HudUI.Skew.new()
	wrong_p.sk = 30.0
	wrong_p.edge = 12.0
	wrong_p.accent = MenuUI.RED
	wrong_p.col = Color(0.35, 0.03, 0.02, 0.85)
	wrong_p.pulse = 1.0
	wrong_p.size = Vector2(760, 120)
	wrong_p.position = Vector2((REF.x - 760) / 2.0, 330)
	items.add_child(wrong_p)
	wrong_l = HudUI.lbl("FALSCHE RICHTUNG!", 72, Color.WHITE, "t", 10)
	wrong_l.size = Vector2(760, 120)
	wrong_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wrong_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wrong_p.add_child(wrong_l)
	wrong_p.visible = false
	# ---- Countdown
	count_l = HudUI.big("", 280)
	count_l.size = Vector2(REF.x, 360)
	count_l.position = Vector2(0, (REF.y - 360) / 2.0 - 40)
	count_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_l.pivot_offset = count_l.size / 2.0
	count_l.material.set_shader_parameter("y0", 0.0)
	items.add_child(count_l)
	# ---- Hinweis unten Mitte
	hint_p = HudUI.Skew.new()
	hint_p.accent = MenuUI.ORANGE_HI
	hint_p.col = Color(0.05, 0.05, 0.07, 0.88)
	hint_p.edge = 8.0
	items.add_child(hint_p)
	var bang := HudUI.lbl("!", 30, MenuUI.INK, "t")
	bang.name = "Bang"
	var bp := Panel.new()
	bp.add_theme_stylebox_override("panel", MenuUI.box(MenuUI.ORANGE_HI, 18, 0, Color.TRANSPARENT, 0))
	bp.size = Vector2(36, 36)
	bp.position = Vector2(26, 9)
	bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_p.add_child(bp)
	bang.size = Vector2(36, 36)
	bang.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bang.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bp.add_child(bang)
	hint_l = HudUI.lbl("", 26, MenuUI.TEXT, "b")
	hint_l.position = Vector2(74, 10)
	hint_p.add_child(hint_l)
	hint_p.visible = false
	# ---- Einblendungen (Letzte Runde, Ziel)
	banner = HudUI.Banner.new()
	banner.set_anchors_preset(Control.PRESET_TOP_LEFT)
	banner.size = REF
	items.add_child(banner)


func _overlay(parent: Control, dark: float = 0.0) -> Control:
	var o := Control.new()
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.visible = false
	parent.add_child(o)
	# dunkel von links nach rechts, damit die Szene rechts sichtbar bleibt
	var g := MenuUI.grad_rect(Color(0.015, 0.02, 0.04, 0.95), Color(0.015, 0.02, 0.04, 0.35 + dark), true)
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.add_child(g)
	return o


## Großer Menüknopf (wie im Hauptmenü)
func _entry(parent: Control, i: int, txt: String, cb: Callable, w: float = 620.0) -> MenuEntry:
	var e := MenuEntry.make(i, txt, "", "", w, 72)
	e.pressed.connect(func() -> void:
		MenuUI.sfx(e, "ok")
		cb.call())
	parent.add_child(e)
	return e


func _bt(e: MenuEntry, txt: String) -> void:
	e.ttl = txt
	e.queue_redraw()


func _build_pause(root: Control) -> void:
	pause_p = _overlay(root, 0.2)
	var v := MenuUI.vbox(10)
	v.position = Vector2(110, 250)
	pause_p.add_child(v)
	v.add_child(HudUI.lbl(race.T.title.to_upper(), 24, MenuUI.MUTED, "b"))
	v.add_child(HudUI.big("PAUSE", 130))
	v.add_child(MenuUI.spacer(20))
	pause_first = _entry(v, 1, "WEITER", resume)
	var rs := _entry(v, 2, "NEU STARTEN", restart)
	rs.visible = not race.online
	_entry(v, 3, "VOLLBILD AN/AUS", Game.toggle_fullscreen)
	_entry(v, 4, "ONLINE-SPIEL VERLASSEN" if race.online else "ZUM HAUPTMENÜ", leave_online if race.online else to_menu)


func _build_quali(root: Control) -> void:
	quali_p = _overlay(root)
	var v := MenuUI.vbox(8)
	v.position = Vector2(96, 70)
	quali_p.add_child(v)
	quali_sub = HudUI.lbl("", 24, MenuUI.MUTED, "b")
	v.add_child(quali_sub)
	v.add_child(HudUI.big("QUALIFYING", 110))
	quali_rows = MenuUI.vbox(5)
	v.add_child(quali_rows)
	quali_info = HudUI.lbl("", 26, MenuUI.ORANGE_HI, "b")
	v.add_child(MenuUI.spacer(8))
	v.add_child(quali_info)


func _build_results(root: Control) -> void:
	res_p = _overlay(root)
	var v := MenuUI.vbox(4)
	v.position = Vector2(96, 56)
	res_p.add_child(v)
	res_crumb = HudUI.lbl("", 24, MenuUI.MUTED, "b")
	v.add_child(res_crumb)
	res_title = HudUI.big("", 120)
	res_title.pivot_offset = Vector2(0, 80)
	v.add_child(res_title)
	res_sub = HudUI.lbl("", 26, MenuUI.TEXT, "s")
	v.add_child(res_sub)
	res_xp = MenuUI.hbox(14)
	res_xp_badge = LevelUI.badge(1, 52)
	res_xp.add_child(res_xp_badge)
	res_xp_bar = LevelUI.bar(420, 18, 0.0)
	res_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	res_xp.add_child(res_xp_bar)
	res_xp_l = HudUI.lbl("", 24, MenuUI.GOLD, "b")
	res_xp.add_child(res_xp_l)
	res_xp.visible = false
	v.add_child(res_xp)
	res_xp_bar.wrapped.connect(func() -> void:
		res_xp_badge.set_level(res_xp_badge.level + 1, true)
		res_xp_l.text = "LEVEL UP!"
		if race.sfx:
			MenuUI.sfx(res_xp, "ok"))
	v.add_child(MenuUI.spacer(10))
	res_rows = MenuUI.vbox(5)
	v.add_child(res_rows)
	# rechts: Cup-Gesamtwertung / Story / Bestzeit
	cup_panel = MenuUI.panel(24, 18)
	cup_panel.position = Vector2(1120, 300)
	cup_panel.custom_minimum_size = Vector2(700, 0)
	res_p.add_child(cup_panel)
	var cv := MenuUI.vbox(8)
	cup_panel.add_child(cv)
	cup_title = HudUI.lbl("", 26, MenuUI.ORANGE_HI, "b")
	cup_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cup_title.custom_minimum_size.x = 650
	cv.add_child(cup_title)
	cup_box = MenuUI.vbox(4)
	cv.add_child(cup_box)
	# Knöpfe unten rechts
	var bv := MenuUI.vbox(8)
	res_p.add_child(bv)
	bv.anchor_left = 1.0
	bv.anchor_right = 1.0
	bv.anchor_top = 1.0
	bv.anchor_bottom = 1.0
	bv.offset_left = -96 - 640
	bv.offset_right = -96
	bv.offset_top = -250
	bv.offset_bottom = -60
	bv.alignment = BoxContainer.ALIGNMENT_END
	res_first = _entry(bv, 1, "NOCHMAL", _res_primary, 640)
	# Casual: Siegerehrung als eigener Knopf, oben steht "Nächstes Spiel suchen"
	res_cer = _entry(bv, 2, "SIEGEREHRUNG ANSEHEN", _casual_ceremony, 640)
	res_cer.visible = false
	res_menu = _entry(bv, 2, "ZUM HAUPTMENÜ", leave_online if race.online else to_menu, 640)


## Eine Ergebniszeile: Platz-Abzeichen, Name, Spalten. Fährt mit Verzögerung von links herein.
func _row(parent: Control, place: int, name: String, cols: Array, mine: bool, delay: float, h: float = 50.0) -> void:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(940, h)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(slot)
	var r := HudUI.Skew.new()
	r.size = Vector2(940, h)
	r.sk = 12.0
	r.edge = 6.0
	r.accent = HudUI.place_col(place) if place <= 3 else Color(1, 1, 1, 0.18)
	r.col = Color(MenuUI.ORANGE.darkened(0.55), 0.88) if mine else HudUI.GLASS
	slot.add_child(r)
	var pl := HudUI.lbl(str(place) if place > 0 else "", 30, HudUI.place_col(place) if place <= 3 else MenuUI.TEXT, "t", 4)
	pl.position = Vector2(24, (h - 40) / 2.0)
	pl.size = Vector2(56, 40)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r.add_child(pl)
	var nl := HudUI.lbl(name, 24, MenuUI.ORANGE_HI if mine else MenuUI.TEXT, "b")
	nl.position = Vector2(96, (h - 34) / 2.0)
	nl.size = Vector2(330, 34)
	nl.clip_text = true
	r.add_child(nl)
	var x := 440.0
	var widths := [200.0, 170.0, 110.0]
	for i in cols.size():
		var cl := HudUI.lbl(str(cols[i]), 22, MenuUI.TEXT if i == 0 else MenuUI.MUTED, "s")
		cl.position = Vector2(x, (h - 32) / 2.0)
		cl.size = Vector2(widths[mini(i, 2)], 32)
		if i == 2:
			cl.add_theme_color_override("font_color", MenuUI.GOLD)
		r.add_child(cl)
		x += widths[mini(i, 2)]
	r.position.x = -80.0
	r.modulate.a = 0.0
	var tw := r.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(r, "position:x", 0.0, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(r, "modulate:a", 1.0, 0.25)
	if mine:
		tw.tween_callback(func() -> void:
			r.flash = 1.0
			r.flash_col = MenuUI.ORANGE_HI)


func _head_row(parent: Control, heads: Array) -> void:
	var h := Control.new()
	h.custom_minimum_size = Vector2(940, 28)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(h)
	var xs := [24.0, 96.0, 440.0, 640.0, 810.0]
	for i in heads.size():
		var l := HudUI.lbl(str(heads[i]).to_upper(), 16, MenuUI.FAINT, "b")
		l.position = Vector2(xs[i], 4)
		h.add_child(l)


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


## Casual: Raum ist verlassen, im Menü direkt die Suche für denselben Modus starten
func search_next() -> void:
	Game.session = {}
	Game.menu_return = "casual_search"
	Game.menu_arg = race.casual_next
	to_menu()


## Casual-Cup mitten im Cup (Rennen 1 oder 2): weiter im selben Raum
func _casual_cup() -> bool:
	return str(Net.settings.get("_room", "")) == "casual" and str(Net.settings.get("mode", "")) == "cup"


## Casual: Siegerehrung ansehen, danach bleibt "Nächstes Spiel suchen" oben
func _casual_ceremony() -> void:
	var ord := []
	for k in race.rank_order():
		ord.append(k.i)
	res_cer.visible = false
	_run_ceremony(ord, race.T.title, func() -> void:
		res_mode = "search"
		_bt(res_first, "NÄCHSTES SPIEL SUCHEN"))


func show_quali() -> void:
	_clear(quali_rows)
	_head_row(quali_rows, ["Start", "Fahrer", "Rundenzeit"])
	var mine := 0
	for i in race.quali_res.size():
		var e: Array = race.quali_res[i]
		var k = race.karts[int(e[0])]
		if k == race.me:
			mine = i + 1
		var tm: String = race.fmt(float(e[1])) if float(e[1]) < 900.0 else "keine Zeit"
		_row(quali_rows, i + 1, k.nick, [tm], k == race.me, 0.05 * i, 42.0 if race.quali_res.size() > 12 else 46.0)
	quali_sub.text = "%s · DU STARTEST VON PLATZ %d" % [race.T.title.to_upper(), mine]
	quali_p.visible = true
	quali_p.modulate.a = 0.0
	create_tween().tween_property(quali_p, "modulate:a", 1.0, 0.25)


func hide_quali() -> void:
	quali_p.visible = false


func _mode_name() -> String:
	if race.online and race.casual_next != "":
		return "CASUAL"
	if race.online:
		var rk := str(Net.settings.get("_room", ""))
		return {"casual": "CASUAL", "tour": "TESTTURNIER"}.get(rk, "ONLINE")
	if Game.is_story():
		return Story.title(Game.story_ch).to_upper()
	if Game.is_cup():
		return str(Game.cups()[Game.cup_sel]["name"]).to_upper() + " · RENNEN %d/%d" % [Game.cup_idx + 1, Game.cup_tracks().size()]
	if Game.is_time_trial():
		return "ZEITRENNEN"
	return "EINZELRENNEN"


func show_results() -> void:
	var me = race.me
	var ord: Array = race.rank_order()
	var cup := Game.is_cup()
	_clear(res_rows)
	var heads := ["Pl.", "Fahrer", "Zeit", "Beste Runde"]
	if cup:
		heads.append("Punkte")
	_head_row(res_rows, heads)
	var rh := 50.0 if ord.size() <= 10 else 36.0
	for i in ord.size():
		var k = ord[i]
		var tm: String = "Runde %d" % clampi(k.lap, 1, race.laps)
		if k.elim:
			tm = "Ausgeschieden"
		elif k.done:
			tm = race.fmt(k.ftime) + (" (+%d s)" % int(k.penalty) if k.penalty > 0.0 else "")
		var cols := [tm, race.fmt(k.best)]
		if cup:
			cols.append("+%d" % (Game.POINTS[i] if i < Game.POINTS.size() else 0))
		_row(res_rows, i + 1, k.nick, cols, k == me, 0.35 + 0.06 * i, rh)
	var place: int = ord.find(me) + 1
	res_crumb.text = _mode_name() + " · " + race.T.title.to_upper()
	if ord.size() > 1:
		res_title.text = "SIEG!" if place == 1 else "PLATZ %d" % place
		res_sub.text = "von %d Fahrern · Zeit %s · Beste Runde %s" % [ord.size(), race.fmt(me.ftime), race.fmt(me.best)]
	else:
		res_title.text = race.fmt(me.ftime)
		res_sub.text = "Beste Runde %s" % race.fmt(me.best)
	if me.elim:
		res_title.text = "AUSGESCHIEDEN"
	cup_panel.visible = false
	_clear(cup_box)
	cup_title.text = ""
	if cup:
		cup_title.text = "GESAMTWERTUNG"
		_fill_standings(false)
		if Game.cup_idx < Game.cup_tracks().size() - 1:
			res_mode = "next"
			var nxt: int = Game.cup_tracks()[Game.cup_idx + 1]
			_bt(res_first, "WEITER: %s" % str(Track.LAYOUTS[nxt]["name"]).to_upper())
		else:
			res_mode = "final"
			_bt(res_first, "ZUR SIEGEREHRUNG")
	else:
		if Game.is_time_trial():
			var bt: float = Game.best_times.get(race.track_id, -1.0)
			res_title.text = "NEUE BESTZEIT!" if race.record else race.fmt(me.ftime)
			cup_title.text = "Zeit %s · Bestzeit %s" % [race.fmt(me.ftime), race.fmt(bt)]
		if Game.is_story():
			var ok := place <= Story.PASS
			var bt2 := Story.bonus_text(Game.story_ch)
			var bon := Game.story_bonus.has(Game.story_ch)
			cup_title.text = ("Geschafft!" if ok else "Nicht weitergekommen: Platz %d oder besser nötig." % Story.PASS) + ("\nBonusziel: %s · %s" % [bt2, "erfüllt" if bon else "offen"] if bt2 != "" else "")
		if ord.size() > 1 and not Game.is_time_trial():
			res_mode = "ceremony"
			_bt(res_first, "ZUR SIEGEREHRUNG")
		else:
			res_mode = "again"
			_bt(res_first, "NOCHMAL")
	if race.online and race.casual_next != "":
		# Casual (Dennis 20.12.): Raum ist schon verlassen, weiter nur auf Wunsch über die Suche
		cup_title.text = "Wenn du weiterfahren willst: NÄCHSTES SPIEL SUCHEN. Die Suche wartet bis zu 30 Sekunden auf andere Fahrer."
		_clear(cup_box)
		res_mode = "search"
		_bt(res_first, "NÄCHSTES SPIEL SUCHEN")
		res_cer.visible = ord.size() > 1
		if res_cer.visible:
			(res_first.get_parent() as Control).offset_top = -330   # Platz für drei Knöpfe
			res_menu.idx = 3
		_bt(res_menu, "ZUM HAUPTMENÜ")
	elif race.online:
		cup_title.text = ""
		_clear(cup_box)
		res_mode = "ceremony" if ord.size() > 1 else "lobby"
		_bt(res_first, "ZUR SIEGEREHRUNG" if ord.size() > 1 else ("WEITER ZUM NÄCHSTEN CUP-RENNEN" if _casual_cup() else "ZURÜCK ZUR LOBBY"))
		_bt(res_menu, "ONLINE-SPIEL VERLASSEN")
	if Game.last_credits > 0:
		res_sub.text += "  ·  +%s Credits" % MenuUI.num(Game.last_credits)
	_show_xp()
	cup_panel.visible = cup_title.text != ""
	res_p.visible = true
	res_p.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(res_p, "modulate:a", 1.0, 0.3)
	res_title.scale = Vector2(1.25, 1.25)
	tw.parallel().tween_property(res_title, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: MenuUI.sweep(res_title, 0.8))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	res_first.grab_focus()
	_show_gifts()


# ---------- Belohnungs-Show nach dem Rennen (19.12. Dennis: "viel mehr mit WOW-Effekt") ----------
var _gift_cards: Array = []
var _gift_tw: Tween
var _gift_busy := false
const KIND_HEAD := {"xp": "ERFAHRUNG", "level": "LEVEL UP!", "aufgabe": "HERAUSFORDERUNG", "credits": "CREDITS", "box": "LOOT-BOX", "titel": "NEUER TITEL", "veh": "NEUES FAHRZEUG", "skin": "NEUER SKIN", "story": "STORY"}
const KIND_COL := {"xp": Color("ff8a2f"), "level": Color("ffc93c"), "aufgabe": Color("37d67a"), "credits": Color("ffc93c"), "box": Color("b35bff"), "titel": Color("1fd1c1"), "veh": Color("ff5a3c"), "skin": Color("37d67a"), "story": Color("ffb437")}


func _build_gifts() -> void:
	gift_p = Control.new()
	gift_p.set_anchors_preset(Control.PRESET_FULL_RECT)
	gift_p.visible = false
	res_p.get_parent().add_child(gift_p)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.015, 0.03, 0.9)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	gift_p.add_child(bg)
	gift_rays = HudUI.rays(MenuUI.GOLD, 0.0)
	gift_rays.set_anchors_preset(Control.PRESET_FULL_RECT)
	gift_p.add_child(gift_rays)
	gift_title = HudUI.big("BELOHNUNGEN", 100)
	gift_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	gift_title.offset_top = 70
	gift_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gift_title.pivot_offset = Vector2(REF.x / 2.0, 60)
	gift_p.add_child(gift_title)
	gift_row = MenuUI.hbox(34)
	gift_row.alignment = BoxContainer.ALIGNMENT_CENTER
	gift_row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	gift_row.offset_top = 250
	gift_p.add_child(gift_row)
	var bb := MenuUI.hbox(0)
	bb.alignment = BoxContainer.ALIGNMENT_CENTER
	bb.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bb.offset_top = -150
	gift_p.add_child(bb)
	gift_ok = _entry(bb, 0, "WEITER", _gift_ok, 520)


## XP-Leiste im Ergebnis: läuft vom alten auf den neuen Stand, bei Level-Up springt das Abzeichen
func _show_xp() -> void:
	var lr: Dictionary = Challenges.last_race
	res_xp.visible = not lr.is_empty() and int(lr.get("xp", 0)) > 0
	if not res_xp.visible:
		return
	res_xp_badge.set_level(int(lr["lvl0"]))
	res_xp_l.text = "+%s XP" % MenuUI.num(int(lr["xp"]))
	res_xp_bar.frac = float(lr["f0"])
	_xp_pending = lr
	Challenges.last_race = {}
	if Game.rewards.is_empty():
		_run_xp()   # sonst erst nach dem Belohnungs-Fenster


var _xp_pending := {}

func _run_xp() -> void:
	if _xp_pending.is_empty():
		return
	var lr := _xp_pending
	_xp_pending = {}
	res_xp_bar.animate(float(lr["f0"]), float(lr["f1"]), int(lr["lvl1"]) - int(lr["lvl0"]), 0.5)


func _gift_val(rw: Dictionary) -> Array:
	var kind := str(rw["kind"])
	var txt := str(rw["text"])
	match kind:
		"credits":
			return ["", txt.replace("+%s Credits" % str(rw["id"]), "").replace(":", "").strip_edges()]
		"box":
			return ["+1", txt]
		"xp":
			return ["+%s XP" % MenuUI.num(int(rw["id"])), txt]
		"level":
			return ["LEVEL %s" % str(rw["id"]), txt]
		"aufgabe":
			return ["GESCHAFFT!", txt + " · Im Hauptmenü abholen"]
		"titel":
			return [str(Game.TITLES.get(str(rw["id"]), txt)).to_upper(), "Im Profil auswählbar"]
		"veh":
			var vi := int(rw["id"])
			return [str(Vehicles.LIST[vi]["name"]).to_upper() if vi < Vehicles.LIST.size() else "", txt.replace("Neues Fahrzeug: ", "")]
		"skin":
			return [str(Skins.get_skin(str(rw["id"])).get("name", "")).to_upper(), txt]
	return ["NEU!", txt]


func _show_gifts() -> void:
	if Game.rewards.is_empty():
		return
	if gift_p == null:
		_build_gifts()
	_clear(gift_row)
	_gift_cards.clear()
	var n: int = Game.rewards.size()
	var cw := 300.0 if n <= 4 else 250.0
	var ch := 430.0 if n <= 4 else 380.0
	var first_eq: MenuEntry = null
	for rw in Game.rewards:
		var kind := str(rw["kind"])
		var col: Color = KIND_COL.get(kind, MenuUI.ORANGE_HI)
		if kind == "skin":
			col = HudUI.RARITY_COLS[clampi(int(Skins.get_skin(str(rw["id"])).get("rarity", 0)), 0, 3)]
		var v := MenuUI.vbox(14)
		gift_row.add_child(v)
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(cw, ch)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(slot)
		var c := HudUI.RewardCard.new()
		c.kind = kind
		c.col = col
		c.head = KIND_HEAD.get(kind, "BELOHNUNG")
		var vt := _gift_val(rw)
		c.value = vt[0]
		c.caption = vt[1]
		if kind == "skin":
			c.sym_col = Skins.color_of(str(rw["id"]))
		if kind == "credits":
			c.count_to = int(rw["id"])
			if c.caption == "":
				c.caption = "fürs Rennen"
		c.size = Vector2(cw, ch)
		c.pivot_offset = c.size / 2.0
		c.scale = Vector2.ZERO
		slot.add_child(c)
		_gift_cards.append(c)
		if kind in ["titel", "veh", "skin"]:
			var b := MenuEntry.make(0, "AUSRÜSTEN", "", "", cw, 60)
			b.pressed.connect(_equip_reward.bind(rw, b))
			b.modulate.a = 0.0
			v.add_child(b)
			c.set_meta("btn", b)
			if first_eq == null:
				first_eq = b
	Game.rewards.clear()
	res_p.visible = false   # sonst springt der Fokus auf die Knöpfe dahinter
	gift_p.visible = true
	gift_p.modulate.a = 0.0
	_bt(gift_ok, "ALLE AUFDECKEN")
	gift_ok.grab_focus.call_deferred()
	_gift_busy = true
	# Ablauf: Titel springt auf, Karten fliegen ein, dann wird eine nach der anderen aufgedeckt
	_gift_tw = create_tween()
	_gift_tw.tween_property(gift_p, "modulate:a", 1.0, 0.25)
	gift_title.scale = Vector2(1.5, 1.5)
	_gift_tw.parallel().tween_property(gift_title, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_gift_tw.parallel().tween_method(func(x: float) -> void: gift_rays.material.set_shader_parameter("strength", x), 0.0, 0.25, 0.6)
	for i in _gift_cards.size():
		var c: HudUI.RewardCard = _gift_cards[i]
		_gift_tw.tween_property(c, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_gift_tw.tween_callback(MenuUI.sfx.bind(self, "move"))
	_gift_tw.tween_interval(0.25)
	for i in _gift_cards.size():
		_gift_tw.tween_callback(_flip_card.bind(i))
		_gift_tw.tween_interval(0.75)
	_gift_tw.tween_callback(_gift_done)


## Karte umdrehen: zusammenklappen, Vorderseite, aufklappen, Blitz, Konfetti, Rumpeln
func _flip_card(i: int) -> void:
	if i >= _gift_cards.size():
		return
	var c: HudUI.RewardCard = _gift_cards[i]
	if c.open > 0.0:
		return
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(0.0, 1.08), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		c.open = 1.0
		gift_rays.material.set_shader_parameter("col", c.col)
		var at := c.get_global_transform_with_canvas().origin + c.size * 0.5 * c.get_global_transform_with_canvas().get_scale()
		HudUI.burst(gift_p, at - gift_p.get_global_transform_with_canvas().origin, c.col, 90)
		MenuUI.sfx(self, "buy")
		Game.rumble(0.35, 0.5, 0.22))
	tw.tween_property(c, "scale", Vector2(1.12, 1.12), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, 0.18)
	if c.has_meta("btn"):
		var b: MenuEntry = c.get_meta("btn")
		tw.parallel().tween_property(b, "modulate:a", 1.0, 0.3)
	# Blitz
	var fl := ColorRect.new()
	fl.color = Color(c.col, 0.35)
	fl.set_anchors_preset(Control.PRESET_FULL_RECT)
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gift_p.add_child(fl)
	var ft := fl.create_tween()
	ft.tween_interval(0.13)
	ft.tween_property(fl, "color:a", 0.0, 0.45)
	ft.tween_callback(fl.queue_free)


func _gift_done() -> void:
	_gift_busy = false
	_bt(gift_ok, "WEITER")
	for c in _gift_cards:
		if c.has_meta("btn"):
			(c.get_meta("btn") as MenuEntry).modulate.a = 1.0


func _gift_ok() -> void:
	if _gift_busy:
		# alles sofort aufdecken
		if _gift_tw != null and _gift_tw.is_valid():
			_gift_tw.kill()
		for i in _gift_cards.size():
			_gift_cards[i].scale = Vector2.ONE
			if _gift_cards[i].open <= 0.0:
				_flip_card(i)
		gift_p.modulate.a = 1.0
		gift_title.scale = Vector2.ONE
		_gift_done()
		return
	_close_gifts()


func _equip_reward(rw: Dictionary, b: MenuEntry) -> void:
	match str(rw["kind"]):
		"titel":
			Game.profile["title"] = rw["id"]
		"veh":
			Game.set_vehicle(int(rw["id"]))
		"skin":
			Game.equip(str(rw["id"]))
	Game.save_settings()
	_bt(b, "AUSGERÜSTET ✓")
	b.disabled = true
	MenuUI.sfx(self, "ok")
	gift_ok.grab_focus()


func _close_gifts() -> void:
	var tw := create_tween()
	tw.tween_property(gift_p, "modulate:a", 0.0, 0.2)
	tw.tween_callback(func() -> void:
		gift_p.visible = false
		res_p.visible = true
		res_p.modulate.a = 1.0
		_run_xp()
		res_first.grab_focus())


func _clear(c: Node) -> void:
	for ch in c.get_children():
		c.remove_child(ch)
		ch.queue_free()


func _fill_standings(big: bool) -> void:
	_clear(cup_box)
	var st: Array = Game.standings()
	for p in st.size():
		var ki: int = st[p]
		var nm: String = race.karts[ki].nick if ki < race.karts.size() else race.NAMES[ki % 8]
		var h := MenuUI.hbox(14)
		var pc := HudUI.place_col(p + 1) if p < 3 else MenuUI.TEXT
		var sz := 30 if big and p == 0 else (24 if big else 21)
		var pl := HudUI.lbl(str(p + 1), sz + 4, pc, "t")
		pl.custom_minimum_size.x = 44
		h.add_child(pl)
		var nl := HudUI.lbl(nm, sz, MenuUI.ORANGE_HI if ki == 0 else MenuUI.TEXT, "b")
		nl.custom_minimum_size.x = 420
		h.add_child(nl)
		h.add_child(HudUI.lbl("%d Pkt." % Game.cup_points[ki], sz, MenuUI.GOLD, "b"))
		cup_box.add_child(h)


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
					_bt(res_first, "WEITER ZUM NÄCHSTEN CUP-RENNEN" if _casual_cup() else "ZURÜCK ZUR LOBBY")
				elif Game.is_story():
					res_mode = "story"
					_bt(res_first, "WEITER ZUR STORY")
				else:
					res_mode = "again"
					_bt(res_first, "NOCHMAL"))
		"next":
			Game.cup_idx += 1
			restart()
		"final":
			_run_ceremony(Game.standings(), Game.cups()[Game.cup_sel]["name"], func() -> void:
				res_mode = "final2"
				_res_primary())
		"final2":
			_clear(res_rows)
			var st: Array = Game.standings()
			var winner: int = st[0]
			var place: int = st.find(0) + 1
			Game.rewards.clear()
			var unlocked := Game.finish_cup(place)
			var cname: String = Game.cups()[Game.cup_sel]["name"]
			res_crumb.text = cname.to_upper() + " · ENDSTAND"
			res_title.text = "CUP-SIEG!" if winner == 0 else "PLATZ %d" % place
			res_sub.text = ("Du gewinnst den %s!" % cname) if winner == 0 else "Sieg für %s" % (race.karts[winner].nick if winner < race.karts.size() else "?")
			cup_title.text = "ENDSTAND NACH %d RENNEN" % Game.cup_tracks().size()
			if Game.is_story():
				var story_t: String = Game.STORY_OUT[Game.cup_sel] if place <= 3 else Game.STORY_FAIL
				if unlocked:
					story_t += "\nNeu freigeschaltet: " + Game.cups()[Game.cup_sel + 1]["name"]
				cup_title.text = story_t
			_fill_standings(true)
			cup_panel.visible = true
			if Game.is_story() and place <= 3 and Game.cup_sel + 1 < Game.cups().size():
				res_mode = "nextcup"
				_bt(res_first, "WEITER: " + str(Game.cups()[Game.cup_sel + 1]["name"]).to_upper())
			elif Game.is_story() and place <= 3:
				res_mode = "menu"
				_bt(res_first, "ZUM MENÜ")
			else:
				res_mode = "newcup"
				_bt(res_first, "CUP NOCHMAL")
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
		"search":
			search_next()
		"story":
			get_tree().paused = false
			Game.story_phase = "out"
			get_tree().change_scene_to_file("res://scenes/story.tscn")
		_:
			restart()


func _process(_d: float) -> void:
	if race == null or race.me == null:
		return
	_fit()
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


## Rennanzeige an die Bildgröße anpassen (Splitscreen-Fenster sind kleiner)
func _fit() -> void:
	var vs := get_viewport().get_visible_rect().size
	var s := minf(vs.x / REF.x, vs.y / REF.y)
	if s < 1.0:
		s = minf(1.0, s * 1.25)   # Splitscreen: etwas größer als rein proportional (bleibt lesbar)
	s = clampf(s, 0.4, 2.0)
	items.scale = Vector2(s, s)
	var want := vs / s
	if not items.size.is_equal_approx(want):
		items.size = want
		_layout(want)


## Ecken-Elemente an die tatsächliche (skalierte) Fläche setzen
func _layout(sz: Vector2) -> void:
	item_p.position = Vector2(sz.x - 36 - item_p.size.x, 32)
	speedo.position = Vector2(28, sz.y - 278)
	var bars: Control = fuel_bar.get_parent()
	bars.position = Vector2(270, sz.y - 168)
	var mp: Control = mini.get_parent()
	mp.position = sz - Vector2(36, 36) - mp.size
	wrong_p.position = Vector2((sz.x - wrong_p.size.x) / 2.0, sz.y * 0.31)
	count_l.size = Vector2(sz.x, 360)
	count_l.position = Vector2(0, (sz.y - 360) / 2.0 - 40)
	count_l.pivot_offset = count_l.size / 2.0
	banner.size = sz


## Rennanzeigen für einen Fahrer (Hauptanzeige: race.me, Splitscreen: je Fenster)
func _update_items(me) -> void:
	if me == null:
		return
	if race.state == "preview" or race.state == "loading":
		items.visible = false
		return
	items.visible = view_only or race.views.size() <= 1
	if not view_only and ((res_p != null and res_p.visible) or (gift_p != null and gift_p.visible) or (quali_p != null and quali_p.visible)):
		items.visible = false   # Ergebnis, Belohnungen und Quali: Rennanzeige aus
	var laps: int = race.laps
	var quali: bool = race.phase == "quali"
	# Platz
	var place: int = race.rank_order().find(me) + 1
	var many: bool = race.karts.size() > 1 and not quali
	pos_l.text = str(place) if many else "–"
	pos_of.text = "/%d" % race.karts.size() if many else ""
	if many and _last_place > 0 and place != _last_place and race.state == "race":
		pos_l.pivot_offset = pos_l.size / 2.0
		pos_l.scale = Vector2(1.45, 1.45)
		top_p.flash = 1.0
		top_p.flash_col = MenuUI.GREEN if place < _last_place else MenuUI.RED
	_last_place = place
	pos_l.scale = pos_l.scale.lerp(Vector2.ONE, 0.14)
	top_p.accent = HudUI.place_col(place) if many and place <= 3 else MenuUI.ORANGE
	# Runde
	var lap := clampi(me.lap, 1, laps)
	lap_cap.text = "QUALIFYING" if quali else "RUNDE"
	lap_l.text = "%d/%d" % [lap, laps] if not quali else "1/1"
	pips.total = laps if not quali else 1
	pips.cur = lap if not quali else 1
	if race.state == "race" and race.phase == "race" and me.lap != _last_lap and _last_lap > 0:
		if me.lap == laps and laps > 1 and not me.done:
			banner.show_text("LETZTE RUNDE", "Box geschlossen · alles geben!", MenuUI.ORANGE, 1.3)
	_last_lap = me.lap
	if me.done and not _last_done and race.state == "race":
		if quali:
			banner.show_text("QUALI-ZEIT", race.fmt(me.qtime), MenuUI.BLUE, 1.4)
		elif me.elim:
			banner.show_text("AUSGESCHIEDEN", "Nach Runde %d als Letzter" % race.elim_lap, MenuUI.RED, 1.8)
		else:
			banner.show_text("ZIEL!", ("Platz %d" % place) if race.karts.size() > 1 else race.fmt(me.ftime), HudUI.place_col(place) if place <= 3 else MenuUI.ORANGE, 1.8)
	_last_done = me.done
	# Zeit
	time_l.text = "ZEIT  " + race.fmt(race.t)
	best_l.text = "BESTE  " + race.fmt(me.best)
	best_l.visible = not quali
	if quali:
		time_l.text = "RUNDE  " + race.fmt(me.qtime if me.done else (race.t - me.lap_start if me.lap >= 1 else 0.0))
	# Pflichtstopp
	stop_p.visible = laps >= 2 and not quali
	var sreq: int = race.stops_req
	var ok: bool = me.stops >= sreq
	if sreq > 1:
		stop_l.text = "PFLICHTSTOPPS  %d/%d" % [mini(me.stops, sreq), sreq]
	else:
		stop_l.text = "PFLICHTSTOPP  ✓" if ok else "PFLICHTSTOPP OFFEN"
	stop_p.accent = MenuUI.GREEN if ok else Color("ff7a5c")
	stop_l.add_theme_color_override("font_color", MenuUI.GREEN if ok else Color("ffb3a6"))
	stop_p.pulse = 1.0 if not ok and me.lap >= laps - sreq + me.stops and laps >= 2 else 0.0
	_item_display(me)
	# Sprit, Schaden, Tempo
	fuel_bar.value = me.fuel
	dmg_bar.value = me.dmg
	fuel_bar.warn = me.fuel < 25.0
	dmg_bar.warn = me.dmg > 70.0
	fuel_v.text = "%d%%" % roundi(me.fuel)
	dmg_v.text = "%d%%" % roundi(me.dmg)
	fuel_v.add_theme_color_override("font_color", Color("ff7a5c") if me.fuel < 25.0 else MenuUI.TEXT)
	dmg_v.add_theme_color_override("font_color", Color("ff7a5c") if me.dmg > 70.0 else MenuUI.TEXT)
	(fuel_bar.get_parent() as HudUI.Skew).pulse = 1.0 if me.fuel < 25.0 or me.dmg > 70.0 else 0.0
	speedo.kmh = absf(me.sp) * 3.6
	speedo.boost = me.boost
	# Meldungen
	var blink := fmod(race.t * 3.0, 1.0) < 0.5
	var msg: String = me.msg if me.msg_t > 0.0 else ""
	wrong_p.visible = me.wrong_t > 1.2 and race.state == "race"
	wrong_l.modulate.a = 1.0 if blink else 0.55
	if race.state == "count":
		msg = (("Rennen %d/%d · " % [Game.cup_idx + 1, Game.cup_tracks().size()]) if Game.is_cup() else "") + race.T.title + " · %d Runden" % laps
		if quali:
			msg = race.T.title + " · Qualifying: eine Runde, keine Gadgets"
	if race.state == "wait":
		msg = "Warte auf die anderen Spieler …"
	if quali_p != null and quali_p.visible:
		quali_info.text = ("Rennen startet in %d s" % ceili(maxf(0.0, race.quali_wait))) + ("" if race.online else "  ·  %s = sofort los" % Game.bind_name("item"))
	if race.online and me.done and race.state == "race" and race.phase == "race" and race.end_t >= 0.0:
		msg = "Im Ziel! Warte auf die anderen: noch %d s" % ceili(maxf(0.0, race.ONLINE_END_WAIT - race.end_t))
	elif quali and me.done and race.state == "race":
		msg = "Quali-Zeit %s · warte auf die anderen" % race.fmt(me.qtime)
	if me.slip_t > 0.05 and msg == "":
		msg = "Windschatten " + "▮".repeat(int(me.slip_t / race.SLIP_TIME * 5.0) + 1)
	if me.strand > 0.0:
		msg = ("Zurück zur Box: Neustart in %d s" if me.box_why == "box" else "Tank leer! Neustart in der Box in %d s") % ceili(me.strand)
	elif me.box_hold > 0.05:
		msg = "Zur Box zurück " + "▮".repeat(int(me.box_hold / race.BOX_HOLD * 6.0) + 1)
	if banner.visible and (msg.begins_with("Letzte Runde") or msg.begins_with("Ziel")):
		msg = ""   # steht schon groß in der Einblendung
	_set_msg(msg)
	# Countdown
	var cnt := ""
	if race.state == "count":
		cnt = str(clampi(ceili(race.count), 1, 3))
	elif race.t < 0.9 and race.state == "race":
		cnt = "LOS!"
	if cnt != _last_count:
		_last_count = cnt
		count_l.text = cnt
		if cnt != "":
			count_l.scale = Vector2(1.8, 1.8)
			count_l.modulate.a = 0.0
			var tw := count_l.create_tween()
			tw.tween_property(count_l, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(count_l, "modulate:a", 1.0, 0.12)
			if cnt == "LOS!":
				tw.tween_interval(0.35)
				tw.tween_property(count_l, "modulate:a", 0.0, 0.25)
	# Hinweis
	var hint := ""
	if quali:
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
	if hint_l.text != hint:
		hint_l.text = hint
		var w := hint_l.get_minimum_size().x + 110.0
		hint_p.size = Vector2(w, 54)
	hint_p.position = Vector2((items.size.x - hint_p.size.x) / 2.0, items.size.y - hint_p.size.y - 60.0)
	mini.queue_redraw()


func _set_msg(msg: String) -> void:
	if msg == _last_msg:
		return
	var was_empty := _last_msg == ""
	_last_msg = msg
	msg_p.visible = msg != ""
	if msg == "":
		return
	msg_l.text = msg
	var w := msg_l.get_minimum_size().x + 90.0
	msg_p.size = Vector2(w, 58)
	msg_l.size = Vector2(w, 58)
	msg_l.position = Vector2(0, 7)
	msg_p.position = Vector2((items.size.x - w) / 2.0, 40)
	if was_empty:
		msg_p.pivot_offset = msg_p.size / 2.0
		msg_p.scale = Vector2(0.85, 0.85)
		msg_p.modulate.a = 0.0
		var tw := msg_p.create_tween()
		tw.tween_property(msg_p, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(msg_p, "modulate:a", 1.0, 0.12)
