class_name PauseMenuUI
extends Control

const SAVE_LOAD_PATH := "res://scenes/save_load.tscn"
const SETTINGS_PATH := "res://scenes/settings.tscn"
const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"

const BUTTON_NAMES := ["ResumeButton", "SaveButton", "LoadButton", "RollbackButton", "SettingsButton", "MainMenuButton"]
const BUTTON_LABEL_KEYS := ["pause.resume", "pause.save", "pause.load", "pause.rollback", "pause.settings", "pause.main_menu"]

@onready var title_label: Label = $TitleLabel
@onready var meta_label: Label = $MetaLabel
@onready var hint_label: Label = $HintLabel

var _buttons: Array = []


func _ready() -> void:
	for i in BUTTON_NAMES.size():
		var button: Button = get_node("VBox/" + BUTTON_NAMES[i])
		button.pressed.connect(_on_button_pressed.bind(i))
		_buttons.append(button)
	SettingsManager.settings_changed.connect(_on_setting_changed)
	_relabel()
	FocusNav.chain(_buttons)
	(_buttons[0] as Button).grab_focus()


func _relabel() -> void:
	title_label.text = SettingsManager.t("pause.title")
	hint_label.text = SettingsManager.t("pause.hint")
	title_label.add_theme_font_size_override("font_size", SettingsManager.font_px("title"))
	meta_label.add_theme_font_size_override("font_size", SettingsManager.font_px("dense"))
	hint_label.add_theme_font_size_override("font_size", SettingsManager.font_px("dense"))
	for i in _buttons.size():
		var button: Button = _buttons[i]
		button.text = SettingsManager.t(BUTTON_LABEL_KEYS[i])
		button.add_theme_font_size_override("font_size", SettingsManager.font_px("button"))

	# Where the player is, so 返回游戏 is not the only thing they can read before choosing.
	var day := int(GameManager.state.meta.day)
	var act := int(GameManager.state.meta.act)
	meta_label.text = "%s  ·  %s" % [
		SettingsManager.t("scene.day") % day, SettingsManager.t("scene.act") % act]


func _on_setting_changed(key: String) -> void:
	if key == "language" or key == "font_size":
		_relabel()


func _input(event: InputEvent) -> void:
	# Only the topmost panel reacts: the pause menu stays in the tree while settings or the
	# save list sit on top of it.
	if not GameManager.is_top_overlay(self):
		return
	if event.is_action_pressed("pause_menu"):
		GameManager.close_top_overlay()
		get_viewport().set_input_as_handled()


func _on_button_pressed(index: int) -> void:
	match index:
		0:
			GameManager.close_top_overlay()
		1:
			GameManager.open_overlay(SAVE_LOAD_PATH, {"mode": "save"})
		2:
			GameManager.open_overlay(SAVE_LOAD_PATH, {"mode": "load"})
		3:
			_rollback_to_last_choice()
		4:
			GameManager.open_overlay(SETTINGS_PATH)
		5:
			GameManager.close_all_overlays()
			get_tree().change_scene_to_file(MAIN_MENU_PATH)
		_:
			push_warning("Unknown pause button index %d" % index)


## 选择点前 SceneController 已经快照过一次，所以这里只需要把状态读回来，再回到快照里那条场景。
## 只回滚状态不回滚场景，玩家会站在已经做完决定的下一幕里，属性却退回决定之前。
func _rollback_to_last_choice() -> void:
	GameManager.close_all_overlays()
	if not StateManager.rollback_to_last_choice():
		GameManager.toast(SettingsManager.t("pause.rollback_none"))
		return
	GameManager.goto_scene(String(GameManager.state.meta.scene))
