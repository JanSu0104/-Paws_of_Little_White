class_name SettingsUI
extends Control

## Four tabs over the keys SettingsManager owns. Nothing here touches user:// or the engine
## directly: every change goes through SettingsManager.set_value(), which clamps, applies,
## saves and broadcasts - so a row on screen and the running engine cannot disagree.
##
## One focusable control per step row (← / → adjust it, ↑ / ↓ move between rows) keeps the
## arrow keys from doing two jobs at once. A key-binding row has two: the capture button and
## its own 恢复默认.

const TAB_KEYS := ["set.tab.display", "set.tab.audio", "set.tab.game", "set.tab.input"]

## action name -> i18n label. "pause_menu" reads as key.pause, so the two are not derived.
const KEY_LABELS := {
	"advance": "key.advance",
	"pause_menu": "key.pause",
	"quick_save": "key.quick_save",
	"quick_load": "key.quick_load",
}

const LABEL_WIDTH := 336.0
const ROW_HEIGHT := 52.0
const TAB_WIDTH := 244.0
const KEY_WIDTH := 464.0
const RESET_WIDTH := 200.0
const VALUE_WIDTH := 112.0

@onready var title_label: Label = $TitleLabel
@onready var tab_row: HBoxContainer = $TabRow
@onready var row_box: VBoxContainer = $RowBox
@onready var reset_button: Button = $ActionRow/ResetButton
@onready var close_button: Button = $ActionRow/CloseButton
@onready var status_label: Label = $StatusLabel
@onready var hint_label: Label = $HintLabel

var _tab := 0
var _tab_buttons: Array = []
var _rows: Array = []
var _focusables: Array = []

## Non-empty while a binding row is waiting for a keypress; every input event goes to the
## binder until then, so Esc cancels the capture instead of closing the panel.
var _capture_action := ""


func _ready() -> void:
	reset_button.pressed.connect(_on_reset_pressed)
	close_button.pressed.connect(_on_close_pressed)
	_build_tabs()
	_show_tab(0)
	# Connected after the first build so constructing rows cannot re-enter _refresh().
	SettingsManager.settings_changed.connect(_on_setting_changed)
	_refresh()


# ------------------------------------------------------------------------- construction

func _build_tabs() -> void:
	for i in TAB_KEYS.size():
		var button := Button.new()
		button.custom_minimum_size = Vector2(TAB_WIDTH, 48)
		button.pressed.connect(_on_tab_pressed.bind(i))
		tab_row.add_child(button)
		_tab_buttons.append(button)
	FocusNav.chain(_tab_buttons, true)


func _specs() -> Array:
	match _tab:
		0:
			return [
				{"kind": "step", "key": "scale_step", "label": "set.scale",
						"steps": SettingsManager.SCALE_STEPS},
				{"kind": "step", "key": "fullscreen", "label": "set.fullscreen",
						"steps": [false, true]},
				{"kind": "step", "key": "fps_cap", "label": "set.fps",
						"steps": SettingsManager.FPS_CAPS},
			]
		1:
			return [
				{"kind": "volume", "key": "master_volume", "label": "set.master_volume", "steps": []},
				{"kind": "volume", "key": "bgm_volume", "label": "set.bgm_volume", "steps": []},
				{"kind": "volume", "key": "sfx_volume", "label": "set.sfx_volume", "steps": []},
			]
		2:
			return [
				{"kind": "step", "key": "language", "label": "set.language",
						"steps": SettingsManager.LANGUAGES},
				{"kind": "step", "key": "font_size", "label": "set.font_size",
						"steps": SettingsManager.FONT_STEPS},
				{"kind": "step", "key": "typewriter", "label": "set.typewriter",
						"steps": SettingsManager.TYPEWRITER_STEPS},
				{"kind": "step", "key": "autosave", "label": "set.autosave",
						"steps": [false, true]},
			]
		3:
			var rows: Array = []
			for action in SettingsManager.REBINDABLE_ACTIONS:
				rows.append({"kind": "key", "key": action, "label": KEY_LABELS[action],
						"steps": []})
			return rows
	return []


func _show_tab(tab: int) -> void:
	_tab = tab
	_end_capture()
	for child in row_box.get_children():
		row_box.remove_child(child)
		child.queue_free()
	_rows.clear()
	_focusables.clear()

	for spec in _specs():
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 16)
		row_box.add_child(line)

		var caption := Label.new()
		caption.custom_minimum_size = Vector2(LABEL_WIDTH, ROW_HEIGHT)
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(caption)

		var row := {"kind": String(spec.kind), "spec": spec, "caption": caption}
		match String(spec.kind):
			"volume":
				var slider := HSlider.new()
				slider.min_value = 0
				slider.max_value = 100
				slider.step = SettingsManager.VOLUME_STEP
				slider.value = float(SettingsManager.values[String(spec.key)])
				slider.custom_minimum_size = Vector2(480, ROW_HEIGHT)
				slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				slider.focus_mode = Control.FOCUS_ALL
				slider.value_changed.connect(_on_slider_changed.bind(String(spec.key)))
				line.add_child(slider)
				var readout := Label.new()
				readout.custom_minimum_size = Vector2(VALUE_WIDTH, ROW_HEIGHT)
				readout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				line.add_child(readout)
				row["slider"] = slider
				row["readout"] = readout
				_focusables.append(slider)
			"key":
				var capture := Button.new()
				capture.custom_minimum_size = Vector2(KEY_WIDTH, ROW_HEIGHT)
				capture.pressed.connect(_on_capture_pressed.bind(String(spec.key)))
				line.add_child(capture)
				var restore := Button.new()
				restore.custom_minimum_size = Vector2(RESET_WIDTH, ROW_HEIGHT)
				restore.pressed.connect(_on_restore_pressed.bind(String(spec.key)))
				line.add_child(restore)
				row["capture"] = capture
				row["restore"] = restore
				_focusables.append(capture)
				_focusables.append(restore)
			_:
				var stepper := Button.new()
				stepper.custom_minimum_size = Vector2(360, ROW_HEIGHT)
				stepper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				stepper.pressed.connect(_on_stepper_pressed.bind(row))
				line.add_child(stepper)
				row["stepper"] = stepper
				_focusables.append(stepper)
		_rows.append(row)

	FocusNav.chain(_focusables)
	_refresh()


# ------------------------------------------------------------------------------ labelling

## Re-reads every string and number from SettingsManager, so a language or font change lands
## on screen without rebuilding the controls (and without losing focus).
func _refresh() -> void:
	title_label.text = SettingsManager.t("set.title")
	hint_label.text = SettingsManager.t("key.hint") if _tab == 3 else SettingsManager.t("set.hint")
	status_label.text = _status_text()

	for i in _tab_buttons.size():
		var button: Button = _tab_buttons[i]
		button.text = SettingsManager.t(TAB_KEYS[i])
		button.add_theme_font_size_override("font_size", SettingsManager.font_px("button"))
		button.modulate = Color(1, 0.85, 0.3, 1) if i == _tab else Color(1, 1, 1, 1)

	for row in _rows:
		var r: Dictionary = row
		var spec: Dictionary = r.spec
		var px: int = SettingsManager.font_px("button")
		(r.caption as Label).text = SettingsManager.t(String(spec.label))
		(r.caption as Label).add_theme_font_size_override("font_size", px)
		match String(r.kind):
			"volume":
				(r.slider as HSlider).value = float(SettingsManager.values[String(spec.key)])
				(r.readout as Label).text = "%d%%" % int(SettingsManager.values[String(spec.key)])
				(r.readout as Label).add_theme_font_size_override("font_size", px)
			"key":
				(r.capture as Button).text = SettingsManager.action_labels(String(spec.key))
				(r.capture as Button).add_theme_font_size_override("font_size", px)
				(r.restore as Button).text = SettingsManager.t("key.reset_one")
				(r.restore as Button).add_theme_font_size_override("font_size", px)
			_:
				(r.stepper as Button).text = "<  %s  >" % _value_text(spec)
				(r.stepper as Button).add_theme_font_size_override("font_size", px)

	reset_button.text = SettingsManager.t("set.reset")
	close_button.text = SettingsManager.t("menu.back")
	for button in [reset_button, close_button]:
		(button as Button).add_theme_font_size_override("font_size", SettingsManager.font_px("button"))
	title_label.add_theme_font_size_override("font_size", SettingsManager.font_px("title"))
	hint_label.add_theme_font_size_override("font_size", SettingsManager.font_px("dense"))
	status_label.add_theme_font_size_override("font_size", SettingsManager.font_px("dense"))


func _value_text(spec: Dictionary) -> String:
	var key := String(spec.key)
	var raw: Variant = SettingsManager.values.get(key)
	if raw is bool:
		return SettingsManager.t("common.on") if raw else SettingsManager.t("common.off")
	match key:
		"scale_step":
			var step := String(raw)
			if step == SettingsManager.SCALE_FIT or step == SettingsManager.SCALE_INT:
				return SettingsManager.t("set.scale_" + step)
			return SettingsManager.t("set.scale_value") % int(step)
		"fps_cap":
			var cap := int(raw)
			if cap == 0:
				return SettingsManager.t("set.fps_unlimited")
			return SettingsManager.t("set.fps_value") % cap
		"language":
			return SettingsManager.t("set.lang_" + String(raw))
		"font_size":
			return SettingsManager.t("set.font_" + String(raw))
		"typewriter":
			return SettingsManager.t("set.tw_" + String(raw))
	return String(raw)


## The display tab reports what the engine actually did rather than what the row says - the
## difference between a setting and a fixed bug. The multiplier is printed as-is: in "fit" mode
## it is deliberately not a whole number, and rounding it to one would claim a grid that is not
## there.
func _status_text() -> String:
	if _capture_action != "":
		return "%s: %s  ·  %s" % [SettingsManager.t(String(KEY_LABELS[_capture_action])),
				SettingsManager.t("key.press"), SettingsManager.t("key.cancel")]
	if _tab != 0:
		return ""
	var raw: float = get_viewport().get_screen_transform().get_scale().x
	var scale := "%.2f" % raw if fmod(raw, 1.0) != 0.0 else "%d" % int(round(raw))
	var size := get_window().size
	return SettingsManager.t("set.display_now") % [scale, size.x, size.y]


func _on_setting_changed(key: String) -> void:
	_refresh()


# ------------------------------------------------------------------------------- changing

func _on_tab_pressed(tab: int) -> void:
	if tab == _tab:
		return
	_show_tab(tab)
	if not _focusables.is_empty():
		(_focusables[0] as Control).grab_focus()


func _on_stepper_pressed(row: Dictionary) -> void:
	_cycle(row.spec, 1)


func _cycle(spec: Dictionary, dir: int) -> void:
	var steps: Array = spec.steps
	var current: Variant = SettingsManager.values[String(spec.key)]
	var index := steps.find(current)
	if index < 0:
		index = 0
	SettingsManager.set_value(String(spec.key), steps[posmod(index + dir, steps.size())])


func _on_slider_changed(value: float, key: String) -> void:
	SettingsManager.set_value(key, int(value))


func _on_reset_pressed() -> void:
	SettingsManager.reset_to_defaults()
	_show_tab(_tab)
	status_label.text = SettingsManager.t("set.reset_done")


func _on_close_pressed() -> void:
	GameManager.close_top_overlay()


# ---------------------------------------------------------------------------- arrow nudging

## ← / → belong to the focused row here rather than to focus navigation, so one press moves a
## value instead of walking two buttons. Sliders are left alone: they handle the arrows
## themselves, and intercepting would take that away.
func _input(event: InputEvent) -> void:
	if not GameManager.is_top_overlay(self):
		return

	if _capture_action != "":
		_handle_capture(event)
		return

	if event.is_action_pressed("pause_menu"):
		GameManager.close_top_overlay()
		get_viewport().set_input_as_handled()
		return

	var forward := event.is_action_pressed("ui_right")
	if not forward and not event.is_action_pressed("ui_left"):
		return

	var row := _focused_row()
	if row.is_empty() or String(row.kind) == "key":
		return
	var spec: Dictionary = row.spec
	if String(row.kind) == "volume":
		var next: int = clampi(int(SettingsManager.values[String(spec.key)])
				+ (SettingsManager.VOLUME_STEP if forward else -SettingsManager.VOLUME_STEP), 0, 100)
		SettingsManager.set_value(String(spec.key), next)
	else:
		_cycle(spec, 1 if forward else -1)
	get_viewport().set_input_as_handled()


func _focused_row() -> Dictionary:
	var focused := get_viewport().gui_get_focus_owner()
	for row in _rows:
		var r: Dictionary = row
		match String(r.kind):
			"volume":
				if focused == r.slider:
					return r
			"key":
				if focused == r.capture or focused == r.restore:
					return r
			_:
				if focused == r.stepper:
					return r
	return {}


# ---------------------------------------------------------------------------- key capture

func _on_capture_pressed(action: String) -> void:
	_capture_action = action
	_refresh()


func _on_restore_pressed(action: String) -> void:
	SettingsManager.reset_keybind(action)
	_refresh()


func _handle_capture(event: InputEvent) -> void:
	var pressed := false
	if event is InputEventKey:
		pressed = (event as InputEventKey).pressed
	elif event is InputEventMouseButton:
		pressed = (event as InputEventMouseButton).pressed
	if not pressed:
		return
	get_viewport().set_input_as_handled()

	if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		_end_capture()
		return
	if SettingsManager.event_to_dict(event).is_empty():
		return
	SettingsManager.bind_event(_capture_action, event)
	_end_capture()


## Leaves capture mode and repaints the binding rows. Called from _show_tab as well, so
## switching tabs can never strand the panel in "waiting for a key".
func _end_capture() -> void:
	if _capture_action == "":
		return
	_capture_action = ""
	_refresh()
