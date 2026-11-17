extends Node

signal game_started
signal scene_changed(scene_id: String)
signal ending_reached(ending_id: String)
signal health_zero
signal variable_changed(var_name: String, old_val: int, new_val: int)

var state: Dictionary = {
	"meta": {
		"version": "2.1",
		"act": 1,
		"scene": "s1_01",
		"cam": "cat",
		"day": 1,
		"timestamp": 0
	},
	"vars": {
		"stamina": 70,
		"health": 100,
		"trust": 10,
		"wild": 30
	},
	"npc": {
		"heart": 0
	},
	"flags": [],
	"counts": {
		"pack_bond": 0,
		"exploration": 0
	},
	"history": [],
	"ending_gallery": []
}

var scenes_data: Dictionary = {}
var endings_data: Array = []

func _ready():
	load_all_data()
	reset_state()

func reset_state():
	state.meta.act = 1
	state.meta.scene = "s1_01"
	state.meta.cam = "cat"
	state.meta.day = 1
	state.meta.timestamp = 0
	state.vars.stamina = 70
	state.vars.health = 100
	state.vars.trust = 10
	state.vars.wild = 30
	state.npc.heart = 0
	state.flags.clear()
	state.counts.pack_bond = 0
	state.counts.exploration = 0
	state.history.clear()

func start_new_game():
	reset_state()
	game_started.emit()

func load_all_data():
	scenes_data = DataLoader.load_scenes()
	endings_data = DataLoader.load_endings()

func apply_choice_effects(effects: Dictionary):
	if effects.has("vars"):
		for key in effects.vars:
			if state.vars.has(key):
				var old_val = state.vars[key]
				state.vars[key] = clamp(
					state.vars[key] + effects.vars[key],
					0, 100
				)
				variable_changed.emit(key, old_val, state.vars[key])

	if effects.has("npc"):
		for key in effects.npc:
			if state.npc.has(key):
				var old_val = state.npc[key]
				state.npc[key] = clamp(
					state.npc[key] + effects.npc[key],
					0, 100
				)
				variable_changed.emit("heart", old_val, state.npc[key])

	if effects.has("flags_add"):
		for flag in effects.flags_add:
			if not flag in state.flags:
				state.flags.append(flag)

	if effects.has("flags_remove"):
		for flag in effects.flags_remove:
			if flag in state.flags:
				state.flags.erase(flag)

	check_immediate_triggers()

func check_immediate_triggers():
	if state.vars.health <= 0:
		health_zero.emit()
		ending_reached.emit("death")

func get_scene_data(scene_id: String) -> Dictionary:
	if scenes_data.has(scene_id):
		return scenes_data[scene_id]
	return {}

func has_flag(flag: String) -> bool:
	return flag in state.flags

func set_flag(flag: String, value: bool):
	if value and not flag in state.flags:
		state.flags.append(flag)
	elif not value and flag in state.flags:
		state.flags.erase(flag)

func check_scene_unlock(scene_data: Dictionary) -> bool:
	if not scene_data.has("unlock"):
		return true

	var unlock = scene_data.unlock

	if unlock.has("flags"):
		for flag in unlock.flags:
			if not flag in state.flags:
				return false

	if unlock.has("vars"):
		for key in unlock.vars:
			var condition = unlock.vars[key]
			if not check_variable_condition(key, condition):
				return false

	if unlock.has("heart"):
		var condition = unlock.heart
		if not check_heart_condition(condition):
			return false

	return true

func check_variable_condition(var_name: String, condition: String) -> bool:
	var value = state.vars.get(var_name, 0)
	return evaluate_condition(value, condition)

func check_heart_condition(condition: String) -> bool:
	var value = state.npc.heart
	return evaluate_condition(value, condition)

func evaluate_condition(value: int, condition: String) -> bool:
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

func record_history(scene_id: String, choice: String, effects: Dictionary):
	var entry = {
		"scene": scene_id,
		"choice": choice,
		"effects": effects,
		"flags_added": effects.get("flags_add", []),
		"timestamp": state.meta.timestamp
	}
	state.history.append(entry)
	state.meta.timestamp += 1

func determine_ending() -> String:
	return EndingJudge.judge(state, endings_data)
