extends Node3D
## Test: zeigt alle Teile eines Bausatzes in einem Raster (Argumente: Bausatz Bildpfad [Präfix])
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var k: String = a[0] if a.size() > 0 else "road"
	var out: String = a[1] if a.size() > 1 else "/tmp/kit.png"
	var pre: String = a[2] if a.size() > 2 else ""
	Visuals.setup_environment(self, {})
	var nm := Props.names(k, pre)
	print("KIT ", k, " ", nm.size(), " Teile")
	var cols := int(ceil(sqrt(nm.size())))
	var cell := 0.0
	if a.size() > 3: cell = 0.0
	for n in nm:
		var s := Props.size(k, n)
		cell = maxf(cell, maxf(s.x, s.z))
	cell = minf(cell * 1.1, 40.0)
	var maxh := 0.0
	for i in nm.size():
		var mi := Props.one(self, k, nm[i], Transform3D(Basis(), Vector3((i % cols) * cell, 0, (i / cols) * cell)))
		var s := Props.size(k, nm[i])
		maxh = maxf(maxh, s.y)
		var l := Label3D.new(); l.text = nm[i]; l.position = mi.position + Vector3(0, s.y + 0.5, 0); l.pixel_size = cell * 0.0006; l.font_size = 48; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; add_child(l)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(2000, 2000); g.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.35, 0.36, 0.38); g.material_override = gm; add_child(g)
	var cam := Camera3D.new(); add_child(cam)
	var c := Vector3((cols - 1) * cell * 0.5, 0, (cols - 1) * cell * 0.5)
	cam.far = 4000
	cam.position = c + Vector3(0, cols * cell * 0.55 + maxh * 0.5, cols * cell * 1.0)
	cam.look_at(c + Vector3(0, maxh * 0.2, 0))
	cam.current = true
	for n in find_children("*", "WorldEnvironment", true, false):
		n.environment.fog_enabled = false
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
