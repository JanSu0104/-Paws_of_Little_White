extends Node

signal game_started
signal scene_changed(scene_id: String)
signal ending_reached(ending_id: String)
signal health_zero
signal variable_changed(var_name: String, old_val: int, new_val: int)
signal overlays_changed(is_open: bool)
signal state_loaded

## Every key a choice's `effects` block may contain. An unrecognised key is a typo that would
## otherwise do nothing at all, silently, so both the engine and tools/ui_check.gd speak from
## this one list. `flags_remove` is the spelling - `flags_del` reads as nothing.
## `counts` was dropped 2026-11-23: no scene ever supplied one and nothing ever read one, so it was
## the same shape as the dead `cg` / `bg` fields the consumer gate was built to catch. A future
## survival clock should add its counter back with a real reader in the same change.
const CHOICE_EFFECT_KEYS := ["vars", "npc", "flags_add", "flags_remove"]

## Shown on the main menu and written into saves as the release this build came from. The
## save-format number lives in state.meta.version and the settings file has its own
## SCHEMA_VERSION; bumping one says nothing about the others.
const GAME_VERSION := "2.14"

var state: Dictionary = {
	"meta": {
		"version": GAME_VERSION,
		"run_id": "",
		"act": 1,
		"scene": "s1_01",
		"cam": "cat",
		"day": 1,
		"timestamp": 0
	},
	"vars": {
		"stamina": 70,
		"health": 100,
		"trust": 10,
		"wild": 30
	},
	"npc": {
		"heart": 0
	},
	"flags": [],
	"history": [],
	"ending_gallery": []
}

var scenes_data: Dictionary = {}
var endings_data: Array = []

const BASE_VIEWPORT := Vector2i(1280, 720)
const MAX_PIXEL_SCALE := 6

## A dragged or zoomed window changes the *window* size, which the screen poll below cannot see.
## Wait this many frames with the size unmoving before acting on it: during a drag every frame
## changes, and resizing mid-drag fights the mouse.
## Must stay below tools/window_probe.gd's SETTLE_FRAMES (8), or the probe reads "not done yet".
const WINDOW_SNAP_FRAMES := 4

## Overlays (pause menu, settings, save/load) are Control children of the live scene, never a
## CanvasLayer: a CanvasLayer draws in screen coordinates and ignores the content scale, so on
## a 1280x720 base it would render unscaled UI. Scenes ask the depth counter before advancing
## text or reacting to the advance key.
var _overlays: Array = []

## Depth the scene controllers consult before advancing dialogue. Derived from _overlays rather
## than stored beside it: a scene change frees any open panel, and a second copy of the count is
## how a freed overlay kept the depth raised and deafened the next scene.
var ui_overlay_depth: int:
	get:
		_prune_overlays()
		return _overlays.size()

var _toast_tween: Tween

var _last_screen_size := Vector2i.ZERO
var _watched_window_size := Vector2i.ZERO
var _window_stable_frames := 0


func _ready():
	apply_window_size()
	_last_screen_size = DisplayServer.screen_get_size()
	_watched_window_size = get_window().size
	load_all_data()
	reset_state()


## The one thing a startup-only window policy cannot survive: a monitor switch, a display
## resolution change, or a Retina scaling change mid-session. Polled instead of signal-based
## because measurements (tools/scale_probe.gd) showed Window.size_changed does not fire for
## programmatic resizes, so a listener would silently miss half of the cases.
##
## The screen poll only covers half of it. A dragged or zoomed window leaves the display
## untouched, so the second poll below watches the window itself and lets the policy react -
## snapping it onto the pixel grid only in "int" mode, otherwise just keeping it on the display.
func _process(_delta: float) -> void:
	if not manages_window():
		return
	var screen := DisplayServer.screen_get_size()
	if screen != _last_screen_size:
		_last_screen_size = screen
		_reset_window_watch()
		SettingsManager.on_display_changed()
	_watch_window_size()


## Counts frames in which the window size did not move, then asks SettingsManager what the window
## should be at that size. Re-arms itself from what the window actually reports, so a display
## server that clamps or ignores the request gets one attempt per stable period, not one per frame.
func _watch_window_size() -> void:
	var size := get_window().size
	if size != _watched_window_size:
		_watched_window_size = size
		_window_stable_frames = 0
		return
	_window_stable_frames += 1
	if _window_stable_frames < WINDOW_SNAP_FRAMES:
		return
	if SettingsManager.settle_window_size(size):
		_window_stable_frames = 0
		_watched_window_size = get_window().size


func _reset_window_watch() -> void:
	_watched_window_size = get_window().size
	_window_stable_frames = 0


## `props` are set before the panel enters the tree, so a panel can read them in _ready
## ({"mode": "save"} for the save list, {"mode": "load"} for the load list).
func open_overlay(path: String, props: Dictionary = {}) -> Control:
	_prune_overlays()
	var root := get_tree().current_scene
	if root == null:
		push_warning("No live scene to attach overlay " + path)
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		push_error("Overlay scene could not be loaded: " + path)
		return null
	var panel := packed.instantiate() as Control
	if panel == null:
		push_error("Overlay root is not a Control: " + path)
		return null
	for key in props:
		panel.set(key, props[key])
	var previous_focus := get_viewport().gui_get_focus_owner()
	if previous_focus != null:
		panel.set_meta("previous_focus", weakref(previous_focus))
	root.add_child(panel)
	_overlays.append(panel)
	overlays_changed.emit(true)
	return panel


func close_top_overlay() -> void:
	_prune_overlays()
	if _overlays.is_empty():
		overlays_changed.emit(false)
		return
	var panel: Control = _overlays.pop_back()
	if is_instance_valid(panel):
		panel.queue_free()
		if panel.has_meta("previous_focus"):
			var previous_focus := panel.get_meta("previous_focus") as WeakRef
			var control := previous_focus.get_ref() as Control
			if is_instance_valid(control) and control.is_visible_in_tree() and not control.is_queued_for_deletion():
				control.grab_focus()
	overlays_changed.emit(not _overlays.is_empty())


func close_all_overlays() -> void:
	for panel in _overlays:
		if is_instance_valid(panel):
			panel.queue_free()
	_overlays.clear()
	overlays_changed.emit(false)


func is_top_overlay(node: Node) -> bool:
	_prune_overlays()
	return not _overlays.is_empty() and _overlays.back() == node


## The panel that currently owns the keyboard, or null when the scene does.
func top_overlay() -> Control:
	_prune_overlays()
	return null if _overlays.is_empty() else _overlays.back()


func is_overlay_open() -> bool:
	return ui_overlay_depth > 0


## Panels are children of the scene that was live when they opened, so a change_scene frees
## them while this list still holds the references. Without pruning, a panel open at the last
## beat of a scene would leave the list non-empty and the next scene deaf to the advance key.
func _prune_overlays() -> void:
	var alive: Array = []
	for panel in _overlays:
		if is_instance_valid(panel):
			alive.append(panel)
	if alive.size() != _overlays.size():
		_overlays = alive
		overlays_changed.emit(not _overlays.is_empty())


## One-line confirmation shown by the scene's ToastLabel (see scenes/act1/template_scene.tscn).
func toast(text: String) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var label := root.get_node_or_null("ToastLabel") as Label
	if label == null:
		push_warning("Scene has no ToastLabel: " + String(root.name))
		return
	label.text = text
	label.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = label.create_tween()
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(label, "modulate:a", 0.0, 0.5)


func apply_window_size():
	# The size the window opens at: the largest canvas-shaped box the work area can hold.
	#
	# Deliberately not a whole-number multiple any more. At a 640x360 base the largest multiple
	# that fit a 1080p display was 3x = the whole screen, so the two rules agreed; at 1280x720 the
	# largest multiple is 1x, which opens a 1280x720 window in the corner of a 1920x1080 monitor.
	# "fit" is the default step, and its promise is that the picture fills the window the player
	# has - so the window starts filled. A saved "int" or pinned step resizes it one autoload
	# later, in SettingsManager._apply_display(): this script's _ready() runs before that
	# singleton exists, so the preference is not readable here.
	#
	# The old borderless-fullscreen shortcut on an exact-multiple display is gone for the same
	# reason: _apply_display() immediately put the window back to MODE_WINDOWED unless the player
	# had turned 全屏 on, so all it ever did was skip this sizing.
	if not manages_window():
		return
	get_window().size = largest_canvas_for(work_area())


## The largest box with the canvas' shape that fits inside `work` - the window-side mirror of
## stretch/aspect="keep", which fills one axis and centres the other. Pure so tools/ui_check.gd
## can table it; headless has no display to size against.
static func largest_canvas_for(work: Vector2i) -> Vector2i:
	if work.x <= 0 or work.y <= 0:
		return BASE_VIEWPORT
	var k: float = minf(float(work.x) / BASE_VIEWPORT.x, float(work.y) / BASE_VIEWPORT.y)
	return Vector2i(maxi(1, int(BASE_VIEWPORT.x * k)), maxi(1, int(BASE_VIEWPORT.y * k)))


## Whether this platform has a window we are allowed to size. Headless has none at all. Web has
## one the *page* owns: `set_size()` leaves the canvas where the browser put it and only shrinks
## the engine's viewport inside it, so the desktop rule "largest whole multiple of the work area"
## turned a 1242x1326 canvas into a 640x360 picture in its corner (measured on the v1.8 Web build:
## win 1242x1326 -> 640x360). Content scaling still applies there; resizing the window must not.
## Split into a pure function so tools/ui_check.gd can table-test the names.
static func window_is_ours(name: String) -> bool:
	return name != "headless" and name != "web"


static func manages_window() -> bool:
	return window_is_ours(DisplayServer.get_name())


## Work area (menu bar and dock excluded); falls back to the whole screen. Every window resize
## in this project is bounded by it, because a window taller than the work area puts its own
## title bar off-screen and the player can no longer move it.
func work_area() -> Vector2i:
	var usable: Vector2i = DisplayServer.screen_get_usable_rect(0).size
	if usable.x > 0 and usable.y > 0:
		return usable
	return DisplayServer.screen_get_size()


## The grid the window has to land on: the largest whole scale that fits, but never below one
## full canvas. The old floor-at-two asked a 1024x768 laptop for a window about twice its screen,
## which pushed the title bar off-screen - and one canvas is already the smallest honest picture.
## One canvas is still wider than a smaller screen, so callers bound the result with
## clamp_keep_ratio() rather than trusting this number to fit.
func pixel_scale_for(area: Vector2i) -> int:
	return maxi(1, _scale_fitting(area))


## Largest box with the wanted aspect ratio that fits inside `work`. Used instead of a per-axis
## clamp so a window that hangs off the screen keeps the shape the player chose.
##
## It lives here, not in SettingsManager, because apply_window_size() runs from this script's
## _ready() and SettingsManager is the last autoload: the singleton does not exist yet then.
## Static so both the startup size and the player's scale steps clamp the same way.
static func clamp_keep_ratio(want: Vector2i, work: Vector2i) -> Vector2i:
	if work.x <= 0 or work.y <= 0 or (want.x <= work.x and want.y <= work.y):
		return want
	var k: float = minf(float(work.x) / float(want.x), float(work.y) / float(want.y))
	return Vector2i(int(want.x * k), int(want.y * k))


func _scale_fitting(area: Vector2i) -> int:
	var factor := int(min(float(area.x) / BASE_VIEWPORT.x, float(area.y) / BASE_VIEWPORT.y))
	return clamp(factor, 0, MAX_PIXEL_SCALE)

func reset_state():
	state.meta.version = GAME_VERSION
	state.meta.run_id = ""
	state.meta.act = 1
	state.meta.scene = "s1_01"
	state.meta.cam = "cat"
	state.meta.day = 1
	state.meta.timestamp = 0
	state.vars.stamina = 70
	state.vars.health = 100
	state.vars.trust = 10
	state.vars.wild = 30
	state.npc.heart = 0
	state.flags.clear()
	state.history.clear()

func start_new_game():
	reset_state()
	state.meta.run_id = "%s/%d" % [str(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	game_started.emit()


## One place decides where a run begins, so the main menu and the ending screen restart alike.
func restart_run() -> void:
	start_new_game()
	goto_scene("s1_01")

func load_all_data():
	scenes_data = DataLoader.load_scenes()
	endings_data = DataLoader.load_endings()

func apply_choice_effects(effects: Dictionary):
	for key in effects:
		if not String(key) in CHOICE_EFFECT_KEYS:
			push_warning("choice effect '%s' is not implemented - it changes nothing" % key)

	if effects.has("vars"):
		for key in effects.vars:
			if state.vars.has(key):
				var old_val = state.vars[key]
				state.vars[key] = clamp(
					state.vars[key] + effects.vars[key],
					0, 100
				)
				variable_changed.emit(key, old_val, state.vars[key])

	if effects.has("npc"):
		for key in effects.npc:
			if state.npc.has(key):
				var old_val = state.npc[key]
				state.npc[key] = clamp(
					state.npc[key] + effects.npc[key],
					0, 100
				)
				variable_changed.emit("heart", old_val, state.npc[key])

	if effects.has("flags_add"):
		for flag in effects.flags_add:
			if not flag in state.flags:
				state.flags.append(flag)

	if effects.has("flags_remove"):
		for flag in effects.flags_remove:
			if flag in state.flags:
				state.flags.erase(flag)

	check_immediate_triggers()

func check_immediate_triggers():
	if EndingJudge.is_dead(state):
		health_zero.emit()
		ending_reached.emit("death")

## Which 终幕 scene the run should play before the ending screen, or "" when there is none left
## to play. Asked from the scene that is finishing, so passing its own id is what stops the
## epilogue from routing to itself forever.
func epilogue_scene(from_sid: String) -> String:
	var ending_id := EndingJudge.judge(state, endings_data)
	for ending in endings_data:
		if String(ending.get("id", "")) != ending_id:
			continue
		var sid := String(ending.get("epilogue", ""))
		if sid == "" or sid == from_sid or not scenes_data.has(sid):
			return ""
		return sid
	return ""


## The rule EndingJudge applies first: 七天里把体力和健康都耗光就跑不完这一周。
func is_run_over() -> bool:
	return EndingJudge.is_dead(state)

func get_scene_data(scene_id: String) -> Dictionary:
	if scenes_data.has(scene_id):
		return scenes_data[scene_id]
	return {}

func has_flag(flag: String) -> bool:
	return flag in state.flags

func record_history(scene_id: String, choice: String, effects: Dictionary):
	var entry = {
		"scene": scene_id,
		"choice": choice,
		"effects": effects,
		"flags_added": effects.get("flags_add", []),
		"timestamp": state.meta.timestamp
	}
	state.history.append(entry)
	state.meta.timestamp += 1

## The time-of-day words are authored in Chinese in the scene JSON; the time.* keys let an
## English build read "Dusk" without a second data file. Unknown values pass through untouched.
## Shared because the day/time line and the save list both show it.
func localised_time(raw: String) -> String:
	if raw == "" or SettingsManager.locale() == "zh":
		return raw
	var key := "time." + raw
	return SettingsManager.t(key) if SettingsManager.has_string(key) else raw


## Single source for the id -> path rule; tools/gen_scenes.py writes the files with the same
## convention ("s2_03" -> res://scenes/act2/s2_03.tscn).
func scene_path(sid: String) -> String:
	var parts := sid.split("_")
	if parts.size() != 2 or not parts[0].begins_with("s"):
		push_warning("Malformed scene id: " + sid)
		return ""
	return "res://scenes/act%s/%s.tscn" % [parts[0].substr(1), sid]


## Used by dialogue advance, the load panel and quick load, so all three land the same way.
func goto_scene(sid: String) -> void:
	var path := scene_path(sid)
	if path == "" or not ResourceLoader.exists(path):
		push_error("Scene not found: " + sid + " (looked for '" + path + "')")
		return
	close_all_overlays()
	state.meta.scene = sid
	scene_changed.emit(sid)
	get_tree().change_scene_to_file(path)
