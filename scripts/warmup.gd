class_name Warmup
extends Node
## Gegen Ruckler beim ersten Anzeigen (Dennis 20.12.: "jedes Element, das zum ersten Mal lädt, laggt",
## egal ob Strecke, Garage oder Autos; danach läuft es flüssig).
## Läuft ab Spielstart unsichtbar im Hintergrund, während Intro und Menü laufen:
##  1. lädt Fahrzeugmodelle, Lootbox-Kisten, Texturen, Shader und Strecken-Bausätze in Hintergrund-Threads
##     (Godot bereitet beim Laden im Thread auch die Grafik-Pipelines der Modelle vor),
##  2. zeigt alle Fahrzeuge, Reifen-Skins und Boost-Spuren je einmal in einem unsichtbaren Fenster
##     (SubViewport mit denselben Grafik-Einstellungen), damit ihre Shader übersetzt sind,
##     bevor Garage, Shop oder Rennen sie brauchen.
## Stört nichts: fehlt eine Datei, wird sie übersprungen; wer schneller ist (z. B. die Garage), lädt selbst.
## Abschalten (nur Tests): Umgebungsvariable KF_NOWARM=1.

## Strecken-Bausätze in dieser Reihenfolge (häufig gebrauchte zuerst). Die großen Hochhaus-Pakete (mob_*)
## nur für die Hauptstadt bleiben weg: sie würden viel Grafikspeicher belegen, auch wenn nie gefahren wird.
const KITS := ["road", "rail", "race", "street", "pine", "maple", "city", "euro", "towers", "port"]
const MAX_LOADS := 3           # so viele Dateien gleichzeitig im Hintergrund laden
const PRIME_EVERY := 2         # alle n Bilder ein neues Teil ins unsichtbare Fenster
const PRIME_KEEP := 4          # so viele Teile gleichzeitig im Fenster (jedes wird mehrere Bilder gezeigt)

static var _inst: Warmup
static var _keep := {}         # geladene Ressourcen festhalten, damit sie im Cache bleiben

var _queue: Array[String] = []          # Pfade, die noch geladen werden
var _loading: Array[String] = []
var _cars := {}                          # Pfad -> [car_id, ...] (für Visuals._car_scenes)
var _kits: Array[String] = []
var _kit_task := -1
var _kit_cur := ""
var _kit_result := {}
var _prime: Array[Callable] = []
var _prime_live: Array[Node] = []
var _vp: SubViewport
var _stage: Node3D
var _frame := 0
var _t0 := 0


## Einmal beim Spielstart (Game._ready). Nicht auf Server/headless und nicht bei Testläufen mit Foto.
static func start(tree: SceneTree) -> void:
	if _inst != null or DisplayServer.get_name() == "headless" or OS.get_environment("KF_NOWARM") != "":
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot") or a == "--server" or a.begins_with("--autotest"):
			return
	_inst = Warmup.new()
	_inst.name = "Warmup"
	_inst.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(_inst)


static func running() -> bool:
	return _inst != null and is_instance_valid(_inst)


func _ready() -> void:
	_t0 = Time.get_ticks_msec()
	# 1) Fahrzeuge zuerst (Garage/Fahrerwahl kommen direkt nach dem Intro)
	var ids: Array[String] = []
	for v in Vehicles.LIST:
		ids.append(str(v["model"]))
	for i in range(1, 6):
		ids.append("shc_b%02d" % i)   # Verkehrsautos
	ids.append("shc_a01")
	for id in ids:
		var p := str(Visuals.car_def(id).get("path", ""))
		if p == "" or not ResourceLoader.exists(p):
			continue
		if not _cars.has(p):
			_cars[p] = []
			_queue.append(p)
		_cars[p].append(id)
	# 2) Lootbox-Kisten, Strecken-Teile, Shader, Texturen
	for dir in ["res://assets/menu/loot/", "res://assets/props/"]:
		for f in _files(dir, ["glb", "tscn"]):
			if dir.ends_with("props/") and f.ends_with(".glb"):
				continue   # Bausätze kommen über Props (siehe unten)
			_queue.append(dir + f)
	for dir in ["res://shaders/", "res://shaders/stil/"]:   # stil/: neuer stilisierter Look (22.12.)
		for f in _files(dir, ["gdshader"]):
			_queue.append(dir + f)
	for f in _files("res://assets/textures/", ["png", "jpg", "webp"]):
		_queue.append("res://assets/textures/" + f)
	if ResourceLoader.exists(Scenery.ROCK_PATH):
		_queue.append(Scenery.ROCK_PATH)
	# 3) Bausätze (aufwendig: laden + aufbereiten) nacheinander in einem Hintergrund-Thread
	for k in KITS:
		if Props.has_kit(k):
			_kits.append(k)


## Dateien eines Ordners (im Export liegen sie als .import/.remap vor)
static func _files(dir: String, exts: Array) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		f = f.trim_suffix(".import").trim_suffix(".remap")
		if f.get_extension().to_lower() in exts and not out.has(f) and ResourceLoader.exists(dir + f):
			out.append(f)
	return out


func _process(_dt: float) -> void:
	_frame += 1
	if _racing():
		return   # während des Rennens nichts tun (keine Konkurrenz um Rechenzeit); der Ladebildschirm zählt nicht
	_step_loads()
	_step_kits()
	_step_prime()
	if _queue.is_empty() and _loading.is_empty() and _kits.is_empty() and _kit_task < 0 \
			and _prime.is_empty() and _prime_live.is_empty() and _vp != null:
		print("Warmup fertig nach %.1f s" % ((Time.get_ticks_msec() - _t0) / 1000.0))
		_inst = null
		queue_free()


func _racing() -> bool:
	var sc := get_tree().current_scene
	if sc == null or sc.scene_file_path != "res://scenes/race.tscn":
		return false
	return str(sc.get("state")) != "loading"


func _step_loads() -> void:
	while _loading.size() < MAX_LOADS and not _queue.is_empty():
		var p: String = _queue.pop_front()
		if _keep.has(p):
			continue
		if ResourceLoader.load_threaded_request(p) == OK:
			_loading.append(p)
	for p in _loading.duplicate():
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_loading.erase(p)
		if st != ResourceLoader.THREAD_LOAD_LOADED:
			continue
		var res := ResourceLoader.load_threaded_get(p)
		_keep[p] = res
		if _cars.has(p) and res is PackedScene:
			for id in _cars[p]:
				if not Visuals._car_scenes.has(id):
					Visuals._car_scenes[id] = res
	# alle Fahrzeuge geladen -> unsichtbares Fenster aufbauen und Shader vorbereiten
	if _vp == null and not _cars.keys().any(func(p): return not _keep.has(p)):
		_build_stage()


func _step_kits() -> void:
	if _kit_task >= 0:
		if not WorkerThreadPool.is_task_completed(_kit_task):
			return
		WorkerThreadPool.wait_for_task_completion(_kit_task)
		_kit_task = -1
		Props.store(_kit_cur, _kit_result)
		print_verbose("Warmup: Bausatz %s fertig (%.1f s)" % [_kit_cur, (Time.get_ticks_msec() - _t0) / 1000.0])
		_kit_result = {}
	# erst wenn die Fahrzeuge da sind (die braucht das Menü zuerst)
	if _kits.is_empty() or _vp == null:
		return
	_kit_cur = _kits.pop_front()
	if Props.is_cached(_kit_cur):
		return
	var k := _kit_cur
	_kit_task = WorkerThreadPool.add_task(func() -> void: _kit_result = Props.build_kit(k), false, "Warmup " + k)


# ---------- unsichtbares Fenster: Modelle und Effekte je einmal zeichnen ----------
func _build_stage() -> void:
	print_verbose("Warmup: Fahrzeuge geladen (%.1f s)" % ((Time.get_ticks_msec() - _t0) / 1000.0))
	var main := get_viewport()
	_vp = SubViewport.new()
	_vp.size = Vector2i(320, 180)
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# gleiche Kantenglättung/Skalierung wie das Spielfenster, sonst entstehen andere Pipeline-Varianten
	_vp.msaa_3d = main.msaa_3d
	_vp.use_taa = main.use_taa
	_vp.screen_space_aa = main.screen_space_aa
	_vp.scaling_3d_mode = main.scaling_3d_mode
	_vp.positional_shadow_atlas_size = maxi(256, main.positional_shadow_atlas_size)
	add_child(_vp)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.08)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = Visuals.q("glow") != false
	env.ssr_enabled = Visuals.q("ssr") != false
	env.ssao_enabled = Visuals.q("ssao") != false
	if Visuals.q("fog") != false:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.01
	var we := WorldEnvironment.new()
	we.environment = env
	_stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.rotation = Vector3(-0.8, 0.6, 0)
	_stage.add_child(sun)
	var omni := OmniLight3D.new()   # Punktlicht mit Schatten (Laternen, Raketen)
	omni.shadow_enabled = true
	omni.omni_range = 8.0
	omni.position = Vector3(1.5, 2.5, 1.5)
	_stage.add_child(omni)
	var probe := ReflectionProbe.new()   # Strecken haben Reflexionssonden
	probe.size = Vector3(12, 6, 12)
	_stage.add_child(probe)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.2, 6.5)
	cam.rotation.x = -0.25
	cam.fov = 60.0
	_stage.add_child(cam)
	cam.current = true
	# Liste der Teile: jedes Fahrzeug, jeder Reifen-Skin, jede Boost-Spur
	for i in Vehicles.LIST.size():
		var v: Dictionary = Vehicles.LIST[i]
		_prime.append(_prime_car.bind(str(v["model"]), Color(str(v.get("color", "f5c518"))), Skins.START_EQUIPPED.duplicate()))
	for id in Skins.of_kind("reifen"):
		_prime.append(_prime_car.bind("shc_a01", Color("f5c518"), {"lack": "lack_gelb", "reifen": str(id), "spur": "spur_standard"}))
	for id in Skins.of_kind("spur"):
		_prime.append(_prime_flame.bind(str(id)))
	for f in _files("res://assets/menu/loot/", ["glb"]):
		_prime.append(_prime_scene.bind("res://assets/menu/loot/" + f))
	for f in _files("res://assets/props/", ["tscn"]):
		_prime.append(_prime_scene.bind("res://assets/props/" + f))


func _step_prime() -> void:
	if _vp == null or _frame % PRIME_EVERY != 0:
		return
	if _prime_live.size() >= PRIME_KEEP or (_prime.is_empty() and not _prime_live.is_empty()):
		var old: Node = _prime_live.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	if _prime.is_empty():
		return
	var c: Callable = _prime.pop_front()
	var n: Node3D = c.call()
	if n != null:
		_stage.add_child(n)
		_prime_live.append(n)


func _prime_car(model: String, col: Color, skin: Dictionary) -> Node3D:
	var body := Node3D.new()
	if not Visuals.make_car(body, col, model, skin):
		body.free()
		return null
	return body


func _prime_flame(spur_id: String) -> Node3D:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.0
	cyl.bottom_radius = 0.32
	cyl.height = 1.2
	var flame := MeshInstance3D.new()
	flame.mesh = cyl
	flame.rotation.z = PI / 2.0
	flame.position = Vector3(-1.0, 0.5, 0)
	Visuals.style_flame(flame, spur_id)
	for p: CPUParticles3D in flame.find_children("*", "CPUParticles3D", true, false):
		p.emitting = true
	return flame


func _prime_scene(path: String) -> Node3D:
	var ps := _keep.get(path) as PackedScene
	if ps == null:
		return null
	return ps.instantiate() as Node3D
