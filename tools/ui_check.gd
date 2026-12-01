extends Node

## Headless self-check: the only acceptable gate between a change and an export.
##
## Layout assertions are made against the base canvas (the render target under `viewport`
## stretch mode), so the rects measured here are the pixels the player sees. Behaviour
## assertions cover the settings model, localisation coverage, key bindings, save files and
## the overlay stack - every one of these has a Godot silent-failure mode: a script that
## parses but never runs, a signal nobody emits, a key that fires two commands.
##
## Two rules must hold together: the project settings define the render target, and
## GameManager turns it into a whole-number scale. If either moves without the other, these
## checks fail on purpose.

const BASE_SIZE := Vector2i(1280, 720)
const MAX_FONT := 60
const MIN_FONT := 24
## The illustration row of the template: the band between the HUD and the text columns where 小白
## stands. It used to be read off `VisualLabel`, which spanned it; the sprite box is placed by
## `SceneController.cat_rect()`, so the band is stated here and every stage/depth is checked
## against it.
const ILLUSTRATION_BAND := Rect2(0.0, 200.0, 1280.0, 256.0)
## What sits below that row (dialogue text top, choice panel top by choice count) is stated once
## in SceneController.cat_bottom_limit(), which the static pass and the live rect check below
## both call - a scene's `offset` may lower 小白 onto its ground line, but never into either.
## Every size has to be a whole multiple of the pixel font's design grid, which
## SettingsManager.FONT_GRID states once and both sweeps below read. Measured in
## tools/font_grid_probe.tscn: on the grid a stem is one uniform width (36px -> 79% of runs exactly
## 3px), off it the rasterizer alternates (32px -> 61% 3px, 17% 2px) and the reader calls that 糊.

const SceneControllerScript := preload("res://scripts/scenes/SceneController.gd")
const AudioManagerScript := preload("res://scripts/core/AudioManager.gd")
const FontCoverage := preload("res://tools/font_coverage.gd")
const BgTone := preload("res://tools/bg_tone_check.gd")
const SpriteProcess := preload("res://tools/sprite_process.gd")

const SETTINGS_PANEL := "res://scenes/settings.tscn"
const PAUSE_PANEL := "res://scenes/pause_menu.tscn"
const SAVE_PANEL := "res://scenes/save_load.tscn"
const GALLERY_PANEL := "res://scenes/ending_gallery.tscn"

## ColorRects that are meant to be translucent: they tint the picture behind them instead of
## carrying text. Everything else that is a background has to be opaque (see _test_panel_opacity).
const WASH_NODES := ["EchoOverlay"]

## The five singletons the whole codebase assumes. Renaming or dropping one is exactly the
## class of mistake that leaves the game running with nothing visibly broken. EventBus was a
## fifth that nobody subscribed to; deleting it is fine, re-adding it would need a reason.
## AudioManager is last because it starts the menu theme and reads the buses SettingsManager
## already configured.
const AUTOLOADS := ["GameManager", "StateManager", "DataLoader", "SettingsManager", "AudioManager"]

## Probe file for the save round-trip. Deliberately not a player slot or the autosave file:
## running this gate must never destroy someone's progress.
const PROBE_SAVE := "user://ui_check_probe.json"

## A quoted dotted string in scripts/ is an i18n key by convention, so the catalogue can be
## checked against its callers without a second list to keep in sync.
const KEY_PATTERN := "\"([a-z][a-z_]*\\.[A-Za-z][A-Za-z0-9_]*[A-Za-z0-9])\""
const FORMAT_PATTERN := "%[a-zA-Z0-9.]*[ds]"
const CONDITION_PATTERN := "^(>=|<=|==|!=|>|<)[0-9]+$"

## The authored narrative graph, restated as things that can be asserted. Everything here is
## read out of data/scenes and data/endings - the same JSON the engine loads - so adding a
## check never means maintaining a second copy of the story.
const START_SCENE := "s1_01"
const HEART_MAX := 100
const STATE_VAR_NAMES := ["health", "stamina", "trust", "wild", "heart"]
## How each narrative flag is disclosed to the player. A choice that grants a flag has to say so in
## its hint (see _check_choice_hint), but the hint is a tooltip the player reads - so it names the
## consequence in story language, never the internal id. This table is the only bridge between the
## two, which is what makes "granted but undisclosed" still fail. Flags a scene variant grants on
## entry (opened_window / called_help / ignored) have no hint to appear in, so they are absent here
## on purpose; _test_flag_lifecycle() is what proves those three reach the story.
const FLAG_HINT_LABELS := {
	"peeked": "被窗后的人看见",
	"shelter": "纸箱能回去睡",
	"met_clerk": "店员记住了你",
	"fed": "承了它的情",
	"street_spirit": "街头跟你有了默契",
	"trust_granny": "老奶奶记住你了",
	"fear_human": "它记住了害怕",
	"cat_leader": "猫群开始听你的",
	"leave_urge": "想离开这座城市",
	"granny_adopted": "她愿意带你回家",
	"trust_human": "窗后的人让你进了屋",
	"missed": "错过了这扇窗",
}
## A hint is player-facing text, so an internal identifier in it is a leak even when the disclosure
## rule is satisfied by the label above. Three letters is the floor: 猫群 / 窗 are two.
const HINT_IDENTIFIER_RE := "[a-z][a-z_]{2,}"
## The two lists EndingJudge reads flags from. Both count as a flag being used.
const FLAG_CONDITION_KEYS := ["flags_required", "flags_forbidden"]
## Longest run of characters an Act 7 beat may share with the ending card it precedes. Three- and
## four-character overlaps are unavoidable (老猫王, 空调外机); six means the sentence got copied.
const MAX_SHARED_RUN_WITH_CARD := 6
## The two prose fields the ending screen shows after the epilogue plays.
const CARD_TEXT_FIELDS := ["cat_text", "echo_text"]
## A choice hint is a promise to the player; these are the only numbers it may name.
const HINT_LABELS := {"健康": "health", "体力": "stamina", "信任": "trust", "野性": "wild", "心软": "heart"}

var checks: int = 0
var failures: PackedStringArray = []


func _ready() -> void:
	var gallery_path := StateManager.ENDING_GALLERY_PATH
	var had_gallery := FileAccess.file_exists(gallery_path)
	var original_gallery := FileAccess.get_file_as_string(gallery_path) if had_gallery else ""
	await _test_project_scaling()
	await _test_export_presets()
	await _test_scripts_parse()
	await _test_autoloads()
	await _test_audio_assets()
	await _test_pixel_scale_policy()
	await _test_settings_model()
	await _test_i18n()
	await _test_keybinds()
	await _test_save_files()
	await _test_ending_data()
	await _test_narrative_reachability()
	await _test_flag_lifecycle()
	await _test_epilogue_distinct()
	await _test_story_clock()
	await _test_field_consumers()
	await _test_cat_poses()
	await _test_scene_items()
	await _test_main_menu()
	await _test_template_scene()
	await _test_panel_opacity()
	await _test_bg_grid()
	await _test_bg_tone()
	await _test_font_capacity()
	await _test_english_fit()
	await _test_font_coverage()
	await _test_font_raster()
	await _test_settings_panel()
	await _test_pause_panel()
	await _test_save_panel()
	await _test_overlay_stack()
	await _test_scene_uids()
	await _test_scene_references()
	await _test_ending_scene()
	await _test_ending_fit()
	await _test_ending_gallery()

	if had_gallery:
		_write_raw(gallery_path, original_gallery)
	elif FileAccess.file_exists(gallery_path):
		DirAccess.remove_absolute(gallery_path)
	for f in failures:
		print("FAIL  ", f)
	print("SUMMARY  checks=%d  failures=%d" % [checks, failures.size()])
	print("RESULT   ", "PASS" if failures.is_empty() else "FAIL")
	get_tree().quit(0 if failures.is_empty() else 1)


func expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)


# --------------------------------------------------------------------- project + scripts

func _test_project_scaling() -> void:
	_expect_setting("display/window/size/viewport_width", BASE_SIZE.x)
	_expect_setting("display/window/size/viewport_height", BASE_SIZE.y)
	_expect_setting("display/window/stretch/mode", "viewport")
	_expect_setting("display/window/stretch/aspect", "keep")
	# fractional, because the default policy is 'fit': the canvas has to follow a window of any
	# size. SettingsManager._apply_display() puts it back to integer for the 'int' mode and for a
	# pinned step that lands on the grid, so this value is only what the first frames use.
	_expect_setting("display/window/stretch/scale_mode", "fractional")
	_expect_setting("rendering/textures/canvas_textures/default_texture_filter", 0)

	expect(GameManager.BASE_VIEWPORT == BASE_SIZE,
		"GameManager.BASE_VIEWPORT %s disagrees with the project viewport %s" % [str(GameManager.BASE_VIEWPORT), str(BASE_SIZE)])

	# The editor-run window must itself be a whole multiple, or integer scaling letterboxes it.
	var override_w := int(ProjectSettings.get_setting("display/window/size/window_width_override", 0))
	var override_h := int(ProjectSettings.get_setting("display/window/size/window_height_override", 0))
	if override_w > 0 and override_h > 0:
		expect(override_w % BASE_SIZE.x == 0 and override_h % BASE_SIZE.y == 0
			and override_w / BASE_SIZE.x == override_h / BASE_SIZE.y,
			"window override %dx%d is not one integer multiple of %dx%d" % [override_w, override_h, BASE_SIZE.x, BASE_SIZE.y])

	# The shipped icon: 小白 since v1.6. The engine default is not a game icon.
	var icon := String(ProjectSettings.get_setting("application/config/icon", ""))
	expect(icon != "" and icon != "res://icon.svg", "application/config/icon is '%s'" % icon)
	expect(ResourceLoader.exists(icon), "icon '%s' does not exist" % icon)

	# Three buses because SettingsManager owns three volume sliders; a missing bus means a
	# slider that moves and changes nothing. Ask AudioServer rather than the resource: an
	# AudioBusLayout exposes no array to GDScript, and a layout that failed to load at startup
	# would still parse.
	var bus_path := String(ProjectSettings.get_setting("audio/buses/default_bus_layout", ""))
	expect(ResourceLoader.exists(bus_path), "audio/buses/default_bus_layout is '%s'" % bus_path)
	var buses: Array = []
	for i in AudioServer.get_bus_count():
		buses.append(AudioServer.get_bus_name(i))
	for want in ["Master", "BGM", "SFX"]:
		expect(want in buses, "audio buses are %s - no '%s'" % [str(buses), want])


func _expect_setting(key: String, want: Variant) -> void:
	var got: Variant = ProjectSettings.get_setting(key, "<missing>")
	expect(got == want, "setting %s should be %s but is %s" % [key, str(want), str(got)])


## The package contents gate. "all_resources" packs everything under res:// that Godot can
## import, which includes the previous releases' macOS .icns files: the v1.6 pck carried six of
## them and every export made the next one bigger (2.40 -> 2.86 MB). exports/ must stay out of
## the filter list's blind spot, or the pck grows by one .icns per release forever.
##
## exclude_filter is not enough on its own. Once Godot has *imported* a file it packs the derived
## resource and keeps the source path in the index, and the Web export drops index.png,
## index.icon.png and index.apple-touch-icon.png into exports/vX.Y/web/ as ordinary project files.
## The first v1.8 pcks carried all three (28,174 bytes) even though every preset already listed
## exports/*. exports/.gdignore keeps the importer out of the folder entirely; a leftover .import
## file means something got in before the guard existed.
func _test_export_presets() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("res://export_presets.cfg") != OK:
		expect(false, "export_presets.cfg cannot be parsed")
		return

	var seen: Array = []
	for i in 8:
		var section := "preset.%d" % i
		if not cfg.has_section(section):
			continue
		var preset_name := String(cfg.get_value(section, "name", ""))
		var options := section + ".options"
		seen.append(preset_name)
		var excludes := String(cfg.get_value(section, "exclude_filter", ""))
		for want in ["tools/", "exports/", "publish/", "docs/"]:
			expect(want in excludes, "preset '%s' exclude_filter is '%s' - missing %s" % [preset_name, excludes, want])
		var icon := String(cfg.get_value(options, "application/icon", ""))
		if icon != "":
			expect(ResourceLoader.exists(icon), "preset '%s' icon '%s' does not exist" % [preset_name, icon])

	for want in ["Windows Desktop", "macOS", "Linux", "Web"]:
		expect(want in seen, "no export preset named '%s'" % want)

	# The gate is .gdignore (importer), not exclude_filter (packer): once Godot has an .import for a
	# file, export_filter="all_resources" puts it in every pck even if no scene loads it. Four folders
	# hold images that are not game assets - the exports, the studio upload package, the design docs
	# (a 1 MB promo poster) and the review contact sheet under assets/sprites/.
	var gated := {
		"res://exports": "exports/.gdignore",
		"res://publish": "publish/.gdignore",
		"res://docs": "docs/.gdignore",
		"res://assets/sprites/xiaobai/preview": "assets/sprites/xiaobai/preview/.gdignore",
		"res://assets/props/preview": "assets/props/preview/.gdignore",
	}
	for dir in gated:
		var gate := String(gated[dir])
		expect(FileAccess.file_exists(gate),
			"%s is missing - the importer packs this folder's images into every pck" % gate)
		var stray: Array = _collect_files(dir, ["import"])
		var stray_text := ", ".join(PackedStringArray(stray))
		expect(stray.is_empty(), "%s were imported as resources: %s" % [dir, stray_text])

	# 上面那张表是手写的，所以「新加了一个 preview 目录、门禁没跟着加」是真实发生过的形状：
	# 审阅图照样进包，只是没人报警。这里反过来从磁盘查，表漏一行就红。
	for found in _preview_dirs("res://assets"):
		expect(gated.has(found),
			"%s 是审阅图目录但不在 .gdignore 名单里——它会被打进每个平台的 pck" % found)


func _test_scripts_parse() -> void:
	for path in _collect_files("res://scripts", ["gd"]):
		var script := load(path) as GDScript
		expect(script != null and script.can_instantiate(), "%s does not compile" % path)


func _test_autoloads() -> void:
	for singleton in AUTOLOADS:
		expect(get_node_or_null("/root/" + singleton) != null, "autoload '%s' is missing" % singleton)

	for entry in ProjectSettings.get_property_list():
		var key: String = entry.name
		if not key.begins_with("autoload/"):
			continue
		var singleton: String = key.trim_prefix("autoload/")
		var path: String = str(ProjectSettings.get_setting(key)).lstrip("*")
		var node := get_node_or_null("/root/" + singleton)
		expect(node != null, "autoload '%s' failed to instantiate (check %s)" % [singleton, path])
		if node == null:
			continue
		var script := node.get_script() as GDScript
		if script != null:
			var global_name := script.get_global_name()
			expect(global_name != singleton,
				"autoload script %s declares 'class_name %s' which hides the singleton" % [path, singleton])


## Audio is data: 15 BGM + 5 ambience layers + 10 one-shots, all named from JSON and played by
## AudioManager. These are the failures that never print an error - a renamed file silently
## stops the music, a lost `loop=true` import plays a track once and then goes quiet, and a
## sound nobody references is the `visual` field all over again.
func _test_audio_assets() -> void:
	for bus in ["BGM", "SFX"]:
		expect(AudioServer.get_bus_index(String(bus)) != -1, "音频总线 '%s' 不存在" % bus)

	var bgm: Dictionary = AudioManagerScript.BGM_TRACKS
	var amb: Dictionary = AudioManagerScript.AMBIENCE_TRACKS
	var sfx: Dictionary = AudioManagerScript.SFX_TRACKS

	for id in bgm:
		_check_audio_file(AudioManagerScript.BGM_DIR, String(bgm[id]), true, "BGM '%s'" % id)
	for id in amb:
		_check_audio_file(AudioManagerScript.SFX_DIR, String(amb[id]), true, "环境音 '%s'" % id)
	for id in sfx:
		_check_audio_file(AudioManagerScript.SFX_DIR, String(sfx[id]), false, "音效 '%s'" % id)

	expect(_ogg_names(AudioManagerScript.BGM_DIR).size() == bgm.size(),
		"audio/bgm 里的 ogg 数量与 BGM_TRACKS 不一致，有多余或漏登记的曲目")
	expect(_ogg_names(AudioManagerScript.SFX_DIR).size() == amb.size() + sfx.size(),
		"audio/sfx 里的 ogg 数量与 AMBIENCE_TRACKS + SFX_TRACKS 不一致")
	for file_name in _ogg_names(AudioManagerScript.BGM_DIR):
		expect(bgm.values().has(file_name.get_basename()), "audio/bgm/%s 没有登记在 BGM_TRACKS" % file_name)
	for file_name in _ogg_names(AudioManagerScript.SFX_DIR):
		expect(amb.values().has(file_name.get_basename()) or sfx.values().has(file_name.get_basename()),
			"audio/sfx/%s 没有登记在 AMBIENCE_TRACKS / SFX_TRACKS" % file_name)

	# Every declared track has to be reachable: menu music comes from MainMenuUI, UI sounds from
	# AudioManager's button hook, the rest from the scene and ending JSON.
	var used_bgm := {"menu": true}
	var used_amb := {}
	var used_sfx := {}
	var ending_moods := {}
	for scene_key in GameManager.scenes_data:
		var entry: Dictionary = GameManager.scenes_data[scene_key]
		var scene_bgm := String(entry.get("bgm", ""))
		expect(scene_bgm != "", "%s 没有 bgm——每一场都必须指定曲目" % String(scene_key))
		expect(bgm.has(scene_bgm), "%s 的 bgm '%s' 不在 BGM_TRACKS 里" % [String(scene_key), scene_bgm])
		used_bgm[scene_bgm] = true
		if entry.has("amb"):
			var amb_id := String(entry.get("amb", ""))
			expect(amb.has(amb_id), "%s 的 amb '%s' 不在 AMBIENCE_TRACKS 里" % [String(scene_key), amb_id])
			used_amb[amb_id] = true
		if entry.has("sfx"):
			var raw_sfx: Variant = entry.get("sfx")
			var sfx_list: Array = raw_sfx if raw_sfx is Array else [raw_sfx]
			expect(not sfx_list.is_empty(), "%s 的 sfx 是空列表——要么删掉这个键，要么写上音效 id" % String(scene_key))
			for value in sfx_list:
				var scene_sfx := String(value)
				expect(sfx.has(scene_sfx), "%s 的 sfx '%s' 不在 SFX_TRACKS 里" % [String(scene_key), scene_sfx])
				used_sfx[scene_sfx] = true

	for ending_value in GameManager.endings_data:
		var ending: Dictionary = ending_value
		var eid := String(ending.get("id", ""))
		var ending_bgm := String(ending.get("bgm", ""))
		expect(ending_bgm != "", "结局 '%s' 没有 bgm" % eid)
		expect(bgm.has(ending_bgm), "结局 '%s' 的 bgm '%s' 不在 BGM_TRACKS 里" % [eid, ending_bgm])
		used_bgm[ending_bgm] = true
		ending_moods[ending_bgm] = true
	expect(ending_moods.size() >= 5,
		"9 个结局只用了 %d 首不同曲目——重要结局要有明显的情绪区别" % ending_moods.size())

	for id in bgm:
		expect(used_bgm.has(String(id)), "BGM '%s' 没有任何场景或结局播放它" % id)
	for id in amb:
		expect(used_amb.has(String(id)), "环境音 '%s' 没有任何场景使用" % id)
	for id in sfx:
		expect(used_sfx.has(String(id)) or String(id) in AudioManagerScript.CODE_SFX_IDS,
			"音效 '%s' 既不在场景数据里也不被代码引用" % id)

	# The licence document is the only place a track's author, source page and licence live;
	# if it drifts from the files, the nine-field record is no longer true for some of them.
	var doc := FileAccess.get_file_as_string("res://docs/音频素材与授权.md")
	expect(doc != "", "docs/音频素材与授权.md 读不到，授权记录缺失")
	if doc != "":
		for id in bgm:
			expect(doc.contains("audio/bgm/" + String(bgm[id]) + AudioManagerScript.AUDIO_EXT),
				"授权文档没有登记 audio/bgm/%s%s" % [bgm[id], AudioManagerScript.AUDIO_EXT])
		for id in amb:
			expect(doc.contains("audio/sfx/" + String(amb[id]) + AudioManagerScript.AUDIO_EXT),
				"授权文档没有登记 audio/sfx/%s%s" % [amb[id], AudioManagerScript.AUDIO_EXT])
		for id in sfx:
			expect(doc.contains("audio/sfx/" + String(sfx[id]) + AudioManagerScript.AUDIO_EXT),
				"授权文档没有登记 audio/sfx/%s%s" % [sfx[id], AudioManagerScript.AUDIO_EXT])


func _check_audio_file(dir: String, file_name: String, should_loop: bool, label: String) -> void:
	var path := dir + file_name + AudioManagerScript.AUDIO_EXT
	var stream := load(path)
	expect(stream != null, "%s 的文件不存在或未导入：%s" % [label, path])
	if stream == null:
		return
	var ogg := stream as AudioStreamOggVorbis
	expect(ogg != null, "%s 不是 OGG Vorbis：%s" % [label, path])
	if ogg == null:
		return
	var want := "true" if should_loop else "false"
	var message := "%s 的 loop 应为 %s（丢了 import 设置就只播一遍）：%s" % [label, want, path]
	expect(ogg.loop == should_loop, message)


func _ogg_names(dir: String) -> Array:
	var names: Array = []
	var folder := DirAccess.open(dir)
	if folder == null:
		return names
	for file_name in folder.get_files():
		if file_name.ends_with(".ogg"):
			names.append(file_name)
	return names


## The scaling policy is what makes 2K show 2x and 4K 3x. Assert the numbers, because a stray
## `* 0.8` or a wrong clamp silently turns crisp pixels into blurry ones.
## Base 1280x720 (v2.0) leaves 1080p without any whole multiple - 1920/1280 = 1.5 - and that
## fractional step is what "fit" exists for, not a bug to snap away.
func _test_pixel_scale_policy() -> void:
	var cases := [
		[Vector2i(1920, 1080), 1],
		[Vector2i(2560, 1440), 2],
		[Vector2i(3840, 2160), 3],
		[Vector2i(7680, 4320), 6],
		[Vector2i(1366, 768), 1],
		[Vector2i(1280, 720), 1],
		[Vector2i(640, 360), 0],
	]
	for case in cases:
		var got: int = GameManager._scale_fitting(case[0])
		expect(got == case[1], "%s should scale %dx%d but picks %dx%d" % [str(case[0]), BASE_SIZE.x, BASE_SIZE.y, case[1], got])
	# 10240x5760 is 8 base canvases wide, so the only way this reads 6 is by being clamped.
	expect(GameManager._scale_fitting(Vector2i(10240, 5760)) == GameManager.MAX_PIXEL_SCALE,
		"scale should be capped at MAX_PIXEL_SCALE (%d)" % GameManager.MAX_PIXEL_SCALE)

	# Every pinned step the settings panel offers must be a whole multiple of the base canvas,
	# or the panel can ask for a size integer stretching cannot reach.
	for step in SettingsManager.SCALE_STEPS:
		if step == SettingsManager.SCALE_FIT or step == SettingsManager.SCALE_INT:
			continue
		var size := BASE_SIZE * int(step)
		expect(size.x % BASE_SIZE.x == 0 and size.y % BASE_SIZE.y == 0,
			"scale step %s is not a whole multiple of %s" % [step, str(BASE_SIZE)])
		expect(int(step) <= GameManager.MAX_PIXEL_SCALE,
			"scale step %s exceeds MAX_PIXEL_SCALE (%d)" % [step, GameManager.MAX_PIXEL_SCALE])

	# The promise the player gets on a fresh install: nothing resizes their window.
	var default_step := String(SettingsManager.DEFAULTS.scale_step)
	expect(default_step == SettingsManager.SCALE_FIT,
			"the default scale step should be '%s' so the window belongs to the player, got '%s'"
			% [SettingsManager.SCALE_FIT, default_step])

	# The grid mode's floor: one whole canvas, never zero.
	expect(GameManager.pixel_scale_for(Vector2i(500, 300)) == 1,
		"one whole canvas is the floor, got %d" % GameManager.pixel_scale_for(Vector2i(500, 300)))
	expect(GameManager.pixel_scale_for(Vector2i(1024, 768)) == 1,
		"a 1024x768 work area should pick 1x, got %d" % GameManager.pixel_scale_for(Vector2i(1024, 768)))

	# The startup window: the largest canvas-shaped box inside the work area. The old rule took the
	# largest *whole* multiple, which at a 640x360 base meant "fills a 1080p screen" and at
	# 1280x720 means "a 1280x720 window in the corner of one" - so it now fills, and the integer
	# discipline lives in the "整数倍" step instead. Table-tested because headless has no window to
	# measure; the windowed gate for the real thing is tools/window_probe.gd.
	for area in [Vector2i(1024, 768), Vector2i(500, 300), Vector2i(1512, 841),
			Vector2i(1920, 1080), Vector2i(2560, 1415), Vector2i(3024, 1684)]:
		var startup: Vector2i = GameManager.largest_canvas_for(area)
		expect(startup.x <= area.x and startup.y <= area.y,
				"the startup window %s hangs off a %s work area" % [str(startup), str(area)])
		var ratio: float = float(startup.x) / float(startup.y)
		expect(absf(ratio - float(BASE_SIZE.x) / float(BASE_SIZE.y)) < 0.02,
				"the startup window %s is no longer 16:9 (ratio %.4f)" % [str(startup), ratio])
		# Filling one axis is the difference between "the picture is as big as the screen allows"
		# and "the multiples happen to leave a margin" - v1.6's bug was a canvas nobody filled.
		expect(startup.x == area.x or startup.y == area.y,
				"a %s work area got a %s startup window: neither axis is filled" % [str(area), str(startup)])
		if area.x >= BASE_SIZE.x and area.y >= BASE_SIZE.y:
			expect(startup.x >= BASE_SIZE.x and startup.y >= BASE_SIZE.y,
					"a %s work area can show a whole canvas, but the startup window is %s" % [str(area), str(startup)])
	expect(GameManager.largest_canvas_for(Vector2i.ZERO) == BASE_SIZE,
		"with no display to measure, the startup size should be one canvas, got %s"
		% str(GameManager.largest_canvas_for(Vector2i.ZERO)))

	var work := Vector2i(1512, 841)
	var dragged_sizes := [
		Vector2i(1000, 700), Vector2i(1366, 768), Vector2i(2000, 500), Vector2i(641, 361),
		Vector2i(1512, 841), Vector2i(500, 300), Vector2i(900, 1200),
	]

	# "fit" is the whole point of v1.7: the size the player dragged to is the size they keep.
	# v1.6.1 snapped every one of these onto the pixel grid, which read as the game only being
	# playable at four sizes. The one exception is a window bigger than the display, where no
	# amount of keeping-it-alone helps: the canvas cannot be seen and the title bar is unreachable.
	for size in dragged_sizes:
		var kept: Vector2i = SettingsManager.window_target_for(size, SettingsManager.SCALE_FIT, work)
		if size.x <= work.x and size.y <= work.y:
			expect(kept == size, "'fit' must leave %s alone, maths says %s" % [str(size), str(kept)])
			continue
		expect(kept.x <= work.x and kept.y <= work.y,
				"'fit' left %s (%s) bigger than the work area %s" % [str(size), str(kept), str(work)])
		var asked := float(size.x) / float(size.y)
		expect(absf(float(kept.x) / float(kept.y) - asked) < 0.02,
				"'fit' pulled %s back to %s instead of keeping its shape" % [str(size), str(kept)])

	# The number from the player's screenshot, kept as its own case: 6x asked for 3840x2160 on a
	# 3024x1684 screen, macOS clamped only the height, and the settings panel hung off the right.
	var oversized: Vector2i = SettingsManager.window_target_for(
			Vector2i(3840, 2160), SettingsManager.SCALE_FIT, work)
	expect(oversized.x <= work.x and oversized.y <= work.y,
			"'fit' left %s bigger than the work area %s" % [str(oversized), str(work)])
	var want_ratio := 3840.0 / 2160.0
	var got_ratio := float(oversized.x) / float(oversized.y)
	expect(absf(got_ratio - want_ratio) < 0.01,
			"clamping %s to %s changed its shape: ratio %.4f vs %.4f"
			% [str(Vector2i(3840, 2160)), str(work), got_ratio, want_ratio])

	# A pinned step asks for that many canvases and is clamped the same way instead of being
	# allowed to hang off the screen; only a step that actually fits keeps whole-pixel stretching.
	for step in ["1", "2", "3", "4", "6"]:
		var exact := BASE_SIZE * int(step)
		var got: Vector2i = SettingsManager.window_target_for(Vector2i(800, 600), step, work)
		expect(got.x <= work.x and got.y <= work.y,
				"pinned %sx gives %s, bigger than work area %s" % [step, str(got), str(work)])
		var fits := exact.x <= work.x and exact.y <= work.y
		expect(SettingsManager.uses_grid(step, work) == fits,
				"pinned %sx should %s use whole-pixel stretching on a %s work area"
				% [step, "does" if fits else "cannot", str(work)])
		if fits:
			expect(got == exact, "pinned %sx should be exactly %s, got %s" % [step, str(exact), str(got)])
	expect(SettingsManager.uses_grid(SettingsManager.SCALE_FIT, work) == false,
			"'fit' must never claim whole-pixel stretching; the window size is not its choice")
	expect(SettingsManager.uses_grid(SettingsManager.SCALE_INT, work),
			"'int' is the mode that exists to keep whole pixels; it must ask for integer stretch")

	# "int" is v1.6.1's rule kept as an opt-in: the window lands on the grid, so that mode still
	# has no bars inside the client area. The maths is asserted here; what actually lands on a
	# real window is tools/window_probe.gd's job.
	#
	# Two work areas are needed since the base doubled: on the 1512x841 laptop every whole
	# multiple collapses to one canvas, which would let a broken rule pass unnoticed. The Retina
	# and 4K rows are what prove the ladder still has rungs.
	var snap_cases := [
		[Vector2i(1512, 841), Vector2i(1512, 841), Vector2i(1280, 720)],
		[Vector2i(1512, 841), Vector2i(1000, 700), Vector2i(1280, 720)],
		[Vector2i(1512, 841), Vector2i(2000, 500), Vector2i(1280, 720)],
		[Vector2i(1512, 841), Vector2i(3024, 1684), Vector2i(1280, 720)],
		[Vector2i(3024, 1684), Vector2i(3024, 1684), Vector2i(2560, 1440)],
		[Vector2i(3024, 1684), Vector2i(2560, 1440), Vector2i(2560, 1440)],
		[Vector2i(3024, 1684), Vector2i(2000, 900), Vector2i(1280, 720)],
		[Vector2i(3024, 1684), Vector2i(500, 300), Vector2i(1280, 720)],
		[Vector2i(3840, 2160), Vector2i(3840, 2160), Vector2i(3840, 2160)],
		[Vector2i(3840, 2160), Vector2i(2600, 1500), Vector2i(2560, 1440)],
		[Vector2i(3840, 2160), Vector2i(1400, 1000), Vector2i(1280, 720)],
		# 1080p has no whole multiple of this base above 1x: 1920/1280 = 1.5, and "int" gives up
		# the rest of the screen rather than splitting pixels. That is the documented trade-off.
		[Vector2i(1920, 1080), Vector2i(1920, 1080), Vector2i(1280, 720)],
	]
	for case in snap_cases:
		var snapped: Vector2i = SettingsManager.window_target_for(
				case[1], SettingsManager.SCALE_INT, case[0])
		expect(snapped == case[2], "work area %s, dragged to %s: 'int' should snap to %s, maths says %s"
			% [str(case[0]), str(case[1]), str(case[2]), str(snapped)])

	# Snapping waits for the size to stop moving. Too few frames and it fights the drag; too
	# many and the windowed gate reads "not snapped yet" and reports a false failure.
	var settle := RegEx.new()
	settle.compile("SETTLE_FRAMES := ([0-9]+)")
	var probe_found := settle.search(_read_file("res://tools/window_probe.gd"))
	expect(probe_found != null, "tools/window_probe.gd has no SETTLE_FRAMES to compare the snap delay against")
	if probe_found != null:
		expect(GameManager.WINDOW_SNAP_FRAMES < int(probe_found.get_string(1)),
			"WINDOW_SNAP_FRAMES=%d is not below window_probe's SETTLE_FRAMES=%s, so the gate cannot see the snap"
			% [GameManager.WINDOW_SNAP_FRAMES, probe_found.get_string(1)])
	expect(GameManager.WINDOW_SNAP_FRAMES > 1,
		"WAIT %d frame(s): snapping that eagerly fires on every frame of a drag" % GameManager.WINDOW_SNAP_FRAMES)

	# The window belongs to us on desktop only. On Web it belongs to the page: sizing it shrinks
	# the engine viewport inside a canvas that stays where the browser put it, which is how the
	# first v1.8 browser build drew the game 640x360 in the corner of a 1242x1326 canvas.
	for ours in [["macos", true], ["windows", true], ["linux", true], ["web", false], ["headless", false]]:
		expect(GameManager.window_is_ours(String(ours[0])) == bool(ours[1]),
			"platform '%s' should %s own the window size" % [ours[0], "" if bool(ours[1]) else "not"])
	expect(GameManager.manages_window() == false,
		"the self-check runs headless, where no window policy may run at all")


# -------------------------------------------------------------------------- settings model

func _test_settings_model() -> void:
	expect(SettingsManager.defaults() == SettingsManager.DEFAULTS,
		"defaults() must hand back an exact copy of DEFAULTS")

	# Clamping is the only defence against a hand-edited settings.json.
	var clamp_cases := [
		["master_volume", 999, 100],
		["master_volume", -20, 0],
		["fps_cap", 45, SettingsManager.DEFAULTS.fps_cap],
		["font_size", "giant", SettingsManager.DEFAULTS.font_size],
		["scale_step", "5", SettingsManager.DEFAULTS.scale_step],
		["typewriter", "turbo", SettingsManager.DEFAULTS.typewriter],
		["language", "fr", SettingsManager.DEFAULTS.language],
	]
	for case in clamp_cases:
		var got: Variant = SettingsManager._clamp_value(String(case[0]), case[1])
		expect(got == case[2], "_clamp_value('%s', %s) gave %s, expected %s" % [case[0], str(case[1]), str(got), str(case[2])])

	# The value tables the panel walks must all be usable.
	for bound in [MIN_FONT, MAX_FONT]:
		expect(bound % SettingsManager.FONT_GRID == 0,
			"the font band itself is off-grid (%d); it would demand a size the font cannot draw evenly" % bound)
	for step in SettingsManager.FONT_STEPS:
		expect(SettingsManager.FONT_TABLE.has(step), "FONT_TABLE has no '%s' step" % step)
		var table: Dictionary = SettingsManager.FONT_TABLE[step]
		for kind in ["title", "speaker", "body", "button", "hud", "dense", "meta"]:
			var px: int = int(table.get(kind, 0))
			expect(px >= MIN_FONT and px <= MAX_FONT, "%s/%s is %d, outside %d-%d" % [step, kind, px, MIN_FONT, MAX_FONT])
			expect(px % SettingsManager.FONT_GRID == 0,
				"%s/%s is %d px, not a multiple of the font's %dpx grid" % [step, kind, px, SettingsManager.FONT_GRID])
		# large is the step that has historically overflowed the panels; keep it ordered.
		expect(table.body < table.title, "%s: body %d is not below title %d" % [step, table.body, table.title])
		expect(table.body <= table.speaker, "%s: body %d exceeds speaker %d" % [step, table.body, table.speaker])

	for step in SettingsManager.TYPEWRITER_STEPS:
		expect(SettingsManager.TYPEWRITER_DELAY.has(step), "no delay for typewriter '%s'" % step)
		var delay: float = float(SettingsManager.TYPEWRITER_DELAY[step])
		expect(delay > 0.0, "typewriter '%s' is %f; a 0-length tween never fires its callback" % [step, delay])
	# The steps are named as a speed ladder, so they have to actually be one: slow > normal >
	# fast > instant. Two steps sharing a value makes a settings row a lie.
	for i in range(1, SettingsManager.TYPEWRITER_STEPS.size()):
		var slower: float = float(SettingsManager.TYPEWRITER_DELAY[SettingsManager.TYPEWRITER_STEPS[i - 1]])
		var faster: float = float(SettingsManager.TYPEWRITER_DELAY[SettingsManager.TYPEWRITER_STEPS[i]])
		var pair: String = "%s / %s" % [SettingsManager.TYPEWRITER_STEPS[i - 1], SettingsManager.TYPEWRITER_STEPS[i]]
		expect(slower > faster, "typewriter %s: %f is not slower than %f" % [pair, slower, faster])
	for lc in SettingsManager.LANGUAGES:
		expect(FileAccess.file_exists("res://data/i18n/%s.json" % lc), "no catalogue for locale '%s'" % lc)
	for cap in SettingsManager.FPS_CAPS:
		expect(SettingsManager._clamp_value("fps_cap", cap) == cap, "%d FPS should survive clamping" % cap)

	# Live effects, not just stored numbers. The body size is read here rather than restated, so
	# re-tuning FONT_TABLE does not need a matching edit in this gate.
	SettingsManager.set_value("font_size", "normal")
	var body_normal := SettingsManager.font_px("body")
	SettingsManager.set_value("font_size", "large")
	expect(SettingsManager.font_px("body") > body_normal,
		"'large' body is %d px, not bigger than 'normal' (%d px)"
		% [SettingsManager.font_px("body"), body_normal])
	SettingsManager.set_value("typewriter", "fast")
	expect(SettingsManager.typewriter_delay() == 0.03, "fast should be 0.03s/char, got %f" % SettingsManager.typewriter_delay())
	SettingsManager.set_value("language", "en")
	expect(SettingsManager.locale() == "en", "locale should be en")
	expect(SettingsManager.t("set.title") == "Settings", "English catalogue gave '%s'" % SettingsManager.t("set.title"))
	SettingsManager.set_value("language", "zh")
	expect(SettingsManager.t("set.title") == "设置", "Chinese catalogue gave '%s'" % SettingsManager.t("set.title"))
	SettingsManager.reset_to_defaults()
	expect(SettingsManager.values == SettingsManager.DEFAULTS,
		"reset_to_defaults() left %s behind" % str(SettingsManager.values))

	# Persistence: what is saved must be what is reloaded. set_value() writes on its own, so the
	# in-memory value is changed behind its back - only the file can put 25 back.
	SettingsManager.set_value("master_volume", 25)
	SettingsManager.values["master_volume"] = 80
	SettingsManager.load_settings()
	expect(int(SettingsManager.values["master_volume"]) == 25,
		"settings.json round-trip lost master_volume (got %s)" % str(SettingsManager.values["master_volume"]))
	SettingsManager.reset_to_defaults()

	# An unknown key must not become a setting the apply step cannot understand.
	var before: Dictionary = SettingsManager.defaults()
	SettingsManager.set_value("not_a_setting", 3)
	expect(SettingsManager.defaults() == before, "set_value() accepted an unknown key")


# ------------------------------------------------------------------------- localisation

func _test_i18n() -> void:
	var tables := SettingsManager.string_tables()
	expect(tables.has("zh") and tables.has("en"), "expected zh + en catalogues, got %s" % str(tables.keys()))
	var zh: Dictionary = tables.get("zh", {})
	var en: Dictionary = tables.get("en", {})

	expect(zh.size() >= 90, "the UI catalogue shrank to %d keys" % zh.size())
	expect(zh.keys() == en.keys(), "zh/en key sets differ: %s" % str(_symmetric_difference(zh, en)))

	var key_regex := RegEx.new()
	key_regex.compile(FORMAT_PATTERN)
	for key in zh:
		var zh_text := String(zh[key])
		expect(zh_text != "", "'%s' is empty" % key)
		expect(String(en.get(key, "")) != "", "'%s' is empty in en" % key)
		var zh_forms := _matches(key_regex, zh_text)
		var en_forms := _matches(key_regex, String(en.get(key, "")))
		expect(zh_forms == en_forms,
			"'%s' formats differ: zh %s vs en %s" % [key, str(zh_forms), str(en_forms)])

	# Missing keys fall through as the key itself - a visible string, never a blank panel.
	expect(SettingsManager.t("nothing.not_here") == "nothing.not_here",
		"an unknown key should read back as itself, got '%s'" % SettingsManager.t("nothing.not_here"))
	expect(not SettingsManager.has_string("nothing.not_here"), "has_string() lied about a missing key")

	# Every dotted literal in scripts/ must exist in the catalogue, or the panel shows the key.
	var used := 0
	for path in _collect_files("res://scripts", ["gd"]):
		for found in _matches(_key_regex(), _read_file(path)):
			used += 1
			expect(SettingsManager.has_string(found), "%s uses undefined i18n key '%s'" % [path, found])
	expect(used >= 40, "only %d i18n keys referenced from scripts - the scan is broken" % used)

	# Keys built at runtime by concatenation ("cam." + cam, "time." + raw) are invisible to the
	# literal scan above, so check the values the shipped scene data actually feeds them.
	for entry in GameManager.scenes_data.values():
		var cam := String(entry.get("cam", ""))
		if cam != "" and cam != "cat":
			expect(SettingsManager.has_string("cam." + cam), "camera '%s' has no label" % cam)
		var raw_time := String(entry.get("time", ""))
		if raw_time != "":
			expect(SettingsManager.has_string("time." + raw_time), "time '%s' has no translation" % raw_time)


func _matches(regex: RegEx, text: String) -> Array:
	var out: Array = []
	for m in regex.search_all(text):
		out.append(m.get_string(1))
	return out


func _key_regex() -> RegEx:
	var regex := RegEx.new()
	regex.compile(KEY_PATTERN)
	return regex


func _symmetric_difference(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for key in a.keys():
		if not b.has(key):
			out.append("only zh: " + String(key))
	for key in b.keys():
		if not a.has(key):
			out.append("only en: " + String(key))
	return out


# ------------------------------------------------------------------------------ keybinds

func _test_keybinds() -> void:
	for action in SettingsManager.REBINDABLE_ACTIONS:
		expect(InputMap.has_action(action), "InputMap has no '%s' action" % action)
		expect(InputMap.action_get_events(action).size() > 0, "'%s' has no binding" % action)
		expect(SettingsManager.key_events(action).size() > 0, "'%s' has no stored binding" % action)

	# advance must keep mouse + Space + Enter out of the box, or a click cannot move dialogue.
	expect(SettingsManager.key_events(SettingsManager.ACTION_ADVANCE).size() == 3,
		"advance has %d default bindings, expected 3" % SettingsManager.key_events(SettingsManager.ACTION_ADVANCE).size())

	# A key binds to one action only: re-binding F5 must take it away from quick_save.
	var f5 := InputEventKey.new()
	f5.physical_keycode = KEY_F5
	expect(_action_has_key("quick_save", KEY_F5), "F5 should start bound to quick_save")
	expect(SettingsManager.bind_event(SettingsManager.ACTION_ADVANCE, f5), "binding F5 to advance failed")
	expect(_action_has_key(SettingsManager.ACTION_ADVANCE, KEY_F5), "F5 never reached advance")
	expect(not _action_has_key("quick_save", KEY_F5), "F5 stayed on quick_save after rebinding")

	SettingsManager.reset_keybind(SettingsManager.ACTION_QUICK_SAVE)
	expect(_action_has_key("quick_save", KEY_F5), "reset_keybind() did not restore F5")

	# Round-tripping through the saved form, because the file is the only durable shape.
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_RIGHT
	var entry := SettingsManager.event_to_dict(mouse)
	expect(not entry.is_empty(), "a mouse button did not serialise")
	var back := SettingsManager._event_from_dict(entry)
	expect(back is InputEventMouseButton, "a mouse binding did not deserialise")
	expect(SettingsManager._event_from_dict({"type": "nonsense"}) == null,
		"_event_from_dict should reject an unknown type")
	# InputEvent itself is abstract in 4.4, so the "unbindable" case uses a concrete motion event.
	expect(SettingsManager.event_to_dict(InputEventMouseMotion.new()).is_empty(),
		"an unbindable event serialised anyway")

	expect(SettingsManager.action_labels("quick_save").contains("F5"),
		"quick_save reads as '%s'" % SettingsManager.action_labels("quick_save"))
	SettingsManager.reset_to_defaults()
	expect(_action_has_key(SettingsManager.ACTION_ADVANCE, KEY_SPACE), "Space was not restored to advance")
	expect(_action_has_key("pause_menu", KEY_ESCAPE), "Escape was not restored to the pause menu")


func _action_has_key(action: String, keycode: int) -> bool:
	for event in InputMap.action_get_events(action):
		var key := event as InputEventKey
		if key != null and (key.physical_keycode == keycode or key.keycode == keycode):
			return true
	return false


# --------------------------------------------------------------------------- save files

func _test_save_files() -> void:
	# The version stamped into a save file is copied from state.meta.version and never validated on
	# load, so a wrong one produces no error - only saves that claim to come from the previous
	# release. Raising GAME_VERSION without raising this is the drift nobody would notice.
	expect(String(GameManager.state.meta.version) == GameManager.GAME_VERSION,
		"state.meta.version '%s' != GAME_VERSION '%s' - saves would be stamped with the wrong release"
		% [String(GameManager.state.meta.version), GameManager.GAME_VERSION])

	# 1-based slot paths: an earlier draft looped 0..MAX and read the wrong file.
	expect(StateManager._path(1) == "user://save_slot_1.json", "slot 1 writes to '%s'" % StateManager._path(1))
	expect(StateManager._path(StateManager.MAX_SAVE_SLOTS).ends_with("5.json"),
		"the last slot path is '%s'" % StateManager._path(StateManager.MAX_SAVE_SLOTS))
	expect(not StateManager.save_game(0), "slot 0 must be refused")
	expect(not StateManager.save_game(StateManager.MAX_SAVE_SLOTS + 1), "a slot past MAX_SAVE_SLOTS must be refused")

	GameManager.reset_state()
	GameManager.state.vars["trust"] = 42
	GameManager.state.flags = ["opened_window"]
	GameManager.state.ending_gallery = ["survivor"]
	expect(StateManager._write_state(PROBE_SAVE), "the probe save could not be written")

	GameManager.reset_state()
	GameManager.state.ending_gallery = ["adopted"]
	expect(StateManager._read_and_apply(PROBE_SAVE), "the probe save could not be read back")
	expect(int(GameManager.state.vars.trust) == 42, "trust restored as %s" % str(GameManager.state.vars.trust))
	expect("opened_window" in GameManager.state.flags, "flags were not restored")
	# The gallery is a collection record: loading an older save must not un-earn an ending.
	expect("survivor" in GameManager.state.ending_gallery and "adopted" in GameManager.state.ending_gallery,
		"ending_gallery should merge, got %s" % str(GameManager.state.ending_gallery))

	# A hand-edited or older file may carry keys this build does not know.
	_write_raw(PROBE_SAVE, '{"state": {"vars": {"trust": 7, "mystery": 9}, "flags": "not an array"}}')
	GameManager.reset_state()
	expect(StateManager._read_and_apply(PROBE_SAVE), "a partial save should still load")
	expect(not GameManager.state.vars.has("mystery"), "an unknown var leaked into the state")
	expect(GameManager.state.flags is Array, "a non-array flags field should fall back to []")

	var scene_before := String(GameManager.state.meta.scene)
	_write_raw(PROBE_SAVE, '{"state": {"meta": {"scene": "missing"}, "vars": {"trust": 99}}}')
	expect(not StateManager._read_and_apply(PROBE_SAVE, true), "a save pointing to a missing scene reported success")
	expect(GameManager.state.meta.scene == scene_before and GameManager.state.vars.trust == 7,
		"rejecting a save should leave the current run intact")
	_write_raw(PROBE_SAVE, '{"meta": {"scene": "s1_01"}, "vars": {"trust": [], "health": 125}}')
	expect(StateManager._read_and_apply(PROBE_SAVE, true, true), "a legacy snapshot should still load")
	expect(GameManager.state.vars.trust == 7 and GameManager.state.vars.health == 100,
		"invalid stat types and out-of-range values should not reach the live state")
	GameManager.start_new_game()
	expect(not StateManager._read_and_apply(PROBE_SAVE, true, true),
		"a fresh run should not roll back into a previous run")
	expect(StateManager._write_state(PROBE_SAVE), "saving over an existing file failed")
	expect(StateManager._read_and_apply(PROBE_SAVE, true, true), "the new snapshot should belong to the current run")

	_write_raw(PROBE_SAVE, "this is not json")
	expect(not StateManager._read_and_apply(PROBE_SAVE), "a corrupt save reported success")
	DirAccess.remove_absolute(PROBE_SAVE)
	expect(not StateManager._read_and_apply(PROBE_SAVE), "a missing save reported success")
	GameManager.reset_state()

	# What the save list reads for every row.
	var meta := StateManager.get_slot_info(StateManager.AUTO_SLOT)
	expect(meta is Dictionary, "get_slot_info must always answer with a Dictionary")


# --------------------------------------------------------------------------- endings

func _test_ending_data() -> void:
	var endings: Array = GameManager.endings_data
	expect(endings.size() == 9, "%d endings defined, expected 9" % endings.size())
	var priorities := {}
	var ids := {}
	for entry in endings:
		var ending: Dictionary = entry
		var eid := String(ending.get("id", ""))
		expect(eid != "", "an ending has no id")
		expect(not ids.has(eid), "duplicate ending id '%s'" % eid)
		ids[eid] = true
		for field in ["priority", "title", "cat_text", "echo_text", "conditions"]:
			expect(ending.has(field), "'%s' has no %s" % [eid, field])
		# English prose ships beside the Chinese, or the EN build shows Chinese mid-sentence.
		for field in ["title_en", "cat_text_en", "echo_text_en"]:
			expect(String(ending.get(field, "")).length() > 0, "'%s' has no %s" % [eid, field])
		var priority := int(ending.get("priority", 0))
		expect(not priorities.has(priority), "priority %d is used by '%s' and '%s'" % [priority, priorities.get(priority, "?"), eid])
		priorities[priority] = eid

	expect(ids.has("survivor") and ids.has("death"), "the fallback and death endings must both exist")
	expect(EndingJudge.judge(GameManager.state, endings) != "", "no ending matched a fresh state")

	# Ending thresholds are written as operator strings; the judge only understands the
	# handful GameManager implements, so a typo there silently locks an ending forever.
	var condition_regex := RegEx.new()
	condition_regex.compile(CONDITION_PATTERN)
	for entry in endings:
		var ending: Dictionary = entry
		var vars_conditions: Dictionary = ending.get("conditions", {}).get("vars", {})
		for key in vars_conditions:
			var expr := String(vars_conditions[key])
			expect(condition_regex.search(expr) != null,
				"ending '%s' has an unreadable condition '%s' on '%s'" % [String(ending.id), expr, key])


# ------------------------------------------------------------------- narrative graph

## Where each flag can come from: a choice the player makes, or a 回照 variant that matched when
## the scene was entered. Returned as flag -> provenance so a failure names the place to fix.
func _collect_flag_grants() -> Dictionary:
	var grants := {}
	for scene_id in GameManager.scenes_data:
		var entry: Dictionary = GameManager.scenes_data[scene_id]
		for choice_entry in entry.get("choices", []):
			var choice: Dictionary = choice_entry
			for flag in choice.get("effects", {}).get("flags_add", []):
				grants[String(flag)] = "%s 的选项「%s」" % [scene_id, String(choice.get("text", ""))]
		var variants: Dictionary = entry.get("variants", {})
		for variant_key in variants:
			var variant: Dictionary = variants[variant_key]
			for flag in (variant.get("effects", {}) as Dictionary).get("flags_add", []):
				grants[String(flag)] = "%s 的回照变体 '%s'" % [scene_id, variant_key]
	return grants


## The other half of the same question: which flags anything ever asks for. GameManager.has_flag()
## is called from exactly two places - the condition parser and the ending judge - so this walk
## over conditions plus the endings' required/forbidden lists is the complete set of readers.
func _collect_flag_readers() -> Dictionary:
	var readers := {}
	for scene_id in GameManager.scenes_data:
		var entry: Dictionary = GameManager.scenes_data[scene_id]
		for choice_entry in entry.get("choices", []):
			var choice: Dictionary = choice_entry
			_note_flag_read(String(choice.get("condition", "")),
				"%s 的选项「%s」" % [scene_id, String(choice.get("text", ""))], readers)
		var variants: Dictionary = entry.get("variants", {})
		for variant_key in variants:
			_note_flag_read(String((variants[variant_key] as Dictionary).get("condition", "")),
				"%s 的回照变体 '%s'" % [scene_id, variant_key], readers)
	for ending_entry in GameManager.endings_data:
		var ending: Dictionary = ending_entry
		var eid := String(ending.get("id", ""))
		for list_key in FLAG_CONDITION_KEYS:
			for flag in (ending.get("conditions", {}) as Dictionary).get(list_key, []):
				readers[String(flag)] = "结局 '%s' 的 %s" % [eid, list_key]
	return readers


func _note_flag_read(condition: String, where: String, readers: Dictionary) -> void:
	if condition == "":
		return
	var regex := RegEx.new()
	regex.compile("flags\\.!?([a-z_]+)")
	for found in regex.search_all(condition):
		var flag := String(found.get_string(1))
		if not readers.has(flag):
			readers[flag] = where


## Entry effects re-run every time a scene loads (quick load, language switch), so an effect that
## moved a number could be farmed by pressing F9 on an echo scene. Flags only, and a variant with
## no condition fires on every entry.
func _check_variant_definitions(scene_id: String, entry: Dictionary) -> void:
	var variants: Dictionary = entry.get("variants", {})
	for variant_key in variants:
		var variant: Dictionary = variants[variant_key]
		var effects: Dictionary = variant.get("effects", {})
		for key in effects:
			expect(String(key) in SceneControllerScript.ENTRY_EFFECT_KEYS,
				"%s variant '%s' 带了 '%s'：进场效果每次读档都会重算，只有 flags 能放这里" % [scene_id, variant_key, key])
		expect(String(variant.get("condition", "")) != "",
			"%s variant '%s' 没有 condition，会永远生效" % [scene_id, variant_key])


## The graph a run actually walks. Act 7 used to sit in data/scenes with nothing pointing at it
## and the game still "worked" - a run just ended one act early, no error anywhere. Nine
## endings, four of them unreachable. These are the assertions that make that silent hole
## impossible; the exhaustive "is this ending really winnable" answer stays in
## tools/reachability.py, which enumerates every path.
func _test_narrative_reachability() -> void:
	var data: Dictionary = GameManager.scenes_data
	var sentinel := SceneControllerScript.ENDING_SENTINEL
	var grants := _collect_flag_grants()
	var epilogues := {}

	for ending_entry in GameManager.endings_data:
		var ending: Dictionary = ending_entry
		var eid := String(ending.get("id", ""))
		var conditions: Dictionary = ending.get("conditions", {})
		for flag in conditions.get("flags_required", []):
			expect(grants.has(String(flag)),
				"结局 '%s' 需要标记 '%s'，但没有任何选择或回照变体会给出它" % [eid, flag])
		for flag in conditions.get("flags_forbidden", []):
			expect(grants.has(String(flag)),
				"结局 '%s' 排除标记 '%s'，但它永远不会出现，这条排除是死代码" % [eid, flag])
		for var_name in conditions.get("vars", {}):
			expect(String(var_name) in STATE_VAR_NAMES, "结局 '%s' 判定未知变量 '%s'" % [eid, var_name])

		var epilogue := String(ending.get("epilogue", ""))
		if epilogue == "":
			# death is the fail-safe card; every other ending owes the player an Act 7 scene.
			expect(eid == "death", "结局 '%s' 没有终幕场景 epilogue" % eid)
			continue
		expect(data.has(epilogue), "结局 '%s' 的终幕 '%s' 不存在" % [eid, epilogue])
		expect(not epilogues.has(epilogue), "%s 同时是 '%s' 和 '%s' 的终幕" % [epilogue, epilogues.get(epilogue, "?"), eid])
		epilogues[epilogue] = eid
		var tail := String((data.get(epilogue, {}) as Dictionary).get("next", sentinel))
		expect(tail == sentinel, "终幕 %s 的 next 应为 %s，实际是 '%s'" % [epilogue, sentinel, tail])

	var edges := {}
	for scene_id in data:
		var entry: Dictionary = data[scene_id]
		var targets: Array = []
		for choice_entry in entry.get("choices", []):
			targets.append(String((choice_entry as Dictionary).get("next", "")))
		if targets.is_empty():
			targets.append(String(entry.get("next", "")))
		var resolved: Array = []
		for target in targets:
			if target == sentinel:
				# The sentinel means "whichever epilogue the ending judge picks".
				resolved.append_array(epilogues.keys())
			elif data.has(target):
				resolved.append(target)
		edges[scene_id] = resolved

		# A gated choice can disappear; if all of them disappear the player has no way on.
		var choices: Array = entry.get("choices", [])
		if not choices.is_empty():
			var ungated := 0
			for choice_entry in choices:
				var choice: Dictionary = choice_entry
				if String(choice.get("condition", "")) == "":
					ungated += 1
				_check_choice_hint(String(scene_id), choice)
			expect(ungated > 0, "%s 的每个选项都被 condition 挡住了，玩家会卡在这里" % scene_id)
		_check_variant_definitions(String(scene_id), entry)
		_check_variants_partition(String(scene_id), entry)
		_check_condition_vocabulary(String(scene_id), entry, grants)

	# Breadth-first from the opening scene over every edge the data declares.
	var seen := {START_SCENE: true}
	var queue: Array = [START_SCENE]
	while not queue.is_empty():
		for target in edges.get(String(queue.pop_front()), []):
			if not seen.has(target):
				seen[String(target)] = true
				queue.append(target)
	for scene_id in data:
		expect(seen.has(scene_id), "场景 %s 从 %s 走不到，它是死数据" % [scene_id, START_SCENE])


## Conditions are written by hand, so every name in one has to exist: a typo like
## flags.trust_humen reads as "never true" and silently deletes an ending.
func _check_condition_vocabulary(scene_id: String, entry: Dictionary, grants: Dictionary) -> void:
	var conditions: Array = []
	for choice_entry in entry.get("choices", []):
		var condition := String((choice_entry as Dictionary).get("condition", ""))
		if condition != "":
			conditions.append(condition)
	var variants: Dictionary = entry.get("variants", {})
	for variant_key in variants:
		conditions.append(String(variants[variant_key].get("condition", "")))

	var flag_regex := RegEx.new()
	flag_regex.compile("flags\\.!?([a-z_]+)")
	var var_regex := RegEx.new()
	var_regex.compile("vars\\.([a-z_]+)")
	var heart_regex := RegEx.new()
	heart_regex.compile("npc\\.heart\\s*(?:>=|<=|>|<)\\s*([0-9]+)")

	for condition in conditions:
		for found in flag_regex.search_all(condition):
			expect(grants.has(found.get_string(1)),
				"%s 的条件引用了从未出现的标记 'flags.%s'" % [scene_id, found.get_string(1)])
		for found in var_regex.search_all(condition):
			expect(found.get_string(1) in STATE_VAR_NAMES,
				"%s 的条件引用了未知变量 'vars.%s'" % [scene_id, found.get_string(1)])
		for found in heart_regex.search_all(condition):
			expect(int(found.get_string(1)) in EndingJudge.HEART_THRESHOLDS,
				"%s 用了心软阈值 %s，EndingJudge.HEART_THRESHOLDS 里没有它" % [scene_id, found.get_string(1)])


## 回照 variants stack their extra beats, so for any state exactly one must match: overlapping
## ranges show two blocks of text, a gap shows none. Both directions are checked at the range
## boundaries, which is where a mistake can only ever appear.
func _check_variants_partition(scene_id: String, entry: Dictionary) -> void:
	var variants: Dictionary = entry.get("variants", {})
	if variants.is_empty():
		return
	var ranges: Array = []
	var flags_seen: Array = []
	var mixed := false
	for variant_key in variants:
		var condition := String(variants[variant_key].get("condition", ""))
		if condition.contains("npc.heart"):
			if condition.contains("flags."):
				mixed = true
			ranges.append(_heart_range(condition))
		elif condition.contains("flags."):
			var bang := condition.begins_with("flags.!")
			var flag := condition.replace("flags.!", "").replace("flags.", "")
			flags_seen.append([flag, not bang])
		else:
			mixed = true

	if mixed:
		# Mixing senses per-variant is fine; only an all-one-sense set can be proven complete.
		expect(not ranges.is_empty() or not flags_seen.is_empty(), "%s: variant 条件读不出变量" % scene_id)
		return

	if not ranges.is_empty():
		var probes := {0: true, HEART_MAX: true}
		for item in ranges:
			var span: Vector2i = item
			expect(span.x <= span.y, "%s: 变体区间 %s 是空集" % [scene_id, str(span)])
			for probe in [span.x - 1, span.x, span.x + 1, span.y - 1, span.y, span.y + 1]:
				if probe >= 0 and probe <= HEART_MAX:
					probes[probe] = true
		for probe in probes:
			expect(_heart_hits(ranges, probe) == 1,
				"%s: 心软 %d 命中 %d 个变体（应恰好 1 个，否则文字会叠加或缺失）" % [scene_id, probe, _heart_hits(ranges, probe)])
	elif not flags_seen.is_empty():
		for pair in flags_seen:
			var complement := false
			for other in flags_seen:
				if other[0] == pair[0] and other[1] != pair[1]:
					complement = true
			expect(complement, "%s: 变体引用标记 '%s' 却没有反面变体，两种情况会叠加或缺失" % [scene_id, pair[0]])


func _heart_range(condition: String) -> Vector2i:
	var regex := RegEx.new()
	regex.compile("npc\\.heart\\s*(>=|<=|>|<)\\s*([0-9]+)")
	var lo := 0
	var hi := HEART_MAX
	for found in regex.search_all(condition):
		var value := found.get_string(2).to_int()
		match found.get_string(1):
			">=":
				lo = maxi(lo, value)
			">":
				lo = maxi(lo, value + 1)
			"<=":
				hi = mini(hi, value)
			"<":
				hi = mini(hi, value - 1)
	return Vector2i(lo, hi)


func _heart_hits(ranges: Array, heart: int) -> int:
	var hits := 0
	for item in ranges:
		var span: Vector2i = item
		if span.x <= heart and heart <= span.y:
			hits += 1
	return hits


## The hint has to say exactly what the effects do - both directions. A number in the hint that
## the effects never apply is a lie to the player; a number the effects apply that the hint
## never mentions is how a +12 goes missing from the 心软 economy and nobody notices.
func _check_choice_hint(scene_id: String, choice: Dictionary) -> void:
	var hint := String(choice.get("hint", ""))
	var label := String(choice.get("text", "?"))
	var effects: Dictionary = choice.get("effects", {})

	for key in effects:
		expect(String(key) in GameManager.CHOICE_EFFECT_KEYS,
			"%s「%s」写了未知效果键 '%s'，引擎会静默忽略它" % [scene_id, label, key])

	var promised := _hint_numbers(hint, "|".join(PackedStringArray(HINT_LABELS.keys())))
	var actual := {}
	for name_key in effects.get("vars", {}):
		actual[String(name_key)] = int((effects["vars"] as Dictionary)[name_key])
	if (effects.get("npc", {}) as Dictionary).has("heart"):
		actual["heart"] = int((effects["npc"] as Dictionary)["heart"])
	_compare_promised(scene_id, label, "变量", promised, actual)

	var promised_flags: Array = []
	for flag in FLAG_HINT_LABELS:
		if String(FLAG_HINT_LABELS[flag]) in hint:
			promised_flags.append(String(flag))
	var actual_flags: Array = []
	for flag in effects.get("flags_add", []):
		actual_flags.append(String(flag))
	for flag in promised_flags:
		expect(flag in actual_flags,
			"%s「%s」hint 说了「%s」，effects 却没给 '%s'" % [scene_id, label, FLAG_HINT_LABELS[flag], flag])
	for flag in actual_flags:
		expect(flag in promised_flags,
			"%s「%s」给了标记 '%s'，hint 却没告诉玩家（FLAG_HINT_LABELS 里是「%s」）"
			% [scene_id, label, flag, String(FLAG_HINT_LABELS.get(flag, "（这张表还没有这一条）"))])

	var id_regex := RegEx.new()
	id_regex.compile(HINT_IDENTIFIER_RE)
	for found in id_regex.search_all(hint):
		expect(false, "%s「%s」hint 里出现内部标识 '%s'——玩家读到的是变量名，不是后果"
			% [scene_id, label, found.get_string(0)])


func _hint_numbers(text: String, labels: String) -> Dictionary:
	var regex := RegEx.new()
	regex.compile("(%s)\\s*([+\\-−])\\s*([0-9]+)" % labels)
	var out := {}
	for found in regex.search_all(text):
		var amount := found.get_string(3).to_int()
		if found.get_string(2) != "+":
			amount = -amount
		var key := found.get_string(1)
		out[String(HINT_LABELS.get(key, key))] = amount
	return out


func _compare_promised(scene_id: String, label: String, what: String, promised: Dictionary, actual: Dictionary) -> void:
	for key in promised:
		expect(int(actual.get(key, 0)) == int(promised[key]),
			"%s「%s」hint 说 %s %s %+d，实际 %+d" % [scene_id, label, what, key, promised[key], actual.get(key, 0)])
	for key in actual:
		expect(promised.has(key), "%s「%s」实际改了 %s %s %+d，hint 没提" % [scene_id, label, what, key, actual[key]])


# --------------------------------------------------------------------------- narrative promises

## The dead-flag half of the promise problem: the data hands the player a flag and nothing ever
## asks for it, so the story never changes because of what they chose. s4_03 said 「信任线关闭」
## for versions while no condition or ending read fear_human, and s6_03 set ignored the same way.
## _check_condition_vocabulary covers the opposite direction (a condition naming a flag nothing
## grants); only both together make the flag set mean something.
func _test_flag_lifecycle() -> void:
	var readers := _collect_flag_readers()
	var grants := _collect_flag_grants()
	for flag in grants:
		expect(readers.has(String(flag)),
			"标记 '%s' 由%s给出，但没有任何条件或结局读它，玩家按了等于没按" % [flag, grants[flag]])


## Act 7 used to read the ending card out loud and then show the same sentences again on the
## ending screen: every one of the eight epilogues was the cat_text split into its sentences.
## The epilogue owes the player the scene the card only summarises.
func _test_epilogue_distinct() -> void:
	for ending_entry in GameManager.endings_data:
		var ending: Dictionary = ending_entry
		var eid := String(ending.get("id", ""))
		var epilogue := String(ending.get("epilogue", ""))
		if epilogue == "" or not GameManager.scenes_data.has(epilogue):
			continue
		var lines: Array = []
		var entry: Dictionary = GameManager.scenes_data[epilogue]
		lines.append_array(entry.get("beats", []) as Array)
		var variants: Dictionary = entry.get("variants", {})
		for variant_key in variants:
			lines.append_array((variants[variant_key] as Dictionary).get("beats", []) as Array)
		for field in CARD_TEXT_FIELDS:
			var card := String(ending.get(field, ""))
			for line in lines:
				var run := _longest_shared_run(String(line), card)
				expect(run.length() < MAX_SHARED_RUN_WITH_CARD,
					"终幕 %s 的「%s」抄了结局 '%s' 的 %s：「%s」" % [epilogue, line, eid, field, run])


## The promise problem is not only about flags: a data field nobody reads is the same defect with
## a longer fuse. `bg` carried 23 values across 34 scenes for twenty versions while no view touched
## it, and `cg` named nine ending images that were never drawn - both looked like planned work.
## A key may live in the data only if the view that owns it lists it in CONSUMED_KEYS.
func _test_field_consumers() -> void:
	var scene_keys := {}
	for entry_value in GameManager.scenes_data.values():
		var entry: Dictionary = entry_value
		for key in entry:
			scene_keys[key] = true
		for choice in entry.get("choices", []):
			for key in (choice as Dictionary):
				scene_keys[key] = true
		var variants: Dictionary = entry.get("variants", {})
		for variant_key in variants:
			for key in (variants[variant_key] as Dictionary):
				scene_keys[key] = true
	for key in scene_keys:
		expect(String(key) in SceneControllerScript.CONSUMED_KEYS,
			"场景数据里的 '%s' 没有任何视图消费它——接上它，或者把它从数据里删掉" % String(key))

	var ending_keys := {}
	for ending_value in GameManager.endings_data:
		for key in (ending_value as Dictionary):
			ending_keys[key] = true
	for key in ending_keys:
		expect(String(key) in EndingSceneController.CONSUMED_KEYS,
			"结局数据里的 '%s' 没有任何视图消费它——接上它，或者把它从数据里删掉" % String(key))

	# bg is only "consumed" if the mapping the gate trusts is the one the view actually calls.
	expect(SceneControllerScript.background_path("alley_night")
		== SceneControllerScript.BACKGROUND_DIR + "alley_night.png",
		"background_path() 不再把 bg 映射到背景目录，视图与门禁已经各说各话")
	for bad in ["", "..", "../endings", "a/b", "a\\b"]:
		expect(SceneControllerScript.background_path(String(bad)) == "",
			"background_path('%s') 没有拒绝，res:// 路径可以被数据文件拼走" % String(bad))


## 小白 is only really directed if three things line up: every cat-camera scene declares `pose`,
## `stage` and `depth`, no echo scene carries any of them (she is not in those shots), and each
## declared name maps to a real file or a real rect. The last part matters most: an unknown pose
## makes her vanish and an unknown stage or depth collapses the box to zero - neither of which
## prints a single error line. A scene may also carry a landing `offset` [dx, dy]; it must stay
## two whole pixels and inside this column's usable band (under the HUD, above the text/panel,
## via SceneController.cat_bottom_limit() - the same limit tools/playtest.gd enforces live).
func _test_cat_poses() -> void:
	var declared := {}
	for scene_id in GameManager.scenes_data:
		var entry: Dictionary = GameManager.scenes_data[scene_id]
		var cam := String(entry.get("cam", "cat"))
		var pose := String(entry.get("pose", ""))
		if cam == "cat":
			expect(pose != "", "%s: cat 视角却没有 pose——没有默认朝向，漏了就等于没接素材" % String(scene_id))
			expect(pose in SceneControllerScript.CAT_POSES,
				"%s: pose '%s' 不在 %s 里，小白会整个消失"
				% [String(scene_id), pose, ", ".join(SceneControllerScript.CAT_POSES)])
			declared[pose] = true
			for field in ["stage", "depth"]:
				var value := String(entry.get(field, ""))
				var table := SceneControllerScript.CAT_STAGES if field == "stage" else SceneControllerScript.CAT_DEPTHS
				var allowed := PackedStringArray()
				for key in table:
					allowed.append(String(key))
				expect(value != "", "%s: cat 视角却没有 %s——没有默认站位，空框就是把小白收没了"
					% [String(scene_id), field])
				expect(table.has(value), "%s: %s '%s' 不在 %s 里，cat_rect() 会给一个零号框"
					% [String(scene_id), field, value, ", ".join(allowed)])
			var offset := Vector2i.ZERO
			if entry.has("offset"):
				var raw: Variant = entry.get("offset")
				var shape_ok: bool = raw is Array and (raw as Array).size() == 2
				if shape_ok:
					for v in (raw as Array):
						shape_ok = shape_ok and (v is int or (v is float and float(v) == floorf(float(v))))
				expect(shape_ok, "%s: offset 必须是两个整数像素 [dx, dy]，现在是 %s——坏了会静默落回零偏移，人就没被挪"
					% [String(scene_id), str(raw)])
				offset = SceneControllerScript.cat_offset(raw)
			var box: Rect2 = SceneControllerScript.cat_rect(
				String(entry.get("stage", "")), String(entry.get("depth", "")), offset)
			if box.size.x > 0.0:
				var limit := SceneControllerScript.cat_bottom_limit(box, (entry.get("choices", []) as Array).size())
				expect(box.position.y >= ILLUSTRATION_BAND.position.y - 0.5,
					"%s: 小白框顶 y=%.0f 高过插画带 %.0f——offset 把她推进 HUD 行了"
					% [String(scene_id), box.position.y, ILLUSTRATION_BAND.position.y])
				expect(box.end.y <= limit + 0.5,
					"%s: 小白脚底 y=%.0f 低于这一列的下限 %.0f——offset 压到对白文字或选项板了"
					% [String(scene_id), box.end.y, limit])
		else:
			for field in ["pose", "stage", "depth", "offset"]:
				expect(not entry.has(field),
					"%s: 回照视角（cam=%s）不该有 %s，小白不参与这些画面" % [String(scene_id), cam, field])
	# The table itself, since both the view and the layout gate below read it: the three columns are
	# 320 apart so a 192px box never straddles two of them, and every box sits inside the
	# illustration band with the feet on or above the ground line the band was drawn for.
	for stage in SceneControllerScript.CAT_STAGES:
		for depth in SceneControllerScript.CAT_DEPTHS:
			var rect: Rect2 = SceneControllerScript.cat_rect(String(stage), String(depth))
			expect(ILLUSTRATION_BAND.encloses(rect),
				"cat_rect(%s, %s) = %s 出了插画带 %s——出了带就是压 HUD 或者压文字"
				% [stage, depth, str(rect), str(ILLUSTRATION_BAND)])
			expect(is_equal_approx(float(SceneControllerScript.CAT_STAGES[stage]), rect.get_center().x)
				and is_equal_approx(rect.size.x, rect.size.y) and rect.size.x > 0.0,
				"cat_rect(%s, %s) = %s：中心 x 应落在 %s，且必须是正边长的正方形"
				% [stage, depth, str(rect), str(SceneControllerScript.CAT_STAGES[stage])])
	for depth in SceneControllerScript.CAT_DEPTHS:
		var near: Rect2 = SceneControllerScript.cat_rect("left", String(depth))
		var center: Rect2 = SceneControllerScript.cat_rect("center", String(depth))
		expect(near.end.x < center.position.x,
			"'%s' 深度下左列与中列重叠（%s / %s）——三列必须是玩家看得懂的三个位置" % [String(depth), str(near), str(center)])
	for bad in ["", "middle", "LEFT", "../endings"]:
		expect(SceneControllerScript.cat_rect(String(bad), "near") == Rect2(),
			"cat_rect('%s', 'near') 没有拒绝——错名字会站成一个看起来没毛病的位置" % String(bad))
		expect(SceneControllerScript.cat_rect("left", String(bad)) == Rect2(),
			"cat_rect('left', '%s') 没有拒绝" % String(bad))
	for pose in SceneControllerScript.CAT_POSES:
		var path := SceneControllerScript.cat_sprite_path(String(pose))
		expect(path != "" and ResourceLoader.exists(path),
			"CAT_POSES 里的 '%s' 映射到 %s，但那个文件不存在" % [String(pose), path])
		if not declared.has(String(pose)):
			print("NOTE  pose '%s' 已就位但还没有场景用到" % String(pose))
	expect(SceneControllerScript.cat_sprite_path("front")
		== SceneControllerScript.CAT_SPRITE_DIR + "xiaobai_front.png",
		"cat_sprite_path() 不再映射到 xiaobai_ 素材目录，视图与门禁已经各说各话")
	for bad in ["", "Front", "../endings", "front/../back", "back.png"]:
		expect(SceneControllerScript.cat_sprite_path(String(bad)) == "",
			"cat_sprite_path('%s') 没有拒绝" % String(bad))


## The props the prose names (纸箱 / 火腿肠 / 猫粮 …). Same shape as _test_cat_poses(): an unknown
## name, a missing icon or a broken `item_pos` each hide the node without a word, so the data gets
## rejected here instead. `item_pos` is the bottom-centre of the *drawn* art, so the gate measures
## through SceneController.item_rect() - the same function the view calls - against the used rect
## of the shipped icon, not its 32×32 canvas.
func _test_scene_items() -> void:
	var declared := {}
	for scene_id in GameManager.scenes_data:
		var entry: Dictionary = GameManager.scenes_data[scene_id]
		if not entry.has("item"):
			expect(not entry.has("item_pos"),
				"%s: 有 item_pos 却没有 item——图标都没有，落点无处可落" % String(scene_id))
			continue
		var item := String(entry.get("item", ""))
		declared[item] = true
		expect(SceneControllerScript.ITEM_SIZES.has(item),
			"%s: item '%s' 不在 ITEM_SIZES 里，set_item() 会静默隐藏节点" % [String(scene_id), item])
		var path := SceneControllerScript.item_sprite_path(item)
		expect(path != "" and ResourceLoader.exists(path),
			"%s: item '%s' 映射到 %s，但那个文件不存在" % [String(scene_id), item, path])
		expect(entry.has("item_pos"),
			"%s: item '%s' 没有 item_pos——没有默认落点，漏了就等于道具消失" % [String(scene_id), item])
		if not entry.has("item_pos"):
			continue
		var raw: Variant = entry.get("item_pos")
		var shape_ok: bool = raw is Array and (raw as Array).size() == 2
		if shape_ok:
			for v in (raw as Array):
				shape_ok = shape_ok and (v is int or (v is float and float(v) == floorf(float(v))))
		expect(shape_ok, "%s: item_pos 必须是两个整数像素 [x, y]，现在是 %s——坏了会静默落回零锚点"
			% [String(scene_id), str(raw)])
		var used := Rect2i()
		if path != "" and ResourceLoader.exists(path):
			var img: Image = (load(path) as Texture2D).get_image()
			if img != null:
				used = img.get_used_rect()
			expect(used.size.x > 0 and used.size.y > 0,
				"%s: %s 的不透明区是空的，item_rect() 量不出脚底" % [String(scene_id), path])
		var rect: Rect2 = SceneControllerScript.item_rect(item, SceneControllerScript.item_anchor(raw), used)
		expect(rect.size.x > 0.0,
			"%s: item_rect() 给了空矩形——图标、落点或 used rect 有一个是坏的" % String(scene_id))
		if rect.size.x <= 0.0:
			continue
		expect(rect.position.y >= ILLUSTRATION_BAND.position.y - 0.5,
			"%s: 道具框顶 y=%.0f 高过插画带 %.0f——摆件站进 HUD 里了"
			% [String(scene_id), rect.position.y, ILLUSTRATION_BAND.position.y])
		expect(rect.position.x >= -0.5 and rect.end.x <= float(BASE_SIZE.x) + 0.5
			and rect.end.y <= float(BASE_SIZE.y) + 0.5,
			"%s: 道具框 %s 出了 %dx%d 画布" % [String(scene_id), str(rect), BASE_SIZE.x, BASE_SIZE.y])

	# The table itself: every size is a whole multiple of the 32px art, and every modelled item is
	# named by at least one scene - an entry nobody places is the same dead weight as a track
	# nobody plays.
	for item in SceneControllerScript.ITEM_SIZES:
		var size: float = float(SceneControllerScript.ITEM_SIZES[item])
		expect(size >= SceneControllerScript.ITEM_ICON_PX
			and is_equal_approx(fmod(size, SceneControllerScript.ITEM_ICON_PX), 0.0),
			"ITEM_SIZES['%s'] = %.0f 不是 %dpx 素材的整数倍，放大后不同像素会差 1px"
			% [String(item), size, int(SceneControllerScript.ITEM_ICON_PX)])
		expect(declared.has(String(item)), "ITEM_SIZES 里的 '%s' 没有任何场景摆出来" % String(item))
	expect(SceneControllerScript.item_sprite_path("cardboard_box")
		== SceneControllerScript.ITEM_DIR + "icon_cardboard_box.png",
		"item_sprite_path() 不再映射到 assets/props 的 icon_ 文件，视图与门禁已经各说各话")
	for bad in ["", "cardboard_box.png", "CardBoardBox", "../endings", "icon_cardboard_box"]:
		expect(SceneControllerScript.item_sprite_path(String(bad)) == "",
			"item_sprite_path('%s') 没有拒绝" % String(bad))
	expect(SceneControllerScript.item_rect("", Vector2(640, 400), Rect2i(0, 0, 32, 32)) == Rect2(),
		"item_rect('') 没有拒绝")
	expect(SceneControllerScript.item_rect("cardboard_box", Vector2(640, 400), Rect2i()) == Rect2(),
		"item_rect 对空 used rect 没有拒绝——脚底会算成零")
	for bad in [[1], [640, 400, 0], ["640", 400], [1.5, 400]]:
		expect(SceneControllerScript.item_anchor(bad) == Vector2.ZERO,
			"item_anchor(%s) 没有拒绝——坏落点会静默变成左上角锚点" % str(bad))


## Longest contiguous run the two strings share. Beats and cards are single sentences, so the
## quadratic walk costs nothing and stays exact where a hash or a similarity ratio would guess.
func _longest_shared_run(text: String, other: String) -> String:
	var best := ""
	for i in text.length():
		var length := best.length() + 1
		while i + length <= text.length():
			# A longer run starting here would contain this one, so a miss ends the row: no
			# prefix that is absent from the card can grow into one that is present.
			if not other.contains(text.substr(i, length)):
				break
			best = text.substr(i, length)
			length += 1
	return best


# ------------------------------------------------------------------------------ panels

func _test_main_menu() -> void:
	var menu = await _instantiate("res://scenes/main_menu.tscn")
	if menu == null:
		return

	var title := menu.get_node_or_null("TitleLabel") as Control
	var list := menu.get_node_or_null("VBox") as Control
	expect(title != null and list != null, "main_menu missing TitleLabel or VBox")
	if title != null and list != null:
		var buttons := Rect2()
		var first := true
		for child in list.get_children():
			var child_rect := (child as Control).get_global_rect()
			buttons = child_rect if first else buttons.merge(child_rect)
			first = false
		expect(not first, "main_menu button list is empty")
		expect(not title.get_global_rect().intersects(buttons.grow(1.0)),
			"main_menu title %s overlaps buttons %s" % [str(title.get_global_rect()), str(buttons)])
		# Everything must stay inside the base canvas, which is the render target
		# under the `viewport` stretch mode.
		expect(buttons.end.y <= float(BASE_SIZE.y), "main_menu buttons run past the %dpx base height (%s)" % [BASE_SIZE.y, str(buttons)])
		expect(buttons.end.x <= float(BASE_SIZE.x), "main_menu buttons run past the %dpx base width (%s)" % [BASE_SIZE.x, str(buttons)])
		# Five entries: new game, load, gallery, settings, quit.
		expect(list.get_child_count() == 5, "main_menu offers %d choices, expected 5" % list.get_child_count())
		for child in list.get_children():
			expect(String((child as Button).text) != "", "a main-menu button is unlabeled")

	_check_fonts(menu, "main_menu")
	await _release(menu)


func _test_template_scene() -> void:
	var scene = await _instantiate("res://scenes/act1/s1_01.tscn")
	if scene == null:
		return

	for node_path in ["DialoguePanel", "DialoguePanel/SpeakerName", "DialoguePanel/DialogueText",
			"ChoicePanel", "ChoicePanel/ChoiceList", "EchoOverlay", "EchoLabel", "DayTimeLabel",
		"StatusPanel", "ToastLabel", "ContinueButton", "PauseButton"]:
		expect(scene.get_node_or_null(node_path) != null, "scene s1_01 missing node %s" % node_path)

	var dialogue := scene.get_node_or_null("DialoguePanel/DialogueText") as RichTextLabel
	if dialogue != null:
		expect(not dialogue.fit_content,
			"DialogueText uses fit_content, which collapses its height to 0 while text animates")
		# 「加载后有字」不能只等固定的帧数：打字机按秒推进，6 帧够不够露出第一个字取决于这台机器
		# 这一轮跑得多快——同一份代码这台绿、那台红。等 tween 自己报完成（is_waiting_input），
		# 再断言框里就是数据里的第一拍，量的是接线而不是机器速度。
		for _i in 900:
			if scene.is_waiting_input:
				break
			await get_tree().process_frame
		expect(dialogue.text == String(scene.beats[0]),
			"DialogueText 加载后显示 '%s'，不是 s1_01 的第一拍 '%s'" % [dialogue.text, String(scene.beats[0])])

	# Both bottom-band columns are layout containers that deliberately draw nothing: the author
	# removed the dialogue backing board on 2026-11-23, and the choice slab followed on
	# 2026-11-29 (「白框外面不要多出来黑色的多余的东西」). Only the node type proves it:
	# _test_panel_opacity rejects translucent backgrounds, so an opaque ColorRect re-added here
	# would pass every other check in this file.
	# CAT_PANEL_X / CAT_TEXT_TOP / CAT_TEXT_X are hand-written copies of this template's
	# geometry: cat_bottom_limit() measures against them, so if the template moved and the
	# constants did not, every scene would keep passing while the limit aimed at a ghost.
	var choice_panel := scene.get_node_or_null("ChoicePanel") as Control
	var dialogue_text := scene.get_node_or_null("DialoguePanel/DialogueText") as Control
	if choice_panel != null and dialogue_text != null:
		var panel_rect := choice_panel.get_global_rect()
		var text_rect := dialogue_text.get_global_rect()
		expect(is_equal_approx(SceneControllerScript.CAT_PANEL_X.x, panel_rect.position.x)
			and is_equal_approx(SceneControllerScript.CAT_PANEL_X.y, panel_rect.end.x),
			"ChoicePanel 实际 x %.1f..%.1f，CAT_PANEL_X 却写着 %.0f..%.0f——常量漂了"
			% [panel_rect.position.x, panel_rect.end.x,
				SceneControllerScript.CAT_PANEL_X.x, SceneControllerScript.CAT_PANEL_X.y])
		expect(is_equal_approx(SceneControllerScript.CAT_TEXT_TOP, text_rect.position.y),
			"对白文字实际从 y=%.1f 起，CAT_TEXT_TOP 却写着 %.0f——常量漂了"
			% [text_rect.position.y, SceneControllerScript.CAT_TEXT_TOP])
		expect(is_equal_approx(SceneControllerScript.CAT_TEXT_X.x, text_rect.position.x)
			and is_equal_approx(SceneControllerScript.CAT_TEXT_X.y, text_rect.end.x),
			"对白文字实际 x %.1f..%.1f，CAT_TEXT_X 却写着 %.0f..%.0f——常量漂了"
			% [text_rect.position.x, text_rect.end.x,
				SceneControllerScript.CAT_TEXT_X.x, SceneControllerScript.CAT_TEXT_X.y])

	for plain in ["DialoguePanel", "ChoicePanel"]:
		var node := scene.get_node_or_null(plain)
		expect(node != null and not (node is ColorRect),
			"%s 是 ColorRect——底部带只排版、不画背景" % plain)
		if node != null:
			# A board re-added as a child of the panel (rather than the panel itself) would slip
			# past the type check above and put a black slab back behind the option frames.
			for child in _flatten(node):
				expect(not (child is ColorRect),
					"%s 里又出现了 ColorRect（%s）——白框外面不许有多出来的底色" % [plain, child.name])

	# With the band no longer baked into the artwork, this outline is the only thing separating
	# white glyphs from a lit wall. Dropping it would silently put the text back on bare art.
	for text_path in ["DialoguePanel/SpeakerName", "DialoguePanel/DialogueText"]:
		var text_node := scene.get_node_or_null(text_path) as Control
		if text_node == null:
			expect(false, "模板缺 %s，量不到对白文字描边" % text_path)
			continue
		var outline: int = text_node.get_theme_constant("outline_size")
		expect(outline >= 2,
			"%s 的 outline_size=%d——文字背后没有背景板了，2px 描边是唯一的可读性保障" % [text_path, outline])

	var toast := scene.get_node_or_null("ToastLabel") as Label
	if toast != null:
		# Invisible until GameManager.toast() writes it; a visible empty label is a layout bug.
		expect(toast.modulate.a == 0.0, "ToastLabel starts visible (alpha %s)" % str(toast.modulate.a))

	var status := scene.get_node_or_null("StatusPanel") as Control
	if status != null:
		expect(status.visible, "StatusPanel is hidden")
		expect(_count_labels(status) >= 5, "StatusPanel shows %d values, expected 5" % _count_labels(status))

	var day := scene.get_node_or_null("DayTimeLabel") as Label
	if day != null:
		expect(day.text.contains("第"), "DayTimeLabel shows '%s'" % day.text)

	# s1_01 is cam=cat with pose=front and the art ships in the repo, so 小白 has to be on screen.
	# "node exists but stays hidden" is precisely how an unknown pose, a missing file or a cam
	# mismatch fails, and nothing else in the harness would notice.
	var cat := scene.get_node_or_null("CatSprite") as TextureRect
	if cat != null:
		expect(cat.texture != null,
			"CatSprite 没有贴图：pose 'front' 没映射到 assets/sprites/xiaobai 里的文件")
		expect(cat.visible, "CatSprite 是隐藏的，s1_01 是 cat 视角且素材在仓库里")
	else:
		expect(false, "模板里没有 CatSprite 节点")

	# The prop layer. s1_01 names no item, so the node has to stay hidden - a visible empty
	# TextureRect is exactly how a broken anchor would look. And it must draw *before* 小白:
	# node order is paint order, and a box in front of the cat reads as a different scene.
	var item := scene.get_node_or_null("ItemSprite") as TextureRect
	if item != null:
		expect(not item.visible, "s1_01 没有 item，ItemSprite 却是可见的")
		expect(cat != null and item.get_index() < cat.get_index(),
			"ItemSprite 必须排在 CatSprite 前面——小白要站在道具前面（画序由节点顺序决定）")
	else:
		expect(false, "模板里没有 ItemSprite 节点")

	_check_layout_boxes(scene, "s1_01")
	_check_fonts(scene, "s1_01")
	await _release(scene)


## Text over a translucent background shows whatever was drawn behind it - that is the complaint
## v1.8 fixed for the choice list by hiding the placeholder. The fix belongs to the panels, not to
## the art, so every background a player reads text on has to be opaque in the first place.
## A panel that draws nothing at all is not covered here; the dialogue band is that case and is
## pinned by type in _test_template_scene.
##
## Walked from the instantiated scenes rather than the .tscn text, because a node can also be
## faded by a script; and the layout source is the template plus the five hand-maintained panels,
## so the 34 generated scenes are covered by the template.
func _test_panel_opacity() -> void:
	var sample := GameManager.scene_path(START_SCENE)
	for path in [sample, "res://scenes/main_menu.tscn", "res://scenes/ending.tscn",
			PAUSE_PANEL, SETTINGS_PANEL, SAVE_PANEL, GALLERY_PANEL]:
		var panel = await _instantiate(path)
		if panel == null:
			continue
		for node in _flatten(panel):
			var rect := node as ColorRect
			if rect == null:
				continue
			var label := "%s/%s" % [path, String(rect.name)]
			if String(rect.name) in WASH_NODES:
				# The 回照 wash is the one deliberate exception: its job is to tint the picture
				# behind it, so opaque would hide exactly what it is annotating.
				expect(rect.color.a > 0.0 and rect.color.a < 1.0,
					"%s is an echo wash but its alpha is %s" % [label, str(rect.color.a)])
				continue
			expect(rect.color.a == 1.0,
				"%s is a panel background but its alpha is %s - whatever is behind it shows through"
				% [label, str(rect.color.a)])
		await _release(panel)

	# SceneController overwrites the template's colour at runtime, so the table is what the
	# player actually sees; a 1.0 there would turn every 回照 into a blank screen.
	for cam in SceneControllerScript.ECHO_OVERLAY_COLORS:
		var alpha: float = float((SceneControllerScript.ECHO_OVERLAY_COLORS[cam] as Color).a)
		expect(alpha > 0.0 and alpha < 1.0,
			"ECHO_OVERLAY_COLORS['%s'] alpha %s is not a wash over the scene" % [cam, str(alpha)])


## 块距漂移门禁：成品背景必须**恰好**是 BG_BLOCK 的整数块图。
## v2.2 出成 20、v2.3 出成 8，两轮都是「规范写一个数、包里是另一个数」，而当时的文字带门禁只量
## 对比度、渲染截图只有作者的眼睛——所以这个数以前没人量。出处 docs/美术风格规范.md §三。
## 两个方向都要挡：格不在块边界上 = 这根本不是管线出来的（源图原样落盘）；
## 所有格都落在 2×块距上 = 成品比规范粗，正是「什么也看不出来」那一类。
## 只抽行抽列不逐像素：23 张全扫要 ~2000 万次比较，块是整幅铺的，采样线上的位置就够判。
func _test_bg_grid() -> void:
	var block: int = SpriteProcess.BG_BLOCK
	var coarse := block * 2
	var rows := 0
	var cols := 0
	for path in BgTone.files():
		var img := Image.load_from_file(path)
		if img == null:
			expect(false, "%s 读不出来" % path)
			continue
		img.convert(Image.FORMAT_RGBA8)
		var w: int = img.get_size().x
		var h: int = img.get_size().y
		var data := img.get_data()
		var off_grid := 0
		var fine := 0
		var y_step := maxi(1, int(h / 40.0))
		for y in range(0, h, y_step):
			var row_off := y * w
			for x in range(1, w):
				var i := (row_off + x) * 4
				var j := (row_off + x - 1) * 4
				if data[i] == data[j] and data[i + 1] == data[j + 1] and data[i + 2] == data[j + 2]:
					continue
				if x % block != 0:
					off_grid += 1
				elif x % coarse != 0:
					fine += 1
		var x_step := maxi(1, int(w / 40.0))
		for x in range(0, w, x_step):
			for y in range(1, h):
				var i := (y * w + x) * 4
				var j := ((y - 1) * w + x) * 4
				if data[i] == data[j] and data[i + 1] == data[j + 1] and data[i + 2] == data[j + 2]:
					continue
				if y % block != 0:
					off_grid += 1
				elif y % coarse != 0:
					fine += 1
		cols += 1
		if off_grid == 0 and fine > 0:
			rows += 1
		expect(off_grid == 0 and fine > 0, "%s 不是块距 %d 的整数块图（越界 %d 处 / 细边界 %d 处）" % [
			path.get_file(), block, off_grid, fine,
		])
	print("NOTE   bg grid: %d/%d 张按块距 %d 铺满（细边界证据 = 落在 %d 而非 %d 的格线）" % [
		rows, cols, block, block, coarse,
	])


## 作者 2026-11-25：「背景的颜色过于暗，颜色过于阴暗了，可以色彩多一点」。
## 判据与门槛的出处在 tools/bg_tone_check.gd（每张四个数：墨色占比 / 平均亮度 / 暗部占比 /
## 最大单色占比），这里只把同一份 failures() 接进自检，另外把实测极值打出来——
## 门槛是回归线，不是美术目标，只有把当前的最差值一起印出来，下一次改线的人才知道线在哪。
## 零张背景时整段跳过：背景是可选素材，缺图回落模板纯色（见 §核心系统设计）。
func _test_bg_tone() -> void:
	var bad := BgTone.failures()
	if bad.is_empty():
		expect(true, "背景色调达标（不阴暗、不塌成单色、墨色不侵占背景）")
	for line in bad:
		expect(false, line)
	var low_mean := INF
	var high_dark := 0.0
	var high_top := 0.0
	var high_ink := 0.0
	var n := 0
	for path in BgTone.files():
		var s := BgTone.stats(path)
		if s.is_empty():
			continue
		n += 1
		low_mean = minf(low_mean, float(s["mean"]))
		high_dark = maxf(high_dark, float(s["dark"]))
		high_top = maxf(high_top, float(s["dominant"]))
		high_ink = maxf(high_ink, float(s["ink"]))
	print("NOTE   bg tone: %d 张已量，实测最差 亮度 %.0f / 暗部 %.1f%% / 单色 %.1f%% / 墨色 %.1f%%（门槛 ≥%.0f / ≤%.0f%% / ≤%.0f%% / %.0f%%）" % [
		n, low_mean, high_dark * 100.0, high_top * 100.0, high_ink * 100.0,
		BgTone.MIN_MEAN_LUMA, BgTone.MAX_DARK_FRAC * 100.0, BgTone.MAX_DOMINANT_FRAC * 100.0,
		BgTone.MAX_INK_FRAC * 100.0,
	])


## The font budget is the part a static layout cannot prove: the same panel must hold 4
## choices and 3 dialogue lines at every 字号 step.
## The dialogue column is half the canvas since the choices moved beside it, so the old floor
## ("one line holds 20 glyphs") can no longer hold at 48px: 20 glyphs need 1016px of box, and
## that would leave the choice column 248px, narrower than any option in the script. The two
## floors are mutually exclusive in one band, so what actually matters gets asserted instead:
## a line must stay long enough to read as prose, and the longest beat in the whole game must
## fit in the box at every 字号档. Adding a long line now fails here instead of clipping on screen.
const MIN_LINE_GLYPHS := 10


func _test_font_capacity() -> void:
	var longest := 0
	for entry in GameManager.scenes_data.values():
		var scene: Dictionary = entry
		for line in scene.get("beats", []) as Array:
			longest = maxi(longest, String(line).length())
		for variant in (scene.get("variants", {}) as Dictionary).values():
			for line in (variant as Dictionary).get("beats", []) as Array:
				longest = maxi(longest, String(line).length())

	for step in SettingsManager.FONT_STEPS:
		SettingsManager.set_value("font_size", step)
		var scene = await _instantiate("res://scenes/act1/s1_01.tscn")
		if scene == null:
			continue
		var body := SettingsManager.font_px("body")
		var dialogue := scene.get_node_or_null("DialoguePanel/DialogueText") as RichTextLabel
		if dialogue != null:
			var box := dialogue.get_global_rect()
			var per_line := int(box.size.x / body)
			var lines := int(box.size.y / body)
			expect(per_line >= MIN_LINE_GLYPHS,
				"%s: 一行只放得下 %d 个 %dpx 正文，已经不像横排散文" % [step, per_line, body])
			expect(longest <= per_line * lines,
				"%s: 全剧本最长台词 %d 字要超出对白框容量（%d 字/行 × %d 行 = %d）"
				% [step, longest, per_line, lines, per_line * lines])
		_check_choice_capacity(scene, step)
		_check_status_capacity(scene, step)
		await _release(scene)
	SettingsManager.set_value("font_size", "normal")


## A browser gives Godot no system fonts, so the Web build draws a tofu box for every glyph the
## bundled font cannot render - quietly, with no engine warning. Desktop has been hiding that same
## hole behind the macOS fallback since v1.0, which is why nothing looked wrong until the game was
## put online. This is the check that makes the hole visible on both.
##
## Nothing is exempted. The scene `visual` field used to hold emoji and was skipped by field
## origin; those 15 placeholders are pixel icons now, so a pictograph anywhere in player-readable
## text is a gap the Web build will draw as a box.
func _test_font_coverage() -> void:
	var path := String(ProjectSettings.get_setting("gui/theme/custom_font", ""))
	expect(path != "", "gui/theme/custom_font is empty - the Web build has no system font to fall back on")
	if path == "":
		return
	expect(ResourceLoader.exists(path),
		"gui/theme/custom_font points at %s, which is not an imported resource" % path)
	var font := FontCoverage.font_from_path(path)
	if font == null:
		expect(false, "no readable font bytes at %s" % path)
		return

	var gaps := FontCoverage.missing(font, FontCoverage.collect())
	expect(gaps.is_empty(),
		"bundled font %s cannot draw %d glyphs the player reads: %s" % [path, gaps.size(), "".join(gaps)])


## The bundled pixel font must be rasterised as 1-bit blocks, not as a grayscale outline.
## Godot's dynamic-font importer defaults a fresh import to grayscale anti-aliasing, and a
## reimport quietly writes those defaults back over the hand-edited `.import` params - the
## result is pixel text with grey halos, which reads as "the art got worse" rather than as a
## bug. Measured on a real render: AA on leaves 1.32% half-lit edge pixels, AA off leaves 0%
## with the same glyph coverage, and the advance widths do not change, so no layout moves.
func _test_font_raster() -> void:
	var path := String(ProjectSettings.get_setting("gui/theme/custom_font", ""))
	if path == "":
		return
	var font := load(path) as Font
	if font == null:
		expect(false, "%s does not load as a Font, so its rasteriser settings cannot be read" % path)
		return
	expect(font.antialiasing == TextServer.FONT_ANTIALIASING_NONE,
		"%s rasterises with antialiasing=%d; a pixel font needs NONE (%d)"
		% [path, font.antialiasing, TextServer.FONT_ANTIALIASING_NONE])
	expect(font.subpixel_positioning == TextServer.SUBPIXEL_POSITIONING_DISABLED,
		"%s uses subpixel positioning=%d; fractional glyph offsets split the pixel grid"
		% [path, font.subpixel_positioning])
	# NORMAL hinting moves horizontal metrics too, which makes a fixed-grid font's columns drift.
	expect(font.hinting == TextServer.HINTING_NONE or font.hinting == TextServer.HINTING_LIGHT,
		"%s hinting=%d; NORMAL would change the advance width of a monospaced pixel font"
		% [path, font.hinting])


## The worst case in the data is the scene with the most choices and the longest option text -
## if the panel fits that one, every scene fits.
func _check_choice_capacity(scene: Node, label: String) -> void:
	var most := 0
	var widest := 0
	for entry in GameManager.scenes_data.values():
		var choices: Array = entry.get("choices", [])
		most = maxi(most, choices.size())
		for choice in choices:
			widest = maxi(widest, String(choice.get("text", "")).length())

	var panel := scene.get_node_or_null("ChoicePanel") as Control
	var list := scene.get_node_or_null("ChoicePanel/ChoiceList") as VBoxContainer
	if panel == null or list == null:
		expect(false, "%s: scene has no ChoicePanel/ChoiceList to measure" % label)
		return

	var px := SettingsManager.font_px("button")
	var button_size: Vector2 = SceneControllerScript.choice_button_size(px)
	var separation: int = list.get_theme_constant("separation")
	var needed: float = most * button_size.y + maxi(most - 1, 0) * separation
	# The template box carries the worst case (four options) and _show_choices() shrinks it to
	# what was actually built, so there is no slack to subtract any more: 248 has to hold 248.
	var room: float = panel.get_global_rect().size.y
	expect(needed <= room, "%s: %d choices need %.0fpx but ChoicePanel offers %.0fpx at %dpx" % [label, most, needed, room, px])

	# CJK glyphs are roughly square, so a glyph count is a safe width floor to check against.
	# The frame's content margins eat into the button: measure the text area, not the outer box,
	# or a 16-glyph option at 36px would pass here and clip on screen.
	var frame: StyleBoxFlat = SceneControllerScript.choice_style(
		SceneControllerScript.CHOICE_FILL, SceneControllerScript.CHOICE_BORDER)
	var usable: float = button_size.x - frame.content_margin_left - frame.content_margin_right
	expect(float(widest * px) <= usable,
		"%s: longest choice (%d glyphs at %dpx = %dpx) overflows the %dpx text area inside the frame"
		% [label, widest, px, widest * px, int(usable)])


func _check_status_capacity(scene: Node, label: String) -> void:
	var panel := scene.get_node_or_null("StatusPanel") as Control
	if panel == null:
		return
	# The panel pins its own minimum to StatusUI.PANEL_SIZE, so its combined minimum always equals
	# the box it is given - the number that can overflow is the grid inside it.
	if not panel.has_method("grid_minimum_size"):
		expect(false, "%s: StatusPanel has no grid_minimum_size(), so the HUD fit is unmeasurable" % label)
		return
	var need: Vector2 = panel.grid_minimum_size()
	expect(need.x <= panel.size.x + 0.5 and need.y <= panel.size.y + 0.5,
		"%s: the HUD grid needs %s but StatusPanel is %s at this font step" % [label, str(need), str(panel.size)])

	# Author note 2026-11-29: the five bars must sit on one optical centre line with their
	# captions, and each column's bars start at one x. Measured from the rects the layout really
	# placed - recomputing the widths here would only prove this file agrees with itself.
	if not panel.has_method("row_rects"):
		expect(false, "%s: StatusPanel 没有 row_rects()，量不到五条的对齐" % label)
		return
	var rows: Array = panel.row_rects()
	expect(rows.size() == 5, "%s: 状态栏排出 %d 行，应该是 5 行" % [label, rows.size()])
	var column_x := {}
	var bar_width := -1.0
	for i in rows.size():
		var caption_rect: Rect2 = rows[i]["caption"]
		var bar_rect: Rect2 = rows[i]["bar"]
		expect(absf(caption_rect.get_center().y - bar_rect.get_center().y) <= 1.0,
			"%s: 第 %d 条的中心在 y=%.1f，文字中心在 y=%.1f——条没有和文字中对齐"
			% [label, i, bar_rect.get_center().y, caption_rect.get_center().y])
		var column := i % 2
		if column_x.has(column):
			expect(is_equal_approx(float(column_x[column]), bar_rect.position.x),
				"%s: 第 %d 条从 x=%.1f 起，同列上一条从 x=%.1f 起——五条不成栅格"
				% [label, i, bar_rect.position.x, float(column_x[column])])
		else:
			column_x[column] = bar_rect.position.x
		if bar_width < 0.0:
			bar_width = bar_rect.size.x
		else:
			expect(is_equal_approx(bar_width, bar_rect.size.x),
				"%s: 第 %d 条宽 %.1f，和第一条的 %.1f 不一样" % [label, i, bar_rect.size.x, bar_width])


## Vertical bands of the template, in reading order. Overlaps here are what the player sees
## as "the text is behind the bars".
func _check_layout_boxes(scene: Node, label: String) -> void:
	var rects := {}
	for node_name in ["StatusPanel", "DayTimeLabel", "EchoLabel", "CatSprite",
			"DialoguePanel", "ChoicePanel", "ToastLabel", "ContinueButton", "PauseButton"]:
		var control := scene.get_node_or_null(node_name) as Control
		if control == null:
			continue
		var rect := control.get_global_rect()
		rects[node_name] = rect
		expect(rect.position.x >= 0.0 and rect.position.y >= 0.0
			and rect.end.x <= float(BASE_SIZE.x) and rect.end.y <= float(BASE_SIZE.y),
			"%s: %s escapes the base resolution (%s)" % [label, node_name, str(rect)])

	var dialogue: Rect2 = rects.get("DialoguePanel", Rect2())
	var status: Rect2 = rects.get("StatusPanel", Rect2())
	var day_time: Rect2 = rects.get("DayTimeLabel", Rect2())
	var echo: Rect2 = rects.get("EchoLabel", Rect2())
	var choices: Rect2 = rects.get("ChoicePanel", Rect2())
	var toast: Rect2 = rects.get("ToastLabel", Rect2())
	var next: Rect2 = rects.get("ContinueButton", Rect2())
	var pause: Rect2 = rects.get("PauseButton", Rect2())
	# An empty Rect2() has no area, so `intersects` stays false for absent nodes.
	expect(not status.intersects(dialogue), "%s: StatusPanel overlaps DialoguePanel" % label)
	expect(not status.intersects(choices), "%s: StatusPanel overlaps ChoicePanel" % label)
	expect(not status.intersects(day_time), "%s: StatusPanel overlaps DayTimeLabel" % label)
	expect(not status.intersects(toast), "%s: StatusPanel overlaps ToastLabel" % label)
	expect(not day_time.intersects(dialogue), "%s: DayTimeLabel overlaps DialoguePanel" % label)
	expect(not day_time.intersects(echo), "%s: DayTimeLabel overlaps EchoLabel" % label)
	expect(not echo.intersects(toast), "%s: EchoLabel overlaps ToastLabel" % label)
	expect(not pause.intersects(echo) and not pause.intersects(toast),
		"%s: PauseButton overlaps another control" % label)
	expect(not next.intersects(dialogue), "%s: ContinueButton overlaps DialoguePanel" % label)
	expect(not toast.intersects(dialogue), "%s: ToastLabel overlaps DialoguePanel" % label)
	expect(not choices.intersects(dialogue.grow(-2.0)), "%s: ChoicePanel overlaps DialoguePanel" % label)
	if choices.size.x > 0.0 and dialogue.size.x > 0.0:
		# Two columns of one band: the dialogue keeps the left half, the decisions own the
		# bottom-right corner of the canvas - flush right and flush bottom, so behind a choice
		# there is nothing but the button itself (「选项要调整到最右下角」). The eye moves
		# right, not up and over the centred illustration, which is what the stacked layout cost.
		expect(is_equal_approx(choices.end.x, float(BASE_SIZE.x)),
			"%s: ChoicePanel 右沿在 x=%.1f，不是画布右沿 %.1f——选项列要贴在最右下角"
			% [label, choices.end.x, float(BASE_SIZE.x)])
		expect(choices.get_center().x > float(BASE_SIZE.x) * 0.5,
			"%s: ChoicePanel is centred at x=%.1f, left of the canvas middle (%.1f) - the list should sit on the right"
			% [label, choices.get_center().x, float(BASE_SIZE.x) * 0.5])
		expect(is_equal_approx(choices.end.y, float(BASE_SIZE.y)),
			"%s: ChoicePanel 下沿在 y=%.1f，不是画布下沿 %.1f——选项列要贴在最右下角"
			% [label, choices.end.y, float(BASE_SIZE.y)])
		# Four options are the tallest list in the data; it must still sit inside the band, not
		# climb into the illustration the HUD row leaves free.
		expect(choices.position.y >= dialogue.position.y - 0.5,
			"%s: ChoicePanel starts at y=%.1f, above the dialogue band at %.1f - the worst case escapes it"
			% [label, choices.position.y, dialogue.position.y])
		# A short list still hangs off the bottom of its box, not the middle of the canvas.
		var list := scene.get_node_or_null("ChoicePanel/ChoiceList") as VBoxContainer
		if list != null:
			expect(list.alignment == VBoxContainer.ALIGNMENT_END,
				"%s: ChoiceList alignment=%d, so a short list is not bottom-anchored" % [label, list.alignment])

	# 小白 is placed by the scene data, not by the .tscn: cat_rect() is the one table the view writes
	# and this gate re-measures, so a scene that declares stage/depth (plus its optional landing
	# `offset`) has to prove the node landed where those say. The box must stay a whole multiple of
	# the 64px art (a fractional size puts two art widths on one screen pixel and reads as blur),
	# under the HUD row, and above the dialogue text / choice panel of its own column.
	var cat: Rect2 = rects.get("CatSprite", Rect2())
	var is_cat_scene := String(scene.scene_data.get("cam", "cat")) == "cat"
	if is_cat_scene:
		expect(cat.size.x > 0.0,
			"%s: cat 场景里 CatSprite 的框是零号——stage/depth 有一个没被 cat_rect() 认下" % label)
	if cat.size.x > 0.0:
		var want: Rect2 = SceneControllerScript.cat_rect(
			String(scene.scene_data.get("stage", "")), String(scene.scene_data.get("depth", "")),
			SceneControllerScript.cat_offset(scene.scene_data.get("offset")))
		expect(cat.is_equal_approx(want),
			"%s: CatSprite 摆在 %s，但场景数据的 stage/depth/offset 指的是 %s——视图与 cat_rect() 各说各话"
			% [label, str(cat), str(want)])
		expect(int(round(cat.size.x)) % 64 == 0,
			"%s: CatSprite 是 %.0fpx，不是 64 的整数倍——64×64 的素材只能整数倍放大" % [label, cat.size.x])
		expect(cat.position.y >= ILLUSTRATION_BAND.position.y - 0.5,
			"%s: CatSprite 顶在 y=%.1f，插画带上沿是 %.1f——再高就压到 HUD 行"
			% [label, cat.position.y, ILLUSTRATION_BAND.position.y])
		var bottom_limit := SceneControllerScript.cat_bottom_limit(cat, (scene.scene_data.get("choices", []) as Array).size())
		expect(cat.end.y <= bottom_limit + 0.5,
			"%s: CatSprite 底在 y=%.1f，这一列的下限是 %.1f——再低就压到对白文字或选项板"
			% [label, cat.end.y, bottom_limit])


func _test_settings_panel() -> void:
	var panel = await _instantiate(SETTINGS_PANEL)
	if panel == null:
		return
	var tabs := panel.get_node_or_null("TabRow") as HBoxContainer
	var rows := panel.get_node_or_null("RowBox") as VBoxContainer
	expect(tabs != null and rows != null, "settings panel has no TabRow or RowBox")
	if tabs == null or rows == null:
		await _release(panel)
		return

	# 显示 / 音频 / 游戏 / 按键
	expect(tabs.get_child_count() == 4, "settings has %d tabs, expected 4" % tabs.get_child_count())
	# FocusNav.chain() sets these by name, and the Godot 3 spelling ("neighbour") only fails at
	# runtime - so read the property back instead of trusting the call.
	if tabs.get_child_count() >= 2:
		var first := tabs.get_child(0) as Control
		var second := tabs.get_child(1) as Control
		expect(first.focus_neighbor_right == second.get_path(),
			"settings tabs are not chained for arrow-key navigation")
	for band in ["TitleLabel", "TabRow", "RowBox", "ActionRow", "StatusLabel", "HintLabel"]:
		var control := panel.get_node_or_null(band) as Control
		if control == null:
			expect(false, "settings panel is missing %s" % band)
			continue
		var rect := control.get_global_rect()
		expect(rect.position.x >= 0.0 and rect.end.x <= float(BASE_SIZE.x)
			and rect.position.y >= 0.0 and rect.end.y <= float(BASE_SIZE.y),
			"settings: %s escapes the base resolution (%s)" % [band, str(rect)])

	# Every tab must build rows that still fit the panel, at both locales.
	for lc in SettingsManager.LANGUAGES:
		SettingsManager.set_value("language", lc)
		for i in tabs.get_child_count():
			(tabs.get_child(i) as Button).pressed.emit()
			await get_tree().process_frame
			var need := rows.get_combined_minimum_size()
			expect(need.y <= rows.size.y + 0.5,
				"settings %s tab %d needs %.0fpx of %d rows but RowBox has %.0fpx"
				% [lc, i, need.y, rows.get_child_count(), rows.size.y])
			expect(_widest_child(rows) <= rows.size.x + 0.5,
				"settings %s tab %d has a %.0fpx row in a %.0fpx column" % [lc, i, _widest_child(rows), rows.size.x])
			var labelled := 0
			for row in rows.get_children():
				if row.get_child_count() >= 2:
					labelled += 1
					expect(String((row.get_child(0) as Label).text) != "",
						"settings %s tab %d row %d lost its label" % [lc, i, labelled])
			expect(labelled >= 2, "settings %s tab %d shows only %d rows" % [lc, i, labelled])
	SettingsManager.set_value("language", "zh")
	_check_fonts(panel, "settings")
	await _release(panel)


func _widest_child(container: Container) -> float:
	var widest := 0.0
	for child in container.get_children():
		widest = maxf(widest, (child as Control).get_combined_minimum_size().x)
	return widest


func _test_pause_panel() -> void:
	var panel = await _instantiate(PAUSE_PANEL)
	if panel == null:
		return
	var box := panel.get_node_or_null("VBox") as VBoxContainer
	expect(box != null, "pause menu has no VBox")
	if box != null:
		# 返回游戏 / 存档 / 读档 / 回到上一个选择 / 设置 / 返回主界面。最后一项是
		# docs/游戏档案 承诺的「回到上一个选择」，少了它选择点快照就只是白写。
		expect(box.get_child_count() == PauseMenuUI.BUTTON_NAMES.size(),
			"the pause menu has %d entries, the script expects %d" % [box.get_child_count(), PauseMenuUI.BUTTON_NAMES.size()])
		for i in box.get_child_count():
			var button := box.get_child(i) as Button
			expect(button != null and String(button.name) == PauseMenuUI.BUTTON_NAMES[i],
				"pause entry %d is named '%s', the script binds '%s'"
				% [i, String(box.get_child(i).name), PauseMenuUI.BUTTON_NAMES[i]])
			expect(button != null and String(button.text) != "", "a pause entry is not a labelled button")
			expect(button.get_global_rect().end.y <= float(BASE_SIZE.y),
				"pause entry '%s' runs off the canvas (%s)" % [button.text, str(button.get_global_rect())])
		var need := box.get_combined_minimum_size()
		expect(need.y <= box.size.y + 0.5, "the pause list needs %.0fpx but has %.0fpx" % [need.y, box.size.y])
		# 6 个按钮加高之后，列表会顶到「第 N 天 · 第 N 幕」那一行：真窗口截图里就是被
		# 返回游戏按钮压住的。只量「不出画布」抓不到这种重叠，必须两两比对矩形。
		for pair in [["TitleLabel", "MetaLabel"], ["MetaLabel", "VBox"], ["VBox", "HintLabel"]]:
			var a := panel.get_node_or_null(String(pair[0])) as Control
			var b := panel.get_node_or_null(String(pair[1])) as Control
			expect(a != null and b != null, "pause menu is missing %s or %s" % [pair[0], pair[1]])
			if a != null and b != null:
				var ra: Rect2 = a.get_global_rect()
				var rb: Rect2 = b.get_global_rect()
				expect(not ra.intersects(rb),
					"'%s' overlaps '%s' (%s vs %s)" % [pair[0], pair[1], str(ra), str(rb)])
	_check_fonts(panel, "pause_menu")
	await _release(panel)


func _test_save_panel() -> void:
	var load_panel = await _instantiate(SAVE_PANEL)
	if load_panel == null:
		return
	(load_panel as SaveLoadUI).mode = "load"
	(load_panel as SaveLoadUI).rebuild()
	await get_tree().process_frame
	var rows := load_panel.get_node_or_null("RowBox") as VBoxContainer
	expect(rows != null, "save panel has no RowBox")
	if rows != null:
		# 5 slots + the autosave row, and one 删除 button per real slot.
		expect(rows.get_child_count() == StateManager.MAX_SAVE_SLOTS + 1,
			"the load list shows %d rows" % rows.get_child_count())
		var buttons := 0
		for row in rows.get_children():
			buttons += row.get_child_count()
			expect((row as Control).get_global_rect().end.x <= float(BASE_SIZE.x),
				"a save row runs off the canvas (%s)" % str(row.get_global_rect()))
		expect(buttons == StateManager.MAX_SAVE_SLOTS * 2 + 1,
			"the load list built %d buttons, expected %d" % [buttons, StateManager.MAX_SAVE_SLOTS * 2 + 1])
		var close := load_panel.get_node_or_null("CloseButton") as Button
		var title := load_panel.get_node_or_null("TitleLabel") as Label
		expect(close != null and title != null and not close.get_global_rect().intersects(title.get_global_rect())
			and not close.get_global_rect().intersects(rows.get_global_rect()),
			"the save/load return button is missing or overlaps the panel")
	_check_fonts(load_panel, "save_load")
	await _release(load_panel)


# ------------------------------------------------------------------------ overlay stack

## The pause menu, settings and save list are Controls inside the live scene, not
## CanvasLayers, and only the topmost one may answer to Esc. A stale depth counter makes the
## next scene deaf to the advance key, so this counts every transition.
func _test_overlay_stack() -> void:
	expect(GameManager.ui_overlay_depth == 0, "%d overlays were left open by an earlier test" % GameManager.ui_overlay_depth)
	var pause := GameManager.open_overlay(PAUSE_PANEL)
	expect(pause != null, "the pause menu could not be opened as an overlay")
	if pause == null:
		return
	expect(GameManager.ui_overlay_depth == 1, "depth is %d after one overlay" % GameManager.ui_overlay_depth)
	expect(GameManager.is_overlay_open(), "is_overlay_open() says nothing is open")
	expect(GameManager.is_top_overlay(pause), "the only overlay is not the topmost")

	var settings := GameManager.open_overlay(SETTINGS_PANEL)
	expect(settings != null and GameManager.ui_overlay_depth == 2,
		"depth is %d with settings stacked on the pause menu" % GameManager.ui_overlay_depth)
	expect(not GameManager.is_top_overlay(pause), "Esc would close the pause menu through settings")

	GameManager.close_top_overlay()
	expect(GameManager.ui_overlay_depth == 1, "closing the top overlay left depth at %d" % GameManager.ui_overlay_depth)

	# A panel freed by a scene change must drop out of the stack. The pause menu underneath is
	# still open, so the depth has to land on 1 - staying at 2 would deafen the scene.
	var orphan := GameManager.open_overlay(SAVE_PANEL)
	orphan.queue_free()
	for _i in 4:
		await get_tree().process_frame
	expect(GameManager.ui_overlay_depth == 1,
		"a freed overlay still holds the depth at %d" % GameManager.ui_overlay_depth)
	expect(GameManager.is_top_overlay(pause),
		"after freeing the top panel the pause menu is not topmost")

	GameManager.close_all_overlays()
	expect(GameManager.ui_overlay_depth == 0 and not GameManager.is_overlay_open(),
		"close_all_overlays() left depth at %d" % GameManager.ui_overlay_depth)


func _test_scene_uids() -> void:
	var seen := {}
	for path in _collect_files("res://scenes", ["tscn"]):
		var text := _read_file(path)
		var start := text.find('uid="uid://')
		if start < 0:
			expect(false, "%s has no uid" % path)
			continue
		start += 6
		var uid := text.substr(start, text.find('"', start) - start)
		if seen.has(uid):
			expect(false, "duplicate uid %s in %s and %s" % [uid, seen[uid], path])
		else:
			seen[uid] = path


func _test_scene_references() -> void:
	var data: Dictionary = GameManager.scenes_data
	expect(data.size() >= 34, "only %d scenes loaded from data/scenes" % data.size())

	for scene_id in data:
		var entry: Dictionary = data[scene_id]
		expect(entry.get("id", "") == scene_id, "%s: json id mismatch" % scene_id)
		expect(entry.has("beats"), "%s: missing beats" % scene_id)
		# 空 beats 不是排版问题，是内存问题：场景刚进树就自走，等于同一帧里第二次
		# change_scene_to_file，Godot 4.4 只处理最后一次待换场景，刚实例化的那个被摘出树却
		# 不释放（实测每漏一个约 12 个 Label、5 个 ProgressBar 留在 ObjectDB 里）。
		expect((entry.get("beats", []) as Array).size() > 0,
			"%s: beats 为空，进场即自走会造成同帧两次换场景" % scene_id)

		var targets: Array = []
		for choice in entry.get("choices", []):
			expect(choice.has("text"), "%s: choice without text" % scene_id)
			expect(choice.has("effects"), "%s: choice without effects" % scene_id)
			targets.append(choice.get("next", ""))
		if entry.get("choices", []).is_empty():
			targets.append(entry.get("next", ""))
			# A 回照 scene has no choices, so it must be able to walk on by itself.
			expect(String(entry.get("next", "")) != "", "%s: echo scene has no next" % scene_id)
		expect(String(entry.get("cam", "")) != "", "%s: missing cam" % scene_id)

		for target in targets:
			if target == "" or target == "ending_demo":
				continue
			expect(data.has(target), "%s points at unknown scene '%s'" % [scene_id, target])
			var tscn := GameManager.scene_path(target)
			if tscn != "":
				expect(ResourceLoader.exists(tscn), "%s has no .tscn for '%s'" % [scene_id, target])

	# The id -> path rule lives once, in GameManager.
	expect(GameManager.scene_path("s2_03") == "res://scenes/act2/s2_03.tscn",
		"scene_path() says '%s' for s2_03" % GameManager.scene_path("s2_03"))
	expect(GameManager.scene_path("nonsense") == "", "a malformed id should resolve to nothing")


func _test_ending_scene() -> void:
	var scene = await _instantiate("res://scenes/ending.tscn")
	if scene == null:
		return
	var gallery := scene.get_node_or_null("GalleryPanel/GalleryBox/GalleryList")
	expect(gallery != null and gallery.get_child_count() == 9,
		"ending gallery shows %d of 9 endings" % (gallery.get_child_count() if gallery else 0))
	if gallery != null:
		var grid := gallery as Control
		expect(grid.get_global_rect().end.x <= float(BASE_SIZE.x),
			"ending gallery %s runs past the %dpx base width" % [str(grid.get_global_rect()), BASE_SIZE.x])
	_check_fonts(scene, "ending")
	await _release(scene)


## The 图鉴 overlay and the ending card draw their nine tiles through one shared builder, so the
## two must agree cell for cell. A second copy that drifted - re-sorted, or reading a different
## field, or locking on a different rule - reads as two different games to anyone who browses the
## gallery before finishing a run, and nothing else here would notice.
func _test_ending_gallery() -> void:
	var overlay = await _instantiate(GALLERY_PANEL)
	if overlay == null:
		return
	var cards = await _instantiate("res://scenes/ending.tscn")

	var olist := overlay.get_node_or_null("GalleryPanel/GalleryBox/GalleryList") as GridContainer
	var total := GameManager.endings_data.size()
	expect(olist != null and olist.get_child_count() == total,
		"gallery overlay shows %d cells, expected %d" % [olist.get_child_count() if olist else 0, total])
	if olist == null:
		await _release(overlay)
		if cards != null:
			await _release(cards)
		return
	expect(olist.columns == total,
		"gallery grid wraps into %d columns instead of one row of %d" % [olist.columns, total])

	var rect: Rect2 = olist.get_global_rect()
	expect(rect.position.x >= 0.0 and rect.end.x <= float(BASE_SIZE.x),
		"gallery overlay %s runs past the %dx%d base canvas" % [str(rect), BASE_SIZE.x, BASE_SIZE.y])
	expect(rect.position.y >= 0.0 and rect.end.y <= float(BASE_SIZE.y),
		"gallery overlay %s runs past the %dx%d base canvas" % [str(rect), BASE_SIZE.x, BASE_SIZE.y])

	var ohead := overlay.get_node_or_null("GalleryPanel/GalleryBox/GalleryLabel") as Label
	if ohead == null:
		expect(false, "the gallery overlay has no progress header")
	else:
		expect(ohead.text != "", "the gallery overlay's progress header is empty")

	# A cell is 112 x 68 for two wrapped lines of the 24px step. The old 60px cell clipped the
	# second line away vertically, so 「活下来的小白」 drew as 「活下来的」 and nothing else - the
	# author's 2026-11-30 screenshot. Measure the real wrapped height of every title against the
	# cell at every step, not just the text string.
	for step in SettingsManager.FONT_STEPS:
		SettingsManager.set_value("font_size", step)
		var probe = await _instantiate(GALLERY_PANEL)
		if probe == null:
			continue
		var plist := probe.get_node_or_null("GalleryPanel/GalleryBox/GalleryList") as GridContainer
		if plist != null:
			for i in plist.get_child_count():
				var cell := plist.get_child(i) as Label
				if cell == null:
					continue
				expect(cell.autowrap_mode == TextServer.AUTOWRAP_ARBITRARY,
					"结局图鉴格子用了 WORD_SMART 折行：中文没有空格，找不到断点就整行裁掉（'%s'）" % cell.text)
				var font := cell.get_theme_font("font")
				var fpx := cell.get_theme_font_size("font_size")
				if font != null and fpx > 0 and cell.size.x > 0.0:
					var measured := font.get_multiline_string_size(
						cell.text, HORIZONTAL_ALIGNMENT_CENTER, cell.size.x, fpx)
					expect(measured.y <= cell.size.y + 0.5,
						"%s: 图鉴格子 '%s' 折行后要 %.0fpx，格子只有 %.0fpx——第二行会被裁掉"
						% [step, cell.text, measured.y, cell.size.y])
		await _release(probe)
	SettingsManager.set_value("font_size", "normal")

	if cards != null:
		var clist := cards.get_node_or_null("GalleryPanel/GalleryBox/GalleryList") as GridContainer
		var chead := cards.get_node_or_null("GalleryPanel/GalleryBox/GalleryLabel") as Label
		if clist == null:
			expect(false, "the ending card has no gallery list to compare against the overlay")
		elif clist.get_child_count() != olist.get_child_count():
			expect(false, "the ending card draws %d cells, the overlay %d" % [clist.get_child_count(), olist.get_child_count()])
		else:
			for i in olist.get_child_count():
				var a := _gallery_cell_text(olist, i)
				var b := _gallery_cell_text(clist, i)
				expect(a != "", "gallery overlay cell %d draws no text at all" % i)
				expect(a == b, "gallery cell %d reads '%s' in the overlay but '%s' on the ending card" % [i, a, b])
		if chead != null and ohead != null:
			expect(chead.text == ohead.text,
				"gallery progress reads '%s' in the overlay but '%s' on the ending card" % [ohead.text, chead.text])
		await _release(cards)

	_check_fonts(overlay, "ending_gallery")
	await _release(overlay)

	# The menu has to open the scene this gate just measured, and Esc has to close only it.
	expect(MainMenuUI.GALLERY_PATH == GALLERY_PANEL,
		"the main menu opens %s, not the panel this gate measured (%s)" % [MainMenuUI.GALLERY_PATH, GALLERY_PANEL])
	var opened := GameManager.open_overlay(GALLERY_PANEL)
	expect(opened != null and GameManager.ui_overlay_depth == 1,
		"the gallery did not open as an overlay (depth %d)" % GameManager.ui_overlay_depth)
	expect(GameManager.is_top_overlay(opened), "the gallery is not the topmost overlay")
	GameManager.close_top_overlay()
	await get_tree().process_frame
	expect(GameManager.ui_overlay_depth == 0, "closing the gallery left depth at %d" % GameManager.ui_overlay_depth)


# ------------------------------------------------------------------------------ helpers

func _instantiate(path: String) -> Node:
	var packed := load(path) as PackedScene
	if packed == null:
		expect(false, "cannot load %s" % path)
		return null
	var node := packed.instantiate()
	add_child(node)
	for _i in 6:
		await get_tree().process_frame
	_check_control_rects(node, path)
	return node


## A Control whose anchor preset and offsets disagree collapses to zero width or height and
## shows nothing - and Godot stays silent about it. Every scene the gate instantiates is swept,
## so a hand-edited .tscn cannot ship an invisible panel.
func _check_control_rects(scene: Node, path: String) -> void:
	for node in _flatten(scene):
		var control := node as Control
		if control == null:
			continue
		var size := control.size
		expect(size.x > 0.0 and size.y > 0.0,
			"%s: %s measures %s - anchors and offsets disagree" % [path, str(control.get_path()), str(size)])


func _gallery_cell_text(list: GridContainer, index: int) -> String:
	var label := list.get_child(index) as Label
	return "" if label == null else label.text


func _release(node: Node) -> void:
	node.queue_free()
	for _i in 4:
		await get_tree().process_frame


func _check_fonts(root: Node, label: String) -> void:
	for node in _flatten(root):
		# Only text-drawing controls have a readable size. Containers, ColorRects and Panels all
		# answer get_theme_font_size("font_size") with the theme default (16): harmless under the
		# old 12px floor, 48 false alarms against the 24px one this base needs.
		if not (node is Label or node is Button or node is RichTextLabel):
			continue
		var control := node as Control
		var size := _font_size(control)
		if size == 0:
			continue
		expect(size >= MIN_FONT and size <= MAX_FONT,
			"%s: %s font size %d is outside %d-%d for a %dx%d base" % [label, control.name, size, MIN_FONT, MAX_FONT, BASE_SIZE.x, BASE_SIZE.y])
		expect(size % SettingsManager.FONT_GRID == 0,
			"%s: %s font size %d is off the font's %dpx grid, so its stems come out two widths wide" % [label, control.name, size, SettingsManager.FONT_GRID])
	_check_text_rects(root, label)


## A Label's box grows to the font's line height, so an offset left behind by a base-resolution
## migration does not clip the text - it pushes the ink into whatever sits under it, and the two
## *declared* frames may still miss each other. Measure the boxes the engine ends up with, pairwise
## inside one panel: that is how the v2.0 main menu drew its title through the subtitle.
func _check_text_rects(root: Node, label: String) -> void:
	var names: Array = []
	var rects: Array = []
	var nodes: Array = []
	for node in _flatten(root):
		if not (node is Label or node is Button or node is RichTextLabel):
			continue
		var control := node as Control
		var rect := control.get_global_rect()
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		if _text_of(control) == "":
			continue
		names.append(String(control.name))
		rects.append(rect)
		nodes.append(control)
	for i in names.size():
		for j in range(i + 1, names.size()):
			if _is_ancestor(nodes[i], nodes[j]) or _is_ancestor(nodes[j], nodes[i]):
				continue
			var a := rects[i] as Rect2
			var b := rects[j] as Rect2
			var pair := "%s: %s %s prints on top of %s %s" % [label, names[i], str(a), names[j], str(b)]
			expect(not a.intersects(b), pair)


func _is_ancestor(node: Node, other: Node) -> bool:
	var parent := other.get_parent()
	while parent != null:
		if parent == node:
			return true
		parent = parent.get_parent()
	return false


## The text a control actually draws, whichever of the two shapes the property comes in.
func _text_of(control: Control) -> String:
	if control is RichTextLabel:
		return (control as RichTextLabel).text
	return control.get("text")


func _font_size(control: Control) -> int:
	if control is RichTextLabel:
		return control.get_theme_font_size("normal_font_size") if control.has_theme_font_size("normal_font_size") else 0
	return control.get_theme_font_size("font_size") if control.has_theme_font_size("font_size") else 0


func _count_labels(root: Node) -> int:
	var total := 0
	for node in _flatten(root):
		if node is Label:
			total += 1
	return total


func _flatten(root: Node) -> Array:
	var out: Array = [root]
	for child in root.get_children():
		out.append_array(_flatten(child))
	return out


func _write_raw(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(text)
	file.close()


func _read_file(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	return text


## Every directory named "preview" under `path`, so the .gdignore list above can be checked against
## what is actually on disk instead of against whatever someone remembered to add.
func _preview_dirs(path: String) -> Array:
	var out: Array = []
	var dir := DirAccess.open(path)
	if dir == null:
		return out
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		var full := path.path_join(name)
		if dir.current_is_dir() and not name.begins_with("."):
			if name == "preview":
				out.append(full)
			out.append_array(_preview_dirs(full))
		name = dir.get_next()
	dir.list_dir_end()
	return out


func _collect_files(path: String, extensions: Array) -> Array:
	var out: Array = []
	var dir := DirAccess.open(path)
	if dir == null:
		return out
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name.begins_with("."):
			name = dir.get_next()
			continue
		var full := path.path_join(name)
		if dir.current_is_dir():
			out.append_array(_collect_files(full, extensions))
		elif name.get_extension() in extensions:
			out.append(full)
		name = dir.get_next()
	dir.list_dir_end()
	return out

## English prose is authored to the same dialogue box, but Latin glyphs are narrower and the box
## holds three CJK lines. `SceneController.apply_fonts()` caps the English body at 36px; this
## check measures the real wrapped height of every shipped `beats_en` line at that size, so a
## translation that runs long fails here instead of clipping its last line on screen.
func _test_english_fit() -> void:
	var path := String(ProjectSettings.get_setting("gui/theme/custom_font", ""))
	var font := FontCoverage.font_from_path(path) if path != "" else null
	expect(font != null, "english fit: bundled font not readable at %s" % path)
	if font == null:
		return
	var width := 560.0
	var height := 144.0
	var px := 36
	var frame := SceneControllerScript.choice_style(SceneControllerScript.CHOICE_FILL, SceneControllerScript.CHOICE_BORDER)
	var choice_width := SceneControllerScript.CHOICE_WIDTH - frame.get_minimum_size().x
	for entry in GameManager.scenes_data.values():
		var scene: Dictionary = entry
		var lines: Array = scene.get("beats_en", [])
		for line in lines:
			var size := font.get_multiline_string_size(String(line), HORIZONTAL_ALIGNMENT_LEFT, width, px)
			expect(size.y <= height,
				"%s: 英文正文 %dpx 折行后高 %.0f，超过对白框 %.0f：\"%s\""
				% [String(scene.get("id", "?")), px, size.y, height, String(line)])
		for variant in (scene.get("variants", {}) as Dictionary).values():
			for line in (variant as Dictionary).get("beats_en", []) as Array:
				var size := font.get_multiline_string_size(String(line), HORIZONTAL_ALIGNMENT_LEFT, width, px)
				expect(size.y <= height,
					"%s: 英文变体正文 %dpx 折行后高 %.0f，超过对白框 %.0f：\"%s\""
					% [String(scene.get("id", "?")), px, size.y, height, String(line)])
		for choice in scene.get("choices", []) as Array:
			var label := String(choice.get("text_en", choice.get("text", "")))
			var needed := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
			expect(needed <= choice_width,
				"%s: 英文选项 '%s' 宽 %.0fpx，按钮只装得下 %.0fpx"
				% [String(scene.get("id", "?")), label, needed, choice_width])

## The ending card is two fixed-height paragraphs, so a step that does not fit does not grow the
## box - it silently drops the last line. That is exactly what shipped in v2.11 and v2.12: at
## `large` (48px) all nine cards overflowed, street_bond by two whole lines, and the screenshot the
## author sent back showed 「它...」 cut mid-sentence. EndingSceneController caps the card body at
## 36px; this measures the real wrapped height of every card at every step, so a longer ending
## fails here instead of reading as a typo on screen.
func _test_ending_fit() -> void:
	var ids := {}
	for entry in GameManager.endings_data:
		ids[String(entry.get("id", ""))] = entry
	expect(ids.size() == 9, "结局数据不是 9 条，折行门禁只量到 %d 条" % ids.size())
	var original: Variant = SettingsManager.get_value("font_size")
	for step in SettingsManager.FONT_STEPS:
		SettingsManager.set_value("font_size", step)
		var scene = await _instantiate("res://scenes/ending.tscn")
		if scene == null:
			continue
		var cat := scene.get_node_or_null("EndingPanel/CatText") as RichTextLabel
		var echo := scene.get_node_or_null("EndingPanel/EchoText") as RichTextLabel
		expect(cat != null and echo != null, "ending 场景缺少 CatText / EchoText，折行门禁量不了")
		if cat == null or echo == null:
			await _release(scene)
			continue
		# EndingSceneController._relabel() 只在 _ready 里跑一次；换字号时它自己会重排，这里
		# 直接把九张卡的正文灌进去，量的是「最坏的那一张」而不是默认那一张。
		for eid in ids:
			var info: Dictionary = ids[eid]
			cat.text = "[color=#ffd866]%s[/color]\n%s" % [
				SettingsManager.t("ending.cat_tag"), EndingJudge.localized_field(info, "cat_text")]
			echo.text = "[color=#88ccff]%s[/color]\n%s" % [
				SettingsManager.t("ending.echo_tag"), EndingJudge.localized_field(info, "echo_text")]
			await get_tree().process_frame
			await get_tree().process_frame
			var cat_need := cat.get_content_height()
			var echo_need := echo.get_content_height()
			expect(cat_need <= cat.size.y + 0.5,
				"%s/%s: 结局卡正文需要 %.0fpx，框只有 %.0fpx——最后一行会被裁掉"
				% [step, eid, cat_need, cat.size.y])
			expect(echo_need <= echo.size.y + 0.5,
				"%s/%s: 结局卡回照需要 %.0fpx，框只有 %.0fpx——最后一行会被裁掉"
				% [step, eid, echo_need, echo.size.y])
		await _release(scene)
	SettingsManager.set_value("font_size", original)

## The day/time line is the one piece of continuity the player reads without being told to. It was
## wrong: s4_05 was day 5 night and s5_01 day 5 daytime, so entering act 5 the clock went backwards
## by a night (author asked for a 「再检查一遍游戏顺序与剧情」 pass, 2026-11-30). Scenes form a
## graph, not a list, so this walks the *story* order - act 1..6 by act, then the epilogues - and
## requires the clock to never run backwards. Act 7 is excluded from the comparison against act 6
## because its eight scenes are exclusive siblings, not a sequence.
const EPILOGUE_ACT := 7

func _test_story_clock() -> void:
	# Order of the day within one day. 雨中 shares 白天's slot: it is a weather, not a later hour.
	var rank := {"清晨": 1, "白天": 2, "雨中": 2, "傍晚": 3, "夜": 4, "深夜": 5}
	for key in rank:
		expect(SettingsManager.has_string("time." + String(key)),
			"时间档 '%s' 没有对应的 i18n 条目，英文模式下会回落中文" % String(key))

	var ordered: Array = []
	for scene_id in GameManager.scenes_data:
		var entry: Dictionary = GameManager.scenes_data[scene_id]
		if int(entry.get("act", 0)) < EPILOGUE_ACT:
			ordered.append(String(scene_id))
	ordered.sort_custom(func(a: String, b: String):
		var ea: Dictionary = GameManager.scenes_data[a]
		var eb: Dictionary = GameManager.scenes_data[b]
		return int(ea.get("act", 0)) < int(eb.get("act", 0)) or (
			int(ea.get("act", 0)) == int(eb.get("act", 0)) and a < b))

	var worst := ""
	var prev_id := ""
	var prev_key := -1
	var prev_day := -1
	for scene_id in ordered:
		var entry: Dictionary = GameManager.scenes_data[scene_id]
		var day := int(entry.get("day", 0))
		var time := String(entry.get("time", ""))
		expect(day >= 1 and day <= 7, "%s 的 day 是 %d，剧本只有七天" % [scene_id, day])
		expect(rank.has(time), "%s 的 time '%s' 不在时间档里（%s）" % [scene_id, time, ", ".join(rank.keys())])
		if not rank.has(time):
			continue
		var key := day * 10 + int(rank[time])
		if prev_key >= 0 and key < prev_key:
			worst = "%s（第%d天%s）排在 %s（第%d天%s）之后" % [
				scene_id, day, time, prev_id, prev_day, "?"]
			expect(false, "剧情时钟倒退了：%s——玩家会看到时间往回走" % worst)
		prev_key = key
		prev_day = day
		prev_id = scene_id

	# The epilogues all sit inside day 7; what matters there is that each one is a plausible
	# continuation of the night before, so they may not land before 清晨 of day 7.
	for scene_id in GameManager.scenes_data:
		var entry: Dictionary = GameManager.scenes_data[scene_id]
		if int(entry.get("act", 0)) != EPILOGUE_ACT:
			continue
		expect(int(entry.get("day", 0)) == 7,
			"第七幕的 %s 不在第 7 天（现在是第 %d 天）——八个尾声都是第七天内的分支"
			% [scene_id, int(entry.get("day", 0))])

