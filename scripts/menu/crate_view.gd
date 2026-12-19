class_name CrateView
extends SubViewportContainer
## Lebendige 3D-Kiste für Shop-Kacheln: dreht sich langsam, schwebt, leuchtet in der Akzentfarbe,
## Funken steigen auf. kind: "box" (eine Fieber-Box), "bundle" (drei Kisten), "open" (Box mit offenem Deckel-Glühen).

const MODELS := {
	"box": ["res://assets/menu/loot/crate_mk4.glb"],
	"bundle": ["res://assets/menu/loot/lootbox_02.glb", "res://assets/menu/loot/lootbox_01.glb", "res://assets/menu/loot/lootbox_03.glb"],
}

var vp: SubViewport
var pivot: Node3D
var light: OmniLight3D
var col := Color.ORANGE
var t := 0.0
var focused := false
var spin := 0.45
var sparks: CPUParticles3D


static func make(sz: Vector2, kind: String, c: Color) -> CrateView:
	var v := CrateView.new()
	v.col = c
	v.custom_minimum_size = sz
	v.size = sz
	v.stretch = true
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v._build(sz, kind)
	return v


func _build(sz: Vector2, kind: String) -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(sz)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.55, 0.65)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.glow_enabled = true
	e.glow_intensity = 0.9
	e.glow_bloom = 0.15
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("4a5f80")
	sm.sky_horizon_color = Color("c8b8a8")
	sky.sky_material = sm
	e.sky = sky
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.environment = e
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, 30, 0)
	key.light_energy = 1.3
	vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-10, 200, 0)
	rim.light_color = col.lightened(0.3)
	rim.light_energy = 2.2
	vp.add_child(rim)
	light = OmniLight3D.new()
	light.light_color = col
	light.omni_range = 3.0
	light.light_energy = 2.0
	light.position = Vector3(0, 0.1, 0.9)
	vp.add_child(light)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.transform = Transform3D(Basis(), Vector3(0, 1.9, 5.4)).looking_at(Vector3(0, 0.8, 0), Vector3.UP)
	vp.add_child(cam)
	cam.current = true
	# leuchtender Boden-Ring
	var disc := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.6, 2.6)
	disc.mesh = pm
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.9))
	g.add_point(0.55, Color(col, 0.25))
	g.add_point(0.62, Color(col.lightened(0.4), 0.7))
	g.add_point(0.66, Color(col, 0.05))
	g.set_color(g.get_point_count() - 1, Color(col, 0.0))
	gt.gradient = g
	dm.albedo_texture = gt
	disc.material_override = dm
	disc.position.y = 0.0
	vp.add_child(disc)
	pivot = Node3D.new()
	vp.add_child(pivot)
	var paths: Array = MODELS.get(kind, MODELS["box"])
	var n := paths.size()
	for i in n:
		var p: String = paths[i]
		if not ResourceLoader.exists(p):
			continue
		var inst: Node3D = (load(p) as PackedScene).instantiate()
		var holder := Node3D.new()
		holder.add_child(inst)
		pivot.add_child(holder)
		var bb := AABB()
		var first := true
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			var b := _rel(mi, holder) * mi.mesh.get_aabb()
			bb = b if first else bb.merge(b)
			first = false
		var target := 1.9 if n == 1 else 1.0
		var s := target / maxf(0.001, maxf(bb.size.x, bb.size.z))
		inst.scale = Vector3.ONE * s
		inst.position = -bb.get_center() * s + Vector3(0, bb.size.y * s * 0.5 - 0.4, 0)
		if n > 1:
			# Fächer: rote Kiste in der Mitte hinten, gelb und blau davor schräg
			var slots := [Vector3(0.0, 0, -0.35), Vector3(-0.78, 0, 0.25), Vector3(0.78, 0, 0.25)]
			holder.position = slots[i]
			holder.rotation.y = [0.0, 0.55, -0.55][i]
			holder.scale = Vector3.ONE * (1.0 if i == 0 else 0.85)
	# Funken
	sparks = CPUParticles3D.new()
	sparks.amount = 26
	sparks.lifetime = 2.2
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparks.emission_ring_radius = 0.95
	sparks.emission_ring_inner_radius = 0.6
	sparks.emission_ring_height = 0.05
	sparks.emission_ring_axis = Vector3.UP
	sparks.direction = Vector3.UP
	sparks.spread = 10.0
	sparks.gravity = Vector3(0, 0.25, 0)
	sparks.initial_velocity_min = 0.2
	sparks.initial_velocity_max = 0.6
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.0
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0))
	sc.add_point(Vector2(0.2, 1))
	sc.add_point(Vector2(1, 0))
	sparks.scale_amount_curve = sc
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.albedo_texture = Visuals._soft_dot()
	qm.albedo_color = col.lightened(0.5)
	q.material = qm
	sparks.mesh = q
	sparks.position.y = 0.0
	vp.add_child(sparks)


static func _rel(n: Node, top: Node) -> Transform3D:
	var tr := Transform3D()
	var c: Node = n
	while c != null and c != top:
		if c is Node3D:
			tr = (c as Node3D).transform * tr
		c = c.get_parent()
	return tr


func set_focused(on: bool) -> void:
	focused = on


func _process(dt: float) -> void:
	t += dt
	var sp := spin * (2.4 if focused else 1.0)
	if pivot.get_child_count() > 1:
		pivot.rotation.y = sin(t * 0.7) * 0.35 * (1.6 if focused else 1.0)
	else:
		pivot.rotation.y += sp * dt
	pivot.position.y = 0.6 + sin(t * 1.6) * 0.05 + (0.08 if focused else 0.0)
	light.light_energy = (2.0 if not focused else 4.5) + sin(t * 3.0) * 0.6
	sparks.speed_scale = 1.6 if focused else 0.8
