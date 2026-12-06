extends Control
## Hauptmenü: Modus, Runden, Start, Vollbild, Beenden. Mit Controller bedienbar.

var pad_l: Label


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	theme = Game.make_theme()

	var bg := ColorRect.new()
	bg.color = Color("13241a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# Zielflaggen-Streifen als Deko
	for i in 3:
		var s := ColorRect.new()
		s.color = [Game.YEL, Game.RED, Color("2f7de5")][i]
		s.size = Vector2(4000, 26)
		s.position = Vector2(-600, 760 + i * 46)
		s.rotation = -0.18
		s.modulate.a = 0.55
		add_child(s)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(1100, 0)
	cc.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	pc.add_child(vb)

	vb.add_child(Game.label("KURVENFIEBER", 88, Game.YEL, 10))
	vb.add_child(Game.label("Prototyp 0.3  ·  Kurze Strecke, viele Runden, Sprit und Schaden im Blick", 24, Color("cfe0d2"), 0))
	vb.add_child(Game.label("Modus", 24, Color("9fc2a8"), 0))
	_choice_row(vb, [["Allein", 0], ["Gegen 1 Bot", 1], ["Gegen 7 Bots", 7]], Game.bots, _set_bots)
	vb.add_child(Game.label("Strecke", 24, Color("9fc2a8"), 0))
	_choice_row(vb, [["Cup: alle 3", -1], [Track.LAYOUTS[0]["name"], 0], [Track.LAYOUTS[1]["name"], 1], [Track.LAYOUTS[2]["name"], 2]], Game.track_sel, _set_track)
	vb.add_child(Game.label("Runden (lange Strecke: ca. 60 % davon)", 24, Color("9fc2a8"), 0))
	_choice_row(vb, [["3", 3], ["6", 6], ["12", 12]], Game.laps, _set_laps)

	var start := Button.new()
	start.text = "RENNEN STARTEN"
	start.custom_minimum_size.y = 84
	start.add_theme_font_size_override("font_size", 40)
	start.add_theme_stylebox_override("normal", Game.sb(Game.YEL, 12, 3, Game.YEL))
	start.add_theme_stylebox_override("hover", Game.sb(Color("ffd84a"), 12, 3, Color.WHITE))
	start.add_theme_color_override("font_color", Color("13241a"))
	start.add_theme_color_override("font_hover_color", Color("13241a"))
	start.add_theme_color_override("font_focus_color", Color("13241a"))
	start.add_theme_stylebox_override("focus", Game.sb(Color(0, 0, 0, 0), 12, 6, Color.WHITE))
	start.pressed.connect(_start)
	vb.add_child(start)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var fs := Button.new()
	fs.text = "Vollbild an/aus (F11)"
	fs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fs.pressed.connect(Game.toggle_fullscreen)
	row.add_child(fs)
	var quit := Button.new()
	quit.text = "Beenden"
	quit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit.pressed.connect(func(): get_tree().quit())
	row.add_child(quit)
	vb.add_child(row)

	var help := Game.label("Gas: R2 · W     Bremse/Rückwärts: L2 · S     Lenken: linker Stick · A/D     Drift: L1 halten · Shift\nGadget: L3 oder Quadrat · Leertaste     Pause: Options · Esc     Menü: Kreuz bestätigt, Kreis zurück", 21, Color("cfe0d2"), 0)
	vb.add_child(help)
	pad_l = Game.label("", 22, Game.YEL, 0)
	vb.add_child(pad_l)

	start.grab_focus()
	pc.modulate.a = 0.0
	pc.scale = Vector2(0.96, 0.96)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(pc, "modulate:a", 1.0, 0.5)
	tw.tween_property(pc, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _choice_row(parent: Control, opts: Array, cur: int, setter: Callable) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var grp := ButtonGroup.new()
	for o in opts:
		var b := Button.new()
		b.text = o[0]
		b.toggle_mode = true
		b.button_group = grp
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 64
		b.button_pressed = (o[1] == cur)
		b.pressed.connect(setter.bind(o[1]))
		hb.add_child(b)
	parent.add_child(hb)


func _set_bots(v: int) -> void:
	Game.bots = v


func _set_track(v: int) -> void:
	Game.track_sel = v


func _set_laps(v: int) -> void:
	Game.laps = v


func _start() -> void:
	Game.save_settings()
	Game.start_cup()
	get_tree().change_scene_to_file("res://scenes/race.tscn")


func _process(_d: float) -> void:
	var n := Game.pad_name()
	pad_l.text = ("Controller verbunden: " + n) if n != "" else "Kein Controller erkannt. Einstecken, dann geht es sofort los."
