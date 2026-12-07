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
const VEHICLE_CHANCE := 0.06   # Loot-Box: Chance auf ein noch fehlendes Fahrzeug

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
	# 07.12. abends: mehr Auswahl (neue Muster graffiti, spritzer, blitze, punkte, waben, carbon, verlauf, tribal, pixel, wellen macht der Grafik-Thread)
	"lack_sand": {"kind": "lack", "name": "Schluchtsand", "rarity": 0, "color": "d9b77a", "finish": "matt"},
	"lack_grau": {"kind": "lack", "name": "Betongrau", "rarity": 0, "color": "8a8f96", "finish": "matt"},
	"lack_pink": {"kind": "lack", "name": "Bonbonpink", "rarity": 0, "color": "ff6fae", "finish": "glanz"},
	"lack_lila": {"kind": "lack", "name": "Abendlila", "rarity": 0, "color": "7a4cc2", "finish": "glanz"},
	"lack_mint": {"kind": "lack", "name": "Minze", "rarity": 0, "color": "8fe3c0", "finish": "glanz"},
	"lack_streifen_rot": {"kind": "lack", "name": "Seitenstreifen", "rarity": 0, "color": "eef1f4", "color2": "e5482f", "pattern": "streifen", "finish": "glanz"},
	"lack_blau_met": {"kind": "lack", "name": "Stausee metallic", "rarity": 1, "color": "1f4fa8", "finish": "metallic"},
	"lack_bronze": {"kind": "lack", "name": "Bronze", "rarity": 1, "color": "a8672e", "finish": "metallic"},
	"lack_punkte": {"kind": "lack", "name": "Konfetti", "rarity": 1, "color": "eef1f4", "color2": "ff6fae", "pattern": "punkte", "finish": "glanz"},
	"lack_verlauf_sonne": {"kind": "lack", "name": "Sonnenuntergang", "rarity": 1, "color": "f08a24", "color2": "a35bff", "pattern": "verlauf", "finish": "perl"},
	"lack_rennstreifen_rot": {"kind": "lack", "name": "Rennstreifen Rot", "rarity": 1, "color": "22252b", "color2": "e5482f", "pattern": "rennstreifen", "finish": "glanz"},
	"lack_camo_wueste": {"kind": "lack", "name": "Wüstentarnung", "rarity": 1, "color": "c9a66b", "color2": "7d6440", "pattern": "camo", "finish": "matt"},
	"lack_carbon": {"kind": "lack", "name": "Carbon", "rarity": 1, "color": "1b1d22", "color2": "3a3e46", "pattern": "carbon", "finish": "glanz"},
	"lack_graffiti_bunt": {"kind": "lack", "name": "Graffiti Altstadt", "rarity": 2, "color": "eef1f4", "color2": "1fd1c1", "pattern": "graffiti", "finish": "glanz"},
	"lack_graffiti_nacht": {"kind": "lack", "name": "Graffiti Nachtschicht", "rarity": 2, "color": "1b1d22", "color2": "f5c518", "pattern": "graffiti", "finish": "matt"},
	"lack_spritzer": {"kind": "lack", "name": "Farbspritzer", "rarity": 2, "color": "eef1f4", "color2": "e5482f", "pattern": "spritzer", "finish": "glanz"},
	"lack_blitze": {"kind": "lack", "name": "Gewitter", "rarity": 2, "color": "1f2a4a", "color2": "f5c518", "pattern": "blitze", "finish": "perl"},
	"lack_waben": {"kind": "lack", "name": "Bienenstock", "rarity": 2, "color": "f5c518", "color2": "22252b", "pattern": "waben", "finish": "glanz"},
	"lack_pixel": {"kind": "lack", "name": "Pixelrausch", "rarity": 2, "color": "3d8bfd", "color2": "2fbf71", "pattern": "pixel", "finish": "glanz"},
	"lack_wellen": {"kind": "lack", "name": "Küstenwelle", "rarity": 2, "color": "1fd1c1", "color2": "eef1f4", "pattern": "wellen", "finish": "perl"},
	"lack_tribal": {"kind": "lack", "name": "Tribal", "rarity": 3, "color": "22252b", "color2": "e5482f", "pattern": "tribal", "finish": "perl"},
	"lack_graffiti_gold": {"kind": "lack", "name": "Graffiti Velaria-Gold", "rarity": 3, "color": "d4a92a", "color2": "22252b", "pattern": "graffiti", "finish": "chrom"},
	"lack_chrom_blau": {"kind": "lack", "name": "Eisblau Chrom", "rarity": 3, "color": "8fd3ff", "finish": "chrom"},
	"lack_flammen_blau": {"kind": "lack", "name": "Blaue Flammen", "rarity": 3, "color": "0b1430", "color2": "3d8bfd", "pattern": "flammen", "finish": "perl"},
	"reifen_standard": {"kind": "reifen", "name": "Standard", "rarity": 0, "color": "1b1b1f"},
	"reifen_profil": {"kind": "reifen", "name": "Grobstollen", "rarity": 0, "color": "26262b"},
	"reifen_weisswand": {"kind": "reifen", "name": "Weißwand", "rarity": 1, "color": "1b1b1f", "color2": "eef1f4"},
	"reifen_gelb": {"kind": "reifen", "name": "Gelbe Flanke", "rarity": 1, "color": "1b1b1f", "color2": "f5c518"},
	"reifen_neon": {"kind": "reifen", "name": "Neonring", "rarity": 2, "color": "1b1b1f", "color2": "1fd1c1"},
	"reifen_gold": {"kind": "reifen", "name": "Goldfelge", "rarity": 3, "color": "1b1b1f", "color2": "d4a92a"},
	"reifen_rot": {"kind": "reifen", "name": "Rote Flanke", "rarity": 0, "color": "1b1b1f", "color2": "e5482f"},
	"reifen_slick": {"kind": "reifen", "name": "Slick", "rarity": 0, "color": "141417"},
	"reifen_blau": {"kind": "reifen", "name": "Blaue Felge", "rarity": 1, "color": "1b1b1f", "color2": "3d8bfd"},
	"reifen_weiss": {"kind": "reifen", "name": "Weiße Felge", "rarity": 1, "color": "1b1b1f", "color2": "eef1f4"},
	"reifen_pink": {"kind": "reifen", "name": "Pinkring", "rarity": 2, "color": "1b1b1f", "color2": "ff6fae"},
	"reifen_lila": {"kind": "reifen", "name": "Lila Neon", "rarity": 2, "color": "1b1b1f", "color2": "a35bff"},
	"reifen_chrom": {"kind": "reifen", "name": "Chromfelge", "rarity": 3, "color": "1b1b1f", "color2": "dfe6ee"},
	"spur_standard": {"kind": "spur", "name": "Flamme", "rarity": 0, "color": "ffb347"},
	"spur_blau": {"kind": "spur", "name": "Blaues Feuer", "rarity": 1, "color": "3d8bfd"},
	"spur_gruen": {"kind": "spur", "name": "Giftgrün", "rarity": 2, "color": "2fbf71"},
	"spur_regenbogen": {"kind": "spur", "name": "Regenbogen", "rarity": 3, "color": "ff6fae", "color2": "1fd1c1"},
	"spur_rot": {"kind": "spur", "name": "Glut", "rarity": 0, "color": "e5482f"},
	"spur_weiss": {"kind": "spur", "name": "Dampf", "rarity": 0, "color": "eef1f4"},
	"spur_gelb": {"kind": "spur", "name": "Funkenregen", "rarity": 1, "color": "f5c518"},
	"spur_pink": {"kind": "spur", "name": "Zuckerwatte", "rarity": 1, "color": "ff6fae"},
	"spur_lila": {"kind": "spur", "name": "Lila Plasma", "rarity": 2, "color": "a35bff"},
	"spur_tuerkis": {"kind": "spur", "name": "Gletscher", "rarity": 2, "color": "1fd1c1"},
	"spur_gold": {"kind": "spur", "name": "Goldstaub", "rarity": 3, "color": "d4a92a", "color2": "fff1b0"},
	# Story-Belohnungen (exclusive: nie in Loot-Boxen): Silberlack fürs Story-Fahrzeug, Spur für alle 10 Bonusziele
	"lack_komet": {"kind": "lack", "name": "Silberner Komet", "rarity": 3, "color": "c9d1da", "finish": "chrom", "exclusive": true},
	"spur_silberschweif": {"kind": "spur", "name": "Silberschweif", "rarity": 3, "color": "dfe6ee", "color2": "8fd3ff", "exclusive": true},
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
		if int(LIST[id]["rarity"]) == rar and not LIST[id].get("exclusive", false):
			pool.append(id)
			if not owned.has(id):
				fresh.append(id)
	# neue Skins bevorzugen (3 von 4 Fällen), damit man die Sammlung füllt
	var pick_from: Array = fresh if not fresh.is_empty() and rng.randf() < 0.75 else pool
	var id: String = pick_from[rng.randi() % pick_from.size()]
	return {"id": id, "rarity": rar, "neu": not owned.has(id)}
