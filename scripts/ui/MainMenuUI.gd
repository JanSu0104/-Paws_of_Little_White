## 主菜单UI控制器
class_name MainMenuUI
extends Control

@onready var start_button: Button = $VBox/StartButton
@onready var load_button: Button = $VBox/LoadButton
@onready var settings_button: Button = $VBox/SettingsButton
@onready var quit_button: Button = $VBox/QuitButton
@onready var title_label: Label = $TitleLabel


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	load_button.pressed.connect(_on_load_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	# 检查是否有存档
	var has_save = StateManager.has_any_save()
	load_button.disabled = not has_save


func _on_start_pressed() -> void:
	GameManager.start_new_game()
	# 过渡到第一个场景
	get_tree().change_scene_to_file("res://scenes/act1/s1_01.tscn")


func _on_load_pressed() -> void:
	# 打开存档选择界面
	# TODO: 实现存档选择UI
	pass


func _on_settings_pressed() -> void:
	# 打开设置界面
	# TODO: 实现设置UI
	pass


func _on_quit_pressed() -> void:
	get_tree().quit()
