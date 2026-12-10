class_name BranchBlock
extends RefCounted
## Hindernisse auf Abzweigen (Hinterhof usw.): Fässer = Anpralldämpfer aus Sandfässern bzw.
## Leitfässer aus dem Straßen-Bausatz, Kisten = gestapelte Holzkisten auf Paletten (prozedural).
## Lokales System: X entlang der Fahrbahn, Z quer, Ursprung Boden Mitte. ln/w = Grundfläche.

static var _wood: StandardMaterial3D
static var _wood_dark: StandardMaterial3D
static var _strap: StandardMaterial3D


static func build(root: Node3D, kind: String, ln: float, w: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	if kind == "fass":
		_barrels(root, ln, w, rng)
	elif kind == "poller":
		_bollard(root)
	else:
		_crates(root, ln, w, rng)


static func _barrels(root: Node3D, ln: float, w: float, rng: RandomNumberGenerator) -> void:
	var sb := Props.mesh("road", "RK_Impact_Attenuator_Sand_Barrels")
	if sb != null:
		# Modell: 2,92 breit (X), 3,92 lang (Z) -> längs zur Fahrbahn drehen und einpassen
		var sz := sb.get_aabb().size
		var sx := ln / sz.z
		var sz2 := w / sz.x
		var mi := MeshInstance3D.new()
		mi.mesh = sb
		mi.transform = Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis().scaled(Vector3(sz2, 1.0, sx)), Vector3.ZERO)
		root.add_child(mi)
		return
	var drum := Props.mesh("road", "RK_Channelizer_Drum")
	if drum == null:
		return
	for q in 4:
		var px := (float(q % 2) - 0.5) * ln * 0.5
		var pz := (float(q / 2) - 0.5) * w * 0.55
		var mi := MeshInstance3D.new()
		mi.mesh = drum
		mi.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(px, 0, pz))
		root.add_child(mi)


static func _mats() -> void:
	if _wood != null:
		return
	_wood = StandardMaterial3D.new()
	_wood.albedo_color = Color("b0844e")
	_wood.albedo_texture = Visuals._noise_tex("wood_a", 0.08, 3, false, 0.0, Visuals._ramp(Color(0.75, 0.68, 0.6), Color(1.0, 0.95, 0.9)))
	_wood.uv1_triplanar = true
	_wood.uv1_scale = Vector3(0.5, 0.12, 0.5)
	_wood.roughness = 0.85
	_wood_dark = _wood.duplicate()
	_wood_dark.albedo_color = Color("7d5a34")
	_strap = StandardMaterial3D.new()
	_strap.albedo_color = Color("3a3d42")
	_strap.metallic = 0.6
	_strap.roughness = 0.45


static func _box(root: Node3D, size: Vector3, pos: Vector3, rot: float, m: Material) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = m
	mi.transform = Transform3D(Basis(Vector3.UP, rot), pos)
	root.add_child(mi)


## Holzkiste mit Rahmenleisten und Metallecken
static func _crate(root: Node3D, s: float, pos: Vector3, rot: float) -> void:
	var b := Basis(Vector3.UP, rot)
	_box(root, Vector3(s * 0.96, s * 0.96, s * 0.96), pos + Vector3(0, s * 0.5, 0), rot, _wood)
	var t := s * 0.08
	# Rahmen: vier senkrechte und je vier waagrechte Leisten oben/unten
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			_box(root, Vector3(t, s, t), pos + b * Vector3(cx * (s * 0.5 - t * 0.4), s * 0.5, cz * (s * 0.5 - t * 0.4)), rot, _wood_dark)
	for yy: float in [t * 0.5, s - t * 0.5]:
		for c: float in [-1.0, 1.0]:
			_box(root, Vector3(s, t, t), pos + b * Vector3(0, yy, c * (s * 0.5 - t * 0.4)), rot, _wood_dark)
			_box(root, Vector3(t, t, s), pos + b * Vector3(c * (s * 0.5 - t * 0.4), yy, 0), rot, _wood_dark)
	# Diagonale Strebe vorn/hinten als schmales Brett
	for c: float in [-1.0, 1.0]:
		var bm := BoxMesh.new()
		bm.size = Vector3(s * 1.2, t * 0.8, t * 0.5)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = _wood_dark
		mi.transform = Transform3D(b * Basis(Vector3.FORWARD, PI * 0.25), pos + b * Vector3(0, s * 0.5, c * (s * 0.5 + 0.01)))
		root.add_child(mi)
	# Spannband
	_box(root, Vector3(s * 0.99, 0.04, s * 0.99), pos + Vector3(0, s * 0.62, 0), rot, _strap)


static func _pallet(root: Node3D, ln: float, w: float, pos: Vector3, rot: float) -> void:
	var b := Basis(Vector3.UP, rot)
	for c: float in [-1.0, 0.0, 1.0]:
		_box(root, Vector3(ln, 0.09, 0.14), pos + b * Vector3(0, 0.045, c * (w * 0.5 - 0.07)), rot, _wood_dark)
	var n := int(ln / 0.2)
	for q in n:
		var x := -ln * 0.5 + (q + 0.5) * ln / n
		_box(root, Vector3(0.12, 0.03, w), pos + b * Vector3(x, 0.105, 0), rot, _wood)


static func _crates(root: Node3D, ln: float, w: float, rng: RandomNumberGenerator) -> void:
	_mats()
	_pallet(root, ln, w, Vector3.ZERO, 0.0)
	var s := minf(ln * 0.48, w * 0.48)
	var base := Vector3(0, 0.12, 0)
	var spots: Array = [Vector3(-ln * 0.25, 0, -w * 0.25), Vector3(ln * 0.25, 0, -w * 0.25),
		Vector3(-ln * 0.25, 0, w * 0.25), Vector3(ln * 0.25, 0, w * 0.25)]
	for p: Vector3 in spots:
		_crate(root, s * rng.randf_range(0.9, 1.0), base + p + Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05)), rng.randf_range(-0.08, 0.08))
	# zweite Lage, versetzt
	var top := base + Vector3(0, s * 0.96, 0)
	_crate(root, s * 0.95, top + spots[rng.randi() % 2] * 0.6, rng.randf_range(-0.25, 0.25))
	if rng.randf() < 0.7:
		_crate(root, s * 0.8, top + spots[2 + rng.randi() % 2] * 0.6, rng.randf_range(-0.3, 0.3))


## Versenkbarer Stahlpoller: gelb-schwarz, Reflexstreifen, LED-Ring oben, Bodenplatte
static func _bollard(root: Node3D) -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("f2c318")
	steel.metallic = 0.55
	steel.roughness = 0.35
	var black := StandardMaterial3D.new()
	black.albedo_color = Color("161616")
	black.roughness = 0.5
	var refl := StandardMaterial3D.new()
	refl.albedo_color = Color("e8eef2")
	refl.metallic = 0.3
	refl.roughness = 0.15
	var led := StandardMaterial3D.new()
	led.albedo_color = Color("ff2a1a")
	led.emission_enabled = true
	led.emission = Color("ff2a1a")
	led.emission_energy_multiplier = 3.0
	var plate := StandardMaterial3D.new()
	plate.albedo_color = Color("6c7076")
	plate.metallic = 0.7
	plate.roughness = 0.5
	_cyl(root, 0.55, 0.55, 0.05, 0.025, plate)
	_cyl(root, 0.3, 0.3, 1.05, 0.55, steel)
	_cyl(root, 0.31, 0.31, 0.12, 0.42, black)
	_cyl(root, 0.31, 0.31, 0.12, 0.72, black)
	_cyl(root, 0.305, 0.305, 0.06, 0.92, refl)
	_cyl(root, 0.26, 0.3, 0.06, 1.1, led)
	_cyl(root, 0.24, 0.26, 0.04, 1.15, steel)


static func _cyl(root: Node3D, rt: float, rb: float, h: float, y: float, m: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = 20
	c.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.position = Vector3(0, y, 0)
	root.add_child(mi)
