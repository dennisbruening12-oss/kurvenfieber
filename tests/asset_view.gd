extends Node3D
## Nur Tests: Modell laden, Größe ausgeben, aus mehreren Blickwinkeln fotografieren.
## godot --path . res://tests/asset_view.tscn -- --model=res://... --shotpath=/tmp/a
func _ready() -> void:
	var path := ""
	var out := "/tmp/av"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--model="): path = a.substr(8)
		if a.begins_with("--shotpath="): out = a.substr(11)
	var n: Node3D = (load(path) as PackedScene).instantiate()
	add_child(n)
	var aabb := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		aabb = b if first else aabb.merge(b)
		first = false
	print("AABB ", aabb, " meshes ", n.find_children("*", "MeshInstance3D", true, false).size())
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.1,0.1,0.12)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = e
	add_child(we)
	var c := aabb.get_center()
	var o := OmniLight3D.new(); o.position = c + Vector3(0, aabb.size.y*0.3, 0); o.omni_range = aabb.size.length(); o.light_energy = 2.0; add_child(o)
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.fov = 70
	var views := [Vector3(0.45,0.0,0.45), Vector3(-0.45,0.0,0.45), Vector3(0.45,0.0,-0.45), Vector3(-0.45, 0.0, -0.45)]
	for i in views.size():
		var p: Vector3 = c + Vector3(views[i].x*aabb.size.x, -aabb.size.y*0.25, views[i].z*aabb.size.z)
		cam.position = p
		cam.look_at(c + Vector3(0, -aabb.size.y*0.2, 0) - (p - c) * 0.1 * 0 + (c - p).normalized()*0.0 , Vector3.UP)
		cam.look_at(Vector3(c.x - (p.x - c.x), p.y - 0.3, c.z - (p.z - c.z)), Vector3.UP)
		for f in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [out, i])
	get_tree().quit()
