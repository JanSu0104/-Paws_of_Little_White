class_name SceneController
extends Control

signal scene_finished(next_scene_id: String)
signal choice_made(choice_index: int)

@export var scene_id: String = ""

var scene_data: Dictionary = {}
var beat_index: int = 0
var beats: Array = []
var current_choices: Array = []
var is_waiting_input: bool = false
var is_showing_choices: bool = false

@onready var dialogue_label: RichTextLabel = $DialoguePanel/DialogueText
@onready var choice_container: VBoxContainer = $ChoicePanel/ChoiceList
@onready var speaker_label: Label = $DialoguePanel/SpeakerName
@onready var background: TextureRect = $Background


func _ready() -> void:
	scene_finished.connect(_on_scene_finished)
	_load_scene_data()
	_show_next_beat()


func _load_scene_data() -> void:
	scene_data = GameManager.get_scene_data(scene_id)
	if scene_data.is_empty():
		push_error("Failed to load scene: " + scene_id)
		return
	beats = scene_data.get("beats", []).duplicate()
	current_choices = scene_data.get("choices", []).duplicate()
	beat_index = 0


func _show_next_beat() -> void:
	if is_showing_choices:
		return

	if beat_index >= beats.size():
		if current_choices.size() > 0:
			_show_choices(current_choices)
		else:
			_on_scene_complete()
		return

	var text = beats[beat_index]
	beat_index += 1

	speaker_label.text = scene_data.get("speaker", "")
	speaker_label.visible = speaker_label.text != ""

	dialogue_label.text = ""
	_animate_text(text)
	is_waiting_input = true


func _animate_text(full_text: String) -> void:
	dialogue_label.text = ""
	var tween = create_tween()
	tween.tween_method(_set_text.bind(full_text), 0, full_text.length(), full_text.length() * 0.03)


func _set_text(length: int, full_text: String) -> void:
	dialogue_label.text = full_text.substr(0, length)


func _show_choices(choices: Array) -> void:
	for child in choice_container.get_children():
		child.queue_free()

	for i in choices.size():
		var choice = choices[i]
		var btn = Button.new()
		btn.text = choice.get("text", "")
		btn.pressed.connect(_on_choice_pressed.bind(i))
		choice_container.add_child(btn)

	choice_container.visible = true
	is_showing_choices = true
	is_waiting_input = false


func _on_choice_pressed(index: int) -> void:
	choice_container.visible = false
	is_showing_choices = false

	if index < current_choices.size():
		var choice = current_choices[index]
		var effects = choice.get("effects", {})
		GameManager.apply_choice_effects(effects)
		var next_id = choice.get("next", "")
		choice_made.emit(index)
		scene_finished.emit(next_id)


func _input(event: InputEvent) -> void:
	if not is_waiting_input:
		return
	if event is InputEventMouseButton and event.pressed:
		_show_next_beat()


func _on_scene_complete() -> void:
	var next_id = scene_data.get("next", "")
	scene_finished.emit(next_id)


func _on_scene_finished(next_scene_id: String) -> void:
	if next_scene_id == "" or next_scene_id == "ending_demo":
		# 到达结局或演示结束
		var ending_id = EndingJudge.judge(GameManager.state, GameManager.endings_data)
		var ending_info = EndingJudge.get_ending_info(ending_id)
		# TODO: 显示结局画面
		print("结局: ", ending_info.get("title", ending_id))
		return

	var next_path = _get_scene_path(next_scene_id)
	if next_path != "" and ResourceLoader.exists(next_path):
		get_tree().change_scene_to_file(next_path)
	else:
		push_warning("Scene not found: " + next_scene_id + " (path: " + next_path + ")")


func _get_scene_path(sid: String) -> String:
	var parts = sid.split("_")
	if parts.size() == 2:
		var act_num = parts[0].substr(1)
		return "res://scenes/act%s/%s.tscn" % [act_num, sid]
	return ""
