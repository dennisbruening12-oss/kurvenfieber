extends MenuPage
## Casual online (Closed Alpha, Dennis 19.12.): Raum auf dem Kurvenfieber-Server suchen und beitreten.
## Ablauf: Matchmaking über kurvenfieber.eu (freier oder passender Raum) -> Verbindung zum Raum-Server
## -> Startraum mit Timer, Fahrerliste und Abstimmung (2 Strecken + zufällig) -> Rennen startet
## automatisch (Server füllt mit Bots auf) -> danach wieder hier (neue Abstimmung bzw. nächstes Cup-Rennen).
## In einer Party sucht nur der Leiter, die anderen folgen automatisch.

## Dennis 20.12.: Die Suche darf bis zu 30 s dauern, damit nicht jeder einen eigenen Raum aufmacht.
## Solange wird nur ein Raum mit Mitspielern genommen, danach notfalls ein leerer.
const SEARCH_TIME := 30.0
const SEARCH_POLL := 2.5

var mode := "einzel"
var phase := "off"      # search, connect, room, off
var search_t0 := 0.0
var tries := 0
var exclude: Array = []
var box: Control
var status_l: Label
var timer_l: Label
var players_box: VBoxContainer
var vote_row: HBoxContainer
var vote_tiles: Array[MenuTile] = []
var info_l: Label
var cup_box: VBoxContainer
var my_vote := -1
var _built_votes := ""


func build() -> void:
	crumb = "ONLINE · CASUAL"
	shot = "wide"
	blur = true
	show_car = false
	box = Control.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	Net.lobby_changed.connect(_on_lobby)
	Net.connect_failed.connect(_on_failed)
	Net.disconnected.connect(func(reason: String) -> void:
		if phase == "room" and is_visible_in_tree():
			m.deny(reason)
			phase = "off"
			m.back())


func enter(a) -> void:
	if a is Dictionary and a.has("mode"):
		mode = str(a["mode"])
	title = "CASUAL · " + str(Net.CASUAL_MODES.get(mode, {}).get("name", "")).to_upper()
	if Net.active and Net.is_client() and str(Net.settings.get("_room", "")) == "casual":
		mode = str(Net.settings.get("mode", mode))
		title = "CASUAL · " + str(Net.CASUAL_MODES.get(mode, {}).get("name", "")).to_upper()
		_show_room()
		return
	tries = 0
	exclude = []
	search_t0 = _now()
	if a is Dictionary and a.has("port"):
		_connect(int(a["port"]))   # Party folgt dem Leiter
	else:
		_search()


func leave() -> void:
	if phase != "room":
		phase = "off"


func back() -> bool:
	if phase == "room":
		m.ask("Raum verlassen?", "Du verlässt den Startraum.", "VERLASSEN", func() -> void:
			phase = "off"
			Net.leave()
			m.back())
		return true
	phase = "off"
	if Net.active:
		Net.leave()
	return false


func _clear() -> void:
	for c in box.get_children():
		c.queue_free()
	vote_tiles.clear()
	_built_votes = ""


func _status(txt: String) -> void:
	_clear()
	var v := MenuUI.vbox(14)
	v.position = Vector2(96, 300)
	box.add_child(v)
	v.add_child(MenuUI.title("RAUM WIRD GESUCHT", 64))
	status_l = MenuUI.wrap(MenuUI.lbl(txt, 26, MenuUI.MUTED, "s"), 1200)
	v.add_child(status_l)


# ---------------------------------------------------------------- Suche
func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _search() -> void:
	phase = "search"
	_status(_search_text())
	if Account.in_party() and not Account.party_leader():
		status_l.text = "Du bist in einer Party: Dein Party-Leiter sucht das Spiel, du folgst automatisch."
		return
	while phase == "search":
		var open_now := _now() - search_t0 >= SEARCH_TIME
		var r: Dictionary = await Account.matchmake(mode, exclude, not open_now)
		if phase != "search":
			return
		if r.has("error"):
			status_l.text = str(r["error"])
			phase = "off"
			return
		if r.has("port"):
			_connect(int(r["port"]))
			return
		await get_tree().create_timer(SEARCH_POLL).timeout


func _search_text() -> String:
	var left := maxi(0, ceili(SEARCH_TIME - (_now() - search_t0)))
	var nm: String = Net.CASUAL_MODES[mode]["name"]
	if left > 0:
		return "Suche Mitspieler für %s … noch höchstens %d s, dann geht es auf jeden Fall los." % [nm, left]
	return "Öffne einen Raum für %s auf dem Kurvenfieber-Server …" % nm


func _connect(port: int) -> void:
	phase = "connect"
	if status_l == null or not is_instance_valid(status_l):
		_status("")
	status_l.text = "Verbinde mit Raum %d …" % (port - Net.PORT)
	Net.want_mode = mode
	var addr: String = Game.server_addr if Game.server_addr != "" else Net.DEFAULT_SERVER
	if not Net.join(addr, port):
		status_l.text = Net.last_error
		phase = "off"
		return
	exclude.append(port)


func _on_failed(reason: String) -> void:
	if not is_visible_in_tree() or phase == "off":
		return
	if reason == "RAUM_BELEGT" and tries < 4:
		tries += 1
		_search()   # Raum hat inzwischen einen anderen Modus: nächsten nehmen
		return
	phase = "off"
	_status(reason if reason != "RAUM_BELEGT" else "Gerade ist kein passender Raum frei. Bitte gleich nochmal versuchen.")


func _on_lobby() -> void:
	if not is_visible_in_tree():
		return
	if phase == "connect" and Net.players.has(Net.my_id):
		_show_room()
	elif phase == "room":
		_refresh()


# ---------------------------------------------------------------- Startraum
func _show_room() -> void:
	phase = "room"
	_clear()
	# links: Fahrer
	var left := MenuUI.panel(24, 16)
	left.position = Vector2(80, 250)
	left.custom_minimum_size = Vector2(520, 640)
	box.add_child(left)
	var lv := MenuUI.vbox(8)
	left.add_child(lv)
	lv.add_child(MenuUI.lbl("FAHRER IM RAUM", 20, MenuUI.ORANGE_HI, "b"))
	players_box = MenuUI.vbox(6)
	lv.add_child(players_box)
	info_l = MenuUI.wrap(MenuUI.lbl("", 19, MenuUI.FAINT, "s"), 470)
	lv.add_child(info_l)
	cup_box = MenuUI.vbox(4)
	lv.add_child(cup_box)
	# Mitte/rechts: Timer + Abstimmung
	timer_l = MenuUI.title("", 84)
	timer_l.position = Vector2(660, 236)
	box.add_child(timer_l)
	var sub := MenuUI.lbl("", 22, MenuUI.MUTED, "s")
	sub.name = "Sub"
	sub.position = Vector2(664, 340)
	box.add_child(sub)
	vote_row = MenuUI.hbox(22)
	vote_row.position = Vector2(660, 400)
	box.add_child(vote_row)
	_refresh()


func _refresh() -> void:
	if players_box == null or not is_instance_valid(players_box):
		return
	var fo := get_viewport().gui_get_focus_owner()
	var had := str(fo.get_meta("key", "")) if fo != null and players_box.is_ancestor_of(fo) else ""
	for c in players_box.get_children():
		c.queue_free()
	var ids := Net.players.keys()
	var refocus: Control = null
	for id in ids:
		var p: Dictionary = Net.players[id]
		var h := MenuUI.hbox(10)
		var me := int(id) == Net.my_id
		var col := MenuUI.ORANGE_HI if me else MenuUI.TEXT
		var pname := str(p.get("name", "?"))
		h.add_child(MenuUI.lbl(pname, 24, col, "b"))
		h.add_child(MenuUI.lbl(str(Vehicles.LIST[clampi(int(p.get("veh", 0)), 0, Vehicles.LIST.size() - 1)]["name"]), 18, MenuUI.FAINT, "s"))
		if me:
			players_box.add_child(h)
			continue
		# andere Fahrer auswählbar: Freundschaftsanfrage / meiden (Dennis 20.12.)
		h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if Account.is_friend(pname):
			h.add_child(MenuUI.badge("FREUND", MenuUI.BLUE))
		elif Account.is_avoided(pname):
			h.add_child(MenuUI.badge("GEMIEDEN", MenuUI.RED, false))
		var b := FriendsUI.row(h, 46)
		b.set_meta("key", "p:" + pname)
		b.pressed.connect(func() -> void: FriendsUI.player_menu(m, pname))
		players_box.add_child(b)
		if had != "" and "p:" + pname == had:
			refocus = b
	if had != "":
		(func() -> void:
			if refocus != null and is_instance_valid(refocus):
				refocus.grab_focus()
			else:
				focus_default()).call_deferred()
	var field := int(Net.CASUAL_MODES.get(mode, {}).get("field", 8))
	var bots := maxi(0, field - ids.size())
	info_l.text = "%d von %d Plätzen mit Fahrern belegt. %s" % [ids.size(), field, ("Beim Start füllen %d Bots auf." % bots) if bots > 0 else "Voll!"]
	# Cup: Zwischenstand
	for c in cup_box.get_children():
		c.queue_free()
	if mode == "cup":
		var ci := int(Net.settings.get("_cup_i", 0))
		var pts: Dictionary = Net.settings.get("_cup_pts", {})
		var res: Array = Net.settings.get("_cup_res", [])
		if ci > 0:
			cup_box.add_child(MenuUI.lbl("CUP · NACH RENNEN %d VON 3" % ci, 20, MenuUI.GOLD, "b"))
			var arr := []
			for nm in pts:
				arr.append([nm, int(pts[nm])])
			arr.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
			for e in arr:
				cup_box.add_child(MenuUI.lbl("%s · %d Punkte" % [e[0], e[1]], 20, MenuUI.TEXT, "s"))
		elif not res.is_empty():
			cup_box.add_child(MenuUI.lbl("LETZTER CUP · ENDSTAND", 20, MenuUI.GOLD, "b"))
			for i in res.size():
				cup_box.add_child(MenuUI.lbl("%d. %s · %d Punkte" % [i + 1, res[i][0], int(res[i][1])], 20, MenuUI.TEXT if i > 0 else MenuUI.GOLD, "s"))
	_build_votes()


func _build_votes() -> void:
	var vt: Array = Net.settings.get("_vote_tracks", [])
	var key := JSON.stringify(vt) + str(Net.settings.get("_cup_i", 0)) + str(Net.settings.get("track", 0))
	var sub: Label = box.get_node_or_null("Sub")
	if key != _built_votes:
		_built_votes = key
		my_vote = -1
		for c in vote_row.get_children():
			c.queue_free()
		vote_tiles.clear()
		if vt.is_empty():
			# Cup ab Rennen 2: Strecke steht fest
			var tr := int(Net.settings.get("track", 0))
			var t := MenuTile.make(Vector2(420, 300), str(Track.LAYOUTS[tr]["name"]).to_upper(), "Nächstes Cup-Rennen", MenuUI.GOLD)
			t.set_image(MenuUI.load_tex("res://assets/ui/tracks/%d.jpg" % tr))
			vote_row.add_child(t)
			track_focus(t)
			vote_tiles.append(t)
		else:
			for i in 3:
				var tr: int = int(vt[i]) if i < 2 else -1
				var t := MenuTile.make(Vector2(340, 300), str(Track.LAYOUTS[tr]["name"]).to_upper() if tr >= 0 else "ZUFÄLLIG", "Strecke" if tr >= 0 else "eine andere Strecke", MenuUI.BLUE)
				if tr >= 0:
					t.set_image(MenuUI.load_tex("res://assets/ui/tracks/%d.jpg" % tr))
				else:
					t.set_glyph("globe", Color(1, 1, 1, 0.9), 0.3)
				var vi := i
				t.pressed.connect(func() -> void:
					MenuUI.sfx(t, "ok")
					my_vote = vi
					Net.vote(vi))
				track_focus(t)
				vote_row.add_child(t)
				vote_tiles.append(t)
		if is_visible_in_tree() and not vote_tiles.is_empty():
			vote_tiles[0].grab_focus.call_deferred()
	# Stimmen zählen
	var cnt := [0, 0, 0]
	var votes: Dictionary = Net.settings.get("_votes", {})
	for id in votes:
		cnt[clampi(int(votes[id]), 0, 2)] += 1
	if vt.size() == 2:
		for i in vote_tiles.size():
			var t := vote_tiles[i]
			t.sub_l.text = ("%d Stimme%s" % [cnt[i], "" if cnt[i] == 1 else "n"]) + ("  ✓ deine Wahl" if my_vote == i else "")
	if sub != null:
		sub.text = "Abstimmen: zwei Strecken oder zufällig. Gleichstand entscheidet der Zufall." if vt.size() == 2 else "Der Cup geht gleich weiter."


func _process(_dt: float) -> void:
	if phase == "search" and status_l != null and is_instance_valid(status_l) and not (Account.in_party() and not Account.party_leader()):
		status_l.text = _search_text()
	if phase != "room" or timer_l == null or not is_instance_valid(timer_l):
		return
	if Net.racing() or str(Net.settings.get("_phase", "")) == "race":
		timer_l.text = "RENNEN STARTET …"
		return
	var left := maxf(0.0, Net.room_end - Time.get_ticks_msec() / 1000.0)
	timer_l.text = "START IN %d" % ceili(left)


func social_changed() -> void:
	if phase == "room":
		_refresh()


func prompts() -> Array:
	if phase == "room":
		return [["ok", "Abstimmen"], ["back", "Raum verlassen"]]
	return [["back", "Zurück"]]


func first_focus() -> Control:
	return vote_tiles[0] if not vote_tiles.is_empty() else null
