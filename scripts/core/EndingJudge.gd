class_name EndingJudge
extends RefCounted

const HEART_UMBRELLA = 25
const HEART_SAVED = 40
const HEART_WINDOW = 55
const HEART_HELP = 70

## The only 心软 values the story is allowed to branch on. tools/ui_check.gd asserts every
## `npc.heart` comparison in data/scenes uses one of these, so a threshold moved here without
## the data - or invented in the data - fails the gate instead of splitting one beat in two.
const HEART_THRESHOLDS := [HEART_UMBRELLA, HEART_SAVED, HEART_WINDOW, HEART_HELP]


static func judge(state: Dictionary, endings_data: Array) -> String:
	if is_dead(state):
		return "death"

	var sorted_endings = endings_data.duplicate()
	sorted_endings.sort_custom(func(a, b): return a.get("priority", 0) > b.get("priority", 0))

	for ending in sorted_endings:
		if _check_conditions(ending, state):
			return ending.id

	return "survivor"


## The one place that decides whether a run is over. Stamina counts as well as health: the
## 7-day countdown ends when the cat gives out, not only when it is hurt.
static func is_dead(state: Dictionary) -> bool:
	return int(state.vars.get("health", 0)) <= 0 or int(state.vars.get("stamina", 0)) <= 0


## Reads only the state it is handed - an earlier draft looked health and stamina up on the
## GameManager singleton, so a caller that judged a hypothetical state got the live game's
## numbers instead.
static func _check_conditions(ending: Dictionary, state: Dictionary) -> bool:
	var conditions: Dictionary = ending.get("conditions", {})
	if conditions.is_empty():
		return true

	for flag in conditions.get("flags_required", []):
		if not flag in state.flags:
			return false

	for flag in conditions.get("flags_forbidden", []):
		if flag in state.flags:
			return false

	for var_name in conditions.get("vars", {}):
		var value := _value_of(state, String(var_name))
		if not _evaluate_condition(value, String(conditions["vars"][var_name])):
			return false

	return true


## "heart" is the world-side number in state.npc; everything else is a 小白 variable.
static func _value_of(state: Dictionary, var_name: String) -> int:
	if var_name == "heart":
		return int(state.npc.get("heart", 0))
	return int(state.vars.get(var_name, 0))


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


## endings.json carries the Chinese text; "title_en" and friends are optional columns, so an
## untranslated ending still shows Chinese instead of a key name. Shared because the ending card
## and the gallery cells read the same rows.
static func localized_field(info: Dictionary, name: String) -> String:
	if SettingsManager.locale() != "zh" and info.has(name + "_en"):
		return String(info[name + "_en"])
	return String(info.get(name, ""))
