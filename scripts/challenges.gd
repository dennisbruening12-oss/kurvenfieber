class_name Challenges
extends RefCounted
## Level, XP und Herausforderungen (Dennis 20.12., freigegeben 20.12. 17:23).
## Zustand liegt in Game.prog (wird mit den Einstellungen gespeichert):
##   {level, xp (im aktuellen Level), xp_total,
##    daily: {day, tasks: [{id, n, done, claimed}], swapped, chest},
##    season: {id: {n, claimed}}, sets: {cups, tracks, vehs}, cnt: {...}, veteran}
## Nach jedem Rennen ruft race.gd after_race(ev) auf. Belohnungen werden per "Abholen" gutgeschrieben
## (claim_daily/claim_season/claim_chest), nur Level-Ups zahlen sofort aus.

const RANKED_OPEN := false        # Ranked startet erst nach der Closed Alpha
const DAILY_MIX := [0, 0, 1, 1, 2] # 2 leicht, 2 mittel, 1 schwer
const TIERS := ["LEICHT", "MITTEL", "SCHWER"]
const LEVELUP_CREDITS := 250
const VETERAN_TITLE := "alpha_veteran"
const VETERAN_BANNER := "bn_alpha_veteran"

## Daily-Pool: id -> [Stufe, Text, Ziel, Zähler, {xp, cr}]
## Zähler: siehe _gain(). Aufgaben mit "ranked" kommen erst, wenn RANKED_OPEN.
const DAILY := {
	"d_races": [0, "Fahre 3 Rennen zu Ende", 3, "race", {"xp": 150}],
	"d_laps": [0, "Fahre 15 Runden", 15, "laps", {"xp": 150}],
	"d_stops": [0, "Mache 2 Boxenstopps", 2, "stops", {"cr": 100}],
	"d_ot": [0, "Überhole 10 Gegner", 10, "overtakes", {"xp": 150}],
	"d_hits": [0, "Triff Gegner 3x mit Gadgets", 3, "hits", {"cr": 100}],
	"d_boxes": [0, "Sammle 8 Überraschungsboxen ein", 8, "pickups", {"xp": 150}],
	"d_km": [0, "Fahre 10 km", 10, "km", {"cr": 100}],
	"d_city": [0, "Fahre 1 Rennen auf einer Stadt-Strecke", 1, "city", {"xp": 150}],
	"d_podium": [1, "Lande 2x auf dem Podest", 2, "podium", {"xp": 300}],
	"d_hard": [1, "Fahre 1 Rennen auf Schwer oder Hardcore zu Ende", 1, "hard", {"cr": 200}],
	"d_cup": [1, "Fahre einen Cup komplett", 1, "cup", {"xp": 300, "cr": 100}],
	"d_win": [1, "Gewinne 1 Rennen", 1, "win", {"xp": 300}],
	"d_ot6": [1, "Überhole in einem einzigen Rennen 6 Gegner", 6, "ot_single", {"cr": 200}],
	"d_short": [1, "Nimm 5x eine Abkürzung", 5, "branches", {"xp": 300}],
	"d_lowdmg": [1, "Beende ein Rennen mit weniger als 25 % Schaden", 1, "lowdmg", {"cr": 200}],
	"d_online": [1, "Fahre 1 Online-Rennen (Casual oder Mit Freunden)", 1, "online", {"xp": 300}],
	"d_casual": [1, "Fahre 3 Casual-Rennen", 3, "casual", {"xp": 300}],
	"d_win7": [2, "Gewinne 2 Rennen gegen 7 Gegner", 2, "win_full", {"xp": 500, "cr": 300}],
	"d_winback": [2, "Gewinne ein Rennen von Startplatz 5 oder schlechter", 1, "win_back", {"xp": 500, "cr": 300}],
	"d_winhc": [2, "Gewinne ein Rennen auf Hardcore", 1, "win_hc", {"xp": 600, "cr": 300}],
	"d_cupwin": [2, "Werde Erster in einem Cup", 1, "cup_win", {"xp": 500, "cr": 300}],
	"d_clean": [2, "Gewinne ein Rennen, ohne von einem Gadget getroffen zu werden", 1, "win_clean", {"xp": 500, "cr": 300}],
	"d_human": [2, "Gewinne 1 Online-Rennen gegen mindestens 1 Menschen", 1, "win_human", {"xp": 600, "cr": 300}],
	"d_ranked": [2, "Werde 1x Erster in einem Ranked-Match", 1, "win_ranked", {"xp": 600, "cr": 300, "ranked": true}],
}

## Season (Closed Alpha): id -> [Text, Ziel, Zähler, Belohnung]; Belohnung {xp, cr, box, lvl}
const SEASON_NAME := "CLOSED-ALPHA-SEASON"
const SEASON := {
	"s01": ["Fahre 50 Rennen zu Ende", 50, "race", {"cr": 2000, "xp": 1000}],
	"s02": ["Gewinne 25 Rennen (mind. 3 Gegner)", 25, "win", {"box": 1, "xp": 1500}],
	"s03": ["Gewinne 10 Rennen gegen 7 Bots auf Schwer", 10, "win_full_hard", {"box": 1, "cr": 2000}],
	"s04": ["Gewinne 3 Rennen gegen 7 Bots auf Hardcore", 3, "win_full_hc", {"lvl": 1}],
	"s05": ["Gewinne alle 4 Cups", 4, "#cups", {"box": 2}],
	"s06": ["Schließe den Story-Modus ab (alle 10 Kapitel)", 10, "#story", {"box": 1, "cr": 3000}],
	"s07": ["Erfülle alle Story-Bonusziele", 10, "#bonus", {"lvl": 1}],
	"s08": ["Gewinne auf jeder der 10 Strecken mindestens 1x", 10, "#tracks", {"box": 1, "xp": 2000}],
	"s09": ["Überhole insgesamt 500 Gegner", 500, "overtakes", {"cr": 2500}],
	"s10": ["Triff Gegner 200x mit Gadgets", 200, "hits", {"cr": 2000, "xp": 1000}],
	"s11": ["Mache 100 Boxenstopps", 100, "stops", {"cr": 1500}],
	"s12": ["Fahre 500 km", 500, "km", {"box": 1}],
	"s13": ["Gewinne 3x vom letzten Startplatz (7 Gegner)", 3, "win_last", {"box": 1, "xp": 1500}],
	"s14": ["Gewinne 5 Rennen in Folge (mind. 3 Gegner)", 5, "#streak", {"lvl": 1}],
	"s15": ["Gewinne mit 3 verschiedenen Fahrzeugen", 3, "#vehs", {"cr": 2000}],
	"s16": ["Schließe 30 Daily-Aufgaben ab", 30, "#dailies", {"box": 1}],
	"s17": ["Öffne 7x die Daily-Truhe (alle 5 an einem Tag)", 7, "#chests", {"lvl": 1, "box": 1}],
	"s18": ["Fahre 20 Online-Rennen (Casual oder Mit Freunden)", 20, "online", {"box": 1, "xp": 2000}],
	"s19": ["Nimm an einem Testturnier teil", 1, "#tour", {"box": 1, "cr": 2000}],
	"s20": ["Erreiche Level 15", 15, "#level", {"box": 2}],
}

## Neue Ereignisse fürs Menü (Level-Up, fertige Aufgaben), werden dort angezeigt und geleert
static var news: Array = []
## Letztes Rennen fürs Ergebnis: {xp, lvl0, f0, lvl1, f1}
static var last_race: Dictionary = {}


# ---------------------------------------------------------------- Zustand
static func st() -> Dictionary:
	var p: Dictionary = Game.prog
	if not p.has("level"):
		p["level"] = 1
		p["xp"] = 0
		p["xp_total"] = 0
	for k in ["daily", "season", "sets", "cnt"]:
		if not p.get(k) is Dictionary:
			p[k] = {}
	return p


static func level() -> int:
	return int(st()["level"])


static func xp() -> int:
	return int(st()["xp"])


## XP für den Schritt von Level l auf l+1
static func need(l: int) -> int:
	return mini(800 + 200 * (l - 1), 4000)


static func frac() -> float:
	return clampf(float(xp()) / float(need(level())), 0.0, 1.0)


## XP gutschreiben. Gibt die Anzahl Level-Ups zurück (Belohnungen sofort: 250 Credits, jedes 5. Level 1 Box).
static func add_xp(n: int) -> int:
	var p := st()
	if n <= 0:
		return 0
	p["xp_total"] = int(p["xp_total"]) + n
	p["xp"] = int(p["xp"]) + n
	var ups := 0
	while int(p["xp"]) >= need(int(p["level"])):
		p["xp"] = int(p["xp"]) - need(int(p["level"]))
		_level_up()
		ups += 1
	return ups


## "1 Level Up": sofort aufs nächste Level, Rest-XP bleibt
static func level_up_now() -> void:
	var p := st()
	_level_up()
	p["xp"] = mini(int(p["xp"]), need(int(p["level"])) - 1)


static func _level_up() -> void:
	var p := st()
	p["level"] = int(p["level"]) + 1
	var l := int(p["level"])
	Game.credits += LEVELUP_CREDITS
	var box := l % 5 == 0
	if box:
		Game.loot_boxes += 1
	news.append({"kind": "level", "level": l, "cr": LEVELUP_CREDITS, "box": box})


# ---------------------------------------------------------------- Daily
static func today() -> int:
	return Game._local_days()


## Sekunden bis Mitternacht (Ortszeit)
static func daily_left() -> int:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	var now := Time.get_unix_time_from_system() + bias * 60.0
	return int(86400.0 - fmod(now, 86400.0))


static func daily() -> Dictionary:
	var p := st()
	var d: Dictionary = p["daily"]
	if int(d.get("day", -1)) != today() or not d.get("tasks") is Array or (d["tasks"] as Array).size() != DAILY_MIX.size():
		d = {"day": today(), "tasks": _gen_daily(today()), "swapped": false, "chest": false}
		p["daily"] = d
	return d


static func _pool(tier: int) -> Array:
	var out := []
	for id in DAILY:
		var def: Array = DAILY[id]
		if int(def[0]) == tier and (RANKED_OPEN or not def[4].get("ranked", false)):
			out.append(id)
	return out


static func _gen_daily(day: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash(str(day) + "|" + str(Game.profile.get("name", "")).to_lower())
	var out := []
	var used := {}
	for tier in DAILY_MIX:
		var pool := _pool(int(tier)).filter(func(x) -> bool: return not used.has(x))
		var id: String = pool[r.randi() % pool.size()]
		used[id] = true
		out.append({"id": id, "n": 0, "done": false, "claimed": false})
	return out


static func can_swap(i: int) -> bool:
	var d := daily()
	var t: Dictionary = d["tasks"][i]
	return not bool(d.get("swapped", false)) and not bool(t["done"])


## Eine Daily tauschen (1x pro Tag, nur unerledigte)
static func swap_daily(i: int) -> bool:
	if not can_swap(i):
		return false
	var d := daily()
	var tasks: Array = d["tasks"]
	var t: Dictionary = tasks[i]
	var used := {}
	for x in tasks:
		used[x["id"]] = true
	var pool := _pool(int(DAILY[t["id"]][0])).filter(func(x) -> bool: return not used.has(x))
	if pool.is_empty():
		return false
	tasks[i] = {"id": pool[randi() % pool.size()], "n": 0, "done": false, "claimed": false}
	d["swapped"] = true
	Game.save_settings()
	return true


static func daily_done_count() -> int:
	var n := 0
	for t in daily()["tasks"]:
		if bool(t["claimed"]):
			n += 1
	return n


static func chest_ready() -> bool:
	return daily_done_count() >= DAILY_MIX.size() and not bool(daily().get("chest", false))


## Daily abholen: gibt Belohnungstexte zurück (leer = nichts abzuholen)
static func claim_daily(i: int) -> Array:
	var d := daily()
	var t: Dictionary = d["tasks"][i]
	if not bool(t["done"]) or bool(t["claimed"]):
		return []
	t["claimed"] = true
	var c := _cnt()
	c["dailies"] = int(c.get("dailies", 0)) + 1
	var out := _pay(DAILY[t["id"]][4])
	_season_refresh()
	Game.save_settings()
	return out


static func claim_chest() -> Array:
	if not chest_ready():
		return []
	daily()["chest"] = true
	var c := _cnt()
	c["chests"] = int(c.get("chests", 0)) + 1
	var out := _pay({"box": 1})
	_season_refresh()
	Game.save_settings()
	return out


# ---------------------------------------------------------------- Season
static func season_entry(id: String) -> Dictionary:
	var p := st()
	var s: Dictionary = p["season"]
	if not s.get(id) is Dictionary:
		s[id] = {"n": 0, "claimed": false}
	return s[id]


static func season_value(id: String) -> int:
	var def: Array = SEASON[id]
	var key: String = def[2]
	var p := st()
	var sets: Dictionary = p["sets"]
	var c := _cnt()
	match key:
		"#cups":
			return (sets.get("cups", []) as Array).size()
		"#story":
			return Game.story_open
		"#bonus":
			return Game.story_bonus.size()
		"#tracks":
			return (sets.get("tracks", []) as Array).size()
		"#vehs":
			return (sets.get("vehs", []) as Array).size()
		"#streak":
			return int(c.get("best_streak", 0))
		"#dailies":
			return int(c.get("dailies", 0))
		"#chests":
			return int(c.get("chests", 0))
		"#tour":
			return int(Game.stats.get("facts", {}).get("tour_played", 0)) if Game.stats.get("facts") is Dictionary else 0
		"#level":
			return level()
	return int(season_entry(id)["n"])


static func season_done(id: String) -> bool:
	return season_value(id) >= int(SEASON[id][1])


static func season_claimed(id: String) -> bool:
	return bool(season_entry(id)["claimed"])


static func season_count() -> int:
	var n := 0
	for id in SEASON:
		if season_claimed(id):
			n += 1
	return n


static func claim_season(id: String) -> Array:
	if not season_done(id) or season_claimed(id):
		return []
	season_entry(id)["claimed"] = true
	var out := _pay(SEASON[id][3])
	if season_count() >= SEASON.size() and not bool(st().get("veteran", false)):
		st()["veteran"] = true
		Game.unlock_title(VETERAN_TITLE)
		if not Game.banners_owned.has(VETERAN_BANNER):
			Game.banners_owned.append(VETERAN_BANNER)
		out.append("Titel: Alpha-Veteran + Banner")
	Game.save_settings()
	return out


## Zustandsabhängige Season-Aufgaben (Level, Story …) als neu fertig melden
static func _season_refresh() -> void:
	var c := _cnt()
	var seen: Array = c.get("season_seen", [])
	for id in SEASON:
		if season_done(id) and not seen.has(id):
			seen.append(id)
			if not season_claimed(id):
				news.append({"kind": "task", "season": true, "text": SEASON[id][0]})
	c["season_seen"] = seen


## Wie viele Aufgaben warten aufs Abholen (Daily + Truhe + Season)
static func claimable() -> int:
	var n := 0
	for t in daily()["tasks"]:
		if bool(t["done"]) and not bool(t["claimed"]):
			n += 1
	if chest_ready():
		n += 1
	for id in SEASON:
		if season_done(id) and not season_claimed(id):
			n += 1
	return n


# ---------------------------------------------------------------- Auszahlen
static func reward_text(rw: Dictionary) -> String:
	var parts := []
	if int(rw.get("lvl", 0)) > 0:
		parts.append("1 LEVEL UP")
	if int(rw.get("box", 0)) > 0:
		parts.append("%d Loot-Box%s" % [int(rw["box"]), "en" if int(rw["box"]) > 1 else ""])
	if int(rw.get("xp", 0)) > 0:
		parts.append("%s XP" % MenuUI.num(int(rw["xp"])))
	if int(rw.get("cr", 0)) > 0:
		parts.append("%s Credits" % MenuUI.num(int(rw["cr"])))
	return " + ".join(parts)


static func _pay(rw: Dictionary) -> Array:
	var out := []
	if int(rw.get("cr", 0)) > 0:
		Game.credits += int(rw["cr"])
		out.append("+%s Credits" % MenuUI.num(int(rw["cr"])))
	if int(rw.get("box", 0)) > 0:
		Game.loot_boxes += int(rw["box"])
		out.append("+%d Loot-Box%s" % [int(rw["box"]), "en" if int(rw["box"]) > 1 else ""])
	if int(rw.get("lvl", 0)) > 0:
		for i in int(rw["lvl"]):
			level_up_now()
		out.append("LEVEL UP!")
	if int(rw.get("xp", 0)) > 0:
		add_xp(int(rw["xp"]))
		out.append("+%s XP" % MenuUI.num(int(rw["xp"])))
	return out


static func _cnt() -> Dictionary:
	return st()["cnt"]


# ---------------------------------------------------------------- Nach dem Rennen
## XP fürs Rennen (Dokument 20.12.)
static func race_xp(ev: Dictionary) -> int:
	if not bool(ev.get("finished", true)):
		return 0
	var field := int(ev.get("field", 1))
	if bool(ev.get("time_trial", false)) or field <= 1:
		return 60
	var place := int(ev.get("place", field))
	var x: int = 100 + [150, 110, 80, 60, 45, 30, 20, 10][clampi(place - 1, 0, 7)]
	x += mini(50, 5 * int(ev.get("overtakes", 0)))
	x += mini(50, 10 * int(ev.get("hits", 0)))
	var f := 1.0
	if bool(ev.get("online", false)):
		f = 1.5
	else:
		f = [1.0, 1.0, 1.2, 1.4][clampi(int(ev.get("diff", 1)), 0, 3)]
	return int(round(x * f))


## Zuwachs eines Zählers durch dieses Rennen
static func _gain(key: String, ev: Dictionary) -> int:
	var field := int(ev.get("field", 1))
	var place := int(ev.get("place", field))
	var fin := bool(ev.get("finished", true))
	var real := field >= 4                       # Platzierungen zählen erst ab 3 Gegnern
	var win := fin and place == 1 and real
	var online := bool(ev.get("online", false))
	var diff := int(ev.get("diff", 1))
	match key:
		"race":
			return 1 if fin else 0
		"laps":
			return int(ev.get("laps", 0))
		"stops":
			return int(ev.get("stops", 0))
		"overtakes":
			return int(ev.get("overtakes", 0))
		"hits":
			return int(ev.get("hits", 0))
		"pickups":
			return int(ev.get("pickups", 0))
		"km":
			return int(floor(float(ev.get("km", 0.0))))
		"city":
			return 1 if fin and bool(ev.get("city", false)) else 0
		"podium":
			return 1 if fin and real and place <= 3 else 0
		"hard":
			return 1 if fin and not online and diff >= 2 and field > 1 else 0
		"cup":
			return 1 if bool(ev.get("cup_done", false)) else 0
		"cup_win":
			return 1 if bool(ev.get("cup_win", false)) else 0
		"win":
			return 1 if win else 0
		"ot_single":
			return int(ev.get("overtakes", 0))
		"branches":
			return int(ev.get("branches", 0))
		"lowdmg":
			return 1 if fin and field > 1 and float(ev.get("dmg", 100.0)) < 25.0 else 0
		"online":
			return 1 if fin and online else 0
		"casual":
			return 1 if fin and str(ev.get("mode", "")).begins_with("casual") else 0
		"win_full":
			return 1 if win and field >= 8 else 0
		"win_back":
			return 1 if win and int(ev.get("start", 0)) >= 5 else 0
		"win_hc":
			return 1 if win and not online and diff >= 3 else 0
		"win_clean":
			return 1 if win and int(ev.get("ghits", 0)) == 0 else 0
		"win_human":
			return 1 if win and online and int(ev.get("humans", 1)) >= 2 else 0
		"win_ranked":
			return 1 if win and str(ev.get("mode", "")) == "ranked" else 0
		"win_full_hard":
			return 1 if win and field >= 8 and not online and diff >= 2 else 0
		"win_full_hc":
			return 1 if win and field >= 8 and not online and diff >= 3 else 0
		"win_last":
			return 1 if win and field >= 8 and int(ev.get("start", 0)) >= field else 0
	return 0


## Einzelrennen-Aufgaben: Ziel muss in einem Rennen erreicht werden (kein Aufsummieren)
const SINGLE := ["ot_single"]


## Nach jedem Rennen (offline und online). ev: siehe race.gd _record_stats.
## Trägt XP und Aufgaben-Fortschritt ein und legt Karten für den Belohnungsbildschirm an.
static func after_race(ev: Dictionary) -> void:
	var p := st()
	var lvl0 := level()
	var f0 := frac()
	var gx := race_xp(ev)
	var ups := add_xp(gx)
	ev["xp"] = gx
	last_race = {"xp": gx, "lvl0": lvl0, "f0": f0, "lvl1": level(), "f1": frac()}
	if gx > 0:
		Game.add_reward("xp", str(gx), "Level %d · noch %s XP" % [level(), MenuUI.num(need(level()) - xp())])
	if ups > 0:
		Game.add_reward("level", str(level()), "+%d Credits%s" % [LEVELUP_CREDITS * ups, " + Loot-Box" if _box_between(lvl0, level()) else ""])
	# Sammlungen und Serien
	var sets: Dictionary = p["sets"]
	var c := _cnt()
	var field := int(ev.get("field", 1))
	var won := bool(ev.get("finished", true)) and int(ev.get("place", 0)) == 1 and field >= 4
	if won:
		_add_set(sets, "tracks", str(ev.get("track", "")))
		_add_set(sets, "vehs", str(ev.get("veh", 0)))
		c["streak"] = int(c.get("streak", 0)) + 1
		c["best_streak"] = maxi(int(c.get("best_streak", 0)), int(c["streak"]))
	elif field >= 4 and bool(ev.get("finished", true)):
		c["streak"] = 0
	if bool(ev.get("cup_win", false)) and ev.has("cup_id"):
		_add_set(sets, "cups", str(ev["cup_id"]))
	# Daily
	for t in daily()["tasks"]:
		if bool(t["done"]):
			continue
		var def: Array = DAILY[t["id"]]
		var g := _gain(str(def[3]), ev)
		if SINGLE.has(def[3]):
			t["n"] = maxi(int(t["n"]), g)
		else:
			t["n"] = int(t["n"]) + g
		if int(t["n"]) >= int(def[2]):
			t["n"] = int(def[2])
			t["done"] = true
			Game.add_reward("aufgabe", str(t["id"]), str(def[1]))
			news.append({"kind": "task", "season": false, "text": def[1]})
	# Season (Zähler-Aufgaben)
	for id in SEASON:
		var sd: Array = SEASON[id]
		if str(sd[2]).begins_with("#"):
			continue
		var e := season_entry(id)
		if int(e["n"]) >= int(sd[1]):
			continue
		e["n"] = mini(int(sd[1]), int(e["n"]) + _gain(str(sd[2]), ev))
	var c2 := _cnt()
	var seen: Array = c2.get("season_seen", [])
	for id in SEASON:
		if season_done(id) and not seen.has(id) and not season_claimed(id):
			Game.add_reward("aufgabe", id, "Season: " + str(SEASON[id][0]))
	_season_refresh()


static func _box_between(a: int, b: int) -> bool:
	for l in range(a + 1, b + 1):
		if l % 5 == 0:
			return true
	return false


static func _add_set(sets: Dictionary, key: String, v: String) -> void:
	if not sets.get(key) is Array:
		sets[key] = []
	if v != "" and not (sets[key] as Array).has(v):
		(sets[key] as Array).append(v)


## Kurzfassung für Statistik/Konto
static func summary() -> Dictionary:
	return {"level": level(), "xp": xp(), "xp_total": int(st()["xp_total"]), "season": season_count()}


## Nur Tests (--menupage=challenges): Beispielstand mit fertigen, laufenden und abgeholten Aufgaben
static func test_fill() -> void:
	var p := st()
	p["level"] = 7
	p["xp"] = 1300
	var d := daily()
	var tasks: Array = d["tasks"]
	for i in tasks.size():
		var t: Dictionary = tasks[i]
		var goal := int(DAILY[t["id"]][2])
		if i == 0:
			t["n"] = goal
			t["done"] = true
			t["claimed"] = true
		elif i <= 2:
			t["n"] = goal
			t["done"] = true
		else:
			t["n"] = mini(goal - 1, maxi(0, goal / 2))
	for id in ["s01", "s09", "s11"]:
		season_entry(id)["n"] = int(SEASON[id][1])
	season_entry("s01")["claimed"] = true
	season_entry("s12")["n"] = 137
	season_entry("s10")["n"] = 64
	news.clear()
