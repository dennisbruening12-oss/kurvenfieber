extends Node3D
## Rennen: Simulation (fester 120-Hz-Takt, deterministisch, getrennt von der Darstellung)
## plus 3D-Aufbau der Strecke. Eingaben kommen als Dictionary {st, th, br, use}:
## heute von Tastatur/Controller oder KI, später auch übers Netzwerk.

const R := 1.4            # Kart-Radius (Kollision)
const MAXSP := 36.0       # m/s (~130 km/h)
const ACC := 31.5
const BRK := 57.0
const PITLIM := 12.75     # Tempolimit Boxengasse (~46 km/h)
const OFFSP := 14.25      # Tempo im Kiesbett
const STRAND_TIME := 5.0  # Strafe bei leerem Tank
const MISSED_STOP_PENALTY := 15.0
const COLORS := [Color("f5c518"), Color("e5482f"), Color("2f7de5"), Color("2fbf71"), Color("b04be0"), Color("ff8a1f"), Color("19c3c9"), Color("f25fa8")]
const NAMES := ["Du", "Funke", "Kolben", "Rost", "Turbine", "Nebel", "Schotter", "Flitz"]
## Weitere Bot-Namen für große Felder (Casual Chaos: 16 Autos)
const NAMES_EXTRA := ["Zündi", "Ventil", "Kupplung", "Auspuff", "Sprudel", "Felge", "Drossel", "Kurbel"]
## Gadgets (20.12., Dennis' Auswahl): 11 bisherige + 18 neue (Wirkung der neuen in scripts/gadgets.gd)
const ITEM_NAMES := {"rakete": "Funkenrakete", "rakete3": "Funkenraketen", "jagd": "Jagdrakete", "oel": "Ölfleck",
	"nagelband": "Nagelband", "nebel": "Nebelwand", "turbo": "Turbo", "turbo3": "Dreifach-Turbo",
	"reparatur": "Reparatur", "kanister": "Kanister", "magnet": "Magnet",
	"komet": "Kometenfahrt", "heli": "Heli-Lift", "fieber": "Fieberanfall", "taxi": "Taxi",
	"boxpass": "Box-Pass", "schlauch": "Spritschlauch", "panzer": "Panzerplatten",
	"emp": "EMP-Puls", "sat": "Satellitenschlag", "blitzer": "Blitzer",
	"heck": "Heckschild", "spiegel": "Spiegel", "koeder": "Köder-Hologramm",
	"fakebox": "Fake-Box", "reifen": "Riesenreifen", "blase": "Schutzblase",
	"doppel": "Doppelbox", "bombe": "Zeitbombe"}
const ITEM_COLS := {"rakete": Color("ff5a3c"), "rakete3": Color("ff5a3c"), "jagd": Color("ff2f6d"), "oel": Color("8a8a99"),
	"nagelband": Color("c0c0c8"), "nebel": Color("d8dde6"), "turbo": Color("ffb347"), "turbo3": Color("ff8a1f"),
	"reparatur": Color("6fe38a"), "kanister": Color("f5c518"), "magnet": Color("ff6fae"),
	"komet": Color("ffd36f"), "heli": Color("9fd0ff"), "fieber": Color("ff7a4a"), "taxi": Color("ffd21f"),
	"boxpass": Color("5fe0a0"), "schlauch": Color("f5a518"), "panzer": Color("a7b0bd"),
	"emp": Color("6fb8ff"), "sat": Color("ff3a6a"), "blitzer": Color("f2f6ff"),
	"heck": Color("8fd3ff"), "spiegel": Color("dfe8ff"), "koeder": Color("7ff0e6"),
	"fakebox": Color("1ac2c9"), "reifen": Color("b08a6a"), "blase": Color("c99bff"),
	"doppel": Color("ffe36f"), "bombe": Color("ff5a3c")}
## Mehrfach-Gadgets: Name beim Ziehen -> [Gadget beim Benutzen, Anzahl]
const ITEM_PACKS := {"rakete3": ["rakete", 3], "turbo3": ["turbo3", 3]}
const ROLL_TIME := 1.7    # so lange dreht das Geschenk-Rad, bevor man das Gadget nutzen kann
const GRAV := 20.0        # Schwerkraft bei Sprüngen (m/s², etwas arcadig)
const HOP_SP := 9.5       # Absprungtempo der Sprungfeder
const DRIFT_T1 := 0.8     # Driftzeit für kleinen Mini-Turbo
const DRIFT_T2 := 1.8     # Driftzeit für großen Mini-Turbo
const SLIP_TIME := 1.0    # so lange im Windschatten bis zum Mini-Boost
const FLY_SP := 46.0      # Fluggeschwindigkeit aus der Kanone (m/s)
const LAND_SP := 30.0     # Tempo nach der Landung
const GRID_SPACING := 10.0
const PAD_SCENE := "res://assets/props/boostpad.tscn"
const GIFT_SCENE := "res://assets/props/giftbox.tscn"
var SAND_I := Track.SURF_NAMES.find("treibsand")
const TURN := 2.9          # Lenkrate (rad/s) bei niedrigem Tempo
const TURN_FALL := 0.4     # so viel Lenkrate geht bei Höchsttempo verloren # Reihenabstand der Startaufstellung (m)


class Kart:
	var i := 0
	var ai := false
	var nick := ""
	var col := Color.WHITE
	var pos := Vector2.ZERO
	var py := 0.0
	var a := 0.0
	var vel := Vector2.ZERO
	var sp := 0.0
	var fuel := 100.0
	var dmg := 0.0
	var lap := 0
	var s := 0.0
	var ti := 0
	var cp := true
	var item := ""
	var item_t := 0.0
	var shield := 0.0
	var boost := 0.0
	var spin := 0.0
	var spin_dir := 1.0
	var off := false
	var off_soft := false  # neben der Strecke auf gleichem Untergrund (Strand): nicht ausbremsen
	var in_pit := false
	var hold := false
	var pit_t := 0.0
	var serviced := false
	var stops := 0
	var elim := false
	var strands := 0
	var branches := 0     # Story-Bonusziel: so oft eine Abkürzung genommen
	var hits_dealt := 0   # Story-Bonusziel: Gegner mit Gadgets getroffen
	var ghits := 0        # Herausforderungen: selbst von Gadgets getroffen
	var pickups := 0      # Herausforderungen: Überraschungsboxen eingesammelt
	var ppos := Vector2.ZERO   # Position im vorigen Simulationsschritt (Interpolation fürs Bild)
	var pa := 0.0
	var rpos := Vector2.ZERO   # interpolierte Position fürs Bild
	var ra := 0.0
	var item_n := 0
	var item_max := 1    # Packgröße (für die Anzeige ×3/×2/×1)
	var falls := 0
	var veh := 0
	var vs: Dictionary = {}   # Fahrzeugwerte (Vehicles.stats)
	var drift := false
	var drift_dir := 1.0
	var drift_t := 0.0
	var slip_t := 0.0
	var fall := 0.0
	var fly := -1.0       # Kanonenflug: Fortschritt 0..1, sonst -1
	var fly_c := 0
	var fly_off := 0.0
	var fly_h0 := 0.0
	var flights := 0
	var wet := false      # fährt unter Wasser
	var steer := 0.0      # aktueller Lenkeinschlag -1..1 (für die Optik)
	var slip := 0.0       # Schräglaufwinkel Fahrzeugachse zu Bewegungsrichtung (rad, + = Nase rechts der Bahn)
	var path: Track       # aktueller Pfad (Hauptlinie, Abzweigung oder Boxengasse)
	var bs := 0.0         # Position auf dem aktuellen Pfad (m)
	var lat := 0.0        # seitlicher Versatz zur Mittellinie
	var route: Track      # KI: geplanter Abzweig (oder Boxengasse)
	var route_for := -1.0 # KI: für welchen Abzweig-Anfang entschieden
	var pit_lap := -1     # Runde bei Einfahrt in die Boxengasse
	var fuel_line := -1.0 # Tankstand an der Ziellinie (KI-Verbrauchsmessung)
	var fuel_lap := -1.0  # gemessener Verbrauch pro Runde
	var route_join: Track # Pfadwechsel-Kandidat (nur während track_upd)
	var route_join_i := 0
	var route_join_d := 1e9
	var y := 0.0
	var hy := 0.0         # Höhe (Simulation), bei Sprüngen über dem Boden
	var hv := 0.0         # Steiggeschwindigkeit
	var phy := 0.0        # Höhe im vorigen Schritt (Interpolation)
	var gv := 0.0         # Steiggeschwindigkeit des Bodens unter dem Kart (für den Absprung an Kanten)
	var hop := false      # in der Luft nach Schanze/Kuppe/Sprungfeder
	var air_t := 0.0
	var jumps := 0
	var roll := 0.0       # Geschenk-Rad dreht noch
	var slow := 0.0       # Nagelband: platte Reifen
	var magnet := 0.0     # Magnet zieht zum Vordermann
	var magnet_tgt: Kart = null
	var fog := 0.0        # steckt in der Nebelwand
	var rev_hold := 0.0   # so lange steht der Fahrer schon auf der Bremse (Rückwärtsgang)
	var aim_back := false # Rakete nach hinten abfeuern
	var stuck_t := 0.0    # KI: so lange schon fast im Stand (festgefahren)
	var mag_fx := 0.0     # Magnetstrahl kurz anzeigen (Sekunden)
	var box_hold := 0.0   # so lange wird "Zur Box zurück" gehalten
	var box_short := false  # Sprit reicht nicht bis zur Box (Hinweis im HUD)
	var box_short_t := 0.0
	var box_short_lap := -1
	var box_why := ""     # Grund für die Strafe (Tank leer / zurück zur Box)
	var trap_go := false  # KI: fährt gerade auf einen Fallen-Pfosten zu
	var trap_aim := false
	var trap_for := -1.0
	var lane_wide := false # KI: Spur bis 4,2 m (Boost-Panels, Schanzen, Fallen)
	var pad_cd := 0.0
	var sb_press := false
	var sb_tap := false
	var sb_hold := false
	var skip_time := false
	var strand := 0.0
	var ghost := 0.0
	var out_t := 0.0     # Zeit neben der Strecke (Gras/Feld) bis zum Zurücksetzen
	var done := false
	var place := 0
	var ftime := 0.0
	var penalty := 0.0
	var lap_start := 0.0
	var best := -1.0
	var last := -1.0
	var lane := 0.0
	var skill := 0.93
	var rb_t := 0.0
	var rb := 1.0         # Aufhol-Faktor der Bots (Tempo/Beschleunigung), siehe _rubber_band
	var mode := "race"
	var wp := 0
	var stuck := 0.0
	var rev := 0.0
	var msg := ""
	var msg_t := 0.0
	var wrong_t := 0.0    # so lange fährt der Kart schon gegen die Fahrtrichtung
	var wband := 0.0      # Röhre: zuletzt angewendeter Querversatz der Fahrbahndrehung
	var wband_ok := false
	var wroll := 1.0      # Röhre: Anteil der Rollbewegung (sinkt beim Abrutschen auf 0 = Boden)
	var warp_v := -1.0      # Tempo bei der Einfahrt in Looping/Röhre (-1 = draußen)
	var warp_boost := false # bei der Einfahrt mit Boost (Panel, Mini-Turbo, Windschatten)
	var wxf := Transform3D()   # Bild-Transform im Sonderabschnitt (für die Kamera)
	var in_warp := false
	var wcam := Transform3D()   # Kamera-Lage im Sonderabschnitt (der Fahrbahn entlang dahinter)
	var prev_use := false
	var human := false    # Mensch (lokal oder online), nicht Bot
	var peer := 0         # Online: Netzwerk-ID des Spielers (0 = Bot oder offline)
	var dev := ""         # Splitscreen: Eingabegerät ("kbm", "pad:N"; leer = alle)
	var qtime := -1.0     # Qualifying: Rundenzeit (-1 = keine)
	var node: Node3D
	var shield_n: Node3D
	var flame_n: Node3D
	var smoke_n: CPUParticles3D
	var spark_n: CPUParticles3D
	var spark_mat: StandardMaterial3D
	var body_n: Node3D
	# --- neue Gadgets (scripts/gadgets.gd)
	var rail := 0.0       # Schienenfahrt (Kometenfahrt, Taxi, Heli-Lift): Restzeit
	var rail_kind := 0
	var rail_t0 := 0.0
	var rail_s := 0.0     # Fortschritt auf der Hauptlinie (mit Runden)
	var rail_lat := 0.0
	var rail_v := 0.0
	var rail_goal := 0    # Kometenfahrt: Ziel-Platz (Index)
	var rail_end := 0.0   # Heli-Lift: Ziel-Fortschritt
	var star := 0.0       # Schutzblase (Superkraft)
	var fever := 0.0      # Fieberanfall
	var fever_cd := 0.0
	var emp := 0.0        # EMP: keine Gadgets, kein Turbo
	var frozen := 0.0     # Blitzer: Stillstand
	var bomb := 0.0       # Zeitbombe: Restzeit
	var bomb_cd := 0.0
	var ram_cd := 0.0     # gerade gerammt / vom Reifen getroffen (nicht mehrfach)
	var armor_end := -1.0 # Panzerplatten bis zu diesem Fortschritt
	var box_pass := false
	var heck := false
	var mirror := false
	var decoy := false
	var dbl := false      # Doppelbox: zweiter Platz frei
	var item2 := ""
	var item2_n := 0
	var item2_max := 1
	var fx: Dictionary = {}


class Shot:
	var nid := 0
	var kind := "rakete"
	var tgt: Kart          # Jagdrakete: Ziel (Führender)
	var s := 0.0           # Jagdrakete: Position auf der Strecke
	var path: Track
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var t := 1.6
	var ti := 0
	var o: Kart
	var node: Node3D
	var direct := false    # Jagdrakete gespiegelt / Satellit: Ziel festgehalten
	var lat := 0.0         # Riesenreifen: Querversatz
	var hits := 0


class Oil:
	var nid := 0
	var kind := "oel"
	var a := 0.0
	var pos := Vector2.ZERO
	var y := 0.0
	var t := 25.0
	var arm := 0.0
	var node: Node3D


class IBox:
	var own_spin := false
	var pos := Vector2.ZERO
	var y := 0.0
	var cd := 0.0
	var node: Node3D


var T: Track
var karts: Array[Kart] = []
var shots: Array[Shot] = []
var oils: Array[Oil] = []
var boxes: Array[IBox] = []
var state := "count"   # loading, preview, count, race, done, ceremony
var loader: Loading
var count := 3.0
var t := 0.0
var fin := 0
var stops_req := 1        # Pflichtstopps (Turnier-Finale: 2)
var elim_lap := 0         # Turnier-Finale: nach dieser Runde scheidet der Letzte aus (0 = aus)
var _elim_done := false
var res_t := 0.0
var fr := 1.0
var laps := 12
var track_id := 0
var awarded := false
var led_last := false   # Story-Bonusziel: Spieler führte zu Beginn der letzten Runde
var record := false
var me: Kart
var autopilot := false
var box_s := 0.0
var cam: Camera3D
var cam_yaw := 0.0
var cam_look := 0.0      # Umschau-Winkel (rechter Stick)
const CAM_BACK := 5.3    # Abstand der Verfolgerkamera (vorher 8,6: Auto wirkte zu klein)
const CAM_UP := 2.0
const CAM_MIT := 0.85     # Anteil der Fahrt, den die Kamera sofort mitmacht (22.12.: vorher 0, sie hing bei Tempo gut 4 m zurück)
var cam_kp := {}         # Kart -> Position im letzten Bild
var cam_pos := Vector3.ZERO
var hud: Hud
var sfx: Visuals
var pit_block: Node3D
var rng := RandomNumberGenerator.new()
var shot_frames := 0
var laps_per_tank := 2.0
var obst: Obstacles
const TrafficScript := preload("res://scripts/traffic.gd")
const GadgetsScript := preload("res://scripts/gadgets.gd")
var gad = GadgetsScript.new(self)   # neue Gadgets (20.12.)
var traffic   # scripts/traffic.gd (per preload, unabhängig vom class_name-Cache)
var weather := "tag"     # tag, abend, nacht, regen (Game.weather_for)
var grip_w := 1.0        # Regen: weniger Grip
var env_layout := {}
var preview: Preview
var cer: Ceremony     # Layout plus Tageszeit/Wetter für Visuals.setup_environment
var flood: Array = []  # je Wasserfläche: {cur, target, rate} (Wasserstand wechselt pro Runde)
var flood_lap := 0
# 13.12.: feste Körper neben der Strecke (Häuser, Container, Kranfüße, Laternen), von der Grafik
# per add_solid() angemeldet. Raster 16 m -> Liste von Solid-Indizes.
var solids: Array[Dictionary] = []
var solid_grid := {}
const SOLID_CELL := 16.0
var sperr_lap := 0          # Runde, in der Sperren auf Abzweigen (Poller) stehen (0 = keine)
var sperr_nodes: Array[Node3D] = []
var sperr_said := -1
const FLOOD_TIME := 6.0
## Qualifying und Online (13.12.)
var phase := "race"        # "quali" (allein, 1 Runde, ohne Gadgets) oder "race"
var race_laps := 0         # Rundenzahl des eigentlichen Rennens (während der Quali steht laps auf 1)
var race_fr := 0.0
var grid: Array = []       # Startaufstellung: Kart-Indizes, Pole zuerst (leer = Reihenfolge der Fahrerliste)
var roster: Array = []     # Fahrer: {name, veh, col, skin, upg, peer, bot, auto}
var my_i := 0              # Index des eigenen Karts
var quali_wait := 0.0      # Pause zwischen Quali-Ergebnis und Rennstart
var quali_res: Array = []  # [[Kart-Index, Zeit], …] sortiert
var online := false
## Casual (Dennis 20.12.): nach dem Rennen Raum verlassen und selbst "Nächstes Spiel suchen".
## Leer = kein Casual-Rennen; sonst der Modus (einzel, gesamt, chaos, cup). Cup nur nach Rennen 3.
var casual_next := ""
## Splitscreen: je lokalem Spieler {k, cam, yaw, pos, look, dev, box (SubViewportContainer), vp, hud}; leer = 1 Spieler
var views: Array = []
var split_layer: CanvasLayer
var net_host := false
var net_client := false
var rnet: RaceNet
var all_paths: Array[Track] = []
var next_nid := 1
var fx_out: Array = []     # Host: Effekte für den nächsten Snapshot
var wait_t := 0.0          # Online: Warten auf das Laden der anderen
var end_t := -1.0          # Online: Zeit seit dem ersten Zieleinlauf (Rest-Countdown)
const ONLINE_END_WAIT := 45.0
const QUALI_WAIT := 10.0


## Fehler-Markierung (08.12., für Dennis' Tests): F8 oder Touchpad-Klick merkt sich die Stelle.
## Code z. B. "M-hafen-1203-R3-Containertunnel" (Map, Meter auf der Hauptlinie, Querversatz,
## Abzweig). Steht kurz im Bild, landet in user://markierungen.txt und als Foto
## user://markierung_<code>.png. Test: --shotwhen=mark:<code> fährt direkt dorthin.
func _input(event: InputEvent) -> void:
	var hit := false
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		hit = true
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_TOUCHPAD:
		hit = true
	if hit and me != null and note_box == null and state in ["race", "done", "count"]:
		_mark_spot()


func mark_code(k: Kart) -> String:
	var lat := k.path.lateral(k.pos, k.ti)
	var side := "L" if lat < 0.0 else "R"
	var c := "M-%s-%d-%s%d" % [str(T.layout.get("id", "?")), roundi(k.s), side, roundi(absf(lat))]
	if k.path.is_branch:
		c += "-" + (("Box") if k.path.is_pit else str(k.path.layout.get("name", "Abzweig")).replace(" ", ""))
	return c


## 09.12.: Looping und Röhre. Physik bleibt auf der geraden Strecke; hier nur Spur-Einengung
## im Looping und "zu langsam"-Regeln (Looping: Absturz zurück vor die Einfahrt, Röhre: abrutschen).
func _warp_phys(k: Kart, dt: float) -> void:
	if k.path != T or T.warps.is_empty() or k.ti >= T.WARP.size() or T.WARP[k.ti] < 0 or air(k) or k.rail > 0.0:
		k.wroll = 1.0
		k.warp_v = -1.0
		k.wband_ok = false
		return
	var w: Dictionary = T.warps[T.WARP[k.ti]]
	var p0: Vector2 = w["p0"]
	var f: Vector2 = w["f"]
	var n: Vector2 = w["n"]
	var rel := k.pos - p0
	var u := rel.dot(f)
	var la := rel.dot(n)
	var vmin: float = w["vmin"]
	if k.warp_v < 0.0:
		k.warp_v = absf(k.sp)
		k.warp_boost = k.boost > 0.0 or k.magnet > 0.0
		if OS.get_environment("DBG") != "": print("%s WARP-EIN %s v=%.1f boost=%.2f" % [k.nick, w["kind"], k.sp, k.boost])
	if str(w["kind"]) == "loop":
		var lim := Track.LOOP_HW - 1.0
		if absf(la) > lim:
			k.pos = p0 + f * u + n * clampf(la, -lim, lim)
			var vn := k.vel.dot(n)
			if vn * la > 0.0:
				k.vel -= n * vn
		var phi := u / float(w["r"])
		# 10.12. (Dennis): ohne Boost-Panel zu langsam -> fällt oben raus, Neustart vor den Panels.
		# Nötig ist mehr als das eigene Endtempo ohne Boost (Panel, Mini-Turbo, Windschatten).
		var own_top: float = MAXSP * k.vs["top"] * k.rb * (1.0 - 0.4 * k.dmg / 100.0)
		var need := maxf(vmin, own_top * 1.02)
		if phi > PI * 0.7 and phi < PI * 1.3 and ((k.warp_v < need and not k.warp_boost) or absf(k.sp) < vmin):
			if OS.get_environment("DBG") != "": print("%s LOOPING-FAIL ein=%.1f noetig=%.1f" % [k.nick, k.warp_v, need])
			k.warp_v = -1.0
			k.ti = T.idx_at(float(w["s0"]) - float(w.get("back", 80.0)))
			respawn_on_track(k)
			say(k, "Zu langsam! Nimm die Boost-Panels", 2.2)
			if k == me:
				Game.rumble(0.5, 0.8, 0.4)
	else:
		# 10.12. (Dennis): in der Röhre keine Schwerkraft, aber neben dem Asphalt ist Lava:
		# wer die Fahrbahn verlässt, startet vor der Röhre neu.
		# 13.12.: die Fahrbahn dreht sich unter dem Auto weg; ohne Lenken fährt man geradeaus
		# weiter (keine Schwerkraft) und landet neben dem Asphalt -> selbst mitlenken.
		k.wroll = 1.0
		var band := Track.tube_roll(w, u) * float(w["rt"])
		if k.wband_ok:
			var sh := band - k.wband
			k.pos -= n * sh
			la -= sh
		k.wband = band
		k.wband_ok = true
		if absf(la) > T.hw + 0.4 and u > 2.0 and u < float(w["len"]) - 2.0:
			if OS.get_environment("DBG") != "": print("%s LAVA u=%.0f lat=%.1f" % [k.nick, u, la])
			k.warp_v = -1.0
			k.ti = T.idx_at(float(w["s0"]) - float(w.get("back", 40.0)))
			respawn_on_track(k)
			k.dmg = minf(100.0, k.dmg + 8.0)
			say(k, "Lava! Bleib auf dem Asphalt", 2.2)
			if k == me:
				Game.rumble(0.6, 0.9, 0.5)


## Bild-Transform eines Karts im Sonderabschnitt (oder in_warp = false)
func _warp_node(k: Kart) -> void:
	k.in_warp = false
	if k.path != T or T.warps.is_empty() or k.ti >= T.WARP.size() or T.WARP[k.ti] < 0 or k.fly >= 0.0:
		return
	var w: Dictionary = T.warps[T.WARP[k.ti]]
	var p0: Vector2 = w["p0"]
	var f: Vector2 = w["f"]
	var rel := k.rpos - p0
	var xf := Track.warp_xf(w, rel.dot(f), rel.dot(w["n"]), maxf(0.0, k.y - float(w["h0"])), k.wroll)
	var yaw := ad(k.ra, atan2(f.y, f.x))
	k.wxf = xf
	k.in_warp = true
	if k.human and str(w["kind"]) == "tube":
		# Röhre: Achse gerade, Kamera einfach hinter dem Auto in dessen Drehlage
		# (hinten wäre die Stufen-Drehung der Röhre schon eine Vierteldrehung anders)
		var cb := xf.basis * Basis(Vector3.UP, -yaw * 0.6)
		k.wcam = Transform3D(cb, xf.origin - cb.x * CAM_BACK + cb.y * CAM_UP)
	elif k.human:
		var uc := rel.dot(f) - CAM_BACK
		var xc := Track.warp_xf(w, maxf(0.0, uc), rel.dot(w["n"]) * 0.6, 0.0, k.wroll)
		xc.origin += xc.basis.x * minf(0.0, uc) + xc.basis.y * CAM_UP
		k.wcam = xc
	k.node.global_transform = Transform3D(xf.basis * Basis(Vector3.UP, -yaw), xf.origin)


func _wrong_way(k: Kart, dt: float) -> void:
	if k.ai or k.path == null or k.fly >= 0.0 or k.strand > 0.0:
		k.wrong_t = 0.0
		return
	var ta: float = k.path.TA[k.ti]
	var fw := Vector2(cos(ta), sin(ta))
	var bad := false
	if k.vel.length() > 2.0:
		bad = k.vel.normalized().dot(fw) < -0.3
	elif k.vel.length() > 0.3:
		bad = Vector2(cos(k.a), sin(k.a)).dot(fw) < -0.5 and k.sp > 0.0
	if bad:
		k.wrong_t += dt
		if k.wrong_t >= 1.2 and k.wrong_t - dt < 1.2 and OS.get_environment("DBG") != "":
			print("FALSCHFAHRER ", k.nick, " s=", roundi(k.s), " t=", snappedf(t, 0.1))
	else:
		k.wrong_t = maxf(0.0, k.wrong_t - dt * 3.0)


func _mark_spot() -> void:
	var code := mark_code(me)
	var line := "%s  Runde %d  t=%.1f  Welt x=%.1f y=%.1f z=%.1f  Tempo %d km/h  %s" % [code, me.lap, t,
		me.pos.x, me.hy, me.pos.y, roundi(absf(me.sp) * 3.6), Time.get_datetime_string_from_system()]
	var f := FileAccess.open("user://markierungen.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://markierungen.txt") else FileAccess.WRITE)
	if f != null:
		f.seek_end()
		f.store_line(line)
		f.close()
	print("MARKIERUNG ", line)
	DisplayServer.clipboard_set(code)
	me.msg = "Markiert: %s  (kopiert)" % code
	me.msg_t = 4.0
	Game.rumble(0.2, 0.0, 0.1)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("user://markierung_%s.png" % code)
	_open_note(code)


## 09.12. (Dennis): nach dem Foto eine Textzeile für eine Notiz. Spiel steht so lange.
## Enter speichert (Zeile "  Notiz: ..." unter der Markierung), Esc / Kreis ohne Notiz weiter.
var note_box: CanvasLayer
var note_was_paused := false

func _open_note(code: String) -> void:
	note_was_paused = get_tree().paused
	get_tree().paused = true
	var layer := CanvasLayer.new()
	layer.layer = 120
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(900, 0)
	panel.position = Vector2(get_viewport().get_visible_rect().size.x * 0.5 - 450, get_viewport().get_visible_rect().size.y - 260)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.1, 0.12, 0.92)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var lbl := Label.new()
	lbl.text = "Notiz zu %s   (Enter = speichern, Esc = ohne Notiz)" % code
	lbl.add_theme_font_size_override("font_size", 22)
	v.add_child(lbl)
	var le := LineEdit.new()
	le.placeholder_text = "Was ist hier falsch?"
	le.add_theme_font_size_override("font_size", 26)
	le.custom_minimum_size.y = 52
	v.add_child(le)
	note_box = layer
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	le.text_submitted.connect(func(txt: String) -> void: _close_note(code, txt))
	le.gui_input.connect(func(ev: InputEvent) -> void:
		if ev.is_action_pressed("ui_cancel") or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_B):
			get_viewport().set_input_as_handled()
			_close_note(code, ""))
	le.grab_focus()


func _close_note(code: String, txt: String) -> void:
	if note_box == null:
		return
	txt = txt.strip_edges()
	if txt != "":
		var f := FileAccess.open("user://markierungen.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://markierungen.txt") else FileAccess.WRITE)
		if f != null:
			f.seek_end()
			f.store_line("  Notiz: " + txt)
			f.close()
		print("NOTIZ ", code, ": ", txt)
		me.msg = "Notiz gespeichert"
		me.msg_t = 2.0
	note_box.queue_free()
	note_box = null
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = note_was_paused


func _ready() -> void:
	online = Game.is_online() and Net.active
	if online and not Net.dedicated and str(Net.settings.get("_room", "")) == "casual":
		var cm := str(Net.settings.get("mode", "einzel"))
		if cm != "cup" or int(Net.settings.get("_cup_i", 0)) >= 2:
			casual_next = cm
	if not online:
		Game.session = {}
		if Game.mode == "online":
			Game.mode = "single"
	Game.last_credits = 0
	autopilot = Game.autopilot
	if online:
		var ss: Dictionary = Game.session
		net_host = Net.hosting
		net_client = not Net.hosting
		track_id = int(ss["track"])
		T = Track.new(track_id)
		laps = int(ss["laps"])
		stops_req = maxi(1, int(ss.get("stops", 1)))
		elim_lap = int(ss.get("elim_lap", 0))
		weather = str(ss["weather"])
		rng.seed = int(ss["seed"])
		Game.difficulty = clampi(int(ss.get("diff", 1)), 0, 3)
		roster = ss["roster"]
		grid = ss.get("grid", [])
		for i in roster.size():
			if int(roster[i].get("peer", 0)) == Net.my_id:
				my_i = i
	else:
		roster = _local_roster()
		if Game.is_cup() and Game.cup_points.size() != roster.size():
			Game.start_cup()
			Game.cup_points.resize(roster.size())
			Game.cup_points.fill(0)
		track_id = Game.current_track()
		T = Track.new(track_id)
		laps = Game.laps_for(track_id)
		weather = Game.weather_for(track_id)
	all_paths = T.paths()
	grip_w = 0.86 if weather == "regen" else 1.0
	box_s = T.pit.main_s(T.pit_box_s) if T.pit != null else 0.0
	race_laps = laps
	if _quali_wanted():
		phase = "quali"
		laps = 1
	build_world()
	for i in roster.size():
		karts.append(make_kart(i))
	me = karts[my_i]
	# Tank reicht für ca. 42 % des Rennens; bei wenigen Runden (lange Strecken) etwas mehr,
	# damit ein Stopp zur Halbzeit reicht statt in jeder Runde
	laps_per_tank = maxf(1.2, race_laps * 0.42 if race_laps >= 7 else race_laps * 0.5 + 0.5)
	fr = 100.0 / (laps_per_tank * T.L / (MAXSP * 0.82))
	if "--fueltest" in OS.get_cmdline_user_args():
		fr *= 2.2  # nur Test: Tank leert sich schnell, prüft Liegenbleiben + Respawn
	race_fr = fr
	if phase == "quali":
		fr = 0.0   # Qualifying: kein Spritverbrauch
	if online:
		rnet = RaceNet.new()
		add_child(rnet)
		rnet.setup(self, net_host)
		Net.peer_left.connect(_on_peer_left)
		Net.disconnected.connect(_on_net_lost)
		Net.race_event.connect(_on_race_event)
	cam = Camera3D.new()
	cam.far = 800.0 if Stil.art != "gipfelsturm" else 2600.0   # Gipfelsturm: Bergkette am Horizont
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	cam_yaw = me.a
	cam_pos = Vector3(me.pos.x, 0, me.pos.y) - Vector3(cos(me.a), 0, sin(me.a)) * CAM_BACK + Vector3.UP * CAM_UP
	sfx = Visuals.new(self)
	add_child(sfx)
	hud = Hud.new()
	hud.race = self
	add_child(hud)
	if not online:
		_setup_split()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if "--trailer" in OS.get_cmdline_user_args():
		add_child(Trailer.new(self))   # nur Trailer-Aufnahmen
	elif Game.autotest > 0.0:
		_autotest.call_deferred()
	elif "--gifts" in OS.get_cmdline_user_args():
		_gift_test.call_deferred()
	elif "--xprace" in OS.get_cmdline_user_args():
		_xp_test.call_deferred()
	elif "--ceremony" in OS.get_cmdline_user_args():
		autopilot = true
		me.ai = true
		_ceremony_test.call_deferred()
	elif Game.shot > 0.0 and not "--preview" in OS.get_cmdline_user_args():
		_warp()
	else:
		# Vorschauflug über die Strecke, dann Countdown
		preview = Preview.new(T)
		state = "preview"
		if Game.shot > 0.0:
			preview.t = Game.shot - 0.1   # nur Tests: direkt zum Foto-Zeitpunkt
		else:
			# erst laden (verdeckter Kameraflug wärmt Shader/Modelle vor), dann Vorschauflug
			state = "loading"
			if online and (OS.get_environment("NETFASTLOAD") != "" or Net.dedicated):
				state = "wait"   # nur Tests: ohne Ladeflug
				Net.report_loaded()
				return
			var sub := ""
			if Game.is_story():
				sub = Story.title(Game.story_ch)
			elif Game.is_cup():
				sub = "%s · Rennen %d von %d" % [Game.CUP_NAMES[Game.cup_sel] if Game.cup_sel < Game.CUP_NAMES.size() else "Cup", Game.cup_idx + 1, Game.cup_tracks().size()]
			else:
				sub = "%d Runden" % race_laps
			if online:
				sub = "Online · %d Fahrer · %d Runden" % [karts.size(), race_laps]
			if phase == "quali":
				sub = "Qualifying · " + sub
			loader = Loading.make(self, T.title, sub, str(T.layout.get("id", "")))
			_prime_fx()


func _shot_t() -> float:
	if state == "preview":
		return preview.t
	if state == "ceremony":
		return cer.t
	return t


## Nur Tests: Rennen ohne Bild zu Ende fahren, dann Siegerehrung (--ceremony, Foto mit --shot=Sekunde der Show)
func _ceremony_test() -> void:
	while state != "done" and t < 900.0:
		step(1.0 / 120.0)
	var ord := []
	for k in rank_order():
		ord.append(k.i)
	hud.res_p.visible = false
	hud.hud_root.visible = false
	start_ceremony(ord, T.title)
	cer.t = maxf(0.0, Game.shot - 3.0)


## Nur Tests: Ergebnis mit Geschenk-Fenster zeigen und fotografieren (--gifts --shotpath=)
func _gift_test() -> void:
	state = "done"
	for k in karts:
		k.done = true
	if OS.get_environment("XPDEMO") != "":
		Challenges.last_race = {"xp": 340, "lvl0": 4, "f0": 0.7, "lvl1": 5, "f1": 0.25}
	Game.rewards = [{"kind": "credits", "id": "500", "text": "+500 Credits"}, {"kind": "box", "id": "", "text": "Loot-Box für Platz 1"},
		{"kind": "titel", "id": "drifter", "text": "Titel: Drift-König"}, {"kind": "skin", "id": "lack_feuer", "text": "Lack für dein Fahrzeug"}]
	if OS.get_environment("XPDEMO") != "":
		Game.rewards = [{"kind": "xp", "id": "340", "text": "Level 5 · noch 1.050 XP"}, {"kind": "level", "id": "5", "text": "+250 Credits + Loot-Box"},
			{"kind": "aufgabe", "id": "d_win", "text": "Gewinne 1 Rennen"}, {"kind": "credits", "id": "500", "text": "+500 Credits"}]
	if OS.get_environment("CASUALDEMO") != "":
		online = true   # nur Foto: Ergebnis nach einem Casual-Rennen (Knopf "Nächstes Spiel suchen")
		casual_next = OS.get_environment("CASUALDEMO")
	hud.show_results()
	var wait := float(OS.get_environment("GIFTWAIT")) if OS.get_environment("GIFTWAIT") != "" else 4.5
	if OS.get_environment("GIFTCLOSE") != "":
		await get_tree().create_timer(wait).timeout
		hud._close_gifts()
		wait = 2.0
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(Game.shot_path)
	get_tree().quit()


## Nur Tests: Rennen per Autopilot ohne Bild zu Ende fahren, dann Ergebnis mit XP-Leiste
## und Belohnungskarten fotografieren (--xprace --shotpath=x.png -> x.png und x_karten.png)
func _xp_test() -> void:
	autopilot = true
	me.ai = true
	set_physics_process(false)
	var n := 0
	while state != "done" and n < 120 * 900:
		step(1.0 / 120.0)
		n += 1
	print("XPTEST Platz=%d Level=%d XP=%d Karten=%d letztes=%s" % [rank_order().find(me) + 1, Challenges.level(), Challenges.xp(), hud._gift_cards.size(), str(Challenges.last_race)])
	if OS.get_environment("XPCARDS") != "":
		await get_tree().create_timer(3.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(Game.shot_path)
	hud.gift_p.visible = false
	hud.res_p.visible = true
	hud.res_p.modulate.a = 1.0
	hud._run_xp()
	await get_tree().create_timer(4.0).timeout
	print("XPTEST Foto Ergebnis")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(Game.shot_path.replace(".png", "_ergebnis.png"))
	get_tree().quit()


## Nur Tests: Simulation schnell bis zum Foto-Zeitpunkt vorspulen
func _warp() -> void:
	var n := 0
	while n < 120 * 900 and not (t >= Game.shot and _shot_cond()):
		for k in karts:
			k.ppos = k.pos
			k.pa = k.a
			k.phy = k.hy
		step(1.0 / 120.0)
		n += 1
	cam_yaw = me.a
	cam_pos = Vector3(me.pos.x, me.y, me.pos.y) - Vector3(cos(me.a), 0, sin(me.a)) * CAM_BACK + Vector3.UP * CAM_UP
	set_physics_process(false)   # Bild einfrieren, Foto im nächsten Frame


func _shot_cond() -> bool:
	if Game.shot_when == "qdone":
		return state == "qdone"
	if Game.shot_when == "fly":
		return me.fly > 0.45
	if Game.shot_when == "jump":
		return me.hop and me.air_t > 0.25
	if Game.shot_when == "sand":
		return me.path.SURFI[me.ti] == SAND_I
	if Game.shot_when == "trap":
		return obst != null and obst.trap_fallen_near(me, 60.0)
	if Game.shot_when == "wet":
		return me.wet and me.path.H[me.ti] + 4.0 < me.path.WATER_Y[me.ti]
	if Game.shot_when.begins_with("mark:"):
		# Markierungs-Code aus dem Test: M-<map>-<meter>-<L|R><quer>[-<Abzweig>]
		var mp := Game.shot_when.substr(5).split("-")
		if mp.size() < 4:
			return true
		var dm := absf(fposmod(me.s - mp[2].to_float() + T.L * 0.5, T.L) - T.L * 0.5)
		var want_br := mp[4] if mp.size() > 4 else ""
		var have_br := "" if not me.path.is_branch else ("Box" if me.path.is_pit else str(me.path.layout.get("name", "")).replace(" ", ""))
		return dm < 4.0 and want_br == have_br
	if Game.shot_when.begins_with("s:"):
		# s:<Meter>[:<Abzweig-Name>] Foto an einer Streckenposition (optional auf einem Abzweig)
		var pr := Game.shot_when.split(":")
		var dv := absf(fposmod(me.s - pr[1].to_float() + T.L * 0.5, T.L) - T.L * 0.5)
		return dv < 4.0 and (pr.size() < 3 or str(me.path.layout.get("name", "")) == pr[2])
	return true


func _autotest() -> void:
	set_physics_process(false)
	var steps := int(Game.autotest * 120.0)
	var n := 0
	while n < steps and state != "done":
		step(1.0 / 120.0)
		n += 1
	print("AUTOTEST Strecke=%s t=%.1f s, Status=%s, Laenge=%.0f m, Runden=%d" % [T.title, t, state, T.L, laps])
	if obst != null:
		print("Hindernis-Treffer: ", obst.summary(), traffic.summary() if traffic != null else "")
	for k in rank_order():
		print("%-9s Runde %2d fertig=%s Zeit=%s beste=%s Stopps=%d Liegenbl=%d Stuerze=%d Sprit=%3.0f Schaden=%3.0f Strafe=%.0f Kanone=%d" % [k.nick, k.lap, k.done, fmt(k.ftime), fmt(k.best), k.stops, k.strands, k.falls, k.fuel, k.dmg, k.penalty, k.flights])
	if Game.is_cup():
		print("CUP Rennen %d Punkte=%s Wertung=%s" % [Game.cup_idx + 1, str(Game.cup_points), str(Game.standings())])
	get_tree().quit()


func _physics_process(delta: float) -> void:
	if net_client:
		if not state in ["loading", "preview"]:
			rnet.client_tick(delta)
			if state == "race" or state == "count":
				_client_env(delta)
			_track_overtakes(delta)
			if rnet.host_silent() and me.msg_t <= 0.0:
				_on_net_lost("Keine Verbindung zum Host")
		return
	if state in ["count", "race", "wait", "qdone"]:
		for k in karts:
			k.ppos = k.pos
			k.pa = k.a
			k.phy = k.hy
		step(delta)
	if net_host and not state in ["loading", "preview"]:
		rnet.host_tick(delta)
		if Net.dedicated:
			rnet.perf_tick(delta)
		if not _late.is_empty():
			_late_check()


# =====================================================================
#  Simulation
# =====================================================================
var _ov_t := 0.0
var _ov_rank := -1
var overtakes := 0
var start_place := 0


## Statistik: eigene Überholungen (Platzgewinne im Rennen)
func _track_overtakes(dt: float) -> void:
	if state != "race" or phase != "race" or me == null or me.done:
		_ov_rank = -1 if state != "race" else _ov_rank
		return
	_ov_t -= dt
	if _ov_t > 0.0:
		return
	_ov_t = 0.5
	var r := rank_order().find(me) + 1
	if _ov_rank < 0:
		start_place = r if start_place == 0 else start_place
	elif r < _ov_rank:
		overtakes += _ov_rank - r
	_ov_rank = r


## Statistik nach dem Rennen
func _record_stats(order: Array, mode_key: String) -> void:
	if Game.autotest > 0.0 or me == null:
		return
	var place: int = order.find(me.i) + 1
	_record_progress(order, mode_key, place)
	Game.record_race({"mode": mode_key, "place": place, "field": order.size(), "track": track_id, "veh": Game.vehicle,
		"overtakes": overtakes, "hits": me.hits_dealt, "stops": me.stops, "falls": me.falls, "credits": Game.last_credits,
		"laps": mini(me.lap, laps), "km": mini(me.lap, laps) * T.L / 1000.0, "time": me.ftime if me.done else t, "start": start_place})


## Level/XP und Herausforderungen nach dem Rennen (scripts/challenges.gd)
const CITY_TRACKS := ["altstadt", "innenstadt", "hauptstadt", "hafen"]
var _bump := false   # hit() kommt von Wand, Kollision, Verkehr oder Hindernis (kein Gadget-Treffer)


## Schaden ohne Gadget (zählt nicht als Gadget-Treffer für die Herausforderungen)
func bump_hit(k: Kart, d: float, spin: float, knock: Vector2 = Vector2.ZERO) -> void:
	_bump = true
	hit(k, d, spin, knock)
	_bump = false


func _record_progress(order: Array, mode_key: String, place: int) -> void:
	var humans := 0
	for k in karts:
		if not k.ai or k.peer != 0:
			humans += 1
	var tid := str(Track.LAYOUTS[track_id]["id"]) if track_id >= 0 and track_id < Track.LAYOUTS.size() else str(track_id)
	var ev := {"mode": mode_key, "place": place, "field": order.size(), "finished": me.done and not me.elim,
		"online": online, "humans": humans, "diff": Game.difficulty, "time_trial": Game.is_time_trial(),
		"laps": mini(me.lap, laps), "km": mini(me.lap, laps) * T.L / 1000.0, "stops": me.stops, "overtakes": overtakes,
		"hits": me.hits_dealt, "ghits": me.ghits, "pickups": me.pickups, "branches": me.branches, "dmg": me.dmg,
		"start": start_place, "track": tid, "city": CITY_TRACKS.has(tid), "veh": Game.vehicle}
	if not online and Game.is_cup() and Game.cup_log.size() >= Game.cup_tracks().size():
		ev["cup_done"] = true
		var std: Array = Game.standings()
		ev["cup_win"] = not std.is_empty() and int(std[0]) == me.i and order.size() >= 4
		ev["cup_id"] = Game.cup_sel
	Challenges.after_race(ev)
	Game.stats["progress"] = Challenges.summary()


func step(dt: float) -> void:
	_track_overtakes(dt)
	if OS.get_environment("DBGK") != "" and fmod(t, 1.0) < dt:
		for k in karts:
			if k.nick == OS.get_environment("DBGK") or (OS.get_environment("DBGK") == "*" and k.path.kind == "abkuerzung" and absf(k.sp) < 3.0):
				print("K t=%.0f path=%s bs=%.1f s=%.0f sp=%.1f hy=%.1f lat=%.1f off=%s hop=%s ghost=%.1f out=%.1f" % [t, k.path.kind, k.bs, k.s, k.sp, k.hy, k.lat, k.off, k.hop, k.ghost, k.out_t])
	if state == "wait":
		_wait_step(dt)
		return
	if state == "qdone":
		_quali_wait_step(dt)
		return
	if state == "count":
		for k in karts:
			if not k.ai:
				_start_boost_watch(k, float(_human_in(k)["th"]) > 0.5)
		count -= dt
		if count <= 0.0:
			state = "race"
			t = 0.0
			for k in karts:
				if (k.ai and rng.randf() < 0.4) or (not k.ai and k.sb_tap and k.sb_hold):
					k.boost = 1.6
					say(k, "Startboost!", 1.4)
	var go := state == "race"
	if go:
		t += dt
	for k in karts:
		var inp := {"st": 0.0, "th": 0.0, "br": 0.0, "use": false, "dr": false}
		if go and k.strand <= 0.0 and not air(k):
			if k.ai or k.done:
				inp = ai_in(k, dt)
			else:
				inp = _human_in(k)
			if k == me and OS.get_environment("REVTEST") != "":
				# Test: 3 s Gas, dann Bremse halten (Rückwärtsgang prüfen)
				inp = {"st": 0.0, "th": 1.0 if t < 3.0 else 0.0, "br": 0.0 if t < 3.0 else 1.0, "use": false, "dr": false}
				if fmod(t, 0.5) < dt:
					print("REV t=%.1f sp=%.2f rev=%.2f off=%s" % [t, k.sp, k.rev_hold, k.off])
		k.aim_back = inp.get("back", false)
		if not k.ai and not k.done:
			_box_return(k, dt, bool(inp.get("box", false)))
			if inp["use"] and not k.prev_use:
				use_item(k)
			k.prev_use = inp["use"]
		elif inp["use"]:
			use_item(k)
		# KI festgefahren (Wand, Falle, Gedränge): nach 4 s an gleicher Stelle neu aufsetzen
		if k.ai and go and not k.done and k.strand <= 0.0 and not k.hold and not k.in_pit and absf(k.sp) < 1.5:
			k.stuck_t += dt
			if k.stuck_t > 4.0:
				k.stuck_t = 0.0
				respawn_on_track(k)
		else:
			k.stuck_t = 0.0
		physics(k, inp, dt)
	if phase != "quali":
		collide()
	_rubber_band()
	if obst != null and state == "race":
		obst.step(t, dt)
	if traffic != null:
		traffic.step(dt)
	if go:
		_flood_upd(dt)
	if phase == "quali" and go:
		_quali_check()
	for k in karts:
		track_upd(k, dt)
		_warp_phys(k, dt)
		if k.msg_t > 0.0:
			k.msg_t -= dt
		_wrong_way(k, dt)
		if k.ghost > 0.0:
			k.ghost -= dt
		gad.tick(k, dt)
		if k.roll > 0.0:
			k.roll = maxf(0.0, k.roll - dt)
			if k.roll <= 0.0:
				_leader_no_jagd(k)
		k.slow = maxf(0.0, k.slow - dt)
		k.magnet = maxf(0.0, k.magnet - dt)
		k.fog = maxf(0.0, k.fog - dt)
		_slipstream(k, dt)
		if k.pad_cd > 0.0:
			k.pad_cd -= dt
		elif not air(k) and not k.hop:
			for pd in T.pads:
				if k.pos.distance_to(pd) < 2.2:
					k.boost = maxf(k.boost, 1.0)
					k.pad_cd = 0.6
					say(k, "Boost-Panel!", 0.8)
		var can_box: bool = k.item == "" or (k.dbl and k.item2 == "")
		if can_box and not k.done and k.strand <= 0.0 and not air(k) and k.rail <= 0.0 and items_on():
			for b in boxes:
				if b.cd <= 0.0 and k.pos.distance_to(b.pos) < 2.4 and absf(k.hy - b.y - 0.5) < 2.6:
					# Doppelbox: fährt man gleichzeitig durch zwei Boxen, füllen beide Plätze (kein break nach der ersten)
					var slot2: bool = k.item != "" and k.dbl and k.item2 == ""
					if k.item != "" and not slot2:
						break
					b.cd = 3.0
					var got := roll_item(k)
					k.pickups += 1
					var pack: Array = ITEM_PACKS.get(got, [got, 1])
					if slot2:
						# zweites Gadget wartet, bis das erste verbraucht ist
						k.item2 = pack[0]
						k.item2_n = pack[1]
						k.item2_max = pack[1]
						say(k, "2. Gadget: %s" % ITEM_NAMES.get(pack[0], pack[0]), 1.2)
					else:
						k.item = pack[0]
						k.item_n = pack[1]
						k.item_max = pack[1]
						k.item_t = 0.0
						k.roll = ROLL_TIME
					burst(b.pos, b.y + 1.0, Color("7ff0e6"), 14)
	for b in boxes:
		if b.cd > 0.0:
			b.cd -= dt
	_update_shots(dt)
	for o in oils:
		o.t -= dt
		o.arm -= dt
		for k in karts:
			if o.t <= 0.0 or k.ghost > 0.0 or air(k) or o.arm > 0.0 or k.rail > 0.0 or (k.star > 0.0 and o.kind != "nebel"):
				continue
			if o.kind == "nebel":
				if k.pos.distance_to(o.pos) < 6.0 and absf(k.hy - o.y) < 4.0:
					k.fog = maxf(k.fog, 0.6)
				continue
			if k.hop and k.hy > o.y + 0.8:
				continue   # drübergesprungen
			if o.kind == "nagelband" and k.slow <= 0.0 and absf((k.pos - o.pos).dot(Vector2(cos(o.a), sin(o.a)))) < 1.4 and absf((k.pos - o.pos).dot(Vector2(-sin(o.a), cos(o.a)))) < 2.8:
				if k.shield > 0.0:
					hit(k, 0.0, 0.0)
				else:
					k.slow = 2.6
					k.dmg = minf(100.0, k.dmg + 5.0)
					k.ghits += 1
					say(k, "Platte Reifen!", 1.4)
					if k == me:
						Game.rumble(0.5, 0.3, 0.3)
				o.t = 0.0
			elif o.kind == "oel" and k.spin <= 0.0 and k.pos.distance_to(o.pos) < 2.0:
				hit(k, 4.0, 0.7)
				o.t = 0.0
			elif o.kind == "fakebox" and k.pos.distance_to(o.pos) < 2.4 and absf(k.hy - o.y) < 2.6:
				hit(k, 14.0, 0.9)
				burst(o.pos, o.y + 1.0, Color("ff4a2f"), 26)
				say(k, "Fake-Box! Reingefallen", 1.6)
				o.t = 0.0
			elif o.kind == "mine" and k.pos.distance_to(o.pos) < 2.6:
				var away := (k.pos - o.pos).normalized() if k.pos.distance_to(o.pos) > 0.1 else Vector2.RIGHT
				hit(k, 12.0, 0.8, away * 11.0)
				burst(o.pos, o.y + 0.5, Color("ff4a2f"), 24)
				o.t = 0.0
	for idx in range(oils.size() - 1, -1, -1):
		if oils[idx].t <= 0.0:
			oils[idx].node.queue_free()
			oils.remove_at(idx)
	if online:
		_online_end_step(dt)
		_elim_step()
	elif res_t > 0.0:
		res_t -= dt
		if res_t <= 0.0:
			state = "done"
			if not awarded:
				awarded = true
				var order := []
				for k in rank_order():
					order.append(k.i)
				if Game.is_cup():
					Game.award(order)
				if Game.autotest <= 0.0:
					Game.rewards.clear()
					Game.last_credits = Game.race_reward(order.find(0) + 1, order.size())
					Game.credits += Game.last_credits
					Game.add_reward("credits", str(Game.last_credits), "+%d Credits" % Game.last_credits)
					# Loot-Box fürs Podest, Titel für Erfolge
					var myp: int = order.find(0) + 1
					_record_stats(order, Game.mode)
					if myp <= 3 and order.size() > 1:
						Game.loot_boxes += 1
						Game.add_reward("box", "", "Loot-Box für Platz %d" % myp)
						if Game.unlock_title("kurvenkratzer"):
							Game.add_reward("titel", "kurvenkratzer", "Titel: " + Game.TITLES["kurvenkratzer"])
					if myp == 1 and order.size() >= 8 and Game.unlock_title("drifter"):
						Game.add_reward("titel", "drifter", "Titel: " + Game.TITLES["drifter"])
					if me.stops >= 1 and myp <= 3 and Game.unlock_title("boxenprofi"):
						Game.add_reward("titel", "boxenprofi", "Titel: " + Game.TITLES["boxenprofi"])
					if Game.is_story():
						Story.finish(self, order)
					Game.save_settings()
			hud.show_results()


## Eingabe eines menschlichen Fahrers: lokal vom Controller, online vom Mitspieler
func _human_in(k: Kart) -> Dictionary:
	if views.size() > 1 and k.dev != "":
		return dev_in(k.dev)
	if k == me and not Net.dedicated:
		return player_in()
	if online and k.peer != 0:
		return RaceNet.remote_in(k.peer)
	return {"st": 0.0, "th": 0.0, "br": 0.0, "use": false, "dr": false, "back": false, "box": false}


## Gadgets an? (nicht im Zeitrennen und nicht in der Quali)
func items_on() -> bool:
	return not Game.is_time_trial() and phase != "quali"


## Eingabe eines einzelnen Geräts (Splitscreen)
func dev_in(dev: String) -> Dictionary:
	var st := Controls.strength("steer_right", dev) - Controls.strength("steer_left", dev)
	st = signf(st) * pow(absf(st), 1.4)
	var back := Controls.pressed("look_back", dev)
	var pad := Controls.pad_of(dev)
	if pad >= 0 and Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y) > 0.55:
		back = true
	return {"st": st, "th": Controls.strength("gas", dev), "br": Controls.strength("brake", dev), "use": Controls.pressed("item", dev),
		"dr": Controls.pressed("drift", dev), "back": back, "box": Controls.pressed("box_return", dev)}


func player_in() -> Dictionary:
	var st := Input.get_axis("steer_left", "steer_right")
	st = signf(st) * pow(absf(st), 1.4)
	# Stick nach hinten (oder Rückblick-Taste) beim Abfeuern: Rakete nach hinten
	var back := Input.is_action_pressed("look_back")
	for dev in Input.get_connected_joypads():
		if Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y) > 0.55:
			back = true
	var box := InputMap.has_action("box_return") and Input.is_action_pressed("box_return")
	return {"st": st, "th": Input.get_action_strength("gas"), "br": Input.get_action_strength("brake"), "use": Input.is_action_pressed("item"), "dr": Input.is_action_pressed("drift"), "back": back, "box": box}


const BOX_HOLD := 1.2   # so lange halten für "Zur Box zurück"

## Zur Box zurück: Taste lang halten = wie leerer Tank (5 s Strafe, Neustart in der Box, Runde wiederholen).
## Hinweis, sobald der Sprit nicht mehr bis zur Box reicht.
func _box_return(k: Kart, dt: float, pressed: bool) -> void:
	k.box_short = false
	if state != "race" or phase == "quali" or k.strand > 0.0 or k.path.is_pit or T.pit == null:
		k.box_hold = 0.0
		return
	var per_lap := k.fuel_lap if k.fuel_lap > 0.0 else 100.0 / laps_per_tank
	var to_box := fposmod(T.pit.s0 - k.s, T.L) + 60.0
	# nur bei echtem Mangel (10 % Reserve eingerechnet) und höchstens 8 s pro Runde einblenden
	var short := k.lap >= 1 and not pit_closed(k) and k.fuel < 0.9 * per_lap * to_box / T.L
	if short and k.box_short_lap != k.lap:
		k.box_short_lap = k.lap
		k.box_short_t = 8.0
	k.box_short_t = maxf(0.0, k.box_short_t - dt)
	k.box_short = short and k.box_short_t > 0.0
	if pressed:
		k.box_hold += dt
		if k.box_hold >= BOX_HOLD:
			k.box_hold = 0.0
			k.strand = STRAND_TIME
			k.box_why = "box"
			k.sp = 0.0
			k.vel = Vector2.ZERO
			say(k, "Zurück zur Box: 5 Sekunden Strafe", 2.0)
	else:
		k.box_hold = 0.0


## Startboost: bei "2" kurz Gas tippen und loslassen, ab "1" Gas halten bis "0".
func _start_boost_watch(k: Kart, gas: bool) -> void:
	if k.ai:
		return
	var cphase := ceili(count)
	if cphase >= 3:
		k.sb_press = false
		k.sb_tap = false
		k.sb_hold = false
	elif cphase == 2:
		if gas:
			k.sb_press = true
		elif k.sb_press:
			k.sb_tap = true
		k.sb_hold = false
	else:
		if gas and k.sb_tap:
			k.sb_hold = true
		elif not gas:
			k.sb_hold = false


## Windschatten: 1 s dicht hinter einem Gegner = Mini-Boost
func _slipstream(k: Kart, dt: float) -> void:
	if state != "race" or k.done or k.sp < 15.0 or air(k) or phase == "quali":
		k.slip_t = 0.0
		return
	var inside := false
	for q in karts:
		if q == k or air(q):
			continue
		var rel := q.pos - k.pos
		var d := rel.length()
		if d > 2.5 and d < 12.0 and absf(ad(rel.angle(), k.a)) < 0.25 and absf(ad(q.a, k.a)) < 0.6:
			inside = true
			break
	if inside:
		k.slip_t += dt
		if k.slip_t >= SLIP_TIME:
			k.slip_t = 0.0
			k.boost = maxf(k.boost, 0.8)
			say(k, "Windschatten-Boost!", 1.0)
	else:
		k.slip_t = maxf(0.0, k.slip_t - dt * 2.0)


## In der Luft (Absturz oder Kanonenflug): keine Kollisionen, Gadgets, Panels
func air(k: Kart) -> bool:
	return k.fall > 0.0 or k.fly >= 0.0 or (k.rail > 0.0 and k.rail_kind == gad.RAIL_HELI)


## Punkt auf der Mittellinie bei Streckenposition s (interpoliert)
func center_at(s: float) -> Vector2:
	s = fposmod(s, T.L)
	var i := T.idx_at(s)
	var j := (i + 1) % T.N
	var seg := T.P[i].distance_to(T.P[j])
	return T.P[i].lerp(T.P[j], clampf((s - T.SS[i]) / maxf(0.001, seg), 0.0, 1.0))


func start_flight(k: Kart, c: int) -> void:
	var cn: Array = T.cannons[c]
	k.fly = 0.0
	k.fly_c = c
	k.flights += 1
	var i0: int = cn[0]
	k.fly_off = (k.pos - T.P[i0]).dot(Vector2(-sin(T.TA[i0]), cos(T.TA[i0])))
	k.fly_h0 = T.H[i0]
	k.path = T
	k.drift = false
	k.spin = 0.0
	say(k, "Kanone! Festhalten!", 1.6)
	if sfx:
		sfx.impact(k, 6.0)
	burst(k.pos, T.H[i0] + 1.0, Color("ffb347"), 26)
	if k == me:
		Game.rumble(0.6, 1.0, 0.35)


func _fly(k: Kart, dt: float) -> void:
	var cn: Array = T.cannons[k.fly_c]
	var s0: float = cn[2]
	var s1: float = cn[3]
	var dist := fposmod(s1 - s0, T.L)
	k.fly = minf(1.0, k.fly + dt * FLY_SP / maxf(1.0, dist))
	var u := k.fly
	var s := s0 + dist * u
	var c := center_at(s)
	var ahead := center_at(s + 1.0)
	var ta := (ahead - c).angle()
	var np := c + Vector2(-sin(ta), cos(ta)) * k.fly_off * (1.0 - u)
	k.vel = (np - k.pos) / dt
	k.py = k.pos.y
	k.pos = np
	k.a = ta
	k.sp = FLY_SP
	if k.fly >= 1.0:
		k.fly = -1.0
		k.sp = LAND_SP
		k.vel = Vector2(cos(ta), sin(ta)) * LAND_SP
		k.boost = maxf(k.boost, 0.6)
		k.ghost = maxf(k.ghost, 0.4)
		say(k, "Gelandet!", 1.0)
		if k == me:
			Game.rumble(0.7, 0.5, 0.25)


func fly_height_next(k: Kart) -> float:
	var f := k.fly
	k.fly = minf(1.0, f + 0.02)
	var h := fly_height(k)
	k.fly = f
	return h


## Flughöhe über Grund für die Darstellung (Parabel zwischen Abschuss und Landung)
func fly_height(k: Kart) -> float:
	var cn: Array = T.cannons[k.fly_c]
	var u := k.fly
	var h1: float = T.H[cn[1]]
	return lerpf(k.fly_h0, h1, u) + 4.0 * float(cn[4]) * u * (1.0 - u)


func physics(k: Kart, inp: Dictionary, dt: float) -> void:
	if k.fly >= 0.0:
		_fly(k, dt)
		k.hop = false
		k.hv = 0.0
		k.hy = fly_height(k) if k.fly >= 0.0 else T.height_at(k.pos, k.ti)
		return
	if k.fall > 0.0:
		# Absturz: rutscht weiter nach außen und fällt, dann Neustart an gleicher Stelle
		k.fall -= dt
		k.pos += k.vel * dt
		k.vel *= exp(-0.8 * dt)
		if k.fall <= 0.0:
			respawn_on_track(k)
		return
	if k.strand > 0.0:
		k.strand -= dt
		k.sp = 0.0
		k.vel = Vector2.ZERO
		if k.strand <= 0.0:
			respawn_in_box(k)
		return
	if k.rail > 0.0:
		gad.rail_step(k, dt)
		return
	if k.hold:
		k.sp = 0.0
		k.vel = Vector2.ZERO
		return
	if k.frozen > 0.0:
		# Blitzer: Strafzettel, kurz stehen bleiben
		k.frozen -= dt
		k.sp = 0.0
		k.vel = Vector2.ZERO
		k.drift = false
		return
	if k.emp > 0.0:
		k.boost = 0.0
	var th: float = inp["th"]
	var br: float = inp["br"]
	var st: float = inp["st"]
	# Lenkung mit kurzer Rampe (ca. 0,12 s bis Volleinschlag), Rückstellung etwas schneller
	k.steer = move_toward(k.steer, st, (12.0 if absf(st) < absf(k.steer) or st * k.steer < 0.0 else 8.5) * dt)
	st = k.steer
	var dr: bool = inp.get("dr", false)
	if k.fuel <= 0.0:
		th = 0.0  # Motor aus: ausrollen
	var mx: float = MAXSP * k.vs["top"] * (1.0 - 0.4 * k.dmg / 100.0)
	mx *= k.rb
	if k.off and not k.off_soft and k.star <= 0.0:
		mx = minf(mx, OFFSP)
	if k.star > 0.0:
		mx *= gad.STAR_SP   # Schutzblase: langsame Flächen bremsen nicht
	if k.boost > 0.0:
		mx *= 1.35
		k.boost -= dt
	var sf: Array = k.path.surf_at(k.ti)
	if k.off_soft:
		sf = Track.SURF["sand"]  # Strand neben der Fahrbahn: wie Sand, kein Treibsand
	elif k.path.SURFI[k.ti] == SAND_I and (k.boost > 0.0 or k.hop):
		sf = [0.97, 0.85]   # Treibsand: mit Boost oder im Sprung kommt man drüber
	if not k.hop and k.star <= 0.0:
		mx *= sf[0]
	if k.slow > 0.0 and k.star <= 0.0:
		mx *= 0.62
	if k.fog > 0.0:
		mx *= 0.86
		st = clampf(st + sin(t * 6.0 + k.i * 1.7) * 0.45, -1.0, 1.0)
	if k.magnet > 0.0:
		mx *= 1.35
	if k.in_pit:
		mx = minf(mx, PITLIM)
	# Unter Wasser: weniger Endtempo, träger, weniger Grip
	k.wet = k.path.WATER[k.ti] and k.path.H[k.ti] < k.path.WATER_Y[k.ti] - 0.6
	if k.wet and k.star <= 0.0:
		mx *= 0.8
	# Drift: L1 halten + lenken bei Tempo. Loslassen gibt Mini-Turbo je nach Driftdauer.
	if not k.drift and dr and absf(st) > 0.3 and k.sp > 12.0 and not (k.off and not k.off_soft) and k.spin <= 0.0:
		k.drift = true
		k.drift_dir = signf(st)
		k.drift_t = 0.0
	if k.drift and (not dr or k.sp < 8.0 or (k.off and not k.off_soft) or k.spin > 0.0):
		if k.drift_t >= DRIFT_T2 and not (k.off and not k.off_soft):
			k.boost = maxf(k.boost, 1.1)
			say(k, "Super-Mini-Turbo!", 0.8)
		elif k.drift_t >= DRIFT_T1 and not (k.off and not k.off_soft):
			k.boost = maxf(k.boost, 0.55)
			say(k, "Mini-Turbo!", 0.6)
		k.drift = false
		k.drift_t = 0.0
	if k.drift:
		k.drift_t += dt
		mx *= 0.97
		st = k.drift_dir * (0.55 + 0.45 * st * k.drift_dir)
	var acc: float = ACC * k.vs["acc"] * k.rb * (2.0 if k.boost > 0.0 or k.magnet > 0.0 else 1.0) * (0.85 if k.wet else 1.0)
	if k.spin > 0.0:
		k.spin -= dt
		k.a += 9.0 * dt * k.spin_dir
		k.sp *= exp(-2.4 * dt)
		if br > 0.0 and absf(k.sp) < 4.0:
			k.rev_hold = maxf(k.rev_hold, 0.2)   # nach dem Dreher sofort rückwärts möglich
	else:
		if th > 0.0 and k.sp < mx:
			k.sp = minf(mx, k.sp + acc * th * dt * (1.0 - 0.55 * maxf(0.0, k.sp) / mx))
		if k.sp > mx:
			k.sp = maxf(mx, k.sp - 39.0 * dt)
		if br > 0.0 and th <= 0.0:
			if k.sp > 1.2 and k.rev_hold < 0.35:
				k.sp = maxf(0.0, k.sp - BRK * br * dt)
				k.rev_hold = 0.0
			else:
				# fast Stand (auch nach Rempler, an Wand oder am Hang): nach kurzem Halten rückwärts
				k.rev_hold += dt
				if k.sp > 0.0:
					k.sp = maxf(0.0, k.sp - BRK * br * dt)
				if k.rev_hold > 0.35:
					k.sp = maxf(-8.5, minf(k.sp, 0.0) - 12.0 * br * dt)
		elif br > 0.0:
			k.sp = maxf(0.0, k.sp - BRK * br * dt) if k.sp > 0.0 else k.sp
			k.rev_hold = 0.0
		else:
			k.rev_hold = 0.0
		if th == 0.0 and br == 0.0:
			k.sp -= signf(k.sp) * minf(absf(k.sp), (5.25 + absf(k.sp) * 0.4) * dt)
		var f := clampf(absf(k.sp) / 9.0, 0.0, 1.0)
		var tr := TURN * (1.0 - TURN_FALL * minf(1.0, absf(k.sp) / MAXSP))
		tr *= k.vs["handling"]
		if k.drift:
			tr *= 1.25
		if k.hop:
			tr *= 0.45
		k.a += st * tr * f * (-1.0 if k.sp < 0.0 else 1.0) * dt
		# Steigung: bergauf bremst, bergab beschleunigt
		if not k.hop:
			var sl := k.path.slope(k.ti) * cos(ad(k.a, k.path.TA[k.ti]))
			k.sp -= 9.81 * sl * 0.8 * dt
	var dir := Vector2(cos(k.a), sin(k.a))
	var g := minf(1.0, (1.5 if k.spin > 0.0 else (5.0 if k.off and not k.off_soft else (3.2 if k.drift else 9.0))) * (0.7 if k.wet else 1.0) * (sf[1] * grip_w if not k.off or k.off_soft else grip_w) * dt)
	if k.hop:
		g = minf(1.0, 1.2 * dt)   # in der Luft kaum Haftung: Richtung bleibt, Lenken dreht nur das Auto
	k.vel += (dir * k.sp - k.vel) * g
	if k.magnet > 0.0:
		var tg: Kart = k.magnet_tgt
		if tg == null or tg.done or fposmod(tg.s - k.s, T.L) > 120.0:
			k.magnet = 0.0
		else:
			var to := (tg.pos - k.pos)
			var nrm := Vector2(-sin(k.a), cos(k.a))
			k.vel += nrm * clampf(to.dot(nrm), -5.0, 5.0) * 3.0 * dt
			# angekommen: Gadget klauen und vorbei
			if to.length() < 5.5:
				k.magnet = 0.0
				k.boost = maxf(k.boost, 0.8)
				if tg.item != "" and tg.roll <= 0.0 and k.item == "":
					k.item = tg.item
					k.item_n = tg.item_n
					k.item_max = tg.item_max
					tg.item = ""
					tg.item_n = 0
					say(k, "Gadget von %s geklaut!" % tg.nick, 1.6)
					say(tg, "%s hat dein Gadget geklaut!" % k.nick, 1.6)
				else:
					say(k, "Vorbeigezogen!", 1.0)
	k.py = k.pos.y
	k.pos += k.vel * dt
	# Schräglaufwinkel (für die Optik: Heck schwenkt aus)
	k.slip = ad(k.a, k.vel.angle()) if k.vel.length() > 3.0 else 0.0
	_vertical(k, dt)
	if state == "race" and not k.done:
		k.fuel = maxf(0.0, k.fuel - fr * k.vs["fuel"] * (0.25 + 0.75 * th) * (0.35 if k.path.is_pit else 1.0) * dt)
		if k.fuel <= 0.0 and absf(k.sp) < 0.8:
			k.strand = STRAND_TIME
			k.box_why = "leer"
			if OS.get_environment("DBG") != "": print("%s LEER t=%.1f s=%.0f lap=%d stops=%d mode=%s fl=%.1f dmg=%.0f path=%s" % [k.nick, t, k.s, k.lap, k.stops, k.mode, k.fuel_lap, k.dmg, k.path.kind])
			say(k, "Tank leer! 5 Sekunden Strafe", 2.0)
			if k == me:
				Game.rumble(0.3, 0.6, 0.4)
	if k.shield > 0.0:
		k.shield -= dt
	if k.mag_fx > 0.0:
		k.mag_fx -= dt


## Flut: Wasserstand je Runde des Führenden (water levels), sanft über FLOOD_TIME
func _flood_upd(dt: float) -> void:
	if flood.is_empty():
		for r in T.water_regions.size():
			var lv: Array = T.water_regions[r]["levels"]
			var y0: float = float(lv[0]) if not lv.is_empty() else float(T.water_regions[r]["y"])
			flood.append({"cur": y0, "target": y0, "rate": 0.0})
	var lead := 0
	for k in karts:
		lead = maxi(lead, k.lap)
	if lead != flood_lap:
		flood_lap = lead
		for r in flood.size():
			var lv: Array = T.water_regions[r]["levels"]
			if lv.is_empty():
				continue
			var y: float = float(lv[clampi(lead - 1, 0, lv.size() - 1)])
			if absf(y - flood[r]["target"]) > 0.01:
				flood[r]["target"] = y
				flood[r]["rate"] = absf(y - flood[r]["cur"]) / FLOOD_TIME
				_scenery_water(r, y, FLOOD_TIME)
				for k in karts:
					if k == me:
						var first: bool = float(T.water_regions[r]["levels"][0]) >= flood[r]["cur"] - 0.01
						say(k, ("Die Flut kommt!" if first else "Die Flut steigt weiter!") if y > flood[r]["cur"] else "Das Wasser geht zurück", 2.0)
	for r in flood.size():
		var f: Dictionary = flood[r]
		if f["cur"] != f["target"]:
			f["cur"] = move_toward(f["cur"], f["target"], f["rate"] * dt)
			T.set_water_level(r, f["cur"])


func _scenery_water(r: int, y: float, dur: float) -> void:
	Scenery.set_water(self, r, y, dur)


## Senkrechte Bewegung: Boden (Strecke + Sprungschanze), Absprung an Kanten, Flugparabel, Landung
func _vertical(k: Kart, dt: float) -> void:
	var gnd := k.path.height_at(k.pos, k.ti) + k.path.jump_h(k.bs, k.lat)
	if k.hop:
		k.hv -= GRAV * dt
		k.hy += k.hv * dt
		k.air_t += dt
		if k.hy <= gnd:
			_land(k, gnd)
		return
	var v := (gnd - k.hy) / dt
	# Boden fällt schneller weg, als die Schwerkraft das Auto nach unten zieht (Schanzenkante, Kuppe): abheben
	if k.gv - v > 3.0 and k.gv > 1.2 and absf(k.sp) > 8.0 and k.gv < absf(k.sp) * 0.5:
		k.hop = true
		k.hv = minf(k.gv, 9.0)   # nie höher als eine Schanze hergibt
		k.air_t = 0.0
		k.jumps += 1
		k.drift = false
		k.hy += k.hv * dt
		return
	# Sprünge im Boden (Pfadwechsel, Brücken, Rampenkante) zählen nicht als Steiggeschwindigkeit
	k.gv = v if absf(v) < minf(14.0, absf(k.sp) * 0.5 + 1.0) else 0.0
	k.hy = gnd


func _land(k: Kart, gnd: float) -> void:
	k.hop = false
	var fall_v := -k.hv
	k.hv = 0.0
	k.gv = 0.0
	k.hy = gnd
	if k.air_t > 0.3:
		burst(k.pos, gnd + 0.2, Color("e8dcc0"), 10 + int(k.air_t * 12.0))
		if sfx:
			sfx.impact(k, clampf(fall_v * 0.6, 1.0, 8.0))
		if k == me:
			Game.rumble(0.5, 0.35, 0.18)
	# sauber gelandet (gerade ausgerichtet, nach ordentlichem Sprung): kleiner Landeboost
	var along := absf(ad(k.a, k.vel.angle())) < 0.35
	if k.air_t > 0.55 and along and k.spin <= 0.0:
		k.boost = maxf(k.boost, 0.6)
		say(k, "Sauber gelandet!", 0.9)
	k.air_t = 0.0
	k.sp = k.vel.dot(Vector2(cos(k.a), sin(k.a)))


func _kart_ahead(k: Kart, maxd: float) -> Kart:
	var best: Kart = null
	var bd := maxd
	for q in karts:
		if q == k or q.done:
			continue
		var d := fposmod(q.s - k.s, T.L)
		if d > 1.0 and d < bd:
			bd = d
			best = q
	return best


func respawn_in_box(k: Kart) -> void:
	# Zurück in die Box: vollgetankt, repariert, zählt als Pflichtstopp. Kein Boost.
	k.strands += 1
	var pit := T.pit
	if box_s > T.L * 0.5:
		# Box liegt vor der Ziellinie: Runde wird wiederholt
		if k.s < box_s:
			k.lap -= 1
			k.skip_time = true
		k.cp = true
	else:
		# Box liegt hinter der Ziellinie: zurück an den Rundenanfang
		if k.s > box_s:
			k.skip_time = true
		k.cp = false
	k.path = pit
	k.ti = pit.idx_at(T.pit_box_s)
	k.bs = T.pit_box_s
	k.pos = T.box_spot
	k.py = k.pos.y
	k.a = pit.TA[k.ti]
	k.vel = Vector2.ZERO
	k.sp = 0.0
	k.fuel = 100.0
	k.fuel_line = -1.0
	k.dmg = 0.0
	k.stops += 1
	k.s = box_s
	k.ghost = 2.0
	k.serviced = true
	k.in_pit = true
	k.pit_lap = k.lap
	k.mode = "pit"
	k.route = pit
	_ground(k)
	say(k, "Neu in der Box: vollgetankt und repariert", 1.6)


func respawn_on_track(k: Kart) -> void:
	var pth := k.path
	var i := k.ti
	var guard := 0
	while pth.GAP[i] and guard < pth.N:
		i = (i + 1) % pth.N   # in der Schlucht: hinter der Landung neu starten
		guard += 1
	k.ti = i
	k.bs = pth.SS[i]
	k.s = pth.main_s(k.bs)
	k.pos = pth.P[i]
	k.py = k.pos.y
	k.a = pth.TA[i]
	k.vel = Vector2.ZERO
	k.sp = 0.0
	k.spin = 0.0
	k.drift = false
	k.ghost = 1.5
	_ground(k)
	say(k, "Zurück auf der Strecke", 1.2)


func _ground(k: Kart) -> void:
	k.hop = false
	k.hv = 0.0
	k.gv = 0.0
	k.air_t = 0.0
	k.hy = k.path.height_at(k.pos, k.ti)
	k.phy = k.hy


func wall_hit(k: Kart, vn: float) -> void:
	k.sp *= 0.72
	var d := maxf(0.0, vn - 10.5) * 0.4
	if d > 0.0:
		bump_hit(k, d, 0.0)
		burst(k.pos, k.y + 0.6, Color("ffd27a"), 8)


func hit(k: Kart, d: float, spin: float, knock: Vector2 = Vector2.ZERO) -> void:
	if k.shield > 0.0:
		k.shield = 0.0
		say(k, "Schild hat gehalten!")
		return
	if gad.blocks(k, knock):
		return
	d *= gad.dmg_scale(k)
	var w: float = k.vs.get("weight", 1.0)
	if k.ai and k != me:
		d *= [1.0, 0.8, 0.65, 0.5][clampi(Game.difficulty, 0, 3)]   # stärkere Bots stecken mehr weg
	k.dmg = minf(100.0, k.dmg + d / w)
	if sfx:
		sfx.impact(k, d)
	k.vel += knock / w
	if not _bump and d > 0.0:
		k.ghits += 1   # Herausforderungen: von Gadget getroffen (Wand, Kollision, Hindernis zählen nicht)
	k.drift = false
	if spin > 0.0:
		k.spin = spin
		k.spin_dir = -1.0 if rng.randf() < 0.5 else 1.0
	if k == me:
		Game.rumble(0.5, 0.9, 0.25)
		say(k, "Treffer! Schaden +%d" % roundi(d))


func say(k: Kart, m: String, dur: float = 1.6) -> void:
	if OS.get_environment("GADLOG") == "2":
		print("SAY t=%.1f %s: %s" % [t, k.nick, m])
	if k == me:
		k.msg = m
		k.msg_t = dur


## Boxengasse für diesen Kart gesperrt? (letzte Runde)
func pit_closed(k: Kart) -> bool:
	return k.lap >= laps and not k.done


## Wechsel zwischen Hauptlinie und Abzweigung/Boxengasse an den Enden der Abzweigung
func _switch_path(k: Kart) -> void:
	var cur := k.path
	var cd: float = k.pos.distance_to(cur.P[k.ti])
	var best: Track = null
	var bi := 0
	var bd := cd - 0.3
	if cur == T:
		for b in T.branches:
			_try_join(k, b, bd)
		if T.pit != null and not pit_closed(k):
			_try_join(k, T.pit, bd)
		if k.route_join != null:
			best = k.route_join
			bi = k.route_join_i
			k.route_join = null
	else:
		var u: float = cur.SS[k.ti]
		# gewollt eingefahren: nicht zurückspringen (außer das Auto ist klar neben der schmalen Abkürzung)
		var wanted := cur == k.route and u < cur.join and cd < cur.hw + 1.5
		if (u < cur.join or u > cur.L - cur.join) and not wanted:
			var nr := T.nearest(k.pos, T.idx_at(cur.main_s(u)))
			var same_h: bool = k.hop or absf(T.height_at(k.pos, nr[0]) - k.hy) < 2.5
			if nr[1] < bd and same_h:
				best = T
				bi = nr[0]
			elif not same_h and u < cur.join and cur.is_branch:
				k.route = cur   # schon oben auf der Abkürzung: dann auch weiterfahren
		# klar auf der Abkürzung (nicht mehr auf der Hauptstraße): dann auch ihr folgen
		if best == null and cur.is_branch and not cur.is_pit and k.route != cur and not _on_main_road(k, cur):
			k.route = cur

	if best != null:
		if OS.get_environment("DBG") != "": print("%s wechsel %s -> %s t=%.1f s=%.0f mode=%s" % [k.nick, cur.kind, best.kind, t, k.s, k.mode])
		if best.is_pit and not cur.is_pit:
			k.pit_lap = k.lap
		if best.is_branch and not best.is_pit and best != cur:
			k.branches += 1
		k.path = best
		k.ti = bi


## Abkürzung an Ein- oder Ausfahrt, das Auto steht aber noch auf der Hauptstrecke: keine Wand
## der Abkürzung, damit man ohne Hängenbleiben auf der normalen Strecke weiterfahren kann
func _on_main_road(k: Kart, pth: Track) -> bool:
	if not pth.is_branch or pth.is_pit:
		return false
	var u: float = pth.SS[k.ti]
	if u > pth.join and u < pth.L - pth.join:
		return false
	var nr := T.nearest(k.pos, T.idx_at(pth.main_s(u)))
	return nr[1] < Track.HW + 1.0 and absf(T.height_at(k.pos, nr[0]) - k.hy) < 2.5


## Schmale Schanze: seitlich ist sie eine feste Kante. Wer neben der Rampe fährt, schrammt
## daran entlang statt halb durch die Rampe zu fahren (nur der Anfang ist flach genug zum Auffahren).
func _ramp_sides(k: Kart, pth: Track, nrm: Vector2, dt: float) -> void:
	if k.hop or pth.jumps.is_empty():
		return
	for j in pth.jumps:
		var w: float = float(j["w"])
		if w >= 2.0 * Track.HW:
			continue
		var u := fposmod(k.bs - float(j["s0"]), pth.L) if pth.closed else k.bs - float(j["s0"])
		var ln: float = j["s1"] - j["s0"]
		if u < 0.0 or u > ln:
			continue
		var rh: float = float(j["h"]) * u / ln
		if rh < 0.45:
			continue
		var dl: float = k.lat - float(j["lat"])
		var half := w * 0.5
		if absf(dl) <= half:
			continue   # Mitte auf der Rampe: fährt oben
		var need := half + 1.05
		if absf(dl) < need:
			var sg := signf(dl)
			k.pos += nrm * sg * (need - absf(dl))
			k.lat = float(j["lat"]) + sg * need
			var vn := k.vel.dot(-nrm * sg)
			if vn > 0.0:
				k.vel += nrm * sg * vn * 1.2
				if vn > 4.0:
					wall_hit(k, vn)


func _try_join(k: Kart, b: Track, bd: float) -> void:
	# nur in der Nähe von Anfang oder Ende der Abzweigung
	var d0 := fposmod(k.s - b.s0, T.L)
	var d1 := fposmod(b.s1 - k.s, T.L)
	var near0 := d0 < b.join or d0 > T.L - 8.0
	var near1 := d1 < b.join or d1 > T.L - 8.0
	if not near0 and not near1:
		return
	var guess := 0 if near0 else b.N - 1
	var nr := b.nearest(k.pos, guess)
	var u: float = b.SS[nr[0]]
	if u > b.join and u < b.L - b.join:
		return
	if near1 and not near0 and u > b.L * 0.5:
		return   # am Ende einer Abzweigung nicht auf sie wechseln (sonst Hin und Her an der Mündung)
	# übereinander liegende Wege (Dach über dem Tunnel): nur auf gleicher Höhe wechseln
	if not k.hop and absf(b.height_at(k.pos, nr[0]) - k.hy) > 2.5:
		return
	# steile Rampe: von der Hauptstrecke nicht durch die Böschung (Edges._step_solids) hinaufspringen;
	# wer an der Gabelung schon innerhalb der Wand ist, kommt hoch und bleibt nicht darunter stecken
	if near0 and not k.hop and not b.is_pit and Edges.steile_rampe(T) and b.height_at(k.pos, nr[0]) - k.hy > 1.1:
		if absf((k.pos - b.P[nr[0]]).dot(b.normal_at(nr[0]))) > b.hw + 0.8:
			return
	# gewollte Abzweigung (Boxengasse, Abkürzung) bevorzugen, damit Gedränge die Einfahrt nicht verhindert
	var lim := (bd + (2.5 if k.route == b else 0.0)) if k.route_join == null else k.route_join_d
	if nr[1] < lim:
		k.route_join = b
		k.route_join_i = nr[0]
		k.route_join_d = nr[1]


const OUT_D := Track.HW + 9.0   # so weit ins Gras, dann zurück
const OUT_T := 2.5


## Festen Körper anmelden (Grafik-Thread): Mitte c (x,z), Längsrichtung f (normiert), halbe Länge hl
## entlang f, halbe Breite hw quer, Höhe y0..y1. breakable = umfahrbar (Laterne, Schild): dann
## kippt node um (node.knock(dir) falls vorhanden, sonst einfache Kippbewegung) und der Kart wird nur gebremst.
func add_solid(c: Vector2, f: Vector2, hl: float, hw: float, y0: float = -50.0, y1: float = 50.0, breakable: bool = false, node: Node3D = null) -> void:
	var fn := f.normalized() if f.length() > 0.001 else Vector2.RIGHT
	var sd := {"c": c, "f": fn, "n": Vector2(-fn.y, fn.x), "hl": hl, "hw": hw, "y0": y0, "y1": y1,
		"brk": breakable, "node": node, "gone": false}
	var idx := solids.size()
	solids.append(sd)
	var r := sqrt(hl * hl + hw * hw) + 1.5
	var gx0 := floori((c.x - r) / SOLID_CELL)
	var gx1 := floori((c.x + r) / SOLID_CELL)
	var gz0 := floori((c.y - r) / SOLID_CELL)
	var gz1 := floori((c.y + r) / SOLID_CELL)
	for gx in range(gx0, gx1 + 1):
		for gz in range(gz0, gz1 + 1):
			var key := Vector2i(gx, gz)
			if not solid_grid.has(key):
				solid_grid[key] = []
			solid_grid[key].append(idx)


## Kart gegen feste Körper (Kart als Kreis mit Radius aus halber Breite/Länge je nach Winkel)
func _solids_hit(k: Kart) -> void:
	if solids.is_empty() or k.in_warp:
		return
	var key := Vector2i(floori(k.pos.x / SOLID_CELL), floori(k.pos.y / SOLID_CELL))
	if not solid_grid.has(key):
		return
	for idx: int in solid_grid[key]:
		var sd: Dictionary = solids[idx]
		if sd["gone"]:
			continue
		if k.hy > float(sd["y1"]) or k.hy + 1.4 < float(sd["y0"]):
			continue
		if sd.get("oben") == k.path:
			continue
		var d: Vector2 = k.pos - sd["c"]
		var f: Vector2 = sd["f"]
		var n: Vector2 = sd["n"]
		var ax := d.dot(f)
		var ay := d.dot(n)
		var hl: float = float(sd["hl"]) + 1.25
		var hw: float = float(sd["hw"]) + 1.25
		if absf(ax) >= hl or absf(ay) >= hw:
			continue
		var px := hl - absf(ax)
		var py := hw - absf(ay)
		var nn: Vector2 = f * signf(ax) if px < py else n * signf(ay)
		var vn := k.vel.dot(nn)
		if sd["brk"]:
			if phase == "quali" and not k.human:
				continue   # unsichtbare Quali-Bots werfen nichts um
			sd["gone"] = true
			k.sp *= 0.8
			k.vel *= 0.8
			var dir3 := Vector3(k.vel.x, 0, k.vel.y).normalized()
			knock_solid(idx, dir3)
			if net_host:
				fx_out.append([3, idx, dir3.x, dir3.z])
			if k == me:
				Game.rumble(0.2, 0.4, 0.15)
			continue
		k.pos += nn * minf(px, py)
		if vn < 0.0:
			k.vel -= nn * vn * 1.3
			wall_hit(k, -vn)


## Sperre (Poller) gilt nur in der Sperr-Runde des jeweiligen Karts
func block_on(b: Dictionary, k: Kart) -> bool:
	return not b["sperre"] or clampi(k.lap, 1, laps) == sperr_lap


## Sperrt dieser Abzweig für den Kart gerade (Pollerreihe in seiner Runde)?
func branch_closed(br: Track, k: Kart) -> bool:
	for b: Dictionary in br.blocks:
		if b["sperre"] and block_on(b, k):
			return true
	return false


## Feste Hindernisse auf Abzweigen (Kisten, Fässer): wie eine kurze Wand, Sprung drüber geht
func _blocks_hit(k: Kart, pth: Track) -> void:
	var u: float = pth.SS[k.ti]
	for b: Dictionary in pth.blocks:
		if absf(u - float(b["s"])) > 8.0 or not block_on(b, k):
			continue
		if (k.hop or air(k)) and k.hy - float(b["h"]) > 1.3:
			continue
		var d: Vector2 = k.pos - b["c"]
		var f: Vector2 = b["f"]
		var n: Vector2 = b["n"]
		var ax := d.dot(f)
		var ay := d.dot(n)
		var hx: float = float(b["len"]) * 0.5 + R * 0.75
		var hy: float = float(b["w"]) * 0.5 + R * 0.75
		if absf(ax) >= hx or absf(ay) >= hy:
			continue
		var px := hx - absf(ax)
		var py := hy - absf(ay)
		var nn: Vector2 = f * signf(ax) if px < py else n * signf(ay)
		k.pos += nn * minf(px, py)
		var vn := k.vel.dot(nn)
		if vn < 0.0:
			k.vel -= nn * vn * 1.3
			wall_hit(k, -vn)
			if OS.get_environment("DBG") != "": print("%s BLOCK u=%.0f vn=%.1f lat=%.1f" % [k.nick, u, vn, k.lat])
			if k == me and -vn > 6.0:
				say(k, "Kisten im Weg!", 1.0)


func track_upd(k: Kart, dt: float) -> void:
	var pth := k.path
	var nr := pth.nearest(k.pos, k.ti)
	k.ti = nr[0]
	if k.fly < 0.0 and k.fall <= 0.0:
		k.route_join = null
		k.route_join_d = 1e9
		_switch_path(k)
	pth = k.path
	var i := k.ti
	var p := pth.P[i]
	var nrm := pth.normal_at(i)
	var lat := (k.pos - p).dot(nrm)
	k.lat = lat
	var d := absf(lat)
	var wall: float = pth.WR[i] if lat > 0.0 else pth.WL[i]
	var fall_d: float = pth.FR[i] if lat > 0.0 else pth.FL[i]
	k.off = d > (Track.PIT_HW + 0.3 if pth.is_pit else pth.hw)
	if k.fly >= 0.0 or k.rail > 0.0:
		_laps(k, i, p)
		return
	if ((fall_d > 0.0 and d > fall_d) or pth.GAP[i]) and k.fall <= 0.0 and not k.hop and (k.ghost <= 0.0 or pth.GAP[i]):
		k.fall = 1.3
		k.falls += 1
		if OS.get_environment("DBG") != "": print("%s STURZ t=%.1f s=%.0f sp=%.1f gap=%s lat=%.1f hop=%s jumps=%d" % [k.nick, t, k.s, k.sp, pth.GAP[i], lat, k.hop, k.jumps])
		k.drift = false
		if not pth.GAP[i]:
			k.vel = nrm * signf(lat) * maxf(4.0, k.vel.length() * 0.5)
		say(k, "Runtergefallen!", 1.3)
		if k == me:
			Game.rumble(0.4, 0.8, 0.3)
		return
	if k.fall > 0.0:
		return
	# Neben der Strecke ohne Wand: nach ein paar Metern zurücksetzen (ohne Schaden)
	var btype: String = pth.BR[i] if lat > 0.0 else pth.BL[i]
	# Strand: bis zum Zaun frei befahrbar (Zaun = Wand), gleich schnell wie auf dem Sand
	k.off_soft = k.off and btype == "strand" and not pth.is_pit
	var open_side := wall <= 0.0 or (wall > OUT_D and btype != "strand") or btype == "feld" or btype == "kai"
	if open_side and not pth.is_pit and not k.hop and d > pth.hw + 1.5 and not _on_main_road(k, pth):
		k.out_t += dt
		if d > OUT_D or k.out_t > OUT_T:
			k.out_t = 0.0
			respawn_on_track(k)
			if k == me:
				Game.rumble(0.2, 0.3, 0.2)
			return
	else:
		k.out_t = 0.0
	# Wand: Autoecken berücksichtigen (schräg zur Wand ragt das Heck weiter raus),
	# sonst steckt das Auto optisch in Mauer/Bande und bleibt hängen
	var da_w := ad(k.a, pth.TA[i])
	var ext := minf(1.05 * absf(cos(da_w)) + 2.0 * absf(sin(da_w)), 2.0) + 0.1
	if wall > 0.0 and d > wall - ext and not _on_main_road(k, pth):
		var n := nrm * signf(lat)
		k.pos = p + nrm * lat / d * (wall - ext) + (k.pos - p - nrm * lat)
		var vn := k.vel.dot(n)
		if vn > 0.0:
			k.vel -= n * vn * 1.3
			wall_hit(k, vn)
	_ramp_sides(k, pth, nrm, dt)
	if not pth.blocks.is_empty():
		_blocks_hit(k, pth)
	_solids_hit(k)
	# Boxenstopp
	var was := k.in_pit
	var u: float = pth.SS[i]
	k.in_pit = pth.is_pit and u > Track.PIT_RAMP * 0.6 and u < pth.L - Track.PIT_RAMP * 0.6
	if k.in_pit:
		var in_box := absf(u - T.pit_box_s) < 6.0
		var closed := k.pit_lap >= laps
		if in_box and closed and not k.done:
			say(k, "Letzte Runde: Box geschlossen", 0.5)
		elif in_box and not k.serviced and k.box_pass and state == "race" and k.lap >= 1 and not k.done:
			# Box-Pass: durchfahren, trotzdem voll getankt und repariert
			k.fuel = 100.0
			k.fuel_line = -1.0
			k.dmg = 0.0
			k.hold = false
			k.serviced = true
			k.stops += 1
			k.pit_t = -1.0
			k.box_pass = false
			k.dbl = false
			burst(k.pos, k.y + 1.0, Color("5fe0a0"), 24)
			say(k, "Box-Pass: durchgewunken!", 1.4)
		elif in_box and not k.serviced and state == "race" and k.lap >= 1 and not k.done and (k.hold or absf(k.sp) < 2.6):
			if not k.hold:
				k.hold = true
				k.pit_t = 0.0
			k.pit_t += dt
			k.fuel = minf(100.0, k.fuel + 55.0 * dt)
			k.fuel_line = -1.0
			k.dmg = maxf(0.0, k.dmg - 60.0 * dt)
			say(k, "Service läuft …", 0.3)
			if k.pit_t > 0.5 and k.fuel >= 100.0 and k.dmg <= 0.0:
				k.hold = false
				k.serviced = true
				k.stops += 1
				k.pit_t = -1.0
				k.dbl = false   # Doppelbox gilt bis zur nächsten Box
				say(k, "Fertig! Raus mit Boost")
		elif in_box and not k.serviced and k.lap >= 1 and not k.done:
			say(k, "Anhalten zum Tanken", 0.3)
	if was and not k.in_pit:
		k.hold = false
		if not k.serviced and OS.get_environment("DBG") != "": print("%s BOX OHNE SERVICE t=%.1f lap=%d pit_lap=%d mode=%s sp=%.1f" % [k.nick, t, k.lap, k.pit_lap, k.mode, k.sp])
		if k.serviced:
			if k.pit_t < 0.0:
				k.boost = 1.5
				say(k, "Boost!", 1.0)
			k.serviced = false
			k.pit_t = 0.0
	var ps := _laps(k, i, p)
	# Kanone: beim Überfahren der Abschusslinie geht's in die Luft
	if state == "race" and k.fall <= 0.0 and pth == T:
		for c in T.cannons.size():
			var c0: float = T.cannons[c][2]
			if ps < c0 and k.s >= c0 and k.s - ps < 20.0:
				start_flight(k, c)
				break


## Aufholen (08.12.): Bots hinter dem führenden Menschen werden je nach Abstand und
## Schwierigkeit etwas schneller, Bots vorne fahren normal. So bleibt das Feld dran.
func _rubber_band() -> void:
	var lead: Kart = null
	for q in karts:
		if (q == me or not q.ai) and (lead == null or _prog(q) > _prog(lead)):
			lead = q
	var maxb: float = [0.0, 0.05, 0.09, 0.13][clampi(Game.difficulty, 0, 3)]
	if OS.get_environment("NORB") != "":
		maxb = 0.0
	for k in karts:
		if k == me or not k.ai or lead == null or state != "race" or k.done:
			k.rb = 1.0
			continue
		var gap := _prog(lead) - _prog(k)   # Meter hinter dem Spieler
		var u := clampf((gap - 15.0) / 160.0, 0.0, 1.0)
		var want := 1.0 + maxb * 0.4 * u
		k.rb = move_toward(k.rb, want, 0.02 / 120.0 * 60.0)
		# weit hinten: regelmäßig ein kleiner Turbo auf geraden Stücken (wie Windschatten/Mini-Turbo)
		k.rb_t -= 1.0 / 120.0
		if u > 0.0 and maxb > 0.0 and k.rb_t <= 0.0 and k.boost <= 0.0 and k.sp > 15.0 and not k.hop and absf(k.steer) < 0.25:
			k.boost = 0.7
			k.rb_t = lerpf(9.0, 2.5, u) * (0.13 / maxb)


func _prog(k: Kart) -> float:
	return k.lap * T.L + k.s


## Streckenposition und Rundenzählung. Gibt die vorige Hauptlinien-Position zurück.
func _laps(k: Kart, i: int, p: Vector2) -> float:
	var pth := k.path
	var ta := pth.TA[i]
	var along := (k.pos - p).dot(Vector2(cos(ta), sin(ta)))
	k.bs = clampf(pth.SS[i] + along, 0.0, pth.L) if not pth.closed else fposmod(pth.SS[i] + along, pth.L)
	var s := pth.main_s(k.bs)
	var ps := k.s
	k.s = s
	if ps > T.L * 0.75 and s < T.L * 0.25:
		if k.cp:
			k.lap += 1
			k.cp = false
			lap_done(k)
	elif ps < T.L * 0.25 and s > T.L * 0.75:
		k.lap -= 1
		k.cp = true
	if s > T.L * 0.4 and s < T.L * 0.6:
		k.cp = true
	return ps


func lap_done(k: Kart) -> void:
	if k.fuel_line > 0.0 and k.fuel_line > k.fuel + 3.0:
		k.fuel_lap = maxf(k.fuel_lap, k.fuel_line - k.fuel)
	k.fuel_line = k.fuel
	if phase == "quali":
		_quali_lap(k)
		return
	if k.lap >= 2 and not k.skip_time:
		k.last = t - k.lap_start
		if k.best < 0.0 or k.last < k.best:
			k.best = k.last
	if OS.get_environment("LAPLOG") != "":
		print("LAP %s lap=%d t=%.1f last=%.2f stops=%d dmg=%.0f" % [k.nick if k != me else "Du", k.lap - 1, t, t - k.lap_start, k.stops, k.dmg])
	k.skip_time = false
	k.lap_start = t
	if k.lap > laps and not k.done:
		k.done = true
		fin += 1
		k.place = fin
		k.penalty = MISSED_STOP_PENALTY * (stops_req - k.stops) if k.stops < stops_req and laps >= 2 else 0.0
		k.ftime = t + k.penalty
		k.item = ""
		k.item2 = ""
		k.bomb = 0.0
		if k.human and not online:
			var all_in := true
			for q in karts:
				if q.human and not q.done:
					all_in = false
			if all_in:
				res_t = 2.5
		if k.human and (k == me or not online):
			# 10.12. (Dennis): Feuerwerk bei der Zieleinfahrt auf jeder Strecke (Effekt baut der Grafik-Thread)
			var fx: Script = load("res://scripts/warpfx.gd")
			if fx != null and fx.has_script_method("finish_fireworks"):
				fx.call("finish_fireworks", self, k)
			if Game.is_time_trial() and k == me:
				var prev: float = Game.best_times.get(track_id, -1.0)
				record = prev < 0.0 or k.ftime < prev
				if record:
					Game.best_times[track_id] = k.ftime
					Game.save_settings()
			say(k, "Ziel!" + ((" +%d s: Pflichtstopp fehlt" % int(k.penalty)) if k.penalty > 0.0 else ""), 3.0)
	elif k.lap == laps:
		say(k, "Letzte Runde! Box geschlossen", 2.2)
		if k == me and rank_order()[0] == me:
			led_last = true
	elif k.lap > 1:
		say(k, "Runde %d  ·  %s" % [k.lap, fmt(k.last)], 1.4)


## Halbe Fahrzeugmaße (Länge, Breite) für die Kollision: Autos ca. 4,4 × 2,0 m, Motorrad 2,2 × 0,8 m
func half_size(k: Kart) -> Vector2:
	return Vector2(1.1, 0.42) if Vehicles.LIST[k.veh]["type"] == "motorrad" else Vector2(2.2, 1.0)


## Überlappung zweier gedrehter Rechtecke (Trennachsen-Test). Gibt [Tiefe, Richtung A->B] zurück, Tiefe <= 0 = frei.
func obb_overlap(A: Kart, B: Kart) -> Array:
	var ha := half_size(A)
	var hb := half_size(B)
	var fa := Vector2(cos(A.a), sin(A.a))
	var fb := Vector2(cos(B.a), sin(B.a))
	var axes := [fa, Vector2(-fa.y, fa.x), fb, Vector2(-fb.y, fb.x)]
	var d := B.pos - A.pos
	var best := 1e9
	var bn := Vector2.ZERO
	for ax: Vector2 in axes:
		var ra := ha.x * absf(fa.dot(ax)) + ha.y * absf(Vector2(-fa.y, fa.x).dot(ax))
		var rb := hb.x * absf(fb.dot(ax)) + hb.y * absf(Vector2(-fb.y, fb.x).dot(ax))
		var dist := d.dot(ax)
		var o := ra + rb - absf(dist)
		if o <= 0.0:
			return [0.0, Vector2.ZERO]
		if o < best:
			best = o
			bn = ax * (1.0 if dist >= 0.0 else -1.0)
	return [best, bn]


func collide() -> void:
	for ai in karts.size():
		for bi in range(ai + 1, karts.size()):
			var A := karts[ai]
			var B := karts[bi]
			if gad.collide_pre(A, B):
				continue
			if A.ghost > 0.0 or B.ghost > 0.0 or A.strand > 0.0 or B.strand > 0.0 or air(A) or air(B):
				continue
			if A.pos.distance_squared_to(B.pos) > 36.0:
				continue
			# andere Ebene (Brücke über Straße): keine Berührung
			if absf(A.hy - B.hy) > 1.8:
				continue
			var ov_r := obb_overlap(A, B)
			var depth: float = ov_r[0]
			if depth > 0.0:
				var n: Vector2 = ov_r[1]
				var wa0: float = A.vs.get("weight", 1.0)
				var wb0: float = B.vs.get("weight", 1.0)
				# vollständig auseinanderschieben, schwerere Fahrzeuge bewegen sich weniger
				var sa := 0.0 if A.hold else wb0 / (wa0 + wb0)
				var sb := 0.0 if B.hold else wa0 / (wa0 + wb0)
				if sa + sb > 0.0:
					A.pos -= n * depth * sa / (sa + sb)
					B.pos += n * depth * sb / (sa + sb)
				var rv := (B.vel - A.vel).dot(n)
				if rv < 0.0:
					var im := -1.25 * rv / 2.0
					var wa: float = A.vs.get("weight", 1.0)
					var wb: float = B.vs.get("weight", 1.0)
					A.vel -= n * im * 2.0 * wb / (wa + wb)
					B.vel += n * im * 2.0 * wa / (wa + wb)
					A.sp = A.vel.dot(Vector2(cos(A.a), sin(A.a)))
					B.sp = B.vel.dot(Vector2(cos(B.a), sin(B.a)))
					var dm := maxf(0.0, -rv - 5.25) * 0.67
					# Bot gegen Bot: viel weniger Schaden und kein Dreher, sonst zerlegt sich
					# das Feld in Runde 1 selbst und der Spieler fährt allein davon (Test 08.12.)
					var bots_only: bool = A.ai and B.ai and A != me and B != me
					if bots_only:
						dm *= 0.25
					var fa := Vector2(cos(A.a), sin(A.a))
					var fb := Vector2(cos(B.a), sin(B.a))
					if bots_only:
						pass
					elif -rv > 6.0 and n.dot(fb) > 0.6 and B.spin <= 0.0:
						bump_hit(B, dm * 0.5, 0.55)
						say(B, "Von hinten gerammt!", 1.0)
						dm = 0.0
					elif -rv > 6.0 and (-n).dot(fa) > 0.6 and A.spin <= 0.0:
						bump_hit(A, dm * 0.5, 0.55)
						say(A, "Von hinten gerammt!", 1.0)
						dm = 0.0
					if dm > 0.0:
						bump_hit(A, dm, 0.0)
						bump_hit(B, dm, 0.0)
					if -rv > 5.25:
						burst((A.pos + B.pos) * 0.5, 0.7, Color("ffd27a"), 10)


# ---------- Gadgets ----------
var final_order: Array = []   # Online: Endstand vom Host (Kart-Indizes)

func rank_order() -> Array[Kart]:
	if not final_order.is_empty() and final_order.size() == karts.size():
		var fo: Array[Kart] = []
		for i in final_order:
			fo.append(karts[int(i)])
		return fo
	var arr: Array[Kart] = karts.duplicate()
	arr.sort_custom(func(a: Kart, b: Kart) -> bool:
		if a.elim != b.elim:
			return b.elim   # Turnier-Finale: Ausgeschiedene immer hinten
		if a.done and b.done:
			return a.ftime < b.ftime
		if a.done != b.done:
			return a.done
		return a.lap * T.L + a.s > b.lap * T.L + b.s)
	return arr


func roll_item(k: Kart) -> String:
	if OS.get_environment("NOITEMS") != "":
		return "kanister"   # nur Tests: harmloses Gadget
	var ord := rank_order()
	var n := ord.size()
	var idx := ord.find(k)
	var f := float(idx) / float(n - 1) if n > 1 else 0.5
	# f: 0 = Führender .. 1 = Letzter. Bisherige Gadgets (Schild, Haftmine, Schockwelle, Sprungfeder,
	# Geisterfahrt am 20.12. gestrichen), dazu die neuen aus scripts/gadgets.gd
	var w := {"rakete": 1.0 + 3.0 * f, "oel": 3.0 - 2.2 * f, "turbo": 1.0 + 2.0 * f, "turbo3": 0.2 + 2.3 * f,
		"reparatur": 0.2 + k.dmg / 30.0, "kanister": 0.2 + (2.5 if k.fuel < 35.0 else 0.0),
		"nagelband": 2.4 - 1.6 * f, "nebel": 1.6 - 0.6 * f, "magnet": 0.3 + 2.4 * f,
		"rakete3": 0.1 + 1.8 * f, "jagd": 2.2 * f * f}
	w.merge(gad.weights(k, idx, n, f))
	if idx == 0:
		w["jagd"] = 0.0   # der Erste bekommt nie eine Jagdrakete
	# Schutz-Gadgets nicht doppelt: solange aktiv oder schon in der Hand, gibt es sie nicht erneut
	var held := [k.item, k.item2]
	if k.heck or "heck" in held:
		w["heck"] = 0.0
	if k.mirror or "spiegel" in held:
		w["spiegel"] = 0.0
	if k.decoy or "koeder" in held:
		w["koeder"] = 0.0
	if k.dbl or "doppel" in held:
		w["doppel"] = 0.0
	if OS.get_environment("ITEM") != "":
		# Test: nur dieses Gadget (z. B. ITEM=komet) oder zufällig aus einer Liste (ITEM=rakete,spiegel)
		var only := OS.get_environment("ITEM").split(",")
		return only[rng.randi() % only.size()]
	var sum := 0.0
	for key in w:
		sum += w[key]
	var r := rng.randf() * sum
	for key in w:
		r -= w[key]
		if r <= 0.0:
			return key
	return "turbo"


func use_item(k: Kart) -> void:
	if k.item == "" or k.roll > 0.0 or k.rail > 0.0:
		return
	if k.emp > 0.0:
		say(k, "EMP: Gadgets gestört", 0.8)
		return
	if OS.get_environment("GADLOG") != "":
		print("GAD t=%.1f %s benutzt %s (Platz %d)" % [t, k.nick, k.item, rank_order().find(k) + 1])
	var g: int = gad.use(k)
	if g == 2:
		return
	if g == 1:
		_item_used(k)
		return
	var dir := Vector2(cos(k.a), sin(k.a))
	match k.item:
		"rakete":
			var sh := Shot.new()
			sh.nid = next_nid
			next_nid += 1
			if k.aim_back:
				sh.pos = k.pos - dir * 2.6
				sh.vel = -dir * 67.5 + k.vel * 0.3
			else:
				sh.pos = k.pos + dir * 2.4
				sh.vel = dir * 67.5 + k.vel * 0.3
			sh.o = k
			sh.ti = k.ti
			sh.path = k.path
			sh.node = make_shot_node()
			add_child(sh.node)
			shots.append(sh)
		"oel":
			var o := Oil.new()
			o.kind = k.item
			o.pos = k.pos - dir * 2.8
			o.y = k.path.height_at(o.pos, k.ti)
			o.nid = next_nid
			next_nid += 1
			if o.kind == "mine":
				o.arm = 0.6
				o.t = 30.0
			o.node = oil_node(o.kind, o.pos, o.y, o.a)
			add_child(o.node)
			oils.append(o)
		"turbo", "turbo3":
			k.boost = maxf(k.boost, 1.3 if k.item == "turbo" else 1.0)
			say(k, "Turbo!", 1.0)
		"reparatur":
			k.dmg = maxf(0.0, k.dmg - 40.0)
			burst(k.pos, k.y + 1.0, Color("6fe38a"), 18)
			say(k, "Repariert!", 1.0)
		"kanister":
			k.fuel = minf(100.0, k.fuel + 40.0)
			say(k, "Nachgetankt!", 1.0)
		"magnet":
			# sofort klauen: nächster mit Gadget vor dir, sonst nächster dahinter. Magnet ist danach weg.
			var mt := _magnet_victim(k)
			if mt == null:
				say(k, "Magnet: gerade hat niemand ein Gadget", 1.6)
			else:
				var got: String = mt.item
				k.item = got
				k.item_n = mt.item_n
				k.item_max = mt.item_max
				k.item_t = 0.0
				k.roll = 0.0
				mt.item = ""
				mt.item_n = 0
				_promote2(mt)
				k.magnet_tgt = mt
				k.mag_fx = 0.6
				say(k, "%s von %s geklaut!" % [ITEM_NAMES.get(ITEM_PACKS[got][0] if ITEM_PACKS.has(got) else got, got), mt.nick], 1.8)
				say(mt, "%s hat dir dein Gadget weggeschnappt!" % k.nick, 1.8)
				return
		"jagd":
			var lead: Kart = rank_order()[0]
			if lead == k:
				say(k, "Du führst schon, die Jagdrakete wartet", 1.2)
				return
			var js := Shot.new()
			js.nid = next_nid
			next_nid += 1
			js.kind = "jagd"
			js.tgt = lead
			js.o = k
			js.t = 25.0
			js.s = k.s + 3.0
			js.pos = k.pos + dir * 2.4
			js.path = T
			js.ti = T.idx_at(js.s)
			js.node = make_shot_node()
			add_child(js.node)
			shots.append(js)
			say(k, "Jagdrakete auf %s!" % lead.nick, 1.4)
			say(lead, "Achtung: Jagdrakete kommt!", 2.0)
		"nagelband", "nebel":
			var o2 := Oil.new()
			o2.kind = k.item
			o2.a = k.a
			o2.pos = k.pos - dir * (3.2 if k.item == "nagelband" else 6.0)
			o2.y = k.path.height_at(o2.pos, k.ti)
			o2.arm = 0.3
			o2.t = 25.0 if k.item == "nagelband" else 7.0
			o2.nid = next_nid
			next_nid += 1
			o2.node = oil_node(o2.kind, o2.pos, o2.y, o2.a)
			add_child(o2.node)
			oils.append(o2)
	_item_used(k)


## Gadget verbraucht: Packgröße runterzählen, bei Doppelbox rückt das zweite nach
func _item_used(k: Kart) -> void:
	k.item_n -= 1
	if k.item_n <= 0:
		k.item = ""
		_promote2(k)
	k.item_t = 0.0


func _promote2(k: Kart) -> void:
	if k.item == "" and k.item2 != "":
		k.item = k.item2
		k.item_n = k.item2_n
		k.item_max = k.item2_max
		k.item2 = ""
		k.item2_n = 0
		k.item_t = 0.0
		_leader_no_jagd(k)


## Der Führende bekommt keine Jagdrakete: wurde sie als Zweiter gezogen und man ist beim Aufdecken
## (Ende des Geschenk-Rads oder Nachrücken aus der Doppelbox) vorne, wird neu gezogen.
func _leader_no_jagd(k: Kart) -> void:
	if k.item != "jagd" or rank_order().find(k) != 0:
		return
	for i in 8:
		var got := roll_item(k)
		if got != "jagd":
			var pack: Array = ITEM_PACKS.get(got, [got, 1])
			k.item = pack[0]
			k.item_n = pack[1]
			k.item_max = pack[1]
			return
	k.item = "rakete"
	k.item_n = 1
	k.item_max = 1


func _update_shots(dt: float) -> void:
	for sh in shots:
		sh.t -= dt
		if sh.kind == "jagd":
			_jagd_step(sh, dt)
			continue
		if gad.shot_step(sh, dt):
			continue
		var va := sh.vel.angle()
		var tg: Kart = null
		var td := 32.0
		for k in karts:
			if k != sh.o and k.ghost <= 0.0:
				var d := k.pos.distance_to(sh.pos)
				if d < td and absf(ad((k.pos - sh.pos).angle(), va)) < 0.6:
					td = d
					tg = k
		if tg != null:
			var na := va + clampf(ad((tg.pos - sh.pos).angle(), va), -2.2 * dt, 2.2 * dt)
			sh.vel = Vector2.from_angle(na) * sh.vel.length()
		sh.pos += sh.vel * dt
		var nr := sh.path.nearest(sh.pos, sh.ti)
		sh.ti = nr[0]
		if nr[1] > Track.HW + 3.0:
			# evtl. auf einen anderen Pfad gewechselt (Abzweigung, Boxengasse)
			for pth in T.paths():
				var n2 := pth.nearest(sh.pos)
				if n2[1] < nr[1]:
					nr = n2
					sh.path = pth
			sh.ti = nr[0]
		var wl: float = sh.path.WR[sh.ti] if sh.path.lateral(sh.pos, sh.ti) > 0.0 else sh.path.WL[sh.ti]
		if nr[1] > (wl if wl > 0.0 else Track.FALL + 2.0) + 0.5:
			sh.t = 0.0
			burst(sh.pos, 0.8, Color("ff7a2f"), 12)
		for k in karts:
			if k != sh.o and sh.t > 0.0 and k.ghost <= 0.0 and not air(k) and k.pos.distance_to(sh.pos) < 2.0:
				if gad.intercept(sh, k):
					continue
				hit(k, 18.0, 0.9, sh.vel.normalized() * 7.0)
				if sh.o != null:
					sh.o.hits_dealt += 1
				sh.t = 0.0
				burst(sh.pos, 0.8, Color("ff7a2f"), 20)
	for idx in range(shots.size() - 1, -1, -1):
		if shots[idx].t <= 0.0:
			shots[idx].node.queue_free()
			shots.remove_at(idx)


var beams := {}

## Magnet: sichtbarer Strahl vom Kart zum Ziel
## Opfer für den Magnet: nächster mit fertigem Gadget vor dir (Streckenabstand), sonst nächster dahinter
func _magnet_victim(k: Kart) -> Kart:
	var best: Kart = null
	var bd := 1e9
	for pass_i in 2:
		for q in karts:
			if q == k or q.done or q.item == "" or q.roll > 0.0:
				continue
			var d := fposmod(q.s - k.s, T.L) if pass_i == 0 else fposmod(k.s - q.s, T.L)
			# vor dir = innerhalb einer halben Runde voraus (Rundenzahl zählt mit)
			var ahead := (q.lap * T.L + q.s) > (k.lap * T.L + k.s)
			if (pass_i == 0) != ahead:
				continue
			if d < bd:
				bd = d
				best = q
		if best != null:
			return best
	return null


func _magnet_beams() -> void:
	for k in karts:
		var on: bool = (k.magnet > 0.0 or k.mag_fx > 0.0) and k.magnet_tgt != null
		var b: MeshInstance3D = beams.get(k.i)
		if not on:
			if b != null:
				b.visible = false
			continue
		if b == null:
			var bm := BoxMesh.new()
			bm.size = Vector3(0.12, 0.12, 1.0)
			var m := mat(Color("ff6fae"), 0.2, 0.0, 3.0)
			b = mesh_inst(bm, m, Vector3.ZERO)
			add_child(b)
			beams[k.i] = b
		var a := Vector3(k.rpos.x, k.y + 0.9, k.rpos.y)
		var tg: Kart = k.magnet_tgt
		var c := Vector3(tg.rpos.x, tg.y + 0.9, tg.rpos.y)
		var len := a.distance_to(c)
		if len < 0.5:
			b.visible = false
			continue
		b.visible = true
		b.position = (a + c) * 0.5
		b.look_at(c, Vector3.UP)
		b.scale = Vector3(1.0 + 0.4 * sin(t * 30.0), 1.0, len)


## Jagdrakete: fliegt die Strecke entlang zum Führenden, die letzten Meter direkt auf ihn zu
func _jagd_step(sh: Shot, dt: float) -> void:
	var tg := sh.tgt
	if tg == null or tg.done or sh.t <= 0.0:
		sh.t = 0.0
		return
	var ds := fposmod(tg.s - sh.s, T.L)
	var old := sh.pos
	if sh.direct:
		# vom Spiegel zurückgeworfen: direkt auf den Absender zu
		var to2 := tg.pos - sh.pos
		sh.pos += to2.normalized() * minf(to2.length(), 82.0 * dt)
		sh.path = tg.path
		sh.ti = tg.ti
		sh.s = tg.s - 1.0
	elif ds > 22.0:
		sh.s += 82.0 * dt
		sh.path = T
		sh.ti = T.idx_at(sh.s)
		var want := T.point_at(sh.s)
		sh.pos = sh.pos.lerp(want, minf(1.0, 8.0 * dt)) if sh.pos.distance_to(want) < 30.0 else want
	else:
		var to := tg.pos - sh.pos
		var stepv := minf(to.length(), 82.0 * dt)
		sh.pos += to.normalized() * stepv
		sh.s = tg.s - 1.0
		sh.path = tg.path
		sh.ti = tg.ti
	sh.vel = (sh.pos - old) / maxf(dt, 0.001)
	if sh.pos.distance_to(tg.pos) < 2.4 and not air(tg):
		if gad.intercept(sh, tg):
			return
		hit(tg, 20.0, 1.3, sh.vel.normalized() * 6.0)
		if sh.o != null:
			sh.o.hits_dealt += 1
		say(tg, "Von der Jagdrakete erwischt!", 1.6)
		burst(sh.pos, tg.y + 0.8, Color("ff2f6d"), 30)
		sh.t = 0.0


# ---------- KI ----------
func ad(a: float, b: float) -> float:
	return wrapf(a - b, -PI, PI)


## Punkt und Richtung "look" Meter voraus auf der geplanten Route des Karts
func route_point(k: Kart, look: float) -> Array:
	var pth := k.path
	if pth == T:
		var b := k.route
		if b != null:
			var ds := fposmod(b.s0 - k.s, T.L)
			if ds < look and ds < T.L * 0.5:
				var u := look - ds
				if u <= b.L:
					return [b.point_at(u), b.TA[b.idx_at(u)], b]
				var s2 := b.s1 + (u - b.L)
				return [T.point_at(s2), T.TA[T.idx_at(s2)], T]
		var s := k.s + look
		return [T.point_at(s), T.TA[T.idx_at(s)], T]
	if pth != k.route and k.bs < pth.join:
		# nur zufällig in die Wechselzone geraten: der Hauptlinie folgen
		var s4 := k.s + look
		return [T.point_at(s4), T.TA[T.idx_at(s4)], T]
	var v := k.bs + look
	if v <= pth.L:
		return [pth.point_at(v), pth.TA[pth.idx_at(v)], pth]
	var s3 := pth.s1 + (v - pth.L)
	return [T.point_at(s3), T.TA[T.idx_at(s3)], T]


## Höchsttempo in einer Kurve mit Radius r (aus der Lenkphysik)
func corner_speed(r: float, hand: float) -> float:
	var w := TURN * hand
	return w * r / (1.0 + TURN_FALL * w * r / MAXSP)


func ai_in(k: Kart, dt: float) -> Dictionary:
	var o := {"st": 0.0, "th": 0.0, "br": 0.0, "use": false, "dr": false}
	var needs_stop := k.stops < stops_req and laps >= 2 and k.lap >= laps - stops_req + (k.stops if stops_req > 1 else 0)
	# Boxenstopp planen: kurz vor der Einfahrt entscheiden
	if T.pit != null and not k.path.is_pit and k.mode == "race" and not k.done and k.lap >= 1 and k.lap < laps:
		var de := fposmod(T.pit.s0 - k.s, T.L)
		var per_lap := k.fuel_lap if k.fuel_lap > 0.0 else 100.0 / laps_per_tank
		if de > 60.0 and de < 170.0 and (k.fuel < maxf(25.0, per_lap * 1.3 + 4.0) or k.dmg > 55.0 or needs_stop or (k.lap == laps - 1 and k.fuel < per_lap * 1.12 + 4.0)):
			k.mode = "pit"
			k.route = T.pit
			if OS.get_environment("DBG") != "": print("%s PIT-Plan t=%.1f s=%.0f fuel=%.0f lap=%d" % [k.nick, t, k.s, k.fuel, k.lap])
	if k.mode == "pit" and k.path == T and fposmod(T.pit.s0 - k.s, T.L) > T.L * 0.5 and fposmod(k.s - T.pit.s0, T.L) > 60.0:
		k.mode = "race"   # Einfahrt verpasst
		k.route = null
	if k.mode == "pit" and k.path != T and not k.path.is_pit and fposmod(T.pit.s0 - k.s, T.L) > 200.0:
		k.mode = "race"   # auf einem Abzweig, der nicht zur Box führt
	# Abzweigungen: rechtzeitig entscheiden
	if k.mode == "race" and k.path == T:
		for b in T.branches:
			var ds := fposmod(b.s0 - k.s, T.L)
			if ds < 150.0 and ds > 25.0 and k.route_for != b.s0:
				k.route_for = b.s0
				# gute Fahrer nehmen Abkürzungen öfter (Hardcore fast immer)
				var pr := 0.5 if b.kind == "alternativ" else clampf(0.15 + (k.skill - 0.9) * 4.5, 0.05, 0.92)
				k.route = b if rng.randf() < pr and not branch_closed(b, k) else null
				if k == me and Game.shot_when.begins_with("mark:"):
					# Test-Foto an einer Markierung: Abzweig aus dem Code erzwingen (oder meiden)
					var mp := Game.shot_when.split("-")
					var want := mp[4] if mp.size() > 4 else ""
					k.route = b if str(b.layout.get("name", "")).replace(" ", "") == want else null
	if k.path.is_pit and k.bs > k.path.L - k.path.join:
		k.mode = "race"
		k.route = null
	var tsp := MAXSP * k.skill * k.rb
	var hand: float = k.vs["handling"]
	# Kurven voraus: Tempo so wählen, dass man rechtzeitig bremst
	var sp_now := maxf(10.0, absf(k.sp))
	var a0: float = route_point(k, 2.0)[1]
	var prev_a := a0
	var curv := 0.0
	for n in range(1, 13):
		var d := n * 6.0
		var rp := route_point(k, d)
		var da := absf(ad(rp[1], prev_a))
		prev_a = rp[1]
		if da > 0.001:
			var r := 6.0 / da
			var vc := corner_speed(r, hand) * (1.08 if k.drift else 1.0) * (0.92 + 0.08 * k.skill) * (1.0 + 0.6 * maxf(0.0, k.skill - 1.0)) * k.rb
			var allow := sqrt(vc * vc + 2.0 * BRK * 0.55 * maxf(0.0, d - 6.0))
			tsp = minf(tsp, allow)
		if n <= 4:
			curv += da
	# Boxeneinfahrt: rechtzeitig auf die Boxenseite und abbremsen
	if k.mode == "pit" and k.path == T and T.pit != null:
		var de2 := fposmod(T.pit.s0 - k.s, T.L)
		if de2 < 170.0:
			k.lane = T.pit_side * 4.0
			tsp = minf(tsp, sqrt(22.0 * 22.0 + 2.0 * BRK * 0.5 * maxf(0.0, de2 - 10.0)))
	k.lane_wide = false
	if k.path == T and k.mode == "race":
		# Boost-Panels voraus ansteuern (im Treibsand Pflicht, sonst gute Fahrer gern)
		var on_sand := false
		for dd in [0.0, 15.0, 35.0]:
			if T.SURFI[T.idx_at(fposmod(k.s + dd, T.L))] == SAND_I:
				on_sand = true
		var loop_ahead := false
		for w2: Dictionary in T.warps:
			var dw := fposmod(float(w2["s0"]) - k.s, T.L)
			if str(w2["kind"]) == "loop" and dw < 110.0:
				loop_ahead = true   # vor dem Looping Panels Pflicht
		if on_sand or loop_ahead or k.skill > 0.97:
			var best := 1e9
			for q in T.pads.size():
				var dp := fposmod(T.SS[T.pad_idx[q]] - k.s, T.L)
				if dp > 3.0 and dp < (55.0 if on_sand else 35.0) and dp < best:
					best = dp
					k.lane = T.lateral(T.pads[q], T.pad_idx[q])
					k.lane_wide = true
		# Schanzen: über eine Lücke nur mit genug Tempo; Rampe nur teilweise breit -> draufzielen
		for j in T.jumps:
			var dj := fposmod(float(j["s0"]) - k.s, T.L)
			if dj < 90.0:
				var ln: float = j["s1"] - j["s0"]
				if float(j["gap"]) > 0.0:
					var need := sqrt((float(j["gap"]) + 6.0) * ln * GRAV / (2.0 * float(j["h"]))) + 2.0
					tsp = maxf(tsp, minf(need, MAXSP * k.vs["top"]))
				if float(j["w"]) < 2.0 * Track.HW and (k.route == null or k.route.is_pit):
					k.lane = float(j["lat"])
					k.lane_wide = true
		# Gabelung mit fester Kante mitten auf der Hauptstrecke (layout "bot_spuren": von, bis, Querlage
		# geradeaus, Querlage für den Abzweig): Bots halten rechtzeitig Abstand zur Kante
		for q: Array in T.layout.get("bot_spuren", []):
			if k.s > float(q[0]) and k.s < float(q[1]):
				k.lane = float(q[2]) if k.route == null or k.route.is_pit else float(q[3])
				k.lane_wide = true
	if k.path.is_branch and not k.path.blocks.is_empty():
		# Abkürzung mit Hindernissen: am nächsten Block vorbei auf die freie Seite
		var ub: float = k.path.SS[k.ti]
		for b: Dictionary in k.path.blocks:
			if b["sperre"]:
				continue
			var db: float = float(b["s"]) - ub
			if db > -4.0 and db < 30.0:
				var bl: float = b["lat"]
				k.lane = -bl   # gespiegelt: Mitte der freien Seite
				k.lane_wide = true
				if db < 18.0:
					tsp = minf(tsp, 29.0)
				break
	if obst != null:
		tsp = obst.ai_limit(k, tsp)
	if traffic != null:
		tsp = traffic.ai_limit(k, tsp)
	var look := 7.0 + sp_now * 0.32
	var tp := route_point(k, look)
	var tgt: Vector2 = tp[0]
	var tpath: Track = tp[2]
	if k.path == T and k.ti < T.WARP.size() and T.WARP[k.ti] >= 0:
		# Röhre: die Fahrbahn dreht sich weg -> Ziel um den kommenden Versatz vorhalten
		var wt: Dictionary = T.warps[T.WARP[k.ti]]
		if str(wt["kind"]) == "tube":
			var ut := (k.pos - (wt["p0"] as Vector2)).dot(wt["f"])
			var dsh := (Track.tube_roll(wt, ut + look) - Track.tube_roll(wt, ut)) * float(wt["rt"])
			tgt += (wt["n"] as Vector2) * dsh
	if not tpath.is_pit:
		var la: float = tp[1]
		var lw := 2.6 if tpath.WL[tpath.idx_at(0)] > 0.0 else 2.0
		if k.trap_go:
			lw = 8.2
		elif k.lane_wide:
			lw = 4.2
		tgt += Vector2(-sin(la), cos(la)) * clampf(k.lane, -lw, lw)
	if k.path.is_pit or (k.route != null and k.route.is_pit and tpath.is_pit):
		tsp = minf(tsp, PITLIM if k.in_pit or tpath.is_pit else tsp)
		if k.path.is_pit and not k.serviced and k.pit_lap < laps:
			var dbox := T.pit_box_s - k.bs
			if dbox > -5.5:
				tsp = minf(tsp, sqrt(2.0 * 7.0 * maxf(0.0, dbox - 0.8)))
				if dbox < 1.0:
					tsp = 0.0
	if k.path.is_pit:
		# in der Boxengasse nicht auf den Vordermann auffahren
		for o2 in karts:
			if o2 != k and o2.path == k.path:
				var gap: float = o2.bs - k.bs
				if gap > 0.0 and gap < 16.0:
					tsp = minf(tsp, maxf(0.0, (gap - 5.5) * 1.6))
	if k.done:
		tsp *= 0.6
	if rng.randf() < dt * 0.3:
		k.lane = clampf(k.lane + rng.randf_range(-2.0, 2.0), -3.5, 3.5)
	var da2 := ad((tgt - k.pos).angle(), k.a)
	o["st"] = clampf(da2 * 2.6, -1.0, 1.0)
	if k.sp < tsp:
		o["th"] = 1.0
	elif k.sp > tsp + (0.3 if k.path.is_pit else 1.5):
		o["br"] = clampf((k.sp - tsp) / 6.0, 0.4, 1.0)
	# Driften in engen Kurven (gibt Mini-Turbo)
	if curv > 0.9 and k.sp > 18.0 and k.skill > 0.96:
		o["dr"] = true
	# festgefahren? kurz zurücksetzen
	if state == "race" and not k.hold and k.sp < 1.9 and tsp > 3.0:
		k.stuck += dt
	else:
		k.stuck = 0.0
	if k.stuck > 1.5:
		k.rev = 0.9
		k.stuck = 0.0
	if k.rev > 0.0:
		k.rev -= dt
		o["th"] = 0.0
		o["br"] = 1.0
		o["st"] = -o["st"]
	if k.item != "" and not k.done and k.roll <= 0.0 and k.emp <= 0.0 and k.rail <= 0.0:
		k.item_t += dt
		match k.item:
			"reparatur":
				o["use"] = k.dmg > 30.0 or k.item_t > 12.0
			"kanister":
				o["use"] = k.fuel < 60.0 or k.item_t > 12.0
			"magnet":
				var tg := _magnet_victim(k)
				o["use"] = (tg != null and k.item_t > 1.0) or k.item_t > 15.0
			"nebel", "nagelband":
				for q in karts:
					if q != k and q.pos.distance_to(k.pos) < 26.0 and absf(ad((q.pos - k.pos).angle(), k.a)) > 2.4:
						o["use"] = true
				if k.item_t > 8.0:
					o["use"] = true
			"turbo", "turbo3":
				o["use"] = k.item_t > 1.0 and curv < 0.25 and tsp >= MAXSP * 0.9 and k.boost <= 0.0 and not k.in_pit
			"rakete":
				for q in karts:
					if q != k and q.pos.distance_to(k.pos) < 45.0 and absf(ad((q.pos - k.pos).angle(), k.a)) < 0.22:
						o["use"] = true
					elif q != k and k.skill > 0.95 and q.pos.distance_to(k.pos) < 30.0 and absf(ad((q.pos - k.pos).angle(), k.a)) > PI - 0.2:
						o["use"] = true
						o["back"] = true
				if k.item_t > 9.0:
					o["use"] = true
			"oel":
				for q in karts:
					if q != k and q.pos.distance_to(k.pos) < 23.0 and absf(ad((q.pos - k.pos).angle(), k.a)) > 2.4:
						o["use"] = true
				if k.item_t > 7.0:
					o["use"] = true
			_:
				o["use"] = gad.ai_use(k, curv)
	gad.ai_bomb_steer(k, o)
	return o


static func fmt(x: float) -> String:
	if x < 0.0:
		return "–"
	return "%d:%05.2f" % [int(x / 60.0), fmod(x, 60.0)]


# =====================================================================
#  Darstellung
# =====================================================================
func _process(delta: float) -> void:
	shot_frames += 1
	if Game.shot > 0.0 and _shot_t() >= Game.shot and shot_frames > 20:
		Game.shot = 0.0
		if OS.get_environment("DBG") != "":
			print("SHOT s=%.1f sp=%.1f warp=%s wroll=%.2f node=%s cam=%s fall=%.1f" % [me.s, me.sp, me.in_warp, me.wroll, me.node.global_position, cam.global_position, me.fall])
		get_viewport().get_texture().get_image().save_png(Game.shot_path)
		get_tree().quit()
	if sperr_lap > 0 and me != null:
		var on := clampi(me.lap, 1, laps) == sperr_lap
		for nd in sperr_nodes:
			nd.visible = on
		if on and sperr_said != me.lap and state == "race" and me.path == T:
			for br: Track in T.branches:
				var dsb := fposmod(br.s0 - me.s, T.L)
				if branch_closed(br, me) and dsb < 160.0 and dsb > 20.0:
					sperr_said = me.lap
					say(me, "%s in dieser Runde gesperrt!" % str(br.layout.get("name", "Abzweig")), 2.5)
	var tt := Time.get_ticks_msec() / 1000.0
	_split_tick()
	if online and OS.get_environment("NETLOG") != "":
		_net_log()
	if online and OS.get_environment("NETSHOT") != "":
		_net_shot()
	if net_client and not state in ["loading", "preview"]:
		rnet.client_apply(delta)
	# Zwischen zwei Simulationsschritten interpolieren, damit die Bewegung bei jeder Bildrate flüssig ist
	var interp := (state == "count" or state == "race") and not net_client
	var fr_i := Engine.get_physics_interpolation_fraction() if interp else 1.0
	for k in karts:
		if interp and k.ppos.distance_squared_to(k.pos) < 64.0:
			k.rpos = k.ppos.lerp(k.pos, fr_i)
			k.ra = lerp_angle(k.pa, k.a, fr_i)
		else:
			k.rpos = k.pos
			k.ra = k.a
		var pitch := 0.0
		if k.fly >= 0.0:
			k.y = fly_height(k)
			pitch = clampf((fly_height_next(k) - k.y) * 0.25, -0.5, 0.5)
		elif k.fall > 0.0:
			k.y = maxf(k.path.H[k.ti] - 14.0, k.y - (1.4 - k.fall) * 14.0 * delta)
		elif k.hop:
			k.y = lerpf(k.phy, k.hy, fr_i)
			pitch = clampf(atan2(k.hv, maxf(8.0, absf(k.sp))) * 0.7, -0.45, 0.45)
		else:
			k.y = lerpf(k.phy, k.hy, fr_i) if interp and absf(k.phy - k.hy) < 3.0 else k.hy
			if k.path.SURFI[k.ti] == SAND_I and k.boost <= 0.0:
				k.y -= 0.22   # sinkt im Treibsand ein
			# Neigung aus der Höhe kurz vor und hinter dem Fahrzeug (stufenlos, mit Schanze)
			var fw := Vector2(cos(k.ra), sin(k.ra)) * 1.6
			var hf: float = k.path.height_at(k.rpos + fw, (k.ti + 1) % k.path.N if k.path.closed else mini(k.ti + 1, k.path.N - 1)) + k.path.jump_h(k.bs + 1.6, k.lat)
			var hb: float = k.path.height_at(k.rpos - fw, k.ti) + k.path.jump_h(k.bs - 1.6, k.lat)
			pitch = atan((hf - hb) / 3.2)
		k.node.position = Vector3(k.rpos.x, k.y, k.rpos.y)
		k.node.rotation = Vector3(0.0, -k.ra, lerp_angle(k.node.rotation.z, pitch, 1.0 - exp(-14.0 * delta)))
		_warp_node(k)
		k.spark_n.emitting = k.drift and k.drift_t >= 0.25
		if k.drift:
			var sc := Color("8fd3ff") if k.drift_t < DRIFT_T1 else (Color("4aa8ff") if k.drift_t < DRIFT_T2 else Color("ff8a1f"))
			k.spark_mat.albedo_color = sc
			k.spark_mat.emission = sc
			k.spark_n.position.z = 0.9 * k.drift_dir
		k.body_n.rotation.x = lerpf(k.body_n.rotation.x, clampf(-k.vel.dot(Vector2(-sin(k.a), cos(k.a))) * 0.02, -0.12, 0.12), 0.2)
		k.shield_n.visible = k.shield > 0.0 or k.star > 0.0
		gad.update_fx(k, tt, delta)
		k.flame_n.visible = k.boost > 0.0
		k.flame_n.scale = Vector3.ONE * (0.8 + randf() * 0.5)
		k.smoke_n.emitting = (k.dmg > 45.0 or k.strand > 0.0) and not k.wet
		k.node.visible = (k.ghost <= 0.0 or fmod(tt * 8.0, 1.0) < 0.6) and (phase != "quali" or k == me or (k.human and views.size() > 1))
	for b in boxes:
		b.node.visible = b.cd <= 0.0 and items_on()
		if not b.own_spin:
			b.node.rotation = Vector3(0.4, tt * 1.5, 0.3)
			b.node.position.y = b.y + 1.0 + sin(tt * 2.0 + b.pos.x) * 0.15
	for sh in shots:
		sh.node.position = Vector3(sh.pos.x, sh.path.height_at(sh.pos, sh.ti) + 0.7, sh.pos.y)
		if sh.vel.length() > 0.5:
			sh.node.rotation.y = -sh.vel.angle()
	_magnet_beams()
	pit_block.visible = me.lap >= laps and not me.done
	if obst != null:
		obst.update_nodes(t)
	if traffic != null:
		traffic.update_nodes()
	if state == "loading":
		_loading_cam()
		if loader.frames == 12 and "--loadshot" in OS.get_cmdline_user_args():
			get_viewport().get_texture().get_image().save_png(Game.shot_path)   # nur Tests
			get_tree().quit()
		if loader.tick(delta):
			loader.finish()
			if is_instance_valid(prime_node):
				prime_node.queue_free()
			if online:
				# online kein Vorschauflug: warten, bis alle geladen haben (der Host startet dann)
				state = "wait"
				Net.report_loaded()
			else:
				state = "preview"
		return
	if state == "preview":
		_preview_cam(delta)
		return
	if state == "ceremony":
		return
	# Verfolgerkamera (Splitscreen: eine je Fenster)
	if views.size() > 1:
		for v in views:
			_chase_cam(v, delta)
		return
	var v1 := {"k": me, "cam": cam, "yaw": cam_yaw, "pos": cam_pos, "look": cam_look, "dev": ""}
	_chase_cam(v1, delta)
	cam_yaw = v1["yaw"]
	cam_pos = v1["pos"]
	cam_look = v1["look"]


## Verfolgerkamera eines Fahrers. v: {k, cam, yaw, pos, look, dev} (dev leer = alle Geräte)
func _chase_cam(v: Dictionary, delta: float) -> void:
	var kk: Kart = v["k"]
	var c: Camera3D = v["cam"]
	var yaw: float = v["yaw"]
	var cpos: Vector3 = v["pos"]
	var look: float = v["look"]
	var dev: String = v["dev"]
	if kk.spin <= 0.0 and kk.strand <= 0.0 and kk.fall <= 0.0:
		yaw = lerp_angle(yaw, kk.ra, 1.0 - exp(-5.0 * delta))
	# Umschauen mit dem rechten Stick (ganz zur Seite = nach hinten), federt beim Loslassen zurück
	var pad := 0 if dev == "" else (-1 if dev == "-" else Controls.pad_of(dev))
	var rx := Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X) if pad >= 0 else 0.0
	var ry := Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y) if pad >= 0 else 0.0
	var look_t := 0.0
	if Vector2(rx, ry).length() > 0.25:
		look_t = clampf(rx, -1.0, 1.0) * PI * 0.97 if absf(rx) > 0.2 else 0.0
		if ry > 0.6 and absf(rx) < 0.5:
			look_t = PI   # Stick nach unten: direkt nach hinten
	if dev != "-" and (Input.is_action_pressed("look_back") if dev == "" else Controls.pressed("look_back", dev)):
		look_t = PI
	look = lerp_angle(look, look_t, 1.0 - exp(-(12.0 if look_t != 0.0 else 9.0) * delta))
	v["look"] = look
	if kk.in_warp:
		# Looping / Röhre: Kamera dreht sich mit der Fahrbahn
		var wb := kk.wxf.basis
		var wkp := kk.wxf.origin
		# Kamera folgt der Fahrbahn (nicht der Tangente: die liegt im Looping außerhalb der Schleife)
		var wtarget := kk.wcam.origin
		cpos = cpos.lerp(wtarget, 1.0 - exp(-40.0 * delta))
		var wdir := (wkp + wb.x * 3.0 + wb.y * 1.0 - cpos).normalized()
		var wup := (wb.y + kk.wcam.basis.y).normalized()
		if absf(wdir.dot(wup)) > 0.98:
			wdir = wb.x
		c.global_transform = Transform3D(Basis.looking_at(wdir, wup), cpos)
		v["yaw"] = kk.ra
		v["pos"] = cpos
		cam_kp.erase(kk)
		return
	var fwd := Vector3(cos(yaw + look), 0, sin(yaw + look))
	var kp := Vector3(kk.rpos.x, kk.y if kk.fall <= 0.0 else maxf(kk.y, kk.path.H[kk.ti] + 2.0), kk.rpos.y)
	var target := kp - fwd * CAM_BACK + Vector3.UP * CAM_UP
	var weg: Vector3 = kp - (cam_kp[kk] as Vector3) if cam_kp.has(kk) else Vector3.ZERO
	cam_kp[kk] = kp
	if kk.fall > 0.0:
		target = cpos
	elif weg.length() < 6.0:      # Versetzen (Rücksetzen auf die Strecke) nicht mitnehmen
		cpos += Vector3(weg.x, 0.0, weg.z) * CAM_MIT
	cpos = cpos.lerp(target, 1.0 - exp(-(10.0 if absf(look) > 0.05 else 8.0) * delta))
	if absf(look) > 0.3:
		cpos = target   # beim Umschauen ohne Nachziehen
	# nie unter die Fahrbahn (Kuppen, Senken, steile Rampen): Mindesthöhe über der Straße an der Kamera
	if kk.fall <= 0.0 and kk.fly < 0.0:
		var c2 := Vector2(cpos.x, cpos.z)
		var cn: Array = kk.path.nearest(c2, kk.ti)
		if float(cn[1]) < kk.path.hw + 3.0:
			var gh: float = kk.path.height_at(c2, cn[0]) + kk.path.jump_h(kk.path.SS[cn[0]], 0.0)
			cpos.y = maxf(cpos.y, gh + 1.3)
	c.global_position = cpos
	c.look_at(kp + fwd * 3.0 + Vector3.UP * 1.0)
	var want_fov := 66.0 + absf(kk.sp) / MAXSP * 9.0 + (8.0 if kk.boost > 0.0 else 0.0)
	c.fov = lerpf(c.fov, want_fov, 1.0 - exp(-4.0 * delta))
	v["yaw"] = yaw
	v["pos"] = cpos


## Siegerehrung starten: order = Kart-Indizes, Platz 1 zuerst
func start_ceremony(order: Array, ttl: String) -> Ceremony:
	state = "ceremony"
	var c := Ceremony.new(self, order, ttl)
	cer = c
	add_child(c)
	return c


func _preview_cam(delta: float) -> void:
	var fwd := Vector3(cos(me.a), 0, sin(me.a))
	var kp := Vector3(me.pos.x, me.y, me.pos.y)
	cam_yaw = me.a
	cam_pos = kp - fwd * CAM_BACK + Vector3.UP * CAM_UP
	var skip := Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("item")
	if preview.update(cam, minf(delta, 1.0 / 30.0), cam_pos, kp + fwd * 3.0 + Vector3.UP * 0.8) or (skip and preview.t > 0.4):
		state = "count"
		cam.global_position = cam_pos
		cam.look_at(kp + fwd * 3.0 + Vector3.UP * 0.8)


## Effekte, die erst im Rennen entstehen (Öl, Minen, Nagelband, Nebel, falsche Box, Raketen, Satellit,
## Reifen), während des Ladebildschirms einmal direkt vor der Kamera zeigen: Der Ladebildschirm verdeckt sie,
## aber ihre Shader sind danach übersetzt und der erste Treffer im Rennen ruckelt nicht (20.12.).
var prime_node: Node3D

func _prime_fx() -> void:
	prime_node = Node3D.new()
	prime_node.name = "PrimeFx"
	prime_node.position = Vector3(0, -0.5, -9.0)
	cam.add_child(prime_node)
	var x := -6.0
	for kind in ["oel", "mine", "nagelband", "nebel", "fakebox"]:
		prime_node.add_child(oil_node(kind, Vector2(x, 0.0), 0.0, 0.0))
		x += 3.0
	for kind in ["rakete", "sat", "reifen"]:
		var n := make_shot_node(kind)
		n.position = Vector3(x, 0.0, 0.0)
		prime_node.add_child(n)
		x += 3.0
	# Schutzschild (durchsichtig, leuchtend) und Rauch wie bei Schaden
	prime_node.add_child(mesh_inst(_sphere(1.0), mat(Color(0.5, 0.95, 0.9, 0.28), 0.1, 0.0, 0.6), Vector3(x, 0.5, 0.0)))
	var smoke := CPUParticles3D.new()
	smoke.amount = 8
	smoke.mesh = _sphere(0.25)
	smoke.material_override = mat(Color(0.25, 0.25, 0.25, 0.55))
	Visuals.style_smoke(smoke)
	smoke.emitting = true
	prime_node.add_child(smoke)
	# Funken wie beim Treffer
	var ps := CPUParticles3D.new()
	ps.amount = 8
	ps.mesh = _sphere(0.09)
	ps.material_override = mat(Color.ORANGE, 0.5, 0.0, 3.0)
	ps.emitting = true
	prime_node.add_child(ps)


## Ladebildschirm: Kamera springt verdeckt die Strecke ab, damit alles einmal gerendert wurde
func _loading_cam() -> void:
	var n := Loading.MIN_FRAMES
	var f := float(loader.frames % n) / n
	var s := f * T.L
	var i := T.idx_at(s)
	var p := T.point_at(s)
	var fw := Vector2(cos(T.TA[i]), sin(T.TA[i]))
	var nrm := T.normal_at(i)
	var side := -1.0 if loader.frames % 2 == 0 else 1.0
	var pos := p - fw * 6.0 + nrm * side * 4.0
	cam.global_position = Vector3(pos.x, T.H[i] + 3.5, pos.y)
	var look := p + fw * 30.0
	cam.look_at(Vector3(look.x, T.H[i] + 1.0, look.y))


func mat(c: Color, rough: float = 0.8, metal: float = 0.0, emis: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emis
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func mesh_inst(mesh: Mesh, m: Material, p: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = p
	return mi


func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	return c


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


## Startplatz i: Abstand hinter der Startlinie (Hauptlinien-Position)
func grid_s(i: int) -> float:
	var sp: float = T.layout.get("grid", {}).get("spacing", GRID_SPACING)
	return T.L - 7.0 - i * sp * 0.5


func grid_lat(i: int) -> float:
	return -3.3 if i % 2 == 0 else 3.3


## Fahrerliste offline: Spieler 1 plus Bots (Splitscreen-Spieler folgen)
func _local_roster() -> Array:
	var out := [{"name": "Du", "veh": Game.vehicle, "col": Game.paint, "skin": Game.equipped.duplicate(),
		"upg": Game.veh_upgrades(Game.vehicle), "peer": 0, "bot": false, "auto": autopilot, "dev": ""}]
	# Splitscreen (13.12., Dennis): bis zu 4 Spieler an einem PC, Gäste fahren die Autos von Spieler 1
	var pl: Array = Game.players if Game.mode in ["single", "cup", "time"] else []
	if pl.size() > 1:
		out[0]["dev"] = str(pl[0].get("dev", ""))
		out[0]["name"] = "P1"
		var nm0 := str(pl[0].get("name", ""))
		if nm0 != "":
			out[0]["name"] = nm0
		for j in range(1, mini(pl.size(), 4)):
			var p: Dictionary = pl[j]
			var veh := int(p.get("vehicle", Game.vehicle))
			out.append({"name": str(p.get("name", "P%d" % (j + 1))), "veh": veh, "col": COLORS[j], "skin": Game.skins_for(veh).duplicate(),
				"upg": Game.veh_upgrades(veh), "peer": 0, "bot": false, "auto": autopilot, "dev": str(p.get("dev", "pad:%d" % j)), "guest": true})
	var nb := Game.race_bots()
	if pl.size() > 1 and Game.mode != "time":
		nb = mini(nb, 8 - out.size())
	for i in nb:
		out.append({"bot": true})
	return out


## Qualifying vor dem Rennen? (Einzelrennen und Cup mit Gegnern; online laut Lobby; Tests nur mit --quali)
func _quali_wanted() -> bool:
	if "--quali" in OS.get_cmdline_user_args():
		return true
	if Game.autotest > 0.0 or Game.shot > 0.0 or "--ceremony" in OS.get_cmdline_user_args() or "--gifts" in OS.get_cmdline_user_args() or "--trailer" in OS.get_cmdline_user_args():
		return false
	if online:
		return bool(Game.session.get("quali", false)) and grid.is_empty()
	return Game.quali and (Game.mode == "single" or Game.mode == "cup") and Game.race_bots() > 0


## Startplatz eines Karts (Quali: alle auf der Pole, sie sehen sich nicht)
func grid_slot(i: int) -> int:
	if phase == "quali":
		return 0
	var g := grid.find(i)
	return g if g >= 0 else i


## Startaufstellung versetzt wie in der Formel 1
func _place_on_grid(k: Kart, slot: int) -> void:
	var s := grid_s(slot)
	var j := T.idx_at(s)
	k.path = T
	k.pos = T.point_at(s) + T.normal_at(j) * grid_lat(slot)
	k.py = k.pos.y
	k.a = T.TA[j]
	k.s = s
	k.bs = s
	k.ti = j
	k.ppos = k.pos
	k.pa = k.a
	k.rpos = k.pos
	k.ra = k.a
	_ground(k)
	k.phy = k.hy


## Bot-Name für Startplatz i (auch bei mehr als 8 Autos)
static func bot_name(i: int) -> String:
	if i < NAMES.size():
		return NAMES[i]
	var j := i - NAMES.size()
	var nm: String = NAMES_EXTRA[j % NAMES_EXTRA.size()]
	return nm if j < NAMES_EXTRA.size() else "%s %d" % [nm, j / NAMES_EXTRA.size() + 1]


func make_kart(i: int) -> Kart:
	var k := Kart.new()
	var r: Dictionary = roster[i]
	k.i = i
	k.human = not bool(r.get("bot", false))
	k.peer = int(r.get("peer", 0))
	k.ai = not k.human or bool(r.get("auto", false))
	k.dev = str(r.get("dev", ""))
	if k.human and (online or r.get("guest", false) or (i == 0 and k.dev != "")):
		k.nick = str(r.get("name", "Spieler"))
	elif online and r.has("name"):
		k.nick = str(r["name"])   # Turnier: Bots behalten ihren Namen über alle Runden
	else:
		k.nick = Story.bot_name(Game.story_ch, i, bot_name(i)) if Game.is_story() else bot_name(i)
	k.col = r.get("col", COLORS[i % COLORS.size()]) if k.human else COLORS[i % COLORS.size()]
	_place_on_grid(k, grid_slot(i))
	k.lane = rng.randf_range(-2.6, 2.6)
	k.skill = rng.randf_range(0.95 + 0.01 * Game.difficulty, 1.0) * Game.bot_skill()
	var rv := rng.randi_range(0, Vehicles.LIST.size() - 1)
	k.veh = int(r.get("veh", rv))
	if Game.is_story() and not k.human:
		k.skill *= Story.bot_mult(Game.story_ch, i)   # Rivale des Kapitels etwas schneller
		if Story.bot_vehicle(Game.story_ch, i) >= 0:
			k.veh = Story.bot_vehicle(Game.story_ch, i)
	k.vs = Vehicles.stats(k.veh, r.get("upg", {}) if k.human else Game.bot_upgrades())
	if not k.human:
		# Starke Bots: Tempo über 1.0 wird zu echter Motorleistung (sonst begrenzt top)
		var bonus := maxf(0.0, k.skill - 1.0)
		k.vs["top"] = k.vs["top"] * (1.0 + 0.55 * bonus)
		k.vs["acc"] = k.vs["acc"] * (1.0 + 0.9 * bonus)
		k.vs["handling"] = k.vs["handling"] * (1.0 + 0.5 * bonus)
	if i == my_i and OS.get_environment("PLAYERSKILL") != "":
		k.skill = 1.08   # nur Tests: starker Spieler
		var pm := OS.get_environment("PLAYERSKILL").to_float()
		k.vs["top"] = k.vs["top"] * pm
		k.vs["acc"] = k.vs["acc"] * pm
		k.vs["handling"] = k.vs["handling"] * pm
	_make_kart_node(k, "" if i == my_i or (k.human and k.dev != "") else k.nick)
	return k


## Kart für den Rennstart nach der Quali zurücksetzen (alle Werte frisch, Knoten bleiben)
const KEEP_FIELDS := ["i", "ai", "nick", "col", "veh", "vs", "skill", "lane", "human", "peer", "qtime",
	"node", "shield_n", "flame_n", "smoke_n", "spark_n", "spark_mat", "body_n", "fx"]

func _reset_kart(k: Kart, slot: int) -> void:
	var f := Kart.new()
	for p in f.get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and not p["name"] in KEEP_FIELDS:
			k.set(p["name"], f.get(p["name"]))
	_place_on_grid(k, slot)
	k.node.visible = true


func _make_kart_node(k: Kart, tag: String) -> void:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var paint := mat(k.col, 0.3, 0.35)
	var dark := mat(Color("1a1d22"), 0.6)
	var skin: Dictionary = roster[k.i].get("skin", {}) if k.human else {}
	var has_car := Visuals.make_car(body, k.col, Vehicles.LIST[k.veh]["model"], skin)
	if not has_car:
		body.add_child(mesh_inst(_box(2.5, 0.42, 1.3), paint, Vector3(0, 0.5, 0)))
		body.add_child(mesh_inst(_box(0.9, 0.3, 1.0), paint, Vector3(1.45, 0.42, 0)))
		body.add_child(mesh_inst(_box(0.3, 0.25, 1.9), dark, Vector3(1.95, 0.32, 0)))      # Frontflügel
		body.add_child(mesh_inst(_box(0.35, 0.08, 1.9), paint, Vector3(-1.35, 1.1, 0)))   # Heckflügel
		body.add_child(mesh_inst(_box(0.12, 0.45, 0.12), dark, Vector3(-1.3, 0.85, 0.5)))
		body.add_child(mesh_inst(_box(0.12, 0.45, 0.12), dark, Vector3(-1.3, 0.85, -0.5)))
		body.add_child(mesh_inst(_box(0.5, 0.5, 0.9), dark, Vector3(-0.75, 0.85, 0)))     # Sitzlehne
		body.add_child(mesh_inst(_sphere(0.36), mat(Color.WHITE, 0.25), Vector3(-0.25, 1.15, 0)))  # Helm
		body.add_child(mesh_inst(_box(0.12, 0.16, 0.44), mat(Color("1b2b3a"), 0.1, 0.6), Vector3(0.06, 1.18, 0)))  # Visier
		var tyre := mat(Color("121212"), 0.9)
		for wp in [Vector3(0.95, 0.38, 0.85), Vector3(0.95, 0.38, -0.85), Vector3(-0.9, 0.42, 0.9), Vector3(-0.9, 0.42, -0.9)]:
			var w := mesh_inst(_cyl(0.42 if wp.x < 0 else 0.38, 0.42 if wp.x < 0 else 0.38, 0.4), tyre, wp)
			w.rotation.x = PI / 2.0
			body.add_child(w)
	var shield := mesh_inst(_sphere(2.1), mat(Color(0.5, 0.95, 0.9, 0.28), 0.1, 0.0, 0.6), Vector3(0, 0.7, 0))
	shield.visible = false
	root.add_child(shield)
	var flame := mesh_inst(_cyl(0.0, 0.32, 1.2), mat(Color("ff9a2f"), 0.5, 0.0, 3.0), Vector3(-2.3 if has_car else -1.9, 0.45 if has_car else 0.55, 0))
	flame.rotation.z = PI / 2.0
	flame.visible = false
	root.add_child(flame)
	Visuals.style_flame(flame, str(skin.get("spur", "spur_standard")))
	var smoke := CPUParticles3D.new()
	smoke.position = Vector3(-1.0, 0.9, 0)
	smoke.emitting = false
	smoke.amount = 24
	smoke.lifetime = 1.2
	smoke.mesh = _sphere(0.25)
	smoke.material_override = mat(Color(0.25, 0.25, 0.25, 0.55))
	smoke.direction = Vector3(-1, 1, 0)
	smoke.spread = 25.0
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 2.5
	smoke.gravity = Vector3(0, 1.2, 0)
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 2.0
	smoke.local_coords = false
	Visuals.style_smoke(smoke)
	root.add_child(smoke)
	var spark := CPUParticles3D.new()
	spark.position = Vector3(-1.1, 0.2, 0.9)
	spark.emitting = false
	spark.amount = 30
	spark.lifetime = 0.35
	spark.mesh = _sphere(0.08)
	var smat := mat(Color("8fd3ff"), 0.4, 0.0, 4.0)
	spark.material_override = smat
	spark.direction = Vector3(-1, 0.6, 0)
	spark.spread = 35.0
	spark.initial_velocity_min = 3.0
	spark.initial_velocity_max = 6.0
	spark.gravity = Vector3(0, -9, 0)
	spark.local_coords = false
	root.add_child(spark)
	k.spark_n = spark
	k.spark_mat = smat
	if tag != "" and not "--tr_notags" in OS.get_cmdline_user_args():   # Trailer/Ladebilder ohne Namensschilder
		var l := Label3D.new()
		l.text = tag
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.font_size = 40
		l.pixel_size = 0.0007
		l.fixed_size = true
		l.outline_size = 10
		l.position = Vector3(0, 2.2, 0)
		l.modulate = Color(1, 1, 1, 0.9)
		root.add_child(l)
	gad.build_fx(k, root)
	add_child(root)
	k.node = root
	k.body_n = body
	k.shield_n = shield
	k.flame_n = flame
	k.smoke_n = smoke


func make_shot_node(kind: String = "rakete") -> Node3D:
	var n := Node3D.new()
	if kind == "sat":
		# Zielkreis am Boden und Strahl von oben
		var rm := mat(Color(1.0, 0.2, 0.35, 0.8), 0.3, 0.0, 4.0)
		var ring := TorusMesh.new()
		ring.inner_radius = gad.SAT_R - 0.35
		ring.outer_radius = gad.SAT_R
		n.add_child(mesh_inst(ring, rm, Vector3(0, -0.5, 0)))
		var bmat := mat(Color(1.0, 0.3, 0.4, 0.25), 0.3, 0.0, 3.0)
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		n.add_child(mesh_inst(_cyl(0.5, 0.5, 60.0), bmat, Vector3(0, 29.5, 0)))
		return n
	if kind == "reifen":
		var tm := TorusMesh.new()
		tm.inner_radius = 0.7
		tm.outer_radius = 1.6
		var t3 := mesh_inst(tm, mat(Color("151515"), 0.85), Vector3(0, 0.95, 0))
		t3.rotation.x = PI / 2.0
		n.add_child(t3)
		var hub := mesh_inst(_cyl(0.7, 0.7, 0.5), mat(Color("b8bcc4"), 0.3, 0.9), Vector3(0, 0.95, 0))
		hub.rotation.x = PI / 2.0
		n.add_child(hub)
		return n
	n.add_child(mesh_inst(_sphere(0.35), mat(Color("ff7a2f"), 0.4, 0.0, 4.0)))
	var l := OmniLight3D.new()
	l.light_color = Color("ff9a2f")
	l.light_energy = 2.0
	l.omni_range = 5.0
	n.add_child(l)
	return n


## Laterne o. ä. umwerfen (Bild)
func knock_solid(idx: int, dir3: Vector3) -> void:
	var sd: Dictionary = solids[idx]
	sd["gone"] = true
	var nd: Node3D = sd["node"]
	if nd != null and is_instance_valid(nd):
		if nd.has_method("knock"):
			nd.call("knock", dir3)
		else:
			var ax3 := Vector3.UP.cross(dir3).normalized()
			if ax3.length() > 0.1:
				var tw := create_tween()
				tw.tween_property(nd, "basis", Basis(ax3, PI * 0.47) * nd.basis, 0.6).set_ease(Tween.EASE_IN)


func burst(p: Vector2, h: float, c: Color, n: int) -> void:
	if net_host:
		fx_out.append([0, p.x, p.y, h, c.to_rgba32(), n])
	_burst_local(p, h, c, n)


func _burst_local(p: Vector2, h: float, c: Color, n: int) -> void:
	var ps := CPUParticles3D.new()
	ps.position = Vector3(p.x, h, p.y)
	ps.one_shot = true
	ps.amount = n
	ps.lifetime = 0.6
	ps.explosiveness = 1.0
	ps.mesh = _sphere(0.09)
	ps.material_override = mat(c, 0.5, 0.0, 3.0)
	ps.direction = Vector3.UP
	ps.spread = 180.0
	ps.initial_velocity_min = 3.0
	ps.initial_velocity_max = 8.0
	ps.gravity = Vector3(0, -12, 0)
	ps.emitting = true
	add_child(ps)
	get_tree().create_timer(1.5, false).timeout.connect(ps.queue_free)


# ---------- Strecke in 3D aufbauen ----------
func _pt(i: int, off: float, h: float) -> Vector3:
	var n := T.normal_at(posmod(i, T.N))
	var p := T.P[posmod(i, T.N)] + n * off
	return Vector3(p.x, h, p.y)


## Band entlang der Strecke. o_in/o_out: Callable(i) -> Versatz, dh: Höhe über der Fahrbahn
func ribbon(o_in: Callable, o_out: Callable, dh: float, colfn: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in T.N:
		var j := (i + 1) % T.N
		if T.GAP[i] or T.GAP[j]:
			continue   # Schlucht: hier fliegt man aus der Kanone
		var c: Color = colfn.call(i)
		st.set_color(c)
		var a := _pt(i, o_in.call(i), T.H[i] + dh)
		var b := _pt(i, o_out.call(i), T.H[i] + dh)
		var c2 := _pt(j, o_in.call(j), T.H[j] + dh)
		var d := _pt(j, o_out.call(j), T.H[j] + dh)
		st.add_vertex(a)
		st.add_vertex(c2)
		st.add_vertex(b)
		st.add_vertex(b)
		st.add_vertex(c2)
		st.add_vertex(d)
	return st.commit()


func _vmat(rough: float = 0.9) -> StandardMaterial3D:
	return Visuals.surface_mat(rough)


## Kanonen (Platzhalter): Rohr über der Fahrbahn vor der Schlucht, Landezone dahinter
func _build_cannons() -> void:
	var metal := mat(Color("2b2f36"), 0.35, 0.8)
	var brass := mat(Color("c9962e"), 0.3, 0.9)
	var warn := mat(Color("f5c518"), 0.6, 0.0, 0.25)
	for cn in T.cannons:
		var s0: float = cn[2]
		var s1: float = cn[3]
		# Kanonenrohr: offenes, leicht angestelltes Rohr, durch das man hineinfährt
		var sm := s0 - 6.0
		var c := center_at(sm)
		var ta := (center_at(sm + 1.0) - c).angle()
		var i := T.idx_at(sm)
		var fwd := Vector3(cos(ta), 0.22, sin(ta)).normalized()
		var base := Vector3(c.x, T.H[i] + 4.6, c.y)
		var tube := CylinderMesh.new()
		tube.top_radius = 8.6
		tube.bottom_radius = 9.4
		tube.height = 15.0
		tube.cap_top = false
		tube.cap_bottom = false
		tube.radial_segments = 40
		var tm := metal.duplicate()
		tm.cull_mode = BaseMaterial3D.CULL_DISABLED
		var barrel := mesh_inst(tube, tm, base)
		barrel.basis = _basis_y_to(fwd)
		add_child(barrel)
		for k in 3:
			var ring := TorusMesh.new()
			ring.inner_radius = 9.0 - k * 0.25
			ring.outer_radius = 10.3 - k * 0.25
			ring.rings = 40
			var r := mesh_inst(ring, brass, base + fwd * (-6.5 + k * 6.5))
			r.basis = _basis_y_to(fwd)
			add_child(r)
		# glühender Ring an der Mündung
		var glow := TorusMesh.new()
		glow.inner_radius = 8.3
		glow.outer_radius = 8.8
		glow.rings = 40
		var gm := mesh_inst(glow, mat(Color("ff8a1f"), 0.4, 0.0, 4.0), base + fwd * 7.4)
		gm.basis = _basis_y_to(fwd)
		add_child(gm)
		var gl := OmniLight3D.new()
		gl.light_color = Color("ff9a3f")
		gl.light_energy = 3.0
		gl.omni_range = 18.0
		gl.position = base + fwd * 7.0
		add_child(gl)
		# Stützen
		for side in [-1.0, 1.0]:
			var nrm: Vector3 = Vector3(-sin(ta), 0, cos(ta)) * side * 10.5
			var leg := mesh_inst(_box(2.0, base.y + 6.0, 2.0), metal, base + nrm + Vector3(0, -(base.y + 6.0) / 2.0 + 3.0, 0))
			leg.rotation.y = -ta
			add_child(leg)
		# Warnstreifen vor dem Abschuss und an der Landung
		for pair in [[s0 - 8.0, s0], [s1 - 1.0, s1 + 6.0]]:
			var a := center_at(pair[0])
			var b := center_at(pair[1])
			var mid := (a + b) / 2.0
			var strip := mesh_inst(_box(a.distance_to(b), 0.05, Track.HW * 2.0), warn, Vector3(mid.x, T.H[T.idx_at((pair[0] + pair[1]) / 2.0)] + 0.05, mid.y))
			strip.rotation.y = -(b - a).angle()
			add_child(strip)
		var lbl := Label3D.new()
		lbl.text = "KANONE"
		lbl.font_size = 160
		lbl.pixel_size = 0.02
		lbl.modulate = Color("f5c518")
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		var lp := center_at(s0 - 10.0)
		lbl.position = Vector3(lp.x, T.H[T.idx_at(s0)] + 14.0, lp.y)
		add_child(lbl)


## 09.12.: Looping (Leitwände, Stützen) und Röhre (Hülle mit Lichtbändern). Fahrbahn baut world.gd verformt.
## Grafik-Thread kann das in Scenery/Dressing ersetzen (Gruppe "warp_geo").
## Platzhalter für Hindernisse auf Abzweigen (Grafik-Thread kann Gruppe "branch_blocks" ersetzen)
func _build_blocks() -> void:
	for br: Track in T.branches:
		for b: Dictionary in br.blocks:
			if b["sperre"] and sperr_lap == 0:
				sperr_lap = rng.randi_range(1, maxi(1, laps))
				if OS.get_environment("SPERRE") != "":
					sperr_lap = OS.get_environment("SPERRE").to_int()
			var root := Node3D.new()
			root.add_to_group("branch_blocks")
			add_child(root)
			var c: Vector2 = b["c"]
			var f: Vector2 = b["f"]
			root.position = Vector3(c.x, float(b["h"]), c.y)
			root.rotation.y = -f.angle()
			# Grafik: echte Modelle (Sandfässer, Holzkisten auf Palette, Stahlpoller), siehe scripts/blocks.gd
			BranchBlock.build(root, str(b["kind"]), float(b["len"]), float(b["w"]), int(c.x * 31.0 + c.y * 17.0))
			if b["sperre"]:
				root.add_to_group("branch_sperre")
				sperr_nodes.append(root)


func _build_warps() -> void:
	for w: Dictionary in T.warps:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var lights := SurfaceTool.new()
		lights.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ln: float = w["len"]
		var steps := int(ln / 1.0)
		if str(w["kind"]) == "loop":
			for side: float in [-1.0, 1.0]:
				var lat := side * (Track.LOOP_HW + 0.15)
				for q in steps:
					var u0 := ln * q / steps
					var u1 := ln * (q + 1) / steps
					var a := Track.warp_xf(w, u0, lat, 0.0)
					var b := Track.warp_xf(w, u1, lat, 0.0)
					var a2 := a.origin + a.basis.y * 1.0
					var b2 := b.origin + b.basis.y * 1.0
					var nrm := a.basis.z * -side
					st.set_normal(nrm)
					st.set_color(Color("d8392a") if (q / 3) % 2 == 0 else Color("f2f2f2"))
					for v in [a.origin, b.origin, b2, a.origin, b2, a2]:
						st.add_vertex(v)
					st.set_normal(-nrm)
					for v in [a.origin, b2, b.origin, a.origin, a2, b2]:
						st.add_vertex(v)
			# Unterseite der Fahrbahn (von außen sichtbar) und Stützen
			for q in steps:
				var u0 := ln * q / steps
				var u1 := ln * (q + 1) / steps
				var a := Track.warp_xf(w, u0, 0.0, 0.0)
				var b := Track.warp_xf(w, u1, 0.0, 0.0)
				var hw := Track.LOOP_HW + 0.3
				var p1 := a.origin - a.basis.y * 0.35 - a.basis.z * hw
				var p2 := a.origin - a.basis.y * 0.35 + a.basis.z * hw
				var p3 := b.origin - b.basis.y * 0.35 - b.basis.z * hw
				var p4 := b.origin - b.basis.y * 0.35 + b.basis.z * hw
				st.set_normal(-a.basis.y)
				st.set_color(Color("7a7f87") if not Stil.on() else (Color("1f8fa0") if (q / 4) % 2 == 0 else Color("fff4df")))
				for v in [p1, p2, p3, p2, p4, p3]:
					st.add_vertex(v)
			var top := Track.warp_xf(w, ln * 0.5, 0.0, 0.0).origin
			for sd: float in [-1.0, 1.0]:
				var base: Vector3 = Track.warp_xf(w, ln * 0.5, 0.0, 0.0).origin
				var foot := Vector3(base.x, float(w["h0"]) - 2.0, base.z) + Vector3((w["n"] as Vector2).x, 0, (w["n"] as Vector2).y) * sd * (Track.LOOP_HW + 3.0)
				var pil := mesh_inst(_cyl(0.35, 0.45, top.y - foot.y), mat(Color("9aa0a8") if not Stil.on() else Color("fff4df"), 0.5, 0.6 if not Stil.on() else 0.0))
				pil.position = Vector3(foot.x, (top.y + foot.y) * 0.5, foot.z)
				pil.add_to_group("warp_geo")
				add_child(pil)
		else:
			var rt: float = w["rt"]
			var seg := 40
			# 10.12. Grafik: Hülle dreht mit der Fahrbahn (roll_k 1), alles neben dem Asphaltband ist Lava
			var lava := SurfaceTool.new()
			lava.begin(Mesh.PRIMITIVE_TRIANGLES)
			for q in steps:
				var u0 := ln * q / steps
				var u1 := ln * (q + 1) / steps
				for m in seg:
					var la0 := (TAU * m / seg - PI) * rt
					var la1 := (TAU * (m + 1) / seg - PI) * rt
					var a := Track.warp_xf(w, u0, la0, -0.02)
					var b := Track.warp_xf(w, u1, la0, -0.02)
					var c := Track.warp_xf(w, u0, la1, -0.02)
					var d := Track.warp_xf(w, u1, la1, -0.02)
					var mid := (la0 + la1) * 0.5
					if absf(mid) > T.hw + 0.2:
						lava.set_normal(a.basis.y)
						lava.set_uv(Vector2(u0, la0))
						lava.add_vertex(a.origin)
						lava.set_uv(Vector2(u1, la0))
						lava.add_vertex(b.origin)
						lava.set_uv(Vector2(u0, la1))
						lava.add_vertex(c.origin)
						lava.set_uv(Vector2(u1, la0))
						lava.add_vertex(b.origin)
						lava.set_uv(Vector2(u1, la1))
						lava.add_vertex(d.origin)
						lava.set_uv(Vector2(u0, la1))
						lava.add_vertex(c.origin)
						continue
					# Randstreifen (gelb-schwarz) direkt am Asphalt, sonst Beton unter der Fahrbahn
					var edge := absf(mid) > T.hw - 1.0
					var lit := edge and q % 4 < 2
					var tool := lights if lit else st
					tool.set_normal(a.basis.y)
					tool.set_color(Color("ffb02e") if lit else (Color("1d1d1f") if edge else Color("5d636b")))
					for v in [a.origin, b.origin, c.origin, b.origin, d.origin, c.origin]:
						tool.add_vertex(v)
			var lm2 := ShaderMaterial.new()
			lm2.shader = load("res://shaders/lava.gdshader")
			var lmi := MeshInstance3D.new()
			lmi.mesh = lava.commit()
			lmi.material_override = lm2
			lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lmi.add_to_group("warp_geo")
			add_child(lmi)
			for q in 4:
				var ol := OmniLight3D.new()
				ol.light_color = Color("ff7a1f")
				ol.light_energy = 2.5
				ol.omni_range = rt * 2.6
				ol.position = Track.warp_xf(w, ln * (q + 0.5) / 4.0, 0.0, rt).origin
				ol.add_to_group("warp_geo")
				add_child(ol)
		var gm := StandardMaterial3D.new()
		gm.vertex_color_use_as_albedo = true
		gm.cull_mode = BaseMaterial3D.CULL_DISABLED
		gm.roughness = 0.6
		gm.metallic = 0.2
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = gm
		mi.add_to_group("warp_geo")
		add_child(mi)
		var lm := StandardMaterial3D.new()
		lm.vertex_color_use_as_albedo = true
		lm.cull_mode = BaseMaterial3D.CULL_DISABLED
		lm.emission_enabled = true
		lm.emission = Color("ffd27a")
		lm.emission_energy_multiplier = 2.5
		var li := MeshInstance3D.new()
		li.mesh = lights.commit()
		li.material_override = lm
		li.add_to_group("warp_geo")
		add_child(li)


func _basis_y_to(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.UP).normalized()
	if x.length() < 0.01:
		x = Vector3.RIGHT
	var z := x.cross(y)
	return Basis(x, y, z)


## Wasseroberfläche (Platzhalter, wird im Grafik-Thread ersetzt): Band über den Unterwasser-Abschnitten
func _build_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for i in T.N:
		var j := (i + 1) % T.N
		if not T.WATER[i] or not T.WATER[j]:
			continue
		any = true
		var w := T.WATER_Y[i]
		st.set_normal(Vector3.UP)
		var a := _pt(i, -26.0, w)
		var b := _pt(i, 26.0, w)
		var c := _pt(j, -26.0, w)
		var d := _pt(j, 26.0, w)
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)
		st.add_vertex(b)
		st.add_vertex(c)
		st.add_vertex(d)
	if not any:
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.45, 0.62, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.08
	m.metallic = 0.3
	var wm := mesh_inst(st.commit(), m)
	wm.name = "WaterPlaceholder"
	add_child(wm)


## Kamera unter Wasser? (für das blaue HUD-Overlay)
func cam_underwater() -> bool:
	return T.WATER[me.ti] and cam_pos.y < T.WATER_Y[me.ti]


## Tageszeit/Wetter als Layout-Werte: "time_of_day" und "weather" für den Grafik-Teil,
## dazu einfache Himmels- und Sonnenwerte, damit es auch ohne eigene Grafik-Umsetzung passt.
static func weather_layout(base: Dictionary, w: String) -> Dictionary:
	var L := base.duplicate()
	L["weather"] = "regen" if w == "regen" else "klar"
	L["time_of_day"] = {"abend": "abend", "nacht": "nacht", "nass": "abend"}.get(w, "tag")
	if w == "nass":
		L["wet"] = 0.8   # 19.12.: Abendsonne nach dem Regen, nasse spiegelnde Straße ohne Tropfen
	match w:
		"abend", "nass":
			L["sky"] = "3a4f8a"
			L["horizon"] = "f0a86a"
			L["sun"] = -9.0
			L["sun_energy"] = 0.9
		"nacht":
			L["sky"] = "060b1c"
			L["horizon"] = "1b2742"
			L["sun"] = -50.0
			L["sun_energy"] = 0.12
			L["night"] = true
		"regen":
			L["sky"] = "4d5966"
			L["horizon"] = "8d98a3"
			L["sun_energy"] = 0.45
	return L


func build_world() -> void:
	# Licht, Himmel, Spiegelungen pro Strecke (siehe visuals.gd)
	env_layout = weather_layout(T.layout, weather)
	Stil.setup(T.layout, env_layout)
	Visuals.setup_environment(self, env_layout)

	# Boden
	var ground := PlaneMesh.new()
	var bb := T.bounds().grow(500.0)
	ground.size = bb.size
	add_child(mesh_inst(ground, Visuals.grass_mat(Color(T.layout.get("grass", "3f8f3c"))), Vector3(bb.get_center().x, -60, bb.get_center().y)))

	# Fahrbahn, Begrenzungen, Boxengasse, Start/Ziel (siehe world.gd)
	var tw := TrackWorld.build(self, T)
	pit_block = tw.pit_block if tw.pit_block != null else Node3D.new()

	_build_cannons()
	_build_warps()
	if OS.get_environment("WALLDUMP") != "":
		# Test: WALLDUMP=von:bis druckt Wände der Hauptlinie (Meter)
		var wd := OS.get_environment("WALLDUMP").split(":")
		for i in T.N:
			if T.SS[i] >= wd[0].to_float() and T.SS[i] <= wd[1].to_float():
				print("WALL s=%.0f WL=%.1f WR=%.1f FL=%.1f FR=%.1f BL=%s BR=%s H=%.1f" % [T.SS[i], T.WL[i], T.WR[i], T.FL[i], T.FR[i], T.BL[i], T.BR[i], T.H[i]])
	_build_blocks()
	# Wasseroberfläche baut Scenery (Grafik-Thread); _build_water() bleibt als Platzhalter ohne Scenery

	# Boost-Panels (Modell vom Grafik-Thread, sonst Platzhalter)
	var pad_m := mat(Color("ff8a1f"), 0.4, 0.0, 2.2)
	var pad_scene: PackedScene = load(PAD_SCENE) if ResourceLoader.exists(PAD_SCENE) else null
	for n in T.pads.size():
		var j: int = T.pad_idx[n]
		var pd := T.pads[n]
		var node := Node3D.new()
		node.position = Vector3(pd.x, T.H[j] + 0.045, pd.y)
		node.rotation.y = -T.TA[j]
		node.rotation.z = atan(T.slope(j))
		if pad_scene != null:
			node.add_child(pad_scene.instantiate())
		else:
			node.add_child(mesh_inst(_box(3.2, 0.03, 2.6), pad_m))
			var chev := Label3D.new()
			chev.text = "»»"
			chev.font_size = 200
			chev.pixel_size = 0.01
			chev.modulate = Color("fff1c2")
			chev.rotation_degrees = Vector3(-90, 0, 0)
			chev.position = Vector3(0, 0.03, 0)
			node.add_child(chev)
		add_child(node)
		if T.in_warp(j):   # Panel in Looping / Röhre: mit der Fahrbahn verformt
			var w: Dictionary = T.warps[T.WARP[j]]
			var rel: Vector2 = pd - (w["p0"] as Vector2)
			var xf := Track.warp_xf(w, rel.dot(w["f"]), rel.dot(w["n"]), 0.06)
			node.global_transform = xf

	# Berge, Tunnel, Felsen, Bäume (siehe scenery.gd)
	var scen := Scenery.build(self, T)
	# Häuser, Container, Leitplanken, Laternen usw. aus den Bausätzen (siehe dressing.gd)
	Dressing.build(self, T, scen)

	obst = Obstacles.new(self, T)
	traffic = TrafficScript.new(self, T)

	# Überraschungsboxen: Reihen à vier (Modell vom Grafik-Thread dreht sich selbst)
	var bm := mat(Color(0.1, 0.76, 0.79, 0.85), 0.2, 0.0, 1.2)
	var gift_scene: PackedScene = load(GIFT_SCENE) if ResourceLoader.exists(GIFT_SCENE) else null
	# Boxen auf der Hauptlinie (Reihen à vier) und auf Abzweigen (Reihen à zwei, layout "boxes")
	var box_rows: Array = []
	for f in T.layout["boxes"]:
		box_rows.append([T, f, [-4.5, -1.5, 1.5, 4.5]])
	for br: Track in T.branches:
		for f in br.layout.get("boxes", []):
			box_rows.append([br, f, [-br.hw * 0.45, br.hw * 0.45]])
	for row in box_rows:
		var bp: Track = row[0]
		var i := bp.idx_at(float(row[1]) * bp.L)
		var a := bp.TA[i]
		for o in row[2]:
			var b := IBox.new()
			b.pos = bp.P[i] + Vector2(-sin(a), cos(a)) * o
			b.y = bp.H[i]
			b.node = Node3D.new()
			b.node.position = Vector3(b.pos.x, b.y + 1.0, b.pos.y)
			if gift_scene != null:
				b.node.add_child(gift_scene.instantiate())
				b.own_spin = true
				b.node.position.y = b.y   # Modell hebt sich selbst 1 m über die Fahrbahn (pickup_model.gd)
			else:
				b.node.add_child(mesh_inst(_box(1.1, 1.1, 1.1), bm))
				var q := Label3D.new()
				q.text = "!"
				q.font_size = 96
				q.pixel_size = 0.01
				q.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				q.no_depth_test = false
				b.node.add_child(q)
			add_child(b.node)
			boxes.append(b)


## Knoten für Öl, Mine, Nagelband und Nebel (Host beim Ablegen, Client aus dem Snapshot)
func oil_node(kind: String, pos: Vector2, y: float, a: float) -> Node3D:
	if kind == "oel":
		return mesh_inst(_cyl(1.8, 1.8, 0.03), mat(Color("0d0d12"), 0.1, 0.4), Vector3(pos.x, y + 0.06, pos.y))
	var n := Node3D.new()
	if kind == "fakebox":
		# sieht aus wie eine echte Überraschungsbox
		n.position = Vector3(pos.x, y + 1.0, pos.y)
		n.rotation = Vector3(0.4, a, 0.3)
		if ResourceLoader.exists(GIFT_SCENE):
			n.add_child((load(GIFT_SCENE) as PackedScene).instantiate())
		else:
			n.add_child(mesh_inst(_box(1.3, 1.3, 1.3), mat(Color(0.1, 0.76, 0.79, 0.85), 0.2, 0.0, 1.2)))
		return n
	if kind == "mine":
		n.position = Vector3(pos.x, y + 0.25, pos.y)
		n.add_child(mesh_inst(_sphere(0.45), mat(Color("2a2a30"), 0.4, 0.6)))
		n.add_child(mesh_inst(_sphere(0.15), mat(Color("ff3a2f"), 0.4, 0.0, 4.0), Vector3(0, 0.42, 0)))
		return n
	n.position = Vector3(pos.x, y, pos.y)
	n.rotation.y = -a
	var scp := "res://assets/props/%s.tscn" % kind
	if ResourceLoader.exists(scp):
		n.add_child((load(scp) as PackedScene).instantiate())
	elif kind == "nagelband":
		var sm := mat(Color("b9bcc6"), 0.35, 0.8)
		n.add_child(mesh_inst(_box(0.5, 0.06, 7.0), mat(Color("2a2a30"), 0.6), Vector3(0, 0.03, 0)))
		for q in 9:
			n.add_child(mesh_inst(_cyl(0.0, 0.12, 0.3), sm, Vector3(0, 0.2, -3.2 + q * 0.8)))
	else:
		var fm := mat(Color(0.86, 0.88, 0.92, 0.55), 1.0)
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var lr := RandomNumberGenerator.new()   # nur Optik: eigener Zufall, stört die Simulation nicht
		lr.seed = int(absf(pos.x * 31.0 + pos.y * 17.0))
		for q in 7:
			var r := 2.4 + lr.randf() * 1.6
			n.add_child(mesh_inst(_sphere(r), fm, Vector3(lr.randf_range(-2.5, 2.5), r * 0.6, lr.randf_range(-5.0, 5.0))))
	return n


# =====================================================================
#  Qualifying (13.12., Dennis): allein auf der Strecke, eine Runde, keine Gadgets.
#  Die Rundenzeit bestimmt den Startplatz. Bots fahren unsichtbar mit (echte Zeiten).
# =====================================================================
func _quali_lap(k: Kart) -> void:
	k.skip_time = false
	if k.lap == 1:
		k.lap_start = t
		say(k, "Qualifying: eine schnelle Runde!", 2.0)
	elif k.lap >= 2 and not k.done:
		k.qtime = t - k.lap_start
		k.done = true
		k.ftime = k.qtime
		k.item = ""
		say(k, "Quali-Zeit: " + fmt(k.qtime), 3.0)
		if OS.get_environment("LAPLOG") != "":
			print("QUALI %s %.2f" % [k.nick, k.qtime])


func _quali_check() -> void:
	var all_h := true
	var any_h := false
	for k in karts:
		if k.human:
			if k.done:
				any_h = true
			else:
				all_h = false
	if any_h and not all_h:
		end_t = maxf(end_t, 0.0) + 1.0 / 120.0
	if not all_h and end_t < 90.0 and t < 600.0:
		return
	# Zeiten: fertige Runde, sonst hochgerechnet (Bots), sonst ans Ende
	quali_res.clear()
	for k in karts:
		var qt := k.qtime
		if qt < 0.0:
			var f := k.s / T.L if k.lap >= 1 else 0.0
			qt = (t - k.lap_start) / f if f > 0.15 and not k.human else 999.0 + k.i
			k.qtime = qt
		quali_res.append([k.i, qt])
	quali_res.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1] if a[1] != b[1] else a[0] < b[0])
	grid.clear()
	for e in quali_res:
		grid.append(e[0])
	state = "qdone"
	quali_wait = QUALI_WAIT
	end_t = -1.0
	if net_host:
		Net.send_event({"ev": "quali", "res": quali_res})
	hud.show_quali()


func _quali_wait_step(dt: float) -> void:
	if net_client:
		return
	quali_wait -= dt
	if quali_wait <= 0.0:
		_start_race_phase()


## Nach der Quali: alle Karts auf ihre Startplätze, dann Countdown
func _start_race_phase() -> void:
	phase = "race"
	laps = race_laps
	fr = race_fr
	for k in karts:
		_reset_kart(k, grid_slot(k.i))
	for sh in shots:
		sh.node.queue_free()
	shots.clear()
	for o in oils:
		o.node.queue_free()
	oils.clear()
	for b in boxes:
		b.cd = 0.0
	t = 0.0
	fin = 0
	res_t = 0.0
	end_t = -1.0
	count = 3.0
	state = "count"
	cam_yaw = me.a
	cam_pos = Vector3(me.pos.x, me.hy, me.pos.y) - Vector3(cos(me.a), 0, sin(me.a)) * CAM_BACK + Vector3.UP * CAM_UP
	for v in views:
		var vk: Kart = v["k"]
		v["yaw"] = vk.a
		v["pos"] = Vector3(vk.pos.x, vk.hy, vk.pos.y) - Vector3(cos(vk.a), 0, sin(vk.a)) * CAM_BACK + Vector3.UP * CAM_UP
	hud.hide_quali()


# =====================================================================
#  Online
# =====================================================================
## Host: warten, bis alle Mitspieler die Strecke geladen haben (höchstens 30 s)
func _wait_step(dt: float) -> void:
	if net_client:
		return
	wait_t += dt
	if Net.all_loaded() or wait_t > 90.0:
		state = "count"
		# wer noch lädt: Auto fährt per KI, bis das Spiel bei ihm bereit ist
		for k in karts:
			if k.human and k.peer != 0 and (k != me or Net.dedicated) and not Net.loaded.has(k.peer):
				k.ai = true
				_late.append(k)


var _late: Array[Kart] = []

## Host: Nachzügler übernehmen ihr Auto, sobald sie fertig geladen haben
func _late_check() -> void:
	for k in _late.duplicate():
		if Net.loaded.has(k.peer):
			k.ai = bool(roster[k.i].get("auto", false))
			_late.erase(k)


## Host: Rennende online. Fertig, wenn alle Menschen im Ziel sind oder 45 s nach dem ersten.
func _online_end_step(dt: float) -> void:
	if net_client or state != "race" or phase != "race":
		return
	var all_h := true
	var any_h := false
	for k in karts:
		if k.human:
			if k.done:
				any_h = true
			else:
				all_h = false
	if any_h:
		end_t = maxf(end_t, 0.0) + dt
	if all_h or end_t >= ONLINE_END_WAIT:
		var order := []
		for k in rank_order():
			order.append(k.i)
		Net.send_event({"ev": "results", "order": order})


## Host (Turnier-Finale): sobald alle außer einem Runde elim_lap beendet haben, scheidet dieser aus
func _elim_step() -> void:
	if elim_lap <= 0 or _elim_done or net_client or state != "race" or phase != "race" or karts.size() < 3:
		return
	var behind: Array[Kart] = []
	for k in karts:
		if not k.done and k.lap <= elim_lap:
			behind.append(k)
	if behind.size() != 1:
		return
	_elim_done = true
	var k: Kart = behind[0]
	if Net.dedicated:
		print("SERVER Finale: %s scheidet nach Runde %d aus" % [k.nick, elim_lap])
	_eliminate(k)
	if online:
		Net.send_event({"ev": "elim", "i": k.i})


func _eliminate(k: Kart) -> void:
	k.done = true
	k.elim = true
	k.ftime = 1.0e9
	k.item = ""
	k.ai = true
	say(me, "%s scheidet aus!" % (k.nick if k != me else "Du"), 3.0)


func _on_race_event(ev: Dictionary) -> void:
	match str(ev.get("ev", "")):
		"elim":
			var ei := int(ev.get("i", -1))
			if net_client and ei >= 0 and ei < karts.size() and not karts[ei].elim:
				_eliminate(karts[ei])
		"quali":
			if net_client:
				quali_res = ev["res"]
				grid.clear()
				for e in quali_res:
					grid.append(e[0])
				hud.show_quali()
		"results":
			_online_finish(ev["order"])


## Endstand online (Host und Clients): Belohnung nur für das eigene Auto
func _online_finish(order: Array) -> void:
	if awarded:
		return
	awarded = true
	final_order = order
	state = "done"
	if Net.dedicated:
		Net.race_finished(order)   # Server: keine Belohnung, keine Siegerehrung, zurück in die Lobby
		return
	Game.rewards.clear()
	var myp: int = order.find(me.i) + 1
	Game.last_credits = Game.race_reward(myp, order.size())
	Game.credits += Game.last_credits
	Game.add_reward("credits", str(Game.last_credits), "+%d Credits" % Game.last_credits)
	if myp <= 3 and order.size() > 1:
		Game.loot_boxes += 1
		Game.add_reward("box", "", "Loot-Box für Platz %d" % myp)
	var rk := str(Net.settings.get("_room", ""))
	_record_stats(order, ("casual_" + str(Net.settings.get("mode", "einzel"))) if rk == "casual" else ("turnier" if rk == "tour" else "freunde"))
	Game.save_settings()
	if casual_next != "":
		# Rennen ist für alle vorbei: Raum verlassen, sonst startet der Server dort gleich das
		# nächste Rennen und holt uns aus der Ergebnisanzeige. Weiter geht's über die Suche.
		_lost = true
		Net.leave()
	hud.show_results()


func _on_peer_left(id: int) -> void:
	for k in karts:
		if k.peer == id:
			k.ai = true   # Spieler weg: Bot fährt weiter
			say(me, "%s hat das Spiel verlassen" % k.nick, 2.5)


var _lost := false

func _on_net_lost(reason: String) -> void:
	if not is_inside_tree() or _lost:
		return
	_lost = true
	print("NET getrennt: ", reason)
	me.msg = reason + " · zurück zum Menü"
	me.msg_t = 5.0
	await get_tree().create_timer(3.0).timeout
	Game.session = {}
	Game.menu_return = "online"
	hud.to_menu()


## Client: Phase/Status kommen vom Host
func client_phase(ph: String) -> void:
	phase = ph
	if ph == "race":
		laps = race_laps
		for k in karts:
			k.node.visible = true
			k.done = false
		cam_yaw = me.a
		hud.hide_quali()


func client_state(st: String) -> void:
	if (st == "done" and not awarded) or st == "ceremony" or state == "ceremony":
		return   # Endstand kommt als zuverlässiges Ereignis, Siegerehrung zeigt jeder selbst
	state = st


## Client: eigenes Auto ist im Ziel
func client_finished() -> void:
	if phase != "race":
		return
	var fx: Script = load("res://scripts/warpfx.gd")
	if fx != null and fx.has_script_method("finish_fireworks"):
		fx.call("finish_fireworks", self, me)


## Client: Effekt aus dem Snapshot abspielen
func play_fx(fx: Array) -> void:
	match int(fx[0]):
		0:
			_burst_local(Vector2(fx[1], fx[2]), float(fx[3]), Color.hex(int(fx[4])), int(fx[5]))
		3:
			if int(fx[1]) < solids.size():
				knock_solid(int(fx[1]), Vector3(fx[2], 0, fx[3]))


## Client: Umgebung ohne Karts weiterrechnen (Hindernisse, Verkehr, Flut)
func _client_env(dt: float) -> void:
	var saved := karts
	karts = []
	if obst != null:
		obst.step(t, dt)
	if traffic != null and not rnet.traffic_synced:
		traffic.step(dt)   # nur noch für alte Hosts ohne Verkehr im Snapshot
	karts = saved
	if state == "race":
		_flood_upd(dt)


## Nur Tests (NETLOG=1): Zustand alle 2 s ausgeben, NETQUIT=1 beendet nach dem Ergebnis
var _nl_t := 0.0
var _nl_done := false
func _net_log() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if _nl_done or (now - _nl_t < 2.0 and state != "done"):
		return
	_nl_t = now
	var others := ""
	for k in karts:
		if k != me and k.human:
			others += " | %s lap=%d s=%.0f sp=%.1f" % [k.nick, k.lap, k.s, k.sp]
	print("NET %s state=%s phase=%s t=%.1f me=%s lap=%d s=%.0f sp=%.1f dmg=%.0f item=%s shots=%d oils=%d%s" % ["HOST" if net_host else "CLIENT", state, phase, t, me.nick, me.lap, me.s, me.sp, me.dmg, me.item, shots.size(), oils.size(), others + (" | korr=%.2f" % rnet.own_korr if net_client else "") + (" | verkehr0 s=%.1f" % traffic.cars[0].s if traffic != null and not traffic.cars.is_empty() else "")])
	if net_client:
		rnet.own_korr = 0.0
	if state == "done":
		var ord := []
		for k in rank_order():
			ord.append(k.nick)
		print("NET ERGEBNIS ", ord, " credits=", Game.last_credits)
		_nl_done = true
		if net_client and int(Net.get_meta("nt_round", 1)) < int(OS.get_environment("NETAGAIN")):
			# Test dedizierter Server: zurück in die Lobby und noch ein Rennen
			Net.set_meta("nt_round", int(Net.get_meta("nt_round", 1)) + 1)
			get_tree().create_timer(2.0).timeout.connect(func() -> void: get_tree().change_scene_to_file("res://tests/net_test.tscn"))
		elif OS.get_environment("NETQUIT") != "":
			get_tree().create_timer(1.0).timeout.connect(get_tree().quit)


## Nur Tests (NETSHOT=<Sekunde im Rennen>|quali|wait|done): Foto nach Game.shot_path
var _ns_i := 0
var _ns_t := 0.0
func _net_shot() -> void:
	var list := OS.get_environment("NETSHOT").split(",")
	if _ns_i >= list.size():
		return
	var want := list[_ns_i]
	var ok := false
	match want:
		"quali":
			ok = hud.quali_p.visible
		"wait", "done":
			ok = state == want
		"qrace":
			ok = phase == "quali" and state == "race" and t > 8.0
		_:
			ok = phase == "race" and state == "race" and t >= want.to_float()
	if not ok:
		_ns_t = 0.0
		return
	_ns_t += get_process_delta_time()
	if _ns_t < 1.0:
		return
	var path := Game.shot_path.replace(".png", "_%d_%s.png" % [_ns_i, want])
	_ns_i += 1
	_ns_t = 0.0
	get_viewport().get_texture().get_image().save_png(path)
	print("NET Foto ", path)



# =====================================================================
#  Splitscreen (13.12., Dennis): 1 Spieler Vollbild, 2 übereinander, 3-4 in vier Fenstern.
#  Jedes Fenster ist ein SubViewport mit derselben 3D-Welt, eigener Kamera und eigener Anzeige.
#  Bei 3 Spielern zeigt das vierte Fenster eine Fernsehkamera auf den Führenden.
# =====================================================================
const KART_LAYER0 := 10   # Render-Ebene 10+i = Kart i (Quali: jeder sieht nur sich)

func _setup_split() -> void:
	var locals: Array[Kart] = []
	for k in karts:
		if k.human and k.dev != "":
			locals.append(k)
	if locals.size() < 2:
		return
	split_layer = CanvasLayer.new()
	split_layer.layer = -1
	add_child(split_layer)
	var world := get_viewport().find_world_3d()
	var n := locals.size()
	var slots := n if n != 3 else 4
	for j in slots:
		var box := SubViewportContainer.new()
		box.stretch = true
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		split_layer.add_child(box)
		var vp := SubViewport.new()
		vp.world_3d = world
		vp.size_2d_override_stretch = true
		vp.audio_listener_enable_3d = j == 0
		box.add_child(vp)
		var c: Camera3D
		if j == 0:
			c = cam
			c.reparent(vp)
		else:
			c = Camera3D.new()
			c.far = cam.far
			c.fov = cam.fov
			vp.add_child(c)
		c.current = true
		var kk: Kart = locals[j] if j < n else locals[0]
		var v := {"k": kk, "cam": c, "yaw": kk.a, "pos": Vector3(kk.pos.x, kk.hy, kk.pos.y) - Vector3(cos(kk.a), 0, sin(kk.a)) * CAM_BACK + Vector3.UP * CAM_UP,
			"look": 0.0, "dev": kk.dev if j < n else "-", "box": box, "vp": vp, "hud": null, "tv": j >= n}
		if j < n:
			var h := Hud.new()
			h.race = self
			h.kart = kk
			h.view_only = true
			vp.add_child(h)
			v["hud"] = h
		else:
			var tl := CanvasLayer.new()
			vp.add_child(tl)
			var lb := Game.label("TV", 44, Game.YEL, 10)
			lb.position = Vector2(48, 36)
			tl.add_child(lb)
			v["tv_l"] = lb
		views.append(v)
	get_viewport().disable_3d = true
	_kart_layers()
	_split_layout()
	get_viewport().size_changed.connect(_split_layout)


## Fenster anordnen: während Laden/Vorschau nur Spieler 1 als Vollbild
func _split_layout() -> void:
	if views.is_empty():
		return
	var full := state in ["loading", "preview", "ceremony"]
	var sz := get_viewport().get_visible_rect().size
	var rects: Array[Rect2] = []
	if views.size() == 2:
		rects = [Rect2(0, 0, sz.x, sz.y / 2.0), Rect2(0, sz.y / 2.0, sz.x, sz.y / 2.0)]
	else:
		var w := sz.x / 2.0
		var h := sz.y / 2.0
		rects = [Rect2(0, 0, w, h), Rect2(w, 0, w, h), Rect2(0, h, w, h), Rect2(w, h, w, h)]
	for j in views.size():
		var box: SubViewportContainer = views[j]["box"]
		var vp: SubViewport = views[j]["vp"]
		var r: Rect2 = Rect2(Vector2.ZERO, sz) if full else rects[j].grow(-2.0)
		box.visible = j == 0 or not full
		box.position = r.position
		box.size = r.size
		# Anzeige in halber Größe (Fenster ist halb so hoch wie der Bildschirm)
		vp.size_2d_override = Vector2i(r.size * (1.0 if full else 2.0))
	_split_full = full


var _split_full := true

func _split_tick() -> void:
	if views.is_empty():
		return
	var full := state in ["loading", "preview", "ceremony"]
	if full != _split_full:
		_split_layout()
	for v in views:
		if v["tv"]:
			# Fernsehkamera: Führender (in der Quali der schnellste Mensch)
			var lead: Kart = null
			for k in rank_order():
				if phase != "quali" or (k.human and k.dev != ""):
					lead = k
					break
			v["k"] = lead if lead != null else me
			(v["tv_l"] as Label).text = ("TV · %s" % lead.nick) if lead != null else "TV"
	# Quali: jeder sieht nur sich (Render-Ebenen je Kart)
	for v in views:
		var c: Camera3D = v["cam"]
		var mask := 0xFFFFF & ~(1 << (2 + (v["k"] as Kart).i))
		if phase == "quali":
			for k in karts:
				if k != v["k"] and not (v["tv"] and k.human):
					mask &= ~(1 << (KART_LAYER0 + k.i))
					mask &= ~(1 << (2 + k.i))
		c.cull_mask = mask


## Alle sichtbaren Teile eines Karts auf seine eigene Render-Ebene legen (Splitscreen-Quali)
func _kart_layers() -> void:
	for k in karts:
		for n in k.node.find_children("*", "VisualInstance3D", true, false):
			(n as VisualInstance3D).layers = 1 << (KART_LAYER0 + k.i)
		if k.human and k.dev != "":
			# Namensschild für die Mitspieler (Ebene 2+i: im eigenen Fenster ausgeblendet)
			var l := Label3D.new()
			l.text = k.nick
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.font_size = 44
			l.pixel_size = 0.0007
			l.fixed_size = true
			l.outline_size = 10
			l.position = Vector3(0, 2.2, 0)
			l.modulate = k.col.lightened(0.3)
			l.layers = 1 << (2 + k.i)
			k.node.add_child(l)
