extends Control
## Story-Szene vor und nach einem Rennen im Story-Modus (Game.story_phase "in" oder "out").
## Keine Fahrerfiguren: alles läuft über Vollbilder, Textboxen, Funk, Handy-Posts, Briefe und den Sprecher.
## Weiter: Kreuz/A, Enter, Leertaste oder Klick. Überspringen: Options/Start oder Esc.

const TYPE_CPS := 70.0   # Buchstaben pro Sekunde (Schreibmaschine)
const STYLE := {
	"stefan": {"head": "STADIUM STEFAN", "col": "e5482f"},
	"funk": {"head": "FUNK", "col": "1fd1c1"},
	"interview": {"head": "INTERVIEW", "col": "f5c518"},
	"post": {"head": "FIEBERFUNK", "col": "ff6fae"},
	"k": {"head": "NACHRICHT VON K.", "col": "c9d1da"},
	"brief": {"head": "BRIEF", "col": "6b4f2a"},
	"zeitung": {"head": "VELARIA-BOTE", "col": "22252b"},
}

var lines: Array = []
var idx := -1
var ch := 0
var place := 0
var phase := "in"

var bg_a: TextureRect
var bg_b: TextureRect
var cur_img := ""
var shade: ColorRect
var title_box: VBoxContainer
var box: PanelContainer        # Textbox unten (Sprecher, Funk, Interview, Bild-Text)
var box_head: Label
var box_text: Label
var phone: PanelContainer      # Handy-Post rechts
var phone_text: Label
var paper: PanelContainer      # Brief / Zeitung in der Mitte
var paper_head: Label
var paper_text: Label
var note: PanelContainer       # anonyme Nachricht oben rechts
var note_text: Label
var hint: Label
var end_box: VBoxContainer
var cur_label: Label
var typing := 0.0
var voice: AudioStreamPlayer
var t := 0.0
var showing_title := true
var ending := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	theme = Game.make_theme()
	phase = Game.story_phase
	ch = Game.story_ch
	if phase == "out":
		ch = int(Game.story_last.get("ch", ch))
		place = int(Game.story_last.get("place", 8))
		lines = Story.outro_lines(ch, place)
	else:
		lines = Story.intro_lines(ch, ch == 0 and not Game.story_prolog)
		if ch == 0 and not Game.story_prolog:
			Game.story_prolog = true
			Game.save_settings()
	IntroScene.start_menu_music(get_tree())
	_build()
	_show_title()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--storyline="):   # nur Tests: zu Zeile n springen und Foto machen
			_test_shot.call_deferred(a.split("=")[1].to_int())


func _build() -> void:
	var base := ColorRect.new()
	base.color = Color(0.03, 0.04, 0.05)
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	bg_a = _bg()
	bg_b = _bg()
	shade = ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.15))
	g.set_color(1, Color(0, 0, 0, 0.8))
	gt.gradient = g
	gt.fill_from = Vector2(0, 0.35)
	gt.fill_to = Vector2(0, 1)
	var sh := TextureRect.new()
	sh.texture = gt
	sh.set_anchors_preset(Control.PRESET_FULL_RECT)
	sh.stretch_mode = TextureRect.STRETCH_SCALE
	sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sh)

	# Titelkarte
	title_box = VBoxContainer.new()
	title_box.anchor_top = 0.5
	title_box.anchor_bottom = 0.5
	title_box.offset_left = 140
	title_box.offset_top = -180
	title_box.add_theme_constant_override("separation", 6)
	add_child(title_box)

	# Textbox unten
	box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", Game.sb(Color(0.05, 0.07, 0.09, 0.9), 16, 0, Color.TRANSPARENT, 30.0))
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = -760
	box.offset_right = 760
	box.offset_top = -300
	box.offset_bottom = -70
	add_child(box)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 10)
	box.add_child(bv)
	box_head = Game.label("", 26, Game.YEL, 0)
	bv.add_child(box_head)
	box_text = _text_label(36, Color.WHITE)
	bv.add_child(box_text)

	# Handy rechts
	phone = PanelContainer.new()
	phone.add_theme_stylebox_override("panel", Game.sb(Color(0.08, 0.08, 0.1, 0.97), 34, 8, Color("2a2c33"), 26.0))
	phone.anchor_left = 1.0
	phone.anchor_right = 1.0
	phone.offset_left = -640
	phone.offset_right = -110
	phone.offset_top = 150
	phone.offset_bottom = 830
	add_child(phone)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 16)
	phone.add_child(pv)
	var ph := Game.label("FIEBERFUNK", 28, Color("ff6fae"), 0)
	pv.add_child(ph)
	pv.add_child(Game.label("@ferdi_kerner · Kerner & Kolben", 20, Color(1, 1, 1, 0.5), 0))
	var line := ColorRect.new()
	line.color = Color(1, 1, 1, 0.12)
	line.custom_minimum_size = Vector2(0, 2)
	pv.add_child(line)
	phone_text = _text_label(31, Color.WHITE)
	phone_text.custom_minimum_size = Vector2(470, 0)
	pv.add_child(phone_text)

	# Papier in der Mitte
	paper = PanelContainer.new()
	paper.add_theme_stylebox_override("panel", Game.sb(Color("efe6d2"), 6, 0, Color.TRANSPARENT, 44.0))
	paper.set_anchors_preset(Control.PRESET_CENTER)
	paper.offset_left = -560
	paper.offset_right = 560
	paper.offset_top = -330
	paper.offset_bottom = 170
	paper.rotation_degrees = -1.2
	add_child(paper)
	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 18)
	paper.add_child(av)
	paper_head = Game.label("", 34, Color("3a2a14"), 0)
	av.add_child(paper_head)
	paper_text = _text_label(32, Color("2a2218"))
	paper_text.custom_minimum_size = Vector2(1000, 0)
	av.add_child(paper_text)

	# Nachricht von K.
	note = PanelContainer.new()
	note.add_theme_stylebox_override("panel", Game.sb(Color(0.1, 0.11, 0.14, 0.95), 14, 3, Color("c9d1da"), 24.0))
	note.anchor_left = 1.0
	note.anchor_right = 1.0
	note.offset_left = -760
	note.offset_right = -110
	note.offset_top = 120
	note.offset_bottom = 420
	add_child(note)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 10)
	note.add_child(nv)
	nv.add_child(Game.label("NEUE NACHRICHT · Absender: K.", 24, Color("c9d1da"), 0))
	note_text = _text_label(31, Color.WHITE)
	note_text.custom_minimum_size = Vector2(600, 0)
	nv.add_child(note_text)

	hint = Game.label("Kreuz / Enter: Weiter   ·   Options / Esc: Überspringen", 22, Color(1, 1, 1, 0.55), 0)
	hint.anchor_left = 1.0
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -760
	hint.offset_top = -56
	hint.offset_right = -60
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(hint)

	end_box = VBoxContainer.new()
	end_box.set_anchors_preset(Control.PRESET_CENTER)
	end_box.offset_left = -330
	end_box.offset_right = 330
	end_box.offset_top = 40
	end_box.add_theme_constant_override("separation", 14)
	end_box.visible = false
	add_child(end_box)

	voice = AudioStreamPlayer.new()
	voice.bus = Visuals.bus("Sprecher")
	add_child(voice)
	_hide_all()


func _bg() -> TextureRect:
	var r := TextureRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.pivot_offset = Vector2(960, 540)
	r.modulate.a = 0.0
	add_child(r)
	return r


func _text_label(size: int, col: Color) -> Label:
	var l := Game.label("", size, col, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", 6)
	return l


func _hide_all() -> void:
	box.visible = false
	phone.visible = false
	paper.visible = false
	note.visible = false


## Bild laden: Extra-Bild assets/story/<name>, Streckenbild assets/ui/loading_<strecke>, sonst Strecke des Kapitels
func _texture(img: String) -> Texture2D:
	for p in ["res://assets/story/%s.jpg" % img, "res://assets/story/%s.png" % img, "res://assets/ui/loading_%s.jpg" % img, "res://assets/ui/loading_%s.png" % img]:
		if ResourceLoader.exists(p):
			return load(p)
	var tr: String = Story.chapter(ch).get("track", "")
	if img != tr and tr != "":
		return _texture(tr)
	return null


func _set_bg(img: String) -> void:
	if img == cur_img:
		return
	cur_img = img
	var tex := _texture(img)
	var front := bg_b if bg_a.modulate.a > 0.5 else bg_a
	var back := bg_a if front == bg_b else bg_b
	move_child(front, back.get_index())   # neues Bild über das alte
	front.texture = tex
	var tw := create_tween().set_parallel()
	tw.tween_property(front, "modulate:a", 1.0, 0.6)
	tw.tween_property(back, "modulate:a", 0.0, 0.6)
	# langsamer Zoom (Ken Burns)
	front.scale = Vector2.ONE * 1.02
	var zw := create_tween()
	zw.tween_property(front, "scale", Vector2.ONE * 1.1, 14.0).set_trans(Tween.TRANS_SINE)


func _show_title() -> void:
	showing_title = true
	_set_bg(str(Story.chapter(ch).get("track", "")))
	for c in title_box.get_children():
		c.queue_free()
	var top := "KAPITEL %d" % (ch + 1) if phase == "in" else "KAPITEL %d · ERGEBNIS" % (ch + 1)
	if phase == "in" and ch == 0 and lines.size() > Story.chapter(0).get("intro", []).size():
		top = "PROLOG UND KAPITEL 1"
	title_box.add_child(Game.label(top, 32, Game.YEL, 6))
	title_box.add_child(Game.label(str(Story.chapter(ch).get("title", "")).to_upper(), 96, Color.WHITE, 10))
	var stripe := ColorRect.new()
	stripe.color = Game.RED
	stripe.custom_minimum_size = Vector2(0, 8)
	title_box.add_child(stripe)
	var sub: String = Track.LAYOUTS[Story.track(ch)]["name"]
	if phase == "out":
		sub = ("Platz %d von 8 · " % place) + ("geschafft" if place <= Story.PASS else "nicht weitergekommen")
	else:
		sub += " · Ziel: mindestens Platz %d" % Story.PASS
	title_box.add_child(Game.label(sub, 34, Color(1, 1, 1, 0.85), 6))
	title_box.modulate.a = 0.0
	title_box.visible = true
	var tw := create_tween()
	tw.tween_property(title_box, "modulate:a", 1.0, 0.5)
	tw.parallel().tween_property(stripe, "custom_minimum_size:x", 760.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t = 0.0


func _next() -> void:
	if showing_title:
		showing_title = false
		var tw := create_tween()
		tw.tween_property(title_box, "modulate:a", 0.0, 0.3)
		tw.tween_callback(func() -> void: title_box.visible = false)
	idx += 1
	if idx >= lines.size():
		_finish()
		return
	_show_line(lines[idx])


func _show_line(l: Dictionary) -> void:
	_hide_all()
	var kind: String = l.get("t", "funk")
	var who: String = l.get("who", "")
	var txt: String = l.get("text", "")
	var st: Dictionary = STYLE.get(kind, STYLE["funk"])
	match kind:
		"bild":
			_set_bg(str(l.get("img", "")))
			box.visible = true
			box_head.text = ""
			box_head.visible = false
			box_text.text = txt
			cur_label = box_text
		"post":
			phone.visible = true
			phone_text.text = txt
			cur_label = phone_text
		"k":
			note.visible = true
			note_text.text = "„" + txt + "“"
			cur_label = note_text
		"brief", "zeitung":
			paper.visible = true
			paper_head.text = (who.to_upper() if kind == "zeitung" else "Von: " + who)
			paper_text.text = txt
			cur_label = paper_text
		_:
			box.visible = true
			box_head.visible = true
			var head: String = st["head"]
			if kind in ["funk", "interview"] and who != "":
				head += " · " + who.to_upper()
			box_head.text = head
			box_head.add_theme_color_override("font_color", Color(str(st["col"])))
			box_text.text = "„" + txt + "“"
			cur_label = box_text
	cur_label.visible_characters = 0
	typing = 0.0
	_play_voice(str(l.get("key", "")))


func _play_voice(key: String) -> void:
	voice.stop()
	if key == "":
		return
	for ext in ["ogg", "mp3"]:
		var p := "res://assets/voice/story/%s.%s" % [key, ext]
		if ResourceLoader.exists(p):
			var s = load(p)
			if s != null:
				voice.stream = s
				voice.play()
			return


func _process(dt: float) -> void:
	t += dt
	if cur_label != null and cur_label.visible_characters >= 0:
		typing += dt * TYPE_CPS
		var n := cur_label.get_total_character_count()
		if int(typing) >= n:
			cur_label.visible_characters = -1
		else:
			cur_label.visible_characters = int(typing)
	# Titelkarte läuft nach kurzer Zeit von selbst weiter
	if showing_title and t > 3.2 and not ending:
		_next()


func _unhandled_input(e: InputEvent) -> void:
	if ending:
		return
	if e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()
		return
	var adv: bool = e.is_action_pressed("ui_accept") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT)
	if not adv:
		return
	get_viewport().set_input_as_handled()
	if cur_label != null and cur_label.visible_characters >= 0:
		cur_label.visible_characters = -1   # erst ganzen Text zeigen
		return
	_next()


## Ende der Szene: vor dem Rennen direkt los, danach Auswahl
func _finish() -> void:
	if ending:
		return
	ending = true
	voice.stop()
	if phase == "in":
		_go_race()
		return
	_hide_all()
	title_box.visible = false
	hint.visible = false
	var ok := place <= Story.PASS
	var last := ch >= Story.count() - 1
	var head := Game.label("", 40, Game.YEL, 6)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_box.add_child(head)
	var first: Button
	if ok and not last:
		head.text = "Neu freigeschaltet: " + Story.title(ch + 1)
		first = _btn("Weiter: " + Story.title(ch + 1), func() -> void:
			Game.story_ch = ch + 1
			Game.story_phase = "in"
			Game.save_settings()
			get_tree().reload_current_scene())
	elif ok and last:
		head.text = "Die Fieberroute ist geschafft!" if place == 1 else "Fieberroute geschafft. Der Komet wartet noch auf dich."
		if place != 1:
			first = _btn("Großen Preis nochmal fahren", _retry)
	else:
		head.text = "Mindestens Platz %d nötig" % Story.PASS
		first = _btn("Nochmal versuchen", _retry)
	var m := _btn("Zur Kapitelübersicht", func() -> void:
		Game.menu_return = "story"
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	if first == null:
		first = m
	end_box.visible = true
	first.grab_focus()


func _btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(660, 68)
	b.pressed.connect(cb)
	b.mouse_entered.connect(b.grab_focus)
	end_box.add_child(b)
	return b


func _retry() -> void:
	Game.story_ch = ch
	_go_race()


func _go_race() -> void:
	Game.mode = "story"
	Game.save_settings()
	var lay: Dictionary = Track.LAYOUTS[Game.current_track()]
	Loading.make(self, str(lay.get("name", "")), Story.title(Game.story_ch), str(lay.get("id", "")))
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/race.tscn")


## Nur Tests: bis Zeile n vorspulen, Foto speichern, beenden
func _test_shot(n: int) -> void:
	showing_title = n < 0
	title_box.visible = n < 0
	if n >= 0:
		idx = n - 1
		_next()
		if cur_label != null:
			cur_label.visible_characters = -1
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(Game.shot_path)
	get_tree().quit()
