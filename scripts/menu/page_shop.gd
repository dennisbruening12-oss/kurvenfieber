extends MenuPage
## Shop: Reiter Empfohlen / Loot-Boxen / Skins / Fahrzeuge (L1/R1) als Kachelraster.
## Loot-Box öffnen: Kiste fällt aufs Podest, Deckel springt auf, Licht in Seltenheitsfarbe, dann Karte mit Gewinn.

var tabs: MenuPage.Tabs
var sc: ScrollContainer
var grid: GridContainer
var side: PanelContainer
var side_box: VBoxContainer
var tiles: Array[MenuTile] = []
var rng := RandomNumberGenerator.new()
# Öffnen
var opening := false
var reveal: Control
var can_close := false
var won := {}


func build() -> void:
	crumb = "CREDITS AUSGEBEN"
	title = "SHOP"
	shot = "side"
	rng.randomize()
	tabs = MenuPage.Tabs.new().setup(["Wochen-Shop", "Loot-Boxen", "Fahrzeuge"])
	tabs.position = Vector2(96, 226)
	add_child(tabs)
	side = MenuUI.panel(26, 16)
	side.position = Vector2(1300, 262)
	side.custom_minimum_size = Vector2(520, 0)
	add_child(side)
	side_box = MenuUI.vbox(12)
	side.add_child(side_box)


func enter(a) -> void:
	if a != null and str(a).is_valid_int():
		tabs.set_idx(int(str(a)))
	if not opening:
		m.stage.show_crate(false)
	_fill()


func leave() -> void:
	m.stage.show_crate(false)
	m.stage.show_vehicle(Game.vehicle)
	opening = false
	if reveal != null:
		reveal.queue_free()
		reveal = null


func on_input(e: InputEvent) -> bool:
	if opening:
		if can_close and (e.is_action_pressed("ui_accept") or e.is_action_pressed("ui_cancel")):
			_close_reveal()
		elif not can_close and reveal != null and won.get("neu", false) and e.is_action_pressed("ui_cancel"):
			_reveal_pick(false)
		return true
	if is_lb(e) or is_rb(e):
		tabs.set_idx(tabs.idx + (-1 if is_lb(e) else 1))
		MenuUI.sfx(self, "whoosh")
		last_focus = null
		_fill()
		return true
	if is_extra(e) and Game.loot_boxes > 0:
		open_box()
		return true
	return false


func prompts() -> Array:
	if opening:
		return [["ok", "Weiter"]]
	var p := [["tabs", "Reiter"], ["ok", "Umdrehen / Kaufen" if tabs != null and tabs.idx == 0 else "Kaufen"]]
	if Game.loot_boxes > 0:
		p.append(["extra", "Box öffnen (%d)" % Game.loot_boxes])
	p.append(["back", "Zurück"])
	return p


# ---------------------------------------------------------------- Raster
func _fill(focus_id: String = "") -> void:
	if sc != null:
		sc.queue_free()
	tiles.clear()
	var cols := [3, 3, 4][tabs.idx] as int
	var r := MenuPage.scroll_grid(cols, 16, Vector2(1220, 690))
	sc = r[0]
	grid = r[1]
	sc.position = Vector2(74, 254)
	add_child(sc)
	var first: MenuTile = null
	match tabs.idx:
		0:
			first = _weekly(focus_id)
		1:
			first = _boxes()
		2:
			first = _vehicles(focus_id)
	_side()
	tabs.set_count(1, Game.loot_boxes)   # Hinweis-Zahl zieht sich vom Hauptmenü bis zur Box durch
	m.set_prompts(prompts())
	last_focus = first if first != null else (tiles[0] if not tiles.is_empty() else null)
	if last_focus != null and is_visible_in_tree():
		last_focus.grab_focus.call_deferred()


func _add(t: MenuTile) -> MenuTile:
	t.lift = 1.05
	grid.add_child(t)
	tiles.append(t)
	track_focus(t)
	return t


func _box_tile(sz: Vector2, ttl: String, sub: String, price: int, col: Color, kind: String = "box") -> MenuTile:
	var t := MenuTile.make(sz, ttl, sub, col)
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.42)
	g.fill_to = Vector2(1.1, 1.0)
	var gr := Gradient.new()
	gr.set_color(0, col.darkened(0.15))
	gr.add_point(0.45, col.darkened(0.62))
	gr.set_color(gr.get_point_count() - 1, Color("070a10"))
	g.gradient = gr
	t.set_image(g)
	t.set_crate(kind, col)
	if price > 0:
		t.add_badge(MenuUI.num(price) + " C", MenuUI.GOLD if Game.credits >= price else Color(1, 1, 1, 0.3))
	return t


# ---------------------------------------------------------------- Wochen-Shop
## 6 verdeckte Karten (Farbe = Seltenheit), kostenlos umdrehen, dann kaufen (Dennis 19.12.)
func _weekly(focus_id: String) -> MenuTile:
	var items := Game.weekly_items()
	var first: MenuTile = null
	for i in items.size():
		var t := _add(_card_tile(i, items[i], Vector2(370, 300)))
		if focus_id == "w%d" % i:
			first = t
	if items.is_empty():
		_add(_box_tile(Vector2(370, 300), "ALLES GESAMMELT", "Nächste Woche gibt es neue Karten", 0, MenuUI.BLUE))
	return first


func _kind_name(it: Dictionary) -> String:
	match str(it["type"]):
		"veh":
			return "Fahrzeug"
		"banner":
			return "Profilbanner"
	return {"lack": "Lackierung", "reifen": "Reifen", "spur": "Boost-Spur"}.get(Skins.get_skin(str(it["id"])).get("kind", ""), "Skin")


func _item_name(it: Dictionary) -> String:
	match str(it["type"]):
		"veh":
			return str(Vehicles.LIST[int(it["veh"])]["name"])
		"banner":
			return str(Banners.get_def(str(it["id"])).get("name", it["id"]))
	return str(Skins.get_skin(str(it["id"])).get("name", it["id"]))


func _card_tile(i: int, it: Dictionary, sz: Vector2) -> MenuTile:
	var rar := int(it["rarity"])
	var col: Color = Skins.RARITY_COLS[rar]
	var t: MenuTile
	if not it.get("flipped", false):
		# Rückseite: Farbe der Seltenheit, großes Fragezeichen
		t = MenuTile.make(sz, str(Skins.RARITY_NAMES[rar]).to_upper(), "Kostenlos umdrehen", col)
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.4)
		g.fill_to = Vector2(1.15, 1.0)
		var gr := Gradient.new()
		gr.set_color(0, col.lightened(0.1))
		gr.add_point(0.5, col.darkened(0.55))
		gr.set_color(gr.get_point_count() - 1, Color("070a10"))
		g.gradient = gr
		t.set_image(g)
		var q := MenuUI.title("?", 150)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.set_anchors_preset(Control.PRESET_CENTER_TOP)
		q.offset_left = -80
		q.offset_right = 80
		q.offset_top = sz.y * 0.08
		t.content.add_child(q)
		if rar == 3:
			t.add_badge("NUR 1 PRO WOCHE", MenuUI.GOLD)
		t.focus_entered.connect(func() -> void: _side_weekly_info())
		t.pressed.connect(func() -> void: _flip(i, t))
		return t
	var p := Game.weekly_price(it)
	t = MenuTile.make(sz, _item_name(it).to_upper(), str(Skins.RARITY_NAMES[rar]) + " · " + _kind_name(it) + ("" if it["type"] != "skin" else " · " + str(Vehicles.LIST[int(it["veh"])]["name"])), col)
	t.set_bg(Color("0e141d"))
	t.set_image(MenuUI.grad_tex(col.darkened(0.5), Color("0e141d")))
	match str(it["type"]):
		"banner":
			var cr := ColorRect.new()
			cr.set_anchors_preset(Control.PRESET_FULL_RECT)
			cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cr.material = Banners.mat_def(Banners.get_def(str(it["id"])), sz)
			t.clip.add_child(cr)
			t.clip.move_child(cr, 1)
		"veh":
			m.thumbs.request(int(it["veh"]), Game.skins_for(int(it["veh"])), func(tex: Texture2D) -> void:
				if is_instance_valid(t):
					t.img.texture = tex
					t.img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		_:
			var sk := Skins.get_skin(str(it["id"]))
			var v := int(it["veh"])
			var skin: Dictionary = Game.skins_for(v).duplicate()
			skin[sk.get("kind", "lack")] = it["id"]
			if sk.get("kind", "") != "spur":
				m.thumbs.request(v, skin, func(tex: Texture2D) -> void:
					if is_instance_valid(t):
						t.img.texture = tex
						t.img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	if (it["type"] == "skin" and Skins.is_animated(str(it["id"]))) or (it["type"] == "banner" and Banners.is_animated(str(it["id"]))):
		t.add_badge("BEWEGT", MenuUI.BLUE_HI)
	if it.get("bought", false):
		t.add_badge("✓ GEKAUFT", MenuUI.GREEN)
	else:
		t.add_badge(MenuUI.num(p) + " C", MenuUI.GOLD if Game.credits >= p else Color(1, 1, 1, 0.3))
	t.focus_entered.connect(func() -> void: _side_weekly(it))
	t.pressed.connect(func() -> void: _buy_weekly(i))
	return t


func _flip(i: int, t: MenuTile) -> void:
	MenuUI.sfx(self, "whoosh")
	Game.rumble(0.2, 0.2, 0.15)
	t.pivot_offset = t.size * 0.5
	var tw := t.create_tween()
	tw.tween_property(t, "scale:x", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		Game.flip_weekly(i)
		_fill("w%d" % i)
		var nt: MenuTile = tiles[i]
		nt.pivot_offset = nt.size * 0.5
		nt.scale.x = 0.0
		var col: Color = Skins.RARITY_COLS[int(Game.weekly_items()[i]["rarity"])]
		if int(Game.weekly_items()[i]["rarity"]) >= 2:
			m.flash(col, 0.35)
			MenuUI.sfx(self, "buy")
		nt.create_tween().tween_property(nt, "scale:x", 1.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


func _side_weekly_info() -> void:
	_side_clear()
	side_box.add_child(MenuUI.lbl("WOCHEN-SHOP", 18, MenuUI.ORANGE_HI, "b"))
	side_box.add_child(MenuUI.lbl("DEINE KARTEN", 40, MenuUI.TEXT, "t"))
	side_box.add_child(MenuUI.wrap(MenuUI.lbl("Jeder Fahrer bekommt jede Woche eigene Karten. Die Farbe zeigt die Seltenheit, umdrehen kostet nichts. Was dir gefällt, kaufst du mit Credits. Nur eine Karte ist legendär.", 20, MenuUI.MUTED, "s"), 468))
	side_box.add_child(MenuUI.spacer(6))
	var left := Game.weekly_left()
	side_box.add_child(MenuUI.lbl("Neue Karten in %d Tagen %d Std." % [left / 86400, (left % 86400) / 3600], 22, MenuUI.TEXT, "b"))
	for i in Skins.RARITY_NAMES.size():
		var h := MenuUI.hbox(10)
		var dot := ColorRect.new()
		dot.color = Skins.RARITY_COLS[i]
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(dot)
		h.add_child(MenuUI.lbl(Skins.RARITY_NAMES[i], 21, MenuUI.TEXT, "s"))
		side_box.add_child(h)
	m.stage.show_vehicle(Game.vehicle)


func _side_weekly(it: Dictionary) -> void:
	_side_clear()
	var rar := int(it["rarity"])
	side_box.add_child(MenuUI.lbl(str(Skins.RARITY_NAMES[rar]).to_upper() + " · " + _kind_name(it).to_upper(), 18, Skins.RARITY_COLS[rar], "b"))
	side_box.add_child(MenuUI.wrap(MenuUI.lbl(_item_name(it), 44, MenuUI.TEXT, "t"), 468))
	match str(it["type"]):
		"veh":
			m.stage.show_vehicle(int(it["veh"]))
			side_box.add_child(MenuUI.wrap(MenuUI.lbl("Neues Fahrzeug für deine Garage.", 20, MenuUI.MUTED, "s"), 468))
		"banner":
			side_box.add_child(MenuUI.wrap(MenuUI.lbl("Banner für dein Profil, gilt auch auf kurvenfieber.eu.", 20, MenuUI.MUTED, "s"), 468))
			m.stage.show_vehicle(Game.vehicle)
		_:
			var v := int(it["veh"])
			var kind: String = Skins.get_skin(str(it["id"])).get("kind", "lack")
			side_box.add_child(MenuUI.wrap(MenuUI.lbl("Gilt für %s." % Vehicles.LIST[v]["name"], 20, MenuUI.MUTED, "s"), 468))
			m.stage.show_vehicle(v, {kind: it["id"]})
	if it.get("bought", false):
		side_box.add_child(MenuUI.lbl("Gekauft", 24, MenuUI.GREEN, "b"))
	else:
		side_box.add_child(MenuUI.credits_chip(Game.weekly_price(it), 30))


func _buy_weekly(i: int) -> void:
	var it: Dictionary = Game.weekly_items()[i]
	if it.get("bought", false):
		m.deny("Hast du schon gekauft")
		return
	var p := Game.weekly_price(it)
	if Game.credits < p:
		m.deny("Noch %s Credits nötig" % MenuUI.num(p - Game.credits))
		return
	var for_txt := (" für " + str(Vehicles.LIST[int(it["veh"])]["name"])) if it["type"] == "skin" else ""
	m.ask("Kaufen?", "%s%s für %s Credits kaufen?" % [_item_name(it), for_txt, MenuUI.num(p)], "KAUFEN", func() -> void:
		if Game.buy_weekly(i):
			if it["type"] == "veh":
				m.stage.bump()
			if it["type"] == "banner":
				Account.push_profile()
			_bought("w%d" % i))


func _boxes() -> MenuTile:
	var o := _add(_box_tile(Vector2(370, 560), "BOX ÖFFNEN", "%d bereit · für %s" % [Game.loot_boxes, Vehicles.LIST[Game.vehicle]["name"]], 0, MenuUI.GOLD))
	o.title_l.add_theme_font_size_override("font_size", 40)
	if Game.loot_boxes <= 0:
		o.set_locked(true)
	else:
		o.badge_box.add_child(CountDot.make(Game.loot_boxes, 34))
	o.pressed.connect(open_box)
	o.focus_entered.connect(_side_box_info)
	var b1 := _add(_box_tile(Vector2(370, 560), "1 FIEBER-BOX", "Ein Skin oder mit Glück ein Fahrzeug", Skins.BOX_PRICE, MenuUI.BLUE))
	b1.pressed.connect(_buy_box)
	b1.focus_entered.connect(_side_box_info)
	var b3 := _add(_box_tile(Vector2(370, 560), "3 FIEBER-BOXEN", "Paketpreis, spart %d %%" % roundi(100.0 - 100.0 * Game.BOX_BUNDLE[1] / (Skins.BOX_PRICE * 3.0)), Game.BOX_BUNDLE[1], MenuUI.RED, "bundle"))
	b3.pressed.connect(_buy_bundle)
	b3.focus_entered.connect(_side_box_info)
	return o


func _vehicles(focus_id: String) -> MenuTile:
	var first: MenuTile = null
	for i in range(1, Vehicles.LIST.size()):
		var t := _add(_veh_tile(i, Vector2(276, 226)))
		if focus_id == "veh_%d" % i:
			first = t
	return first


func _veh_tile(i: int, sz: Vector2) -> MenuTile:
	var v: Dictionary = Vehicles.LIST[i]
	var has := Game.owns_vehicle(i)
	var t := MenuTile.make(sz, str(v["name"]).to_upper(), str(v.get("klasse", "Fahrzeug")), MenuUI.ORANGE)
	t.set_bg(Color("10161f"))
	t.set_image(MenuUI.grad_tex(Color(str(v.get("color", "444444"))).darkened(0.5), Color("0e141d")))
	m.thumbs.request(i, Game.skins_for(i), func(tex: Texture2D) -> void:
		if is_instance_valid(t):
			t.img.texture = tex
			t.img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	if has:
		t.add_badge("✓ IN DER GARAGE", MenuUI.GREEN)
	elif i == Game.STORY_VEHICLE:
		t.add_badge("STORY", MenuUI.BLUE)
	else:
		t.add_badge(MenuUI.num(Game.VEH_PRICES[i]) + " C", MenuUI.GOLD if Game.credits >= Game.VEH_PRICES[i] else Color(1, 1, 1, 0.3))
	t.focus_entered.connect(func() -> void: _side_veh(i))
	t.pressed.connect(func() -> void: _buy_veh(i))
	return t


# ---------------------------------------------------------------- Seitenkarte
func _side_clear(plain: bool = false) -> void:
	for c in side_box.get_children():
		c.queue_free()
	side.add_theme_stylebox_override("panel", MenuUI.empty_box() if plain else MenuUI.glass(26, 16))


func _side() -> void:
	if tabs.idx == 0:
		_side_weekly_info()
	else:
		_side_box_info()


func _side_box_info() -> void:
	_side_clear()
	side_box.add_child(MenuUI.lbl("FIEBER-BOX", 18, MenuUI.ORANGE_HI, "b"))
	side_box.add_child(MenuUI.lbl("WAS IST DRIN?", 40, MenuUI.TEXT, "t"))
	side_box.add_child(MenuUI.wrap(MenuUI.lbl("Ein Skin für dein aktuelles Fahrzeug (%s): Lack, Reifen oder Boost-Spur, darunter %d bewegte Lacke. Mit %d %% Glück ein Fahrzeug, das dir noch fehlt. Doppelte Skins werden zu Credits." % [Vehicles.LIST[Game.vehicle]["name"], _anim_count(), roundi(Skins.VEHICLE_CHANCE * 100.0)], 20, MenuUI.MUTED, "s"), 468))
	side_box.add_child(MenuUI.spacer(4))
	# Seltenheit als farbiger Balken
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 3)
	bar.custom_minimum_size = Vector2(468, 14)
	for i in Skins.RARITY_NAMES.size():
		var seg := ColorRect.new()
		seg.color = Skins.RARITY_COLS[i]
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg.size_flags_stretch_ratio = maxf(4.0, Skins.RARITY_WEIGHTS[i])
		bar.add_child(seg)
	side_box.add_child(bar)
	for i in Skins.RARITY_NAMES.size():
		var h := MenuUI.hbox(10)
		var dot := ColorRect.new()
		dot.color = Skins.RARITY_COLS[i]
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(dot)
		var l := MenuUI.lbl(Skins.RARITY_NAMES[i], 22, MenuUI.TEXT, "s")
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(MenuUI.lbl("%s %%" % str(Skins.RARITY_WEIGHTS[i]).replace(".", ","), 22, Skins.RARITY_COLS[i], "b"))
		h.add_child(MenuUI.lbl("· Duplikat %s C" % MenuUI.num(Skins.DUPLICATE_CREDITS[i]), 18, MenuUI.FAINT, "s"))
		side_box.add_child(h)
	side_box.add_child(MenuUI.spacer(4))
	var hb := MenuUI.hbox(10)
	hb.add_child(MenuGlyph.make("box", 30, MenuUI.ORANGE_HI))
	hb.add_child(MenuUI.lbl("Du hast %d Box%s" % [Game.loot_boxes, "" if Game.loot_boxes == 1 else "en"], 24, MenuUI.TEXT, "b"))
	side_box.add_child(hb)


func _anim_count() -> int:
	var n := 0
	for id in Skins.LIST:
		if Skins.is_animated(id) and Skins.LIST[id]["kind"] == "lack":
			n += 1
	return n


func _side_veh(i: int) -> void:
	_side_clear(true)
	var pnl := PageGarage.stats_panel()
	side_box.add_child(pnl)
	PageGarage.fill_stats(pnl.get_meta("ui"), i)
	m.stage.show_vehicle(i)


# ---------------------------------------------------------------- Kaufen
func _bought(focus_id: String = "") -> void:
	MenuUI.sfx(self, "buy")
	m.refresh_top()
	m.stage.flash()
	_fill(focus_id)


func _buy_box() -> void:
	if not Game.buy_box():
		m.deny("Noch %s Credits nötig" % MenuUI.num(Skins.BOX_PRICE - Game.credits))
		return
	m.toast("Loot-Box gekauft · Dreieck zum Öffnen")
	_bought()


func _buy_bundle() -> void:
	if not Game.buy_bundle():
		m.deny("Noch %s Credits nötig" % MenuUI.num(Game.BOX_BUNDLE[1] - Game.credits))
		return
	m.toast("3 Loot-Boxen gekauft")
	_bought()


func _buy_veh(i: int) -> void:
	if Game.owns_vehicle(i):
		m.deny("Steht schon in deiner Garage")
		return
	if i == Game.STORY_VEHICLE:
		m.deny("Gibt es im Story-Modus (Kapitel 1 aufs Podest)")
		return
	var p: int = Game.VEH_PRICES[i]
	if Game.credits < p:
		m.deny("Noch %s Credits nötig" % MenuUI.num(p - Game.credits))
		return
	m.ask("Fahrzeug kaufen?", "%s für %s Credits freischalten?" % [Vehicles.LIST[i]["name"], MenuUI.num(p)], "KAUFEN", func() -> void:
		if Game.buy_vehicle(i):
			m.stage.bump()
			_bought("veh_%d" % i))


# ---------------------------------------------------------------- Box öffnen
func open_box() -> void:
	if opening:
		return
	if Game.loot_boxes <= 0:
		m.deny("Keine Loot-Box im Inventar")
		return
	opening = true
	can_close = false
	m.set_prompts([])
	var tw := create_tween().set_parallel(true)
	for n in [tabs, sc, side]:
		tw.tween_property(n, "modulate:a", 0.0, 0.25)
	m.stage.go("box", false)
	m.stage.spin = 0.0
	m.stage.show_crate(true)
	MenuUI.sfx(self, "whoosh")
	won = Game.open_box(rng)
	m.refresh_top()
	var rar := int(won.get("rarity", 0))
	var col: Color = Skins.RARITY_COLS[rar]
	await get_tree().create_timer(0.7).timeout
	if not opening:
		return
	# Aufladen: je seltener, desto länger und wilder
	var charge := 1.4 + 0.25 * rar
	m.stage.charge_crate(col, charge)
	_charge_fx(col, charge)
	await get_tree().create_timer(charge).timeout
	if not opening:
		return
	m.stage.open_crate(col)
	m.flash(col.lerp(Color.WHITE, 0.4), 0.85)
	MenuUI.sfx(self, "buy")
	Game.rumble(0.5, 0.6 + 0.12 * rar, 0.45)
	await get_tree().create_timer(1.2).timeout
	if not opening:
		return
	# Gewinn am Auto zeigen
	if won.has("veh") or Skins.get_skin(str(won.get("id", ""))).get("kind", "") in ["lack", "reifen", "spur"]:
		m.stage.go("garage", false)
		m.stage.spin = 0.32
	if won.has("veh"):
		m.stage.show_crate(false)
		m.stage.show_vehicle(int(won["veh"]), {}, true)
	else:
		var sk := Skins.get_skin(str(won.get("id", "")))
		if sk.get("kind", "") in ["lack", "reifen", "spur"]:
			m.stage.show_crate(false)
			m.stage.show_vehicle(Game.vehicle, {sk["kind"]: won["id"]}, true)
	_show_reveal()


## Bildschirm-Effekte beim Aufladen: Ränder pulsieren immer schneller, Rumble steigt
func _charge_fx(col: Color, dur: float) -> void:
	var vig := MenuUI.grad_rect(Color(col, 0.0), Color(col, 0.0))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ui_charge.gdshader")
	mat.set_shader_parameter("col", col)
	vig.material = mat
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vig)
	var tw := vig.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("charge", v), 0.0, 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("charge", v), 1.0, 0.0, 0.5)
	tw.tween_callback(vig.queue_free)
	var steps := int(dur / 0.25)
	for i in steps:
		get_tree().create_timer(i * 0.25).timeout.connect(func() -> void:
			if opening:
				Game.rumble(0.1 + 0.3 * i / steps, 0.05 + 0.4 * i / steps, 0.2))


func _show_reveal() -> void:
	var rar := int(won.get("rarity", 0))
	var col: Color = Skins.RARITY_COLS[rar]
	reveal = Control.new()
	reveal.set_anchors_preset(Control.PRESET_FULL_RECT)
	reveal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(reveal)
	var rays := ColorRect.new()
	rays.set_anchors_preset(Control.PRESET_FULL_RECT)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rm := ShaderMaterial.new()
	rm.shader = preload("res://shaders/ui_rays.gdshader")
	rm.set_shader_parameter("col", col)
	rm.set_shader_parameter("strength", 0.25 + 0.15 * rar)
	rays.material = rm
	reveal.add_child(rays)
	var glow := MenuUI.grad_rect(Color(col, 0.0), Color(col, 0.28))
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.anchor_top = 0.55
	reveal.add_child(glow)
	var v := MenuUI.vbox(2)
	v.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.offset_bottom = -130
	v.offset_left = -600
	v.offset_right = 600
	v.alignment = BoxContainer.ALIGNMENT_END
	reveal.add_child(v)
	var name_txt := ""
	var sub := ""
	if won.get("banner", false):
		name_txt = str(Banners.get_def(str(won["id"])).get("name", won["id"]))
		sub = str(Skins.RARITY_NAMES[rar]).to_upper() + " · PROFILBANNER" + (" · BEWEGT" if Banners.is_animated(str(won["id"])) else "")
		v.add_child(_banner_card(str(won["id"])))
		v.add_child(MenuUI.spacer(16))
	elif won.has("veh"):
		name_txt = str(Vehicles.LIST[int(won["veh"])]["name"])
		sub = "NEUES FAHRZEUG"
	else:
		var sk := Skins.get_skin(str(won.get("id", "")))
		name_txt = str(sk.get("name", won.get("id", "")))
		sub = str(Skins.RARITY_NAMES[rar]).to_upper() + " · " + {"lack": "LACKIERUNG", "reifen": "REIFEN", "spur": "BOOST-SPUR"}.get(sk.get("kind", ""), "")
	var sl := MenuUI.lbl(sub, 26, col, "b")
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sl)
	var nl := MenuUI.title(name_txt.to_upper(), 96)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nl)
	var info := ""
	if won.get("neu", false):
		info = "NEU IN DEINER SAMMLUNG"
	else:
		info = "SCHON VORHANDEN · +%s CREDITS" % MenuUI.num(int(won.get("credits", 0)))
	if won.get("banner", false) and won.get("neu", false):
		info = "NEUES BANNER FÜR DEIN PROFIL"
	elif not won.has("veh") and won.get("neu", false):
		info = "NEU FÜR " + str(Vehicles.LIST[int(won.get("for_veh", Game.vehicle))]["name"]).to_upper()
	var b := MenuUI.badge(info, MenuUI.GREEN if won.get("neu", false) else MenuUI.GOLD)
	var bc := CenterContainer.new()
	bc.add_child(b)
	v.add_child(bc)
	# Neu gewonnen: wählen, ob nur ins Inventar oder gleich anlegen (Dennis 19.12.)
	var choice: MenuEntry = null
	if won.get("neu", false):
		v.add_child(MenuUI.spacer(18))
		var hc := CenterContainer.new()
		var h := MenuUI.hbox(18)
		hc.add_child(h)
		v.add_child(hc)
		var eq_txt := "JETZT FAHREN" if won.has("veh") else ("BANNER ANLEGEN" if won.get("banner", false) else "INVENTAR + ANLEGEN")
		var inv_txt := "IN DIE GARAGE" if won.has("veh") else "NUR INS INVENTAR"
		choice = MenuEntry.make(1, eq_txt, "", "", 400, 70)
		choice.idx = 0
		var only := MenuEntry.make(2, inv_txt, "", "", 400, 70)
		only.idx = 0
		h.add_child(choice)
		h.add_child(only)
		m.link_row([choice, only])
		choice.pressed.connect(func() -> void: _reveal_pick(true))
		only.pressed.connect(func() -> void: _reveal_pick(false))
	reveal.modulate.a = 0.0
	v.scale = Vector2(0.9, 0.9)
	v.pivot_offset = Vector2(600, 120)
	var tw := reveal.create_tween().set_parallel(true)
	tw.tween_property(reveal, "modulate:a", 1.0, 0.3)
	tw.tween_property(v, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	MenuUI.sweep(nl, 1.0)
	if choice != null:
		m.set_prompts([["ok", "Auswählen"], ["back", "Nur Inventar"]])
		await get_tree().create_timer(0.5).timeout
		if is_instance_valid(choice):
			choice.grab_focus()
		return
	m.set_prompts([["ok", "Weiter"]])
	await get_tree().create_timer(0.6).timeout
	can_close = true


## Vorschau eines gewonnenen Banners mit eigenem Bild und Namen
func _banner_card(id: String) -> Control:
	var c := CenterContainer.new()
	var card := Control.new()
	card.custom_minimum_size = Vector2(860, 180)
	c.add_child(card)
	var p := Game.profile.duplicate()
	p["banner_id"] = id
	var bg := ColorRect.new()
	bg.size = card.custom_minimum_size
	bg.material = Banners.mat_for(p, bg.size)
	card.add_child(bg)
	var pic := TextureRect.new()
	pic.texture = ProfilePages.my_avatar()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.position = Vector2(30, 25)
	pic.size = Vector2(130, 130)
	card.add_child(pic)
	var nm := MenuUI.lbl(Game.player_name(), 54, Color.WHITE, "t")
	nm.position = Vector2(190, 52)
	card.add_child(nm)
	var tt := MenuUI.lbl(str(Game.TITLES.get(Game.profile.get("title", "neuling"), "")).to_upper(), 22, MenuUI.GOLD, "b")
	tt.position = Vector2(192, 30)
	card.add_child(tt)
	card.pivot_offset = card.custom_minimum_size * 0.5
	card.scale = Vector2(0.6, 0.6)
	card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return c


func _reveal_pick(equip: bool) -> void:
	if not opening:
		return
	if equip:
		if won.get("banner", false):
			Game.profile["banner_id"] = str(won["id"])
			Game.save_settings()
			Account.push_profile()
			m.refresh_top()
			m.toast("Banner angelegt", MenuUI.GREEN)
		elif won.has("veh"):
			Game.set_vehicle(int(won["veh"]))
			Game.save_settings()
			m.toast("%s ist jetzt dein Fahrzeug" % Vehicles.LIST[int(won["veh"])]["name"], MenuUI.GREEN)
		else:
			Game.equip(str(won["id"]), int(won.get("for_veh", Game.vehicle)))
			m.toast("Angelegt", MenuUI.GREEN)
	else:
		m.toast("Ins Inventar gelegt")
	_close_reveal()


func _close_reveal() -> void:
	MenuUI.sfx(self, "ok")
	opening = false
	can_close = false
	if reveal != null:
		reveal.queue_free()
		reveal = null
	m.stage.spin = 0.32
	m.stage.show_crate(false)
	m.stage.show_vehicle(Game.vehicle, {}, true)
	m.stage.go(shot, blur)
	var tw := create_tween().set_parallel(true)
	for n in [tabs, side]:
		tw.tween_property(n, "modulate:a", 1.0, 0.25)
	m.refresh_top()
	_fill()


func modal_root() -> Control:
	return reveal if opening and reveal != null and is_instance_valid(reveal) else null


func back() -> bool:
	if opening:
		if can_close:
			_close_reveal()
		elif reveal != null and won.get("neu", false):
			_reveal_pick(false)
		return true
	return false
