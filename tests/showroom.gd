extends Node3D
func _ready() -> void:
	Visuals.setup_environment(self, {})
	var ids := []
	for i in range(1, 11): ids.append("shc_a%02d" % i)
	for i in range(1, 6): ids.append("shc_b%02d" % i)
	var cols := [Color("e5482f"), Color("2f7de5"), Color("f5c518"), Color("2fbf71"), Color("19c3c9"), Color("8a8f96"), Color("ff8a1f"), Color("ffffff"), Color("111111"), Color("9b4de0")]
	for i in ids.size():
		var b := Node3D.new()
		add_child(b)
		b.position = Vector3((i % 5) * 6.0, 0, (i / 5) * 7.0)
		b.rotation.y = 0.6
		Visuals.make_car(b, cols[i % cols.size()], ids[i])
		var l := Label3D.new(); l.text = ids[i]; l.position = Vector3(0, 2.2, 0); l.font_size = 64; b.add_child(l)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200, 200); g.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.35, 0.36, 0.38); g.material_override = gm; add_child(g)
	var cam := Camera3D.new(); add_child(cam)
	cam.position = Vector3(12, 14, 30); cam.look_at(Vector3(12, 0, 7))
	cam.current = true
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/showroom.png")
	get_tree().quit()
