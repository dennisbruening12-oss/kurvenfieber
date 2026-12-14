class_name Controls
extends RefCounted
## Tastenbelegung: pro Aktion eine Haupt- und eine Alternativbelegung, getrennt für Controller und Tastatur.
## Jede Taste darf pro Gerät nur einmal vergeben sein (wird sie neu vergeben, verliert die alte Aktion sie).
## Eine Belegung ist ein Dictionary: {"t": "key", "c": Keycode} | {"t": "btn", "c": JoyButton} | {"t": "axis", "c": JoyAxis, "v": -1/1}

const ACTIONS := [
	["gas", "Gas", 0.1],
	["brake", "Bremsen / Rückwärts", 0.1],
	["steer_left", "Links lenken", 0.15],
	["steer_right", "Rechts lenken", 0.15],
	["drift", "Driften", 0.5],
	["item", "Gadget benutzen", 0.5],
	["look_back", "Nach hinten schauen", 0.5],
	["box_return", "Zur Box zurück (lang halten)", 0.5],
	["pause", "Pause", 0.5],
]

static func defaults() -> Dictionary:
	return {
		"pad": {
			"gas": [_ax(JOY_AXIS_TRIGGER_RIGHT, 1), _bt(JOY_BUTTON_A)],
			"brake": [_ax(JOY_AXIS_TRIGGER_LEFT, 1), {}],
			"steer_left": [_ax(JOY_AXIS_LEFT_X, -1), _bt(JOY_BUTTON_DPAD_LEFT)],
			"steer_right": [_ax(JOY_AXIS_LEFT_X, 1), _bt(JOY_BUTTON_DPAD_RIGHT)],
			"drift": [_bt(JOY_BUTTON_X), _bt(JOY_BUTTON_LEFT_SHOULDER)],
			"item": [_bt(JOY_BUTTON_LEFT_STICK), _bt(JOY_BUTTON_B)],
			"look_back": [_bt(JOY_BUTTON_RIGHT_STICK), {}],
			"box_return": [_bt(JOY_BUTTON_Y), {}],
			"pause": [_bt(JOY_BUTTON_START), {}],
		},
		"key": {
			"gas": [_ky(KEY_W), _ky(KEY_UP)],
			"brake": [_ky(KEY_S), _ky(KEY_DOWN)],
			"steer_left": [_ky(KEY_A), _ky(KEY_LEFT)],
			"steer_right": [_ky(KEY_D), _ky(KEY_RIGHT)],
			"drift": [_ky(KEY_SHIFT), _ky(KEY_Q)],
			"item": [_ky(KEY_SPACE), _ky(KEY_E)],
			"look_back": [_ky(KEY_C), {}],
			"box_return": [_ky(KEY_R), {}],
			"pause": [_ky(KEY_ESCAPE), _ky(KEY_P)],
		},
	}


static func _ax(a: int, v: int) -> Dictionary:
	return {"t": "axis", "c": a, "v": v}


static func _bt(b: int) -> Dictionary:
	return {"t": "btn", "c": b}


static func _ky(k: int) -> Dictionary:
	return {"t": "key", "c": k}


static func same(a: Dictionary, b: Dictionary) -> bool:
	if a.is_empty() or b.is_empty():
		return false
	return a["t"] == b["t"] and int(a["c"]) == int(b["c"]) and int(a.get("v", 0)) == int(b.get("v", 0))


## Belegung setzen; dieselbe Taste wird bei allen anderen Aktionen/Spalten des Geräts entfernt.
static func assign(binds: Dictionary, dev: String, action: String, slot: int, b: Dictionary) -> void:
	for a in binds[dev]:
		for s in 2:
			if same(binds[dev][a][s], b):
				binds[dev][a][s] = {}
	binds[dev][action][slot] = b


## Eingabe-Ereignis in eine Belegung umwandeln (für die Abfrage "Taste drücken"); leer = ignorieren
static func from_event(e: InputEvent, dev: String) -> Dictionary:
	if dev == "key" and e is InputEventKey and e.pressed and not e.echo:
		var kc: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		return _ky(kc)
	if dev == "pad" and e is InputEventJoypadButton and e.pressed:
		return _bt(e.button_index)
	if dev == "pad" and e is InputEventJoypadMotion and absf(e.axis_value) > 0.6:
		return _ax(e.axis, 1 if e.axis_value > 0.0 else -1)
	return {}


static func to_event(b: Dictionary) -> InputEvent:
	match String(b.get("t", "")):
		"key":
			var k := InputEventKey.new()
			k.physical_keycode = int(b["c"])
			return k
		"btn":
			var j := InputEventJoypadButton.new()
			j.button_index = int(b["c"])
			return j
		"axis":
			var m := InputEventJoypadMotion.new()
			m.axis = int(b["c"])
			m.axis_value = float(b["v"])
			return m
	return null


## InputMap aus den Belegungen neu aufbauen
static func apply(binds: Dictionary) -> void:
	for a in ACTIONS:
		var name: String = a[0]
		if InputMap.has_action(name):
			InputMap.erase_action(name)
		InputMap.add_action(name, a[2])
		for dev in ["pad", "key"]:
			for b in binds[dev].get(name, [{}, {}]):
				var ev := to_event(b)
				if ev != null:
					InputMap.action_add_event(name, ev)


## Fehlende Aktionen aus den Standardwerten ergänzen (nach dem Laden alter Speicherstände)
static func complete(binds: Dictionary) -> Dictionary:
	var d := defaults()
	for dev in d:
		if not binds.has(dev) or not binds[dev] is Dictionary:
			binds[dev] = d[dev]
			continue
		for a in d[dev]:
			if not binds[dev].has(a) or not binds[dev][a] is Array or binds[dev][a].size() != 2:
				binds[dev][a] = d[dev][a]
	return binds


const PAD_BTN := {
	JOY_BUTTON_A: "Kreuz", JOY_BUTTON_B: "Kreis", JOY_BUTTON_X: "Quadrat", JOY_BUTTON_Y: "Dreieck",
	JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_START: "Options", JOY_BUTTON_BACK: "Create", JOY_BUTTON_GUIDE: "PS-Taste", JOY_BUTTON_TOUCHPAD: "Touchpad",
	JOY_BUTTON_DPAD_UP: "Steuerkreuz ↑", JOY_BUTTON_DPAD_DOWN: "Steuerkreuz ↓", JOY_BUTTON_DPAD_LEFT: "Steuerkreuz ←", JOY_BUTTON_DPAD_RIGHT: "Steuerkreuz →",
}


static func label(b: Dictionary) -> String:
	match String(b.get("t", "")):
		"key":
			return OS.get_keycode_string(int(b["c"]))
		"btn":
			return PAD_BTN.get(int(b["c"]), "Taste %d" % int(b["c"]))
		"axis":
			var a := int(b["c"])
			var v := int(b["v"])
			match a:
				JOY_AXIS_TRIGGER_LEFT:
					return "L2"
				JOY_AXIS_TRIGGER_RIGHT:
					return "R2"
				JOY_AXIS_LEFT_X:
					return "Linker Stick " + ("→" if v > 0 else "←")
				JOY_AXIS_LEFT_Y:
					return "Linker Stick " + ("↓" if v > 0 else "↑")
				JOY_AXIS_RIGHT_X:
					return "Rechter Stick " + ("→" if v > 0 else "←")
				JOY_AXIS_RIGHT_Y:
					return "Rechter Stick " + ("↓" if v > 0 else "↑")
			return "Achse %d" % a
	return "–"


## Splitscreen: Stärke einer Aktion (0..1) nur für ein Gerät ("kbm" = Tastatur, "pad:N" = Controller N)
static func strength(action: String, dev: String) -> float:
	var binds: Dictionary = Game.binds
	var dz := 0.15
	for a in ACTIONS:
		if a[0] == action:
			dz = a[2]
	var best := 0.0
	if dev == "kbm":
		for b in binds.get("key", {}).get(action, []):
			if b is Dictionary and b.get("t", "") == "key" and Input.is_physical_key_pressed(int(b["c"])):
				best = 1.0
		return best
	var pad := dev.substr(4).to_int() if dev.begins_with("pad:") else 0
	for b in binds.get("pad", {}).get(action, []):
		if not (b is Dictionary) or b.is_empty():
			continue
		if b["t"] == "btn" and Input.is_joy_button_pressed(pad, int(b["c"])):
			best = 1.0
		elif b["t"] == "axis":
			var v := Input.get_joy_axis(pad, int(b["c"])) * float(b["v"])
			if v > dz:
				best = maxf(best, clampf((v - dz) / (1.0 - dz), 0.0, 1.0))
	return best


static func pressed(action: String, dev: String) -> bool:
	return strength(action, dev) > 0.5


## Controller-Nummer eines Geräts (-1 = Tastatur)
static func pad_of(dev: String) -> int:
	return dev.substr(4).to_int() if dev.begins_with("pad:") else -1
