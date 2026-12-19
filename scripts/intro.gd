class_name IntroScene
extends Node3D
## Intro beim Spielstart: Kameraflug durch eine nächtliche, nasse Stadtstraße, drei Autos rasen vorbei,
## dann Kamerakran nach oben und das Kurvenfieber-Logo. Jede Taste überspringt. Danach Hauptmenü.
## Musik: res://assets/music/menu.(ogg|mp3) läuft weiter ins Menü (Knoten "MenuMusic" am Baum-Root).

const NEXT := "res://scenes/main_menu.tscn"
const LEN := 10.5            # Gesamtlänge in Sekunden
const ROAD_HW := 7.5         # halbe Straßenbreite
const CAR_SPEED := 46.0      # m/s

var t := 0.0
var cam: Camera3D
var cars: Array[Node3D] = []
var car_z0: Array[float] = []
var ui: CanvasLayer
var logo: TextureRect
var logo_mat: ShaderMaterial
var backdrop: TextureRect
var bar: ColorRect
var sub: Label
var fade: ColorRect
var leaving := false
var rng := RandomNumberGenerator.new()
var shot_at := -1.0
var shot_path := ""


func _ready() -> void:
	rng.seed = 8
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_at = float(a.split("=")[1])
		elif a.begins_with("--shotpath="):
			shot_path = a.split("=")[1]
	_env()
	_street()
	_buildings()
	_lights()
	_cars()
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 1500.0
	add_child(cam)
	cam.make_current()
	_ui()
	start_menu_music(get_tree())
	_update_cam()


## Menümusik einmalig starten; bleibt über Szenenwechsel hinweg bestehen (Root-Knoten).
static func start_menu_music(tree: SceneTree) -> void:
	if tree.root.has_node("MenuMusic"):
		var old: AudioStreamPlayer = tree.root.get_node("MenuMusic")
		if not old.playing:
			old.volume_db = -8.0
			old.play()
		return
	var st: AudioStream = Visuals._stream("res://assets/music/menu.ogg", true)
	if st == null:
		return
	var p := AudioStreamPlayer.new()
	p.name = "MenuMusic"
	p.stream = st
	p.volume_db = -8.0
	p.bus = Visuals.bus("Musik")
	tree.root.add_child.call_deferred(p)
	p.autoplay = true


## Menümusik ausblenden (z. B. beim Rennstart).
static func stop_menu_music(tree: SceneTree) -> void:
	if not tree.root.has_node("MenuMusic"):
		return
	var p: AudioStreamPlayer = tree.root.get_node("MenuMusic")
	var tw := p.create_tween()
	tw.tween_property(p, "volume_db", -60.0, 1.2)
	tw.tween_callback(p.stop)


# ---------- Welt ----------
func _env() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("070b18")
	sm.sky_horizon_color = Color("2a2440")
	sm.ground_horizon_color = Color("1a1626")
	sm.ground_bottom_color = Color("05060a")
	sm.sun_angle_max = 0.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("39405a")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 1.0
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 0.9
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.fog_enabled = true
	env.fog_light_color = Color("2b2540")
	env.fog_density = 0.006
	env.volumetric_fog_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("8fa4ff")
	moon.light_energy = 0.25
	moon.rotation_degrees = Vector3(-35, 30, 0)
	add_child(moon)


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _street() -> void:
	# nasser Asphalt: dunkel, spiegelnd
	var road := Visuals.asphalt_mat()
	road.albedo_color = Color(0.32, 0.32, 0.35)
	road.roughness = 0.1
	road.metallic = 0.15
	var pm := PlaneMesh.new()
	pm.size = Vector2(ROAD_HW * 2.0, 700.0)
	var r := MeshInstance3D.new()
	r.mesh = pm
	r.material_override = road
	r.position = Vector3(0, 0, -250)
	add_child(r)
	# Gehwege
	var walk := StandardMaterial3D.new()
	walk.albedo_color = Color("3a3a40")
	walk.roughness = 0.35
	if ResourceLoader.exists("res://assets/textures/concrete.jpg"):
		walk.albedo_texture = load("res://assets/textures/concrete.jpg")
		walk.uv1_triplanar = true
		walk.uv1_scale = Vector3(0.25, 0.25, 0.25)
	for side in [-1.0, 1.0]:
		_box(Vector3(6.0, 0.25, 700.0), Vector3(side * (ROAD_HW + 3.0), 0.12, -250), walk)
	# Boden der ganzen Stadt (sonst stehen die Häuser im Leeren)
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color("2a2a2f")
	ground.roughness = 0.6
	if ResourceLoader.exists("res://assets/textures/concrete.jpg"):
		ground.albedo_texture = load("res://assets/textures/concrete.jpg")
		ground.uv1_triplanar = true
		ground.uv1_world_triplanar = true
		ground.uv1_scale = Vector3(0.08, 0.08, 0.08)
	var gp := PlaneMesh.new()
	gp.size = Vector2(3000.0, 3000.0)
	var g := MeshInstance3D.new()
	g.mesh = gp
	g.material_override = ground
	g.position = Vector3(0, -0.03, -250)
	add_child(g)
	# Markierungen: Mittelstreifen gestrichelt, Randlinien durchgezogen
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.92, 0.92, 0.9)
	paint.roughness = 0.4
	paint.emission_enabled = true
	paint.emission = Color(0.9, 0.9, 0.85)
	paint.emission_energy_multiplier = 0.12
	var z := 80.0
	while z > -600.0:
		_box(Vector3(0.18, 0.02, 4.0), Vector3(0, 0.01, z), paint)
		z -= 10.0
	for side in [-1.0, 1.0]:
		_box(Vector3(0.15, 0.02, 700.0), Vector3(side * (ROAD_HW - 0.4), 0.01, -250), paint)


func _buildings() -> void:
	var pool: Array = []
	for n in Props.names("towers", "SM_TrimBuilding"):
		pool.append(["towers", n])
	for n in Props.names("city"):
		var sz := Props.size("city", n)
		if sz.y > 12.0 and sz.x > 8.0 and sz.z > 8.0:
			pool.append(["city", n])
	if pool.is_empty():
		return
	var sh: Shader = load("res://shaders/building_night.gdshader")
	var done := {}
	for row in 3:
		_row(pool, sh, done, row)


func _row(pool: Array, sh: Shader, done: Dictionary, row: int) -> void:
	# Reihe 0 an der Straße, dahinter versetzte Reihen, damit keine Lücken ins Leere zeigen
	var extra: float = [0.0, 34.0, 70.0][row]
	for side in [-1.0, 1.0]:
		var z := 70.0 - row * 9.0
		while z > -620.0:
			var pick: Array = pool[rng.randi() % pool.size()]
			var sz := Props.size(pick[0], pick[1])
			var depth := maxf(sz.x, sz.z)
			var x: float = side * (ROAD_HW + 6.5 + extra + depth * 0.5)
			var yaw := PI * 0.5 if side < 0.0 else -PI * 0.5
			var mi := Props.one(self, pick[0], pick[1], Transform3D(Basis(Vector3.UP, yaw), Vector3(x, 0, z - sz.z * 0.5)))
			if mi != null and not done.has(mi.mesh):
				done[mi.mesh] = true
				_night(mi.mesh, sh)
			z -= minf(sz.x, sz.z) + (rng.randf_range(0.5, 3.0) if row == 0 else rng.randf_range(-2.0, 1.0))


func _night(m: Mesh, sh: Shader) -> void:
	for s in m.get_surface_count():
		var mat := m.surface_get_material(s)
		if mat is StandardMaterial3D and mat.albedo_texture != null:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("albedo_tex", mat.albedo_texture)
			sm.set_shader_parameter("albedo_col", mat.albedo_color)
			m.surface_set_material(s, sm)


func _lights() -> void:
	var nm := "RK_Street_Light_Single_Arm"
	var head_m := StandardMaterial3D.new()
	head_m.albedo_color = Color("fff2d0")
	head_m.emission_enabled = true
	head_m.emission = Color("ffd9a0")
	head_m.emission_energy_multiplier = 8.0
	var i := 0
	var z := 60.0
	while z > -600.0:
		var side := 1.0 if i % 2 == 0 else -1.0
		var x := side * (ROAD_HW + 1.2)
		# Arm liegt im Bausatz entlang +X und soll zur Fahrbahn zeigen
		var yaw := PI if side > 0.0 else 0.0
		Props.one(self, "road", nm, Transform3D(Basis(Vector3.UP, yaw), Vector3(x, 0.25, z)))
		var hx := x - side * 2.1
		_box(Vector3(0.9, 0.12, 0.45), Vector3(hx, 8.15, z), head_m)
		if z > -260.0:
			var l := OmniLight3D.new()
			l.light_color = Color("ffcf94")
			l.light_energy = 3.2
			l.omni_range = 24.0
			l.omni_attenuation = 1.3
			l.position = Vector3(hx, 7.4, z)
			add_child(l)
		# farbige Schaufenster-Lichter am Straßenrand
		if i % 3 == 1:
			var c := Color.from_hsv(rng.randf(), 0.7, 1.0)
			var sl := OmniLight3D.new()
			sl.light_color = c
			sl.light_energy = 2.0
			sl.omni_range = 9.0
			sl.position = Vector3(-side * (ROAD_HW + 5.5), 1.6, z - 8.0)
			add_child(sl)
		i += 1
		z -= 22.0


func _cars() -> void:
	var cols := [Color("f5c518"), Color("e5482f"), Color("2f7de5")]
	var models := ["shc_a01", "konzept", "shc_b01@suv"]
	var lane := [-3.2, 3.0, -0.2]
	var lead := [0.0, -9.0, -17.0]
	var tail := StandardMaterial3D.new()
	tail.albedo_color = Color(1, 0.1, 0.05)
	tail.emission_enabled = true
	tail.emission = Color(1, 0.08, 0.03)
	tail.emission_energy_multiplier = 6.0
	for k in 3:
		var body := Node3D.new()
		add_child(body)
		# Modell um 90° drehen, damit die Front nach -Z (Fahrtrichtung) zeigt
		var holder := Node3D.new()
		holder.rotation.y = PI * 0.5
		body.add_child(holder)
		if not Visuals.make_car(holder, cols[k], models[k]):
			Visuals.make_car(holder, cols[k])
		# Rücklichter und Scheinwerfer
		var tl := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.5, 0.08, 0.05)
		tl.mesh = bm
		tl.material_override = tail
		tl.position = Vector3(0, 0.75, 2.05)
		body.add_child(tl)
		var hl := SpotLight3D.new()
		hl.light_color = Color("e8f0ff")
		hl.light_energy = 6.0
		hl.spot_range = 45.0
		hl.spot_angle = 28.0
		hl.position = Vector3(0, 0.7, -2.2)
		hl.rotation_degrees = Vector3(-6, 0, 0)
		body.add_child(hl)
		body.position = Vector3(lane[k], 0.0, 0.0)
		cars.append(body)
		car_z0.append(70.0 + lead[k])


# ---------- Ablauf ----------
func _ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	# Abdunklung hinter dem Logo, damit Schrift und Logo vor der hellen Stadt gut lesbar sind
	backdrop = TextureRect.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(0.01, 0.015, 0.03, 0.82))
	gr.set_color(1, Color(0.01, 0.015, 0.03, 0.0))
	gr.add_point(0.55, Color(0.01, 0.015, 0.03, 0.55))
	g.gradient = gr
	backdrop.texture = g
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.modulate.a = 0.0
	root.add_child(backdrop)
	logo = TextureRect.new()
	logo.texture = load("res://assets/ui/logo.png") if ResourceLoader.exists("res://assets/ui/logo.png") else null
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_preset(Control.PRESET_CENTER)
	logo.offset_left = -560
	logo.offset_right = 560
	logo.offset_top = -200
	logo.offset_bottom = 94
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_mat = ShaderMaterial.new()
	logo_mat.shader = load("res://shaders/ui_shine.gdshader")
	logo_mat.set_shader_parameter("reveal", 0.0)
	logo.material = logo_mat
	root.add_child(logo)
	bar = ColorRect.new()
	bar.color = Game.RED
	bar.size = Vector2(0, 10)
	root.add_child(bar)
	sub = Game.label("DIE TOUR DURCH VELARIA", 36, Color(1, 1, 1, 0.95), 0)
	sub.add_theme_font_override("font", MenuUI.font("b"))
	sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	sub.add_theme_constant_override("shadow_offset_y", 3)
	sub.add_theme_constant_override("shadow_outline_size", 10)
	sub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub.offset_top = 420
	sub.modulate.a = 0.0
	root.add_child(sub)
	var hint := Game.label("Beliebige Taste: Überspringen", 20, Color(1, 1, 1, 0.4), 0)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.offset_left = -360
	hint.offset_top = -46
	root.add_child(hint)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)


func _input(e: InputEvent) -> void:
	if (e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton) and e.is_pressed():
		_leave()


func _leave() -> void:
	if leaving:
		return
	leaving = true
	Game.intro_shown = true
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.45)
	tw.tween_callback(func(): get_tree().change_scene_to_file(NEXT))


func _process(delta: float) -> void:
	if shot_at >= 0.0:
		# Testfoto: Zeit direkt setzen
		delta = 1.0 / 30.0
	t += delta
	for k in cars.size():
		var z := car_z0[k] - CAR_SPEED * t
		cars[k].position.z = z
		cars[k].position.x += sin(t * 1.3 + k) * 0.01
	_update_cam()
	_update_ui()
	if shot_at >= 0.0 and t >= shot_at:
		shot_at = -1.0
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_path if shot_path != "" else "/tmp/intro.png")
		get_tree().quit()
		return
	if t >= LEN and shot_at < 0.0:
		_leave()


func _update_cam() -> void:
	var lead_z := car_z0[0] - CAR_SPEED * t if not cars.is_empty() else -t * 40.0
	var pos: Vector3
	var look: Vector3
	if t < 3.2:
		# 1: tief neben dem führenden Auto, leicht davor
		var u := t / 3.2
		pos = Vector3(-6.0 + u * 1.5, 0.6 + u * 0.3, lead_z - 5.0 + u * 2.0)
		look = Vector3(-2.0, 0.7, lead_z + 2.0)
	elif t < 5.8:
		# 2: fest am Straßenrand, Autos schießen vorbei
		var u := (t - 3.2) / 2.6
		var fz := car_z0[0] - CAR_SPEED * 4.3
		pos = Vector3(5.5, 0.45, fz)
		var cz := lead_z
		look = Vector3(0.0, 0.9, lerpf(cz + 6.0, cz, clampf(u, 0.0, 1.0)))
	else:
		# 3: Kran hoch über die Straße, Blick die Straße entlang auf die Stadt
		var u := clampf((t - 5.8) / 3.2, 0.0, 1.0)
		var e := u * u * (3.0 - 2.0 * u)
		var bz := car_z0[0] - CAR_SPEED * 5.8 + 25.0
		pos = Vector3(lerpf(2.0, 0.0, e), lerpf(1.5, 34.0, e), bz - e * 30.0)
		look = Vector3(0.0, lerpf(1.5, 16.0, e), bz - 60.0 - e * 140.0)
	cam.position = pos
	cam.look_at(look)


func _update_ui() -> void:
	fade.color.a = clampf(1.0 - t / 0.8, 0.0, 1.0) if not leaving else fade.color.a
	var lt := t - 7.0
	if lt > 0.0:
		var u := clampf(lt / 0.7, 0.0, 1.0)
		backdrop.modulate.a = clampf(lt / 0.5, 0.0, 1.0)
		logo_mat.set_shader_parameter("reveal", 1.0 - pow(1.0 - u, 3.0))
		logo_mat.set_shader_parameter("shine", clampf((lt - 0.8) / 0.9, 0.0, 1.0) if lt > 0.8 and lt < 1.8 else -1.0)
		logo_mat.set_shader_parameter("glow", 0.25 * exp(-maxf(0.0, lt - 0.7) * 3.0))
		logo.scale = Vector2.ONE * lerpf(1.08, 1.0, 1.0 - pow(1.0 - u, 3.0))
		logo.pivot_offset = logo.size * 0.5
		var vw := get_viewport().get_visible_rect().size
		var bw := clampf((lt - 0.2) / 0.7, 0.0, 1.0) * vw.x * 0.3
		bar.size = Vector2(bw, 6)
		bar.color = MenuUI.ORANGE
		bar.position = Vector2(vw.x * 0.5 - bw * 0.5, vw.y * 0.5 + 168)
		sub.modulate.a = clampf((lt - 0.8) / 0.6, 0.0, 1.0)
