## 存档管理UI
class_name SaveLoadUI
extends Control

signal save_requested(slot: int)
signal load_requested(slot: int)

@onready var slot_container: VBoxContainer = $Panel/SlotList
@onready var mode_label: Label = $Panel/ModeLabel

var is_save_mode: bool = true
var slot_button_scene: PackedScene = null


func _ready() -> void:
	hide()
	refresh_slots()


## 打开存档界面
func open(save_mode: bool = true) -> void:
	is_save_mode = save_mode
	mode_label.text = "保存存档" if save_mode else "读取存档"
	refresh_slots()
	show()


## 刷新存档槽位显示
func refresh_slots() -> void:
	for child in slot_container.get_children():
		child.queue_free()

	for i in range(StateManager.MAX_SAVE_SLOTS):
		var slot_data = StateManager.get_slot_info(i)
		var btn = _create_slot_button(i, slot_data)
		slot_container.add_child(btn)


## 创建槽位按钮
func _create_slot_button(slot_index: int, slot_data: Dictionary) -> Button:
	var btn = Button.new()

	if slot_data.is_empty():
		btn.text = "空槽位 %d" % (slot_index + 1)
	else:
		var scene_name = slot_data.get("current_scene", "未知")
		var play_time = slot_data.get("play_time", 0)
		var time_str = _format_time(play_time)
		btn.text = "槽位 %d: %s [%s]" % [slot_index + 1, scene_name, time_str]

	btn.pressed.connect(_on_slot_pressed.bind(slot_index))
	return btn


func _on_slot_pressed(slot_index: int) -> void:
	if is_save_mode:
		save_requested.emit(slot_index)
	else:
		load_requested.emit(slot_index)
	hide()


func _format_time(seconds: int) -> String:
	var hours = seconds / 3600
	var minutes = (seconds % 3600) / 60
	if hours > 0:
		return "%d时%d分" % [hours, minutes]
	return "%d分" % minutes
