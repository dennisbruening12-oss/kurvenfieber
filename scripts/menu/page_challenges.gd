extends MenuPage
## Herausforderungen (Dennis 20.12.): Reiter Daily und Season.
## Daily: 5 Aufgaben pro Tag (2 leicht, 2 mittel, 1 schwer), 1x am Tag tauschen (Viereck),
## alle 5 abgeholt = Daily-Truhe mit Loot-Box. Season: 20 Aufgaben für die ganze Closed Alpha.
## Belohnungen per ABHOLEN wie im Handyspiel: Karte leuchtet, Belohnung fliegt in die Kopfzeile.
## Logik: scripts/challenges.gd (Challenges), Zustand in Game.prog.

var tabs: MenuPage.Tabs
var body: Control
var cards: Array[ChallengeCard] = []
var chest: LevelUI.ChestTrack
var chest_btn: MenuEntry
var lvl_badge: LevelUI.Badge
var lvl_bar: LevelUI.Bar
var lvl_l: Label
var _busy := false


func build() -> void:
	crumb = "HAUPTMENÜ"
	title = "HERAUSFORDERUNGEN"
	shot = "side"
	blur = true
	show_car = false
	tabs = MenuPage.Tabs.new().setup(["Daily", "Season"])
	tabs.position = Vector2(96, 226)
	add_child(tabs)
	# Level-Kasten rechts oben
	var lv := MenuUI.panel(20, 16)
	lv.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lv.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	lv.offset_right = -64
	lv.offset_top = 124
	add_child(lv)
	var lh := MenuUI.hbox(16)
	lv.add_child(lh)
	lvl_badge = LevelUI.badge(1, 74)
	lh.add_child(lvl_badge)
	var lvv := MenuUI.vbox(6)
	lvv.alignment = BoxContainer.ALIGNMENT_CENTER
	lvl_l = MenuUI.lbl("", 20, MenuUI.TEXT, "b")
	lvv.add_child(lvl_l)
	lvl_bar = LevelUI.bar(320, 14, 0.0)
	lvv.add_child(lvl_bar)
	lh.add_child(lvv)
	body = Control.new()
	body.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)


func enter(a) -> void:
	if a is String and a == "season":
		tabs.set_idx(1)
	_fill()


func on_input(e: InputEvent) -> bool:
	if _busy:
		return true
	if is_lb(e) or is_rb(e):
		tabs.set_idx(tabs.idx + (-1 if is_lb(e) else 1))
		MenuUI.sfx(self, "whoosh")
		_fill()
		return true
	if is_alt(e) and tabs.idx == 0:
		var f := get_viewport().gui_get_focus_owner()
		var i := cards.find(f)
		if i >= 0:
			_swap(i)
		return true
	return false


func prompts() -> Array:
	if tabs != null and tabs.idx == 0:
		return [["ok", "Abholen"], ["alt", "Tauschen (1x/Tag)"], ["tabs", "Daily / Season"], ["back", "Zurück"]]
	return [["ok", "Abholen"], ["tabs", "Daily / Season"], ["back", "Zurück"]]


func first_focus() -> Control:
	for c in cards:
		if c.state == "ready":
			return c
	if chest_btn != null and is_instance_valid(chest_btn) and chest_btn.visible:
		return chest_btn
	return cards[0] if not cards.is_empty() else null


func _fill(keep_focus: int = -1) -> void:
	for c in body.get_children():
		c.queue_free()
	cards.clear()
	chest = null
	chest_btn = null
	_level_box()
	if tabs.idx == 0:
		_daily()
	else:
		_season()
	m.set_prompts(prompts())
	await get_tree().process_frame
	if keep_focus >= 0 and keep_focus < cards.size():
		cards[keep_focus].grab_focus()
	else:
		focus_default()


func _level_box() -> void:
	lvl_badge.set_level(Challenges.level())
	lvl_bar.frac = Challenges.frac()
	lvl_l.text = "LEVEL %d  ·  %s / %s XP" % [Challenges.level(), MenuUI.num(Challenges.xp()), MenuUI.num(Challenges.need(Challenges.level()))]


# ---------------------------------------------------------------- Daily
func _daily() -> void:
	var d := Challenges.daily()
	# Truhe oben
	var top := MenuUI.panel(22, 18)
	top.position = Vector2(92, 300)
	top.custom_minimum_size = Vector2(1180, 0)
	body.add_child(top)
	var th := MenuUI.hbox(26)
	top.add_child(th)
	var tv := MenuUI.vbox(2)
	tv.custom_minimum_size = Vector2(330, 0)
	tv.add_child(MenuUI.lbl("DAILY-TRUHE", 18, MenuUI.MUTED, "b"))
	var done := Challenges.daily_done_count()
	var opened := bool(d.get("chest", false))
	tv.add_child(MenuUI.title("%d / 5" % done, 46))
	var s := Challenges.daily_left()
	tv.add_child(MenuUI.lbl("Neue Aufgaben in %02d:%02d Std." % [s / 3600, (s % 3600) / 60], 17, MenuUI.TEXT, "s"))
	th.add_child(tv)
	chest = LevelUI.chest(520, 86)
	chest.count = done
	chest.is_ready = Challenges.chest_ready()
	chest.opened = opened
	chest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	th.add_child(chest)
	if chest.is_ready:
		chest_btn = MenuEntry.make(0, "TRUHE ÖFFNEN", "+1 Loot-Box", "box", 250, 70)
		chest_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chest_btn.pressed.connect(_open_chest)
		th.add_child(chest_btn)
	else:
		var hint := MenuUI.lbl("GEÖFFNET – morgen gibt es eine neue" if opened else "Hol alle 5 Belohnungen ab,\num die Loot-Box zu bekommen", 18, MenuUI.GOLD if opened else MenuUI.MUTED, "s")
		hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		th.add_child(hint)
	# Aufgaben
	var col := MenuUI.vbox(10)
	col.position = Vector2(92, 466)
	body.add_child(col)
	var tasks: Array = d["tasks"]
	for i in tasks.size():
		var t: Dictionary = tasks[i]
		var def: Array = Challenges.DAILY[t["id"]]
		var c := ChallengeCard.make(1180, 92)
		c.setup(str(def[1]), int(def[0]), int(t["n"]), int(def[2]), Challenges.reward_text(def[4]), _state(bool(t["done"]), bool(t["claimed"])))
		c.swap_hint = Challenges.can_swap(i)
		c.pressed.connect(_claim_daily.bind(i))
		track_focus(c)
		col.add_child(c)
		cards.append(c)
	_side_info()


func _side_info() -> void:
	var p := MenuUI.panel(22, 16)
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.offset_right = -64
	p.offset_top = 300
	p.custom_minimum_size = Vector2(500, 0)
	body.add_child(p)
	var v := MenuUI.vbox(8)
	p.add_child(v)
	v.add_child(MenuUI.lbl("SO FUNKTIONIERT'S", 18, MenuUI.ORANGE_HI, "b"))
	for line in ["Jeden Tag um 0 Uhr 5 neue Aufgaben: 2 leicht, 2 mittel, 1 schwer.",
			"Alle Rennen zählen, auch gegen Bots. Siege und Podest erst ab 3 Gegnern.",
			"Fertige Aufgaben leuchten grün: ABHOLEN drücken.",
			"Alle 5 abgeholt = Daily-Truhe mit 1 Loot-Box.",
			"Jedes Level-Up: +%d Credits, jedes 5. Level 1 Loot-Box." % Challenges.LEVELUP_CREDITS]:
		v.add_child(MenuUI.wrap(MenuUI.lbl("•  " + line, 18, MenuUI.TEXT, "s"), 456))


# ---------------------------------------------------------------- Season
func _season() -> void:
	var head := MenuUI.hbox(18)
	head.position = Vector2(96, 296)
	body.add_child(head)
	head.add_child(MenuUI.lbl(Challenges.SEASON_NAME, 20, MenuUI.GOLD, "b"))
	head.add_child(MenuUI.lbl("%d / %d abgeschlossen" % [Challenges.season_count(), Challenges.SEASON.size()], 20, MenuUI.TEXT, "b"))
	head.add_child(MenuUI.lbl("Alle 20: Titel „Alpha-Veteran“ + eigenes Banner", 18, MenuUI.MUTED, "s"))
	var sc := ScrollContainer.new()
	sc.position = Vector2(92, 340)
	sc.size = Vector2(1740, 650)
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 12)
	sc.add_child(grid)
	# fertige oben, abgeholte unten
	var ids: Array = Challenges.SEASON.keys()
	var rank := func(id: String) -> int:
		if Challenges.season_claimed(id):
			return 0
		return 2 if Challenges.season_done(id) else 1
	ids.sort_custom(func(a, b) -> bool:
		var ra: int = rank.call(a)
		var rb: int = rank.call(b)
		return ra > rb if ra != rb else str(a) < str(b))
	for id in ids:
		var def: Array = Challenges.SEASON[id]
		var c := ChallengeCard.make(850, 100)
		c.setup(str(def[0]), -1, Challenges.season_value(id), int(def[1]), Challenges.reward_text(def[3]), _state(Challenges.season_done(id), Challenges.season_claimed(id)))
		c.pressed.connect(_claim_season.bind(id, c))
		track_focus(c)
		grid.add_child(c)
		cards.append(c)


func _state(done: bool, claimed: bool) -> String:
	return "claimed" if claimed else ("ready" if done else "open")


# ---------------------------------------------------------------- Abholen
func _claim_daily(i: int) -> void:
	if _busy:
		return
	var c := cards[i]
	if c.state != "ready":
		MenuUI.sfx(self, "deny")
		return
	var out := Challenges.claim_daily(i)
	_celebrate(c, out)
	_after_claim(i)


func _claim_season(id: String, c: ChallengeCard) -> void:
	if _busy:
		return
	if c.state != "ready":
		MenuUI.sfx(self, "deny")
		return
	var out := Challenges.claim_season(id)
	_celebrate(c, out)
	_after_claim(cards.find(c))


func _after_claim(idx: int) -> void:
	_busy = true
	await get_tree().create_timer(1.1).timeout
	_busy = false
	m.refresh_top()
	if not is_visible_in_tree():
		return
	# Truhe bereit? Dann direkt den Knopf fokussieren
	if tabs.idx == 0 and Challenges.chest_ready():
		_fill()
	else:
		_fill(idx)


func _swap(i: int) -> void:
	if not Challenges.can_swap(i):
		MenuUI.sfx(self, "deny")
		m.toast("Heute schon getauscht" if bool(Challenges.daily().get("swapped", false)) else "Erledigte Aufgaben kann man nicht tauschen", MenuUI.RED)
		return
	var def: Array = Challenges.DAILY[Challenges.daily()["tasks"][i]["id"]]
	m.ask("Aufgabe tauschen?", "„%s“ wird gegen eine neue %s Aufgabe getauscht. Das geht nur 1x pro Tag." % [def[1], str(Challenges.TIERS[int(def[0])]).to_lower()], "TAUSCHEN", func() -> void:
		if Challenges.swap_daily(i):
			MenuUI.sfx(self, "whoosh")
			_fill(i)
			await get_tree().process_frame
			if i < cards.size():
				cards[i].flash())


## Handyspiel-Gefühl: Karte blitzt grün, Belohnungen steigen auf und fliegen in die Kopfzeile
func _celebrate(c: Control, out: Array) -> void:
	MenuUI.sfx(self, "buy")
	if c is ChallengeCard:
		(c as ChallengeCard).flash()
	var start := c.get_global_rect().get_center()
	for k in out.size():
		var txt := str(out[k])
		var col := MenuUI.GOLD
		if txt.contains("Box"):
			col = Color("c58bff")
		elif txt.contains("XP") or txt.contains("LEVEL"):
			col = MenuUI.ORANGE_HI
		var l := MenuUI.lbl(txt, 34, col, "b")
		l.add_theme_constant_override("outline_size", 10)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.z_index = 50
		m.overlay.add_child(l)
		l.reset_size()
		l.position = start - l.size / 2.0 + Vector2(0, -k * 44)
		l.scale = Vector2(0.4, 0.4)
		l.pivot_offset = l.size / 2.0
		var goal := Vector2(1500, 40) if not txt.contains("Box") else Vector2(1330, 40)
		var tw := l.create_tween()
		tw.tween_interval(0.08 * k)
		tw.tween_property(l, "scale", Vector2(1.15, 1.15), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "position:y", l.position.y - 50, 0.35)
		tw.tween_property(l, "position", goal, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(l, "scale", Vector2(0.4, 0.4), 0.45)
		tw.parallel().tween_property(l, "modulate:a", 0.2, 0.45)
		tw.tween_callback(l.queue_free)
	for j in 14:
		var dot := ColorRect.new()
		dot.color = MenuUI.GOLD if j % 2 == 0 else MenuUI.GREEN
		dot.size = Vector2(8, 8)
		dot.z_index = 49
		dot.position = start
		m.overlay.add_child(dot)
		var a := j * TAU / 14.0
		var tw2 := dot.create_tween()
		tw2.tween_property(dot, "position", start + Vector2(cos(a), sin(a)) * randf_range(80, 160), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw2.parallel().tween_property(dot, "modulate:a", 0.0, 0.5)
		tw2.tween_callback(dot.queue_free)


## Daily-Truhe öffnen: große Loot-Box-Karte dreht sich in der Mitte auf
func _open_chest() -> void:
	if _busy or not Challenges.chest_ready():
		return
	_busy = true
	var out := Challenges.claim_chest()
	MenuUI.sfx(self, "buy")
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.z_index = 40
	m.overlay.add_child(dim)
	var card := HudUI.RewardCard.new()
	card.kind = "box"
	card.col = Color("b35bff")
	card.head = "DAILY-TRUHE"
	card.value = "+1"
	card.caption = "Loot-Box · im Shop öffnen"
	card.size = Vector2(340, 470)
	card.position = Vector2(960 - 170, 540 - 235)
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2.ZERO
	card.z_index = 41
	m.overlay.add_child(card)
	var tw := card.create_tween()
	tw.tween_property(dim, "color:a", 0.6, 0.25)
	tw.tween_property(card, "scale", Vector2(1, 1), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.25)
	tw.tween_property(card, "scale:x", 0.0, 0.15)
	tw.tween_callback(func() -> void:
		card.open = 1.0
		MenuUI.sfx(self, "ok"))
	tw.tween_property(card, "scale:x", 1.0, 0.18)
	tw.tween_interval(1.3)
	tw.tween_property(card, "position", Vector2(1330, 20), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(card, "scale", Vector2(0.1, 0.1), 0.45)
	tw.parallel().tween_property(dim, "color:a", 0.0, 0.45)
	tw.tween_callback(func() -> void:
		card.queue_free()
		dim.queue_free()
		_busy = false
		m.refresh_top()
		if out.size() > 1:
			m.toast(" · ".join(out.slice(1)), MenuUI.GOLD)
		if is_visible_in_tree():
			_fill())
