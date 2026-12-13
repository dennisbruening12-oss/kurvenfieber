class_name MenuUI
extends RefCounted
## Gestaltung der Menüs: Farben aus dem Logo, Schriften, Glas-Flächen, Bausteine.
## Überschriften: Racing Sans One mit Verlauf (Orange wie "KURVEN", Blau wie "FIEBER").
## Text: Saira Semi Condensed.

const BG := Color("060a11")
const INK := Color("0a0f18")
const ORANGE := Color("ff6a1f")
const ORANGE_HI := Color("ffb437")
const RED := Color("e8361b")
const BLUE := Color("3fb4ff")
const BLUE_HI := Color("a6e1ff")
const TEXT := Color("eef3f8")
const MUTED := Color(0.78, 0.84, 0.92, 0.62)
const FAINT := Color(0.78, 0.84, 0.92, 0.32)
const GLASS := Color(0.035, 0.05, 0.08, 0.74)
const LINE := Color(1, 1, 1, 0.09)
const GOLD := Color("ffc93c")
const GREEN := Color("37d67a")

const GRAD := preload("res://shaders/ui_text_gradient.gdshader")
const SHINE := preload("res://shaders/ui_shine.gdshader")
const BANNER := preload("res://shaders/ui_banner.gdshader")

static var _fonts := {}


static func font(kind: String) -> Font:
	if _fonts.is_empty():
		var files := {"t": "RacingSansOne-Regular", "m": "SairaSemiCondensed-Medium", "s": "SairaSemiCondensed-SemiBold", "b": "SairaSemiCondensed-Bold"}
		for k in files:
			var p := "res://assets/fonts/%s.ttf" % files[k]
			if ResourceLoader.exists(p):
				var f: FontFile = load(p)
				f.fallbacks = [ThemeDB.fallback_font]
				_fonts[k] = f
			else:
				_fonts[k] = ThemeDB.fallback_font
	return _fonts.get(kind, ThemeDB.fallback_font)


## Controller angeschlossen? Dann PlayStation-Symbole, sonst Tasten
static func pad() -> bool:
	return not Input.get_connected_joypads().is_empty()


# ---------------------------------------------------------------- Text
static func lbl(txt: String, size: int, col: Color = TEXT, kind: String = "m") -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func wrap(l: Label, w: float) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = w
	return l


## Überschrift im Logo-Stil: Verlauf, dunkle Kontur, Schatten. blue = Farben von "FIEBER"
static func title(txt: String, size: int, blue: bool = false) -> Label:
	var l := lbl(txt, size, Color.WHITE, "t")
	l.add_theme_constant_override("outline_size", maxi(4, size / 9))
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.95))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_y", maxi(2, size / 16))
	l.add_theme_constant_override("shadow_outline_size", maxi(4, size / 6))
	var m := ShaderMaterial.new()
	m.shader = GRAD
	if blue:
		m.set_shader_parameter("top_color", BLUE_HI)
		m.set_shader_parameter("bottom_color", Color("1f7fe0"))
	else:
		m.set_shader_parameter("top_color", ORANGE_HI)
		m.set_shader_parameter("bottom_color", RED)
	m.set_shader_parameter("y0", size * 0.28)
	m.set_shader_parameter("height", size * 0.9)
	m.set_shader_parameter("width", size * 0.6 * maxf(4.0, txt.length()))
	l.material = m
	return l


## Glanzstreifen einmal über eine Überschrift laufen lassen
static func sweep(l: CanvasItem, dur: float = 0.9) -> void:
	if not (l.material is ShaderMaterial):
		return
	var m: ShaderMaterial = l.material
	var tw := l.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("shine", v), -0.1, 1.3, dur).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: m.set_shader_parameter("shine", -1.0))


# ---------------------------------------------------------------- Flächen
static func box(c: Color, r: int = 14, border: int = 0, bc: Color = LINE, margin: float = 16.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	if border > 0:
		s.set_border_width_all(border)
		s.border_color = bc
	s.set_content_margin_all(margin)
	s.anti_aliasing = true
	return s


static func glass(margin: float = 22.0, r: int = 18) -> StyleBoxFlat:
	var s := box(GLASS, r, 1, Color(1, 1, 1, 0.08), margin)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 18
	return s


static func panel(margin: float = 22.0, r: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", glass(margin, r))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func empty_box() -> StyleBoxEmpty:
	return StyleBoxEmpty.new()


static func flat_button(b: BaseButton) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, empty_box())


## Senkrechter Verlauf als Textur (für Abdunklungen)
static func grad_tex(a: Color, b: Color, horizontal: bool = false, w: int = 64) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = w
	t.height = w
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(1, 0) if horizontal else Vector2(0, 1)
	return t


static func grad_rect(a: Color, b: Color, horizontal: bool = false) -> TextureRect:
	var r := TextureRect.new()
	r.texture = grad_tex(a, b, horizontal)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func tex_rect(t: Texture2D, cover: bool = true) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func load_tex(p: String) -> Texture2D:
	return load(p) if p != "" and ResourceLoader.exists(p) else null


static func banner_mat(col: Color, style: int, size: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BANNER
	m.set_shader_parameter("base", col)
	m.set_shader_parameter("style", float(style))
	m.set_shader_parameter("px", size)
	return m


static func spacer(h: float, w: float = 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func hbox(sep: int = 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


static func vbox(sep: int = 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


## Kleines Abzeichen ("NEU", "GESPERRT", "BALD")
static func badge(txt: String, col: Color, dark_text: bool = true) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(col, 6, 0, LINE, 4.0)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 1
	s.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", s)
	p.add_child(lbl(txt, 17, INK if dark_text else TEXT, "b"))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Credit-Anzeige mit Münzsymbol
static func credits_chip(amount: int, size: int = 24) -> HBoxContainer:
	var h := hbox(8)
	h.add_child(MenuGlyph.make("coin", size + 4))
	var l := lbl(_num(amount), size, GOLD, "b")
	l.name = "Amount"
	h.add_child(l)
	return h


static func _num(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func num(n: int) -> String:
	return _num(n)


## Tastenhinweis: Symbol + Text (✕ Auswählen, ◯ Zurück, L1/R1 …)
static func prompt(btn: String, txt: String) -> HBoxContainer:
	var h := hbox(8)
	if btn == "tabs":   # L1 + R1 bzw. Q + E
		h.add_child(MenuGlyph.make("lb", 30))
		h.add_child(MenuGlyph.make("rb", 30))
	else:
		h.add_child(MenuGlyph.make(btn, 30))
	h.add_child(lbl(txt, 21, Color(1, 1, 1, 0.82), "s"))
	return h


# ---------------------------------------------------------------- Töne
static var _snd := {}


static func sfx(node: Node, kind: String) -> void:
	var files := {"move": ["res://assets/sfx/beep_kurz.wav", -24.0, 2.4], "ok": ["res://assets/sfx/beep_kurz.wav", -15.0, 1.5],
		"back": ["res://assets/sfx/beep_kurz.wav", -17.0, 0.9], "whoosh": ["res://assets/sfx/mond_whoosh.wav", -9.0, 1.15],
		"buy": ["res://assets/sfx/beep_lang.wav", -12.0, 1.6], "deny": ["res://assets/sfx/beep_lang.wav", -16.0, 0.6]}
	if not files.has(kind) or node == null or not node.is_inside_tree():
		return
	var f: Array = files[kind]
	if not ResourceLoader.exists(f[0]):
		return
	var key := kind
	var p: AudioStreamPlayer = _snd.get(key)
	if p == null or not is_instance_valid(p):
		p = AudioStreamPlayer.new()
		p.stream = load(f[0])
		p.bus = Visuals.bus("Effekte")
		p.volume_db = f[1]
		p.pitch_scale = f[2]
		node.get_tree().root.add_child.call_deferred(p)
		_snd[key] = p
		p.play.call_deferred()
		return
	if p.is_inside_tree():
		p.play()
