class_name EchoSceneController
extends SceneController

@export var echo_type: String = "human_pov"

var echo_overlay: ColorRect
var echo_label: Label


func _ready() -> void:
	super._ready()
	_setup_echo_visual()


func _setup_echo_visual() -> void:
	echo_overlay = get_node_or_null("EchoOverlay")
	echo_label = get_node_or_null("EchoLabel")

	var overlay_color: Color
	var label_text: String

	match echo_type:
		"human_pov":
			overlay_color = Color(1.0, 0.95, 0.8, 0.15)
			label_text = "【人类视角】"
		"monitor":
			overlay_color = Color(0.0, 1.0, 0.0, 0.1)
			label_text = "【监控画面】"
		"memory":
			overlay_color = Color(0.8, 0.7, 0.5, 0.3)
			label_text = "【回忆】"
		"bird":
			overlay_color = Color(0.9, 1.0, 0.95, 0.1)
			label_text = "【小鸟视角】"
		"narration":
			label_text = ""
		_:
			label_text = ""

	if echo_overlay:
		echo_overlay.color = overlay_color
	if echo_label:
		echo_label.text = label_text
		echo_label.visible = label_text != ""
