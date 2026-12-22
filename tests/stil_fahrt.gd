extends Node
## Test: Fahrbarkeit einer Strecke. Prüft feste Körper auf der Fahrspur und lässt alle Karts per KI fahren.
## godot --headless --path . res://tests/stil_fahrt.tscn -- --track=0 --autopilot --bots=7 --mode=single [--sek=150]
## Meldet je Kart Runden, Stürze und Stellen, an denen es länger als 2 s steht (außerhalb der Box).
func _ready() -> void:
	var sek := 150.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sek="):
			sek = a.substr(6).to_float()
	Game.quali = false
	var race: Node = load("res://scenes/race.tscn").instantiate()
	add_child(race)
	await get_tree().process_frame
	var d := Dressing.new()
	d.race = race
	d.T = race.T
	d._solid_check()
	Engine.time_scale = 6.0
	Engine.max_physics_steps_per_frame = 64
	var t := 0.0
	var steht := {}
	var sturz := {}
	var orte := {}
	while t < sek:
		await get_tree().physics_frame
		if race.state != "race":
			if race.state in ["loading", "preview", "count"]:
				continue
			break
		t += get_physics_process_delta_time()
		for k in race.karts:
			var st: float = steht.get(k.i, 0.0)
			st = st + get_physics_process_delta_time() if k.sp < 2.0 and not k.in_pit and not k.done else 0.0
			if st > 2.0:
				print("FAHRT steht Kart ", k.i, " s=", int(k.s), " Ort ", k.pos)
				st = -4.0
			steht[k.i] = st
			if k.falls > int(sturz.get(k.i, 0)):
				print("FAHRT Sturz Kart ", k.i, " s=", int(orte.get(k.i, [0])[0]), " Ort ", orte.get(k.i, [0, 0])[1], " Weg ", orte.get(k.i, [0, 0, ""])[2])
			sturz[k.i] = k.falls
			if k.fall <= 0.0:
				orte[k.i] = [k.s, k.pos, "Strecke" if k.path == race.T else "Abkürzung/Box"]
	for k in race.karts:
		print("FAHRT Kart ", k.i, " Runde ", k.lap, " s=", int(k.s), " Stürze ", k.falls, " Boxenstopps ", k.stops, " Abkürzungen ", k.branches)
	print("FAHRT Ende nach ", int(t), " s, Zustand ", race.state)
	get_tree().quit()
