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
var skins_head: HBoxContainer
var skins_veh: Label
var shop_veh: VBoxContainer
var skin_tab := 0   # 0 Lack, 1 Reifen, 2 Spur (L1/R1 wechseln)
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


## eigenes Profilbild (hochgeladen) oder gewähltes Symbol
static func my_avatar() -> Texture2D:
	var c: Texture2D = Game.custom_pic()
	return c if c != null else avatar_tex(int(Game.profile.get("avatar", 0)))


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
	var bc := Banners.color_of(Game.profile)
	var st := Game.sb(Color(bc, 0.28), 22, 2, bc, 10.0)
	st.content_margin_left = 12
	st.content_margin_right = 18
	chip_p.add_theme_stylebox_override("panel", st)
	chip_l.text = "%s  ·  %s" % [Game.player_name(), Game.TITLES.get(Game.profile["title"], "")]
	(chip_p.find_child("Pic", true, false) as TextureRect).texture = my_avatar()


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
	skins_veh = Game.label("", 22, Color(1, 1, 1, 0.6), 0)
	p.add_child(skins_veh)
	skins_head = HBoxContainer.new()
	skins_head.add_theme_constant_override("separation", 10)
	p.add_child(skins_head)
	skins_box = m._scroll_page(p)
	fill_skins()


## Reiter wechseln (L1/R1 bzw. Q/E)
func tab(d: int) -> void:
	skin_tab = posmod(skin_tab + d, Skins.KINDS.size())
	fill_skins()


func fill_skins(focus_id: String = "") -> void:
	for ch in skins_box.get_children():
		skins_box.remove_child(ch)
		ch.queue_free()
	for ch in skins_head.get_children():
		skins_head.remove_child(ch)
		ch.queue_free()
	skins_veh.text = "Skins für: %s   (jedes Fahrzeug hat eigene)" % Vehicles.LIST[Game.vehicle]["name"]
	skins_head.add_child(_tab_hint("L1"))
	for ti in Skins.KINDS.size():
		var kv2: Array = Skins.KINDS[ti]
		var all2 := Skins.of_kind(kv2[0])
		var have2 := 0
		for id2 in all2:
			if Game.owns_skin(id2):
				have2 += 1
		var tb := Button.new()
		tb.text = "%s %d/%d" % [str(kv2[1]).to_upper(), have2, all2.size()]
		tb.focus_mode = Control.FOCUS_NONE
		tb.custom_minimum_size = Vector2(0, 50)
		tb.add_theme_font_size_override("font_size", 20)
		var on := ti == skin_tab
		tb.add_theme_stylebox_override("normal", Game.sb(Game.YEL if on else Color(1, 1, 1, 0.08), 10, 0, Color.TRANSPARENT, 12.0))
		tb.add_theme_stylebox_override("hover", Game.sb(Game.YEL if on else Color(1, 1, 1, 0.16), 10, 0, Color.TRANSPARENT, 12.0))
		tb.add_theme_color_override("font_color", Color("111111") if on else Color.WHITE)
		tb.add_theme_color_override("font_hover_color", Color("111111") if on else Color.WHITE)
		tb.pressed.connect(func():
			skin_tab = ti
			fill_skins())
		skins_head.add_child(tb)
	skins_head.add_child(_tab_hint("R1"))
	var focus_b: Button = null
	var kind: String = Skins.KINDS[skin_tab][0]
	for id in Skins.of_kind(kind):
		var owned: bool = Game.owns_skin(id)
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
		if owned:
			b.focus_entered.connect(_preview_skin.bind(id))
		if id == focus_id or (focus_id == "" and focus_b == null and eq):
			focus_b = b
	if focus_b == null and skins_box.get_child_count() > 0:
		focus_b = skins_box.get_child(0) as Button
	if focus_b != null:
		focus_b.grab_focus.call_deferred()
	m._refresh_car()


func _tab_hint(t: String) -> Label:
	var l := Game.label(t, 18, Color(1, 1, 1, 0.45), 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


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


func _preview_skin(id: String) -> void:
	var kind := str(Skins.get_skin(id).get("kind", "lack"))
	m._refresh_car({kind: id})


func _equip(id: String) -> void:
	if not Game.owns_skin(id):
		m._toast("Noch nicht freigeschaltet: aus Loot-Boxen ziehen")
		return
	Game.equip(id)
	m._refresh_car()
	m._toast(Skins.get_skin(id)["name"] + " ausgerüstet")
	fill_skins(id)


# ---------- Shop: Loot-Boxen ----------
func build_shop(p0: VBoxContainer) -> void:
	var p: VBoxContainer = m._scroll_page(p0)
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
	shop_veh = VBoxContainer.new()
	shop_veh.add_theme_constant_override("separation", 8)
	p.add_child(shop_veh)
	refresh_shop()


func refresh_shop() -> void:
	if box_l != null:
		box_l.text = "Loot-Boxen: %d" % Game.loot_boxes
	if shop_veh != null and not opening:
		for ch in shop_veh.get_children():
			shop_veh.remove_child(ch)
			ch.queue_free()
		var any := false
		for vi in Vehicles.LIST.size():
			if Game.owns_vehicle(vi):
				continue
			if not any:
				shop_veh.add_child(Game.label("FAHRZEUGE", 22, Color(1, 1, 1, 0.6), 0))
				any = true
			var price: int = Game.VEH_PRICES[vi]
			var b: Button = m._entry(shop_veh, Vehicles.LIST[vi]["name"].to_upper(), _buy_veh.bind(vi), "%d C" % price)
			b.custom_minimum_size.y = 54
			b.add_theme_font_size_override("font_size", 22)
			b.focus_entered.connect(func():
				m.show_veh = vi
				m._refresh_car())
			if price > Game.credits:
				b.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	if m.credits_l != null:
		m.credits_l.text = "Credits %d" % Game.credits


func _buy_veh(vi: int) -> void:
	var price: int = Game.VEH_PRICES[vi]
	if not Game.buy_vehicle(vi):
		m._toast("Nicht genug Credits (%d nötig)" % price)
		return
	Game.set_vehicle(vi)
	Game.save_settings()
	m._toast(Vehicles.LIST[vi]["name"] + " gekauft und ausgewählt!")
	m.show_veh = vi
	m._refresh_car()
	refresh_shop()
	m._focus_first(m.pages["shop"], false)


func _buy_box() -> void:
	if not Game.buy_box():
		m._toast("Nicht genug Credits (%d nötig)" % Skins.BOX_PRICE)
		return
	m._toast("Loot-Box gekauft")
	refresh_shop()


var opening := false


func _open_box() -> void:
	if opening:
		return
	if Game.loot_boxes <= 0:
		m._toast("Keine Loot-Box da: Podestplätze holen oder im Shop kaufen")
		return
	var res := Game.open_box(rng)
	opening = true
	var is_veh := res.has("veh")
	var rar: int = res["rarity"]
	var rc: Color = Skins.RARITY_COLS[rar]
	reveal_p.visible = true
	reveal_p.pivot_offset = reveal_p.size / 2.0
	reveal_r.remove_theme_color_override("font_color")
	# Walze: zufällige Skins laufen durch (das Auto rechts zeigt sie gleich mit), werden langsamer und rasten ein
	var pool := Skins.LIST.keys()
	var steps := 22 + rar * 4
	var tw: Tween = m.create_tween()
	for i in steps:
		var id: String = pool[rng.randi() % pool.size()]
		var last := i == steps - 1
		tw.tween_callback(func():
			var sk2 := Skins.get_skin(id)
			var c2: Color = Skins.RARITY_COLS[int(sk2["rarity"])]
			reveal_p.add_theme_stylebox_override("panel", Game.sb(Color(c2, 0.22), 16, 4, c2, 12.0))
			reveal_r.text = Skins.RARITY_NAMES[int(sk2["rarity"])].to_upper() + " · " + _kind_name(sk2["kind"])
			reveal_l.text = sk2["name"]
			reveal_p.scale = Vector2(1.04, 1.04)
			m._refresh_car({sk2["kind"]: id})
			if m.has_method("_tick_sfx"):
				m._tick_sfx())
		tw.tween_property(reveal_p, "scale", Vector2.ONE, 0.05)
		# erst schnell, dann immer langsamer (letzte Schritte mit Spannung)
		var f := float(i) / steps
		tw.tween_interval(0.03 + f * f * f * 0.5 + (0.25 if last else 0.0))
	tw.tween_callback(func():
		var title := ""
		var kind_t := ""
		if is_veh:
			var vi: int = res["veh"]
			title = Vehicles.LIST[vi]["name"]
			kind_t = "NEUES FAHRZEUG"
			m.show_veh = vi
			m._refresh_car()
		else:
			var sk := Skins.get_skin(res["id"])
			title = sk["name"]
			kind_t = _kind_name(sk["kind"])
			m._refresh_car({sk["kind"]: res["id"]})
		reveal_p.add_theme_stylebox_override("panel", Game.sb(Color(rc, 0.35), 16, 6, rc, 12.0))
		reveal_r.text = "%s · %s%s" % [Skins.RARITY_NAMES[rar].to_upper(), kind_t, "  ·  NEU!" if res["neu"] else ""]
		reveal_r.add_theme_color_override("font_color", rc)
		reveal_l.text = title + ("" if res["neu"] else "  (doppelt: +%d C)" % res["credits"])
		refresh_shop()
		_flash(rc)
		Game.rumble(0.3 + 0.15 * rar, 0.4 + 0.15 * rar, 0.25 + 0.1 * rar)
		opening = false)
	tw.tween_property(reveal_p, "scale", Vector2(1.18, 1.18), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(reveal_p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Aufblitzen in der Seltenheitsfarbe über den ganzen Bildschirm
func _flash(c: Color) -> void:
	var fl := ColorRect.new()
	fl.color = Color(c, 0.55)
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_child(fl)
	var tw: Tween = m.create_tween()
	tw.tween_property(fl, "color:a", 0.0, 0.7)
	tw.tween_callback(fl.queue_free)


func _kind_name(kind: String) -> String:
	for kv in Skins.KINDS:
		if kv[0] == kind:
			return kv[1]
	return kind
