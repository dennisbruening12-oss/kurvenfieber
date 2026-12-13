extends Node
## Test: Luftbild einer Strecke. Argumente wie race.tscn (--track=N ...) plus --aerial=pfad.png [--view=0..3]
var race: Node3D
func _ready() -> void:
	var out := "/tmp/aerial.png"
	var view := 0
	var at := -1.0
	var back := 30.0
	var up := 9.0
	var xz := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--aerial="): out = a.substr(9)
		if a.begins_with("--view="): view = int(a.substr(7))
		if a.begins_with("--at="): at = float(a.substr(5))
		if a.begins_with("--back="): back = float(a.substr(7))
		if a.begins_with("--up="): up = float(a.substr(5))
		if a.begins_with("--xz="): xz = a.substr(5)
	race = load("res://scenes/race.tscn").instantiate()
	add_child(race)
	await get_tree().create_timer(1.5).timeout
	var T: Track = race.T
	var bb := T.bounds()
	var c := bb.get_center()
	var cam := Camera3D.new()
	cam.far = 5000
	add_child(cam)
	var sz := maxf(bb.size.x, bb.size.y)
	if at >= 0.0:
		view = -1
		# Blick auf einen Streckenpunkt (Anteil der Runde), Kamera dahinter
		var i0 := T.idx_at(at * T.L)
		var ib := T.idx_at(fposmod(at * T.L - back, T.L))
		var p0 := T.P[i0]
		var pb := T.P[ib]
		cam.position = Vector3(pb.x, T.H[ib] + up, pb.y)
		cam.look_at(Vector3(p0.x, T.H[i0], p0.y))
	if xz != "":
		# --xz=x,z,höhe: schräg von Süden auf einen Weltpunkt
		view = -1
		var q := xz.split(",")
		var tx := q[0].to_float()
		var tz := q[1].to_float()
		var hh := q[2].to_float() if q.size() > 2 else 60.0
		cam.position = Vector3(tx, hh, tz + hh * 0.6)
		cam.look_at(Vector3(tx, 0, tz))
	match view:
		-1:
			pass
		0: # schräg von Süden über alles
			cam.position = Vector3(c.x, sz * 0.55, bb.end.y + sz * 0.45)
			cam.look_at(Vector3(c.x, 0, c.y))
		_: # Verfolgerblick hoch über einem Streckenpunkt
			var i := int(T.N * (view - 1) / 6.0) % T.N
			while T.TUNNEL[i]:
				i = (i + 20) % T.N
			var p := T.P[i]
			var f := Vector2(cos(T.TA[i]), sin(T.TA[i]))
			var e := p - f * 35.0
			cam.position = Vector3(e.x, T.H[i] + 16.0, e.y)
			cam.look_at(Vector3(p.x + f.x * 30.0, T.H[i], p.y + f.y * 30.0))
	cam.current = true
	for n in race.find_children("*", "WorldEnvironment", true, false):
		n.environment.fog_enabled = false
	for n in race.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("AERIAL ", out)
	get_tree().quit()
