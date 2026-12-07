extends Node3D
## Nahaufnahme aus Verfolgerperspektive: links Standard-LOD, rechts volle Detailstufe
func _ready() -> void:
	Visuals.setup_environment(self, {})
	var id: String = OS.get_environment("CAR") if OS.get_environment("CAR") != "" else "shc_a01"
	for i in 2:
		var b := Node3D.new()
		add_child(b)
		b.position = Vector3(0, 0, -2.6 + i * 5.2)
		b.rotation.y = PI * 0.5 + 0.35
		Visuals.make_car(b, Color("f5c518"), id)
		if i == 0:
			for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
				mi.lod_bias = 1.0
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200, 200); g.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.35, 0.36, 0.38); g.material_override = gm; add_child(g)
	var cam := Camera3D.new(); add_child(cam)
	cam.fov = 70
	cam.position = Vector3(0, 2.6, 9.5); cam.look_at(Vector3(0, 0.6, 0))
	cam.current = true
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/carclose.png")
	get_tree().quit()
