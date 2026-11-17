## 场景控制器基类
## 管理单个场景的对话显示、选项处理和状态变化
class_name SceneController
extends Control

signal scene_finished(next_scene_id: String)
signal choice_made(choice_index: int)

@export var scene_id: String = ""

var scene_data: Dictionary = {}
var current_dialogue_index: int = 0
var dialogue_queue: Array = []
var is_waiting_input: bool = false

@onready var dialogue_label: RichTextLabel = $DialoguePanel/DialogueText
@onready var choice_container: VBoxContainer = $ChoicePanel/ChoiceList
@onready var speaker_label: Label = $DialoguePanel/SpeakerName
@onready var background: TextureRect = $Background


func _ready() -> void:
	_load_scene_data()
	_show_next_dialogue()


func _load_scene_data() -> void:
	scene_data = DataLoader.load_scene(scene_id)
	if scene_data.is_empty():
		push_error("Failed to load scene: " + scene_id)
		return
	dialogue_queue = scene_data.get("dialogues", []).duplicate()


func _show_next_dialogue() -> void:
	if dialogue_queue.is_empty():
		_on_scene_complete()
		return

	var dialogue = dialogue_queue[0]
	dialogue_queue.pop_front()

	# 显示说话人
	var speaker = dialogue.get("speaker", "")
	speaker_label.text = speaker
	speaker_label.visible = speaker != ""

	# 逐字显示对话
	dialogue_label.text = dialogue.get("text", "")
	_animate_text(dialogue_label.text)

	# 如果有选项，显示选项
	var choices = dialogue.get("choices", [])
	if choices.size() > 0:
		_show_choices(choices)
	else:
		is_waiting_input = true


func _animate_text(full_text: String) -> void:
	dialogue_label.text = ""
	var tween = create_tween()
	tween.tween_method(_set_text.bind(full_text), 0, full_text.length(), full_text.length() * 0.03)


func _set_text(length: int, full_text: String) -> void:
	dialogue_label.text = full_text.substr(0, length)


func _show_choices(choices: Array) -> void:
	# 清除旧选项
	for child in choice_container.get_children():
		child.queue_free()

	# 创建选项按钮
	for i in choices.size():
		var choice = choices[i]
		var btn = Button.new()
		btn.text = choice.get("text", "")
		btn.pressed.connect(_on_choice_pressed.bind(i))
		choice_container.add_child(btn)

	choice_container.visible = true


func _on_choice_pressed(index: int) -> void:
	choice_container.visible = false
	var choices = scene_data.get("dialogues", [])[current_dialogue_index].get("choices", [])
	if index < choices.size():
		var choice = choices[index]
		# 应用效果
		var effects = choice.get("effects", {})
		GameManager.apply_choice_effects(effects)
		# 设置标记
		var flags = choice.get("set_flags", {})
		for flag_name in flags:
			GameManager.set_flag(flag_name, flags[flag_name])

	choice_made.emit(index)
	is_waiting_input = true


func _input(event: InputEvent) -> void:
	if not is_waiting_input:
		return
	if event is InputEventMouseButton and event.pressed:
		current_dialogue_index += 1
		_show_next_dialogue()


func _on_scene_complete() -> void:
	var next_id = scene_data.get("next_scene", "")
	scene_finished.emit(next_id)
