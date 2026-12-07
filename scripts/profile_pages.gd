class_name ProfilePages
extends RefCounted
## Menüseiten Profil (Name, Bild, Titel, Banner), Skins (Lack/Reifen/Spur mit Seltenheit) und Shop (Loot-Boxen).
## Wird von main_menu.gd benutzt (m = Hauptmenü-Instanz).

const NAMES := ["Kurvenkönig", "Blitz", "Asphaltfuchs", "Driftwolf", "Turbo-Tina", "Max Vollgas", "Funkenflug", "Kurvenfee", "Rennsemmel", "Schottersturm"]

var m
var rng := RandomNumberGenerator.new()
var banner_p: PanelContainer
var banner_name: Label
var banner_title: Label
var banner_pic: TextureRect
var banner_pic_bg: Panel
var name_edit: LineEdit
var skins_box: VBoxContainer
var shop_box: VBoxContainer
var box_l: Label
var reveal_p: PanelContainer
var reveal_l: Label
var reveal_r: Label
var chip_l: Label
var chip_p: PanelContainer


func _init(menu) -> void:
	m = menu
	rng.randomize()


## Bilder fürs Profil: eigene Avatare (assets/ui/avatars), sonst die Gadget-Symbole
static func avatars() -> Array:
	var out := []
	var d := DirAccess.open("res://assets/ui/avatars")
	if d != null:
		for f in d.get_files():
			if f.ends_with(".png"):
				out.append("res://assets/ui/avatars/" + f)
	if out.is_empty():
		for it in ["rakete", "turbo", "schild", "magnet", "feder", "schock", "mine", "nebel", "turbo3", "reparatur"]:
			out.append("res://assets/ui/items/%s.png" % it)
	return out


static func avatar_tex(idx: int) -> Texture2D:
	var av := avatars()
	if av.is_empty():
		return null
	var p: String = av[posmod(idx, av.size())]
	return load(p) if ResourceLoader.exists(p) else null


# ---------- Kopfzeile: Profil-Chip oben rechts ----------
func make_chip() -> PanelContainer:
	chip_p = PanelContainer.new()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	chip_p.add_child(hb)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(30, 30)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.name = "Pic"
	hb.add_child(pic)
	chip_l = Game.label("", 22, Color.WHITE, 0)
	hb.add_child(chip_l)
	refresh_chip()
	return chip_p


func refresh_chip() -> void:
	if chip_p == null:
		return
	var bc := Color(str(Game.profile["banner"]))
	var st := Game.sb(Color(bc, 0.28), 22, 2, bc, 10.0)
	st.content_margin_left = 12
	st.content_margin_right = 18
	chip_p.add_theme_stylebox_override("panel", st)
	chip_l.text = "%s  ·  %s" % [Game.player_name(), Game.TITLES.get(Game.profile["title"], "")]
	(chip_p.find_child("Pic", true, false) as TextureRect).texture = avatar_tex(int(Game.profile["avatar"]))


# ---------- Profil ----------
func build_profile(p: VBoxContainer) -> void:
	banner_p = PanelContainer.new()
	banner_p.custom_minimum_size = Vector2(600, 120)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	banner_p.add_child(hb)
	banner_pic_bg = Panel.new()
	banner_pic_bg.custom_minimum_size = Vector2(92, 92)
	hb.add_child(banner_pic_bg)
	banner_pic = TextureRect.new()
	banner_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	banner_pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	banner_pic_bg.add_child(banner_pic)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(vb)
	banner_name = Game.label("", 40, Color.WHITE, 6)
	vb.add_child(banner_name)
	banner_title = Game.label("", 22, Color(1, 1, 1, 0.85), 4)
	vb.add_child(banner_title)
	p.add_child(banner_p)

	var nb := HBoxContainer.new()
	nb.add_theme_constant_override("separation", 12)
	var nl := Game.label("Name", 22, Color(1, 1, 1, 0.8), 0)
	nl.custom_minimum_size = Vector2(250, 0)
	nb.add_child(nl)
	name_edit = LineEdit.new()
	name_edit.custom_minimum_size = Vector2(320, 50)
	name_edit.max_length = 16
	name_edit.placeholder_text = "Spieler"
	name_edit.text = str(Game.profile["name"])
	name_edit.add_theme_font_size_override("font_size", 22)
	name_edit.add_theme_stylebox_override("normal", Game.sb(Color(1, 1, 1, 0.06), 23, 1, Color(1, 1, 1, 0.1), 10.0))
	name_edit.add_theme_stylebox_override("focus", Game.sb(Color(1, 1, 1, 0.12), 23, 2, Game.YEL, 10.0))
	name_edit.text_changed.connect(func(tx: String) -> void:
		Game.profile["name"] = tx.strip_edges()
		refresh())
	name_edit.text_submitted.connect(func(_tx: String) -> void: Game.save_settings())
	name_edit.focus_exited.connect(Game.save_settings)
	nb.add_child(name_edit)
	p.add_child(nb)
	m._entry(p, "NAMEN WÜRFELN", func():
		Game.profile["name"] = NAMES[rng.randi() % NAMES.size()]
		name_edit.text = Game.profile["name"]
		Game.save_settings()
		refresh(), "Controller")
	var av := avatars()
	var av_names := []
	for i in av.size():
		av_names.append("Bild %d" % (i + 1))
	m._opt_row(p, "Profilbild", av_names, func() -> int: return posmod(int(Game.profile["avatar"]), av.size()),
		func(v: int) -> void:
			Game.profile["avatar"] = v
			refresh())
	m._opt_row(p, "Titel", _title_names(), func() -> int: return maxi(0, Game.titles_unlocked.find(Game.profile["title"])),
		func(v: int) -> void:
			Game.profile["title"] = Game.titles_unlocked[v]
			refresh())
	var bn := []
	for i in Game.BANNERS.size():
		bn.append(["Gelb", "Rot", "Grün", "Blau", "Lila", "Pink", "Türkis", "Orange"][i] if i < 8 else "Farbe %d" % i)
	m._opt_row(p, "Bannerfarbe", bn, func() -> int: return maxi(0, Game.BANNERS.find(str(Game.profile["banner"]))),
		func(v: int) -> void:
			Game.profile["banner"] = Game.BANNERS[v]
			refresh())
	var hint := Game.label("Weitere Titel gibt es für Podestplätze, Siege im vollen Feld und den Story-Sieg.", 19, Color(1, 1, 1, 0.5), 0)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	hint.custom_minimum_size = Vector2(600, 0)
	p.add_child(hint)
	refresh()


func _title_names() -> Array:
	var out := []
	for k in Game.titles_unlocked:
		out.append(Game.TITLES.get(k, k))
	return out


func refresh() -> void:
	if banner_p != null:
		var bc := Color(str(Game.profile["banner"]))
		var st := Game.sb(bc.darkened(0.25), 14, 0, Color.TRANSPARENT, 14.0)
		st.bg_color = bc.darkened(0.35)
		st.border_width_bottom = 6
		st.border_color = bc
		banner_p.add_theme_stylebox_override("panel", st)
		banner_pic_bg.add_theme_stylebox_override("panel", Game.sb(Color(0, 0, 0, 0.35), 46, 3, bc, 0.0))
		banner_pic.texture = avatar_tex(int(Game.profile["avatar"]))
		banner_name.text = Game.player_name()
		banner_title.text = Game.TITLES.get(Game.profile["title"], "")
	refresh_chip()


# ---------- Skins ----------
func build_skins(p: VBoxContainer) -> void:
	skins_box = m._scroll_page(p)
	fill_skins()


func fill_skins(focus_id: String = "") -> void:
	for ch in skins_box.get_children():
		skins_box.remove_child(ch)
		ch.queue_free()
	var focus_b: Button = null
	for kv in Skins.KINDS:
		var kind: String = kv[0]
		var all := Skins.of_kind(kind)
		var have := 0
		for id in all:
			if Game.inventory.has(id):
				have += 1
		skins_box.add_child(Game.label("%s   %d/%d" % [kv[1].to_upper(), have, all.size()], 22, Color(1, 1, 1, 0.6), 0))
		for id in all:
			var owned: bool = Game.inventory.has(id)
			var sk: Dictionary = Skins.get_skin(id)
			var eq: bool = Game.equipped.get(kind, "") == id
			var tag := "AUSGERÜSTET" if eq else ("" if owned else "GESPERRT")
			var b: Button = m._entry(skins_box, sk["name"].to_upper() if owned else "? ? ?", _equip.bind(id), tag)
			b.custom_minimum_size = Vector2(580, 54)
			b.add_theme_font_size_override("font_size", 22)
			_rarity_style(b, Skins.rarity_of(id), owned)
			if not owned:
				b.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
			elif eq:
				b.add_theme_color_override("font_color", Game.YEL)
			if owned and kind == "lack":
				b.focus_entered.connect(_preview_paint.bind(id))
			if id == focus_id or (focus_id == "" and focus_b == null and eq):
				focus_b = b
	if focus_b != null:
		focus_b.grab_focus.call_deferred()


## Seltenheitsstreifen unten am Eintrag: weiß, gelb, grün, lila
func _rarity_style(b: Button, rar: int, owned: bool) -> void:
	var rc: Color = Skins.RARITY_COLS[rar]
	if not owned:
		rc = Color(rc, 0.35)
	for st_name in ["normal", "hover", "focus", "pressed"]:
		var base: StyleBox = b.get_theme_stylebox(st_name)
		var st: StyleBoxFlat = (base.duplicate() as StyleBoxFlat) if base is StyleBoxFlat else Game.sb(Color(1, 1, 1, 0.05), 10, 0, Color.TRANSPARENT, 12.0)
		st.border_width_bottom = 5
		st.border_color = rc
		if st_name == "focus" or st_name == "hover":
			st.border_width_left = 5
			st.border_color = rc
		b.add_theme_stylebox_override(st_name, st)


func _preview_paint(id: String) -> void:
	var keep := Game.paint
	var keep_eq: Dictionary = Game.equipped.duplicate()
	Game.paint = Skins.color_of(id)
	var kind := str(Skins.get_skin(id).get("kind", "lack"))
	Game.equipped[kind] = id
	m._refresh_car()
	Game.paint = keep
	Game.equipped = keep_eq


func _equip(id: String) -> void:
	if not Game.inventory.has(id):
		m._toast("Noch nicht freigeschaltet: aus Loot-Boxen ziehen")
		return
	Game.equip(id)
	m._refresh_car()
	m._toast(Skins.get_skin(id)["name"] + " ausgerüstet")
	fill_skins(id)


# ---------- Shop: Loot-Boxen ----------
func build_shop(p: VBoxContainer) -> void:
	shop_box = p
	box_l = Game.label("", 30, Game.YEL, 0)
	p.add_child(box_l)
	m._entry(p, "LOOT-BOX ÖFFNEN", _open_box)
	m._entry(p, "LOOT-BOX KAUFEN", _buy_box, "%d C" % Skins.BOX_PRICE)
	var info := Game.label("Loot-Boxen gibt es für jeden Podestplatz und am Cup-Ende. Chancen: Gewöhnlich %d %%, Selten %d %%, Episch %d %%, Legendär %.1f %%. Doppelte Skins werden in Credits umgetauscht." % [Skins.RARITY_WEIGHTS[0], Skins.RARITY_WEIGHTS[1], Skins.RARITY_WEIGHTS[2], Skins.RARITY_WEIGHTS[3]], 19, Color(1, 1, 1, 0.55), 0)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	info.custom_minimum_size = Vector2(600, 0)
	p.add_child(info)
	reveal_p = PanelContainer.new()
	reveal_p.custom_minimum_size = Vector2(600, 130)
	reveal_p.visible = false
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	reveal_p.add_child(vb)
	reveal_r = Game.label("", 22, Color.WHITE, 4)
	reveal_r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(reveal_r)
	reveal_l = Game.label("", 36, Color.WHITE, 6)
	reveal_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(reveal_l)
	p.add_child(reveal_p)
	refresh_shop()


func refresh_shop() -> void:
	if box_l != null:
		box_l.text = "Loot-Boxen: %d" % Game.loot_boxes
	if m.credits_l != null:
		m.credits_l.text = "Credits %d" % Game.credits


func _buy_box() -> void:
	if not Game.buy_box():
		m._toast("Nicht genug Credits (%d nötig)" % Skins.BOX_PRICE)
		return
	m._toast("Loot-Box gekauft")
	refresh_shop()


func _open_box() -> void:
	if Game.loot_boxes <= 0:
		m._toast("Keine Loot-Box da: Podestplätze holen oder im Shop kaufen")
		return
	var res := Game.open_box(rng)
	refresh_shop()
	var sk := Skins.get_skin(res["id"])
	var rar: int = res["rarity"]
	var rc: Color = Skins.RARITY_COLS[rar]
	reveal_p.visible = true
	# kurzes Durchlaufen der Stufen, dann einrasten
	var tw: Tween = m.create_tween()
	for i in 10 + rar * 3:
		var c: Color = Skins.RARITY_COLS[i % (rar + 1)]
		tw.tween_callback(func():
			reveal_p.add_theme_stylebox_override("panel", Game.sb(Color(c, 0.25), 16, 4, c, 12.0))
			reveal_r.text = Skins.RARITY_NAMES[i % (rar + 1)].to_upper()
			reveal_l.text = "?")
		tw.tween_interval(0.07 + i * 0.012)
	tw.tween_callback(func():
		reveal_p.add_theme_stylebox_override("panel", Game.sb(Color(rc, 0.3), 16, 5, rc, 12.0))
		reveal_r.text = "%s · %s" % [Skins.RARITY_NAMES[rar].to_upper(), _kind_name(sk["kind"])]
		reveal_r.add_theme_color_override("font_color", rc)
		reveal_l.text = sk["name"] + ("" if res["neu"] else "  (doppelt: +%d C)" % res["credits"])
		refresh_shop()
		if rar >= 2:
			Game.rumble(0.3, 0.5, 0.3))


func _kind_name(kind: String) -> String:
	for kv in Skins.KINDS:
		if kv[0] == kind:
			return kv[1]
	return kind
