class_name MainMenuUI
extends Control

const SETTINGS_PATH := "res://scenes/settings.tscn"
const SAVE_LOAD_PATH := "res://scenes/save_load.tscn"
const GALLERY_PATH := "res://scenes/ending_gallery.tscn"

## 主菜单现在压在全屏封面上：按钮必须自带不透明底 + 白框（默认主题是半透明灰，
## 封面会从按钮里透出来）。样式与选项按钮同一份，避免两套像素框各改各的。
const SceneStyles := preload("res://scripts/scenes/SceneController.gd")

@onready var start_button: Button = $VBox/StartButton
@onready var load_button: Button = $VBox/LoadButton
@onready var gallery_button: Button = $VBox/GalleryButton
@onready var settings_button: Button = $VBox/SettingsButton
@onready var quit_button: Button = $VBox/QuitButton
@onready var title_label: Label = $TitleLabel
@onready var subtitle_label: Label = $SubtitleLabel
@onready var version_label: Label = $VersionLabel


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	load_button.pressed.connect(_on_load_pressed)
	gallery_button.pressed.connect(_on_gallery_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	SettingsManager.settings_changed.connect(_on_setting_changed)
	GameManager.overlays_changed.connect(_on_overlays_changed)
	AudioManager.play_bgm("menu")
	AudioManager.play_ambience("")

	_relabel()
	_apply_fonts()
	_style_buttons()
	_refresh_load_state()
	# Keyboard and gamepad users can reach the buttons without hunting with the mouse.
	start_button.grab_focus()


func _relabel() -> void:
	title_label.text = SettingsManager.t("app.title")
	subtitle_label.text = SettingsManager.t("app.subtitle")
	start_button.text = SettingsManager.t("menu.new_game")
	load_button.text = SettingsManager.t("menu.load")
	gallery_button.text = SettingsManager.t("menu.gallery")
	settings_button.text = SettingsManager.t("menu.settings")
	quit_button.text = SettingsManager.t("menu.quit")
	version_label.text = "v" + GameManager.GAME_VERSION


func _apply_fonts() -> void:
	title_label.add_theme_font_size_override("font_size", SettingsManager.font_px("title"))
	subtitle_label.add_theme_font_size_override("font_size", SettingsManager.font_px("hud"))
	version_label.add_theme_font_size_override("font_size", SettingsManager.font_px("hud"))
	for button in [start_button, load_button, gallery_button, settings_button, quit_button]:
		button.add_theme_font_size_override("font_size", SettingsManager.font_px("button"))


func _style_buttons() -> void:
	for button in [start_button, load_button, gallery_button, settings_button, quit_button]:
		(button as Button).add_theme_stylebox_override("normal",
			SceneStyles.choice_style(SceneStyles.CHOICE_FILL, SceneStyles.CHOICE_BORDER))
		(button as Button).add_theme_stylebox_override("hover",
			SceneStyles.choice_style(SceneStyles.CHOICE_FILL_HOVER, SceneStyles.CHOICE_BORDER))
		(button as Button).add_theme_stylebox_override("pressed",
			SceneStyles.choice_style(SceneStyles.CHOICE_FILL_PRESSED, SceneStyles.CHOICE_BORDER))
		(button as Button).add_theme_stylebox_override("focus",
			SceneStyles.choice_style(SceneStyles.CHOICE_FILL_HOVER, SceneStyles.CHOICE_BORDER))


func _on_setting_changed(key: String) -> void:
	match key:
		"language":
			_relabel()
		"font_size":
			_apply_fonts()
		_:
			pass


func _on_overlays_changed(_is_open: bool) -> void:
	_refresh_load_state()


## A save created this session appears in the menu as soon as the panel closes.
func _refresh_load_state() -> void:
	load_button.disabled = not StateManager.has_any_save()


func _on_start_pressed() -> void:
	GameManager.restart_run()


func _on_load_pressed() -> void:
	GameManager.open_overlay(SAVE_LOAD_PATH)


func _on_gallery_pressed() -> void:
	GameManager.open_overlay(GALLERY_PATH)


func _on_settings_pressed() -> void:
	GameManager.open_overlay(SETTINGS_PATH)


func _on_quit_pressed() -> void:
	get_tree().quit()
