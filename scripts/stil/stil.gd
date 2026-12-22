class_name Stil
extends RefCounted
## Stilisierter Look "Velaria" (ab 22.12.): Strecken aus STRECKEN bekommen eigene, prozedural gebaute Häuser,
## Pflanzen, Felsen, Tiere, Himmel, Wasser und Straßen statt der gekauften Bausätze.
## Alles nutzt ein gemeinsames Material (shaders/stil/stil.gdshader), darum passt es zusammen.
## Vergleich mit dem alten Look: Umgebungsvariable KF_STIL=0.

const STRECKEN := {"kueste": "kueste", "innenstadt": "stadt", "waldpass": "wald"}

## Erfundene Marken aus Velaria (nichts Echtes)
const MARKEN := ["VELA COLA", "NOVA", "FIEBER FM", "TURBOTTO", "LUNA BAR", "KAI & CO", "ORBIT", "ZITRO", "PIXELHAUS", "MOTORINO", "SOLÉA", "BOXENSTOPP"]

const PAL := {
	"kueste": {
		"wand": ["ffd9a8", "ffb38a", "fff1da", "ff9c8a", "ffe08f", "f6c6b4", "bfe6df", "ffffff", "f7b267"],
		"akzent": ["1fa6b8", "f25f4c", "ffb627", "2f7dd1", "3aa76d", "e8567c", "ff8a3d", "f7f3e8"],
		"holz": "b9794c", "stein": "f0dcc0",
	},
	"stadt": {
		"wand": ["5a4f8c", "3f5a94", "7a4a86", "2f6f8f", "8a4f6e", "4a4680", "35507a", "6a5aa8", "a35a78"],
		"akzent": ["ff3f8e", "21d4fd", "ffb52e", "9b5cff", "2dffb3", "ff6a3d", "4f8dff", "fff2d8"],
		"holz": "6a4a5a", "stein": "7d7aa6",
	},
	"wald": {
		"wand": ["c98a52", "b5713f", "d9a066", "a8623a", "e0b27a", "8f5a3c", "c27a4a", "d18f5a"],
		"akzent": ["e8743b", "f2b53a", "d9483b", "2f9a8a", "4f9f45", "3f7fc0", "f0923a", "fff0d6"],
		"holz": "9a6a42", "stein": "a8a4ac",
	},
}

const NAH := 110.0         # bis hierhin (Mitte der Kachel) die volle Form, danach die Fernfassung

static var art := ""        # "kueste" / "stadt" der laufenden Strecke, "" = alter Look
static var nacht := false
static var _mats := {}


static func setup(layout: Dictionary, env: Dictionary) -> void:
	art = STRECKEN.get(str(layout.get("id", "")), "") if OS.get_environment("KF_STIL") != "0" else ""
	nacht = env.get("night", false) or layout.get("night", false)
	_mats.clear()
	# Formen merken sich ihr Material (Tag/Nacht, Palette): beim Streckenwechsel neu bauen
	StilHaus._cache.clear()
	StilNatur._cache.clear()


static func on() -> bool:
	return art != ""


static func farbe(k: String) -> Color:
	return Color(PAL[art if art != "" else "kueste"][k])


static func palette(k: String) -> Array[Color]:
	var o: Array[Color] = []
	for h in PAL[art if art != "" else "kueste"][k]:
		o.append(Color(h))
	return o


static func mat(unterwasser: bool = false) -> ShaderMaterial:
	var key := "u" if unterwasser else "n"
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/stil/stil.gdshader")
		m.set_shader_parameter("nacht", 1.0 if nacht else 0.0)
		m.set_shader_parameter("akzent", _lin(palette("akzent")))
		m.set_shader_parameter("himmel", Color("8fd4ff") if not nacht else Color("6a5ac0"))
		m.set_shader_parameter("unterwasser", 1.0 if unterwasser else 0.0)
		_mats[key] = m
	return _mats[key]


static func leben_mat(a: int, unterwasser: bool = false) -> ShaderMaterial:
	var key := "l%d%s" % [a, unterwasser]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/stil/leben.gdshader")
		m.set_shader_parameter("art", a)
		m.set_shader_parameter("nacht", 1.0 if nacht else 0.0)
		m.set_shader_parameter("unterwasser", 1.0 if unterwasser else 0.0)
		m.set_shader_parameter("akzent", _lin(palette("akzent")))
		_mats[key] = m
	return _mats[key]


## Wasserstand an Fische und Quallen melden (Gezeiten)
static func pegel(n: Node, y: float, dauer: float) -> void:
	for a: int in [2, 8]:
		var m := leben_mat(a, true)
		var alt = m.get_shader_parameter("pegel")
		if dauer <= 0.0 or alt == null:
			m.set_shader_parameter("pegel", y)
		else:
			n.create_tween().tween_property(m, "shader_parameter/pegel", y, dauer).set_trans(Tween.TRANS_SINE)


static func _lin(a: Array[Color]) -> PackedColorArray:
	return PackedColorArray(a)


static func rausch() -> Texture2D:
	return Visuals._noise_tex("stil_n", 0.012, 4, false)


## Viele Kopien mit eigener Farbe: [Transform3D, Color(Hausfarbe rgb, Akzent 0..1)]
static func viele(parent: Node, mesh: Mesh, items: Array, mat_o: Material = null, schatten: bool = true, weit: float = 0.0) -> void:
	if items.is_empty() or mesh == null or mesh.get_surface_count() == 0:
		return
	var fern: Mesh = mesh.get_meta("fern") if mesh.has_meta("fern") else null
	var mi := _multi(parent, mesh, items, mat_o)
	if fern == null:
		mi.visibility_range_end = weit
		if not schatten:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	# Nah: volle Form. Fern: vereinfacht. Schatten kommen immer von der vereinfachten Form.
	mi.visibility_range_end = NAH
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mf := _multi(parent, fern, items, mat_o)
	mf.visibility_range_begin = NAH
	mf.visibility_range_end = weit
	mf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if schatten:
		var ms := _multi(parent, fern, items, mat_o)
		ms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	# gleiche Mitte, sonst gäbe es beim Wechsel eine Lücke
	mf.custom_aabb = mi.multimesh.get_aabb()


static func _multi(parent: Node, mesh: Mesh, items: Array, mat_o: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		mm.set_instance_transform(i, items[i][0])
		mm.set_instance_custom_data(i, items[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if mat_o != null:
		mi.material_override = mat_o
	mi.add_to_group("dressing")
	mi.add_to_group("stil")
	parent.add_child(mi)
	return mi



# ---------- Himmel, Licht, Farbstimmung ----------
static func umgebung(env: Environment, sky: Sky, layout: Dictionary) -> void:
	var regen: bool = layout.get("weather", "klar") == "regen"
	var abend: bool = layout.get("time_of_day", "tag") == "abend"
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/stil/himmel.gdshader")
	var dunst := Color("cfeeff")
	if nacht:
		for kv in [["oben", "0d0a35"], ["mitte", "3a1f73"], ["rand", "c2457f"], ["wolke", "8a4aa0"], ["wolke_s", "33225f"]]:
			sm.set_shader_parameter(kv[0], Color(kv[1]))
		sm.set_shader_parameter("nacht", 1.0)
		sm.set_shader_parameter("menge", 0.35)
		dunst = Color("6a3a86")
	elif regen:
		for kv in [["oben", "5f7fa6"], ["mitte", "8fa9c4"], ["rand", "c9d8e4"], ["wolke", "dfe7f0"], ["wolke_s", "7d90ab"]]:
			sm.set_shader_parameter(kv[0], Color(kv[1]))
		sm.set_shader_parameter("menge", 0.95)
		dunst = Color("b3c5d6")
	elif abend:
		for kv in [["oben", "3f58b8"], ["mitte", "f08a8a"], ["rand", "ffd08a"], ["wolke", "ffd9b0"], ["wolke_s", "c06a92"]]:
			sm.set_shader_parameter(kv[0], Color(kv[1]))
		dunst = Color("ffc29a")
	else:
		for kv in [["oben", "1766c9"], ["mitte", "4fb2f0"], ["rand", "d3f1ff"], ["wolke", "ffffff"], ["wolke_s", "a5c8ee"]]:
			sm.set_shader_parameter(kv[0], Color(kv[1]))
	sky.sky_material = sm
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.92 if not nacht else 1.05
	env.tonemap_white = 6.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9cdf5") if not (nacht or abend) else (Color("8a86d6") if nacht else Color("b79ad6"))
	env.ambient_light_energy = 0.75 if not nacht else 0.95
	env.adjustment_saturation = 1.12 if not nacht else 1.0
	env.adjustment_contrast = 1.03
	env.ssao_intensity = 1.6
	env.ssao_radius = 1.2
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = dunst
	env.fog_aerial_perspective = 0.35 if not nacht else 0.0
	env.fog_sky_affect = 0.0
	env.fog_density = 0.75 if not nacht else 0.8
	env.fog_depth_begin = 90.0 if not nacht else 60.0
	env.fog_depth_end = 900.0 if not nacht else 520.0
	env.volumetric_fog_enabled = false     # klares, sauberes Bild (und spart Leistung)
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_intensity = 0.35 if not nacht else 0.75
	env.glow_hdr_threshold = 1.3 if not nacht else 0.95
	env.glow_bloom = 0.0 if not nacht else 0.04


static func sonne(sun: DirectionalLight3D, layout: Dictionary) -> void:
	var regen: bool = layout.get("weather", "klar") == "regen"
	var abend: bool = layout.get("time_of_day", "tag") == "abend"
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 2.5
	if nacht:
		sun.rotation_degrees = Vector3(-38, 143, 0)     # Mondlicht
		sun.light_color = Color("a98cff")
		sun.light_energy = 0.55
	elif abend:
		sun.rotation_degrees = Vector3(-14, float(layout.get("sun_yaw", 75.0)), 0)
		sun.light_color = Color("ffb27a")
		sun.light_energy = 2.0
	else:
		sun.rotation_degrees = Vector3(-46, -42, 0)
		sun.light_color = Color("fff0d2") if not regen else Color("dfe8f2")
		sun.light_energy = 1.75 if not regen else 0.6


# ---------- Materialien für Straße, Gelände, Wasser ----------
static func strasse(hw: float, pit: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stil/strasse.gdshader")
	m.set_shader_parameter("noise_a", rausch())
	m.set_shader_parameter("hw", hw)
	m.set_shader_parameter("lanes", maxf(1.0, roundf(hw * 2.0 / 3.5)))
	m.set_shader_parameter("markings", 0.0 if pit else 1.0)
	if art == "stadt":
		m.set_shader_parameter("belag", Color("403f50"))
		m.set_shader_parameter("belag2", Color("504e64"))
		m.set_shader_parameter("linie", Color("dff6ff"))
		m.set_shader_parameter("linie_mitte", Color("ffb52e"))
		m.set_shader_parameter("leucht", 0.5 if nacht else 0.0)
		m.set_shader_parameter("wet", 0.55 if nacht else 0.0)   # spiegelt die Leuchtreklamen
	elif art == "wald":
		m.set_shader_parameter("belag", Color("77767f"))
		m.set_shader_parameter("belag2", Color("86858c"))
	else:
		m.set_shader_parameter("belag", Color("85827f"))
		m.set_shader_parameter("belag2", Color("94908b"))
	return m


static func boden() -> ShaderMaterial:
	if not _mats.has("boden"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/stil/boden.gdshader")
		m.set_shader_parameter("noise_a", rausch())
		if art == "stadt":
			m.set_shader_parameter("pflaster_a", Color("7a74a8"))
			m.set_shader_parameter("pflaster_b", Color("5d5790"))
			m.set_shader_parameter("beton", Color("6c688f"))
		elif art == "wald":
			# Waldwege: warme Erde statt Holzbohlen, Moosränder
			m.set_shader_parameter("weg", 1.0)
			m.set_shader_parameter("sand_a", Color("c99a66"))
			m.set_shader_parameter("sand_b", Color("a87448"))
			m.set_shader_parameter("gras", Color("7fb03e"))
			m.set_shader_parameter("fels", Color("a5a2aa"))
		_mats["boden"] = m
	return _mats["boden"]


static func gelaende(meer: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stil/gelaende.gdshader")
	m.set_shader_parameter("noise_a", rausch())
	m.set_shader_parameter("meer", meer)
	m.set_shader_parameter("nacht", 1.0 if nacht else 0.0)
	if art == "stadt":
		m.set_shader_parameter("gras_a", Color("2f6b5a"))
		m.set_shader_parameter("gras_b", Color("3f8a66"))
		m.set_shader_parameter("platz_a", Color("6a6598"))
		m.set_shader_parameter("platz_b", Color("57527f"))
		m.set_shader_parameter("fels_a", Color("7a6f9c"))
		m.set_shader_parameter("fels_b", Color("5a4f80"))
	elif art == "wald":
		m.set_shader_parameter("meer", KulisseWaldpass.SEE_U)
		m.set_shader_parameter("gras_a", Color("4f9a3a"))
		m.set_shader_parameter("gras_b", Color("93c648"))
		m.set_shader_parameter("sand_a", Color("e8d2a4"))
		m.set_shader_parameter("sand_b", Color("c4a47a"))
		m.set_shader_parameter("fels_a", Color("bdb8ba"))
		m.set_shader_parameter("fels_b", Color("8f8d9e"))
		m.set_shader_parameter("fels_c", Color("6a6c88"))
		m.set_shader_parameter("waldboden", 0.75)
	return m


static func wasser() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stil/wasser.gdshader")
	m.set_shader_parameter("noise_a", rausch())
	m.set_shader_parameter("normal_a", Visuals._noise_tex("water_n", 0.05, 3, true, 3.0))
	m.set_shader_parameter("nacht", 1.0 if nacht else 0.0)
	return m


## Dämme, Brückenseiten: glatte Farbe
static func sockel() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("e3b791") if art == "kueste" else (Color("9a8f8a") if art == "wald" else Color("4f4a80"))
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func kerb() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Farbe eines Wandprofil-Abschnitts (edges.gd): [Farbe, Oberflächenart, Zusatz]
static func kante(bt: String, k: int, n: int, u: float) -> Array:
	var oben := k > 1 and k < n - 1
	if art == "stadt":
		match bt:
			"hecke":
				return [Color("3f9a6a"), StilMesh.LAUB, 0.0]
			_:
				if bt != "boxenmauer" and bt != "bande" and k == 3 or bt == "bande" and k == 5:
					return [Color("21d4fd") if int(u / 24.0) % 2 == 0 else Color("ff3f8e"), StilMesh.NEON, 2.2]
				return [Color("5a5590") if oben else Color("454078"), StilMesh.MATT, 0.0]
	if art == "wald":
		match bt:
			"hecke":
				return [Color("4f9a3c").lerp(Color("86b83e"), 0.5 + 0.5 * sin(u * 0.31)), StilMesh.LAUB, 0.0]
			"bande", "leitplanke":
				if k >= 3 and k <= 5:
					return [Color("e8743b") if int(u / 2.2) % 2 == 0 else Color("fff6e2"), StilMesh.LACK, 0.0]
				return [Color("a8744a"), StilMesh.MATT, 0.0]
			"boxenmauer":
				return [Color("2f8a7a") if int(u / 3.0) % 2 == 0 else Color("fff6e2"), StilMesh.MATT, 0.0]
	match bt:
		"hecke":
			return [Color("5cab42"), StilMesh.LAUB, 0.0]
		"bande", "leitplanke":
			if k >= 3 and k <= 5:
				return [Color("f25f4c") if int(u / 2.2) % 2 == 0 else Color("fffaf0"), StilMesh.LACK, 0.0]
			return [Color("fffaf0"), StilMesh.MATT, 0.0]
		"boxenmauer":
			return [Color("1fa6b8") if int(u / 3.0) % 2 == 0 else Color("fffaf0"), StilMesh.MATT, 0.0]
		"gebaeude":
			return [Color("fff6e6") if oben else Color("f0b48c"), StilMesh.MATT, 0.0]
	return [Color("fff6e6") if oben else Color("f3d6b0"), StilMesh.MATT, 0.0]
