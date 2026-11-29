extends SceneTree

# 一次性诊断（用完删）：docs/美术风格规范.md §四 硬要求 1「平涂硬边」目前是口头要求，没人量过。
# 这里按 24 步长归桶统计每张源图：桶数、top-14 覆盖率、以及「相邻像素亮度差在 0～8/255 之间」
# 的比例（渐变才会产生这种中间值，平涂硬边不会）。

const BUCKET := 24
const TOP_N := 14

func _initialize():
	var dir := DirAccess.open("res://vibe_images")
	var files := dir.get_files()
	files.sort()
	var rows: Array = []
	for f in files:
		if not f.begins_with("bg_") or not f.ends_with(".png"):
			continue
		var img := Image.load_from_file("res://vibe_images/" + f)
		if img == null:
			continue
		img.convert(Image.FORMAT_RGBA8)
		var w := img.get_width()
		var h := img.get_height()
		var data := img.get_data()
		var counts := {}
		var ramp := 0
		var pairs := 0
		for y in h:
			var row := y * w * 4
			var prev_l := -1.0
			for x in w:
				var o := row + x * 4
				var r := data[o]
				var g := data[o + 1]
				var b := data[o + 2]
				var key := "%d_%d_%d" % [r / BUCKET, g / BUCKET, b / BUCKET]
				counts[key] = int(counts.get(key, 0)) + 1
				var l := 0.2126 * r + 0.7152 * g + 0.0722 * b
				if prev_l >= 0.0:
					pairs += 1
					var d := absf(l - prev_l)
					if d > 0.5 and d < 8.0:
						ramp += 1
				prev_l = l
		var total := w * h
		var vals: Array = counts.values()
		vals.sort()
		var top := 0
		for i in mini(TOP_N, vals.size()):
			top += vals[vals.size() - 1 - i]
		rows.append({
			"name": f.get_file().get_basename().trim_prefix("bg_").get_slice("_raw_", 0),
			"buckets": vals.size(),
			"top14": 100.0 * top / total,
			"ramp": 100.0 * ramp / maxi(pairs, 1),
		})
	rows.sort_custom(func(a, b): return int(a["buckets"]) < int(b["buckets"]))
	print("name                        buckets  top14%  ramp%")
	var flat := 0
	for r in rows:
		var ok: bool = float(r["top14"]) >= 97.0 and int(r["buckets"]) <= 24
		if ok:
			flat += 1
		print("%-26s %6d  %6.1f  %5.1f  %s" % [
			r["name"], r["buckets"], r["top14"], r["ramp"], "FLAT" if ok else "有渐变/杂色"])
	print("files=%d flat=%d nonflat=%d" % [rows.size(), flat, rows.size() - flat])
	quit(0)
