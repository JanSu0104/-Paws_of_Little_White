## 回照画面控制器
## 处理视角切换、回忆闪回、监控画面等特殊场景表现
class_name EchoSceneController
extends SceneController

@export var echo_type: String = "human_pov"  # human_pov / monitor / memory / bird / narration

@onready var echo_overlay: ColorRect = $EchoOverlay
@onready var echo_label: Label = $EchoLabel
@onready var transition_timer: Timer = $TransitionTimer


func _ready() -> void:
	super._ready()
	_setup_echo_visual()


func _setup_echo_visual() -> void:
	match echo_type:
		"human_pov":
			# 人类视角 - 画面偏暖，轻微晃动
			echo_overlay.color = Color(1.0, 0.95, 0.8, 0.15)
			echo_label.text = "【人类视角】"
		"monitor":
			# 监控画面 - 绿色滤镜，扫描线
			echo_overlay.color = Color(0.0, 1.0, 0.0, 0.1)
			echo_label.text = "【监控画面】"
			_apply_scanline_effect()
		"memory":
			# 回忆画面 - 褪色，模糊
			echo_overlay.color = Color(0.8, 0.7, 0.5, 0.3)
			echo_label.text = "【回忆】"
		"bird":
			# 小鸟视角 - 明亮，轻微俯拍感
			echo_overlay.color = Color(0.9, 1.0, 0.95, 0.1)
			echo_label.text = "【小鸟视角】"
		"narration":
			# 旁白 - 无特殊滤镜
			echo_overlay.visible = false
			echo_label.text = ""

	echo_label.visible = echo_label.text != ""


func _apply_scanline_effect() -> void:
	# 为监控画面添加扫描线效果（通过shader或叠加纹理）
	# 此处预留shader接口
	pass


func _transition_to_echo() -> void:
	# 从主视角过渡到回照画面
	var tween = create_tween()
	tween.tween_property(echo_overlay, "color:a", echo_overlay.color.a, 0.5)
	tween.parallel().tween_property(echo_label, "modulate:a", 1.0, 0.3)


func _transition_from_echo() -> void:
	# 从回照画面回到主视角
	var tween = create_tween()
	tween.tween_property(echo_overlay, "color:a", 0.0, 0.5)
	tween.parallel().tween_property(echo_label, "modulate:a", 0.0, 0.3)
