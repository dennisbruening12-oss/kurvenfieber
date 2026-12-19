class_name Thumbs
extends Node
## Vorschaubilder von Fahrzeugen (mit Skin) für Kacheln: ein unsichtbares SubViewport rendert
## nacheinander je ein Auto und speichert das Bild. Bis das Bild fertig ist, zeigt die Kachel
## einen Farbverlauf. Ergebnisse bleiben für die ganze Sitzung im Speicher.

static var cache := {}       # key -> Texture2D
var queue: Array = []        # [{key, veh, skin, cbs}]
var vp: SubViewport
var pivot: Node3D
var busy := false
var size_px := Vector2i(384, 256)


func _ready() -> void:
	vp = SubViewport.new()
	vp.size = size_px
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var w := Node3D.new()
	vp.add_child(w)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.6, 0.7)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	# Spiegelungen aus einem Himmel (sonst sind Chrom-Lacke im Bild schwarz), Hintergrund bleibt durchsichtig
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("6f8fb8")
	sm.sky_horizon_color = Color("e8d8c8")
	sm.ground_bottom_color = Color("2a2d33")
	sm.ground_horizon_color = Color("8a8f96")
	sky.sky_material = sm
	e.sky = sky
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.glow_enabled = true
	e.glow_intensity = 0.6
	env.environment = e
	w.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, 35, 0)
	key.light_energy = 1.6
	w.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 200, 0)
	rim.light_energy = 1.2
	rim.light_color = Color("ffb37a")
	w.add_child(rim)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, -80, 0)
	fill.light_energy = 0.6
	fill.light_color = Color("9fd4ff")
	w.add_child(fill)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(4.6, 2.3, 5.4)
	w.add_child(cam)
	cam.look_at(Vector3(0, 0.45, 0))
	cam.current = true
	pivot = Node3D.new()
	pivot.rotation_degrees.y = 0.0
	w.add_child(pivot)


static func key_of(veh: int, skin: Dictionary) -> String:
	return "%d|%s|%s|%s" % [veh, skin.get("lack", ""), skin.get("reifen", ""), skin.get("spur", "")]


## Bild holen: sofort aus dem Speicher, sonst cb(tex) später
func request(veh: int, skin: Dictionary, cb: Callable) -> void:
	var k := key_of(veh, skin)
	if cache.has(k):
		cb.call(cache[k])
		return
	for q in queue:
		if q["key"] == k:
			q["cbs"].append(cb)
			return
	queue.append({"key": k, "veh": veh, "skin": skin, "cbs": [cb]})
	if not busy:
		_run()


func _run() -> void:
	busy = true
	while not queue.is_empty():
		var q: Dictionary = queue.pop_front()
		for ch in pivot.get_children():
			pivot.remove_child(ch)
			ch.queue_free()
		var body := Node3D.new()
		pivot.add_child(body)
		var v: Dictionary = Vehicles.LIST[clampi(int(q["veh"]), 0, Vehicles.LIST.size() - 1)]
		var paint := Skins.color_of(str(q["skin"].get("lack", "lack_gelb")))
		Visuals.make_car(body, paint, v["model"], q["skin"])
		# Motorrad steht schmaler: etwas größer zeigen
		if v.get("type", "") == "motorrad":
			body.scale = Vector3.ONE * 1.25
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		var img := vp.get_texture().get_image()
		var tex := ImageTexture.create_from_image(img)
		cache[q["key"]] = tex
		for cb in q["cbs"]:
			if cb.is_valid():
				cb.call(tex)
	busy = false
