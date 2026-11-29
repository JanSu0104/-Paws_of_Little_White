extends SceneTree

## Background tone gate.
##
## Why this exists: on 2026-11-25 the author looked at the shipped v2.4 frames and said
## 「背景的颜色过于暗，颜色过于阴暗了，可以色彩多一点」. Measuring sources and finished files the
## same way showed the gloom had two shapes, and either can come back on any rebuild:
##   - the outline ink (#12102A) used to be a background snap candidate, so every dark mass
##     collapsed onto the line colour - v2.4 measured 26.2% of all background pixels as that one
##     colour while the sources contain none of it;
##   - the AI sources are themselves dark (the 23 of them average luma 65), so swapping the ink
##     for another near-black in the palette moved the finished average by 0.
## The v2.5 answer was a shadow lift. On 2026-11-29 the author looked at v2.7 and said the colors
## were wrong across the board (「色彩显示什么的都有问题」), then chose 「让管线只做量化、不做改色」:
## the lift was one of the recolors, so sprite_process.gd no longer touches values - each frame
## keeps its own source's light, snapped to a 16-colour palette cut from that same source.
## This gate survives that decision with a narrower job: brightness is no longer a bar the
## pipeline owes (night scenes may stay night), but the v2.4 collapse shape - one flat dark sheet
## - must still fail, because a future palette or press edit could re-create it.
##
## Run standalone for a report (exit 1 when a frame still reads as one collapsed dark sheet):
##     Godot --headless --path . --script res://tools/bg_tone_check.gd
## ui_check.gd calls the same failures() helper, so the gate and the diagnosis cannot disagree.
##
## These are regression bars, each set just under what the current build measures - not art
## targets. Every threshold quotes the number it came from, so a future change argues with a
## measurement instead of a preference.

const BG_DIR := "res://assets/backgrounds"

## A background that is not the base canvas cannot be judged by a rule written in base pixels -
## and it would also mean the pipeline silently emitted a wrong-size file.
const CANVAS := Vector2i(1280, 720)

## Sampling lattice in base pixels, coarser than bg_band_check's STRIDE on purpose: the band gate
## has to find one bright lamp, so it touches every BG_BLOCK cell; this gate only reports
## whole-frame averages, where every other cell lands on the same value anyway (the file is a
## BG_BLOCK-sized block mosaic). The live numbers are printed by report() on every run.
const STRIDE := 8

## Line ink, as the histogram key it is compared to (same value as sprite_process.gd's INK_HEX).
## Backgrounds have no outline step, so this colour has no job in one: leaving it in the
## candidate table is what made v2.4 read as a single flat black sheet. Since the palette is cut
## from each source, ink can only enter a frame if a source legitimately contains it - so the
## tolerance stays at exactly zero.
const INK_HEX := "12102A"
const MAX_INK_FRAC := 0.0

## Rec.709 luma on 0-255 channels - not the WCAG linearised one the band gate uses, because this
## bar asks "does the frame read as dark", which is the perceptual question.
## Current build's floor is 35 (window_interior_night, a night interior - without the removed
## lift the frame keeps its source's own light, which is the point). The bar sits just under it
## so a night scene passes while a frame that lost its light entirely does not.
const MIN_MEAN_LUMA := 32.0

## Share of pixels under that luma floor. Measured 84.1% worst (building_doorway, a night
## doorway); the other 22 sit at 20-79%. The v2.4 no-lift build ran 83-93% at its worst with the
## dominant colour collapsed - this bar alone cannot tell night from collapse, which is what the
## dominant bar below is for. 88% leaves the legitimately darkest frame room.
const DARK_LUMA := 60.0
const MAX_DARK_FRAC := 0.88

## Share of the single most common colour. A night frame may legitimately be one wall or one
## sky, so this bar no longer argues with darkness - it catches the 单调 shape the author pointed
## at, where the picture is one flat colour and nothing else. Current build measures 45.7% worst
## (window_warm); the v2.4 collapse measured 92.9%. 60% sits between them.
const MAX_DOMINANT_FRAC := 0.60

## Distinct colours actually present. The pipeline now cuts 16 colours per image (BG_COLORS in
## sprite_process.gd), and the press adds up to 16 shades, so 16-25 is the healthy range; the
## current build measures 16-25 and the floor is `street_corner` at 16. This bar is for a palette
## edit collapsing a frame onto a few hues, so it sits under the construction floor: 12.
const MIN_COLORS := 12


## One file -> the four numbers this gate is about, or {} when the file cannot be read.
static func stats(path: String) -> Dictionary:
	var img := Image.load_from_file(path)
	if img == null:
		return {}
	return stats_image(img)


static func stats_image(img: Image) -> Dictionary:
	if img.get_size() != CANVAS:
		return {}
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var data := img.get_data()
	var ink_key := _ink_key()
	var total := 0
	var sum := 0.0
	var dark := 0
	var ink := 0
	var top := 0
	var counts := {}
	for y in range(0, img.get_height(), STRIDE):
		var row := y * w * 4
		for x in range(0, w, STRIDE):
			var o := row + x * 4
			var r: int = data[o]
			var g: int = data[o + 1]
			var b: int = data[o + 2]
			var key := "%d_%d_%d" % [r, g, b]
			var n := int(counts.get(key, 0)) + 1
			counts[key] = n
			top = maxi(top, n)
			if key == ink_key:
				ink += 1
			var l := _luma255(r, g, b)
			sum += l
			if l < DARK_LUMA:
				dark += 1
			total += 1
	if total == 0:
		return {}
	return {
		"mean": sum / float(total),
		"dark": float(dark) / float(total),
		"ink": float(ink) / float(total),
		"dominant": float(top) / float(total),
		"colors": counts.size(),
	}


## One file -> one line of verdict text; empty string when there is nothing to say.
static func measure(path: String) -> String:
	var s := stats(path)
	if s.is_empty():
		var img := Image.load_from_file(path)
		if img == null:
			return "%s: 读不出来" % path
		return "%s: 画布是 %dx%d，不是 1280x720，色调没法按基准像素量" % [
			path.get_file(), img.get_size().x, img.get_size().y,
		]
	return verdict(s, path.get_file().get_basename())


static func verdict(s: Dictionary, label: String) -> String:
	var bad := PackedStringArray()
	if float(s["ink"]) > MAX_INK_FRAC:
		bad.append("描边墨色占 %.1f%%" % (float(s["ink"]) * 100.0))
	if float(s["mean"]) < MIN_MEAN_LUMA:
		bad.append("平均亮度 %.0f < %.0f" % [float(s["mean"]), MIN_MEAN_LUMA])
	if float(s["dark"]) > MAX_DARK_FRAC:
		bad.append("暗部（luma<%d）占 %.1f%%" % [DARK_LUMA, float(s["dark"]) * 100.0])
	if float(s["dominant"]) > MAX_DOMINANT_FRAC:
		bad.append("最大单色占 %.1f%%" % (float(s["dominant"]) * 100.0))
	if int(s["colors"]) < MIN_COLORS:
		bad.append("只用 %d 种颜色" % int(s["colors"]))
	if bad.is_empty():
		return ""
	return "%s: 太暗或太单调（%s；门槛 墨色 %.0f%% / 亮度 ≥%.0f / 暗部 ≤%.0f%% / 单色 ≤%.0f%% / 色数 ≥%d）" % [
		label, "、".join(bad), MAX_INK_FRAC * 100.0, MIN_MEAN_LUMA, MAX_DARK_FRAC * 100.0,
		MAX_DOMINANT_FRAC * 100.0, MIN_COLORS,
	]


static func files() -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(BG_DIR)
	if dir == null:
		return out
	var names := dir.get_files()
	names.sort()
	for f in names:
		if f.ends_with(".png"):
			out.append(BG_DIR + "/" + f)
	return out


## Files that fail, as human-readable lines. ui_check calls this; so does the standalone run.
static func failures() -> PackedStringArray:
	var out := PackedStringArray()
	for path in files():
		var line := measure(path)
		if line != "":
			out.append(line)
	return out


## The live spread, so the bars above can be re-read against reality instead of trusted.
static func report() -> int:
	var bad := failures()
	for line in bad:
		print("FAIL " + line)
	var n := 0
	var low_mean := INF
	var high_dark := 0.0
	var high_top := 0.0
	var high_ink := 0.0
	var low_colors := 1000000
	for path in files():
		var s := stats(path)
		if s.is_empty():
			continue
		n += 1
		low_mean = minf(low_mean, float(s["mean"]))
		high_dark = maxf(high_dark, float(s["dark"]))
		high_top = maxf(high_top, float(s["dominant"]))
		high_ink = maxf(high_ink, float(s["ink"]))
		low_colors = mini(low_colors, int(s["colors"]))
	print("bg_tone: files=%d failures=%d 实测最低亮度=%.0f 最高暗部=%.1f%% 最高单色=%.1f%% 最高墨色=%.1f%% 最少色数=%d" % [
		n, bad.size(), low_mean, high_dark * 100.0, high_top * 100.0, high_ink * 100.0, low_colors,
	])
	print("门槛: 墨色 %.0f%% / 亮度 ≥%.0f / 暗部 ≤%.0f%% / 单色 ≤%.0f%% / 色数 ≥%d" % [
		MAX_INK_FRAC * 100.0, MIN_MEAN_LUMA, MAX_DARK_FRAC * 100.0, MAX_DOMINANT_FRAC * 100.0,
		MIN_COLORS,
	])
	print("RESULT %s" % ("FAIL" if bad.size() > 0 else "PASS"))
	return 1 if bad.size() > 0 else 0


static func _luma255(r: int, g: int, b: int) -> float:
	return 0.2126 * r + 0.7152 * g + 0.0722 * b


static func _ink_key() -> String:
	return "%d_%d_%d" % [
		INK_HEX.substr(0, 2).hex_to_int(), INK_HEX.substr(2, 2).hex_to_int(),
		INK_HEX.substr(4, 2).hex_to_int(),
	]


func _initialize() -> void:
	quit(report())
