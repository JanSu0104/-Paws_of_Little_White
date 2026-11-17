## 场景过渡管理器
## 处理场景之间的切换、淡入淡出效果
class_name SceneTransitionManager
extends CanvasLayer

@onready var color_rect: ColorRect = $FadeRect
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var current_scene: SceneController = null
var scene_cache: Dictionary = {}


func _ready() -> void:
	color_rect.color = Color(0, 0, 0, 0)
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


## 切换到新场景
func transition_to(scene_path: String, fade_duration: float = 0.5) -> void:
	# 淡出
	await _fade_to_black(fade_duration)

	# 卸载当前场景
	if current_scene:
		current_scene.queue_free()
		current_scene = null

	# 加载新场景
	var scene_resource = load(scene_path)
	if scene_resource:
		current_scene = scene_resource.instantiate()
		add_child(current_scene)
		current_scene.scene_finished.connect(_on_scene_finished)

	# 淡入
	await _fade_from_black(fade_duration)


## 淡出到黑屏
func _fade_to_black(duration: float) -> void:
	color_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween = create_tween()
	tween.tween_property(color_rect, "color:a", 1.0, duration)
	await tween.finished


## 从黑屏淡入
func _fade_from_black(duration: float) -> void:
	var tween = create_tween()
	tween.tween_property(color_rect, "color:a", 0.0, duration)
	await tween.finished
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


## 场景结束信号处理
func _on_scene_finished(next_scene_id: String) -> void:
	if next_scene_id == "":
		# 场景链结束，可能进入结局判定
		_check_ending()
		return

	var next_path = _get_scene_path(next_scene_id)
	if next_path != "":
		transition_to(next_path)


## 检查是否到达结局
func _check_ending() -> void:
	var state = GameManager.get_state_dict()
	var ending_id = EndingJudge.judge(state)
	var ending_info = EndingJudge.get_ending_info(ending_id)
	# 切换到结局场景
	# TODO: 加载结局UI


## 根据场景ID获取路径
func _get_scene_path(scene_id: String) -> String:
	# 场景ID格式: s{act}_{num}，如 s1_01 -> scenes/act1/s1_01.tscn
	var parts = scene_id.split("_")
	if parts.size() == 2:
		var act_num = parts[0].substr(1)
		return "res://scenes/act%s/%s.tscn" % [act_num, scene_id]
	return ""
