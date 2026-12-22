class_name StilMesh
extends RefCounted
## Baukasten für den stilisierten Look: erzeugt Formen mit Vertexfarben in EIN Mesh mit EINEM Material
## (shaders/stil/stil.gdshader). Die Oberflächenart steht in UV2.x (siehe Konstanten), ein Zusatzwert in UV2.y.

const MATT := 0.0      # einfache Farbe
const WAND := 1.0      # Farbe kommt je Kopie aus INSTANCE_CUSTOM (Hausfarbe)
const GLAS := 2.0      # Fenster: tags Spiegelung, nachts teils beleuchtet (UV = 0..1 im Fenster, UV2.y = Zufall)
const NEON := 3.0      # leuchtet in Vertexfarbe (UV2.y = Stärke)
const AKZENT := 4.0    # Akzentfarbe je Kopie (INSTANCE_CUSTOM.a wählt aus der Palette)
const LACK := 5.0      # glatt, leicht glänzend
const LAUB := 6.0      # Blätter: Wind (UV.y = Steifigkeit 0..1), durchscheinend
const NEON_AKZENT := 7.0   # leuchtet in Akzentfarbe
const STOFF := 8.0     # Fahnen, Segel, Sonnenschirme: leichtes Wehen (UV.y)

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var m := Transform3D.IDENTITY    # aktuelle Lage für alle folgenden Formen
var kind := MATT
var par := 0.0
var col := Color.WHITE
## Vereinfachte Fassung für die Ferne und für Schatten: entsteht beim Bauen automatisch mit (kleine Teile fehlen,
## Rundungen gröber, keine Fasen). null = dies ist selbst die Fernfassung.
var fern: StilMesh = null
var nur_fein := false     # folgende Formen nur in der Nahfassung
var _tiefe := 0


func _init(ist_fern: bool = false) -> void:
	if not ist_fern:
		fern = StilMesh.new(true)


## Fernfassung vorbereiten; liefert null, wenn sie diese Form nicht bekommt
func _f() -> StilMesh:
	if fern == null or nur_fein or _tiefe > 0:
		return null
	fern.m = m
	fern.col = col
	fern.kind = kind
	fern.par = par
	return fern


func set_col(cc: Color, k: float = MATT, p: float = 0.0) -> StilMesh:
	col = cc
	kind = k
	par = p
	return self


func _pt(p: Vector3, nn: Vector3, u: Vector2) -> void:
	v.append(m * p)
	n.append((m.basis * nn).normalized())
	c.append(col)
	uv.append(u)
	uv2.append(Vector2(kind, par))


## Dreieck mit Ecknormalen; Umlaufsinn wird selbst passend zur Normalen gewählt
func tri(a: Vector3, b: Vector3, d: Vector3, na: Vector3, nb: Vector3, nd: Vector3, ua := Vector2.ZERO, ub := Vector2.ZERO, ud := Vector2.ZERO) -> void:
	var f := _f()
	if f != null:
		f.tri(a, b, d, na, nb, nd, ua, ub, ud)
	var g := (b - a).cross(d - a)
	if g.dot(na + nb + nd) > 0.0:
		_pt(a, na, ua)
		_pt(d, nd, ud)
		_pt(b, nb, ub)
	else:
		_pt(a, na, ua)
		_pt(b, nb, ub)
		_pt(d, nd, ud)


## Viereck a-b-c-d (umlaufend), eine Normale
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nn: Vector3) -> void:
	tri(a, b, d, nn, nn, nn, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1))
	tri(a, d, e, nn, nn, nn, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1))


func quad_n(a: Vector3, b: Vector3, d: Vector3, e: Vector3, na: Vector3, nb: Vector3, nd: Vector3, ne: Vector3) -> void:
	tri(a, b, d, na, nb, nd, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1))
	tri(a, d, e, na, nd, ne, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1))


## Quader, p = Mitte. bev > 0: gefaste Kanten (nimmt den Klotz-Look, Kanten fangen Licht)
func box(p: Vector3, s: Vector3, bev: float = 0.0, bottom: bool = false) -> void:
	var f := _f()
	if f != null and (s.x + s.y + s.z - maxf(s.x, maxf(s.y, s.z)) - minf(s.x, minf(s.y, s.z))) > 0.21:
		f.box(p, s, 0.0, bottom)
	_tiefe += 1
	_box(p, s, bev, bottom)
	_tiefe -= 1


func _box(p: Vector3, s: Vector3, bev: float = 0.0, bottom: bool = false) -> void:
	var h := s * 0.5
	var b := minf(bev, minf(h.x, minf(h.y, h.z)) * 0.9)
	for ax in 3:
		for sg: float in [-1.0, 1.0]:
			if ax == 1 and sg < 0.0 and not bottom:
				continue
			var u := (ax + 1) % 3
			var w := (ax + 2) % 3
			var nn := Vector3.ZERO
			nn[ax] = sg
			var o: Array[Vector3] = []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var k := Vector3.ZERO
				k[ax] = sg * h[ax]
				k[u] = q.x * (h[u] - b)
				k[w] = q.y * (h[w] - b)
				o.append(p + k)
			quad(o[0], o[1], o[2], o[3], nn)
	if b <= 0.0:
		return
	# 12 Kanten
	for ax in 3:
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		for su: float in [-1.0, 1.0]:
			for sw: float in [-1.0, 1.0]:
				var a := Vector3.ZERO
				a[u] = su * h[u]
				a[w] = sw * (h[w] - b)
				var d := Vector3.ZERO
				d[u] = su * (h[u] - b)
				d[w] = sw * h[w]
				var e := Vector3.ZERO
				e[ax] = h[ax] - b
				var nu := Vector3.ZERO
				nu[u] = su
				var nw := Vector3.ZERO
				nw[w] = sw
				quad_n(p + a - e, p + a + e, p + d + e, p + d - e, nu, nu, nw, nw)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var a := p + Vector3(sx * h.x, sy * (h.y - b), sz * (h.z - b))
				var d := p + Vector3(sx * (h.x - b), sy * h.y, sz * (h.z - b))
				var e := p + Vector3(sx * (h.x - b), sy * (h.y - b), sz * h.z)
				tri(a, d, e, Vector3(sx, 0, 0), Vector3(0, sy, 0), Vector3(0, 0, sz))


## Kegelstumpf/Zylinder von a nach b
func tube(a: Vector3, b: Vector3, r0: float, r1: float, seg: int = 10, caps: bool = true) -> void:
	var f := _f()
	if f != null and maxf(r0, r1) > 0.055:
		f.tube(a, b, r0, r1, clampi(seg / 2, 3, 7), caps and maxf(r0, r1) > 0.25)
	_tiefe += 1
	_tube(a, b, r0, r1, seg, caps)
	_tiefe -= 1


func _tube(a: Vector3, b: Vector3, r0: float, r1: float, seg: int = 10, caps: bool = true) -> void:
	var d := (b - a)
	var len := d.length()
	if len < 1e-5:
		return
	d /= len
	var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
	var y := d.cross(x)
	var sl := (r0 - r1) / len
	for i in seg:
		var a0 := i * TAU / seg
		var a1 := (i + 1) * TAU / seg
		var e0 := x * cos(a0) + y * sin(a0)
		var e1 := x * cos(a1) + y * sin(a1)
		var n0 := (e0 + d * sl).normalized()
		var n1 := (e1 + d * sl).normalized()
		if r1 > 1e-4:
			quad_n(a + e0 * r0, a + e1 * r0, b + e1 * r1, b + e0 * r1, n0, n1, n1, n0)
			if caps:
				tri(b, b + e0 * r1, b + e1 * r1, d, d, d)
		else:
			tri(a + e0 * r0, a + e1 * r0, b, n0, n1, (n0 + n1).normalized())
		if caps and r0 > 1e-4:
			tri(a, a + e0 * r0, a + e1 * r0, -d, -d, -d)


## Rotationskörper um Y. prof = [Vector2(Radius, Höhe)] von unten nach oben
func lathe(o: Vector3, prof: Array, seg: int = 14) -> void:
	var f := _f()
	if f != null and _breit(prof) > 0.12:
		f.lathe(o, prof, clampi(seg / 2, 5, 9))
	_tiefe += 1
	_lathe(o, prof, seg)
	_tiefe -= 1


func _lathe(o: Vector3, prof: Array, seg: int = 14) -> void:
	for k in prof.size() - 1:
		var p0: Vector2 = prof[k]
		var p1: Vector2 = prof[k + 1]
		var t := (p1 - p0)
		var nn := Vector2(t.y, -t.x).normalized()
		for i in seg:
			var a0 := i * TAU / seg
			var a1 := (i + 1) * TAU / seg
			var e0 := Vector3(cos(a0), 0, sin(a0))
			var e1 := Vector3(cos(a1), 0, sin(a1))
			var n0 := e0 * nn.x + Vector3.UP * nn.y
			var n1 := e1 * nn.x + Vector3.UP * nn.y
			if p0.x < 1e-4:
				tri(o + Vector3.UP * p0.y, o + e0 * p1.x + Vector3.UP * p1.y, o + e1 * p1.x + Vector3.UP * p1.y, n0, n0, n1)
			elif p1.x < 1e-4:
				tri(o + e0 * p0.x + Vector3.UP * p0.y, o + e1 * p0.x + Vector3.UP * p0.y, o + Vector3.UP * p1.y, n0, n1, n0)
			else:
				quad_n(o + e0 * p0.x + Vector3.UP * p0.y, o + e1 * p0.x + Vector3.UP * p0.y, o + e1 * p1.x + Vector3.UP * p1.y, o + e0 * p1.x + Vector3.UP * p1.y, n0, n1, n1, n0)


func _breit(prof: Array) -> float:
	var b := 0.0
	for q: Vector2 in prof:
		b = maxf(b, q.x)
	return b


## Ellipsoid, optional mit Beule-Funktion (Vector3 -> float) für runde Felsen und Büsche
func ball(o: Vector3, r: Vector3, seg: int = 12, rings: int = 8, bump: Callable = Callable()) -> void:
	var f := _f()
	if f != null and maxf(r.x, maxf(r.y, r.z)) > 0.17:
		f.ball(o, r, clampi(seg / 2, 5, 12), clampi(rings / 2, 3, 7), bump)
	_tiefe += 1
	_ball(o, r, seg, rings, bump)
	_tiefe -= 1


func _ball(o: Vector3, r: Vector3, seg: int = 12, rings: int = 8, bump: Callable = Callable()) -> void:
	var pts: Array = []
	for j in rings + 1:
		var row: Array[Vector3] = []
		var b := PI * j / rings
		for i in seg:
			var a := i * TAU / seg
			var d := Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
			var k := 1.0
			if bump.is_valid():
				k = bump.call(d)
			row.append(d * k)
		pts.append(row)
	var nrm: Array = []
	for j in rings + 1:
		var row: Array[Vector3] = []
		for i in seg:
			var up: Vector3 = pts[maxi(j - 1, 0)][i]
			var dn: Vector3 = pts[mini(j + 1, rings)][i]
			var le: Vector3 = pts[j][(i + seg - 1) % seg]
			var ri: Vector3 = pts[j][(i + 1) % seg]
			var g := ((dn - up) * r).cross((ri - le) * r)
			if j == 0 or j == rings or g.length() < 1e-6:
				g = pts[j][i]
			elif g.dot(pts[j][i]) < 0.0:
				g = -g
			row.append(g.normalized())
		nrm.append(row)
	for j in rings:
		for i in seg:
			var i1 := (i + 1) % seg
			var y := 1.0 - float(j) / rings
			var y1 := 1.0 - float(j + 1) / rings
			var a: Vector3 = o + pts[j][i] * r
			var b2: Vector3 = o + pts[j][i1] * r
			var c2: Vector3 = o + pts[j + 1][i1] * r
			var d2: Vector3 = o + pts[j + 1][i] * r
			if j > 0:
				tri(a, b2, c2, nrm[j][i], nrm[j][i1], nrm[j + 1][i1], Vector2(0, y), Vector2(0, y), Vector2(0, y1))
			if j < rings - 1 or rings < 3:
				tri(a, c2, d2, nrm[j][i], nrm[j + 1][i1], nrm[j + 1][i], Vector2(0, y), Vector2(0, y1), Vector2(0, y1))


## Fläche mit Vieleck-Umriss in der XY-Ebene bei z, Normale +-Z (konvex)
func poly(pts: Array, z: float, nz: float) -> void:
	var nn := Vector3(0, 0, nz)
	for i in range(1, pts.size() - 1):
		tri(Vector3(pts[0].x, pts[0].y, z), Vector3(pts[i].x, pts[i].y, z), Vector3(pts[i + 1].x, pts[i + 1].y, z), nn, nn, nn, pts[0], pts[i], pts[i + 1])


## Rundbogen-Umriss (Breite b, Kämpferhöhe h, Halbkreis darüber), Mitte unten bei x
static func bogen(x: float, y: float, b: float, h: float, seg: int = 8) -> Array:
	var o: Array = [Vector2(x - b * 0.5, y), Vector2(x + b * 0.5, y)]
	for i in seg + 1:
		var a := PI * i / seg
		o.append(Vector2(x + cos(a) * b * 0.5, y + h + sin(a) * b * 0.5))
	return o


## Blatt/Wedel: Mittelrippe als Punktliste, Breite je Punkt, leicht V-förmig gefaltet, beidseitig sichtbar (Shader)
func blatt(rip: Array, wid: Array, side: Vector3, fold: float = 0.25) -> void:
	for i in rip.size() - 1:
		var p0: Vector3 = rip[i]
		var p1: Vector3 = rip[i + 1]
		var t0 := float(i) / (rip.size() - 1)
		var t1 := float(i + 1) / (rip.size() - 1)
		var up := (p1 - p0).cross(side).normalized()
		if up.y < 0.0:
			up = -up
		for sg: float in [-1.0, 1.0]:
			var a: Vector3 = p0 + side * sg * wid[i] - up * wid[i] * fold
			var b: Vector3 = p1 + side * sg * wid[i + 1] - up * wid[i + 1] * fold
			var nn: Vector3 = (up + side * sg * 0.35).normalized()
			tri(p0, p1, b, nn, nn, nn, Vector2(0, t0), Vector2(0, t1), Vector2(1, t1))
			tri(p0, b, a, nn, nn, nn, Vector2(0, t0), Vector2(1, t1), Vector2(1, t0))


func done(mat: Material = null) -> ArrayMesh:
	var am := ArrayMesh.new()
	if v.is_empty():
		return am
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.index()
	am = st.commit()
	am.surface_set_material(0, mat if mat != null else Stil.mat())
	if fern != null and fern.v.size() * 5 < v.size() * 4 and not fern.v.is_empty():
		am.set_meta("fern", fern.done(mat))
	return am
