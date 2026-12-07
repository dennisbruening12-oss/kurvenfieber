class_name Ceremony
extends Node3D
## Siegerehrung als Gameshow: eigene Bühne über der Strecke, die besten 3 fahren nacheinander aufs Podest
## (Platz 3, 2, dann Trommelwirbel und Sieger), Kommentator auf Deutsch mit Untertiteln.
## Grafik-Teil kann liefern (alles optional, sonst Platzhalter):
##   res://scenes/podium.tscn  mit Marker3D "P1", "P2", "P3" (Fahrzeugplätze) und optional "CamWide", "CamWin"
##   res://assets/voice/<schlüssel>.ogg  Sprecher, Schlüssel siehe LINES und name_<fahrer>
##   res://assets/music/podium.ogg  Musik, res://assets/sfx/drumroll.ogg, res://assets/sfx/fanfare.ogg

signal finished

const STAGE := Vector3(0, 400, 0)   # Bühne weit über der Strecke
const PODIUM_SCENE := "res://scenes/podium.tscn"
const VOICE_DIR := "res://assets/voice/"

## Kommentator-Texte. {name}, {title} werden ersetzt. Mehrere Varianten, eine wird zufällig gewählt.
const LINES := {
	"intro": ["Meine Damen und Herren, willkommen zur Siegerehrung: {title}!", "Was für ein Rennen! Applaus für alle Fahrer, jetzt wird gefeiert: {title}!"],
	"platz3": ["Auf Platz drei: {name}!", "Bronze geht an {name}!"],
	"platz2": ["Platz zwei, ganz knapp dran: {name}!", "Silber für {name}!"],
	"trommel": ["Und jetzt der Moment, auf den alle warten. Der Sieger ist ...", "Trommelwirbel bitte ... der Sieger heißt ..."],
	"sieger": ["{name}! Herzlichen Glückwunsch!", "{name}! Was für eine Fahrt!"],
	"neuling_sieg": ["{name} macht es! Unglaublich!", "{name} gewinnt! Velaria steht kopf!"],
	"neuling_podest": ["Und auch {name} steht auf dem Podest. Stark!"],
	"neuling_raus": ["{name} hat es diesmal nicht aufs Podest geschafft. Beim nächsten Mal!"],
}

var race
var order: Array = []      # Kart-Indizes, Platz 1 zuerst
var title := ""
var t := 0.0
var cam: Camera3D
var spots: Array[Vector3] = []   # Fahrzeugplätze P1, P2, P3 (Weltkoordinaten)
var cars: Array[Node3D] = []
var cam_wide := Vector3.ZERO
var cam_win := Vector3.ZERO
var ui: CanvasLayer
var sub_p: PanelContainer
var sub_l: Label
var big_l: Label
var hint_l: Label
var confetti: Array[CPUParticles3D] = []
var events: Array = []      # [zeit, Callable]
var ev_i := 0
var done := false
var voice: AudioStreamPlayer
var sfx: AudioStreamPlayer
var music: AudioStreamPlayer
var rng := RandomNumberGenerator.new()
var lights: Array[SpotLight3D] = []
var show_len := 14.5


func _init(r, ord: Array, ttl: String) -> void:
	race = r
	order = ord
	title = ttl


func _ready() -> void:
	rng.randomize()
	cam = race.cam
	_build_stage()
	_build_ui()
	voice = AudioStreamPlayer.new()
	voice.bus = Visuals.bus("Sprecher")
	add_child(voice)
	voice.finished.connect(_voice_next)
	sfx = AudioStreamPlayer.new()
	sfx.bus = Visuals.bus("Effekte")
	add_child(sfx)
	music = AudioStreamPlayer.new()
	music.volume_db = -6.0
	music.bus = Visuals.bus("Musik")
	add_child(music)
	_play(music, "res://assets/music/podium.ogg")
	var n := mini(3, order.size())
	var me_place: int = order.find(0) + 1
	_at(0.2, func(): _say("intro"))
	if n >= 3:
		_at(3.2, func(): _reveal(2))
	if n >= 2:
		_at(5.8, func(): _reveal(1))
	_at(8.4, func():
		_say("trommel")
		_play(sfx, "res://assets/sfx/drumroll.ogg", false))
	_at(10.6, func(): _reveal(0))
	_at(13.2, func():
		if order.size() > 1:
			if me_place == 1:
				_say("neuling_sieg", Game.player_name(), false)
			elif me_place <= 3:
				_say("neuling_podest", Game.player_name(), false)
			else:
				_say("neuling_raus", Game.player_name(), false))
	show_len = 16.5


func _at(tm: float, cb: Callable) -> void:
	events.append([tm, cb])


# ---------- Bühne ----------
func _build_stage() -> void:
	position = STAGE
	var podium_ok := false
	if ResourceLoader.exists(PODIUM_SCENE):
		var sc: PackedScene = load(PODIUM_SCENE)
		if sc != null:
			var pod := sc.instantiate()
			add_child(pod)
			# Hintergrund: Bild der Strecke (bei Cup-Ende die letzte Strecke des Cups)
			var tid: int = int(race.get("track_id")) if race.get("track_id") != null else -1
			var ip := "res://assets/ui/tracks/%d.jpg" % tid
			if tid >= 0 and ResourceLoader.exists(ip) and pod.has_method("set_screen_image"):
				pod.set_screen_image(load(ip))
			for i in 3:
				var m := pod.find_child("P%d" % (i + 1), true, false)
				if m is Node3D:
					spots.append((m as Node3D).position)
			var cw := pod.find_child("CamWide", true, false)
			cam_wide = (cw as Node3D).position if cw is Node3D else Vector3.ZERO
			var cwin := pod.find_child("CamWin", true, false)
			cam_win = (cwin as Node3D).position if cwin is Node3D else Vector3.ZERO
			podium_ok = spots.size() == 3
	if not podium_ok:
		spots.clear()
		_placeholder_stage()
	if cam_wide == Vector3.ZERO:
		cam_wide = Vector3(0, 7.5, 24)
	if cam_win == Vector3.ZERO:
		cam_win = spots[0] + Vector3(0, 2.2, 8.5)
	# Scheinwerfer auf die Plätze
	for i in 3:
		var sl := SpotLight3D.new()
		sl.position = spots[i] + Vector3(0, 12, 6)
		sl.light_energy = 0.0
		sl.spot_range = 30.0
		sl.spot_angle = 16.0
		sl.light_color = [Color("ffe7a0"), Color("dfe8ff"), Color("ffcf9e")][i]
		add_child(sl)
		sl.look_at_from_position(sl.position + STAGE, spots[i] + STAGE)
		lights.append(sl)
	# Fahrzeuge (zunächst unsichtbar unter der Bühne)
	for i in mini(3, order.size()):
		var k = race.karts[order[i]]
		var root := Node3D.new()
		var body := Node3D.new()
		root.add_child(body)
		if not Visuals.make_car(body, k.col, Vehicles.LIST[k.veh]["model"]):
			body.add_child(_box(Vector3(2.6, 0.8, 1.4), k.col, Vector3(0, 0.5, 0)))
		root.position = spots[i] + Vector3(0, -3.0, 0)
		root.rotation.y = PI / 2.0 + [0.0, 0.35, -0.35][i]
		root.visible = false
		add_child(root)
		cars.append(root)
	# Konfetti über dem Siegerplatz
	for c in 2:
		var p := CPUParticles3D.new()
		p.position = spots[0] + Vector3(-3.0 + c * 6.0, 9.0, 0)
		p.amount = 160
		p.lifetime = 4.0
		p.emitting = false
		p.one_shot = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(4, 0.5, 3)
		p.direction = Vector3(0, -1, 0)
		p.spread = 40.0
		p.gravity = Vector3(0, -2.5, 0)
		p.initial_velocity_min = 0.5
		p.initial_velocity_max = 2.0
		p.angular_velocity_min = -360.0
		p.angular_velocity_max = 360.0
		var q := QuadMesh.new()
		q.size = Vector2(0.14, 0.22)
		p.mesh = q
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		p.material_override = m
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
		gr.colors = PackedColorArray([Game.YEL, Game.RED, Color("2f7de5"), Game.GRN, Color.WHITE])
		p.color_initial_ramp = gr
		add_child(p)
		confetti.append(p)


func _placeholder_stage() -> void:
	# Bühnenboden, Podest 1-2-3, Leinwand mit Titel, Zuschauerränge als Lichterpunkte
	add_child(_box(Vector3(46, 0.6, 30), Color("1a1f2b"), Vector3(0, -0.3, 0)))
	add_child(_box(Vector3(44, 0.05, 1.2), Game.YEL, Vector3(0, 0.03, 5.5), 2.0))
	var heights := [2.4, 1.6, 1.0]
	var xs := [0.0, -6.2, 6.2]
	var cols := [Color("d9a520"), Color("b9c2cc"), Color("b8763f")]
	for i in 3:
		var h: float = heights[i]
		add_child(_box(Vector3(5.6, h, 5.0), cols[i], Vector3(xs[i], h * 0.5, 0)))
		add_child(_box(Vector3(5.8, 0.12, 5.2), Color.WHITE, Vector3(xs[i], h, 0), 0.6))
		var num := Label3D.new()
		num.text = str(i + 1)
		num.font_size = 260
		num.outline_size = 24
		num.modulate = Color.WHITE
		num.position = Vector3(xs[i], h * 0.5, 2.55)
		add_child(num)
		spots.append(Vector3(xs[i], h + 0.06, 0))
	var screen := _box(Vector3(34, 10, 0.4), Color("0b0f18"), Vector3(0, 9.0, -14), 0.0)
	add_child(screen)
	var tl := Label3D.new()
	tl.text = "SIEGEREHRUNG\n" + title.to_upper()
	tl.font_size = 160
	tl.outline_size = 14
	tl.modulate = Game.YEL
	tl.position = Vector3(0, 10.5, -13.7)
	add_child(tl)
	# Publikum: Reihen aus leuchtenden Punkten (Handylichter)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sp := SphereMesh.new()
	sp.radius = 0.16
	sp.height = 0.32
	mm.mesh = sp
	mm.instance_count = 900
	for j in 900:
		var row := j / 90
		var side := -1.0 if (j % 2) == 0 else 1.0
		var x := side * (14.0 + row * 1.6)
		var z := -12.0 + float(j % 90) / 90.0 * 30.0
		mm.set_instance_transform(j, Transform3D(Basis(), Vector3(x, 1.0 + row * 1.1 + rng.randf() * 0.3, z)))
		mm.set_instance_color(j, Color.from_hsv(rng.randf(), 0.35, 1.0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var crowd_m := StandardMaterial3D.new()
	crowd_m.vertex_color_use_as_albedo = true
	crowd_m.emission_enabled = true
	crowd_m.emission = Color(1, 1, 1)
	crowd_m.emission_energy_multiplier = 1.5
	crowd_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmi.material_override = crowd_m
	add_child(mmi)
	for side in [-1.0, 1.0]:
		var stand := _box(Vector3(12, 6, 32), Color("141821"), Vector3(side * 20.0, 2.5, 3.0))
		stand.rotation.z = side * 0.45
		add_child(stand)


func _box(sz: Vector3, c: Color, p: Vector3, emis: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.45
	m.metallic = 0.2
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emis
	mi.material_override = m
	mi.position = p
	return mi


# ---------- Einblendungen ----------
func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	big_l = Game.label("", 96, Game.YEL, 12)
	big_l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	big_l.offset_top = 90
	big_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big_l.pivot_offset = Vector2(960, 60)
	root.add_child(big_l)
	sub_p = PanelContainer.new()
	var st := Game.sb(Color(0.02, 0.03, 0.05, 0.82), 6, 0, Color.TRANSPARENT, 20.0)
	st.skew = Vector2(0.18, 0)
	sub_p.add_theme_stylebox_override("panel", st)
	sub_p.anchor_left = 0.5
	sub_p.anchor_right = 0.5
	sub_p.anchor_top = 1.0
	sub_p.anchor_bottom = 1.0
	sub_p.offset_left = -600
	sub_p.offset_right = 600
	sub_p.offset_top = -210
	sub_p.offset_bottom = -90
	sub_p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new()
	sub_p.add_child(v)
	v.add_child(Game.label("KOMMENTATOR", 20, Game.RED, 0))
	sub_l = Game.label("", 34, Color.WHITE, 0)
	sub_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(sub_l)
	sub_p.visible = false
	root.add_child(sub_p)
	hint_l = Game.label("Kreuz / Leertaste: Weiter", 22, Color(1, 1, 1, 0.55), 0)
	hint_l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint_l.offset_left = -360
	hint_l.offset_top = -50
	root.add_child(hint_l)


func _line(key: String, nm: String = "") -> String:
	var arr: Array = LINES[key]
	var s: String = arr[rng.randi() % arr.size()]
	if ResourceLoader.exists(VOICE_DIR + key + ".ogg") or ResourceLoader.exists(VOICE_DIR + key + ".mp3"):
		s = arr[0]   # Aufnahme gibt es nur für die erste Variante
	return s.replace("{name}", nm).replace("{title}", title)


func _say(key: String, nm: String = "", say_name: bool = true) -> void:
	var txt := _line(key, nm)
	sub_l.text = txt
	sub_l.visible_ratio = 0.0
	sub_p.visible = true
	var tw := create_tween()
	tw.tween_property(sub_l, "visible_ratio", 1.0, minf(1.6, txt.length() * 0.03))
	_sub_until = Time.get_ticks_msec() / 1000.0 + 0.8 + txt.length() * 0.045
	# Sprecher: Satz und Name als eigene Aufnahmen nacheinander (beim Sieger erst der Name)
	var line_f := VOICE_DIR + key + ".ogg"
	var name_f := ""
	if nm != "" and say_name:
		# eigener Name: keine Aufnahme -> Sprecher sagt "unser Neuling" (name_spieler), Untertitel zeigt den Namen
		var nk := "spieler" if nm == Game.player_name() else nm.to_lower()
		name_f = VOICE_DIR + "name_" + nk + ".ogg"
		# gewählter Titel ("unser Drift-König"), sobald es die Aufnahme titel_<key> gibt
		if nk == "spieler":
			var tf := VOICE_DIR + "titel_" + str(Game.profile.get("title", "neuling")) + ".ogg"
			if ResourceLoader.exists(tf) or ResourceLoader.exists(tf.get_basename() + ".mp3"):
				name_f = tf
	_voice_q = [name_f, line_f] if key == "sieger" else [line_f, name_f]
	_voice_next()


var _voice_q: Array = []
var hold_t := 0.0
var _sub_until := 0.0


## Ohne Aufnahme: Untertitel eine Lesezeit lang stehen lassen
func sub_tw_running() -> bool:
	return Time.get_ticks_msec() / 1000.0 < _sub_until


func _voice_next() -> void:
	while not _voice_q.is_empty():
		var f: String = _voice_q.pop_front()
		if f != "" and _play(voice, f, false):
			return


func _play(p: AudioStreamPlayer, path: String, loop: bool = true) -> bool:
	if not ResourceLoader.exists(path) and path.ends_with(".ogg"):
		path = path.get_basename() + ".mp3"   # Sprecher/Musik von idea.ai als MP3
	if not ResourceLoader.exists(path):
		return false
	var s = load(path)
	if s == null:
		return false
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = loop
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = loop
	p.stream = s
	p.play()
	return true


func _reveal(place: int) -> void:
	var k = race.karts[order[place]]
	var car: Node3D = cars[place]
	car.visible = true
	var tw := create_tween()
	tw.tween_property(car, "position", spots[place], 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var sl: SpotLight3D = lights[place]
	var tw2 := create_tween()
	tw2.tween_property(sl, "light_energy", 14.0 if place == 0 else 9.0, 0.4)
	big_l.text = ["SIEGER: ", "PLATZ 2: ", "PLATZ 3: "][place] + (Game.player_name() if k == race.me else k.nick).to_upper()
	big_l.add_theme_color_override("font_color", [Game.YEL, Color("dfe6ee"), Color("e0a070")][place])
	big_l.scale = Vector2(1.6, 1.6)
	big_l.modulate.a = 0.0
	var tw3 := create_tween().set_parallel(true)
	tw3.tween_property(big_l, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw3.tween_property(big_l, "modulate:a", 1.0, 0.25)
	_say(["sieger", "platz2", "platz3"][place], Game.player_name() if k == race.me else k.nick)
	if place == 0:
		for c in confetti:
			c.emitting = true
		_play(music, "res://assets/sfx/fanfare.ogg", false)
		if k == race.me:
			Game.rumble(0.5, 0.8, 0.6)


# ---------- Kamera ----------
func _process(delta: float) -> void:
	if done:
		return
	var dt := minf(delta, 1.0 / 20.0)
	# Sprecher ausreden lassen: vor dem nächsten Ereignis warten, bis der Satz zu Ende ist
	var talking := voice.playing or not _voice_q.is_empty() or sub_tw_running()
	if talking and ev_i < events.size() and t + dt >= float(events[ev_i][0]):
		dt = maxf(0.0, float(events[ev_i][0]) - 0.001 - t)
		hold_t += delta
	t += dt
	while ev_i < events.size() and t >= events[ev_i][0]:
		events[ev_i][1].call()
		ev_i += 1
	var pos: Vector3
	var look: Vector3
	if t < 3.0:
		# langsamer Kranschwenk über die Bühne
		var u := t / 3.0
		pos = Vector3(lerpf(-18.0, 0.0, u), lerpf(16.0, 7.5, u), lerpf(30.0, 24.0, u))
		look = Vector3(0, 2.0, 0)
	elif t < 10.4:
		# pro Platz kurz heranfahren
		var place := 2 if t < 5.8 else (1 if t < 8.4 else -1)
		if place >= 0 and place < cars.size():
			var sp: Vector3 = spots[place]
			var u2 := clampf((t - (3.2 if place == 2 else 5.8)) / 2.6, 0.0, 1.0)
			pos = sp + Vector3(lerpf(-5.0, 5.0, u2), 2.6, 9.5)
			look = sp + Vector3(0, 0.8, 0)
		else:
			pos = cam_wide + Vector3(sin(t * 0.3) * 3.0, 0, 0)
			look = Vector3(0, 2.0, 0)
	else:
		# Sieger: Kamera kreist langsam, dann weite Totale
		var u3 := t - 10.4
		var ang := u3 * 0.35
		var base: Vector3 = spots[0] if spots.size() > 0 else Vector3.ZERO
		pos = base + Vector3(sin(ang) * 9.0, 2.8 + u3 * 0.35, cos(ang) * 9.0)
		look = base + Vector3(0, 1.0, 0)
	cam.global_position = STAGE + pos
	cam.look_at(STAGE + look)
	cam.fov = 60.0
	var skip := Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("item")
	if (t > show_len and not talking) or (skip and t > 0.8) or hold_t > 25.0:
		_finish()


func _finish() -> void:
	if done:
		return
	done = true
	# übersprungene Plätze trotzdem zeigen
	while ev_i < events.size():
		events[ev_i][1].call()
		ev_i += 1
	sub_p.visible = false
	hint_l.visible = false
	big_l.text = ""
	finished.emit()
