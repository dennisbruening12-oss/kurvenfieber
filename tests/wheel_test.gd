extends Node3D
## Prüft an allen Fahrzeugen: nur die Vorderräder lenken, und zwar in Kurvenrichtung; alle Räder drehen sich.
## Aufruf: godot --path . res://tests/wheel_test.tscn [-- <foto.png>]   (Exitcode 1 bei Fehler; Foto zeigt den Allrounder in einer Linkskurve)

class FakeKart:
	var node: Node3D
	var sp := 15.0


class FakeRace extends Node:
	var karts: Array = []


func _ready() -> void:
	var race := FakeRace.new()
	var vis := Visuals.new()
	add_child(race)
	add_child(vis)
	vis.set_process(false)   # erst nach add_child, sonst schaltet Godot es wieder ein
	vis.race = race
	for i in Vehicles.LIST.size():
		var v: Dictionary = Vehicles.LIST[i]
		var k := FakeKart.new()
		k.node = Node3D.new()
		add_child(k.node)
		k.node.position = Vector3((i / 4) * 6.5, 0, (i % 4) * 4.0)
		Visuals.make_car(k.node, Color(v.color), v.model)
		race.karts.append(k)
	vis._collect_wheels()
	# Linkskurve: Gierwinkel wächst
	for n in 60:
		for k in race.karts:
			k.node.rotation.y += 1.2 / 60.0
		vis._spin_wheels(1.0 / 60.0)
	var bad := 0
	for i in race.karts.size():
		var k: FakeKart = race.karts[i]
		var d: Dictionary = vis._wheels.get(k, {})
		var ok := not d.is_empty()
		var front := 0
		for w: Node3D in d.get("w", []):
			var ahead: bool = Visuals._rel(w, k.node).origin.x > 0.3
			front += int(ahead)
			ok = ok and (w.rotation.y > 0.1 if ahead else absf(w.rotation.y) < 0.001)
			ok = ok and absf(w.rotation.x) > 0.001
		ok = ok and front == (1 if Vehicles.LIST[i].type == "motorrad" else 2)
		print("RAD ", Vehicles.LIST[i].name, " ", "OK" if ok else "FEHLER", " vorn=", front, " von ", d.get("w", []).size())
		bad += int(not ok)
	print("ERGEBNIS ", "OK" if bad == 0 else "%d FEHLER" % bad)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		await _foto(race, args[0])
	get_tree().quit(1 if bad > 0 else 0)


func _foto(race: FakeRace, path: String) -> void:
	for k in race.karts:
		k.node.rotation.y = 0.0
	Visuals.setup_environment(self, {})
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.46, 0.48)
	g.material_override = gm
	add_child(g)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40
	cam.position = Vector3(4.6, 2.6, -6.0)
	cam.look_at(Vector3(0.0, 0.4, 0.0))
	cam.current = true
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
