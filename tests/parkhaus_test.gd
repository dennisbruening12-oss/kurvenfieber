extends Node3D
## Test: Parkhaus und Tribüne allein rendern (--shotpath=)
func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("8fb4d8")
	e.ambient_light_color = Color(0.7, 0.7, 0.75)
	e.ambient_light_energy = 0.8
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 300)
	g.mesh = pm
	add_child(g)
	Parkhaus.build(self, Transform3D(Basis(), Vector3(0, 0, 0)), Vector2(64, 30), 3, rng)
	Grandstand.build(self, Transform3D(Basis(), Vector3(0, 0, 40)), 40.0, 8, rng)
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(55, 30, -45), Vector3(0, 4, 10))
	cam.current = true
	await get_tree().create_timer(1.0).timeout
	var path := "/tmp/ph.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shotpath="):
			path = a.substr(11)
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
