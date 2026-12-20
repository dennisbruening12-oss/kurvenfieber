extends Control
## Kurvenfieber Launcher + Setup in einer exe.
##
## Ablauf:
##  - Start außerhalb des Installationsordners (z. B. aus "Downloads"): Setup-Seite
##    (Ordner, Verknüpfungen) -> kopiert sich nach <Ordner>\Kurvenfieber.exe, legt
##    Verknüpfungen + Eintrag unter "Apps" an und startet die installierte Kopie.
##  - Start im Installationsordner: Anmeldung (Konto von kurvenfieber.eu, geteilt mit dem Spiel),
##    Update-Prüfung (api.php?a=update), lädt nur geänderte Dateien nach <Ordner>\game\,
##    aktualisiert sich bei Bedarf selbst, dann SPIELEN.
##  - "-- --uninstall" (aus Windows "Apps"): Deinstallieren.
##
## Test ohne Windows: KF_INSTALL_DIR=<Ordner> (gilt als installiert), KF_API=<api.php-Adresse>,
## KF_AUTO=1 (anmelden mit KF_USER/KF_PASS, aktualisieren, Ergebnis ausgeben, beenden).

const SITE_DEFAULT := "https://kurvenfieber.eu"
const ACCOUNT_CFG := "user://account.cfg"
const MARKER := ".kf_launcher"
const GAME_DIR := "game"
const DL_DIR := ".download"
const LOCAL_MANIFEST := ".kf_installed.json"
const PARALLEL := 4
const REG_KEY := "HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\Kurvenfieber"

const C_BG := Color("070a14")
const C_PANEL := Color(0.04, 0.06, 0.12, 0.82)
const C_ORANGE := Color("ff7a1a")
const C_GOLD := Color("ffb020")
const C_CYAN := Color("3fd0ff")
const C_TEXT := Color("eef3ff")
const C_MUTED := Color("93a0bf")
const C_RED := Color("ff5a5a")

var f_title: Font
var f_bold: Font
var f_med: Font

var install_dir := ""        # "" = nicht installiert (Setup-Modus)
var token := ""
var user_name := ""
var manifest := {}           # vom Server
var local := {}              # {"version", "files": {pfad: hash}}
var busy := false
var auto := false
var _uninstall := false

# Download
var _queue: Array = []       # [{h, s}]
var _active := {}            # HTTPRequest -> {h, s, tries}
var _total_bytes := 0
var _done_bytes := 0
var _speed := 0.0
var _speed_t := 0.0
var _speed_last := 0
var _dl_failed := ""
var _verify_tasks := {}      # task_id -> {h, s, path, ok}

# UI
var bg: TextureRect
var shade: TextureRect
var logo: TextureRect
var news_box: PanelContainer
var news_text: RichTextLabel
var status_lbl: Label
var detail_lbl: Label
var bar: ProgressBar
var bar_fill: StyleBoxFlat
var play_btn: Button
var user_lbl: Label
var ver_lbl: Label
var gear: MenuButton
var overlay: Control
var card: PanelContainer
var card_box: VBoxContainer
var _t := 0.0
var _countdown_to := 0       # Unix-Zeit der Freigabe (0 = keine Sperre)
var _retry_at := 0.0


# ================================================================== Start
func _ready() -> void:
	f_title = load("res://assets/RacingSansOne-Regular.ttf")
	f_bold = load("res://assets/SairaSemiCondensed-Bold.ttf")
	f_med = load("res://assets/SairaSemiCondensed-Medium.ttf")
	_fit_window()
	DisplayServer.window_set_title("Kurvenfieber")
	_build_ui()
	auto = OS.get_environment("KF_AUTO") == "1"
	var args := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	_uninstall = args.has("--uninstall")
	install_dir = _detect_install_dir()
	_load_account()
	ver_lbl.text = "Launcher %s" % ProjectSettings.get_setting("application/config/version", "")
	if install_dir != "":
		DirAccess.remove_absolute(OS.get_executable_path() + ".old")   # Rest eines Selbst-Updates
		_load_local()
	if _uninstall:
		_page_uninstall()
	elif install_dir == "":
		_page_setup()
	elif token == "":
		_page_login()
	else:
		_check_updates()
	if OS.get_environment("KF_SHOT") != "":
		await get_tree().create_timer(float(OS.get_environment("KF_SHOT_WAIT")) if OS.get_environment("KF_SHOT_WAIT") != "" else 2.0).timeout
		get_viewport().get_texture().get_image().save_png(OS.get_environment("KF_SHOT"))
		get_tree().quit()


func _fit_window() -> void:
	var scr := DisplayServer.screen_get_usable_rect()
	var f := clampf(scr.size.y / 1080.0, 1.0, 2.0)
	var size := Vector2i(int(1280 * f), int(720 * f))
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(scr.position + (scr.size - size) / 2)


func _process(delta: float) -> void:
	_t += delta
	# langsamer Kamerafahrt-Effekt auf dem Hintergrundbild
	var z := 1.06 + 0.03 * sin(_t * 0.12)
	bg.scale = Vector2(z, z)
	bg.position = Vector2(-640 * (z - 1.0) + 10.0 * sin(_t * 0.09), -360 * (z - 1.0))
	if bar_fill:
		var k := 0.5 + 0.5 * sin(_t * 3.0)
		bar_fill.bg_color = C_ORANGE.lerp(C_GOLD, k * 0.6)
	if not _active.is_empty() or not _verify_tasks.is_empty():
		_poll_downloads(delta)
	if _countdown_to > 0:
		var left := _countdown_to - int(Time.get_unix_time_from_system())
		if left <= 0:
			_countdown_to = 0
			_check_updates()
		else:
			detail_lbl.text = "Freigabe in " + _fmt_left(left)
	elif _retry_at > 0.0 and _t >= _retry_at:
		_retry_at = 0.0
		_check_updates()


# ================================================================== Pfade
func _is_windows() -> bool:
	return OS.get_name() == "Windows" or OS.get_environment("KF_FAKE_WIN") == "1"   # FAKE_WIN nur zum Testen


func _self_exe() -> String:
	return OS.get_executable_path()


func _detect_install_dir() -> String:
	var e := OS.get_environment("KF_INSTALL_DIR")
	if e != "":
		DirAccess.make_dir_recursive_absolute(e)
		return e
	var d := _self_exe().get_base_dir()
	return d if FileAccess.file_exists(d.path_join(MARKER)) else ""


func _default_install_dir() -> String:
	if _is_windows():
		var la := OS.get_environment("LOCALAPPDATA")
		if la != "":
			return la.path_join("Programs").path_join("Kurvenfieber")
	return OS.get_environment("HOME").path_join("Kurvenfieber")


func _game_dir() -> String:
	return install_dir.path_join(GAME_DIR)


func _dl_dir() -> String:
	return install_dir.path_join(DL_DIR)


func _api() -> String:
	var e := OS.get_environment("KF_API")
	return e if e != "" else SITE_DEFAULT + "/api.php"


func _site() -> String:
	var a := _api()
	return a.substr(0, a.rfind("/"))


# ================================================================== Konto (geteilt mit dem Spiel)
func _load_account() -> void:
	var c := ConfigFile.new()
	if c.load(ACCOUNT_CFG) == OK:
		token = str(c.get_value("account", "token", ""))
		user_name = str(c.get_value("account", "name", ""))
	_update_user_lbl()


func _save_account(status: String) -> void:
	var c := ConfigFile.new()
	c.load(ACCOUNT_CFG)   # andere Werte des Spiels behalten
	c.set_value("account", "token", token)
	c.set_value("account", "name", user_name)
	c.set_value("account", "status", status)
	c.save(ACCOUNT_CFG)
	_update_user_lbl()


func _update_user_lbl() -> void:
	if user_lbl:
		user_lbl.text = ("Angemeldet: " + user_name) if token != "" else ""


func _logout() -> void:
	if token != "":
		_req("logout", HTTPClient.METHOD_POST, "{}")
	token = ""
	user_name = ""
	_save_account("")
	_page_login()


# ================================================================== HTTP
func _req(action: String, method := HTTPClient.METHOD_GET, body := "", query := "") -> Dictionary:
	var h := HTTPRequest.new()
	h.timeout = 25.0
	add_child(h)
	var headers := PackedStringArray(["Content-Type: application/json", "Accept: application/json"])
	if token != "":
		headers.append("Authorization: Bearer " + token)
	var url := _api() + "?a=" + action + query
	if h.request(url, headers, method, body) != OK:
		h.queue_free()
		return {"code": 0, "data": {}}
	var r: Array = await h.request_completed
	h.queue_free()
	var data: Variant = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	return {"code": int(r[1]) if int(r[0]) == HTTPRequest.RESULT_SUCCESS else 0, "data": data if data is Dictionary else {}}


# ================================================================== Lokaler Stand
func _load_local() -> void:
	local = {"version": "", "files": {}}
	var f := FileAccess.open(_game_dir().path_join(LOCAL_MANIFEST), FileAccess.READ)
	if f:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary and d.get("files") is Dictionary:
			local = d


func _save_local() -> void:
	DirAccess.make_dir_recursive_absolute(_game_dir())
	var f := FileAccess.open(_game_dir().path_join(LOCAL_MANIFEST), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(local))


func _game_exe() -> String:
	var exe := str(manifest.get("exe", local.get("exe", "")))
	return _game_dir().path_join(exe) if exe != "" else ""


func _installed_ok() -> bool:
	var exe := _game_exe()
	return exe != "" and FileAccess.file_exists(exe) and not (local.get("files", {}) as Dictionary).is_empty()


# ================================================================== Update
func _check_updates(full_check := false) -> void:
	if busy:
		return
	busy = true
	_countdown_to = 0
	_show_main()
	_set_status("Suche nach Updates …", "")
	play_btn.disabled = true
	bar.value = 0
	var r := await _req("update")
	if r.code != 200 or not (r.data.get("files") is Array):
		busy = false
		if _installed_ok():
			_set_status("Offline-Modus", "Server nicht erreichbar, du spielst die installierte Version %s." % local.get("version", ""))
			_ready_to_play()
		else:
			_set_status("Server nicht erreichbar", "Prüfe deine Internetverbindung. Neuer Versuch in 15 Sekunden …", true)
			_retry_at = _t + 15.0
		_auto_done(false)
		return
	manifest = r.data
	news_text.text = str(manifest.get("notes", ""))
	news_box.visible = news_text.text.strip_edges() != ""
	# 1) Launcher selbst aktuell?
	var lv := str((manifest.get("launcher", {}) as Dictionary).get("version", ""))
	var mine := str(ProjectSettings.get_setting("application/config/version", ""))
	var just_updated := (OS.get_cmdline_user_args() + OS.get_cmdline_args()).has("--updated")
	if lv != "" and lv != mine and not just_updated and _self_exe().get_base_dir() == install_dir and OS.get_environment("KF_INSTALL_DIR") == "":
		await _self_update()
		busy = false
		return
	# 2) Spieldateien vergleichen
	var need := await _missing_files(full_check)
	if auto:
		print("KF_AUTO_NEED ", need.size())
	if need.is_empty():
		_finish_update()
		return
	var bytes := 0
	for it in need:
		bytes += int(it.s)
	_set_status("Update wird geladen" if _installed_ok() else "Kurvenfieber wird heruntergeladen", _fmt_bytes(bytes))
	_start_downloads(need)


## Dateien, die fehlen oder anders sind -> [{h, s}] (einmal pro Hash)
func _missing_files(full_check: bool) -> Array:
	var have: Dictionary = local.get("files", {})
	var want := {}
	var files: Array = manifest.get("files", [])
	var i := 0
	for e in files:
		var p := str(e.p)
		var h := str(e.h)
		var path := _game_dir().path_join(p)
		var ok: bool = have.get(p, "") == h and FileAccess.file_exists(path)
		if ok:
			var fa := FileAccess.open(path, FileAccess.READ)
			ok = fa != null and fa.get_length() == int(e.s)
			if ok and full_check:
				fa = null
				ok = await _sha256_async(path) == h
		if full_check:
			i += 1
			bar.value = 100.0 * i / maxf(1, files.size())
			detail_lbl.text = "Prüfe Dateien … %d / %d" % [i, files.size()]
		if not ok and not want.has(h):
			want[h] = {"h": h, "s": int(e.s)}
	return want.values()


func _sha256_async(path: String) -> String:
	var res := [""]
	var id := WorkerThreadPool.add_task(func() -> void: res[0] = FileAccess.get_sha256(path))
	while not WorkerThreadPool.is_task_completed(id):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(id)
	return res[0]


func _start_downloads(need: Array) -> void:
	DirAccess.make_dir_recursive_absolute(_dl_dir())
	_queue = []
	_total_bytes = 0
	_done_bytes = 0
	_dl_failed = ""
	for it in need:
		_total_bytes += int(it.s)
		# schon fertig geladen (z. B. abgebrochener Start)? Dann nur prüfen
		var p := _dl_dir().path_join(str(it.h))
		if FileAccess.file_exists(p):
			_verify(it, p)
		else:
			_queue.append({"h": it.h, "s": it.s, "tries": 0})
	_speed_last = 0
	_speed_t = 0.0
	for i in PARALLEL:
		_next_download()
	if _active.is_empty() and _verify_tasks.is_empty():
		_downloads_done()


func _next_download() -> void:
	if _queue.is_empty() or _dl_failed != "":
		return
	var it: Dictionary = _queue.pop_front()
	var h := HTTPRequest.new()
	h.use_threads = true
	h.download_chunk_size = 262144
	h.timeout = 0
	h.download_file = _dl_dir().path_join(str(it.h) + ".part")
	add_child(h)
	_active[h] = it
	h.request_completed.connect(_on_file_done.bind(h))
	var headers := PackedStringArray(["Authorization: Bearer " + token])
	if h.request(_api() + "?a=file&h=" + str(it.h), headers) != OK:
		_on_file_done(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray(), h)


func _on_file_done(result: int, code: int, _hd: PackedStringArray, _b: PackedByteArray, h: HTTPRequest) -> void:
	if not _active.has(h):   # schon abgebrochen
		if is_instance_valid(h):
			h.queue_free()
		return
	var it: Dictionary = _active.get(h, {})
	_active.erase(h)
	h.queue_free()
	var part := _dl_dir().path_join(str(it.h) + ".part")
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var final := _dl_dir().path_join(str(it.h))
		DirAccess.remove_absolute(final)
		DirAccess.rename_absolute(part, final)
		_verify(it, final)
	elif code == 401 or code == 403:
		DirAccess.remove_absolute(part)
		_abort_downloads()
		var msg: Dictionary = (await _req("file", HTTPClient.METHOD_GET, "", "&h=" + str(it.h))).data
		busy = false
		if code == 401:
			_page_login("Bitte melde dich erneut an.")
		else:
			_locked(msg)
		return
	else:
		DirAccess.remove_absolute(part)
		it.tries = int(it.tries) + 1
		if it.tries < 4:
			_queue.append(it)
		else:
			_dl_failed = "Download fehlgeschlagen (Fehler %d/%d)." % [result, code]
	_next_download()
	_maybe_done()


func _verify(it: Dictionary, path: String) -> void:
	var task := {"h": it.h, "s": it.s, "path": path, "ok": false, "it": it}
	var id := WorkerThreadPool.add_task(func() -> void:
		task.ok = FileAccess.get_sha256(path) == str(task.h))
	_verify_tasks[id] = task


func _poll_downloads(delta: float) -> void:
	for id in _verify_tasks.keys():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			var t: Dictionary = _verify_tasks[id]
			_verify_tasks.erase(id)
			if t.ok:
				_done_bytes += int(t.s)
			else:
				DirAccess.remove_absolute(str(t.path))
				var it: Dictionary = t.it
				it["tries"] = int(it.get("tries", 0)) + 1
				if int(it.tries) < 4:
					_queue.append(it)
					_next_download()
				else:
					_dl_failed = "Eine Datei kam beschädigt an."
			_maybe_done()
	var now := _done_bytes
	for h in _active:
		now += (h as HTTPRequest).get_downloaded_bytes()
	_speed_t += delta
	if _speed_t >= 0.5:
		var inst := (now - _speed_last) / _speed_t
		_speed = inst if _speed <= 0.0 else lerpf(_speed, inst, 0.3)
		_speed_last = now
		_speed_t = 0.0
	if _total_bytes > 0:
		bar.value = 100.0 * now / _total_bytes
		var txt := "%s von %s" % [_fmt_bytes(now), _fmt_bytes(_total_bytes)]
		if _speed > 1000:
			txt += "  ·  %s/s  ·  noch %s" % [_fmt_bytes(int(_speed)), _fmt_left(int((_total_bytes - now) / _speed))]
		detail_lbl.text = txt


func _maybe_done() -> void:
	if not _active.is_empty() or not _verify_tasks.is_empty():
		return
	if _dl_failed != "":
		var m := _dl_failed
		_abort_downloads()
		busy = false
		_set_status("Update nicht fertig", m + " Neuer Versuch in 20 Sekunden …", true)
		_retry_at = _t + 20.0
		if _installed_ok():
			_ready_to_play(false)
		_auto_done(false)
		return
	if _queue.is_empty():
		_downloads_done()


func _abort_downloads() -> void:
	_queue.clear()
	for h in _active.keys():
		(h as HTTPRequest).cancel_request()
		h.queue_free()
	_active.clear()
	for id in _verify_tasks.keys():
		WorkerThreadPool.wait_for_task_completion(id)
	_verify_tasks.clear()


## Alles geladen und geprüft: Dateien an ihren Platz, Altes entfernen
func _downloads_done() -> void:
	_set_status("Update wird installiert …", "")
	await get_tree().process_frame
	var have: Dictionary = local.get("files", {})
	var placed := {}
	var new_files := {}
	var gd := _game_dir()
	DirAccess.make_dir_recursive_absolute(gd)
	for e in manifest.get("files", []):
		var p := str(e.p)
		var h := str(e.h)
		var dest := gd.path_join(p)
		new_files[p] = h
		var src := _dl_dir().path_join(h)
		if have.get(p, "") == h and FileAccess.file_exists(dest) and not FileAccess.file_exists(src):
			placed[h] = dest
			continue
		if not FileAccess.file_exists(src) and not placed.has(h):
			continue   # unverändert (Prüfung oben war ok)
		DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
		if FileAccess.file_exists(dest) and DirAccess.remove_absolute(dest) != OK:
			busy = false
			_set_status("Bitte Kurvenfieber schließen", "Das Spiel läuft noch, deshalb kann das Update nicht installiert werden.", true)
			_retry_at = _t + 10.0
			_auto_done(false)
			return
		var err := OK
		if placed.has(h):
			err = DirAccess.copy_absolute(placed[h], dest)
		else:
			err = DirAccess.rename_absolute(src, dest)
			placed[h] = dest
		if err != OK:
			busy = false
			_set_status("Installieren fehlgeschlagen", "Datei %s konnte nicht geschrieben werden (Fehler %d)." % [p, err], true)
			_auto_done(false)
			return
	# Dateien, die es in der neuen Version nicht mehr gibt
	for p in have:
		if not new_files.has(p):
			DirAccess.remove_absolute(gd.path_join(str(p)))
	if not _is_windows():   # Test unter Linux: ausführbar machen
		FileAccess.set_unix_permissions(gd.path_join(str(manifest.get("exe", ""))), 493)
	local = {"version": manifest.get("version", ""), "exe": manifest.get("exe", ""), "files": new_files}
	_save_local()
	_clear_dir(_dl_dir())
	_update_size_entry()
	_finish_update()


func _finish_update() -> void:
	busy = false
	local["version"] = manifest.get("version", local.get("version", ""))
	local["exe"] = manifest.get("exe", local.get("exe", ""))
	_save_local()
	_set_status("Bereit", "Version %s ist installiert." % local.get("version", ""))
	bar.value = 100
	_ready_to_play()
	_auto_done(true)


func _ready_to_play(enable := true) -> void:
	play_btn.disabled = not (enable and _installed_ok())
	if not play_btn.disabled and not overlay.visible:
		play_btn.grab_focus()


func _locked(data: Dictionary) -> void:
	var ts := int(data.get("release_ts", 0))
	_set_status(str(data.get("error", "Noch nicht freigegeben.")), "")
	status_lbl.add_theme_color_override("font_color", C_GOLD)
	if ts > int(Time.get_unix_time_from_system()):
		_countdown_to = ts
	if _installed_ok():
		_ready_to_play()
	_auto_done(false)


func _clear_dir(d: String) -> void:
	var da := DirAccess.open(d)
	if not da:
		return
	for f in da.get_files():
		da.remove(f)


# ================================================================== Selbst-Update
func _self_update() -> void:
	var l: Dictionary = manifest.get("launcher", {})
	_set_status("Launcher wird aktualisiert …", "Version %s" % l.get("version", ""))
	DirAccess.make_dir_recursive_absolute(_dl_dir())
	var tmp := _dl_dir().path_join("launcher.new")
	var h := HTTPRequest.new()
	h.use_threads = true
	h.download_chunk_size = 262144
	h.download_file = tmp
	add_child(h)
	var st := {"done": false, "code": 0}
	h.request_completed.connect(func(_res: int, code: int, _hd: PackedStringArray, _bd: PackedByteArray) -> void:
		st.code = code if _res == HTTPRequest.RESULT_SUCCESS else 0
		st.done = true)
	if h.request(_api() + "?a=file&f=launcher", PackedStringArray(["Authorization: Bearer " + token])) != OK:
		st.done = true
	var size := int(l.get("size", 0))
	while not st.done:
		if size > 0:
			bar.value = 100.0 * h.get_downloaded_bytes() / size
			detail_lbl.text = "%s von %s" % [_fmt_bytes(h.get_downloaded_bytes()), _fmt_bytes(size)]
		await get_tree().process_frame
	h.queue_free()
	if int(st.code) != 200 or await _sha256_async(tmp) != str(l.get("sha256", "")):
		DirAccess.remove_absolute(tmp)
		_set_status("Launcher-Update fehlgeschlagen", "Weiter mit der alten Version.", true)
		manifest["launcher"] = {}
		busy = false
		_check_updates()
		return
	var me := _self_exe()
	DirAccess.remove_absolute(me + ".old")
	if DirAccess.rename_absolute(me, me + ".old") != OK or DirAccess.rename_absolute(tmp, me) != OK:
		DirAccess.rename_absolute(me + ".old", me)
		_set_status("Launcher-Update fehlgeschlagen", "Weiter mit der alten Version.", true)
		manifest["launcher"] = {}
		busy = false
		_check_updates()
		return
	if not _is_windows():
		FileAccess.set_unix_permissions(me, 493)
	OS.create_process(me, ["--", "--updated"])
	get_tree().quit()


# ================================================================== Spielen
func _play() -> void:
	var exe := _game_exe()
	if exe == "" or not FileAccess.file_exists(exe):
		_check_updates(true)
		return
	if OS.create_process(exe, []) <= 0:
		_set_status("Spiel konnte nicht gestartet werden", exe, true)
		return
	play_btn.disabled = true
	_set_status("Viel Spaß!", "Kurvenfieber startet …")
	await get_tree().create_timer(2.5).timeout
	get_tree().quit()


# ================================================================== Installation (Windows)
func _ps(script: String, wait := true) -> int:
	if OS.get_environment("KF_PS_DUMP") != "":   # Test: Skript nur aufschreiben
		var f := FileAccess.open(OS.get_environment("KF_PS_DUMP"), FileAccess.READ_WRITE if FileAccess.file_exists(OS.get_environment("KF_PS_DUMP")) else FileAccess.WRITE)
		f.seek_end()
		f.store_string(script + "\n#----\n")
		return 0
	if OS.get_name() != "Windows":
		return 0
	var enc := Marshalls.raw_to_base64(script.to_utf16_buffer())
	var args := ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden", "-EncodedCommand", enc]
	if wait:
		return OS.execute("powershell.exe", args)
	return OS.create_process("powershell.exe", args)


func _q(s: String) -> String:   # PowerShell-String in einfachen Anführungszeichen
	return "'" + s.replace("/", "\\").replace("'", "''") + "'"


func _install(dir: String, desktop: bool, startmenu: bool) -> void:
	_card_status("Installiere …")
	await get_tree().process_frame
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		_card_status("Ordner kann nicht angelegt werden: " + dir, true)
		return
	var target := dir.path_join("Kurvenfieber.exe" if _is_windows() else _self_exe().get_file())
	if target != _self_exe():
		DirAccess.remove_absolute(target)
		if DirAccess.copy_absolute(_self_exe(), target) != OK:
			_card_status("Kopieren fehlgeschlagen. Läuft Kurvenfieber noch?", true)
			return
	var m := FileAccess.open(dir.path_join(MARKER), FileAccess.WRITE)
	if m:
		m.store_string("Kurvenfieber Launcher\n")
	if _is_windows():
		var ver := str(ProjectSettings.get_setting("application/config/version", ""))
		var s := "$ErrorActionPreference='SilentlyContinue'\n$w=New-Object -ComObject WScript.Shell\n"
		var places := []
		if desktop:
			places.append("([Environment]::GetFolderPath('Desktop'))")
		if startmenu:
			places.append("([Environment]::GetFolderPath('Programs'))")
		for p in places:
			s += "$l=$w.CreateShortcut((Join-Path %s 'Kurvenfieber.lnk'));$l.TargetPath=%s;$l.WorkingDirectory=%s;$l.IconLocation=%s;$l.Description='Kurvenfieber';$l.Save()\n" % [p, _q(target), _q(dir), _q(target + ",0")]
		s += "$k=%s\nNew-Item -Path $k -Force | Out-Null\n" % _q(REG_KEY)
		var props := {
			"DisplayName": "Kurvenfieber", "DisplayIcon": target.replace("/", "\\") + ",0",
			"Publisher": "Kurvenfieber", "DisplayVersion": ver,
			"InstallLocation": dir.replace("/", "\\"), "URLInfoAbout": SITE_DEFAULT,
			"UninstallString": "\"" + target.replace("/", "\\") + "\" -- --uninstall",
		}
		for k in props:
			s += "New-ItemProperty -Path $k -Name '%s' -Value '%s' -PropertyType String -Force | Out-Null\n" % [k, str(props[k]).replace("'", "''")]
		s += "New-ItemProperty -Path $k -Name 'NoModify' -Value 1 -PropertyType DWord -Force | Out-Null\n"
		s += "New-ItemProperty -Path $k -Name 'NoRepair' -Value 1 -PropertyType DWord -Force | Out-Null\n"
		_ps(s)
	_card_status("Fertig! Kurvenfieber startet …")
	await get_tree().create_timer(0.6).timeout
	OS.create_process(target, [])
	get_tree().quit()


func _update_size_entry() -> void:
	if not _is_windows():
		return
	var kb := int(manifest.get("total", 0)) / 1024 + 110000
	_ps("New-ItemProperty -Path %s -Name 'EstimatedSize' -Value %d -PropertyType DWord -Force | Out-Null\nNew-ItemProperty -Path %s -Name 'DisplayVersion' -Value %s -PropertyType String -Force | Out-Null" % [_q(REG_KEY), kb, _q(REG_KEY), _q(str(manifest.get("version", "")))], false)


func _do_uninstall() -> void:
	_card_status("Kurvenfieber wird entfernt …")
	await get_tree().process_frame
	var dir := install_dir if install_dir != "" else _self_exe().get_base_dir()
	if not FileAccess.file_exists(dir.path_join(MARKER)):
		_card_status("Hier ist keine Kurvenfieber-Installation.", true)
		return
	if _is_windows():
		var s := "$ErrorActionPreference='SilentlyContinue'\nSet-Location $env:TEMP\n"
		s += "Remove-Item -LiteralPath (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Kurvenfieber.lnk') -Force\n"
		s += "Remove-Item -LiteralPath (Join-Path ([Environment]::GetFolderPath('Programs')) 'Kurvenfieber.lnk') -Force\n"
		s += "Remove-Item -Path %s -Recurse -Force\n" % _q(REG_KEY)
		# warten, bis der Launcher beendet ist, dann den Ordner löschen (mehrere Versuche)
		s += "$d=%s\nfor($i=0;$i -lt 15;$i++){Start-Sleep -Seconds 1;Remove-Item -LiteralPath $d -Recurse -Force;if(-not(Test-Path -LiteralPath $d)){break}}\n" % _q(dir)
		_ps(s, false)
	else:
		OS.move_to_trash(dir)
	_card_status("Kurvenfieber wurde deinstalliert. Dein Profil bleibt in deinem Konto gespeichert.")
	await get_tree().create_timer(2.5).timeout
	get_tree().quit()


# ================================================================== UI-Aufbau
func _style(color: Color, radius := 14, border := Color(0, 0, 0, 0), bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	s.anti_aliasing = true
	return s


func _label(text: String, font: Font, size: int, color := C_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(text: String, primary := false, size := 20) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", f_title if primary else f_bold)
	b.add_theme_font_size_override("font_size", size)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if primary:
		b.add_theme_stylebox_override("normal", _race_box(C_ORANGE, C_GOLD, 0.35))
		b.add_theme_stylebox_override("hover", _race_box(C_ORANGE.lightened(0.12), Color.WHITE, 0.6))
		b.add_theme_stylebox_override("pressed", _race_box(C_ORANGE.darkened(0.12), C_GOLD, 0.2))
		b.add_theme_stylebox_override("focus", _race_box(Color(0, 0, 0, 0), Color.WHITE, 0.0, 2))
		b.add_theme_stylebox_override("disabled", _race_box(Color(0.22, 0.25, 0.33, 0.85), Color(1, 1, 1, 0.1), 0.0))
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, Color("1a0d00"))
		b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.45))
	else:
		b.add_theme_stylebox_override("normal", _style(Color(1, 1, 1, 0.08), 10, Color(1, 1, 1, 0.18), 1))
		b.add_theme_stylebox_override("hover", _style(Color(1, 1, 1, 0.16), 10, C_CYAN, 1))
		b.add_theme_stylebox_override("pressed", _style(Color(1, 1, 1, 0.22), 10, C_CYAN, 1))
		b.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), 10, C_CYAN, 2))
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, C_TEXT)
	return b


## schräger "Renn"-Knopf mit Leuchten
func _race_box(c: Color, edge: Color, glow: float, bw := 0) -> StyleBoxFlat:
	var s := _style(c, 10)
	s.skew = Vector2(0.22, 0)
	s.border_color = edge
	if bw > 0:
		s.set_border_width_all(bw)
	else:
		s.border_width_bottom = 4
	s.shadow_color = Color(1.0, 0.45, 0.05, glow)
	s.shadow_size = int(18 * glow)
	s.content_margin_left = 28
	s.content_margin_right = 28
	return s


func _grad_box(a: Color, b: Color) -> StyleBoxTexture:
	var g := Gradient.new()
	g.colors = PackedColorArray([a, b])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(1, 1)
	t.width = 256
	t.height = 64
	var s := StyleBoxTexture.new()
	s.texture = t
	s.texture_margin_left = 0
	s.content_margin_left = 24
	s.content_margin_right = 24
	return s


func _build_ui() -> void:
	var root_bg := ColorRect.new()
	root_bg.color = C_BG
	root_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root_bg)
	clip_contents = true

	bg = TextureRect.new()
	bg.texture = load("res://assets/keyart.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size = Vector2(1280, 720)
	add_child(bg)

	# Abdunkeln links und unten, damit Text gut lesbar ist
	shade = TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(0.02, 0.03, 0.07, 0.92), Color(0.02, 0.03, 0.07, 0.55), Color(0.02, 0.03, 0.07, 0.05)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(1, 0)
	shade.texture = gt
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(shade)
	var bottom := TextureRect.new()
	var g2 := Gradient.new()
	g2.colors = PackedColorArray([Color(0.02, 0.03, 0.07, 0.0), Color(0.02, 0.03, 0.07, 0.95)])
	var gt2 := GradientTexture2D.new()
	gt2.gradient = g2
	gt2.fill_from = Vector2(0, 0)
	gt2.fill_to = Vector2(0, 1)
	bottom.texture = gt2
	bottom.stretch_mode = TextureRect.STRETCH_SCALE
	bottom.position = Vector2(0, 430)
	bottom.size = Vector2(1280, 290)
	add_child(bottom)

	# Titelleiste (Fenster ziehen, minimieren, schließen)
	var top := Control.new()
	top.position = Vector2(0, 0)
	top.size = Vector2(1280, 44)
	top.mouse_filter = Control.MOUSE_FILTER_STOP
	top.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			DisplayServer.window_start_drag())
	add_child(top)
	var ic := TextureRect.new()
	ic.texture = load("res://assets/icon.png")
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.position = Vector2(14, 9)
	ic.size = Vector2(26, 26)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(ic)
	var tl := _label("KURVENFIEBER", f_bold, 15, Color(1, 1, 1, 0.8))
	tl.position = Vector2(48, 11)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(tl)
	var minb := _win_btn("—")
	minb.position = Vector2(1280 - 92, 4)
	minb.pressed.connect(func() -> void: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED))
	top.add_child(minb)
	var closeb := _win_btn("✕")
	closeb.position = Vector2(1280 - 48, 4)
	closeb.pressed.connect(func() -> void: get_tree().quit())
	top.add_child(closeb)

	gear = MenuButton.new()
	gear.text = "⚙"
	gear.flat = true
	gear.add_theme_font_size_override("font_size", 20)
	gear.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	gear.add_theme_color_override("font_hover_color", C_CYAN)
	gear.position = Vector2(1280 - 140, 4)
	gear.size = Vector2(40, 36)
	gear.tooltip_text = "Einstellungen"
	var pm := gear.get_popup()
	pm.add_theme_font_override("font", f_med)
	pm.add_theme_font_size_override("font_size", 17)
	pm.add_item("Dateien prüfen und reparieren", 0)
	pm.add_item("Installationsordner öffnen", 1)
	pm.add_item("kurvenfieber.eu öffnen", 2)
	pm.add_separator()
	pm.add_item("Abmelden", 3)
	pm.add_item("Kurvenfieber deinstallieren", 4)
	pm.id_pressed.connect(_on_gear)
	top.add_child(gear)

	# Logo + Untertitel
	logo = TextureRect.new()
	logo.texture = load("res://assets/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.position = Vector2(56, 70)
	logo.size = Vector2(520, 152)
	add_child(logo)
	var sub := _label("CLOSED ALPHA", f_bold, 18, C_CYAN)
	sub.position = Vector2(66, 226)
	sub.add_theme_constant_override("outline_size", 0)
	add_child(sub)

	# Neuigkeiten
	news_box = PanelContainer.new()
	news_box.add_theme_stylebox_override("panel", _panel_box())
	news_box.position = Vector2(56, 272)
	news_box.custom_minimum_size = Vector2(500, 0)
	news_box.size = Vector2(500, 230)
	news_box.visible = false
	add_child(news_box)
	var nv := VBoxContainer.new()
	news_box.add_child(nv)
	nv.add_child(_label("NEU IN DIESER VERSION", f_bold, 15, C_GOLD))
	news_text = RichTextLabel.new()
	news_text.fit_content = false
	news_text.custom_minimum_size = Vector2(470, 180)
	news_text.scroll_active = true
	news_text.add_theme_font_override("normal_font", f_med)
	news_text.add_theme_font_size_override("normal_font_size", 16)
	news_text.add_theme_color_override("default_color", Color(0.9, 0.93, 1.0, 0.9))
	nv.add_child(news_text)

	# Unterer Bereich: Status, Fortschritt, SPIELEN
	status_lbl = _label("", f_bold, 26)
	status_lbl.position = Vector2(56, 556)
	status_lbl.size = Vector2(800, 36)
	add_child(status_lbl)
	detail_lbl = _label("", f_med, 17, C_MUTED)
	detail_lbl.position = Vector2(56, 592)
	detail_lbl.size = Vector2(820, 26)
	detail_lbl.clip_text = true
	add_child(detail_lbl)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.position = Vector2(56, 630)
	bar.size = Vector2(820, 12)
	bar.add_theme_stylebox_override("background", _style(Color(1, 1, 1, 0.1), 6))
	bar_fill = _style(C_ORANGE, 6)
	bar_fill.shadow_color = Color(1.0, 0.5, 0.1, 0.45)
	bar_fill.shadow_size = 8
	bar.add_theme_stylebox_override("fill", bar_fill)
	add_child(bar)
	user_lbl = _label("", f_med, 15, C_MUTED)
	user_lbl.position = Vector2(56, 660)
	add_child(user_lbl)
	ver_lbl = _label("", f_med, 13, Color(1, 1, 1, 0.35))
	ver_lbl.position = Vector2(56, 684)
	add_child(ver_lbl)

	play_btn = _button("SPIELEN", true, 38)
	play_btn.position = Vector2(920, 586)
	play_btn.size = Vector2(304, 84)
	play_btn.disabled = true
	play_btn.pressed.connect(_play)
	add_child(play_btn)

	# Ebene für Karten (Setup, Anmeldung, Deinstallieren)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.05, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _panel_box(28))
	overlay.add_child(card)
	card_box = VBoxContainer.new()
	card_box.add_theme_constant_override("separation", 14)
	card.add_child(card_box)
	# Titelleiste über der Karte halten
	move_child(top, -1)


func _panel_box(pad := 20) -> StyleBoxFlat:
	var s := _style(C_PANEL, 16, Color(1, 1, 1, 0.12), 1)
	s.set_content_margin_all(pad)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 24
	return s


func _win_btn(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.flat = true
	b.size = Vector2(40, 36)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_stylebox_override("hover", _style(Color(1, 1, 1, 0.12), 8))
	b.focus_mode = Control.FOCUS_NONE
	return b


func _on_gear(id: int) -> void:
	match id:
		0:
			if install_dir != "" and token != "":
				_check_updates(true)
		1:
			OS.shell_open(install_dir if install_dir != "" else _self_exe().get_base_dir())
		2:
			OS.shell_open(_site())
		3:
			_logout()
		4:
			_page_uninstall()


func _set_status(main: String, detail: String, error := false) -> void:
	status_lbl.text = main
	status_lbl.add_theme_color_override("font_color", C_RED if error else C_TEXT)
	detail_lbl.text = detail


func _show_main() -> void:
	overlay.visible = false
	gear.visible = install_dir != ""
	for c in card_box.get_children():
		c.queue_free()


# ================================================================== Karten
func _open_card(title: String, width := 560) -> void:
	for c in card_box.get_children():
		c.queue_free()
	overlay.visible = true
	card.custom_minimum_size = Vector2(width, 0)
	card.size = Vector2(width, 0)
	card_box.add_child(_label(title, f_title, 34))
	await get_tree().process_frame
	_center_card()


func _center_card() -> void:
	card.reset_size()
	card.position = Vector2((1280 - card.size.x) / 2.0, maxf(60, (720 - card.size.y) / 2.0 + 10))


var _card_lbl: Label


func _card_text(t: String, color := C_MUTED, size := 17) -> Label:
	var l := _label(t, f_med, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(card.custom_minimum_size.x - 56, 0)
	card_box.add_child(l)
	return l


func _card_status(t: String, error := false) -> void:
	if _card_lbl and is_instance_valid(_card_lbl):
		_card_lbl.text = t
		_card_lbl.add_theme_color_override("font_color", C_RED if error else C_CYAN)
	_center_card.call_deferred()


func _field(placeholder: String, secret := false) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.secret = secret
	e.custom_minimum_size = Vector2(0, 48)
	e.add_theme_font_override("font", f_med)
	e.add_theme_font_size_override("font_size", 19)
	e.add_theme_color_override("font_color", C_TEXT)
	e.add_theme_color_override("font_placeholder_color", Color(1, 1, 1, 0.35))
	var n := _style(Color(1, 1, 1, 0.07), 10, Color(1, 1, 1, 0.16), 1)
	n.set_content_margin_all(12)
	var f := _style(Color(1, 1, 1, 0.1), 10, C_CYAN, 2)
	f.set_content_margin_all(12)
	e.add_theme_stylebox_override("normal", n)
	e.add_theme_stylebox_override("focus", f)
	card_box.add_child(e)
	return e


func _check(text: String, on := true) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = on
	c.add_theme_font_override("font", f_med)
	c.add_theme_font_size_override("font_size", 17)
	c.add_theme_color_override("font_color", C_TEXT)
	c.add_theme_color_override("font_hover_color", Color.WHITE)
	c.add_theme_color_override("font_pressed_color", C_TEXT)
	card_box.add_child(c)
	return c


func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	card_box.add_child(r)
	return r


func _page_setup() -> void:
	_set_status("", "")
	gear.visible = false
	await _open_card("Kurvenfieber installieren", 620)
	_card_text("Willkommen zur Closed Alpha! Der Launcher installiert Kurvenfieber, hält das Spiel automatisch aktuell und startet es für dich.", C_TEXT)
	card_box.add_child(_label("INSTALLATIONSORDNER", f_bold, 14, C_GOLD))
	var pe := _field("")
	pe.text = _default_install_dir().replace("/", "\\") if _is_windows() else _default_install_dir()
	card_box.remove_child(pe)
	pe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var r := _row()
	r.add_child(pe)
	var ch := _button("Ändern …")
	ch.custom_minimum_size = Vector2(120, 48)
	r.add_child(ch)
	ch.pressed.connect(func() -> void:
		DisplayServer.file_dialog_show("Installationsordner wählen", pe.text, "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_DIR, PackedStringArray(),
			func(ok: bool, sel: PackedStringArray, _i: int) -> void:
				if ok and sel.size() > 0:
					var d := sel[0]
					if not d.get_file().to_lower().begins_with("kurvenfieber"):
						d = d.path_join("Kurvenfieber")
					pe.text = d.replace("/", "\\") if _is_windows() else d))
	var desk := _check("Verknüpfung auf dem Desktop")
	var sm := _check("Eintrag im Startmenü")
	_card_text("Benötigt ca. 1 GB freien Speicher. Keine Administratorrechte nötig.", C_MUTED, 15)
	_card_lbl = _card_text("", C_CYAN, 16)
	var r2 := _row()
	r2.alignment = BoxContainer.ALIGNMENT_END
	var cancel := _button("Abbrechen")
	cancel.custom_minimum_size = Vector2(140, 56)
	cancel.pressed.connect(func() -> void: get_tree().quit())
	r2.add_child(cancel)
	var go := _button("INSTALLIEREN", true, 26)
	go.custom_minimum_size = Vector2(240, 56)
	go.pressed.connect(func() -> void:
		go.disabled = true
		_install(pe.text.strip_edges().replace("\\", "/"), desk.button_pressed, sm.button_pressed))
	r2.add_child(go)
	go.grab_focus.call_deferred()
	_center_card.call_deferred()
	if auto:
		_install(pe.text.replace("\\", "/"), true, true)


func _page_login(hint := "") -> void:
	_set_status("Anmeldung", "")
	play_btn.disabled = true
	await _open_card("Anmelden", 520)
	_card_text("Melde dich mit deinem Konto von kurvenfieber.eu an. Die Anmeldung gilt auch im Spiel.", C_TEXT)
	var n := _field("Fahrername oder E-Mail")
	n.text = user_name
	var p := _field("Passwort", true)
	_card_lbl = _card_text(hint, C_RED if hint != "" else C_CYAN, 16)
	var r := _row()
	var reg := _button("Konto erstellen")
	reg.custom_minimum_size = Vector2(170, 56)
	reg.pressed.connect(func() -> void: OS.shell_open(_site() + "/registrieren.php"))
	r.add_child(reg)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(sp)
	var go := _button("ANMELDEN", true, 26)
	go.custom_minimum_size = Vector2(210, 56)
	r.add_child(go)
	var do_login := func() -> void:
		if n.text.strip_edges() == "" or p.text == "":
			_card_status("Bitte Name und Passwort eingeben.", true)
			return
		go.disabled = true
		_card_status("Melde an …")
		await _login(n.text.strip_edges(), p.text)
		if is_instance_valid(go):
			go.disabled = false
	go.pressed.connect(do_login)
	p.text_submitted.connect(func(_s: String) -> void: do_login.call())
	n.text_submitted.connect(func(_s: String) -> void: p.grab_focus())
	(n if n.text == "" else p).grab_focus.call_deferred()
	_center_card.call_deferred()
	if auto:
		await _login(OS.get_environment("KF_USER"), OS.get_environment("KF_PASS"))


func _login(name_: String, pass_: String) -> void:
	var r := await _req("login", HTTPClient.METHOD_POST, JSON.stringify({"login": name_, "password": pass_}))
	if r.code != 200:
		_card_status(str(r.data.get("error", "Anmeldung fehlgeschlagen. Ist der Server erreichbar?")), true)
		if auto:
			_auto_done(false)
		return
	token = str(r.data.get("token", ""))
	var prof: Dictionary = r.data.get("profile", {})
	user_name = str(prof.get("name", name_))
	_save_account(str(prof.get("alpha_status", "")))
	_check_updates()


func _page_uninstall() -> void:
	_set_status("", "")
	await _open_card("Kurvenfieber deinstallieren?", 540)
	_card_text("Das Spiel, der Launcher und die Verknüpfungen werden entfernt. Dein Profil, deine Skins und dein Fortschritt bleiben in deinem Konto gespeichert.", C_TEXT)
	_card_lbl = _card_text("", C_CYAN, 16)
	var r := _row()
	r.alignment = BoxContainer.ALIGNMENT_END
	var cancel := _button("Abbrechen")
	cancel.custom_minimum_size = Vector2(150, 56)
	cancel.pressed.connect(func() -> void:
		if _uninstall or install_dir == "":
			get_tree().quit()
		else:
			_show_main()
			_check_updates())
	r.add_child(cancel)
	var go := _button("DEINSTALLIEREN", true, 24)
	go.custom_minimum_size = Vector2(250, 56)
	go.pressed.connect(func() -> void:
		go.disabled = true
		_do_uninstall())
	r.add_child(go)
	cancel.grab_focus.call_deferred()
	_center_card.call_deferred()
	if auto:
		_do_uninstall()


# ================================================================== Hilfen
func _fmt_bytes(b: int) -> String:
	if b >= 1024 * 1024 * 1024:
		return ("%.2f GB" % (b / 1073741824.0)).replace(".", ",")
	if b >= 1024 * 1024:
		return ("%.1f MB" % (b / 1048576.0)).replace(".", ",")
	return "%d KB" % maxi(1, b / 1024)


func _fmt_left(s: int) -> String:
	if s >= 86400:
		return "%d T %d Std" % [s / 86400, (s % 86400) / 3600]
	if s >= 3600:
		return "%d Std %d Min" % [s / 3600, (s % 3600) / 60]
	if s >= 60:
		return "%d Min %d s" % [s / 60, s % 60]
	return "%d s" % s


func _auto_done(ok: bool) -> void:
	if not auto:
		return
	print("KF_AUTO ", "OK " if ok else "FEHLER ", status_lbl.text, " | ", detail_lbl.text, " | version=", local.get("version", ""))
	get_tree().quit(0 if ok else 1)
