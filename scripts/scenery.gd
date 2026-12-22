class_name Scenery
extends RefCounted
## Landschaft um die Strecke: Gelände (Berge, Hügel, Stadtboden, Strand, Meer), Tunnel, Seen,
## Felsen und Bäume. Gilt für alle Pfade (Hauptlinie, Abzweigungen, Boxengasse).
## Nichts davon beeinflusst die Fahrphysik. Stadt-, Hafen- und Autobahn-Ausstattung baut dressing.gd.

const CELL := 2.5          # Rasterweite des Geländes (m)
const MARGIN := 420.0      # so weit reicht das Gelände über die Strecke hinaus
const CORRIDOR := 13.0     # bis hierhin (ab Mittellinie) bleibt das Gelände unter der Fahrbahn
const REACH := 115.0       # Reichweite des Abstandsfeldes
const TUN_W := 11.8        # halbe Tunnelbreite
const TUN_H := 8.5         # Tunnelhöhe in der Mitte
const SEA_Y := -1.6        # Meeresspiegel (Küste, Hafen)
const SEA_BED := -11.0
const ROCK_PATH := "res://assets/scenery/rock_1.glb"
const TEX := {
	"rock": "res://assets/textures/rock.png", "grass": "res://assets/textures/grass.png",
	"paved": "res://assets/textures/concrete.jpg", "cobble": "res://assets/textures/cobble.jpg",
	"sand": "res://assets/textures/sand.jpg", "forest": "res://assets/textures/forest_floor.jpg",
}

## Landschaftsarten
## height: Berghöhe, flat/ramp: ab wann und wie schnell das Gelände ansteigt, ridge: Größe der Bergzüge,
## ground: Boden nahe der Straße (grass/paved/cobble), forest: Baumart, trees: Dichte, rocks: Felsdichte
const BIOMES := {
	"alpin": {"rock": Color(1.0, 1.0, 1.0), "grass": "", "height": 1.0, "snow": 78.0, "terrace": 0.0, "trees": 0.55, "ridge": 0.0045, "flat": 20.0, "ramp": 80.0, "forest": "pine", "rocks": 1.0},
	"wald": {"rock": Color(0.95, 0.95, 0.9), "grass": "4c7a36", "height": 0.62, "snow": 999.0, "terrace": 0.0, "trees": 0.95, "ridge": 0.004, "flat": 18.0, "ramp": 70.0, "forest": "mixed", "rocks": 0.3, "floor": 0.3},
	"canyon": {"rock": Color(1.25, 0.72, 0.5), "grass": "8c5e40", "height": 0.85, "snow": 999.0, "terrace": 9.0, "trees": 0.06, "ridge": 0.006, "strata": 1.0, "flat": 20.0, "ramp": 80.0, "forest": "pine", "rocks": 1.0},
	"hochgebirge": {"rock": Color(0.92, 0.95, 1.0), "grass": "4f7a45", "height": 1.7, "snow": 52.0, "terrace": 0.0, "trees": 0.35, "ridge": 0.0035, "flat": 20.0, "ramp": 80.0, "forest": "pine", "rocks": 1.0},
	"kueste": {"rock": Color(1.08, 1.0, 0.9), "grass": "7f9a4e", "height": 0.55, "snow": 999.0, "terrace": 0.0, "trees": 0.3, "ridge": 0.005, "flat": 24.0, "ramp": 70.0, "forest": "palm", "rocks": 0.6, "sea": true},
	"hafen": {"rock": Color(1.0, 1.0, 1.0), "grass": "6f8a50", "height": 0.18, "snow": 999.0, "terrace": 0.0, "trees": 0.03, "ridge": 0.003, "flat": 150.0, "ramp": 120.0, "forest": "maple", "rocks": 0.0, "sea": true, "ground": "paved", "paved_r": 70.0},
	"autobahn": {"rock": Color(1.0, 1.0, 1.0), "grass": "5f8f42", "height": 0.32, "snow": 999.0, "terrace": 0.0, "trees": 0.35, "ridge": 0.003, "flat": 45.0, "ramp": 110.0, "forest": "mixed", "rocks": 0.15, "fields": 1.0},
	"altstadt": {"rock": Color(1.0, 0.97, 0.92), "grass": "5a8a45", "height": 0.22, "snow": 999.0, "terrace": 0.0, "trees": 0.25, "ridge": 0.004, "flat": 90.0, "ramp": 120.0, "forest": "maple", "rocks": 0.0, "ground": "cobble", "paved_r": 34.0, "city": true},
	"stadt_nacht": {"rock": Color(0.9, 0.9, 0.95), "grass": "3e5a3a", "height": 0.2, "snow": 999.0, "terrace": 0.0, "trees": 0.08, "ridge": 0.003, "flat": 140.0, "ramp": 150.0, "forest": "maple", "rocks": 0.0, "ground": "paved", "paved_r": 40.0, "city": true},
	"hauptstadt": {"rock": Color(1.0, 1.0, 1.0), "grass": "54884a", "height": 0.25, "snow": 999.0, "terrace": 0.0, "trees": 0.15, "ridge": 0.003, "flat": 130.0, "ramp": 150.0, "forest": "maple", "rocks": 0.0, "ground": "paved", "paved_r": 38.0, "city": true},
}

const F_TUNNEL := 1
const F_GAP := 2
const F_BRIDGE := 4
const F_SEA := 8
const F_OPEN := 16
const F_FELS := 32
const F_FLAT := 64
const F_STRAND := 128
const F_WARP := 256     # Looping/Röhre: Gelände frei, keine Felsen/Bäume/Gras

var T: Track
var biome: Dictionary
var bname := "alpin"
var parent: Node3D
var all_paths: Array[Track] = []
var nx := 0
var nz := 0
var x0 := 0.0
var z0 := 0.0
var hgt := PackedFloat32Array()
var dist := PackedFloat32Array()
var nh := PackedFloat32Array()     # Höhe des nächsten Fahrbahnpunkts
var nlow := PackedFloat32Array()   # tiefste Fahrbahn in der Nähe (unter Brücken)
var nflag := PackedInt32Array()
var _keep := PackedByteArray()   # Geländepunkte über Tunneln (nicht absenken, nicht ausschneiden)
var nwat := PackedFloat32Array()   # Wasserspiegel des nächsten Punkts (See) oder NAN
var mask := PackedColorArray()     # Bodenarten: r gepflastert, g Sand, b Waldboden/Acker
var noise := FastNoiseLite.new()
var parcels := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var sea := false
var sea_c := Vector2.ZERO
var sea_dir := Vector2.ZERO
var avg_h := 0.0


static func build(p: Node3D, track: Track) -> Scenery:
	var s := Scenery.new()
	s.T = track
	s.parent = p
	s._run()
	return s


func _run() -> void:
	bname = T.layout.get("biome", "alpin")
	biome = BIOMES.get(bname, BIOMES["alpin"])
	if Stil.on():
		biome = biome.duplicate()
		if bname == "kueste":
			biome["height"] = 0.42
			biome["ridge"] = 0.0042
	all_paths = T.paths()
	sea = biome.get("sea", false)
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED if not Stil.on() else FastNoiseLite.FRACTAL_FBM   # Stil: runde Hügel
	noise.fractal_octaves = 5 if not Stil.on() else 2
	noise.frequency = biome.ridge
	noise.seed = T.title.hash()
	detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	detail.frequency = 0.03
	detail.fractal_octaves = 3
	detail.seed = T.title.hash() + 7
	parcels.noise_type = FastNoiseLite.TYPE_CELLULAR
	parcels.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	parcels.frequency = 0.011
	parcels.domain_warp_enabled = true
	parcels.domain_warp_amplitude = 25.0
	parcels.seed = T.title.hash() + 3
	for h in T.H:
		avg_h += h
	avg_h /= maxf(1.0, T.N)
	if sea:
		_sea_side()
	_distance_field()
	_heights()
	if Stil.skript != null:
		Stil.skript.call("gelaende_formen", self)   # Seen, Klippen, Plätze der Strecke
	_terrain_mesh()
	for pth in all_paths:
		_tunnels(pth)
	_water()
	if not Stil.on():
		_rocks_and_trees()


# ---------- Meer: auf welcher Seite liegt es? ----------
func _side_type(pth: Track, i: int, side: float) -> String:
	if pit_zone(pth, i, side):
		return "boxenmauer"   # dort liegt die Boxengasse: keine Felswand, kein Abhang
	return pth.BL[i] if side < 0.0 else pth.BR[i]


## Liegt Punkt i der Hauptlinie auf der Seite der Boxengasse (inkl. Ein-/Ausfahrt)?
static func pit_zone(pth: Track, i: int, side: float) -> bool:
	if pth.pit == null or pth.is_pit or signf(side) != signf(pth.pit_side):
		return false
	var pd = pth.layout.get("pit")
	if not (pd is Dictionary):
		return false
	var a: float = float(pd["from"])
	var b: float = float(pd["to"])
	# Wand der Hauptlinie überlappt Ein- und Ausfahrt um ca. 6 m mit der Außenwand der Gasse: keine Lücke
	var o := 6.0 / pth.L
	var f: float = pth.SS[i] / pth.L
	return fposmod(f - a - o, 1.0) <= fposmod(b - a, 1.0) - 2.0 * o


func _sea_side() -> void:
	# Mittel aller Randpunkte mit Strand/offener Kante/Wasser -> Richtung zum Meer
	var acc := Vector2.ZERO
	var cen := Vector2.ZERO
	var n := 0
	for i in range(0, T.N, 2):
		for side: float in [-1.0, 1.0]:
			var bt := _side_type(T, i, side)
			if bt in ["strand", "offen", "wasser"]:
				acc += T.normal_at(i) * side
				cen += T.P[i]
				n += 1
	var bb := T.bounds()
	if n == 0:
		sea_dir = Vector2(1, 0)
		sea_c = Vector2(bb.end.x + 40.0, bb.get_center().y)
		return
	sea_dir = acc.normalized() if acc.length() > 0.01 else Vector2(1, 0)
	sea_c = cen / n
	# Ebene durch den äußersten Streckenpunkt in Meeresrichtung (das Meer liegt dahinter)
	var far := -1e9
	for p in T.P:
		far = maxf(far, (p - sea_c).dot(sea_dir))
	sea_c += sea_dir * (far * 0.6)


# ---------- Abstand jedes Rasterpunkts zur Strecke ----------
func _distance_field() -> void:
	var bb := T.bounds()
	x0 = floorf((bb.position.x - MARGIN) / CELL) * CELL
	z0 = floorf((bb.position.y - MARGIN) / CELL) * CELL
	nx = int((bb.end.x + MARGIN - x0) / CELL) + 1
	nz = int((bb.end.y + MARGIN - z0) / CELL) + 1
	var cnt := nx * nz
	dist.resize(cnt)
	dist.fill(1e6)
	nh.resize(cnt)
	nh.fill(0.0)
	nlow.resize(cnt)
	nlow.fill(1e6)
	nflag.resize(cnt)
	nflag.fill(0)
	nwat.resize(cnt)
	nwat.fill(NAN)
	var rc := int(ceilf(REACH / CELL))
	for pth in all_paths:
		var near_start := 30.0
		for i in range(0, pth.N, 2):
			var p := pth.P[i]
			var nrm := pth.normal_at(i)
			var flat_here := pth.is_pit or (pth == T and (pth.SS[i] < near_start or pth.SS[i] > pth.L - 60.0))
			var f0 := 0
			if tube(pth, i):
				f0 |= F_TUNNEL
			if pth.GAP[i]:
				f0 |= F_GAP
			if pth.BRIDGE[i]:
				f0 |= F_BRIDGE
			var cx := int(roundf((p.x - x0) / CELL))
			var cz := int(roundf((p.y - z0) / CELL))
			for dz in range(-rc, rc + 1):
				var z := cz + dz
				if z < 0 or z >= nz:
					continue
				var wz := z0 + z * CELL
				for dx in range(-rc, rc + 1):
					var x := cx + dx
					if x < 0 or x >= nx:
						continue
					var wx := x0 + x * CELL
					var v := Vector2(wx - p.x, wz - p.y)
					var d := v.length()
					if d > REACH:
						continue
					var k := z * nx + x
					if d < CORRIDOR + 9.0:
						nlow[k] = minf(nlow[k], pth.H[i])
					if flat_here and d < 30.0:
						nflag[k] |= F_FLAT
					if d < dist[k]:
						dist[k] = d
						nh[k] = pth.H[i]
						var side := 1.0 if v.dot(nrm) >= 0.0 else -1.0
						var bt := _side_type(pth, i, side)
						var fl := f0 | (nflag[k] & F_FLAT)
						if bt == "offen" or bt == "wasser":
							fl |= F_OPEN
							if sea:
								fl |= F_SEA
						elif bt == "strand":
							fl |= F_STRAND
							if sea:
								fl |= F_SEA
						elif bt == "fels":
							fl |= F_FELS
						nflag[k] = fl
						nwat[k] = pth.WATER_Y[i] if pth.WATER[i] else NAN


## Abstände über die Reichweite hinaus fortsetzen (Chamfer-Verfahren, zwei Durchläufe)
var far := PackedFloat32Array()
func _far_distance() -> void:
	far = dist.duplicate()
	var dg := CELL * 1.4142
	for z in nz:
		for x in nx:
			var k := z * nx + x
			var v := far[k]
			if x > 0: v = minf(v, far[k - 1] + CELL)
			if z > 0:
				v = minf(v, far[k - nx] + CELL)
				if x > 0: v = minf(v, far[k - nx - 1] + dg)
				if x < nx - 1: v = minf(v, far[k - nx + 1] + dg)
			far[k] = v
	for z in range(nz - 1, -1, -1):
		for x in range(nx - 1, -1, -1):
			var k := z * nx + x
			var v := far[k]
			if x < nx - 1: v = minf(v, far[k + 1] + CELL)
			if z < nz - 1:
				v = minf(v, far[k + nx] + CELL)
				if x < nx - 1: v = minf(v, far[k + nx + 1] + dg)
				if x > 0: v = minf(v, far[k + nx - 1] + dg)
			far[k] = v


func _heights() -> void:
	var eigen := Stil.skript != null and Stil.skript.has_method("landschaft")      # eigene Landschaft der Strecke
	_far_distance()
	var gipfel := Stil.art == "gipfelsturm"
	if gipfel:
		KulisseGipfelsturm.vorbereiten(T)
	var cnt := nx * nz
	hgt.resize(cnt)
	mask.resize(cnt)
	var hm: float = biome.height
	var terr: float = biome.terrace
	var flat: float = biome.flat
	var ramp: float = biome.ramp
	var paved_r: float = biome.get("paved_r", 0.0)
	var ground: String = biome.get("ground", "grass")
	var city: bool = biome.get("city", false)
	var fields: float = biome.get("fields", 0.0)
	var floor_w: float = biome.get("floor", 0.0)
	for z in nz:
		for x in nx:
			var k := z * nx + x
			var wx := x0 + x * CELL
			var wz := z0 + z * CELL
			var d := far[k]
			var has := dist[k] < 1e5
			var fl := nflag[k]
			var base := avg_h
			if has:
				base = (nlow[k] if nlow[k] < 1e5 else nh[k]) - 0.06
				if fl & F_TUNNEL:
					base = nh[k] - 0.06
				base = lerpf(base, avg_h, smoothstep(REACH - 45.0, REACH, d))
			var ridge := noise.get_noise_2d(wx, wz) * 0.5 + 0.5
			var mountain := (18.0 + ridge * ridge * 95.0 + minf(d, 400.0) * 0.12) * hm
			if gipfel:
				mountain = KulisseGipfelsturm.hoehe(wx, wz, d)
			if terr > 0.0:
				# Gesteinsstufen, aber ohne ganz flache Simse (die wirkten bei feinem Raster wie Scherben)
				var stepped := floorf(mountain / terr) * terr + smoothstep(0.0, 1.0, fposmod(mountain, terr) / terr) * terr
				mountain = lerpf(mountain, stepped, 0.5)
			mountain += detail.get_noise_2d(wx, wz) * 4.0 * clampf(hm * 1.5, 0.3, 1.0)
			var fz := flat
			var rp := ramp
			if fl & F_FELS and d < 60.0:
				# Felswand direkt hinter der Begrenzung
				# im Flachland (Autobahn) niedriger und flacher, sonst steht eine gerade Felswand in der Ebene
				fz = Track.WALL + 0.5
				rp = 26.0 + (1.0 - clampf(hm, 0.0, 1.0)) * 22.0
				mountain = maxf(mountain * 0.7, (14.0 + ridge * 8.0) * clampf(hm * 1.8, 0.45, 1.0))
			var f := smoothstep(fz, fz + rp, d)
			var in_tunnel := has and (fl & F_TUNNEL) != 0
			if in_tunnel and gipfel:
				f = 1.0
				mountain = maxf(mountain, TUN_H + 10.0 + clampf(d - CORRIDOR, 0.0, 26.0) * 0.6 * KulisseGipfelsturm.tunnelberg(Vector2(wx, wz)))
			elif gipfel:
				f = maxf(f, KulisseGipfelsturm.tunnelberg(Vector2(wx, wz)) * smoothstep(CORRIDOR, 42.0, d))
				if fl & F_FELS and d < 60.0:
					f = lerpf(f, smoothstep(flat, flat + ramp, d), smoothstep(34.0, 60.0, d))
			elif in_tunnel and d < 70.0:
				f = 1.0
				if city or hm < 0.45:
					mountain = maxf(mountain, TUN_H + 2.5 + maxf(0.0, d - 30.0) * 0.2)
				else:
					mountain = maxf(mountain, TUN_H + 10.0 + (d - CORRIDOR) * 0.6)
			if fl & F_FLAT and not in_tunnel:
				f = 0.0
			if gipfel:
				mountain = minf(mountain, KulisseGipfelsturm.deckel(Vector2(wx, wz)))
			var h := base + f * mountain - 0.06
			# offene Kante (ohne Meer): Böschung fällt ab
			if has and (fl & F_OPEN) and not (fl & F_SEA) and not in_tunnel:
				var drop := 9.0 * smoothstep(Track.FALL - 0.5, Track.FALL + 7.0, d) * (1.0 - smoothstep(45.0, 80.0, d))
				h -= drop
			# See
			if has and not is_nan(nwat[k]):
				var wl: float = nwat[k]
				var bed: float = minf(nh[k], wl - 2.0) - 0.4
				var shore := smoothstep(CORRIDOR, CORRIDOR + 70.0, d)
				h = lerpf(bed, maxf(h, wl + 1.5), shore)
			# Schlucht unter einem Kanonen-Sprung
			if has and (fl & F_GAP) and d < 60.0:
				h = lerpf(-48.0, h, smoothstep(22.0, 60.0, d))
			# Meer
			var sand := 0.0
			if sea:
				var sw := 0.0
				var hp := smoothstep(-25.0, 35.0, (Vector2(wx, wz) - sea_c).dot(sea_dir))
				if has:
					if fl & F_STRAND:
						sw = smoothstep(Track.HW + 6.0, Track.HW + 60.0, d)
						sand = 1.0 - smoothstep(Track.HW + 50.0, Track.HW + 75.0, d)
					elif fl & F_SEA:
						sw = smoothstep(Track.FALL, Track.FALL + 9.0, d)
					sw = maxf(sw, hp * smoothstep(REACH - 40.0, REACH, d))
				else:
					sw = hp
				if (fl & F_FLAT) and d < 30.0:
					sw = 0.0
				if sw > 0.0:
					var bed2 := SEA_BED if not (fl & F_STRAND) else lerpf(SEA_Y + 0.4, SEA_BED, smoothstep(Track.HW + 40.0, Track.HW + 90.0, d))
					h = lerpf(h, bed2, sw)
				sand = maxf(sand, 1.0 - smoothstep(SEA_Y + 0.6, SEA_Y + 2.6, h))
				if bname == "hafen":
					sand *= 0.0
			if eigen:
				h = Stil.skript.call("landschaft", wx, wz, d, base)
			hgt[k] = h
			# Bodenarten
			var paved := 0.0
			if ground != "grass" and has:
				paved = 1.0 - smoothstep(paved_r - 8.0, paved_r + 4.0, d + detail.get_noise_2d(wx * 2.0, wz * 2.0) * 6.0)
			if fl & F_FLAT and d < 26.0:
				paved = maxf(paved, 1.0 if ground != "grass" else 0.0)
			var soil := 0.0
			if floor_w > 0.0:
				soil = clampf(detail.get_noise_2d(wx * 0.7, wz * 0.7) * 2.0 + floor_w - 0.2, 0.0, 1.0) * (1.0 - paved)
			if fields > 0.0 and d > 28.0:
				# Felder: unregelmäßige Parzellen (Zellrauschen), etwa jede dritte ist ein Acker
				if parcels.get_noise_2d(wx, wz) > 0.35:
					soil = maxf(soil, 0.85 * smoothstep(28.0, 40.0, d))
			mask[k] = Color(paved, sand, soil, 0.0)
	if gipfel:
		KulisseGipfelsturm.glaetten(self)


## Geländehöhe an einer Weltposition (bilinear)
func height(wx: float, wz: float) -> float:
	var fx := clampf((wx - x0) / CELL, 0.0, nx - 1.001)
	var fz := clampf((wz - z0) / CELL, 0.0, nz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var ux := fx - ix
	var uz := fz - iz
	var a := lerpf(hgt[iz * nx + ix], hgt[iz * nx + ix + 1], ux)
	var b := lerpf(hgt[(iz + 1) * nx + ix], hgt[(iz + 1) * nx + ix + 1], ux)
	return lerpf(a, b, uz)


func _cell(wx: float, wz: float) -> int:
	var x := clampi(int(roundf((wx - x0) / CELL)), 0, nx - 1)
	var z := clampi(int(roundf((wz - z0) / CELL)), 0, nz - 1)
	return z * nx + x


## keine Bäume im Wasser oder in der Schlucht
func ni_ok(wx: float, wz: float) -> bool:
	var k := _cell(wx, wz)
	var h := height(wx, wz)
	if not is_nan(nwat[k]) and h < nwat[k] + 0.5:
		return false
	if sea and h < SEA_Y + 0.8:
		return false
	return (nflag[k] & F_GAP) == 0 or dist[k] > 60.0


func dist_at(wx: float, wz: float) -> float:
	return dist[_cell(wx, wz)]


func flat_at(wx: float, wz: float) -> bool:
	return (nflag[_cell(wx, wz)] & F_FLAT) != 0


func mask_at(wx: float, wz: float) -> Color:
	return mask[_cell(wx, wz)]


# ---------- Geländenetz ----------
func _terrain_mesh() -> void:
	_keep = _tunnel_hills()
	_branch_fill()
	_warp_clear()
	var keep := _keep
	# Böschung des Einschnitts: im Gebirge steil (ca. 50°), im Flachland flacher, sonst wirkt sie wie eine Mauer
	var cut_slope := lerpf(0.7, 1.2, clampf((float(biome.height) - 0.3) / 0.4, 0.0, 1.0))
	cut_slope = Stil.info("einschnitt", cut_slope)
	if biome.get("city", false):
		_parking_ground()
	if bname == "hafen":
		# Container-Deck und Kanonenrampe stehen auf Containerstapeln (Dressing): kein Erddamm darunter
		for k in nx * nz:
			if dist[k] < Track.HW + 30.0 and nh[k] > 3.0 and nh[k] < 1e5 and (nflag[k] & F_SEA) == 0:
				hgt[k] = minf(hgt[k], -0.1 + maxf(0.0, dist[k] - (Track.HW + 5.0)) * 0.5)
	# Hang im Fahrbahn-Korridor (außer Tunnel) auf Fahrbahnhöhe absenken: ergibt einen Geländeeinschnitt
	# mit Böschung statt eines Lochs im Berg, durch das man ins Leere sieht
	# Obergrenze steigt ab Fahrbahnrand mit max. ca. 50° an: durchgehende Böschung ohne Sägezahn-Kante
	for k in nx * nz:
		if dist[k] < CORRIDOR + 30.0 and (nflag[k] & F_TUNNEL) == 0 and not keep[k] and nh[k] > -1e5 and dist[k] < 1e5:
			var road := (nlow[k] if nlow[k] < 1e5 else nh[k])
			var cap := road - 0.25 + maxf(0.0, dist[k] - (Track.HW + 4.0)) * cut_slope
			if hgt[k] > cap:
				hgt[k] = cap
	if Stil.art == "hafen":
		KulisseHafen.hafen_gelaende(self)   # Hafenbecken mit geraden Kaikanten
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cnt := nx * nz
	verts.resize(cnt)
	norms.resize(cnt)
	uvs.resize(cnt)
	for z in nz:
		for x in nx:
			var k := z * nx + x
			verts[k] = Vector3(x0 + x * CELL, hgt[k], z0 + z * CELL)
			var hl := hgt[z * nx + maxi(x - 1, 0)]
			var hr := hgt[z * nx + mini(x + 1, nx - 1)]
			var hd := hgt[maxi(z - 1, 0) * nx + x]
			var hu := hgt[mini(z + 1, nz - 1) * nx + x]
			norms[k] = Vector3(hl - hr, 2.0 * CELL, hd - hu).normalized()
			uvs[k] = Vector2(verts[k].x, verts[k].z) * 0.05
	var idx := PackedInt32Array()
	for z in nz - 1:
		for x in nx - 1:
			var a := z * nx + x
			var b := a + 1
			var c := a + nx
			var d := c + 1
			# Fahrbahn-Korridor freilassen, wo Gelände die Strecke verdecken würde
			# (nur noch nötig, wo der Hang nicht abgesenkt wird, z. B. am Tunnel; sonst entstünden Löcher)
			if _pokes(a) or _pokes(b) or _pokes(c) or _pokes(d):
				continue
			idx.append_array([a, b, c, b, d, c])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = mask
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _terrain_mat()
	mi.add_to_group("terrain")
	parent.add_child(mi)


## Berg über jedem Tunnel: Gelände über der Röhre mindestens Decke + 2,5 m, seitlich abfallend,
## vor den Portalen schnell abfallend (die Einfahrt schneidet danach die Korridor-Absenkung frei).
## Gibt zurück, welche Punkte nicht abgesenkt werden dürfen (über und neben der Röhre).
func _tunnel_hills() -> PackedByteArray:
	var keep := PackedByteArray()
	keep.resize(nx * nz)
	var R := TUN_W + 40.0
	if bname == "hafen":
		return keep   # Hafen: Tunnel durch Containerstapel, kein Berg
	var city_flat: bool = biome.get("city", false)
	for pth: Track in T.paths():
		for ids: Array in _runs(pth):
			if ids.size() < 2:
				continue
			for n in ids.size():
				var i: int = ids[n]
				var nb: int = ids[mini(n + 1, ids.size() - 1)] if n < ids.size() - 1 else ids[maxi(n - 1, 0)]
				var tdir: Vector2 = (pth.P[nb] - pth.P[i]).normalized()
				var half := pth.P[nb].distance_to(pth.P[i]) * 0.52 + 0.3   # knapp: sonst ragen am Portal einzelne Bergpunkte als Säulen vor den Eingang
				var top: float = pth.H[i] + TUN_H + 2.5 + (0.0 if city_flat else 8.0 * clampf(biome.height, 0.3, 1.0))
				var c: Vector2 = pth.P[i]
				var gx0 := maxi(0, int(floor((c.x - R - x0) / CELL)))
				var gx1 := mini(nx - 1, int(ceil((c.x + R - x0) / CELL)))
				var gz0 := maxi(0, int(floor((c.y - R - z0) / CELL)))
				var gz1 := mini(nz - 1, int(ceil((c.y + R - z0) / CELL)))
				for gz in range(gz0, gz1 + 1):
					for gx in range(gx0, gx1 + 1):
						var k := gz * nx + gx
						var rel := Vector2(x0 + gx * CELL, z0 + gz * CELL) - c
						var along := rel.dot(tdir)
						var lat := absf(rel.cross(tdir))
						var out := 0.0
						if n == 0:
							out = maxf(0.0, -along)      # vor dem Eingangsportal
						elif n == ids.size() - 1:
							out = maxf(0.0, -along)      # hinter dem Ausgangsportal (tdir zeigt nach innen)
						elif absf(along) > half:
							continue
						if n > 0 and n < ids.size() - 1 and absf(along) > half:
							continue
						# Portalmündung: die ersten Meter in der Röhre ausschneiden, sonst legt sich der Hang
						# als Rampe vor den Eingang und man sieht nur Fels. Die Stirnwand deckt den Rand ab.
						if (n == 0 or n == ids.size() - 1) and along >= -0.6 and along < 7.0 and lat < TUN_W + 2.0:
							keep[k] = 2
						if (n == 0 or n == ids.size() - 1) and along > half:
							continue
						if lat > R:
							continue
						var target := top - maxf(0.0, lat - (TUN_W + 3.0)) * 0.55 - out * 1.4
						if city_flat:
							# Stadt: Unterführung statt Berg. Decke knapp bedeckt, ringsum Straßenniveau
							if lat < TUN_W + 25.0 and out < 6.0:
								var cover := maxf(0.0, pth.H[i] + TUN_H + 0.4) if lat < TUN_W + 3.0 else 0.0
								if hgt[k] > cover and not (keep[k] == 2):
									hgt[k] = maxf(cover, minf(hgt[k], 0.0))
								if out <= 0.0 and lat < TUN_W + 3.0 and keep[k] != 2:
									keep[k] = 1
							continue
						var other := dist[k] < 1e5 and dist[k] < lat - 2.0 and dist[k] < Track.HW + 25.0
						if other:
							# eine andere Fahrbahn liegt näher (z. B. Weg über den Tunnelberg): Hang bis knapp unter sie
							target = minf(target, nh[k] - 0.3 + maxf(0.0, dist[k] - 5.0) * 0.6)
						if target > hgt[k]:
							hgt[k] = target
						if out <= 0.0 and lat < TUN_W + 22.0 and not other and keep[k] != 2:
							keep[k] = 1
	return keep


## Unter einem erhöhten Beton-Abzweig (Parkhaus) bleibt der Boden eben, statt dem Weg als Damm zu folgen
func _parking_ground() -> void:
	var beton := Track.SURF_NAMES.find("beton")
	for b: Track in T.branches:
		if b.SURFI.size() == 0 or b.SURFI[b.N / 2] != beton:
			continue
		for i in b.N:
			var H: float = b.H[i]
			if H < 0.7:
				continue
			var c: Vector2 = b.P[i]
			var R := b.hw + 14.0
			var gx0 := maxi(0, int(floor((c.x - R - x0) / CELL)))
			var gx1 := mini(nx - 1, int(ceil((c.x + R - x0) / CELL)))
			var gz0 := maxi(0, int(floor((c.y - R - z0) / CELL)))
			var gz1 := mini(nz - 1, int(ceil((c.y + R - z0) / CELL)))
			for gz in range(gz0, gz1 + 1):
				for gx in range(gx0, gx1 + 1):
					var k := gz * nx + gx
					if absf(nh[k] - H) > 0.6 or dist[k] > R:
						continue   # nächste Fahrbahn ist nicht dieser Abzweig
					hgt[k] = minf(hgt[k], -0.06 + maxf(0.0, dist[k] - (b.hw + 3.0)) * 0.6)


## Looping und Röhre: Gelände ringsum unter die Fahrbahn, Zellen markieren (keine Deko dort)
func _warp_clear() -> void:
	for pth: Track in T.paths():
		if pth.WARP.size() != pth.N:
			continue
		for i in pth.N:
			if not pth.in_warp(i):
				continue
			var w: Dictionary = pth.warps[pth.WARP[i]]
			var tube_k := str(w.get("kind", "")) == "tube"
			var R := (float(w.get("rt", 7.0)) + 6.0) if tube_k else (float(w.get("w", 7.5)) + 5.0)
			var c: Vector2 = pth.P[i]
			var H: float = pth.H[i]
			var R2 := R + 14.0
			var gx0 := maxi(0, int(floor((c.x - R2 - x0) / CELL)))
			var gx1 := mini(nx - 1, int(ceil((c.x + R2 - x0) / CELL)))
			var gz0 := maxi(0, int(floor((c.y - R2 - z0) / CELL)))
			var gz1 := mini(nz - 1, int(ceil((c.y + R2 - z0) / CELL)))
			for gz in range(gz0, gz1 + 1):
				for gx in range(gx0, gx1 + 1):
					var k := gz * nx + gx
					var d := Vector2(x0 + gx * CELL, z0 + gz * CELL).distance_to(c)
					if d > R2:
						continue
					nflag[k] |= F_WARP
					# innen unter der Fahrbahn, außen Böschung mit ca. 45°
					var cap := H - 0.4 + maxf(0.0, d - R)
					if hgt[k] > cap:
						hgt[k] = cap
					if _keep.size() > k and _keep[k] == 1:
						_keep[k] = 0


## Abzweige, die über dem Gelände liegen (Bergpfad, Felssims): Damm bis knapp unter die Fahrbahn,
## damit der Weg nicht in der Luft hängt. Nicht über anderen Fahrbahnen (Brücken bleiben frei).
func _branch_fill() -> void:
	for b: Track in T.branches:
		for i in range(0, b.N, 2):
			if b.GAP[i] or b.TUNNEL[i] or b.WATER[i]:
				continue
			var c: Vector2 = b.P[i]
			var H: float = b.H[i]
			var R := b.hw + 16.0
			var gx0 := maxi(0, int(floor((c.x - R - x0) / CELL)))
			var gx1 := mini(nx - 1, int(ceil((c.x + R - x0) / CELL)))
			var gz0 := maxi(0, int(floor((c.y - R - z0) / CELL)))
			var gz1 := mini(nz - 1, int(ceil((c.y + R - z0) / CELL)))
			for gz in range(gz0, gz1 + 1):
				for gx in range(gx0, gx1 + 1):
					var k := gz * nx + gx
					var d := Vector2(x0 + gx * CELL, z0 + gz * CELL).distance_to(c)
					if d > R:
						continue
					if nlow[k] < 1e5 and nlow[k] < H - 2.5:
						continue   # darunter liegt eine andere Fahrbahn
					if (nflag[k] & (F_TUNNEL | F_SEA)) != 0:
						continue
					var target := H - 0.3 - maxf(0.0, d - (b.hw + 1.5)) * 0.9
					if target > hgt[k]:
						hgt[k] = target


## Ragt dieser Geländepunkt im Fahrbahnbereich über die Straße?
func _pokes(k: int) -> bool:
	if _keep.size() > k and _keep[k] == 2:
		return true
	if _keep.size() > k and _keep[k] == 1:
		return false
	if dist[k] >= Track.HW + 3.0 or dist[k] >= 1e5:
		return false
	var road := (nlow[k] if nlow[k] < 1e5 else nh[k])
	return hgt[k] > road + 0.05


## Höchster Fahrbahnpunkt in der Nähe der vier Ecken (+1 m): darüber würde Gelände die Strecke verdecken
func _road_top(a: int, b: int, c: int, d: int) -> float:
	var top := -1e9
	for k in [a, b, c, d]:
		if dist[k] < 1e5:
			top = maxf(top, nlow[k] if nlow[k] < 1e5 else nh[k])
	return top + 1.0


func _tex(key: String) -> Texture2D:
	return load(TEX[key]) if ResourceLoader.exists(TEX[key]) else null


func _terrain_mat() -> ShaderMaterial:
	if Stil.on():
		return Stil.gelaende(SEA_Y if sea else -100.0)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/terrain.gdshader")
	sm.set_shader_parameter("noise_a", Visuals._noise_tex("terrain_n", 0.02, 5, false))
	sm.set_shader_parameter("detail_n", Visuals._noise_tex("terrain_dn", 0.05, 5, true, 6.0))
	var gc: String = biome.grass if biome.grass != "" else T.layout.get("grass", "3f8f3c")
	sm.set_shader_parameter("grass_col", Color(gc))
	sm.set_shader_parameter("rock_tint", biome.rock)
	sm.set_shader_parameter("snow_h", biome.snow)
	sm.set_shader_parameter("strata", biome.get("strata", 0.0))
	if bname == "canyon":
		sm.set_shader_parameter("sand_col", Color("8c5e40"))   # wie der Schluchtboden: keine hellen Sandflecken
	var el = parent.get("env_layout")
	if (el is Dictionary and el.get("night", false)) or T.layout.get("night", false):
		sm.set_shader_parameter("grass_col", Color(gc).darkened(0.2))
	for pair in [["rock", "rock_tex", "use_rock_tex"], ["grass", "grass_tex", "use_grass_tex"], ["sand", "sand_tex", "use_sand_tex"]]:
		var t := _tex(pair[0])
		if t != null:
			sm.set_shader_parameter(pair[1], t)
			sm.set_shader_parameter(pair[2], true)
	var pk := "cobble" if biome.get("ground", "") == "cobble" else "paved"
	var pt := _tex(pk)
	if pt != null:
		sm.set_shader_parameter("paved_tex", pt)
		sm.set_shader_parameter("use_paved_tex", true)
	sm.set_shader_parameter("paved_scale", 0.18 if pk == "cobble" else 0.08)
	var ft := _tex("forest")
	if ft != null:
		sm.set_shader_parameter("soil_tex", ft)
		sm.set_shader_parameter("use_soil_tex", true)
	if biome.get("fields", 0.0) > 0.0:
		sm.set_shader_parameter("soil_col", Color("8a7a4a"))
		sm.set_shader_parameter("soil_rows", 1.0)
	return sm


## Niedrigste andere Fahrbahn über c (mit ihrer Breite plus Rand), sonst sehr hoch
func _road_above(pth: Track, c: Vector2, h: float) -> float:
	var best := 1e9
	for o: Track in T.paths():
		if o == pth:
			continue
		var nr: Array = o.nearest(c)
		var j: int = nr[0]
		if o.H[j] > h + 2.0 and float(nr[1]) < maxf(maxf(o.WL[j], o.WR[j]), o.hw) + 4.0:
			best = minf(best, o.H[j])
	return best


# ---------- Tunnel ----------
## Hafen-Tunnel: Gasse aus Containerstapeln (2 hoch) und Containerdach, wo keine andere Fahrbahn darüber liegt
var stil_container := {}   # Stil: Tunnelcontainer (Name -> Lagen), gezeichnet von KulisseHafen
func _container_tunnel(pth: Track, ids: Array) -> void:
	if Stil.on() and pth == T:
		return   # Stil: hier steht die Fischhalle (KulisseHafen)
	var names := ["CT_Container_40ft_High_Cube_Blue", "CT_Container_40ft_High_Cube_Orange", "CT_Container_40ft_Standard_Green", "CT_Container_40ft_Reefer_High_Cube"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pth.L) + ids[0]
	var batches := {}
	var acc := 99.0
	var w := pth.hw + 1.8
	for n in range(1, ids.size()):
		var i: int = ids[n]
		acc += pth.P[i].distance_to(pth.P[ids[n - 1]])
		if acc < 12.4:
			continue
		acc = 0.0
		var f := pth.P[mini(i + 1, pth.N - 1)] - pth.P[maxi(i - 1, 0)]
		var yaw := -atan2(f.y, f.x)
		var nrm := pth.normal_at(i)
		var roof := _free_above(pth, i)
		# Krümmung: ein gerader 12-m-Container ragt in der Kurve mit den Enden nach innen (Pfeilhöhe)
		var ia := maxi(i - 6, 0)
		var ib := mini(i + 6, pth.N - 1)
		var dth := absf(angle_difference(pth.TA[ia], pth.TA[ib]))
		var seg := maxf(1.0, pth.P[ia].distance_to(pth.P[ib]))
		var sag := 12.2 * 12.2 * dth / (8.0 * seg)
		for side: float in [-1.0, 1.0]:
			var wall: float = pth.WL[i] if side < 0.0 else pth.WR[i]
			if wall <= 0.0:
				wall = w
			var c := pth.P[i] + nrm * side * (maxf(w, wall + 0.15) + 1.25 + sag)
			var y: float = pth.H[i]
			var ceil_y := _road_above(pth, c, pth.H[i])
			for lv in 2:
				var nm: String = names[rng.randi() % names.size()]
				# nicht durch eine darüberliegende Fahrbahn (Deck) stoßen
				if y + maxf(Props.size("port", nm).y, 2.6) > ceil_y - 0.1:
					break
				if not batches.has(nm):
					batches[nm] = []
				batches[nm].append(Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x, y, c.y)))
				y += maxf(Props.size("port", nm).y, 2.6)
		if roof:
			# Dach: Container quer über die Gasse
			for k in 5:
				var nm2: String = names[rng.randi() % names.size()]
				var off := (k - 2) * 2.5
				var c2 := pth.P[i] + (f.normalized() * off)
				if not batches.has(nm2):
					batches[nm2] = []
				batches[nm2].append(Transform3D(Basis(Vector3.UP, yaw + PI / 2.0), Vector3(c2.x, pth.H[i] + 5.6, c2.y)))
	for nm in batches:
		var mesh := Props.mesh("port", nm)
		if mesh != null:
			if Stil.on():
				stil_container.get_or_add(nm, []).append_array(batches[nm])
			else:
				var mm := Props.multi(parent, mesh, batches[nm], true, "dressing", 400.0)
				if mm:
					mm.add_to_group("tunnel")
			for cxf: Transform3D in batches[nm]:
				Solids.box(parent, mesh.get_aabb(), cxf)


## Liegt über diesem Punkt eine andere Fahrbahn (Brücke/Deck)? Dann kein Dach.
func _free_above(pth: Track, i: int) -> bool:
	for o: Track in T.paths():
		if o == pth:
			continue
		for j in range(0, o.N, 2):
			if o.P[j].distance_to(pth.P[i]) < o.hw + pth.hw + 3.0 and o.H[j] > pth.H[i] + 2.5:
				return false
	return true


## Punkt auf dem Rand der Portal-Stirnwand in Richtung o (vom Portalmittelpunkt aus)
var _wall_top := TUN_H + 9.0

func _wall_pt(o: Vector2) -> Vector2:
	var c := Vector2(0.0, 3.0)
	var d := o - c
	var hx := TUN_W * 1.25 + 5.0   # nur knapp über die ausgeschnittene Mündung hinaus (sonst ragt sie vor gekrümmten Einfahrten in die Kamera)
	var top := _wall_top
	var bot := -4.0
	var t := 1e9
	if absf(d.x) > 1e-4:
		t = minf(t, hx / absf(d.x))
	if d.y > 1e-4:
		t = minf(t, (top - c.y) / d.y)
	elif d.y < -1e-4:
		t = minf(t, (c.y - bot) / -d.y)
	return c + d * t


var _rf_mat: StandardMaterial3D

func _rock_face_mat() -> StandardMaterial3D:
	if _rf_mat == null:
		_rf_mat = StandardMaterial3D.new()
		_rf_mat.albedo_color = Color("b3aea6") * biome.rock
		_rf_mat.roughness = 0.95
		_rf_mat.uv1_triplanar = true
		_rf_mat.uv1_world_triplanar = true
		_rf_mat.uv1_scale = Vector3(0.12, 0.12, 0.12)
		_rf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if Stil.on():
			_rf_mat.albedo_color = Stil.info("felswand", Color("e0b48e") if Stil.art != "stadt" else Color("5a5590"))
			return _rf_mat
		var rt := _tex("rock")
		_rf_mat.albedo_texture = rt if rt != null else Visuals._noise_tex("rockdetail", 0.08, 5, false, 0.0, Visuals._ramp(Color(0.55, 0.55, 0.55), Color(1.1, 1.1, 1.1)))
	return _rf_mat


## Stirnwand-Außenpunkt nicht höher als der Hang dahinter: sonst steht die Wand als flache Platte frei in der Landschaft
func _wall_clip(w: Vector3, inner: Vector3, inward: Vector3, lat: float) -> Vector3:
	# Über dem Portal den Hang einige Meter dahinter messen (direkt am Portal ist er für die Einfahrt
	# abgesenkt); seitlich nur den Hang an der Wand selbst, sonst ragen schmale Säulen heraus
	var q := w + inward * 7.0
	var gw := height(w.x, w.z)
	var t := clampf((absf(lat) - TUN_W * 1.3) / TUN_W, 0.0, 1.0)
	var g := lerpf(maxf(height(q.x, q.z), gw), gw, t) + 0.6
	if g <= inner.y + 0.4:
		return inner   # Hang dort niedriger als der Rahmen: keine Wand
	if w.y > g:
		w.y = maxf(g, inner.y + 0.4)
	return w


func _arch() -> Array[Vector2]:
	# Querschnitt: [seitlicher Versatz, Höhe], von links unten über die Decke nach rechts unten
	var a: Array[Vector2] = [Vector2(-TUN_W, 0.0), Vector2(-TUN_W, 4.5)]
	for s in range(1, 8):
		var t := s / 8.0 * PI
		a.append(Vector2(-cos(t) * TUN_W, 4.5 + sin(t) * (TUN_H - 4.5)))
	a.append(Vector2(TUN_W, 4.5))
	a.append(Vector2(TUN_W, 0.0))
	return a


## zusammenhängende Tunnelabschnitte eines Pfades als Indexlisten
## Echte Tunnelröhre? Holz-Abschnitte mit tunnel-Flag sind Scheunen-Durchfahrten (Dressing baut die Scheune),
## dort kein Berg und keine Röhre.
static func tube(pth: Track, i: int) -> bool:
	return pth.TUNNEL[i] and not pth.in_warp(i) and pth.SURFI[i] != Track.SURF_NAMES.find("holz") and not garage(pth, i)


## Beton-Abschnitt mit tunnel-Flag in der Stadt = Durchfahrt durch ein Parkhaus (Dressing._garage)
static func garage(pth: Track, i: int) -> bool:
	if not pth.TUNNEL[i] or pth.SURFI[i] != Track.SURF_NAMES.find("beton"):
		return false
	var lay: Dictionary = pth.main.layout if pth.main != null else pth.layout
	return str(lay.get("biome", "")) in ["stadt_nacht", "hauptstadt", "altstadt"]


func _runs(pth: Track) -> Array:
	var out: Array = []
	var cur: Array[int] = []
	for i in pth.N:
		if tube(pth, i):
			cur.append(i)
		elif not cur.is_empty():
			out.append(cur)
			cur = []
	if not cur.is_empty():
		# geschlossener Kurs: Abschnitt über die Ziellinie zusammenfügen
		if pth.closed and not out.is_empty() and out[0][0] == 0:
			cur.append_array(out[0])
			out[0] = cur
		else:
			out.append(cur)
	return out


func _tunnels(pth: Track) -> void:
	var arch := _arch()
	var concrete := Visuals.surface_mat(0.85, 0.35)
	var city: bool = biome.get("city", false) or biome.height < 0.45
	for ids: Array in _runs(pth):
		if ids.size() < 3:
			continue
		if bname == "hafen":
			_container_tunnel(pth, ids)
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sw := SurfaceTool.new()
		sw.begin(Mesh.PRIMITIVE_TRIANGLES)
		for n in ids.size() - 1:
			var i0: int = ids[n]
			var i1: int = ids[n + 1]
			var near_other := _other_near(pth, i0)
			# Gehweg zwischen Fahrbahnrand und Tunnelwand, sonst sieht man dort Gelände oder ein Loch
			for sd: float in [-1.0, 1.0]:
				var f00 := _ptp(pth, i0, Vector2(sd * (pth.hw - 0.3), -0.03))
				var f01 := _ptp(pth, i0, Vector2(sd * TUN_W, -0.03))
				var f10 := _ptp(pth, i1, Vector2(sd * (pth.hw - 0.3), -0.03))
				var f11 := _ptp(pth, i1, Vector2(sd * TUN_W, -0.03))
				if near_other and _opening(pth, i0, (f00 + f11) * 0.5 + Vector3.UP * 0.5):
					continue
				st.set_color(Color(0.5, 0.5, 0.5))
				st.set_normal(Vector3.UP)
				for v: Vector3 in [f00, f10, f01, f01, f10, f11]:
					st.add_vertex(v)
			for s in arch.size() - 1:
				var p00 := _ptp(pth, i0, arch[s])
				var p01 := _ptp(pth, i0, arch[s + 1])
				var p10 := _ptp(pth, i1, arch[s])
				var p11 := _ptp(pth, i1, arch[s + 1])
				if near_other and _opening(pth, i0, (p00 + p11) * 0.5):
					continue   # hier zweigt eine andere Fahrbahn aus der Röhre ab: Wand offen
				var shade := 0.62 if arch[s].y < 4.4 else 0.75
				if s == 0 or s == arch.size() - 2:
					shade = 0.55 if (i0 / 4) % 2 == 0 else 0.6
				if city and arch[s].y < 4.4:
					# Stadttunnel: helle Kacheln an den Wänden
					shade = 0.82 if (i0 / 2) % 2 == 0 else 0.78
				st.set_color(Color(shade, shade, shade * 1.02))
				var nrm := (p01 - p00).cross(p10 - p00).normalized()
				st.set_normal(-nrm)
				st.add_vertex(p00)
				st.add_vertex(p10)
				st.add_vertex(p01)
				st.add_vertex(p01)
				st.add_vertex(p10)
				st.add_vertex(p11)
		# Portale an beiden Enden: Betonrahmen
		for e: int in [ids[0], ids[ids.size() - 1]]:
			var e2: int = ids[mini(4, ids.size() - 1)] if e == ids[0] else ids[maxi(ids.size() - 5, 0)]
			var inward := Vector3(pth.P[e2].x - pth.P[e].x, 0.0, pth.P[e2].y - pth.P[e].y).normalized()
			# Stirnwand so hoch wie der Hang über der Mündung (die ist ausgeschnitten, sonst sähe man dort durch)
			var hill := 0.0
			for dd: float in [4.0, 7.0, 10.0]:
				var hp := Vector3(pth.P[e].x, 0.0, pth.P[e].y) + inward * dd
				hill = maxf(hill, height(hp.x, hp.z) - pth.H[e])
			_wall_top = clampf(hill + 1.5, TUN_H + 9.0, 60.0)
			for s in arch.size() - 1:
				var o0 := arch[s] * Vector2(1.25, 1.0) + Vector2(0, arch[s].y * 0.3 + (0.0 if arch[s].y < 0.1 else 1.2))
				var o1 := arch[s + 1] * Vector2(1.25, 1.0) + Vector2(0, arch[s + 1].y * 0.3 + (0.0 if arch[s + 1].y < 0.1 else 1.2))
				st.set_color(Color(0.78, 0.77, 0.74))
				var q0 := _ptp(pth, e, arch[s])
				var q1 := _ptp(pth, e, arch[s + 1])
				var q2 := _ptp(pth, e, o0)
				var q3 := _ptp(pth, e, o1)
				st.set_normal((q1 - q0).cross(q2 - q0).normalized())
				st.add_vertex(q0)
				st.add_vertex(q2)
				st.add_vertex(q1)
				st.add_vertex(q1)
				st.add_vertex(q2)
				st.add_vertex(q3)
				# Stirnwand um das Portal: schließt das Loch im Hang, durch das man sonst in den Berg sieht
				var r0 := _wall_pt(o0)
				var r1 := _wall_pt(o1)
				var w0 := _wall_clip(_ptp(pth, e, r0), q2, inward, r0.x)
				var w1 := _wall_clip(_ptp(pth, e, r1), q3, inward, r1.x)
				sw.set_normal((q3 - q2).cross(w0 - q2).normalized())
				for v: Vector3 in [q2, w0, q3, q3, w0, w1]:
					sw.add_vertex(v)
		# Stirnwand als Fels (wie der Hang), damit sie nicht als helle Platte auffällt
		var wmi := MeshInstance3D.new()
		wmi.mesh = sw.commit()
		wmi.material_override = _rock_face_mat()
		wmi.add_to_group("tunnel")
		parent.add_child(wmi)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		concrete = concrete.duplicate()
		concrete.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = concrete
		mi.add_to_group("tunnel")
		parent.add_child(mi)
		# Lichter in der Decke
		var lamp := StandardMaterial3D.new()
		lamp.albedo_color = Color("ffe2a8")
		lamp.emission_enabled = true
		lamp.emission = Color("ffd38a")
		lamp.emission_energy_multiplier = 4.0
		var step := 0
		var acc := 0.0
		for n in range(1, ids.size()):
			acc += pth.P[ids[n]].distance_to(pth.P[ids[n - 1]])
			if acc < 7.0:
				continue
			acc = 0.0
			step += 1
			var c := _ptp(pth, ids[n], Vector2(0, TUN_H - 0.15))
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(2.2, 0.12, 0.35)
			bar.mesh = bm
			bar.material_override = lamp
			bar.position = c
			bar.rotation.y = -pth.TA[ids[n]]
			parent.add_child(bar)
			if step % 3 == 0:
				var l := OmniLight3D.new()
				l.light_color = Color("ffd9a0")
				l.light_energy = 2.2
				l.omni_range = 22.0
				l.position = c - Vector3(0, 0.6, 0)
				parent.add_child(l)


func _other_near(pth: Track, i: int) -> bool:
	for o: Track in all_paths:
		if o == pth or o.is_pit:
			continue
		for j in range(0, o.N, 3):
			if o.P[j].distance_to(pth.P[i]) < TUN_W + o.hw + 6.0 and absf(o.H[j] - pth.H[i]) < TUN_H + 2.0:
				return true
	return false


## Liegt dieser Punkt der Tunnelwand auf einer anderen Fahrbahn (Abzweig verlässt die Röhre seitlich)?
func _opening(pth: Track, i: int, c: Vector3) -> bool:
	for o: Track in all_paths:
		if o == pth or o.is_pit:
			continue
		var nr: Array = o.nearest(Vector2(c.x, c.z))
		var j: int = nr[0]
		if nr[1] < o.hw + 0.6 and c.y - o.H[j] > -1.0 and c.y - o.H[j] < TUN_H + 1.0 and not o.TUNNEL[j]:
			return true
		if nr[1] < o.hw + 0.6 and o.TUNNEL[j] and absf(o.H[j] - pth.H[i]) < 1.5 and pth.P[i].distance_to(o.P[j]) > 1.0:
			return true
	return false


func _ptp(pth: Track, i: int, o: Vector2) -> Vector3:
	var n := pth.normal_at(i)
	var p := pth.P[i] + n * o.x
	return Vector3(p.x, pth.H[i] + o.y, p.y)


# ---------- Wasser ----------
var _sea_node: MeshInstance3D

func _water() -> void:
	if sea:
		# Meer: eine große Fläche, das Gelände darüber verdeckt sie an Land
		var pm := PlaneMesh.new()
		pm.size = Vector2((nx - 1) * CELL + 3000.0, (nz - 1) * CELL + 3000.0)
		pm.subdivide_width = 0
		_sea_node = MeshInstance3D.new()
		_sea_node.mesh = pm
		_sea_node.material_override = _water_mat(true)
		_sea_node.position = Vector3(x0 + (nx - 1) * CELL * 0.5, SEA_Y, z0 + (nz - 1) * CELL * 0.5)
		_sea_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sea_node.add_to_group("water")
		parent.add_child(_sea_node)
	var flood_y := _floods()
	if sea and Stil.on():
		Stil.pegel(_sea_node, _sea_node.position.y, 0.0)   # Runde 1: Ebbe
	# Seen: Wasserfläche nur über den Rasterzellen, die zu einem See-Abschnitt gehören
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for z in nz - 1:
		for x in nx - 1:
			var k := z * nx + x
			var lvl := NAN
			for q in [k, k + 1, k + nx, k + nx + 1]:
				if not is_nan(nwat[q]) and dist[q] < CORRIDOR + 90.0:
					lvl = nwat[q]
			if is_nan(lvl):
				continue
			var is_flood := false
			for fy: float in flood_y:
				if absf(fy - lvl) < 0.01:
					is_flood = true
			if is_flood:
				continue
			if minf(minf(hgt[k], hgt[k + 1]), minf(hgt[k + nx], hgt[k + nx + 1])) > lvl:
				continue
			any = true
			var wx := x0 + x * CELL
			var wz := z0 + z * CELL
			var e := 0.0   # keine Überlappung: doppelt durchsichtige Ränder flackern als Vierecke
			st.set_normal(Vector3.UP)
			for v: Vector2 in [Vector2(-e, -e), Vector2(CELL + e, -e), Vector2(-e, CELL + e), Vector2(CELL + e, -e), Vector2(CELL + e, CELL + e), Vector2(-e, CELL + e)]:
				st.set_uv(Vector2(wx + v.x, wz + v.y) * 0.05)
				st.add_vertex(Vector3(wx + v.x, lvl, wz + v.y))
	if any:
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _water_mat(false)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_to_group("water")
		parent.add_child(mi)


## Flut-Abschnitte (water-Eintrag mit levels [y je Runde]): eigene Wasserfläche, deren Höhe
## der Strecken-Thread je Runde über Scenery.set_water(race, nr, y, dauer) setzt.
static var flood_nodes := {}   # race -> {nr: Node3D}

func _floods() -> Array[float]:
	var out: Array[float] = []
	var lst: Array = T.layout.get("water", [])
	var nodes := {}
	for nr in lst.size():
		var e: Array = lst[nr]
		if e.size() < 4 or not (e[3] is Array) or (e[3] as Array).is_empty():
			continue
		out.append(float(e[2]))
		if _sea_node != null:
			# Küste/Hafen: die Flut ist das Meer selbst (Gezeiten), eine einzige Wasserfläche ohne Stufen
			_sea_node.position.y = float((e[3] as Array)[0])
			_sea_node.add_to_group("flood")
			_sea_node.add_to_group("sea_tide")
			nodes[nr] = _sea_node
			continue
		var a: float = float(e[0]) * T.L - 40.0
		var b: float = float(e[1]) * T.L + 40.0
		if b < a:
			b += T.L
		# Fläche aus Rasterzellen im Abstand W um den Abschnitt (früher Band aus Quads: das faltete sich
		# in Kurven übereinander, doppelt durchsichtige Stellen flackerten als Vierecke)
		var W := (Track.WALL + 3.0) if biome.get("city", false) else 70.0
		var mask := PackedByteArray()
		mask.resize(nx * nz)
		var sv := a
		while sv <= b + 0.1:
			var c := T.point_at(fposmod(sv, T.L))
			var gx0 := maxi(0, int(floor((c.x - W - x0) / CELL)))
			var gx1 := mini(nx - 2, int(ceil((c.x + W - x0) / CELL)))
			var gz0 := maxi(0, int(floor((c.y - W - z0) / CELL)))
			var gz1 := mini(nz - 2, int(ceil((c.y + W - z0) / CELL)))
			for gz in range(gz0, gz1 + 1):
				for gx in range(gx0, gx1 + 1):
					if Vector2(x0 + (gx + 0.5) * CELL, z0 + (gz + 0.5) * CELL).distance_to(c) <= W:
						mask[gz * nx + gx] = 1
			sv += 3.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for gz in nz - 1:
			var gx := 0
			while gx < nx - 1:
				if mask[gz * nx + gx] == 0:
					gx += 1
					continue
				var g0 := gx
				while gx < nx - 1 and mask[gz * nx + gx] == 1:
					gx += 1
				var xa := x0 + g0 * CELL
				var xb := x0 + gx * CELL
				var za := z0 + gz * CELL
				var zb := za + CELL
				st.set_normal(Vector3.UP)
				for v: Vector3 in [Vector3(xa, 0, za), Vector3(xb, 0, za), Vector3(xa, 0, zb), Vector3(xb, 0, za), Vector3(xb, 0, zb), Vector3(xa, 0, zb)]:
					st.set_uv(Vector2(v.x, v.z) * 0.05)
					st.add_vertex(v)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _water_mat(true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_to_group("water")
		mi.add_to_group("flood")
		var lv: Array = e[3]
		mi.position.y = float(lv[0])
		parent.add_child(mi)
		nodes[nr] = mi
	flood_nodes[parent] = nodes
	return out


## Wasserstand eines Flut-Abschnitts ändern (nr = Index in layout.water), sanft über `dauer` Sekunden.
static func set_water(race: Node, nr: int, y: float, dauer: float = 3.0) -> void:
	var nodes: Dictionary = flood_nodes.get(race, {})
	var mi: Node3D = nodes.get(nr)
	if mi == null or not is_instance_valid(mi):
		return
	if Stil.on():
		Stil.pegel(mi, y, dauer)
	if dauer <= 0.0:
		mi.position.y = y
		return
	var tw := mi.create_tween()
	tw.tween_property(mi, "position:y", y, dauer).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _water_mat(is_sea: bool) -> Material:
	if Stil.on():
		return Stil.wasser()
	if ResourceLoader.exists("res://shaders/water.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/water.gdshader")
		sm.set_shader_parameter("normal_a", Visuals._noise_tex("water_n", 0.05, 3, true, 3.0))
		sm.set_shader_parameter("normal_b", Visuals._noise_tex("water_n2", 0.02, 4, true, 2.0))
		sm.set_shader_parameter("deep_col", Color("0d3b52") if is_sea else Color("123f4a"))
		sm.set_shader_parameter("shallow_col", Color("2a8f9a") if is_sea else Color("2f6f6a"))
		sm.set_shader_parameter("uv_scale", 0.02 if is_sea else 0.04)
		var el = parent.get("env_layout")
		sm.set_shader_parameter("night", 1.0 if (el is Dictionary and el.get("night", false)) else 0.0)
		return sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.1, 0.33, 0.45, 0.8) if is_sea else Color(0.12, 0.38, 0.5, 0.62)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.04
	m.metallic = 0.15
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.normal_enabled = true
	m.normal_texture = Visuals._noise_tex("water_n", 0.05, 3, true, 3.0)
	m.normal_scale = 0.35
	m.uv1_scale = Vector3(0.3, 0.3, 0.3) if is_sea else Vector3(1, 1, 1)
	return m


# ---------- Felsen und Bäume ----------
func _rock_mesh(seed_v: int) -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 14
	sm.rings = 8
	var arr := sm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = 0.9
	var sq := Vector3(1.0 + (seed_v % 3) * 0.2, 0.85, 0.95)
	for i in v.size():
		var p := v[i]
		var dsp := 1.0 + n.get_noise_3dv(p * 1.3) * 0.35
		v[i] = Vector3(p.x * sq.x, p.y * sq.y, p.z * sq.z) * dsp
	arr[Mesh.ARRAY_VERTEX] = v
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.set_smooth_group(-1)
	st.generate_normals()
	return st.commit()


func _rocks_and_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = T.title.hash()
	var rocks: float = biome.get("rocks", 1.0)
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color("c9c4bc") * biome.rock
	rock_mat.roughness = 0.92
	rock_mat.uv1_triplanar = true
	rock_mat.uv1_scale = Vector3(0.25, 0.25, 0.25)
	var rt := _tex("rock")
	rock_mat.albedo_texture = rt if rt != null else Visuals._noise_tex("rockdetail", 0.08, 5, false, 0.0, Visuals._ramp(Color(0.55, 0.55, 0.55), Color(1.1, 1.1, 1.1)))
	var rock_scene: PackedScene = load(ROCK_PATH) if ResourceLoader.exists(ROCK_PATH) else null
	var rock_xf: Array = [[], [], [], []]
	var big_rocks: Array[Transform3D] = []
	var trees: Array = []   # [Transform3D, Abstand]
	var w := (nx - 1) * CELL
	var dpt := (nz - 1) * CELL
	var city: bool = biome.get("city", false)
	var samples := 6000 if not city else 2500
	for n in samples:
		var wx := x0 + rng.randf() * w
		var wz := z0 + rng.randf() * dpt
		var k := _cell(wx, wz)
		var d := far[k]
		if d < Track.WALL + 4.0 or (nflag[k] & (F_FLAT | F_WARP)) != 0:
			continue
		var mk := mask[k]
		if mk.r > 0.3:
			continue   # gepflastert: Stadt, dort stehen Häuser
		var h := height(wx, wz)
		var sl := absf(height(wx + 2.0, wz) - height(wx - 2.0, wz)) / 4.0 + absf(height(wx, wz + 2.0) - height(wx, wz - 2.0)) / 4.0
		var r := rng.randf()
		var tree_d: float = biome.trees * (0.35 if mk.b > 0.5 and biome.get("fields", 0.0) > 0.0 else 1.0)
		if h < biome.snow - 18.0 and sl < 0.7 and r < tree_d and d < 360.0 and ni_ok(wx, wz) and mk.g < 0.5:
			trees.append([Vector3(wx, h - 0.2, wz), rng.randf() * TAU, rng.randf_range(0.75, 1.25), d])
		elif rocks > 0.0 and ((sl > 0.25 and r < 0.68 * rocks) or (d < 45.0 and r < 0.8 * rocks * 0.5)) and ni_ok(wx, wz):
			var s := rng.randf_range(0.9, 3.0) * (2.0 if d > 60.0 else 1.0)
			var xf := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))).scaled(Vector3.ONE * s), Vector3(wx, h - 0.45 * s, wz))
			var big := rock_scene != null and d < 120.0 and rng.randf() < 0.12
			if big:
				big_rocks.append(xf)
			else:
				rock_xf[n % 4].append(xf)
			# Felsen in Reichweite der Fahrbahn sind fest
			if d < 60.0:
				Solids.post(parent, Vector3(wx, h, wz), s * (1.4 if big else 0.85), s * 1.2)
	for vi in 4:
		if rock_xf[vi].is_empty():
			continue
		var mmi := Props.multi(parent, _rock_mesh(11 + vi * 17), rock_xf[vi])
		mmi.material_override = rock_mat
	for xf in big_rocks:
		var rk: Node3D = rock_scene.instantiate()
		rk.transform = xf.scaled_local(Vector3.ONE * 2.2)
		parent.add_child(rk)
	_trees(trees, rng)


## Baumarten je Landschaft: echte Modelle aus den Bausätzen, in der Ferne einfache Kegelbäume
func _tree_kinds() -> Array:
	var kind: String = biome.get("forest", "pine")
	var out: Array = []   # [Bausatz, Name, Skalierung]
	var pines := Props.names("pine", "Pine_Sylvestris")
	var maples := Props.names("maple", "SM_Maple_Forest") + Props.names("maple", "SM_Maple_Sapling")
	var palms := Props.names("race", "PalmTree")
	if kind in ["pine", "mixed"]:
		for n in pines:
			out.append(["pine", n, 0.55 if kind == "pine" else 0.5])
	if kind in ["maple", "mixed"]:
		for n in maples:
			out.append(["maple", n, 1.3])
			if kind == "mixed":
				break   # Mischwald: überwiegend Kiefern
	if kind == "palm":
		for n in palms:
			out.append(["race", n, 0.55])
		for n in pines.slice(0, 2):
			out.append(["pine", n, 0.45])
	return out


func _trees(items: Array, rng: RandomNumberGenerator) -> void:
	var kinds := _tree_kinds()
	var near_r := 260.0
	# Ferne Bäume: einfache Kegel (billig), nahe: echte Modelle, gruppiert in 120-m-Kacheln (eigene LOD je Kachel)
	var far_xf: Array = []
	var chunks := {}
	for it: Array in items:
		var pos: Vector3 = it[0]
		var b := Basis(Vector3.UP, it[1])
		if it[3] < 50.0:
			Solids.post(parent, pos, 0.4, 6.0)
		if kinds.is_empty() or it[3] > near_r:
			var s: float = it[2] * 1.2
			far_xf.append(Transform3D(b.scaled(Vector3(s, s * rng.randf_range(0.9, 1.25), s)), pos))
			continue
		var ki := rng.randi() % kinds.size()
		var key := Vector3i(int(floorf(pos.x / 120.0)), int(floorf(pos.z / 120.0)), ki)
		var sc: float = kinds[ki][2] * it[2]
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(Transform3D(b.scaled(Vector3.ONE * sc), pos))
	for key: Vector3i in chunks:
		var kd: Array = kinds[key.z]
		Props.multi(parent, Props.mesh(kd[0], kd[1]), chunks[key], true, "trees")
	if not far_xf.is_empty():
		var mmi := Props.multi(parent, _tree_mesh(), far_xf, false, "trees")
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.95
		m.albedo_texture = Visuals._noise_tex("needles", 0.2, 3, false, 0.0, Visuals._ramp(Color(0.7, 0.75, 0.7), Color(1.15, 1.15, 1.1)))
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.6, 0.6, 0.6)
		mmi.material_override = m


## Nadelbaum aus drei Kegeln + Stamm (ein Mesh, Vertexfarben) für die Ferne
func _tree_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 9
	var leaf := Color("1f4d2b") if biome.get("forest", "pine") != "maple" else Color("3d6b2a")
	var _cone := func(y0: float, y1: float, r: float, c: Color):
		for s in seg:
			var a0 := s * TAU / seg
			var a1 := (s + 1) * TAU / seg
			var p0 := Vector3(cos(a0) * r, y0, sin(a0) * r)
			var p1 := Vector3(cos(a1) * r, y0, sin(a1) * r)
			var tip := Vector3(0, y1, 0)
			st.set_color(c)
			st.set_normal((Vector3(cos(a0), 0.55, sin(a0))).normalized())
			st.add_vertex(p0)
			st.set_normal((Vector3(cos(a1), 0.55, sin(a1))).normalized())
			st.add_vertex(p1)
			st.set_normal(Vector3.UP)
			st.add_vertex(tip)
			st.set_color(c.darkened(0.4))
			st.set_normal(Vector3.DOWN)
			st.add_vertex(p1)
			st.add_vertex(p0)
			st.add_vertex(Vector3(0, y0, 0))
	_cone.call(0.0, 2.2, 0.28, Color("5a3d26"))
	_cone.call(1.6, 6.5, 2.4, leaf)
	_cone.call(3.6, 8.2, 1.85, leaf.lightened(0.06))
	_cone.call(5.4, 9.8, 1.25, leaf.lightened(0.12))
	return st.commit()
