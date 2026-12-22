extends Node3D
## Test: alle Teile des Stil-Baukastens nebeneinander fotografieren.
## godot res://tests/stil_kit.tscn -- --art=kueste|stadt_nacht --ziel=/tmp/kit
func _ready() -> void:
	var art := "kueste"
	var ziel := "/tmp/kit"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--art="): art = a.substr(6)
		if a.begins_with("--ziel="): ziel = a.substr(7)
	Game.gfx["shadows"] = 1
	var lay := {"id": "kueste" if art == "kueste" else "innenstadt", "night": art != "kueste", "name": "Küste" if art == "kueste" else "Innenstadt", "biome": art, "tod": "tag" if art == "kueste" else "nacht"}
	Stil.setup(lay, lay)
	print("STIL an: ", Stil.on(), " ", Stil.art)
	Visuals.setup_environment(self, lay)
	var bo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(600, 600)
	bo.mesh = pm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color("d9c39a") if art == "kueste" else Color("3a3666")
	bo.material_override = bm
	add_child(bo)
	var rng := RandomNumberGenerator.new()
	var pal := Stil.palette("wand")
	var x := 0.0
	# Reihe 1 Häuser
	var n := StilHaus.KUESTE_N if art == "kueste" else StilHaus.STADT_N
	for v in n:
		var h: Dictionary = StilHaus.kueste(v) if art == "kueste" else StilHaus.stadt(v)
		var c := pal[v % pal.size()]
		Stil.viele(self, h.mesh, [[Transform3D(Basis.IDENTITY, Vector3(x + h.w * 0.5, 0, 0)), Color(c.r, c.g, c.b, (v % 8 + 0.5) / 8.0)]], null, true, 0.0)
		print("Haus ", v, " ", h.w, "x", h.h, " Dreiecke ", _tri(h.mesh))
		x += h.w
	var br := x
	x = 0.0
	if art == "kueste":
		var ki: Dictionary = StilHaus.kirche()
		_put(ki.mesh, Vector3(-16, 0, 6))
	else:
		for v in StilHaus.TURM_N:
			var t: Dictionary = StilHaus.turm(v)
			_put(t.mesh, Vector3(v * 26.0, 0, 60))
	x = 0.0
	var teile := []
	for v in 3: teile.append(["palme%d" % v, StilNatur.palme(v), 7.0])
	for v in 3: teile.append(["baum%d" % v, StilNatur.baum(v), 5.0])
	for v in 4: teile.append(["busch%d" % v, StilNatur.busch(v), 3.0])
	for v in 2: teile.append(["ros%d" % v, StilNatur.rosette(v), 2.5])
	for v in 4: teile.append(["fels%d" % v, StilNatur.fels(v), 4.0])
	teile.append(["laterne", StilNatur.laterne(art != "kueste"), 3.0])
	for t in teile:
		_put(t[1], Vector3(x, 0, -16))
		print(t[0], " Dreiecke ", _tri(t[1]))
		x += t[2]
	x = 0.0
	teile = [["schirm", StilNatur.schirm(), 4.5]]
	for v in 6: teile.append(["kram%d" % v, StilNatur.strandkram(v), 5.0])
	for v in 6: teile.append(["kor%d" % v, StilNatur.koralle(v), 3.0])
	for t in teile:
		_put(t[1], Vector3(x, 0, -26))
		print(t[0], " Dreiecke ", _tri(t[1]))
		x += t[2]
	x = 0.0
	for t in [["moewe", StilNatur.moewe(), 3.0, 1, 2.0], ["fisch0", StilNatur.fisch(0), 2.0, 2, 1.0], ["fisch1", StilNatur.fisch(1), 2.0, 2, 1.0], ["krabbe", StilNatur.krabbe(), 2.0, 3, 0.0], ["delfin", StilNatur.delfin(), 4.0, 4, 1.0], ["qualle", StilNatur.qualle(), 3.0, 8, 1.5], ["f0", StilNatur.figur(0), 1.2, 6, 0.0], ["f1", StilNatur.figur(1), 1.2, 6, 0.0], ["f2", StilNatur.figur(2), 1.2, 6, 0.0], ["f3", StilNatur.figur(3), 4.0, 6, 0.0], ["boot1", StilNatur.boot(1), 7.0, 5, 0.6], ["boot2", StilNatur.boot(2), 7.0, 5, 0.6], ["boot0", StilNatur.boot(0), 7.0, 5, 0.6]]:
		Stil.viele(self, t[1], [[Transform3D(Basis.IDENTITY, Vector3(x, t[4], -35)), Color(0.3, 0.0, 1.0, 0.4)]], Stil.leben_mat(t[3]), true, 0.0)
		print(t[0], " Dreiecke ", _tri(t[1]))
		x += t[2]
	_put(StilNatur.leuchtturm(), Vector3(-30, 0, 10))
	_put(StilNatur.wimpel(24.0, art != "kueste"), Vector3(30, 7, -5))
	_put(StilNatur.ruine(0), Vector3(60, 0, -26))
	_put(StilNatur.ruine(1), Vector3(66, 0, -26))
	_put(StilNatur.ruine(2), Vector3(85, 0, -20))
	var cam := Camera3D.new()
	cam.fov = 60
	cam.far = 3000
	add_child(cam)
	cam.current = true
	var k := 0
	for q: Array in [[Vector3(18, 6, -30), Vector3(18, 6, 0), "a"], [Vector3(br - 22, 6, -30), Vector3(br - 22, 6, 0), "b"], [Vector3(-10, 14, -48), Vector3(25, 2, 5), "c"], [Vector3(14, 3.5, -34), Vector3(14, 1.5, -20), "d"], [Vector3(38, 3.5, -34), Vector3(38, 1.5, -20), "e"], [Vector3(6, 1.8, -42), Vector3(7, 1.0, -35), "f"], [Vector3(26, 4, -52), Vector3(30, 2, -35), "g"], [Vector3(60, 12, -60), Vector3(65, 25, 40), "h"]]:
		cam.look_at_from_position(q[0], q[1])
		for w in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%s.jpg" % [ziel, q[2]], 0.92)
		print("FOTO ", q[2], " ", Time.get_ticks_msec())
	get_tree().quit()


func _tri(m: Mesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		n += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
	return n


func _put(m: Mesh, p: Vector3) -> void:
	Stil.viele(self, m, [[Transform3D(Basis.IDENTITY, p), Color(1, 0.95, 0.85, 0.3)]], null, true, 0.0)
