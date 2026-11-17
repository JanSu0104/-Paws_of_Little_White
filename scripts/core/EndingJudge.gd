class_name EndingJudge
extends RefCounted

const HEART_UMBRELLA = 25
const HEART_SAVED = 40
const HEART_WINDOW = 55
const HEART_HELP = 70


static func judge(state: Dictionary, endings_data: Array) -> String:
	var stamina = state.vars.get("stamina", 0)
	var health = state.vars.get("health", 0)
	var trust = state.vars.get("trust", 0)
	var wild = state.vars.get("wild", 0)
	var heart = state.npc.get("heart", 0)
	var flags = state.flags

	if health <= 0 or stamina <= 0:
		return "death"

	var sorted_endings = endings_data.duplicate()
	sorted_endings.sort_custom(func(a, b): return a.get("priority", 0) > b.get("priority", 0))

	for ending in sorted_endings:
		if _check_conditions(ending, trust, wild, heart, flags):
			return ending.id

	return "survivor"


static func _check_conditions(ending: Dictionary, trust: int, wild: int, heart: int, flags: Array) -> bool:
	var conditions = ending.get("conditions", {})
	if conditions.is_empty():
		return true

	var flags_required = conditions.get("flags_required", [])
	for flag in flags_required:
		if not flag in flags:
			return false

	var flags_forbidden = conditions.get("flags_forbidden", [])
	for flag in flags_forbidden:
		if flag in flags:
			return false

	var vars_conditions = conditions.get("vars", {})
	for var_name in vars_conditions:
		var condition = vars_conditions[var_name]
		var value = 0
		if var_name == "trust":
			value = trust
		elif var_name == "wild":
			value = wild
		elif var_name == "heart":
			value = heart
		elif var_name == "health":
			value = GameManager.state.vars.get("health", 0)
		elif var_name == "stamina":
			value = GameManager.state.vars.get("stamina", 0)
		if not _evaluate_condition(value, condition):
			return false

	return true


static func _evaluate_condition(value: int, condition: String) -> bool:
	if condition.begins_with(">="):
		return value >= condition.substr(2).to_int()
	elif condition.begins_with("<="):
		return value <= condition.substr(2).to_int()
	elif condition.begins_with(">"):
		return value > condition.substr(1).to_int()
	elif condition.begins_with("<"):
		return value < condition.substr(1).to_int()
	elif condition.begins_with("=="):
		return value == condition.substr(2).to_int()
	elif condition.begins_with("!="):
		return value != condition.substr(2).to_int()
	return false


static func get_ending_info(ending_id: String) -> Dictionary:
	var endings_data = GameManager.endings_data
	for ending in endings_data:
		if ending.get("id", "") == ending_id:
			return ending
	return {}


static func check_heart_threshold(heart_value: int) -> Array:
	var unlocked = []
	if heart_value >= HEART_UMBRELLA:
		unlocked.append("umbrella_scene")
	if heart_value >= HEART_SAVED:
		unlocked.append("saved_by_human_scene")
	if heart_value >= HEART_WINDOW:
		unlocked.append("opened_window_scene")
	if heart_value >= HEART_HELP:
		unlocked.append("called_help_scene")
	return unlocked
