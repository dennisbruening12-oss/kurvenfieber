class_name Chalet
## Prozedurale Almhütten und Scheunen (eigene Modelle, keine Fremdlizenz).
## Chalet.mesh(variante) liefert ein ArrayMesh (Ursprung Mitte am Boden, Giebel entlang X), gecacht.

static var _cache := {}
static var _mats := {}

const VARIANTS := 3   # 0 Almhütte, 1 großes Chalet mit Balkon, 2 Heuscheune


static func mesh(v: int) -> ArrayMesh:
	v = clampi(v, 0, VARIANTS - 1)
	if _cache.has(v):
		return _cache[v]
	var b := _Builder.new()
	match v:
		0:
			_hut(b, 7.0, 6.0, 2.6, 2.4, false)
		1:
			_hut(b, 11.0, 9.0, 3.0, 2.9, true)
		2:
			_barn(b)
	var m := b.commit()
	_cache[v] = m
	return m


static func size(v: int) -> Vector3:
	return [Vector3(8.6, 7.5, 7.6), Vector3(13.0, 10.0, 11.0), Vector3(12.0, 8.0, 8.5)][clampi(v, 0, 2)]


# ---------- Materialien ----------
static func mat(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.roughness = 0.85
	match key:
		"putz":
			m.albedo_color = Color("e9e4d8")
			m.albedo_texture = Visuals._noise_tex("putz", 0.08, 3, false, 0.0, Visuals._ramp(Color(0.86, 0.85, 0.82), Color(1.0, 1.0, 0.98)))
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(0.4, 0.4, 0.4)
		"holz":
			m.albedo_color = Color("7a5232")
			m.albedo_texture = Visuals._noise_tex("holzbretter", 0.05, 3, false, 0.0, Visuals._ramp(Color(0.62, 0.55, 0.5), Color(1.05, 1.0, 0.95)))
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(0.15, 2.5, 0.15)   # senkrechte Maserung wie Bretter
		"holz_dunkel":
			m.albedo_color = Color("4a3020")
			m.albedo_texture = Visuals._noise_tex("holzbretter", 0.05, 3, false, 0.0, Visuals._ramp(Color(0.62, 0.55, 0.5), Color(1.05, 1.0, 0.95)))
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(0.15, 2.5, 0.15)
		"dach":
			m.albedo_color = Color("5b4a42")
			m.albedo_texture = Visuals._noise_tex("schindel", 0.3, 2, false, 0.0, Visuals._ramp(Color(0.7, 0.7, 0.7), Color(1.05, 1.05, 1.05)))
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(0.5, 0.5, 0.5)
			m.roughness = 0.9
		"stein":
			m.albedo_color = Color("8d8a84")
			if ResourceLoader.exists("res://assets/textures/rock.png"):
				m.albedo_texture = load("res://assets/textures/rock.png")
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(0.3, 0.3, 0.3)
		"fenster":
			m.albedo_color = Color("1d2630")
			m.roughness = 0.1
			m.metallic = 0.4
		"laden_gruen":
			m.albedo_color = Color("2f5d3a")
		"laden_rot":
			m.albedo_color = Color("8c2f2a")
		"blumen":
			m.albedo_color = Color("d8343a")
			m.emission_enabled = true
			m.emission = Color("d8343a")
			m.emission_energy_multiplier = 0.08
	_mats[key] = m
	return m


# ---------- Modelle ----------
static func _hut(b: _Builder, L: float, D: float, h1: float, h2: float, balcony: bool) -> void:
	# Sockel aus Stein, Erdgeschoss verputzt, Obergeschoss Holz, Satteldach mit Überstand
	b.box("stein", Vector3(L + 0.2, 0.7, D + 0.2), Vector3(0, 0.35 - 0.3, 0))
	b.box("putz", Vector3(L, h1, D), Vector3(0, 0.4 + h1 * 0.5, 0))
	var y2 := 0.4 + h1
	b.box("holz", Vector3(L + 0.1, h2, D + 0.1), Vector3(0, y2 + h2 * 0.5, 0))
	# Giebeldreieck aus Holz an beiden Stirnseiten
	var rh := D * 0.38
	var ytop := y2 + h2
	b.prism("holz", Vector3(L + 0.1, rh, D + 0.1), Vector3(0, ytop + rh * 0.5, 0))
	# Dachflächen mit Überstand (zwei schräge Platten)
	var ov := 1.0
	var slope := atan2(rh, D * 0.5)
	var plen := sqrt(rh * rh + D * D * 0.25) + ov
	for s: float in [-1.0, 1.0]:
		var xf := Transform3D(Basis(Vector3(1, 0, 0), -s * slope), Vector3(0, ytop + rh * 0.5 + 0.12, s * (D * 0.25 + ov * 0.25)))
		b.box_xf("dach", Vector3(L + 2.0 * ov, 0.22, plen), xf)
	b.box("holz_dunkel", Vector3(L + 2.0 * ov + 0.05, 0.3, 0.3), Vector3(0, ytop + rh + 0.1, 0))   # First
	# Fenster mit Fensterläden und Blumenkästen (Längsseiten)
	var laden := "laden_gruen" if L < 9.0 else "laden_rot"
	for s: float in [-1.0, 1.0]:
		var nwin := int(L / 2.6)
		for wi in nwin:
			var x := -L * 0.5 + L * (wi + 0.5) / nwin
			for fy: float in [0.4 + h1 * 0.55, y2 + h2 * 0.5]:
				var z := s * (D * 0.5 + 0.06)
				b.box("fenster", Vector3(0.9, 1.1, 0.06), Vector3(x, fy, z))
				for lx: float in [-0.72, 0.72]:
					b.box(laden, Vector3(0.45, 1.15, 0.05), Vector3(x + lx, fy, z + s * 0.02))
				b.box("holz_dunkel", Vector3(1.1, 0.22, 0.28), Vector3(x, fy - 0.68, z + s * 0.12))
				b.box("blumen", Vector3(1.0, 0.16, 0.22), Vector3(x, fy - 0.5, z + s * 0.13))
	# Tür an der Stirnseite
	b.box("holz_dunkel", Vector3(0.08, 2.1, 1.1), Vector3(L * 0.5 + 0.04, 0.4 + 1.05, 0))
	# Balkon rundum an der Vorderseite
	if balcony:
		var by := y2 + 0.1
		b.box("holz_dunkel", Vector3(L + 0.6, 0.15, 1.3), Vector3(0, by, D * 0.5 + 0.65))
		b.box("holz", Vector3(L + 0.6, 0.9, 0.08), Vector3(0, by + 0.5, D * 0.5 + 1.28))
		for px in int(L / 1.5) + 1:
			b.box("holz_dunkel", Vector3(0.12, 1.0, 0.12), Vector3(-L * 0.5 - 0.3 + px * 1.5, by + 0.5, D * 0.5 + 1.28))
	# Kamin
	b.box("stein", Vector3(0.7, 1.8, 0.7), Vector3(L * 0.25, ytop + rh * 0.6 + 0.6, -D * 0.15))
	# Holzstapel an der Wand
	b.box("holz_dunkel", Vector3(2.4, 1.0, 0.6), Vector3(-L * 0.25, 0.9, -D * 0.5 - 0.4))


static func _barn(b: _Builder) -> void:
	var L := 10.0
	var D := 7.0
	b.box("stein", Vector3(L + 0.2, 1.2, D + 0.2), Vector3(0, 0.3, 0))
	b.box("holz_dunkel", Vector3(L, 4.2, D), Vector3(0, 0.9 + 2.1, 0))
	var rh := 2.8
	b.prism("holz_dunkel", Vector3(L, rh, D), Vector3(0, 5.1 + rh * 0.5, 0))
	var slope := atan2(rh, D * 0.5)
	var plen := sqrt(rh * rh + D * D * 0.25) + 0.8
	for s: float in [-1.0, 1.0]:
		var xf := Transform3D(Basis(Vector3(1, 0, 0), -s * slope), Vector3(0, 5.1 + rh * 0.5 + 0.12, s * (D * 0.25 + 0.2)))
		b.box_xf("dach", Vector3(L + 1.4, 0.2, plen), xf)
	# großes Scheunentor
	b.box("holz", Vector3(0.1, 3.4, 3.2), Vector3(L * 0.5 + 0.05, 0.6 + 1.7, 0))
	b.box("holz_dunkel", Vector3(0.12, 0.18, 3.3), Vector3(L * 0.5 + 0.08, 2.3, 0))


# ---------- Zusammenbau: je Material eine Fläche ----------
class _Builder:
	var tools := {}

	func _st(key: String) -> SurfaceTool:
		if not tools.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[key] = st
		return tools[key]

	func box(key: String, size: Vector3, pos: Vector3) -> void:
		box_xf(key, size, Transform3D(Basis.IDENTITY, pos))

	func box_xf(key: String, size: Vector3, xf: Transform3D) -> void:
		var bm := BoxMesh.new()
		bm.size = size
		_st(key).append_from(bm, 0, xf)

	func prism(key: String, size: Vector3, pos: Vector3) -> void:
		# Giebel: Spitze oben, Grundseite quer (Z), Länge in X
		var pm := PrismMesh.new()
		pm.size = Vector3(size.z, size.y, size.x)
		_st(key).append_from(pm, 0, Transform3D(Basis(Vector3.UP, PI * 0.5), pos))

	func commit() -> ArrayMesh:
		var m := ArrayMesh.new()
		for key in tools:
			var st: SurfaceTool = tools[key]
			st.generate_tangents()
			st.commit(m)
			m.surface_set_material(m.get_surface_count() - 1, Chalet.mat(key))
		return m
