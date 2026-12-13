class_name MenuEntry
extends Button
## Großer Menüeintrag (Hauptmenü-Liste): schräge Leiste, Nummer, Titel in Rennschrift,
## Untertitel. Fokus: Leiste füllt sich mit dem Orange-Verlauf, Eintrag rückt nach rechts.

var idx := 1
var ttl := ""
var sub := ""
var glyph_kind := ""
var f := 0.0
var accent := MenuUI.ORANGE


static func make(i: int, title: String, subtitle: String = "", icon: String = "", w: float = 560.0, h: float = 74.0) -> MenuEntry:
	var e := MenuEntry.new()
	e.idx = i
	e.ttl = title
	e.sub = subtitle
	e.glyph_kind = icon
	e.custom_minimum_size = Vector2(w, h)
	e.focus_mode = Control.FOCUS_ALL
	MenuUI.flat_button(e)
	e.focus_entered.connect(func() -> void: MenuUI.sfx(e, "move"))
	e.mouse_entered.connect(func() -> void:
		if not e.has_focus():
			e.grab_focus())
	return e


func _process(dt: float) -> void:
	var want := 1.0 if has_focus() else 0.0
	if absf(f - want) > 0.001:
		f = move_toward(f, want, dt * 6.0)
		queue_redraw()


func _draw() -> void:
	var e := 1.0 - pow(1.0 - f, 3.0)
	var h := size.y
	var w := size.x
	var sk := h * 0.32
	var off := e * 18.0
	# Leiste
	var p := PackedVector2Array([Vector2(off + sk, 0), Vector2(w + off, 0), Vector2(w + off - sk, h), Vector2(off, h)])
	var c0 := Color(accent, 0.92 * e)
	var c1 := Color(accent.darkened(0.3), 0.0)
	draw_polygon(p, PackedColorArray([c0, c1, c1, c0]))
	if e < 0.99:
		draw_line(Vector2(off, h - 1), Vector2(w * 0.7 + off, h - 1), Color(1, 1, 1, 0.07 * (1.0 - e)), 1.0)
	# Akzent links
	var a := PackedVector2Array([Vector2(off - 10 + sk, 0), Vector2(off - 4 + sk, 0), Vector2(off - 4, h), Vector2(off - 10, h)])
	draw_colored_polygon(a, Color(MenuUI.ORANGE_HI, e))
	# Nummer
	var fn := MenuUI.font("t")
	var num := "%02d" % idx
	if idx > 0:
		draw_string(fn, Vector2(off + sk + 6, h * 0.5 + 9), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 1, 0.35 + 0.5 * e))
	var x := off + sk + (50.0 if idx > 0 else 12.0)
	# Titel
	var ft := MenuUI.font("t")
	var fs := int(h * 0.56)
	var tc := Color(1, 1, 1, 0.72 + 0.28 * e)
	draw_string(ft, Vector2(x + 3, h * 0.5 + fs * 0.36 + 3), ttl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.45 * e))
	draw_string(ft, Vector2(x, h * 0.5 + fs * 0.36), ttl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tc)
	if sub != "":
		var fb := MenuUI.font("s")
		var sw := fb.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(fb, Vector2(w + off - sk - sw - 24, h * 0.5 + 7), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.75 * e))
