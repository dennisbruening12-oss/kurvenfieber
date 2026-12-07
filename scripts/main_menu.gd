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
var accent: ColorRect
var title_line: ColorRect
var dust: CPUParticles3D
var strips: Array[MeshInstance3D] = []
var ctl_box: VBoxContainer
var ctl_dev := "pad"
var listen: Dictionary = {}     # {action, slot, t, button}
var credits_l: Label
var tune_box: VBoxContainer
var tune_veh := 0
var veh_btns: Array[Button] = []
var show_veh := -1   # Fahrzeug auf der Drehscheibe (auch gesperrte zur Ansicht)
var prof: ProfilePages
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
	if Game.menu_return == "story":   # zurück aus der Story-Szene: gleich die Kapitelliste
		Game.menu_return = ""
		_show_page("local")
		_open_story()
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
	elif pg in ["video", "audio", "local", "profil", "main"]:
		_show_page(pg)
	elif pg == "skins":
		prof.fill_skins()
		_show_page("skins")
	elif pg == "shop":
		Game.loot_boxes = maxi(Game.loot_boxes, 1)
		_show_page("shop")
		prof._open_box()
		await get_tree().create_timer(2.5).timeout
	elif pg == "controls":
		_open_controls()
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


var whoosh_p: AudioStreamPlayer


func _whoosh() -> void:
	if not ResourceLoader.exists("res://assets/sfx/mond_whoosh.wav"):
		return
	if whoosh_p == null:
		whoosh_p = AudioStreamPlayer.new()
		whoosh_p.stream = load("res://assets/sfx/mond_whoosh.wav")
		whoosh_p.bus = Visuals.bus("Effekte")
		whoosh_p.volume_db = -6.0
		add_child(whoosh_p)
	whoosh_p.play()


var tick_p: AudioStreamPlayer

## kurzes Klicken der Loot-Box-Walze
func _tick_sfx() -> void:
	if not ResourceLoader.exists("res://assets/sfx/beep_kurz.wav"):
		return
	if tick_p == null:
		tick_p = AudioStreamPlayer.new()
		tick_p.stream = load("res://assets/sfx/beep_kurz.wav")
		tick_p.bus = Visuals.bus("Effekte")
		tick_p.volume_db = -14.0
		add_child(tick_p)
	tick_p.pitch_scale = randf_range(1.6, 1.9)
	tick_p.play()


# ---------- Diashow der Streckenbilder hinter den Menüs (nicht in der Garage) ----------
var slides: Array[TextureRect] = []
var floor_node: MeshInstance3D
var wall_node: MeshInstance3D
var slide_tex: Array = []
var slide_i := 0
var slide_t := 0.0
var slide_a := 0.0


func _build_slides() -> void:
	for i in 12:
		var p := "res://assets/ui/tracks/%d.jpg" % i
		if ResourceLoader.exists(p):
			slide_tex.append(p)
	if slide_tex.is_empty():
		return
	slide_tex.shuffle()
	for q in 2:
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.modulate.a = 0.0
		add_child(tr)
		slides.append(tr)
	slides[0].texture = load(slide_tex[0])


func _slides_tick(delta: float) -> void:
	if slides.is_empty():
		return
	var want := 0.0 if page in ["garage", "tuning", "skins", "shop"] else 1.0
	slide_a = move_toward(slide_a, want, delta * 1.5)
	# Garagenboden nur in der Garage, sonst sieht man die Streckenbilder
	if floor_node != null:
		floor_node.visible = slide_a < 0.5
		wall_node.visible = slide_a < 0.5
		for st in strips:
			st.visible = slide_a < 0.5
	slide_t += delta
	if slide_t > 7.0:
		slide_t = 0.0
		slide_i = (slide_i + 1) % slide_tex.size()
		var nxt := slides[1]
		nxt.texture = load(slide_tex[slide_i])
		slides.reverse()
	var cross := clampf(slide_t / 1.2, 0.0, 1.0)
	slides[0].modulate.a = slide_a * 0.8 * cross
	slides[1].modulate.a = slide_a * 0.8 * (1.0 - cross)
	# langsamer Zoom (Ken Burns)
	slides[0].scale = Vector2.ONE * (1.0 + slide_t * 0.006)
	slides[0].pivot_offset = slides[0].size * 0.5


# =====================================================================
#  3D-Hintergrund: Garage mit Drehteller
# =====================================================================
func _build_3d() -> void:
	var under := ColorRect.new()
	under.color = Color("070d0a")
	under.set_anchors_preset(Control.PRESET_FULL_RECT)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(under)
	_build_slides()
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	vp = SubViewport.new()
	vp.transparent_bg = true   # Streckenbilder liegen dahinter
	vp.msaa_3d = Viewport.MSAA_4X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	svc.add_child(vp)
	world = Node3D.new()
	vp.add_child(world)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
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
	floor_node = _mi(floor_mesh, floor_m, Vector3.ZERO)
	world.add_child(floor_node)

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
		var sm2: StandardMaterial3D = strip_m.duplicate()
		var strip := _mi(b, sm2, Vector3(-14.0 + i * 4.5, 3.5, -12.0 - (i % 2) * 2.0))
		world.add_child(strip)
		strips.append(strip)
	# schwebender Staub im Scheinwerferlicht
	dust = CPUParticles3D.new()
	dust.amount = 220
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(9, 4, 6)
	dust.position = Vector3(0, 3, 0)
	dust.direction = Vector3(0.3, 0.2, 0)
	dust.spread = 180.0
	dust.gravity = Vector3.ZERO
	dust.initial_velocity_min = 0.05
	dust.initial_velocity_max = 0.25
	var dq := QuadMesh.new()
	dq.size = Vector2(0.05, 0.05)
	dust.mesh = dq
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(1, 0.95, 0.8, 0.45)
	var rg := Gradient.new()
	rg.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var rt := GradientTexture2D.new()
	rt.gradient = rg
	rt.fill = GradientTexture2D.FILL_RADIAL
	rt.fill_from = Vector2(0.5, 0.5)
	rt.fill_to = Vector2(1.0, 0.5)
	rt.width = 32
	rt.height = 32
	dm.albedo_texture = rt
	dust.material_override = dm
	world.add_child(dust)
	var wall_m := StandardMaterial3D.new()
	wall_m.albedo_color = Color("101a15")
	wall_m.roughness = 0.6
	var wall := BoxMesh.new()
	wall.size = Vector3(60, 14, 0.5)
	wall_node = _mi(wall, wall_m, Vector3(0, 7, -15))
	world.add_child(wall_node)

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


func _refresh_car(preview: Dictionary = {}) -> void:
	if car_body != null:
		car_body.queue_free()
	car_body = Node3D.new()
	car_pivot.add_child(car_body)
	if show_veh < 0:
		show_veh = Game.vehicle
	var v: Dictionary = Vehicles.LIST[show_veh]
	var skin: Dictionary = Game.skins_for(show_veh).duplicate()
	skin.merge(preview, true)
	var paint_c := Skins.color_of(str(skin["lack"]))
	if not Visuals.make_car(car_body, paint_c, v["model"], skin):
		# Platzhalter, falls kein Modell vorhanden ist
		var m := StandardMaterial3D.new()
		m.albedo_color = paint_c
		m.metallic = 0.4
		m.roughness = 0.3
		var b := BoxMesh.new()
		b.size = Vector3(2.6, 0.6, 1.4)
		car_body.add_child(_mi(b, m, Vector3(0, 0.5, 0)))
	car_body.scale = Vector3.ONE * 1.15
	if ring_mat:
		var rc := Skins.rarity_col(str(skin.get("lack", "lack_gelb")))
		ring_mat.albedo_color = rc
		ring_mat.emission = rc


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
	# Leuchtstreifen pulsieren als Lauflicht
	for i in strips.size():
		var m: StandardMaterial3D = strips[i].material_override
		m.emission_energy_multiplier = 1.2 + 1.6 * pow(0.5 + 0.5 * sin(t * 1.6 - i * 0.7), 3.0)
	if not listen.is_empty():
		_listen_tick(delta)
	cam_near = lerpf(cam_near, cam_near_to, 1.0 - exp(-3.0 * delta))
	_place_camera()
	_slides_tick(delta)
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
	var normal := Game.sb(Color(1, 1, 1, 0.0), 12, 0, Color.TRANSPARENT, 18.0)
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	var focus := Game.sb(Color(1, 1, 1, 0.11), 12, 0, Color.TRANSPARENT, 18.0)
	focus.content_margin_top = 10
	focus.content_margin_bottom = 10
	focus.border_width_left = 5
	focus.border_color = Game.YEL
	focus.shadow_color = Color(0, 0, 0, 0.35)
	focus.shadow_size = 14
	var pressed := focus.duplicate()
	pressed.bg_color = Color(Game.YEL, 0.85)
	th.set_stylebox("normal", "Button", normal)
	th.set_stylebox("hover", "Button", focus)
	th.set_stylebox("pressed", "Button", pressed)
	th.set_stylebox("hover_pressed", "Button", pressed)
	th.set_stylebox("focus", "Button", focus)
	th.set_stylebox("disabled", "Button", normal)
	th.set_color("font_color", "Button", Color(1, 1, 1, 0.78))
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_pressed_color", "Button", INK)
	th.set_color("font_hover_pressed_color", "Button", INK)
	th.set_color("font_focus_color", "Button", Color.WHITE)
	th.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.35))
	th.set_font_size("font_size", "Button", 30)
	th.set_constant("outline_size", "Button", 0)
	# Schieberegler (Audio)
	th.set_stylebox("slider", "HSlider", Game.sb(Color(1, 1, 1, 0.14), 4, 0, Color.TRANSPARENT, 3.0))
	th.set_stylebox("grabber_area", "HSlider", Game.sb(Game.YEL, 4, 0, Color.TRANSPARENT, 3.0))
	th.set_stylebox("grabber_area_highlight", "HSlider", Game.sb(Game.YEL, 4, 0, Color.TRANSPARENT, 3.0))
	return th


## Glas-Panel (Infokarten)
func _glass(margin: float = 24.0) -> StyleBoxFlat:
	var st := Game.sb(Color(0.03, 0.05, 0.07, 0.72), 18, 1, Color(1, 1, 1, 0.09), margin)
	st.shadow_color = Color(0, 0, 0, 0.4)
	st.shadow_size = 24
	return st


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
	if ResourceLoader.exists("res://assets/ui/logo.png"):
		var lg := TextureRect.new()
		lg.texture = load("res://assets/ui/logo.png")
		lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		lg.position = Vector2(64, 28)
		lg.size = Vector2(420, 90)
		lg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(lg)
	else:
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
	prof = ProfilePages.new(self)
	top.add_child(prof.make_chip())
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
	title_line = ColorRect.new()
	title_line.color = Game.YEL
	title_line.position = Vector2(76, 290)
	title_line.size = Vector2(0, 4)
	add_child(title_line)
	accent = ColorRect.new()
	accent.color = Game.YEL
	accent.size = Vector2(5, 40)
	accent.position = Vector2(56, 330)
	accent.modulate.a = 0.0
	add_child(accent)
	col_box = Control.new()
	col_box.position = Vector2(72, 310)
	col_box.size = Vector2(620, 700)
	add_child(col_box)

	# Fußzeile
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 40)
	foot.position = Vector2(76, 1020)
	add_child(foot)
	foot.add_theme_constant_override("separation", 18)
	foot.add_child(_chip("✕  Auswählen"))
	foot.add_child(_chip("◯  Zurück"))
	foot.add_child(_chip("F11  Vollbild"))
	pad_l = Game.label("", 22, Game.YEL, 0)
	foot.add_child(pad_l)

	_build_pages()
	_build_stats_panel()


func _chip(txt: String) -> PanelContainer:
	var p := PanelContainer.new()
	var st := Game.sb(Color(1, 1, 1, 0.07), 22, 1, Color(1, 1, 1, 0.12), 10.0)
	st.content_margin_left = 18
	st.content_margin_right = 18
	p.add_theme_stylebox_override("panel", st)
	p.add_child(Game.label(txt, 22, Color.WHITE, 0))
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
	b.custom_minimum_size = Vector2(560, 66)
	b.pivot_offset = Vector2(0, 33)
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
	b.pivot_offset = Vector2(0, b.size.y * 0.5)
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2(1.035, 1.035), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if accent != null:
		# Leuchtstreifen links folgt dem gewählten Eintrag
		var y := b.get_global_rect().position.y + b.size.y * 0.5 - 20.0
		var ta := create_tween()
		ta.tween_property(accent, "global_position:y", y, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ta.parallel().tween_property(accent, "modulate:a", 1.0, 0.12)
	if page == "garage" and b.has_meta("veh"):
		_pick_vehicle(b.get_meta("veh"))


func _on_unfocus(b: Button) -> void:
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2.ONE, 0.14)


func _build_pages() -> void:
	var m := _page("main")
	_entry(m, "LOKALES SPIEL", func(): _show_page("local"))
	_entry(m, "ONLINE", func(): _show_page("online"))
	_entry(m, "PROFIL", func(): _show_page("profil"))
	_entry(m, "GARAGE", func(): _show_page("garage"))
	_entry(m, "SHOP", func(): _show_page("shop"), "LOOT-BOXEN")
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
	var skb := _entry(g, "SKINS", func():
		prof.fill_skins()
		_show_page("skins"), "LACK · REIFEN · SPUR")
	skb.add_theme_color_override("font_color", Game.YEL)
	for i in Vehicles.LIST.size():
		var v: Dictionary = Vehicles.LIST[i]
		var b := _entry(g, v["name"].to_upper(), _open_tuning.bind(i), _veh_tag(i))
		b.custom_minimum_size.y = 62
		b.add_theme_font_size_override("font_size", 28)
		b.set_meta("veh", i)
		veh_btns.append(b)
	g.add_child(Game.label("Kreuz: Fahrzeug tunen und auswählen", 20, Color(1, 1, 1, 0.55), 0))

	tune_box = _page("tuning")
	prof.build_profile(_page("profil"))
	prof.build_skins(_page("skins"))
	prof.build_shop(_page("shop"))

	var s := _page("settings")
	_entry(s, "VIDEO", func(): _show_page("video"))
	_entry(s, "AUDIO", func(): _show_page("audio"))
	_entry(s, "STEUERUNG", func(): _open_controls())
	_build_video(_page("video"))
	_build_audio(_page("audio"))
	ctl_box = _page("controls")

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
	setup_diff_row = _choice_row(su, "Gegner-Stärke", [["Einfach", 0], ["Normal", 1], ["Schwer", 2], ["Hardcore", 3]], Game.difficulty, _set_diff)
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
	setup_card.add_theme_stylebox_override("panel", _glass())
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
		b.add_theme_stylebox_override("normal", Game.sb(Color(1, 1, 1, 0.06), 23, 1, Color(1, 1, 1, 0.1), 12.0))
		var sel := Game.sb(Color(Game.YEL, 0.2), 23, 2, Game.YEL, 12.0)
		b.add_theme_stylebox_override("pressed", sel)
		b.add_theme_stylebox_override("hover_pressed", sel)
		b.add_theme_color_override("font_pressed_color", Game.YEL)
		b.add_theme_color_override("font_hover_pressed_color", Game.YEL)
		var foc := Game.sb(Color(1, 1, 1, 0.12), 23, 2, Color.WHITE, 12.0)
		b.add_theme_stylebox_override("focus", foc)
		b.add_theme_stylebox_override("hover", foc)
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
	stats_panel.add_theme_stylebox_override("panel", _glass())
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
	var changed := show_veh != i
	show_veh = i
	if Game.owns_vehicle(i) and Game.vehicle != i:
		Game.set_vehicle(i)
	if changed:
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
	if not Game.owns_vehicle(i):
		var how := "Gibt es für den Sieg beim Großen Preis im Story-Modus (mit Silberlack) oder hier im Shop." if i == Game.STORY_VEHICLE else "Gibt es in Loot-Boxen oder hier für Credits."
		var hl := Game.label(how, 21, Color(1, 1, 1, 0.6), 0)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD
		hl.custom_minimum_size = Vector2(560, 0)
		tune_box.add_child(hl)
		var price: int = Game.VEH_PRICES[i]
		var bb := _entry(tune_box, "FAHRZEUG KAUFEN", _buy_vehicle.bind(i), "%d C" % price)
		bb.custom_minimum_size.y = 62
		bb.add_theme_color_override("font_color", Game.YEL if Game.credits >= price else Color(1, 1, 1, 0.5))
		bb.grab_focus.call_deferred()
		return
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
	var lk: String = Game.equipped.get("lack", "lack_gelb")
	var sk_b := _entry(tune_box, "LACK: " + str(Skins.get_skin(lk).get("name", "")).to_upper(), func():
		prof.fill_skins()
		_show_page("skins"), Skins.RARITY_NAMES[Skins.rarity_of(lk)].to_upper())
	sk_b.add_theme_color_override("font_color", Skins.rarity_col(lk))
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


func _veh_tag(i: int) -> String:
	if not Game.owns_vehicle(i):
		return "GESPERRT"
	if Game.vehicle == i:
		return "AKTIV"
	return "MOTORRAD" if Vehicles.LIST[i]["type"] == "motorrad" else ""


func _refresh_veh_tags() -> void:
	for b in veh_btns:
		var i: int = b.get_meta("veh")
		var tg := _veh_tag(i)
		b.text = "  " + Vehicles.LIST[i]["name"].to_upper() + ("    " + tg if tg != "" else "")
		b.modulate = Color(1, 1, 1, 1.0 if Game.owns_vehicle(i) else 0.6)


func _buy_vehicle(i: int) -> void:
	var price: int = Game.VEH_PRICES[i]
	if not Game.buy_vehicle(i):
		_toast("Nicht genug Credits (%d nötig)" % price)
		return
	Game.set_vehicle(i)
	Game.save_settings()
	_toast(Vehicles.LIST[i]["name"] + " gekauft!")
	if credits_l != null:
		credits_l.text = "Credits %d" % Game.credits
	_refresh_veh_tags()
	_refresh_car()
	_fill_tuning()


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
	var titles := {"main": "HAUPTMENÜ", "local": "LOKALES SPIEL", "online": "ONLINE", "garage": "GARAGE", "settings": "EINSTELLUNGEN", "setup": "RENNEN EINSTELLEN", "story": "STORY", "tuning": "TUNING", "video": "VIDEO", "audio": "AUDIO", "controls": "STEUERUNG", "profil": "PROFIL", "skins": "SKINS", "shop": "SHOP"}
	page_title.text = titles.get(id, "")
	var parts := PackedStringArray()
	for h in history:
		parts.append(titles.get(h, ""))
	crumb.text = " / ".join(parts)
	stats_panel.visible = id == "garage" or id == "tuning"
	var near_new := 1.0 if id in ["garage", "tuning", "skins", "shop"] else 0.0
	if near_new != cam_near_to:
		_whoosh()   # Kamerafahrt zur Garage und zurück
	cam_near_to = near_new
	if id == "shop" and prof != null:
		prof.refresh_shop()
	if id == "profil" and prof != null:
		prof.refresh()
	if credits_l != null:
		credits_l.text = "Credits %d" % Game.credits
	if setup_card != null:
		setup_card.visible = id == "setup"
	if id == "garage":
		_refresh_veh_tags()
		_pick_vehicle(Game.vehicle)
	elif not id in ["tuning", "skins", "shop"] and show_veh != Game.vehicle and car_pivot != null:
		show_veh = Game.vehicle
		_refresh_car()
	var p: Control = pages[id]
	p.modulate.a = 0.0
	p.position.x = -60.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(p, "modulate:a", 1.0, 0.28)
	tw.tween_property(p, "position:x", 0.0, 0.38).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	# Einträge nacheinander einblenden
	var i := 0
	for ch in p.get_children():
		if ch is CanvasItem:
			ch.modulate.a = 0.0
			var tc := create_tween()
			tc.tween_interval(0.035 * i)
			tc.tween_property(ch, "modulate:a", 1.0, 0.22)
			i += 1
	# Titel und Linie
	page_title.modulate.a = 0.0
	page_title.position.x = 52.0
	var tt := create_tween().set_parallel(true)
	tt.tween_property(page_title, "modulate:a", 1.0, 0.25)
	tt.tween_property(page_title, "position:x", 72.0, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	title_line.size.x = 0.0
	tt.tween_property(title_line, "size:x", 120.0, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	accent.modulate.a = 0.0
	_focus_first(p, id == "garage")


func _focus_first(p: Control, garage: bool) -> void:
	for b in p.find_children("*", "Button", true, false):
		if not _shown_in(b, p) or b.focus_mode == Control.FOCUS_NONE:
			continue
		if garage and (not b.has_meta("veh") or b.get_meta("veh") != Game.vehicle):
			continue
		b.grab_focus.call_deferred()
		return


## sichtbar bis hoch zur Seite (versteckte Zeilen wie die Streckenwahl im Cup zählen nicht)
func _shown_in(c: Control, p: Control) -> bool:
	var n: Node = c
	while n != null and n != p:
		if n is CanvasItem and not n.visible:
			return false
		n = n.get_parent()
	return true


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
	# Skins: Reiter mit L1/R1 (Tastatur Q/E)
	if page == "skins" and prof != null and e.is_pressed() and not e.is_echo():
		var d := 0
		if e is InputEventJoypadButton:
			d = -1 if e.button_index == JOY_BUTTON_LEFT_SHOULDER else (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else 0)
		elif e is InputEventKey:
			d = -1 if e.keycode == KEY_Q else (1 if e.keycode == KEY_E else 0)
		if d != 0:
			prof.tab(d)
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
	setup_laps_row.visible = m != "time" and m != "story"
	setup_diff_row.visible = m != "time"
	setup_weather_row.visible = m != "story"   # Story: Tageszeit und Wetter gibt das Kapitel vor
	for r in [setup_track_row, setup_cup_row, setup_weather_row]:
		for b in r.find_children("*", "Button", true, false):
			if b.has_meta("refresh"):
				b.get_meta("refresh").call()
	_update_setup_info()
	_show_page("setup")


## Story: Kapitelübersicht (10 Kapitel = 10 Rennen, Platz 1 bis 6 schaltet das nächste frei; Texte in data/story.json)
func _open_story() -> void:
	for ch in story_box.get_children():
		story_box.remove_child(ch)
		ch.queue_free()
	var done := Game.story_open >= Story.count()
	var txt := "Das Fieber von Velaria: zehn Rennen vom Bergdorf bis zum Großen Preis in Aurelia. Mindestens Platz %d schaltet das nächste Kapitel frei." % Story.PASS
	if done:
		txt = "Fieberroute geschafft! " + ("Der Komet gehört dir." if Game.story_won else "Gewinne den Großen Preis, um den Kometen zu holen.")
	var intro_l := Game.label(txt, 21, Color(1, 1, 1, 0.65), 0)
	intro_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	intro_l.custom_minimum_size = Vector2(600, 0)
	story_box.add_child(intro_l)
	story_box.add_theme_constant_override("separation", 4)
	var first: Button = null
	for c in Story.count():
		var tag := ""
		if c > Game.story_open:
			tag = "GESPERRT"
		elif Game.story_best.has(c) and int(Game.story_best[c]) <= Story.PASS:
			tag = "PLATZ %d%s" % [Game.story_best[c], " · BONUS" if Game.story_bonus.has(c) else ""]
		else:
			tag = "NEU"
		var b := _entry(story_box, "%d  %s" % [c + 1, str(Story.chapter(c).get("title", "")).to_upper()], _pick_story.bind(c), tag)
		b.add_theme_font_size_override("font_size", 22)
		b.custom_minimum_size = Vector2(600, 46)
		b.tooltip_text = Track.LAYOUTS[Story.track(c)]["name"]
		if c > Game.story_open:
			b.add_theme_color_override("font_color", Color(1, 1, 1, 0.4))
		if c == mini(Game.story_open, Story.count() - 1):
			first = b
	_show_page("story")
	if first != null:
		first.grab_focus.call_deferred()


func _pick_story(c: int) -> void:
	if c > Game.story_open:
		_toast("Erst das Kapitel davor schaffen (mindestens Platz %d)" % Story.PASS)
		return
	Game.story_ch = c
	Game.bots = 7
	_open_setup("story")
	setup_title.text = Story.title(c)


func _update_setup_info() -> void:
	if Game.is_story():
		var c := Game.story_ch
		var tr := Story.track(c)
		setup_card_t.text = Story.title(c)
		setup_info.text = "%s · %d Runden · 8 Fahrer\nZiel: mindestens Platz %d\nBonusziel: %s" % [Track.LAYOUTS[tr]["name"], Game.laps_for(tr), Story.PASS, Story.bonus_text(c)]
	elif Game.is_cup():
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
	tw.tween_callback(func():
		if Game.is_story():
			Game.story_phase = "in"
			get_tree().change_scene_to_file("res://scenes/story.tscn")
			return
		# Ladebildschirm schon hier zeigen, damit der Aufbau der Strecke nicht wie ein Hänger aussieht
		var lay: Dictionary = Track.LAYOUTS[Game.current_track()]
		Loading.make(self, str(lay.get("name", "")), "Strecke wird aufgebaut …", str(lay.get("id", "")))
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().change_scene_to_file("res://scenes/race.tscn"))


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


# =====================================================================
#  Einstellungen: Video, Audio, Steuerung
# =====================================================================
## Kompakte Zeile: Bezeichnung links, Blätter-Button rechts (links/rechts oder Kreuz)
func _opt_row(parent: Control, title: String, names: Array, getter: Callable, setter: Callable) -> Button:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var l := Game.label(title, 22, Color(1, 1, 1, 0.8), 0)
	l.custom_minimum_size = Vector2(250, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(l)
	var b := Button.new()
	b.custom_minimum_size = Vector2(320, 50)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_stylebox_override("normal", Game.sb(Color(1, 1, 1, 0.06), 23, 1, Color(1, 1, 1, 0.1), 10.0))
	var foc := Game.sb(Color(1, 1, 1, 0.12), 23, 2, Game.YEL, 10.0)
	b.add_theme_stylebox_override("focus", foc)
	b.add_theme_stylebox_override("hover", foc)
	b.add_theme_color_override("font_focus_color", Game.YEL)
	b.add_theme_color_override("font_hover_color", Game.YEL)
	var upd := func() -> void:
		b.text = "◀   " + str(names[getter.call()]) + "   ▶"
	upd.call()
	var step := func(d: int) -> void:
		setter.call(posmod(getter.call() + d, names.size()))
		upd.call()
		Game.save_settings()
		_refresh_opts()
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
	b.add_to_group("opt_btn")
	hb.add_child(b)
	parent.add_child(hb)
	return b


func _refresh_opts() -> void:
	for b in get_tree().get_nodes_in_group("opt_btn"):
		b.get_meta("refresh").call()


func _scroll_page(p: VBoxContainer) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(620, 640)
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return v


const RESOLUTIONS := [[1280, 720], [1600, 900], [1920, 1080], [2560, 1440], [3840, 2160]]
const QUAL := ["niedrig", "mittel", "hoch", "ultra"]


func _gfx_idx(key: String, vals: Array) -> int:
	var i := vals.find(Game.gfx[key])
	return maxi(0, i)


func _gfx_set(key: String, vals: Array, i: int) -> void:
	Game.gfx[key] = vals[i]
	if key != "quality" and Game.QUALITY.has(Game.gfx["quality"]) and Game.QUALITY[Game.gfx["quality"]].has(key):
		Game.gfx["quality"] = "eigene"
	Game.apply_video()


func _build_video(p: VBoxContainer) -> void:
	var v := _scroll_page(p)
	_opt_row(v, "Grafikqualität", ["Niedrig", "Mittel", "Hoch", "Ultra", "Eigene"], func() -> int:
		var i := QUAL.find(Game.gfx["quality"])
		return i if i >= 0 else 4, func(i: int) -> void:
			if i < 4:
				Game.set_quality(QUAL[i]))
	_opt_row(v, "Anzeige", ["Vollbild", "Randloses Fenster", "Fenster"], func() -> int: return _gfx_idx("window", ["vollbild", "randlos", "fenster"]), func(i: int) -> void: _gfx_set("window", ["vollbild", "randlos", "fenster"], i))
	var rn := []
	for r in RESOLUTIONS:
		rn.append("%d × %d" % r)
	_opt_row(v, "Fenstergröße", rn, func() -> int:
		for i in RESOLUTIONS.size():
			if int(RESOLUTIONS[i][0]) == int(Game.gfx["res"][0]):
				return i
		return 2, func(i: int) -> void: _gfx_set("res", RESOLUTIONS, i))
	_opt_row(v, "VSync", ["An", "Aus"], func() -> int: return 0 if Game.gfx["vsync"] else 1, func(i: int) -> void: _gfx_set("vsync", [true, false], i))
	_opt_row(v, "Bildrate begrenzen", ["Frei", "60", "120", "144", "165", "240"], func() -> int: return _gfx_idx("fps", [0, 60, 120, 144, 165, 240]), func(i: int) -> void: _gfx_set("fps", [0, 60, 120, 144, 165, 240], i))
	_opt_row(v, "Kantenglättung", ["TAA", "MSAA 4×", "FXAA", "Aus"], func() -> int: return _gfx_idx("aa", ["taa", "msaa", "fxaa", "aus"]), func(i: int) -> void: _gfx_set("aa", ["taa", "msaa", "fxaa", "aus"], i))
	_opt_row(v, "Render-Auflösung", ["100 %", "85 % (FSR)", "75 % (FSR)", "60 % (FSR)"], func() -> int: return _gfx_idx("scale", [1.0, 0.85, 0.75, 0.6]), func(i: int) -> void: _gfx_set("scale", [1.0, 0.85, 0.75, 0.6], i))
	_opt_row(v, "Schatten", ["Niedrig", "Mittel", "Hoch", "Ultra"], func() -> int: return clampi(int(Game.gfx["shadows"]), 0, 3), func(i: int) -> void: _gfx_set("shadows", [0, 1, 2, 3], i))
	_opt_row(v, "Umgebungsverdeckung", ["An", "Aus"], func() -> int: return 0 if Game.gfx["ssao"] else 1, func(i: int) -> void: _gfx_set("ssao", [true, false], i))
	_opt_row(v, "Spiegelungen", ["An", "Aus"], func() -> int: return 0 if Game.gfx["ssr"] else 1, func(i: int) -> void: _gfx_set("ssr", [true, false], i))
	_opt_row(v, "Leuchteffekte", ["An", "Aus"], func() -> int: return 0 if Game.gfx["glow"] else 1, func(i: int) -> void: _gfx_set("glow", [true, false], i))
	_opt_row(v, "Indirektes Licht", ["An", "Aus"], func() -> int: return 0 if Game.gfx["gi"] else 1, func(i: int) -> void: _gfx_set("gi", [true, false], i))
	_opt_row(v, "Volumennebel", ["An", "Aus"], func() -> int: return 0 if Game.gfx["fog"] else 1, func(i: int) -> void: _gfx_set("fog", [true, false], i))
	_opt_row(v, "Sichtweite", ["Nah", "Mittel", "Weit", "Sehr weit"], func() -> int: return _gfx_idx("view", [0.6, 0.8, 1.0, 1.3]), func(i: int) -> void: _gfx_set("view", [0.6, 0.8, 1.0, 1.3], i))


func _build_audio(p: VBoxContainer) -> void:
	for kv in [["master", "Gesamtlautstärke"], ["music", "Musik"], ["sfx", "Effekte und Motoren"], ["voice", "Sprecher"]]:
		var key: String = kv[0]
		var box := VBoxContainer.new()
		var hl := HBoxContainer.new()
		var l := Game.label(kv[1], 22, Color(1, 1, 1, 0.8), 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hl.add_child(l)
		var val := Game.label("%d %%" % roundi(Game.vol[key] * 100.0), 22, Game.YEL, 0)
		hl.add_child(val)
		box.add_child(hl)
		var sl := HSlider.new()
		sl.min_value = 0
		sl.max_value = 100
		sl.step = 5
		sl.value = roundf(Game.vol[key] * 100.0)
		sl.custom_minimum_size = Vector2(580, 36)
		sl.focus_mode = Control.FOCUS_ALL
		sl.add_theme_stylebox_override("focus", Game.sb(Color(1, 1, 1, 0.0), 8, 2, Game.YEL, 2.0))
		sl.value_changed.connect(func(x: float) -> void:
			Game.vol[key] = x / 100.0
			val.text = "%d %%" % roundi(x)
			Game.apply_audio())
		sl.drag_ended.connect(func(_c: bool) -> void: Game.save_settings())
		sl.focus_exited.connect(Game.save_settings)
		box.add_child(sl)
		p.add_child(box)
	p.add_child(Game.label("Links/rechts ändert den Wert.", 19, Color(1, 1, 1, 0.5), 0))


# ---------- Steuerung ----------
func _open_controls() -> void:
	_fill_controls()
	_show_page("controls")


func _fill_controls(focus_name: String = "") -> void:
	for ch in ctl_box.get_children():
		ctl_box.remove_child(ch)
		ch.queue_free()
	ctl_box.add_theme_constant_override("separation", 6)
	var dev_row := _choice_row(ctl_box, "Gerät", [["Controller", 0], ["Tastatur", 1]], 0 if ctl_dev == "pad" else 1, func(i: int) -> void:
		ctl_dev = "pad" if i == 0 else "key"
		_fill_controls("dev"))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	for h in [["Aktion", 230], ["Haupt", 180], ["Alternativ", 180]]:
		var hl := Game.label(h[0], 18, Color(1, 1, 1, 0.5), 0)
		hl.custom_minimum_size = Vector2(h[1], 0)
		head.add_child(hl)
	ctl_box.add_child(head)
	var focus_b: Control = dev_row.find_children("*", "Button", true, false)[0 if ctl_dev == "pad" else 1] if focus_name == "dev" else null
	for a in Controls.ACTIONS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var l := Game.label(a[1], 21, Color.WHITE, 0)
		l.custom_minimum_size = Vector2(230, 0)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(l)
		for slot in 2:
			var b := Button.new()
			b.custom_minimum_size = Vector2(180, 48)
			b.add_theme_font_size_override("font_size", 20)
			b.add_theme_stylebox_override("normal", Game.sb(Color(1, 1, 1, 0.06), 12, 1, Color(1, 1, 1, 0.1), 8.0))
			var foc := Game.sb(Color(1, 1, 1, 0.12), 12, 2, Game.YEL, 8.0)
			b.add_theme_stylebox_override("focus", foc)
			b.add_theme_stylebox_override("hover", foc)
			b.add_theme_color_override("font_focus_color", Game.YEL)
			b.text = Controls.label(Game.binds[ctl_dev][a[0]][slot])
			b.clip_text = true
			b.pressed.connect(_start_listen.bind(a[0], slot, b))
			b.mouse_entered.connect(b.grab_focus)
			row.add_child(b)
			if focus_name == "%s:%d" % [a[0], slot]:
				focus_b = b
		ctl_box.add_child(row)
	var info := Game.label("Feld wählen, dann die neue Taste drücken. Jede Taste gilt nur für eine Aktion: wird sie neu vergeben, wird sie bei der alten Aktion entfernt.", 18, Color(1, 1, 1, 0.55), 0)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	info.custom_minimum_size = Vector2(600, 0)
	ctl_box.add_child(info)
	var rs := _entry(ctl_box, "STANDARD WIEDERHERSTELLEN", func() -> void:
		Game.binds[ctl_dev] = Controls.defaults()[ctl_dev]
		Controls.apply(Game.binds)
		Game.save_settings()
		_toast("Standardbelegung wiederhergestellt")
		_fill_controls())
	rs.custom_minimum_size.y = 54
	rs.add_theme_font_size_override("font_size", 22)
	if focus_b != null:
		focus_b.grab_focus.call_deferred()


func _start_listen(action: String, slot: int, b: Button) -> void:
	listen = {"action": action, "slot": slot, "t": 0.0, "b": b}
	b.text = "Taste drücken …"


func _listen_tick(delta: float) -> void:
	listen["t"] += delta
	var b: Button = listen["b"]
	var left := 5.0 - float(listen["t"])
	b.text = "Taste drücken … %d" % ceili(left)
	if left <= 0.0:
		var key := "%s:%d" % [listen["action"], listen["slot"]]
		listen = {}
		_fill_controls(key)


func _input(e: InputEvent) -> void:
	if listen.is_empty():
		return
	get_viewport().set_input_as_handled()
	if float(listen["t"]) < 0.3:
		return
	var bnd := Controls.from_event(e, ctl_dev)
	if bnd.is_empty():
		return
	var key := "%s:%d" % [listen["action"], listen["slot"]]
	Controls.assign(Game.binds, ctl_dev, listen["action"], listen["slot"], bnd)
	Controls.apply(Game.binds)
	Game.save_settings()
	listen = {}
	_fill_controls(key)
