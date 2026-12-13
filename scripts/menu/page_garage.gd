class_name PageGarage
extends MenuPage
## Garage, Schritt 1: Fahrzeug wählen. Unten die Fahrzeugreihe (Bilder), rechts Werte und Status,
## das Auto steht auf dem Podest. Kreuz: eigenes Fahrzeug wählen und weiter zu Upgrades und Skins,
## gesperrtes Fahrzeug kaufen.

var row: HBoxContainer
var tiles: Array[MenuTile] = []
var info: Dictionary = {}
var cur_i := 0


func build() -> void:
	title = "GARAGE"
	crumb = "FAHRZEUG WÄHLEN"
	shot = "garage"
	row = MenuUI.hbox(16)
	row.position = Vector2(92, 800)
	add_child(row)
	var pnl := stats_panel()
	pnl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pnl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pnl.offset_right = -64
	pnl.offset_top = 124
	add_child(pnl)
	info = pnl.get_meta("ui")
	for i in Vehicles.LIST.size():
		var v: Dictionary = Vehicles.LIST[i]
		var t := MenuTile.make(Vector2(236, 164), str(v["name"]).to_upper(), "Motorrad" if v.get("type", "") == "motorrad" else "", MenuUI.ORANGE)
		t.title_l.add_theme_font_size_override("font_size", 22)
		t.set_bg(Color("10161f"))
		t.lift = 1.08
		var idx := i
		t.focus_entered.connect(func() -> void: _show(idx))
		t.pressed.connect(func() -> void: _pick(idx))
		track_focus(t)
		row.add_child(t)
		tiles.append(t)
		m.thumbs.request(i, Game.skins_for(i), func(tex: Texture2D) -> void:
			t.img.texture = tex
			t.img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED)


func enter(_a) -> void:
	for i in tiles.size():
		var t := tiles[i]
		for b in t.badge_box.get_children():
			b.queue_free()
		if i == Game.vehicle:
			t.add_badge("AKTIV", MenuUI.GREEN)
		elif not Game.owns_vehicle(i):
			t.add_badge(MenuUI.num(Game.VEH_PRICES[i]), MenuUI.GOLD)
		t.img.modulate = Color.WHITE if Game.owns_vehicle(i) else Color(0.35, 0.37, 0.42)
	last_focus = tiles[Game.vehicle] if last_focus == null else last_focus
	_show(Game.vehicle if last_focus == null else tiles.find(last_focus))


func leave() -> void:
	m.stage.show_vehicle(Game.vehicle)


func _show(i: int) -> void:
	cur_i = maxi(0, i)
	m.stage.show_vehicle(cur_i)
	fill_stats(info, cur_i)


func _pick(i: int) -> void:
	if Game.owns_vehicle(i):
		MenuUI.sfx(self, "ok")
		Game.set_vehicle(i)
		Game.save_settings()
		m.stage.bump()
		m.open("tune", i)
		return
	var price: int = Game.VEH_PRICES[i]
	if Game.credits < price:
		m.deny("Noch %s Credits nötig (oder aus einer Loot-Box)" % MenuUI.num(price - Game.credits))
		return
	m.ask("Fahrzeug kaufen?", "%s für %s Credits freischalten?" % [Vehicles.LIST[i]["name"], MenuUI.num(price)], "KAUFEN", func() -> void:
		if Game.buy_vehicle(i):
			MenuUI.sfx(self, "buy")
			m.flash(MenuUI.GOLD, 0.4)
			m.stage.bump()
			enter(null)
			m.refresh_top()
			_show(i))


func prompts() -> Array:
	return [["stick", "Fahrzeug"], ["ok", "Wählen / Kaufen"], ["back", "Zurück"]]


# ---------- Wertetafel (auch für Upgrades) ----------
static func stats_panel() -> PanelContainer:
	var p := MenuUI.panel(26, 18)
	p.custom_minimum_size = Vector2(600, 0)
	var v := MenuUI.vbox(8)
	p.add_child(v)
	var ui := {}
	ui["type"] = MenuUI.lbl("", 18, MenuUI.ORANGE_HI, "b")
	v.add_child(ui["type"])
	ui["name"] = MenuUI.title("", 58)
	v.add_child(ui["name"])
	ui["desc"] = MenuUI.wrap(MenuUI.lbl("", 20, MenuUI.MUTED, "s"), 540)
	v.add_child(ui["desc"])
	v.add_child(MenuUI.spacer(6))
	ui["bars"] = {}
	for kv in Game.UPGRADE_KEYS:
		var h := MenuUI.hbox(12)
		var l := MenuUI.lbl(kv[1], 19, MenuUI.TEXT, "s")
		l.custom_minimum_size.x = 170
		h.add_child(l)
		var bar := StatBar.new()
		bar.custom_minimum_size = Vector2(360, 26)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bar)
		v.add_child(h)
		ui["bars"][kv[0]] = bar
	ui["state"] = MenuUI.lbl("", 22, MenuUI.TEXT, "b")
	v.add_child(ui["state"])
	p.set_meta("ui", ui)
	return p


static func fill_stats(ui: Dictionary, i: int) -> void:
	var v: Dictionary = Vehicles.LIST[i]
	var up := Game.veh_upgrades(i)
	var base := Vehicles.stats(i)
	var full := Vehicles.stats(i, up)
	(ui["type"] as Label).text = ("MOTORRAD" if v.get("type", "") == "motorrad" else "RENNWAGEN") + " · %d/%d" % [i + 1, Vehicles.LIST.size()]
	var nl: Label = ui["name"]
	nl.text = str(v["name"]).to_upper()
	(nl.material as ShaderMaterial).set_shader_parameter("width", 58 * 0.6 * maxf(4.0, nl.text.length()))
	(ui["desc"] as Label).text = v.get("desc", "")
	for kv in Game.UPGRADE_KEYS:
		var k: String = kv[0]
		var bar: StatBar = ui["bars"][k]
		if k == "fuel":   # Sparsamkeit: weniger Verbrauch = besser
			bar.set_vals(_norm(2.0 - float(base[k])), _norm(2.0 - float(full[k])), int(up.get(k, 0)))
		else:
			bar.set_vals(_norm(float(base[k])), _norm(float(full[k])), int(up.get(k, 0)))
	var st: Label = ui["state"]
	if i == Game.vehicle:
		st.text = "✓ DEIN FAHRZEUG"
		st.add_theme_color_override("font_color", MenuUI.GREEN)
	elif Game.owns_vehicle(i):
		st.text = "IN DEINER GARAGE"
		st.add_theme_color_override("font_color", MenuUI.TEXT)
	else:
		st.text = "GESPERRT · %s CREDITS" % MenuUI.num(Game.VEH_PRICES[i])
		st.add_theme_color_override("font_color", MenuUI.GOLD)


static func _norm(x: float) -> float:
	return clampf((x - 0.6) / 0.7, 0.05, 1.0)


## Balken: Grundwert + Upgrade-Anteil + 5 Stufen-Punkte
class StatBar extends Control:
	var a := 0.0
	var b := 0.0
	var lv := 0
	var shown_a := 0.0
	var shown_b := 0.0

	func set_vals(base: float, full: float, level: int) -> void:
		a = base
		b = full
		lv = level

	func _process(dt: float) -> void:
		var k := 1.0 - exp(-10.0 * dt)
		shown_a = lerpf(shown_a, a, k)
		shown_b = lerpf(shown_b, b, k)
		queue_redraw()

	func _draw() -> void:
		var w := size.x - 90
		var h := 10.0
		var y := size.y * 0.5 - h * 0.5
		draw_rect(Rect2(0, y, w, h), Color(1, 1, 1, 0.08))
		draw_rect(Rect2(0, y, w * shown_b, h), MenuUI.ORANGE_HI)
		draw_rect(Rect2(0, y, w * shown_a, h), MenuUI.ORANGE)
		for i in Vehicles.UPGRADE_MAX:
			var c := Vector2(w + 16 + i * 15, size.y * 0.5)
			draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), MenuUI.ORANGE_HI if i < lv else Color(1, 1, 1, 0.15))
