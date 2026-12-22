extends Node3D
## Test: Bauteile der Autobahn-Landschaft nebeneinander fotografieren.
## godot res://tests/land_kit.tscn -- --ziel=/tmp/land
func _ready() -> void:
	var ziel := "/tmp/land"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ziel="): ziel = a.substr(7)
	Game.gfx["shadows"] = 1
	var lay := {"id": "autobahn", "name": "Autobahn", "biome": "autobahn"}
	Stil.setup(lay, lay)
	Visuals.setup_environment(self, lay)
	var bo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	bo.mesh = pm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color("8fc455")
	bo.material_override = bm
	add_child(bo)
	var L := StilLand
	var reihen := {
		"a": [[L.halm(0), 1.6], [L.halm(1), 1.6], [L.halm(2), 1.6], [L.halm(3), 1.6], [L.halm(4), 1.6], [L.halm(5), 1.6], [L.halm(6), 1.6], [L.halm(7), 1.8], [L.sonnenblume(0), 1.4], [L.sonnenblume(1), 1.6]],
		"b": [[L.schaf(0), 2.0], [L.schaf(1), 2.0], [L.schaf(2), 1.6], [L.hund(), 1.8], [L.hase(), 1.4], [L.storch(0), 1.8], [L.storch(2), 1.8], [L.ente(0), 1.3], [L.ente(2), 1.2]],
		"c": [[L.baum(0), 7.0], [L.baum(1), 7.0], [L.baum(2), 7.0], [L.baum(3), 5.0], [L.baum(4), 5.0], [L.baum(5), 6.0], [L.baum(6), 6.0], [L.baum(7), 6.0]],
		"d": [[L.haus(0).mesh, 12.0], [L.haus(1).mesh, 14.0], [L.scheune(), 15.0], [L.silo(), 11.0], [L.muehle(), 14.0]],
		"e": [[L.auto(0), 6.0], [L.auto(1), 6.0], [L.auto(2), 6.0], [L.auto(3), 6.0], [L.auto(4), 6.0], [L.auto(5), 6.0], [L.auto(6), 6.0]],
		"f": [[L.bau(0), 4.0], [L.bau(2), 2.0], [L.bau(3), 5.0], [L.bau(4), 9.0], [L.bau(5), 6.0], [L.bau(6), 9.0], [L.bau(9), 8.0], [L.bau(10), 9.0]],
		"g": [[L.tankstelle(), 27.0], [L.diner(0), 20.0], [L.diner(1), 20.0], [L.totem(), 8.0]],
		"h": [[L.zug(0), 17.0], [L.zug(1), 17.0], [L.viaduktbogen(), 20.0], [L.werbetafel(0), 14.0]],
		"i": [[L.milan(), 5.0], [L.storch(1), 5.0], [L.falter(), 1.0], [L.traktor(), 9.0], [L.flieger(), 8.0]],
	}
	var cam := Camera3D.new()
	cam.fov = 40
	cam.far = 3000
	add_child(cam)
	cam.current = true
	var z := 0.0
	for k: String in reihen:
		var x := 0.0
		var hoch := 0.0
		for q: Array in reihen[k]:
			var m: Mesh = q[0]
			var ab := m.get_aabb()
			var y := maxf(0.0, -ab.position.y) if k in ["i", "h"] else 0.0
			var yaw := 0.6 if k in ["b", "e", "i"] else 0.0
			Stil.viele(self, m, [[Transform3D(Basis(Vector3.UP, yaw), Vector3(-x - float(q[1]) * 0.5, y, z)), Color(1, 0.93, 0.8, fposmod(x * 0.13, 1.0))]])
			hoch = maxf(hoch, y + ab.end.y)
			x += float(q[1])
			print(k, " Dreiecke ", (m.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3)
		var d := maxf(x * 0.5 / tan(deg_to_rad(33.0)), hoch * 1.6)
		cam.look_at_from_position(Vector3(-x * 0.5, hoch * 0.6 + d * 0.16, z - d * 1.02), Vector3(-x * 0.5, hoch * 0.42, z))
		for w in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%s.jpg" % [ziel, k], 0.92)
		z -= 0.0
		for c in get_children():
			if c is MultiMeshInstance3D: c.visible = false
	get_tree().quit()
