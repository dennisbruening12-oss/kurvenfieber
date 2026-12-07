extends Node3D
## Test: alle Hindernis-Modelle nebeneinander
func _ready() -> void:
	Visuals.setup_environment(self, {"time_of_day": "tag"})
	var kinds := ["zug", "tram", "bus", "kran", "welle", "felsbrocken", "schranke"]
	var z := 0.0
	for k in kinds:
		var n: Node3D = load("res://assets/obstacles/%s.tscn" % k).instantiate()
		n.position = Vector3(0, 0, z)
		add_child(n)
		z += 12.0
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(400, 400); g.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.35, 0.36, 0.38); g.material_override = gm; add_child(g)
	var cam := Camera3D.new(); add_child(cam)
	cam.position = Vector3(45, 30, 36); cam.look_at(Vector3(0, 2, 36))
	cam.current = true
	for n in find_children("*", "WorldEnvironment", true, false):
		n.environment.fog_enabled = false
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/obst.png")
	get_tree().quit()
