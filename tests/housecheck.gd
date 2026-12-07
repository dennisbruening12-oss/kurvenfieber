extends Node
## Prüft: steht ein Dressing-Gebäude (Haus, Turm, Container) auf einer Fahrbahn? Druckt Treffer je Strecke.
## Aufruf: godot --headless --path . res://tests/housecheck.tscn -- --track=N
func _ready() -> void:
	var race = load("res://scenes/race.tscn").instantiate()
	add_child(race)
	await get_tree().process_frame
	await get_tree().process_frame
	var pts: Array = []   # [Vector2 Punkt, halbe Breite]
	for p: Track in race.T.paths():
		for i in p.N:
			pts.append([p.P[i], Track.HW])
	var hits := 0
	var total := 0
	var worst := {}
	for mmi in race.find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = mmi.multimesh
		if mm == null or mm.mesh == null:
			continue
		var bb := mm.mesh.get_aabb()
		if bb.size.y < 1.2 or maxf(bb.size.x, bb.size.z) < 1.0:
			continue   # Laternen, Leitplanken usw.
		if not mmi.has_meta("xfs"):
			continue
		for n in mm.instance_count:
			var xf: Transform3D = mmi.global_transform * (mmi.get_meta("xfs")[n] as Transform3D)
			total += 1
			var deepest := 0.0
			for fx in [0.1, 0.3, 0.5, 0.7, 0.9]:
				for fz in [0.1, 0.3, 0.5, 0.7, 0.9]:
					var lp := bb.position + Vector3(bb.size.x * fx, 0.5, bb.size.z * fz)
					var wp: Vector3 = xf * lp
					var q := Vector2(wp.x, wp.z)
					for e in pts:
						var d: float = q.distance_to(e[0])
						if d < e[1] + 0.5:
							deepest = maxf(deepest, e[1] - d)
			if deepest > 0.0:
				hits += 1
				var key := str(mm.mesh.resource_name)
				worst[key] = maxf(worst.get(key, 0.0), deepest)
	# Einzelne MeshInstances (Platzhalter, Tunnel usw.)
	var singles := {}
	for mi: MeshInstance3D in race.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var bb2 := mi.get_aabb()
		if bb2.size.y < 3.0 or bb2.size.x > 150.0 or bb2.size.z > 150.0:
			continue
		var gx := mi.global_transform
		var lp2 := bb2.get_center()
		var wp2: Vector3 = gx * Vector3(lp2.x, bb2.position.y + 1.0, lp2.z)
		if wp2.y > 40.0:
			continue
		var q2 := Vector2(wp2.x, wp2.z)
		for e in pts:
			if q2.distance_to(e[0]) < 5.0 and absf(wp2.y - 0.0) < 300.0:
				var nm2 := str(mi.get_parent().name) + "/" + str(mi.name)
				singles[nm2] = singles.get(nm2, 0) + 1
				break
	print("SINGLES ", singles)
	print("HOUSECHECK track=", race.T.name if "name" in race.T else "?", " gebaeude=", total, " auf_fahrbahn=", hits, " ", worst)
	get_tree().quit()
