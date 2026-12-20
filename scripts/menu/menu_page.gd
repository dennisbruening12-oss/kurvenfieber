class_name MenuPage
extends Control
## Basis für eine Menüseite. Das Hauptmenü (scripts/main_menu.gd) schaltet die Seiten um,
## blendet Titel, Kopfzeile und Tastenhinweise ein und bewegt die Kamera der 3D-Garage.

var m            # Hauptmenü (main_menu.gd)
var pid := ""
var title := ""          # große Überschrift (leer = keine)
var crumb := ""          # kleine Zeile über der Überschrift
var shot := "main"       # Kameraeinstellung der Garage (MenuStage.SHOTS)
var blur := false        # Hintergrund unscharf
var show_car := true
var built := false
var arg = null
var last_focus: Control


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## einmal beim ersten Öffnen
func build() -> void:
	pass


## bei jedem Öffnen (auch beim Zurückkehren)
func enter(_a) -> void:
	pass


func leave() -> void:
	pass


## Tastenhinweise unten links: [[taste, text], ...]
func prompts() -> Array:
	return [["ok", "Auswählen"], ["back", "Zurück"]]


## Eingaben vor der normalen Fokus-Steuerung (L1/R1, Dreieck …). true = verbraucht
func on_input(_e: InputEvent) -> bool:
	return false


## Zurück innerhalb der Seite (true = erledigt, Seite bleibt offen)
func back() -> bool:
	return false


## offenes Popup der Seite (z. B. Box-Öffnen im Shop): der Fokus bleibt darin gefangen. null = keins
func modal_root() -> Control:
	return null


## Element, das beim Öffnen den Fokus bekommt
func first_focus() -> Control:
	return null


func focus_default() -> void:
	var c: Control = last_focus if last_focus != null and is_instance_valid(last_focus) and last_focus.is_visible_in_tree() else first_focus()
	if c == null:
		var bs := find_children("*", "BaseButton", true, false)
		for b in bs:
			if (b as Control).is_visible_in_tree() and (b as Control).focus_mode != Control.FOCUS_NONE:
				c = b
				break
	if c != null:
		c.grab_focus()


## Fokus merken (für Rückkehr auf die Seite)
func track_focus(c: Control) -> void:
	c.focus_entered.connect(func() -> void: last_focus = c)


## Hilfen für Eingaben (Controller + Tastatur)
static func is_btn(e: InputEvent, joy: int, key: int) -> bool:
	if e is InputEventJoypadButton:
		return e.pressed and e.button_index == joy
	if e is InputEventKey:
		return e.pressed and not e.echo and e.physical_keycode == key
	return false


static func is_lb(e: InputEvent) -> bool:
	return is_btn(e, JOY_BUTTON_LEFT_SHOULDER, KEY_Q)


static func is_rb(e: InputEvent) -> bool:
	return is_btn(e, JOY_BUTTON_RIGHT_SHOULDER, KEY_E)


static func is_alt(e: InputEvent) -> bool:      # Viereck / R
	return is_btn(e, JOY_BUTTON_X, KEY_R)


static func is_extra(e: InputEvent) -> bool:    # Dreieck / F
	return is_btn(e, JOY_BUTTON_Y, KEY_F)


## Überschrift für Abschnitte innerhalb einer Seite
static func section(txt: String) -> HBoxContainer:
	var h := MenuUI.hbox(12)
	var bar := ColorRect.new()
	bar.color = MenuUI.ORANGE
	bar.custom_minimum_size = Vector2(5, 22)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bar)
	h.add_child(MenuUI.lbl(txt.to_upper(), 22, MenuUI.MUTED, "b"))
	return h


## Raster in Bildlaufbereich (folgt dem Fokus)
static func scroll_grid(cols: int, sep: int, sz: Vector2) -> Array:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = sz
	sc.size = sz
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.follow_focus = true
	var mc := MarginContainer.new()   # Platz fürs Anheben der Kacheln beim Fokus
	for s in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + s, 18)
	mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(mc)
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", sep)
	g.add_theme_constant_override("v_separation", sep)
	mc.add_child(g)
	return [sc, g]


## Reihe von Reitern (L1/R1) über einem Raster
class Tabs extends HBoxContainer:
	var names: Array = []
	var idx := 0
	var labels: Array[Label] = []
	var bars: Array[ColorRect] = []

	func setup(n: Array) -> Tabs:
		names = n
		add_theme_constant_override("separation", 26)
		add_child(MenuGlyph.make("lb", 34))
		for i in n.size():
			var v := MenuUI.vbox(6)
			var l := MenuUI.lbl(str(n[i]).to_upper(), 26, MenuUI.MUTED, "b")
			v.add_child(l)
			var b := ColorRect.new()
			b.custom_minimum_size = Vector2(0, 4)
			b.color = MenuUI.ORANGE
			v.add_child(b)
			labels.append(l)
			bars.append(b)
			add_child(v)
		add_child(MenuGlyph.make("rb", 34))
		set_idx(0)
		return self

	## rote Hinweis-Zahl rechts oben am Reiter k (0 = keine)
	func set_count(k: int, n: int) -> void:
		if k < 0 or k >= labels.size():
			return
		var l := labels[k]
		var d: CountDot = l.get_node_or_null("Count")
		if d == null:
			d = CountDot.make(0, 24)
			d.name = "Count"
			d.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			d.offset_left = 6
			d.offset_top = -10
			l.add_child(d)
		d.set_count(n)
		d.offset_right = d.offset_left + d.size.x
		d.offset_bottom = d.offset_top + d.size.y

	func set_idx(i: int) -> void:
		idx = posmod(i, names.size())
		for k in labels.size():
			labels[k].add_theme_color_override("font_color", MenuUI.TEXT if k == idx else MenuUI.FAINT)
			bars[k].modulate.a = 1.0 if k == idx else 0.0
