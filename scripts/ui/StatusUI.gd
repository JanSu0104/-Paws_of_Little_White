## 变量显示UI
## 实时显示体力、健康、信任、野性、心软度等状态条
class_name StatusUI
extends Control

@onready var hp_bar: ProgressBar = $StatusBars/HPBar
@onready var health_bar: ProgressBar = $StatusBars/HealthBar
@onready var trust_bar: ProgressBar = $StatusBars/TrustBar
@onready var wild_bar: ProgressBar = $StatusBars/WildBar
@onready var heart_bar: ProgressBar = $StatusBars/HeartBar

@onready var hp_label: Label = $Labels/HPLabel
@onready var health_label: Label = $Labels/HealthLabel
@onready var trust_label: Label = $Labels/TrustLabel
@onready var wild_label: Label = $Labels/WildLabel
@onready var heart_label: Label = $Labels/HeartLabel

var bars_visible: bool = true


func _ready() -> void:
	_connect_signals()
	_refresh_all()


func _connect_signals() -> void:
	EventBus.variable_changed.connect(_on_variable_changed)


func _on_variable_changed(var_name: String, old_val: int, new_val: int) -> void:
	match var_name:
		"hp":
			_animate_bar(hp_bar, new_val)
			hp_label.text = "体力 %d" % new_val
		"health":
			_animate_bar(health_bar, new_val)
			health_label.text = "健康 %d" % new_val
		"trust":
			_animate_bar(trust_bar, new_val)
			trust_label.text = "信任 %d" % new_val
		"wildness":
			_animate_bar(wild_bar, new_val)
			wild_label.text = "野性 %d" % new_val
		"heart_softness":
			_animate_bar(heart_bar, new_val)
			heart_label.text = "心软 %d" % new_val


func _refresh_all() -> void:
	var state = GameManager.get_state_dict()
	_set_bar(hp_bar, state.get("hp", 50))
	_set_bar(health_bar, state.get("health", 50))
	_set_bar(trust_bar, state.get("trust", 0))
	_set_bar(wild_bar, state.get("wildness", 0))
	_set_bar(heart_bar, state.get("heart_softness", 0))

	hp_label.text = "体力 %d" % state.get("hp", 50)
	health_label.text = "健康 %d" % state.get("health", 50)
	trust_label.text = "信任 %d" % state.get("trust", 0)
	wild_label.text = "野性 %d" % state.get("wildness", 0)
	heart_label.text = "心软 %d" % state.get("heart_softness", 0)


func _set_bar(bar: ProgressBar, value: int) -> void:
	bar.value = clamp(value, 0, 100)


func _animate_bar(bar: ProgressBar, target_value: int) -> void:
	var tween = create_tween()
	tween.tween_property(bar, "value", clamp(target_value, 0, 100), 0.3).set_ease(Tween.EASE_OUT)


func toggle_bars() -> void:
	bars_visible = !bars_visible
	visible = bars_visible
