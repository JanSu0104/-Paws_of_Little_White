class_name SaveLoadUI
extends Control

## "save" writes to slots 1-5; "load" reads them plus the autosave row (which the player can
## read but not write - 自动存档 and F5 own that file).
var mode := "save"

const AUTO_SLOT := -1
const INFO_WIDTH := 920.0
const DELETE_WIDTH := 144.0
const ROW_SIZE := Vector2(1080, 60)

@onready var title_label: Label = $TitleLabel
@onready var status_label: Label = $StatusLabel
@onready var hint_label: Label = $HintLabel
@onready var row_box: VBoxContainer = $RowBox
@onready var close_button: Button = $CloseButton

var _rows: Array = []
var _buttons: Array = []

## A destructive action needs a second click on the same row, so one stray Enter cannot
## overwrite an hour of progress.
var _pending_slot := 0


func _ready() -> void:
	SceneController.style_action_button(close_button)
	close_button.pressed.connect(GameManager.close_top_overlay)
	SettingsManager.settings_changed.connect(_on_setting_changed)
	rebuild()


func rebuild(focus_slot: int = 0) -> void:
	for child in row_box.get_children():
		row_box.remove_child(child)
		child.queue_free()
	_rows.clear()
	_buttons.clear()

	var px: int = SettingsManager.font_px("button")
	var focus: Button = null
	for slot in _slot_list():
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 16)
		row_box.add_child(line)

		var info := Button.new()
		info.custom_minimum_size = Vector2(INFO_WIDTH, ROW_SIZE.y)
		info.text = _row_text(slot)
		info.add_theme_font_size_override("font_size", px)
		info.pressed.connect(_on_slot_pressed.bind(slot))
		line.add_child(info)
		_buttons.append(info)
		if slot == focus_slot:
			focus = info

		var row := {"slot": slot, "info": info}
		if slot != AUTO_SLOT:
			var del := Button.new()
			del.custom_minimum_size = Vector2(DELETE_WIDTH, ROW_SIZE.y)
			del.text = SettingsManager.t("save.delete")
			del.add_theme_font_size_override("font_size", px)
			del.pressed.connect(_on_delete_pressed.bind(slot))
			line.add_child(del)
			_buttons.append(del)
			row["del"] = del
		_rows.append(row)

	_relabel()
	_buttons.append(close_button)
	FocusNav.chain(_buttons)
	if focus == null:
		focus = _buttons[0] as Button
	focus.grab_focus()


func _slot_list() -> Array:
	var slots: Array = []
	if mode == "load":
		slots.append(AUTO_SLOT)
	for i in range(1, StateManager.MAX_SAVE_SLOTS + 1):
		slots.append(i)
	return slots


func _relabel() -> void:
	title_label.text = SettingsManager.t("save.title") if mode == "save" else SettingsManager.t("save.load_title")
	hint_label.text = SettingsManager.t("save.hint")
	close_button.text = SettingsManager.t("menu.back")
	close_button.add_theme_font_size_override("font_size", SettingsManager.font_px("dense"))
	title_label.add_theme_font_size_override("font_size", SettingsManager.font_px("title"))
	hint_label.add_theme_font_size_override("font_size", SettingsManager.font_px("dense"))
	status_label.add_theme_font_size_override("font_size", SettingsManager.font_px("hud"))
	for row in _rows:
		var slot := int(row.slot)
		(row.info as Button).text = _row_text(slot)
		if row.has("del"):
			(row.del as Button).text = SettingsManager.t("save.delete")


func _row_text(slot: int) -> String:
	var head: String = SettingsManager.t("save.autosave_slot")
	if slot != AUTO_SLOT:
		head = SettingsManager.t("save.slot") % slot
	var info: Dictionary = StateManager.get_slot_info(slot)
	if info.is_empty():
		var key := "save.unreadable" if StateManager.has_save(slot) else "save.empty"
		return "%s · %s" % [head, SettingsManager.t(key)]

	var where := SettingsManager.t("scene.day") % int(info.day)
	var scene_data: Dictionary = GameManager.scenes_data.get(String(info.scene), {})
	var time := GameManager.localised_time(String(scene_data.get("time", "")))
	if time != "":
		where = SettingsManager.t("save.where") % [int(info.day), time]

	return "%s · %s · %s" % [head, _format_timestamp(String(info.timestamp)), where]


## Saves store ISO "2026-11-18T12:30:45"; the list only has room for date and minutes.
func _format_timestamp(raw: String) -> String:
	var trimmed := raw.replace("T", " ")
	return trimmed.substr(0, 16) if trimmed.length() >= 16 else trimmed


func _on_setting_changed(key: String) -> void:
	if key == "language" or key == "font_size":
		rebuild()


func _on_slot_pressed(slot: int) -> void:
	if mode == "save":
		_write(slot)
	else:
		_read(slot)


func _write(slot: int) -> void:
	if slot < 1:
		return
	if StateManager.has_save(slot) and _pending_slot != slot:
		_pending_slot = slot
		_say(SettingsManager.t("save.overwrite"))
		return
	_pending_slot = 0
	if StateManager.save_game(slot):
		_say(SettingsManager.t("save.done") % slot)
	else:
		_say(SettingsManager.t("save.failed"))
		AudioManager.play_sfx("ui_error")
	rebuild(slot)


func _read(slot: int) -> void:
	var ok := StateManager.load_auto_save() if slot == AUTO_SLOT else StateManager.load_game(slot)
	if not ok:
		var key := "save.unreadable" if StateManager.has_save(slot) else "save.nothing"
		_say(SettingsManager.t(key))
		AudioManager.play_sfx("ui_error")
		return
	_pending_slot = 0
	_say(SettingsManager.t("save.loaded") % slot if slot > 0 else SettingsManager.t("save.autosaved"))
	GameManager.close_all_overlays()
	GameManager.goto_scene(String(GameManager.state.meta.scene))


func _on_delete_pressed(slot: int) -> void:
	if _pending_slot != slot:
		_pending_slot = slot
		_say(SettingsManager.t("save.delete_confirm"))
		return
	_pending_slot = 0
	StateManager.delete_save(slot)
	_say(SettingsManager.t("save.deleted") % slot)
	rebuild(slot)


func _say(text: String) -> void:
	status_label.text = text


func _input(event: InputEvent) -> void:
	if not GameManager.is_top_overlay(self):
		return
	if event.is_action_pressed("pause_menu"):
		GameManager.close_top_overlay()
		get_viewport().set_input_as_handled()
