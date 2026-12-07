class_name Skins
extends RefCounted
## Skins für Fahrzeuge: Lackierung (Farbe hängt am Skin, auch mit Muster), Reifen, Boost-Spur.
## Seltenheit: 0 Gewöhnlich (weiß), 1 Selten (gelb), 2 Episch (grün), 3 Legendär (lila).
## Darstellung von Muster/Reifen/Spur macht der Grafik-Thread (Visuals liest Game.equipped).

const RARITY_NAMES := ["Gewöhnlich", "Selten", "Episch", "Legendär"]
const RARITY_COLS := [Color("e8e8e8"), Color("f5c518"), Color("2fbf71"), Color("a35bff")]
const RARITY_WEIGHTS := [60.0, 26.0, 10.5, 3.5]   # Loot-Box: Chance je Stufe (Prozent)
const KINDS := [["lack", "Lackierung"], ["reifen", "Reifen"], ["spur", "Boost-Spur"]]
const BOX_PRICE := 400
const DUPLICATE_CREDITS := [60, 150, 300, 600]

## id: {kind, name, rarity, color, color2, pattern, finish}
## pattern: "" (einfarbig), streifen, rennstreifen, karo, flammen, camo, zickzack, sterne
## finish: glanz, matt, metallic, perl, chrom
const LIST := {
	"lack_gelb": {"kind": "lack", "name": "Kurvengelb", "rarity": 0, "color": "f5c518", "finish": "glanz"},
	"lack_rot": {"kind": "lack", "name": "Signalrot", "rarity": 0, "color": "e5482f", "finish": "glanz"},
	"lack_blau": {"kind": "lack", "name": "Himmelblau", "rarity": 0, "color": "3d8bfd", "finish": "glanz"},
	"lack_weiss": {"kind": "lack", "name": "Polarweiß", "rarity": 0, "color": "eef1f4", "finish": "glanz"},
	"lack_schwarz": {"kind": "lack", "name": "Asphaltschwarz", "rarity": 0, "color": "22252b", "finish": "glanz"},
	"lack_gruen_matt": {"kind": "lack", "name": "Waldgrün matt", "rarity": 1, "color": "2f6b3a", "finish": "matt"},
	"lack_orange_met": {"kind": "lack", "name": "Sonnenorange metallic", "rarity": 1, "color": "f08a24", "finish": "metallic"},
	"lack_tuerkis": {"kind": "lack", "name": "Lagune", "rarity": 1, "color": "1fd1c1", "finish": "metallic"},
	"lack_rennstreifen": {"kind": "lack", "name": "Rennstreifen", "rarity": 1, "color": "3d8bfd", "color2": "eef1f4", "pattern": "rennstreifen", "finish": "glanz"},
	"lack_karo": {"kind": "lack", "name": "Zielflagge", "rarity": 2, "color": "eef1f4", "color2": "22252b", "pattern": "karo", "finish": "glanz"},
	"lack_camo": {"kind": "lack", "name": "Waldpass-Tarnung", "rarity": 2, "color": "4d6b3c", "color2": "2b3a24", "pattern": "camo", "finish": "matt"},
	"lack_zickzack": {"kind": "lack", "name": "Kurvenfieber", "rarity": 2, "color": "e5482f", "color2": "f5c518", "pattern": "zickzack", "finish": "glanz"},
	"lack_flammen": {"kind": "lack", "name": "Lila Flammen", "rarity": 3, "color": "2a1640", "color2": "a35bff", "pattern": "flammen", "finish": "perl"},
	"lack_gold": {"kind": "lack", "name": "Velaria-Gold", "rarity": 3, "color": "d4a92a", "finish": "chrom"},
	"lack_sterne": {"kind": "lack", "name": "Nachtfahrt", "rarity": 3, "color": "0b1430", "color2": "f5c518", "pattern": "sterne", "finish": "perl"},
	"reifen_standard": {"kind": "reifen", "name": "Standard", "rarity": 0, "color": "1b1b1f"},
	"reifen_profil": {"kind": "reifen", "name": "Grobstollen", "rarity": 0, "color": "26262b"},
	"reifen_weisswand": {"kind": "reifen", "name": "Weißwand", "rarity": 1, "color": "1b1b1f", "color2": "eef1f4"},
	"reifen_gelb": {"kind": "reifen", "name": "Gelbe Flanke", "rarity": 1, "color": "1b1b1f", "color2": "f5c518"},
	"reifen_neon": {"kind": "reifen", "name": "Neonring", "rarity": 2, "color": "1b1b1f", "color2": "1fd1c1"},
	"reifen_gold": {"kind": "reifen", "name": "Goldfelge", "rarity": 3, "color": "1b1b1f", "color2": "d4a92a"},
	"spur_standard": {"kind": "spur", "name": "Flamme", "rarity": 0, "color": "ffb347"},
	"spur_blau": {"kind": "spur", "name": "Blaues Feuer", "rarity": 1, "color": "3d8bfd"},
	"spur_gruen": {"kind": "spur", "name": "Giftgrün", "rarity": 2, "color": "2fbf71"},
	"spur_regenbogen": {"kind": "spur", "name": "Regenbogen", "rarity": 3, "color": "ff6fae", "color2": "1fd1c1"},
}

const START_OWNED := ["lack_gelb", "lack_rot", "lack_blau", "reifen_standard", "spur_standard"]
const START_EQUIPPED := {"lack": "lack_gelb", "reifen": "reifen_standard", "spur": "spur_standard"}


static func get_skin(id: String) -> Dictionary:
	return LIST.get(id, {})


static func color_of(id: String) -> Color:
	return Color(str(get_skin(id).get("color", "f5c518")))


static func rarity_of(id: String) -> int:
	return int(get_skin(id).get("rarity", 0))


static func rarity_col(id: String) -> Color:
	return RARITY_COLS[rarity_of(id)]


static func of_kind(kind: String) -> Array:
	var out := []
	for id in LIST:
		if LIST[id]["kind"] == kind:
			out.append(id)
	out.sort_custom(func(a, b): return rarity_of(a) < rarity_of(b) or (rarity_of(a) == rarity_of(b) and a < b))
	return out


## Loot-Box ziehen: Seltenheit nach RARITY_WEIGHTS, dann ein Skin dieser Stufe.
## Gibt {id, rarity, neu} zurück; doppelte Skins bringen Credits (DUPLICATE_CREDITS).
static func roll(owned: Array, rng: RandomNumberGenerator) -> Dictionary:
	var r := rng.randf() * 100.0
	var rar := 0
	for i in RARITY_WEIGHTS.size():
		r -= RARITY_WEIGHTS[i]
		if r <= 0.0:
			rar = i
			break
	var pool := []
	var fresh := []
	for id in LIST:
		if int(LIST[id]["rarity"]) == rar:
			pool.append(id)
			if not owned.has(id):
				fresh.append(id)
	# neue Skins bevorzugen (3 von 4 Fällen), damit man die Sammlung füllt
	var pick_from: Array = fresh if not fresh.is_empty() and rng.randf() < 0.75 else pool
	var id: String = pick_from[rng.randi() % pick_from.size()]
	return {"id": id, "rarity": rar, "neu": not owned.has(id)}
