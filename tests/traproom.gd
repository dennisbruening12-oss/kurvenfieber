extends Node3D
## Test: Fallen stehend und umgefallen, Boost-Panel, Geschenkbox
func _ready() -> void:
	Visuals.setup_environment(self, {"time_of_day": "tag"})
	var kinds := ["geruest", "baum", "container_stapel", "werbetafel"]
	for i in kinds.size():
		for down in 2:
			var n: Node3D = load("res://assets/obstacles/trap_%s.tscn" % kinds[i]).instantiate()
			n.position = Vector3(i * 11.0, 0, down * 16.0)
			add_child(n)
			if down == 1:
				n.trigger()
	for i in 3:
		var p: Node3D = load("res://assets/props/boostpad.tscn").instantiate()
		p.position = Vector3(i * 4.0, 0, 30)
		add_child(p)
		var g: Node3D = load("res://assets/props/giftbox.tscn").instantiate()
		g.position = Vector3(16 + i * 2.0, 1.0, 30)
		add_child(g)
	for i in 2:
		var x: Node3D = load("res://assets/props/%s.tscn" % ["nagelband", "nebel"][i]).instantiate()
		x.position = Vector3(26 + i * 8.0, 0, 30)
		add_child(x)
	var gr := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(400, 400); gr.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.3, 0.31, 0.33); gr.material_override = gm; add_child(gr)
	var cam := Camera3D.new(); add_child(cam)
	cam.position = Vector3(16, 16, 52); cam.look_at(Vector3(16, 1, 14))
	cam.current = true
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/traps.png")
	get_tree().quit()
