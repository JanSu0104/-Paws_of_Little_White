extends SceneTree

## Glyph coverage gate for the font that ships inside the game.
##
## Why this exists: the desktop build has always rendered Chinese with the operating system's
## font fallback, so the repo needed no font file at all until the Web export. A browser gives
## Godot no system fonts, so every glyph the bundled font lacks becomes a tofu box - and the
## engine does not warn about that, it just draws the empty rectangle. This tool is the only
## thing standing between "wrote a line of dialogue" and "the online demo shows boxes".
##
## Run standalone for a report (exit 1 when readable text is missing):
##     Godot --headless --path . --script res://tools/font_coverage.gd -- <font.ttf> ...
## With no paths it checks whatever gui/theme/custom_font points at. ui_check.gd calls the same
## collect()/missing() helpers, so the gate and the diagnosis can never disagree.
##
## Measurement note: has_char() alone was not trusted. It is cross-checked here against
## get_supported_chars() and against get_char_size(), which returns 0x0 for a glyph the
## rasteriser cannot draw - three independent code paths, because a wrong instrument here
## either blocks an export for nothing or waves tofu through.

## Everything the player can read: scene JSON, endings, i18n, plus quoted literals in scripts
## (which is where the few hardcoded strings live).
const TEXT_DIRS := ["res://data", "res://scripts"]
const TEXT_EXTENSIONS := ["json", "gd"]

## A quoted literal in a .gd file. Comments are not scanned, so prose in a comment cannot fail
## the gate - only text that can actually reach a Label can.
const STRING_PATTERN := "\"([^\"]*)\""

## Codepoints at or above this must be drawable. 0x21 is the first printable non-space, so the
## check covers the English UI and the digits in choice hints, not only Chinese - a font that can
## draw 窗 but not "A" would break the language switch just as loudly.
const MIN_CODEPOINT := 0x21

## Scene `visual` values are art placeholders - emoji, until real sprites replace them - and no
## CJK font draws emoji. They are bucketed by where they come from rather than by a hardcoded
## character list, so the exemption cannot outlive the field it describes: text that moves into
## a beat, a choice or an i18n key becomes mandatory on the same commit.
const VISUAL_DIR := "res://data/scenes"
const VISUAL_KEY := "visual"

## Ranges that are pictographic rather than writing. Used only to label the report.
const EMOJI_RANGES := [
	[0x1F000, 0x1FAFF],
	[0x2600, 0x27BF],
	[0x2B00, 0x2BFF],
	[0xFE00, 0xFE0F],
]


static func is_emoji(cp: int) -> bool:
	for r in EMOJI_RANGES:
		if cp >= int(r[0]) and cp <= int(r[1]):
			return true
	return false


static func _walk(dir: String, out: PackedStringArray) -> void:
	var da := DirAccess.open(dir)
	if da == null:
		return
	da.list_dir_begin()
	var name := da.get_next()
	while name != "":
		if not name.begins_with("."):
			var full := dir.path_join(name)
			if da.current_is_dir():
				_walk(full, out)
			elif TEXT_EXTENSIONS.has(name.get_extension()):
				out.append(full)
		name = da.get_next()
	da.list_dir_end()


static func _add(out: Dictionary, text: String, source: String) -> void:
	for i in text.length():
		var cp: int = text.unicode_at(i)
		if cp >= 0x20 and not out.has(cp):
			out[cp] = source


## Returns {"text": codepoint -> file, "visual": codepoint -> file}.
static func collect() -> Dictionary:
	var files := PackedStringArray()
	for dir in TEXT_DIRS:
		_walk(dir, files)
	var rx := RegEx.new()
	rx.compile(STRING_PATTERN)
	var text_cps := {}
	var visual_cps := {}
	for path in files:
		var text := String(FileAccess.get_file_as_string(path))
		if path.get_extension() == "gd":
			for m in rx.search_all(text):
				_add(text_cps, String(m.get_string(1)), path)
			continue
		# JSON is read as values, never as raw source: braces and quotes are not something the
		# player sees, and counting them would let a real gap hide behind a hundred false hits.
		var parsed = JSON.parse_string(text)
		if parsed == null:
			_add(text_cps, text, path)
			continue
		var placeholder_here := path.begins_with(VISUAL_DIR)
		var stack: Array = [parsed]
		while not stack.is_empty():
			var node = stack.pop_back()
			if node is Dictionary:
				for key in node.keys():
					var value = node[key]
					if value is Dictionary or value is Array:
						stack.append(value)
					elif value is String:
						if placeholder_here and String(key) == VISUAL_KEY:
							_add(visual_cps, String(value), path)
						else:
							_add(text_cps, String(value), path)
			elif node is Array:
				for child in node:
					if child is Dictionary or child is Array:
						stack.append(child)
					elif child is String:
						_add(text_cps, String(child), path)
	return {"text": text_cps, "visual": visual_cps}


static func font_from_path(path: String) -> Font:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null
	var f := FontFile.new()
	f.data = bytes
	return f


## Codepoints the rasteriser cannot draw. `size_ok` is the second opinion: a font that claims a
## glyph but hands back a 0x0 cell is lying, and the player sees a box either way.
static func missing(font: Font, cps: Dictionary) -> Dictionary:
	var supported := font.get_supported_chars()
	var out := {}
	for bucket in ["text", "visual"]:
		var bad := PackedStringArray()
		var source: Dictionary = cps[bucket]
		for cp in source.keys():
			var code := int(cp)
			if code < MIN_CODEPOINT:
				continue
			var has: bool = font.has_char(code)
			var cell: Vector2i = font.get_char_size(code, 16)
			if has and cell.x > 0 and supported.contains(String.chr(code)):
				continue
			bad.append(String.chr(code))
		out[bucket] = bad
	return out


## Returns the process exit code: 0 when no readable glyph is missing.
static func report(paths: PackedStringArray) -> int:
	var cps := collect()
	var text_count: int = (cps["text"] as Dictionary).size()
	var visual_count: int = (cps["visual"] as Dictionary).size()
	print("text_codepoints=", text_count, " placeholder_codepoints=", visual_count)
	var bad := 0
	for path in paths:
		var font := font_from_path(path)
		if font == null:
			print("FONT UNREADABLE ", path)
			bad += 1
			continue
		var r := missing(font, cps)
		var text: PackedStringArray = r["text"]
		var visual: PackedStringArray = r["visual"]
		var kb := int(float(FileAccess.get_file_as_bytes(path).size()) / 1024.0)
		print("---")
		print(path, " kb=", kb, " supported=", font.get_supported_chars().length(),
			" missing_text=", text.size(), " missing_placeholder=", visual.size())
		if not text.is_empty():
			print("  MISSING TEXT: ", "".join(text))
			bad += 1
		if not visual.is_empty():
			print("  MISSING SCENE-VISUAL PLACEHOLDERS (emoji, art pending): ", "".join(visual))
	return 0 if bad == 0 else 1


func _initialize() -> void:
	var paths := PackedStringArray(OS.get_cmdline_user_args())
	if paths.is_empty():
		var configured := String(ProjectSettings.get_setting("gui/theme/custom_font", ""))
		if configured == "":
			print("NO FONT CONFIGURED - gui/theme/custom_font is empty")
			quit(1)
			return
		paths = PackedStringArray([configured])
	quit(report(paths))
