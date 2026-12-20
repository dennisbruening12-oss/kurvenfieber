extends Control
## Hauptmenü (Neubau 13.12.): 3D-Garage mit Podest im Hintergrund (MenuStage), darüber Seiten
## (scripts/menu/page_*.gd). Diese Datei schaltet die Seiten um und baut Kopfzeile, Titel,
## Tastenhinweise, Meldungen, Rückfragen und die Bildschirmtastatur.
##
## Test: godot --path . res://scenes/main_menu.tscn -- --menupage=<seite>[:<arg>] --shot=1 --shotpath=/tmp/x.png

const PAGES := {
	"main": "res://scripts/menu/page_main.gd",
	"local": "res://scripts/menu/page_local.gd",
	"story": "res://scripts/menu/page_story.gd",
	"players": "res://scripts/menu/player_select.gd",
	"setup": "res://scripts/menu/page_setup.gd",
	"online": "res://scripts/menu/page_online.gd",
	"online_modes": "res://scripts/menu/page_online_modes.gd",
	"tournament": "res://scripts/menu/page_tournament.gd",
	"lobby": "res://scripts/menu/page_lobby.gd",
	"netlobby": "res://scripts/menu/page_netlobby.gd",
	"garage": "res://scripts/menu/page_garage.gd",
	"tune": "res://scripts/menu/page_tune.gd",
	"skins": "res://scripts/menu/page_skins.gd",
	"profile": "res://scripts/menu/page_profile.gd",
	"pick": "res://scripts/menu/page_pick.gd",
	"shop": "res://scripts/menu/page_shop.gd",
	"settings": "res://scripts/menu/page_settings.gd",
	"login": "res://scripts/menu/page_login.gd",
	"casual": "res://scripts/menu/page_casual.gd",
	"stats": "res://scripts/menu/page_stats.gd",
	"feedback": "res://scripts/menu/page_feedback.gd",
	"challenges": "res://scripts/menu/page_challenges.gd",
	"friends": "res://scripts/menu/page_friends.gd",
}
const VERSION := "Closed Alpha · 0.8"

var stage: MenuStage
var _test_mode := false
var thumbs: Thumbs
var shade_l: TextureRect
var shade_b: TextureRect
var dim: ColorRect
var page_root: Control
var head: Control
var title_box: VBoxContainer
var title_l: Label
var crumb_l: Label
var top_right: HBoxContainer
var credits_l: Label
var boxes_l: Label
var prof_name: Label
var prof_title: Label
var prof_lvl: LevelUI.Badge
var prof_bar: LevelUI.Bar
var _shown_level := -1
var prof_pic: TextureRect
var foot: HBoxContainer
var overlay: Control
var pages := {}
var cur: MenuPage
var stack: Array = []          # [[id, arg], ...]
var osk: Osk
var osk_layer: Control
var osk_cb: Callable
var dialog: Control
var title_screen: Control
var busy := false
var rng := RandomNumberGenerator.new()
var last_device := "kbm"       # Gerät der letzten Eingabe (Spieler 1 beim Öffnen der Spielerauswahl)
var pending_invite := ""       # Freund, der eingeladen wird, sobald der neue Freundesraum steht (friends_ui.gd)


func _ready() -> void:
	rng.randomize()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	theme = _theme()
	stage = MenuStage.new()
	add_child(stage)
	stage.show_vehicle(Game.vehicle)
	thumbs = Thumbs.new()
	add_child(thumbs)
	_build_frame()
	Account.changed.connect(_on_account)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	Account.social_changed.connect(_on_social)
	var test := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--menupage="):
			test = a.split("=")[1]
	_test_mode = test != "" and test != "login"
	IntroScene.start_menu_music(get_tree())
	if Game.menu_return == "story":   # zurück aus der Story-Szene: gleich die Kapitel
		Game.menu_return = ""
		open("main", null, false)
		open("local")
		open("story")
		_skip_title()
	elif Game.menu_return == "casual":   # zurück aus einem Casual-Rennen: wieder in den Startraum
		Game.menu_return = ""
		open("main", null, false)
		open("online")
		open("online_modes", "casual")
		open("casual", null)
		_skip_title()
	elif Game.menu_return == "casual_search":   # Casual-Rennen vorbei, Spieler will das nächste suchen
		var cm := str(Game.menu_arg) if Game.menu_arg != null else "einzel"
		Game.menu_return = ""
		Game.menu_arg = null
		open("main", null, false)
		open("online")
		open("online_modes", "casual")
		open("casual", {"mode": cm})
		_skip_title()
	elif Game.menu_return == "tournament":   # zurück aus einem Turnier-Rennen: Turnier-Übersicht
		Game.menu_return = ""
		open("main", null, false)
		open("online")
		open("tournament")
		_skip_title()
	elif Game.menu_return == "netlobby" or Game.menu_return == "online":   # zurück aus einem Online-Rennen
		var to := Game.menu_return
		Game.menu_return = ""
		open("main", null, false)
		open("online")
		if to == "netlobby" and Net.active:
			open("netlobby")
		_skip_title()
	elif not Game.intro_shown and test == "":
		_show_title_screen()
	else:
		open("main", null, false)
		_skip_title()
	Game.intro_shown = true
	if test != "":
		_test_shot.call_deferred(test)


func _theme() -> Theme:
	var t := Theme.new()
	t.default_font = MenuUI.font("m")
	t.default_font_size = 22
	var sb := MenuUI.box(Color(0.02, 0.03, 0.05, 0.92), 10, 1, MenuUI.LINE, 10.0)
	t.set_stylebox("panel", "TooltipPanel", sb)
	return t


# =====================================================================
#  Rahmen: Abdunkelung, Kopfzeile, Titel, Fußzeile
# =====================================================================
func _build_frame() -> void:
	# Lesbarkeit: links und unten dunkler Verlauf über der 3D-Szene
	shade_l = MenuUI.grad_rect(Color(MenuUI.BG, 0.88), Color(MenuUI.BG, 0.0), true)
	shade_l.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade_l.offset_right = 1150
	add_child(shade_l)
	shade_b = MenuUI.grad_rect(Color(MenuUI.BG, 0.0), Color(MenuUI.BG, 0.85))
	shade_b.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	shade_b.offset_top = -260
	add_child(shade_b)
	var shade_t := MenuUI.grad_rect(Color(MenuUI.BG, 0.8), Color(MenuUI.BG, 0.0))
	shade_t.set_anchors_preset(Control.PRESET_TOP_WIDE)
	shade_t.offset_bottom = 200
	add_child(shade_t)
	dim = ColorRect.new()
	dim.color = Color(MenuUI.BG, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	page_root = Control.new()
	page_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	page_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page_root)
	# Kopfzeile
	head = Control.new()
	head.set_anchors_preset(Control.PRESET_TOP_WIDE)
	head.offset_bottom = 110
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	var logo := MenuUI.tex_rect(MenuUI.load_tex("res://assets/ui/logo.png"), false)
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.position = Vector2(64, 30)
	logo.size = Vector2(220, 58)
	head.add_child(logo)
	top_right = MenuUI.hbox(22)
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top_right.offset_left = -900
	top_right.offset_right = -64
	top_right.offset_top = 30
	top_right.offset_bottom = 92
	top_right.alignment = BoxContainer.ALIGNMENT_END
	head.add_child(top_right)
	var bx := MenuUI.hbox(8)
	bx.add_child(MenuGlyph.make("box", 34, MenuUI.ORANGE_HI))
	boxes_l = MenuUI.lbl("0", 24, MenuUI.TEXT, "b")
	bx.add_child(boxes_l)
	top_right.add_child(bx)
	var cc := MenuUI.credits_chip(Game.credits, 24)
	credits_l = cc.get_node("Amount")
	top_right.add_child(cc)
	var pc := PanelContainer.new()
	var pst := MenuUI.box(Color(0.04, 0.06, 0.1, 0.7), 30, 1, MenuUI.LINE, 6.0)
	pst.content_margin_right = 22
	pc.add_theme_stylebox_override("panel", pst)
	var ph := MenuUI.hbox(12)
	pc.add_child(ph)
	var pic_bg := Panel.new()
	pic_bg.custom_minimum_size = Vector2(50, 50)
	pic_bg.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	pic_bg.add_theme_stylebox_override("panel", MenuUI.box(Color("1b2230"), 25, 0, Color.TRANSPARENT, 0))
	prof_pic = MenuUI.tex_rect(null)
	prof_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic_bg.add_child(prof_pic)
	ph.add_child(pic_bg)
	# Level (Dennis 20.12.): Abzeichen neben dem Bild, XP-Leiste unter Name und Titel
	prof_lvl = LevelUI.badge(Challenges.level(), 44)
	prof_lvl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(prof_lvl)
	var pv := MenuUI.vbox(-6)
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	prof_name = MenuUI.lbl("", 22, MenuUI.TEXT, "b")
	prof_title = MenuUI.lbl("", 16, MenuUI.ORANGE_HI, "s")
	pv.add_child(prof_name)
	pv.add_child(prof_title)
	pv.add_child(MenuUI.spacer(9))
	prof_bar = LevelUI.bar(170, 7, Challenges.frac())
	pv.add_child(prof_bar)
	ph.add_child(pv)
	top_right.add_child(pc)
	# Seitentitel
	title_box = MenuUI.vbox(-4)
	title_box.position = Vector2(92, 104)
	add_child(title_box)
	crumb_l = MenuUI.lbl("", 20, MenuUI.MUTED, "b")
	title_box.add_child(crumb_l)
	title_l = MenuUI.title("", 76)
	title_box.add_child(title_l)
	# Fußzeile
	foot = MenuUI.hbox(30)
	foot.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	foot.offset_left = 92
	foot.offset_top = -76
	foot.offset_bottom = -30
	foot.offset_right = 1400
	add_child(foot)
	var ver := MenuUI.lbl(VERSION, 17, MenuUI.FAINT, "s")
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ver.offset_left = -400
	ver.offset_right = -64
	ver.offset_top = -64
	ver.offset_bottom = -36
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(ver)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	refresh_top()


var _shown_credits := -1
var _shown_boxes := -1
func refresh_top() -> void:
	# Credits zählen sichtbar hoch/runter, Zahl springt kurz (Spielgefühl)
	if _shown_credits < 0:
		_shown_credits = Game.credits
		credits_l.text = MenuUI.num(Game.credits)
	elif _shown_credits != Game.credits:
		var from := _shown_credits
		_shown_credits = Game.credits
		var up := Game.credits > from
		credits_l.add_theme_color_override("font_color", MenuUI.GREEN if up else MenuUI.RED)
		var tw := credits_l.create_tween()
		tw.tween_method(func(v: float) -> void: credits_l.text = MenuUI.num(int(v)), float(from), float(Game.credits), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void: credits_l.add_theme_color_override("font_color", MenuUI.GOLD))
		_pop(credits_l)
	if _shown_boxes != Game.loot_boxes:
		if _shown_boxes >= 0:
			_pop(boxes_l)
		_shown_boxes = Game.loot_boxes
	boxes_l.text = str(Game.loot_boxes)
	prof_name.text = Game.player_name()
	prof_title.text = str(Game.TITLES.get(Game.profile.get("title", "neuling"), "")).to_upper()
	prof_pic.texture = ProfilePages.my_avatar()
	var lv := Challenges.level()
	if _shown_level >= 0 and lv != _shown_level:
		prof_bar.animate(0.0, Challenges.frac(), 0, 0.2)
	else:
		prof_bar.frac = Challenges.frac()
	prof_lvl.set_level(lv, _shown_level >= 0 and lv != _shown_level)
	_shown_level = lv
	_show_news()


## Level-Ups und fertige Aufgaben aus Challenges.news als Meldung zeigen
func _show_news() -> void:
	if Challenges.news.is_empty() or overlay == null:
		return
	var items: Array = Challenges.news.duplicate()
	Challenges.news.clear()
	var dly := 0.0
	for n in items:
		var msg := ""
		var col := MenuUI.GOLD
		if str(n.get("kind", "")) == "level":
			msg = "LEVEL %d ERREICHT!  +%d Credits%s" % [int(n["level"]), int(n["cr"]), " + Loot-Box" if bool(n.get("box", false)) else ""]
		else:
			msg = ("Season-Aufgabe geschafft: " if bool(n.get("season", false)) else "Aufgabe geschafft: ") + str(n["text"])
			col = MenuUI.GREEN
		get_tree().create_timer(dly).timeout.connect(toast.bind(msg, col))
		dly += 2.6


func _pop(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(1.3, 1.3), 0.08)
	tw.tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_prompts(list: Array) -> void:
	for c in foot.get_children():
		c.queue_free()
	for p in list:
		foot.add_child(MenuUI.prompt(p[0], p[1]))


# =====================================================================
#  Seiten
# =====================================================================
func page(id: String) -> MenuPage:
	if not pages.has(id):
		var p: MenuPage = load(PAGES[id]).new()
		p.m = self
		p.pid = id
		p.visible = false
		page_root.add_child(p)
		pages[id] = p
	return pages[id]


func open(id: String, a = null, push: bool = true) -> void:
	if cur != null and push:
		stack.append([cur.pid, cur.arg])
	_switch(id, a, 1)


func back() -> void:
	if osk_layer != null or dialog != null:
		return
	if cur != null and cur.back():
		return
	if stack.is_empty():
		if cur != null and cur.pid == "main":
			ask("Spiel beenden?", "Kurvenfieber wird geschlossen.", "BEENDEN", func() -> void: get_tree().quit())
		return
	var b: Array = stack.pop_back()
	MenuUI.sfx(self, "back")
	_switch(b[0], b[1], -1)


## zurück bis zu einer Seite im Verlauf (oder Hauptmenü)
func back_to(id: String) -> void:
	while not stack.is_empty() and stack[-1][0] != id:
		stack.pop_back()
	if stack.is_empty():
		_switch("main", null, -1)
	else:
		var b: Array = stack.pop_back()
		_switch(b[0], b[1], -1)


## Pflicht-Anmeldung (Dennis 19.12.): ohne Konto nur die Anmeldeseite.
## Tests (--menupage) und KF_NOLOGIN=1 überspringen das.
func login_needed() -> bool:
	return not Account.logged_in() and not _test_mode and OS.get_environment("KF_NOLOGIN") != "1"


## nach erfolgreicher Anmeldung ins Hauptmenü
func enter_home() -> void:
	stack.clear()
	_switch("main", null, 1)


func _switch(id: String, a, dir: int) -> void:
	if id != "login" and login_needed():
		stack.clear()
		id = "login"
		a = null
	var old := cur
	var p := page(id)
	if old != null and old != p:
		old.leave()
		var tw0 := old.create_tween().set_parallel(true)
		tw0.tween_property(old, "modulate:a", 0.0, 0.14)
		tw0.tween_property(old, "position:x", -50.0 * dir, 0.16)
		tw0.chain().tween_callback(func() -> void:
			if cur != old:
				old.visible = false)
	cur = p
	p.arg = a
	if not p.built:
		p.built = true
		p.build()
	p.visible = true
	p.enter(a)
	p.modulate.a = 0.0
	p.position.x = 70.0 * dir
	var tw := p.create_tween().set_parallel(true)
	tw.tween_property(p, "modulate:a", 1.0, 0.24).set_delay(0.06)
	tw.tween_property(p, "position:x", 0.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.06)
	# Titel
	title_box.visible = p.title != ""
	if p.title != "":
		title_l.text = p.title
		crumb_l.text = p.crumb
		var gm: ShaderMaterial = title_l.material
		gm.set_shader_parameter("width", 76 * 0.6 * maxf(4.0, p.title.length()))
		title_box.modulate.a = 0.0
		var tt := title_box.create_tween()
		tt.tween_property(title_box, "modulate:a", 1.0, 0.25)
		MenuUI.sweep(title_l, 0.9)
	# Kamera, Unschärfe, Auto
	stage.go(p.shot, p.blur)
	stage.car_pivot.visible = p.show_car
	var dt := dim.create_tween()
	dt.tween_property(dim, "color:a", 0.45 if p.blur else 0.0, 0.35)
	set_prompts(p.prompts())
	refresh_top()
	if dir != 0:
		MenuUI.sfx(self, "whoosh" if dir > 0 else "back")
	_focus_later(p)


func _focus_later(p: MenuPage) -> void:
	await get_tree().process_frame
	if cur == p and osk_layer == null and dialog == null:
		p.focus_default()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		last_device = "pad:%d" % e.device
	elif e is InputEventKey or e is InputEventMouseButton:
		last_device = "kbm"
	if title_screen != null:
		if (e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton) and e.pressed:
			_leave_title_screen()
			get_viewport().set_input_as_handled()
		return
	if busy:
		get_viewport().set_input_as_handled()
		return
	if osk_layer != null:
		osk.feed(e)
		get_viewport().set_input_as_handled()
		return
	if dialog != null:
		if e.is_action_pressed("ui_cancel"):
			_close_dialog(true)
			get_viewport().set_input_as_handled()
		return
	if cur != null and cur.on_input(e):
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("ui_cancel"):
		back()
		get_viewport().set_input_as_handled()


# =====================================================================
#  Titelbild (erster Start): Logo, "Drücke eine Taste", Kameraflug in die Garage
# =====================================================================
func _show_title_screen() -> void:
	for n in [head, title_box, foot, shade_l]:
		n.modulate.a = 0.0
	title_screen = Control.new()
	title_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(title_screen)
	var logo := MenuUI.tex_rect(MenuUI.load_tex("res://assets/ui/logo.png"), false)
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size = Vector2(1100, 300)
	logo.position = Vector2(960 - 550, 300)
	logo.pivot_offset = logo.size * 0.5
	var sm := ShaderMaterial.new()
	sm.shader = MenuUI.SHINE
	sm.set_shader_parameter("reveal", 0.0)
	sm.set_shader_parameter("shine", -1.0)
	sm.set_shader_parameter("glow", 0.0)
	logo.material = sm
	title_screen.add_child(logo)
	var hint := MenuUI.hbox(14)
	hint.alignment = BoxContainer.ALIGNMENT_CENTER
	hint.position = Vector2(0, 760)
	hint.size = Vector2(1920, 50)
	hint.add_child(MenuGlyph.make("ok", 40))
	hint.add_child(MenuUI.lbl("ZUM STARTEN DRÜCKEN", 30, MenuUI.TEXT, "b"))
	hint.modulate.a = 0.0
	title_screen.add_child(hint)
	var tw := create_tween()
	tw.tween_interval(0.3)
	tw.tween_method(func(v: float) -> void: sm.set_shader_parameter("reveal", v), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(v: float) -> void: sm.set_shader_parameter("glow", v), 1.4, 0.35, 1.4)
	tw.tween_method(func(v: float) -> void: sm.set_shader_parameter("shine", v), -0.1, 1.3, 1.0)
	tw.tween_property(hint, "modulate:a", 1.0, 0.4)
	tw.tween_callback(func() -> void:
		if hint.is_inside_tree():
			var pt := hint.create_tween().set_loops()
			pt.tween_property(hint, "modulate:a", 0.35, 0.9).set_trans(Tween.TRANS_SINE)
			pt.tween_property(hint, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE))
	stage.go("intro")


func _leave_title_screen() -> void:
	var ts := title_screen
	title_screen = null
	MenuUI.sfx(self, "whoosh")
	var tw := ts.create_tween().set_parallel(true)
	tw.tween_property(ts, "modulate:a", 0.0, 0.35)
	tw.tween_property(ts, "scale", Vector2(1.08, 1.08), 0.35)
	ts.pivot_offset = Vector2(960, 540)
	tw.chain().tween_callback(ts.queue_free)
	open("main", null, false)
	_skip_title()


func _skip_title() -> void:
	for n in [head, title_box, foot, shade_l]:
		var tw: Tween = n.create_tween()
		tw.tween_property(n, "modulate:a", 1.0, 0.5)


# =====================================================================
#  Meldung, Rückfrage, Bildschirmtastatur, Blitz
# =====================================================================
func toast(msg: String, col: Color = MenuUI.ORANGE) -> void:
	var p := PanelContainer.new()
	var s := MenuUI.box(Color(0.03, 0.05, 0.08, 0.94), 26, 2, col, 14.0)
	s.content_margin_left = 26
	s.content_margin_right = 26
	s.shadow_color = Color(col, 0.35)
	s.shadow_size = 18
	p.add_theme_stylebox_override("panel", s)
	p.add_child(MenuUI.lbl(msg, 24, MenuUI.TEXT, "s"))
	overlay.add_child(p)
	p.reset_size()
	p.position = Vector2(960 - p.size.x * 0.5, 126)
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(p, "position:y", 112.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.35)
	tw.tween_callback(p.queue_free)


## Rückfrage mit zwei Knöpfen; ok_cb bei Bestätigung
var dialog_cancel_cb := Callable()   # optional: bei Abbrechen (nach ask() setzen)
func ask(head_txt: String, body: String, ok_txt: String, ok_cb: Callable, cancel_txt: String = "ABBRECHEN") -> void:
	if dialog != null:
		return
	dialog_cancel_cb = Callable()
	dialog = ColorRect.new()
	(dialog as ColorRect).color = Color(0, 0, 0, 0.6)
	dialog.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dialog)
	var p := MenuUI.panel(36, 22)
	p.custom_minimum_size = Vector2(760, 0)
	dialog.add_child(p)
	var v := MenuUI.vbox(18)
	p.add_child(v)
	v.add_child(MenuUI.title(head_txt.to_upper(), 46))
	v.add_child(MenuUI.wrap(MenuUI.lbl(body, 24, MenuUI.MUTED), 680))
	var h := MenuUI.hbox(16)
	var ok := MenuEntry.make(1, ok_txt, "", "", 330, 64)
	ok.idx = 0
	var no := MenuEntry.make(2, cancel_txt, "", "", 330, 64)
	no.idx = 0
	h.add_child(ok)
	h.add_child(no)
	v.add_child(h)
	link_row([ok, no])
	ok.pressed.connect(func() -> void:
		_close_dialog()
		ok_cb.call())
	no.pressed.connect(func() -> void: _close_dialog(true))
	p.reset_size()
	p.position = Vector2(960, 540) - p.size * 0.5
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2(0.9, 0.9)
	dialog.modulate.a = 0.0
	var tw := dialog.create_tween().set_parallel(true)
	tw.tween_property(dialog, "modulate:a", 1.0, 0.15)
	tw.tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	no.grab_focus.call_deferred()


## Auswahl mit mehreren Knöpfen untereinander (z. B. Fahrer in der Lobby): options = [[Text, Callable], ...].
## Der letzte Knopf ist "Abbrechen" (Kreis/Esc). Fokus bleibt im Fenster (oben/unten läuft im Kreis).
func choose(head_txt: String, body: String, options: Array, cancel_txt: String = "ABBRECHEN") -> void:
	if dialog != null:
		return
	dialog_cancel_cb = Callable()
	dialog = ColorRect.new()
	(dialog as ColorRect).color = Color(0, 0, 0, 0.6)
	dialog.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dialog)
	var p := MenuUI.panel(36, 22)
	p.custom_minimum_size = Vector2(640, 0)
	dialog.add_child(p)
	var v := MenuUI.vbox(14)
	p.add_child(v)
	v.add_child(MenuUI.title(head_txt.to_upper(), 46))
	if body != "":
		v.add_child(MenuUI.wrap(MenuUI.lbl(body, 22, MenuUI.MUTED), 560))
	var btns: Array[MenuEntry] = []
	for i in options.size():
		var o: Array = options[i]
		var b := MenuEntry.make(i + 1, str(o[0]), "", "", 560, 62)
		var cb: Callable = o[1]
		b.pressed.connect(func() -> void:
			_close_dialog()
			cb.call())
		v.add_child(b)
		btns.append(b)
	var no := MenuEntry.make(0, cancel_txt, "", "", 560, 62)
	no.idx = 0
	no.pressed.connect(func() -> void: _close_dialog(true))
	v.add_child(no)
	btns.append(no)
	for i in btns.size():
		var b := btns[i]
		b.focus_neighbor_top = b.get_path_to(btns[(i - 1 + btns.size()) % btns.size()])
		b.focus_neighbor_bottom = b.get_path_to(btns[(i + 1) % btns.size()])
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)
		b.focus_previous = b.focus_neighbor_top
		b.focus_next = b.focus_neighbor_bottom
	p.reset_size()
	p.position = Vector2(960, 540) - p.size * 0.5
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2(0.9, 0.9)
	dialog.modulate.a = 0.0
	var tw := dialog.create_tween().set_parallel(true)
	tw.tween_property(dialog, "modulate:a", 1.0, 0.15)
	tw.tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	btns[0].grab_focus.call_deferred()


func _close_dialog(cancelled: bool = false) -> void:
	if dialog == null:
		return
	dialog.queue_free()
	dialog = null
	if cancelled and dialog_cancel_cb.is_valid():
		dialog_cancel_cb.call()
	dialog_cancel_cb = Callable()
	if cur != null:
		cur.focus_default()


## Knöpfe einer Reihe in einem Popup fest miteinander verbinden: links/rechts nur innerhalb der Reihe,
## hoch/runter bleibt stehen. Sonst sucht Godot den nächsten Knopf nach Lage und springt in die Seite dahinter.
static func link_row(btns: Array) -> void:
	for i in btns.size():
		var b: Control = btns[i]
		var l: Control = btns[maxi(0, i - 1)]
		var r: Control = btns[mini(btns.size() - 1, i + 1)]
		b.focus_neighbor_left = b.get_path_to(l)
		b.focus_neighbor_right = b.get_path_to(r)
		b.focus_neighbor_top = b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(b)
		b.focus_previous = b.get_path_to(l)
		b.focus_next = b.get_path_to(r)


## Fokus-Falle: solange ein Popup offen ist (Rückfrage oder modal_root() der Seite), darf der Fokus
## nicht in die Seite dahinter wandern. Rutscht er doch hinaus, springt er auf den letzten Knopf im Popup zurück.
var _modal_last: Control
func _modal_root() -> Control:
	if dialog != null:
		return dialog
	if cur != null:
		return cur.modal_root()
	return null


func _on_focus_changed(c: Control) -> void:
	var root := _modal_root()
	if root == null or not is_instance_valid(root):
		_modal_last = null
		return
	if root.is_ancestor_of(c):
		_modal_last = c
		return
	var back_to: Control = _modal_last if _modal_last != null and is_instance_valid(_modal_last) and root.is_ancestor_of(_modal_last) else null
	if back_to == null:
		for b in root.find_children("*", "BaseButton", true, false):
			if (b as Control).focus_mode != Control.FOCUS_NONE and (b as Control).is_visible_in_tree():
				back_to = b
				break
	if back_to != null:
		back_to.grab_focus.call_deferred()
	else:
		c.release_focus.call_deferred()


## Konto-Abgleich mit kurvenfieber.eu: Hinweis zeigen, Kopfzeile und Seite auffrischen
func _on_account(msg: String, ok: bool) -> void:
	if msg != "":
		toast(msg, MenuUI.GREEN if ok else MenuUI.RED)
	refresh_top()
	if login_needed() and cur != null and cur.pid != "login":
		stack.clear()
		_switch("login", null, -1)
		return
	if cur != null and cur.has_method("account_changed"):
		cur.account_changed()


## Party: Einladungen anzeigen, dem Party-Leiter in einen Raum folgen
var _asked_invites := {}
var _last_go := -1
var _seen_friend_req := {}
var _friend_req_init := false
func _on_social() -> void:
	refresh_top()
	if cur != null and cur.has_method("social_changed"):
		cur.social_changed()
	# Neue Freundschaftsanfragen: kurze Meldung (beantwortet wird in Online > Freunde)
	for fr in Account.friend_requests():
		var fid := int(fr.get("id", 0))
		if _seen_friend_req.has(fid):
			continue
		_seen_friend_req[fid] = true
		if _friend_req_init:
			MenuUI.sfx(self, "buy")
			toast("%s möchte dein Freund sein (Online > Freunde)" % str(fr.get("from", "")), MenuUI.GREEN)
	_friend_req_init = true
	for inv in Account.social.get("invites", []):
		var iid := int(inv["id"])
		if _asked_invites.has(iid) or dialog != null or osk_layer != null:
			continue
		_asked_invites[iid] = true
		MenuUI.sfx(self, "buy")
		ask("Party-Einladung", "%s lädt dich in die Party ein. Ihr fahrt dann zusammen in Casual- und Freundesräumen." % inv["from"], "ANNEHMEN", func() -> void:
			var e: String = await Account.party("accept", iid)
			toast(e if e != "" else "Du bist jetzt in der Party", MenuUI.RED if e != "" else MenuUI.GREEN), "ABLEHNEN")
		dialog_cancel_cb = func() -> void: Account.party("decline", iid)
		break
	# Einladung in einen Freundesraum (Mit Freunden, Raumcode)
	for inv in Account.social.get("room_invites", []):
		var rid := -int(inv["id"]) - 1   # eigener Schlüsselbereich neben den Party-Einladungen
		if _asked_invites.has(rid) or dialog != null or osk_layer != null:
			continue
		_asked_invites[rid] = true
		var rcode := str(inv.get("code", ""))
		var rinv := int(inv["id"])
		MenuUI.sfx(self, "buy")
		ask("Einladung zum Rennen", "%s lädt dich in seinen Raum ein (Raumcode %s)." % [inv["from"], rcode], "BEITRETEN", func() -> void:
			var r: Dictionary = await Account.friends("accept", rinv)
			if r.has("error"):
				toast(str(r["error"]), MenuUI.RED)
				return
			_open_friends_room(r), "ABLEHNEN")
		dialog_cancel_cb = func() -> void: Account.friends("decline", rinv)
		break
	var p = Account.social.get("party")
	if p is Dictionary and not bool(p.get("leader", false)):
		var go: Dictionary = p.get("go", {})
		var ts := int(go.get("ts", 0))
		if _last_go < 0:
			_last_go = ts   # alte Suche beim Start nicht nachholen
		elif ts > _last_go and int(go.get("port", 0)) > 0:
			_last_go = ts
			var gmode := str(go.get("mode", ""))
			if gmode.begins_with("friends:"):
				var gcode := gmode.substr(8)
				if not (Net.active and str(Net.settings.get("_code", "")) == gcode):
					toast("Dein Party-Leiter hat einen Raum erstellt")
					_open_friends_room({"port": int(go["port"]), "code": gcode})
			elif not (Net.active and str(Net.settings.get("_room", "")) == "casual"):
				toast("Dein Party-Leiter hat einen Raum gefunden")
				if Net.active:
					Net.leave()
				open("casual", {"mode": str(go.get("mode", "einzel")), "port": int(go["port"])})


## In einen Freundesraum wechseln (Einladung angenommen oder Party folgt): {"port", "code"}
func _open_friends_room(r: Dictionary) -> void:
	if Net.active:
		Net.leave()
	if cur != null and cur.pid == "netlobby":
		_switch("netlobby", r, 1)   # schon auf der Seite: nicht doppelt in den Verlauf
		return
	if cur == null or cur.pid != "online":
		open("online")
	open("netlobby", r)


## Bildschirmtastatur; cb(text) bei Fertig (nicht bei Abbruch)
func keyboard(start: String, caption: String, cb: Callable, max_len: int = 16, secret: bool = false) -> void:
	osk_layer = ColorRect.new()
	(osk_layer as ColorRect).color = Color(0, 0, 0, 0.55)
	osk_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(osk_layer)
	var p := MenuUI.panel(30, 22)
	osk_layer.add_child(p)
	osk = Osk.make(start, caption, MenuUI.ORANGE, 72.0)
	osk.max_len = max_len
	osk.secret = secret
	p.add_child(osk)
	p.reset_size()
	p.position = Vector2(960, 560) - p.size * 0.5
	osk_cb = cb
	osk.done.connect(func(t: String) -> void:
		_close_keyboard()
		osk_cb.call(t))
	osk.cancelled.connect(_close_keyboard)
	get_viewport().gui_release_focus()
	set_prompts([["ok", "Tippen"], ["back", "Löschen"], ["extra", "Groß/Klein"], ["start", "Fertig"]])


func _close_keyboard() -> void:
	if osk_layer != null:
		osk_layer.queue_free()
	osk_layer = null
	osk = null
	if cur != null:
		set_prompts(cur.prompts())
		cur.focus_default()


## Bildschirmblitz (Loot-Box, Kauf)
func flash(c: Color, strength: float = 0.6) -> void:
	var r := ColorRect.new()
	r.color = Color(c, strength)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(r)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 0.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(r.queue_free)


func deny(msg: String) -> void:
	MenuUI.sfx(self, "deny")
	toast(msg, MenuUI.RED)


# =====================================================================
#  Rennen starten (aus der Renneinstellung)
# =====================================================================
func start_race() -> void:
	Game.save_settings()
	Game.start_cup()
	busy = true
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(fade)
	MenuUI.sfx(self, "whoosh")
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.35)
	tw.tween_callback(func() -> void:
		if Game.is_story():
			Game.story_phase = "in"
			get_tree().change_scene_to_file("res://scenes/story.tscn")
			return
		var lay: Dictionary = Track.LAYOUTS[Game.current_track()]
		Loading.make(self, str(lay.get("name", "")), "Strecke wird aufgebaut …", str(lay.get("id", "")))
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().change_scene_to_file("res://scenes/race.tscn"))


static func fmt_time(x: float) -> String:
	return "%d:%05.2f" % [int(x / 60.0), fmod(x, 60.0)]


# =====================================================================
#  Nur Tests: Seite öffnen und Bildschirmfoto speichern (--menupage=seite[:arg])
# =====================================================================
func _test_shot(spec: String) -> void:
	var parts := spec.split(":")
	var id := parts[0]
	var a = parts[1] if parts.size() > 1 else null
	await get_tree().process_frame
	match id:
		"title":
			_show_title_screen()
			await get_tree().create_timer(3.5).timeout
		"main":
			pass
		"cam":
			for n in [page_root, head, title_box, foot, shade_l, shade_b, dim]:
				n.visible = false
			stage.snap(a)
		"osk":
			open("profile")
			await get_tree().create_timer(0.5).timeout
			keyboard("Dennis", "DEIN NAME", func(_t: String) -> void: pass)
		"dialog":
			ask("Fahrzeug kaufen?", "Sprinter für 8.000 Credits freischalten?", "KAUFEN", func() -> void: pass)
		"players":
			Game.mode = a if a != null else "single"
			open("local")
			open("players", Game.mode)
			var ps = cur
			var n := 1 if a == null else 4
			if parts.size() > 2:
				n = parts[2].to_int()
			ps.test_fill(n)
		"setup":
			open("local")
			if a == "story":
				Game.story_ch = 0
				Game.mode = "story"
				Game.players = []
			else:
				Game.mode = a if a != null else "single"
			open("setup", Game.mode)
		"story", "local", "online", "garage", "profile", "shop", "settings", "tournament":
			if id == "story":
				open("local")
			if id == "tournament":
				open("online")
			open(id, a)
		"challenges", "home_ch":
			Challenges.test_fill()
			refresh_top()
			if id == "challenges":
				open("challenges", a)
			else:
				cur.enter(null)
		"netlobby":
			open("online")
			if a == "host":
				Net.host()
			elif a == "room":   # Freundesraum auf einem lokalen Server (scenes/server.tscn)
				Net.join("127.0.0.1", Net.PORT, "K7XPM")
				await get_tree().create_timer(2.0).timeout
			open("netlobby")
			if parts.size() > 2 and parts[2] == "pick":   # Fahrer-Auswahl (Freundschaftsanfrage/meiden)
				await get_tree().create_timer(maxf(1.0, Game.shot - 1.0)).timeout
				for pid in Net.players:
					if int(pid) != Net.my_id:
						FriendsUI.player_menu(self, str(Net.players[pid].get("name", "")))
						break
		"friends":   # Freundesliste (KF_API auf lokale Homepage), :menu = Auswahl für einen Lobby-Fahrer
			open("online")
			open("friends")
			if a == "menu":
				await get_tree().create_timer(maxf(1.0, Game.shot - 1.0)).timeout
				FriendsUI.player_menu(self, "Fritz")
		"online_modes":
			open("online")
			open("online_modes", a if a != null else "casual")
		"search", "room":
			open("online")
			var k: String = a if a != null else "casual"
			open("online_modes", k)
			var defs: Array = cur.CASUAL if k == "casual" else cur.RANKED
			var mi := 2 if parts.size() > 2 else 0
			open("lobby", {"kind": k, "mode": defs[mini(mi, defs.size() - 1)]})
			if id == "room":
				cur.test_room(12.0)
		"tune":
			Game.credits = maxi(Game.credits, 3000)
			open("garage")
			open("tune", int(a) if a != null else Game.vehicle)
		"skins":
			open("garage")
			open("tune", Game.vehicle)
			open("skins", int(a) if a != null else 0)
		"pick":
			open("profile")
			open("pick", a if a != null else "avatar")
		"popfocus":   # Test: Ranked-Hinweis öffnen, Steuerkreuz links/rechts/hoch, Fokus muss im Popup bleiben
			open("online")
			await get_tree().create_timer(0.8).timeout
			cur._alpha_note("ranked")
			await get_tree().create_timer(0.5).timeout
			for dir in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT]:
				for pr in [true, false]:
					var ev := InputEventJoypadButton.new()
					ev.button_index = dir
					ev.pressed = pr
					Input.parse_input_event(ev)
					await get_tree().process_frame
				await get_tree().process_frame
				await get_tree().process_frame
				var fo := get_viewport().gui_get_focus_owner()
				print("POPFOCUS taste=%d fokus=%s im_popup=%s" % [dir, (fo as MenuEntry).ttl if fo is MenuEntry else str(fo), dialog != null and dialog.is_ancestor_of(fo)])
		"weekly":   # Test: Wochen-Shop mit 3 umgedrehten Karten
			Game.weekly = {}
			for i in 3:
				Game.flip_weekly(i)
			open("shop", "0")
		"box":
			Game.loot_boxes = maxi(Game.loot_boxes, 1)
			Game.test_banner = a == "banner"
			open("shop", "1")
			await get_tree().create_timer(0.5).timeout
			cur.open_box()
			await get_tree().create_timer(1.75 if a == "crate" else 4.5).timeout
			if a == "crate":
				get_viewport().get_texture().get_image().save_png(Game.shot_path)
				get_tree().quit()
				return
		_:
			if PAGES.has(id):
				open(id, a)
	await get_tree().create_timer(maxf(1.5, Game.shot)).timeout
	# Vorschaubilder (Thumbs) abwarten
	var waited := 0.0
	while thumbs.busy and waited < 60.0:
		await get_tree().create_timer(0.5).timeout
		waited += 0.5
	await get_tree().create_timer(0.6).timeout
	get_viewport().get_texture().get_image().save_png(Game.shot_path)
	get_tree().quit()
