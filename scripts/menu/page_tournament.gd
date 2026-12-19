class_name PageTournament
extends MenuPage
## Testturniere der Closed Alpha (Dennis 19.12.): So. 27.12. um 18 und 20 Uhr auf dem Kurvenfieber-Server.
## Anmeldung = 15 Minuten vorher dem Turnier-Raum beitreten. 10 Fahrer (Bots füllen auf), 5 Stufen mit
## Quali + Rennen: 10 -> 8 -> 6 -> 5 -> 3, Finale Hauptstadt (4 Runden, 2 Pflichtstopps, nach Runde 3
## scheidet der Letzte aus). Ablauf auf dem Server: scripts/net.gd (_tour_*).

const STAGES := [
	{"n": 10, "out": 2, "name": "RUNDE 1"},
	{"n": 8, "out": 2, "name": "RUNDE 2"},
	{"n": 6, "out": 1, "name": "RUNDE 3"},
	{"n": 5, "out": 2, "name": "HALBFINALE"},
	{"n": 3, "out": 0, "name": "FINALE"},
]
const PRIZES := [
	["1", "Exklusiver Sieger-Skin (alle Fahrzeuge) · Titel · 3 Loot-Boxen · 5.000 Credits", "ffc93c"],
	["2", "2 Loot-Boxen · 2.500 Credits", "d8e1ea"],
	["3", "1 Loot-Box · 1.000 Credits", "d0894a"],
]

var phase := "off"        # off, connect, room
var dates: Array[Label] = []
var left_box: VBoxContainer
var count_l: Label
var head_l: Label
var state_l: Label
var join: MenuEntry
var list_box: VBoxContainer
var cards: Array[MenuTile] = []
var _built_key := ""


## Termine als Text und Zustand: [{at, label, state ("bald", "anmeldung", "laeuft", "vorbei"), left}]
static func schedule() -> Array:
	var now := int(Time.get_unix_time_from_system())
	var out := []
	var ci := Net.tour_checkin()
	for at in Net.tour_times():
		var st := "bald"
		if now >= int(at) + 3 * 3600:
			st = "vorbei"
		elif now >= int(at):
			st = "laeuft"
		elif now >= int(at) - ci:
			st = "anmeldung"
		var d := Time.get_datetime_dict_from_unix_time(int(at) + _tz_bias(int(at)))
		out.append({"at": int(at), "label": "%02d.%02d. · %02d:%02d Uhr" % [d["day"], d["month"], d["hour"], d["minute"]], "state": st, "left": int(at) - now})
	return out


## Versatz der Ortszeit (Turnierzeiten sind deutsche Zeit, angezeigt in der Zeit des PCs)
static func _tz_bias(_at: int) -> int:
	return int(Time.get_time_zone_from_system().get("bias", 60)) * 60


static func fmt_left(secs: int) -> String:
	secs = maxi(0, secs)
	if secs >= 86400:
		return "%d T %02d:%02d:%02d" % [secs / 86400, (secs / 3600) % 24, (secs / 60) % 60, secs % 60]
	return "%d:%02d:%02d" % [secs / 3600, (secs / 60) % 60, secs % 60]


## Kurztext für die Online-Kachel
static func tile_text() -> String:
	for e in schedule():
		match str(e["state"]):
			"anmeldung":
				return "ANMELDUNG OFFEN"
			"laeuft":
				return "LÄUFT GERADE"
			"bald":
				return "NOCH " + fmt_left(int(e["left"]))
	return ""


func build() -> void:
	title = "TESTTURNIERE"
	crumb = "ONLINE · CLOSED ALPHA"
	shot = "wide"
	blur = true
	show_car = false
	Net.lobby_changed.connect(_on_lobby)
	Net.connect_failed.connect(_on_failed)
	Net.disconnected.connect(func(reason: String) -> void:
		if phase == "room" and is_visible_in_tree():
			m.deny(reason)
			phase = "off"
			_rebuild())
	# links: Termin, Zustand, Teilnehmer
	var card := MenuUI.panel(30, 20)
	card.position = Vector2(92, 236)
	card.custom_minimum_size = Vector2(760, 0)
	add_child(card)
	left_box = MenuUI.vbox(6)
	card.add_child(left_box)
	var tier := MenuUI.hbox(12)
	tier.add_child(MenuUI.badge("SO. 27.12.", MenuUI.GOLD))
	for e in schedule():
		var l := MenuUI.lbl("", 20, MenuUI.MUTED, "b")
		tier.add_child(l)
		dates.append(l)
	left_box.add_child(tier)
	head_l = MenuUI.lbl("", 22, MenuUI.MUTED, "b")
	left_box.add_child(head_l)
	count_l = MenuUI.title("0:00:00", 96)
	left_box.add_child(count_l)
	state_l = MenuUI.wrap(MenuUI.lbl("", 21, MenuUI.TEXT, "s"), 700)
	left_box.add_child(state_l)
	left_box.add_child(MenuUI.spacer(4))
	join = MenuEntry.make(0, "ANMELDEN", "", "", 520, 64)
	join.pressed.connect(_join)
	left_box.add_child(join)
	list_box = MenuUI.vbox(3)
	left_box.add_child(list_box)
	# rechts: Preise
	var pr := MenuUI.panel(26, 20)
	pr.position = Vector2(900, 236)
	pr.custom_minimum_size = Vector2(920, 0)
	add_child(pr)
	var pv := MenuUI.vbox(10)
	pr.add_child(pv)
	pv.add_child(section("Preise für die Top 3"))
	for p in PRIZES:
		var h := MenuUI.hbox(16)
		var b := Panel.new()
		b.custom_minimum_size = Vector2(54, 54)
		b.add_theme_stylebox_override("panel", MenuUI.box(Color(p[2]), 27, 0, Color.TRANSPARENT, 0))
		var nl := MenuUI.lbl(p[0], 32, MenuUI.INK, "t")
		nl.set_anchors_preset(Control.PRESET_FULL_RECT)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(nl)
		h.add_child(b)
		h.add_child(MenuUI.wrap(MenuUI.lbl(p[1], 23, MenuUI.TEXT, "s"), 800))
		pv.add_child(h)
	var sk := Skins.get_skin("lack_turniersieger")
	pv.add_child(MenuUI.wrap(MenuUI.lbl("Sieger-Skin \"%s\": bewegtes Gold, gibt es nur für die Sieger der Testturniere. Dazu der Titel \"%s\" und eine Discord-Rolle." % [sk.get("name", "Goldfieber"), Game.TITLES["testturnier_sieger"]], 19, MenuUI.MUTED, "s"), 860))
	pv.add_child(MenuUI.lbl("Bei weniger als 10 Anmeldungen füllen Bots auf.", 17, MenuUI.FAINT, "s"))
	# unten: Ablauf in 5 Karten
	var row := MenuUI.hbox(0)
	row.position = Vector2(92, 650)
	add_child(row)
	for i in STAGES.size():
		var s: Dictionary = STAGES[i]
		var fin := i == STAGES.size() - 1
		var ac := MenuUI.GOLD if fin else (MenuUI.RED if i == 3 else MenuUI.ORANGE)
		var sub := "%d Fahrer · Quali + Rennen" % s["n"]
		if fin:
			sub = "3 Fahrer · 4 Runden · 2 Pflichtstopps"
		var t := MenuTile.make(Vector2(300, 290), "ZUFALLSSTRECKE" if not fin else "HAUPTSTADT", sub, ac)
		t.set_image(MenuUI.load_tex("res://assets/ui/tracks/%d.jpg" % ([0, 3, 6, 4, 9][i])))
		t.focus_mode = Control.FOCUS_ALL
		var big := MenuUI.title(s["name"], 40 if not fin else 48, false)
		big.position = Vector2(16, 52)
		t.content.add_child(big)
		if s["out"] > 0:
			t.add_badge("%d SCHEIDEN AUS" % s["out"], MenuUI.RED, false)
		else:
			t.add_badge("NACH RUNDE 3 FLIEGT DER LETZTE", MenuUI.GOLD)
		t.pressed.connect(func() -> void: m.toast(_stage_text(i)))
		row.add_child(t)
		cards.append(t)
		if not fin:
			var arr := MenuUI.vbox(0)
			arr.alignment = BoxContainer.ALIGNMENT_CENTER
			arr.custom_minimum_size = Vector2(48, 290)
			var nl := MenuUI.lbl("%d" % STAGES[i + 1]["n"], 30, MenuUI.ORANGE_HI, "t")
			nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			arr.add_child(nl)
			var al := MenuUI.lbl("›", 54, MenuUI.ORANGE, "t")
			al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			arr.add_child(al)
			row.add_child(arr)


func enter(_a) -> void:
	if Net.active and Net.is_client() and str(Net.settings.get("_room", "")) == "tour":
		phase = "room"
	elif phase == "room":
		phase = "off"
	_rebuild()


func back() -> bool:
	if phase == "room":
		var running: bool = str(Net.settings.get("_phase", "")) in ["race", "break"] and int(_my_ent().get("out", 1)) == 0
		m.ask("Turnier verlassen?", "Du meldest dich ab." if not running else "Du bist noch im Turnier. Ein Bot fährt für dich weiter, du kannst wieder beitreten.", "VERLASSEN", func() -> void:
			phase = "off"
			Net.leave()
			m.back())
		return true
	if phase == "connect":
		phase = "off"
		Net.leave()
	return false


func _stage_text(i: int) -> String:
	var s: Dictionary = STAGES[i]
	if i == 4:
		return "Finale Hauptstadt: 4 Runden, 2 Pflichtstopps. Nach Runde 3 scheidet der Letzte aus."
	return "%s: %d Fahrer, Quali und Rennen, die letzten %d scheiden aus." % [s["name"].capitalize(), s["n"], s["out"]]


# ---------------------------------------------------------------- Raum
func _join() -> void:
	if phase == "room":
		m.toast("Du bist angemeldet. Das Turnier startet automatisch.", MenuUI.GREEN)
		return
	var cur := _current()
	if cur.is_empty() or str(cur["state"]) == "bald":
		m.deny("Die Anmeldung öffnet 15 Minuten vor dem Start")
		return
	phase = "connect"
	_rebuild()
	var addr: String = Game.server_addr if Game.server_addr != "" else Net.DEFAULT_SERVER
	var port := int(OS.get_environment("TOUR_PORT")) if OS.get_environment("TOUR_PORT") != "" else Net.TOUR_PORT
	Net.want_mode = "tour"
	if not Net.join(addr, port):
		m.deny(Net.last_error)
		phase = "off"
		_rebuild()


func _on_failed(reason: String) -> void:
	if not is_visible_in_tree() or phase == "off":
		return
	phase = "off"
	m.deny(reason)
	_rebuild()


func _on_lobby() -> void:
	if not is_visible_in_tree():
		return
	if phase == "connect" and Net.players.has(Net.my_id):
		phase = "room"
		MenuUI.sfx(self, "ok")
		m.toast("Angemeldet! Bleib im Spiel, das Turnier startet automatisch.", MenuUI.GREEN)
	_rebuild()


## Nächstes oder laufendes Turnier
func _current() -> Dictionary:
	for e in schedule():
		if str(e["state"]) != "vorbei":
			return e
	return {}


func _my_ent() -> Dictionary:
	for e in Net.settings.get("_ents", []):
		if not bool(e["bot"]) and int(e["peer"]) == Net.my_id:
			return e
	return {}


func _rebuild() -> void:
	if list_box == null:
		return
	for c in list_box.get_children():
		c.queue_free()
	var ph := str(Net.settings.get("_phase", "")) if phase == "room" else ""
	join.visible = phase != "room"
	join.ttl = "VERBINDE …" if phase == "connect" else "ANMELDEN"
	join.queue_redraw()
	if phase != "room":
		return
	var st := int(Net.settings.get("_stage", 0))
	for i in cards.size():
		var lit: bool = (ph in ["race", "break"] and i == st) or ph in ["checkin", "done", ""]
		cards[i].modulate = Color(1, 1, 1, 1.0 if lit else 0.55)
		var trs: Array = Net.settings.get("_tracks", [])
		if i < trs.size() and i < 4:
			cards[i].title_l.text = str(Track.LAYOUTS[int(trs[i])]["name"]).to_upper()
			cards[i].set_image(MenuUI.load_tex("res://assets/ui/tracks/%d.jpg" % int(trs[i])))
	match ph:
		"checkin":
			list_box.add_child(MenuUI.lbl("ANGEMELDET (%d)" % Net.players.size(), 19, MenuUI.ORANGE_HI, "b"))
			var names := []
			for id in Net.players:
				names.append(str(Net.players[id].get("name", "?")))
			list_box.add_child(MenuUI.wrap(MenuUI.lbl(", ".join(names), 21, MenuUI.TEXT, "s"), 700))
			list_box.add_child(MenuUI.lbl("Bots füllen auf 10 Fahrer auf.", 17, MenuUI.FAINT, "s"))
		"race", "break":
			list_box.add_child(MenuUI.lbl("NOCH IM TURNIER", 19, MenuUI.ORANGE_HI, "b"))
			var alive := []
			var out := []
			for e in Net.settings.get("_ents", []):
				if int(e["out"]) == 0:
					alive.append(str(e["name"]))
				else:
					out.append([int(e["out"]), str(e["name"])])
			list_box.add_child(MenuUI.wrap(MenuUI.lbl(", ".join(alive), 20, MenuUI.TEXT, "s"), 700))
			if not out.is_empty():
				out.sort()
				var txt := []
				for o in out:
					txt.append("%d. %s" % o)
				list_box.add_child(MenuUI.wrap(MenuUI.lbl("Ausgeschieden: " + ", ".join(txt), 17, MenuUI.FAINT, "s"), 700))
		"done":
			list_box.add_child(MenuUI.lbl("ENDSTAND", 19, MenuUI.GOLD, "b"))
			var all := []
			for e in Net.settings.get("_ents", []):
				all.append([int(e["out"]), str(e["name"]), int(e["peer"])])
			all.sort()
			for e in all:
				var c := MenuUI.GOLD if int(e[0]) == 1 else (MenuUI.ORANGE_HI if int(e[2]) == Net.my_id and int(e[2]) != 0 else MenuUI.TEXT)
				list_box.add_child(MenuUI.lbl("%d. %s" % [e[0], e[1]], 21 if int(e[0]) <= 3 else 18, c, "b" if int(e[0]) <= 3 else "s"))


func _process(_dt: float) -> void:
	if not visible:
		return
	var sch := schedule()
	for i in mini(sch.size(), dates.size()):
		var e: Dictionary = sch[i]
		dates[i].text = str(e["label"]).get_slice("·", 1).strip_edges() + {"vorbei": " ✓", "laeuft": " (läuft)", "anmeldung": " (Anmeldung)", "bald": ""}[str(e["state"])]
		dates[i].add_theme_color_override("font_color", MenuUI.FAINT if str(e["state"]) == "vorbei" else MenuUI.TEXT)
	var cur := _current()
	if phase == "room":
		var ph := str(Net.settings.get("_phase", ""))
		var left := maxf(0.0, Net.room_end - Time.get_ticks_msec() / 1000.0)
		var me := _my_ent()
		var st := int(Net.settings.get("_stage", 0))
		match ph:
			"checkin":
				head_l.text = "DU BIST ANGEMELDET · START IN"
				count_l.text = fmt_left(int(left))
				_state("Bleib im Spiel. Das Turnier startet automatisch mit der Quali von Runde 1.", MenuUI.GREEN)
			"race":
				head_l.text = str(STAGES[st]["name"]) + " LÄUFT"
				count_l.text = "%d / 5" % (st + 1)
				if not me.is_empty() and int(me["out"]) > 0:
					_state("Du bist ausgeschieden (Platz %d). Du kannst hier zuschauen, wie es weitergeht." % int(me["out"]), MenuUI.MUTED)
				else:
					_state("Die anderen fahren gerade.", MenuUI.MUTED)
			"break":
				head_l.text = "WEITER MIT " + str(STAGES[st]["name"]) + " IN"
				count_l.text = "%d" % ceili(left)
				if not me.is_empty() and int(me["out"]) > 0:
					_state("Du bist ausgeschieden: Platz %d von 10." % int(me["out"]), MenuUI.RED)
				else:
					_state("Du bist weiter! Gleich geht es los.", MenuUI.GREEN)
			"done":
				head_l.text = "TURNIER BEENDET"
				var pl := int(me.get("out", 0)) if not me.is_empty() else 0
				count_l.text = ("PLATZ %d" % pl) if pl > 0 else "ENDSTAND"
				if pl == 1:
					_state("Du hast gewonnen! Sieger-Skin (alle Fahrzeuge), Titel, 3 Loot-Boxen und 5.000 Credits sind freigeschaltet.", MenuUI.GOLD)
				elif pl >= 2 and pl <= 3:
					_state("Podium! Dein Preis ist gutgeschrieben.", MenuUI.GOLD)
				else:
					_state("Danke fürs Mitfahren!", MenuUI.MUTED)
			"closed":
				head_l.text = "TURNIER-RAUM"
				count_l.text = fmt_left(int(cur.get("left", 0))) if not cur.is_empty() else "DANKE!"
				_state("Du bist im Raum und automatisch dabei, sobald die nächste Anmeldung öffnet." if not cur.is_empty() else "Die Testturniere sind vorbei.", MenuUI.MUTED)
			_:
				head_l.text = "VERBINDUNG …"
				count_l.text = ""
				_state("", MenuUI.MUTED)
		return
	if cur.is_empty():
		head_l.text = "DIE TESTTURNIERE SIND VORBEI"
		count_l.text = "DANKE!"
		_state("Weitere Turniere kommen nach der Closed Alpha.", MenuUI.MUTED)
		return
	var stt := str(cur["state"])
	if stt == "bald":
		head_l.text = "NÄCHSTES TESTTURNIER · " + str(cur["label"]).to_upper()
		count_l.text = fmt_left(int(cur["left"]) )
		var ci := Net.tour_checkin() / 60
		_state("Anmeldung öffnet %d Minuten vor dem Start: dann hier ANMELDEN drücken und im Spiel bleiben." % ci, MenuUI.MUTED)
	elif stt == "anmeldung":
		head_l.text = "ANMELDUNG OFFEN · START IN"
		count_l.text = fmt_left(int(cur["left"]))
		_state("Jetzt anmelden! Bots füllen auf 10 Fahrer auf.", MenuUI.GREEN)
	else:
		head_l.text = "TURNIER LÄUFT"
		count_l.text = "LIVE"
		_state("Anmeldung geschlossen. Wer angemeldet war, kann wieder beitreten.", MenuUI.ORANGE_HI)


func _state(txt: String, col: Color) -> void:
	state_l.text = txt
	state_l.add_theme_color_override("font_color", col)


func prompts() -> Array:
	if phase == "room":
		return [["back", "Turnier verlassen"]]
	return [["ok", "Anmelden"], ["back", "Zurück"]]


func first_focus() -> Control:
	return join if join.visible else (cards[0] if not cards.is_empty() else null)
