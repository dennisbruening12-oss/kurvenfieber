extends Node
## Test: mehrere Fotos einer Strecke in einem Lauf (Laden dauert, Fotos sind dann schnell).
## godot res://tests/stil_foto.tscn -- --track=3 --fotos="name:s,quer,hoch,voraus,blickhoch;..." --ziel=/tmp/f
##   s = Streckenmeter, quer = seitlich (m, + rechts), hoch = über Fahrbahn, voraus = Blickpunkt in m voraus, blickhoch = Blickpunkt über Fahrbahn
## oder "name:@x,y,z,tx,ty,tz" mit Weltkoordinaten. --karts stellt die Karts verteilt vor die Kamera.
var race: Node3D
func _ready() -> void:
	var fotos := ""
	var ziel := "/tmp/f"
	var karts := false
	var flut := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="): fotos = a.substr(8)
		if a.begins_with("--ziel="): ziel = a.substr(7)
		if a == "--karts": karts = true
		if a == "--flut": flut = true
	if OS.get_environment("GUT") == "":
		# schnelle Vorschau: teure Bildeffekte aus (Software-Rendering)
		for k in {"shadows": 1, "ssao": false, "ssr": false, "fog": false, "gi": false, "aa": "aus"}:
			Game.gfx[k] = {"shadows": 1, "ssao": false, "ssr": false, "fog": false, "gi": false, "aa": OS.get_environment("AA") if OS.get_environment("AA") != "" else "aus"}[k]
		Game.apply_video()
	var t0 := Time.get_ticks_msec()
	race = load("res://scenes/race.tscn").instantiate()
	add_child(race)
	print("GELADEN ", Time.get_ticks_msec() - t0, " ms")
	await get_tree().process_frame
	if race.obst != null:
		race.obst.update_nodes(0.0)      # Zug, Bus, Kran: sonst stehen sie im Bild am Nullpunkt der Karte
	race.set_process(false)
	if is_instance_valid(race.prime_node):   # Vorwärm-Teile vor der Kamera (im Spiel vom Ladebildschirm verdeckt)
		race.prime_node.free()
	race.set_physics_process(false)
	if is_instance_valid(race.get("prime_node")):
		race.prime_node.visible = false      # Vorwärm-Teile aus dem Laden
	var T: Track = race.T
	if flut:      # höchster Wasserstand
		for r in T.water_regions.size():
			var y: float = T.water_regions[r]["levels"].max()
			T.set_water_level(r, y)
			Scenery.set_water(race, r, y, 0.0)
		for r in race.flood:
			r["cur"] = r["target"]
	var cam := Camera3D.new()
	cam.far = 3000
	cam.fov = 70
	add_child(cam)
	cam.current = true
	for k in race.karts:
		for l in k.node.find_children("*", "Label3D", true, false):
			l.visible = false
	for n in race.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	for n in race.cam.get_children():      # Vorwärm-Modelle (warmup.gd) hängen vor der Kamera
		if n is Node3D:
			n.visible = false
	for f in fotos.split(";", false):
		var nm := f.get_slice(":", 0)
		var sp := f.get_slice(":", 1)
		if sp.begins_with("@"):
			var q := sp.substr(1).split_floats(",")
			cam.position = Vector3(q[0], q[1], q[2])
			cam.look_at(Vector3(q[3], q[4], q[5]))
		else:
			var q := sp.split_floats(",")
			var i := T.idx_at(fposmod(q[0], T.L))
			var j := T.idx_at(fposmod(q[0] + q[3], T.L))
			var p := T.P[i] + T.normal_at(i) * q[1]
			cam.position = Vector3(p.x, T.H[i] + q[2], p.y)
			cam.look_at(Vector3(T.P[j].x, T.H[j] + q[4], T.P[j].y))
			race.me.path = T
			race.me.ti = i
			if karts:
				for n in race.karts.size():
					var k = race.karts[n]
					var kk := T.idx_at(fposmod(q[0] + 9.0 + n * 5.5, T.L))
					var kp: Vector2 = T.P[kk] + T.normal_at(kk) * ([-2.4, 1.6, -0.6, 3.2][n % 4])
					k.node.global_position = Vector3(kp.x, T.H[kk] + T.JUMP[kk] + 0.05, kp.y)
					k.node.rotation = Vector3(0, -T.TA[kk], atan(T.slope(kk)))
					k.node.visible = true
		race.cam.global_transform = cam.global_transform
		for w in (4 if OS.get_environment("GUT") == "" else 10):
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(ziel + "_" + nm + ".jpg", 0.92)
		print("FOTO ", nm, " ", Time.get_ticks_msec() - t0, " Dreiecke ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " Aufrufe ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("SPEICHER MB: Puffer ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576, " Texturen ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, " statisch ", OS.get_static_memory_usage() / 1048576)
	get_tree().quit()
