extends Node3D
## Test: alle Bauteile der Strecke Hafen fotografieren.
## godot res://tests/stil_kit_hafen.tscn -- --ziel=/tmp/kit [--nur=a,b]
func _ready() -> void:
	var ziel := "/tmp/kit"
	var nur := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ziel="): ziel = a.substr(7)
		if a.begins_with("--nur="): nur = a.substr(6)
	Game.gfx["shadows"] = 1
	var lay := {"id": "hafen", "name": "Hafen", "biome": "hafen", "tod": "tag"}
	Stil.setup(lay, lay)
	Visuals.setup_environment(self, lay)
	var bo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1600, 1600)
	bo.mesh = pm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color("c9c2b6")
	bo.material_override = bm
	add_child(bo)
	var pal := Stil.palette("wand")
	# Reihe a: Tiere
	var x := 0.0
	for t: Array in [[StilHafen.robbe(0), 5, 2.6], [StilHafen.robbe(1), 5, 2.6], [StilHafen.robbe(2), 5, 2.4], [StilHafen.pelikan(), 7, 1.8], [StilHafen.moewe_sitzt(), 7, 1.6], [StilHafen.pelikan_flug(), 0, 3.0]]:
		_t(t[0], Vector3(x, 0.0 if t[1] != 0 else 1.0, 0), t[1] if t[1] != 0 else 7)
		x += t[2]
	_t(StilHafen.wal(), Vector3(6, 3, 14), 0)
	# Reihe b: Kram, Container
	x = 0.0
	for v in 14:
		_t(StilHafen.kram(v), Vector3(x, 0, 100), 0)
		x += [2.5, 3, 3, 3, 6, 4, 4, 5, 6.5, 4, 2.5, 3.5, 9, 9][v]
	x = 0.0
	for v in 8:
		_t(StilHafen.container(v), Vector3(x + 4, 0, 112), 0, v / 8.0 + 0.05)
		x += 13.5 if v < 5 else 11.0
	_t(StilHafen.boje(0), Vector3(-3, 0.5, 100), 0)
	# c: Häuser
	x = 0.0
	for v in StilHafen.SPEICHER_N:
		var h := StilHafen.speicher(v)
		_h(h, x + h.w * 0.5, 200, pal[v])
		x += h.w
	var bunt := ["ffd9a8", "8fc7d9", "ff9c8a", "ffe08f", "fff1da", "9fd3b0", "f2a7b8"]
	for v in StilHafen.GIEBEL_N:
		var h := StilHafen.giebel(v)
		_h(h, x + h.w * 0.5, 200, Color(bunt[v]))
		x += h.w
	# d: Großes
	_t(StilHafen.bruecke(false), Vector3(0, 0, 400), 0, 0.05)
	_t(StilHafen.katze(true), Vector3(0, 32, 415), 0, 0.2)
	_t(StilHafen.bruecke(true), Vector3(32, 0, 400), 0, 0.2)
	_t(StilHafen.portal(24), Vector3(70, 0, 400), 0, 0.4)
	_t(StilHafen.werftkran(), Vector3(125, 0, 400), 0)
	_t(StilHafen.kranlast(), Vector3(125, 0, 400), 0)
	_t(StilHafen.zug(), Vector3(125, 0, 385), 0)
	_t(StilHafen.wagen(), Vector3(75, 0, 385), 0, 0.3)
	_t(StilHafen.tank(0), Vector3(185, 0, 400), 0)
	_t(StilHafen.tank(1), Vector3(212, 0, 400), 0)
	# e: Schiffe
	_t(StilHafen.kreuzfahrer(), Vector3(0, 0, 700), 0)
	_t(StilHafen.frachter(0), Vector3(-10, 0, 660), 0)
	_t(StilHafen.windjammer(), Vector3(80, 0, 650), 0)
	_t(StilHafen.schlepper(), Vector3(70, 0, 625), 0)
	_t(StilHafen.fontaene(), Vector3(70, 0, 625), 10)
	# f: Wahrzeichen
	_t(StilHafen.wellenhaus(), Vector3(0, 0, 1000), 0)
	_t(StilHafen.radgestell(), Vector3(80, 0, 1000), 0)
	_t(StilHafen.rad(), Vector3(80, StilHafen.RAD_R + 5.0, 1000), 1)
	for k in 16:
		Stil.viele(self, StilHafen.gondel(), [[Transform3D(Basis.IDENTITY, Vector3(80, StilHafen.RAD_R + 5.0, 1000)), Color(k / 16.0, StilHafen.RAD_R, 0.1, k / 8.0)]], KulisseHafen.mat(2), true, 0.0)
	_t(StilHafen.windmast(), Vector3(130, 0, 1020), 0)
	_t(StilHafen.rotor(), Vector3(130, 62.6, 1016), 1)
	var cam := Camera3D.new()
	cam.fov = 55
	cam.far = 3000
	add_child(cam)
	cam.current = true
	for q: Array in [["a", Vector3(4.5, 2.4, -8), Vector3(5.5, 0.8, 0)], ["a2", Vector3(9, 2.0, -3.6), Vector3(9, 0.8, 0)], ["b", Vector3(14, 6, 84), Vector3(16, 1.5, 104)], ["b2", Vector3(42, 6, 84), Vector3(42, 1.5, 104)], ["c", Vector3(28, 11, 160), Vector3(28, 9, 200)], ["c2", Vector3(82, 8, 172), Vector3(82, 7, 200)], ["d", Vector3(20, 14, 480), Vector3(30, 22, 400)], ["d2", Vector3(140, 14, 330), Vector3(140, 12, 400)], ["e", Vector3(70, 26, 560), Vector3(10, 14, 690)], ["f", Vector3(60, 14, 890), Vector3(50, 26, 1000)]]:
		if nur != "" and not q[0] in nur.split(","):
			continue
		cam.look_at_from_position(q[1], q[2])
		for w in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%s.jpg" % [ziel, q[0]], 0.92)
		print("FOTO ", q[0], " ", Time.get_ticks_msec())
	get_tree().quit()


func _t(m: Mesh, p: Vector3, a: int, farbe := 0.3) -> void:
	var n := 0
	for s in m.get_surface_count():
		n += m.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
	print("TEIL ", p, " Dreiecke ", n)
	Stil.viele(self, m, [[Transform3D(Basis.IDENTITY, p), Color(0.1, 0.0, 1.0, farbe)]], KulisseHafen.mat(a) if a > 0 else null, true, 0.0)


func _h(h: Dictionary, x: float, z: float, c: Color) -> void:
	Stil.viele(self, h.mesh, [[Transform3D(Basis.IDENTITY, Vector3(x, 0, z)), Color(c.r, c.g, c.b, fposmod(x * 0.13, 1.0))]], null, true, 0.0)
