extends Node3D
## Gameshow-Bühne für die Siegerehrung (wird von ceremony.gd als res://scenes/podium.tscn geladen).
## Bühne schaut nach +Z (dort steht die Kamera). Marker P1/P2/P3 = Fahrzeugplätze, CamWide/CamWin = Kamerapunkte.
## Alles wird im Code gebaut: spiegelnder Boden mit LED-Kanten, Podest 1-2-3, LED-Wand mit Laufschrift,
## Traversen mit Scheinwerfern und Lichtkegeln, Tribünen mit Publikum (Handylichter), Funkenfontänen.

const GOLD := Color("e8b923")
const SILVER := Color("c9d3dc")
const BRONZE := Color("c27a3e")
const ACCENT := Color("19c3c9")

var _t := 0.0
var _beams: Array[Node3D] = []
var _screen_mat: ShaderMaterial
var _sparks: Array[GPUParticles3D] = []
var _crowd: MultiMeshInstance3D


func _ready() -> void:
	_floor()
	_podest()
	_screen()
	_truss()
	_stands()
	_fx()
	_markers()


func _mat(c: Color, rough := 0.4, metal := 0.0, emis := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emis
	return m


func _box(sz: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	add_child(mi)
	return mi


# ---------- Boden ----------
func _floor() -> void:
	# schwarzer Hochglanzboden (Spiegelungen über SSR)
	var fm := _mat(Color(0.03, 0.035, 0.05), 0.08, 0.3)
	_box(Vector3(60, 0.6, 40), Vector3(0, -0.3, -2), fm)
	# LED-Ringe im Boden
	for r in 3:
		var w := 20.0 + r * 9.0
		var d := 14.0 + r * 6.0
		var lm := _mat(ACCENT if r != 1 else GOLD, 0.3, 0.0, 3.0 - r * 0.7)
		_box(Vector3(w, 0.04, 0.18), Vector3(0, 0.02, d * 0.5 - 2), lm)
		_box(Vector3(w, 0.04, 0.18), Vector3(0, 0.02, -d * 0.5 - 2), lm)
		_box(Vector3(0.18, 0.04, d), Vector3(w * 0.5, 0.02, -2), lm)
		_box(Vector3(0.18, 0.04, d), Vector3(-w * 0.5, 0.02, -2), lm)
	# Laufsteg zur Kamera
	_box(Vector3(6, 0.08, 14), Vector3(0, 0.04, 9), _mat(Color(0.06, 0.07, 0.09), 0.1, 0.4))
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0.12, 0.06, 14), Vector3(s * 3.0, 0.07, 9), _mat(GOLD, 0.3, 0.0, 2.5))


# ---------- Podest ----------
func _podest() -> void:
	var hs := [2.4, 1.6, 1.0]
	var xs := [0.0, -6.2, 6.2]
	var cols := [GOLD, SILVER, BRONZE]
	for i in 3:
		var h: float = hs[i]
		# Sockel: dunkler Körper mit leuchtender Front in Platzfarbe
		_box(Vector3(5.6, h, 5.0), Vector3(xs[i], h * 0.5, 0), _mat(Color(0.08, 0.09, 0.11), 0.25, 0.6))
		_box(Vector3(5.62, 0.14, 5.02), Vector3(xs[i], h - 0.07, 0), _mat(cols[i], 0.2, 0.9, 0.6))
		_box(Vector3(5.4, h - 0.3, 0.06), Vector3(xs[i], (h - 0.3) * 0.5 + 0.05, 2.52), _mat(cols[i], 0.3, 0.2, 1.4))
		var num := Label3D.new()
		num.text = str(i + 1)
		num.font_size = 300
		num.outline_size = 0
		num.modulate = Color(0.05, 0.05, 0.07)
		num.position = Vector3(xs[i], (h - 0.3) * 0.5 + 0.05, 2.57)
		num.pixel_size = 0.004 * maxf(1.0, h)
		add_child(num)
		# Drehteller-Ring oben
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 2.0
		tm.outer_radius = 2.12
		ring.mesh = tm
		ring.material_override = _mat(cols[i], 0.3, 0.0, 2.0)
		ring.position = Vector3(xs[i], h + 0.02, 0)
		add_child(ring)


# ---------- LED-Wand ----------
func _screen() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
uniform vec3 a : source_color = vec3(0.1, 0.76, 0.79);
uniform vec3 b : source_color = vec3(0.91, 0.73, 0.14);
uniform sampler2D img : source_color, filter_linear_mipmap;
uniform float has_img = 0.0;
void fragment() {
	vec2 uv = UV;
	// LED-Raster
	vec2 g = fract(uv * vec2(220.0, 70.0));
	float dot_m = smoothstep(0.5, 0.2, length(g - 0.5));
	float wave = sin(uv.x * 9.0 - TIME * 2.0) * 0.5 + 0.5;
	float stripe = smoothstep(0.45, 0.55, fract(uv.x * 4.0 + uv.y * 1.5 - TIME * 0.35));
	vec3 col = mix(a, b, wave) * (0.35 + 0.65 * stripe);
	if (has_img > 0.5) {
		// Streckenbild (16:9) auf die breite Wand: volle Breite, oben/unten beschnitten
		vec2 iv = vec2(uv.x, 0.5 + (uv.y - 0.5) * (1.7778 / 3.2727));
		vec3 pic = texture(img, iv).rgb * 0.8;
		col = mix(col, pic, 0.92);
	}
	col *= 0.25 + 0.75 * dot_m;
	ALBEDO = col * 1.4;
}
"""
	_screen_mat = ShaderMaterial.new()
	_screen_mat.shader = sh
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(36, 11)
	q.mesh = qm
	q.material_override = _screen_mat
	q.position = Vector3(0, 9.5, -14.8)
	add_child(q)
	_box(Vector3(37, 12, 0.4), Vector3(0, 9.5, -15.1), _mat(Color(0.02, 0.02, 0.03), 0.6, 0.3))
	var tl := Label3D.new()
	tl.text = "KURVENFIEBER"
	tl.font_size = 220
	tl.outline_size = 30
	tl.outline_modulate = Color(0, 0, 0, 0.8)
	tl.modulate = Color(1, 1, 1)
	tl.position = Vector3(0, 11.2, -14.6)
	tl.pixel_size = 0.012
	add_child(tl)
	var sub := Label3D.new()
	sub.text = "SIEGEREHRUNG"
	sub.font_size = 120
	sub.outline_size = 16
	sub.modulate = GOLD
	sub.position = Vector3(0, 8.0, -14.6)
	sub.pixel_size = 0.012
	add_child(sub)


## Bild der Strecke bzw. des Cups auf der LED-Wand zeigen
func set_screen_image(tex: Texture2D) -> void:
	if _screen_mat == null or tex == null:
		return
	_screen_mat.set_shader_parameter("img", tex)
	_screen_mat.set_shader_parameter("has_img", 1.0)


# ---------- Traversen, Scheinwerfer, Lichtkegel ----------
func _truss() -> void:
	var tm := _mat(Color(0.55, 0.57, 0.6), 0.35, 0.9)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0.6, 16, 0.6), Vector3(s * 19.0, 8, -10), tm)
		_box(Vector3(0.6, 16, 0.6), Vector3(s * 19.0, 8, 6), tm)
		_box(Vector3(0.6, 0.6, 16.6), Vector3(s * 19.0, 16, -2), tm)
	_box(Vector3(38.6, 0.6, 0.6), Vector3(0, 16, -10), tm)
	_box(Vector3(38.6, 0.6, 0.6), Vector3(0, 16, 6), tm)
	# Lichtkegel (sichtbar durch additive Kegel), schwenken in _process
	var cone := CylinderMesh.new()
	cone.top_radius = 0.25
	cone.bottom_radius = 3.2
	cone.height = 18.0
	cone.radial_segments = 20
	cone.cap_top = false
	cone.cap_bottom = false
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(0.5, 0.8, 1.0, 0.07)
	for i in 8:
		var piv := Node3D.new()
		var x := -16.0 + i * (32.0 / 7.0)
		piv.position = Vector3(x, 15.6, -10 if i % 2 == 0 else 6)
		add_child(piv)
		var c := MeshInstance3D.new()
		c.mesh = cone
		var m2: StandardMaterial3D = bm.duplicate()
		m2.albedo_color = [Color(0.4, 0.8, 1.0, 0.06), Color(1.0, 0.8, 0.3, 0.06)][i % 2]
		c.material_override = m2
		c.position = Vector3(0, -9.0, 0)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(c)
		var head := _box(Vector3(0.7, 0.7, 0.9), piv.position, _mat(Color(0.1, 0.1, 0.12), 0.5, 0.5))
		head.position.y += 0.2
		_beams.append(piv)
	# Grundlicht der Bühne
	var key := SpotLight3D.new()
	key.position = Vector3(0, 15, 14)
	key.spot_range = 40
	key.spot_angle = 35
	key.light_energy = 3.0
	key.light_color = Color(1.0, 0.95, 0.88)
	add_child(key)
	key.look_at_from_position(key.position, Vector3(0, 1, 0))
	for s: float in [-1.0, 1.0]:
		var rim := OmniLight3D.new()
		rim.position = Vector3(s * 12.0, 6.0, -8.0)
		rim.light_color = ACCENT if s < 0.0 else Color(0.9, 0.3, 0.8)
		rim.light_energy = 3.0
		rim.omni_range = 22.0
		add_child(rim)


# ---------- Publikum ----------
func _stands() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var sm := _mat(Color(0.07, 0.08, 0.1), 0.7, 0.2)
	for s: float in [-1.0, 1.0]:
		for row in 8:
			_box(Vector3(2.0, 0.5, 34), Vector3(s * (24.0 + row * 1.6), 0.6 + row * 1.0, -1), sm)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var cap := CapsuleMesh.new()
	cap.radius = 0.25
	cap.height = 1.1
	mm.mesh = cap
	var n := 0
	var xfs: Array = []
	var cols: Array = []
	for s: float in [-1.0, 1.0]:
		for row in 8:
			for k in 40:
				if rng.randf() < 0.12:
					continue
				var p := Vector3(s * (24.0 + row * 1.6) + rng.randf_range(-0.3, 0.3), 1.4 + row * 1.0, -17.0 + k * 0.82 + rng.randf_range(-0.15, 0.15))
				xfs.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.9, 1.1)), p))
				cols.append(Color.from_hsv(rng.randf(), rng.randf_range(0.3, 0.7), rng.randf_range(0.3, 0.7)))
				n += 1
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, cols[i])
	_crowd = MultiMeshInstance3D.new()
	_crowd.multimesh = mm
	var cm := StandardMaterial3D.new()
	cm.vertex_color_use_as_albedo = true
	cm.roughness = 0.9
	_crowd.material_override = cm
	add_child(_crowd)
	# Handylichter
	var lm := MultiMesh.new()
	lm.transform_format = MultiMesh.TRANSFORM_3D
	var sp := SphereMesh.new()
	sp.radius = 0.07
	sp.height = 0.14
	lm.mesh = sp
	var cnt := n / 3
	lm.instance_count = cnt
	for i in cnt:
		var xf: Transform3D = xfs[i * 3]
		lm.set_instance_transform(i, Transform3D(Basis(), xf.origin + Vector3(0, 0.9, 0)))
	var lmi := MultiMeshInstance3D.new()
	lmi.multimesh = lm
	lmi.material_override = _mat(Color(0.95, 0.97, 1.0), 0.5, 0.0, 4.0)
	add_child(lmi)


# ---------- Funkenfontänen ----------
func _fx() -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-4.0, 4.0]:
			var p := GPUParticles3D.new()
			p.amount = 160
			p.lifetime = 1.2
			p.position = Vector3(s * 10.0, 0.2, z)
			var pm := ParticleProcessMaterial.new()
			pm.direction = Vector3(0, 1, 0)
			pm.spread = 8.0
			pm.initial_velocity_min = 9.0
			pm.initial_velocity_max = 13.0
			pm.gravity = Vector3(0, -9.8, 0)
			pm.scale_min = 0.6
			pm.scale_max = 1.0
			p.process_material = pm
			var q := QuadMesh.new()
			q.size = Vector2(0.06, 0.06)
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(1.0, 0.75, 0.3)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.7, 0.25)
			m.emission_energy_multiplier = 6.0
			m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			q.material = m
			p.draw_pass_1 = q
			p.emitting = false
			add_child(p)
			_sparks.append(p)
			# Sockel der Fontäne
			_box(Vector3(0.8, 0.3, 0.8), Vector3(s * 10.0, 0.15, z), _mat(Color(0.1, 0.1, 0.12), 0.4, 0.6))


func _markers() -> void:
	var hs := [2.4, 1.6, 1.0]
	var xs := [0.0, -6.2, 6.2]
	for i in 3:
		var m := Marker3D.new()
		m.name = "P%d" % (i + 1)
		m.position = Vector3(xs[i], hs[i] + 0.06, 0)
		add_child(m)
	var cw := Marker3D.new()
	cw.name = "CamWide"
	cw.position = Vector3(0, 7.0, 25)
	add_child(cw)
	var cwin := Marker3D.new()
	cwin.name = "CamWin"
	cwin.position = Vector3(0, 4.6, 9.0)
	add_child(cwin)


func _process(delta: float) -> void:
	_t += delta
	for i in _beams.size():
		var b := _beams[i]
		b.rotation = Vector3(sin(_t * 0.7 + i) * 0.45, 0, cos(_t * 0.5 + i * 1.3) * 0.5)
	# Funken beim Sieger (ab ca. 8,4 s der Show) und kurz zu Beginn
	var on := (_t > 0.3 and _t < 1.6) or (_t > 8.4 and _t < 12.0)
	for p in _sparks:
		p.emitting = on
	# Publikum wippt
	if _crowd != null:
		_crowd.position.y = absf(sin(_t * 4.0)) * 0.08
