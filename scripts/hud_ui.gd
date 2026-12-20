class_name HudUI
## Bausteine fürs Renn-HUD im Stil des Hauptmenüs (Dennis 19.12.: "deutlich professioneller und moderner"):
## schräge Glasflächen mit Orange-Kante, Racing-Schrift, Segmentbalken, Tacho, Einblend-Banner,
## Belohnungskarten mit Lichtstrahlen und Konfetti. Farben und Schriften kommen aus MenuUI.

const GLASS := Color(0.03, 0.045, 0.075, 0.80)
const GLASS_HI := Color(0.10, 0.13, 0.19, 0.80)
const PLACE_COLS := [Color("ffc93c"), Color("d8e1ea"), Color("d0894a")]
const RARITY_COLS := [Color("9fb3c8"), Color("3fb4ff"), Color("b35bff"), Color("ffc93c")]


static func lbl(txt: String, size: int, col: Color = MenuUI.TEXT, kind: String = "b", outline: int = 0) -> Label:
	var l := MenuUI.lbl(txt, size, col, kind)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.04, 0.9))
	return l


## Zahl im Logo-Stil (Verlauf), z. B. Platz oder Tempo
static func big(txt: String, size: int, blue: bool = false) -> Label:
	var l := MenuUI.title(txt, size, blue)
	l.material.set_shader_parameter("width", size * 4.0)
	return l


static func place_col(p: int) -> Color:
	return PLACE_COLS[p - 1] if p >= 1 and p <= 3 else MenuUI.TEXT


# ---------------------------------------------------------------------------------------------
## Schräge Glasfläche (Parallelogramm) mit Akzentkante links, optional gespiegelt (für rechts)
class Skew extends Control:
	var col := GLASS
	var accent := MenuUI.ORANGE
	var sk := 16.0
	var edge := 6.0
	var mirror := false
	var flash := 0.0          # kurzes Aufleuchten (Überholen, Gadget)
	var flash_col := Color.WHITE
	var pulse := 0.0          # Dauerpulsieren 0..1 (Warnung)
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		if flash > 0.0 or pulse > 0.0:
			flash = maxf(0.0, flash - dt * 2.2)
			queue_redraw()

	func _poly(x0: float, x1: float) -> PackedVector2Array:
		var h := size.y
		if mirror:
			return PackedVector2Array([Vector2(x0, 0), Vector2(x1 - sk, 0), Vector2(x1, h), Vector2(x0 + sk, h)])
		return PackedVector2Array([Vector2(x0 + sk, 0), Vector2(x1, 0), Vector2(x1 - sk, h), Vector2(x0, h)])

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_colored_polygon(_poly(0, w), col)
		# heller Verlauf oben (Glas)
		var top := _poly(0, w)
		var cols := PackedColorArray([Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)])
		draw_polygon(top, cols)
		# Akzentkante
		var a := accent
		if pulse > 0.0:
			a = a.lerp(Color.WHITE, (0.5 + 0.5 * sin(_t * 9.0)) * pulse * 0.6)
		if mirror:
			draw_colored_polygon(PackedVector2Array([Vector2(w - sk - edge, 0), Vector2(w - sk, 0), Vector2(w, h), Vector2(w - edge, h)]), a)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(sk, 0), Vector2(sk + edge, 0), Vector2(edge, h), Vector2(0, h)]), a)
		# feine Linie oben
		var p := _poly(0, w)
		draw_line(p[0], p[1], Color(1, 1, 1, 0.12), 1.0)
		if flash > 0.0:
			draw_colored_polygon(_poly(0, w), Color(flash_col, flash * 0.45))
		if pulse > 0.0:
			draw_colored_polygon(_poly(0, w), Color(accent, (0.5 + 0.5 * sin(_t * 9.0)) * pulse * 0.16))


# ---------------------------------------------------------------------------------------------
## Segmentbalken (Sprit, Schaden): 20 schräge Segmente, Verlauf, Warnung blinkt
class Bar extends Control:
	var value := 100.0
	var col := MenuUI.GREEN
	var col2 := Color("b6ff5a")
	var warn := false
	var segs := 20
	var _t := 0.0
	var _shown := 100.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		_shown = lerpf(_shown, value, minf(1.0, dt * 8.0))
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var gap := 3.0
		var sw := (w - gap * (segs - 1)) / segs
		var sk := h * 0.45
		var fill := _shown / 100.0 * segs
		var blink := 0.5 + 0.5 * sin(_t * 10.0)
		for i in segs:
			var x := i * (sw + gap)
			var poly := PackedVector2Array([Vector2(x + sk, 0), Vector2(x + sw + sk * 0.0 + sk, 0), Vector2(x + sw, h), Vector2(x, h)])
			poly[1] = Vector2(x + sw + sk, 0)
			poly[2] = Vector2(x + sw, h)
			draw_colored_polygon(poly, Color(1, 1, 1, 0.08))
			var f := clampf(fill - i, 0.0, 1.0)
			if f <= 0.0:
				continue
			var c := col.lerp(col2, float(i) / segs)
			if warn:
				c = c.lerp(Color.WHITE, blink * 0.45)
			c.a = 0.35 + 0.65 * f
			draw_colored_polygon(poly, c)


# ---------------------------------------------------------------------------------------------
## Tacho: Bogen mit Verlauf, Teilstriche, große Zahl. Blauer Schimmer beim Boost.
class Speedo extends Control:
	var kmh := 0.0
	var max_kmh := 240.0
	var boost := 0.0
	var _shown := 0.0
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		_shown = lerpf(_shown, kmh, minf(1.0, dt * 10.0))
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0 + Vector2(0, 10)
		var r := minf(size.x, size.y) * 0.42
		var a0 := deg_to_rad(140.0)
		var a1 := deg_to_rad(400.0)
		# Hintergrundscheibe
		draw_circle(c, r + 26.0, Color(0.02, 0.03, 0.06, 0.72))
		draw_arc(c, r + 26.0, 0, TAU, 72, Color(1, 1, 1, 0.08), 2.0, true)
		draw_arc(c, r, a0, a1, 64, Color(1, 1, 1, 0.10), 16.0, true)
		var f := clampf(_shown / max_kmh, 0.0, 1.0)
		var steps := 40
		for i in steps:
			var t0 := float(i) / steps
			if t0 >= f:
				break
			var t1 := minf(float(i + 1) / steps, f)
			var col := MenuUI.ORANGE_HI.lerp(MenuUI.RED, t0)
			if boost > 0.0:
				col = col.lerp(MenuUI.BLUE_HI, 0.5 + 0.3 * sin(_t * 14.0))
			draw_arc(c, r, lerpf(a0, a1, t0), lerpf(a0, a1, t1) + 0.01, 4, col, 16.0, true)
		# Teilstriche
		for i in 13:
			var a := lerpf(a0, a1, i / 12.0)
			var big := i % 2 == 0
			var p1 := c + Vector2(cos(a), sin(a)) * (r - 14.0)
			var p2 := c + Vector2(cos(a), sin(a)) * (r - (26.0 if big else 20.0))
			draw_line(p1, p2, Color(1, 1, 1, 0.55 if big else 0.25), 2.0 if big else 1.0, true)
		# Spitze
		var an := lerpf(a0, a1, f)
		draw_circle(c + Vector2(cos(an), sin(an)) * r, 9.0, Color.WHITE)
		draw_circle(c + Vector2(cos(an), sin(an)) * r, 5.0, MenuUI.ORANGE)
		# Zahl
		var ft := MenuUI.font("t")
		var txt := str(roundi(_shown))
		var fs := int(r * 0.78)
		var tw := ft.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(ft, c + Vector2(-tw / 2.0, fs * 0.28), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0, 0, 0, 0.6))
		draw_string(ft, c + Vector2(-tw / 2.0, fs * 0.28), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		var fb := MenuUI.font("b")
		var u := "KM/H" if boost <= 0.0 else "BOOST"
		var uw := fb.get_string_size(u, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(fb, c + Vector2(-uw / 2.0, fs * 0.28 + 30.0), u, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, MenuUI.BLUE_HI if boost > 0.0 else MenuUI.MUTED)


# ---------------------------------------------------------------------------------------------
## Runden-Kästchen unter der Rundenzahl
class Pips extends Control:
	var total := 3
	var cur := 1
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		if total <= 0:
			return
		var gap := 4.0
		var w := minf(28.0, (size.x - gap * (total - 1)) / total)
		var h := size.y
		for i in total:
			var x := i * (w + gap)
			var poly := PackedVector2Array([Vector2(x + 4, 0), Vector2(x + w + 4, 0), Vector2(x + w, h), Vector2(x, h)])
			var c := Color(1, 1, 1, 0.14)
			if i < cur - 1:
				c = MenuUI.ORANGE
			elif i == cur - 1:
				c = MenuUI.ORANGE_HI.lerp(Color.WHITE, 0.35 + 0.35 * sin(_t * 6.0))
			draw_colored_polygon(poly, c)


# ---------------------------------------------------------------------------------------------
## Einblendung quer über den Bildschirm ("LETZTE RUNDE", "ZIEL!"): Streifen fährt rein, Text springt auf
class Banner extends Control:
	var strip: Skew
	var main_l: Label
	var sub_l: Label
	var tw: Tween

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		strip = Skew.new()
		strip.sk = 40.0
		strip.edge = 14.0
		strip.col = Color(0.03, 0.04, 0.07, 0.86)
		add_child(strip)
		main_l = HudUI.big("", 110)
		main_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(main_l)
		sub_l = HudUI.lbl("", 28, MenuUI.TEXT, "b", 6)
		sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(sub_l)
		visible = false

	func show_text(txt: String, sub: String = "", accent: Color = MenuUI.ORANGE, hold: float = 1.4, y_frac: float = 0.30) -> void:
		var W := size.x
		var H := size.y
		main_l.text = txt
		sub_l.text = sub
		strip.accent = accent
		var sh := 180.0 if sub != "" else 150.0
		strip.size = Vector2(W * 0.62, sh)
		var y := H * y_frac
		strip.position = Vector2(-W * 0.7, y)
		main_l.size = Vector2(W, 130)
		main_l.position = Vector2(0, y + 12)
		main_l.pivot_offset = main_l.size / 2.0
		sub_l.size = Vector2(W, 40)
		sub_l.position = Vector2(0, y + 126)
		visible = true
		modulate.a = 1.0
		main_l.scale = Vector2(1.6, 1.6)
		main_l.modulate.a = 0.0
		sub_l.modulate.a = 0.0
		if tw != null and tw.is_valid():
			tw.kill()
		tw = create_tween()
		tw.tween_property(strip, "position:x", W * 0.19, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(main_l, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.08)
		tw.parallel().tween_property(main_l, "modulate:a", 1.0, 0.15).set_delay(0.08)
		tw.parallel().tween_property(sub_l, "modulate:a", 1.0, 0.2).set_delay(0.2)
		tw.tween_callback(func() -> void: MenuUI.sweep(main_l, 0.6))
		tw.tween_interval(hold)
		tw.tween_property(strip, "position:x", W * 1.1, 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(self, "modulate:a", 0.0, 0.3)
		tw.tween_callback(func() -> void: visible = false)


# ---------------------------------------------------------------------------------------------
## Konfetti und Funken (2D), z. B. beim Aufdecken einer Belohnung
static func burst(parent: Node, at: Vector2, col: Color, amount: int = 70) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 1.6
	p.spread = 180.0
	p.direction = Vector2(0, -1)
	p.initial_velocity_min = 260.0
	p.initial_velocity_max = 720.0
	p.gravity = Vector2(0, 900)
	p.damping_min = 40.0
	p.damping_max = 120.0
	p.angular_velocity_min = -720.0
	p.angular_velocity_max = 720.0
	p.scale_amount_min = 5.0
	p.scale_amount_max = 11.0
	var g := Gradient.new()
	g.set_color(0, col.lightened(0.3))
	g.set_color(1, Color(col, 0.0))
	p.color_ramp = g
	var hue := Gradient.new()
	hue.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	hue.colors = PackedColorArray([col, Color.WHITE, MenuUI.ORANGE_HI, col.lightened(0.4)])
	p.color_initial_ramp = hue
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Lichtstrahlen (Shader aus dem Shop)
static func rays(col: Color, strength: float = 0.4) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ui_rays.gdshader")
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("center", Vector2(0.5, 0.5))
	r.material = m
	return r


# ---------------------------------------------------------------------------------------------
## Belohnungskarte: Rückseite dreht sich um, Vorderseite mit Symbol, Wert und Seltenheits-Leuchten
class RewardCard extends Control:
	var kind := "credits"
	var head := ""
	var value := ""
	var caption := ""
	var col := MenuUI.GOLD
	var sym_col := MenuUI.RED   # Fahrzeug-/Skin-Symbol
	var open := 0.0          # 0 = Rückseite, 1 = aufgedeckt
	var count_to := 0        # Credits zählen hoch
	var counted := 0.0
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		if open >= 1.0 and count_to > 0 and counted < count_to:
			counted = minf(float(count_to), counted + maxf(8.0, count_to * 1.4) * dt)
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var r := Rect2(Vector2.ZERO, size)
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(22)
		sb.anti_aliasing = true
		if open > 0.5:
			# weiches Leuchten in Kartenfarbe, pulsiert leicht
			sb.shadow_color = Color(col, 0.42 + 0.12 * sin(_t * 3.0))
			sb.shadow_size = 34
		if open < 0.5:
			# Rückseite: dunkel mit Fieber-Streifen und Fragezeichen
			sb.bg_color = Color(0.06, 0.08, 0.13, 0.98)
			sb.set_border_width_all(3)
			sb.border_color = Color(col, 0.7)
			draw_style_box(sb, r)
			for i in 7:
				var y := h * 0.18 + i * 46.0
				draw_line(Vector2(20, y + 40), Vector2(w - 20, y - 10), Color(col, 0.08), 14.0)
			var ft := MenuUI.font("t")
			var q := "?"
			var qs := int(h * 0.42)
			var qw := ft.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, qs).x
			draw_string(ft, Vector2((w - qw) / 2.0, h * 0.62), q, HORIZONTAL_ALIGNMENT_LEFT, -1, qs, Color(col, 0.9 + 0.1 * sin(_t * 5.0)))
			return
		sb.bg_color = Color(0.05, 0.07, 0.11, 0.97)
		sb.set_border_width_all(3)
		sb.border_color = col
		draw_style_box(sb, r)
		# farbiger Kopf mit Verlauf
		var hh := h * 0.52
		var top := StyleBoxFlat.new()
		top.set_corner_radius_all(20)
		top.corner_radius_bottom_left = 0
		top.corner_radius_bottom_right = 0
		top.bg_color = Color(col.darkened(0.55), 0.95)
		top.anti_aliasing = true
		draw_style_box(top, Rect2(3, 3, w - 6, hh))
		# Strahlen im Kopf
		var c := Vector2(w / 2.0, hh * 0.55)
		for i in 10:
			var a := _t * 0.5 + i * TAU / 10.0
			var p1 := c
			var p2 := c + Vector2(cos(a - 0.11), sin(a - 0.11)) * w * 0.7
			var p3 := c + Vector2(cos(a + 0.11), sin(a + 0.11)) * w * 0.7
			var tri := PackedVector2Array([p1, p2, p3])
			for k in 3:
				tri[k] = Vector2(clampf(tri[k].x, 4, w - 4), clampf(tri[k].y, 4, hh))
			draw_colored_polygon(tri, Color(col, 0.13))
		_symbol(c, hh * 0.34)
		# Texte
		var fb := MenuUI.font("b")
		var ft := MenuUI.font("t")
		_center(fb, head, 20, Vector2(w / 2.0, 34), Color(1, 1, 1, 0.75))
		var vt := value
		if count_to > 0:
			vt = "+" + MenuUI.num(int(counted))
		var vs := 54 if vt.length() <= 10 else (40 if vt.length() <= 16 else 30)
		_center(ft, vt, vs, Vector2(w / 2.0, hh + 30 + vs * 0.9), col.lightened(0.25))
		var cs := 22
		var lines := _wrap(caption, MenuUI.font("s"), cs, w - 40)
		for i in lines.size():
			_center(MenuUI.font("s"), lines[i], cs, Vector2(w / 2.0, hh + 70 + vs + i * 30), MenuUI.TEXT)

	func _center(f: Font, txt: String, fs: int, at: Vector2, c: Color) -> void:
		var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(at.x - tw / 2.0, at.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

	func _wrap(txt: String, f: Font, fs: int, maxw: float) -> Array:
		var out := []
		var line := ""
		for wd in txt.split(" "):
			var t := wd if line == "" else line + " " + wd
			if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > maxw and line != "":
				out.append(line)
				line = wd
			else:
				line = t
		if line != "":
			out.append(line)
		return out.slice(0, 3)

	## Symbol je Belohnung: Münze, Kiste, Pokal (Titel), Auto, Pinsel (Skin), Stern (Story)
	func _symbol(c: Vector2, s: float) -> void:
		var bob := sin(_t * 2.6) * 4.0
		c.y += bob
		match kind:
			"credits":
				draw_circle(c, s, Color("b8860b"))
				draw_circle(c, s * 0.86, Color("ffc93c"))
				draw_arc(c, s * 0.68, 0, TAU, 48, Color("b8860b"), 4.0, true)
				var ft := MenuUI.font("t")
				_center(ft, "C", int(s * 1.1), c + Vector2(0, s * 0.38), Color("8a5a00"))
				var sh := fmod(_t * 0.7, 1.6) - 0.3
				if sh > 0.0 and sh < 1.0:
					var x := c.x - s + sh * 2.0 * s
					draw_line(Vector2(x - 10, c.y - s * 0.7), Vector2(x + 10, c.y + s * 0.7), Color(1, 1, 1, 0.6), 8.0)
			"box":
				var bw := s * 2.0
				var bh := s * 1.4
				var body := Rect2(c.x - bw / 2.0, c.y - bh * 0.25, bw, bh)
				draw_rect(body, Color("7a3cff"))
				draw_rect(Rect2(c.x - s * 0.17, body.position.y, s * 0.34, bh), MenuUI.GOLD)
				var lid_y := body.position.y - s * 0.38 - (4.0 + 4.0 * sin(_t * 5.0))
				draw_rect(Rect2(c.x - bw / 2.0 - 8, lid_y, bw + 16, s * 0.38), Color("9a63ff"))
				draw_rect(Rect2(c.x - s * 0.17, lid_y, s * 0.34, s * 0.38), MenuUI.GOLD)
				draw_circle(Vector2(c.x - s * 0.28, lid_y - 8), s * 0.22, MenuUI.GOLD)
				draw_circle(Vector2(c.x + s * 0.28, lid_y - 8), s * 0.22, MenuUI.GOLD)
				for i in 6:
					var a := i * 1.05 + _t * 2.0
					var q := Vector2(c.x, lid_y) + Vector2(cos(a), -absf(sin(a))) * (s * 0.6 + fmod(_t * 60.0 + i * 20.0, s))
					draw_circle(q, 3.0, Color(1, 1, 1, 0.8))
			"titel":
				var cup := PackedVector2Array([c + Vector2(-s * 0.8, -s * 0.8), c + Vector2(s * 0.8, -s * 0.8), c + Vector2(s * 0.55, s * 0.1), c + Vector2(-s * 0.55, s * 0.1)])
				draw_colored_polygon(cup, MenuUI.GOLD)
				draw_arc(c + Vector2(-s * 0.8, -s * 0.45), s * 0.32, PI * 0.5, PI * 1.5, 16, MenuUI.GOLD, 7.0, true)
				draw_arc(c + Vector2(s * 0.8, -s * 0.45), s * 0.32, -PI * 0.5, PI * 0.5, 16, MenuUI.GOLD, 7.0, true)
				draw_rect(Rect2(c.x - s * 0.12, c.y + s * 0.1, s * 0.24, s * 0.45), MenuUI.GOLD.darkened(0.2))
				draw_rect(Rect2(c.x - s * 0.5, c.y + s * 0.55, s, s * 0.22), MenuUI.GOLD.darkened(0.3))
			"xp":
				# Blitz in einem Kreis
				draw_circle(c, s, Color("6a2a08"))
				draw_arc(c, s * 0.92, 0, TAU, 48, Color("ff8a2f"), 6.0, true)
				var bolt := PackedVector2Array([c + Vector2(s * 0.12, -s * 0.78), c + Vector2(-s * 0.42, s * 0.12), c + Vector2(-s * 0.02, s * 0.12),
					c + Vector2(-s * 0.16, s * 0.78), c + Vector2(s * 0.42, -s * 0.14), c + Vector2(s * 0.02, -s * 0.14)])
				draw_colored_polygon(bolt, MenuUI.GOLD)
			"level":
				var hex := PackedVector2Array()
				for i in 6:
					var a := PI / 6.0 + i * TAU / 6.0
					hex.append(c + Vector2(cos(a), sin(a)) * s * (1.0 + 0.06 * sin(_t * 4.0)))
				draw_colored_polygon(hex, MenuUI.GOLD)
				var hx2 := PackedVector2Array()
				for i in 6:
					var a := PI / 6.0 + i * TAU / 6.0
					hx2.append(c + Vector2(cos(a), sin(a)) * s * 0.8)
				draw_colored_polygon(hx2, Color("2a1a04"))
				var arrow := PackedVector2Array([c + Vector2(0, -s * 0.55), c + Vector2(s * 0.45, -s * 0.05), c + Vector2(s * 0.16, -s * 0.05),
					c + Vector2(s * 0.16, s * 0.5), c + Vector2(-s * 0.16, s * 0.5), c + Vector2(-s * 0.16, -s * 0.05), c + Vector2(-s * 0.45, -s * 0.05)])
				draw_colored_polygon(arrow, MenuUI.GOLD)
			"aufgabe":
				draw_circle(c, s, Color("0f3a22"))
				draw_arc(c, s * 0.92, -PI / 2.0, -PI / 2.0 + TAU * clampf(_t * 1.5, 0.0, 1.0), 48, MenuUI.GREEN, 7.0, true)
				draw_polyline(PackedVector2Array([c + Vector2(-s * 0.45, 0), c + Vector2(-s * 0.1, s * 0.38), c + Vector2(s * 0.5, -s * 0.36)]), MenuUI.GREEN, 10.0, true)
			"veh", "skin":
				var body2 := PackedVector2Array([c + Vector2(-s, s * 0.2), c + Vector2(-s * 0.85, -s * 0.15), c + Vector2(-s * 0.35, -s * 0.2), c + Vector2(-s * 0.1, -s * 0.55),
					c + Vector2(s * 0.5, -s * 0.55), c + Vector2(s * 0.8, -s * 0.15), c + Vector2(s, -s * 0.05), c + Vector2(s, s * 0.2)])
				draw_colored_polygon(body2, sym_col)
				draw_polyline(body2, Color(1, 1, 1, 0.35), 2.0, true)
				# Glanz läuft über den Lack
				var gx := fmod(_t * 0.8, 1.8) - 0.4
				if gx > 0.0 and gx < 1.0:
					var x := c.x - s + gx * 2.0 * s
					draw_line(Vector2(x - 6, c.y - s * 0.5), Vector2(x + 6, c.y + s * 0.15), Color(1, 1, 1, 0.5), 6.0)
				draw_circle(c + Vector2(-s * 0.55, s * 0.25), s * 0.24, Color("1a1d24"))
				draw_circle(c + Vector2(s * 0.55, s * 0.25), s * 0.24, Color("1a1d24"))
				draw_circle(c + Vector2(-s * 0.55, s * 0.25), s * 0.1, Color("c9d1da"))
				draw_circle(c + Vector2(s * 0.55, s * 0.25), s * 0.1, Color("c9d1da"))
			_:
				var pts := PackedVector2Array()
				for i in 10:
					var a := -PI / 2.0 + i * TAU / 10.0 + _t * 0.4
					pts.append(c + Vector2(cos(a), sin(a)) * (s if i % 2 == 0 else s * 0.45))
				draw_colored_polygon(pts, col)
