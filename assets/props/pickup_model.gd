@tool
extends Node3D
## Boost-Panel (3,2 x 2,6 m, Ursprung Mitte am Boden, Fahrtrichtung +X) und Geschenkbox (1,1 m, schwebt, dreht sich).

@export_enum("boostpad", "giftbox", "nagelband", "nebel") var kind := "boostpad"

var _box: Node3D
var _t := 0.0


func _ready() -> void:
	for c in get_children():
		c.queue_free()
	if kind == "boostpad":
		_pad()
	elif kind == "nagelband":
		_spikes()
	elif kind == "nebel":
		_smoke()
	else:
		_gift()
		_t = randf() * TAU


func _process(delta: float) -> void:
	if _box == null:
		return
	_t += delta
	_box.rotation.y = _t * 1.4
	_box.rotation.x = sin(_t * 0.9) * 0.25
	_box.position.y = 1.0 + sin(_t * 2.2) * 0.12   # Mitte 1 m über der Fahrbahn, Unterkante nie im Boden


func _pad() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.2, 2.6)
	mi.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/boostpad.gdshader")
	mi.material_override = sm
	mi.position.y = 0.02
	add_child(mi)
	# flacher Metallrahmen
	var fr := StandardMaterial3D.new()
	fr.albedo_color = Color("2b2d31")
	fr.metallic = 0.8
	fr.roughness = 0.3
	for s: float in [-1.0, 1.0]:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.3, 0.04, 0.08)
		b.mesh = bm
		b.material_override = fr
		b.position = Vector3(0, 0.02, s * 1.34)
		add_child(b)


func _gift() -> void:
	_box = Node3D.new()
	_box.position.y = 1.0
	add_child(_box)
	# Glaswürfel mit abgerundeten Kanten (Kugel stark abgeflacht wirkt wie runder Würfel)
	var shell := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.1, 1.1, 1.1)
	shell.mesh = bm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.35, 0.85, 1.0, 0.35)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.05
	gm.metallic = 0.3
	gm.rim_enabled = true
	gm.rim = 0.8
	gm.emission_enabled = true
	gm.emission = Color(0.2, 0.7, 1.0)
	gm.emission_energy_multiplier = 0.6
	shell.material_override = gm
	_box.add_child(shell)
	# Geschenk im Inneren: Päckchen mit Schleife, bunt
	var cols := [Color("e5482f"), Color("f5c518"), Color("2fbf71"), Color("9b4de0")]
	var pc: Color = cols[randi() % cols.size()]
	var pk := StandardMaterial3D.new()
	pk.albedo_color = pc
	pk.roughness = 0.4
	pk.emission_enabled = true
	pk.emission = pc
	pk.emission_energy_multiplier = 0.25
	var rib := StandardMaterial3D.new()
	rib.albedo_color = Color("fff1c2")
	rib.roughness = 0.3
	rib.metallic = 0.5
	_cube(Vector3(0.62, 0.62, 0.62), Vector3.ZERO, pk)
	_cube(Vector3(0.64, 0.64, 0.12), Vector3.ZERO, rib)
	_cube(Vector3(0.12, 0.64, 0.64), Vector3.ZERO, rib)
	for s: float in [-1.0, 1.0]:
		var loop := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.06
		tm.outer_radius = 0.16
		loop.mesh = tm
		loop.material_override = rib
		loop.position = Vector3(s * 0.1, 0.38, 0)
		loop.rotation = Vector3(PI * 0.5, 0, s * 0.5)
		_box.add_child(loop)
	# Fragezeichen auf allen vier Seiten
	for i in 4:
		var l := Label3D.new()
		l.text = "?"
		l.font_size = 140
		l.pixel_size = 0.005
		l.outline_size = 24
		l.modulate = Color(1, 1, 1)
		l.outline_modulate = Color(0.05, 0.25, 0.4)
		var a := i * PI * 0.5
		l.position = Vector3(sin(a), 0, cos(a)) * 0.56
		l.rotation.y = a
		_box.add_child(l)


func _cube(size: Vector3, pos: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	_box.add_child(mi)


## Nagelband: 4 m breite Kette aus Stahlplatten mit Dornen, quer zur Fahrtrichtung (Z)
func _spikes() -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("8d939a")
	steel.metallic = 0.9
	steel.roughness = 0.3
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("2a2c30")
	dark.metallic = 0.6
	dark.roughness = 0.5
	var stripe := StandardMaterial3D.new()
	stripe.albedo_color = Color("f5c518")
	stripe.roughness = 0.5
	var n := 10
	var spike := CylinderMesh.new()
	spike.top_radius = 0.0
	spike.bottom_radius = 0.045
	spike.height = 0.16
	spike.radial_segments = 6
	spike.rings = 1
	for i in n:
		var z := -2.0 + 4.0 * (i + 0.5) / n
		var plate := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.42, 0.04, 0.36)
		plate.mesh = bm
		plate.material_override = dark if i % 2 == 0 else stripe
		plate.position = Vector3(0, 0.02, z)
		plate.rotation.y = (randf() - 0.5) * 0.15
		add_child(plate)
		for sx: float in [-0.12, 0.12]:
			for sz: float in [-0.1, 0.1]:
				var sp := MeshInstance3D.new()
				sp.mesh = spike
				sp.material_override = steel
				sp.position = Vector3(sx, 0.11, z + sz)
				sp.rotation = Vector3(randf_range(-0.25, 0.25), 0, randf_range(-0.25, 0.25))
				add_child(sp)


## Nebelwand: dichte Rauchschwaden, ca. 12 m breit und 4 m hoch, quer zur Fahrtrichtung (Z)
func _smoke() -> void:
	var p := GPUParticles3D.new()
	p.amount = 140
	p.lifetime = 4.0
	p.preprocess = 3.0
	p.visibility_aabb = AABB(Vector3(-6, -1, -8), Vector3(12, 8, 16))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.2, 0.4, 6.0)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 35.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0, 0.15, 0)
	pm.scale_min = 2.5
	pm.scale_max = 4.5
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.5))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1, 1.3))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(0.78, 0.8, 0.84, 0.0))
	grad.add_point(0.2, Color(0.8, 0.82, 0.86, 0.9))
	grad.set_color(grad.get_point_count() - 1, Color(0.7, 0.72, 0.76, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(2.6, 2.6)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _puff()
	m.roughness = 1.0
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 1.5
	q.material = m
	p.draw_pass_1 = q
	p.position.y = 0.8
	add_child(p)


static var _puff_tex: Texture2D
static func _puff() -> Texture2D:
	if _puff_tex == null:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.08
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for x in 64:
			for y in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
				var a := clampf(1.0 - d, 0.0, 1.0)
				a = a * a * (0.6 + 0.4 * (noise.get_noise_2d(x, y) * 0.5 + 0.5))
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_puff_tex = ImageTexture.create_from_image(img)
	return _puff_tex
