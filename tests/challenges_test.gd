extends Node
## Logiktest Level/XP/Herausforderungen (headless, speichert nichts Dauerhaftes):
## godot --headless --path . res://tests/challenges_test.tscn

var fails := 0


func ok(cond: bool, what: String) -> void:
	print(("OK    " if cond else "FEHLER ") + what)
	if not cond:
		fails += 1


func _ready() -> void:
	var save_prog: Dictionary = Game.prog.duplicate(true)
	var save_cr := Game.credits
	var save_bx := Game.loot_boxes
	Game.prog = {}
	Game.credits = 0
	Game.loot_boxes = 0
	# XP-Kurve
	ok(Challenges.need(1) == 800 and Challenges.need(2) == 1000 and Challenges.need(17) == 4000 and Challenges.need(40) == 4000, "XP-Kurve 800/+200/max 4000")
	var total := 0
	for l in range(1, 10):
		total += Challenges.need(l)
	ok(total == 14400, "Level 10 bei 14.400 XP (%d)" % total)
	# Rennen-XP
	var ev := {"field": 8, "place": 1, "finished": true, "overtakes": 4, "hits": 2, "diff": 1}
	ok(Challenges.race_xp(ev) == 100 + 150 + 20 + 20, "Sieg normal = 290 XP")
	ev["diff"] = 3
	ok(Challenges.race_xp(ev) == int(round(290 * 1.4)), "Hardcore x1,4")
	ok(Challenges.race_xp({"field": 1, "place": 1}) == 60, "allein = 60 XP")
	ok(Challenges.race_xp({"field": 6, "place": 3, "online": true}) == int(round(180 * 1.5)), "online x1,5")
	# Level-Up mit Belohnung
	var ups := Challenges.add_xp(800 + 1000 + 50)
	ok(ups == 2 and Challenges.level() == 3 and Challenges.xp() == 50, "2 Level-Ups, Rest 50 XP")
	ok(Game.credits == 500, "je Level-Up 250 Credits")
	Challenges.add_xp(1200 + 1400 + 1600)   # auf Level 6 (Level 5 = Box)
	ok(Challenges.level() == 6 and Game.loot_boxes == 1, "Level 5 gibt 1 Loot-Box")
	var x0 := Challenges.xp()
	Challenges.level_up_now()
	ok(Challenges.level() == 7 and Challenges.xp() == x0, "1 Level Up behält Rest-XP")
	# Daily: 5 Aufgaben, Mix 2/2/1, keine Ranked-Aufgabe
	var d := Challenges.daily()
	var tiers := []
	for t in d["tasks"]:
		tiers.append(int(Challenges.DAILY[t["id"]][0]))
		ok(t["id"] != "d_ranked", "keine Ranked-Daily in der Alpha (%s)" % t["id"])
	ok(tiers == [0, 0, 1, 1, 2], "Mix leicht/leicht/mittel/mittel/schwer")
	# Gleicher Tag = gleiche Aufgaben
	var ids0 := []
	for t in d["tasks"]:
		ids0.append(t["id"])
	Game.prog["daily"] = {}
	var ids1 := []
	for t in Challenges.daily()["tasks"]:
		ids1.append(t["id"])
	ok(ids0 == ids1, "Aufgaben je Tag fest")
	# Fest definierte Aufgaben zum Testen
	Game.prog["daily"]["tasks"] = [
		{"id": "d_races", "n": 0, "done": false, "claimed": false},
		{"id": "d_boxes", "n": 0, "done": false, "claimed": false},
		{"id": "d_win", "n": 0, "done": false, "claimed": false},
		{"id": "d_ot6", "n": 0, "done": false, "claimed": false},
		{"id": "d_clean", "n": 0, "done": false, "claimed": false}]
	Game.rewards.clear()
	var race := {"field": 8, "place": 1, "finished": true, "overtakes": 4, "pickups": 5, "ghits": 0, "diff": 1, "track": "hafen", "veh": 0, "laps": 4, "km": 7.8}
	Challenges.after_race(race.duplicate())
	var tk: Array = Challenges.daily()["tasks"]
	ok(int(tk[0]["n"]) == 1 and int(tk[1]["n"]) == 5, "Rennen und Boxen gezählt")
	ok(bool(tk[2]["done"]) and bool(tk[4]["done"]), "Sieg + Sieg ohne Gadget-Treffer erledigt")
	ok(int(tk[3]["n"]) == 4 and not bool(tk[3]["done"]), "6 Überholungen in einem Rennen: 4 reicht nicht")
	race["overtakes"] = 3
	Challenges.after_race(race.duplicate())
	ok(int(Challenges.daily()["tasks"][3]["n"]) == 4, "Einzelrennen-Aufgabe summiert nicht")
	var kinds := []
	for r in Game.rewards:
		kinds.append(r["kind"])
	ok(kinds.has("xp") and kinds.has("aufgabe"), "Ergebnis-Karten XP + Aufgabe")
	# Sieg gegen 1 Bot zählt nicht
	Challenges.after_race({"field": 2, "place": 1, "finished": true})
	ok(int(Challenges.season_entry("s02")["n"]) == 2, "Sieg gegen 1 Bot zählt nicht für Season (2 Siege)")
	# Abholen
	var cr := Game.credits
	var out := Challenges.claim_daily(2)
	ok(not out.is_empty() and Challenges.claim_daily(2).is_empty(), "Abholen nur einmal")
	ok(Challenges.claim_daily(3).is_empty(), "Unfertiges nicht abholbar")
	# Tauschen
	ok(Challenges.can_swap(3) and not Challenges.can_swap(2), "Tauschen nur unerledigte")
	var before: String = Challenges.daily()["tasks"][3]["id"]
	ok(Challenges.swap_daily(3) and Challenges.daily()["tasks"][3]["id"] != before, "Tauschen ersetzt Aufgabe")
	ok(not Challenges.can_swap(1), "nur 1x am Tag tauschen")
	# Truhe
	for t in Challenges.daily()["tasks"]:
		t["done"] = true
	for i in 5:
		Challenges.claim_daily(i)
	var bx := Game.loot_boxes
	ok(Challenges.chest_ready(), "Truhe bereit nach 5/5")
	Challenges.claim_chest()
	ok(Game.loot_boxes == bx + 1 and not Challenges.chest_ready(), "Truhe gibt 1 Loot-Box, nur einmal")
	ok(Challenges.season_value("s16") == 5 and Challenges.season_value("s17") == 1, "Season zählt Dailys und Truhen")
	# Season: Serie, Strecken, Fahrzeuge, Level
	for i in 4:
		Challenges.after_race({"field": 8, "place": 1, "finished": true, "track": "bergdorf", "veh": i % 2})
	ok(Challenges.season_value("s14") >= 5, "Siegesserie 5+ (%d)" % Challenges.season_value("s14"))
	ok(Challenges.season_value("s15") == 2, "2 verschiedene Fahrzeuge")
	ok(Challenges.season_value("s08") == 2, "2 Strecken gewonnen")
	ok(Challenges.season_done("s14") and not Challenges.season_claimed("s14"), "Serie fertig, noch nicht abgeholt")
	var lv := Challenges.level()
	Challenges.claim_season("s14")
	ok(Challenges.level() == lv + 1, "Season-Belohnung 1 Level Up")
	# Veteran
	for id in Challenges.SEASON:
		Challenges.season_entry(id)["claimed"] = true
	Challenges.season_entry("s14")["claimed"] = false
	Challenges.claim_season("s14")
	Challenges.season_entry("s19")["claimed"] = false
	Game.prog["season"]["s14"]["claimed"] = true
	ok(Game.titles_unlocked.has("alpha_veteran") or bool(Game.prog.get("veteran", false)), "Titel Alpha-Veteran nach 20/20")
	print("ERGEBNIS: %d Fehler" % fails)
	Game.prog = save_prog
	Game.credits = save_cr
	Game.loot_boxes = save_bx
	get_tree().quit(1 if fails > 0 else 0)
