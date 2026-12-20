class_name CountDot
extends Control
## Rote Hinweis-Zahl (z. B. ungeöffnete Loot-Boxen, offene Feedback-Belohnungen).
## Pulsiert leicht, verschwindet bei 0. paint() zeichnet sie auch direkt (MenuEntry).

var count := 0
var dia := 30.0
var _t := 0.0


static func make(n: int = 0, d: float = 30.0) -> CountDot:
	var c := CountDot.new()
	c.dia = d
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_count(n)
	return c


static func width(n: int, d: float) -> float:
	return d if n < 10 else (d * 1.35 if n < 100 else d * 1.8)


func set_count(n: int) -> void:
	count = maxi(0, n)
	visible = count > 0
	custom_minimum_size = Vector2(width(count, dia), dia)
	size = custom_minimum_size
	queue_redraw()


func _process(dt: float) -> void:
	if visible:
		_t += dt
		queue_redraw()


func _draw() -> void:
	paint(self, Vector2.ZERO, count, dia, _t)


## Zahl n links oben bei pos zeichnen (Höhe d)
static func paint(ci: CanvasItem, pos: Vector2, n: int, d: float, t: float) -> void:
	if n <= 0:
		return
	var r := d * 0.5
	var w := width(n, d)
	var pulse := 0.5 + 0.5 * sin(t * 4.0)
	ci.draw_circle(pos + Vector2(w * 0.5, r), maxf(w * 0.5, r) + 3.0 + 3.0 * pulse, Color(MenuUI.RED, 0.25 * pulse))
	var col := MenuUI.RED.lightened(0.08)
	if w > d:
		ci.draw_rect(Rect2(pos + Vector2(r, 0), Vector2(w - d, d)), col)
		ci.draw_circle(pos + Vector2(r, r), r, col)
		ci.draw_circle(pos + Vector2(w - r, r), r, col)
	else:
		ci.draw_circle(pos + Vector2(r, r), r, col)
		ci.draw_arc(pos + Vector2(r, r), r - 1.0, 0, TAU, 32, Color(1, 1, 1, 0.35), 1.5)
	var txt := str(n) if n < 100 else "99+"
	var f := MenuUI.font("b")
	var fs := int(d * 0.66)
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ci.draw_string(f, pos + Vector2(w * 0.5 - tw * 0.5, r + fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
