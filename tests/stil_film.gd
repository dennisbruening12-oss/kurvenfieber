extends Node
## Test: Trailer-Aufnahme mit schnellen Grafikeinstellungen (Software-Rendering), danach normales Rennen.
## godot --write-movie f.png --fixed-fps 30 --quit-after N res://tests/stil_film.tscn -- --trailer --tr_cam=... (siehe tools/trailer/README.md)
func _ready() -> void:
	var g := {"res": [1280, 720], "window": "fenster", "shadows": 2, "ssao": false, "ssr": false, "fog": false, "gi": false, "aa": "fxaa"}
	for k in g:
		Game.gfx[k] = g[k]
	Game.apply_video()
	get_tree().change_scene_to_file.call_deferred("res://scenes/race.tscn")
