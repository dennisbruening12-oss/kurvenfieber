class_name StilLaden
extends Control
## Ladebildschirm im neuen Look: ruhige Kamerafahrt über Bilder der Strecke, großer Streckenname,
## schmale Ladelinie. Bilder: assets/ui/stil/lade_<strecken-id>_<n>.jpg

const DAUER := 3.6      # Sekunden je Bild
const BLENDE := 1.1
const TIPPS := {
	"kueste": ["Bei Flut führt die Strecke durchs Riff. Bei Ebbe liegt sie trocken.", "Wer eine Sekunde im Windschatten bleibt, bekommt einen kleinen Schub.", "Halte an den Klippen die Augen offen: In der Bucht springen Delfine."],
	"waldpass": ["Auf der Staumauer lohnt ein Blick nach links: Dort liegt die Burg im See.", "Der Holzfällerweg ist kürzer, aber eng.", "Im Wald ist der Boden rutschig. Früh bremsen, sauber herausbeschleunigen."],
	"innenstadt": ["Hinter den Neonschildern öffnet sich die Unterführung am Fluss.", "Das Parkhaus ist eine Abkürzung, aber eng.", "Wer eine Sekunde im Windschatten bleibt, bekommt einen kleinen Schub."],
}
const FARBE := {"kueste": ["0c4a5e", "ffcf4a"], "innenstadt": ["1a1045", "ff4f9a"], "waldpass": ["123a2c", "ffb347"]}

var bilder: Array[TextureRect] = []
var t := 0.0
var linie: ColorRect
var linie_bg: ColorRect
var name_l: Label
var _font: Font


static func pfade(id: String) -> Array[String]:
	var o: Array[String] = []
	if OS.get_environment("KF_STIL") == "0" or not Stil.STRECKEN.has(id):
		return o
	for n in range(1, 6):
		var p := "res://assets/ui/stil/lade_%s_%d.jpg" % [id, n]
		if ResourceLoader.exists(p):
			o.append(p)
	return o


static func make(parent: Node, titel: String, sub: String, id: String) -> StilLaden:
	var l := StilLaden.new()
	parent.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l._bauen(titel, sub, id)
	return l


func _bauen(titel: String, sub: String, id: String) -> void:
	clip_contents = true
	_font = load("res://assets/fonts/SairaSemiCondensed-Bold.ttf")
	var grund := Color(FARBE[id][0])
	var akzent := Color(FARBE[id][1])
	for p in pfade(id):
		var r := TextureRect.new()
		r.texture = load(p)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.modulate.a = 0.0 if not bilder.is_empty() else 1.0
		add_child(r)
		bilder.append(r)
	# weicher Farbverlauf unten links statt schwarzem Balken
	var g := Gradient.new()
	g.set_color(0, Color(grund, 0.92))
	g.set_color(1, Color(grund, 0.0))
	g.add_point(0.45, Color(grund, 0.6))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.0, 1.0)
	gt.fill_to = Vector2(0.95, 1.0)
	var sch := TextureRect.new()
	sch.texture = gt
	sch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sch)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	box.offset_left = 96
	box.offset_bottom = -84
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.add_theme_constant_override("separation", -4)
	add_child(box)
	box.add_child(_text(sub, 30, akzent))
	name_l = _text(titel, 128, Color.WHITE)
	box.add_child(name_l)
	var luft := Control.new()
	luft.custom_minimum_size.y = 26
	box.add_child(luft)
	linie_bg = ColorRect.new()
	linie_bg.color = Color(1, 1, 1, 0.22)
	linie_bg.custom_minimum_size = Vector2(620, 5)
	linie_bg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(linie_bg)
	linie = ColorRect.new()
	linie.color = akzent
	linie.size = Vector2(0, 5)
	linie_bg.add_child(linie)
	var luft2 := Control.new()
	luft2.custom_minimum_size.y = 22
	box.add_child(luft2)
	var ti: Array = TIPPS[id]
	box.add_child(_text(ti[randi() % ti.size()], 27, Color(1, 1, 1, 0.88)))
	_stellen()


func _text(s: String, gr: int, c: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", gr)
	l.add_theme_color_override("font_color", c)
	return l


func _process(delta: float) -> void:
	t += minf(delta, 0.05)     # beim Laden kann ein Bild lange dauern: Fahrt läuft trotzdem ohne Sprung weiter
	_stellen()


func _stellen() -> void:
	var n := bilder.size()
	if n == 0:
		return
	var k := int(t / DAUER)
	for i in n:
		var r := bilder[i]
		var alter := -1.0
		if i == k % n:
			alter = t - k * DAUER
			r.modulate.a = 1.0 if k == 0 else smoothstep(0.0, BLENDE, alter)
			r.z_index = 0
			if r.get_index() != n - 1:
				move_child(r, n - 1)
		elif k > 0 and i == (k - 1) % n:
			alter = t - (k - 1) * DAUER
			r.modulate.a = 1.0
		else:
			r.modulate.a = 0.0
			continue
		# langsame Fahrt: leicht hinein und seitlich
		var u := alter / (DAUER + BLENDE)
		var ri := 1.0 if i % 2 == 0 else -1.0
		r.pivot_offset = size * 0.5
		r.scale = Vector2.ONE * (1.07 + 0.06 * u)
		r.position = Vector2(ri * lerpf(-0.022, 0.022, u) * size.x, 0)
