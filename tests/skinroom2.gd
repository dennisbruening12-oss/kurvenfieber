extends Node3D
## Prüfraum für die Muster 8..17 (direkt per Shader-Parameter, unabhängig von skins.gd)
const PATS := ["graffiti", "spritzer", "blitze", "punkte", "waben", "carbon", "verlauf", "tribal", "pixel", "wellen"]
const COLS := [["2a2d34", "ff4fa3"], ["eef1f4", "e5482f"], ["14213d", "f5c518"], ["e5482f", "eef1f4"], ["f5c518", "22252b"],
	["2b2d31", "5a5f66"], ["3d8bfd", "a35bff"], ["eef1f4", "111111"], ["2fbf71", "14213d"], ["1fd1c1", "eef1f4"]]
func _ready() -> void:
	Visuals.setup_environment(self, {})
	for i in PATS.size():
		var b := Node3D.new()
		add_child(b)
		b.position = Vector3((i % 5) * 5.0 - 10.0, 0, (i / 5) * 6.0 - 3.0)
		b.rotation.y = PI * 0.5 + 1.1
		Visuals._skin = {}
		Visuals.make_car(b, Color(COLS[i][0]), "shc_a01")
		for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var m := mi.get_surface_override_material(s)
				if m is ShaderMaterial:
					m.set_shader_parameter("pattern", Visuals.PATTERNS[PATS[i]])
					m.set_shader_parameter("color2", Color(COLS[i][1]))
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200, 200); g.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.35, 0.36, 0.38); g.material_override = gm; add_child(g)
	var cam := Camera3D.new(); add_child(cam)
	cam.fov = 50
	cam.position = Vector3(0, 6.0, 12.5); cam.look_at(Vector3(0, 0.3, 0.3))
	cam.current = true
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/skinroom2.png")
	get_tree().quit()
