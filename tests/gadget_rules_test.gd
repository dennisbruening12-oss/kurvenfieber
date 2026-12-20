extends Node
## Logiktest Gadget-Regeln (Feedback 20.12.), headless:
## godot --headless --path . res://tests/gadget_rules_test.tscn
## Doppelbox nimmt zwei Boxen gleichzeitig, Heckschild/Spiegel/Köder nicht doppelt, Erster nie Jagdrakete.

var fails := 0


func ok(cond: bool, what: String) -> void:
	print(("OK    " if cond else "FEHLER ") + what)
	if not cond:
		fails += 1


func _ready() -> void:
	Game.mode = "single"
	var race = load("res://scenes/race.tscn").instantiate()
	add_child(race)
	# warten, bis das Rennen läuft (Countdown)
	var waited := 0.0
	while waited < 30.0 and race.state != "race":
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	ok(race.state == "race", "Rennen läuft")
	race.phase = "race"   # Test: Qualifying überspringen, Gadgets an
	var ord: Array = race.rank_order()
	var lead = ord[0]
	var back = ord[ord.size() - 1]
	# 1) Doppelbox: zwei Boxen gleichzeitig unter dem Auto
	var k = back
	k.item = ""
	k.item2 = ""
	k.dbl = true
	k.roll = 0.0
	var b1 = race.boxes[0]
	var b2 = race.boxes[1]
	for b in [b1, b2]:
		b.cd = 0.0
		b.pos = k.pos
		b.y = k.hy - 0.5
	await get_tree().physics_frame
	await get_tree().physics_frame
	ok(k.item != "" and k.item2 != "", "Doppelbox: beide Plätze gefüllt (%s / %s)" % [k.item, k.item2])
	# ohne Doppelbox nur eins
	k.item = ""
	k.item2 = ""
	k.dbl = false
	for b in [b1, b2]:
		b.cd = 0.0
		b.pos = k.pos
	await get_tree().physics_frame
	await get_tree().physics_frame
	ok(k.item != "" and k.item2 == "", "ohne Doppelbox nur ein Gadget")
	# 2) aktive Schutz-Gadgets nicht erneut
	for i in race.boxes.size():
		race.boxes[i].pos = Vector2(1e6, 1e6)   # keine Boxen mehr im Weg
	var bad := 0
	for kk in [lead, back]:
		kk.heck = true
		kk.mirror = true
		kk.decoy = true
		kk.item = ""
		kk.item2 = ""
		for i in 3000:
			var g: String = race.roll_item(kk)
			if g in ["heck", "spiegel", "koeder"]:
				bad += 1
		kk.heck = false
		kk.mirror = false
		kk.decoy = false
	ok(bad == 0, "Heckschild/Spiegel/Köder aktiv: nicht erneut gezogen (%d)" % bad)
	lead.item = "spiegel"
	var bad2 := 0
	for i in 3000:
		if race.roll_item(lead) == "spiegel":
			bad2 += 1
	ok(bad2 == 0, "Spiegel in der Hand: kein zweiter")
	# 3) Führender: nie Jagdrakete, auch nicht beim Aufdecken
	lead.item = ""
	var j := 0
	for i in 5000:
		if race.roll_item(lead) == "jagd":
			j += 1
	ok(j == 0, "Führender zieht keine Jagdrakete")
	lead.item = "jagd"
	lead.item_n = 1
	lead.roll = 0.01
	await get_tree().physics_frame
	await get_tree().physics_frame
	ok(lead.item != "jagd" and lead.item != "", "Jagdrakete beim Aufdecken als Führender ersetzt (%s)" % lead.item)
	lead.item = ""
	lead.item2 = "jagd"
	race._promote2(lead)
	ok(lead.item != "jagd", "Jagdrakete aus Doppelbox-Platz 2 als Führender ersetzt (%s)" % lead.item)
	print("ERGEBNIS: %d Fehler" % fails)
	get_tree().quit(1 if fails > 0 else 0)
