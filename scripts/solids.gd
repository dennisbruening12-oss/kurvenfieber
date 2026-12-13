class_name Solids
extends RefCounted
## Feste Hindernisse neben der Strecke (Häuser, Container, Felsen, Stützen, Mauerstücke) bei race.gd anmelden.
## race.add_solid(c, f, hl, hw, y0, y1, breakable, node): Quader in x/z (hl = halbe Länge entlang f,
## hw = halbe Breite quer), wirkt nur für Karts zwischen y0 und y1. breakable: das Teil kippt um (node.knock(dir)),
## das Auto wird nur gebremst. Ohne add_solid (ältere race.gd) landen die Einträge in race.get_meta("kf_solids").

static func add(race: Node, c: Vector2, f: Vector2, hl: float, hw: float, y0: float = -50.0, y1: float = 50.0, breakable: bool = false, node: Node = null) -> void:
	if hl < 0.05 or hw < 0.05:
		return
	if f.length_squared() < 1e-6:
		f = Vector2.RIGHT
	f = f.normalized()
	if race.has_method("add_solid"):
		race.add_solid(c, f, hl, hw, y0, y1, breakable, node)
	else:
		var arr: Array = race.get_meta("kf_solids", [])
		arr.append([c, f, hl, hw, y0, y1, breakable, node])
		race.set_meta("kf_solids", arr)


## Quader aus der Mesh-Box (lokal) und der Platzierung xf; top_cut: oben etwas frei lassen
## (z. B. Container unter einer Fahrbahn: Karts oben drauf dürfen nicht hängen bleiben)
static func box(race: Node, ab: AABB, xf: Transform3D, breakable: bool = false, node: Node = null, top_cut: float = 0.3, shrink: float = 0.05) -> void:
	var cw := xf * ab.get_center()
	var ax := xf.basis.x * (ab.size.x * 0.5)
	var az := xf.basis.z * (ab.size.z * 0.5)
	var vx := Vector2(ax.x, ax.z)
	var vz := Vector2(az.x, az.z)
	var y0 := 1e9
	var y1 := -1e9
	for k in 8:
		var p := xf * Vector3(ab.position.x + ab.size.x * float(k & 1), ab.position.y + ab.size.y * float((k >> 1) & 1), ab.position.z + ab.size.z * float((k >> 2) & 1))
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	var f := vx
	var hl := vx.length()
	var hw := vz.length()
	if hw > hl:
		f = vz
		var t := hl
		hl = hw
		hw = t
	add(race, Vector2(cw.x, cw.z), f, hl - shrink, hw - shrink, y0 - 1.0, y1 - top_cut, breakable, node)


## Schlanker Pfosten/Stamm (Laterne, Baum, Mast)
static func post(race: Node, p: Vector3, r: float, height: float, breakable: bool = false, node: Node = null) -> void:
	add(race, Vector2(p.x, p.z), Vector2.RIGHT, r, r, p.y - 1.0, p.y + height, breakable, node)
