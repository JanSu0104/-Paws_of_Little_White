extends Node

const OUT_DIR := "/tmp/xiaobai_font"
const FONT_PATH := "res://assets/fonts/fusion_pixel_12px_zh_hans.woff2"
const TEXT := "对一只被遗弃的猫来说，\n活着本身就是了不起的成就。"
const TEXT1 := "对一只被遗弃的猫来说"
const SIZES := [12, 24, 28, 32, 36, 40, 48, 52, 60]
const HINTINGS := {0: "none", 1: "light", 2: "normal", 3: "full"}
const VIEWPORT_SIZE := Vector2i(520, 200)
const DESIGN_PX := 12


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var base: FontFile = load(FONT_PATH)
	if base == null:
		print("PROBE FAIL font did not load")
		get_tree().quit(1)
		return
	print("PROBE shipped_raster aa=%s hinting=%s subpixel=%s bitmaps_disabled=%s" % [
		base.antialiasing, base.hinting, base.subpixel_positioning, base.disable_embedded_bitmaps,
	])
	for hint in HINTINGS.keys():
		var font: FontFile = _font_with_hint(base, hint)
		for size in SIZES:
			var img: Image = await _render(font, size, TEXT)
			if img == null:
				print("PROBE FAIL size=%s hint=%s" % [size, HINTINGS[hint]])
				continue
			img.save_png("%s/hint%d_%d.png" % [OUT_DIR, hint, size])
			print("PROBE hint=%-6s size=%2d %s" % [HINTINGS[hint], size, _fmt(_measure(img))])
		await _faithfulness(base, hint)
	print("PROBE DONE shots=%s" % OUT_DIR)
	get_tree().quit(0)


func _font_with_hint(base: FontFile, hint: int) -> FontFile:
	var font: FontFile = base.duplicate() as FontFile
	font.hinting = hint
	font.disable_embedded_bitmaps = false
	return font


## A size on the font's own design grid must reproduce the 12px raster pixel-for-pixel when
## nearest-upscaled. Anything else means the outline rasterizer is redrawing the glyph at a
## size the designer never drew, and stems get re-rounded per stroke.
func _faithfulness(base: FontFile, hint: int) -> void:
	var font: FontFile = _font_with_hint(base, hint)
	var small: Image = await _render(font, DESIGN_PX, TEXT1)
	if small == null:
		return
	for size in SIZES:
		if size % DESIGN_PX != 0 or size == DESIGN_PX:
			continue
		var big: Image = await _render(font, size, TEXT1)
		if big != null:
			var k: int = size / DESIGN_PX
			print("PROBE faithful hint=%-6s size=%d vs_12x%d mismatch=%.1f%%" % [
				HINTINGS[hint], size, k, _mismatch_upscaled(_crop(small), _crop(big), k),
			])
			big.free()
	small.free()


func _render(font: Font, size: int, text: String) -> Image:
	var vp := SubViewport.new()
	vp.size = VIEWPORT_SIZE
	vp.transparent_bg = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var lbl := Label.new()
	lbl.position = Vector2(4, 4)
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	lbl.text = text
	vp.add_child(lbl)
	var img: Image = null
	for _i in range(12):
		await get_tree().process_frame
		img = vp.get_texture().get_image()
		if img != null and _has_ink(img):
			break
	if img != null:
		img.convert(Image.FORMAT_RGBA8)
	vp.remove_child(lbl)
	lbl.free()
	remove_child(vp)
	vp.free()
	return img


func _has_ink(img: Image) -> bool:
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			if img.get_pixelv(Vector2i(x, y)).a > 0.5:
				return true
	return false


func _crop(img: Image) -> Image:
	var out := img.duplicate() as Image
	var first := Vector2i(-1, -1)
	var last := Vector2i(-1, -1)
	for y in range(out.get_height()):
		for x in range(out.get_width()):
			if out.get_pixelv(Vector2i(x, y)).a > 0.5:
				if first.x < 0:
					first = Vector2i(x, y)
				last = Vector2i(x, y)
	if first.x < 0:
		return out
	out.set_region(Rect2i(first.x, first.y, last.x - first.x + 1, last.y - first.y + 1))
	return out


func _measure(img: Image) -> Dictionary:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var ink := 0
	var soft := 0
	var runs := {}
	var first := Vector2i(-1, -1)
	var last := Vector2i(-1, -1)
	for y in range(h):
		var run := 0
		for x in range(w):
			var a: float = img.get_pixelv(Vector2i(x, y)).a
			if a > 0.02 and a < 0.98:
				soft += 1
			if a > 0.5:
				ink += 1
				run += 1
				if first.x < 0:
					first = Vector2i(x, y)
				last = Vector2i(x, y)
			else:
				if run > 0:
					_bump(runs, run)
					run = 0
		if run > 0:
			_bump(runs, run)
	return {"ink": ink, "soft": soft, "runs": runs, "box": Vector2i(last.x - first.x + 1, last.y - first.y + 1)}


func _bump(runs: Dictionary, n: int) -> void:
	var key: int = n if n < 7 else 7
	runs[key] = int(runs.get(key, 0)) + 1


func _fmt(m: Dictionary) -> String:
	var runs: Dictionary = m["runs"]
	var total := 0
	for k in runs.keys():
		total += int(runs[k])
	var parts: Array[String] = []
	for k in range(1, 8):
		var n: int = int(runs.get(k, 0))
		if n > 0:
			parts.append("%dpx:%.0f%%" % [k, 100.0 * float(n) / float(max(1, total))])
	var box: Vector2i = m["box"]
	return "ink=%d soft=%.1f%% strokes[%s] box=%dx%d" % [
		int(m["ink"]),
		100.0 * float(m["soft"]) / float(max(1, int(m["ink"]) + int(m["soft"]))),
		" ".join(parts),
		box.x, box.y,
	]


func _mismatch_upscaled(small: Image, big: Image, k: int) -> float:
	var w: int = mini(small.get_width() * k, big.get_width())
	var h: int = mini(small.get_height() * k, big.get_height())
	var diff := 0
	for y in range(h):
		for x in range(w):
			var a: float = small.get_pixelv(Vector2i(int(x / k), int(y / k))).a
			var b: float = big.get_pixelv(Vector2i(x, y)).a
			if (a > 0.5) != (b > 0.5):
				diff += 1
	return 100.0 * float(diff) / float(max(1, w * h))
