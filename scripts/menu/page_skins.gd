extends MenuPage
## Skins im Raster (wie Rocket League): Reiter Lackierung / Reifen / Boost-Spur (L1/R1),
## Kachel = Bild + Seltenheitsfarbe. Fokus zeigt den Skin sofort am Auto auf dem Podest.

const KINDS := ["lack", "reifen", "spur"]
var veh := 0
var tabs: MenuPage.Tabs
var sc: ScrollContainer
var grid: GridContainer
var count_l: Label
var name_l: Label
var rar_l: Label
var tiles: Array[MenuTile] = []


func build() -> void:
	crumb = "GARAGE"
	title = "SKINS"
	shot = "skins"
	tabs = MenuPage.Tabs.new().setup(["Lackierung", "Reifen", "Boost-Spur"])
	tabs.position = Vector2(96, 226)
	add_child(tabs)
	count_l = MenuUI.lbl("", 20, MenuUI.MUTED, "s")
	count_l.position = Vector2(820, 234)
	add_child(count_l)
	var r := MenuPage.scroll_grid(5, 16, Vector2(1140, 700))
	sc = r[0]
	grid = r[1]
	sc.position = Vector2(74, 262)
	add_child(sc)
	# Name des gewählten Skins unten rechts
	var card := MenuUI.panel(22, 16)
	card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_right = -64
	card.offset_bottom = -110
	add_child(card)
	var v := MenuUI.vbox(0)
	card.add_child(v)
	rar_l = MenuUI.lbl("", 18, MenuUI.TEXT, "b")
	v.add_child(rar_l)
	name_l = MenuUI.lbl("", 40, MenuUI.TEXT, "t")
	v.add_child(name_l)


func enter(a) -> void:
	veh = Game.vehicle
	if a != null and str(a).is_valid_int():
		tabs.set_idx(int(str(a)))
	_fill()


func leave() -> void:
	m.stage.show_vehicle(Game.vehicle)


func _fill(focus_id: String = "") -> void:
	for t in tiles:
		t.queue_free()
	tiles.clear()
	var kind: String = KINDS[tabs.idx]
	var ids: Array = Skins.of_kind(kind)
	# besitzt zuerst, dann nach Seltenheit
	ids.sort_custom(func(x, y) -> bool:
		var ox := Game.owns_skin(x, veh)
		var oy := Game.owns_skin(y, veh)
		if ox != oy:
			return ox
		return Skins.rarity_of(x) > Skins.rarity_of(y) if Skins.rarity_of(x) != Skins.rarity_of(y) else str(x) < str(y))
	var owned := 0
	var eq: String = Game.skins_for(veh).get(kind, "")
	var first: MenuTile = null
	for id in ids:
		var sk := Skins.get_skin(id)
		var rar := int(sk.get("rarity", 0))
		var has: bool = Game.owns_skin(id, veh)
		if has:
			owned += 1
		var t := MenuTile.make(Vector2(206, 206), sk.get("name", id), "", Skins.RARITY_COLS[rar])
		t.title_l.add_theme_font_size_override("font_size", 20)
		t.set_bg(Color("0e141d"))
		t.lift = 1.07
		_preview(t, id, kind)
		if id == eq:
			t.add_badge("✓ AKTIV", MenuUI.GREEN)
		if not has:
			t.set_locked(true)
		var sid: String = id
		t.focus_entered.connect(func() -> void: _focus(sid))
		t.pressed.connect(func() -> void: _equip(sid))
		grid.add_child(t)
		tiles.append(t)
		if (focus_id != "" and id == focus_id) or (focus_id == "" and id == eq):
			first = t
	count_l.text = "%d von %d gesammelt" % [owned, ids.size()]
	last_focus = first if first != null else (tiles[0] if not tiles.is_empty() else null)
	if is_visible_in_tree() and last_focus != null:
		last_focus.grab_focus.call_deferred()


func _preview(t: MenuTile, id: String, kind: String) -> void:
	var sk := Skins.get_skin(id)
	var c1 := Color(str(sk.get("color", "ffffff")))
	var c2 := Color(str(sk.get("color2", sk.get("color", "ffffff"))))
	if kind == "spur":
		# Flammen-Verlauf in den Spurfarben
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.45)
		g.fill_to = Vector2(0.95, 0.45)
		var gr := Gradient.new()
		gr.set_color(0, c2.lerp(Color.WHITE, 0.6))
		gr.set_color(1, Color(c1, 0.0))
		gr.add_point(0.35, c1)
		g.gradient = gr
		t.set_image(g, false)
		t.img.stretch_mode = TextureRect.STRETCH_SCALE
		return
	t.set_image(MenuUI.grad_tex(c1.darkened(0.5), Color("0e141d")), true)
	var skin: Dictionary = Game.skins_for(veh).duplicate()
	skin[kind] = id
	m.thumbs.request(veh, skin, func(tex: Texture2D) -> void:
		if is_instance_valid(t):
			t.img.texture = tex
			t.img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED)


func _focus(id: String) -> void:
	var sk := Skins.get_skin(id)
	var rar := int(sk.get("rarity", 0))
	name_l.text = sk.get("name", id)
	rar_l.text = str(Skins.RARITY_NAMES[rar]).to_upper() + ("" if Game.owns_skin(id, veh) else " · NICHT IN DEINER SAMMLUNG")
	rar_l.add_theme_color_override("font_color", Skins.RARITY_COLS[rar])
	m.stage.show_vehicle(veh, {sk["kind"]: id})


func _equip(id: String) -> void:
	if not Game.owns_skin(id, veh):
		var p := Game.skin_price(id)
		if p > 0:
			m.deny("Gibt es aus Loot-Boxen oder im Shop für %s Credits" % MenuUI.num(p))
		else:
			m.deny("Belohnung aus dem Story-Modus")
		return
	Game.equip(id, veh)
	MenuUI.sfx(self, "buy")
	m.stage.flash()
	m.thumbs.request(veh, Game.skins_for(veh), func(_t: Texture2D) -> void: pass)
	_fill(id)


func on_input(e: InputEvent) -> bool:
	if is_lb(e) or is_rb(e):
		tabs.set_idx(tabs.idx + (1 if is_rb(e) else -1))
		MenuUI.sfx(self, "move")
		_fill()
		return true
	return false


func prompts() -> Array:
	return [["tabs", "Kategorie"], ["ok", "Ausrüsten"], ["back", "Zurück"]]
