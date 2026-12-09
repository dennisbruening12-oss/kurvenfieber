extends Node3D
## Test: Abzweig-Hindernisse (Kisten/Fässer) und Looping-Effekte allein rendern (--shotpath=)
func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("9db3c8")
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
	for q in 2:
		var r := Node3D.new()
		r.position = Vector3(-3.0 + q * 6.0, 0, 0)
		add_child(r)
		BranchBlock.build(r, "kisten" if q == 0 else "fass", 2.0, 2.6, 7 + q)
	WarpFx._flame_post(self, Vector3(-4, 0, -8), false, true)
	WarpFx._flame_post(self, Vector3(4, 0, -8), false, true)
	WarpFx._sparks(self, Vector3(0, 9, -14))
	WarpFx._fireworks(self, Vector3(0, 6, -40), Vector3.RIGHT, 4.0)
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 3.5, 8), Vector3(0, 3, -10))
	cam.current = true
	await get_tree().create_timer(3.0).timeout
	var path := "/tmp/fx.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shotpath="):
			path = a.substr(11)
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
