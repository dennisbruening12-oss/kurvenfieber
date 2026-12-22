class_name Stil
extends RefCounted
## Stilisierter Look "Velaria" (ab 22.12.): Strecken aus STRECKEN bekommen eigene, prozedural gebaute Häuser,
## Pflanzen, Felsen, Tiere, Himmel, Wasser und Straßen statt der gekauften Bausätze.
## Alles nutzt ein gemeinsames Material (shaders/stil/stil.gdshader), darum passt es zusammen.
## Vergleich mit dem alten Look: Umgebungsvariable KF_STIL=0.
## Weitere Strecken: Datei scripts/stil/kulisse_<strecken-id>.gd (extends StilKulisse) mit
##   static func stil() -> Dictionary   Farben und Einstellungen (siehe info())
##   static func kante(...) -> Array    optional: Farben der Banden und Mauern
##   func _strecke()                    Platzierung

const STRECKEN := {"kueste": "kueste", "innenstadt": "stadt"}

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
}

const NAH := 110.0         # bis hierhin (Mitte der Kachel) die volle Form, danach die Fernfassung

const NAH_KLEIN := 80.0    # dasselbe für Figuren und kleine Tiere

static var art := ""        # "kueste" / "stadt" der laufenden Strecke, "" = alter Look
static var nacht := false
static var daten := {}     # stil() der laufenden Strecke
static var skript: GDScript = null
static var _mats := {}
static var _pegel := 100.0   # aktueller Meeresspiegel, 100 = kein Meer


static func setup(layout: Dictionary, env: Dictionary) -> void:
	var id := str(layout.get("id", ""))
	art = ""
	skript = null
	daten = {}
	if gibt_es(id):
		art = STRECKEN.get(id, id)
		skript = kulisse(id)
		if skript != null:
			daten = skript.call("stil")
	nacht = env.get("night", false) or layout.get("night", false)
	_mats.clear()
	_pegel = 100.0
	# Formen merken sich ihr Material (Tag/Nacht, Palette): beim Streckenwechsel neu bauen
	StilHaus._cache.clear()
	StilNatur._cache.clear()


static func on() -> bool:
	return art != ""


static func kulisse(id: String) -> GDScript:
	var p := "res://scripts/stil/kulisse_%s.gd" % id
	return load(p) if id != "" and ResourceLoader.exists(p) else null


## Hat die Strecke den neuen Look?
static func gibt_es(id: String) -> bool:
	return OS.get_environment("KF_STIL") != "0" and (STRECKEN.has(id) or kulisse(id) != null)


## Einstellung der Strecke, sonst Vorgabe
static func info(k: String, vorgabe: Variant) -> Variant:
	return daten.get(k, vorgabe)


## Neon-Fassung von Tor, Boxengasse, Tribünen und Schildern
static func dunkel() -> bool:
	return art == "stadt" or daten.get("dunkel", false)


static func _pal() -> Dictionary:
	return daten["pal"] if daten.has("pal") else PAL.get(art, PAL["kueste"])


static func _setze(m: ShaderMaterial, k: String) -> void:
	var d: Dictionary = daten.get(k, {})
	for u in d:
		m.set_shader_parameter(u, d[u])


static func farbe(k: String) -> Color:
	return Color(_pal()[k])


static func palette(k: String) -> Array[Color]:
	var o: Array[Color] = []
	for h in _pal()[k]:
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


## Tiere mit eigenen Drehpunkten (leben.gdshader art 9 bis 11). werte: Uniforms wie kopf, huefte, schlag
static func tier_mat(name: String, a: int, werte: Dictionary = {}) -> ShaderMaterial:
	var key := "t_" + name
	if not _mats.has(key):
		var m: ShaderMaterial = leben_mat(a).duplicate()
		for u in werte:
			m.set_shader_parameter(u, werte[u])
		m.set_meta("art", a)
		m.set_shader_parameter("pegel", _pegel)
		_mats[key] = m
	return _mats[key]


## Wasserstand an alles melden, was schwimmt: Fische, Quallen, Boote, Delfine, Wasservögel (Gezeiten)
static func pegel(n: Node, y: float, dauer: float) -> void:
	_pegel = y
	var ms: Array[ShaderMaterial] = [leben_mat(2, true), leben_mat(8, true), leben_mat(4), leben_mat(5)]
	for k in _mats:
		if (_mats[k] as Material).get_meta("art", 0) == 11:
			ms.append(_mats[k])
	for m in ms:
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
	if mat_o is ShaderMaterial and mat_o.shader.resource_path.ends_with("leben.gdshader"):
		mi.extra_cull_margin = 14.0     # bewegt sich in der Grafikkarte aus seinem Rahmen heraus
	if fern == null:
		mi.visibility_range_end = weit
		if not schatten:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	# Nah: volle Form. Fern: vereinfacht. Schatten kommen immer von der vereinfachten Form.
	var nah := NAH if mesh.get_aabb().size.length() > 4.0 else NAH_KLEIN
	mi.visibility_range_end = nah
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mf := _multi(parent, fern, items, mat_o)
	mf.extra_cull_margin = mi.extra_cull_margin
	mf.visibility_range_begin = nah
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
	var tz := "nacht" if nacht else ("regen" if regen else ("abend" if abend else "tag"))
	var hi: Dictionary = (info("himmel", {}) as Dictionary).get(tz, {})
	for u in hi:
		if u == "dunst":
			dunst = hi[u]
		else:
			sm.set_shader_parameter(u, hi[u])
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
	for en: String in ["env", "env_" + tz]:      # env_tag, env_abend, env_regen, env_nacht nur zur jeweiligen Zeit
		var ed: Dictionary = info(en, {})
		for k in ed:
			env.set(k, ed[k])
	if art == "gipfelsturm":
		KulisseGipfelsturm.umgebung(env, sm, layout)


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
		if not regen:
			var sd: Dictionary = info("sonne", {})
			for k in sd:
				sun.set(k, sd[k])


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
	else:
		m.set_shader_parameter("belag", Color("85827f"))
		m.set_shader_parameter("belag2", Color("94908b"))
	_setze(m, "strasse")
	return m


static func boden() -> ShaderMaterial:
	if art == "gipfelsturm":
		return KulisseGipfelsturm.mat("boden")
	if not _mats.has("boden"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/stil/boden.gdshader")
		m.set_shader_parameter("noise_a", rausch())
		if art == "stadt":
			m.set_shader_parameter("pflaster_a", Color("7a74a8"))
			m.set_shader_parameter("pflaster_b", Color("5d5790"))
			m.set_shader_parameter("beton", Color("6c688f"))
		_setze(m, "boden")
		_mats["boden"] = m
	return _mats["boden"]


static func gelaende(meer: float) -> ShaderMaterial:
	if daten.has("gelaende_mat"):      # eigener Boden der Strecke
		return (daten["gelaende_mat"] as Callable).call()
	if art == "gipfelsturm":
		return KulisseGipfelsturm.mat("gelaende")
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
	_setze(m, "gelaende")
	return m


static func wasser() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stil/wasser.gdshader")
	m.set_shader_parameter("noise_a", rausch())
	m.set_shader_parameter("normal_a", Visuals._noise_tex("water_n", 0.05, 3, true, 3.0))
	m.set_shader_parameter("nacht", 1.0 if nacht else 0.0)
	_setze(m, "wasser")
	return m


## Dämme, Brückenseiten: glatte Farbe
static func sockel() -> Material:
	if daten.has("sockel_mat"):
		return (daten["sockel_mat"] as Callable).call()
	var m := StandardMaterial3D.new()
	m.albedo_color = info("sockel", Color("e3b791") if art != "stadt" else Color("4f4a80"))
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
	if skript != null:
		var e: Array = skript.call("kante", bt, k, n, u)
		if not e.is_empty():
			return e
	if art == "stadt":
		match bt:
			"hecke":
				return [Color("3f9a6a"), StilMesh.LAUB, 0.0]
			_:
				if bt != "boxenmauer" and bt != "bande" and k == 3 or bt == "bande" and k == 5:
					return [Color("21d4fd") if int(u / 24.0) % 2 == 0 else Color("ff3f8e"), StilMesh.NEON, 2.2]
				return [Color("5a5590") if oben else Color("454078"), StilMesh.MATT, 0.0]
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
