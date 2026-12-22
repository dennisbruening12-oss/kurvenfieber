extends Node
## Prüft eine stilisierte Strecke: feste Körper oder Kulissenteile in der Fahrbahn (0,35 bis 4,2 m Höhe).
## Braucht ein Bild (xvfb), weil Godot ohne Bild die Lagen der MultiMeshes nicht kennt:
## xvfb-run godot --windowed --resolution 320x180 res://tests/stil_spur.tscn -- --track=N --weather=tag --bots=1
func _ready() -> void:
	var race: Node = load("res://scenes/race.tscn").instantiate()
	add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	var T: Track = race.T
	var D := Dressing.new()
	for k in ["race", "T"]:
		D.set(k, race.get(k))
	var n := 0
	for pth: Track in T.paths():
		for i in range(0, pth.N, 1):
			for lat: float in [-pth.hw + 0.6, 0.0, pth.hw - 0.6]:
				var q: Vector2 = pth.P[i] + pth.normal_at(i) * lat
				for sd: Dictionary in race.solids:
					var d: Vector2 = q - sd["c"]
					if absf(d.dot(sd["f"])) < sd["hl"] and absf(d.dot(sd["n"])) < sd["hw"] and pth.H[i] <= sd["y1"] and pth.H[i] + 1.4 >= sd["y0"]:
						n += 1
						print("SOLID s ", pth.SS[i], " lat ", lat, " pit ", pth.is_pit, " ", sd["c"], " ", sd["hl"], " ", sd["hw"])
	print("SPUR Körper ", race.solids.size(), " Treffer ", n)
	var tref := {}
	var gepr := 0
	for m in race.find_children("*", "MeshInstance3D", true, false) + race.find_children("*", "MultiMeshInstance3D", true, false):
		if not m.is_visible_in_tree() or not (m.is_in_group("stil") or m.is_in_group("dressing")):
			continue
		var mesh: Mesh = m.multimesh.mesh if m is MultiMeshInstance3D else m.mesh
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var st := maxi(1, v.size() / 260)
		var xs: Array = [Transform3D.IDENTITY]
		if m is MultiMeshInstance3D:
			xs = m.get_meta("xfs") if m.has_meta("xfs") else range(m.multimesh.instance_count).map(func(q: int) -> Transform3D: return m.multimesh.get_instance_transform(q))
		for t: Transform3D in xs:
			var g: Transform3D = m.global_transform * t
			gepr += 1
			for k in range(0, v.size(), st):
				var p: Vector3 = g * v[k]
				var q := Vector2(p.x, p.z)
				if D.road_clear(q) < -0.2:
					var z := T.nearest(q)
					var h: float = p.y - T.H[z[0]]
					if h > 0.35 and h < 4.2 and absf(T.lateral(q, z[0])) < 9.3:
						var key := "%s @%d,%d s%d lat%.1f h%.1f" % [str(v.size()) + " " + str(mesh.get_aabb().size), p.x, p.z, int(T.SS[z[0]]), T.lateral(q, z[0]), h]
						tref[key] = tref.get(key, 0) + 1
						break
	print("SPUR geprüft ", gepr, " Teile in der Fahrbahn: ", tref.size())
	for k in tref.keys().slice(0, 70):
		print("SPUR  ", k, " x", tref[k])
	get_tree().quit()
