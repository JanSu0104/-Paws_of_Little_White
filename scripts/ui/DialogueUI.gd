## 对话UI控制器
## 管理对话文本显示、打字机效果、对话历史记录
class_name DialogueUI
extends Control

signal dialogue_complete
signal text_char_displayed(char_index: int)

@onready var dialogue_label: RichTextLabel = $Panel/DialogueText
@onready var name_label: Label = $Panel/SpeakerName
@onready var continue_indicator: TextureRect = $Panel/ContinueIndicator
@onready var history_container: VBoxContainer = $HistoryPanel/HistoryList

var full_text: String = ""
var displayed_chars: int = 0
var is_typing: bool = false
var type_speed: float = 0.03  # 每个字符的间隔时间
var type_timer: float = 0.0


func _process(delta: float) -> void:
	if is_typing:
		type_timer += delta
		while type_timer >= type_speed and displayed_chars < full_text.length():
			displayed_chars += 1
			dialogue_label.text = full_text.substr(0, displayed_chars)
			type_timer -= type_speed
			text_char_displayed.emit(displayed_chars)

		if displayed_chars >= full_text.length():
			is_typing = false
			continue_indicator.visible = true
			dialogue_complete.emit()


## 显示对话
func show_dialogue(speaker: String, text: String, instant: bool = false) -> void:
	name_label.text = speaker
	name_label.visible = speaker != ""
	continue_indicator.visible = false

	full_text = text
	displayed_chars = 0
	type_timer = 0.0

	if instant:
		dialogue_label.text = full_text
		displayed_chars = full_text.length()
		is_typing = false
		continue_indicator.visible = true
		dialogue_complete.emit()
	else:
		is_typing = true


## 跳过打字效果，立即显示全部文本
func skip_typing() -> void:
	if is_typing:
		is_typing = false
		displayed_chars = full_text.length()
		dialogue_label.text = full_text
		continue_indicator.visible = true
		dialogue_complete.emit()


## 添加到历史记录
func add_to_history(speaker: String, text: String) -> void:
	var entry = Label.new()
	if speaker != "":
		entry.text = "【%s】%s" % [speaker, text]
	else:
		entry.text = text
	history_container.add_child(entry)

	# 限制历史记录数量
	while history_container.get_child_count() > 50:
		history_container.get_child(0).queue_free()


## 清空对话
func clear_dialogue() -> void:
	dialogue_label.text = ""
	name_label.text = ""
	full_text = ""
	displayed_chars = 0
	is_typing = false
	continue_indicator.visible = false
