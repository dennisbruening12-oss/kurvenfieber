class_name GarageKit
## Garagen-Paket (CGTrader "Garage Asset Pack", gekauft 13.12.): Modelle in assets/menu/kit/<SM_x>/*.fbx,
## Texturen <Name>_TBA (Farbe), _TN (Normalen, auf OpenGL umgerechnet), _TORM (R Verdeckung, G Rauheit, B Metall).
## Die Materialien setzt dieses Skript, weil das FBX nur Materialnamen mitbringt.

const ROOT := "res://assets/menu/kit/"
static var _mats := {}
static var _scenes := {}


## z. B. make("SM_Locker_01/SM_Locker_01")
static func make(path: String) -> Node3D:
	var p := ROOT + path + ".fbx"
	if not ResourceLoader.exists(p):
		return Node3D.new()
	if not _scenes.has(p):
		_scenes[p] = load(p)
	var n: Node3D = (_scenes[p] as PackedScene).instantiate()
	var folder := path.get_base_dir()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		for s in m.get_surface_count():
			var src := m.surface_get_material(s)
			var nm := src.resource_name if src != null else ""
			(mi as MeshInstance3D).set_surface_override_material(s, _mat(folder, nm, path.get_file()))
	return n


static func _sets(folder: String) -> Array:
	var out := []
	var d := DirAccess.open(ROOT + folder + "/Textures")
	if d == null:
		return out
	for f in d.get_files():
		if f.contains("_TBA.") and not f.ends_with(".import"):
			out.append(f.substr(0, f.find("_TBA.")))
	return out


static func _mat(folder: String, mat_name: String, file: String) -> Material:
	var key := folder + "|" + mat_name + "|" + file
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	if mat_name.contains("Glass"):
		m.albedo_color = Color(0.6, 0.7, 0.75, 0.35)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		m.metallic_specular = 1.0
	elif mat_name.contains("Bulb"):
		m.albedo_color = Color(1, 1, 1)
		m.emission_enabled = true
		m.emission = Color(0.92, 0.96, 1.0)
		m.emission_energy_multiplier = 6.0
	else:
		var sets := _sets(folder)
		var pick := ""
		var best := -1
		for s in sets:
			# passendes Set: längste Übereinstimmung mit Material- oder Dateiname
			var score := 0
			for w in (s as String).split("_"):
				if w.length() > 1 and (mat_name.contains(w) or file.contains(w)):
					score += w.length()
			if score > best:
				best = score
				pick = s
		if pick != "":
			var base := ROOT + folder + "/Textures/" + pick
			var tba := base + "_TBA.png" if ResourceLoader.exists(base + "_TBA.png") else base + "_TBA.jpg"
			m.albedo_texture = load(tba)
			if tba.ends_with(".png"):
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.5
			if ResourceLoader.exists(base + "_TN.jpg"):
				m.normal_enabled = true
				m.normal_texture = load(base + "_TN.jpg")
			if ResourceLoader.exists(base + "_TORM.jpg"):
				var orm: Texture2D = load(base + "_TORM.jpg")
				m.ao_enabled = true
				m.ao_texture = orm
				m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
				m.roughness_texture = orm
				m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
				m.metallic = 1.0
				m.metallic_texture = orm
				m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		if folder.contains("Signs"):
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[key] = m
	return m
