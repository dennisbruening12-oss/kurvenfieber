extends MenuPage
## Garage, Schritt 2: Upgrades für das gewählte Fahrzeug und der große Skins-Knopf.

var veh := 0
var skins_btn: MenuTile
var grid: GridContainer
var tiles := {}
var info: Dictionary = {}


func build() -> void:
	crumb = "GARAGE · TUNING"
	shot = "tune"
	var col := MenuUI.vbox(18)
	col.position = Vector2(92, 250)
	add_child(col)
	skins_btn = MenuTile.make(Vector2(640, 190), "SKINS", "Lackierung · Reifen · Boost-Spur", MenuUI.ORANGE)
	skins_btn.title_l.add_theme_font_size_override("font_size", 64)
	skins_btn.set_image(MenuUI.grad_tex(Color("ff6a1f"), Color("b4231a"), true, 256))
	skins_btn.set_glyph("star", Color(1, 1, 1, 0.9), 0.36)
	skins_btn.glyph.position = Vector2(500, 30)
	skins_btn.pressed.connect(func() -> void:
		MenuUI.sfx(skins_btn, "ok")
		m.open("skins", veh))
	track_focus(skins_btn)
	col.add_child(skins_btn)
	col.add_child(section("Upgrades · +2 % je Stufe"))
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	col.add_child(grid)
	for kv in Game.UPGRADE_KEYS:
		var k: String = kv[0]
		var t := MenuTile.make(Vector2(312, 128), kv[1], "", MenuUI.BLUE)
		t.set_bg(Color("111a26"))
		t.title_l.add_theme_font_size_override("font_size", 26)
		t.set_glyph("wrench", Color(1, 1, 1, 0.12), 0.7)
		t.glyph.position = Vector2(200, 8)
		var pips := Control.new()
		pips.position = Vector2(18, 58)
		pips.size = Vector2(200, 20)
		pips.draw.connect(func() -> void:
			var lv: int = int(Game.veh_upgrades(veh).get(k, 0))
			for i in Vehicles.UPGRADE_MAX:
				pips.draw_rect(Rect2(i * 30, 0, 24, 8), MenuUI.ORANGE_HI if i < lv else Color(1, 1, 1, 0.18)))
		t.content.add_child(pips)
		t.set_meta("pips", pips)
		t.pressed.connect(_buy.bind(k))
		track_focus(t)
		grid.add_child(t)
		tiles[k] = t
	var pnl := PageGarage.stats_panel()
	pnl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pnl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pnl.offset_right = -64
	pnl.offset_top = 124
	add_child(pnl)
	info = pnl.get_meta("ui")


func enter(a) -> void:
	veh = int(a) if a != null else Game.vehicle
	title = str(Vehicles.LIST[veh]["name"]).to_upper()
	m.stage.show_vehicle(veh)
	_refresh()
	if last_focus == null:
		last_focus = skins_btn


func _refresh() -> void:
	PageGarage.fill_stats(info, veh)
	for kv in Game.UPGRADE_KEYS:
		var t: MenuTile = tiles[kv[0]]
		var c := Game.upgrade_cost(veh, kv[0])
		var lv: int = int(Game.veh_upgrades(veh).get(kv[0], 0))
		for b in t.badge_box.get_children():
			b.queue_free()
		if c <= 0:
			t.add_badge("MAX", MenuUI.GREEN)
		else:
			t.add_badge("STUFE %d → %d · %s C" % [lv, lv + 1, MenuUI.num(c)], MenuUI.GOLD if Game.credits >= c else Color(1, 1, 1, 0.3))
		(t.get_meta("pips") as Control).queue_redraw()


func _buy(k: String) -> void:
	var c := Game.upgrade_cost(veh, k)
	if c <= 0:
		m.deny("Schon voll ausgebaut")
		return
	if not Game.buy_upgrade(veh, k):
		m.deny("Noch %s Credits nötig" % MenuUI.num(c - Game.credits))
		return
	MenuUI.sfx(self, "buy")
	m.stage.bump()
	m.refresh_top()
	_refresh()


func prompts() -> Array:
	return [["ok", "Kaufen / Öffnen"], ["back", "Fahrzeuge"]]
