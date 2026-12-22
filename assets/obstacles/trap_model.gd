@tool
extends Node3D
## Fallen am Straßenrand: Wer den Auslöser umfährt, lässt sie umkippen und versperrt die Strecke
## für die Nachfolgenden. Vertrag mit dem Strecken-Thread (Layout-Key traps [{kind, at, side}]):
##   Ursprung am Straßenrand auf dem Boden, +X entlang der Fahrtrichtung, +Z zeigt zur Straße.
##   trigger() kippt die Falle in ca. FALL_T Sekunden um, reset() stellt sie wieder auf.
##   block_w() = wie weit (m, ab Ursprung in +Z) sie danach auf der Fahrbahn liegt, block_len() = Länge in X.
##   Knoten "Trigger" markiert den Pfosten bzw. die Stelle, die man anfahren muss.

@export_enum("geruest", "baum", "container_stapel", "werbetafel") var kind := "geruest"

const FALL_T := 0.8
const SIZES := {   # [Länge X, Breite quer nach dem Umfallen]
	"geruest": [7.0, 5.2],
	"baum": [2.5, 10.5],
	"container_stapel": [2.6, 6.4],
	"werbetafel": [6.0, 5.0],
}

var pivot: Node3D     # dreht sich beim Umfallen um die X-Achse (Kante zur Straße)
var t := -1.0         # <0: steht, 0..1: fällt, 1: liegt
var _dust: GPUParticles3D


func block_w() -> float:
	return SIZES[kind][1]


func block_len() -> float:
	return SIZES[kind][0]


func is_down() -> bool:
	return t >= 1.0


func trigger() -> void:
	if t < 0.0:
		t = 0.0
		set_process(true)


func reset() -> void:
	t = -1.0
	if pivot:
		pivot.rotation = Vector3.ZERO
		if kind == "container_stapel":
			pivot.position = Vector3(0, 2.6, 0)
	var trg := get_node_or_null("Trigger")
	if trg:
		trg.rotation = Vector3.ZERO
		trg.position.y = 0.0


func _ready() -> void:
	for c in get_children():
		c.queue_free()
	pivot = Node3D.new()
	pivot.name = "Pivot"
	add_child(pivot)
	match kind:
		"geruest":
			_scaffold()
		"baum":
			_tree()
		"container_stapel":
			_containers()
		"werbetafel":
			_billboard()
	_make_dust()
	set_process(false)


func _process(delta: float) -> void:
	if t < 0.0 or t >= 1.0:
		set_process(false)
		return
	t = minf(1.0, t + delta / FALL_T)
	# beschleunigt fallen (Schwerkraft), am Ende kurz nachfedern
	var a := t * t
	var ang := a * PI * 0.5
	if t >= 1.0:
		ang = PI * 0.5
		if _dust:
			_dust.restart()
			_dust.emitting = true
	if kind == "container_stapel":
		# oberer Container kippt herunter und dreht sich dabei quer über die Fahrbahn
		var L := 6.1
		pivot.position = Vector3(0, 2.6 * (1.0 - a), (L * 0.5 + 0.3) * a)
		pivot.rotation = Vector3(sin(t * PI) * 0.35, a * PI * 0.5, 0)
	else:
		pivot.rotation.x = ang
	var trg := get_node_or_null("Trigger")
	if trg and kind != "baum":
		trg.rotation.x = minf(1.0, t * 3.0) * PI * 0.45


# ---------- Materialien ----------
func _m(c: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _mesh(mesh: Mesh, pos: Vector3, m: Material, parent: Node3D = null, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	(parent if parent else pivot).add_child(mi)
	return mi


func _box(size: Vector3, pos: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(b, pos, m, parent)


func _pipe(a: Vector3, b: Vector3, r: float, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 8
	c.rings = 1
	var mi := _mesh(c, (a + b) * 0.5, m, parent)
	var dir := (b - a).normalized()
	if absf(dir.dot(Vector3.UP)) < 0.999:
		mi.basis = Basis(Quaternion(Vector3.UP, dir))
	return mi


func _stripes() -> StandardMaterial3D:
	# rot-weiße Warnstreifen (prozedural)
	var img := Image.create(64, 8, false, Image.FORMAT_RGB8)
	for x in 64:
		for y in 8:
			img.set_pixel(x, y, Color("d32f2f") if ((x + y * 2) / 8) % 2 == 0 else Color("f5f5f5"))
	var m := _m(Color.WHITE, 0.5)
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_scale = Vector3(3, 1, 1)
	return m


func _trigger_post(pos: Vector3, h: float) -> void:
	# Anfahr-Pfosten mit Warnstreifen; fällt beim Auslösen mit um
	var trg := Node3D.new()
	trg.name = "Trigger"
	trg.position = pos
	add_child(trg)
	_pipe(Vector3.ZERO, Vector3(0, h, 0), 0.09, _stripes(), trg)
	_box(Vector3(0.5, 0.12, 0.5), Vector3(0, 0.06, 0), _m(Color("3a3a3a"), 0.8), trg)


# ---------- Modelle ----------
func _scaffold() -> void:
	var L: float = SIZES.geruest[0]
	var H := 4.6
	var D := 1.3
	var steel := _m(Color("a9adb2"), 0.35, 0.85)
	var wood := _m(Color("b0814f"), 0.85)
	var net := _m(Color(0.15, 0.55, 0.25, 0.55), 0.9)
	net.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	net.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Gerüst steht auf der Straßenseite (Ursprung) und reicht D nach außen (-Z); kippt um die Kante z=0
	var xs: Array[float] = []
	var n := 4
	for i in n:
		xs.append(-L * 0.5 + L * i / (n - 1))
	for x in xs:
		for z: float in [0.0, -D]:
			_pipe(Vector3(x, 0, z), Vector3(x, H, z), 0.045, steel)
	for lvl in [1.5, 3.0, H]:
		for z: float in [0.0, -D]:
			_pipe(Vector3(-L * 0.5, lvl, z), Vector3(L * 0.5, lvl, z), 0.04, steel)
		_box(Vector3(L, 0.06, D), Vector3(0, lvl - 0.04, -D * 0.5), wood)
		_box(Vector3(L, 0.15, 0.03), Vector3(0, lvl + 0.08, 0.0), wood)
	# Diagonalen
	for i in n - 1:
		_pipe(Vector3(xs[i], 0.1, 0), Vector3(xs[i + 1], 1.5, 0), 0.035, steel)
		_pipe(Vector3(xs[i], 1.6, 0), Vector3(xs[i + 1], 3.0, 0), 0.035, steel)
	# Schutznetz auf der Straßenseite
	_box(Vector3(L, H - 0.3, 0.02), Vector3(0, (H - 0.3) * 0.5 + 0.3, 0.05), net)
	# Fußplatten
	for x in xs:
		for z: float in [0.0, -D]:
			_box(Vector3(0.25, 0.04, 0.25), Vector3(x, 0.02, z), steel)
	_trigger_post(Vector3(-L * 0.5 - 0.8, 0, 0.6), 1.1)


func _tree() -> void:
	var H := 10.5
	if Stil.art == "gipfelsturm":
		_mesh(NaturGipfel.tanne(5), Vector3.ZERO, null)
		_tree_trigger()
		return
	var tm: Mesh = Props.mesh("maple", "SM_Maple_Forest_01") if Engine.get_main_loop() != null else null
	if tm != null:
		var mi := _mesh(tm, Vector3.ZERO, null)
		mi.material_override = null
		var hh := maxf(0.1, tm.get_aabb().size.y)
		mi.scale = Vector3.ONE * (H / hh)
		_tree_trigger()
		return
	var bark := _m(Color("5a4130"), 0.95)
	var leaves := _m(Color("3f6b2f"), 0.9)
	# Stamm (kippt um seinen Fuß zur Straße)
	var c := CylinderMesh.new()
	c.top_radius = 0.18
	c.bottom_radius = 0.32
	c.height = H * 0.75
	c.radial_segments = 10
	_mesh(c, Vector3(0, H * 0.375, 0), bark)
	# Krone aus einigen Kugeln
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 6:
		var s := SphereMesh.new()
		var r := rng.randf_range(1.3, 2.0)
		s.radius = r
		s.height = r * 1.8
		s.radial_segments = 12
		s.rings = 6
		_mesh(s, Vector3(rng.randf_range(-0.8, 0.8), H * 0.62 + rng.randf_range(0, H * 0.3), rng.randf_range(-0.8, 0.8)), leaves)
	_tree_trigger()


func _tree_trigger() -> void:
	# Säge-Kerbe als Auslöser: angesägter Baum, Warnband am Stamm
	var trg := Node3D.new()
	trg.name = "Trigger"
	add_child(trg)
	_box(Vector3(0.7, 0.12, 0.05), Vector3(0, 1.0, 0.33), _stripes(), trg)


func _containers() -> void:
	var cols := [Color("c0392b"), Color("2e86c1")]
	var W := 2.44
	var Hc := 2.6
	var L := 6.1
	# unterer Container bleibt stehen (nicht am Pivot), oberer kippt zur Straße
	var lower := Node3D.new()
	add_child(lower)
	_container(lower, Vector3(0, 0, -W * 0.5), L, W, Hc, cols[0])
	pivot.position = Vector3(0, Hc, 0)
	_container(pivot, Vector3(0, 0, -W * 0.5), L, W, Hc, cols[1])
	# Keil, den man wegfährt
	_trigger_post(Vector3(-L * 0.5 - 0.6, 0, 0.5), 0.9)


func _container(parent: Node3D, pos: Vector3, L: float, W: float, H: float, col: Color) -> void:
	var m := _m(col, 0.55, 0.4)
	_box(Vector3(L, H, W), pos + Vector3(0, H * 0.5, 0), m, parent)
	# Rippen
	var rib := _m(col.darkened(0.25), 0.6, 0.4)
	var n := 14
	for i in n:
		var x := -L * 0.5 + L * (i + 0.5) / n
		for s: float in [-1.0, 1.0]:
			_box(Vector3(0.08, H * 0.92, 0.04), pos + Vector3(x, H * 0.5, s * (W * 0.5 + 0.02)), rib, parent)
	# Eckbeschläge
	var corner := _m(Color("2b2b2b"), 0.7, 0.3)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for y: float in [0.1, H - 0.1]:
				_box(Vector3(0.18, 0.2, 0.18), pos + Vector3(sx * (L * 0.5 - 0.09), y, sz * (W * 0.5 - 0.09)), corner, parent)


func _billboard() -> void:
	var L: float = SIZES.werbetafel[0]
	var H := 5.0
	var steel := _m(Color("6d7378"), 0.4, 0.8)
	for x: float in [-L * 0.32, L * 0.32]:
		_pipe(Vector3(x, 0, -0.3), Vector3(x, H, -0.3), 0.12, steel)
	# Tafel: fiktive Werbung (Farbverlauf + Logo-Kreis), keine echten Marken
	var img := Image.create(256, 128, false, Image.FORMAT_RGB8)
	for x in 256:
		for y in 128:
			var c := Color("ff8a1f").lerp(Color("e5482f"), float(x) / 256.0)
			if Vector2(x - 60, y - 64).length() < 38:
				c = Color("fff1c2")
			if y > 52 and y < 76 and x > 120 and x < 230 and (x / 10) % 2 == 0:
				c = Color.WHITE
			img.set_pixel(x, y, c)
	var face := _m(Color.WHITE, 0.5)
	face.albedo_texture = ImageTexture.create_from_image(img)
	face.emission_enabled = true
	face.emission_texture = face.albedo_texture
	face.emission_energy_multiplier = 0.15
	_box(Vector3(L, 2.6, 0.12), Vector3(0, H - 1.0, -0.2), face)
	_box(Vector3(L + 0.2, 0.12, 0.3), Vector3(0, H - 2.35, -0.25), steel)
	_trigger_post(Vector3(-L * 0.5 - 0.7, 0, 0.6), 1.0)


func _make_dust() -> void:
	_dust = GPUParticles3D.new()
	_dust.one_shot = true
	_dust.emitting = false
	_dust.amount = 40
	_dust.lifetime = 1.4
	_dust.explosiveness = 0.9
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(block_len() * 0.5, 0.2, block_w() * 0.5)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 60.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 3.0
	pm.gravity = Vector3(0, -1.0, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	pm.color = Color(0.75, 0.7, 0.62, 0.5)
	_dust.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 1.2)
	var dm := StandardMaterial3D.new()
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dm.vertex_color_use_as_albedo = true
	dm.albedo_texture = _soft_dot()
	q.material = dm
	_dust.draw_pass_1 = q
	_dust.position = Vector3(0, 0.3, block_w() * 0.5)
	add_child(_dust)


static var _dot_tex: Texture2D
static func _soft_dot() -> Texture2D:
	if _dot_tex == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for x in 32:
			for y in 32:
				var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
				img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 2))
		_dot_tex = ImageTexture.create_from_image(img)
	return _dot_tex
