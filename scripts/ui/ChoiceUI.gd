## 选择UI控制器
## 管理选项按钮的显示、高亮、动画效果
class_name ChoiceUI
extends Control

signal choice_selected(index: int)

@onready var choice_container: VBoxContainer = $ChoiceList
@onready var choice_panel: PanelContainer = $Panel

var choice_button_scene: PackedScene = null
var is_showing: bool = false


func _ready() -> void:
	hide()


## 显示选项列表
func show_choices(choices: Array) -> void:
	clear_choices()

	for i in choices.size():
		var choice = choices[i]
		var btn = _create_choice_button(choice, i)
		choice_container.add_child(btn)

		# 入场动画
		btn.modulate.a = 0.0
		btn.position.x -= 20
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(btn, "modulate:a", 1.0, 0.2).set_delay(i * 0.08)
		tween.tween_property(btn, "position:x", 0, 0.2).set_delay(i * 0.08)

	choice_panel.visible = true
	is_showing = true


## 创建选项按钮
func _create_choice_button(choice: Dictionary, index: int) -> Button:
	var btn: Button

	if choice_button_scene:
		btn = choice_button_scene.instantiate()
	else:
		btn = Button.new()
		btn.add_theme_font_size_override("font_size", 8)

	btn.text = choice.get("text", "选项")
	btn.pressed.connect(_on_choice_pressed.bind(index))

	# 检查选项是否可用（条件判断）
	var required_flag = choice.get("required_flag", "")
	if required_flag != "" and not GameManager.has_flag(required_flag):
		btn.disabled = true
		btn.modulate = Color(0.5, 0.5, 0.5, 1.0)

	return btn


func _on_choice_pressed(index: int) -> void:
	# 选中动画
	var btn = choice_container.get_child(index) as Button
	if btn:
		var tween = create_tween()
		tween.tween_property(btn, "scale", Vector2(1.05, 1.05), 0.1)
		tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.1)

	choice_selected.emit(index)
	hide_choices()


## 隐藏选项
func hide_choices() -> void:
	is_showing = false
	if not is_instance_valid(choice_panel):
		return
	var tween = create_tween()
	tween.tween_property(choice_panel, "modulate:a", 0.0, 0.15)
	await tween.finished
	if is_instance_valid(choice_panel):
		choice_panel.visible = false
		choice_panel.modulate.a = 1.0


## 清空所有选项
func clear_choices() -> void:
	for child in choice_container.get_children():
		child.queue_free()
