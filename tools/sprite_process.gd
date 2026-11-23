extends SceneTree

# AI 生成的 1024 大图 → 真正的像素素材管线。
# 1) 自动探测像素块间距  2) 块内众数降采样并顺带量化配色  3) 抠掉背景色
# 4) 整数倍放大 + 统一锚点，落到方形画布（基准 128×128，旧版 64×64）  5) 输出单帧 / 图集 / 放大预览
#
# 用法:
#   Godot --headless --path . --script res://tools/sprite_process.gd -- \
#         <输出目录> <逻辑画布边长> <源图1> <源图2> ...
#   源文件名决定输出名：xb_front_XXXX.png -> xiaobai_front.png

const BUCKET_STEP := 24
const BG_TOLERANCE := 40
const CANDIDATE_PITCHES := [16, 32, 24, 48, 64]
# 脚底基线按画布比例给：64 画布是第 61 行，128 画布就是第 122 行。所有朝向共用同一条线，
# 接进场景时角色才站在同一片地上，而不是各自按图高对齐。
const BASELINE_RATIO := 61.0 / 64.0
# 一个源图像素最多放大成一个美术模块（画布的 1/16）：64 画布上限 4 倍，128 画布上限 8 倍。
const MODULE_DIVISOR := 16

# 项目统一色板：所有角色素材吸附到这 9 色，保证多朝向、多帧之间不出现色差。
const PALETTE := [
	"12102A",  # 描边 / 瞳孔上缘
	"F6F4F2",  # 身体白
	"D8DCE6",  # 浅阴影
	"B4BACB",  # 深阴影
	"F0BDBD",  # 内耳粉
	"E88FB4",  # 鼻头 / 嘴粉
	"4A5478",  # 蓝眼
	"E0A24B",  # 琥珀眼
	"8890A8",  # 胡须 / 中灰
]

var out_dir := "res://assets/sprites/xiaobai"
var canvas := 128
var baseline_row := 122
var sources: PackedStringArray = []

func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		print("usage: --script res://tools/sprite_process.gd -- <out_dir> <canvas> <src...>")
		quit(1)
		return
	out_dir = args[0]
	canvas = int(args[1])
	baseline_row = int(round(canvas * BASELINE_RATIO))
	for i in range(2, args.size()):
		sources.append(args[i])
	DirAccess.make_dir_recursive_absolute(out_dir)

	var frames := {}
	var chosen_pitch := 0
	for src in sources:
		var name := _out_name(src)
		var res := _build_sprite(src)
		if res.is_empty():
			print("FAIL " + src)
			quit(1)
			return
		frames[name] = res["image"]
		chosen_pitch = maxi(chosen_pitch, res["pitch"])
		print("%s: pitch=%d logical=%dx%d bbox=%s colors=%d opaque=%d" % [
			name, res["pitch"], res["logical"].x, res["logical"].y,
			str(res["bbox"]), res["colors"], res["opaque"],
		])

	var names := frames.keys()
	names.sort()
	for name in names:
		var path: String = out_dir + "/" + str(name) + ".png"
		var err: int = frames[name].save_png(path)
		print("save %s -> %s" % [path, "ok" if err == OK else str(err)])

	_write_sheet(names, frames)
	_write_preview(names, frames)
	print("pitch_used=%d canvas=%d" % [chosen_pitch, canvas])
	quit(0)

func _out_name(src: String) -> String:
	var parts := src.get_file().get_basename().split("_")
	var keep := []
	for p in parts:
		if p.is_empty() or _has_digit(p):
			continue
		if p.to_lower() in ["xb", "xiaobai", "cat"]:
			continue
		keep.append(p.to_lower())
	if keep.is_empty():
		keep.append("front")
	return "xiaobai_" + "_".join(keep)

func _has_digit(s: String) -> bool:
	for i in s.length():
		if s[ i ].is_valid_int():
			return true
	return false

func _build_sprite(src: String) -> Dictionary:
	var img := Image.load_from_file(src)
	if img == null:
		return {}
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()

	var stats := _bucket_stats(img, w, h)
	var pitch := _detect_pitch(img, w, h, stats)
	var logical := _downsample(img, w, h, pitch, stats)
	var lw := logical.get_width()
	var lh := logical.get_height()

	var bg_hex := logical.get_pixel(0, 0).to_html(false).to_upper()
	var bg := _from_hex(bg_hex)
	var bbox := _key_and_bounds(logical, bg)
	if bbox.size.x <= 0.0 or bbox.size.y <= 0.0:
		return {}
	_snap_palette(logical)
	bbox = _bounds(logical)

	var bbox_w := int(bbox.size.x)
	var bbox_h := int(bbox.size.y)
	var scale := clampi(int(floor(float(canvas - 4) / float(maxi(bbox_w, bbox_h)))), 1, maxi(1, canvas / MODULE_DIVISOR))
	var art := _upscale(logical, bbox, scale)
	var placed := _anchor(art, bbox.size * scale)

	return {
		"image": placed,
		"pitch": pitch,
		"logical": Vector2i(lw, lh),
		"bbox": bbox,
		"scale": scale,
		"colors": _color_count(placed),
		"opaque": _opaque_count(placed),
	}

func _bucket_stats(img: Image, w: int, h: int) -> Dictionary:
	var sums := {}
	var data := img.get_data()
	for i in range(w * h):
		var r8 := data[i * 4]
		var g8 := data[i * 4 + 1]
		var b8 := data[i * 4 + 2]
		var key := _bkey(r8, g8, b8)
		var acc: Array = sums.get(key, [0, 0, 0, 0])
		acc[0] += r8
		acc[1] += g8
		acc[2] += b8
		acc[3] += 1
		sums[key] = acc
	var avg := {}
	for key in sums:
		var acc: Array = sums[key]
		avg[key] = [
			int(round(acc[0] / acc[3])),
			int(round(acc[1] / acc[3])),
			int(round(acc[2] / acc[3])),
		]
	return {"sums": sums, "avg": avg}

func _bkey(r8: int, g8: int, b8: int) -> String:
	return "%d,%d,%d" % [
		mini(255, int(round(float(r8) / BUCKET_STEP)) * BUCKET_STEP),
		mini(255, int(round(float(g8) / BUCKET_STEP)) * BUCKET_STEP),
		mini(255, int(round(float(b8) / BUCKET_STEP)) * BUCKET_STEP),
	]

func _detect_pitch(img: Image, w: int, h: int, stats: Dictionary) -> int:
	var data := img.get_data()
	var best := 16
	var best_score := -1.0
	for pi in CANDIDATE_PITCHES.size():
		var pitch: int = CANDIDATE_PITCHES[pi]
		if w % pitch != 0 or h % pitch != 0:
			continue
		var bw := int(w / pitch)
		var bh := int(h / pitch)
		var hit := 0
		var total := 0
		for byi in range(0, bh, 3):
			for bxi in range(0, bw, 3):
				var bx := bxi * pitch
				var by := byi * pitch
				var counts := {}
				var mode_key := ""
				var mode_n := 0
				for yy in range(by, by + pitch):
					var row := yy * w
					for xx in range(bx, bx + pitch):
						var i := (row + xx) * 4
						var key := _bkey(data[i], data[i + 1], data[i + 2])
						var n := int(counts.get(key, 0)) + 1
						counts[key] = n
						if n > mode_n:
							mode_n = n
							mode_key = key
				total += 1
				if mode_n >= pitch * pitch - 2:
					hit += 1
		var score := float(hit) / float(maxi(total, 1))
		print("    pitch %d -> flat %.3f" % [pitch, score])
		if score > best_score:
			best_score = score
			best = pitch
	return best

func _downsample(img: Image, w: int, h: int, pitch: int, stats: Dictionary) -> Image:
	var lw := int(w / pitch)
	var lh := int(h / pitch)
	var out := Image.create(lw, lh, false, Image.FORMAT_RGBA8)
	var data := img.get_data()
	var avg: Dictionary = stats["avg"]
	for by in lh:
		for bx in lw:
			var counts := {}
			var mode_key := ""
			var mode_n := 0
			for yy in range(by * pitch, (by + 1) * pitch):
				var row := yy * w
				for xx in range(bx * pitch, (bx + 1) * pitch):
					var i := (row + xx) * 4
					var key := _bkey(data[i], data[i + 1], data[i + 2])
					var n := int(counts.get(key, 0)) + 1
					counts[key] = n
					if n > mode_n:
						mode_n = n
						mode_key = key
			var c: Array = avg[mode_key]
			out.set_pixel(bx, by, Color8(c[0], c[1], c[2], 255))
	return out

func _key_and_bounds(logical: Image, bg: Color) -> Rect2:
	var min_x := logical.get_width()
	var min_y := logical.get_height()
	var max_x := -1
	var max_y := -1
	for y in logical.get_height():
		for x in logical.get_width():
			var c := logical.get_pixel(x, y)
			if _close(c, bg):
				logical.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			min_x = mini(min_x, x)
			min_y = mini(min_y, y)
			max_x = maxi(max_x, x)
			max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2()
	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x + 1, max_y - min_y + 1))

func _bounds(img: Image) -> Rect2:
	var min_x := img.get_width()
	var min_y := img.get_height()
	var max_x := -1
	var max_y := -1
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a < 0.5:
				continue
			min_x = mini(min_x, x)
			min_y = mini(min_y, y)
			max_x = maxi(max_x, x)
			max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2()
	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x + 1, max_y - min_y + 1))

func _snap_palette(logical: Image) -> void:
	var cols := []
	for hex in PALETTE:
		cols.append(_from_hex(hex))
	for y in logical.get_height():
		for x in logical.get_width():
			var c := logical.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var best: Color = cols[0]
			var best_d := 1.0e10
			for p in cols:
				var d: float = (c.r - p.r) * (c.r - p.r) + (c.g - p.g) * (c.g - p.g) + (c.b - p.b) * (c.b - p.b)
				if d < best_d:
					best_d = d
					best = p
			logical.set_pixel(x, y, Color(best.r, best.g, best.b, 1.0))

func _close(c: Color, bg: Color) -> bool:
	return absi(int(c.r * 255) - int(bg.r * 255)) <= BG_TOLERANCE \
		and absi(int(c.g * 255) - int(bg.g * 255)) <= BG_TOLERANCE \
		and absi(int(c.b * 255) - int(bg.b * 255)) <= BG_TOLERANCE

func _upscale(logical: Image, bbox: Rect2, scale: int) -> Image:
	var bw := int(bbox.size.x)
	var bh := int(bbox.size.y)
	var bx := int(bbox.position.x)
	var by := int(bbox.position.y)
	var out := Image.create(bw * scale, bh * scale, false, Image.FORMAT_RGBA8)
	for y in bh:
		for x in bw:
			var c := logical.get_pixel(bx + x, by + y)
			for sy in scale:
				for sx in scale:
					out.set_pixel(x * scale + sx, y * scale + sy, c)
	return out

func _anchor(art: Image, size: Vector2) -> Image:
	var out := Image.create(canvas, canvas, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	var sx := int(size.x)
	var sy := int(size.y)
	var ox := int((canvas - sx) / 2.0)
	var oy := baseline_row - sy + 1
	out.blit_rect(art, Rect2i(Vector2i.ZERO, Vector2i(sx, sy)), Vector2i(ox, oy))
	return out

func _color_count(img: Image) -> int:
	var set := {}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			set[c.to_html(false).to_upper()] = true
	return set.size()

func _opaque_count(img: Image) -> int:
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a >= 0.5:
				n += 1
	return n

func _write_sheet(names: Array, frames: Dictionary) -> void:
	var sheet := Image.create(canvas * names.size(), canvas, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0, 0, 0, 0))
	for i in names.size():
		sheet.blit_rect(frames[names[i]], Rect2i(Vector2i.ZERO, Vector2i(canvas, canvas)), Vector2i(canvas * i, 0))
	var path := out_dir + "/xiaobai_sheet.png"
	print("save %s -> %s" % [path, "ok" if sheet.save_png(path) == OK else "fail"])

func _write_preview(names: Array, frames: Dictionary) -> void:
	# 审阅图按 384px 一格给，倍率随画布走：64 画布是 6 倍，128 画布是 3 倍，肉眼看到的块一样大。
	var zoom := maxi(1, 384 / canvas)
	var cell := canvas * zoom
	var pad := zoom
	var sheet := Image.create(names.size() * cell + (names.size() + 1) * pad, cell + pad * 2, false, Image.FORMAT_RGBA8)
	for y in sheet.get_height():
		for x in sheet.get_width():
			var dark := ((int(x / (zoom * 4)) + int(y / (zoom * 4))) % 2) == 0
			sheet.set_pixel(x, y, Color8(40, 38, 44, 255) if dark else Color8(58, 55, 62, 255))
	for i in names.size():
		var big := _upscale_rect(frames[names[i]], Rect2i(Vector2i.ZERO, Vector2i(canvas, canvas)), zoom)
		sheet.blit_rect(big, Rect2i(Vector2i.ZERO, big.get_size()), Vector2i(pad + i * (cell + pad), pad))
	# The preview is for human review, not a game asset, so it goes into a .gdignore'd
	# subfolder: the importer never sees it and export_filter="all_resources" can't pack it.
	var preview_dir := out_dir + "/preview"
	DirAccess.make_dir_recursive_absolute(preview_dir)
	var ignore := FileAccess.open(preview_dir + "/.gdignore", FileAccess.WRITE)
	if ignore != null:
		ignore.store_string("%d 倍放大审阅图，不是游戏素材。这个空文件让 Godot 导入器不要把它打进 pck。\n" % zoom)
	var path := preview_dir + "/preview_%dx.png" % zoom
	print("save %s -> %s" % [path, "ok" if sheet.save_png(path) == OK else "fail"])

func _upscale_rect(img: Image, rect: Rect2i, scale: int) -> Image:
	var out := Image.create(rect.size.x * scale, rect.size.y * scale, false, Image.FORMAT_RGBA8)
	for y in rect.size.y:
		for x in rect.size.x:
			var c := img.get_pixel(rect.position.x + x, rect.position.y + y)
			for sy in scale:
				for sx in scale:
					out.set_pixel(x * scale + sx, y * scale + sy, c)
	return out

func _from_hex(hex: String) -> Color:
	return Color.from_string("#" + hex, Color(0, 0, 0, 0))
