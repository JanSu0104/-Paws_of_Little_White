extends Node

## Player settings: language, font size, picture scale, fullscreen, framerate, volumes,
## typewriter speed, autosave and key bindings. Persisted to user://settings.json, applied
## live, and broadcast with settings_changed so open panels relabel themselves.
##
## Three knobs were dropped from an earlier draft because they overlapped or broke a standing
## rule: window-size presets duplicated "画面缩放" (a window is just base x scale),
## "ui_scale" (content_scale_factor) crops the fixed 1280x720 layout instead of enlarging it,
## and a "stretch to fill" mode contradicts docs/美术风格规范.md ("非整除比例加黑边，绝不拉伸").
## One scale step plus a fullscreen switch covers all three.
##
## Every engine call here was verified against this exact Godot build with tools/api_probe*.gd
## and tools/scale_probe.gd. Names that do not exist in 4.4 - InputMap.action_set_keys /
## action_get_keys / action_clear, OS.set_fullscreen, Window.mode_changed, Window.resizable,
## Window.content_scale_dpi_scale, the audio/settings/buses/... setting key - must not come
## back. A wrong name is a parse error, and a parse error here would leave the game running
## with no settings at all: the silent failure this project has been bitten by before.

signal settings_changed(key: String)

const SETTINGS_PATH := "user://settings.json"
const SCHEMA_VERSION := 1

const ACTION_ADVANCE := "advance"
const ACTION_PAUSE := "pause_menu"
const ACTION_QUICK_SAVE := "quick_save"
const ACTION_QUICK_LOAD := "quick_load"
const REBINDABLE_ACTIONS := [ACTION_ADVANCE, ACTION_PAUSE, ACTION_QUICK_SAVE, ACTION_QUICK_LOAD]

## Integer only, per the art rules: Window.CONTENT_SCALE_STRETCH_INTEGER == 1.
## Fractional (0) is the other choice: the canvas takes whatever size the window has.
const STRETCH_INTEGER := 1
const STRETCH_FRACTIONAL := 0

## "fit" leaves the window to the player and scales the canvas to it - any size, any ratio.
## "int" forces the window onto a whole multiple of the base canvas so no pixel is ever split.
## A number pins the window to that many canvases (3 -> 3840x2160), clamped to the display.
const SCALE_FIT := "fit"
const SCALE_INT := "int"
const SCALE_STEPS := [SCALE_FIT, SCALE_INT, "1", "2", "3", "4", "6"]
const FPS_CAPS := [0, 30, 60, 120, 144]
const LANGUAGES := ["zh", "en"]
const VOLUME_STEP := 5

## Seconds per character. "instant" is not 0 duration: a tween of 0 never fires its
## completion callback reliably, so instant still takes a frame. These are reveal floors, not
## reading speeds - a beat is always readable by clicking through it, so the steps only have to
## stay slow enough that the text doesn't arrive in a single blur.
const TYPEWRITER_DELAY := {"slow": 0.11, "normal": 0.06, "fast": 0.03, "instant": 0.001}
const TYPEWRITER_STEPS := ["slow", "normal", "fast", "instant"]

## Font sizes are absolute pixels on the 1280x720 base canvas, and every one of them is a whole
## multiple of the font's 12px design grid (FONT_GRID). Measured with tools/font_grid_probe.tscn:
## at 24/36/48/60 a CJK stem is one uniform width (36px -> 79% of runs exactly 3px), at 28/32/40/52
## the outline rasterizer alternates between two stem widths (32px -> 61% 3px but 17% 2px), which is
## the "字糊成一坨" the reader sees. The grid is why the ladder only has four rungs - the step from
## one rung to the next is 50%, not 12% - and why "large" now needs a taller dialogue box.
## "large" is the biggest step that still fits the dialogue panel and the four-choice list, which
## tools/ui_check.gd re-measures at every step: body has to leave 3 lines, the list 4 buttons, and
## the HUD grid has to stay inside its band - that last one is why "hud" does not grow past 24.
const FONT_GRID := 12
const FONT_STEPS := ["small", "normal", "large"]
const FONT_TABLE := {
	"small": {"title": 36, "speaker": 24, "body": 24, "button": 24, "hud": 24, "dense": 24, "meta": 24, "visual": 120},
	"normal": {"title": 48, "speaker": 36, "body": 36, "button": 36, "hud": 24, "dense": 24, "meta": 24, "visual": 120},
	"large": {"title": 60, "speaker": 48, "body": 48, "button": 36, "hud": 24, "dense": 24, "meta": 36, "visual": 120},
}

const DEFAULT_KEYBINDS := {
	ACTION_ADVANCE: [
		{"type": "mouse", "button": MOUSE_BUTTON_LEFT},
		{"type": "key", "physical": KEY_SPACE},
		{"type": "key", "physical": KEY_ENTER},
	],
	ACTION_PAUSE: [{"type": "key", "physical": KEY_ESCAPE}],
	ACTION_QUICK_SAVE: [{"type": "key", "physical": KEY_F5}],
	ACTION_QUICK_LOAD: [{"type": "key", "physical": KEY_F9}],
}

const DEFAULTS := {
	"schema": SCHEMA_VERSION,
	"language": "zh",
	"master_volume": 80,
	"bgm_volume": 70,
	"sfx_volume": 70,
	"fps_cap": 0,
	"autosave": true,
	"typewriter": "normal",
	"font_size": "normal",
	"scale_step": SCALE_FIT,
	"fullscreen": false,
	"keybinds": DEFAULT_KEYBINDS,
}

var values: Dictionary = {}

var _strings: Dictionary = {}
var _translations: Array = []


func _ready() -> void:
	load_strings()
	load_settings()
	for locale in LANGUAGES:
		_register_translation(locale)
	apply_all()


# ----------------------------------------------------------------------- persistence

func defaults() -> Dictionary:
	return DEFAULTS.duplicate(true)


func load_settings() -> void:
	values = DEFAULTS.duplicate(true)
	if not FileAccess.file_exists(SETTINGS_PATH):
		return

	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return
	var text := file.get_as_text()
	file.close()

	var parsed := JSON.new()
	if parsed.parse(text) != OK or not (parsed.data is Dictionary):
		push_warning("settings.json is unreadable, falling back to defaults")
		return

	# Only keys this version knows about, so a hand-edited file cannot inject a setting the
	# apply step would not understand.
	var stored: Dictionary = parsed.data
	for key in DEFAULTS:
		if key == "keybinds":
			continue
		if stored.has(key):
			values[key] = _clamp_value(key, stored[key])
	values["keybinds"] = _sanitised_keybinds(stored.get("keybinds", {}))
	values["schema"] = SCHEMA_VERSION


func save_settings() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s (code %d)" % [SETTINGS_PATH, FileAccess.get_open_error()])
		return
	file.store_string(JSON.stringify(values, "\t"))
	file.close()


func reset_to_defaults() -> void:
	values = DEFAULTS.duplicate(true)
	apply_all()
	save_settings()
	for key in DEFAULTS:
		settings_changed.emit(key)


func _clamp_value(key: String, raw: Variant) -> Variant:
	match key:
		"master_volume", "bgm_volume", "sfx_volume":
			return clampi(int(raw), 0, 100)
		"fps_cap":
			return int(raw) if FPS_CAPS.has(int(raw)) else DEFAULTS.fps_cap
		"typewriter":
			return String(raw) if TYPEWRITER_STEPS.has(String(raw)) else DEFAULTS.typewriter
		"font_size":
			return String(raw) if FONT_STEPS.has(String(raw)) else DEFAULTS.font_size
		"scale_step":
			return String(raw) if SCALE_STEPS.has(String(raw)) else DEFAULTS.scale_step
		"language":
			return String(raw) if LANGUAGES.has(String(raw)) else DEFAULTS.language
		"autosave", "fullscreen":
			return bool(raw)
	return raw


# ------------------------------------------------------------- typed accessors

func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


func set_value(key: String, value: Variant) -> void:
	if not DEFAULTS.has(key):
		push_warning("Unknown setting '%s'" % key)
		return
	var clamped: Variant = _clamp_value(key, value)
	if clamped == values.get(key):
		return
	values[key] = clamped
	_apply_key(key)
	save_settings()
	settings_changed.emit(key)


func font_px(kind: String) -> int:
	var table: Dictionary = FONT_TABLE.get(values.font_size, FONT_TABLE.normal)
	return int(table.get(kind, 16))


func typewriter_delay() -> float:
	return float(TYPEWRITER_DELAY.get(values.typewriter, 0.04))


func is_autosave_enabled() -> bool:
	return bool(values.autosave)


func locale() -> String:
	return String(values.language)


func volume_percent(key: String) -> int:
	return int(values.get(key, 100))


func key_events(action: String) -> Array:
	return values.keybinds.get(action, [])


# -------------------------------------------------------------------- localisation

func load_strings() -> void:
	_strings = DataLoader.load_i18n()


## The catalogues exactly as loaded, so tools/ui_check.gd can compare the zh and en key sets
## without keeping a third copy of the list.
func string_tables() -> Dictionary:
	return _strings


func t(key: String) -> String:
	var table: Dictionary = _strings.get(locale(), {})
	if table.has(key):
		return String(table[key])
	var zh: Dictionary = _strings.get("zh", {})
	if zh.has(key):
		return String(zh[key])
	return key


func has_string(key: String) -> bool:
	var current: Dictionary = _strings.get(locale(), {})
	var zh: Dictionary = _strings.get("zh", {})
	return current.has(key) or zh.has(key)


func string_keys() -> Array:
	var keys := {}
	for table in _strings.values():
		var as_dict: Dictionary = table
		for key in as_dict.keys():
			keys[key] = true
	return keys.keys()


## Built at runtime instead of through CSV translation files, so a missing or unimported
## .translation resource cannot silently drop every UI string in an export build.
func _register_translation(lc: String) -> void:
	var table: Dictionary = _strings.get(lc, {})
	var catalogue := Translation.new()
	catalogue.locale = lc
	for entry in table.keys():
		var key := String(entry)
		catalogue.add_message(key, String(table[key]))
	TranslationServer.add_translation(catalogue)
	_translations.append(catalogue)


func _rebuild_translations() -> void:
	for catalogue in _translations:
		TranslationServer.remove_translation(catalogue)
	_translations.clear()
	for lc in LANGUAGES:
		_register_translation(lc)


# ------------------------------------------------------------------------ applying

func apply_all() -> void:
	TranslationServer.set_locale(locale())
	_rebuild_translations()
	for key in ["master_volume", "bgm_volume", "sfx_volume", "fps_cap", "scale_step",
			"fullscreen"]:
		_apply_key(key)
	_apply_keybinds()


func _apply_key(key: String) -> void:
	match key:
		"language":
			TranslationServer.set_locale(locale())
			_rebuild_translations()
		"master_volume":
			_set_bus_volume("Master", values.master_volume)
		"bgm_volume":
			_set_bus_volume("BGM", values.bgm_volume)
		"sfx_volume":
			_set_bus_volume("SFX", values.sfx_volume)
		"fps_cap":
			Engine.max_fps = int(values.fps_cap)
		"scale_step", "fullscreen":
			_apply_display()
		_:
			pass


func _set_bus_volume(bus_name: String, percent: int) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		push_warning("Audio bus '%s' is missing; check audio/default_bus_layout.tres" % bus_name)
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(clampf(float(percent) / 100.0, 0.0, 1.0)))


## The picture-size policy. Re-runs when scale_step or fullscreen changes, and when
## GameManager notices the display itself changing - that is the bug v1.6 fixed: resizing the
## window or switching monitors used to leave the old canvas scale in place.
##
## The stretch mode is part of the policy, not a constant. "fit" has to be fractional or the
## canvas cannot follow an arbitrary window; "int" has to be integer or the whole point - one
## game pixel per whole screen pixel - is lost.
func _apply_display() -> void:
	var win := _win()
	if win == null:
		return
	var step := String(values.scale_step)
	var work := GameManager.work_area()
	win.content_scale_size = GameManager.BASE_VIEWPORT
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	win.set("content_scale_stretch", STRETCH_INTEGER if uses_grid(step, work) else STRETCH_FRACTIONAL)
	if not GameManager.manages_window():
		return

	if bool(values.fullscreen):
		win.set_mode(Window.MODE_FULLSCREEN)
		return

	win.set_mode(Window.MODE_WINDOWED)
	# "fit" owns nothing here except the safety net: a window bigger than the display puts its
	# own title bar off-screen and the player can no longer move it. The size they dragged to
	# is otherwise left exactly as it is.
	var want := window_target_for(win.size, step, work)
	if want != win.size:
		win.set_size(want)


## GameManager notices the screen size or the monitor changing and asks for a re-fit. Split
## this way so the display polling stays in one place and the preference stays in another.
func on_display_changed() -> void:
	_apply_display()


## Whole-number stretching, i.e. no split pixels and no bars inside the client area. Only true
## when the mode asks for it and the window can actually land on the grid: a pinned 6x on a
## 1512x841 display cannot, so it gets fractional instead of a window cut off at the edges.
func uses_grid(step: String, work: Vector2i) -> bool:
	if step == SCALE_FIT:
		return false
	if step == SCALE_INT:
		return true
	return pinned_size_for(int(step), work) == GameManager.BASE_VIEWPORT * int(step)


## What the window should be, given what it is now and what the player asked for. Pure, so
## tools/ui_check.gd can table-test it: headless has no display to clamp against.
func window_target_for(current: Vector2i, step: String, work: Vector2i) -> Vector2i:
	if step == SCALE_INT:
		# The biggest whole canvas that fits both the size the window is at and the work area,
		# floored at one canvas. The clamp matters most for the macOS zoom button, which reports
		# the maximized size in physical pixels (measured: 3024x1684 on a 1512x841 display).
		var area := Vector2i(mini(current.x, work.x), mini(current.y, work.y))
		return GameManager.BASE_VIEWPORT * GameManager.pixel_scale_for(area)
	if step == SCALE_FIT:
		return GameManager.clamp_keep_ratio(current, work)
	return pinned_size_for(int(step), work)


## The window a pinned step asks for, pulled back onto the display when it does not fit.
## The clamping rule itself is GameManager.clamp_keep_ratio(): the startup size needs it too,
## and GameManager is ready before this autoload exists.
func pinned_size_for(step: int, work: Vector2i) -> Vector2i:
	return GameManager.clamp_keep_ratio(GameManager.BASE_VIEWPORT * step, work)


## The other half of GameManager's poll. A dragged or zoomed window leaves the display untouched,
## so a screen-size check cannot see it; this is where the window gets its follow-up. What the
## follow-up *is* depends on the mode: "int" puts the window back on the pixel grid, "fit" leaves
## the player's size alone and only pulls an oversized window onto the display, a pinned step
## keeps that size. Returns true when the window moved, which re-arms the caller's stability count.
func settle_window_size(size: Vector2i) -> bool:
	if not GameManager.manages_window():
		return false
	var win := _win()
	var mode := win.mode
	if mode == Window.MODE_FULLSCREEN or mode == Window.MODE_MINIMIZED:
		# Fullscreen is the one case where bars inside the client are correct: the canvas cannot
		# be larger than the monitor, so aspect=keep centres what is left over.
		return false
	if mode == Window.MODE_MAXIMIZED and String(values.scale_step) != SCALE_INT:
		# The zoom button already fits the window to the screen. Resizing it here would undo it,
		# and fractional scaling makes the leftover space harmless anyway.
		return false
	var want := window_target_for(size, String(values.scale_step), GameManager.work_area())
	if want == win.size:
		return false
	if mode == Window.MODE_MAXIMIZED:
		# A maximized window ignores set_size, so drop to a plain window before resizing it.
		win.set_mode(Window.MODE_WINDOWED)
	win.set_size(want)
	return true


func _win() -> Window:
	return get_window()


# ------------------------------------------------------------------------ keybinds

func _sanitised_keybinds(raw: Variant) -> Dictionary:
	var out := {}
	for action in REBINDABLE_ACTIONS:
		var events: Array = []
		var source: Variant = null
		if raw is Dictionary and (raw as Dictionary).has(action):
			source = (raw as Dictionary)[action]
		elif DEFAULT_KEYBINDS.has(action):
			source = DEFAULT_KEYBINDS[action]

		if source is Array:
			for entry in source:
				if entry is Dictionary:
					# Store the round-tripped form, so a hand-edited or older file cannot leave a
					# binding shape that the comparison in bind_event() would not recognise.
					var canonical := event_to_dict(_event_from_dict(entry as Dictionary))
					if not canonical.is_empty():
						events.append(canonical)
		out[action] = events if not events.is_empty() else (DEFAULT_KEYBINDS[action] as Array).duplicate(true)
	return out


## Binds one more event to an action and takes it away from any other action, so a key never
## fires two commands at once.
func bind_event(action: String, event: InputEvent) -> bool:
	if not REBINDABLE_ACTIONS.has(action):
		push_warning("Action '%s' is not rebindable" % action)
		return false
	var entry := event_to_dict(event)
	if entry.is_empty():
		return false

	var taken := _binding_key(entry)
	for other in REBINDABLE_ACTIONS:
		var kept: Array = []
		for item in values.keybinds.get(other, []):
			if _binding_key(item as Dictionary) != taken:
				kept.append(item)
		values.keybinds[other] = kept

	values.keybinds[action].append(entry)
	_apply_keybinds()
	save_settings()
	settings_changed.emit("keybinds")
	return true


## Two descriptions of the same key are not equal as dictionaries: JSON turns every number into
## a float and an older file may omit "echo". Compare what the pair round-trips to instead.
func _binding_key(entry: Dictionary) -> String:
	return JSON.stringify(event_to_dict(_event_from_dict(entry)))


func reset_keybind(action: String) -> void:
	if not REBINDABLE_ACTIONS.has(action):
		return
	values.keybinds[action] = (DEFAULT_KEYBINDS[action] as Array).duplicate(true)
	_apply_keybinds()
	save_settings()
	settings_changed.emit("keybinds")


func _apply_keybinds() -> void:
	for action in REBINDABLE_ACTIONS:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action)
		for entry in values.keybinds.get(action, []):
			var event := _event_from_dict(entry as Dictionary)
			if event != null:
				InputMap.action_add_event(action, event)


func _event_from_dict(data: Dictionary) -> InputEvent:
	match String(data.get("type", "")):
		"key":
			var key := InputEventKey.new()
			key.physical_keycode = int(data.get("physical", 0))
			key.echo = bool(data.get("echo", false))
			if key.physical_keycode == KEY_NONE:
				return null
			return key
		"mouse":
			var button := InputEventMouseButton.new()
			button.button_index = int(data.get("button", MOUSE_BUTTON_LEFT))
			if button.button_index == MOUSE_BUTTON_NONE:
				return null
			return button
	return null


func event_to_dict(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.physical_keycode == KEY_NONE:
			return {}
		return {"type": "key", "physical": int(key.physical_keycode), "echo": false}
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_NONE:
			return {}
		return {"type": "mouse", "button": int(button.button_index)}
	return {}


## Human-readable label for a binding row, e.g. "Left Mouse Button" or "Escape (Physical)".
func event_label(entry: Dictionary) -> String:
	var event := _event_from_dict(entry)
	if event == null:
		return "?"
	return event.as_text()


func action_labels(action: String) -> String:
	var parts: Array = []
	for entry in values.keybinds.get(action, []):
		parts.append(event_label(entry as Dictionary))
	return " / ".join(parts)
