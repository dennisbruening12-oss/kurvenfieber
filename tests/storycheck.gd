extends Node
## Test: Story-Daten und Belohnungslogik ohne Rennen prüfen.
## godot --headless --path . res://tests/storycheck.tscn


class FakeKart:
	var branches := 0
	var hits_dealt := 0
	var strands := 0
	var dmg := 0.0
	var best := 60.0


class FakeRace:
	var me := FakeKart.new()
	var karts: Array = []
	var led_last := false


func _ready() -> void:
	var errs := 0
	print("Kapitel: ", Story.count())
	for c in Story.count():
		var tr := Story.track(c)
		var ins := Story.intro_lines(c, c == 0)
		var o := []
		for p in [1, 2, 5, 7]:
			o.append(Story.outro_lines(c, p).size())
		print("%-34s Strecke=%-22s Wetter=%-6s intro=%d out(sieg/podest/weiter/raus)=%s Bonus=%s" % [Story.title(c), Track.LAYOUTS[tr]["name"], Story.weather(c), ins.size(), o, Story.bonus_text(c)])
		if ins.is_empty() or Story.outro_lines(c, 7).is_empty():
			errs += 1
		for l in ins:
			if not l.has("text") or not l.has("t"):
				errs += 1
	# Belohnungen simulieren: alle Kapitel mit Platz 1 und Bonus
	Game.story_open = 0
	Game.story_bonus = []
	Game.story_won = false
	Game.veh_owned = [0]
	Game.titles_unlocked = ["neuling"]
	var boxes := Game.loot_boxes
	for c in Story.count():
		Game.mode = "story"
		Game.story_ch = c
		Game.rewards.clear()
		var r := FakeRace.new()
		r.me.branches = 1
		r.me.hits_dealt = 3
		r.led_last = true
		r.karts = [r.me]
		Story.finish(r, [0, 1, 2, 3, 4, 5, 6, 7])
		var txt := []
		for rw in Game.rewards:
			txt.append(rw["text"])
		print(c + 1, ": ", " | ".join(txt))
	print("open=", Game.story_open, " bonus=", Game.story_bonus.size(), " won=", Game.story_won, " owned=", Game.veh_owned, " boxes+", Game.loot_boxes - boxes, " titles=", Game.titles_unlocked)
	print("lack auf Story-Fahrzeug: ", Game.skins_for(Game.STORY_VEHICLE)["lack"])
	# Platz 7 im Kapitel 1 darf nichts freischalten
	Game.story_open = 0
	Game.story_ch = 0
	Story.finish(FakeRace.new(), [1, 2, 3, 4, 5, 6, 0, 7])
	if Game.story_open != 0:
		errs += 1
	print("FEHLER: ", errs)
	get_tree().quit()
