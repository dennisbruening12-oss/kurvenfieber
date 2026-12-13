extends MenuPage
## Auswahlraster fürs Profil: arg = "avatar" | "banner" | "title".
## Fokus zeigt die Vorschau oben (Banner-Karte), ✕ übernimmt.

var kind := "avatar"
var sc: ScrollContainer
var grid: GridContainer
var prev: Panel
var prev_rect: ColorRect
var prev_pic: TextureRect
var prev_name: Label
var prev_title: Label
var tiles: Array[MenuTile] = []


func build() -> void:
	crumb = "PROFIL"
	shot = "side"
	blur = true
	# Vorschau
	prev = Panel.new()
	prev.position = Vector2(1240, 262)
	prev.size = Vector2(600, 170)
	prev.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	prev.add_theme_stylebox_override("panel", MenuUI.box(Color.WHITE, 16, 0, Color.TRANSPARENT, 0))
	add_child(prev)
	prev_rect = ColorRect.new()
	prev_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	prev.add_child(prev_rect)
	var pb := Panel.new()
	pb.position = Vector2(24, 25)
	pb.size = Vector2(120, 120)
	pb.add_theme_stylebox_override("panel", MenuUI.box(Color("121822"), 60, 0, Color.TRANSPARENT, 0))
	prev.add_child(pb)
	prev_pic = MenuUI.tex_rect(null, false)
	prev_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	prev_pic.offset_left = 16
	prev_pic.offset_top = 16
	prev_pic.offset_right = -16
	prev_pic.offset_bottom = -16
	pb.add_child(prev_pic)
	var v := MenuUI.vbox(-4)
	v.position = Vector2(170, 34)
	v.size = Vector2(410, 110)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	prev.add_child(v)
	prev_title = MenuUI.lbl("", 18, Color(1, 1, 1, 0.92), "b")
	v.add_child(prev_title)
	prev_name = MenuUI.lbl("", 46, Color.WHITE, "t")
	v.add_child(prev_name)
	var lab := MenuUI.lbl("VORSCHAU", 17, MenuUI.FAINT, "b")
	lab.position = Vector2(1244, 232)
	add_child(lab)


func enter(a) -> void:
	kind = str(a) if a != null else "avatar"
	title = {"avatar": "PROFILBILD", "banner": "BANNER", "title": "TITEL"}.get(kind, "AUSWAHL")
	m.title_l.text = title
	_fill()
	_preview({})


func _fill() -> void:
	if sc != null:
		sc.queue_free()
	tiles.clear()
	var cols := {"avatar": 6, "banner": 3, "title": 2}[kind] as int
	var r := MenuPage.scroll_grid(cols, 16, Vector2(1120, 690))
	sc = r[0]
	grid = r[1]
	sc.position = Vector2(74, 244)
	add_child(sc)
	var cur_t: MenuTile = null
	match kind:
		"avatar":
			var av := ProfilePages.avatars()
			for i in av.size():
				var t := MenuTile.make(Vector2(160, 160), "", "", MenuUI.ORANGE)
				t.set_bg(Color("111924"))
				t.set_image(load(av[i]) if ResourceLoader.exists(av[i]) else null, false)
				t.img.offset_left = 22
				t.img.offset_top = 22
				t.img.offset_right = -22
				t.img.offset_bottom = -22
				var idx := i
				t.focus_entered.connect(func() -> void: _preview({"avatar": idx}))
				t.pressed.connect(func() -> void: _apply({"avatar": idx}))
				if i == int(Game.profile.get("avatar", 0)):
					t.add_badge("✓", MenuUI.GREEN)
					cur_t = t
				_add(t)
		"banner":
			for st in 4:
				for c in Game.BANNERS:
					var t := MenuTile.make(Vector2(350, 112), "", "", Color(c))
					var cr := ColorRect.new()
					cr.set_anchors_preset(Control.PRESET_FULL_RECT)
					cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
					cr.material = MenuUI.banner_mat(Color(c), st, Vector2(350, 112))
					t.clip.add_child(cr)
					t.clip.move_child(cr, 1)
					t.shade.visible = false
					var d := {"banner": c, "banner_style": st}
					t.focus_entered.connect(func() -> void: _preview(d))
					t.pressed.connect(func() -> void: _apply(d))
					if c == str(Game.profile.get("banner")) and st == int(Game.profile.get("banner_style", 0)):
						t.add_badge("✓ AKTIV", MenuUI.GREEN)
						cur_t = t
					_add(t)
		"title":
			for key in Game.TITLES:
				var has: bool = Game.titles_unlocked.has(key)
				var tour := str(key).begins_with("turnier_")
				var ac: Color = Color(Game.RANK_COLS[int(str(key).substr(8))]) if tour else MenuUI.ORANGE
				var t := MenuTile.make(Vector2(540, 96), str(Game.TITLES[key]).to_upper(), _title_hint(key), ac)
				t.set_bg(Color("101721"))
				t.title_l.add_theme_font_size_override("font_size", 26)
				t.set_glyph("trophy" if tour else "star", Color(ac, 0.25), 0.7)
				t.glyph.position = Vector2(440, 6)
				if not has:
					t.set_locked(true)
				var k: String = key
				t.focus_entered.connect(func() -> void: _preview({"title": k}))
				t.pressed.connect(func() -> void:
					if Game.titles_unlocked.has(k):
						_apply({"title": k})
					else:
						m.deny(_title_hint(k)))
				if key == str(Game.profile.get("title")):
					t.add_badge("✓ AKTIV", MenuUI.GREEN)
					cur_t = t
				_add(t)
	last_focus = cur_t if cur_t != null else (tiles[0] if not tiles.is_empty() else null)
	if last_focus != null and is_visible_in_tree():
		last_focus.grab_focus.call_deferred()


func _add(t: MenuTile) -> void:
	t.lift = 1.06
	grid.add_child(t)
	tiles.append(t)
	track_focus(t)


func _title_hint(key: String) -> String:
	if key.begins_with("turnier_"):
		return "Sieg in einem %s-Turnier" % Game.RANKS[int(key.substr(8))]
	return {"neuling": "Startet jeder", "kurvenkratzer": "Story und Cups", "boxenprofi": "Story und Cups", "drifter": "Story und Cups",
		"champion": "Hauptstadt-Finale gewinnen", "kometenjaeger": "Story-Bonusziel", "fieberroute": "Story abschließen", "komet": "Story gewinnen"}.get(key, "Freispielen")


func _preview(d: Dictionary) -> void:
	var p := Game.profile.duplicate()
	for k in d:
		p[k] = d[k]
	prev_rect.material = MenuUI.banner_mat(Color(str(p.get("banner", "f5c518"))), int(p.get("banner_style", 0)), prev.size)
	prev_pic.texture = ProfilePages.avatar_tex(int(p.get("avatar", 0)))
	prev_name.text = Game.player_name()
	prev_title.text = str(Game.TITLES.get(p.get("title", "neuling"), "")).to_upper()


func _apply(d: Dictionary) -> void:
	for k in d:
		Game.profile[k] = d[k]
	Game.save_settings()
	MenuUI.sfx(self, "buy")
	m.refresh_top()
	m.back()


func prompts() -> Array:
	return [["ok", "Übernehmen"], ["back", "Zurück"]]
