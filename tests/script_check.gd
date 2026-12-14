extends Node
## Lädt alle Menü-Skripte (Kompiliertest, headless): godot --headless --path . res://tests/script_check.tscn
func _ready() -> void:
	var d := DirAccess.open("res://scripts/menu")
	for f in d.get_files():
		if f.ends_with(".gd"):
			var s = load("res://scripts/menu/" + f)
			print(f, " -> ", "OK" if s and s.can_instantiate() else "FEHLER")
	for extra in ["res://scripts/main_menu.gd", "res://scripts/intro.gd", "res://scripts/net.gd", "res://scripts/race.gd", "res://scripts/hud.gd", "res://scripts/game.gd"]:
		var s2 = load(extra)
		print(extra, " -> ", "OK" if s2 and s2.can_instantiate() else "FEHLER")
	get_tree().quit()
