extends Control
## Hauptmenü im Stil einer Garage: 3D-Hintergrund mit drehendem Fahrzeug, Menü links,
## Seiten für Lokal, Online, Garage, Shop, Einstellungen. Komplett mit Controller bedienbar
## (Steuerkreuz/Stick bewegt, Kreuz bestätigt, Kreis zurück).

const INK := Color("0b1410")
const PANEL := Color(0.05, 0.09, 0.07, 0.82)
const PAINTS := ["f5c518", "e5482f", "2f7de5", "2fbf71", "b04be0", "ff8a1f", "19c3c9", "f2f2f2", "1c1c1c", "f25fa8"]

var vp: SubViewport
var world: Node3D
var cam: Camera3D
var car_pivot: Node3D
var car_body: Node3D
var ring_mat: StandardMaterial3D
var t := 0.0
var cam_near := 0.0     # 0 = Übersicht, 1 = Garage (Kamera näher)
var cam_near_to := 0.0

var pages := {}
var page := ""
var history: Array[String] = []
var page_title: Label
var crumb: Label
var col_box: Control
var stats_panel: PanelContainer
var stat_bars := {}
var veh_name: Label
var veh_desc: Label
var pad_l: Label
var intro: Control
var setup_title: Label
var setup_track_row: Control
var setup_bots_row: Control
var setup_laps_row: Control
var setup_cup_row: Control
var setup_diff_row: Control
var setup_weather_row: Control
var setup_info: Label
var setup_card: PanelContainer
var setup_card_t: Label
var setup_go: Button
var story_box: VBoxContainer
var credits_l: Label
var tune_box: VBoxContainer
var tune_veh := 0
const WEATHERS := [["Abwechselnd", "auto"], ["Tag", "tag"], ["Abend", "abend"], ["Nacht", "nacht"], ["Regen", "regen"]]


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	theme = _menu_theme()
	_build_3d()
	_build_ui()
	_show_page("main", false)
	if not Game.intro_shown and Game.shot <= 0.0:
		_play_intro()
	Game.intro_shown = true
	IntroScene.start_menu_music(get_tree())   # Grafik/Audio-Thread: Menümusik (läuft vom Intro weiter)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--menupage="):
			_test_shot.call_deferred(a.split("=")[1])


## Nur Tests: Menüseite öffnen und Bildschirmfoto speichern (--menupage=story|cup|single|time)
func _test_shot(pg: String) -> void:
	if pg == "story":
		_open_story()
	elif pg in ["cup", "single", "time"]:
		_open_setup(pg)
	elif pg == "garage":
		_show_page("garage")
	elif pg == "bike":
		_open_tuning(6)
	elif pg == "tuning":
		Game.credits = maxi(Game.credits, 1500)
		_open_tuning(1)
		_buy("acc")
	elif pg.begins_with("story"):
		_pick_story(pg.substr(5).to_int())
	await get_tree().create_timer(1.2).timeout
	get_viewport().get_texture().get_image().save_png(Game.shot_path)
	get_tree().quit()


# =====================================================================
#  3D-Hintergrund: Garage mit Drehteller
# =====================================================================
func _build_3d() -> void:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	vp = SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_4X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	svc.add_child(vp)
	world = Node3D.new()
	vp.add_child(world)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("070d0a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("23352c")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.15
	env.fog_enabled = true
	env.fog_light_color = Color("0d1812")
	env.fog_density = 0.035
	env.ssr_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	# Boden: dunkel und glänzend, damit Lichter sich spiegeln
	var floor_m := StandardMaterial3D.new()
	floor_m.albedo_color = Color("0e1612")
	floor_m.metallic = 0.4
	floor_m.roughness = 0.18
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(80, 80)
	world.add_child(_mi(floor_mesh, floor_m, Vector3.ZERO))

	# Drehteller mit leuchtendem Ring
	var plate_m := StandardMaterial3D.new()
	plate_m.albedo_color = Color("1a2420")
	plate_m.metallic = 0.7
	plate_m.roughness = 0.3
	var plate := CylinderMesh.new()
	plate.top_radius = 3.4
	plate.bottom_radius = 3.5
	plate.height = 0.18
	world.add_child(_mi(plate, plate_m, Vector3(0, 0.09, 0)))
	ring_mat = StandardMaterial3D.new()
	ring_mat.albedo_color = Game.paint
	ring_mat.emission_enabled = true
	ring_mat.emission = Game.paint
	ring_mat.emission_energy_multiplier = 3.0
	var ring := TorusMesh.new()
	ring.inner_radius = 3.42
	ring.outer_radius = 3.56
	world.add_child(_mi(ring, ring_mat, Vector3(0, 0.12, 0)))

	car_pivot = Node3D.new()
	car_pivot.position = Vector3(0, 0.18, 0)
	world.add_child(car_pivot)
	_refresh_car()

	# Leuchtstreifen im Hintergrund
	var strip_m := StandardMaterial3D.new()
	strip_m.albedo_color = Color("f5c518")
	strip_m.emission_enabled = true
	strip_m.emission = Color("f5c518")
	strip_m.emission_energy_multiplier = 2.2
	for i in 7:
		var b := BoxMesh.new()
		b.size = Vector3(0.12, 7.0, 0.12)
		var strip := _mi(b, strip_m, Vector3(-14.0 + i * 4.5, 3.5, -12.0 - (i % 2) * 2.0))
		world.add_child(strip)
	var wall_m := StandardMaterial3D.new()
	wall_m.albedo_color = Color("101a15")
	wall_m.roughness = 0.6
	var wall := BoxMesh.new()
	wall.size = Vector3(60, 14, 0.5)
	world.add_child(_mi(wall, wall_m, Vector3(0, 7, -15)))

	# Licht: Hauptspot von oben, farbige Kantenlichter
	var key := SpotLight3D.new()
	key.position = Vector3(2.5, 9, 4)
	key.look_at_from_position(key.position, Vector3(0, 0.5, 0))
	key.spot_range = 20.0
	key.spot_angle = 32.0
	key.light_energy = 9.0
	key.shadow_enabled = true
	world.add_child(key)
	var rim_a := OmniLight3D.new()
	rim_a.position = Vector3(-5, 2.5, -3)
	rim_a.light_color = Color("2f7de5")
	rim_a.light_energy = 3.5
	rim_a.omni_range = 12.0
	world.add_child(rim_a)
	var rim_b := OmniLight3D.new()
	rim_b.position = Vector3(5, 2.0, -2)
	rim_b.light_color = Color("ff8a1f")
	rim_b.light_energy = 3.0
	rim_b.omni_range = 12.0
	world.add_child(rim_b)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-35, 140, 0)
	fill.light_energy = 0.35
	world.add_child(fill)

	cam = Camera3D.new()
	cam.fov = 42.0
	world.add_child(cam)
	cam.current = true
	_place_camera()


func _mi(mesh: Mesh, m: Material, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = p
	return mi


func _refresh_car() -> void:
	if car_body != null:
		car_body.queue_free()
	car_body = Node3D.new()
	car_pivot.add_child(car_body)
	var v: Dictionary = Vehicles.LIST[Game.vehicle]
	if not Visuals.make_car(car_body, Game.paint, v["model"]):
		# Platzhalter, falls kein Modell vorhanden ist
		var m := StandardMaterial3D.new()
		m.albedo_color = Game.paint
		m.metallic = 0.4
		m.roughness = 0.3
		var b := BoxMesh.new()
		b.size = Vector3(2.6, 0.6, 1.4)
		car_body.add_child(_mi(b, m, Vector3(0, 0.5, 0)))
	car_body.scale = Vector3.ONE * 1.15
	if ring_mat:
		ring_mat.albedo_color = Game.paint
		ring_mat.emission = Game.paint


func _place_camera() -> void:
	var k := cam_near
	var ang := 0.55 + sin(t * 0.15) * 0.12
	var dist := lerpf(9.5, 9.0, k)
	var h := lerpf(2.6, 2.3, k)
	cam.position = Vector3(sin(ang) * dist, h, cos(ang) * dist)
	# Ziel links vom Auto, damit das Auto rechts neben dem Menü steht
	var right := Vector3(cos(ang), 0, -sin(ang))
	cam.look_at(Vector3(0, lerpf(0.7, -0.3, k), 0) - right * lerpf(3.0, 2.6, k), Vector3.UP)


func _process(delta: float) -> void:
	t += delta
	car_pivot.rotation.y += delta * 0.35
	cam_near = lerpf(cam_near, cam_near_to, 1.0 - exp(-3.0 * delta))
	_place_camera()
	var n := Game.pad_name()
	pad_l.text = ("Controller: " + n.left(32)) if n != "" else "Kein Controller erkannt"
	if Game.shot > 0.0 and t > Game.shot:
		Game.shot = 0.0
		get_viewport().get_texture().get_image().save_png(Game.shot_path)
		get_tree().quit()


# =====================================================================
#  Oberfläche
# =====================================================================
func _menu_theme() -> Theme:
	var th := Game.make_theme()
	var normal := Game.sb(PANEL, 6, 0, Color.TRANSPARENT, 18.0)
	normal.skew = Vector2(0.22, 0)
	normal.border_width_left = 6
	normal.border_color = Color(1, 1, 1, 0.08)
	var focus := Game.sb(Game.YEL, 6, 0, Color.TRANSPARENT, 18.0)
	focus.skew = Vector2(0.22, 0)
	var hover := focus.duplicate()
	th.set_stylebox("normal", "Button", normal)
	th.set_stylebox("hover", "Button", hover)
	th.set_stylebox("pressed", "Button", focus)
	th.set_stylebox("hover_pressed", "Button", focus)
	th.set_stylebox("focus", "Button", focus)
	th.set_stylebox("disabled", "Button", normal)
	th.set_color("font_color", "Button", Color.WHITE)
	th.set_color("font_hover_color", "Button", INK)
	th.set_color("font_pressed_color", "Button", INK)
	th.set_color("font_hover_pressed_color", "Button", INK)
	th.set_color("font_focus_color", "Button", INK)
	th.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.35))
	th.set_font_size("font_size", "Button", 34)
	th.set_constant("outline_size", "Button", 0)
	return th


func _build_ui() -> void:
	# dunkler Verlauf links, damit die Schrift lesbar bleibt
	var shade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.04, 0.03, 0.92))
	grad.set_color(1, Color(0.02, 0.04, 0.03, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.custom_minimum_size = Vector2(1100, 0)
	shade.size = Vector2(1100, 1080)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	# Kopfzeile
	var logo := Game.label("KURVENFIEBER", 64, Game.YEL, 0)
	logo.position = Vector2(72, 40)
	add_child(logo)
	var sub := Game.label("Prototyp " + str(ProjectSettings.get_setting("application/config/version", "0.6")), 22, Color(1, 1, 1, 0.55), 0)
	sub.position = Vector2(76, 118)
	add_child(sub)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 40)
	top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(top)
	top.add_child(_chip("Stufe 1"))
	var cc := _chip("Credits %d" % Game.credits)
	credits_l = cc.get_child(0)
	top.add_child(cc)
	top.add_child(_chip("Rang: ungewertet"))
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 40)

	# Spalte links mit Seitentitel und Einträgen
	crumb = Game.label("", 22, Color(1, 1, 1, 0.5), 0)
	crumb.position = Vector2(76, 196)
	add_child(crumb)
	page_title = Game.label("", 46, Color.WHITE, 0)
	page_title.position = Vector2(72, 224)
	add_child(page_title)
	col_box = Control.new()
	col_box.position = Vector2(72, 310)
	col_box.size = Vector2(620, 700)
	add_child(col_box)

	# Fußzeile
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 40)
	foot.position = Vector2(76, 1020)
	add_child(foot)
	foot.add_child(Game.label("Kreuz  Auswählen", 22, Color(1, 1, 1, 0.75), 0))
	foot.add_child(Game.label("Kreis  Zurück", 22, Color(1, 1, 1, 0.75), 0))
	foot.add_child(Game.label("F11  Vollbild", 22, Color(1, 1, 1, 0.75), 0))
	pad_l = Game.label("", 22, Game.YEL, 0)
	foot.add_child(pad_l)

	_build_pages()
	_build_stats_panel()


func _chip(txt: String) -> PanelContainer:
	var p := PanelContainer.new()
	var s := Game.sb(PANEL, 6, 0, Color.TRANSPARENT, 12.0)
	s.skew = Vector2(0.22, 0)
	p.add_theme_stylebox_override("panel", s)
	p.add_child(Game.label(txt, 24, Color.WHITE, 0))
	return p


func _page(id: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.size = Vector2(620, 700)
	v.visible = false
	col_box.add_child(v)
	pages[id] = v
	return v


func _entry(parent: Control, txt: String, cb: Callable, tag: String = "") -> Button:
	var b := Button.new()
	b.text = "  " + txt + ("    " + tag if tag != "" else "")
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(560, 74)
	b.pressed.connect(cb)
	b.focus_entered.connect(_on_focus.bind(b))
	b.focus_exited.connect(_on_unfocus.bind(b))
	b.mouse_entered.connect(b.grab_focus)
	parent.add_child(b)
	return b


func _soon(parent: Control, txt: String) -> Button:
	var b := _entry(parent, txt, func(): _toast(txt + " kommt bald."), "BALD")
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	return b


func _on_focus(b: Button) -> void:
	var tw := create_tween()
	tw.tween_property(b, "position:x", 18.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if page == "garage" and b.has_meta("veh"):
		_pick_vehicle(b.get_meta("veh"))


func _on_unfocus(b: Button) -> void:
	var tw := create_tween()
	tw.tween_property(b, "position:x", 0.0, 0.12)


func _build_pages() -> void:
	var m := _page("main")
	_entry(m, "LOKALES SPIEL", func(): _show_page("local"))
	_entry(m, "ONLINE", func(): _show_page("online"))
	_entry(m, "GARAGE", func(): _show_page("garage"))
	_soon(m, "SHOP")
	_entry(m, "EINSTELLUNGEN", func(): _show_page("settings"))
	_entry(m, "BEENDEN", func(): get_tree().quit())

	var l := _page("local")
	_entry(l, "STORY", func(): _open_story())
	_entry(l, "CUP", func(): _open_setup("cup"))
	_entry(l, "EINZELRENNEN", func(): _open_setup("single"))
	_entry(l, "ZEITRENNEN", func(): _open_setup("time"))

	var o := _page("online")
	_soon(o, "CASUAL · EINZELRENNEN")
	_soon(o, "CASUAL · CUP")
	_soon(o, "RANKED")
	_soon(o, "RANKED-TURNIER")
	o.add_child(Game.label("Online kommt in einer späteren Version.\nRanked mit Rang und Punkteschnitt, Turnier mit K.-o.-System.", 22, Color(1, 1, 1, 0.6), 0))

	var g := _page("garage")
	for i in Vehicles.LIST.size():
		var v: Dictionary = Vehicles.LIST[i]
		var b := _entry(g, v["name"].to_upper(), _open_tuning.bind(i), "MOTORRAD" if v["type"] == "motorrad" else "")
		b.custom_minimum_size.y = 62
		b.add_theme_font_size_override("font_size", 28)
		b.set_meta("veh", i)
	g.add_child(Game.label("Kreuz: Fahrzeug tunen und auswählen", 20, Color(1, 1, 1, 0.55), 0))

	tune_box = _page("tuning")

	var s := _page("settings")
	_entry(s, "VOLLBILD AN/AUS", Game.toggle_fullscreen)
	_soon(s, "AUDIO")
	_soon(s, "TASTENBELEGUNG")

	var st := _page("story")
	story_box = st

	var su := _page("setup")
	su.add_theme_constant_override("separation", 6)
	setup_title = Game.label("", 26, Game.YEL, 0)
	su.add_child(setup_title)
	var tnames := []
	for i in Track.LAYOUTS.size():
		tnames.append(Track.LAYOUTS[i]["name"])
	setup_track_row = _cycle_row(su, "Strecke", tnames, func() -> int: return Game.track_sel, _set_track)
	var cnames := []
	for c in Game.cups():
		cnames.append(c["name"])
	setup_cup_row = _cycle_row(su, "Cup", cnames, func() -> int: return Game.cup_sel, _set_cup)
	setup_bots_row = _choice_row(su, "Gegner", [["Keine", 0], ["1 Bot", 1], ["7 Bots", 7]], Game.bots, _set_bots)
	setup_laps_row = _choice_row(su, "Renndauer", [["Kurz", -1], ["Normal", 0], ["Lang", 1]], Game.laps_adj, _set_laps)
	setup_diff_row = _choice_row(su, "Gegner-Stärke", [["Leicht", 0], ["Normal", 1], ["Schwer", 2]], Game.difficulty, _set_diff)
	var wn := []
	for i in WEATHERS.size():
		wn.append(WEATHERS[i][0])
	setup_weather_row = _cycle_row(su, "Tageszeit und Wetter", wn, func() -> int:
		for i in WEATHERS.size():
			if WEATHERS[i][1] == Game.weather:
				return i
		return 0, _set_weather)
	# Infokarte rechts unten: Strecke bzw. Cup, Story-Text
	setup_card = PanelContainer.new()
	setup_card.add_theme_stylebox_override("panel", Game.sb(PANEL, 10, 0, Color.TRANSPARENT, 24.0))
	setup_card.position = Vector2(1240, 640)
	setup_card.custom_minimum_size = Vector2(620, 0)
	add_child(setup_card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	setup_card.add_child(cv)
	setup_card_t = Game.label("", 36, Game.YEL, 0)
	cv.add_child(setup_card_t)
	setup_info = Game.label("", 21, Color(1, 1, 1, 0.8), 0)
	setup_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	setup_info.custom_minimum_size = Vector2(570, 0)
	cv.add_child(setup_info)
	setup_card.visible = false
	setup_go = _entry(su, "LOS GEHT'S", _start)
	setup_go.custom_minimum_size.y = 60
	setup_go.add_theme_color_override("font_color", Game.YEL)


## Auswahl mit vielen Einträgen: links/rechts blättert, Kreuz blättert weiter
func _cycle_row(parent: Control, title: String, names: Array, getter: Callable, setter: Callable) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(Game.label(title, 18, Color(1, 1, 1, 0.6), 0))
	var b := Button.new()
	b.custom_minimum_size = Vector2(600, 46)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_focus_color", Game.YEL)
	b.add_theme_color_override("font_hover_color", Game.YEL)
	var foc := Game.sb(PANEL, 6, 4, Game.YEL, 12.0)
	foc.skew = Vector2(0.22, 0)
	b.add_theme_stylebox_override("focus", foc)
	var upd := func() -> void:
		b.text = "◀   " + str(names[getter.call()]) + "   ▶"
	upd.call()
	var step := func(d: int) -> void:
		setter.call(posmod(getter.call() + d, names.size()))
		upd.call()
	b.pressed.connect(step.bind(1))
	b.gui_input.connect(func(e: InputEvent) -> void:
		if e.is_action_pressed("ui_left"):
			step.call(-1)
			b.accept_event()
		elif e.is_action_pressed("ui_right"):
			step.call(1)
			b.accept_event())
	b.mouse_entered.connect(b.grab_focus)
	b.set_meta("refresh", upd)
	box.add_child(b)
	parent.add_child(box)
	return box


func _choice_row(parent: Control, title: String, opts: Array, cur: int, setter: Callable) -> Control:
	var box := VBoxContainer.new()
	box.add_child(Game.label(title, 18, Color(1, 1, 1, 0.6), 0))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var grp := ButtonGroup.new()
	for o in opts:
		var b := Button.new()
		b.text = o[0]
		b.toggle_mode = true
		b.button_group = grp
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 24)
		var sel := Game.sb(Game.RED, 6, 0, Color.TRANSPARENT, 12.0)
		sel.skew = Vector2(0.22, 0)
		b.add_theme_stylebox_override("pressed", sel)
		b.add_theme_color_override("font_pressed_color", Color.WHITE)
		var foc := Game.sb(PANEL, 6, 4, Game.YEL, 12.0)
		foc.skew = Vector2(0.22, 0)
		b.add_theme_stylebox_override("focus", foc)
		b.button_pressed = (o[1] == cur)
		b.pressed.connect(setter.bind(o[1]))
		hb.add_child(b)
	box.add_child(hb)
	parent.add_child(box)
	return box


func _set_track(v: int) -> void:
	Game.track_sel = v
	_update_setup_info()


func _set_bots(v: int) -> void:
	Game.bots = v


func _set_laps(v: int) -> void:
	Game.laps_adj = v
	_update_setup_info()


func _set_diff(v: int) -> void:
	Game.difficulty = v


func _set_cup(v: int) -> void:
	Game.cup_sel = v
	_update_setup_info()


func _set_weather(v: int) -> void:
	Game.weather = WEATHERS[v][1]
	_update_setup_info()


func _build_stats_panel() -> void:
	stats_panel = PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", Game.sb(PANEL, 10, 0, Color.TRANSPARENT, 24.0))
	stats_panel.position = Vector2(1320, 660)
	stats_panel.custom_minimum_size = Vector2(560, 0)
	add_child(stats_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	stats_panel.add_child(v)
	veh_name = Game.label("", 38, Game.YEL, 0)
	v.add_child(veh_name)
	veh_desc = Game.label("", 20, Color(1, 1, 1, 0.7), 0)
	veh_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	veh_desc.custom_minimum_size = Vector2(510, 0)
	v.add_child(veh_desc)
	for key in [["acc", "Beschleunigung"], ["top", "Höchsttempo"], ["handling", "Handling"], ["weight", "Gewicht"], ["fuel", "Sparsamkeit"]]:
		var row := HBoxContainer.new()
		var lab := Game.label(key[1], 22, Color.WHITE, 0)
		lab.custom_minimum_size = Vector2(190, 0)
		row.add_child(lab)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(300, 16)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.show_percentage = false
		bar.max_value = 100.0
		bar.add_theme_stylebox_override("background", Game.sb(Color(1, 1, 1, 0.1), 3, 0, Color.TRANSPARENT, 0.0))
		bar.add_theme_stylebox_override("fill", Game.sb(Game.YEL, 3, 0, Color.TRANSPARENT, 0.0))
		row.add_child(bar)
		v.add_child(row)
		stat_bars[key[0]] = bar
	v.add_child(Game.label("Upgrade-Stufe: +2 %, max. 5. Credits pro Rennen.", 20, Color(1, 1, 1, 0.5), 0))
	stats_panel.visible = false


func _pick_vehicle(i: int) -> void:
	var v: Dictionary = Vehicles.stats(i, Game.veh_upgrades(i))
	veh_name.text = v["name"] + ("  · Motorrad" if v["type"] == "motorrad" else "")
	veh_desc.text = v["desc"]
	for key in stat_bars:
		var val: float = v[key]
		if key == "fuel":
			val = 2.0 - val   # kleiner Verbrauch = mehr Sparsamkeit
		var tw := create_tween()
		tw.tween_property(stat_bars[key], "value", clampf((val - 0.6) / 0.7 * 100.0, 5.0, 100.0), 0.25)
	if Game.vehicle != i:
		Game.vehicle = i
		_refresh_car()


## Tuning-Seite: Upgrades kaufen, Lack wählen, Fahrzeug übernehmen
func _open_tuning(i: int) -> void:
	tune_veh = i
	_pick_vehicle(i)
	_fill_tuning()
	_show_page("tuning")


func _fill_tuning(focus_key: String = "") -> void:
	for ch in tune_box.get_children():
		tune_box.remove_child(ch)
		ch.queue_free()
	var i := tune_veh
	var v: Dictionary = Vehicles.LIST[i]
	tune_box.add_child(Game.label(v["name"] + ("  ·  Motorrad" if v["type"] == "motorrad" else ""), 30, Game.YEL, 0))
	var up: Dictionary = Game.veh_upgrades(i)
	var focus_b: Button = null
	for kv in Game.UPGRADE_KEYS:
		var key: String = kv[0]
		var lv: int = up.get(key, 0)
		var cost := Game.upgrade_cost(i, key)
		var dots := "■".repeat(lv) + "□".repeat(Vehicles.UPGRADE_MAX - lv)
		var tag := ("%d C" % cost) if cost > 0 else "MAX"
		var b := _entry(tune_box, "%s   %s" % [kv[1].to_upper(), dots], _buy.bind(key), tag)
		b.custom_minimum_size.y = 58
		b.add_theme_font_size_override("font_size", 24)
		if cost <= 0 or cost > Game.credits:
			b.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
		if key == focus_key:
			focus_b = b
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 8)
	tune_box.add_child(prow)
	for c in PAINTS:
		var sw := Button.new()
		sw.custom_minimum_size = Vector2(46, 46)
		var st := Game.sb(Color(c), 23, 3, Color(1, 1, 1, 0.25), 0.0)
		var stf := Game.sb(Color(c), 23, 5, Color.WHITE, 0.0)
		sw.add_theme_stylebox_override("normal", st)
		sw.add_theme_stylebox_override("hover", stf)
		sw.add_theme_stylebox_override("focus", stf)
		sw.add_theme_stylebox_override("pressed", stf)
		sw.pressed.connect(_pick_paint.bind(Color(c)))
		sw.focus_entered.connect(_pick_paint.bind(Color(c)))
		prow.add_child(sw)
	var go := _entry(tune_box, "MIT DIESEM FAHRZEUG FAHREN", _confirm_vehicle.bind(i), "AKTIV" if Game.vehicle == i else "")
	go.custom_minimum_size.y = 62
	go.add_theme_color_override("font_color", Game.YEL)
	if focus_b != null:
		focus_b.grab_focus.call_deferred()


func _buy(key: String) -> void:
	var cost := Game.upgrade_cost(tune_veh, key)
	if cost <= 0:
		_toast("Schon auf Maximalstufe")
		return
	if not Game.buy_upgrade(tune_veh, key):
		_toast("Nicht genug Credits (%d nötig)" % cost)
		return
	credits_l.text = "Credits %d" % Game.credits
	_toast("Upgrade gekauft: -%d Credits" % cost)
	_pick_vehicle(tune_veh)
	_fill_tuning(key)


func _confirm_vehicle(i: int) -> void:
	_pick_vehicle(i)
	Game.save_settings()
	_toast(Vehicles.LIST[i]["name"] + " ausgewählt")


func _pick_paint(c: Color) -> void:
	Game.paint = c
	_refresh_car()
	Game.save_settings()


# ---------- Seitenwechsel ----------
func _show_page(id: String, push: bool = true) -> void:
	if push and page != "":
		history.append(page)
	page = id
	for k in pages:
		pages[k].visible = k == id
	var titles := {"main": "HAUPTMENÜ", "local": "LOKALES SPIEL", "online": "ONLINE", "garage": "GARAGE", "settings": "EINSTELLUNGEN", "setup": "RENNEN EINSTELLEN", "story": "STORY", "tuning": "TUNING"}
	page_title.text = titles.get(id, "")
	var parts := PackedStringArray()
	for h in history:
		parts.append(titles.get(h, ""))
	crumb.text = " / ".join(parts)
	stats_panel.visible = id == "garage" or id == "tuning"
	cam_near_to = 1.0 if id == "garage" or id == "tuning" else 0.0
	if credits_l != null:
		credits_l.text = "Credits %d" % Game.credits
	if setup_card != null:
		setup_card.visible = id == "setup"
	if id == "garage":
		_pick_vehicle(Game.vehicle)
	var p: Control = pages[id]
	p.modulate.a = 0.0
	p.position.x = -40.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(p, "modulate:a", 1.0, 0.22)
	tw.tween_property(p, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_focus_first(p, id == "garage")


func _focus_first(p: Control, garage: bool) -> void:
	for b in p.find_children("*", "Button", true, false):
		if not b.visible:
			continue
		if garage and (not b.has_meta("veh") or b.get_meta("veh") != Game.vehicle):
			continue
		b.grab_focus.call_deferred()
		return


func _back() -> void:
	if history.is_empty():
		return
	var prev: String = history.pop_back()
	_show_page(prev, false)


func _unhandled_input(e: InputEvent) -> void:
	if intro != null and (e is InputEventKey or e is InputEventJoypadButton) and e.is_pressed():
		_end_intro()
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("ui_cancel"):
		_back()
		get_viewport().set_input_as_handled()


func _open_setup(m: String) -> void:
	Game.mode = m
	if m == "cup" and not Game.cup_unlocked(Game.cup_sel):
		Game.cup_sel = 0
	var names := {"cup": "Cup: Rennen nacheinander, Punkte 10, 8, 6, 5, 4, 3, 2, 1", "single": "Einzelrennen", "time": "Zeitrennen: allein gegen die Uhr, keine Gadgets", "story": ""}
	setup_title.text = names[m]
	setup_track_row.visible = m == "single" or m == "time"
	setup_cup_row.visible = m == "cup"
	setup_bots_row.visible = m == "single" or m == "cup"
	setup_laps_row.visible = m != "time"
	setup_diff_row.visible = m != "time"
	setup_weather_row.visible = true
	for r in [setup_track_row, setup_cup_row, setup_weather_row]:
		for b in r.find_children("*", "Button", true, false):
			if b.has_meta("refresh"):
				b.get_meta("refresh").call()
	_update_setup_info()
	_show_page("setup")


## Story: Kapitelübersicht (jedes Kapitel ist ein Cup, Podest schaltet das nächste frei)
func _open_story() -> void:
	for ch in story_box.get_children():
		story_box.remove_child(ch)
		ch.queue_free()
	var intro_l := Game.label("Die Kurvenfieber-Tour durch Velaria: vom Bergdorf bis in die Hauptstadt. Ein Platz auf dem Podest schaltet das nächste Kapitel frei.", 21, Color(1, 1, 1, 0.65), 0)
	intro_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	intro_l.custom_minimum_size = Vector2(600, 0)
	story_box.add_child(intro_l)
	for c in Game.cups().size():
		var cup: Dictionary = Game.cups()[c]
		var tag := ""
		if not Game.cup_unlocked(c):
			tag = "GESPERRT"
		elif Game.cup_best.has(c):
			tag = "BESTER PLATZ %d" % Game.cup_best[c]
		else:
			tag = "NEU"
		var b := _entry(story_box, cup["sub"].to_upper(), _pick_story.bind(c), tag)
		b.add_theme_font_size_override("font_size", 25)
		b.tooltip_text = cup["name"]
		if not Game.cup_unlocked(c):
			b.add_theme_color_override("font_color", Color(1, 1, 1, 0.4))
	_show_page("story")


func _pick_story(c: int) -> void:
	if not Game.cup_unlocked(c):
		_toast("Erst das Kapitel davor aufs Podest fahren")
		return
	Game.cup_sel = c
	Game.bots = 7
	_open_setup("story")
	var cup: Dictionary = Game.cups()[c]
	setup_title.text = cup["sub"] + " · " + cup["name"]


func _update_setup_info() -> void:
	if Game.is_cup():
		var parts := PackedStringArray()
		for i in Game.cup_tracks():
			parts.append("%s (%d Runden)" % [Track.LAYOUTS[i]["name"], Game.laps_for(i)])
		setup_card_t.text = Game.cups()[Game.cup_sel]["name"]
		var txt := ", ".join(parts) + "."
		if Game.mode == "story":
			txt = Game.STORY_IN[Game.cup_sel] + "\n\n" + txt
		elif not Game.cup_unlocked(Game.cup_sel):
			txt = "Noch gesperrt: im Story-Modus freischalten. Zum Testen trotzdem spielbar.\n" + txt
		setup_info.text = txt
	elif Game.mode == "time":
		var bt: float = Game.best_times.get(Game.track_sel, -1.0)
		setup_card_t.text = Track.LAYOUTS[Game.track_sel]["name"]
		setup_info.text = "%s · %.1f km · %d Runden · Bestzeit: %s" % [Track.LAYOUTS[Game.track_sel]["name"], Game.track_len(Game.track_sel) / 1000.0, Game.laps_for(Game.track_sel), _fmt(bt) if bt >= 0.0 else "noch keine"]
	else:
		var L: Dictionary = Track.LAYOUTS[Game.track_sel]
		setup_card_t.text = L["name"]
		setup_info.text = "%s · %.1f km · %d Runden\n%s" % [L["kind"].capitalize(), Game.track_len(Game.track_sel) / 1000.0, Game.laps_for(Game.track_sel), L.get("story", "")]


func _fmt(x: float) -> String:
	return "%d:%05.2f" % [int(x / 60.0), fmod(x, 60.0)]


func _start() -> void:
	Game.save_settings()
	Game.start_cup()
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.35)
	tw.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/race.tscn"))


func _toast(msg: String) -> void:
	var l := Game.label(msg, 28, INK, 0)
	var p := PanelContainer.new()
	var s := Game.sb(Game.YEL, 6, 0, Color.TRANSPARENT, 14.0)
	s.skew = Vector2(0.22, 0)
	p.add_theme_stylebox_override("panel", s)
	p.add_child(l)
	p.position = Vector2(72, 940)
	add_child(p)
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


# ---------- Intro ----------
func _play_intro() -> void:
	intro = ColorRect.new()
	(intro as ColorRect).color = Color.BLACK
	intro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(intro)
	var title := Game.label("KURVENFIEBER", 140, Game.YEL, 0)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.pivot_offset = Vector2(960, 540)
	title.scale = Vector2(0.7, 0.7)
	title.modulate.a = 0.0
	intro.add_child(title)
	var bar := ColorRect.new()
	bar.color = Game.RED
	bar.position = Vector2(960, 640)
	bar.size = Vector2(0, 8)
	intro.add_child(bar)
	var tw := create_tween()
	tw.tween_property(title, "modulate:a", 1.0, 0.5)
	tw.parallel().tween_property(title, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(bar, "size:x", 640.0, 0.9).set_delay(0.2)
	tw.parallel().tween_property(bar, "position:x", 640.0, 0.9).set_delay(0.2)
	tw.tween_interval(0.9)
	tw.tween_callback(_end_intro)


func _end_intro() -> void:
	if intro == null:
		return
	var i := intro
	intro = null
	var tw := create_tween()
	tw.tween_property(i, "modulate:a", 0.0, 0.5)
	tw.tween_callback(i.queue_free)
