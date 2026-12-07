class_name Story
extends RefCounted
## Story-Modus "Das Fieber von Velaria" (Texte in data/story.json, freigegeben von Dennis am 07.12.).
## 10 Kapitel = 10 Einzelrennen mit 8 Karts. Platz 1 bis PASS (6) schaltet das nächste Kapitel frei.
## Finalsieg: Story-Fahrzeug (Game.STORY_VEHICLE) mit Silberlack "Silberner Komet", Loot-Box, Titel "Der neue Komet".
##
## Zeilentypen in story.json: bild (Vollbild + Text), stefan (Sprecher), funk (Funkspruch), post (Ferdi, Handy),
## k (anonyme Nachricht), brief, zeitung, interview.
## Sprecher-Aufnahmen optional: res://assets/voice/story/<schlüssel>.mp3|ogg, Schlüssel siehe voice_key().
## Bilder: res://assets/ui/loading_<strecke>.jpg oder Extra-Bilder res://assets/story/<name>.jpg|png (sonst Streckenbild).

const PATH := "res://data/story.json"
const PASS := 6
const SKIN_FINAL := "lack_komet"          # Silberlack fürs Story-Fahrzeug (Finalsieg)
const SKIN_BONUS := "spur_silberschweif"  # Boost-Spur für alle 10 Bonusziele

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_data = d
		if _data.is_empty():
			_data = {"prolog": [], "chapters": []}
	return _data


static func count() -> int:
	return data()["chapters"].size()


static func chapter(c: int) -> Dictionary:
	var chs: Array = data()["chapters"]
	if chs.is_empty():
		return {}
	return chs[clampi(c, 0, chs.size() - 1)]


static func title(c: int) -> String:
	return "Kapitel %d · %s" % [c + 1, chapter(c).get("title", "")]


## Strecken-Index (Track.LAYOUTS) eines Kapitels
static func track(c: int) -> int:
	var id: String = chapter(c).get("track", "")
	for i in Track.LAYOUTS.size():
		if str(Track.LAYOUTS[i].get("id", "")) == id:
			return i
	return clampi(c, 0, Track.LAYOUTS.size() - 1)


static func weather(c: int) -> String:
	return str(chapter(c).get("weather", "tag"))


## Name eines Bots im Kapitel (Lokalmatadore), sonst Standardname
static func bot_name(c: int, i: int, fallback: String) -> String:
	return str(chapter(c).get("bots", {}).get(str(i), fallback))


## Stärke-Faktor eines Bots (Rivale etwas schneller)
static func bot_mult(c: int, i: int) -> float:
	var ch := chapter(c)
	if i > 0 and int(ch.get("rival", -1)) == i:
		return float(ch.get("rival_boost", 1.015))
	return 1.0


## Fahrzeug eines Bots, falls das Kapitel eins vorgibt (Nonna Rosa fährt Motorrad), sonst -1
static func bot_vehicle(c: int, i: int) -> int:
	var ch := chapter(c)
	if i > 0 and int(ch.get("rival", -1)) == i and ch.has("rival_veh"):
		return int(ch["rival_veh"])
	return -1


## Bots werden pro Kapitel etwas stärker (auf Basis der gewählten Gegner-Stärke)
static func skill_offset(c: int) -> float:
	return -0.03 + 0.006 * clampi(c, 0, 9)


static func bonus_text(c: int) -> String:
	var b: Dictionary = chapter(c).get("bonus", {})
	if b.is_empty():
		return ""
	return "%s (+%d Credits)" % [b.get("text", ""), int(b.get("credits", 0))]


## Bonusziel erfüllt? race = laufendes Rennen (race.gd), order = Kart-Indizes in Zielreihenfolge
static func bonus_met(c: int, race, order: Array) -> bool:
	var b: Dictionary = chapter(c).get("bonus", {})
	var me = race.me
	match str(b.get("kind", "")):
		"branch":
			return me.branches >= int(b.get("n", 1))
		"clean":
			return me.strands == 0 and me.dmg <= float(b.get("dmg", 50))
		"dmg":
			return me.dmg < float(b.get("dmg", 25))
		"hits":
			return me.hits_dealt >= int(b.get("n", 3))
		"beat":
			var mp := order.find(0)
			for w in b.get("who", []):
				var wp := order.find(int(w))
				if wp >= 0 and wp < mp:
					return false
			return mp >= 0
		"fastest":
			if me.best <= 0.0:
				return false
			for k in race.karts:
				if k != me and k.best > 0.0 and k.best < me.best:
					return false
			return true
		"lead_last":
			return race.led_last
	return false


## Sprecher-Schlüssel einer Zeile: story_<kapitel>_<teil>_<nr>, z. B. story_01_in_2 oder story_00_prolog_0
static func voice_key(c: int, part: String, n: int) -> String:
	return "story_%02d_%s_%d" % [c + 1 if part != "prolog" else 0, part, n]


## Zeilen vor dem Rennen (Kapitel 1 mit Prolog, solange er noch nicht gesehen wurde oder auf Wunsch)
static func intro_lines(c: int, with_prolog: bool) -> Array:
	var out := []
	if c == 0 and with_prolog:
		var p: Array = data()["prolog"]
		for n in p.size():
			out.append(_tag(p[n], voice_key(0, "prolog", n)))
	var lines: Array = chapter(c).get("intro", [])
	for n in lines.size():
		out.append(_tag(lines[n], voice_key(c, "in", n)))
	return out


## Ergebnis-Art aus dem Platz
static func outcome(place: int) -> String:
	if place == 1:
		return "sieg"
	if place <= 3:
		return "podest"
	if place <= PASS:
		return "weiter"
	return "raus"


## Zeilen nach dem Rennen: Text je nach Ergebnis, dann "immer" (nur wenn geschafft)
static func outro_lines(c: int, place: int) -> Array:
	var o: Dictionary = chapter(c).get("out", {})
	var kind := outcome(place)
	var out := []
	var a: Array = o.get(kind, [])
	for n in a.size():
		out.append(_tag(a[n], voice_key(c, kind, n)))
	if kind != "raus":
		var im: Array = o.get("immer", [])
		for n in im.size():
			out.append(_tag(im[n], voice_key(c, "immer", n)))
	return out


static func _tag(line: Dictionary, key: String) -> Dictionary:
	var l := line.duplicate()
	l["key"] = key
	return l


## Rennen im Story-Modus beendet: Fortschritt speichern, Belohnungen in Game.rewards eintragen.
## Wird von race.gd aufgerufen, bevor das Geschenk-Fenster kommt.
static func finish(race, order: Array) -> void:
	var c: int = Game.story_ch
	var place: int = order.find(0) + 1
	Game.story_last = {"ch": c, "place": place}
	var prev: int = int(Game.story_best.get(c, 99))
	Game.story_best[c] = mini(prev, place)
	if place > PASS:
		Game.save_settings()
		return
	# nächstes Kapitel frei
	if c + 1 < count() and Game.story_open < c + 1:
		Game.story_open = c + 1
		Game.add_reward("story", "", "Neu freigeschaltet: " + title(c + 1))
	# Bonusziel (einmalig pro Kapitel)
	var b: Dictionary = chapter(c).get("bonus", {})
	if not b.is_empty() and not Game.story_bonus.has(c) and bonus_met(c, race, order):
		Game.story_bonus.append(c)
		var cr := int(b.get("credits", 0))
		Game.credits += cr
		Game.add_reward("credits", str(cr), "Bonusziel geschafft: +%d Credits" % cr)
		if Game.story_bonus.size() >= count() and not Game.inventory.has(SKIN_BONUS):
			Game.inventory.append(SKIN_BONUS)
			Game.add_reward("skin", SKIN_BONUS, "Alle Bonusziele! Boost-Spur: " + str(Skins.get_skin(SKIN_BONUS).get("name", "")))
	# Titel
	if chapter(c).get("track", "") == "gipfelsturm" and Game.unlock_title("kometenjaeger"):
		Game.add_reward("titel", "kometenjaeger", "Titel: " + Game.TITLES["kometenjaeger"])
	if c == count() - 1:
		Game.story_open = maxi(Game.story_open, count())   # Story geschafft: alle Kapitel bleiben offen
		if Game.unlock_title("fieberroute"):
			Game.add_reward("titel", "fieberroute", "Titel: " + Game.TITLES["fieberroute"])
		if place == 1:
			_final_win()
	Game.save_settings()


## Finalsieg: Fahrzeug mit Silberlack, Loot-Box, Titel
static func _final_win() -> void:
	var v: int = Game.STORY_VEHICLE
	var fresh := Game.unlock_vehicle(v)
	if not Game.inventory.has(SKIN_FINAL):
		Game.inventory.append(SKIN_FINAL)
		Game.skins_for(v)["lack"] = SKIN_FINAL   # Silberlack gleich auf das Story-Fahrzeug
		if v == Game.vehicle:
			Game.sync_equipped()
	if fresh:
		Game.add_reward("veh", str(v), "Neues Fahrzeug: Der Komet (%s im Silberlack)" % Vehicles.LIST[v]["name"])
	if not Game.story_won:
		Game.story_won = true
		Game.loot_boxes += 1
		Game.add_reward("box", "", "Loot-Box für den Sieg beim Großen Preis")
	if Game.unlock_title("komet"):
		Game.add_reward("titel", "komet", "Titel: " + Game.TITLES["komet"])
