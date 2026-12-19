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
## pattern: siehe Visuals.PATTERNS (bewegte: Visuals.ANIMATED); color3 = dritte Farbe, glow = Leuchten, speed = Tempo
## Reifen: glow = leuchtende Felge. Spur: style = funken, wolke, plasma, regenbogen, komet, doppel, sterne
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
	# 19.12.: großer Ausbau (bewegte Muster, Neon, mehr Reifen und Spur-Stile)
	"lack_neon_cyan": {"kind": "lack", "name": "Neonfieber Cyan", "rarity": 2, "color": "12161f", "color2": "1fe8ff", "pattern": "neon", "finish": "glanz", "glow": 3.0},
	"lack_neon_pink": {"kind": "lack", "name": "Neonfieber Pink", "rarity": 2, "color": "160f1c", "color2": "ff3fb4", "pattern": "neon", "finish": "glanz", "glow": 3.0},
	"lack_neon_gruen": {"kind": "lack", "name": "Neonfieber Gift", "rarity": 2, "color": "0f1612", "color2": "4dff6a", "pattern": "neon", "finish": "matt", "glow": 3.0},
	"lack_lava": {"kind": "lack", "name": "Vulkanherz", "rarity": 3, "color": "1a0d0a", "color2": "ff4a12", "color3": "ffd23f", "pattern": "lava", "finish": "matt", "glow": 3.5},
	"lack_lava_blau": {"kind": "lack", "name": "Blaue Glut", "rarity": 3, "color": "0b0f1c", "color2": "2f7bff", "color3": "a8f0ff", "pattern": "lava", "finish": "matt", "glow": 3.5},
	"lack_plasma": {"kind": "lack", "name": "Plasmasturm", "rarity": 3, "color": "2a0f4a", "color2": "ff3fb4", "color3": "1fe8ff", "pattern": "plasma", "finish": "perl", "glow": 1.2},
	"lack_plasma_sunset": {"kind": "lack", "name": "Abendplasma", "rarity": 2, "color": "3a1206", "color2": "ff8a1f", "color3": "ffd23f", "pattern": "plasma", "finish": "perl", "glow": 0.8},
	"lack_regenbogen": {"kind": "lack", "name": "Regenbogenrausch", "rarity": 3, "color": "eef1f4", "color2": "eef1f4", "pattern": "regenbogen", "finish": "perl"},
	"lack_regenbogen_chrom": {"kind": "lack", "name": "Prisma Chrom", "rarity": 3, "color": "c9d1da", "color2": "eef1f4", "pattern": "regenbogen", "finish": "chrom", "speed": 0.6},
	"lack_digital": {"kind": "lack", "name": "Datenregen", "rarity": 3, "color": "050a07", "color2": "3dff7a", "pattern": "digital", "finish": "matt", "glow": 4.0},
	"lack_digital_rot": {"kind": "lack", "name": "Systemfehler", "rarity": 2, "color": "0d0506", "color2": "ff2a3a", "pattern": "digital", "finish": "matt", "glow": 4.0, "speed": 1.4},
	"lack_feuer": {"kind": "lack", "name": "Inferno", "rarity": 3, "color": "161616", "color2": "ff5a12", "color3": "ffe14a", "pattern": "feuer", "finish": "glanz", "glow": 2.5},
	"lack_feuer_blau": {"kind": "lack", "name": "Blaues Inferno", "rarity": 3, "color": "0b0f1c", "color2": "2f9bff", "color3": "dff6ff", "pattern": "feuer", "finish": "glanz", "glow": 2.5},
	"lack_feuer_gruen": {"kind": "lack", "name": "Hexenfeuer", "rarity": 2, "color": "0e140e", "color2": "3dff7a", "color3": "e6ff5a", "pattern": "feuer", "finish": "matt", "glow": 2.5},
	"lack_galaxie": {"kind": "lack", "name": "Milchstraße", "rarity": 3, "color": "070b1f", "color2": "7a4cff", "color3": "ff6fd0", "pattern": "galaxie", "finish": "perl", "glow": 1.5},
	"lack_galaxie_gruen": {"kind": "lack", "name": "Ferne Nebel", "rarity": 2, "color": "05121a", "color2": "1fd1c1", "color3": "a35bff", "pattern": "galaxie", "finish": "perl", "glow": 1.5},
	"lack_flut": {"kind": "lack", "name": "Sturmflut", "rarity": 2, "color": "eef1f4", "color2": "1f6fd1", "color3": "eef1f4", "pattern": "flut", "finish": "glanz", "glow": 0.3},
	"lack_flut_lava": {"kind": "lack", "name": "Magmaflut", "rarity": 3, "color": "22252b", "color2": "ff4a12", "color3": "ffd23f", "pattern": "flut", "finish": "matt", "glow": 2.0},
	"lack_hologramm": {"kind": "lack", "name": "Hologramm", "rarity": 3, "color": "b8c4d6", "color2": "8fd3ff", "pattern": "hologramm", "finish": "chrom", "glow": 1.2},
	"lack_hologramm_gold": {"kind": "lack", "name": "Goldhologramm", "rarity": 3, "color": "d4a92a", "color2": "fff1b0", "pattern": "hologramm", "finish": "chrom", "glow": 1.0},
	"lack_gewitter": {"kind": "lack", "name": "Superzelle", "rarity": 3, "color": "141b33", "color2": "bfe3ff", "pattern": "gewitter", "finish": "perl", "glow": 3.0},
	"lack_gewitter_lila": {"kind": "lack", "name": "Violetter Sturm", "rarity": 2, "color": "1a0f2a", "color2": "d08bff", "pattern": "gewitter", "finish": "perl", "glow": 3.0},
	"lack_platine": {"kind": "lack", "name": "Schaltkreis", "rarity": 2, "color": "0d2216", "color2": "4dff9a", "pattern": "platine", "finish": "matt", "glow": 2.5},
	"lack_platine_gold": {"kind": "lack", "name": "Goldplatine", "rarity": 3, "color": "0b0e14", "color2": "f5c518", "pattern": "platine", "finish": "glanz", "glow": 2.5},
	"lack_nordlicht": {"kind": "lack", "name": "Nordlicht", "rarity": 3, "color": "061021", "color2": "3dffb0", "color3": "a35bff", "pattern": "nordlicht", "finish": "perl", "glow": 1.5, "speed": 1.0},
	"lack_nordlicht_rot": {"kind": "lack", "name": "Polarnacht", "rarity": 2, "color": "0d0a1a", "color2": "ff3f6a", "color3": "f5c518", "pattern": "nordlicht", "finish": "perl", "glow": 1.5},
	"lack_wabenpuls": {"kind": "lack", "name": "Bienenschwarm", "rarity": 2, "color": "22252b", "color2": "f5c518", "color3": "fff1b0", "pattern": "wabenpuls", "finish": "glanz", "glow": 1.5},
	"lack_wabenpuls_cyan": {"kind": "lack", "name": "Energieschild", "rarity": 3, "color": "0b1430", "color2": "1fe8ff", "color3": "eef1f4", "pattern": "wabenpuls", "finish": "perl", "glow": 2.0},
	"lack_glitch": {"kind": "lack", "name": "Bildstörung", "rarity": 3, "color": "101014", "color2": "ff3fb4", "color3": "1fe8ff", "pattern": "glitch", "finish": "matt", "glow": 2.5},
	"lack_sonar": {"kind": "lack", "name": "Echolot", "rarity": 2, "color": "0b1c26", "color2": "1fe8ff", "pattern": "sonar", "finish": "perl", "glow": 2.5},
	"lack_sonar_rot": {"kind": "lack", "name": "Radarfalle", "rarity": 2, "color": "1c0b0b", "color2": "ff3a2a", "pattern": "sonar", "finish": "matt", "glow": 2.5},
	"lack_fluessigmetall": {"kind": "lack", "name": "Quecksilber", "rarity": 3, "color": "9aa4ae", "color2": "eef3f8", "pattern": "fluessigmetall", "finish": "metallic"},
	"lack_fluessiggold": {"kind": "lack", "name": "Flüssiggold", "rarity": 3, "color": "8a6a1a", "color2": "ffd96a", "pattern": "fluessigmetall", "finish": "metallic"},
	"lack_tiger": {"kind": "lack", "name": "Säbelzahn", "rarity": 2, "color": "f08a24", "color2": "15151a", "pattern": "tiger", "finish": "glanz"},
	"lack_tiger_weiss": {"kind": "lack", "name": "Schneetiger", "rarity": 2, "color": "eef1f4", "color2": "1b1d22", "pattern": "tiger", "finish": "perl"},
	"lack_zebra": {"kind": "lack", "name": "Zebra", "rarity": 1, "color": "eef1f4", "color2": "15151a", "pattern": "zebra", "finish": "glanz"},
	"lack_zebra_neon": {"kind": "lack", "name": "Neon-Zebra", "rarity": 2, "color": "15151a", "color2": "ff3fb4", "pattern": "zebra", "finish": "glanz", "glow": 1.5},
	"lack_splitter": {"kind": "lack", "name": "Scherbenmosaik", "rarity": 2, "color": "1f2a4a", "color2": "3d8bfd", "color3": "8fd3ff", "pattern": "splitter", "finish": "glanz"},
	"lack_splitter_rot": {"kind": "lack", "name": "Glutscherben", "rarity": 2, "color": "2a0c0c", "color2": "e5482f", "color3": "f5c518", "pattern": "splitter", "finish": "metallic"},
	"lack_sonnenstrahl": {"kind": "lack", "name": "Morgenrot", "rarity": 1, "color": "f5c518", "color2": "e5482f", "pattern": "sonnenstrahl", "finish": "glanz"},
	"lack_sonnenstrahl_blau": {"kind": "lack", "name": "Polarstern", "rarity": 1, "color": "eef1f4", "color2": "3d8bfd", "pattern": "sonnenstrahl", "finish": "glanz"},
	"lack_halbton": {"kind": "lack", "name": "Comic", "rarity": 1, "color": "f5c518", "color2": "15151a", "pattern": "halbton", "finish": "glanz"},
	"lack_halbton_pink": {"kind": "lack", "name": "Pop-Art", "rarity": 1, "color": "1fd1c1", "color2": "ff3fb4", "pattern": "halbton", "finish": "glanz"},
	"lack_chamaeleon": {"kind": "lack", "name": "Chamäleon", "rarity": 3, "color": "1a5b3a", "color2": "3d4cc2", "color3": "a35bff", "pattern": "chamaeleon", "finish": "perl"},
	"lack_chamaeleon_feuer": {"kind": "lack", "name": "Feuerkäfer", "rarity": 3, "color": "7a1a0a", "color2": "f5a11a", "color3": "2fbf71", "pattern": "chamaeleon", "finish": "perl"},
	"lack_kristall": {"kind": "lack", "name": "Eiskristall", "rarity": 2, "color": "8fd3ff", "color2": "eef8ff", "color3": "ffffff", "pattern": "kristall", "finish": "chrom"},
	"lack_kristall_lila": {"kind": "lack", "name": "Amethyst", "rarity": 2, "color": "5a2a8a", "color2": "b48cff", "color3": "eef1f4", "pattern": "kristall", "finish": "metallic"},
	"lack_marmor": {"kind": "lack", "name": "Carrara", "rarity": 1, "color": "eef1f4", "color2": "5a5f66", "pattern": "marmor", "finish": "glanz"},
	"lack_marmor_schwarz": {"kind": "lack", "name": "Nachtmarmor", "rarity": 2, "color": "15151a", "color2": "d4a92a", "pattern": "marmor", "finish": "glanz"},
	"lack_schuppen": {"kind": "lack", "name": "Drachenhaut", "rarity": 3, "color": "0d3a22", "color2": "3dd17a", "color3": "d4a92a", "pattern": "schuppen", "finish": "perl"},
	"lack_schuppen_rot": {"kind": "lack", "name": "Feuerdrache", "rarity": 3, "color": "3a0b0b", "color2": "ff4a12", "color3": "f5c518", "pattern": "schuppen", "finish": "perl"},
	"lack_diagonal": {"kind": "lack", "name": "Warnband", "rarity": 0, "color": "f5c518", "color2": "15151a", "pattern": "diagonal", "finish": "matt"},
	"lack_diagonal_rot": {"kind": "lack", "name": "Absperrung", "rarity": 0, "color": "eef1f4", "color2": "e5482f", "pattern": "diagonal", "finish": "glanz"},
	"lack_doppelstreifen": {"kind": "lack", "name": "Le-Mans-Linie", "rarity": 1, "color": "0b2a5a", "color2": "eef1f4", "color3": "e5482f", "pattern": "doppelstreifen", "finish": "glanz"},
	"lack_doppelstreifen_gelb": {"kind": "lack", "name": "Kurvenlinie", "rarity": 1, "color": "15151a", "color2": "f5c518", "color3": "eef1f4", "pattern": "doppelstreifen", "finish": "glanz"},
	"lack_startnummer": {"kind": "lack", "name": "Klassiker 1965", "rarity": 1, "color": "eef1f4", "color2": "15151a", "pattern": "startnummer", "finish": "glanz"},
	"lack_startnummer_rot": {"kind": "lack", "name": "Werkswagen", "rarity": 1, "color": "c41f1f", "color2": "eef1f4", "pattern": "startnummer", "finish": "glanz"},
	"lack_topografie": {"kind": "lack", "name": "Höhenlinien", "rarity": 1, "color": "2b3a24", "color2": "c9a66b", "pattern": "topografie", "finish": "matt"},
	"lack_topografie_neon": {"kind": "lack", "name": "Gitterwelt", "rarity": 2, "color": "0b0f1c", "color2": "1fe8ff", "pattern": "topografie", "finish": "matt", "glow": 2.0},
	"lack_leopard": {"kind": "lack", "name": "Leopard", "rarity": 2, "color": "d9a24a", "color2": "2a1a0a", "color3": "6a4a1a", "pattern": "leopard", "finish": "glanz"},
	"lack_leopard_pink": {"kind": "lack", "name": "Partyleopard", "rarity": 2, "color": "ff6fae", "color2": "15151a", "color3": "7a4cc2", "pattern": "leopard", "finish": "glanz"},
	"lack_mitternacht": {"kind": "lack", "name": "Mitternachtsblau", "rarity": 0, "color": "101a3a", "finish": "metallic"},
	"lack_kirsche": {"kind": "lack", "name": "Kirschrot", "rarity": 0, "color": "8a0f1f", "finish": "metallic"},
	"lack_limette": {"kind": "lack", "name": "Limette", "rarity": 0, "color": "a8e03a", "finish": "glanz"},
	"lack_koralle": {"kind": "lack", "name": "Koralle", "rarity": 0, "color": "ff7a5a", "finish": "glanz"},
	"lack_petrol": {"kind": "lack", "name": "Petrol", "rarity": 0, "color": "0d5a63", "finish": "metallic"},
	"lack_olive": {"kind": "lack", "name": "Olivgrün matt", "rarity": 0, "color": "5a6a2a", "finish": "matt"},
	"lack_satin_weiss": {"kind": "lack", "name": "Satinweiß", "rarity": 1, "color": "e8ecf0", "finish": "matt"},
	"lack_satin_schwarz": {"kind": "lack", "name": "Stealth", "rarity": 1, "color": "121316", "finish": "matt"},
	"lack_rosegold": {"kind": "lack", "name": "Roségold", "rarity": 2, "color": "d99a8a", "finish": "chrom"},
	"lack_kupfer": {"kind": "lack", "name": "Kupfer Chrom", "rarity": 2, "color": "b8643a", "finish": "chrom"},
	"lack_smaragd": {"kind": "lack", "name": "Smaragd Perl", "rarity": 2, "color": "0d6a4a", "color2": "3dffb0", "finish": "perl"},
	"lack_perlmutt": {"kind": "lack", "name": "Perlmutt", "rarity": 2, "color": "eef1f4", "color2": "ffb8e0", "finish": "perl"},
	"reifen_bronze": {"kind": "reifen", "name": "Bronzefelge", "rarity": 1, "color": "1b1b1f", "color2": "a8672e"},
	"reifen_schwarz": {"kind": "reifen", "name": "Schwarzchrom", "rarity": 1, "color": "141417", "color2": "2a2d33"},
	"reifen_orange": {"kind": "reifen", "name": "Orange Felge", "rarity": 0, "color": "1b1b1f", "color2": "f08a24"},
	"reifen_gruen": {"kind": "reifen", "name": "Grüne Felge", "rarity": 0, "color": "1b1b1f", "color2": "2fbf71"},
	"reifen_tuerkis": {"kind": "reifen", "name": "Lagunenfelge", "rarity": 1, "color": "1b1b1f", "color2": "1fd1c1"},
	"reifen_rosegold": {"kind": "reifen", "name": "Roségoldfelge", "rarity": 2, "color": "1b1b1f", "color2": "d99a8a"},
	"reifen_neon_pink": {"kind": "reifen", "name": "Neonring Pink", "rarity": 2, "color": "1b1b1f", "color2": "ff3fb4", "glow": 2.0},
	"reifen_neon_gruen": {"kind": "reifen", "name": "Neonring Gift", "rarity": 2, "color": "1b1b1f", "color2": "4dff6a", "glow": 2.0},
	"reifen_neon_orange": {"kind": "reifen", "name": "Glutring", "rarity": 2, "color": "1b1b1f", "color2": "ff7a1a", "glow": 2.0},
	"reifen_plasma": {"kind": "reifen", "name": "Plasmafelge", "rarity": 3, "color": "1b1b1f", "color2": "7a4cff", "glow": 3.0},
	"reifen_lava": {"kind": "reifen", "name": "Lavafelge", "rarity": 3, "color": "1b1b1f", "color2": "ff4a12", "glow": 3.0},
	"reifen_eis": {"kind": "reifen", "name": "Eisfelge", "rarity": 3, "color": "1b1b1f", "color2": "bfe9ff", "glow": 2.5},
	"spur_funken_gold": {"kind": "spur", "name": "Funkenflug", "rarity": 1, "color": "ffb347", "color2": "fff1b0", "style": "funken"},
	"spur_funken_blau": {"kind": "spur", "name": "Elektrofunken", "rarity": 2, "color": "3d8bfd", "color2": "dff6ff", "style": "funken"},
	"spur_wolke": {"kind": "spur", "name": "Dampfwalze", "rarity": 0, "color": "c9d1da", "color2": "eef1f4", "style": "wolke"},
	"spur_wolke_pink": {"kind": "spur", "name": "Zuckerwolke", "rarity": 1, "color": "ff6fae", "color2": "ffd0e6", "style": "wolke"},
	"spur_plasma": {"kind": "spur", "name": "Plasmaantrieb", "rarity": 3, "color": "7a4cff", "color2": "1fe8ff", "style": "plasma"},
	"spur_plasma_rot": {"kind": "spur", "name": "Höllenantrieb", "rarity": 3, "color": "ff2a1a", "color2": "ffd23f", "style": "plasma"},
	"spur_regenbogen_live": {"kind": "spur", "name": "Prismaschweif", "rarity": 3, "color": "ff3f6a", "color2": "1fe8ff", "style": "regenbogen"},
	"spur_komet": {"kind": "spur", "name": "Kometenschweif", "rarity": 2, "color": "8fd3ff", "color2": "eef8ff", "style": "komet"},
	"spur_komet_gruen": {"kind": "spur", "name": "Irrlicht", "rarity": 2, "color": "4dff6a", "color2": "e6ff5a", "style": "komet"},
	"spur_doppel": {"kind": "spur", "name": "Zwillingsfeuer", "rarity": 2, "color": "ff5a12", "color2": "3d8bfd", "style": "doppel"},
	"spur_doppel_lila": {"kind": "spur", "name": "Nachtfalter", "rarity": 2, "color": "a35bff", "color2": "ff6fae", "style": "doppel"},
	"spur_sterne": {"kind": "spur", "name": "Sternenstaub", "rarity": 3, "color": "f5c518", "color2": "eef1f4", "style": "sterne"},
	"spur_schwarz": {"kind": "spur", "name": "Schattenflamme", "rarity": 3, "color": "2a1a3a", "color2": "a35bff", "style": "plasma"},
	"spur_toxic": {"kind": "spur", "name": "Giftwolke", "rarity": 1, "color": "7aff3a", "color2": "2fbf71", "style": "wolke"},
	# Story-Belohnungen (exclusive: nie in Loot-Boxen): Silberlack fürs Story-Fahrzeug, Spur für alle 10 Bonusziele
	"lack_komet": {"kind": "lack", "name": "Silberner Komet", "rarity": 3, "color": "c9d1da", "finish": "chrom", "exclusive": true},
	"spur_silberschweif": {"kind": "spur", "name": "Silberschweif", "rarity": 3, "color": "dfe6ee", "color2": "8fd3ff", "exclusive": true},
	# Testturniere Closed Alpha (27.12.): nur für die Sieger, für alle Fahrzeuge
	"lack_turniersieger": {"kind": "lack", "name": "Goldfieber (Turniersieger)", "rarity": 3, "color": "b8860b", "color2": "ffe27a", "color3": "fff6d0", "pattern": "plasma", "finish": "chrom", "glow": 1.6, "speed": 1.3, "exclusive": true},
	"spur_turniersieger": {"kind": "spur", "name": "Goldkomet (Turniersieger)", "rarity": 3, "color": "ffd23f", "color2": "fff6d0", "style": "plasma", "exclusive": true},
}

const START_OWNED := ["lack_gelb", "lack_rot", "lack_blau", "reifen_standard", "spur_standard"]
const START_EQUIPPED := {"lack": "lack_gelb", "reifen": "reifen_standard", "spur": "spur_standard"}


static func is_animated(id: String) -> bool:
	var sk := get_skin(id)
	return str(sk.get("pattern", "")) in Visuals.ANIMATED or str(sk.get("style", "")) in ["regenbogen", "plasma", "sterne"]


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
