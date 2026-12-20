class_name Banners
extends RefCounted
## Profil-Banner. Einfache Banner (Farbe × 4 Muster) hat jeder. Besondere Banner (teils bewegt)
## gibt es aus Fieber-Boxen, im Shop oder als Belohnung. Profil: banner (Farbe), banner_style, banner_id (besonderes Banner, sonst "").

## id: {name, rarity, style, c1, c2, c3}
const LIST := {
	"bn_inferno": {"name": "Inferno", "rarity": 2, "style": 4, "c1": "ff3a0a", "c2": "ffd23f"},
	"bn_blaufeuer": {"name": "Blaues Feuer", "rarity": 2, "style": 4, "c1": "1f6fff", "c2": "bfe9ff"},
	"bn_synthwave": {"name": "Neon-Highway", "rarity": 3, "style": 5, "c1": "ff3fb4", "c2": "1fe8ff", "c3": "ffd23f"},
	"bn_synthwave_rot": {"name": "Abendrausch", "rarity": 3, "style": 5, "c1": "ff6a1f", "c2": "a35bff", "c3": "ff3f6a"},
	"bn_nordlicht": {"name": "Nordlicht", "rarity": 2, "style": 6, "c1": "3dffb0", "c2": "a35bff"},
	"bn_polar": {"name": "Polarnacht", "rarity": 2, "style": 6, "c1": "ff3f6a", "c2": "f5c518"},
	"bn_speed": {"name": "Überschall", "rarity": 1, "style": 7, "c1": "ff6a1f", "c2": "ffffff"},
	"bn_speed_blau": {"name": "Windkanal", "rarity": 1, "style": 7, "c1": "3d8bfd", "c2": "bfe9ff"},
	"bn_waben": {"name": "Energieschild", "rarity": 2, "style": 8, "c1": "1fd1c1", "c2": "eef1f4"},
	"bn_waben_gold": {"name": "Bienenstock", "rarity": 1, "style": 8, "c1": "f5c518", "c2": "fff1b0"},
	"bn_galaxie": {"name": "Milchstraße", "rarity": 3, "style": 9, "c1": "7a4cff", "c2": "ff6fd0"},
	"bn_flagge": {"name": "Zielflagge", "rarity": 1, "style": 10, "c1": "e5482f", "c2": "ffffff"},
	"bn_flagge_gold": {"name": "Siegerflagge", "rarity": 2, "style": 10, "c1": "d4a92a", "c2": "ffffff"},
	"bn_gewitter": {"name": "Superzelle", "rarity": 2, "style": 11, "c1": "3d4c8a", "c2": "bfe3ff"},
	"bn_retro": {"name": "Klassiker", "rarity": 1, "style": 12, "c1": "f08a24", "c2": "f5c518", "c3": "e5482f"},
	"bn_retro_blau": {"name": "Golfstrom", "rarity": 1, "style": 12, "c1": "1f4fa8", "c2": "8fd3ff", "c3": "eef1f4"},
	"bn_carbon": {"name": "Carbon Glanz", "rarity": 1, "style": 13, "c1": "ff6a1f"},
	"bn_carbon_blau": {"name": "Carbon Eis", "rarity": 1, "style": 13, "c1": "3fb4ff"},
	"bn_lava": {"name": "Vulkanherz", "rarity": 3, "style": 14, "c1": "ff4a12", "c2": "ffd23f"},
	"bn_matrix": {"name": "Datenregen", "rarity": 2, "style": 15, "c1": "3dff7a"},
	"bn_konfetti": {"name": "Siegesfeier", "rarity": 2, "style": 16, "c1": "a35bff"},
	"bn_pfeile": {"name": "Überholspur", "rarity": 0, "style": 17, "c1": "ff6a1f"},
	"bn_pfeile_gruen": {"name": "Grüne Welle", "rarity": 0, "style": 17, "c1": "2fbf71"},
	"bn_regenbogen": {"name": "Prisma", "rarity": 3, "style": 18, "c1": "ffffff"},
	"bn_ozean": {"name": "Küstenwelle", "rarity": 1, "style": 19, "c1": "0d5a8a", "c2": "1fd1c1"},
	# Belohnung: alle 20 Season-Aufgaben der Closed Alpha (nicht kaufbar, nicht aus Boxen)
	"bn_alpha_veteran": {"name": "Alpha-Veteran", "rarity": 3, "style": 5, "c1": "ffc93c", "c2": "ff6a1f", "c3": "ffffff", "exclusive": true},
}
## bewegte Stile (für Kennzeichnung)
const ANIMATED := [4, 5, 6, 7, 8, 9, 10, 11, 13, 14, 15, 16, 17, 18, 19]
const PRICES := [400, 900, 1800, 3500]


static func get_def(id: String) -> Dictionary:
	return LIST.get(id, {})


static func is_animated(id: String) -> bool:
	return int(get_def(id).get("style", 0)) in ANIMATED


## Shader-Material für ein Profil (oder dessen Daten aus dem Netz)
static func mat_for(p: Dictionary, size: Vector2) -> ShaderMaterial:
	var id := str(p.get("banner_id", ""))
	var d := get_def(id)
	if d.is_empty():
		return MenuUI.banner_mat(Color(str(p.get("banner", "f5c518"))), int(p.get("banner_style", 0)), size)
	return mat_def(d, size)


static func mat_def(d: Dictionary, size: Vector2) -> ShaderMaterial:
	var m := MenuUI.banner_mat(Color(str(d.get("c1", "ff6a1f"))), int(d.get("style", 0)), size)
	m.set_shader_parameter("base2", Color(str(d.get("c2", d.get("c1", "ffffff")))))
	m.set_shader_parameter("base3", Color(str(d.get("c3", d.get("c2", "ffffff")))))
	return m


## Leitfarbe (Profil-Chip, Lobby)
static func color_of(p: Dictionary) -> Color:
	var d := get_def(str(p.get("banner_id", "")))
	return Color(str(d.get("c1", p.get("banner", "f5c518"))))


static func price(id: String) -> int:
	var d := get_def(id)
	return 0 if d.is_empty() or d.get("exclusive", false) else PRICES[clampi(int(d.get("rarity", 0)), 0, 3)]


## Zufallsbanner für die Fieber-Box (Seltenheit wie Skins), bevorzugt fehlende
static func roll(owned: Array, rar: int, rng: RandomNumberGenerator) -> String:
	var pool := []
	var fresh := []
	for id in LIST:
		if int(LIST[id]["rarity"]) == rar and not LIST[id].get("exclusive", false):
			pool.append(id)
			if not owned.has(id):
				fresh.append(id)
	if pool.is_empty():
		return ""
	var from: Array = fresh if not fresh.is_empty() and rng.randf() < 0.75 else pool
	return from[rng.randi() % from.size()]
