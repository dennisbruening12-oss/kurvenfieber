extends MenuPage
## Profil: großes Banner mit Bild, Name, Titel und Rang. Darunter Kacheln für Bild, Banner, Titel, Name
## (jeweils eigenes Raster auf der Seite "pick"). Online kommen Bild und Name später von Steam.

var banner: Panel
var banner_rect: ColorRect
var pic: TextureRect
var name_l: Label
var title_l: Label
var rank_box: HBoxContainer
var tiles := {}
var stats_box: VBoxContainer


func build() -> void:
	crumb = "DEIN AUFTRITT"
	title = "PROFIL"
	shot = "side"
	blur = true
	# Banner
	banner = Panel.new()
	banner.position = Vector2(92, 262)
	banner.size = Vector2(1040, 250)
	banner.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	banner.add_theme_stylebox_override("panel", MenuUI.box(Color.WHITE, 20, 0, Color.TRANSPARENT, 0))
	add_child(banner)
	banner_rect = ColorRect.new()
	banner_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	banner_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(banner_rect)
	var gl := MenuUI.grad_rect(Color(0, 0, 0, 0), Color(0, 0, 0, 0.55))
	gl.set_anchors_preset(Control.PRESET_FULL_RECT)
	banner.add_child(gl)
	var pic_bg := Panel.new()
	pic_bg.position = Vector2(34, 35)
	pic_bg.size = Vector2(180, 180)
	pic_bg.add_theme_stylebox_override("panel", MenuUI.box(Color("121822"), 90, 0, Color.TRANSPARENT, 0))
	banner.add_child(pic_bg)
	pic = MenuUI.tex_rect(null, false)
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 22
	pic.offset_top = 22
	pic.offset_right = -22
	pic.offset_bottom = -22
	pic_bg.add_child(pic)
	var ring := Panel.new()
	ring.position = Vector2(28, 29)
	ring.size = Vector2(192, 192)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_theme_stylebox_override("panel", MenuUI.box(Color(0, 0, 0, 0), 96, 5, Color(1, 1, 1, 0.9), 0))
	banner.add_child(ring)
	var v := MenuUI.vbox(0)
	v.position = Vector2(250, 44)
	v.size = Vector2(760, 170)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	banner.add_child(v)
	title_l = MenuUI.lbl("", 22, Color(1, 1, 1, 0.92), "b")
	v.add_child(title_l)
	name_l = MenuUI.lbl("", 76, Color.WHITE, "t")
	name_l.add_theme_constant_override("outline_size", 0)
	name_l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	name_l.add_theme_constant_override("shadow_offset_y", 4)
	v.add_child(name_l)
	rank_box = MenuUI.hbox(10)
	v.add_child(rank_box)
	# Kacheln
	var row := MenuUI.hbox(18)
	row.position = Vector2(92, 546)
	add_child(row)
	for d in [["avatar", "BILD", "Symbol oder eigenes Bild", "person"], ["banner", "BANNER", "%d besondere Banner" % Banners.LIST.size(), "flag"],
			["title", "TITEL", "Freigespielte Titel", "trophy"], ["name", "NAME", "Spielername ändern", "keyboard"], ["stats", "STATISTIK", "Alles über deine Rennen", "ranked"]]:
		var t := MenuTile.make(Vector2(200, 200), d[1], d[2], MenuUI.ORANGE if d[0] != "stats" else MenuUI.BLUE)
		t.set_bg(Color("101721"))
		t.set_glyph(d[3], Color(1, 1, 1, 0.16), 0.55)
		t.title_l.add_theme_font_size_override("font_size", 30)
		var key: String = d[0]
		t.pressed.connect(func() -> void: _pick(key))
		track_focus(t)
		row.add_child(t)
		tiles[key] = t
	# Hinweis Steam
	var note := MenuUI.hbox(10)
	note.position = Vector2(96, 776)
	note.add_child(MenuGlyph.make("globe", 26, MenuUI.BLUE))
	note.add_child(MenuUI.wrap(MenuUI.lbl("Mit deinem kurvenfieber.eu-Konto (Einstellungen → Konto) gelten Name, Bild und Banner im Spiel und auf der Homepage gleich.", 19, MenuUI.MUTED, "s"), 1000))
	add_child(note)
	# Statistik rechts
	var card := MenuUI.panel(28, 18)
	card.position = Vector2(1200, 262)
	card.custom_minimum_size = Vector2(560, 0)
	add_child(card)
	stats_box = MenuUI.vbox(14)
	card.add_child(stats_box)


func enter(_a) -> void:
	_refresh()
	if Account.logged_in():
		Account.sync()
	if last_focus == null:
		last_focus = tiles["avatar"]


func _refresh() -> void:
	banner_rect.material = Banners.mat_for(Game.profile, banner.size)
	pic.texture = ProfilePages.my_avatar()
	name_l.text = Game.player_name()
	title_l.text = str(Game.TITLES.get(Game.profile.get("title", "neuling"), "")).to_upper()
	for c in rank_box.get_children():
		c.queue_free()
	var rc := Color(Game.RANK_COLS[clampi(Game.tour_tier, 0, Game.RANKS.size() - 1)])
	rank_box.add_child(MenuUI.badge("RANG · " + str(Game.RANKS[clampi(Game.tour_tier, 0, Game.RANKS.size() - 1)]).to_upper(), rc))
	rank_box.add_child(MenuUI.badge("%d TITEL" % Game.titles_unlocked.size(), Color(0, 0, 0, 0.45), false))
	_stats()
	m.refresh_top()


func _stat(t: String, val: String, col: Color = MenuUI.TEXT) -> void:
	var h := MenuUI.hbox(10)
	var l := MenuUI.lbl(t, 21, MenuUI.MUTED, "s")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(MenuUI.lbl(val, 24, col, "b"))
	stats_box.add_child(h)


func _stats() -> void:
	for c in stats_box.get_children():
		c.queue_free()
	stats_box.add_child(section("Sammlung"))
	_stat("Credits", MenuUI.num(Game.credits), MenuUI.GOLD)
	_stat("Loot-Boxen", str(Game.loot_boxes), MenuUI.ORANGE_HI)
	_stat("Fahrzeuge", "%d / %d" % [Game.veh_owned.size(), Vehicles.LIST.size()])
	var total := 0
	var have := 0
	for vi in Game.veh_owned:
		for k in Skins.KINDS:
			total += Skins.of_kind(k[0]).size()
		have += Game.owned_ids(int(vi)).size()
	_stat("Skins", "%d / %d" % [have, total])
	_stat("Titel", "%d / %d" % [Game.titles_unlocked.size(), Game.TITLES.size()])
	stats_box.add_child(MenuUI.spacer(6))
	stats_box.add_child(section("Fortschritt"))
	_stat("Story", "Kapitel %d / 10" % mini(10, Game.story_open + 1) if Game.story_open < 10 else "geschafft", MenuUI.GREEN if Game.story_open >= 10 else MenuUI.TEXT)
	var podium := 0
	for k in Game.cup_best:
		if int(Game.cup_best[k]) <= 3:
			podium += 1
	_stat("Cup-Podeste", str(podium))
	_stat("Turnier-Stufe", str(Game.RANKS[clampi(Game.tour_tier, 0, Game.RANKS.size() - 1)]), Color(Game.RANK_COLS[clampi(Game.tour_tier, 0, Game.RANKS.size() - 1)]))


func _pick(key: String) -> void:
	MenuUI.sfx(self, "ok")
	if key == "stats":
		m.open("stats")
		return
	if key == "name":
		m.keyboard(str(Game.profile.get("name", "")), "DEIN NAME" + (" (GILT AUCH AUF KURVENFIEBER.EU)" if Account.logged_in() else ""), func(t: String) -> void:
			Game.profile["name"] = t.strip_edges().left(20)
			Game.save_settings()
			Account.push_profile()
			_refresh(), 20)
		return
	m.open("pick", key)


func prompts() -> Array:
	return [["ok", "Ändern"], ["back", "Zurück"]]


func account_changed() -> void:
	_refresh()
