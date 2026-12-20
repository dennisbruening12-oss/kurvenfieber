class_name ChallengeCard
extends Button
## Karte einer Herausforderung (Daily/Season): Stufe, Text, Fortschrittsbalken, Belohnung.
## Zustände: "open" (läuft), "ready" (fertig, leuchtet grün, ABHOLEN), "claimed" (abgeholt, gedimmt).
## compact = kleine Ausführung fürs Fenster im Hauptmenü.

const TIER_COLS := [Color("37d67a"), Color("3fb4ff"), Color("ff6a1f")]

var txt := ""
var tier := 0            # 0..2 Daily, -1 Season
var n := 0
var target := 1
var reward := ""
var state := "open"
var compact := false
var swap_hint := false   # Viereck = tauschen anzeigen
var _t := 0.0
var _f := 0.0            # Fokus 0..1
var _flash := 0.0
var _shown := 0.0        # angezeigter Fortschritt (läuft hoch)


static func make(w: float, h: float) -> ChallengeCard:
	var c := ChallengeCard.new()
	c.custom_minimum_size = Vector2(w, h)
	c.focus_mode = Control.FOCUS_ALL
	MenuUI.flat_button(c)
	c.focus_entered.connect(func() -> void: MenuUI.sfx(c, "move"))
	c.mouse_entered.connect(func() -> void:
		if not c.has_focus():
			c.grab_focus())
	return c


func setup(t_txt: String, t: int, now: int, goal: int, rw: String, st: String) -> ChallengeCard:
	self.txt = t_txt
	tier = t
	n = now
	target = maxi(1, goal)
	reward = rw
	state = st
	queue_redraw()
	return self


func flash() -> void:
	_flash = 1.0


func accent() -> Color:
	return MenuUI.GOLD if tier < 0 else TIER_COLS[clampi(tier, 0, 2)]


func _process(dt: float) -> void:
	_t += dt
	_f = move_toward(_f, 1.0 if has_focus() else 0.0, dt * 7.0)
	_flash = maxf(0.0, _flash - dt * 1.5)
	var goal := clampf(float(n) / float(target), 0.0, 1.0)
	_shown = move_toward(_shown, goal, dt * 1.2)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var ac := accent()
	var rdy := state == "ready"
	var done := state == "claimed"
	var rad := 14 if compact else 18
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(rad)
	sb.anti_aliasing = true
	sb.bg_color = Color(0.05, 0.07, 0.11, 0.9 if not done else 0.6)
	sb.set_border_width_all(2)
	sb.border_color = Color(MenuUI.ORANGE, 0.95) if _f > 0.5 else (Color(MenuUI.GREEN, 0.75) if rdy else Color(1, 1, 1, 0.08))
	if rdy:
		sb.shadow_color = Color(MenuUI.GREEN, 0.25 + 0.15 * sin(_t * 4.0))
		sb.shadow_size = 16
	elif _f > 0.0:
		sb.shadow_color = Color(MenuUI.ORANGE, 0.3 * _f)
		sb.shadow_size = int(14 * _f)
	draw_style_box(sb, Rect2(Vector2.ZERO, size))
	# Fokus-Verlauf von links
	if _f > 0.0:
		var g := PackedVector2Array([Vector2(4, 4), Vector2(w * 0.55 * _f, 4), Vector2(w * 0.45 * _f, h - 4), Vector2(4, h - 4)])
		draw_colored_polygon(g, Color(MenuUI.ORANGE, 0.08 * _f))
	if _flash > 0.0:
		var fl := sb.duplicate() as StyleBoxFlat
		fl.bg_color = Color(MenuUI.GREEN, 0.35 * _flash)
		fl.shadow_size = 0
		fl.set_border_width_all(0)
		draw_style_box(fl, Rect2(Vector2.ZERO, size))
	# Akzentstreifen links (schräg)
	var sw := 8.0 if compact else 10.0
	draw_colored_polygon(PackedVector2Array([Vector2(10, 10), Vector2(10 + sw, 10), Vector2(10 + sw, h - 10), Vector2(10, h - 10)]), Color(ac, 0.5 if done else 1.0))
	var fb := MenuUI.font("b")
	var fs := MenuUI.font("s")
	var x0 := 34.0 if compact else 44.0
	var right := 170.0 if compact else 260.0
	var tc := Color(MenuUI.TEXT, 0.5) if done else MenuUI.TEXT
	if compact:
		_line(fs, txt, 20, Vector2(x0, 32), w - x0 - right + 60, tc)
		_bar(Rect2(x0, h - 24, w - x0 - right, 8), ac)
		var pr := "%d/%d" % [mini(n, target), target]
		draw_string(fb, Vector2(w - right + 14, h - 14), pr, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, MenuUI.MUTED)
		if rdy:
			_pill(Rect2(w - 120, 14, 104, 30), "ABHOLEN", MenuUI.GREEN, 16)
		elif done:
			_check(Vector2(w - 34, h / 2.0), 12.0)
		return
	var head: String = ("SEASON" if tier < 0 else Challenges.TIERS[clampi(tier, 0, 2)])
	var narrow := w < 1000.0
	var pill_w := 160.0 if narrow else 190.0
	var rx := w - pill_w - 40.0 - (180.0 if narrow else 230.0)        # Belohnungsspalte
	draw_string(fb, Vector2(x0, 30), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(ac, 0.5 if done else 0.95))
	_line(fb, txt, 26, Vector2(x0, 60), rx - x0 - 20, tc)
	_bar(Rect2(x0, h - 20, rx - x0 - 110, 8), ac)
	var pr2 := "%s / %s" % [MenuUI.num(mini(n, target)), MenuUI.num(target)]
	draw_string(fb, Vector2(rx - 96, h - 11), pr2, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, MenuUI.MUTED)
	# Belohnung
	draw_string(fb, Vector2(rx, 28), "BELOHNUNG", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MenuUI.FAINT)
	var lines := reward.split(" + ")
	for i in mini(lines.size(), 3):
		var col := MenuUI.GOLD if lines[i].contains("LEVEL") else (Color("c58bff") if lines[i].contains("Box") else MenuUI.TEXT)
		draw_string(fb, Vector2(rx, 54 + i * 22), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(col, 0.5 if done else 1.0))
	# rechts: Abholen / abgeholt / Tauschen-Hinweis
	var pr := Rect2(w - pill_w - 24, (h - 42) / 2.0, pill_w, 42)
	if rdy:
		var pulse := 1.0 + 0.05 * sin(_t * 6.0)
		var pw := pill_w * pulse
		_pill(Rect2(pr.position.x - (pw - pill_w) / 2.0, pr.position.y, pw, 42), "ABHOLEN", MenuUI.GREEN, 22)
	elif done:
		_check(Vector2(pr.position.x + 22, h / 2.0), 14.0)
		draw_string(fb, Vector2(pr.position.x + 50, h / 2.0 + 7), "ABGEHOLT", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(MenuUI.GREEN, 0.75))
	elif swap_hint and _f > 0.5:
		draw_string(fs, Vector2(pr.position.x + 6, h / 2.0 + 7), "□ / R  Tauschen", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, MenuUI.MUTED)
	else:
		var pct := int(round(100.0 * clampf(float(n) / float(target), 0.0, 1.0)))
		draw_string(MenuUI.font("t"), Vector2(pr.position.x + 40, h / 2.0 + 14), "%d%%" % pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(ac, 0.55))


func _bar(r: Rect2, ac: Color) -> void:
	var rad := int(r.size.y / 2.0)
	draw_style_box(MenuUI.box(Color(0, 0, 0, 0.5), rad, 0, Color.TRANSPARENT, 0), r)
	var fw := r.size.x * _shown
	if fw > 2.0:
		draw_style_box(MenuUI.box(ac if state != "claimed" else Color(ac, 0.45), rad, 0, Color.TRANSPARENT, 0), Rect2(r.position, Vector2(fw, r.size.y)))
		var gx := fmod(_t * 0.5, 1.5) - 0.25
		if gx > 0.0 and gx < 1.0 and state == "open":
			var x := r.position.x + gx * fw
			draw_line(Vector2(x, r.position.y), Vector2(x - 5, r.end.y), Color(1, 1, 1, 0.45), 4.0)


func _pill(r: Rect2, txt: String, col: Color, fs: int) -> void:
	var sb := MenuUI.box(col, int(r.size.y / 2.0), 0, Color.TRANSPARENT, 0)
	sb.shadow_color = Color(col, 0.5)
	sb.shadow_size = 10
	draw_style_box(sb, r)
	var f := MenuUI.font("b")
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2(r.position.x + (r.size.x - tw) / 2.0, r.position.y + r.size.y * 0.5 + fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("06210f"))


func _check(c: Vector2, s: float) -> void:
	draw_circle(c, s * 1.3, Color(MenuUI.GREEN, 0.18))
	draw_polyline(PackedVector2Array([c + Vector2(-s * 0.55, 0), c + Vector2(-s * 0.12, s * 0.45), c + Vector2(s * 0.6, -s * 0.45)]), MenuUI.GREEN, 4.0, true)


## Text in einer Zeile, bei Platzmangel kleiner
func _line(f: Font, txt: String, fs: int, at: Vector2, maxw: float, col: Color) -> void:
	var s := fs
	while s > 14 and f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > maxw:
		s -= 1
	draw_string(f, at, txt, HORIZONTAL_ALIGNMENT_LEFT, maxw, s, col)
