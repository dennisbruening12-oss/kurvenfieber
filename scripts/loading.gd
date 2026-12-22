class_name Loading
extends CanvasLayer
## Ladebildschirm: deckt das Bild ab, bis die Strecke aufgebaut ist und flüssig läuft.
## Im Rennen fliegt die Kamera verdeckt einmal über die Strecke (Shader und Modelle werden dabei vorbereitet).
## Bild: res://assets/ui/loading_<strecken-id>.png oder res://assets/ui/loading.png (vom Grafik-Thread), sonst Farbverlauf.

const MIN_FRAMES := 48       # so viele Kamerapositionen entlang der Strecke vorab rendern
const STABLE_FRAMES := 18    # dann so viele Bilder am Stück unter MAX_DT
const MAX_DT := 0.05
const MAX_TIME := 14.0

var bg: ColorRect
var pic: TextureRect
var title_l: Label
var sub_l: Label
var bar_bg: ColorRect
var bar: ColorRect
var frames := 0
var stable := 0
var t := 0.0
var done := false


static func make(parent: Node, title: String, sub: String, track_id: String = "") -> Loading:
	var l := Loading.new()
	l.layer = 100
	parent.add_child(l)
	l._build(title, sub, track_id)
	return l


func _build(title: String, sub: String, track_id: String) -> void:
	bg = ColorRect.new()
	bg.color = Color(0.03, 0.05, 0.06)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	if not StilLaden.pfade(track_id).is_empty():
		# 22.12.: neuer Look mit Kamerafahrt über Streckenbilder
		var sl := StilLaden.make(bg, title, sub, track_id)
		bar_bg = sl.linie_bg
		bar = sl.linie
		return
	var p := ""
	var cands := ["res://assets/ui/loading.png"]
	if track_id != "":
		cands.push_front("res://assets/ui/loading_%s.png" % track_id)
		cands.push_front("res://assets/ui/loading_%s.jpg" % track_id)
	for c in cands:
		if ResourceLoader.exists(c):
			p = c
			break
	if p != "":
		pic = TextureRect.new()
		pic.texture = load(p)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.modulate = Color(1, 1, 1, 0.85)
		bg.add_child(pic)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	shade.offset_top = -260
	bg.add_child(shade)
	title_l = Game.label(title.to_upper(), 64, Game.YEL, 8)
	title_l.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	title_l.position = Vector2(80, -230)
	bg.add_child(title_l)
	sub_l = Game.label(sub, 26, Color(1, 1, 1, 0.8), 4)
	sub_l.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	sub_l.position = Vector2(84, -150)
	bg.add_child(sub_l)
	bar_bg = ColorRect.new()
	bar_bg.color = Color(1, 1, 1, 0.15)
	bar_bg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar_bg.offset_left = 84
	bar_bg.offset_right = -84
	bar_bg.offset_top = -86
	bar_bg.offset_bottom = -80
	bg.add_child(bar_bg)
	bar = ColorRect.new()
	bar.color = Game.YEL
	bar.size = Vector2(0, 6)
	bar_bg.add_child(bar)
	var hint := Game.label("Lädt …", 22, Color(1, 1, 1, 0.6), 0)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.position = Vector2(-200, -130)
	bg.add_child(hint)


## Ein Bild weiter; liefert true, sobald alles bereit ist (dann ausblenden mit finish()).
func tick(delta: float) -> bool:
	if done:
		return true
	t += delta
	frames += 1
	stable = stable + 1 if delta < MAX_DT else 0
	var prog := clampf(float(frames) / MIN_FRAMES, 0.0, 1.0) * 0.8 + clampf(float(stable) / STABLE_FRAMES, 0.0, 1.0) * 0.2
	bar.size.x = bar_bg.size.x * prog
	return (frames >= MIN_FRAMES and stable >= STABLE_FRAMES) or t > MAX_TIME


func finish() -> void:
	if done:
		return
	done = true
	bar.size.x = bar_bg.size.x
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_property(bg, "modulate:a", 0.0, 0.45 if pic != null else 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(queue_free)
