@tool
extends Node3D
## Boost-Panel (3,2 x 2,6 m, Ursprung Mitte am Boden, Fahrtrichtung +X) und Geschenkbox (1,1 m, schwebt, dreht sich).

@export_enum("boostpad", "giftbox") var kind := "boostpad"

var _box: Node3D
var _t := 0.0


func _ready() -> void:
	for c in get_children():
		c.queue_free()
	if kind == "boostpad":
		_pad()
	else:
		_gift()
		_t = randf() * TAU


func _process(delta: float) -> void:
	if _box == null:
		return
	_t += delta
	_box.rotation.y = _t * 1.4
	_box.rotation.x = sin(_t * 0.9) * 0.25
	_box.position.y = sin(_t * 2.2) * 0.12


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
	_box.position.y = 0.0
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
