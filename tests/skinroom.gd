extends Node3D
## Skin-Prüfraum: 8 Autos mit verschiedenen Lackierungen, Reifen und Boost-Spur
const SKINS := [
	["lack_rennstreifen", "reifen_weisswand", "spur_blau"],
	["lack_karo", "reifen_gold", "spur_standard"],
	["lack_camo", "reifen_profil", "spur_gruen"],
	["lack_zickzack", "reifen_gelb", "spur_standard"],
	["lack_flammen", "reifen_neon", "spur_regenbogen"],
	["lack_gold", "reifen_gold", "spur_standard"],
	["lack_sterne", "reifen_neon", "spur_blau"],
	["lack_gruen_matt", "reifen_standard", "spur_standard"],
]
func _ready() -> void:
	Visuals.setup_environment(self, {})
	var id: String = OS.get_environment("CAR") if OS.get_environment("CAR") != "" else "shc_a01"
	for i in SKINS.size():
		var sk: Array = SKINS[i]
		var b := Node3D.new()
		add_child(b)
		b.position = Vector3((i % 4) * 5.4 - 8.1, 0, (i / 4) * 6.5 - 3.0)
		b.rotation.y = PI * 0.5 + 1.1
		Visuals.make_car(b, Skins.color_of(sk[0]), "bike" if i == 7 else id, {"lack": sk[0], "reifen": sk[1], "spur": sk[2]})
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200, 200); g.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.35, 0.36, 0.38); g.material_override = gm; add_child(g)
	var cam := Camera3D.new(); add_child(cam)
	cam.fov = 55
	cam.position = Vector3(0, 5.0, 11.0); cam.look_at(Vector3(0, 0.3, 0.3))
	cam.current = true
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/skinroom.png")
	get_tree().quit()
