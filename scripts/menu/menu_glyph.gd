class_name MenuGlyph
extends Control
## Gezeichnete Symbole für Menüs: Controller-Tasten (PlayStation-Stil oder Tastatur)
## und Piktogramme (Münze, Person, Schloss, Pokal, Schraubenschlüssel …). Vektor, scharf in jeder Größe.

var kind := "ok"
var col := Color.WHITE
var t := 0.0
var spin := false

const PS := {"ok": ["cross", "Enter"], "back": ["circle", "Esc"], "alt": ["square", "R"], "extra": ["triangle", "F"],
	"lb": ["L1", "Q"], "rb": ["R1", "E"], "lt": ["L2", "1"], "rt": ["R2", "3"], "touch": ["touch", "STRG"], "start": ["options", "Tab"],
	"stick": ["stick", "Pfeile"], "rstick": ["rstick", "Maus"]}


static func make(k: String, size: float, c: Color = Color.WHITE) -> MenuGlyph:
	var g := MenuGlyph.new()
	g.kind = k
	g.col = c
	g.custom_minimum_size = Vector2(size, size)
	g.size = Vector2(size, size)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return g


func _process(dt: float) -> void:
	if spin:
		t += dt
		queue_redraw()


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := Vector2(size.x * 0.5, size.y * 0.5)
	var k := kind
	if PS.has(k):
		if MenuUI.pad():
			_pad(PS[k][0], c, s)
		else:
			_key(PS[k][1], s)
		return
	_icon(k, c, s)


# ---------- Controller ----------
func _pad(k: String, c: Vector2, s: float) -> void:
	var r := s * 0.46
	if k in ["cross", "circle", "square", "triangle"]:
		draw_circle(c, r, Color(0.08, 0.1, 0.14, 0.95))
		draw_arc(c, r, 0, TAU, 40, Color(1, 1, 1, 0.25), maxf(1.0, s * 0.04), true)
		var w := maxf(2.0, s * 0.085)
		var q := r * 0.45
		match k:
			"cross":
				var cc := Color("7fb2ff")
				draw_line(c - Vector2(q, q), c + Vector2(q, q), cc, w, true)
				draw_line(c + Vector2(-q, q), c + Vector2(q, -q), cc, w, true)
			"circle":
				draw_arc(c, q * 1.05, 0, TAU, 32, Color("ff6b7d"), w, true)
			"square":
				draw_rect(Rect2(c - Vector2(q, q), Vector2(q, q) * 2.0), Color("f08ad6"), false, w)
			"triangle":
				var p := PackedVector2Array([c + Vector2(0, -q * 1.15), c + Vector2(q * 1.1, q * 0.8), c + Vector2(-q * 1.1, q * 0.8), c + Vector2(0, -q * 1.15)])
				draw_polyline(p, Color("4fe3c1"), w, true)
		return
	if k == "touch":
		var rr := Rect2(c - Vector2(s * 0.48, s * 0.3), Vector2(s * 0.96, s * 0.6))
		draw_style_box(MenuUI.box(Color(0.08, 0.1, 0.14, 0.95), int(s * 0.12), maxi(1, int(s * 0.05)), Color(1, 1, 1, 0.5), 0), rr)
		draw_circle(c, s * 0.06, Color.WHITE)
		return
	if k in ["stick", "rstick"]:
		draw_circle(c, s * 0.44, Color(0.08, 0.1, 0.14, 0.95))
		draw_circle(c, s * 0.26, Color(1, 1, 1, 0.3))
		_text("L" if k == "stick" else "R", c, s * 0.34, Color.WHITE)
		return
	# L1/R1/L2/R2/Options: Kapsel mit Text
	var rr2 := Rect2(Vector2(0, s * 0.16), Vector2(size.x, s * 0.68))
	if k == "options":
		rr2 = Rect2(Vector2(s * 0.1, s * 0.22), Vector2(size.x - s * 0.2, s * 0.56))
	draw_style_box(MenuUI.box(Color(0.08, 0.1, 0.14, 0.95), int(s * 0.18), maxi(1, int(s * 0.04)), Color(1, 1, 1, 0.3), 0), rr2)
	_text("≡" if k == "options" else k, c, s * (0.42 if k == "options" else 0.36), Color.WHITE)


func _key(txt: String, s: float) -> void:
	var f := MenuUI.font("b")
	var fs := int(s * 0.42)
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var w := maxf(s, tw + s * 0.5)
	if custom_minimum_size.x < w:
		custom_minimum_size.x = w
		size.x = w
	var rr := Rect2(Vector2(0, s * 0.08), Vector2(w, s * 0.84))
	draw_style_box(MenuUI.box(Color(0.92, 0.94, 0.97, 0.95), int(s * 0.14), 0, Color.TRANSPARENT, 0), rr)
	draw_rect(Rect2(Vector2(0, s * 0.82), Vector2(w, s * 0.1)), Color(0, 0, 0, 0.25))
	_text(txt, Vector2(w * 0.5, s * 0.47), fs, MenuUI.INK)


func _text(txt: String, c: Vector2, fs: float, cl: Color) -> void:
	var f := MenuUI.font("b")
	var sz := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs))
	draw_string(f, Vector2(c.x - sz.x * 0.5, c.y + fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), cl)


# ---------- Piktogramme ----------
func _icon(k: String, c: Vector2, s: float) -> void:
	var w := maxf(2.0, s * 0.08)
	match k:
		"coin":
			draw_circle(c, s * 0.42, Color("c98a12"))
			draw_circle(c + Vector2(0, -s * 0.03), s * 0.38, MenuUI.GOLD)
			draw_arc(c + Vector2(0, -s * 0.03), s * 0.27, 0, TAU, 32, Color("c98a12"), maxf(1.5, s * 0.06), true)
			_text("C", c + Vector2(0, -s * 0.03), s * 0.4, Color("8a5a00"))
		"person":
			_person(c, s, col)
		"players":
			_person(c + Vector2(s * 0.2, s * 0.02), s * 0.85, Color(col, col.a * 0.6))
			_person(c - Vector2(s * 0.16, 0), s, col)
		"lock":
			draw_arc(c + Vector2(0, -s * 0.08), s * 0.2, PI, TAU, 20, col, w, true)
			draw_line(c + Vector2(-s * 0.2, -s * 0.08), c + Vector2(-s * 0.2, s * 0.02), col, w)
			draw_line(c + Vector2(s * 0.2, -s * 0.08), c + Vector2(s * 0.2, s * 0.02), col, w)
			draw_rect(Rect2(c + Vector2(-s * 0.3, 0), Vector2(s * 0.6, s * 0.4)), col)
		"trophy":
			var g := MenuUI.GOLD if col == Color.WHITE else col
			var cup := PackedVector2Array([c + Vector2(-s * 0.3, -s * 0.38), c + Vector2(s * 0.3, -s * 0.38), c + Vector2(s * 0.24, -s * 0.05), c + Vector2(0, s * 0.1), c + Vector2(-s * 0.24, -s * 0.05)])
			draw_colored_polygon(cup, g)
			draw_arc(c + Vector2(-s * 0.3, -s * 0.22), s * 0.12, PI * 0.5, PI * 1.5, 12, g, w, true)
			draw_arc(c + Vector2(s * 0.3, -s * 0.22), s * 0.12, -PI * 0.5, PI * 0.5, 12, g, w, true)
			draw_rect(Rect2(c + Vector2(-s * 0.05, s * 0.08), Vector2(s * 0.1, s * 0.18)), g)
			draw_rect(Rect2(c + Vector2(-s * 0.2, s * 0.26), Vector2(s * 0.4, s * 0.12)), g)
		"wrench":
			draw_line(c + Vector2(-s * 0.3, s * 0.3), c + Vector2(s * 0.12, -s * 0.12), col, s * 0.13, true)
			draw_arc(c + Vector2(s * 0.2, -s * 0.2), s * 0.17, -PI * 0.95, PI * 0.45, 16, col, s * 0.1, true)
		"gear":
			for i in 8:
				var a := TAU * i / 8.0 + t
				draw_line(c + Vector2.from_angle(a) * s * 0.26, c + Vector2.from_angle(a) * s * 0.44, col, s * 0.14)
			draw_circle(c, s * 0.3, col)
			draw_circle(c, s * 0.13, MenuUI.INK)
		"globe":
			draw_arc(c, s * 0.4, 0, TAU, 36, col, w, true)
			draw_line(c + Vector2(-s * 0.4, 0), c + Vector2(s * 0.4, 0), col, w * 0.8)
			draw_arc(c, s * 0.4, -PI * 0.5, PI * 0.5, 24, col, w * 0.8, true)
			var pts := PackedVector2Array()
			for i in 25:
				var a := -PI * 0.5 + PI * i / 24.0
				pts.append(c + Vector2(cos(a) * s * 0.17, sin(a) * s * 0.4))
			draw_polyline(pts, col, w * 0.8, true)
			var pts2 := PackedVector2Array()
			for i in 25:
				var a := -PI * 0.5 + PI * i / 24.0
				pts2.append(c + Vector2(-cos(a) * s * 0.17, sin(a) * s * 0.4))
			draw_polyline(pts2, col, w * 0.8, true)
		"cart":
			var pp := PackedVector2Array([c + Vector2(-s * 0.42, -s * 0.3), c + Vector2(-s * 0.28, -s * 0.3), c + Vector2(-s * 0.16, s * 0.14), c + Vector2(s * 0.32, s * 0.14), c + Vector2(s * 0.4, -s * 0.18), c + Vector2(-s * 0.24, -s * 0.18)])
			draw_polyline(pp, col, w, true)
			draw_circle(c + Vector2(-s * 0.1, s * 0.3), s * 0.07, col)
			draw_circle(c + Vector2(s * 0.26, s * 0.3), s * 0.07, col)
		"car":
			var body := PackedVector2Array([c + Vector2(-s * 0.45, s * 0.1), c + Vector2(-s * 0.42, -s * 0.05), c + Vector2(-s * 0.2, -s * 0.1), c + Vector2(-s * 0.08, -s * 0.26), c + Vector2(s * 0.2, -s * 0.26), c + Vector2(s * 0.32, -s * 0.08), c + Vector2(s * 0.45, -s * 0.04), c + Vector2(s * 0.45, s * 0.1)])
			draw_colored_polygon(body, col)
			draw_circle(c + Vector2(-s * 0.24, s * 0.12), s * 0.1, MenuUI.INK)
			draw_circle(c + Vector2(s * 0.26, s * 0.12), s * 0.1, MenuUI.INK)
			draw_circle(c + Vector2(-s * 0.24, s * 0.12), s * 0.06, col)
			draw_circle(c + Vector2(s * 0.26, s * 0.12), s * 0.06, col)
		"flag":
			draw_line(c + Vector2(-s * 0.32, -s * 0.4), c + Vector2(-s * 0.32, s * 0.42), col, w)
			var q := s * 0.11
			for yy in 4:
				for xx in 5:
					if (xx + yy) % 2 == 0:
						draw_rect(Rect2(c + Vector2(-s * 0.3 + xx * q, -s * 0.4 + yy * q), Vector2(q, q)), col)
					else:
						draw_rect(Rect2(c + Vector2(-s * 0.3 + xx * q, -s * 0.4 + yy * q), Vector2(q, q)), Color(col, 0.25))
		"box":
			_lootbox(c, s)
		"clock":
			draw_arc(c, s * 0.4, 0, TAU, 32, col, w, true)
			draw_line(c, c + Vector2(0, -s * 0.26), col, w)
			draw_line(c, c + Vector2(s * 0.18, s * 0.08), col, w)
		"bolt":
			var b := PackedVector2Array([c + Vector2(s * 0.06, -s * 0.44), c + Vector2(-s * 0.26, s * 0.06), c + Vector2(-s * 0.02, s * 0.06), c + Vector2(-s * 0.1, s * 0.44), c + Vector2(s * 0.26, -s * 0.08), c + Vector2(s * 0.02, -s * 0.08)])
			draw_colored_polygon(b, col)
		"exit":
			draw_rect(Rect2(c + Vector2(-s * 0.36, -s * 0.38), Vector2(s * 0.42, s * 0.76)), col, false, w)
			draw_line(c + Vector2(-s * 0.06, 0), c + Vector2(s * 0.42, 0), col, w)
			draw_line(c + Vector2(s * 0.42, 0), c + Vector2(s * 0.26, -s * 0.15), col, w)
			draw_line(c + Vector2(s * 0.42, 0), c + Vector2(s * 0.26, s * 0.15), col, w)
		"star":
			var st := PackedVector2Array()
			for i in 10:
				var a := -PI * 0.5 + TAU * i / 10.0
				st.append(c + Vector2.from_angle(a) * s * (0.44 if i % 2 == 0 else 0.19))
			draw_colored_polygon(st, col)
		"play":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.22, -s * 0.32), c + Vector2(s * 0.32, 0), c + Vector2(-s * 0.22, s * 0.32)]), col)
		"keyboard":
			draw_rect(Rect2(c - Vector2(s * 0.45, s * 0.26), Vector2(s * 0.9, s * 0.52)), col, false, w)
			for yy in 3:
				for xx in 6:
					draw_rect(Rect2(c + Vector2(-s * 0.36 + xx * s * 0.125, -s * 0.18 + yy * s * 0.13), Vector2(s * 0.08, s * 0.08)), col)
		"gamepad":
			var gp := MenuUI.box(col, int(s * 0.18), 0, Color.TRANSPARENT, 0)
			draw_style_box(gp, Rect2(c - Vector2(s * 0.44, s * 0.22), Vector2(s * 0.88, s * 0.44)))
			draw_circle(c + Vector2(-s * 0.3, s * 0.18), s * 0.14, col)
			draw_circle(c + Vector2(s * 0.3, s * 0.18), s * 0.14, col)
			draw_line(c + Vector2(-s * 0.28, -s * 0.02), c + Vector2(-s * 0.12, -s * 0.02), MenuUI.INK, s * 0.05)
			draw_line(c + Vector2(-s * 0.2, -s * 0.1), c + Vector2(-s * 0.2, s * 0.06), MenuUI.INK, s * 0.05)
			draw_circle(c + Vector2(s * 0.2, -s * 0.04), s * 0.04, MenuUI.INK)
			draw_circle(c + Vector2(s * 0.12, s * 0.04), s * 0.04, MenuUI.INK)
		"plus":
			draw_line(c + Vector2(-s * 0.3, 0), c + Vector2(s * 0.3, 0), col, w * 1.2)
			draw_line(c + Vector2(0, -s * 0.3), c + Vector2(0, s * 0.3), col, w * 1.2)
		"check":
			draw_polyline(PackedVector2Array([c + Vector2(-s * 0.3, 0), c + Vector2(-s * 0.08, s * 0.24), c + Vector2(s * 0.34, -s * 0.24)]), col, w * 1.3, true)
		"search":
			draw_arc(c + Vector2(-s * 0.06, -s * 0.06), s * 0.26, 0, TAU, 28, col, w, true)
			draw_line(c + Vector2(s * 0.13, s * 0.13), c + Vector2(s * 0.38, s * 0.38), col, w * 1.3)
		"bracket":
			for i in 4:
				draw_line(c + Vector2(-s * 0.42, -s * 0.36 + i * s * 0.24), c + Vector2(-s * 0.18, -s * 0.36 + i * s * 0.24), col, w)
			draw_line(c + Vector2(-s * 0.18, -s * 0.36), c + Vector2(-s * 0.18, -s * 0.12), col, w)
			draw_line(c + Vector2(-s * 0.18, s * 0.12), c + Vector2(-s * 0.18, s * 0.36), col, w)
			draw_line(c + Vector2(-s * 0.18, -s * 0.24), c + Vector2(s * 0.08, -s * 0.24), col, w)
			draw_line(c + Vector2(-s * 0.18, s * 0.24), c + Vector2(s * 0.08, s * 0.24), col, w)
			draw_line(c + Vector2(s * 0.08, -s * 0.24), c + Vector2(s * 0.08, s * 0.24), col, w)
			draw_line(c + Vector2(s * 0.08, 0), c + Vector2(s * 0.42, 0), col, w)
		"ranked":
			var sh := PackedVector2Array([c + Vector2(0, -s * 0.44), c + Vector2(s * 0.36, -s * 0.28), c + Vector2(s * 0.3, s * 0.14), c + Vector2(0, s * 0.44), c + Vector2(-s * 0.3, s * 0.14), c + Vector2(-s * 0.36, -s * 0.28)])
			draw_colored_polygon(sh, col)
			var st2 := PackedVector2Array()
			for i in 10:
				var a := -PI * 0.5 + TAU * i / 10.0
				st2.append(c + Vector2(0, -s * 0.02) + Vector2.from_angle(a) * s * (0.2 if i % 2 == 0 else 0.09))
			draw_colored_polygon(st2, MenuUI.INK)
		_:
			draw_circle(c, s * 0.2, col)


func _person(c: Vector2, s: float, cl: Color) -> void:
	draw_circle(c + Vector2(0, -s * 0.2), s * 0.17, cl)
	var body := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		body.append(c + Vector2(cos(a) * s * 0.32, s * 0.42 + sin(a) * s * 0.38))
	draw_colored_polygon(body, cl)


func _lootbox(c: Vector2, s: float) -> void:
	var base := Color("2a3342")
	var lid := Color("3b475b")
	var glow := col if col != Color.WHITE else MenuUI.ORANGE
	draw_rect(Rect2(c + Vector2(-s * 0.4, -s * 0.06), Vector2(s * 0.8, s * 0.42)), base)
	draw_rect(Rect2(c + Vector2(-s * 0.44, -s * 0.28), Vector2(s * 0.88, s * 0.2)), lid)
	draw_rect(Rect2(c + Vector2(-s * 0.44, -s * 0.1), Vector2(s * 0.88, s * 0.05)), glow)
	draw_rect(Rect2(c + Vector2(-s * 0.06, -s * 0.24), Vector2(s * 0.12, s * 0.3)), glow)
	draw_rect(Rect2(c + Vector2(-s * 0.4, s * 0.3), Vector2(s * 0.8, s * 0.06)), Color(0, 0, 0, 0.3))
