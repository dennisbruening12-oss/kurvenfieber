class_name Visuals
extends Node
## Grafik und Sound: Licht/Himmel, Materialien mit Struktur, Auto-Modell, Motor- und Effekt-Sounds.
## Alles hier ist optional: fehlt ein Asset, fällt das Spiel auf die einfachen Platzhalter zurück.
## Lizenzen der Assets: siehe ASSETS_LIZENZEN.md

## Fahrzeugmodelle: Pfad, Drehung um Y (Modell-Front -> +X), Skalierung, Versatz, Art des Lacks
const CARS := {
	"arena": {"path": "res://assets/cars/arena_racer.glb", "rot": PI, "scale": 0.83, "offset": Vector3(0, 0.02, 0), "paint": "shader"},
	"bike": {"path": "res://assets/cars/sport_bike.glb", "rot": PI / 2.0, "scale": 1.15, "offset": Vector3.ZERO, "paint": "bike"},
	"konzept": {"path": "res://assets/cars/concept_car.glb", "rot": PI / 2.0, "scale": 0.86, "offset": Vector3(-0.21, 0.08, 0), "paint": "materials"},
}
## Gekaufte markenlose Autos (CGTrader, denniswoo1993): je ein Rumpf "body" und vier drehbare Räder "wheel_fl/fr/rl/rr".
## Achtung: "wheel_f*" sitzt hinten, "wheel_r*" vorn (Front ist +Z), siehe front_wheels().
## Schlüssel "shc_a01".."shc_a10" und "shc_b01".."shc_b05"; Modell-Front zeigt nach +Z (per Foto geprüft 07.12.).
const SHC_SCALE := 0.8
## Karosserie-Formen für unterschiedliche Fahrzeugtypen aus denselben Modellen: Schlüssel "shc_b01@suv".
##   s     Streckung im Modell-Raum (x = Breite, y = Höhe, z = Länge)
##   wheel Radgröße (Räder bleiben rund, stehen immer auf dem Boden)
##   lift  zusätzliche Bodenfreiheit in m
const SHAPES := {
	"suv": {"s": Vector3(1.08, 1.22, 1.0), "wheel": 1.16, "lift": 0.07},
	"kompakt": {"s": Vector3(1.0, 1.06, 0.8), "wheel": 1.0, "lift": 0.0},
	"mini": {"s": Vector3(0.94, 1.12, 0.7), "wheel": 0.92, "lift": 0.0},
	"flach": {"s": Vector3(1.05, 0.9, 1.04), "wheel": 1.04, "lift": 0.0},
}
static func car_def(car_id: String) -> Dictionary:
	var shape := ""
	if car_id.contains("@"):
		shape = car_id.get_slice("@", 1)
		car_id = car_id.get_slice("@", 0)
	var d: Dictionary = CARS[DEFAULT_CAR]
	if CARS.has(car_id):
		d = CARS[car_id]
	elif car_id.begins_with("shc_"):
		var file := "car_" + car_id.substr(4) + ".glb"
		d = {"path": "res://assets/cars/shc/" + file, "rot": PI / 2.0, "scale": SHC_SCALE, "offset": Vector3.ZERO, "paint": "shc"}
	if SHAPES.has(shape):
		d = d.duplicate()
		d["shape"] = SHAPES[shape]
	return d
const DEFAULT_CAR := "arena"
const PAINT_SHADER := "res://shaders/car_paint.gdshader"
const SND_ENGINE := "res://assets/audio/engine.ogg"
const SND_SKID := "res://assets/audio/skid.ogg"
const SND_IMPACT := "res://assets/audio/impact.ogg"

static var _tex := {}
static var _car_scenes := {}
static var env_ref: Environment
static var _fog_dry := {}

var race: Node
var _engines := {}      # Kart -> AudioStreamPlayer(3D)
var _skid: AudioStreamPlayer
var _impact_pool: Array[AudioStreamPlayer] = []
var _impact_i := 0


# ---------- Grafik-Qualität (aus Game.gfx, Video-Menü des Prototyp-Threads) ----------
## Game setzt Fenster, VSync, Kantenglättung, Auflösung und Schatten-Atlas selbst.
## Visuals liest daraus: Qualitätsstufe, shadows (Schattendistanz), ssao, ssr, glow, gi (indirektes Licht), fog (Volumennebel), view (Sichtweite).
const QUALITY_IDX := {"niedrig": 0, "mittel": 1, "hoch": 2, "ultra": 3}


static func _gfx() -> Dictionary:
	var g = Engine.get_main_loop().root.get_node_or_null("Game") if Engine.get_main_loop() is SceneTree else null
	return g.gfx if g != null else {}


static func level() -> int:
	return QUALITY_IDX.get(String(_gfx().get("quality", "hoch")), 2)


static func q(key: String):
	var g := _gfx()
	var lv := level()
	var view: float = float(g.get("view", 1.0))
	match key:
		"shadow_dist": return [80.0, 140.0, 200.0, 300.0][clampi(int(g.get("shadows", 2)), 0, 3)]
		"ssao": return bool(g.get("ssao", true))
		"ssr": return bool(g.get("ssr", true))
		"glow": return bool(g.get("glow", true))
		"ssil": return bool(g.get("gi", false)) or lv >= 3
		"volfog": return bool(g.get("fog", true))
		"grass": return [0.0, 0.6, 1.0, 1.5][lv]
		"grass_r": return [0.0, 26.0, 38.0, 52.0][lv] * clampf(view, 0.7, 1.5)
		"sky_rad": return [128, 256, 256, 512][lv]
		"view": return view
	return null


## Render-Qualität der Bildschirmeffekte (Rest stellt Game.apply_video ein)
static func apply_global(_vp: Viewport = null) -> void:
	var lv := level()
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH if lv >= 2 else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_HIGH if lv >= 3 else RenderingServer.ENV_SSIL_QUALITY_MEDIUM, true, 0.5, 4, 50.0, 300.0)
	RenderingServer.environment_set_volumetric_fog_volume_size(96 if lv >= 3 else 64, 64)


## Live-Änderung aus dem Menü (auch im Rennen): Umgebung und Sonne nachziehen
static var sun_ref: DirectionalLight3D
static func refresh_env() -> void:
	apply_global()
	if env_ref != null:
		env_ref.ssao_enabled = q("ssao")
		env_ref.ssil_enabled = q("ssil")
		env_ref.ssr_enabled = q("ssr")
		env_ref.glow_enabled = q("glow")
		env_ref.volumetric_fog_enabled = q("volfog") and env_ref.volumetric_fog_density > 0.0
	if sun_ref != null and is_instance_valid(sun_ref):
		sun_ref.directional_shadow_max_distance = q("shadow_dist")


# ---------- Licht, Himmel, Nachbearbeitung ----------
## layout: Werte der Strecke aus Track.LAYOUTS (sky, horizon, sun, sun_energy); fehlt etwas, gelten Standardwerte
static func setup_environment(parent: Node, layout: Dictionary = {}) -> void:
	var sky_c := Color(layout.get("sky", "2a64b8")).darkened(0.12)
	var hor_c := Color(layout.get("horizon", "a9c9e6"))
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = sky_c
	sm.sky_horizon_color = hor_c
	sm.sky_curve = 0.12
	sm.ground_horizon_color = hor_c
	sm.ground_bottom_color = Color("3b4a3a")
	sm.sun_angle_max = 20.0
	sm.sun_curve = 0.08
	sm.energy_multiplier = 1.15
	sky.sky_material = sm
	# Echter Himmel (HDRI) je Tageszeit/Wetter, falls vorhanden
	var tod: String = layout.get("time_of_day", "nacht" if layout.get("night", false) else "tag")
	var sky_key: String = "regen" if layout.get("weather", "klar") == "regen" else tod
	var sky_path := "res://assets/sky/%s.hdr" % sky_key
	# Nur Himmel ohne Boden im Foto (Tag, bewölkt); Abend/Nacht bleiben prozedural
	var hdri := ResourceLoader.exists(sky_path) and sky_key in ["tag", "regen"]
	if hdri:
		var pm := ShaderMaterial.new()
		pm.shader = load("res://shaders/sky_hdri.gdshader")
		pm.set_shader_parameter("panorama", load(sky_path))
		pm.set_shader_parameter("energy", {"tag": 1.0, "abend": 1.0, "nacht": 0.45, "regen": 1.1}.get(sky_key, 1.0))
		pm.set_shader_parameter("cut", {"tag": 0.0, "abend": 0.06, "nacht": 0.05, "regen": 0.0}.get(sky_key, 0.03))
		pm.set_shader_parameter("below", hor_c)
		sky.sky_material = pm
	# 19.12.: Abendhimmel mit gerechneten Wolken (scharf in jeder Auflösung, Sonne strahlt die Wolken an)
	var golden: bool = tod == "abend" and layout.get("weather", "klar") != "regen"
	if golden:
		var cm := ShaderMaterial.new()
		cm.shader = load("res://shaders/sky_clouds.gdshader")
		cm.set_shader_parameter("zenith", Color("27467e"))
		cm.set_shader_parameter("horizon", Color("f4b47c"))
		cm.set_shader_parameter("ground", Color("3a3230"))
		cm.set_shader_parameter("cloud_lit", Color("ffc98f"))
		cm.set_shader_parameter("cloud_dark", Color("4a4658"))
		cm.set_shader_parameter("coverage", 0.6 if float(layout.get("wet", 0.0)) > 0.0 else 0.45)
		cm.set_shader_parameter("energy", 1.0)
		sky.sky_material = cm
	sky.radiance_size = {128: Sky.RADIANCE_SIZE_128, 256: Sky.RADIANCE_SIZE_256, 512: Sky.RADIANCE_SIZE_512}.get(int(q("sky_rad")), Sky.RADIANCE_SIZE_256)
	sky.process_mode = Sky.PROCESS_MODE_QUALITY if level() >= 2 else Sky.PROCESS_MODE_AUTOMATIC
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	if layout.get("night", false):
		env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Filmischer Tonwert (AgX): natürliche Lichter, keine ausgebrannten Farben
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.tonemap_white = 12.0
	# Kontaktschatten (SSAO), indirektes Licht (SSIL) und Spiegelungen (SSR)
	env.ssao_enabled = q("ssao")
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.2
	env.ssao_power = 1.6
	env.ssao_detail = 0.6
	env.ssao_light_affect = 0.15
	env.ssil_enabled = q("ssil")
	env.ssil_radius = 6.0
	env.ssil_intensity = 0.8
	env.ssr_enabled = q("ssr")
	env.ssr_max_steps = 64
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.3
	# Leuchten (Boost, Funken, Boxen)
	env.glow_enabled = true
	env.glow_enabled = q("glow")
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.set_glow_level(0, 0.0)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(4, 0.6)
	env.set_glow_level(5, 0.3)
	# leichter Dunst in der Ferne
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = hor_c
	if hdri:
		env.fog_sky_affect = 0.0
		env.fog_aerial_perspective = 0.6
	env.fog_depth_begin = 120.0 * float(q("view"))
	env.fog_depth_end = 520.0 * float(q("view"))
	env.fog_density = 0.6
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.06
	if golden:
		# Goldene Stunde: weniger Umgebungslicht (mehr Kontrast, lange Schatten), warmer Dunst erst weit hinten
		env.ambient_light_energy = 0.7
		env.ambient_light_color = Color("6f86b8")      # kühle Schatten gegen warmes Sonnenlicht
		env.ambient_light_sky_contribution = 0.45
		env.fog_light_color = Color("b9a99c")
		env.fog_depth_begin = 160.0 * float(q("view"))
		env.fog_depth_end = 700.0 * float(q("view"))
		env.fog_density = 0.5
		env.tonemap_exposure = 1.1
		env.glow_intensity = 0.8
		env.glow_bloom = 0.06
		env.glow_hdr_threshold = 1.0
		env.adjustment_saturation = 1.05
		env.adjustment_contrast = 1.12
		env.ssr_max_steps = 96
		env.ssr_fade_in = 0.1
		env.ssr_fade_out = 1.2
	# Volumetrischer Nebel: Lichtstrahlen der Sonne, Lichtkegel der Laternen
	if true:
		var night: bool = layout.get("night", false)
		var rain: bool = layout.get("weather", "klar") == "regen"
		env.volumetric_fog_enabled = q("volfog")
		env.volumetric_fog_density = 0.008 if rain else (0.006 if night else 0.0035)
		env.volumetric_fog_albedo = hor_c.lerp(Color.WHITE, 0.5)
		env.volumetric_fog_anisotropy = 0.6
		env.volumetric_fog_length = 160.0
		env.volumetric_fog_detail_spread = 2.0
		env.volumetric_fog_ambient_inject = 0.2
		env.volumetric_fog_sky_affect = 0.0
		env.volumetric_fog_temporal_reprojection_enabled = true
	if Stil.on():
		Stil.umgebung(env, sky, layout)
	env_ref = env
	_fog_dry = {"c": env.fog_light_color, "b": env.fog_depth_begin, "e": env.fog_depth_end, "d": env.fog_density}
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	apply_global()
	var sun := DirectionalLight3D.new()
	var sun_deg: float = layout.get("sun", -38.0)
	sun.rotation_degrees = Vector3(sun_deg, -35, 0)
	# flache Sonne = Abendlicht: wärmer
	sun.light_color = Color("fff1dc").lerp(Color("ffb46b"), clampf((sun_deg + 40.0) / 15.0, 0.0, 1.0))
	sun.light_energy = float(layout.get("sun_energy", 1.2)) * 1.3
	if golden:
		sun.light_color = Color("ffc58f")
		sun.light_energy = 2.4
		sun_deg = -11.0
		sun.rotation_degrees = Vector3(sun_deg, float(layout.get("sun_yaw", 75.0)), 0)
	sun.light_angular_distance = 0.5      # weiche Schattenkanten (PCSS)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = float(q("shadow_dist"))
	sun.directional_shadow_split_1 = 0.06
	sun.directional_shadow_split_2 = 0.18
	sun.directional_shadow_split_3 = 0.45
	sun.directional_shadow_blend_splits = level() >= 2
	sun.directional_shadow_fade_start = 0.85
	sun.light_volumetric_fog_energy = 1.4
	if Stil.on():
		Stil.sonne(sun, layout)
	parent.add_child(sun)
	sun_ref = sun


# ---------- prozedurale Texturen (keine Dateien nötig) ----------
static func _noise_tex(key: String, freq: float, octaves: int, normal: bool, bump: float = 4.0, ramp: Gradient = null) -> NoiseTexture2D:
	if _tex.has(key):
		return _tex[key]
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = octaves
	n.seed = key.hash()
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.noise = n
	t.generate_mipmaps = true
	if normal:
		t.as_normal_map = true
		t.bump_strength = bump
	if ramp:
		t.color_ramp = ramp
	_tex[key] = t
	return t


static func _ramp(a: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	return g


## Material für die Streckenbänder (Asphalt, Kies, Curbs, Wände): Vertexfarbe + feine Struktur
static func surface_mat(rough: float = 0.9, grain: float = 0.25) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = _noise_tex("grain", 0.06, 5, false, 0.0, _ramp(Color(0.8, 0.8, 0.8), Color(1.12, 1.12, 1.12)))
	m.normal_enabled = true
	m.normal_texture = _noise_tex("grain_n", 0.09, 4, true, 6.0)
	m.normal_scale = grain
	m.roughness = rough
	m.roughness_texture = _noise_tex("rough", 0.03, 3, false)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.35, 0.35, 0.35)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## Asphalt: dunkler, feine Körnung, leicht glänzend (Sonne spiegelt sich)
static func asphalt_mat() -> StandardMaterial3D:
	var m := surface_mat(0.7, 0.18)
	m.uv1_scale = Vector3(0.6, 0.6, 0.6)
	m.detail_enabled = true
	m.detail_mask = _noise_tex("patch", 0.012, 2, false)
	m.detail_albedo = _noise_tex("patch_a", 0.02, 3, false, 0.0, _ramp(Color(0.78, 0.78, 0.78), Color(1.0, 1.0, 1.0)))
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
	if ResourceLoader.exists("res://assets/textures/asphalt.png"):
		m.albedo_texture = load("res://assets/textures/asphalt.png")
		m.vertex_color_use_as_albedo = false
		m.albedo_color = Color(0.9, 0.9, 0.92)
		m.uv1_scale = Vector3(0.12, 0.12, 0.12)
	return m


## Fahrbahn ab 19.12.: Shader mit Markierungen, Reifenspuren, Flicken und Pfützen (UV aus world.gd)
static func road_mat(hw: float, pit: bool) -> ShaderMaterial:
	if Stil.on():
		return Stil.strasse(hw, pit)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/road.gdshader")
	if ResourceLoader.exists("res://assets/textures/asphalt.png"):
		m.set_shader_parameter("asphalt_tex", load("res://assets/textures/asphalt.png"))
	m.set_shader_parameter("detail_n", _noise_tex("grain_n", 0.09, 4, true, 6.0))
	m.set_shader_parameter("noise_a", _noise_tex("patch", 0.012, 2, false))
	m.set_shader_parameter("hw", hw)
	m.set_shader_parameter("lanes", maxf(1.0, roundf(hw * 2.0 / 3.5)))
	m.set_shader_parameter("markings", 0.0 if pit else 1.0)
	return m


## Kiesbett: KI-Textur, falls vorhanden, sonst Struktur aus Rauschen
static func gravel_mat() -> StandardMaterial3D:
	var m := surface_mat(0.95, 0.35)
	if ResourceLoader.exists("res://assets/textures/gravel.png"):
		m.albedo_texture = load("res://assets/textures/gravel.png")
		m.uv1_scale = Vector3(0.18, 0.18, 0.18)
	return m


static func grass_mat(base: Color = Color("3f8f3c")) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base
	m.albedo_texture = _noise_tex("grass", 0.025, 5, false, 0.0, _ramp(Color(0.72, 0.75, 0.7), Color(1.1, 1.1, 1.0)))
	m.normal_enabled = true
	m.normal_texture = _noise_tex("grass_n", 0.12, 4, true, 8.0)
	m.normal_scale = 0.6
	m.roughness = 0.95
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.08, 0.08, 0.08)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


# ---------- Fahrzeug ----------
## Setzt das Auto-Modell in `body` (Fahrtrichtung +X). Gibt false zurück, wenn kein Modell da ist.
## skin: {lack, reifen, spur} mit Skin-IDs aus Skins.LIST (z. B. Game.equipped); leer = einfacher Lack in col.
static func make_car(body: Node3D, col: Color, car_id: String = DEFAULT_CAR, skin: Dictionary = {}) -> bool:
	var ok := _make_car(body, col, car_id, skin)
	if ok and _last_car != null and car_def(car_id).has("shape"):
		_detach_wheels(_last_car)
	_hold_mats(body)
	return ok


## Wird ein Auto im selben Bild gebaut und wieder freigegeben (Menü baut die Vorschau mehrfach),
## verschwinden die neuen Materialien, bevor der Renderer sie verarbeitet hat:
## "material_casts_shadows: Parameter material is null". Darum die letzten Materialien kurz festhalten.
static var _held: Array = []
static func _hold_mats(root: Node) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override != null:
			_held.append(mi.material_override)
		for s in mi.get_surface_override_material_count():
			var m := mi.get_surface_override_material(s)
			if m != null:
				_held.append(m)
	if _held.size() > 400:
		_held = _held.slice(_held.size() - 400)


static func _make_car(body: Node3D, col: Color, car_id: String = DEFAULT_CAR, skin: Dictionary = {}) -> bool:
	_skin = skin
	var def: Dictionary = car_def(car_id)
	if not _car_scenes.has(car_id):
		if not ResourceLoader.exists(def.path):
			return false
		_car_scenes[car_id] = load(def.path)
	var car: Node3D = _car_scenes[car_id].instantiate()
	car.rotation.y = def.rot
	car.scale = Vector3.ONE * def.scale
	car.position = def.offset
	# Federung: Zwischenknoten nickt beim Gasgeben/Bremsen und federt bei Landungen
	var susp := Node3D.new()
	susp.name = "Susp"
	body.add_child(susp)
	susp.add_child(car)
	_last_car = car
	if def.paint == "materials":
		_wheel_pivots(car)
	if def.has("shape"):
		_reshape(car, susp, def.shape, def.scale)
	# Volle Detailstufe: die automatischen LODs machen die Karosserie aus Verfolgerkamera-Distanz eckig
	for mi: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		mi.lod_bias = 8.0
	_car_box(car, susp)
	if def.paint == "shader":
		_paint_shader(car, col)
		return true
	if def.paint == "shc":
		_paint_shc(car, col)
		return true
	if def.paint == "bike":
		_paint_bike(car, col)
		return true
	var paints := {}
	for mi: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mi.name.begins_with("Interior") or mi.name in ["Engine", "License Plate"]:
			mi.visible = mi.name.begins_with("InteriorSeats") or mi.name.begins_with("InteriorSteeringWheel")
			if not mi.visible:
				continue
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m == null:
				continue
			var nm := m.resource_name
			if nm.begins_with("Paint 1"):
				mi.set_surface_override_material(s, skin_paint(col, mi, susp))
			elif nm.begins_with("Tire") or nm.begins_with("Rim"):
				var lib := _shc_lib("tire" if nm.begins_with("Tire") else "wheel")
				mi.set_surface_override_material(s, _tire_skin("tire" if nm.begins_with("Tire") else "wheel", lib))
			elif nm.begins_with("Paint"):
				if not paints.has(nm):
					var p: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
					p.albedo_texture = null
					p.albedo_color = col if nm.begins_with("Paint 1") else col.darkened(0.55)
					p.metallic = 0.55
					p.roughness = 0.28
					p.clearcoat_enabled = true
					p.clearcoat = 1.0
					p.clearcoat_roughness = 0.05
					paints[nm] = p
				mi.set_surface_override_material(s, paints[nm])
			elif nm == "Glass" or nm == "Mirror":
				if not paints.has("_glass"):
					var g := StandardMaterial3D.new()
					g.albedo_color = Color(0.03, 0.04, 0.06, 0.82)
					g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					g.metallic = 0.2
					g.roughness = 0.03
					g.clearcoat_enabled = true
					paints["_glass"] = g
				mi.set_surface_override_material(s, paints["_glass"])
			elif nm in ["Headlight", "Brakelight"]:
				var e: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
				e.emission_enabled = true
				e.emission = Color("fff4d6") if nm == "Headlight" else Color("ff2a1a")
				e.emission_energy_multiplier = 2.5
				mi.set_surface_override_material(s, e)
	return true


## Fahrzeugtyp aus vorhandenem Modell formen: Karosserie strecken, Räder rund halten und auf den Boden stellen
static var _last_car: Node3D = null

static func _reshape(car: Node3D, top: Node3D, shape: Dictionary, base: float) -> void:
	var st: Vector3 = shape.s
	var ws: Array = car.find_children("wheel_*", "Node3D", true, false)
	var low0 := _wheel_bottom(ws, top)
	car.scale = base * st
	var f: float = shape.get("wheel", 1.0)
	for w: Node3D in ws:
		w.scale = Vector3(f / st.x, f / st.y, f / st.z)
	var low1 := _wheel_bottom(ws, top)
	if is_inf(low0) or is_inf(low1):
		return
	var dy := low0 - low1
	var lift := float(shape.get("lift", 0.0))
	car.position.y += dy + lift
	for w: Node3D in ws:   # Räder bleiben auf dem Boden, nur die Karosserie hebt sich
		var par := w.get_parent() as Node3D
		w.position += _rel(par, top).basis.inverse() * Vector3(0, -lift, 0)


## Nach dem Lackieren: Räder aus der gestreckten Karosserie in einen ungestreckten Knoten umhängen,
## sonst eiern sie beim Drehen (Drehung in ungleich skaliertem Elternknoten).
static func _detach_wheels(car: Node3D) -> void:
	var top := car.get_parent() as Node3D
	var wr := Node3D.new()
	wr.name = "WheelRoot"
	top.add_child(wr)
	wr.transform = Transform3D(car.basis.orthonormalized(), car.position)
	for w: Node3D in car.find_children("wheel_*", "Node3D", true, false):
		var t := _rel(w, top)
		var sc := t.basis.get_scale().x
		w.get_parent().remove_child(w)
		wr.add_child(w)
		w.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), wr.transform.affine_inverse() * t.origin)


static func _wheel_bottom(ws: Array, top: Node3D) -> float:
	var low := INF
	for w: Node3D in ws:
		var mis: Array = w.find_children("*", "MeshInstance3D", true, false)
		if w is MeshInstance3D:
			mis.append(w)
		for mi: MeshInstance3D in mis:
			var b := _rel(mi, top) * mi.mesh.get_aabb()
			low = minf(low, b.position.y)
	return low


## Konzeptauto: Räder hängen in gedrehten Knoten. Für Drehen/Lenken je einen geraden Drehpunkt "wheel_fl" usw. einziehen.
static func _wheel_pivots(car: Node3D) -> void:
	var names := {"WheelFrontL": "wheel_fl", "WheelFrontR": "wheel_fr", "WheelRearL": "wheel_rl", "WheelRearR": "wheel_rr"}
	for src in names:
		var w := car.find_child(src, true, false) as Node3D
		if w == null:
			continue
		var t := _rel(w, car)
		var piv := Node3D.new()
		piv.name = names[src]
		piv.position = t.origin
		w.get_parent().remove_child(w)
		car.add_child(piv)
		piv.add_child(w)
		w.transform = Transform3D(t.basis, Vector3.ZERO)


## Motorrad (CGTrader Sport Bike): Lackteile (SB_Paint*) in Kart-Farbe, Rest bleibt
static func _paint_bike(car: Node3D, col: Color) -> void:
	var susp: Node = car.get_parent()
	var lk := Skins.get_skin(str(_skin.get("lack", "")))
	var second := StandardMaterial3D.new()
	second.albedo_color = Color(str(lk["color2"])) if lk.has("color2") else Color(0.92, 0.92, 0.94)
	second.metallic = 0.5
	second.roughness = 0.3
	second.clearcoat_enabled = true
	second.clearcoat = 1.0
	for mi: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for si in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(si)
			if m == null:
				continue
			var nm := m.resource_name
			if nm.begins_with("SB_PaintBlue"):
				mi.set_surface_override_material(si, skin_paint(col, mi, susp))
			elif nm.begins_with("SB_PaintWhite"):
				mi.set_surface_override_material(si, second)


# ---------- Skins ----------
const SKIN_SHADER := "res://shaders/car_skin.gdshader"
const PATTERNS := {"rennstreifen": 1, "karo": 2, "camo": 3, "zickzack": 4, "flammen": 5, "sterne": 6, "streifen": 7,
	"graffiti": 8, "spritzer": 9, "blitze": 10, "punkte": 11, "waben": 12, "carbon": 13, "verlauf": 14, "tribal": 15, "pixel": 16, "wellen": 17,
	"neon": 18, "lava": 19, "plasma": 20, "regenbogen": 21, "digital": 22, "feuer": 23, "galaxie": 24, "flut": 25, "hologramm": 26,
	"gewitter": 27, "platine": 28, "nordlicht": 29, "wabenpuls": 30, "glitch": 31, "sonar": 32, "fluessigmetall": 33,
	"tiger": 40, "zebra": 41, "splitter": 42, "sonnenstrahl": 43, "halbton": 44, "chamaeleon": 45, "kristall": 46, "marmor": 47,
	"schuppen": 48, "diagonal": 49, "doppelstreifen": 50, "startnummer": 51, "topografie": 52, "leopard": 53}
## Bewegte Muster (für Kennzeichnung im Menü)
const ANIMATED := ["neon", "lava", "plasma", "regenbogen", "digital", "feuer", "galaxie", "flut", "hologramm", "gewitter", "platine",
	"nordlicht", "wabenpuls", "glitch", "sonar", "fluessigmetall"]
## Finish: [metallic, rauheit, klarlack, perleffekt]
const FINISH := {"glanz": [0.5, 0.24, 1.0, 0.0], "matt": [0.05, 0.72, 0.0, 0.0], "metallic": [0.85, 0.32, 0.8, 0.0],
	"perl": [0.5, 0.2, 1.0, 1.0], "chrom": [1.0, 0.07, 0.4, 0.0]}
static var _skin: Dictionary = {}
static var _box_min := Vector3(-2.2, 0.0, -1.0)
static var _box_size := Vector3(4.4, 1.4, 2.0)


## Transformation von n bis (ohne) top, ohne dass die Knoten im Szenenbaum sein müssen
static func _rel(n: Node, top: Node) -> Transform3D:
	var t := Transform3D()
	var c: Node = n
	while c != null and c != top:
		if c is Node3D:
			t = (c as Node3D).transform * t
		c = c.get_parent()
	return t


## Quader des Fahrzeugs im Fahrzeug-Raum (für die Muster)
static func _car_box(car: Node3D, top: Node) -> void:
	var bb := AABB()
	var first := true
	for mi: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		var b := _rel(mi, top) * mi.mesh.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	if not first:
		_box_min = bb.position
		_box_size = bb.size


## Lack-Material für ein Mesh: Farbe + Muster + Finish aus dem aktuellen Skin
static func skin_paint(col: Color, mi: MeshInstance3D, top: Node) -> ShaderMaterial:
	var lk := Skins.get_skin(str(_skin.get("lack", "")))
	var m := ShaderMaterial.new()
	m.shader = load(SKIN_SHADER)
	m.set_shader_parameter("paint_color", col)
	m.set_shader_parameter("color2", Color(str(lk.get("color2", "eef1f4"))))
	m.set_shader_parameter("pattern", int(PATTERNS.get(str(lk.get("pattern", "")), 0)))
	m.set_shader_parameter("color3", Color(str(lk.get("color3", lk.get("color2", "1fd1c1")))))
	m.set_shader_parameter("glow", float(lk.get("glow", 0.0)))
	m.set_shader_parameter("speed", float(lk.get("speed", 1.0)))
	var f: Array = FINISH.get(str(lk.get("finish", "glanz")), FINISH["glanz"])
	m.set_shader_parameter("metal", f[0])
	m.set_shader_parameter("rough", f[1])
	m.set_shader_parameter("coat", f[2])
	m.set_shader_parameter("pearl", f[3])
	m.set_shader_parameter("to_car", Projection(_rel(mi, top)))
	m.set_shader_parameter("car_min", _box_min)
	m.set_shader_parameter("car_size", _box_size)
	return m


## Reifen-Skin: Reifenfarbe und Felge/Flanke in der zweiten Farbe (Neon leuchtet)
static func _tire_skin(nm: String, lib: Material) -> Material:
	var rf := Skins.get_skin(str(_skin.get("reifen", "")))
	if rf.is_empty():
		return lib
	var is_tire := nm.contains("tire")
	var is_rim := (nm.contains("wheel") or nm.contains("alloy")) and not is_tire
	if not is_tire and not is_rim:
		return lib
	var m: StandardMaterial3D = (lib as StandardMaterial3D).duplicate()
	if is_tire:
		m.albedo_color = Color(str(rf.get("color", "1b1b1f"))).darkened(0.3)
		if str(_skin.get("reifen", "")) == "reifen_profil":
			m.roughness = 1.0
		return m
	if not rf.has("color2"):
		return lib
	var c2 := Color(str(rf["color2"]))
	m.albedo_color = c2
	m.metallic = 1.0 if str(_skin.get("reifen", "")) == "reifen_gold" else 0.5
	m.roughness = 0.15
	if str(_skin.get("reifen", "")) == "reifen_neon" or rf.has("glow"):
		m.emission_enabled = true
		m.emission = c2
		m.emission_energy_multiplier = float(rf.get("glow", 1.6))
	return m


## Boost-Flamme im Skin einfärben und eine Spur dahinter ziehen (spur = Skin-ID)
static func style_flame(flame: MeshInstance3D, spur_id: String) -> void:
	var sp := Skins.get_skin(spur_id)
	if sp.is_empty():
		return
	var c := Color(str(sp.get("color", "ffb347")))
	var c2 := Color(str(sp.get("color2", sp.get("color", "ffb347"))))
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/boost_flame.gdshader")
	fm.set_shader_parameter("c1", c)
	fm.set_shader_parameter("c2", c2.lerp(Color.WHITE, 0.55))
	flame.material_override = fm
	var style := str(sp.get("style", ""))
	flame.add_child(_trail("BoostSpur", style, c, c2))
	if style == "doppel" or style == "plasma":
		# zweite Schicht: innen heller Kern bzw. zweite Farbe
		var t2 := _trail("BoostSpur2", "komet" if style == "doppel" else "funken", c2, c2.lerp(Color.WHITE, 0.5))
		flame.add_child(t2)


static func _trail(nm: String, style: String, c: Color, c2: Color) -> CPUParticles3D:
	var trail := CPUParticles3D.new()
	trail.name = nm
	trail.amount = 60
	trail.lifetime = 0.55
	trail.local_coords = false
	trail.direction = Vector3(0, 1, 0)   # Flamme liegt gedreht: lokales +Y zeigt nach hinten
	trail.spread = 8.0
	trail.initial_velocity_min = 2.0
	trail.initial_velocity_max = 4.0
	trail.gravity = Vector3.ZERO
	trail.scale_amount_min = 0.5
	trail.scale_amount_max = 0.9
	var size := 0.55
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	var g := Gradient.new()
	g.set_color(0, Color(c, 0.7))
	g.set_color(1, Color(c2, 0.0))
	match style:
		"funken":   # viele kleine, schnelle Funken, die fallen
			trail.amount = 90
			trail.lifetime = 0.5
			trail.spread = 28.0
			trail.initial_velocity_min = 4.0
			trail.initial_velocity_max = 9.0
			trail.gravity = Vector3(0, -9.0, 0)
			size = 0.14
			g.set_color(0, Color(c2.lerp(Color.WHITE, 0.4), 1.0))
			g.set_color(1, Color(c, 0.0))
		"wolke":    # dicke, langsame Wolken, die aufquellen
			trail.amount = 40
			trail.lifetime = 1.1
			trail.spread = 14.0
			trail.initial_velocity_min = 1.0
			trail.initial_velocity_max = 2.2
			trail.gravity = Vector3(0, 0.6, 0)
			size = 0.8
			curve = Curve.new()
			curve.add_point(Vector2(0, 0.5))
			curve.add_point(Vector2(1, 1.6))
			g.set_color(0, Color(c, 0.55))
		"plasma":   # große, helle Kugeln mit Leuchtkern
			trail.amount = 70
			trail.lifetime = 0.7
			size = 0.8
			g.set_color(0, Color(c2.lerp(Color.WHITE, 0.3), 0.9))
			g.add_point(0.35, Color(c, 0.7))
			g.set_color(g.get_point_count() - 1, Color(c, 0.0))
		"regenbogen":   # Farbband durch alle Farben
			trail.amount = 90
			trail.lifetime = 0.9
			size = 0.6
			g = Gradient.new()
			var cols := [Color("ff3f6a"), Color("ff9a1f"), Color("f5e51a"), Color("3dff7a"), Color("1fe8ff"), Color("7a4cff")]
			g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
			var pc := PackedColorArray()
			for i in cols.size():
				pc.append(Color(cols[i], 0.8 * (1.0 - i / 6.0)))
			g.colors = pc
		"komet":    # lange, dünne Spur
			trail.amount = 120
			trail.lifetime = 1.3
			trail.spread = 2.0
			trail.initial_velocity_min = 0.6
			trail.initial_velocity_max = 1.0
			size = 0.32
		"sterne":   # funkelnde Sternchen, die zur Seite stieben
			trail.amount = 50
			trail.lifetime = 0.9
			trail.spread = 35.0
			trail.initial_velocity_min = 1.5
			trail.initial_velocity_max = 4.0
			size = 0.3
			trail.angle_min = 0.0
			trail.angle_max = 360.0
			g.set_color(0, Color(c2, 1.0))
			g.add_point(0.5, Color(c, 0.8))
	trail.scale_amount_curve = curve
	trail.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.vertex_color_use_as_albedo = true
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.albedo_texture = _star_tex() if style == "sterne" else _soft_dot()
	q.material = pm
	trail.mesh = q
	return trail


## Vierzackiger Stern (Spur "sterne")
static var _star: Texture2D
static func _star_tex() -> Texture2D:
	if _star == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var dx := absf(x - 31.5) / 32.0
				var dy := absf(y - 31.5) / 32.0
				var v := clampf(1.0 - (sqrt(dx * dy) * 6.0 + (dx + dy) * 0.6), 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, v * v))
		_star = ImageTexture.create_from_image(img)
	return _star


## Weicher runder Punkt (für Partikel; ohne Textur wären sie eckige Kacheln)
static var _dot_tex: Texture2D
## Schadensrauch: weiche, wachsende Rauchschwaden statt fester Kugeln
static func style_smoke(smoke: CPUParticles3D) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = _soft_dot()
	m.roughness = 1.0
	m.disable_receive_shadows = true
	q.material = m
	smoke.mesh = q
	smoke.material_override = null
	smoke.amount = 32
	smoke.lifetime = 1.4
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.3
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 2.2))
	smoke.scale_amount_curve = curve
	var g := Gradient.new()
	g.set_color(0, Color(0.22, 0.22, 0.22, 0.5))
	g.set_color(1, Color(0.45, 0.45, 0.45, 0.0))
	smoke.color_ramp = g
	smoke.angle_min = 0.0
	smoke.angle_max = 360.0


static func _soft_dot() -> Texture2D:
	if _dot_tex == null:
		var gt := GradientTexture2D.new()
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64
		gt.height = 64
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.55))
		gt.gradient = g
		_dot_tex = gt
	return _dot_tex


## Material-Bibliothek für die SHC-Autos: ersetzt die Blender-Materialien nach Namen
static var _shc_mats := {}
static func _paint_shc(car: Node3D, col: Color) -> void:
	var susp: Node = car.get_parent()
	for mi: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m == null:
				continue
			var nm := m.resource_name.to_lower()
			if nm.contains("car_paint") or nm == "frontcolor":
				mi.set_surface_override_material(s, skin_paint(col, mi, susp))
				continue
			var lib := _shc_lib(nm)
			if lib:
				mi.set_surface_override_material(s, _tire_skin(nm, lib))


static func _shc_lib(nm: String) -> Material:
	var key := ""
	if nm.contains("glass") or nm.contains("lens"):
		key = "glass"
	elif nm.contains("mirror") or nm.contains("chrome"):
		key = "chrome"
	elif nm.contains("rear_light"):
		key = "rear" if not nm.contains("casing") else "casing"
	elif nm == "headlight" or nm == "led_light":
		key = "head"
	elif nm.contains("tire"):
		key = "tire"
	elif nm.contains("wheel") or nm.contains("alloy"):
		key = "rim"
	elif nm.contains("brakedisk"):
		key = "disc"
	elif nm.contains("brake_red"):
		key = "caliper"
	elif nm.contains("black_trim") or nm.contains("matte_plastic") or nm.contains("light_casing"):
		key = "trim"
	else:
		return null
	if _shc_mats.has(key):
		return _shc_mats[key]
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	match key:
		"glass":
			m.albedo_color = Color(0.02, 0.03, 0.04, 0.55)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.metallic = 0.3
			m.roughness = 0.02
			m.clearcoat_enabled = true
		"chrome":
			m.albedo_color = Color(0.9, 0.9, 0.92)
			m.metallic = 1.0
			m.roughness = 0.08
		"rear":
			m.albedo_color = Color(0.5, 0.02, 0.02)
			m.emission_enabled = true
			m.emission = Color("ff2a1a")
			m.emission_energy_multiplier = 2.0
		"casing":
			m.albedo_color = Color(0.25, 0.02, 0.02, 0.8)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.05
		"head":
			m.albedo_color = Color(0.95, 0.95, 0.9)
			m.emission_enabled = true
			m.emission = Color("fff4d6")
			m.emission_energy_multiplier = 3.0
		"tire":
			m.albedo_color = Color(0.035, 0.035, 0.038)
			m.roughness = 0.92
		"rim":
			m.albedo_color = Color(0.62, 0.63, 0.66)
			m.metallic = 0.9
			m.roughness = 0.25
		"disc":
			m.albedo_color = Color(0.45, 0.45, 0.46)
			m.metallic = 0.8
			m.roughness = 0.45
		"caliper":
			m.albedo_color = Color(0.75, 0.06, 0.05)
			m.roughness = 0.35
		"trim":
			m.albedo_color = Color(0.03, 0.03, 0.035)
			m.roughness = 0.55
	_shc_mats[key] = m
	return m


## Lack per Shader: helle Teile der Textur werden in der Fahrerfarbe lackiert
static func _paint_shader(car: Node3D, col: Color) -> void:
	var sh: Shader = load(PAINT_SHADER)
	for mi: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s) as BaseMaterial3D
			var m := ShaderMaterial.new()
			m.shader = sh
			if src:
				m.set_shader_parameter("albedo_tex", src.albedo_texture)
			m.set_shader_parameter("paint_color", col)
			mi.set_surface_override_material(s, m)


# ---------- Sound ----------
func _init(r: Node = null) -> void:
	race = r
	name = "Visuals"


func _ready() -> void:
	if race == null:
		return
	apply_global()
	var game := get_node_or_null("/root/Game")
	if game != null and game.has_signal("gfx_changed") and not game.gfx_changed.is_connected(Visuals.refresh_env):
		game.gfx_changed.connect(Visuals.refresh_env)
	_weather_fx()
	_headlights()
	_start_music()
	var eng: AudioStream = _stream(SND_ENGINE, true)
	if eng:
		for k in race.karts:
			var p: Node
			if k == race.me:
				var a := AudioStreamPlayer.new()
				a.volume_db = -8.0
				p = a
			else:
				var a3 := AudioStreamPlayer3D.new()
				a3.unit_size = 6.0
				a3.volume_db = -10.0
				a3.max_distance = 80.0
				a3.attenuation_filter_cutoff_hz = 6000.0
				k.node.add_child(a3)
				p = a3
			p.stream = eng
			p.bus = bus("Effekte")
			if p.get_parent() == null:
				add_child(p)
			p.play(randf() * 0.5)
			_engines[k] = p
	var sk: AudioStream = _stream(SND_SKID, true)
	if sk:
		_skid = AudioStreamPlayer.new()
		_skid.stream = sk
		_skid.volume_db = -80.0
		_skid.bus = bus("Effekte")
		add_child(_skid)
		_skid.play()
	var im: AudioStream = _stream(SND_IMPACT, false)
	if im:
		for i in 4:
			var a := AudioStreamPlayer.new()
			a.stream = im
			a.bus = bus("Effekte")
			add_child(a)
			_impact_pool.append(a)


## Abends/nachts (und bei Regen): Scheinwerferkegel an allen Autos. Spieler mit Schatten und weiter,
## Bots ohne Schatten und kürzer (Leistung). Dazu leuchtende Lichtpunkte vorn, damit man entgegenkommende sieht.
func _headlights() -> void:
	var el = race.get("env_layout")
	if not (el is Dictionary):
		return
	var tod: String = el.get("time_of_day", "nacht" if el.get("night", false) else "tag")
	var dark: bool = tod in ["nacht", "abend"] or el.get("night", false)
	if not dark and el.get("weather", "klar") != "regen":
		return
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("fff6e0")
	glow.emission_enabled = true
	glow.emission = Color("fff1cc")
	glow.emission_energy_multiplier = 4.0
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var dot := SphereMesh.new()
	dot.radius = 0.11
	dot.height = 0.16
	dot.material = glow
	for k in race.karts:
		if k.node == null:
			continue
		var me: bool = k == race.me
		for sd: float in [-1.0, 1.0]:
			if tod != "abend":   # 19.12.: abends keine schwebenden Lichtpunkte, nur der Lichtkegel
				var d := MeshInstance3D.new()
				d.mesh = dot
				d.position = Vector3(2.05, 0.68, sd * 0.68)
				d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				k.node.add_child(d)
			if not me and sd > 0.0:
				continue   # Bots: ein Kegel aus der Mitte reicht
			var sp := SpotLight3D.new()
			sp.light_color = Color("fff1d6")
			sp.light_energy = (6.0 if me else 4.0) * (1.0 if dark else 0.5) * (0.4 if tod == "abend" else 1.0)
			sp.spot_range = 55.0 if me else 30.0
			sp.spot_angle = 28.0 if me else 32.0
			sp.spot_attenuation = 0.8
			sp.shadow_enabled = me
			sp.position = Vector3(2.0, 0.75, (sd * 0.6) if me else 0.0)
			sp.rotation = Vector3(0.0, -PI * 0.5, 0.0)
			sp.rotate_object_local(Vector3.RIGHT, -0.12)
			k.node.add_child(sp)


## Audio-Bus aus den Einstellungen (Musik, Effekte, Sprecher), sonst Master
static func bus(n: String) -> StringName:
	return StringName(n) if AudioServer.get_bus_index(n) >= 0 else &"Master"


## Streckenmusik: res://assets/music/<biome>.ogg (Schleife), fehlt sie, bleibt es still.
const MUSIC_DB := -11.0
var _music: AudioStreamPlayer

func _start_music() -> void:
	IntroScene.stop_menu_music(race.get_tree())
	var bio: String = race.T.layout.get("biome", "")
	var st: AudioStream = _stream("res://assets/music/%s.ogg" % bio, true)
	if st == null:
		return
	_music = AudioStreamPlayer.new()
	_music.stream = st
	_music.volume_db = MUSIC_DB
	_music.bus = bus("Musik")
	add_child(_music)
	_music.play()


static func _stream(path: String, loop: bool) -> AudioStream:
	if not ResourceLoader.exists(path) and path.ends_with(".ogg"):
		path = path.get_basename() + ".mp3"   # idea.ai liefert MP3
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis:
		s.loop = loop
	elif s is AudioStreamMP3:
		s.loop = loop
	return s


var _wheels := {}   # Kart -> {"w": [Node3D], "front": [bool], "r": float, "yaw": float, "st": float}

## Welche Räder sitzen vorn? Nach Lage im Kart (Fahrtrichtung +X) statt nach Namen:
## bei den shc-Modellen heißen die hinteren Räder "wheel_fl/fr".
static func front_wheels(ws: Array, kart: Node3D) -> Array:
	var xs: Array = ws.map(func(w: Node3D) -> float: return _rel(w, kart).origin.x)
	if xs.is_empty():
		return []
	var mid: float = (float(xs.min()) + float(xs.max())) * 0.5
	return xs.map(func(x: float) -> bool: return x > mid + 0.01)


func _collect_wheels() -> void:
	for k in race.karts:
		if k.node == null:
			continue
		var ws: Array = k.node.find_children("wheel_*", "Node3D", true, false)
		ws.append_array(k.node.find_children("SB_Wheel_*", "Node3D", true, false))   # Motorrad
		if ws.is_empty():
			continue
		var fr := front_wheels(ws, k.node)
		var r := 0.35
		for w: Node3D in ws:
			var mi := w as MeshInstance3D
			if mi and mi.mesh:
				r = (_rel(mi, k.node) * mi.mesh.get_aabb()).size.y * 0.5
		# Motorrad: Modell-Knoten (direktes Kind des Karts) neigt sich in die Kurve
		var lean: Node3D = null
		var bikes: Array = k.node.find_children("SB_LOD1_Root", "Node3D", true, false)
		if not bikes.is_empty():
			lean = bikes[0]
			r = 0.3
		var susp: Array = k.node.find_children("Susp", "Node3D", true, false)
		_wheels[k] = {"w": ws, "front": fr, "r": maxf(r, 0.2), "yaw": k.node.rotation.y, "st": 0.0, "lean": lean, "la": 0.0,
			"susp": susp[0] if not susp.is_empty() else null, "psp": k.sp, "pitch": 0.0, "py": k.node.position.y, "pvy": 0.0, "bo": 0.0, "bv": 0.0, "rv": 0.0, "roll": 0.0, "yaw_off": 0.0}


## Räder drehen sich mit dem Tempo, Vorderräder lenken (aus der Drehrate geschätzt)
func _spin_wheels(delta: float) -> void:
	if delta <= 0.0:
		return
	for k in _wheels:
		var d: Dictionary = _wheels[k]
		var yaw: float = k.node.rotation.y
		var rate := wrapf(yaw - d.yaw, -PI, PI) / delta
		d.yaw = yaw
		var want := clampf(rate * 0.35 * signf(k.sp if absf(k.sp) > 0.5 else 1.0), -0.5, 0.5)
		d.st = lerpf(d.st, want, 1.0 - exp(-10.0 * delta))
		var ang: float = k.sp * delta / d.r   # Modell-Front +Z: vorwärts = +X-Drehung
		if d.lean != null:
			# Schräglage aus Kurvenrate und Tempo, max. ca. 40°
			var want_l := clampf(rate * absf(k.sp) * 0.045, -0.7, 0.7)
			d.la = lerpf(d.la, want_l, 1.0 - exp(-6.0 * delta))
			(d.lean as Node3D).rotation.z = -d.la
		if d.susp != null:
			_suspension(k, d, delta, rate)
		var ws: Array = d.w
		for i in ws.size():
			var w: Node3D = ws[i]
			w.rotation.x = wrapf(w.rotation.x + ang, -PI, PI)
			if d.front[i]:
				w.rotation.y = d.st


## Federung: Nicken bei Beschleunigung/Bremsen, Einfedern bei Landung und Kuppen
func _suspension(k, d: Dictionary, delta: float, rate: float) -> void:
	var acc: float = (k.sp - d.psp) / delta
	d.psp = k.sp
	var want_p := clampf(acc * 0.0035, -0.055, 0.04)   # Gas: Nase hoch, Bremse: Nase runter
	d.pitch = lerpf(d.pitch, want_p, 1.0 - exp(-5.0 * delta))
	var y: float = k.node.position.y
	var vy: float = (y - d.py) / delta
	d.py = y
	var ay: float = clampf((vy - d.pvy) / delta, -200.0, 200.0)
	d.pvy = vy
	# Feder-Dämpfer: senkrechte Beschleunigung drückt die Karosserie
	d.bv += (-d.bo * 140.0 - d.bv * 14.0 - ay * 0.35) * delta
	d.bo = clampf(d.bo + d.bv * delta, -0.16, 0.1)
	# Wanken: Fliehkraft drückt die Karosserie nach außen (Feder mit leichtem Nachschwingen)
	var want_r := 0.0 if d.lean != null else clampf(rate * absf(k.sp) * 0.0042, -0.085, 0.085)   # Motorrad neigt sich selbst
	d.rv = d.rv + ((want_r - d.roll) * 90.0 - d.rv * 11.0) * delta
	d.roll = d.roll + d.rv * delta
	# Driften: Heck schwenkt aus, Nase zeigt in die Kurve; normal nur ein Hauch Schräglauf
	var drifting: bool = k.get("drift") == true
	var want_y := clampf(rate * (0.24 if drifting else 0.035), -0.5 if drifting else -0.06, 0.5 if drifting else 0.06)
	if "slip" in k:
		want_y = 0.0   # Schräglauf kommt jetzt aus der Fahrphysik (race.gd), nicht doppelt drehen
	d.yaw_off = lerpf(d.yaw_off, want_y, 1.0 - exp(-(7.0 if drifting else 5.0) * delta))
	var sp: Node3D = d.susp
	sp.rotation = Vector3(d.roll, d.yaw_off, d.pitch)
	sp.position.y = d.bo


## Countdown-Pieptöne: 3, 2, 1 kurz, beim Start lang
var _beep_last := -1
var _beep_state := ""
var _beep_p: AudioStreamPlayer

func _countdown_beeps() -> void:
	var st: String = race.get("state")
	if _beep_p == null:
		_beep_p = AudioStreamPlayer.new()
		_beep_p.bus = bus("Effekte")
		_beep_p.volume_db = -4.0
		add_child(_beep_p)
	if st == "count":
		var c := int(ceilf(float(race.get("count"))))
		if c != _beep_last and c >= 1 and c <= 3:
			_beep_p.stream = load("res://assets/sfx/beep_kurz.wav")
			_beep_p.play()
		_beep_last = c
	elif st == "race" and _beep_state == "count":
		_beep_p.stream = load("res://assets/sfx/beep_lang.wav")
		_beep_p.play()
		_beep_last = -1
	_beep_state = st


func _process(delta: float) -> void:
	if race == null:
		return
	_countdown_beeps()
	if _wheels.is_empty() and Engine.get_process_frames() % 30 == 1:
		_collect_wheels()
	_spin_wheels(delta)
	for k in _engines:
		var p = _engines[k]
		var v := clampf(absf(k.sp) / race.MAXSP, 0.0, 1.2)
		var target := 0.55 + v * 1.25 + (0.15 if k.boost > 0.0 else 0.0)
		if k.fall > 0.0 or k.strand > 0.0:
			target = 0.45
		p.pitch_scale = lerpf(p.pitch_scale, target, 1.0 - exp(-8.0 * delta))
	_underwater(delta)
	if _rain != null and race.me != null and race.me.path != null:
		# unter Dach (Tunnel, Parkhaus, Röhre) kein Regen um die Kamera
		var pth: Track = race.me.path
		var ti: int = race.me.ti
		var roof: bool = pth.TUNNEL[ti] or pth.in_warp(ti)
		_rain.visible = not roof
	if _music:
		# zur Siegerehrung ausblenden (dort läuft eigene Musik)
		var mv := -80.0 if race.state == "ceremony" else MUSIC_DB
		_music.volume_db = lerpf(_music.volume_db, mv, 1.0 - exp(-2.5 * delta))
	if _skid:
		var me = race.me
		var want := -6.0 if (me.drift or me.spin > 0.0) and absf(me.sp) > 8.0 else -60.0
		_skid.volume_db = lerpf(_skid.volume_db, want, 1.0 - exp(-12.0 * delta))


var _wet := false
var _bubbles: CPUParticles3D
var _rain: GPUParticles3D


## Regen: Tropfen um die Kamera, nasse spiegelnde Fahrbahn, dichterer grauer Dunst
func _weather_fx() -> void:
	var el = race.get("env_layout")
	if not (el is Dictionary):
		return
	var raining: bool = el.get("weather", "klar") == "regen"
	if not raining and float(el.get("wet", 0.0)) > 0.0:
		# nur nasse Fahrbahn (Pfützen spiegeln), kein Regen
		for n in race.get_tree().get_nodes_in_group("road"):
			if n is GeometryInstance3D and n.material_override is ShaderMaterial:
				n.material_override.set_shader_parameter("wet", float(el["wet"]))
		for n in race.get_tree().get_nodes_in_group("road_soft"):
			if n is GeometryInstance3D and n.material_override is ShaderMaterial:
				n.material_override.set_shader_parameter("wet", float(el["wet"]) * 0.6)
		return
	if not raining:
		return
	for g in ["road", "road_soft", "kerbs", "road_lines", "road_edge"]:
		for n in race.get_tree().get_nodes_in_group(g):
			if n is GeometryInstance3D and n.material_override is ShaderMaterial:
				var smw: ShaderMaterial = n.material_override.duplicate()
				smw.set_shader_parameter("wet", 0.9 if g == "road" else 0.55)
				smw.set_shader_parameter("rain", 1.0)
				n.material_override = smw
			elif n is GeometryInstance3D and n.material_override is BaseMaterial3D:
				var m: BaseMaterial3D = n.material_override.duplicate()
				m.roughness = 0.12 if g != "road_edge" else 0.45
				m.albedo_color = m.albedo_color.darkened(0.3)
				m.roughness_texture = null
				m.metallic_specular = 0.8
				n.material_override = m
	if env_ref != null:
		env_ref.fog_light_color = Color("8f99a3")
		env_ref.fog_depth_begin = 40.0
		env_ref.fog_depth_end = 320.0
		env_ref.ssr_max_steps = 64
		_fog_dry = {"c": env_ref.fog_light_color, "b": env_ref.fog_depth_begin, "e": env_ref.fog_depth_end, "d": env_ref.fog_density}
	_rain = GPUParticles3D.new()
	_rain.amount = 6000
	_rain.lifetime = 1.1
	_rain.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(28, 2, 28)
	pm.direction = Vector3(0.08, -1, 0.04)
	pm.spread = 3.0
	pm.initial_velocity_min = 24.0
	pm.initial_velocity_max = 30.0
	pm.gravity = Vector3(0, -9.8, 0)
	_rain.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.025, 0.7)
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.8, 0.85, 0.95, 0.35)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	rm.billboard_keep_scale = true
	q.material = rm
	_rain.draw_pass_1 = q
	_rain.local_coords = false
	_rain.position = Vector3(0, 16, -8)
	if race.cam != null:
		race.cam.add_child(_rain)
	else:
		race.add_child(_rain)


## Unterwasser: dichter blaugrüner Nebel und aufsteigende Blasen vor der Kamera
## Wasserstand an der Stelle des Karts (Flut-Abschnitte mit aktuellem Pegel), NAN = kein Wasser
func water_level_at(k) -> float:
	var pth: Track = k.path
	var nodes: Dictionary = Scenery.flood_nodes.get(race, {})
	# Küste/Hafen: Meer mit Gezeiten gilt überall
	for nr in nodes:
		var nd: Node3D = nodes[nr]
		if is_instance_valid(nd) and nd.is_in_group("sea_tide"):
			return nd.position.y
	if pth == null or not pth.WATER[k.ti]:
		return NAN
	if not nodes.is_empty() and pth == race.T:
		var lst: Array = race.T.layout.get("water", [])
		for nr in nodes:
			var e: Array = lst[nr]
			var a: float = float(e[0]) * pth.L - 2.0
			var len: float = fposmod(float(e[1]) * pth.L - a + 2.0, pth.L)
			if fposmod(pth.SS[k.ti] - a, pth.L) <= len:
				return (nodes[nr] as Node3D).position.y
	return pth.WATER_Y[k.ti]


func _underwater(_delta: float) -> void:
	if env_ref == null or race.get("me") == null or race.cam == null:
		return
	# Auto unter Wasser, Kamera knapp darüber: Kamera unter die Oberfläche ziehen,
	# sonst sieht man nur die Wasserfläche und das Auto darunter verschwindet
	var lvl := water_level_at(race.me)
	var wet := false
	if not is_nan(lvl):
		var car_y: float = race.me.node.global_position.y + 0.6
		var cam3: Camera3D = race.cam
		var cy: float = cam3.global_position.y
		# Nur wenn das Auto deutlich unter Wasser ist; die Kamera bleibt dabei immer über dem Auto
		# (sonst landet sie bei flachem Wasser auf Fahrbahnhöhe und man sieht nur Boden)
		if car_y < lvl - 1.2 and cy > lvl - 0.4 and cy < lvl + 6.0:
			var gp: Vector3 = cam3.global_position
			gp.y = maxf(lvl - 0.45, car_y + 1.4) if car_y + 1.4 < lvl - 0.2 else cy
			race.cam.global_position = gp
		wet = race.cam.global_position.y < lvl
	if wet == _wet:
		return
	_wet = wet
	if wet:
		env_ref.fog_light_color = Color("1d5f6e") if not Stil.on() else Color("16a5bd")
		env_ref.fog_depth_begin = 2.0 if not Stil.on() else 2.0
		env_ref.fog_depth_end = 70.0 if not Stil.on() else 80.0
		env_ref.fog_density = 1.0
		env_ref.fog_sky_affect = 1.0
		if _bubbles == null:
			_bubbles = CPUParticles3D.new()
			_bubbles.amount = 90
			_bubbles.lifetime = 2.5
			_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			_bubbles.emission_box_extents = Vector3(9, 4, 9)
			_bubbles.direction = Vector3.UP
			_bubbles.spread = 15.0
			_bubbles.gravity = Vector3(0, 2.5, 0)
			_bubbles.initial_velocity_min = 0.5
			_bubbles.initial_velocity_max = 1.5
			var sm := SphereMesh.new()
			sm.radius = 0.06
			sm.height = 0.12
			_bubbles.mesh = sm
			var bm := StandardMaterial3D.new()
			bm.albedo_color = Color(0.85, 0.95, 1.0, 0.5)
			bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bm.emission_enabled = true
			bm.emission = Color(0.6, 0.9, 1.0)
			bm.emission_energy_multiplier = 0.4
			_bubbles.material_override = bm
			_bubbles.local_coords = false
			race.cam.add_child(_bubbles)
			_bubbles.position = Vector3(0, -1, -6)
		_bubbles.emitting = true
	else:
		env_ref.fog_light_color = _fog_dry.c
		env_ref.fog_depth_begin = _fog_dry.b
		env_ref.fog_depth_end = _fog_dry.e
		env_ref.fog_density = _fog_dry.d
		env_ref.fog_sky_affect = 0.0
		if _bubbles:
			_bubbles.emitting = false


## Treffer-Sound: laut beim eigenen Kart, leiser bei Gegnern in der Nähe
func impact(k, strength: float) -> void:
	if _impact_pool.is_empty() or race == null:
		return
	var d: float = (k.pos - race.me.pos).length()
	if d > 45.0:
		return
	var a := _impact_pool[_impact_i]
	_impact_i = (_impact_i + 1) % _impact_pool.size()
	a.volume_db = clampf(-4.0 + strength * 0.3, -14.0, 2.0) - d * 0.35
	a.pitch_scale = randf_range(0.85, 1.15)
	a.play()
