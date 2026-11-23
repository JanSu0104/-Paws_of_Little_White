extends SceneTree

# 读取参考图，打印主色板与像素块间距，用于把 AI 参考图转成可复用的调色板规范。
# 用法: Godot --headless --path . --script res://tools/palette_probe.gd -- <png 绝对路径>

func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("usage: --script res://tools/palette_probe.gd -- <image path>")
		quit(1)
		return
	var img := Image.load_from_file(args[0])
	if img == null:
		print("LOAD FAIL: " + args[0])
		quit(1)
		return
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	print("size=%dx%d" % [w, h])

	var bucket := 16
	var raw := {}
	var buck := {}
	var sums := {}
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			var r8 := int(round(c.r * 255.0))
			var g8 := int(round(c.g * 255.0))
			var b8 := int(round(c.b * 255.0))
			var rk := "%02X%02X%02X" % [r8, g8, b8]
			raw[rk] = int(raw.get(rk, 0)) + 1
			var bk := "%02X%02X%02X" % [
				mini(255, int(round(float(r8) / bucket)) * bucket),
				mini(255, int(round(float(g8) / bucket)) * bucket),
				mini(255, int(round(float(b8) / bucket)) * bucket),
			]
			buck[bk] = int(buck.get(bk, 0)) + 1
			var acc: Array = sums.get(bk, [0.0, 0.0, 0.0, 0])
			acc[0] += r8
			acc[1] += g8
			acc[2] += b8
			acc[3] += 1
			sums[bk] = acc

	print("distinct_raw_colors=%d  distinct_buckets=%d" % [raw.size(), buck.size()])
	var rlist := _sorted(raw)
	print("top_raw:")
	for i in mini(10, rlist.size()):
		print("  #%s  %.2f%%" % [rlist[i][1], 100.0 * rlist[i][0] / (w * h)])

	var blist := _sorted(buck)
	print("bucketed_palette (bucket=%d):" % bucket)
	for i in mini(14, blist.size()):
		print("  #%s  %.2f%%" % [blist[i][1], 100.0 * blist[i][0] / (w * h)])

	print("chromatic (sat>0.15, sorted by count):")
	var shown := 0
	for i in blist.size():
		var acc: Array = sums[blist[i][1]]
		var r: float = acc[0] / acc[3]
		var g: float = acc[1] / acc[3]
		var b: float = acc[2] / acc[3]
		var sat: float = maxf(r, maxf(g, b)) - minf(r, minf(g, b))
		if sat < 38.0:
			continue
		var pct: float = 100.0 * blist[i][0] / (w * h)
		if pct < 0.01:
			continue
		var avg := "%02X%02X%02X" % [
			int(round(acc[0] / acc[3])),
			int(round(acc[1] / acc[3])),
			int(round(acc[2] / acc[3])),
		]
		print("  #%s  sat=%.0f  %.3f%%" % [avg, sat, pct])
		shown += 1
		if shown >= 12:
			break

	var runs := []
	for y in range(0, h, maxi(1, int(h / 64.0))):
		var run := 1
		for x in range(1, w):
			if _bucket_of(img.get_pixel(x, y), 24) == _bucket_of(img.get_pixel(x - 1, y), 24):
				run += 1
			else:
				if run > 1:
					runs.append(run)
				run = 1
	runs.sort()
	if not runs.is_empty():
		var med: int = runs[int(runs.size() * 0.75)]
		print("quantized_run_length p50=%d p75=%d -> 逻辑网格约 %dx%d px (pitch %d)" % [
			runs[int(runs.size() * 0.5)],
			med,
			int(float(w) / med),
			int(float(h) / med),
			med,
		])
	quit(0)

func _bucket_of(c: Color, step: int) -> String:
	var r8 := int(round(c.r * 255.0))
	var g8 := int(round(c.g * 255.0))
	var b8 := int(round(c.b * 255.0))
	return "%02X%02X%02X" % [
		mini(255, int(round(float(r8) / step)) * step),
		mini(255, int(round(float(g8) / step)) * step),
		mini(255, int(round(float(b8) / step)) * step),
	]

func _sorted(dict: Dictionary) -> Array:
	var list := []
	for key in dict:
		list.append([dict[key], key])
	list.sort_custom(func(a, b): return a[0] > b[0])
	return list
