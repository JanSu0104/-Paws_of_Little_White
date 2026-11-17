class_name SceneTransitionManager
extends CanvasLayer

@onready var color_rect: ColorRect = $FadeRect
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var current_scene: SceneController = null
var scene_cache: Dictionary = {}


func _ready() -> void:
	color_rect.color = Color(0, 0, 0, 0)
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func transition_to(scene_path: String, fade_duration: float = 0.5) -> void:
	await _fade_to_black(fade_duration)

	if current_scene:
		current_scene.queue_free()
		current_scene = null

	var scene_resource = load(scene_path)
	if scene_resource:
		current_scene = scene_resource.instantiate()
		add_child(current_scene)
		current_scene.scene_finished.connect(_on_scene_finished)

	await _fade_from_black(fade_duration)


func _fade_to_black(duration: float) -> void:
	color_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween = create_tween()
	tween.tween_property(color_rect, "color:a", 1.0, duration)
	await tween.finished


func _fade_from_black(duration: float) -> void:
	var tween = create_tween()
	tween.tween_property(color_rect, "color:a", 0.0, duration)
	await tween.finished
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _on_scene_finished(next_scene_id: String) -> void:
	if next_scene_id == "":
		_check_ending()
		return

	var next_path = _get_scene_path(next_scene_id)
	if next_path != "":
		transition_to(next_path)


func _check_ending() -> void:
	var ending_id = EndingJudge.judge(GameManager.state, GameManager.endings_data)
	var ending_info = EndingJudge.get_ending_info(ending_id)
	# TODO: 加载结局UI


func _get_scene_path(scene_id: String) -> String:
	var parts = scene_id.split("_")
	if parts.size() == 2:
		var act_num = parts[0].substr(1)
		return "res://scenes/act%s/%s.tscn" % [act_num, scene_id]
	return ""
