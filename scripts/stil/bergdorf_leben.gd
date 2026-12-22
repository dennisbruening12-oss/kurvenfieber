extends Node3D
## Bewegte Technik im Bergdorf: Dampfzug (genau im Takt des Bahnübergangs), Gondeln, Mühlrad.
## Reine Optik: Treffer rechnet weiter obstacles.gd.

const WAGEN := [17.5, 5.5, -6.0, -17.5]     # Lage der Wagenmitten im Zug (Länge 46 m, vorn +)
const RUNDE := 420.0                         # Zugtempo 30 m/s mal 14 s Abstand

var race: Node3D
var gondeln: Array = []          # [Node3D, Startlage 0..1]
var seil: Curve3D = null
var rad: Node3D = null
var zug: Array[Node3D] = []
var von := -60.0                 # Tunnel Süd (Querlage)
var bis := 160.0                 # Tunnel Nord
var baum: Mesh = null
var _t := 0.0
var _bereit := false


func _einrichten() -> void:
	_bereit = true
	var c = race.get("cam")
	if c is Camera3D:
		c.far = maxf(c.far, 2600.0)     # Gipfelkranz
	var ob = race.get("obst")
	if ob == null:
		return
	for o in ob.list:
		if o.kind == "zug":
			for k in o.node.get_children():
				k.visible = false
	if baum == null:
		return
	for tr in ob.traps:
		if tr.kind == "baum" and tr.model != null and tr.model.get("pivot") != null:
			var pv: Node3D = tr.model.pivot
			for k in pv.get_children():
				k.visible = false
			var mi := MeshInstance3D.new()
			mi.mesh = baum
			pv.add_child(mi)


func _process(dt: float) -> void:
	if race == null or race.get("obst") == null:
		return
	if not _bereit:
		_einrichten()
	_t += dt
	if rad != null:
		rad.rotation.z = -_t * 0.7
	if seil != null:
		var l := seil.get_baked_length()
		for g: Array in gondeln:
			var u := fposmod(float(g[1]) + _t * 5.0 / (2.0 * l), 1.0) * 2.0
			var hin := u < 1.0
			var x := (u if hin else 2.0 - u) * l
			var p := seil.sample_baked(x)
			var q := seil.sample_baked(minf(x + 1.0, l)) - seil.sample_baked(maxf(x - 1.0, 0.0))
			var yaw := -atan2(q.z, q.x)
			var n: Node3D = g[0]
			n.position = p + Basis(Vector3.UP, yaw) * Vector3(0, 0, -3.0 if hin else 3.0)
			n.rotation = Vector3(sin(_t * 0.9 + float(g[1]) * 20.0) * 0.05, yaw, 0)
	for o in race.obst.list:
		if o.kind != "zug":
			continue
		var lat: float = o.lat
		if lat > RUNDE - 41.0 - 120.0:
			lat -= RUNDE           # kommt schon wieder aus dem Südtunnel
		var yaw := -atan2(o.f.y, o.f.x) - PI * 0.5
		for k in zug.size():
			var x: float = lat + WAGEN[k]
			var n := zug[k]
			n.visible = x > von - 5.0 and x < bis + 5.0
			var p: Vector2 = o.c + o.n * x
			n.position = Vector3(p.x, o.h + 0.02, p.y)
			n.rotation.y = yaw
