class_name Osk
extends Control
## Bildschirmtastatur für Namen, mit Controller bedienbar (Steuerkreuz/Stick, ✕ tippt,
## ◯ löscht, Dreieck = Groß/Klein, Options/Start = fertig). Eine echte Tastatur tippt direkt.
## Der Besitzer leitet die Eingaben mit feed(e) weiter (Spielerauswahl: nur das eigene Gerät).

signal done(text: String)
signal cancelled

const ROWS := [
	["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-"],
	["Q", "W", "E", "R", "T", "Z", "U", "I", "O", "P", "Ü"],
	["A", "S", "D", "F", "G", "H", "J", "K", "L", "Ö", "Ä"],
	["Y", "X", "C", "V", "B", "N", "M", ".", "_", "@", "ß"],
	["SHIFT", "SPACE", "DEL", "OK"],
]
const SPECIAL_W := {"SHIFT": 2.0, "SPACE": 5.0, "DEL": 2.0, "OK": 2.0}

var text := ""
var max_len := 16
var caption := "NAME"
var upper := true
var secret := false   # Passwort: Punkte statt Zeichen
var cx := 0
var cy := 1
var accent := MenuUI.ORANGE
var key_w := 64.0
var key_h := 58.0
var gap := 8.0
var blink := 0.0
var pulse := 0.0
var _rects := []   # [[rect, label, row, col]]


static func make(start: String, title: String, ac: Color = MenuUI.ORANGE, kw: float = 64.0) -> Osk:
	var o := Osk.new()
	o.text = start
	o.caption = title
	o.accent = ac
	o.key_w = kw
	o.key_h = kw * 0.9
	o.gap = kw * 0.125
	o.mouse_filter = Control.MOUSE_FILTER_STOP
	o._layout()
	return o


func _layout() -> void:
	_rects.clear()
	var top := key_h * 1.9
	var full_w := 11.0 * key_w + 10.0 * gap
	for r in ROWS.size():
		var x := 0.0
		var row: Array = ROWS[r]
		var units := 0.0
		for k in row:
			units += SPECIAL_W.get(k, 1.0)
		var uw := key_w
		if r == ROWS.size() - 1:
			uw = (full_w - (row.size() - 1) * gap) / units
		for c in row.size():
			var w: float = uw * SPECIAL_W.get(row[c], 1.0)
			_rects.append([Rect2(x, top + r * (key_h + gap), w, key_h), row[c], r, c])
			x += w + gap
	custom_minimum_size = Vector2(full_w, top + ROWS.size() * (key_h + gap))
	size = custom_minimum_size


func _process(dt: float) -> void:
	blink += dt
	pulse = maxf(0.0, pulse - dt * 4.0)
	queue_redraw()


func _key_at(r: int, c: int) -> String:
	return ROWS[r][clampi(c, 0, ROWS[r].size() - 1)]


## Richtung: Vector2i(-1/0/1, -1/0/1)
func move(d: Vector2i) -> void:
	if d.y != 0:
		# Spalte in die neue Zeile übertragen (nach x-Mitte)
		var cur := _rect_of(cy, cx)
		cy = posmod(cy + d.y, ROWS.size())
		var best := 0
		var bd := INF
		for i in ROWS[cy].size():
			var rr := _rect_of(cy, i)
			var dd := absf(rr.get_center().x - cur.get_center().x)
			if dd < bd:
				bd = dd
				best = i
		cx = best
	if d.x != 0:
		cx = posmod(cx + d.x, ROWS[cy].size())
	MenuUI.sfx(self, "move")


func _rect_of(r: int, c: int) -> Rect2:
	for it in _rects:
		if it[2] == r and it[3] == c:
			return it[0]
	return Rect2()


func press() -> void:
	var k := _key_at(cy, cx)
	pulse = 1.0
	match k:
		"SHIFT":
			upper = not upper
		"SPACE":
			_type(" ")
		"DEL":
			erase()
		"OK":
			finish()
		_:
			_type(k if upper else k.to_lower())
			if upper and text.length() == 1:
				upper = false   # nach dem ersten Buchstaben klein weiter (wie am Handy)
	MenuUI.sfx(self, "ok")


func _type(ch: String) -> void:
	if text.length() < max_len:
		text += ch


func erase() -> void:
	if text.length() > 0:
		text = text.left(text.length() - 1)
		if text.is_empty():
			upper = true


func finish() -> void:
	done.emit(text.strip_edges())


## Eingabe weiterreichen; gibt true zurück, wenn verbraucht
func feed(e: InputEvent) -> bool:
	if e is InputEventKey and e.pressed:
		var k: InputEventKey = e
		match k.keycode:
			KEY_LEFT:
				move(Vector2i(-1, 0))
			KEY_RIGHT:
				move(Vector2i(1, 0))
			KEY_UP:
				move(Vector2i(0, -1))
			KEY_DOWN:
				move(Vector2i(0, 1))
			KEY_BACKSPACE:
				erase()
			KEY_ENTER, KEY_KP_ENTER:
				finish()
			KEY_ESCAPE:
				cancelled.emit()
			_:
				if k.unicode >= 32:
					_type(char(k.unicode))
		return true
	if e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT:
				move(Vector2i(-1, 0))
			JOY_BUTTON_DPAD_RIGHT:
				move(Vector2i(1, 0))
			JOY_BUTTON_DPAD_UP:
				move(Vector2i(0, -1))
			JOY_BUTTON_DPAD_DOWN:
				move(Vector2i(0, 1))
			JOY_BUTTON_A:
				press()
			JOY_BUTTON_B:
				if text.is_empty():
					cancelled.emit()
				else:
					erase()
			JOY_BUTTON_Y:
				upper = not upper
			JOY_BUTTON_X:
				_type(" ")
			JOY_BUTTON_START:
				finish()
		return true
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for it in _rects:
			if (it[0] as Rect2).has_point(e.position):
				cy = it[2]
				cx = it[3]
				press()
				return true
	if e is InputEventMouseMotion:
		for it in _rects:
			if (it[0] as Rect2).has_point(e.position):
				cy = it[2]
				cx = it[3]
	return false


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		if feed(e):
			accept_event()


func _draw() -> void:
	var f := MenuUI.font("b")
	var ft := MenuUI.font("t")
	var w := size.x
	# Kopf: Titel + Textfeld
	draw_string(f, Vector2(0, key_h * 0.42), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, int(key_h * 0.32), MenuUI.MUTED)
	var field := Rect2(0, key_h * 0.6, w, key_h * 1.05)
	draw_style_box(MenuUI.box(Color(0, 0, 0, 0.45), 10, 2, Color(accent, 0.8), 0), field)
	var fs := int(key_h * 0.62)
	var shown := ("•".repeat(text.length()) if secret else text)
	if shown.length() > 48:
		shown = "…" + shown.right(47)   # lange Texte (Feedback): nur das Ende zeigen
	draw_string(ft, Vector2(field.position.x + 18, field.get_center().y + fs * 0.36), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, MenuUI.TEXT)
	var tw := ft.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if fmod(blink, 1.0) < 0.55:
		draw_rect(Rect2(field.position.x + 22 + tw, field.get_center().y - fs * 0.4, 3, fs * 0.8), accent)
	draw_string(f, Vector2(field.end.x - 12, field.get_center().y + 8), "%d/%d" % [text.length(), max_len], HORIZONTAL_ALIGNMENT_RIGHT, 80, 18, MenuUI.FAINT)
	# Tasten
	for it in _rects:
		var r: Rect2 = it[0]
		var k: String = it[1]
		var sel: bool = it[2] == cy and it[3] == cx
		var bg := Color(1, 1, 1, 0.07)
		if k == "OK":
			bg = Color(accent, 0.35)
		if sel:
			bg = accent.lerp(Color.WHITE, 0.15 * pulse)
			var rr := r.grow(2.0 + 3.0 * pulse)
			draw_style_box(MenuUI.box(Color(accent, 0.25), 10, 0, Color.TRANSPARENT, 0), rr.grow(4))
		draw_style_box(MenuUI.box(bg, 8, 1, Color(1, 1, 1, 0.08), 0), r)
		var lab := k
		match k:
			"SHIFT":
				lab = "⇧ " + ("ABC" if not upper else "abc")
			"SPACE":
				lab = "LEER"
			"DEL":
				lab = "⌫"
			"OK":
				lab = "FERTIG"
			_:
				lab = k if upper else k.to_lower()
		var col := MenuUI.INK if sel else MenuUI.TEXT
		var s := int(key_h * (0.42 if lab.length() <= 2 else 0.3))
		draw_string(f, Vector2(r.position.x, r.get_center().y + s * 0.36), lab, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, s, col)
