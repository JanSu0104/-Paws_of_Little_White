extends Node

## 站位验收工具（常驻，不进导出包）：把 24 个 cat 场景按各自背景 + cat_rect() 的站位
## 拍成一张联系表，每格左上角烘进「场景号 · stage/depth · pose · offset」，作者逐格判站位用。
## 改完 data/scenes 里的 stage / depth / offset 重跑一次即可，图覆盖自己。
##
##   Godot --path . --windowed res://tools/stage_sheet.tscn

const OUT := "res://docs/review/v2.9/stage_sheet.png"
const CELL := Vector2i(480, 270)
const COLS := 4
const SETTLE_FRAMES := 26

var ids: Array = []


func _ready() -> void:
	var stage := Node.new()
	stage.name = "SheetStage"
	get_tree().root.add_child.call_deferred(stage)
	await get_tree().process_frame
	get_tree().current_scene = stage
	await get_tree().process_frame

	var data: Dictionary = GameManager.scenes_data
	for id in data.keys():
		if data[id].get("cam") == "cat":
			ids.append(String(id))
	ids.sort()

	var rows := int(ceil(ids.size() / float(COLS)))
	var sheet := Image.create(COLS * CELL.x, rows * CELL.y, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.05, 0.04, 0.07))

	for i in ids.size():
		var id: String = ids[i]
		var entry: Dictionary = data[id]
		get_tree().change_scene_to_file("res://scenes/act%d/%s.tscn" % [int(entry.get("act", 1)), id])
		for _f in SETTLE_FRAMES:
			await get_tree().process_frame
		var scene := get_tree().current_scene
		var label := Label.new()
		label.text = "%s  %s/%s  %s" % [id, entry.get("stage"), entry.get("depth"), entry.get("pose")]
		if entry.has("offset"):
			label.text += "  off%s" % str(entry.get("offset"))
		label.add_theme_font_size_override("font_size", 24)
		label.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
		label.add_theme_color_override("font_outline_color", Color(0.07, 0.06, 0.16))
		label.add_theme_constant_override("outline_size", 8)
		label.position = Vector2(16, 12)
		scene.add_child(label)
		for _f in 3:
			await get_tree().process_frame

		var image: Image = get_tree().root.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.resize(CELL.x, CELL.y, Image.INTERPOLATE_NEAREST)
		sheet.blit_rect(image, Rect2i(0, 0, CELL.x, CELL.y),
			Vector2i((i % COLS) * CELL.x, int(i / COLS) * CELL.y))
		print("CELL %02d %s %s/%s %s" % [i, id, entry.get("stage"), entry.get("depth"), entry.get("pose")])

	var err: int = sheet.save_png(OUT)
	print("SHEET cells=%d save err=%d size=%dx%d -> %s" % [
		ids.size(), err, sheet.get_width(), sheet.get_height(), OUT])
	get_tree().quit(0 if err == OK else 1)
