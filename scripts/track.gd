class_name Track
extends RefCounted
## Streckendaten: Mittellinie, Höhenprofil, Begrenzungen, Untergrund, Boxengasse, Abzweigungen.
## Simulation läuft in der Ebene (x/z als Vector2), Höhe kommt aus dem Profil.
## Die Strecken selbst stehen in data/tracks.json (erzeugt mit tools/trackgen.py aus tools/track_defs.py).
## Eine Strecke besteht aus der Hauptlinie (dieses Objekt) und weiteren Pfaden (Abzweigungen, Boxengasse),
## die ebenfalls Track-Objekte sind (is_branch = true, nicht geschlossen).

const HW := 7.0        # halbe Fahrbahnbreite
const WALL := 11.5     # Standardabstand Mittellinie -> Bande
const FALL := 8.8      # an offenen Kanten: ab hier fällt man runter
const PIT_OFF := 14.0  # Versatz der Boxengasse zur Mittellinie
const PIT_HW := 3.8    # halbe Breite der Boxengasse
const PIT_RAMP := 50.0 # Länge der Ein- und Ausfahrt
const JOIN := 45.0     # an Abzweig-Enden darf man zwischen den Pfaden wechseln
const DATA := "res://data/tracks.json"
# Alte Konstanten (Boxengasse auf fester Geraden), nur noch für ältere Aufrufer
const START_X := 0.0
const PX0 := 0.0
const PX1 := 0.0
const PY0 := 0.0
const PY1 := 0.0
const PD0 := 0.0
const PD1 := 0.0
const PB0 := 0.0
const PB1 := 0.0

## Begrenzungsarten: [Abstand der Wand zur Mittellinie (0 = keine Wand), Absturzkante (0 = keine)]
const BOUNDS := {
	"bande": [11.5, 0.0], "zaun": [11.0, 0.0], "fels": [10.8, 0.0], "gebaeude": [9.8, 0.0],
	"container": [9.8, 0.0], "leitplanke": [10.4, 0.0], "mauer": [10.0, 0.0], "hecke": [10.5, 0.0],
	"feld": [26.0, 0.0], "strand": [30.0, 0.0], "kai": [26.0, 0.0], "offen": [0.0, FALL], "wasser": [0.0, FALL],
	"boxenmauer": [PIT_OFF - PIT_HW - 0.4, 0.0],
}
## Untergrund: [Tempo-Faktor, Grip-Faktor]
const SURF := {
	"asphalt": [1.0, 1.0], "beton": [1.0, 1.0], "pflaster": [0.97, 0.9], "holz": [0.97, 0.92],
	"erde": [0.93, 0.78], "kies": [0.9, 0.7], "sand": [0.86, 0.66], "schnee": [0.9, 0.6], "gras": [0.86, 0.68],
	"treibsand": [0.4, 0.5],
}
const SURF_NAMES := ["asphalt", "beton", "pflaster", "holz", "erde", "kies", "sand", "schnee", "gras", "treibsand"]

static var LAYOUTS: Array = _load_layouts()


static func _load_layouts() -> Array:
	var f := FileAccess.open(DATA, FileAccess.READ)
	if f == null:
		push_error("Streckendaten fehlen: " + DATA)
		return []
	var arr = JSON.parse_string(f.get_as_text())
	return arr if arr is Array else []


var layout: Dictionary
var title := ""
var P := PackedVector2Array()
var SS := PackedFloat32Array()
var TA := PackedFloat32Array()
var H := PackedFloat32Array()
var OPEN: Array[bool] = []          # irgendeine Seite ohne Wand (Absturz möglich)
var EDGE := PackedFloat32Array()    # sichtbare Breite (Mittel beider Seiten), geglättet
var EDGE_L := PackedFloat32Array()  # sichtbare Breite links / rechts
var EDGE_R := PackedFloat32Array()
var WL := PackedFloat32Array()      # Wandabstand links / rechts (0 = keine Wand)
var WR := PackedFloat32Array()
var FL := PackedFloat32Array()      # Absturzkante links / rechts (0 = keine)
var FR := PackedFloat32Array()
var BL: Array[String] = []          # Begrenzungsart links / rechts (für die Optik)
var BR: Array[String] = []
var SURFI := PackedByteArray()      # Untergrund (Index in SURF_NAMES)
var TUNNEL: Array[bool] = []
var WATER: Array[bool] = []
var WATER_Y := PackedFloat32Array()
var GAP: Array[bool] = []
var JUMP := PackedFloat32Array()    # Zusatzhöhe einer Sprungschanze an diesem Punkt (0 = keine)
var jumps: Array = []               # [{s0, s1, h, lat, w, gap}] Rampe von s0 bis zur Kante s1 (m auf diesem Pfad)
var traps: Array = []               # [{kind, s, side, lat, i}] auslösbare Fallen (Logik in obstacles.gd)
## 09.12.: Sonderabschnitte. Physik fährt dort eine gerade, ebene Strecke; das Bild (Auto, Kamera,
## Fahrbahn) wird verformt: "loop" = Looping, "tube" = Röhre mit Fahrt an Wand und Decke.
## [{kind, s0, s1, len, p0: Vector2, f: Vector2, n: Vector2, h0, r, k, w, rt, turns}]
var warps: Array = []
const LOOP_HW := 3.6   # halbe Fahrbahnbreite im Looping (Physik wird dort eingeengt)
var blocks: Array = []     # feste Hindernisse (Abzweig): {s, lat, len, w, kind, c, f, n, h}
var WARP: PackedInt32Array = PackedInt32Array()   # je Punkt: Index in warps oder -1
var water_regions: Array = []       # [{i0, i1, y, levels}] Wasserflächen, levels = Wasserstand je Runde
var WATER_R := PackedInt32Array()   # Wasserfläche an diesem Punkt (-1 = keine)
var BRIDGE: Array[bool] = []        # hier verläuft ein anderer Streckenteil darunter
var HIDE_L: Array[bool] = []        # Wand nur optisch weglassen (liegt auf einem anderen Pfad)
var HIDE_R: Array[bool] = []
var N := 0
var L := 0.0
var closed := true
var cannons: Array = []             # [Index Abschuss, Index Landung, s0, s1, Flughöhe]
var pads: Array[Vector2] = []
var pad_idx: Array[int] = []

# Pfade (nur Hauptlinie)
var branches: Array[Track] = []     # Abzweigungen (Abkürzungen, Alternativwege)
var pit: Track                      # Boxengasse
var pit_box_s := 0.0                # Position der Box auf der Boxengasse (m)
var box_spot := Vector2.ZERO
var pit_side := 1.0
var laps_default := 3

# Nur Abzweigungen / Boxengasse
var is_branch := false
var is_pit := false
var kind := ""
var main: Track
var s0 := 0.0   # Hauptlinien-Position am Anfang (m)
var s1 := 0.0   # Hauptlinien-Position am Ende (m)
var idx := 0    # Nummer in main.paths()
var join := JOIN  # Länge der Wechselzonen an beiden Enden
var hw := HW      # halbe Fahrbahnbreite dieses Pfads (Abkürzungen schmaler)


func _init(id: int = 0, data: Dictionary = {}, parent: Track = null) -> void:
	if parent != null:
		_init_branch(data, parent)
		return
	layout = LAYOUTS[clampi(id, 0, LAYOUTS.size() - 1)]
	title = layout["name"]
	laps_default = int(layout.get("laps", 3))
	_set_points(layout["pts"], true)
	_fill(layout)
	for c in layout.get("cannons", []):
		var a: float = c[0] * L
		var b: float = c[1] * L
		cannons.append([idx_at(a), idx_at(b), a, b, float(c[2])])
	for pd in layout.get("pads", []):
		var j := idx_at(pd[0] * L)
		pad_idx.append(j)
		pads.append(P[j] + normal_at(j) * pd[1])
	var n := 1
	for bd in layout.get("branches", []):
		var b := Track.new(0, bd, self)
		b.idx = n
		n += 1
		branches.append(b)
	if layout.has("pit"):
		_make_pit(layout["pit"])
		pit.idx = n
	_mark_bridges()
	_mark_hidden_walls()


func _init_branch(d: Dictionary, parent: Track) -> void:
	is_branch = true
	main = parent
	layout = d
	kind = d.get("kind", "alternativ")
	title = parent.title + " / " + kind
	closed = false
	hw = float(d.get("hw", HW))
	_set_points(d["pts"], false)
	s0 = float(d["from"]) * parent.L
	s1 = float(d["to"]) * parent.L
	_fill(d)


## Boxengasse: parallel zur Hauptlinie versetzt, mit Ein- und Ausfahrt
func _make_pit(pd: Dictionary) -> void:
	pit_side = float(pd.get("side", 1))
	var a: float = float(pd["from"]) * L
	var b: float = float(pd["to"]) * L
	var len := fposmod(b - a, L)
	var pts := []
	var n := int(len / 2.5)
	for k in n + 1:
		var s := a + len * k / n
		var u := s - a
		var off := PIT_OFF * _ramp(u / PIT_RAMP) * _ramp((len - u) / PIT_RAMP)
		var c := point_at(s)
		var nn := normal_at(idx_at(s))
		var q := c + nn * off * pit_side
		pts.append([q.x, q.y])
	var d := {"pts": pts, "from": pd["from"], "to": pd["to"], "kind": "box", "profile": [], "style": pd.get("style", "rennstrecke")}
	pit = Track.new(0, d, self)
	pit.is_pit = true
	pit.join = PIT_RAMP + 4.0
	# Höhe der Gasse folgt der Hauptlinie
	for i in pit.N:
		pit.H[i] = height_at(pit.P[i], nearest(pit.P[i])[0])
	# Wände: außen eng, innen Trennwand nur im Mittelteil (Ein-/Ausfahrt offen)
	for i in pit.N:
		var u: float = pit.SS[i]
		var mid := u > pit.join and u < pit.L - pit.join
		var inner := (PIT_HW + 0.4) if mid else 0.0
		var outer := PIT_HW + 1.2 if mid else WALL
		# Ausfahrt: Leitplanke bis zur Fahrbahn, damit man nicht vorher abkürzt
		# (bis zum Beginn der Rampe, gerade; danach offen statt einer Wellen-Planke)
		var gx := PIT_HW + 0.4
		if not mid and u > pit.L * 0.5 and _exit_off(pit.L - u) >= PIT_OFF - 0.05:
			mid = true
			inner = gx
			outer = PIT_HW + 1.2
		if pit_side > 0.0:
			pit.WL[i] = inner
			pit.WR[i] = outer
		else:
			pit.WR[i] = inner
			pit.WL[i] = outer
		pit.FL[i] = 0.0
		pit.FR[i] = 0.0
		pit.BL[i] = "boxenmauer" if (mid and pit_side > 0.0) else "bande"
		pit.BR[i] = "boxenmauer" if (mid and pit_side < 0.0) else "bande"
		pit.EDGE_L[i] = PIT_HW + 0.6
		pit.EDGE_R[i] = PIT_HW + 0.6
		pit.EDGE[i] = PIT_HW + 0.6
		pit.SURFI[i] = 0
	pit_box_s = pit.L * 0.5
	box_spot = pit.point_at(pit_box_s)
	# Hauptlinie: Trennwand zur Boxengasse im Mittelteil
	var j0 := idx_at(a + pit.join)
	var j1 := idx_at(b - 3.0)
	var i := j0
	var guard := 0
	while i != j1 and guard < N:
		var wv: float = BOUNDS["boxenmauer"][0]
		var to_end := fposmod(b - SS[i], L)
		if to_end < pit.join:
			# Trennwand an der Ausfahrt nur, solange die Gasse noch voll versetzt ist:
			# so bleibt sie gerade und endet sauber, statt der Rampe in Wellen zu folgen
			if _exit_off(to_end) < PIT_OFF - 0.05:
				i = (i + 1) % N
				guard += 1
				continue
		if pit_side > 0.0:
			WR[i] = wv
			FR[i] = 0.0
			BR[i] = "boxenmauer"
		else:
			WL[i] = wv
			FL[i] = 0.0
			BL[i] = "boxenmauer"
		i = (i + 1) % N
		guard += 1


# Versatz der Gasse kurz vor ihrem Ende (d = Meter bis zum Ende)
static func _exit_off(d: float) -> float:
	return PIT_OFF * _ramp(d / PIT_RAMP)

# Abstand Gassenmitte -> Trennplanke an der Ausfahrt (0 = offen)
static func _exit_guard(d: float) -> float:
	var off := _exit_off(d)
	var main_w := maxf(off - PIT_HW - 0.4, HW + 0.2)
	var x := off - main_w
	return x if x >= 1.2 else 0.0

static func _ramp(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func _set_points(pts: Array, is_closed: bool) -> void:
	closed = is_closed
	for p in pts:
		P.append(Vector2(p[0], p[1]))
	N = P.size()
	L = 0.0
	for i in N:
		SS.append(L)
		var j := i + 1
		if j >= N:
			j = 0 if closed else i
		var a := P[i]
		var b := P[j]
		if j == i:
			b = P[i] + (P[i] - P[i - 1])
		TA.append(atan2(b.y - a.y, b.x - a.x))
		if j != i:
			L += a.distance_to(b)


func _fill(d: Dictionary) -> void:
	var raw_l := PackedFloat32Array()
	var raw_r := PackedFloat32Array()
	for i in N:
		var f := SS[i] / maxf(1.0, L)
		H.append(_profile(d.get("profile", []), f))
		var bl := "bande"
		var br := "bande"
		for r in d.get("bounds", []):
			if f >= r[0] and f <= r[1]:
				bl = r[2]
				br = r[3]
		BL.append(bl)
		BR.append(br)
		var bdl: Array = BOUNDS.get(bl, BOUNDS["bande"])
		var bdr: Array = BOUNDS.get(br, BOUNDS["bande"])
		# schmale Pfade: Begrenzung rückt mit der Fahrbahnkante nach innen
		WL.append(bdl[0] - (HW - hw) if bdl[0] > 0.0 else bdl[0])
		WR.append(bdr[0] - (HW - hw) if bdr[0] > 0.0 else bdr[0])
		FL.append(bdl[1] - (HW - hw) if bdl[1] > 0.0 else 0.0)
		FR.append(bdr[1] - (HW - hw) if bdr[1] > 0.0 else 0.0)
		var sname := "asphalt"
		for r in d.get("surface", []):
			if f >= r[0] and f <= r[1]:
				sname = r[2]
		SURFI.append(maxi(0, SURF_NAMES.find(sname)))
		TUNNEL.append(_in(d, f, "tunnels") >= 0)
		var w := _in(d, f, "water")
		WATER.append(w >= 0)
		WATER_R.append(w)
		var wl: Array = d["water"][w][3] if w >= 0 and d["water"][w].size() > 3 else []
		WATER_Y.append((float(wl[0]) if not wl.is_empty() else float(d["water"][w][2])) if w >= 0 else -1000.0)
		var g := _in(d, f, "cannons")
		var gap: bool = g >= 0 and SS[i] > d["cannons"][g][0] * L + 4.0 and SS[i] < d["cannons"][g][1] * L - 4.0
		var jh := 0.0
		for jd in d.get("jumps", []):
			if float(jd.get("w", 2.0 * HW + 1.0)) < 2.0 * HW:
				continue   # Teilrampe: Fahrbahn bleibt flach, world.gd setzt einen Keil darauf
			var js0: float = float(jd["at"]) * L
			var js1: float = js0 + float(jd["len"])
			var u := fposmod(SS[i] - js0, L)
			if u <= js1 - js0:
				jh = float(jd["h"]) * u / maxf(1.0, js1 - js0)
			elif float(jd.get("gap", 0.0)) > 0.0 and u > js1 - js0 + 4.0 and u < js1 - js0 + float(jd["gap"]) + 2.0:
				gap = true
		JUMP.append(jh)
		GAP.append(gap)
		BRIDGE.append(false)
		raw_l.append(0.0 if GAP[i] else (FALL - 0.2 if FL[i] > 0.0 else minf(WL[i], 16.0)))
		raw_r.append(0.0 if GAP[i] else (FALL - 0.2 if FR[i] > 0.0 else minf(WR[i], 16.0)))
		OPEN.append(FL[i] > 0.0 or FR[i] > 0.0)
	for jd in d.get("jumps", []):
		var js0: float = float(jd["at"]) * L
		jumps.append({"s0": js0, "s1": js0 + float(jd["len"]), "h": float(jd["h"]), "lat": float(jd.get("lat", 0.0)),
			"w": float(jd.get("w", 2.0 * HW + 1.0)), "gap": float(jd.get("gap", 0.0))})
	for wd in d.get("warps", []):
		var ws: float = float(wd["at"]) * L
		var wl: float = float(wd.get("len", 75.0))
		var j0 := idx_at(ws)
		var fw := (point_at(ws + 2.0) - point_at(ws)).normalized()
		warps.append({"kind": str(wd.get("kind", "loop")), "s0": ws, "s1": ws + wl, "len": wl,
			"p0": point_at(ws), "f": fw, "n": Vector2(-fw.y, fw.x), "h0": H[j0],
			"r": wl / TAU, "k": float(wd.get("k", 1.3)), "w": float(wd.get("w", 7.5)),
			"rt": float(wd.get("rt", 7.0)), "turns": float(wd.get("turns", 1.0)), "vmin": float(wd.get("vmin", 17.0))})
	WARP.resize(N)
	WARP.fill(-1)
	for wi in warps.size():
		for i in N:
			var u := fposmod(SS[i] - float(warps[wi]["s0"]), L)
			if u <= float(warps[wi]["len"]):
				WARP[i] = wi
	for bd in d.get("blocks", []):
		var bs: float = float(bd["at"]) * L
		var bi := idx_at(bs)
		var bf := Vector2(cos(TA[bi]), sin(TA[bi]))
		var bn := normal_at(bi)
		blocks.append({"s": bs, "lat": float(bd["lat"]), "len": float(bd.get("len", 2.0)), "w": float(bd.get("w", 2.6)),
			"kind": str(bd.get("kind", "kisten")), "c": point_at(bs) + bn * float(bd["lat"]), "f": bf, "n": bn, "h": H[bi],
			"sperre": bool(bd.get("sperre", false))})
	for td in d.get("traps", []):
		var ts: float = float(td["at"]) * L
		traps.append({"kind": td["kind"], "s": ts, "side": float(td.get("side", 1.0)), "lat": float(td.get("lat", 9.0 * float(td.get("side", 1.0)))), "i": idx_at(ts)})
	for wk in d.get("water", []).size():
		var wd: Array = d["water"][wk]
		water_regions.append({"y": float(wd[2]), "levels": wd[3] if wd.size() > 3 else [], "i0": idx_at(float(wd[0]) * L), "i1": idx_at(float(wd[1]) * L)})
	for i in N:
		var sl := 0.0
		var sr := 0.0
		var cnt := 0
		for dd in range(-8, 9):
			var j := i + dd
			if closed:
				j = posmod(j, N)
			elif j < 0 or j >= N:
				continue
			sl += raw_l[j]
			sr += raw_r[j]
			cnt += 1
		EDGE_L.append(sl / cnt)
		EDGE_R.append(sr / cnt)
		EDGE.append((sl + sr) / (2.0 * cnt))


## Sonderabschnitt an Position s (m auf diesem Pfad), sonst {}
func warp_at(s: float) -> Dictionary:
	for w in warps:
		var u := fposmod(s - float(w["s0"]), L)
		if u <= float(w["len"]):
			return w
	return {}


func in_warp(i: int) -> bool:
	return WARP.size() > i and WARP[i] >= 0


## Roll-Winkel der Röhre bei u (0 = Boden). turns = Anzahl voller Umdrehungen.
## 13.12. (Dennis): gleichmäßig verdrehte Fahrbahn statt Stufen mit Knicken: kurzes weiches
## Ein- und Auslaufen, dazwischen konstante Drehrate.
static func tube_roll(w: Dictionary, u: float) -> float:
	var x := clampf(u / maxf(1.0, float(w["len"])), 0.0, 1.0)
	var e := 0.08   # Anfang und Ende flach
	if x < e or x > 1.0 - e:
		return 0.0 if x < e else TAU * float(w["turns"])
	var q := (x - e) / (1.0 - 2.0 * e)
	var r := 0.18   # Anteil für sanftes Ein-/Auslaufen
	# Rampenprofil: Drehrate steigt weich an, bleibt konstant, fällt weich ab (stetig differenzierbar)
	var m := 1.0 / (1.0 - r)   # Rate im Mittelteil
	var y: float
	if q < r:
		y = m * q * q / (2.0 * r)
	elif q > 1.0 - r:
		var p := 1.0 - q
		y = 1.0 - m * p * p / (2.0 * r)
	else:
		y = m * (q - r * 0.5)
	return y * TAU * float(w["turns"])


## Bild-Transform eines Punkts im Sonderabschnitt: Spalten x = vorwärts, y = oben, z = rechts.
## u = Weg seit Abschnittsbeginn, lat = Querversatz, lift = Höhe über der Fahrbahn.
static func warp_xf(w: Dictionary, u: float, lat: float, lift: float = 0.0, roll_k: float = 1.0) -> Transform3D:
	var f2: Vector2 = w["f"]
	var n2: Vector2 = w["n"]
	var p2: Vector2 = w["p0"]
	var f := Vector3(f2.x, 0.0, f2.y)
	var n := Vector3(n2.x, 0.0, n2.y)
	var up := Vector3.UP
	var base := Vector3(p2.x, float(w["h0"]), p2.y) + f * u
	if str(w["kind"]) == "tube":
		var rt: float = w["rt"]
		var psi := tube_roll(w, u) * roll_k + lat / rt
		var axis := base + up * rt
		var outv := n * sin(psi) - up * cos(psi)     # vom Röhrenmittelpunkt zur Fahrbahn
		var o := axis + outv * (rt - lift)
		var y := -outv
		var x := f
		return Transform3D(Basis(x, y, x.cross(y)), o)
	var r: float = w["r"]
	var k: float = w["k"]
	var hw: float = float(w["w"]) * 0.5
	var phi := u / maxf(0.01, r)
	var c := base + f * (k * r * sin(phi)) + up * (r * (1.0 - cos(phi))) + n * (lat + hw * sin(phi))
	var tng := (f * (1.0 + k * cos(phi)) + up * sin(phi) + n * (hw * cos(phi) / r)).normalized()
	var upc := n.cross(tng).normalized()
	return Transform3D(Basis(tng, upc, tng.cross(upc)), c + upc * lift)


## Markiert Punkte, unter denen ein anderer Streckenteil (tiefer) durchführt
func _mark_bridges() -> void:
	var all := paths()
	for a in all:
		for i in range(0, a.N, 2):
			for b in all:
				var step := 3
				for j in range(0, b.N, step):
					if b == a and absi(i - j) < 40:
						continue
					if a.H[i] - b.H[j] > 5.0 and a.P[i].distance_squared_to(b.P[j]) < 196.0:
						a.BRIDGE[i] = true
						if i + 1 < a.N:
							a.BRIDGE[i + 1] = true
						break
				if a.BRIDGE[i]:
					break


## Wände, die auf der Fahrbahn eines anderen Pfades stehen würden (z. B. Hecken einer
## Abkürzung quer über die Hauptstraße), nur optisch weglassen. Physik bleibt wie sie ist.
func _mark_hidden_walls() -> void:
	var all := paths()
	for pth in all:
		pth.HIDE_L.resize(pth.N)
		pth.HIDE_L.fill(false)
		pth.HIDE_R.resize(pth.N)
		pth.HIDE_R.fill(false)
		if pth.is_pit:
			continue
		for i in pth.N:
			for side: float in [-1.0, 1.0]:
				var w: float = pth.WL[i] if side < 0.0 else pth.WR[i]
				if w <= 0.0:
					continue
				var wp: Vector2 = pth.P[i] + pth.normal_at(i) * side * w
				for o in all:
					if o == pth or o.is_pit:
						continue
					var r := o.hw + 0.9
					var nr: Array = o.nearest(wp)
					if nr[1] < r and absf(o.H[nr[0]] - pth.H[i]) < 2.5:
						if side < 0.0:
							pth.HIDE_L[i] = true
						else:
							pth.HIDE_R[i] = true
						break


## Wand an Index i / Seite optisch ausgeblendet?
func wall_hidden(i: int, side: float) -> bool:
	if HIDE_L.size() != N:
		return false
	return HIDE_L[i] if side < 0.0 else HIDE_R[i]


## Alle Pfade: Hauptlinie, Abzweigungen, Boxengasse
func paths() -> Array[Track]:
	var r: Array[Track] = [self]
	r.append_array(branches)
	if pit != null:
		r.append(pit)
	return r


## Index des Abschnitts (tunnels/water/cannons), in dem der Anteil f liegt, sonst -1
func _in(d: Dictionary, f: float, key: String) -> int:
	var arr: Array = d.get(key, [])
	for k in arr.size():
		if f >= arr[k][0] and f <= arr[k][1]:
			return k
	return -1


func _profile(prof: Array, f: float) -> float:
	for k in prof.size() - 1:
		var a: Array = prof[k]
		var b: Array = prof[k + 1]
		if f >= a[0] and f <= b[0]:
			var u: float = (f - a[0]) / maxf(0.0001, b[0] - a[0])
			return lerpf(a[1], b[1], u * u * (3.0 - 2.0 * u))
	return 0.0 if prof.is_empty() else float(prof[-1][1])


func idx_at(s: float) -> int:
	s = fposmod(s, L) if closed else clampf(s, 0.0, L)
	var lo := 0
	var hi := N - 1
	while lo < hi:
		var m := (lo + hi + 1) >> 1
		if SS[m] <= s:
			lo = m
		else:
			hi = m - 1
	return lo


## Punkt auf der Mittellinie bei Position s (interpoliert)
func point_at(s: float) -> Vector2:
	s = fposmod(s, L) if closed else clampf(s, 0.0, L)
	var i := idx_at(s)
	var j := (i + 1) % N if closed else mini(i + 1, N - 1)
	var seg := P[i].distance_to(P[j])
	return P[i].lerp(P[j], clampf((s - SS[i]) / maxf(0.001, seg), 0.0, 1.0))


## Begrenzung der Strecke (für Minikarte und Gelände): Rect2 in Metern
func bounds() -> Rect2:
	var r := Rect2(P[0], Vector2.ZERO)
	for p in P:
		r = r.expand(p)
	for b in branches:
		for p in b.P:
			r = r.expand(p)
	if pit != null:
		for p in pit.P:
			r = r.expand(p)
	return r


## Nächster Mittellinienpunkt. Gibt [index, abstand] zurück. href: Höhe zum Unterscheiden von Brücken.
func nearest(p: Vector2, from: int = -1, href: float = -9999.0) -> Array:
	var best := 1e18
	var bi := 0
	if from < 0:
		for i in N:
			var q := p.distance_squared_to(P[i])
			if href > -9000.0 and absf(H[i] - href) > 4.5:
				q += 2500.0
			if q < best:
				best = q
				bi = i
	else:
		for d in range(-30, 31):
			var i := from + d
			if closed:
				i = posmod(i, N)
			elif i < 0 or i >= N:
				continue
			var q := p.distance_squared_to(P[i])
			if q < best:
				best = q
				bi = i
		if best > 18.0 * 18.0:
			return nearest(p, -1, H[from])
	# auf das Segment projizieren für genauen Abstand
	return [bi, sqrt(best)]


## Seitlicher Versatz (positiv = rechts in Fahrtrichtung)
func lateral(p: Vector2, i: int) -> float:
	return (p - P[i]).dot(normal_at(i))


## Höhe der Fahrbahn an einer Position (Index als Startwert für die Suche)
func height_at(p: Vector2, i: int) -> float:
	# Liegt der Punkt hinter dem nächsten Stützpunkt, gilt das Segment davor (sonst Treppenstufen an Steigungen)
	var j := (i + 1) % N if closed else mini(i + 1, N - 1)
	var seg := P[j] - P[i]
	var u := (p - P[i]).dot(seg) / maxf(0.0001, seg.length_squared())
	if u < 0.0:
		var h := posmod(i - 1, N) if closed else maxi(0, i - 1)
		if h != i:
			var sg := P[i] - P[h]
			var v := clampf((p - P[h]).dot(sg) / maxf(0.0001, sg.length_squared()), 0.0, 1.0)
			return lerpf(H[h], H[i], v)
	return lerpf(H[i], H[j], clampf(u, 0.0, 1.0))


## Steigung (Höhe pro Meter) in Fahrtrichtung der Strecke
## Höhe der Sprungschanze für eine Position s / Querversatz lat auf diesem Pfad (0 = keine Rampe)
func jump_h(s: float, lat: float) -> float:
	for j in jumps:
		var u := fposmod(s - float(j["s0"]), L) if closed else s - float(j["s0"])
		var ln: float = j["s1"] - j["s0"]
		if u >= 0.0 and u <= ln and absf(lat - float(j["lat"])) <= float(j["w"]) * 0.5:
			return float(j["h"]) * u / ln
	return 0.0


## Wasserstand einer Wasserfläche setzen (Flut pro Runde)
func set_water_level(r: int, y: float) -> void:
	for i in N:
		if WATER_R[i] == r:
			WATER_Y[i] = y


func slope(i: int) -> float:
	var j := (i + 1) % N if closed else mini(i + 1, N - 1)
	if j == i:
		return 0.0
	return (H[j] - H[i]) / maxf(0.01, P[i].distance_to(P[j]))


func normal_at(i: int) -> Vector2:
	var k := posmod(i - 1, N) if closed else maxi(0, i - 1)
	var a := (TA[k] + wrapf(TA[i] - TA[k], -PI, PI) * 0.5)
	return Vector2(-sin(a), cos(a))


## Hauptlinien-Position zu einer Position s auf diesem Pfad
func main_s(s: float) -> float:
	if not is_branch:
		return s
	return fposmod(s0 + fposmod(s1 - s0, main.L) * clampf(s / maxf(1.0, L), 0.0, 1.0), main.L)


## Untergrund-Werte [Tempo, Grip] an Index i
func surf_at(i: int) -> Array:
	return SURF[SURF_NAMES[SURFI[i]]]


func in_pit_rect(_p: Vector2) -> bool:
	return false


## Flacher Bereich um Boxengasse und Startaufstellung (für das Gelände)
func flat_zone(p: Vector2) -> bool:
	if pit != null:
		var nr := pit.nearest(p)
		if nr[1] < 30.0:
			return true
	var a := nearest(p)
	var s: float = SS[a[0]]
	return a[1] < 30.0 and (s < 30.0 or s > L - 60.0)
