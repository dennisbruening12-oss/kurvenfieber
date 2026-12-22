class_name Props
extends RefCounted
## Bausatz-Lader: Jede Datei in assets/props/ enthält viele Einzelteile (Ursprung unten Mitte).
## Props.mesh("road", "RK_Guardrail_W_Beam_4m") liefert das Mesh, Props.multi() setzt viele Kopien
## auf einmal (MultiMesh, eine Zeichenoperation pro Teil).
## Fehlt eine Datei, liefern alle Funktionen null bzw. leere Listen: der Aufrufer nimmt dann Platzhalter.

const KITS := {
	"road": "res://assets/props/road.glb",          # Leitplanken, Schilder, Laternen, Ampeln, Schilderbrücke
	"rail": "res://assets/props/rail.glb",          # Leitplanken-Bausatz (Stahl)
	"port": "res://assets/props/port.glb",          # Container, Kran, Kaimauer, Poller, Lichtmast
	"race": "res://assets/props/raceprops.glb",     # Startampel, Flutlicht, Reifenstapel, Palmen, Kiefern (low poly)
	"street": "res://assets/props/street.glb",      # Bänke, Mülleimer, Hydranten, Verteilerkasten
	"city": "res://assets/props/city.glb",          # 90 Stadthäuser (low poly, Fototexturen)
	"euro": "res://assets/props/eu_buildings.glb",  # 10 Altbauten (gebackene Texturen)
	"towers": "res://assets/props/towers.glb",      # Hochhäuser
	"pine": "res://assets/props/pine.glb",          # Waldkiefern (realistisch)
	"maple": "res://assets/props/maple.glb",        # Ahornbäume
	# 19.12.: Modern City Building Mega Bundle (CGTrader, 2K-PBR): moderne Stadt statt 512-px-Häuser
	"mob_highrise": "res://assets/props/mob_highrise.glb",    # 100 Wohnhochhäuser 12-30 Etagen
	"mob_apartment": "res://assets/props/mob_apartment.glb",  # 100 moderne Wohnblöcke
	"mob_shops": "res://assets/props/mob_shops.glb",          # 100 Geschäftshäuser mit Läden im Erdgeschoss
	"mob_hotels": "res://assets/props/mob_hotels.glb",        # 100 Hotels / Freizeitbauten
}

static var _cache := {}


static func has_kit(kit: String) -> bool:
	return KITS.has(kit) and ResourceLoader.exists(KITS[kit])


## Alle Teile eines Bausatzes: {Name: Mesh}
static func kit(k: String) -> Dictionary:
	if _cache.has(k):
		return _cache[k]
	var out := build_kit(k)
	_cache[k] = out
	return out


## Bausatz, den der Warmup im Hintergrund-Thread vorbereitet hat, übernehmen (gegen Ruckler beim ersten Laden)
static func store(k: String, d: Dictionary) -> void:
	if not _cache.has(k):
		_cache[k] = d


static func is_cached(k: String) -> bool:
	return _cache.has(k)


## Bausatz laden und aufbereiten, ohne Cache. Läuft auch in einem Hintergrund-Thread (Warmup).
static func build_kit(k: String) -> Dictionary:
	var out := {}
	if has_kit(k):
		var ps: PackedScene = load(KITS[k])
		if ps != null:
			var root := ps.instantiate()
			_collect(root, out)
			root.free()
			if k == "city":
				# Stadt-Bausatz: Dächer (und einzelne Wände) haben nach innen zeigende Normalen ->
				# beidseitig rendern, sonst sind Häuser von oben "offen"
				for m: Mesh in out.values():
					for si in m.get_surface_count():
						var mat := m.surface_get_material(si)
						if mat is BaseMaterial3D:
							(mat as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	return out


static func _collect(n: Node, out: Dictionary) -> void:
	if n is MeshInstance3D and n.mesh != null:
		var nm := _clean(String(n.name))
		var m: Mesh = n.mesh
		var xf: Transform3D = n.transform
		if not xf.is_equal_approx(Transform3D.IDENTITY):
			m = _baked(m, xf)
		_fix_materials(m)
		out[nm] = m
	for c in n.get_children():
		_collect(c, out)


static func _clean(s: String) -> String:
	var r := RegEx.new()
	r.compile("[._]\\d{3}$")
	return r.sub(s, "")


## Mesh mit eingerechneter Transformation (falls der Export eine Drehung/Skalierung am Knoten hat)
static func _baked(m: Mesh, xf: Transform3D) -> Mesh:
	var am := ArrayMesh.new()
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in v.size():
			v[i] = xf * v[i]
		arr[Mesh.ARRAY_VERTEX] = v
		if arr[Mesh.ARRAY_NORMAL] != null:
			var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for i in nn.size():
				nn[i] = (xf.basis * nn[i]).normalized()
			arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_TANGENT] = null
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, m.surface_get_material(s))
	return am


## Blätter/Nadeln: Alpha-Schnitt statt Transparenz (keine Sortierfehler), beidseitig
static func _fix_materials(m: Mesh) -> void:
	for s in m.get_surface_count():
		var mat := m.surface_get_material(s)
		if not (mat is BaseMaterial3D):
			continue
		var b: BaseMaterial3D = mat
		var nm := b.resource_name.to_lower()
		var leafy := nm.contains("leaf") or nm.contains("needle") or nm.contains("pine_sylvestris") or nm.contains("branch") or nm.contains("palm") or nm.contains("foliage") or nm.contains("maple")
		if b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS or leafy:
			if leafy or b.albedo_texture != null:
				b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				b.alpha_scissor_threshold = 0.12 if leafy else 0.45
				b.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		if leafy:
			b.cull_mode = BaseMaterial3D.CULL_DISABLED
			b.roughness = maxf(b.roughness, 0.8)
			b.metallic = 0.0


static func mesh(k: String, name: String) -> Mesh:
	var d := kit(k)
	if d.has(name):
		return d[name]
	for n: String in d:
		if n.begins_with(name):
			return d[n]
	return null


## Namen aller Teile, die mit prefix beginnen (sortiert)
static func names(k: String, prefix: String = "") -> Array[String]:
	var out: Array[String] = []
	for n: String in kit(k):
		if prefix == "" or n.begins_with(prefix):
			out.append(n)
	out.sort()
	return out


static func size(k: String, name: String) -> Vector3:
	var m := mesh(k, name)
	return m.get_aabb().size if m != null else Vector3.ZERO


## Viele Kopien eines Teils (eine Zeichenoperation)
static func multi(parent: Node, m: Mesh, xfs: Array, shadows: bool = true, group: String = "", vis_range: float = 0.0) -> MultiMeshInstance3D:
	if m == null or xfs.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.set_meta("xfs", xfs)   # für Tests (headless speichert keine MultiMesh-Daten)
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_range > 0.0:
		mmi.visibility_range_end = vis_range
		mmi.visibility_range_end_margin = vis_range * 0.1
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	if group != "":
		mmi.add_to_group(group)
	parent.add_child(mmi)
	return mmi


## Einzelnes Teil als MeshInstance
static func one(parent: Node, k: String, name: String, xf: Transform3D, group: String = "") -> MeshInstance3D:
	var m := mesh(k, name)
	if m == null:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.transform = xf
	if group != "":
		mi.add_to_group(group)
	parent.add_child(mi)
	return mi
