extends Node
## Konto von kurvenfieber.eu: Anmelden im Spiel (Einstellungen > Konto) und Profil abgleichen.
## Name, Profilbild, Banner und Titel gelten im Spiel und auf der Homepage gleich.
## Regel: Lokale Änderung (dirty) wird hochgeladen, sonst gewinnt der Stand vom Server.
## Freigeschaltete Banner/Titel kommen immer vom Spiel (die Homepage zeigt nur zur Auswahl an).

signal changed(msg: String, ok: bool)   # für Hinweise im Menü
signal social_changed                   # Party/Einladungen neu (alle paar Sekunden)
signal rewards_changed                  # Zahl offener Feedback-Belohnungen geändert

const API_DEFAULT := "https://kurvenfieber.eu/api.php"
const SITE_DEFAULT := "https://kurvenfieber.eu"
const PATH := "user://account.cfg"
const TIMEOUT := 20.0

var token := ""
var user_name := ""
var alpha_status := ""
var dirty := false        # lokale Profiländerung noch nicht hochgeladen
var pic_sent := ""        # MD5 des zuletzt abgeglichenen Bildes ("" = keins)
var pic_url := ""         # zuletzt vom Server geholte Bildadresse
var busy := false
var last_error := ""
## Party und Einladungen vom Server: {"party": {...} oder null, "invites": [{id, from}]}
var social := {"party": null, "invites": []}
## offene (abholbare) Feedback-Belohnungen, kommt mit jeder Anwesenheitsmeldung vom Server
var fb_rewards := 0
var _presence_t := 0.0
var _presence_busy := false
const PRESENCE_EVERY := 4.0


func _ready() -> void:
	_load()
	if logged_in():
		sync.call_deferred()


func api() -> String:
	var e := OS.get_environment("KF_API")
	return e if e != "" else API_DEFAULT


func site() -> String:
	var a := api()
	return a.substr(0, a.rfind("/")) if a.ends_with(".php") else SITE_DEFAULT


func logged_in() -> bool:
	return token != ""


# ---------------------------------------------------------------- öffentlich
## Anmelden mit Name oder E-Mail + Passwort (Konto von kurvenfieber.eu)
func login(login_name: String, password: String) -> void:
	busy = true
	var r := await _req("login", HTTPClient.METHOD_POST, JSON.stringify({"login": login_name, "password": password}), false)
	busy = false
	if r.code != 200:
		_fail(str(r.data.get("error", "Anmeldung fehlgeschlagen")) if r.data is Dictionary else "Anmeldung fehlgeschlagen")
		return
	token = str(r.data.get("token", ""))
	last_error = ""
	var p: Dictionary = r.data.get("profile", {})
	user_name = str(p.get("name", ""))
	alpha_status = str(p.get("alpha_status", ""))
	# Fahrername kommt immer vom Konto
	Game.profile["name"] = user_name
	var server_fresh := str(p.get("updated_at", "")).begins_with("2000")
	if dirty or server_fresh:
		_save()
		await push_profile(true)
	else:
		await _apply(p)
	_save()
	changed.emit("Angemeldet als %s" % user_name, true)


func logout() -> void:
	if logged_in():
		_req("logout", HTTPClient.METHOD_POST, "{}", true)   # Antwort egal
	token = ""
	user_name = ""
	alpha_status = ""
	pic_url = ""
	social = {"party": null, "invites": []}
	_save()
	changed.emit("Abgemeldet", true)


## Profil im Spiel geändert: merken und (falls angemeldet) hochladen
func push_profile(force: bool = false) -> void:
	dirty = true
	_save()
	if not logged_in() or (busy and not force):
		return
	busy = true
	var body := {
		"name": str(Game.profile.get("name", "")),
		"avatar": int(Game.profile.get("avatar", 0)),
		"banner": str(Game.profile.get("banner", "")),
		"banner_style": int(Game.profile.get("banner_style", 0)),
		"banner_id": str(Game.profile.get("banner_id", "")),
		"title": str(Game.profile.get("title", "neuling")),
		"banners_owned": Game.banners_owned,
		"titles_owned": Game.titles_unlocked,
	}
	var r := await _req("profile", HTTPClient.METHOD_POST, JSON.stringify(body), true)
	if r.code == 200:
		var errs: Array = r.data.get("errors", [])
		# Bild hochladen, wenn es sich geändert hat
		var sig := _local_pic_sig()
		if sig != pic_sent:
			var bytes := PackedByteArray()
			if sig != "":
				bytes = FileAccess.get_file_as_bytes(Game.AVATAR_PATH)
			var ra := await _req("avatar", HTTPClient.METHOD_POST, bytes, true)
			if ra.code == 200:
				pic_sent = sig
				r = ra
			else:
				errs.append(str(ra.data.get("error", "Bild nicht hochgeladen")) if ra.data is Dictionary else "Bild nicht hochgeladen")
		dirty = false
		var p: Dictionary = r.data.get("profile", {})
		pic_url = str(p.get("pic", ""))
		user_name = str(p.get("name", user_name))
		alpha_status = str(p.get("alpha_status", alpha_status))
		if user_name != "" and str(Game.profile.get("name", "")) != user_name:
			Game.profile["name"] = user_name   # z. B. Name schon vergeben
			Game.save_settings()
		if not errs.is_empty():
			changed.emit(str(errs[0]), false)
	elif r.code == 401:
		_expired()
	busy = false
	_save()


## Abgleich beim Start und beim Öffnen des Profils
func sync() -> void:
	if not logged_in() or busy:
		return
	if dirty:
		await push_profile()
		return
	busy = true
	var r := await _req("profile", HTTPClient.METHOD_GET, "", true)
	busy = false
	if r.code == 200:
		await _apply(r.data.get("profile", {}))
		# Freischaltungen aus dem Spiel nachreichen (für die Auswahl auf der Homepage)
		_req("profile", HTTPClient.METHOD_POST, JSON.stringify({"banners_owned": Game.banners_owned, "titles_owned": Game.titles_unlocked}), true)
	elif r.code == 401:
		_expired()


## Eigene Rückmeldungen holen: {"items": [...], "categories": {}} oder {"error"}
func feedback_list() -> Dictionary:
	if not logged_in():
		return {"error": "Nicht angemeldet"}
	var r := await _req("feedback", HTTPClient.METHOD_GET, "", true)
	if r.code == 401:
		_expired()
	if r.code == 200:
		_count_rewards(r.data.get("items", []))
	return r.data if r.code == 200 else {"error": str(r.data.get("error", "Keine Verbindung"))}


## Belohnung zu einem Feedback abholen: Server gibt sie genau einmal heraus, dann ins Spiel.
## {"reward", "items", "got": [Texte]} oder {"error"}
func feedback_claim(id: int) -> Dictionary:
	if not logged_in():
		return {"error": "Nicht angemeldet"}
	var r := await _req("feedback_claim", HTTPClient.METHOD_POST, JSON.stringify({"id": id}), true)
	if r.code == 401:
		_expired()
	if not (r.data is Dictionary):
		return {"error": "Keine Verbindung"}
	if r.data.has("items"):
		_count_rewards(r.data["items"])
	if r.code != 200:
		return {"error": str(r.data.get("error", "Abholen fehlgeschlagen")), "items": r.data.get("items", [])}
	var rw: Dictionary = r.data.get("reward", {})
	var got := Game.apply_feedback_reward(rw)
	if str(rw.get("kind", "")) in ["banner", "title"]:
		push_profile()   # Freischaltung auch auf der Homepage zur Auswahl
	var out: Dictionary = r.data.duplicate()
	out["got"] = got
	return out


func _count_rewards(items: Array) -> void:
	var n := 0
	for it in items:
		if it is Dictionary and bool(it.get("claimable", false)):
			n += 1
	_set_fb_rewards(n)


func _set_fb_rewards(n: int) -> void:
	if n != fb_rewards:
		fb_rewards = n
		rewards_changed.emit()


## Neue Rückmeldung senden; {"ok", "items"} oder {"error"}
func feedback_send(category: String, title: String, body: String) -> Dictionary:
	if not logged_in():
		return {"error": "Nicht angemeldet"}
	var r := await _req("feedback", HTTPClient.METHOD_POST, JSON.stringify({"category": category, "title": title, "body": body}), true)
	if r.code == 401:
		_expired()
	return r.data if r.code == 200 else {"error": str(r.data.get("error", "Senden fehlgeschlagen"))}


# ---------------------------------------------------------------- Party und Matchmaking
func _process(dt: float) -> void:
	if not logged_in() or Net.dedicated:
		return
	_presence_t -= dt
	if _presence_t <= 0.0 and not _presence_busy:
		_presence_t = PRESENCE_EVERY
		_presence()


func _presence() -> void:
	_presence_busy = true
	var st := "race" if Game.session.size() > 0 else "menu"
	var r := await _req("presence", HTTPClient.METHOD_POST, JSON.stringify({"state": st}), true)
	_presence_busy = false
	if r.code == 200:
		_set_social(r.data)
	elif r.code == 401:
		_expired()


func _set_social(d: Dictionary) -> void:
	if d.has("fb_rewards"):
		_set_fb_rewards(int(d["fb_rewards"]))
	var old := JSON.stringify(social)
	social = {"party": d.get("party", null), "invites": d.get("invites", []), "room_invites": d.get("room_invites", []),
		"friends": d.get("friends", social.get("friends", {}))}
	if JSON.stringify(social) != old:
		social_changed.emit()


func in_party() -> bool:
	return social.get("party") is Dictionary


func party_leader() -> bool:
	return not in_party() or bool(social["party"].get("leader", false))


## Party-Aktion: invite (name), accept/decline (id), leave. Gibt Fehlertext oder "" zurück.
func party(action: String, arg: Variant = null) -> String:
	var body := {"do": action}
	if action == "invite":
		body["name"] = str(arg)
	elif action in ["accept", "decline"]:
		body["id"] = int(arg)
	var r := await _req("party", HTTPClient.METHOD_POST, JSON.stringify(body), true)
	if r.code == 200:
		_set_social(r.data)
		return ""
	return str(r.data.get("error", "Fehler"))


## Casual-Raum suchen; {"port"}, {"wait": true} (noch niemand da, gleich nochmal fragen) oder {"error"}.
## wait = true: nur einen Raum mit Mitspielern nehmen, noch keinen eigenen aufmachen.
func matchmake(mode: String, exclude: Array = [], wait := false) -> Dictionary:
	var r := await _req("matchmake", HTTPClient.METHOD_POST, JSON.stringify({"mode": mode, "exclude": exclude, "wait": wait}), true)
	if r.code == 200:
		return r.data
	return {"error": str(r.data.get("error", "Keine Verbindung"))}


## Mit Freunden (Dennis 20.12.): privater Raum auf dem Server.
## action: create -> {"port", "code"}, join (code) -> {"port", "code"}, invite ([name, code]) -> {"ok"},
## accept/decline (id) -> {"port", "code"} bzw. {"ok"}. Fehler: {"error"}
func friends(action: String, arg: Variant = null) -> Dictionary:
	var body := {"do": action}
	if action == "join":
		body["code"] = str(arg)
	elif action == "invite":
		body["name"] = str(arg[0])
		body["code"] = str(arg[1])
	elif action in ["accept", "decline"]:
		body["id"] = int(arg)
	var r := await _req("friends", HTTPClient.METHOD_POST, JSON.stringify(body), true)
	if r.code == 200:
		return r.data
	return {"error": str(r.data.get("error", "Keine Verbindung"))}


## Freundesliste (Dennis 20.12.), gleiche Daten wie auf kurvenfieber.eu (Konto > Freunde).
## action: request/remove/avoid/unavoid (Fahrername), accept/decline/withdraw (Anfrage-id).
## Rückgabe: {"msg"} oder {"error"}. Die Liste selbst kommt mit jeder Anwesenheitsmeldung (social.friends).
func buddies(action: String, arg: Variant = null) -> Dictionary:
	var body := {"do": action}
	if action in ["accept", "decline", "withdraw"]:
		body["id"] = int(arg)
	else:
		body["name"] = str(arg)
	var r := await _req("buddies", HTTPClient.METHOD_POST, JSON.stringify(body), true)
	if r.code == 200:
		var d: Dictionary = r.data
		if d.get("friends") is Dictionary:
			var old := JSON.stringify(social)
			social["friends"] = d["friends"]
			if JSON.stringify(social) != old:
				social_changed.emit()
		return {"msg": str(d.get("msg", ""))}
	return {"error": str(r.data.get("error", "Keine Verbindung"))}


func friends_data() -> Dictionary:
	var f = social.get("friends", {})
	return f if f is Dictionary else {}


func friend_list() -> Array:
	return friends_data().get("list", [])


## Offene Freundschaftsanfragen an mich (Zahl im Menü)
func friend_requests() -> Array:
	return friends_data().get("requests", [])


func is_friend(n: String) -> bool:
	for f in friend_list():
		if str(f.get("name", "")).to_lower() == n.to_lower():
			return true
	return false


func request_sent(n: String) -> bool:
	for f in friends_data().get("sent", []):
		if str(f.get("to", "")).to_lower() == n.to_lower():
			return true
	return false


func is_avoided(n: String) -> bool:
	for a in friends_data().get("avoid", []):
		if str(a).to_lower() == n.to_lower():
			return true
	return false


func push_stats(st: Dictionary) -> void:
	if logged_in():
		_req("stats", HTTPClient.METHOD_POST, JSON.stringify({"stats": st}), true)


# ---------------------------------------------------------------- intern
func _apply(p: Dictionary) -> void:
	if p.is_empty():
		return
	user_name = str(p.get("name", user_name))
	alpha_status = str(p.get("alpha_status", alpha_status))
	if user_name != "":
		Game.profile["name"] = user_name
	Game.profile["avatar"] = int(p.get("avatar", Game.profile.get("avatar", 0)))
	var bn := str(p.get("banner", ""))
	if bn != "":
		Game.profile["banner"] = bn
	Game.profile["banner_style"] = int(p.get("banner_style", Game.profile.get("banner_style", 0)))
	var bid := str(p.get("banner_id", ""))
	if bid == "" or Game.banners_owned.has(bid):
		Game.profile["banner_id"] = bid
	var t := str(p.get("title", ""))
	if Game.titles_unlocked.has(t):
		Game.profile["title"] = t
	var url := str(p.get("pic", ""))
	if url == "":
		if str(Game.profile.get("pic", "")) != "":
			Game.profile["pic"] = ""
		pic_sent = ""
		pic_url = ""
	elif url != pic_url or str(Game.profile.get("pic", "")) == "":
		var r := await _req_raw(site() + url, HTTPClient.METHOD_GET, PackedByteArray(), false)
		if r.code == 200 and r.body.size() > 0:
			var img := Image.new()
			if img.load_png_from_buffer(r.body) == OK:
				img.save_png(Game.AVATAR_PATH)
				Game.profile["pic"] = Game.AVATAR_PATH
				Game._pic_cache = null
				pic_sent = _local_pic_sig()
				pic_url = url
	Game.save_settings()
	_save()
	changed.emit("", true)


func _local_pic_sig() -> String:
	if str(Game.profile.get("pic", "")) == "" or not FileAccess.file_exists(Game.AVATAR_PATH):
		return ""
	return FileAccess.get_md5(Game.AVATAR_PATH)


func _expired() -> void:
	token = ""
	last_error = "Anmeldung abgelaufen. Bitte neu anmelden."
	_save()
	changed.emit("Anmeldung abgelaufen. Bitte unter Einstellungen > Konto neu anmelden.", false)


func _fail(msg: String) -> void:
	last_error = msg
	changed.emit(msg, false)


## JSON-Anfrage an die API; Ergebnis {code, data}
func _req(action: String, method: int, body: Variant, auth: bool) -> Dictionary:
	var bytes: PackedByteArray = body if body is PackedByteArray else str(body).to_utf8_buffer()
	var r := await _req_raw(api() + "?a=" + action, method, bytes, auth)
	var data: Variant = null
	if r.body.size() > 0:
		data = JSON.parse_string(r.body.get_string_from_utf8())
	if not data is Dictionary:
		data = {"error": "Keine Verbindung zu kurvenfieber.eu" if r.code == 0 else "Unerwartete Antwort (%d)" % r.code}
	return {"code": r.code, "data": data}


func _req_raw(url: String, method: int, body: PackedByteArray, auth: bool) -> Dictionary:
	var h := HTTPRequest.new()
	h.timeout = TIMEOUT
	h.use_threads = true   # unabhängig von der Bildrate (Ladeszenen, langsame PCs)
	add_child(h)
	var headers := PackedStringArray(["Content-Type: application/json", "User-Agent: Kurvenfieber"])
	if auth:
		headers.append("Authorization: Bearer " + token)
	var err := h.request_raw(url, headers, method, body)
	if OS.get_environment("KF_NETLOG") == "1":
		print("ACCOUNT ", url, " err=", err)
	if err != OK:
		h.queue_free()
		return {"code": 0, "body": PackedByteArray()}
	var res: Array = await h.request_completed
	if OS.get_environment("KF_NETLOG") == "1":
		print("ACCOUNT done result=", res[0], " code=", res[1])
	h.queue_free()
	var ok: bool = int(res[0]) == HTTPRequest.RESULT_SUCCESS
	return {"code": int(res[1]) if ok else 0, "body": res[3] if ok else PackedByteArray()}


func _save() -> void:
	var c := ConfigFile.new()
	c.set_value("account", "token", token)
	c.set_value("account", "name", user_name)
	c.set_value("account", "status", alpha_status)
	c.set_value("account", "dirty", dirty)
	c.set_value("account", "pic_sent", pic_sent)
	c.set_value("account", "pic_url", pic_url)
	c.save(PATH)


func _load() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	token = str(c.get_value("account", "token", ""))
	user_name = str(c.get_value("account", "name", ""))
	alpha_status = str(c.get_value("account", "status", ""))
	dirty = bool(c.get_value("account", "dirty", false))
	pic_sent = str(c.get_value("account", "pic_sent", ""))
	pic_url = str(c.get_value("account", "pic_url", ""))
