extends MenuPage
## Pflicht-Anmeldung (Dennis 19.12.): Ohne Kurvenfieber-Konto kann man nicht spielen.
## Anmelden mit Fahrername oder E-Mail + Passwort (Bildschirmtastatur oder echte Tastatur).
## Die Anmeldung wird gemerkt (Account speichert das Token), danach geht es ins Hauptmenü.

var entries: Array[MenuEntry] = []
var status_l: Label
var _login_name := ""


func build() -> void:
	shot = "main"
	blur = true
	show_car = true
	var card := MenuUI.panel(40, 30)
	card.add_theme_stylebox_override("panel", MenuUI.box(Color(0.04, 0.05, 0.09, 0.9), 22, 2, Color(MenuUI.ORANGE, 0.75), 34))
	card.position = Vector2(560, 250)
	card.custom_minimum_size = Vector2(800, 0)
	add_child(card)
	var v := MenuUI.vbox(12)
	card.add_child(v)
	v.add_child(MenuUI.lbl("CLOSED ALPHA", 20, MenuUI.ORANGE_HI, "b"))
	v.add_child(MenuUI.title("ANMELDEN", 72))
	v.add_child(MenuUI.wrap(MenuUI.lbl("Melde dich mit deinem Konto von kurvenfieber.eu an. Name, Profilbild, Banner und Titel gelten dann im Spiel und auf der Homepage gleich. Du meldest dich nur einmal an.", 22, MenuUI.MUTED, "s"), 720))
	v.add_child(MenuUI.spacer(8))
	var defs := [
		["ANMELDEN", "Fahrername oder E-Mail + Passwort", _login],
		["NOCH KEIN KONTO?", "Auf kurvenfieber.eu registrieren", func() -> void:
			MenuUI.sfx(self, "ok")
			OS.shell_open(Account.site() + "/registrieren.php")
			m.toast("kurvenfieber.eu wird im Browser geöffnet")],
		["BEENDEN", "", func() -> void: m.ask("Spiel beenden?", "Kurvenfieber wird geschlossen.", "BEENDEN", func() -> void: get_tree().quit())],
	]
	for d in defs:
		var e := MenuEntry.make(0, d[0], d[1], "", 720, 72)
		var cb: Callable = d[2]
		e.pressed.connect(cb)
		track_focus(e)
		v.add_child(e)
		entries.append(e)
	status_l = MenuUI.wrap(MenuUI.lbl("", 21, MenuUI.RED, "s"), 720)
	v.add_child(status_l)


func enter(_a) -> void:
	status_l.text = Account.last_error if Account.last_error != "" else ""


func _login() -> void:
	if Account.busy:
		return
	MenuUI.sfx(self, "ok")
	m.keyboard(_login_name, "FAHRERNAME ODER E-MAIL", func(n: String) -> void:
		if n == "":
			return
		_login_name = n
		m.keyboard("", "PASSWORT", func(pw: String) -> void:
			if pw == "":
				return
			status_l.add_theme_color_override("font_color", MenuUI.MUTED)
			status_l.text = "Verbinde mit kurvenfieber.eu …"
			await Account.login(n, pw)
			if Account.logged_in():
				m.enter_home()
			else:
				status_l.add_theme_color_override("font_color", MenuUI.RED)
				status_l.text = Account.last_error, 64, true), 60)


func back() -> bool:
	return true   # kein Zurück ohne Anmeldung


func first_focus() -> Control:
	return entries[0]


func prompts() -> Array:
	return [["ok", "Auswählen"]]
