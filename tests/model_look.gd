extends Node3D
## Test: Modelle nebeneinander rendern. -- --models=a.glb,b.glb --out=/tmp/x.png
func _ready() -> void:
	var models: PackedStringArray = []
	var out := "/tmp/models.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--models="): models = a.split("=")[1].split(",")
		elif a.begins_with("--out="): out = a.split("=")[1]
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.1, 0.11, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.65, 0.75)
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.glow_enabled = true
	env.environment = e
	add_child(env)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-40, 30, 0)
	add_child(l)
	var x := 0.0
	for m in models:
		var inst: Node3D = (load("res://assets/menu/loot/" + m) as PackedScene).instantiate()
		add_child(inst)
		var bb := AABB()
		var first := true
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			var b := mi.global_transform * mi.get_aabb()
			bb = b if first else bb.merge(b)
			first = false
		var s := 1.4 / maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
		inst.scale = Vector3.ONE * s
		inst.position = Vector3(x, 0, 0) - bb.get_center() * s
		for ap: AnimationPlayer in inst.find_children("*", "AnimationPlayer", true, false):
			var an: String = ap.get_animation_list()[0]
			for a2 in ap.get_animation_list():
				if "open" in a2.to_lower(): an = a2
			ap.play(an)
			ap.seek(ap.get_animation(an).length * float(OS.get_environment("SEEK") if OS.get_environment("SEEK") != "" else "0"), true)
			ap.pause()
			print("len ", ap.get_animation(an).length)
		print(m, " size ", bb.size, " anims ", inst.find_children("*", "AnimationPlayer", true, false).map(func(a): return a.get_animation_list()))
		x += 2.0
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3((x - 2.0) * 0.5, 1.6, 4.8)
	cam.look_at(Vector3((x - 2.0) * 0.5, 0, 0))
	cam.fov = 60
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
