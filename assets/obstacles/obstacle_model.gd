@tool
extends Node3D
## Modelle für die bewegten Hindernisse (Zug, Tram, Bus, Kran-Last, Welle, Felsbrocken, Schranke).
## Ursprung in der Mitte am Boden, Länge entlang +X (Vertrag mit obstacles.gd).
## Fahrzeuge sind aus Grundkörpern gebaut (fiktive Lackierungen, keine echten Marken);
## Schranke/Kran-Last nutzen Teile aus den Bausätzen (props.gd), Felsbrocken das Felsmodell.

@export_enum("zug", "tram", "bus", "kran", "welle", "felsbrocken", "schranke") var kind := "bus"


func _ready() -> void:
	for c in get_children():
		c.queue_free()
	match kind:
		"zug":
			_train()
		"tram":
			_tram()
		"bus":
			_bus()
		"kran":
			_crane_load()
		"welle":
			_wave()
		"felsbrocken":
			_rock()
		"schranke":
			_barrier()


# ---------- Materialien ----------
func _paint(c: Color, rough := 0.35, metal := 0.3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.clearcoat_enabled = true
	m.clearcoat = 0.4
	return m


func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.08, 0.12, 0.16)
	m.roughness = 0.05
	m.metallic = 0.6
	m.emission_enabled = true
	m.emission = Color(1.0, 0.85, 0.6)
	m.emission_energy_multiplier = 0.02
	return m


func _dark() -> StandardMaterial3D:
	return _paint(Color(0.07, 0.07, 0.08), 0.8, 0.2)


func _lamp(c: Color, e := 4.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


func _box(size: Vector3, pos: Vector3, m: Material, bevel := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if bevel > 0.0:
		# abgerundeter Kasten: Kapsel-Querschnitt über eine Box mit runden Kanten angenähert
		var bm := BoxMesh.new()
		bm.size = size
		bm.subdivide_width = 2
		mi.mesh = bm
	else:
		var bm2 := BoxMesh.new()
		bm2.size = size
		mi.mesh = bm2
	mi.material_override = m
	mi.position = pos
	add_child(mi)
	return mi


func _wheel(pos: Vector3, r: float, w: float) -> void:
	var cy := CylinderMesh.new()
	cy.top_radius = r
	cy.bottom_radius = r
	cy.height = w
	cy.radial_segments = 20
	var mi := MeshInstance3D.new()
	mi.mesh = cy
	mi.material_override = _dark()
	mi.rotation.x = PI / 2.0
	mi.position = pos
	add_child(mi)
	var hub := CylinderMesh.new()
	hub.top_radius = r * 0.55
	hub.bottom_radius = r * 0.55
	hub.height = w + 0.02
	var hi := MeshInstance3D.new()
	hi.mesh = hub
	hi.material_override = _paint(Color(0.75, 0.76, 0.78), 0.25, 0.9)
	hi.rotation.x = PI / 2.0
	hi.position = pos
	add_child(hi)


## Fensterband an beiden Seiten eines Wagenkastens
func _windows(len: float, x0: float, y: float, h: float, half_w: float, n: int, gap := 0.25) -> void:
	var g := _glass()
	var seg := len / n
	for i in n:
		var x := x0 - len * 0.5 + seg * (i + 0.5)
		for s: float in [-1.0, 1.0]:
			_box(Vector3(seg - gap, h, 0.04), Vector3(x, y, s * (half_w + 0.01)), g)


# ---------- Fahrzeuge ----------
func _railcar(len: float, x: float, body: Color, stripe: Color, front: int) -> void:
	var w := 3.0
	var h := 3.6
	_box(Vector3(len, h, w), Vector3(x, 0.9 + h * 0.5, 0), _paint(body))
	_box(Vector3(len, 0.35, w + 0.02), Vector3(x, 1.6, 0), _paint(stripe, 0.4, 0.2))
	# gewölbtes Dach statt flacher Platte
	var roof := CylinderMesh.new()
	roof.top_radius = w * 0.5
	roof.bottom_radius = w * 0.5
	roof.height = len - (1.6 if front != 0 else 0.0)
	roof.radial_segments = 24
	var rm := MeshInstance3D.new()
	rm.mesh = roof
	rm.material_override = _paint(body.darkened(0.08))
	rm.rotation.z = PI / 2.0
	rm.scale = Vector3(0.28, 1.0, 1.0)   # nach Drehung: Y-Achse des Zylinders liegt in X, Höhe gestaucht
	rm.position = Vector3(x - front * 0.8, 0.9 + h, 0)
	add_child(rm)
	# Klimageräte
	for ax: float in [-len * 0.25, len * 0.2]:
		_box(Vector3(2.2, 0.35, 1.4), Vector3(x + ax, 0.9 + h + 0.35, 0), _paint(Color(0.55, 0.57, 0.6), 0.6, 0.5))
	# Türen (dunkle Fugen + Glas)
	for dx: float in [-len * 0.3, len * 0.3]:
		for sd: float in [-1.0, 1.0]:
			_box(Vector3(1.3, 2.3, 0.03), Vector3(x + dx, 2.15, sd * (w * 0.5 + 0.02)), _paint(body.darkened(0.18)))
			_box(Vector3(0.5, 0.9, 0.02), Vector3(x + dx - 0.3, 2.7, sd * (w * 0.5 + 0.04)), _glass())
			_box(Vector3(0.5, 0.9, 0.02), Vector3(x + dx + 0.3, 2.7, sd * (w * 0.5 + 0.04)), _glass())
	# Schürze unten
	_box(Vector3(len, 0.35, w - 0.1), Vector3(x, 1.05, 0), _paint(body.darkened(0.35), 0.6, 0.3))
	_windows(len - 3.0, x, 3.2, 1.1, w * 0.5, int(len / 2.2))
	# Drehgestelle
	for bx: float in [-len * 0.32, len * 0.32]:
		_box(Vector3(3.2, 0.6, w - 0.4), Vector3(x + bx, 0.6, 0), _dark())
		for wx: float in [-0.9, 0.9]:
			for s: float in [-1.0, 1.0]:
				_wheel(Vector3(x + bx + wx, 0.5, s * 1.2), 0.45, 0.2)
	# Front: schräge Nase mit Scheibe und Lichtern
	if front != 0:
		var nose := PrismMesh.new()
		nose.size = Vector3(1.8, h * 0.7, w)
		nose.left_to_right = 0.0 if front > 0 else 1.0
		var nm := MeshInstance3D.new()
		nm.mesh = nose
		nm.material_override = _paint(body)
		nm.position = Vector3(x + front * (len * 0.5 + 0.9), 0.9 + h * 0.35, 0)
		add_child(nm)
		_box(Vector3(1.8, 0.35, w + 0.02), Vector3(x + front * (len * 0.5 + 0.9), 1.6, 0), _paint(stripe, 0.4, 0.2))
		# Stromabnehmer auf dem Führerwagen
		var pa := _box(Vector3(1.8, 0.06, 0.06), Vector3(x - front * 2.0, 0.9 + h + 0.95, 0), _dark())
		pa.rotation.z = 0.45 * front
		_box(Vector3(0.2, 0.06, 1.8), Vector3(x - front * 1.2, 0.9 + h + 1.35, 0), _dark())
		var fx := x + front * len * 0.5
		_box(Vector3(0.06, 1.3, w - 0.5), Vector3(fx + front * 0.01, 3.3, 0), _glass())
		for s: float in [-1.0, 1.0]:
			_box(Vector3(0.08, 0.25, 0.45), Vector3(fx + front * 0.03, 1.5, s * 1.0), _lamp(Color(1.0, 0.95, 0.85)))


func _train() -> void:
	# Regionalzug, drei Wagen à 15 m (fiktive Lackierung)
	var body := Color("d8dde2")
	var stripe := Color("c0392b")
	_railcar(15.0, 15.5, body, stripe, 1)
	_railcar(15.0, 0.0, body, stripe, 0)
	_railcar(15.0, -15.5, body, stripe, -1)
	for gx: float in [7.75, -7.75]:
		_box(Vector3(0.6, 3.0, 2.4), Vector3(gx, 2.4, 0), _dark())


func _tram() -> void:
	var body := Color("f2c230")
	var stripe := Color("2b3a4a")
	_railcar(13.5, 6.9, body, stripe, 1)
	_railcar(13.5, -6.9, body, stripe, -1)
	_box(Vector3(0.6, 2.8, 2.3), Vector3(0, 2.3, 0), _dark())
	# Stromabnehmer
	_box(Vector3(1.6, 0.08, 0.08), Vector3(3.0, 5.4, 0), _dark()).rotation.z = 0.5
	_box(Vector3(1.6, 0.08, 1.4), Vector3(3.6, 5.8, 0), _dark())


func _bus() -> void:
	var len := 12.0
	var w := 2.55
	var h := 3.0
	_box(Vector3(len, h, w), Vector3(0, 0.45 + h * 0.5, 0), _paint(Color("1f6fb2")))
	_box(Vector3(len, 0.5, w + 0.02), Vector3(0, 0.75, 0), _paint(Color("e9eef2"), 0.4, 0.2))
	_windows(len - 2.6, -0.5, 2.35, 1.2, w * 0.5, 6)
	_box(Vector3(0.06, 1.7, w - 0.3), Vector3(len * 0.5 + 0.01, 2.3, 0), _glass())
	_box(Vector3(len - 1.0, 0.2, w - 0.6), Vector3(-0.3, 0.45 + h + 0.1, 0), _paint(Color(0.6, 0.62, 0.65), 0.6, 0.4))
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0.08, 0.22, 0.4), Vector3(len * 0.5 + 0.03, 0.95, s * 0.95), _lamp(Color(1.0, 0.95, 0.85)))
		_box(Vector3(0.08, 0.3, 0.3), Vector3(-len * 0.5 - 0.03, 1.0, s * 1.0), _lamp(Color(1.0, 0.1, 0.05), 2.0))
		_wheel(Vector3(3.8, 0.5, s * (w * 0.5 - 0.15)), 0.5, 0.32)
		_wheel(Vector3(-3.4, 0.5, s * (w * 0.5 - 0.15)), 0.5, 0.32)
	# Zielanzeige
	var lb := Label3D.new()
	lb.text = "SONDERFAHRT"
	lb.font_size = 64
	lb.pixel_size = 0.008
	lb.modulate = Color(1.0, 0.7, 0.2)
	lb.position = Vector3(len * 0.5 + 0.05, 3.05, 0)
	lb.rotation.y = PI / 2.0
	add_child(lb)


# ---------- Kran-Last, Schranke, Felsbrocken, Welle ----------
func _crane_load() -> void:
	var m := Props.mesh("port", "CT_Container_20ft_Standard_Red")
	if m != null:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.scale = Vector3(0.46, 0.85, 1.1)   # 2,8 m lange Kiste
		mi.position = Vector3(0, 0.5, 0)
		add_child(mi)
	else:
		_box(Vector3(2.8, 2.2, 2.8), Vector3(0, 1.6, 0), _paint(Color("e67e22")))
	# Seile zum Haken
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var r := _box(Vector3(0.05, 3.2, 0.05), Vector3(s.x * 0.6, 4.6, s.y * 0.6), _dark())
		r.rotation = Vector3(-s.y * 0.22, 0, s.x * 0.22)
	_box(Vector3(0.6, 0.5, 0.6), Vector3(0, 6.2, 0), _paint(Color("f1c40f"), 0.5, 0.3))
	_box(Vector3(0.12, 14.0, 0.12), Vector3(0, 13.3, 0), _dark())


func _barrier() -> void:
	# Echte Schranke: Pfosten am Rand, rot-weißer Schlagbaum über die gesperrte Fahrbahnhälfte,
	# Warnleuchten. obstacles.gd hebt den ganzen Knoten zum Seitenwechsel an; das Modell bleibt
	# dann am Boden stehen und klappt stattdessen den Schlagbaum hoch (siehe _process).
	set_process(true)
	var post := _paint(Color("d9dde0"), 0.4, 0.4)
	_box(Vector3(0.45, 1.3, 0.45), Vector3(0, 0.65, 3.2), post)
	_box(Vector3(0.6, 0.12, 0.6), Vector3(0, 0.06, 3.2), _dark())
	# Warnschild am Pfosten
	_box(Vector3(0.05, 0.6, 0.6), Vector3(0.25, 1.0, 3.2), _paint(Color("e5482f"), 0.5, 0.0))
	_box(Vector3(0.06, 0.12, 0.42), Vector3(0.26, 1.0, 3.2), _paint(Color.WHITE, 0.5, 0.0))
	_arm = Node3D.new()
	_arm.position = Vector3(0, 1.1, 3.2)
	add_child(_arm)
	var stripes := 7
	for k in stripes:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.14, 6.6 / stripes)
		mi.mesh = bm
		mi.material_override = _paint(Color("e5482f") if k % 2 == 0 else Color.WHITE, 0.4, 0.1)
		mi.position = Vector3(0, 0, -0.3 - (k + 0.5) * 6.6 / stripes)
		_arm.add_child(mi)
	# Gitter, das unter dem Schlagbaum hängt (macht die Sperre deutlich sichtbar)
	for k in 6:
		var mi2 := MeshInstance3D.new()
		var bm2 := BoxMesh.new()
		bm2.size = Vector3(0.04, 0.55, 0.04)
		mi2.mesh = bm2
		mi2.material_override = _paint(Color("e5482f"), 0.5, 0.0)
		mi2.position = Vector3(0, -0.33, -0.9 - k * 1.05)
		_arm.add_child(mi2)
	_blink_l = []
	for z: float in [-2.3, -5.2]:
		var lm := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.11
		sm.height = 0.22
		lm.mesh = sm
		lm.material_override = _lamp(Color(1.0, 0.15, 0.1), 6.0)
		lm.position = Vector3(0, 0.15, z)
		_arm.add_child(lm)
		_blink_l.append(lm)
	# Bodenmarkierung: rote Schraffur auf der gesperrten Hälfte
	for k in 5:
		var sm2 := _box(Vector3(0.6, 0.015, 1.2), Vector3(-1.5 + k * 0.0, 0.012, -0.8 - k * 1.25), _paint(Color("e5482f"), 0.6, 0.0))
		sm2.rotation.y = 0.6


var _arm: Node3D
var _blink_l: Array = []
var _ymin := 1e9
var _bt := 0.0


func _barrier_tick(delta: float) -> void:
	var par := get_parent() as Node3D
	if par == null or _arm == null:
		return
	_bt += delta
	var y := par.global_position.y
	# Boden merken (in Ruhe am tiefsten); angehoben = Seitenwechsel -> Schlagbaum hoch
	if y < _ymin:
		_ymin = y
	var lift := maxf(0.0, y - _ymin)
	if lift > 3.0:
		_ymin = y   # Strecke steigt an: neue Bodenhöhe
		lift = 0.0
	position.y = -lift
	var want := PI * 0.45 if lift > 0.5 else 0.0
	_arm.rotation.x = lerp_angle(_arm.rotation.x, want, 1.0 - exp(-6.0 * delta))
	var on := fmod(_bt, 0.8) < 0.4
	for i in _blink_l.size():
		(_blink_l[i] as Node3D).visible = on if i == 0 else not on


var _dust: GPUParticles3D
const ROCK_R := 1.7


## obstacles.gd dreht den ganzen Knoten um seinen Bodenpunkt (rotation.z = Rollwinkel).
## Hier wird das so ausgeglichen, dass der Stein um seinen Mittelpunkt rollt und leicht hüpft.
func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if kind == "schranke":
		_barrier_tick(_delta)
		return
	if kind != "felsbrocken":
		return
	var par := get_parent() as Node3D
	if par == null:
		return
	var r := par.rotation.z
	var rz := Basis(Vector3(0, 0, 1), r)
	var hop := absf(sin(r * 1.3)) * 0.25
	var t_up := Transform3D(Basis.IDENTITY, Vector3(0, ROCK_R + hop, 0))
	var t_dn := Transform3D(Basis.IDENTITY, Vector3(0, -ROCK_R, 0))
	transform = Transform3D(Basis.IDENTITY, _pos0) * Transform3D(rz.inverse(), Vector3.ZERO) * t_up * Transform3D(rz, Vector3.ZERO) * t_dn
	if _dust:
		_dust.global_position = par.global_position + Vector3(0, 0.2, 0)
		_dust.emitting = par.visible


var _pos0 := Vector3.ZERO

func _rock() -> void:
	_pos0 = position
	set_process(true)
	_rock_dust()
	if Stil.art == "gipfelsturm":
		var mi := MeshInstance3D.new()
		mi.mesh = NaturGipfel.rollfels()
		add_child(mi)
		return
	var path := "res://assets/scenery/rock_1.glb"
	if ResourceLoader.exists(path):
		var r: Node3D = load(path).instantiate()
		add_child(r)
		# auf ca. 3,4 m Durchmesser bringen
		var aabb := _aabb(r)
		var s := 3.4 / maxf(0.01, maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z)))
		r.scale = Vector3.ONE * s
		r.position = Vector3(0, 1.7, 0) - aabb.get_center() * s
	else:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.8
		sm.height = 3.4
		mi.mesh = sm
		mi.material_override = _paint(Color("7a6a58"), 0.95, 0.0)
		mi.position = Vector3(0, 1.7, 0)
		add_child(mi)


func _rock_dust() -> void:
	_dust = GPUParticles3D.new()
	_dust.top_level = true
	_dust.amount = 60
	_dust.lifetime = 1.6
	_dust.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.0
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 70.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 2.0
	pm.gravity = Vector3(0, -0.6, 0)
	pm.scale_min = 0.8
	pm.scale_max = 1.8
	var grad := Gradient.new()
	grad.set_color(0, Color(0.72, 0.64, 0.54, 0.55))
	grad.set_color(1, Color(0.72, 0.64, 0.54, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	_dust.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for x in 32:
		for y in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 2))
	m.albedo_texture = ImageTexture.create_from_image(img)
	q.material = m
	_dust.draw_pass_1 = q
	add_child(_dust)


func _aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		var a: AABB = mi.transform * mi.get_aabb()
		out = a if first else out.merge(a)
		first = false
	return out


func _wave() -> void:
	# gewölbte Wasserwalze mit Schaumkrone, 12 x 8 m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 24
	var nz := 12
	for iz in nz:
		for ix in nx:
			var q := [Vector2(ix, iz), Vector2(ix + 1, iz), Vector2(ix, iz + 1), Vector2(ix + 1, iz), Vector2(ix + 1, iz + 1), Vector2(ix, iz + 1)]
			for p: Vector2 in q:
				var u := p.x / nx
				var v := p.y / nz
				var z := (v - 0.5) * 8.0
				var hgt := sin(v * PI) * 1.6 * (0.85 + 0.15 * sin(u * 9.0))
				var curl := pow(v, 3.0) * 1.2
				st.set_uv(Vector2(u * 3.0, v))
				st.set_color(Color(1, 1, 1, 1).lerp(Color(0.3, 0.6, 0.7), 1.0 - smoothstep(0.55, 0.85, v)))
				st.add_vertex(Vector3((u - 0.5) * 12.0, hgt + curl * 0.3, z - curl))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.75, 0.9, 0.95, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true
	m.emission = Color(0.4, 0.6, 0.65)
	m.emission_energy_multiplier = 0.15
	mi.material_override = m
	add_child(mi)
	# Gischt
	var p := CPUParticles3D.new()
	p.amount = 80
	p.lifetime = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(6, 0.3, 0.5)
	p.position = Vector3(0, 1.8, 3.0)
	p.direction = Vector3(0, 1, 0.4)
	p.spread = 35.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.0
	var sm := SphereMesh.new()
	sm.radius = 0.08
	sm.height = 0.16
	p.mesh = sm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1, 1, 1, 0.7)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p.material_override = fm
	add_child(p)
