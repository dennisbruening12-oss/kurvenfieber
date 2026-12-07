extends Node
## Globale Einstellungen, Eingabebelegung, Theme. Läuft als Autoload "Game".

const YEL := Color("f5c518")
const RED := Color("e5482f")
const GRN := Color("2fbf71")
const SAVE_PATH := "user://settings.cfg"

var bots := 1          # 0 = allein, 1 = gegen 1 Bot, 7 = gegen 7 Bots (max. 8 Karts)
var laps := 0          # 0 = Rundenzahl der Strecke, sonst feste Zahl (Tests)
var laps_adj := 0      # Menü: -1 kurz, 0 normal, +1 lang
var difficulty := 1    # 0 leicht, 1 normal, 2 schwer
var vehicle := 0       # Index in Vehicles.LIST (Garage)
var paint := Color("f5c518")  # Lackfarbe des eigenen Fahrzeugs (Garage)
var mode := "cup"      # cup, single, time
var track_sel := 0     # Strecke für Einzelrennen und Zeitrennen
var intro_shown := false
var best_times := {}   # Strecken-Index -> beste Gesamtzeit im Zeitrennen
const TIME_TRIAL_LAPS := 3

# ---------- Cups und Story: 3 Cups à 3 Strecken plus Finale (Kapitel aus data/tracks.json) ----------
const CUP_NAMES := ["Bergland-Cup", "Küsten-Cup", "Städte-Cup", "Hauptstadt-Finale"]
const CUP_SUB := ["Kapitel 1 · Aufbruch", "Kapitel 2 · Ans Meer", "Kapitel 3 · Die großen Städte", "Kapitel 4 · Das Finale"]
## Story: Reise durch das erfundene Land Velaria, vom Bergdorf bis in die Hauptstadt Aurelia.
const STORY_IN := [
	"Velaria, ein kleines Land zwischen Bergen und Meer. Einmal im Jahr startet hier die große Kurvenfieber-Tour: vom Bergdorf bis in die Hauptstadt Aurelia. Du bist der Neuling mit der Startnummer 8. Niemand rechnet mit dir.",
	"Das Bergland liegt hinter dir. Die Tour zieht weiter ans Meer: Klippen, Strand und der größte Hafen des Landes. Die Favoriten haben dich jetzt auf dem Zettel.",
	"Die Tour erreicht die großen Städte. Enge Gassen, Straßenbahnen und Lichter bis in die Nacht. Wer hier besteht, darf zum Gipfelsturm und dann ins Finale.",
	"Aurelia, die Hauptstadt. Das Stadion ist ausverkauft, das ganze Land schaut zu. Ein Rennen, alles oder nichts.",
]
const STORY_OUT := [
	"Das Bergland gehört dir! Im Dorf erzählt man sich schon von der Nummer 8. Nächster Halt: die Küste.",
	"Salz in der Luft und ein Pokal mehr im Kofferraum. Die Städte warten.",
	"Die Städte jubeln. Nur noch die Hauptstadt fehlt.",
	"Du hast die Kurvenfieber-Tour gewonnen! Ganz Velaria feiert die Nummer 8.",
]
const STORY_FAIL := "Knapp daneben. Für das nächste Kapitel brauchst du einen Platz auf dem Podest. Versuch es noch einmal!"
const POINTS := [10, 8, 6, 5, 4, 3, 2, 1]
var cup_sel := 0          # gewählter Cup (Index in cups())
var story_done := 0       # Anzahl freigeschalteter Kapitel über 1 hinaus (Podest im Cup schaltet den nächsten frei)
var cup_best := {}        # Cup-Index -> bester Gesamtplatz
var weather := "auto"     # auto, tag, abend, nacht, regen
# ---------- Garage: Credits und Upgrades ----------
const START_CREDITS := 1500
const RACE_CREDITS := [500, 400, 330, 270, 220, 180, 150, 120]   # pro Platz im Rennen gegen Bots
const UPGRADE_KEYS := [["acc", "Beschleunigung"], ["top", "Höchsttempo"], ["handling", "Handling"], ["weight", "Robustheit"], ["fuel", "Sparsamkeit"]]
var credits := START_CREDITS
var upgrades := {}        # Fahrzeug-id -> {acc: Stufe, top: ..., handling, weight, fuel}
var last_credits := 0     # Credits aus dem letzten Rennen (für die Ergebnisanzeige)
var cup_idx := 0
var cup_points: Array[int] = []
var cup_log: Array = []   # pro Rennen: Array der Kart-Indizes in Zielreihenfolge
var autopilot := false # nur für automatische Tests: Spieler-Kart fährt per KI
var autotest := 0.0    # nur für automatische Tests: Sekunden Simulation ohne Bild
var shot := 0.0        # nur für automatische Tests: nach x Sekunden Bildschirmfoto speichern
var shot_path := "user://shot.png"
var shot_when := ""      # nur Tests: "fly" (Kanonenflug) oder "wet" (unter Wasser) statt fester Zeit


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	load_settings()
	for a in OS.get_cmdline_user_args():
		if a == "--autopilot":
			autopilot = true
		elif a.begins_with("--autotest="):
			autotest = a.split("=")[1].to_float()
		elif a.begins_with("--shot="):
			shot = a.split("=")[1].to_float()
		elif a.begins_with("--shotwhen="):
			shot_when = a.split("=")[1]
		elif a.begins_with("--shotpath="):
			shot_path = a.split("=")[1]
		elif a.begins_with("--bots="):
			bots = a.split("=")[1].to_int()
		elif a.begins_with("--laps="):
			laps = a.split("=")[1].to_int()
		elif a.begins_with("--track="):
			var tv := a.split("=")[1].to_int()
			if tv < 0:
				mode = "cup"
			else:
				mode = "single"
				track_sel = tv
		elif a.begins_with("--mode="):
			mode = a.split("=")[1]
		elif a.begins_with("--cup="):
			cup_sel = a.split("=")[1].to_int()
		elif a.begins_with("--weather="):
			weather = a.split("=")[1]


# ---------- Eingabe: Tastatur + Gamepad (Xbox, PS4/PS5 über SDL-Belegung) ----------
func _setup_input() -> void:
	_act("gas", [_key(KEY_W), _key(KEY_UP), _jb(JOY_BUTTON_A), _ja(JOY_AXIS_TRIGGER_RIGHT, 1.0)], 0.1)
	_act("brake", [_key(KEY_S), _key(KEY_DOWN), _jb(JOY_BUTTON_B), _ja(JOY_AXIS_TRIGGER_LEFT, 1.0)], 0.1)
	_act("steer_left", [_key(KEY_A), _key(KEY_LEFT), _jb(JOY_BUTTON_DPAD_LEFT), _ja(JOY_AXIS_LEFT_X, -1.0)], 0.15)
	_act("steer_right", [_key(KEY_D), _key(KEY_RIGHT), _jb(JOY_BUTTON_DPAD_RIGHT), _ja(JOY_AXIS_LEFT_X, 1.0)], 0.15)
	_act("item", [_key(KEY_SPACE), _key(KEY_E), _jb(JOY_BUTTON_LEFT_STICK), _jb(JOY_BUTTON_X), _jb(JOY_BUTTON_RIGHT_SHOULDER)], 0.5)
	_act("drift", [_key(KEY_SHIFT), _key(KEY_Q), _jb(JOY_BUTTON_LEFT_SHOULDER)], 0.5)
	# Menüs: Kreuz/A bestätigt, Kreis/B zurück (zusätzlich zu Enter/Esc)
	InputMap.action_add_event("ui_accept", _jb(JOY_BUTTON_A))
	InputMap.action_add_event("ui_cancel", _jb(JOY_BUTTON_B))
	_act("pause", [_key(KEY_ESCAPE), _key(KEY_P), _jb(JOY_BUTTON_START)], 0.5)
	var alt_enter := _key(KEY_ENTER)
	alt_enter.alt_pressed = true
	_act("toggle_fullscreen", [_key(KEY_F11), alt_enter], 0.5)


func _act(action: String, events: Array, dz: float) -> void:
	if InputMap.has_action(action):
		InputMap.erase_action(action)
	InputMap.add_action(action, dz)
	for e in events:
		InputMap.action_add_event(action, e)


func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e


func _jb(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e


func _ja(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	return e


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		toggle_fullscreen()


func toggle_fullscreen() -> void:
	var m := DisplayServer.window_get_mode()
	if m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func pad_name() -> String:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return ""
	return Input.get_joy_name(pads[0])


func rumble(weak: float, strong: float, dur: float) -> void:
	for d in Input.get_connected_joypads():
		Input.start_joy_vibration(d, weak, strong, dur)


func is_cup() -> bool:
	return mode == "cup" or mode == "story"


func is_story() -> bool:
	return mode == "story"


var _cups: Array = []


## Cups aus den Kapiteln der Strecken: [{name, sub, tracks}]
func cups() -> Array:
	if _cups.is_empty():
		for c in CUP_NAMES.size():
			_cups.append({"name": CUP_NAMES[c], "sub": CUP_SUB[c], "tracks": []})
		for i in Track.LAYOUTS.size():
			var ch: int = clampi(int(Track.LAYOUTS[i].get("chapter", 1)) - 1, 0, CUP_NAMES.size() - 1)
			_cups[ch]["tracks"].append(i)
	return _cups


func cup_tracks() -> Array:
	return cups()[cup_sel]["tracks"]


func cup_unlocked(c: int) -> bool:
	return c <= story_done


## Cup beendet: Platz merken, bei Podest das nächste Kapitel freischalten. Gibt true zurück, wenn neu freigeschaltet.
func finish_cup(place: int) -> bool:
	cup_best[cup_sel] = mini(cup_best.get(cup_sel, 99), place)
	var unlocked := false
	if place <= 3 and cup_sel + 1 > story_done and cup_sel + 1 < cups().size():
		story_done = cup_sel + 1
		unlocked = true
	save_settings()
	return unlocked


func veh_upgrades(index: int) -> Dictionary:
	return upgrades.get(Vehicles.LIST[index]["id"], {})


## Kosten der nächsten Stufe (0 = schon maximal)
func upgrade_cost(index: int, key: String) -> int:
	var lv: int = veh_upgrades(index).get(key, 0)
	if lv >= Vehicles.UPGRADE_MAX:
		return 0
	return 250 * (lv + 1)


func buy_upgrade(index: int, key: String) -> bool:
	var c := upgrade_cost(index, key)
	if c <= 0 or credits < c:
		return false
	var id: String = Vehicles.LIST[index]["id"]
	var u: Dictionary = upgrades.get(id, {}).duplicate()
	u[key] = int(u.get(key, 0)) + 1
	upgrades[id] = u
	credits -= c
	save_settings()
	return true


## Credits für ein Rennen: nach Platz, Zeitrennen pauschal, allein ohne Gegner weniger
func race_reward(place: int, field: int) -> int:
	if is_time_trial() or field <= 1:
		return 100
	var base: int = RACE_CREDITS[clampi(place - 1, 0, RACE_CREDITS.size() - 1)]
	if field < 8:
		base = int(base * 0.6)
	return int(base * [0.8, 1.0, 1.3][clampi(difficulty, 0, 2)])


## Tageszeit/Wetter einer Strecke: Einstellung oder abwechselnd (Strecke gibt Nacht vor)
func weather_for(track_id: int) -> String:
	if weather != "auto":
		return weather
	var L: Dictionary = Track.LAYOUTS[track_id]
	if L.get("night", false):
		return "nacht"
	if L.has("weather"):
		return L["weather"]
	return ["tag", "tag", "abend", "tag", "regen"][track_id % 5]


func is_time_trial() -> bool:
	return mode == "time"


## Anzahl Gegner im aktuellen Modus
func race_bots() -> int:
	return 0 if is_time_trial() else bots


func current_track() -> int:
	if is_cup():
		var tr: Array = cup_tracks()
		return tr[clampi(cup_idx, 0, tr.size() - 1)]
	return track_sel


## Rundenzahl: jede Strecke hat ihre eigene (2 bis 5 Runden, Rennen ca. 3 bis 4:30 min)
func laps_for(track_id: int) -> int:
	var base: int = int(Track.LAYOUTS[track_id].get("laps", 3))
	if is_time_trial():
		return maxi(1, base - 2)
	if laps > 0:
		return laps
	return clampi(base + laps_adj, 2, 6)


## Tempo-Faktor der Bots je nach Schwierigkeit
func bot_skill() -> float:
	return [0.93, 0.99, 1.03][clampi(difficulty, 0, 2)]


var _lens := {}


func track_len(track_id: int) -> float:
	if not _lens.has(track_id):
		_lens[track_id] = Track.new(track_id).L
	return _lens[track_id]


func start_cup() -> void:
	cup_idx = 0
	cup_points.clear()
	cup_points.resize(race_bots() + 1)
	cup_points.fill(0)
	cup_log.clear()


## Punkte für ein Rennen vergeben. order = Kart-Indizes in Zielreihenfolge.
func award(order: Array) -> void:
	if cup_points.size() != order.size():
		cup_points.resize(order.size())
	for p in order.size():
		cup_points[order[p]] += POINTS[p] if p < POINTS.size() else 0
	cup_log.append(order)


## Gesamtwertung: Kart-Indizes nach Punkten (bei Gleichstand zählt das letzte Rennen)
func standings() -> Array:
	var idx := []
	for i in cup_points.size():
		idx.append(i)
	var last: Array = cup_log[cup_log.size() - 1] if not cup_log.is_empty() else []
	idx.sort_custom(func(a: int, b: int) -> bool:
		if cup_points[a] != cup_points[b]:
			return cup_points[a] > cup_points[b]
		return last.find(a) < last.find(b))
	return idx


# ---------- Einstellungen speichern ----------
func save_settings() -> void:
	var c := ConfigFile.new()
	c.set_value("race", "bots", bots)
	c.set_value("race", "laps_adj", laps_adj)
	c.set_value("race", "difficulty", difficulty)
	c.set_value("race", "track", track_sel)
	c.set_value("race", "mode", mode)
	c.set_value("garage", "vehicle", vehicle)
	c.set_value("garage", "paint", paint)
	c.set_value("records", "best_times_v2", best_times)
	c.set_value("story", "done", story_done)
	c.set_value("story", "cup_best", cup_best)
	c.set_value("race", "cup", cup_sel)
	c.set_value("race", "weather", weather)
	c.set_value("garage", "credits", credits)
	c.set_value("garage", "upgrades", upgrades)
	c.save(SAVE_PATH)


func load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(SAVE_PATH) == OK:
		var b: int = c.get_value("race", "bots", 1)
		if b in [0, 1, 7]:
			bots = b
		laps_adj = clampi(c.get_value("race", "laps_adj", 0), -1, 1)
		difficulty = clampi(c.get_value("race", "difficulty", 1), 0, 2)
		var tr: int = c.get_value("race", "track", 0)
		if tr >= 0 and tr < Track.LAYOUTS.size():
			track_sel = tr
		var md: String = c.get_value("race", "mode", "cup")
		if md in ["cup", "single", "time", "story"]:
			mode = md
		vehicle = clampi(c.get_value("garage", "vehicle", 0), 0, 6)
		paint = c.get_value("garage", "paint", paint)
		best_times = c.get_value("records", "best_times_v2", {})
		story_done = clampi(c.get_value("story", "done", 0), 0, CUP_NAMES.size() - 1)
		cup_best = c.get_value("story", "cup_best", {})
		cup_sel = clampi(c.get_value("race", "cup", 0), 0, CUP_NAMES.size() - 1)
		credits = maxi(0, c.get_value("garage", "credits", START_CREDITS))
		upgrades = c.get_value("garage", "upgrades", {})
		var w: String = c.get_value("race", "weather", "auto")
		if w in ["auto", "tag", "abend", "nacht", "regen"]:
			weather = w


# ---------- Gemeinsames Aussehen der Menüs ----------
func sb(c: Color, r: int = 12, border: int = 0, bc: Color = Color.TRANSPARENT, margin: float = 14.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	if border > 0:
		s.set_border_width_all(border)
		s.border_color = bc
	s.set_content_margin_all(margin)
	return s


func make_theme() -> Theme:
	var th := Theme.new()
	th.set_font_size("font_size", "Button", 30)
	th.set_stylebox("normal", "Button", sb(Color("24382b"), 12, 3, Color("3e5d48")))
	th.set_stylebox("hover", "Button", sb(Color("2e4a37"), 12, 3, YEL))
	th.set_stylebox("pressed", "Button", sb(RED, 12, 3, RED))
	th.set_stylebox("hover_pressed", "Button", sb(RED, 12, 3, YEL))
	th.set_stylebox("focus", "Button", sb(Color(0, 0, 0, 0), 12, 5, YEL))
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		th.set_color(n, "Button", Color.WHITE)
	th.set_stylebox("panel", "PanelContainer", sb(Color(0.086, 0.15, 0.11, 0.95), 18, 4, YEL, 28.0))
	th.set_font_size("font_size", "Label", 26)
	return th


func label(txt: String, size: int, col: Color = Color.WHITE, outline: int = 6) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	return l
