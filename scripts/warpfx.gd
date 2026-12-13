class_name WarpFx
extends RefCounted
## Effekte an Looping und Röhre: Flammenwerfer an Ein- und Ausfahrt, Funkenregen vom Scheitel,
## Feuerwerk über dem Looping. Alles CPUParticles (läuft auch mit Kompatibilitäts-Renderer).

static var _glow: Texture2D


static func build(race: Node3D, T: Track, night: bool) -> void:
	for w: Dictionary in T.warps:
		var root := Node3D.new()
		root.name = "WarpFx"
		root.add_to_group("warp_fx")
		race.add_child(root)
		var ln: float = w["len"]
		if str(w["kind"]) == "loop":
			var hw := float(w.get("w", 7.5)) * 0.5
			for u: float in [0.0, ln]:
				for sd: float in [-1.0, 1.0]:
					var lat := sd * (Track.HW + 1.8)
					var xf := Track.warp_xf(w, u + (-6.0 if u == 0.0 else 6.0), lat, 0.0)
					_flame_post(root, xf.origin, night, u == 0.0)
			# Funkenregen vom Scheitel (beidseitig an den Leitwänden)
			for sd: float in [-1.0, 1.0]:
				var top := Track.warp_xf(w, ln * 0.5, sd * (Track.LOOP_HW + 0.2), 1.0)
				_sparks(root, top.origin)
			# Feuerwerk über und neben dem Looping
			var apex := Track.warp_xf(w, ln * 0.5, 0.0, 0.0).origin
			var n2: Vector2 = w["n"]
			var n := Vector3(n2.x, 0, n2.y)
			_fireworks(root, apex, n, hw)
		else:
			# Röhre: Flammen an beiden Mündungen
			var rt: float = w["rt"]
			for u: float in [-4.0, ln + 4.0]:
				var b := Track.warp_xf(w, clampf(u, 0.0, ln), 0.0, 0.0)
				var f2: Vector2 = w["f"]
				var f := Vector3(f2.x, 0, f2.y) * (u - clampf(u, 0.0, ln))
				var n2: Vector2 = w["n"]
				var n := Vector3(n2.x, 0, n2.y)
				for sd: float in [-1.0, 1.0]:
					_flame_post(root, b.origin + f + n * sd * (rt + 1.5), night, u < 0.0)


static func _glow_tex() -> Texture2D:
	if _glow == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.55))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_glow = t
	return _glow


static func _pmat(add: bool = true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _glow_tex()
	m.no_depth_test = false
	return m


static func _quad(size: float, add: bool = true) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _pmat(add)
	return q


static func _ramp(cols: Array) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, cols[0])
	g.set_color(1, cols[cols.size() - 1])
	for i in range(1, cols.size() - 1):
		g.add_point(float(i) / (cols.size() - 1), cols[i])
	return g


## Sockel mit Düse, schießt im Takt eine Flammensäule nach oben
static func _flame_post(root: Node3D, p: Vector3, night: bool, early: bool) -> void:
	var post := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.35
	cy.bottom_radius = 0.5
	cy.height = 1.2
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("2b2e33")
	pm.metallic = 0.7
	pm.roughness = 0.4
	cy.material = pm
	post.mesh = cy
	post.position = p + Vector3(0, 0.6, 0)
	root.add_child(post)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.28
	tor.outer_radius = 0.4
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color("ffb347")
	rm.emission_enabled = true
	rm.emission = Color("ff7a1a")
	rm.emission_energy_multiplier = 2.0
	tor.material = rm
	ring.mesh = tor
	ring.position = p + Vector3(0, 1.2, 0)
	root.add_child(ring)
	var fl := CPUParticles3D.new()
	fl.mesh = _quad(1.5, false)
	fl.amount = 70
	fl.lifetime = 0.7
	fl.emitting = false
	fl.direction = Vector3.UP
	fl.spread = 7.0
	fl.initial_velocity_min = 9.0
	fl.initial_velocity_max = 13.0
	fl.gravity = Vector3(0, 2.0, 0)
	fl.damping_min = 3.0
	fl.damping_max = 5.0
	fl.scale_amount_min = 0.8
	fl.scale_amount_max = 1.6
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.5))
	sc.add_point(Vector2(0.3, 1.2))
	sc.add_point(Vector2(1, 0.3))
	fl.scale_amount_curve = sc
	fl.color_ramp = _ramp([Color(1, 0.95, 0.7, 1), Color(1, 0.6, 0.15, 0.9), Color(0.9, 0.2, 0.05, 0.5), Color(0.2, 0.05, 0.02, 0)])
	fl.position = p + Vector3(0, 1.25, 0)
	root.add_child(fl)
	var li: OmniLight3D = null
	if night:
		li = OmniLight3D.new()
		li.light_color = Color("ff8a2a")
		li.omni_range = 14.0
		li.light_energy = 0.0
		li.position = p + Vector3(0, 3.0, 0)
		root.add_child(li)
	var t := Timer.new()
	t.wait_time = 2.4
	t.autostart = true
	root.add_child(t)
	t.timeout.connect(func():
		fl.emitting = true
		if li != null:
			li.light_energy = 3.0
		var off := root.get_tree().create_timer(1.3)
		off.timeout.connect(func():
			# Szene kann inzwischen gewechselt sein (Rennende): dann ist fl schon freigegeben
			if is_instance_valid(fl):
				fl.emitting = false
			if li != null and is_instance_valid(li):
				li.light_energy = 0.0))
	if not early:
		t.start(1.2)


## Dauernder Funkenregen, der vom Scheitel nach unten fällt
static func _sparks(root: Node3D, p: Vector3) -> void:
	var sp := CPUParticles3D.new()
	sp.mesh = _quad(0.22, false)
	sp.amount = 90
	sp.lifetime = 1.6
	sp.direction = Vector3.DOWN
	sp.spread = 35.0
	sp.initial_velocity_min = 1.0
	sp.initial_velocity_max = 4.0
	sp.gravity = Vector3(0, -12.0, 0)
	sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sp.emission_sphere_radius = 0.4
	sp.color_ramp = _ramp([Color(1, 1, 0.85, 1), Color(1, 0.8, 0.3, 1), Color(1, 0.45, 0.1, 0)])
	sp.position = p
	root.add_child(sp)


## Feuerwerk: Pool von Explosionen, die im Wechsel neben und über dem Looping aufgehen
static func _fireworks(root: Node3D, apex: Vector3, n: Vector3, hw: float) -> void:
	var cols: Array = [Color("ff3b3b"), Color("ffd23b"), Color("3bd1ff"), Color("b05bff"), Color("4dff7a"), Color("ffffff")]
	var pool: Array = []
	for q in 4:
		var b := CPUParticles3D.new()
		b.mesh = _quad(0.6, false)
		b.amount = 120
		b.lifetime = 1.8
		b.one_shot = true
		b.explosiveness = 0.95
		b.emitting = false
		b.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		b.emission_sphere_radius = 0.3
		b.direction = Vector3.UP
		b.spread = 180.0
		b.initial_velocity_min = 9.0
		b.initial_velocity_max = 12.0
		b.gravity = Vector3(0, -3.5, 0)
		b.damping_min = 2.0
		b.damping_max = 3.0
		root.add_child(b)
		pool.append(b)
	var spots: Array = [apex + Vector3.UP * 16.0, apex + n * (hw + 22.0) + Vector3.UP * 10.0,
		apex - n * (hw + 22.0) + Vector3.UP * 12.0, apex + Vector3.UP * 22.0]
	var t := Timer.new()
	t.wait_time = 1.3
	t.autostart = true
	root.add_child(t)
	var st := [0]
	t.timeout.connect(func():
		var k: int = st[0]
		st[0] = k + 1
		var b: CPUParticles3D = pool[k % pool.size()]
		var c: Color = cols[(k * 7 + 3) % cols.size()]
		b.color_ramp = _ramp([Color(1, 1, 1, 1), c, Color(c.r, c.g, c.b, 0.0)])
		b.position = spots[(k * 3) % spots.size()] + Vector3(sin(k * 1.7), cos(k * 2.3) * 0.5, cos(k * 1.1)) * 4.0
		b.restart()
		t.wait_time = 0.7 + fmod(k * 0.37, 1.1))


## Finale (Hauptstadt): Dauerfeuerwerk über Start/Ziel, Flammensäulen entlang der Zielgeraden,
## Konfetti-Kanonen und Fahnen in Landesfarben, damit die letzte Strecke nach großem Finale aussieht
static func finale(race: Node3D, T: Track, night: bool) -> void:
	var root := Node3D.new()
	root.name = "FinaleFx"
	root.add_to_group("warp_fx")
	race.add_child(root)
	var i0 := 0
	var p0 := T.P[i0]
	var f2 := Vector2(cos(T.TA[i0]), sin(T.TA[i0]))
	var n2 := T.normal_at(i0)
	var apex := Vector3(p0.x, T.H[i0], p0.y)
	var n := Vector3(n2.x, 0, n2.y)
	var f := Vector3(f2.x, 0, f2.y)
	# zwei Feuerwerks-Pools: über der Linie und 60 m davor
	_fireworks(root, apex, n, Track.HW + 6.0)
	_fireworks(root, apex - f * 60.0, n, Track.HW + 10.0)
	_fireworks(root, apex + f * 50.0, n, Track.HW + 8.0)
	# Flammensäulen an beiden Rändern der Zielgeraden
	for k in range(-8, 3):
		var s := fposmod(k * 22.0, T.L)
		var i := T.idx_at(s)
		if T.TUNNEL[i] or T.GAP[i]:
			continue
		for sd: float in [-1.0, 1.0]:
			var w: float = T.WL[i] if sd < 0.0 else T.WR[i]
			if w <= 0.0:
				w = Track.HW + 2.0
			var q: Vector2 = T.P[i] + T.normal_at(i) * sd * (w + 1.2)
			_flame_post(root, Vector3(q.x, T.H[i], q.y), night, k % 2 == 0)
	# Konfetti-Kanonen links und rechts der Linie
	for sd: float in [-1.0, 1.0]:
		for off: float in [-6.0, 6.0]:
			var w2: float = T.WL[i0] if sd < 0.0 else T.WR[i0]
			if w2 <= 0.0:
				w2 = Track.HW + 2.0
			var q2: Vector2 = p0 + f2 * off + n2 * sd * (w2 + 2.5)
			_confetti(root, Vector3(q2.x, T.H[i0] + 0.5, q2.y), -n * sd)
	# Fahnen (Landesfarben Velaria-artig, keine echten Flaggen) entlang der Geraden
	var cols: Array = [Color("c8281e"), Color("f2c200"), Color("1d4e9e"), Color("f2f2f2")]
	var k2 := 0
	for k in range(-12, 5):
		var i := T.idx_at(fposmod(k * 12.0 + 6.0, T.L))
		if T.TUNNEL[i] or T.GAP[i]:
			continue
		for sd: float in [-1.0, 1.0]:
			var w3: float = T.WL[i] if sd < 0.0 else T.WR[i]
			if w3 <= 0.0:
				w3 = Track.HW + 2.0
			var q3: Vector2 = T.P[i] + T.normal_at(i) * sd * (w3 + 0.6)
			_flag(root, Vector3(q3.x, T.H[i], q3.y), cols[k2 % cols.size()], k2)
			k2 += 1


static func _confetti(root: Node3D, p: Vector3, dir: Vector3) -> void:
	var c := CPUParticles3D.new()
	c.mesh = _quad(0.18, false)
	c.amount = 160
	c.lifetime = 4.0
	c.direction = (dir + Vector3.UP * 2.2).normalized()
	c.spread = 22.0
	c.initial_velocity_min = 10.0
	c.initial_velocity_max = 15.0
	c.gravity = Vector3(0, -2.2, 0)
	c.damping_min = 1.5
	c.damping_max = 2.5
	c.angular_velocity_min = -360.0
	c.angular_velocity_max = 360.0
	c.color_ramp = _ramp([Color("ff3b3b"), Color("ffd23b"), Color("3bd1ff"), Color("b05bff"), Color("4dff7a")])
	c.color_initial_ramp = c.color_ramp
	c.color_ramp = null
	c.position = p
	c.emitting = false
	root.add_child(c)
	# Stoßweise: alle paar Sekunden eine Salve
	var t := Timer.new()
	t.wait_time = 3.0 + fmod(p.x * 0.37, 2.0)
	t.autostart = true
	root.add_child(t)
	t.timeout.connect(func():
		c.emitting = true
		var off := root.get_tree().create_timer(0.6)
		off.timeout.connect(func():
			if is_instance_valid(c):
				c.emitting = false))


static func _flag(root: Node3D, p: Vector3, col: Color, k: int) -> void:
	var pole := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.05
	cy.bottom_radius = 0.07
	cy.height = 6.0
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("c9ccd1")
	pm.metallic = 0.8
	pm.roughness = 0.3
	cy.material = pm
	pole.mesh = cy
	pole.position = p + Vector3(0, 3.0, 0)
	root.add_child(pole)
	var fl := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(1.6, 1.0)
	pl.subdivide_width = 8
	pl.orientation = PlaneMesh.FACE_Z
	pl.center_offset = Vector3(0.8, 0, 0)
	var sm := ShaderMaterial.new()
	sm.shader = _flag_shader()
	sm.set_shader_parameter("col", col)
	sm.set_shader_parameter("phase", float(k) * 0.9)
	pl.material = sm
	fl.mesh = pl
	fl.position = p + Vector3(0, 5.4, 0)
	fl.rotation.y = float(k) * 0.4
	root.add_child(fl)


static var _flag_sh: Shader
static func _flag_shader() -> Shader:
	if _flag_sh == null:
		_flag_sh = Shader.new()
		_flag_sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float phase = 0.0;
void vertex() {
	float a = clamp(VERTEX.x / 1.6, 0.0, 1.0);
	VERTEX.z += sin(TIME * 5.0 + VERTEX.x * 3.0 + phase) * 0.18 * a;
	VERTEX.y += sin(TIME * 3.3 + VERTEX.x * 2.0 + phase) * 0.05 * a;
}
void fragment() {
	float stripe = step(0.5, fract(UV.y * 1.5));
	ALBEDO = mix(col.rgb, col.rgb * 0.75, stripe * 0.4);
	ROUGHNESS = 0.8;
}"""
	return _flag_sh


## Zieleinfahrt des Spielers (race.gd ruft das auf jeder Strecke): ca. 7 s Feuerwerk über der Ziellinie,
## Raketen steigen links und rechts auf und platzen in Farben. Räumt sich danach selbst weg.
static func finish_fireworks(race: Node3D, k) -> void:
	if race == null or k == null or k.node == null or not is_instance_valid(k.node):
		return
	var root := Node3D.new()
	root.name = "FinishFx"
	race.add_child(root)
	var base: Vector3 = k.node.global_position
	var f := Vector3(cos(k.a), 0.0, sin(k.a))
	var n := Vector3(-f.z, 0.0, f.x)
	var cols: Array = [Color("ff3b3b"), Color("ffd23b"), Color("3bd1ff"), Color("b05bff"), Color("4dff7a"), Color("ff8a2a"), Color("ffffff")]
	var pool: Array = []
	for q in 8:
		var b := CPUParticles3D.new()
		b.mesh = _quad(0.7, false)
		b.amount = 150
		b.lifetime = 2.0
		b.one_shot = true
		b.explosiveness = 0.95
		b.emitting = false
		b.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		b.emission_sphere_radius = 0.3
		b.spread = 180.0
		b.initial_velocity_min = 10.0
		b.initial_velocity_max = 14.0
		b.gravity = Vector3(0, -4.0, 0)
		b.damping_min = 2.0
		b.damping_max = 3.0
		root.add_child(b)
		pool.append(b)
	var trails: Array = []
	for q in 4:
		var r := CPUParticles3D.new()
		r.mesh = _quad(0.35, false)
		r.amount = 24
		r.lifetime = 0.6
		r.one_shot = true
		r.explosiveness = 0.0
		r.emitting = false
		r.direction = Vector3.UP
		r.spread = 4.0
		r.initial_velocity_min = 26.0
		r.initial_velocity_max = 30.0
		r.gravity = Vector3(0, -6.0, 0)
		r.color_ramp = _ramp([Color(1, 0.95, 0.8, 1), Color(1, 0.6, 0.2, 0.0)])
		root.add_child(r)
		trails.append(r)
	var t := Timer.new()
	t.wait_time = 0.4
	t.autostart = true
	root.add_child(t)
	var st := [0]
	t.timeout.connect(func():
		if not is_instance_valid(root):
			return
		var i: int = st[0]
		st[0] = i + 1
		if i >= 18:
			t.stop()
			root.get_tree().create_timer(2.5).timeout.connect(func():
				if is_instance_valid(root):
					root.queue_free())
			return
		var side := -1.0 if i % 2 == 0 else 1.0
		var ahead := 25.0 + float((i * 7) % 5) * 6.0
		var lat := side * (10.0 + float((i * 3) % 4) * 4.0)
		var ground := base + f * ahead + n * lat
		var tr: CPUParticles3D = trails[i % trails.size()]
		tr.position = ground + Vector3.UP * 1.0
		tr.restart()
		var b: CPUParticles3D = pool[i % pool.size()]
		var c: Color = cols[(i * 5 + 1) % cols.size()]
		b.color_ramp = _ramp([Color(1, 1, 1, 1), c, Color(c.r, c.g, c.b, 0.0)])
		b.position = ground + Vector3.UP * (16.0 + float((i * 11) % 7))
		b.restart())
