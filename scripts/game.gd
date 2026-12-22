extends Node
## Globale Einstellungen, Eingabebelegung, Theme. Läuft als Autoload "Game".

const YEL := Color("f5c518")
const RED := Color("e5482f")
const GRN := Color("2fbf71")
const SAVE_PATH := "user://settings.cfg"

var bots := 1          # 0 = allein, 1 = gegen 1 Bot, 7 = gegen 7 Bots (max. 8 Karts)
var laps := 0          # 0 = Rundenzahl der Strecke, sonst feste Zahl (Tests)
var laps_adj := 0      # Menü: -1 kurz, 0 normal, +1 lang
var difficulty := 1    # 0 einfach, 1 normal, 2 schwer, 3 hardcore
var vehicle := 0       # Index in Vehicles.LIST (Garage)
var paint := Color("f5c518")  # Lackfarbe des eigenen Fahrzeugs (Garage)
var mode := "cup"      # cup, single, time
var track_sel := 0     # Strecke für Einzelrennen und Zeitrennen
var intro_shown := false
var best_times := {}   # Strecken-Index -> beste Gesamtzeit im Zeitrennen
const TIME_TRIAL_LAPS := 3

# ---------- Cups und Story: 3 Cups à 3 Strecken plus Finale (Kapitel aus data/tracks.json) ----------
const CUP_NAMES := ["Bergland-Cup", "Küsten-Cup", "Städte-Cup", "Hauptstadt-Finale"]
const CUP_SUB := ["Kapitel 1 · Aufbruch", "Kapitel 2 · Ans Meer", "Kapitel 3 · Die großen Städte", "Kapitel 4 · Das Finale"]
## Story: Reise durch das erfundene Land Velaria, vom Bergdorf bis in die Hauptstadt Aurelia.
const STORY_IN := [
	"Velaria, ein kleines Land zwischen Bergen und Meer. Einmal im Jahr startet hier die große Kurvenfieber-Tour: vom Bergdorf bis in die Hauptstadt Aurelia. Du bist der Neuling mit der Startnummer 8. Niemand rechnet mit dir.",
	"Das Bergland liegt hinter dir. Die Tour zieht weiter ans Meer: Klippen, Strand und der größte Hafen des Landes. Die Favoriten haben dich jetzt auf dem Zettel.",
	"Die Tour erreicht die großen Städte. Enge Gassen, Straßenbahnen und Lichter bis in die Nacht. Wer hier besteht, darf zum Gipfelsturm und dann ins Finale.",
	"Aurelia, die Hauptstadt. Das Stadion ist ausverkauft, das ganze Land schaut zu. Ein Rennen, alles oder nichts.",
]
const STORY_OUT := [
	"Das Bergland gehört dir! Im Dorf erzählt man sich schon von der Nummer 8. Nächster Halt: die Küste.",
	"Salz in der Luft und ein Pokal mehr im Kofferraum. Die Städte warten.",
	"Die Städte jubeln. Nur noch die Hauptstadt fehlt.",
	"Du hast die Kurvenfieber-Tour gewonnen! Ganz Velaria feiert die Nummer 8.",
]
const STORY_FAIL := "Knapp daneben. Für das nächste Kapitel brauchst du einen Platz auf dem Podest. Versuch es noch einmal!"
const POINTS := [10, 8, 6, 5, 4, 3, 2, 1]
var cup_sel := 0          # gewählter Cup (Index in cups())
var story_done := 0       # Anzahl freigeschalteter Cups über 1 hinaus (Podest im Cup schaltet den nächsten frei)
# Story-Modus (scripts/story.gd, data/story.json): 10 Kapitel = 10 Einzelrennen
var story_ch := 0         # aktuelles Kapitel (0..9)
var story_open := 0       # höchstes freigeschaltetes Kapitel (10 = Story geschafft)
var story_best := {}      # Kapitel -> bester Platz
var story_bonus: Array = []   # Kapitel mit erfülltem Bonusziel
var story_won := false    # Großer Preis gewonnen (Loot-Box nur einmal)
var story_prolog := false # Prolog schon gesehen
var story_last := {}      # letztes Story-Rennen {ch, place} für die Szene danach
var story_phase := "in"   # Story-Szene: "in" vor dem Rennen, "out" danach
var menu_return := ""     # Hauptmenü soll diese Seite öffnen (z. B. "story")
var menu_arg = null        # Zusatz für menu_return (z. B. Casual-Modus bei "casual_search")
var cup_best := {}        # Cup-Index -> bester Gesamtplatz
var weather := "auto"     # auto, tag, abend, nacht, regen
# ---------- Einstellungen: Steuerung, Audio, Video ----------
var binds: Dictionary = Controls.defaults()
var vol := {"master": 0.6, "music": 0.75, "sfx": 0.9, "voice": 1.0}
const BUSES := {"music": "Musik", "sfx": "Effekte", "voice": "Sprecher"}
## Grafik: window (vollbild, fenster, randlos), res [b, h], vsync, fps (0 = frei), quality (Voreinstellung),
## shadows 0-3, ssao, ssr, glow, gi (indirektes Licht), fog (Volumennebel), aa (taa, msaa, fxaa, aus), scale (Render-Skalierung), view (Sichtweite-Faktor)
## Licht-/Umgebungswerte liest der Grafik-Teil (Visuals) aus Game.gfx und reagiert auf das Signal gfx_changed.
signal gfx_changed
var gfx := {"window": "vollbild", "res": [1920, 1080], "vsync": true, "fps": 0, "quality": "hoch", "shadows": 2, "ssao": true, "ssr": true, "glow": true, "gi": false, "fog": true, "aa": "taa", "scale": 1.0, "view": 1.0}
const QUALITY := {
	"niedrig": {"shadows": 0, "ssao": false, "ssr": false, "glow": true, "gi": false, "fog": false, "aa": "fxaa", "scale": 0.75, "view": 0.6},
	"mittel": {"shadows": 1, "ssao": true, "ssr": false, "glow": true, "gi": false, "fog": false, "aa": "fxaa", "scale": 1.0, "view": 0.8},
	"hoch": {"shadows": 2, "ssao": true, "ssr": true, "glow": true, "gi": false, "fog": true, "aa": "taa", "scale": 1.0, "view": 1.0},
	"ultra": {"shadows": 3, "ssao": true, "ssr": true, "glow": true, "gi": true, "fog": true, "aa": "taa", "scale": 1.0, "view": 1.3},
}
# ---------- Garage: Credits und Upgrades ----------
const START_CREDITS := 1500
const RACE_CREDITS := [500, 400, 330, 270, 220, 180, 150, 120]   # pro Platz im Rennen gegen Bots
const UPGRADE_KEYS := [["acc", "Beschleunigung"], ["top", "Höchsttempo"], ["handling", "Handling"], ["weight", "Robustheit"], ["fuel", "Sparsamkeit"]]
var credits := START_CREDITS
## Profil (statt Garage): Name, Bild, Titel, Bannerfarbe
## pic = eigenes Profilbild (user://avatar.png) statt avatar; banner_id = besonderes Banner (Banners.LIST), sonst Farbe + Stil
const PROFILE_DEFAULT := {"name": "", "avatar": 0, "pic": "", "title": "neuling", "banner": "f5c518", "banner_style": 0, "banner_id": ""}
var profile := PROFILE_DEFAULT.duplicate()
## besondere Banner im Besitz (Banners.LIST-IDs)
var banners_owned: Array = []
const BANNER_CHANCE := 0.12   # Fieber-Box: Chance auf ein besonderes Banner statt eines Skins
const TITLES := {"neuling": "Neuling", "kurvenkratzer": "Kurvenkratzer", "boxenprofi": "Boxenprofi", "drifter": "Drift-König", "champion": "Champion von Velaria",
	"kometenjaeger": "Kometenjäger", "fieberroute": "Fieberroute gefahren", "komet": "Der neue Komet",
	"turnier_0": "Bronze-Turniersieger", "turnier_1": "Silber-Turniersieger", "turnier_2": "Gold-Turniersieger", "turnier_3": "Platin-Turniersieger",
	"turnier_4": "Diamant-Turniersieger", "turnier_5": "Champion-Turniersieger", "turnier_6": "Fieber-Legende",
	"testturnier_sieger": "Testturnier-Sieger", "alpha_veteran": "Alpha-Veteran"}
## Online-Ränge (Ranked und Turnier-Stufen). Turniersieg = Titel der Stufe, danach spielt man die nächste Stufe.
const RANKS := ["Bronze", "Silber", "Gold", "Platin", "Diamant", "Champion", "Fieber-Legende"]
const RANK_COLS := ["c8814a", "c9d3de", "ffc93c", "4fd6c8", "7fb2ff", "ff5a7a", "ff6a1f"]
var tour_tier := 0       # Stufe des nächsten Turniers (0 = Bronze)
const BANNERS := ["f5c518", "e5482f", "2fbf71", "3d8bfd", "a35bff", "ff6fae", "1fd1c1", "f08a24"]


## Skin-Sammlung pro Fahrzeug (19.12.): Einträge "<Fahrzeug>/<Skin-ID>", "*/<ID>" gilt für alle Fahrzeuge.
## Die Start-Skins (Skins.START_OWNED) hat jedes Fahrzeug immer.
var inventory: Array = []
var equipped: Dictionary = Skins.START_EQUIPPED.duplicate()
var loot_boxes := 1
var titles_unlocked: Array = ["neuling"]


## Fahrzeuge: das erste gehört allen, das zweite gibt es im Story-Modus (Kapitel 1 aufs Podest),
## die anderen vor allem aus Loot-Boxen und für Credits im Shop
var veh_owned: Array = [0]
const STORY_VEHICLE := 1
const VEH_PRICES := [0, 8000, 15000, 15000, 15000, 12000, 25000]   # Shop: "für sehr viele Coins" (13.12.)
## Skins direkt im Shop kaufen (Preis nach Seltenheit; exklusive Story-Skins nie)
const SKIN_PRICES := [300, 750, 1500, 3000]
const BOX_BUNDLE := [3, 1100]   # 3 Loot-Boxen zum Paketpreis
## Lokaler Mehrspieler (Spielerauswahl im Menü): [{dev: "pad:0"|"kbm", name, vehicle, color}]
## Im Rennen: Splitscreen (race.gd _setup_split), Gäste fahren die Autos von Spieler 1.
var players: Array = []
## Skins pro Fahrzeug: "Fahrzeugindex" -> {lack, reifen, spur}; equipped = Satz des aktiven Fahrzeugs
var equipped_by: Dictionary = {}
## Belohnungen aus dem letzten Rennen/Cup für das Geschenk-Fenster: [{kind, id, text}]
var rewards: Array = []
## Qualifying vor Einzelrennen und Cup-Rennen (allein, 1 Runde, ohne Gadgets; Zeit = Startplatz)
var quali := true
## Online: zuletzt eingegebene Host-Adresse
var last_ip := ""
## Online: Adresse des dedizierten Kurvenfieber-Servers (leer = Net.DEFAULT_SERVER)
var server_addr := ""
## Online-Rennen: vom Host verteilte Sitzung (leer = Offline-Rennen)
## {track, laps, weather, diff, seed, quali, roster: [{name, veh, col, skin, upg, peer, bot}], grid: [Kart-Index …]}
var session: Dictionary = {}


func is_online() -> bool:
	return not session.is_empty()


func owns_vehicle(i: int) -> bool:
	return veh_owned.has(i)


func unlock_vehicle(i: int) -> bool:
	if veh_owned.has(i) or i < 0 or i >= Vehicles.LIST.size():
		return false
	veh_owned.append(i)
	save_settings()
	return true


func buy_vehicle(i: int) -> bool:
	var price: int = VEH_PRICES[clampi(i, 0, VEH_PRICES.size() - 1)]
	if owns_vehicle(i) or credits < price:
		return false
	credits -= price
	unlock_vehicle(i)
	return true


## Skin-Satz eines Fahrzeugs (Standard: Startlack in der Fahrzeugfarbe, wenn vorhanden)
func skins_for(i: int) -> Dictionary:
	var key := str(i)
	if not equipped_by.has(key):
		var d: Dictionary = Skins.START_EQUIPPED.duplicate()
		var want: String = {1: "lack_rot", 2: "lack_blau"}.get(i, "lack_gelb")
		if owns_skin(want, i):
			d["lack"] = want
		equipped_by[key] = d
	var e: Dictionary = equipped_by[key]
	for kk in Skins.START_EQUIPPED:
		if not owns_skin(str(e.get(kk, "")), i):
			e[kk] = Skins.START_EQUIPPED[kk]
	return e


func skin_key(id: String, veh: int) -> String:
	return "%d/%s" % [veh, id]


## Besitzt man den Skin für dieses Fahrzeug? (veh < 0 = aktives Fahrzeug)
func owns_skin(id: String, veh: int = -1) -> bool:
	if veh < 0:
		veh = vehicle
	return Skins.START_OWNED.has(id) or inventory.has(skin_key(id, veh)) or inventory.has("*/" + id)


## Skin für ein Fahrzeug freischalten (veh = -2: für alle Fahrzeuge)
func grant_skin(id: String, veh: int = -1) -> bool:
	if veh == -1:
		veh = vehicle
	var key := "*/" + id if veh == -2 else skin_key(id, veh)
	if Skins.get_skin(id).is_empty() or inventory.has(key) or (veh >= 0 and owns_skin(id, veh)):
		return false
	inventory.append(key)
	return true


## Skin-IDs, die ein Fahrzeug besitzt
func owned_ids(veh: int = -1) -> Array:
	var out := []
	for id in Skins.LIST:
		if owns_skin(id, veh):
			out.append(id)
	return out


func set_vehicle(i: int) -> void:
	vehicle = clampi(i, 0, Vehicles.LIST.size() - 1)
	sync_equipped()


func sync_equipped() -> void:
	equipped = skins_for(vehicle)
	paint = Skins.color_of(equipped["lack"])   # Farbe hängt am Lack-Skin


func equip(id: String, veh: int = -1) -> void:
	if veh < 0:
		veh = vehicle
	var sk := Skins.get_skin(id)
	if sk.is_empty() or not owns_skin(id, veh):
		return
	skins_for(veh)[sk["kind"]] = id
	sync_equipped()
	save_settings()


func add_reward(kind: String, id: String, text: String) -> void:
	rewards.append({"kind": kind, "id": id, "text": text})


## Loot-Box öffnen (Skin für das Fahrzeug veh, Standard: aktives): Ergebnis {id, rarity, neu, credits, for_veh}
func open_box(rng: RandomNumberGenerator, veh: int = -1) -> Dictionary:
	if veh < 0:
		veh = vehicle
	if loot_boxes <= 0:
		return {}
	loot_boxes -= 1
	stat_fact("boxes")
	# kleine Chance auf ein Fahrzeug, solange noch welche fehlen (Story-Fahrzeug nicht)
	var missing := []
	for vi in Vehicles.LIST.size():
		if not veh_owned.has(vi) and vi != STORY_VEHICLE:
			missing.append(vi)
	if not missing.is_empty() and rng.randf() < Skins.VEHICLE_CHANCE:
		var vi: int = missing[rng.randi() % missing.size()]
		unlock_vehicle(vi)
		return {"id": "veh_%d" % vi, "veh": vi, "rarity": 3, "neu": true, "credits": 0}
	if test_banner or rng.randf() < BANNER_CHANCE:
		var r := rng.randf() * 100.0
		var rar := 0
		for i in Skins.RARITY_WEIGHTS.size():
			r -= Skins.RARITY_WEIGHTS[i]
			if r <= 0.0:
				rar = i
				break
		var bid := Banners.roll(banners_owned, rar, rng)
		if bid != "":
			var fresh_b := not banners_owned.has(bid)
			var cr := 0
			if fresh_b:
				banners_owned.append(bid)
			else:
				cr = Skins.DUPLICATE_CREDITS[rar]
				credits += cr
			save_settings()
			return {"id": bid, "banner": true, "rarity": rar, "neu": fresh_b, "credits": cr}
	var res := Skins.roll(owned_ids(veh), rng)
	res["credits"] = 0
	res["for_veh"] = veh
	if res["neu"]:
		grant_skin(res["id"], veh)
	else:
		res["credits"] = Skins.DUPLICATE_CREDITS[res["rarity"]]
		credits += res["credits"]
	save_settings()
	return res


func skin_price(id: String) -> int:
	var sk := Skins.get_skin(id)
	if sk.is_empty() or sk.get("exclusive", false):
		return 0
	return SKIN_PRICES[clampi(int(sk.get("rarity", 0)), 0, 3)]


func buy_skin(id: String, veh: int = -1) -> bool:
	var p := skin_price(id)
	if p <= 0 or owns_skin(id, veh) or credits < p:
		return false
	credits -= p
	grant_skin(id, veh)
	save_settings()
	return true


# ---------- Wochen-Shop (Dennis 19.12.): 6 verdeckte Karten je Spieler und Woche ----------
## Kein Direktkauf: Skins/Banner gibt es nur aus Loot-Boxen oder hier. Karten zeigen die
## Seltenheit als Farbe, Umdrehen ist kostenlos, danach Kauf mit Credits. Genau eine Karte ist
## legendär. Wechsel jeden Montag 0 Uhr (Ortszeit).
const WEEKLY_RARITIES := [0, 0, 1, 1, 2, 3]
var weekly := {}   # {"week": int (Tag des Montags), "items": [{type, id, veh, rarity, flipped, bought}]}


func _local_days() -> int:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	return int(floor((Time.get_unix_time_from_system() + bias * 60.0) / 86400.0))


func week_start() -> int:
	var d := _local_days()
	return d - posmod(d + 3, 7)   # 1.1.1970 war ein Donnerstag


## Sekunden bis zum nächsten Wechsel
func weekly_left() -> int:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	var now := Time.get_unix_time_from_system() + bias * 60.0
	return maxi(0, int((week_start() + 7) * 86400.0 - now))


func weekly_items() -> Array:
	if int(weekly.get("week", -1)) != week_start():
		_gen_weekly()
	return weekly["items"]


func _gen_weekly() -> void:
	var r := RandomNumberGenerator.new()
	var who := str(profile.get("name", "")).to_lower()
	if has_node("/root/Account") and get_node("/root/Account").user_name != "":
		who = str(get_node("/root/Account").user_name).to_lower()
	r.seed = hash("%s|%d|%d" % [who, week_start(), randi() if who == "" else 0])
	var rars: Array = WEEKLY_RARITIES.duplicate()
	for i in range(rars.size() - 1, 0, -1):   # mischen
		var j := r.randi() % (i + 1)
		var tmp = rars[i]
		rars[i] = rars[j]
		rars[j] = tmp
	var items := []
	var used := {}
	for rar in rars:
		var it := _weekly_pick(int(rar), r, used)
		if not it.is_empty():
			used[str(it["id"]) + "/" + str(it.get("veh", -1))] = true
			items.append(it)
	weekly = {"week": week_start(), "items": items}
	save_settings()


func _weekly_pick(rar: int, r: RandomNumberGenerator, used: Dictionary) -> Dictionary:
	# Legendäre Karte: manchmal ein fehlendes Fahrzeug
	if rar == 3 and r.randf() < 0.3:
		var miss := []
		for vi in Vehicles.LIST.size():
			if not veh_owned.has(vi) and vi != STORY_VEHICLE and not used.has("veh_%d/%d" % [vi, vi]):
				miss.append(vi)
		if not miss.is_empty():
			var vi: int = miss[r.randi() % miss.size()]
			return {"type": "veh", "id": "veh_%d" % vi, "veh": vi, "rarity": 3, "flipped": false, "bought": false}
	if r.randf() < 0.25:
		var bpool := []
		for id in Banners.LIST:
			if int(Banners.LIST[id]["rarity"]) == rar and not banners_owned.has(id) and not used.has(id + "/-1") and Banners.price(id) > 0:
				bpool.append(id)
		if not bpool.is_empty():
			bpool.sort()
			return {"type": "banner", "id": bpool[r.randi() % bpool.size()], "veh": -1, "rarity": rar, "flipped": false, "bought": false}
	var vehs: Array = veh_owned.duplicate()
	vehs.sort()
	var v: int = vehs[r.randi() % vehs.size()]
	var pool := []
	for id in Skins.LIST:
		var sk: Dictionary = Skins.LIST[id]
		if int(sk["rarity"]) == rar and not sk.get("exclusive", false) and skin_price(id) > 0 and not owns_skin(id, v) and not used.has("%s/%d" % [id, v]):
			pool.append(id)
	if pool.is_empty():
		return {}
	pool.sort()
	return {"type": "skin", "id": pool[r.randi() % pool.size()], "veh": v, "rarity": rar, "flipped": false, "bought": false}


func weekly_price(it: Dictionary) -> int:
	match str(it.get("type", "")):
		"veh":
			return int(VEH_PRICES[int(it["veh"])])
		"banner":
			return Banners.price(str(it["id"]))
	return skin_price(str(it["id"]))


func flip_weekly(i: int) -> void:
	var items := weekly_items()
	if i >= 0 and i < items.size():
		items[i]["flipped"] = true
		save_settings()


func buy_weekly(i: int) -> bool:
	var items := weekly_items()
	if i < 0 or i >= items.size():
		return false
	var it: Dictionary = items[i]
	var p := weekly_price(it)
	if it.get("bought", false) or credits < p:
		return false
	match str(it["type"]):
		"veh":
			if veh_owned.has(int(it["veh"])):
				return false
			credits -= p
			unlock_vehicle(int(it["veh"]))
		"banner":
			if banners_owned.has(str(it["id"])):
				return false
			credits -= p
			banners_owned.append(str(it["id"]))
		_:
			if owns_skin(str(it["id"]), int(it["veh"])):
				return false
			credits -= p
			grant_skin(str(it["id"]), int(it["veh"]))
	it["flipped"] = true
	it["bought"] = true
	save_settings()
	return true


func buy_banner(id: String) -> bool:
	var p := Banners.price(id)
	if p <= 0 or banners_owned.has(id) or credits < p:
		return false
	credits -= p
	banners_owned.append(id)
	save_settings()
	return true


## Eigenes Profilbild: Bild laden, mittig quadratisch zuschneiden, 256 px speichern
const AVATAR_PATH := "user://avatar.png"
var test_banner := false   # Test: Box liefert ein Banner (--menupage=box:banner)
var _pic_cache: Texture2D
func set_custom_pic(path: String) -> String:
	var img := Image.new()
	var err := img.load(path)
	if err != OK:
		return "Bild konnte nicht geladen werden"
	var w := img.get_width()
	var h := img.get_height()
	var sz := mini(w, h)
	img = img.get_region(Rect2i((w - sz) / 2, (h - sz) / 2, sz, sz))
	img.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	img.convert(Image.FORMAT_RGBA8)
	if img.save_png(AVATAR_PATH) != OK:
		return "Bild konnte nicht gespeichert werden"
	profile["pic"] = AVATAR_PATH
	_pic_cache = null
	save_settings()
	return ""


## Eigenes Profilbild als Textur (null = keins)
func custom_pic() -> Texture2D:
	if str(profile.get("pic", "")) == "" or not FileAccess.file_exists(AVATAR_PATH):
		return null
	if _pic_cache == null:
		var img := Image.load_from_file(AVATAR_PATH)
		if img != null:
			_pic_cache = ImageTexture.create_from_image(img)
	return _pic_cache


func buy_bundle() -> bool:
	if credits < BOX_BUNDLE[1]:
		return false
	credits -= BOX_BUNDLE[1]
	loot_boxes += BOX_BUNDLE[0]
	save_settings()
	return true


func buy_box() -> bool:
	if credits < Skins.BOX_PRICE:
		return false
	credits -= Skins.BOX_PRICE
	loot_boxes += 1
	save_settings()
	return true


## Feedback-Belohnung aus der Homepage-Verwaltung gutschreiben (Account.feedback_claim).
## rw: {kind: cr|box|xp|lvl|banner|title|skin, amount, item, veh (Fahrzeug-ID oder "*")}. Gibt Texte zurück.
func apply_feedback_reward(rw: Dictionary) -> Array:
	var n := maxi(1, int(rw.get("amount", 0)))
	var item := str(rw.get("item", ""))
	var out := []
	match str(rw.get("kind", "")):
		"cr":
			credits += n
			out.append("+%s Credits" % MenuUI.num(n))
		"box":
			loot_boxes += n
			out.append("+%d Loot-Box%s" % [n, "en" if n > 1 else ""])
		"xp":
			Challenges.add_xp(n)
			out.append("+%s XP" % MenuUI.num(n))
		"lvl":
			for i in n:
				Challenges.level_up_now()
			out.append("LEVEL UP!" if n == 1 else "%d LEVEL UPS!" % n)
		"banner":
			if Banners.LIST.has(item) and not banners_owned.has(item):
				banners_owned.append(item)
			out.append("Banner: " + str(Banners.LIST.get(item, {}).get("name", item)))
		"title":
			if TITLES.has(item) and not titles_unlocked.has(item):
				titles_unlocked.append(item)
			out.append("Titel: " + str(TITLES.get(item, item)))
		"skin":
			var veh := -2
			var vn := "alle Fahrzeuge"
			for i in Vehicles.LIST.size():
				if str(Vehicles.LIST[i]["id"]) == str(rw.get("veh", "*")):
					veh = i
					vn = str(Vehicles.LIST[i]["name"])
			grant_skin(item, veh)
			out.append("%s für %s" % [str(Skins.get_skin(item).get("name", item)), vn])
	save_settings()
	return out


func unlock_title(key: String) -> bool:
	if titles_unlocked.has(key) or not TITLES.has(key):
		return false
	titles_unlocked.append(key)
	save_settings()
	return true


## Spielstand zurücksetzen wie bei einem neuen Spieler (Einstellungen, Steuerung, Grafik bleiben)
func reset_profile() -> void:
	vehicle = 0
	best_times = {}
	story_done = 0
	story_ch = 0
	story_open = 0
	story_best = {}
	story_bonus = []
	story_won = false
	story_prolog = false
	cup_best = {}
	credits = START_CREDITS
	upgrades = {}
	profile = PROFILE_DEFAULT.duplicate()
	banners_owned = []
	weekly = {}
	tour_claimed = []
	stats = {}
	prog = {}
	if FileAccess.file_exists(AVATAR_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(AVATAR_PATH))
	inventory = []
	equipped_by = {}
	veh_owned = [0]
	loot_boxes = 1
	titles_unlocked = ["neuling"]
	tour_tier = 0
	sync_equipped()
	save_settings()


func player_name() -> String:
	var n: String = str(profile.get("name", "")).strip_edges()
	return n if n != "" else "Spieler"
var upgrades := {}        # Fahrzeug-id -> {acc: Stufe, top: ..., handling, weight, fuel}
var last_credits := 0     # Credits aus dem letzten Rennen (für die Ergebnisanzeige)
var cup_idx := 0
var cup_points: Array[int] = []
var cup_log: Array = []   # pro Rennen: Array der Kart-Indizes in Zielreihenfolge
var autopilot := false # nur für automatische Tests: Spieler-Kart fährt per KI
var autotest := 0.0    # nur für automatische Tests: Sekunden Simulation ohne Bild
var shot := 0.0        # nur für automatische Tests: nach x Sekunden Bildschirmfoto speichern
var shot_path := "user://shot.png"
var shot_when := ""      # nur Tests: "fly" (Kanonenflug) oder "wet" (unter Wasser) statt fester Zeit


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	_setup_input()
	_setup_audio()
	apply_video()
	for a in OS.get_cmdline_user_args():
		if a == "--autopilot":
			autopilot = true
		elif a.begins_with("--autotest="):
			autotest = a.split("=")[1].to_float()
		elif a.begins_with("--shot="):
			shot = a.split("=")[1].to_float()
		elif a.begins_with("--shotwhen="):
			shot_when = a.split("=")[1]
		elif a.begins_with("--shotpath="):
			shot_path = a.split("=")[1]
		elif a.begins_with("--bots="):
			bots = a.split("=")[1].to_int()
		elif a.begins_with("--players="):
			# nur Tests: Splitscreen mit n Spielern (Tastatur + Controller 0..2)
			players.clear()
			for j in clampi(a.split("=")[1].to_int(), 1, 4):
				players.append({"dev": ["kbm", "pad:0", "pad:1", "pad:2"][j], "name": "P%d" % (j + 1), "vehicle": [0, 2, 4, 6][j], "color": j})
		elif a.begins_with("--laps="):
			laps = a.split("=")[1].to_int()
		elif a.begins_with("--track="):
			var tv := a.split("=")[1].to_int()
			if tv < 0:
				mode = "cup"
			else:
				mode = "single"
				track_sel = tv
		elif a.begins_with("--mode="):
			mode = a.split("=")[1]
		elif a.begins_with("--chapter="):
			mode = "story"
			story_ch = clampi(a.split("=")[1].to_int(), 0, 9)
		elif a.begins_with("--cup="):
			cup_sel = a.split("=")[1].to_int()
		elif a.begins_with("--diff="):
			difficulty = clampi(a.split("=")[1].to_int(), 0, 3)
		elif a.begins_with("--weather="):
			weather = a.split("=")[1]
	# Modelle, Bausätze und Shader im Hintergrund vorbereiten (gegen Ruckler beim ersten Anzeigen)
	if not Net.dedicated:
		Warmup.start(get_tree())


# ---------- Eingabe: Tastatur + Gamepad (Xbox, PS4/PS5 über SDL-Belegung) ----------
func _setup_input() -> void:
	Controls.apply(binds)
	# Menüs: Kreuz/A bestätigt, Kreis/B zurück (zusätzlich zu Enter/Esc)
	InputMap.action_add_event("ui_accept", _jb(JOY_BUTTON_A))
	InputMap.action_add_event("ui_cancel", _jb(JOY_BUTTON_B))
	# Linker Stick: eigene Menü-Navigation (ein Schritt pro Ausschlag, langsame Wiederholung)
	for a in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		for ev in InputMap.action_get_events(a):
			if ev is InputEventJoypadMotion:
				InputMap.action_erase_event(a, ev)
	var alt_enter := _key(KEY_ENTER)
	alt_enter.alt_pressed = true
	_act("toggle_fullscreen", [_key(KEY_F11), alt_enter], 0.5)


var _nav_dir := ""
var _nav_t := 0.0
const NAV_ON := 0.55
const NAV_OFF := 0.3


func _process(dt: float) -> void:
	_stick_nav(dt)
	if not Net.dedicated:
		stats["playtime"] = float(stats.get("playtime", 0.0)) + dt


# ---------- Statistiken (Dennis 19.12.: sehr detailliert im Profil) ----------
## stats = {playtime, modes: {key: {races, wins, podiums, place_sum, best, field_sum}},
##          tracks: {id: {races, wins}}, vehicles: {id: races}, facts: {...}}
const STAT_MODES := {"story": "Story", "single": "Einzelrennen (lokal)", "cup": "Cup (lokal)", "time": "Zeitrennen",
	"casual_einzel": "Casual · Einzelrennen", "casual_gesamt": "Casual · Gesamtrennen", "casual_chaos": "Casual · Chaos",
	"casual_cup": "Casual · Cup", "freunde": "Mit Freunden", "turnier": "Rennturniere", "ranked": "Ranked"}
var stats := {}
## Level, XP und Herausforderungen (scripts/challenges.gd)
var prog := {}


func _stat_dict(key: String) -> Dictionary:
	if not stats.get(key) is Dictionary:
		stats[key] = {}
	return stats[key]


## Nach jedem Rennen (offline und online) aufrufen
func record_race(info: Dictionary) -> void:
	var mk := str(info.get("mode", "single"))
	var place := int(info.get("place", 0))
	var field := int(info.get("field", 1))
	var modes := _stat_dict("modes")
	var m: Dictionary = modes.get(mk, {"races": 0, "wins": 0, "podiums": 0, "place_sum": 0, "best": 0, "field_sum": 0})
	m["races"] = int(m["races"]) + 1
	m["place_sum"] = int(m["place_sum"]) + place
	m["field_sum"] = int(m.get("field_sum", 0)) + field
	if place == 1 and field > 1:
		m["wins"] = int(m["wins"]) + 1
	if place <= 3 and field > 1:
		m["podiums"] = int(m["podiums"]) + 1
	if int(m["best"]) == 0 or place < int(m["best"]):
		m["best"] = place
	modes[mk] = m
	var tracks := _stat_dict("tracks")
	var tk := str(info.get("track", 0))
	var tr: Dictionary = tracks.get(tk, {"races": 0, "wins": 0})
	tr["races"] = int(tr["races"]) + 1
	if place == 1 and field > 1:
		tr["wins"] = int(tr["wins"]) + 1
	tracks[tk] = tr
	var vehs := _stat_dict("vehicles")
	var vk := str(info.get("veh", vehicle))
	vehs[vk] = int(vehs.get(vk, 0)) + 1
	var f := _stat_dict("facts")
	for k in ["overtakes", "hits", "stops", "falls", "credits", "laps"]:
		f[k] = int(f.get(k, 0)) + int(info.get(k, 0))
	f["km"] = float(f.get("km", 0.0)) + float(info.get("km", 0.0))
	f["race_time"] = float(f.get("race_time", 0.0)) + float(info.get("time", 0.0))
	if place == 1 and field > 1:
		f["streak"] = int(f.get("streak", 0)) + 1
		f["best_streak"] = maxi(int(f.get("best_streak", 0)), int(f["streak"]))
	else:
		f["streak"] = 0
	if place == field and field > 1:
		f["last_places"] = int(f.get("last_places", 0)) + 1
	if int(info.get("start", 0)) > 0 and place == 1 and int(info.get("start", 0)) >= field and field > 1:
		f["from_last_to_first"] = int(f.get("from_last_to_first", 0)) + 1
	f["max_gain"] = maxi(int(f.get("max_gain", 0)), int(info.get("start", place)) - place)
	save_settings()
	if has_node("/root/Account"):
		get_node("/root/Account").push_stats(stats)


## Testturnier-Preise (Client): einmal je Turnier, sobald der Endstand vom Server kommt
const TOUR_PRIZES := [[3, 5000], [2, 2500], [1, 1000]]
var tour_claimed: Array = []
var tour_prize := {}       # zuletzt gewonnener Preis (für die Anzeige im Turnier)

func claim_tour(s: Dictionary) -> void:
	if str(s.get("_phase", "")) != "done":
		return
	var at := int(s.get("_tour_at", 0))
	if at == 0 or tour_claimed.has(at):
		return
	var place := 0
	for e in s.get("_ents", []):
		if not bool(e["bot"]) and int(e["peer"]) == Net.my_id:
			place = int(e["out"])
	if place == 0:
		return
	tour_claimed.append(at)
	stat_fact("tour_played")
	tour_prize = {"place": place}
	if place <= 3:
		var pz: Array = TOUR_PRIZES[place - 1]
		loot_boxes += int(pz[0])
		credits += int(pz[1])
		stat_fact("tour_podium")
		if place == 1:
			stat_fact("tour_wins")
			unlock_title("testturnier_sieger")
			grant_skin("lack_turniersieger", -2)
			grant_skin("spur_turniersieger", -2)
	save_settings()
	if Account.logged_in():
		Account.push_profile()


func stat_fact(key: String, plus: int = 1) -> void:
	var f := _stat_dict("facts")
	f[key] = int(f.get(key, 0)) + plus


func _stick_nav(dt: float) -> void:
	if get_viewport().gui_get_focus_owner() == null:
		_nav_dir = ""
		return
	var x := 0.0
	var y := 0.0
	for d in Input.get_connected_joypads():
		var jx := Input.get_joy_axis(d, JOY_AXIS_LEFT_X)
		var jy := Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)
		if absf(jx) > absf(x):
			x = jx
		if absf(jy) > absf(y):
			y = jy
	var dir := ""
	var lim := NAV_OFF if _nav_dir != "" else NAV_ON
	if maxf(absf(x), absf(y)) >= lim:
		if absf(y) >= absf(x):
			dir = "ui_down" if y > 0.0 else "ui_up"
		else:
			dir = "ui_right" if x > 0.0 else "ui_left"
	if dir == "":
		_nav_dir = ""
		return
	if dir != _nav_dir:
		_nav_dir = dir
		_nav_t = 0.45
		_nav_send(dir)
		return
	_nav_t -= dt
	if _nav_t <= 0.0:
		_nav_t = 0.16
		_nav_send(dir)


func _nav_send(a: String) -> void:
	var ev := InputEventAction.new()
	ev.action = a
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventAction.new()
	up.action = a
	up.pressed = false
	Input.parse_input_event(up)


func _act(action: String, events: Array, dz: float) -> void:
	if InputMap.has_action(action):
		InputMap.erase_action(action)
	InputMap.add_action(action, dz)
	for e in events:
		InputMap.action_add_event(action, e)


func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e


func _jb(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e


func _ja(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	return e


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		toggle_fullscreen()


func toggle_fullscreen() -> void:
	gfx["window"] = "fenster" if gfx["window"] != "fenster" else "vollbild"
	apply_video()
	save_settings()


func pad_name() -> String:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return ""
	return Input.get_joy_name(pads[0])


func rumble(weak: float, strong: float, dur: float) -> void:
	for d in Input.get_connected_joypads():
		Input.start_joy_vibration(d, weak, strong, dur)


func is_cup() -> bool:
	return mode == "cup"


func is_story() -> bool:
	return mode == "story"


var _cups: Array = []


## Cups aus den Kapiteln der Strecken: [{name, sub, tracks}]
func cups() -> Array:
	if _cups.is_empty():
		for c in CUP_NAMES.size():
			_cups.append({"name": CUP_NAMES[c], "sub": CUP_SUB[c], "tracks": []})
		for i in Track.LAYOUTS.size():
			var ch: int = clampi(int(Track.LAYOUTS[i].get("chapter", 1)) - 1, 0, CUP_NAMES.size() - 1)
			_cups[ch]["tracks"].append(i)
	return _cups


func cup_tracks() -> Array:
	return cups()[cup_sel]["tracks"]


func cup_unlocked(c: int) -> bool:
	return c <= story_done


## Cup beendet: Platz merken, bei Podest das nächste Kapitel freischalten. Gibt true zurück, wenn neu freigeschaltet.
func finish_cup(place: int) -> bool:
	cup_best[cup_sel] = mini(cup_best.get(cup_sel, 99), place)
	var unlocked := false
	if place <= 3 and cup_sel + 1 > story_done and cup_sel + 1 < cups().size():
		story_done = cup_sel + 1
		unlocked = true
	if place == 1 and cup_sel == cups().size() - 1:
		if unlock_title("champion"):
			add_reward("titel", "champion", "Titel: " + TITLES["champion"])
	if place <= 3:
		loot_boxes += 1
		add_reward("box", "", "Loot-Box für den Cup-Podestplatz")
	save_settings()
	return unlocked


func set_quality(q: String) -> void:
	gfx["quality"] = q
	for k in QUALITY[q]:
		gfx[k] = QUALITY[q][k]
	apply_video()


func apply_video() -> void:
	var w := get_window()
	if Engine.is_editor_hint() or DisplayServer.get_name() == "headless":
		return
	var forced := "--windowed" in OS.get_cmdline_args()   # Tests/Startparameter: Fenster nicht umschalten
	match "" if forced else String(gfx["window"]):
		"":
			pass
		"vollbild":
			w.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		"randlos":
			w.mode = Window.MODE_FULLSCREEN
		_:
			w.mode = Window.MODE_WINDOWED
			w.size = Vector2i(int(gfx["res"][0]), int(gfx["res"][1]))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if gfx["vsync"] else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(gfx["fps"])
	var vp := get_viewport()
	var aa: String = gfx["aa"]
	vp.msaa_3d = Viewport.MSAA_4X if aa == "msaa" else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if aa == "fxaa" else Viewport.SCREEN_SPACE_AA_DISABLED
	var sc: float = gfx["scale"]
	# 19.12.: "taa" läuft über FSR 2 (auch bei 100 %): schärfer als Godots TAA, ruhige Kanten ohne Flimmern
	var fsr2 := aa == "taa" and OS.get_environment("KF_NOFSR2") == ""
	vp.use_taa = aa == "taa" and not fsr2
	if fsr2:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		vp.fsr_sharpness = 0.35
	else:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if sc < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = sc
	var sh: int = gfx["shadows"]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 8192][clampi(sh, 0, 3)], true)
	vp.positional_shadow_atlas_size = [512, 2048, 4096, 8192][clampi(sh, 0, 3)]
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][clampi(sh, 0, 3)])
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][clampi(sh, 0, 3)])
	gfx_changed.emit()


func _setup_audio() -> void:
	for k in BUSES:
		var nm: String = BUSES[k]
		if AudioServer.get_bus_index(nm) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nm)
			AudioServer.set_bus_send(i, "Master")
	apply_audio()


func apply_audio() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, vol["master"])))
	for k in BUSES:
		var i := AudioServer.get_bus_index(BUSES[k])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, vol[k])))


func veh_upgrades(index: int) -> Dictionary:
	return upgrades.get(Vehicles.LIST[index]["id"], {})


## Kosten der nächsten Stufe (0 = schon maximal)
func upgrade_cost(index: int, key: String) -> int:
	var lv: int = veh_upgrades(index).get(key, 0)
	if lv >= Vehicles.UPGRADE_MAX:
		return 0
	return 250 * (lv + 1)


func buy_upgrade(index: int, key: String) -> bool:
	var c := upgrade_cost(index, key)
	if c <= 0 or credits < c:
		return false
	var id: String = Vehicles.LIST[index]["id"]
	var u: Dictionary = upgrades.get(id, {}).duplicate()
	u[key] = int(u.get(key, 0)) + 1
	upgrades[id] = u
	credits -= c
	save_settings()
	return true


## Credits für ein Rennen: nach Platz, Zeitrennen pauschal, allein ohne Gegner weniger
func race_reward(place: int, field: int) -> int:
	if is_time_trial() or field <= 1:
		return 100
	var base: int = RACE_CREDITS[clampi(place - 1, 0, RACE_CREDITS.size() - 1)]
	if field < 8:
		base = int(base * 0.6)
	return int(base * [0.8, 1.0, 1.3, 1.7][clampi(difficulty, 0, 3)])


## Tageszeit/Wetter einer Strecke: Einstellung oder abwechselnd (Strecke gibt Nacht vor)
func weather_for(track_id: int) -> String:
	if weather != "auto":
		return weather
	if is_story():
		return Story.weather(story_ch)
	var L: Dictionary = Track.LAYOUTS[track_id]
	if L.get("night", false):
		return "nacht"
	if L.has("weather"):
		return L["weather"]
	return ["tag", "tag", "abend", "tag", "regen"][track_id % 5]


func is_time_trial() -> bool:
	return mode == "time"


## Anzahl Gegner im aktuellen Modus
func race_bots() -> int:
	if is_story():
		return 7
	return 0 if is_time_trial() else bots


func current_track() -> int:
	if is_story():
		return Story.track(story_ch)
	if is_cup():
		var tr: Array = cup_tracks()
		return tr[clampi(cup_idx, 0, tr.size() - 1)]
	return track_sel


## Rundenzahl: jede Strecke hat ihre eigene (2 bis 5 Runden, Rennen ca. 3 bis 4:30 min)
func laps_for(track_id: int) -> int:
	var base: int = int(Track.LAYOUTS[track_id].get("laps", 3))
	if is_time_trial():
		return maxi(1, base - 2)
	if laps > 0:
		return laps
	if is_story():
		return base   # Story: immer die normale Renndauer der Strecke
	return clampi(base + laps_adj, 2, 6)


## Tempo-Faktor der Bots je nach Schwierigkeit (08.12.: altes Hardcore = neues Normal)
func bot_skill() -> float:
	var s: float = [1.0, 1.08, 1.12, 1.16][clampi(difficulty, 0, 3)]
	# Bots wachsen mit dem Spieler-Auto mit: Stufen über dem Maximum werden zu Tempo
	s += 0.012 * maxf(0.0, _bot_level() - Vehicles.UPGRADE_MAX)
	if is_story():
		s += Story.skill_offset(story_ch)   # Story: Bots werden von Kapitel zu Kapitel stärker
	return s


## Durchschnittliche Upgrade-Stufe des Spieler-Fahrzeugs
func player_upgrade_level() -> float:
	var u := veh_upgrades(vehicle)
	var t := 0.0
	for key in ["acc", "top", "handling", "weight", "fuel"]:
		t += u.get(key, 0)
	return t / 5.0


## Upgrade-Stufe der Bots (kann über dem Maximum liegen, Rest geht in bot_skill)
func _bot_level() -> float:
	var d := clampi(difficulty, 0, 3)
	var base: float = [1.0, 4.0, 5.0, 5.0][d]
	var off: float = [-1.0, 1.0, 2.0, 3.0][d]
	return maxf(base, player_upgrade_level() + off)


## Fahrzeug-Upgrades der Bots je nach Schwierigkeit und Spieler-Auto
func bot_upgrades() -> Dictionary:
	var n := mini(int(round(_bot_level())), Vehicles.UPGRADE_MAX)
	return {"acc": n, "top": n, "handling": n, "weight": n, "fuel": n}


var _lens := {}


func track_len(track_id: int) -> float:
	if not _lens.has(track_id):
		_lens[track_id] = Track.new(track_id).L
	return _lens[track_id]


func start_cup() -> void:
	cup_idx = 0
	cup_points.clear()
	cup_points.resize(race_bots() + 1)
	cup_points.fill(0)
	cup_log.clear()


## Punkte für ein Rennen vergeben. order = Kart-Indizes in Zielreihenfolge.
func award(order: Array) -> void:
	if cup_points.size() != order.size():
		cup_points.resize(order.size())
	for p in order.size():
		cup_points[order[p]] += POINTS[p] if p < POINTS.size() else 0
	cup_log.append(order)


## Gesamtwertung: Kart-Indizes nach Punkten (bei Gleichstand zählt das letzte Rennen)
func standings() -> Array:
	var idx := []
	for i in cup_points.size():
		idx.append(i)
	var last: Array = cup_log[cup_log.size() - 1] if not cup_log.is_empty() else []
	idx.sort_custom(func(a: int, b: int) -> bool:
		if cup_points[a] != cup_points[b]:
			return cup_points[a] > cup_points[b]
		return last.find(a) < last.find(b))
	return idx


# ---------- Einstellungen speichern ----------
func save_settings() -> void:
	var c := ConfigFile.new()
	c.set_value("race", "bots", bots)
	c.set_value("race", "laps_adj", laps_adj)
	c.set_value("race", "difficulty", difficulty)
	c.set_value("race", "track", track_sel)
	c.set_value("race", "mode", mode)
	c.set_value("garage", "vehicle", vehicle)
	c.set_value("garage", "paint", paint)
	c.set_value("records", "best_times_v2", best_times)
	c.set_value("story", "done", story_done)
	c.set_value("story", "cup_best", cup_best)
	c.set_value("story", "chapter", story_ch)
	c.set_value("story", "open", story_open)
	c.set_value("story", "best", story_best)
	c.set_value("story", "bonus", story_bonus)
	c.set_value("story", "won", story_won)
	c.set_value("story", "prolog", story_prolog)
	c.set_value("race", "cup", cup_sel)
	c.set_value("race", "weather", weather)
	c.set_value("garage", "credits", credits)
	c.set_value("settings", "binds_v3", binds)
	c.set_value("settings", "vol", vol)
	c.set_value("settings", "gfx", gfx)
	c.set_value("garage", "upgrades", upgrades)
	c.set_value("profile", "data", profile)
	c.set_value("profile", "inventory_v2", inventory)
	c.set_value("profile", "equipped_by", equipped_by)
	c.set_value("garage", "owned", veh_owned)
	c.set_value("profile", "boxes", loot_boxes)
	c.set_value("profile", "titles", titles_unlocked)
	c.set_value("profile", "banners", banners_owned)
	c.set_value("shop", "weekly", weekly)
	c.set_value("profile", "stats", stats)
	c.set_value("profile", "progress", prog)
	c.set_value("online", "tour_tier", tour_tier)
	c.set_value("online", "tour_claimed", tour_claimed)
	c.set_value("online", "last_ip", last_ip)
	c.set_value("online", "server_addr", server_addr)
	c.set_value("race", "quali", quali)
	c.save(SAVE_PATH)


func load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(SAVE_PATH) == OK:
		var b: int = c.get_value("race", "bots", 1)
		bots = clampi(b, 0, 7)
		laps_adj = clampi(c.get_value("race", "laps_adj", 0), -1, 1)
		difficulty = clampi(c.get_value("race", "difficulty", 1), 0, 3)
		var tr: int = c.get_value("race", "track", 0)
		if tr >= 0 and tr < Track.LAYOUTS.size():
			track_sel = tr
		var md: String = c.get_value("race", "mode", "cup")
		if md in ["cup", "single", "time", "story"]:
			mode = md
		vehicle = clampi(c.get_value("garage", "vehicle", 0), 0, 6)
		paint = c.get_value("garage", "paint", paint)
		best_times = c.get_value("records", "best_times_v2", {})
		story_done = clampi(c.get_value("story", "done", 0), 0, CUP_NAMES.size() - 1)
		cup_best = c.get_value("story", "cup_best", {})
		story_open = clampi(c.get_value("story", "open", 0), 0, 10)
		story_ch = clampi(c.get_value("story", "chapter", 0), 0, mini(story_open, 9))
		story_best = c.get_value("story", "best", {})
		story_bonus = c.get_value("story", "bonus", [])
		story_won = c.get_value("story", "won", false)
		story_prolog = c.get_value("story", "prolog", false)
		cup_sel = clampi(c.get_value("race", "cup", 0), 0, CUP_NAMES.size() - 1)
		credits = maxi(0, c.get_value("garage", "credits", START_CREDITS))
		binds = Controls.complete(c.get_value("settings", "binds_v3", Controls.defaults()))  # v3: Drift Viereck/L1, Gadget L3/Kreis (07.12.)
		var vl: Dictionary = c.get_value("settings", "vol", {})
		for k in vol:
			vol[k] = clampf(float(vl.get(k, vol[k])), 0.0, 1.0)
		var gf: Dictionary = c.get_value("settings", "gfx", {})
		for k in gfx:
			if gf.has(k):
				gfx[k] = gf[k]
		upgrades = c.get_value("garage", "upgrades", {})
		var pr: Dictionary = c.get_value("profile", "data", {})
		for k in profile:
			if pr.has(k):
				profile[k] = pr[k]
		inventory = c.get_value("profile", "inventory_v2", [])   # alte Sammlung (für alle Fahrzeuge) verfällt (Dennis 19.12.)
		equipped_by = c.get_value("profile", "equipped_by", {})
		if equipped_by.is_empty() and c.has_section_key("profile", "equipped"):
			equipped_by[str(vehicle)] = c.get_value("profile", "equipped")   # alter Speicherstand: ein Satz für alle
		veh_owned = c.get_value("garage", "owned", [0])
		if not veh_owned.has(0):
			veh_owned.append(0)
		if not veh_owned.has(vehicle):
			vehicle = 0
		loot_boxes = int(c.get_value("profile", "boxes", loot_boxes))
		titles_unlocked = c.get_value("profile", "titles", titles_unlocked)
		banners_owned = c.get_value("profile", "banners", [])
		weekly = c.get_value("shop", "weekly", {})
		stats = c.get_value("profile", "stats", {})
		var pg = c.get_value("profile", "progress", {})
		prog = pg if pg is Dictionary else {}
		tour_tier = clampi(int(c.get_value("online", "tour_tier", 0)), 0, RANKS.size() - 1)
		tour_claimed = c.get_value("online", "tour_claimed", [])
		last_ip = str(c.get_value("online", "last_ip", ""))
		server_addr = str(c.get_value("online", "server_addr", ""))
		quali = bool(c.get_value("race", "quali", true))
		for key in inventory.duplicate():
			var parts := str(key).split("/")
			if parts.size() != 2 or Skins.get_skin(parts[1]).is_empty():
				inventory.erase(key)
		sync_equipped()
		var w: String = c.get_value("race", "weather", "auto")
		if w in ["auto", "tag", "abend", "nacht", "regen"]:
			weather = w


# ---------- Gemeinsames Aussehen der Menüs ----------
func sb(c: Color, r: int = 12, border: int = 0, bc: Color = Color.TRANSPARENT, margin: float = 14.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	if border > 0:
		s.set_border_width_all(border)
		s.border_color = bc
	s.set_content_margin_all(margin)
	return s


var font_m: Font
var font_b: Font
var font_x: Font


func _font(path: String) -> Font:
	if not ResourceLoader.exists(path):
		return ThemeDB.fallback_font
	var f: FontFile = load(path)
	f.fallbacks = [ThemeDB.fallback_font]   # Pfeile und Symbole aus der Standardschrift
	return f


## Schriften: m = Fließtext (Saira Semi Condensed), b = Buttons (Saira Bold), x = große Titel (Racing Sans One)
func fonts() -> void:
	if font_m == null:
		font_m = _font("res://assets/fonts/SairaSemiCondensed-Medium.ttf")
		font_b = _font("res://assets/fonts/SairaSemiCondensed-Bold.ttf")
		font_x = _font("res://assets/fonts/RacingSansOne-Regular.ttf")


func make_theme() -> Theme:
	fonts()
	var th := Theme.new()
	th.default_font = font_m
	th.set_font("font", "Button", font_b)
	th.set_font_size("font_size", "Button", 30)
	th.set_stylebox("normal", "Button", sb(Color("24382b"), 12, 3, Color("3e5d48")))
	th.set_stylebox("hover", "Button", sb(Color("2e4a37"), 12, 3, YEL))
	th.set_stylebox("pressed", "Button", sb(RED, 12, 3, RED))
	th.set_stylebox("hover_pressed", "Button", sb(RED, 12, 3, YEL))
	th.set_stylebox("focus", "Button", sb(Color(0, 0, 0, 0), 12, 5, YEL))
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		th.set_color(n, "Button", Color.WHITE)
	th.set_stylebox("panel", "PanelContainer", sb(Color(0.086, 0.15, 0.11, 0.95), 18, 4, YEL, 28.0))
	th.set_font_size("font_size", "Label", 26)
	return th


func label(txt: String, size: int, col: Color = Color.WHITE, outline: int = 6) -> Label:
	var l := Label.new()
	l.text = txt
	fonts()
	if size >= 44:
		l.add_theme_font_override("font", font_x)
	elif size >= 28:
		l.add_theme_font_override("font", font_b)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	return l


## Anzeigename der Hauptbelegung einer Aktion (Controller, wenn einer angeschlossen ist)
func bind_name(action: String) -> String:
	var dev := "pad" if not Input.get_connected_joypads().is_empty() else "key"
	var b: Array = binds.get(dev, {}).get(action, [{}, {}])
	for x in b:
		if x is Dictionary and not x.is_empty():
			return Controls.label(x)
	return "–"
