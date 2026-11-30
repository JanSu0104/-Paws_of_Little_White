extends SceneTree

# AI 生成的 1024 大图 → 真正的像素素材管线。
# 1) 自动探测像素块间距  2) 块内众数降采样并顺带量化配色  3) 抠掉背景色
# 4) 整数倍放大 + 统一锚点，落到方形画布（基准 128×128，旧版 64×64）  5) 输出单帧 / 图集 / 放大预览
#
# 三种 kind 共用同一套降采样，色板与收尾各走各的：
#   sprite  角色朝向帧：吸固定 9 色角色板，脚底对齐基线，输出图集（原行为，默认）
#   icon    道具 / 地点 / 人物图标：吸固定 18 色（9 角色 + 9 环境），水平垂直都居中，不输出图集
#   bg      满幅背景：**不共用固定板**——每张从自己的源图派生 16 色（中位切分），只量化不改色：
#           不抬暗部、不改色相，颜色就是作者出的那张图（作者 2026-11-29 定的规则）。
#           按 BG_BLOCK 降采样再整数放大回目标尺寸；对白可读性交给模板文字的描边，
#           图上不再烧任何文字带（作者 2026-11-29：「文字对话框的背景要纯透明」）。
#
# 用法:
#   Godot --headless --path . --script res://tools/sprite_process.gd -- \
#         <输出目录> <画布：边长 或 WxH> <sprite|icon|bg> [block=NN] <源图1> <源图2> ...
#   源文件名决定输出名：xb_front_XXXX.png -> xiaobai_front.png
#   色板：sprite=9 色角色板，icon=18 色，bg=每图派生（BG_COLORS=16），不给命令行留口子：
#   「小白和多朝向零色差」「角色板不跟着背景膨胀」都靠这一点保证。
#   要加新色：角色/图标先改 docs/美术风格规范.md §二 那两张表，再改下面的常量；
#   背景没有固定表，颜色由源图决定——要多一种颜色就重出源图，不是改管线。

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

# 环境扩色 9 色。前 5 色作者 2026-11-24 看图批准，后 4 色 2026-11-25 为「去阴暗」补进来。
# 现在**只给 icon 用**：背景 v2.8 起每张从源图派生 16 色，不再吸附固定表（作者 2026-11-29：
# 「让管线只做量化、不做改色」）。9 色角色板撑不起墙面、木头、植物与暖光；2026-11-30 为火腿肠补进第 10 色（B4553F）。
const PALETTE_ENV := [
	"3A3550",  # 夜色墙面（比描边亮、比中灰暗）
	"EDDCC8",  # 米色墙面 / 纸（原辅助色，进本体）
	"A8763F",  # 纸箱 / 木头
	"5E7A5A",  # 植物 / 苔
	"F2D9A0",  # 窗光 / 灯光
	"2E2C46",  # 深夜蓝紫：大面积暗部，替描边接住夜
	"35566B",  # 暗青：雨夜金属、玻璃与冷光阴影
	"6B4630",  # 深棕：湿木头、夜里的纸箱
	"7A4A63",  # 暗紫红：黄昏砖墙、霓虹余晖
	"B4553F",  # 火腿肠红棕：只有半根肠用它（2026-11-30 作者判「颜色有点问题」）
]

# 描边专用色。背景没有描边步骤（几何靠块距，不靠线），v2.6 之前它被从 bg 的吸附表里摘掉是为了
# 不让暗部塌到描边色上；v2.8 起背景不再有固定表，这个常量就不再参与管线——`bg_tone_check.gd`
# 仍把它当 0 容忍的回归线（成品里出现这个精确色 = 有东西又吸到墨色上了），值在那边另有一份。

# 背景的逻辑块距。出处见 docs/美术风格规范.md §三，这里只记测量。
# 源图 1792×1024 自带 ~4px 网格（palette_probe 量到 quantized_run_length p50=4 → 约 448×256 逻辑像素），
# 所以块距必须由「一格盖几个源逻辑像素」决定，而不是由「看起来够粗」决定：
#   20 → 64×36 格，一格盖 7 个源逻辑像素，作者 2026-11-25 看图判「背景显示有问题」（纸箱消失、砖墙糊成紫泥）；
#   8  → 160×90 格，一格盖 2.8 个，门框/纸箱/台阶/垃圾桶这些 3–4 格宽的东西一次被平均没，
#        作者判「什么也看不出来」。把描边重新印回 160×90 也救不回来——丢的是几何，不是轮廓。
#   4  → 320×180 格，一格盖 1.4 个，23 张全部读得出形体（同一张源图、同一份色板，只换块距做的隔离试验）。
# 4 仍满足两条约束：两轴整除（1280/4=320、720/4=180；32 不整除 720，最后一行会被裁一半），
# 且不比角色更细（小白 64×64 素材 ×3 显示，一个角色像素 = 3 基准像素）。
const BG_BLOCK := 4

# 每张背景从自己的源图派生多少色（加权中位切分，见 _median_cut）。16 与原共用板的 17 色同量级，
# 但颜色由源图决定而不是由板决定：v2.6 之前共用 17 色板 + 最近色吸附，源图里的紫墙、绿桶、暖橙
# 全部被拽到板上（三张样张色相偏移 >30° 占 69% / 48% / 28%，绿垃圾桶吸成灰青、紫墙吸成灰蓝），
# 作者 2026-11-29 判「色彩显示什么的都有问题」。作者定的规则：**管线只做量化、不做改色**。
# 文字带压暗会把带内的格子乘一个 k<1，因此单张成品的色数上界是 16 + 16 个压暗档（≤32）。
const BG_COLORS := 16

const NOISE_TOKENS := {
	"sprite": ["xb", "xiaobai", "cat"],
	"icon": ["sample", "icon", "raw"],
	"bg": ["sample", "bg", "raw"],
}
const PREFIXES := {"sprite": "xiaobai", "icon": "icon", "bg": ""}

var out_dir := "res://assets/sprites/xiaobai"
var canvas := 128
var canvas_h := 128
var baseline_row := 122
var kind := "sprite"
var sources: PackedStringArray = []
var palette_cols: Array[Color] = []
var _opt := {}

# 色板跟着 kind 走，不给命令行留口子（docs/美术风格规范.md §二）：角色吸到环境色就不再是
# 「多朝向零色差的 9 色角色板」。
# bg 没有固定表（每张从源图派生，BG_COLORS），所以返回空表；调用方据此跳过 palette_cols。
# 返回类型写 Array 而不是 Array[String]：`+` 拼出来的是无类型 Array，标成 Array[String]
# 会在 return 处报类型错并返回空表——吸附色板拿到空表逐像素越界，图照样保存，只是没上色板。
func _palette_for(k: String) -> Array:
	if k == "sprite":
		return PALETTE
	if k == "icon":
		return PALETTE + PALETTE_ENV
	return []

func _initialize():
	var args := _split_options(OS.get_cmdline_user_args())
	if args.size() < 4:
		print("usage: --script res://tools/sprite_process.gd -- <out_dir> <canvas|WxH> <sprite|icon|bg> [block=NN] <src...>")
		quit(1)
		return
	out_dir = args[0]
	_parse_canvas(args[1])
	kind = args[2]
	if not NOISE_TOKENS.has(kind):
		print("FAIL kind=%s（只支持 sprite / icon / bg）" % kind)
		quit(1)
		return
	for i in range(3, args.size()):
		sources.append(args[i])
	for hex in _palette_for(kind):
		palette_cols.append(_from_hex(hex))
	if kind != "bg" and palette_cols.is_empty():
		print("FAIL 色板为空（kind=%s）" % kind)
		quit(1)
		return
	baseline_row = int(round(canvas * BASELINE_RATIO))
	DirAccess.make_dir_recursive_absolute(out_dir)

	if kind == "bg":
		_run_backgrounds()
		return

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

	if kind == "sprite":
		_write_sheet(names, frames)
	_write_preview(names, frames)
	print("pitch_used=%d canvas=%dx%d kind=%s palette_colors=%d" % [
		chosen_pitch, canvas, canvas_h, kind, palette_cols.size()])
	quit(0)

# 把 `key=value` 形式的可选项从位置参数里摘出来，剩下的才是源图。
func _split_options(args: PackedStringArray) -> PackedStringArray:
	var positional := PackedStringArray()
	for a in args:
		var eq := a.find("=")
		if eq > 0 and not a.contains("/") and not a.contains("\\"):
			_opt[a.substr(0, eq)] = a.substr(eq + 1)
		else:
			positional.append(a)
	return positional

func _parse_canvas(spec: String) -> void:
	var lower := spec.to_lower()
	var x := lower.find("x")
	if x > 0:
		canvas = int(lower.substr(0, x))
		canvas_h = int(lower.substr(x + 1))
	else:
		canvas = int(lower)
		canvas_h = canvas

func _run_backgrounds() -> void:
	var block := int(_opt.get("block", str(BG_BLOCK)))
	if canvas % block != 0 or canvas_h % block != 0:
		print("FAIL block=%d 不整除 %dx%d" % [block, canvas, canvas_h])
		quit(1)
		return
	var gw := canvas / block
	var gh := canvas_h / block
	for src in sources:
		var res := _build_background(src, gw, gh, block)
		if res.is_empty():
			print("FAIL " + src)
			quit(1)
			return
		var path: String = out_dir + "/" + _out_name(src) + ".png"
		var err: int = res["image"].save_png(path)
		print("%s: logical=%dx%d block=%d palette=%d colors=%d speckles=%d -> %s" % [
			_out_name(src), gw, gh, block, res["palette"], res["colors"], res["speckles"],
			"ok" if err == OK else str(err),
		])
	print("canvas=%dx%d kind=bg colors_per_image=%d" % [canvas, canvas_h, BG_COLORS])
	quit(0)

func _build_background(src: String, gw: int, gh: int, block: int) -> Dictionary:
	var img := Image.load_from_file(src)
	if img == null:
		return {}
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	# 源图尺寸不保证整除目标格数，按浮点边界取格。
	var logical := _downsample_cells_mode(img, w, h, gw, gh, _bucket_stats(img, w, h))
	# 只量化不改色：色板从这张图自己派生，不共用固定表、不抬暗部。
	var palette := _median_cut(logical, BG_COLORS)
	_snap_to(logical, palette)
	var speckles := _despeckle(logical)
	var out := _upscale(logical, Rect2(Vector2.ZERO, Vector2(gw, gh)), block)
	if out.get_width() != canvas or out.get_height() != canvas_h:
		return {}
	return {"image": out, "colors": _color_count(out), "speckles": speckles, "palette": palette.size()}

# 背景格内取**众数**，和角色那条走法同源（`_downsample`），不再取均值。
# 旧注释的理由是「背景源图带柔和明暗，众数会在相邻色桶之间来回跳」——那说的是柔光手绘风的样张；
# 批量用的 23 张源图本身就是平涂像素画，均值反而把墙与地的交界平均成第三种颜色，吸附色板之后
# 得到一片谁也不是的 mush（作者 2026-11-25「背景显示有问题」实测）。桶按 BUCKET_STEP 归并，
# 源图压缩噪声翻不出一个桶，众数因此稳定。
func _downsample_cells_mode(img: Image, w: int, h: int, gw: int, gh: int, stats: Dictionary) -> Image:
	var out := Image.create(gw, gh, false, Image.FORMAT_RGBA8)
	var data := img.get_data()
	var avg: Dictionary = stats["avg"]
	for by in gh:
		var y0 := int(floor(float(by) * h / gh))
		var y1 := maxi(y0 + 1, int(floor(float(by + 1) * h / gh)))
		for bx in gw:
			var x0 := int(floor(float(bx) * w / gw))
			var x1 := maxi(x0 + 1, int(floor(float(bx + 1) * w / gw)))
			var counts := {}
			var mode_key := ""
			var mode_n := 0
			for yy in range(y0, y1):
				var row := yy * w
				for xx in range(x0, x1):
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

# 单格噪点：源图的压缩噪声偶尔会让一格吸附成与八邻全不同的色，玩家看到的就是地面上撒的绿点。
# 只重画「八个邻居里没有一格同色」的孤立格，取邻域里的多数色；1 格宽的灯柱、窗框线各有两格
# 同色邻居，不会被吃掉。先收集再写回，避免同一趟里刚改的格子影响后面的判断。
func _despeckle(logical: Image) -> int:
	var gw := logical.get_width()
	var gh := logical.get_height()
	var fixes := []
	for y in gh:
		for x in gw:
			var c := logical.get_pixel(x, y)
			var counts := {}
			var lone := true
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if dx == 0 and dy == 0:
						continue
					var n := logical.get_pixel(clampi(x + dx, 0, gw - 1), clampi(y + dy, 0, gh - 1))
					if n == c:
						lone = false
					counts[n] = int(counts.get(n, 0)) + 1
			if not lone:
				continue
			var best := c
			var best_n := 0
			for key in counts:
				if int(counts[key]) > best_n:
					best_n = int(counts[key])
					best = key
			fixes.append([x, y, best])
	for f in fixes:
		logical.set_pixel(f[0], f[1], f[2])
	return fixes.size()

func _out_name(src: String) -> String:
	var noise: Array = NOISE_TOKENS[kind]
	var parts := src.get_file().get_basename().split("_")
	var keep := []
	for p in parts:
		if p.is_empty() or _has_digit(p):
			continue
		if p.to_lower() in noise:
			continue
		keep.append(p.to_lower())
	if keep.is_empty():
		keep.append("front")
	var prefix: String = PREFIXES[kind]
	if prefix.is_empty():
		return "_".join(keep)
	return prefix + "_" + "_".join(keep)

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
	var bg_hex := logical.get_pixel(0, 0).to_html(false).to_upper()
	var bg := _from_hex(bg_hex)
	var bbox := _key_and_bounds(logical, bg)
	if bbox.size.x <= 0.0 or bbox.size.y <= 0.0:
		return {}
	# 块距是探测出来的、画布是作者定的，两者会打架：AI 在 1024 里画 16 一块得到 64 逻辑格，
	# 塞不进 32 的图标画布。这时把 pitch 整倍加粗重新降采样，而不是把素材裁掉。
	while maxi(int(bbox.size.x), int(bbox.size.y)) > canvas - 4 and pitch * 2 <= mini(w, h):
		pitch *= 2
		logical = _downsample(img, w, h, pitch, stats)
		bbox = _key_and_bounds(logical, bg)
	_snap_palette(logical)
	bbox = _bounds(logical)

	var lw := logical.get_width()
	var lh := logical.get_height()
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
	_snap_to(logical, palette_cols)

func _snap_to(logical: Image, cols: Array) -> void:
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

# 加权中位切分（只有 bg 用）：把降采样后的逻辑图切成 n 个按像素数加权的色堆，
# 每堆取加权均值当色板色。切法：每次挑「最长通道跨度 × 像素权重」最大的堆，
# 沿最长通道排序、在累计权重过半处切开。产出是这张图自己的主色，不做任何色相/亮度修正。
func _median_cut(img: Image, n: int) -> Array:
	var counts := {}
	for y in img.get_height():
		for x in img.get_width():
			var key := img.get_pixel(x, y).to_rgba32()
			counts[key] = int(counts.get(key, 0)) + 1
	var items := []
	for key in counts:
		var c := Color(key)
		items.append([c.r, c.g, c.b, float(counts[key])])
	var boxes := [items]
	while boxes.size() < n:
		var bi := -1
		var best := 0.0
		for i in boxes.size():
			var b: Array = boxes[i]
			if b.size() < 2:
				continue
			var weight := 0.0
			for it in b:
				weight += float(it[3])
			var score: float = float(_box_range(b)[0]) * weight
			if score > best:
				best = score
				bi = i
		if bi < 0:
			break
		var box: Array = boxes[bi]
		var ch := int(_box_range(box)[1])
		box.sort_custom(func(a, b): return a[ch] < b[ch])
		var total := 0.0
		for it in box:
			total += float(it[3])
		var acc := 0.0
		var cut := 1
		for i in range(box.size() - 1):
			acc += float(box[i][3])
			if acc >= total * 0.5:
				cut = i + 1
				break
		boxes[bi] = box.slice(0, cut)
		boxes.append(box.slice(cut))
	var pal := []
	for b in boxes:
		var r := 0.0
		var g := 0.0
		var bl := 0.0
		var wsum := 0.0
		for it in b:
			r += float(it[0]) * float(it[3])
			g += float(it[1]) * float(it[3])
			bl += float(it[2]) * float(it[3])
			wsum += float(it[3])
		pal.append(Color(r / wsum, g / wsum, bl / wsum, 1.0))
	return pal

# 色堆的最长通道跨度与它的下标（中位切分每次沿这里切）。
func _box_range(box: Array) -> Array:
	var lo := [1.0, 1.0, 1.0]
	var hi := [0.0, 0.0, 0.0]
	for it in box:
		for ch in 3:
			lo[ch] = minf(lo[ch], float(it[ch]))
			hi[ch] = maxf(hi[ch], float(it[ch]))
	var ch_best := 0
	var range_best := 0.0
	for ch in 3:
		var r: float = hi[ch] - lo[ch]
		if r > range_best:
			range_best = r
			ch_best = ch
	return [range_best, ch_best]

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
	var out := Image.create(canvas, canvas_h, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	var sx := int(size.x)
	var sy := int(size.y)
	var ox := int((canvas - sx) / 2.0)
	# 图标没有「站在地上」这回事，垂直也居中；角色才需要共用一条脚底基线。
	var oy := int((canvas_h - sy) / 2.0) if kind == "icon" else baseline_row - sy + 1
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
