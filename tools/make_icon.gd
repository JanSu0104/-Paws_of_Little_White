extends SceneTree

# 游戏图标生成器：图标必须与角色素材同源，改完小白重跑一次即可，
# 不留来历不明、无法复现的 PNG（也保证图标仍在 9 色色板内）。
#
# 用法:
#   Godot --headless --path . --script res://tools/make_icon.gd -- \
#         <源图> <输出> <边长>
#   例: res://assets/sprites/xiaobai/xiaobai_front.png res://assets/icons/icon_128.png 128
#
# Godot 建议项目图标至少 128×128，导出时 Windows/macOS 会自行由它生成 .ico/.icns，
# 所以 export_presets.cfg 的 application/icon 留空（继承 project.godot 的 config/icon）。

const BG_HEX := "4A5478"      # 色板冷蓝：1px 深色描边在其上仍读得出
const PALETTE := [
	"12102A", "F6F4F2", "D8DCE6", "B4BACB", "F0BDBD",
	"E88FB4", "4A5478", "E0A24B", "8890A8",
]
const INSET := 10             # 图标四周留白，小尺寸下才不会糊成一团
const SINK := 2               # 视觉重心略微下沉，猫脸在小图标里更居中


func _initialize():
	var args := OS.get_cmdline_user_args()
	var src := "res://assets/sprites/xiaobai/xiaobai_front.png"
	var out := "res://assets/icons/icon_128.png"
	var size := 128
	if args.size() >= 3:
		src = args[0]
		out = args[1]
		size = int(args[2])
	elif args.size() > 0:
		print("usage: --script res://tools/make_icon.gd -- <src> <out> <size>")
		quit(1)
		return

	var art := Image.load_from_file(src)
	if art == null:
		print("FAIL  cannot read " + src)
		quit(1)
		return
	art.convert(Image.FORMAT_RGBA8)

	var bbox := _opaque_bounds(art)
	if bbox.size.x <= 0.0:
		print("FAIL  " + src + " has no opaque pixels")
		quit(1)
		return

	# 整数倍放大：非整数缩放会把 1px 描边糊成灰边，图标越小越明显。
	var scale := clampi(int(floor(float(size - 2 * INSET) / float(maxi(int(bbox.size.x), int(bbox.size.y))))), 1, 8)
	var icon := Image.create(size, size, false, Image.FORMAT_RGBA8)
	icon.fill(_from_hex(BG_HEX))

	var scaled := _upscale(art, bbox, scale)
	var ox := int((size - scaled.get_width()) / 2.0)
	var oy := int((size - scaled.get_height()) / 2.0) + SINK
	icon.blit_rect(scaled, Rect2i(Vector2i.ZERO, scaled.get_size()), Vector2i(ox, oy))

	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var err := icon.save_png(out)
	print("save %s -> %s (%d x %d, scale %dx, bbox %s, colors %d, palette %s)" % [
		out, "ok" if err == OK else str(err), size, size, scale, str(bbox.size),
		_distinct_colors(icon), "on" if _within_palette(icon) else "OFF-PALETTE",
	])
	quit(0 if err == OK and _within_palette(icon) else 1)


func _opaque_bounds(img: Image) -> Rect2:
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


func _upscale(img: Image, bbox: Rect2, scale: int) -> Image:
	var bw := int(bbox.size.x)
	var bh := int(bbox.size.y)
	var out := Image.create(bw * scale, bh * scale, false, Image.FORMAT_RGBA8)
	for y in bh:
		for x in bw:
			var c := img.get_pixel(int(bbox.position.x) + x, int(bbox.position.y) + y)
			for sy in scale:
				for sx in scale:
					out.set_pixel(x * scale + sx, y * scale + sy, c)
	return out


func _distinct_colors(img: Image) -> int:
	var set := {}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			set[c.to_html(false).to_upper()] = true
	return set.size()


## 图标是全不透明的，所以每个像素都必须落在 9 色色板内——这正是 docs/美术风格规范.md 的验收判据。
func _within_palette(img: Image) -> bool:
	var allowed := []
	for hex in PALETTE:
		allowed.append(_from_hex(hex).to_html(false).to_upper())
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			if not c.to_html(false).to_upper() in allowed:
				return false
	return true


func _from_hex(hex: String) -> Color:
	return Color.from_string("#" + hex, Color(0, 0, 0, 0))
