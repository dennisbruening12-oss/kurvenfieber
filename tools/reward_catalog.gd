extends SceneTree
## Schreibt die Liste aller vergebbaren Belohnungen (Skins, Banner, Titel, Fahrzeuge) für die
## Homepage-Verwaltung nach homepage/app/reward_catalog.json.
## Aufruf (nach neuen Skins/Bannern/Titeln):  godot --headless --path . --script res://tools/reward_catalog.gd


func _initialize() -> void:
	var veh := []
	for v in Vehicles.LIST:
		veh.append({"id": v["id"], "name": v["name"]})
	var skins := []
	var kind_names := {}
	for k in Skins.KINDS:
		kind_names[k[0]] = k[1]
	for id in Skins.LIST:
		var s: Dictionary = Skins.LIST[id]
		skins.append({"id": id, "name": s["name"], "kind": kind_names.get(s["kind"], s["kind"]), "rarity": Skins.RARITY_NAMES[int(s.get("rarity", 0))]})
	var banners := []
	for id in Banners.LIST:
		var b: Dictionary = Banners.LIST[id]
		banners.append({"id": id, "name": b["name"], "rarity": Skins.RARITY_NAMES[int(b.get("rarity", 0))]})
	var titles := []
	var tl: Dictionary = load("res://scripts/game.gd").TITLES
	for id in tl:
		titles.append({"id": id, "name": tl[id]})
	var out := {"vehicles": veh, "skins": skins, "banners": banners, "titles": titles}
	var f := FileAccess.open("res://homepage/app/reward_catalog.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  ", false))
	f.close()
	print("reward_catalog.json: %d Fahrzeuge, %d Skins, %d Banner, %d Titel" % [veh.size(), skins.size(), banners.size(), titles.size()])
	quit()
