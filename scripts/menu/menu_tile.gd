class_name MenuTile
extends Button
## Kachel für Raster (Shop, Skins, Modi, Fahrzeuge): Bild oder Symbol, Titel, Untertitel,
## Abzeichen, Akzentleiste unten. Fokus: hebt sich an, leuchtet in der Akzentfarbe.

var accent := MenuUI.ORANGE
var clip: Panel
var img: TextureRect
var shade: TextureRect
var glyph: MenuGlyph
var title_l: Label
var sub_l: Label
var badge_box: HBoxContainer
var content: Control      # freie Fläche über dem Bild (z. B. Personen-Symbole)
var frame: Panel
var bar: ColorRect
var fx: ColorRect          # Glanz + Leuchten (ui_tile_fx)
var fx_mat: ShaderMaterial
var live: CrateView        # lebendige 3D-Kiste (Shop)
var locked := false
var radius := 16
var _f := 0.0
var lift := 1.05


static func make(sz: Vector2, ttl: String, sub: String = "", ac: Color = MenuUI.ORANGE) -> MenuTile:
	var t := MenuTile.new()
	t.accent = ac
	t.custom_minimum_size = sz
	t.size = sz
	t._build(ttl, sub)
	return t


func _build(ttl: String, sub: String) -> void:
	focus_mode = Control.FOCUS_ALL
	MenuUI.flat_button(self)
	var glow := MenuUI.box(Color(0, 0, 0, 0), radius, 0, Color.TRANSPARENT, 0)
	glow.shadow_color = Color(accent, 0.55)
	glow.shadow_size = 26
	add_theme_stylebox_override("focus", glow)
	clip = Panel.new()
	clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	clip.add_theme_stylebox_override("panel", MenuUI.box(Color(0.06, 0.08, 0.12, 0.92), radius, 0, Color.TRANSPARENT, 0))
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)
	img = MenuUI.tex_rect(null)
	img.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.add_child(img)
	shade = MenuUI.grad_rect(Color(0, 0, 0, 0.0), Color(0.01, 0.02, 0.04, 0.88))
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.anchor_top = 0.35
	clip.add_child(shade)
	fx = ColorRect.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_mat = ShaderMaterial.new()
	fx_mat.shader = preload("res://shaders/ui_tile_fx.gdshader")
	fx_mat.set_shader_parameter("accent", accent)
	fx_mat.set_shader_parameter("phase", randf() * 4.5)
	fx.material = fx_mat
	clip.add_child(fx)
	bar = ColorRect.new()
	bar.color = accent
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -5
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(bar)
	content = Control.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	var tv := MenuUI.vbox(0)
	tv.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tv.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tv.offset_left = 18
	tv.offset_right = -14
	tv.offset_bottom = -14
	add_child(tv)
	title_l = MenuUI.lbl(ttl, 28 if size.x >= 240 else 22, MenuUI.TEXT, "b")
	title_l.clip_text = true
	title_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tv.add_child(title_l)
	sub_l = MenuUI.lbl(sub, 18, MenuUI.MUTED, "m")
	sub_l.clip_text = true
	sub_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub_l.visible = sub != ""
	tv.add_child(sub_l)
	badge_box = MenuUI.hbox(6)
	badge_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge_box.offset_right = -12
	badge_box.offset_top = 12
	badge_box.offset_left = -12
	add_child(badge_box)
	frame = Panel.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fs := MenuUI.box(Color(0, 0, 0, 0), radius, 3, accent, 0)
	frame.add_theme_stylebox_override("panel", fs)
	frame.modulate.a = 0.0
	add_child(frame)
	var idle := Panel.new()
	idle.set_anchors_preset(Control.PRESET_FULL_RECT)
	idle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	idle.add_theme_stylebox_override("panel", MenuUI.box(Color(0, 0, 0, 0), radius, 1, Color(1, 1, 1, 0.1), 0))
	add_child(idle)
	move_child(idle, frame.get_index())
	focus_entered.connect(_on_focus.bind(true))
	focus_exited.connect(_on_focus.bind(false))
	mouse_entered.connect(func() -> void:
		if not has_focus():
			grab_focus())
	resized.connect(func() -> void: pivot_offset = size * 0.5)


func set_image(t: Texture2D, cover: bool = true) -> MenuTile:
	img.texture = t
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return self


## großes Symbol in der oberen Kachelhälfte
func set_glyph(kind: String, col: Color = Color.WHITE, frac: float = 0.42) -> MenuTile:
	if glyph != null:
		glyph.queue_free()
	var s := minf(size.x, size.y) * frac
	glyph = MenuGlyph.make(kind, s, col)
	glyph.position = Vector2(size.x * 0.5 - s * 0.5, size.y * 0.38 - s * 0.5)
	content.add_child(glyph)
	return self


## 3D-Kiste statt Symbol (kind: box | bundle)
func set_crate(kind: String, col: Color) -> MenuTile:
	if live != null:
		live.queue_free()
	var h := size.y * 0.8
	live = CrateView.make(Vector2(size.x, h), kind, col)
	live.position = Vector2(0, -size.y * 0.04)
	clip.add_child(live)
	clip.move_child(live, shade.get_index())
	return self


func add_badge(txt: String, col: Color, dark: bool = true) -> MenuTile:
	badge_box.add_child(MenuUI.badge(txt, col, dark))
	return self


func set_bg(c: Color) -> MenuTile:
	clip.add_theme_stylebox_override("panel", MenuUI.box(c, radius, 0, Color.TRANSPARENT, 0))
	return self


func set_locked(v: bool) -> MenuTile:
	locked = v
	img.modulate = Color(0.45, 0.45, 0.5) if v else Color.WHITE
	if v:
		var lk := MenuGlyph.make("lock", 34, Color(1, 1, 1, 0.85))
		lk.position = Vector2(14, 12)
		if size.y < 150.0:
			# flache Kachel: Schloss rechts statt über dem Titel
			if glyph != null:
				glyph.visible = false
			lk.position = Vector2(size.x - 56, size.y * 0.5 - 17)
		content.add_child(lk)
	return self


## Schräges Band über der Kachel, z. B. "STARTET NACH DER CLOSED ALPHA"
func set_soon(txt: String, col: Color = MenuUI.GOLD) -> MenuTile:
	img.modulate = Color(0.42, 0.42, 0.48)
	if glyph != null:
		glyph.modulate.a = 0.45
	var band := PanelContainer.new()
	band.add_theme_stylebox_override("panel", MenuUI.box(Color(0.04, 0.05, 0.08, 0.88), 0, 2, Color(col, 0.9), 0))
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := MenuUI.lbl(txt, 22, col, "b")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	band.add_child(l)
	band.custom_minimum_size = Vector2(size.x * 1.5, 50)
	band.size = band.custom_minimum_size
	band.position = Vector2(-size.x * 0.25, size.y * 0.6)
	band.pivot_offset = band.size * 0.5
	band.rotation = deg_to_rad(-8)
	clip.add_child(band)
	return self


func set_accent(c: Color) -> void:
	accent = c
	fx_mat.set_shader_parameter("accent", c)
	bar.color = c
	(frame.get_theme_stylebox("panel") as StyleBoxFlat).border_color = c
	var glow: StyleBoxFlat = get_theme_stylebox("focus")
	glow.shadow_color = Color(c, 0.55)


func _on_focus(on: bool) -> void:
	z_index = 2 if on else 0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2.ONE * (lift if on else 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(frame, "modulate:a", 1.0 if on else 0.0, 0.14)
	tw.tween_property(img, "scale", Vector2.ONE * (1.06 if on else 1.0), 0.6).set_trans(Tween.TRANS_SINE)
	img.pivot_offset = size * 0.5
	tw.tween_method(func(v: float) -> void: fx_mat.set_shader_parameter("focus", v), 0.0 if on else 1.0, 1.0 if on else 0.0, 0.2)
	if live != null:
		live.set_focused(on)
	if on:
		MenuUI.sfx(self, "move")
