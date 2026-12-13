class_name MenuRow
extends Button
## Einstellungszeile, komplett mit Controller bedienbar:
##   Schieberegler (slider): links/rechts ändert den Wert, Maus klickt oder zieht.
##   Auswahl (option): links/rechts blättert, ✕ blättert weiter.
## Links/rechts werden hier verbraucht, damit der Fokus nicht in die Nachbarzeile springt.

signal changed(v)

var mode := "option"
var ttl := ""
var names: Array = []
var getter: Callable
var setter: Callable
var vmin := 0.0
var vmax := 100.0
var step := 5.0
var unit := "%"
var hint := ""
var f := 0.0
var flash := 0.0
var dragging := false


static func option(title: String, opts: Array, get_cb: Callable, set_cb: Callable, w: float = 900.0) -> MenuRow:
	var r := MenuRow.new()
	r.mode = "option"
	r.ttl = title
	r.names = opts
	r.getter = get_cb
	r.setter = set_cb
	r._init_row(w)
	return r


static func slider(title: String, lo: float, hi: float, st: float, get_cb: Callable, set_cb: Callable, w: float = 900.0, u: String = "%") -> MenuRow:
	var r := MenuRow.new()
	r.mode = "slider"
	r.ttl = title
	r.vmin = lo
	r.vmax = hi
	r.step = st
	r.unit = u
	r.getter = get_cb
	r.setter = set_cb
	r._init_row(w)
	return r


func _init_row(w: float) -> void:
	custom_minimum_size = Vector2(w, 64)
	focus_mode = Control.FOCUS_ALL
	MenuUI.flat_button(self)
	focus_entered.connect(func() -> void: MenuUI.sfx(self, "move"))
	mouse_entered.connect(func() -> void:
		if not has_focus():
			grab_focus())


func _process(dt: float) -> void:
	var want := 1.0 if has_focus() else 0.0
	var redraw := false
	if absf(f - want) > 0.001:
		f = move_toward(f, want, dt * 7.0)
		redraw = true
	if flash > 0.0:
		flash = maxf(0.0, flash - dt * 4.0)
		redraw = true
	if redraw:
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_left", true):
		_step(-1)
		accept_event()
	elif e.is_action_pressed("ui_right", true):
		_step(1)
		accept_event()
	elif e.is_action_pressed("ui_accept") and mode == "option":
		_step(1)
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			if mode == "slider":
				dragging = true
				_set_from_mouse(e.position.x)
			else:
				_step(-1 if e.position.x < _ctl_rect().position.x + _ctl_rect().size.x * 0.25 else 1)
		else:
			dragging = false
		accept_event()
	elif e is InputEventMouseMotion and dragging:
		_set_from_mouse(e.position.x)
		accept_event()


func _ctl_rect() -> Rect2:
	var x0 := size.x * 0.46
	return Rect2(x0, 0, size.x - x0 - 18, size.y)


func _set_from_mouse(x: float) -> void:
	var r := _ctl_rect()
	var u := clampf((x - r.position.x - 10) / (r.size.x - 120), 0.0, 1.0)
	var v := snappedf(lerpf(vmin, vmax, u), step)
	if not is_equal_approx(v, float(getter.call())):
		setter.call(v)
		changed.emit(v)
		queue_redraw()


func _step(d: int) -> void:
	if mode == "slider":
		var v := clampf(float(getter.call()) + step * d, vmin, vmax)
		if is_equal_approx(v, float(getter.call())):
			MenuUI.sfx(self, "deny")
			return
		setter.call(v)
		changed.emit(v)
	else:
		var i := posmod(int(getter.call()) + d, names.size())
		setter.call(i)
		changed.emit(i)
	flash = 1.0
	MenuUI.sfx(self, "move")
	queue_redraw()


func _draw() -> void:
	var e := f
	var h := size.y
	# Hintergrund
	var bg := MenuUI.box(Color(1, 1, 1, 0.035 + 0.07 * e), 12, 0, Color.TRANSPARENT, 0)
	if e > 0.01:
		bg.border_width_left = 4
		bg.border_color = Color(MenuUI.ORANGE, e)
	draw_style_box(bg, Rect2(Vector2.ZERO, size))
	var fb := MenuUI.font("s")
	draw_string(fb, Vector2(26, h * 0.5 + 8), ttl, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.42, 23, Color(1, 1, 1, 0.78 + 0.22 * e))
	var r := _ctl_rect()
	var fbold := MenuUI.font("b")
	if mode == "slider":
		var v := float(getter.call())
		var u := (v - vmin) / maxf(0.001, vmax - vmin)
		var tw := r.size.x - 120
		var y := h * 0.5
		var x0 := r.position.x + 10
		draw_line(Vector2(x0, y), Vector2(x0 + tw, y), Color(1, 1, 1, 0.14), 6.0, true)
		var fillc := MenuUI.ORANGE.lerp(MenuUI.ORANGE_HI, flash)
		draw_line(Vector2(x0, y), Vector2(x0 + tw * u, y), fillc, 6.0, true)
		# Skala
		for i in 11:
			var xx := x0 + tw * i / 10.0
			draw_line(Vector2(xx, y + 10), Vector2(xx, y + (15 if i % 5 == 0 else 12)), Color(1, 1, 1, 0.18), 1.0)
		var kx := x0 + tw * u
		draw_circle(Vector2(kx, y), 11.0 + 3.0 * e, Color(1, 1, 1, 0.95))
		draw_circle(Vector2(kx, y), 5.0, fillc)
		var txt := ("%d" % roundi(v)) + (" " + unit if unit != "" else "")
		var sw := fbold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(fbold, Vector2(r.end.x - sw - 6, y + 9), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, MenuUI.TEXT.lerp(MenuUI.ORANGE_HI, e * 0.6))
	else:
		var i := clampi(int(getter.call()), 0, names.size() - 1)
		var txt: String = str(names[i])
		var cx := r.position.x + r.size.x * 0.5
		var sw := fbold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var tc := MenuUI.TEXT.lerp(MenuUI.ORANGE_HI, e * 0.7)
		draw_string(fbold, Vector2(cx - sw * 0.5, h * 0.5 + 4), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, tc)
		# Pfeile
		var ac := Color(1, 1, 1, 0.3 + 0.6 * e)
		var lx := r.position.x + 16
		var rx := r.end.x - 16
		draw_colored_polygon(PackedVector2Array([Vector2(lx, h * 0.5 - 4), Vector2(lx + 12, h * 0.5 - 14), Vector2(lx + 12, h * 0.5 + 6)]), ac)
		draw_colored_polygon(PackedVector2Array([Vector2(rx, h * 0.5 - 4), Vector2(rx - 12, h * 0.5 - 14), Vector2(rx - 12, h * 0.5 + 6)]), ac)
		# Punkte für die Anzahl der Möglichkeiten
		var n := names.size()
		if n <= 12:
			var dw := 14.0
			var sx := cx - (n - 1) * dw * 0.5
			for k in n:
				var on := k == i
				draw_rect(Rect2(sx + k * dw - 4, h - 16, 8, 3), Color(MenuUI.ORANGE, 0.9) if on else Color(1, 1, 1, 0.18))
