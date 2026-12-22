extends Node
## Test: Ladebildschirm allein (für Vorschauvideo). -- --id=kueste|innenstadt
func _ready() -> void:
	var id := "kueste"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--id="): id = a.substr(5)
	var titel := "Küstenstraße" if id == "kueste" else "Innenstadt bei Nacht"
	var l := Loading.make(self, titel, "Einzelrennen", id)
	var t := 0.0
	while t < 8.0:
		await get_tree().process_frame
		t += 1.0 / 30.0
		l.bar.size.x = l.bar_bg.size.x * smoothstep(0.0, 7.6, t)
	l.finish()
