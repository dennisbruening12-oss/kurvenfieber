class_name MenuStage
extends Node3D
## 3D-Hintergrund aller Menüs: eine Rennsport-Garage mit Podest (Drehteller) in der Mitte.
## Raum, Licht und Podest sind prozedural. Liegt ein gekauftes Garagenmodell unter
## res://assets/menu/garage.glb, wird es statt des selbst gebauten Raums geladen (Podest bleibt).
## Kameraeinstellungen ("shots") wechseln weich; blur = Hintergrund unscharf (Shop, Profil, Einstellungen).

const SHOTS := {
	"intro": {"pos": Vector3(0.0, 6.5, 17.0), "look": Vector3(0.0, 2.2, -4.0), "fov": 46.0},
	"main": {"pos": Vector3(8.8, 2.6, 12.6), "look": Vector3(-2.6, 1.0, -0.6), "fov": 36.0},
	"side": {"pos": Vector3(6.8, 2.3, 8.6), "look": Vector3(-2.6, 1.0, -0.6), "fov": 42.0},
	"garage": {"pos": Vector3(0.4, 1.55, 7.4), "look": Vector3(-0.55, 0.5, 0.0), "fov": 36.0},
	"tune": {"pos": Vector3(4.3, 1.25, 4.9), "look": Vector3(1.6, 0.45, 0.2), "fov": 38.0},
	"skins": {"pos": Vector3(1.0, 1.4, 6.1), "look": Vector3(-1.9, 0.5, 0.0), "fov": 38.0},
	"wide": {"pos": Vector3(0.0, 2.9, 10.5), "look": Vector3(0.0, 2.8, -10.0), "fov": 48.0},
	"select": {"pos": Vector3(-2.0, 2.2, 9.5), "look": Vector3(1.0, 1.4, -6.0), "fov": 46.0},
	"spur": {"pos": Vector3(4.2, 1.8, 7.8), "look": Vector3(-2.6, 0.8, 0.9), "fov": 40.0},
	"box": {"pos": Vector3(2.4, 1.7, 4.4), "look": Vector3(-0.2, 0.75, 0.0), "fov": 40.0},
	"wall": {"pos": Vector3(-6.5, 2.2, 3.5), "look": Vector3(-15.0, 1.6, -5.0), "fov": 60.0},
	"wall2": {"pos": Vector3(2.0, 3.0, 10.0), "look": Vector3(-6.0, 1.8, -8.0), "fov": 60.0},
}

var cam: Camera3D
var attrs: CameraAttributesPractical
var env: Environment
var car_pivot: Node3D
var car_body: Node3D
var plate: Node3D
var ring_mat: StandardMaterial3D
var ring2_mat: StandardMaterial3D
var led_mats: Array[StandardMaterial3D] = []
var shot := "intro"
var cur_pos := Vector3.ZERO
var cur_look := Vector3.ZERO
var cur_fov := 45.0
var spin := 0.32          # Drehteller rad/s
var manual := 0.0         # Drehung per rechtem Stick
var blur := 0.0
var blur_to := 0.0
var t := 0.0
var shown_veh := -1
var shown_key := ""
var boost_flame: MeshInstance3D   # Boost-Flamme in der Vorschau (nur wenn eine Spur gezeigt wird)
var accent := MenuUI.ORANGE
var lift_h := 0.0
var lift_to := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 7
	_env()
	if ResourceLoader.exists("res://assets/menu/garage.glb"):
		var g: Node3D = (load("res://assets/menu/garage.glb") as PackedScene).instantiate()
		add_child(g)
	else:
		_room()
		_props()
	_podium()
	_lights()
	_dust()
	cam = Camera3D.new()
	cam.attributes = attrs
	add_child(cam)
	cam.current = true
	var s: Dictionary = SHOTS["intro"]
	cur_pos = s["pos"]
	cur_look = s["look"]
	cur_fov = s["fov"]
	_apply_cam()


# =====================================================================
#  Umgebung
# =====================================================================
func _env() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("05070b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("3a4250")
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.glow_enabled = Visuals.q("glow") != false
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.1
	env.ssr_enabled = Visuals.q("ssr") != false
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.1
	env.ssao_enabled = Visuals.q("ssao") != false
	env.ssao_intensity = 1.6
	env.ssao_radius = 1.2
	if Visuals.q("fog") != false:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.012
		env.volumetric_fog_albedo = Color(0.9, 0.92, 1.0)
		env.volumetric_fog_emission = Color(0, 0, 0)
		env.volumetric_fog_length = 40.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	attrs = CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = false
	attrs.dof_blur_far_distance = 6.0
	attrs.dof_blur_far_transition = 6.0
	attrs.dof_blur_amount = 0.0


func _mat(c: Color, rough: float = 0.6, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _tex_mat(path: String, tint: Color, rough: float, scale: float) -> StandardMaterial3D:
	var m := _mat(tint, rough)
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * scale
	return m


func _emit(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


func _box(sz: Vector3, pos: Vector3, m: Material, parent: Node3D = null, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(mi)
	return mi


func _cyl(r_top: float, r_bot: float, h: float, pos: Vector3, m: Material, parent: Node3D = null, seg: int = 64) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = seg
	mi.mesh = c
	mi.material_override = m
	mi.position = pos
	(parent if parent != null else self).add_child(mi)
	return mi


# =====================================================================
#  Raum: Halle 30 x 24 m, 8 m hoch, Rolltor hinten, Werkbänke links, Hebebühne rechts
# =====================================================================
const RX := 15.0
const RZ0 := -12.0
const RZ1 := 12.0
const RH := 8.0


func _room() -> void:
	# Boden: polierter Beton, spiegelt die Lichter
	var floor_m := _tex_mat("res://assets/textures/concrete.jpg", Color(0.36, 0.37, 0.4), 0.2, 0.18)
	floor_m.metallic_specular = 0.6
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(RX * 2, RZ1 - RZ0)
	fl.mesh = pm
	fl.material_override = floor_m
	fl.position = Vector3(0, 0, (RZ0 + RZ1) * 0.5)
	add_child(fl)
	# Bodenmarkierung: oranger Rahmen um das Podest, gelb-schwarze Kanten an den Arbeitsplätzen
	var line_m := _mat(Color(0.95, 0.42, 0.12), 0.5)
	for s in [-1.0, 1.0]:
		_box(Vector3(10.4, 0.006, 0.12), Vector3(0, 0.003, s * 5.2), line_m, null, false)
		_box(Vector3(0.12, 0.006, 10.4), Vector3(s * 5.2, 0.003, 0), line_m, null, false)
	var hz := _hazard_mat()
	_box(Vector3(0.35, 0.006, 16.0), Vector3(-RX + 3.6, 0.003, -3.0), hz, null, false)
	_box(Vector3(0.35, 0.006, 16.0), Vector3(RX - 4.2, 0.003, -3.0), hz, null, false)
	# Wände: Beton, unten dunkel lackiert mit oranger Linie
	var wall_m := _tex_mat("res://assets/textures/concrete.jpg", Color(0.42, 0.43, 0.46), 0.85, 0.12)
	var paint := _mat(Color("15181d"), 0.45, 0.2)
	var stripe := _emit(MenuUI.ORANGE, 1.6)
	# hinten
	_box(Vector3(RX * 2, RH, 0.4), Vector3(0, RH * 0.5, RZ0 - 0.2), wall_m)
	_box(Vector3(RX * 2, 1.3, 0.1), Vector3(0, 0.65, RZ0 + 0.05), paint)
	_box(Vector3(RX * 2, 0.07, 0.12), Vector3(0, 1.34, RZ0 + 0.06), stripe, null, false)
	# seitlich
	for s in [-1.0, 1.0]:
		_box(Vector3(0.4, RH, RZ1 - RZ0), Vector3(s * (RX + 0.2), RH * 0.5, 0), wall_m)
		_box(Vector3(0.1, 1.3, RZ1 - RZ0), Vector3(s * (RX - 0.05), 0.65, 0), paint)
		_box(Vector3(0.12, 0.07, RZ1 - RZ0), Vector3(s * (RX - 0.06), 1.34, 0), stripe, null, false)
	# Decke mit Stahlträgern
	_box(Vector3(RX * 2, 0.3, RZ1 - RZ0), Vector3(0, RH + 0.15, 0), _mat(Color("0d0f13"), 0.9))
	var beam := _mat(Color("2a2f37"), 0.45, 0.7)
	for i in 7:
		var z := RZ0 + 2.0 + i * 3.6
		_box(Vector3(RX * 2, 0.45, 0.22), Vector3(0, RH - 0.25, z), beam)
	# Säulen
	var col_m := _tex_mat("res://assets/textures/concrete.jpg", Color(0.5, 0.5, 0.53), 0.8, 0.2)
	for x in [-RX + 0.5, RX - 0.5]:
		for z in [RZ0 + 0.5, -2.0, 7.0]:
			_box(Vector3(0.9, RH, 0.9), Vector3(x, RH * 0.5, z), col_m)
	_door()
	_logo_wall()


func _hazard_mat() -> StandardMaterial3D:
	var img := Image.create(64, 8, false, Image.FORMAT_RGB8)
	for x in 64:
		for y in 8:
			img.set_pixel(x, y, Color(0.95, 0.75, 0.1) if ((x + y) / 8) % 2 == 0 else Color(0.05, 0.05, 0.05))
	var m := _mat(Color.WHITE, 0.6)
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_scale = Vector3(1, 30, 1)
	return m


## Rolltor aus Lamellen hinter dem Podest
func _door() -> void:
	var w := 9.0
	var h := 5.4
	var z := RZ0 + 0.06
	var frame_m := _mat(Color("1b1f25"), 0.4, 0.8)
	_box(Vector3(w + 0.8, 0.5, 0.5), Vector3(0, h + 0.25, z + 0.15), frame_m)
	_box(Vector3(0.35, h, 0.35), Vector3(-w * 0.5 - 0.2, h * 0.5, z + 0.1), frame_m)
	_box(Vector3(0.35, h, 0.35), Vector3(w * 0.5 + 0.2, h * 0.5, z + 0.1), frame_m)
	var slat_a := _mat(Color("7c8591"), 0.38, 0.85)
	var slat_b := _mat(Color("5d6571"), 0.45, 0.85)
	var n := int(h / 0.2)
	for i in n:
		_box(Vector3(w, 0.17, 0.06), Vector3(0, 0.1 + i * 0.2, z + 0.12), slat_a if i % 2 == 0 else slat_b, null, false)
	# Lichtspalt unter dem Tor
	_box(Vector3(w, 0.02, 0.02), Vector3(0, 0.01, z + 0.16), _emit(Color(1.0, 0.85, 0.6), 6.0), null, false)


## Leuchtendes Logo an der Rückwand über dem Tor
func _logo_wall() -> void:
	var p := "res://assets/ui/logo.png"
	if not ResourceLoader.exists(p):
		return
	var sp := Sprite3D.new()
	sp.texture = load(p)
	sp.pixel_size = 9.5 / 1510.0
	sp.shaded = false
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	sp.modulate = Color(1.35, 1.35, 1.35)
	sp.position = Vector3(0, 6.55, RZ0 + 0.12)
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sp)
	# Wandfluter unter dem Logo
	var wl := SpotLight3D.new()
	wl.position = Vector3(0, 4.9, RZ0 + 1.4)
	wl.rotation_degrees = Vector3(70, 0, 0)
	wl.spot_range = 5.0
	wl.spot_angle = 60.0
	wl.light_energy = 2.0
	wl.light_color = Color(1.0, 0.75, 0.55)
	add_child(wl)


# ---------- Einrichtung ----------
func _props() -> void:
	var red := _mat(Color("b4231a"), 0.35, 0.6)
	var dark := _mat(Color("1c2027"), 0.4, 0.7)
	if ResourceLoader.exists(GarageKit.ROOT + "SM_Locker_01/SM_Locker_01.fbx"):
		_kit_props()
	else:
		_simple_cabinets(red, dark)
	_rest_props(red, dark)


func _simple_cabinets(red: StandardMaterial3D, dark: StandardMaterial3D) -> void:
	var chrome := _mat(Color("c9ced6"), 0.15, 1.0)
	var x := -RX + 0.55
	for k in 4:
		var z := -9.5 + k * 1.75
		var cab := Node3D.new()
		cab.position = Vector3(x, 0, z)
		cab.rotation_degrees.y = 90
		add_child(cab)
		var hgt := 1.05 if k != 2 else 1.75
		_box(Vector3(1.6, hgt, 0.7), Vector3(0, hgt * 0.5 + 0.08, 0), red if k != 1 else dark, cab)
		_box(Vector3(1.62, 0.05, 0.72), Vector3(0, hgt + 0.1, 0), _mat(Color("2b2f36"), 0.6, 0.3), cab)
		var dn := 4 if k != 2 else 7
		for d in dn:
			var dy := 0.18 + d * (hgt - 0.12) / dn
			_box(Vector3(1.5, 0.012, 0.02), Vector3(0, dy, 0.36), dark, cab, false)
			_box(Vector3(0.6, 0.03, 0.04), Vector3(0, dy + 0.07, 0.37), chrome, cab, false)
		for w in [-0.65, 0.65]:
			_cyl(0.05, 0.05, 0.05, Vector3(w, 0.035, 0.25), dark, cab, 12).rotation_degrees.x = 90
	# Lochwand mit Werkzeug-Silhouetten
	var peg := _mat(Color("2c323b"), 0.7, 0.3)
	_box(Vector3(0.05, 1.6, 6.6), Vector3(-RX + 0.06, 2.55, -6.9), peg)
	var tool_m := _mat(Color("aab2bd"), 0.25, 0.9)
	for i in 24:
		var tz := -9.8 + (i % 12) * 0.5 + _rng.randf_range(-0.05, 0.05)
		var ty := 2.1 + (i / 12) * 0.75
		var len := _rng.randf_range(0.25, 0.55)
		var tb := _box(Vector3(0.04, len, 0.06), Vector3(-RX + 0.11, ty, tz), tool_m if i % 3 != 0 else red, null, false)
		tb.rotation_degrees.x = _rng.randf_range(-12.0, 12.0)
	# Arbeitsleuchte über der Lochwand
	_box(Vector3(0.25, 0.08, 6.4), Vector3(-RX + 0.4, 3.55, -6.9), _emit(Color(0.85, 0.92, 1.0), 4.0), null, false)


## Einrichtung aus dem Garagen-Paket (Spinde, Werkzeugwagen, Regale, Schreibtisch, Fässer, Lampen)
func _k(path: String, pos: Vector3, rot_y: float = 0.0, sc: float = 1.0) -> Node3D:
	var n := GarageKit.make(path)
	n.position = pos
	n.rotation_degrees.y = rot_y
	n.scale = Vector3.ONE * sc
	add_child(n)
	return n


func _kit_props() -> void:
	var wx := -RX + 0.05
	# Spindreihe an der linken Wand
	for i in 7:
		_k("SM_Locker_01/SM_Locker_01", Vector3(wx + 0.5, 0, -11.2 + i * 0.33), -90)
		_k("SM_Locker_01/SM_Locker_01_Door", Vector3(wx + 0.5, 0, -11.2 + i * 0.33), -90)
	# Regale mit Kisten
	for i in 2:
		var z := -7.2 + i * 1.35
		_k("SM_Rack_Metal_01/SM_Rack_Metal_01", Vector3(wx + 0.3, 0, z), 90)
		_k("SM_Metal_Case_01/SM_Metal_Case_01", Vector3(wx + 0.35, 0.42, z + 0.1), 90)
		_k("SM_Parts_Bin_01_A/Parts_Bin_01_B", Vector3(wx + 0.35, 1.02, z), 90)
		_k("SM_Parts_Bin_01_A/Parts_Bin_01_A", Vector3(wx + 0.35, 1.58, z - 0.3), 90)
		_k("SM_Parts_Bin_01_A/Parts_Bin_01_A", Vector3(wx + 0.35, 1.58, z + 0.2), 90)
	# Werkzeugwagen
	for i in 3:
		var z2 := -3.9 + i * 0.6
		_k("SM_Tool_Cabinet_01/SM_Tool_Cabinet_01", Vector3(wx + 0.45, 0, z2), 90)
		for d in 3:
			_k("SM_Tool_Cabinet_01/SM_Tool_Cabinet_01_Drawer_A", Vector3(wx + 0.45, 0.1 + d * 0.17, z2), 90)
	# Schreibtisch mit Ventilator und Hocker
	_k("SM_Desk_02/SM_Desk_02", Vector3(wx + 0.55, 0, -0.6), 90)
	_k("SM_Desk_02/SM_Desk_02_Drawer_1", Vector3(wx + 0.55, 0, -0.6), 90)
	_k("SM_Desk_02/SM_Desk_02_Drawer_2", Vector3(wx + 0.55, 0, -0.6), 90)
	_k("SM_Table_Fan/SM_Table_Fan", Vector3(wx + 0.45, 0.81, 0.2), 70)
	_k("SM_Stool_01/SM_Stool_01", Vector3(wx + 1.4, 0, -0.8), 30)
	_k("SM_Metal_Chest_01/SM_Metal_Chest_01", Vector3(wx + 0.5, 0, 2.2), 90)
	# Fässer
	for b in [Vector3(RX - 1.1, 0, -9.0), Vector3(RX - 1.75, 0, -9.3), Vector3(RX - 1.3, 0, -8.35), Vector3(-RX + 1.4, 0, 3.4)]:
		_k("SM_Barrel_01/SM_Barel_Aluminium", b, _rng.randf_range(0, 360))
	# Stahlträger an den Wänden, Lüftung unter der Decke
	# Arbeitslicht auf die Einrichtung an der linken Wand
	for z in [-9.5, -5.5, -1.5]:
		var sl := SpotLight3D.new()
		sl.position = Vector3(-RX + 4.0, 5.5, z)
		sl.look_at_from_position(sl.position, Vector3(-RX + 0.5, 0.8, z))
		sl.spot_range = 9.0
		sl.spot_angle = 42.0
		sl.light_energy = 9.0
		sl.light_color = Color(1.0, 0.93, 0.82)
		sl.shadow_enabled = false
		add_child(sl)
	for i in 8:
		_k("SM_Vent_Duct/Vent_Duct_01_B", Vector3(-RX + 1.0, RH - 1.2, -10.5 + i * 1.5), 90)
	# Hängelampen über der Halle
	for p in [Vector3(-6, RH - 1.25, -6), Vector3(-6, RH - 1.25, 0), Vector3(6, RH - 1.25, -6), Vector3(6, RH - 1.25, 0), Vector3(-6, RH - 1.25, 6), Vector3(6, RH - 1.25, 6)]:
		_k("SM_Fluorescent_Pendant_Light/Fluorescent_Pendant_Light", p, 0)
	# Schilder
	var signs := ["A", "D", "E", "F", "G"]
	for i in signs.size():
		var sg := _k("SM_Signs/Sign_01_" + signs[i], Vector3(-RX + 0.12, 2.6, -10.2 + i * 2.6), 0)
		sg.rotation_degrees = Vector3(90, 90, 0)


func _rest_props(red: StandardMaterial3D, dark: StandardMaterial3D) -> void:
	var chrome := _mat(Color("c9ced6"), 0.15, 1.0)
	# rechts: Hebebühne mit Säulen und Armen
	var lift := Node3D.new()
	lift.position = Vector3(RX - 4.2, 0, -5.0)
	add_child(lift)
	var blue := _mat(Color("1f4f9a"), 0.35, 0.5)
	for s in [-1.0, 1.0]:
		_box(Vector3(0.45, 3.6, 0.45), Vector3(s * 1.7, 1.8, 0), blue, lift)
		_box(Vector3(0.7, 0.08, 0.7), Vector3(s * 1.7, 0.04, 0), dark, lift)
		for a in [-1.0, 1.0]:
			var arm := _box(Vector3(1.2, 0.1, 0.14), Vector3(s * 1.05, 0.55, a * 0.5), _mat(Color("c8cdd4"), 0.3, 0.9), lift)
			arm.rotation_degrees.y = a * s * 18.0
	_box(Vector3(3.8, 0.18, 0.2), Vector3(0, 3.55, 0), blue, lift)
	# Reifenstapel und Leitkegel
	var rub := _mat(Color("16171a"), 0.85)
	for st in [Vector3(RX - 1.4, 0, 3.8), Vector3(RX - 2.3, 0, 4.6), Vector3(-RX + 1.6, 0, 4.2)]:
		var nst := 3 + _rng.randi() % 3
		for k in nst:
			var tire := _cyl(0.33, 0.33, 0.24, st + Vector3(_rng.randf_range(-0.03, 0.03), 0.12 + k * 0.245, 0), rub, null, 32)
			var rim := _cyl(0.2, 0.2, 0.245, Vector3.ZERO, _mat(Color("8d949e"), 0.3, 0.9), tire, 24)
			rim.position = Vector3.ZERO
	if Props.has_kit("road"):
		var cone := Props.mesh("road", "RK_Traffic_Cone_75cm")
		if cone != null:
			for cp in [Vector3(5.8, 0, 6.2), Vector3(-5.9, 0, 6.5), Vector3(RX - 3.0, 0, 6.2)]:
				var mi := MeshInstance3D.new()
				mi.mesh = cone
				mi.position = cp
				mi.rotation_degrees.y = _rng.randf_range(0, 360)
				add_child(mi)
		var jb := Props.mesh("road", "RK_Water_Filled_Barrier_Red")
		var jw := Props.mesh("road", "RK_Water_Filled_Barrier_White")
		if jb != null and jw != null:
			for i in 4:
				var mi2 := MeshInstance3D.new()
				mi2.mesh = jb if i % 2 == 0 else jw
				mi2.position = Vector3(-RX + 2.5 + i * 2.0, 0, RZ0 + 1.0)
				add_child(mi2)
	if Props.has_kit("race"):
		var tr := Props.mesh("race", "TireRack")
		if tr != null:
			var mi3 := MeshInstance3D.new()
			mi3.mesh = tr
			mi3.position = Vector3(RX - 1.4, 0, -10.6)
			add_child(mi3)
			var mi4 := MeshInstance3D.new()
			mi4.mesh = tr
			mi4.position = Vector3(RX - 1.4, 0, 0.6)
			mi4.rotation_degrees.y = 90
			add_child(mi4)
	# Bildschirme an der rechten Wand (Telemetrie)
	var scr := _emit(Color(0.25, 0.6, 1.0), 1.2)
	for i in 2:
		var sz := Vector3(0.06, 1.0, 1.7)
		_box(Vector3(0.1, 1.08, 1.8), Vector3(RX - 0.08, 3.0, 1.6 + i * 2.1), dark)
		_box(sz, Vector3(RX - 0.14, 3.0, 1.6 + i * 2.1), scr, null, false)


# =====================================================================
#  Podest: Sockel mit Fase, LED-Ring, Drehteller mit Rillen
# =====================================================================
func _podium() -> void:
	var base := Node3D.new()
	add_child(base)
	var metal := _mat(Color("23272e"), 0.32, 0.85)
	metal.anisotropy_enabled = true
	metal.anisotropy = 0.6
	var dark := _mat(Color("0d0f12"), 0.5, 0.6)
	# Sockel in Stufen (wie gedrehtes Metall)
	_cyl(3.95, 4.05, 0.08, Vector3(0, 0.04, 0), dark, base, 96)
	_cyl(3.82, 3.9, 0.16, Vector3(0, 0.16, 0), metal, base, 96)
	# LED-Ringe
	ring_mat = _emit(MenuUI.ORANGE, 4.0)
	var tor := TorusMesh.new()
	tor.inner_radius = 3.86
	tor.outer_radius = 3.93
	tor.rings = 96
	var ring := MeshInstance3D.new()
	ring.mesh = tor
	ring.material_override = ring_mat
	ring.position = Vector3(0, 0.245, 0)
	ring.scale = Vector3(1, 0.35, 1)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(ring)
	ring2_mat = _emit(MenuUI.BLUE, 2.5)
	var tor2 := TorusMesh.new()
	tor2.inner_radius = 4.0
	tor2.outer_radius = 4.06
	tor2.rings = 96
	var ring2 := MeshInstance3D.new()
	ring2.mesh = tor2
	ring2.material_override = ring2_mat
	ring2.position = Vector3(0, 0.03, 0)
	ring2.scale = Vector3(1, 0.3, 1)
	ring2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(ring2)
	# Drehteller
	plate = Node3D.new()
	plate.position = Vector3(0, 0.25, 0)
	add_child(plate)
	var top := _mat(Color("2e333b"), 0.28, 0.9)
	top.albedo_texture = _groove_tex()
	top.anisotropy_enabled = true
	top.anisotropy = 0.8
	_cyl(3.7, 3.78, 0.06, Vector3(0, 0.0, 0), top, plate, 128)
	# 12 Lichtpunkte im Teller
	for i in 12:
		var a := TAU * i / 12.0
		var d := _box(Vector3(0.16, 0.02, 0.05), Vector3(cos(a) * 3.45, 0.035, sin(a) * 3.45), _emit(Color(1, 1, 1), 2.0), plate, false)
		d.rotation.y = -a
		led_mats.append(d.material_override)
	car_pivot = Node3D.new()
	car_pivot.position = Vector3(0, 0.03, 0)
	plate.add_child(car_pivot)


## Feine Kreisrillen für den Drehteller (wie abgedrehtes Aluminium)
func _groove_tex() -> ImageTexture:
	var n := 256
	var img := Image.create(n, n, true, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var d := Vector2(x - n * 0.5, y - n * 0.5).length() / (n * 0.5)
			var g := 0.75 + 0.25 * sin(d * 140.0) * 0.5 + 0.1 * sin(d * 23.0)
			if d > 0.985:
				g = 0.35
			img.set_pixel(x, y, Color(g, g, g))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _lights() -> void:
	# Lichtpaneele an der Decke (sichtbar) + Spots auf das Podest
	var pan := _emit(Color(0.92, 0.96, 1.0), 5.0)
	for i in 3:
		for j in 2:
			_box(Vector3(3.6, 0.06, 0.32), Vector3(-5.5 + i * 5.5, RH - 0.55, -6.5 + j * 6.0), pan, null, false)
	# Lichtrahmen direkt über dem Podest
	var halo := _emit(Color(1, 1, 1), 7.0)
	for s in [-1.0, 1.0]:
		_box(Vector3(5.2, 0.05, 0.12), Vector3(0, 5.8, s * 2.6), halo, null, false)
		_box(Vector3(0.12, 0.05, 5.2), Vector3(s * 2.6, 5.8, 0), halo, null, false)
	var key := SpotLight3D.new()
	key.position = Vector3(1.2, 7.2, 3.2)
	key.look_at_from_position(key.position, Vector3(0, 0.4, 0))
	key.spot_range = 14.0
	key.spot_angle = 30.0
	key.spot_attenuation = 0.6
	key.light_energy = 14.0
	key.light_temperature = 5600.0
	key.shadow_enabled = true
	key.shadow_blur = 1.5
	key.light_volumetric_fog_energy = 1.4
	add_child(key)
	var top := SpotLight3D.new()
	top.position = Vector3(-0.5, 7.4, -0.8)
	top.look_at_from_position(top.position, Vector3(0, 0, 0))
	top.spot_range = 12.0
	top.spot_angle = 38.0
	top.light_energy = 7.0
	top.shadow_enabled = true
	top.light_volumetric_fog_energy = 1.0
	add_child(top)
	# Akzentlichter in Logofarben
	var rim_o := OmniLight3D.new()
	rim_o.position = Vector3(-7.5, 2.6, -5.0)
	rim_o.light_color = MenuUI.ORANGE
	rim_o.light_energy = 2.0
	rim_o.omni_range = 9.0
	add_child(rim_o)
	var rim_b := OmniLight3D.new()
	rim_b.position = Vector3(5.8, 1.8, -2.0)
	rim_b.light_color = MenuUI.BLUE
	rim_b.light_energy = 3.2
	rim_b.omni_range = 9.0
	add_child(rim_b)
	# Grundlicht der Halle
	for p in [Vector3(-9, 6.5, -5), Vector3(9, 6.5, -5), Vector3(-9, 6.5, 5), Vector3(9, 6.5, 5)]:
		var o := OmniLight3D.new()
		o.position = p
		o.light_energy = 1.4
		o.omni_range = 13.0
		o.light_color = Color(0.85, 0.9, 1.0)
		add_child(o)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 0.12
	add_child(sun)


func _dust() -> void:
	var d := CPUParticles3D.new()
	d.amount = 260
	d.lifetime = 10.0
	d.preprocess = 10.0
	d.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	d.emission_box_extents = Vector3(7, 3.5, 6)
	d.position = Vector3(0, 3.5, 0)
	d.direction = Vector3(0.3, 0.15, 0)
	d.spread = 180.0
	d.gravity = Vector3.ZERO
	d.initial_velocity_min = 0.03
	d.initial_velocity_max = 0.18
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	d.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 0.96, 0.88, 0.35)
	m.albedo_texture = MenuUI.grad_tex(Color(1, 1, 1, 1), Color(1, 1, 1, 0))
	var rg := Gradient.new()
	rg.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var rt := GradientTexture2D.new()
	rt.gradient = rg
	rt.fill = GradientTexture2D.FILL_RADIAL
	rt.fill_from = Vector2(0.5, 0.5)
	rt.fill_to = Vector2(1.0, 0.5)
	rt.width = 32
	rt.height = 32
	m.albedo_texture = rt
	d.material_override = m
	add_child(d)


# =====================================================================
#  Fahrzeug auf dem Podest
# =====================================================================
## Fahrzeug zeigen (preview überschreibt einzelne Skins, z. B. beim Durchblättern)
func show_vehicle(i: int, preview: Dictionary = {}, force: bool = false) -> void:
	var skin: Dictionary = Game.skins_for(i).duplicate()
	skin.merge(preview, true)
	var key := "%d|%s|%s|%s|%s" % [i, skin.get("lack", ""), skin.get("reifen", ""), skin.get("spur", ""), preview.has("spur")]
	if key == shown_key and not force:
		return
	shown_key = key
	shown_veh = i
	if car_body != null:
		car_body.queue_free()
	car_body = Node3D.new()
	car_pivot.add_child(car_body)
	var v: Dictionary = Vehicles.LIST[i]
	var paint_c := Skins.color_of(str(skin.get("lack", "lack_gelb")))
	if not Visuals.make_car(car_body, paint_c, v["model"], skin):
		var b := _box(Vector3(2.6, 0.6, 1.4), Vector3(0, 0.5, 0), _mat(paint_c, 0.3, 0.4), car_body)
		b.name = "Platzhalter"
	car_body.scale = Vector3.ONE * 1.15
	# kleiner "Absetz"-Effekt beim Wechsel
	car_body.position.y = 0.25
	var tw := create_tween()
	tw.tween_property(car_body, "position:y", 0.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if preview.has("spur"):
		_add_boost(str(skin.get("spur", "spur_standard")))
	var rc := Skins.rarity_col(str(skin.get("lack", "lack_gelb")))
	if Skins.rarity_of(str(skin.get("lack", ""))) == 0:
		rc = MenuUI.ORANGE
	set_accent(rc)


## Boost-Flamme mit Spur am Heck (Vorschau der Boost-Spur, Dennis 19.12.)
func _add_boost(spur_id: String) -> void:
	var lo := 0.0
	var hy := 0.45
	var first := true
	for n in car_body.find_children("*", "VisualInstance3D", true, false):
		var vi := n as VisualInstance3D
		var bb: AABB = car_body.global_transform.affine_inverse() * vi.global_transform * vi.get_aabb()
		if first or bb.position.x < lo:
			lo = bb.position.x
			hy = bb.position.y + bb.size.y * 0.3
		first = false
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.0
	cyl.bottom_radius = 0.32
	cyl.height = 1.2
	boost_flame = MeshInstance3D.new()
	boost_flame.mesh = cyl
	boost_flame.rotation.z = PI / 2.0
	boost_flame.position = Vector3((lo if not first else -2.0) - 0.5, clampf(hy, 0.3, 0.7), 0.0)
	car_body.add_child(boost_flame)
	Visuals.style_flame(boost_flame, spur_id)


# =====================================================================
#  Loot-Box auf dem Podest (Shop): Kiste statt Auto, Deckel öffnet sich mit Lichtblitz
# =====================================================================
var crate: Node3D
var crate_model: Node3D
var crate_light: OmniLight3D
var crate_charge := 0.0     # 0..1 Aufladen vor dem Öffnen (Wackeln, Glühen)
var crate_col := Color.WHITE
var crate_beam: MeshInstance3D
var crate_swirl: CPUParticles3D


## Fieber-Box aufs Podest (Shop): fällt herab, schwebt, dreht sich
func show_crate(on: bool) -> void:
	if crate != null:
		crate.queue_free()
		crate = null
	crate_charge = 0.0
	if car_body != null:
		car_body.visible = not on
	if not on:
		return
	crate = Node3D.new()
	car_pivot.add_child(crate)
	crate_model = Node3D.new()
	crate.add_child(crate_model)
	var path := "res://assets/menu/loot/crate_mk4.glb"
	if ResourceLoader.exists(path):
		var inst: Node3D = (load(path) as PackedScene).instantiate()
		inst.scale = Vector3.ONE * 1.45
		inst.position.y = 0.05
		crate_model.add_child(inst)
	else:
		_box(Vector3(1.2, 0.8, 0.8), Vector3(0, 0.4, 0), _mat(Color("2a3240"), 0.4, 0.7), crate_model)
	crate_light = OmniLight3D.new()
	crate_light.position = Vector3(0, 0.9, 0)
	crate_light.omni_range = 6.0
	crate_light.light_energy = 0.6
	crate_light.shadow_enabled = false
	crate.add_child(crate_light)
	# Lichtsäule (erscheint beim Öffnen)
	crate_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.9
	cyl.bottom_radius = 0.45
	cyl.height = 9.0
	crate_beam.mesh = cyl
	var bm := ShaderMaterial.new()
	bm.shader = load("res://shaders/boost_flame.gdshader")
	bm.set_shader_parameter("power", 1.6)
	crate_beam.material_override = bm
	crate_beam.position.y = 4.6
	crate_beam.visible = false
	crate.add_child(crate_beam)
	# Funkenwirbel beim Aufladen
	crate_swirl = CPUParticles3D.new()
	crate_swirl.amount = 70
	crate_swirl.lifetime = 1.1
	crate_swirl.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	crate_swirl.emission_ring_radius = 1.4
	crate_swirl.emission_ring_inner_radius = 1.1
	crate_swirl.emission_ring_height = 0.1
	crate_swirl.emission_ring_axis = Vector3.UP
	crate_swirl.direction = Vector3.UP
	crate_swirl.spread = 5.0
	crate_swirl.initial_velocity_min = 0.6
	crate_swirl.initial_velocity_max = 1.6
	crate_swirl.orbit_velocity_min = 0.6
	crate_swirl.orbit_velocity_max = 0.9
	crate_swirl.gravity = Vector3.ZERO
	crate_swirl.emitting = false
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.albedo_texture = Visuals._soft_dot()
	qm.vertex_color_use_as_albedo = true
	q.material = qm
	crate_swirl.mesh = q
	crate.add_child(crate_swirl)
	crate.position.y = 2.2
	var tw := create_tween()
	tw.tween_property(crate, "position:y", 0.0, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: flash())


## Aufladen: Kiste wackelt immer stärker, leuchtet auf, Funken wirbeln (Farbe verrät die Seltenheit erst am Ende)
func charge_crate(col: Color, dur: float) -> void:
	if crate == null:
		return
	crate_col = col
	crate_swirl.emitting = true
	crate_swirl.color = Color(1, 1, 1, 0.9)
	var tw := create_tween()
	tw.tween_property(self, "crate_charge", 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var tw2 := create_tween()
	tw2.tween_interval(dur * 0.6)
	tw2.tween_property(crate_swirl, "color", Color(col.lightened(0.3), 1.0), dur * 0.4)


## Öffnen: Lichtexplosion in Seltenheitsfarbe, Kiste zerfällt in Licht, Lichtsäule
func open_crate(col: Color) -> void:
	if crate == null:
		return
	set_accent(col)
	crate_charge = 0.0
	crate_swirl.emitting = false
	crate_light.light_color = col
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = 160
	burst.lifetime = 1.4
	burst.direction = Vector3.UP
	burst.spread = 180.0
	burst.initial_velocity_min = 3.0
	burst.initial_velocity_max = 9.0
	burst.gravity = Vector3(0, -4.0, 0)
	burst.damping_min = 1.5
	burst.damping_max = 3.0
	var sc := Curve.new()
	sc.add_point(Vector2(0, 1))
	sc.add_point(Vector2(1, 0))
	burst.scale_amount_curve = sc
	burst.scale_amount_min = 0.6
	burst.scale_amount_max = 1.6
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.albedo_texture = Visuals._soft_dot()
	qm.albedo_color = col.lightened(0.35)
	q.material = qm
	burst.mesh = q
	burst.position = Vector3(0, 0.6, 0)
	add_child(burst)
	burst.global_position = crate.global_position + Vector3(0, 0.6, 0)
	burst.emitting = true
	get_tree().create_timer(2.0).timeout.connect(burst.queue_free)
	var bm: ShaderMaterial = crate_beam.material_override
	bm.set_shader_parameter("c1", col)
	bm.set_shader_parameter("c2", col.lerp(Color.WHITE, 0.6))
	crate_beam.visible = true
	crate_beam.scale = Vector3(0.2, 1.0, 0.2)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(crate_model, "scale", Vector3(1.25, 1.25, 1.25), 0.08)
	tw.chain().tween_property(crate_model, "scale", Vector3.ZERO, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(crate_beam, "scale", Vector3(1.0, 1.0, 1.0), 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(crate_light, "light_energy", 18.0, 0.2).set_trans(Tween.TRANS_EXPO)
	tw.chain().tween_property(crate_light, "light_energy", 3.0, 1.4)
	var tw2 := create_tween()
	tw2.tween_interval(0.9)
	tw2.tween_property(crate_beam, "scale", Vector3(0.0, 1.0, 0.0), 0.8).set_trans(Tween.TRANS_QUAD)
	flash()


func set_accent(c: Color) -> void:
	accent = c


func go(name: String, blur_on: bool = false) -> void:
	if SHOTS.has(name):
		shot = name
	blur_to = 1.0 if blur_on else 0.0


## sofort springen (Tests)
func snap(name: String) -> void:
	go(name)
	var boosting := is_instance_valid(boost_flame) and boost_flame.is_inside_tree()
	var s: Dictionary = SHOTS["spur" if boosting and shot in ["skins", "side", "garage"] else shot]
	cur_pos = s["pos"]
	cur_look = s["look"]
	cur_fov = s["fov"]


## Hebebühne/Teller anheben (z. B. beim Upgrade-Kauf)
func bump() -> void:
	var tw := create_tween()
	tw.tween_property(plate, "position:y", 0.55, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(plate, "position:y", 0.25, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	flash()


func flash() -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: ring_mat.emission_energy_multiplier = v, 14.0, 4.0, 0.6)


func _process(dt: float) -> void:
	t += dt
	# Drehteller
	if is_instance_valid(boost_flame) and boost_flame.is_inside_tree() and absf(manual) < 0.01:
		# Boost-Spur-Vorschau: Heck schräg zur Kamera drehen und dort halten
		var d := cur_pos - plate.global_position
		var want := atan2(d.z, -d.x) - car_pivot.rotation.y + 0.55
		plate.rotation.y = lerp_angle(plate.rotation.y, want, 1.0 - exp(-3.0 * dt))
	else:
		plate.rotation.y += (spin + manual) * dt
	# LED-Ring folgt der Akzentfarbe, pulsiert leicht
	var ac := ring_mat.emission.lerp(accent, 1.0 - exp(-3.0 * dt))
	ring_mat.emission = ac
	ring_mat.albedo_color = ac
	for i in led_mats.size():
		led_mats[i].emission_energy_multiplier = 0.6 + 2.4 * pow(0.5 + 0.5 * sin(t * 2.2 - i * 0.52), 4.0)
	ring2_mat.emission_energy_multiplier = 1.8 + 0.8 * sin(t * 1.3)
	if crate != null and is_instance_valid(crate_model):
		# Schweben + Drehen, beim Aufladen Wackeln und Glühen
		var ch := crate_charge
		crate_model.rotation.y += dt * (0.5 + ch * 5.0)
		crate_model.position = Vector3(sin(t * 47.0) * 0.05 * ch * ch, 0.12 + sin(t * 2.0) * 0.06 + ch * 0.35, cos(t * 53.0) * 0.05 * ch * ch)
		crate_model.rotation.z = sin(t * 41.0) * 0.09 * ch * ch
		if crate_charge > 0.0:
			crate_light.light_color = Color.WHITE.lerp(crate_col, clampf(ch * 1.6 - 0.6, 0.0, 1.0))
			crate_light.light_energy = 0.6 + ch * 9.0 + sin(t * 30.0) * ch * 2.0
	if is_instance_valid(boost_flame) and boost_flame.is_inside_tree():
		boost_flame.scale = Vector3.ONE * (0.85 + 0.25 * sin(t * 37.0) + 0.15 * sin(t * 23.0))
	# Kamera weich zum Ziel
	var boosting := is_instance_valid(boost_flame) and boost_flame.is_inside_tree()
	var s: Dictionary = SHOTS["spur" if boosting and shot in ["skins", "side", "garage"] else shot]
	var k := 1.0 - exp(-2.6 * dt)
	var sway := Vector3(sin(t * 0.21) * 0.18, sin(t * 0.33) * 0.06, cos(t * 0.17) * 0.12)
	cur_pos = cur_pos.lerp(s["pos"] + sway, k)
	cur_look = cur_look.lerp(s["look"], k)
	cur_fov = lerpf(cur_fov, s["fov"], k)
	blur = move_toward(blur, blur_to, dt * 2.0)
	_apply_cam()


func _apply_cam() -> void:
	cam.position = cur_pos
	cam.look_at(cur_look, Vector3.UP)
	cam.fov = cur_fov
	attrs.dof_blur_far_enabled = blur > 0.01
	attrs.dof_blur_far_distance = lerpf(30.0, 5.0, blur)
	attrs.dof_blur_amount = 0.12 * blur
