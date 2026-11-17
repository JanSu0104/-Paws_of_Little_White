class_name StatusUI
extends Control

@onready var stamina_bar: ProgressBar = $StatusBars/StaminaBar
@onready var health_bar: ProgressBar = $StatusBars/HealthBar
@onready var trust_bar: ProgressBar = $StatusBars/TrustBar
@onready var wild_bar: ProgressBar = $StatusBars/WildBar
@onready var heart_bar: ProgressBar = $StatusBars/HeartBar

@onready var stamina_label: Label = $Labels/StaminaLabel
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
		"stamina":
			_animate_bar(stamina_bar, new_val)
			stamina_label.text = "体力 %d" % new_val
		"health":
			_animate_bar(health_bar, new_val)
			health_label.text = "健康 %d" % new_val
		"trust":
			_animate_bar(trust_bar, new_val)
			trust_label.text = "信任 %d" % new_val
		"wild":
			_animate_bar(wild_bar, new_val)
			wild_label.text = "野性 %d" % new_val
		"heart":
			_animate_bar(heart_bar, new_val)
			heart_label.text = "心软 %d" % new_val


func _refresh_all() -> void:
	var vars = GameManager.state.vars
	var npc = GameManager.state.npc
	_set_bar(stamina_bar, vars.get("stamina", 70))
	_set_bar(health_bar, vars.get("health", 100))
	_set_bar(trust_bar, vars.get("trust", 10))
	_set_bar(wild_bar, vars.get("wild", 30))
	_set_bar(heart_bar, npc.get("heart", 0))

	stamina_label.text = "体力 %d" % vars.get("stamina", 70)
	health_label.text = "健康 %d" % vars.get("health", 100)
	trust_label.text = "信任 %d" % vars.get("trust", 10)
	wild_label.text = "野性 %d" % vars.get("wild", 30)
	heart_label.text = "心软 %d" % npc.get("heart", 0)


func _set_bar(bar: ProgressBar, value: int) -> void:
	bar.value = clamp(value, 0, 100)


func _animate_bar(bar: ProgressBar, target_value: int) -> void:
	var tween = create_tween()
	tween.tween_property(bar, "value", clamp(target_value, 0, 100), 0.3).set_ease(Tween.EASE_OUT)


func toggle_bars() -> void:
	bars_visible = !bars_visible
	visible = bars_visible
