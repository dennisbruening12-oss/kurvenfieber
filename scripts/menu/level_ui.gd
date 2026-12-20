class_name LevelUI
extends RefCounted
## Anzeige-Bausteine für Level/XP: Level-Abzeichen (Sechseck mit Zahl) und XP-Leiste mit Glanz.
## Genutzt in der Kopfzeile des Menüs, im Ergebnis nach dem Rennen und auf der Seite Herausforderungen.


## Sechseckiges Abzeichen mit Levelzahl, leuchtet kurz auf bei pulse()
class Badge extends Control:
	var level := 1
	var col := MenuUI.ORANGE
	var _t := 0.0
	var _pulse := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_level(l: int, animate: bool = false) -> void:
		if animate and l != level:
			_pulse = 1.0
		level = l
		queue_redraw()

	func pulse() -> void:
		_pulse = 1.0

	func _process(dt: float) -> void:
		_t += dt
		if _pulse > 0.0:
			_pulse = maxf(0.0, _pulse - dt * 1.2)
			queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) * 0.5 * (1.0 + 0.15 * _pulse)
		var pts := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 6:
			var a := PI / 6.0 + i * TAU / 6.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
			inner.append(c + Vector2(cos(a), sin(a)) * r * 0.8)
		if _pulse > 0.0:
			draw_circle(c, r * 1.4, Color(MenuUI.GOLD, 0.35 * _pulse))
		draw_colored_polygon(pts, col.lightened(0.15))
		draw_colored_polygon(inner, Color("140c06"))
		var lp := inner.duplicate()
		lp.append(inner[0])
		draw_polyline(lp, Color(col, 0.8), 2.0, true)
		var f := MenuUI.font("t")
		var txt := str(level)
		var fs := int(r * (0.95 if txt.length() <= 2 else 0.72))
		var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(c.x - tw / 2.0, c.y + fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, MenuUI.TEXT)


## XP-Leiste: Füllung mit Verlauf, wandernder Glanz, optional animiert von a nach b (mit Überlauf bei Level-Up)
class Bar extends Control:
	var frac := 0.0
	var col_a := MenuUI.ORANGE
	var col_b := MenuUI.GOLD
	var _t := 0.0
	var _from := 0.0
	var _to := 0.0
	var _laps := 0          # wie oft die Leiste beim Animieren voll läuft (Level-Ups)
	var _el := 0.0
	var _run := false
	var _floor := 0
	var dur := 1.4
	signal wrapped          # Leiste ist einmal voll gelaufen (Level-Up)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func animate(a: float, b: float, laps: int = 0, delay: float = 0.3) -> void:
		_from = a
		_to = b
		_laps = laps
		_el = -delay
		_run = true
		_floor = 0
		frac = a

	func _process(dt: float) -> void:
		_t += dt
		if _run:
			_el += dt
			var k := clampf(_el / dur, 0.0, 1.0)
			k = 1.0 - pow(1.0 - k, 3.0)
			var v := _from + (float(_laps) + _to - _from) * k
			if int(floor(v)) > _floor:
				_floor = int(floor(v))
				wrapped.emit()
			frac = v - floor(v)
			if k >= 1.0:
				frac = _to
				_run = false
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var rad := int(size.y / 2.0)
		draw_style_box(MenuUI.box(Color(0, 0, 0, 0.45), rad, 1, Color(1, 1, 1, 0.12), 0), r)
		var w := maxf(0.0, (size.x - 4.0) * clampf(frac, 0.0, 1.0))
		if w > 2.0:
			var fill := Rect2(2, 2, w, size.y - 4)
			var sb := MenuUI.box(col_a, rad - 2, 0, Color.TRANSPARENT, 0)
			draw_style_box(sb, fill)
			# heller Verlauf oben
			draw_rect(Rect2(fill.position + Vector2(rad * 0.5, 0), Vector2(maxf(0.0, w - rad), fill.size.y * 0.42)), Color(col_b, 0.45))
			var gx := fmod(_t * 0.45, 1.6) - 0.3
			if gx > 0.0 and gx < 1.0:
				var x := 2.0 + gx * w
				draw_line(Vector2(x, 3), Vector2(x - 8, size.y - 3), Color(1, 1, 1, 0.55), 5.0)


static func badge(l: int, s: float) -> Badge:
	var b := Badge.new()
	b.level = l
	b.custom_minimum_size = Vector2(s, s)
	b.size = Vector2(s, s)
	return b


static func bar(w: float, h: float, f: float) -> Bar:
	var b := Bar.new()
	b.custom_minimum_size = Vector2(w, h)
	b.size = Vector2(w, h)
	b.frac = f
	return b


## Daily-Truhe: 5 Felder füllen sich, am Ende die Truhe. Bereit = hüpft und leuchtet, geöffnet = Deckel offen.
class ChestTrack extends Control:
	var count := 0
	var total := 5
	var is_ready := false
	var opened := false
	var _t := 0.0
	var _shown := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		_shown = move_toward(_shown, float(count), dt * 3.0)
		queue_redraw()

	func _draw() -> void:
		var h := size.y
		var cs := h            # Truhe quadratisch rechts
		var gap := 8.0
		var sw := (size.x - cs - 18.0 - gap * (total - 1)) / float(total)
		var sh := h * 0.34
		var y := (h - sh) / 2.0
		for i in total:
			var r := Rect2(i * (sw + gap), y, sw, sh)
			var skew := sh * 0.35
			var bg := PackedVector2Array([r.position + Vector2(skew, 0), Vector2(r.end.x, r.position.y), Vector2(r.end.x - skew, r.end.y), Vector2(r.position.x, r.end.y)])
			draw_colored_polygon(bg, Color(1, 1, 1, 0.08))
			var f := clampf(_shown - i, 0.0, 1.0)
			if f > 0.0:
				var fx := r.position.x + r.size.x * f
				var fg := PackedVector2Array([r.position + Vector2(skew, 0), Vector2(fx, r.position.y), Vector2(fx - skew, r.end.y), Vector2(r.position.x, r.end.y)])
				draw_colored_polygon(fg, MenuUI.GOLD if is_ready or opened else MenuUI.ORANGE)
		# Truhe
		var c := Vector2(size.x - cs / 2.0, h / 2.0)
		var s := cs * 0.36
		if is_ready:
			c.y -= absf(sin(_t * 5.0)) * 6.0
			draw_circle(c, s * 1.7, Color(MenuUI.GOLD, 0.16 + 0.1 * sin(_t * 6.0)))
		var bw := s * 2.0
		var bh := s * 1.3
		var body := Rect2(c.x - bw / 2.0, c.y - bh * 0.2, bw, bh)
		var dim := 1.0 if is_ready or opened or count >= total else 0.55
		draw_rect(body, Color(Color("7a3cff"), dim))
		draw_rect(Rect2(c.x - s * 0.17, body.position.y, s * 0.34, bh), Color(MenuUI.GOLD, dim))
		var lid_y := body.position.y - s * 0.42
		if opened:
			draw_colored_polygon(PackedVector2Array([Vector2(body.position.x - 6, body.position.y), Vector2(body.end.x + 6, body.position.y),
				Vector2(body.end.x + 2, lid_y - s * 0.5), Vector2(body.position.x - 2, lid_y - s * 0.5)]), Color("9a63ff"))
			var cc := c + Vector2(0, bh * 0.3)
			draw_polyline(PackedVector2Array([cc + Vector2(-s * 0.3, 0), cc + Vector2(-s * 0.06, s * 0.25), cc + Vector2(s * 0.34, -s * 0.25)]), MenuUI.GREEN, 4.0, true)
		else:
			if is_ready:
				lid_y -= 3.0 + 3.0 * sin(_t * 9.0)
			draw_rect(Rect2(body.position.x - 6, lid_y, bw + 12, s * 0.42), Color(Color("9a63ff"), dim))
			draw_rect(Rect2(c.x - s * 0.17, lid_y, s * 0.34, s * 0.42), Color(MenuUI.GOLD, dim))
		if is_ready:
			for i in 6:
				var a := i * 1.05 + _t * 2.0
				var q := Vector2(c.x, lid_y) + Vector2(cos(a), -absf(sin(a))) * (s * 0.6 + fmod(_t * 50.0 + i * 18.0, s))
				draw_circle(q, 2.5, Color(1, 1, 1, 0.85))


static func chest(w: float, h: float) -> ChestTrack:
	var c := ChestTrack.new()
	c.custom_minimum_size = Vector2(w, h)
	c.size = Vector2(w, h)
	return c
