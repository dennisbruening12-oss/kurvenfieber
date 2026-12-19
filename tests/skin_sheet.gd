extends Node
## Kontaktbogen aller Lack-Skins (Test): godot --path . res://tests/skin_sheet.tscn -- --from=N --count=M --out=/tmp/x.png
var th: Thumbs

func _ready() -> void:
	var from := 0
	var count := 40
	var out := "/tmp/skins.png"
	var kind := "lack"
	var veh := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="): from = int(a.split("=")[1])
		elif a.begins_with("--count="): count = int(a.split("=")[1])
		elif a.begins_with("--out="): out = a.split("=")[1]
		elif a.begins_with("--kind="): kind = a.split("=")[1]
		elif a.begins_with("--veh="): veh = int(a.split("=")[1])
	th = Thumbs.new()
	add_child(th)
	var ids: Array = []
	for id in Skins.LIST:
		if Skins.LIST[id]["kind"] == kind:
			ids.append(id)
	ids = ids.slice(from, from + count)
	var cols := 8
	var tw := 384
	var thh := 256
	var sheet := Image.create(cols * tw, ceili(ids.size() / float(cols)) * (thh + 24), false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.08, 0.09, 0.11))
	var i := 0
	for id in ids:
		var skin := {"lack": "lack_gelb", "reifen": "reifen_standard", "spur": "spur_standard"}
		skin[kind] = id
		var done := [null]
		th.request(veh, skin, func(t: Texture2D) -> void: done[0] = t)
		while done[0] == null:
			await get_tree().process_frame
		var img: Image = (done[0] as Texture2D).get_image()
		img.convert(Image.FORMAT_RGBA8)
		sheet.blend_rect(img, Rect2i(0, 0, tw, thh), Vector2i((i % cols) * tw, (i / cols) * (thh + 24)))
		print("SHEET ", i, " ", id)
		i += 1
	sheet.save_png(out)
	get_tree().quit()
