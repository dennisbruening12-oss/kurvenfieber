extends Node
## Test: mehrere Strecken nacheinander in einer Sitzung. Materialien müssen zur jeweiligen Strecke passen.
## godot --headless res://tests/stil_wechsel.tscn -- --autopilot --bots=1 --mode=single
func _ready() -> void:
	var fehler := 0
	for tr: int in [7, 3, 2, 4, 1, 5, 6, 9, 8, 0, 7]:
		Game.track_sel = tr
		var race: Node = load("res://scenes/race.tscn").instantiate()
		add_child(race)
		await get_tree().process_frame
		var stil := 0
		var falsch := 0
		for m: MultiMeshInstance3D in race.find_children("*", "MultiMeshInstance3D", true, false):
			if not m.is_in_group("stil"):
				continue
			stil += 1
			var mat: ShaderMaterial = m.material_override if m.material_override != null else m.multimesh.mesh.surface_get_material(0)
			if mat.get_shader_parameter("nacht") == null:
				continue
			if (mat.get_shader_parameter("nacht") > 0.5) != Stil.nacht:
				falsch += 1
		var ok: bool = falsch == 0 and (stil > 0) == Stil.on()
		print("WECHSEL Strecke ", race.T.title, " Stil-Teile ", stil, " falsches Material ", falsch, " ", "OK" if ok else "FEHLER")
		fehler += 0 if ok else 1
		race.queue_free()
		await get_tree().process_frame
	print("WECHSEL Fehler: ", fehler)
	get_tree().quit(fehler)
