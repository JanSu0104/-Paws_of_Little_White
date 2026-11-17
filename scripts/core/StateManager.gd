# scripts/core/StateManager.gd
extends Node

# 状态管理器（单例）
# 管理存档、读档、自动存档

const MAX_SAVE_SLOTS = 5
const SAVE_PREFIX = "user://save_slot_"
const AUTO_SAVE_PATH = "user://auto_save.json"
const CHOICE_SNAPSHOT_PATH = "user://choice_snapshot.json"

func save_game(slot: int) -> bool:
	if slot < 1 or slot > MAX_SAVE_SLOTS:
		return false
	
	var save_data = {
		"version": GameManager.state.meta.version,
		"timestamp": Time.get_datetime_string_from_system(),
		"state": GameManager.state.duplicate(true)
	}
	
	var file = FileAccess.open(SAVE_PREFIX + str(slot) + ".json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data, "\t"))
		file.close()
		return true
	return false

func load_game(slot: int) -> bool:
	if slot < 1 or slot > MAX_SAVE_SLOTS:
		return false
	
	var file_path = SAVE_PREFIX + str(slot) + ".json"
	if not FileAccess.file_exists(file_path):
		return false
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file:
		var json = JSON.new()
		var error = json.parse(file.get_as_text())
		file.close()
		
		if error == OK:
			GameManager.state = json.data.state.duplicate(true)
			return true
	return false

func auto_save():
	var save_data = {
		"version": GameManager.state.meta.version,
		"timestamp": Time.get_datetime_string_from_system(),
		"state": GameManager.state.duplicate(true)
	}
	
	var file = FileAccess.open(AUTO_SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data, "\t"))
		file.close()

func load_auto_save() -> bool:
	if not FileAccess.file_exists(AUTO_SAVE_PATH):
		return false
	
	var file = FileAccess.open(AUTO_SAVE_PATH, FileAccess.READ)
	if file:
		var json = JSON.new()
		var error = json.parse(file.get_as_text())
		file.close()
		
		if error == OK:
			GameManager.state = json.data.state.duplicate(true)
			return true
	return false

func snapshot_before_choice():
	var file = FileAccess.open(CHOICE_SNAPSHOT_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(GameManager.state, "\t"))
		file.close()

func rollback_to_last_choice() -> bool:
	if not FileAccess.file_exists(CHOICE_SNAPSHOT_PATH):
		return false
	
	var file = FileAccess.open(CHOICE_SNAPSHOT_PATH, FileAccess.READ)
	if file:
		var json = JSON.new()
		var error = json.parse(file.get_as_text())
		file.close()
		
		if error == OK:
			GameManager.state = json.data.duplicate(true)
			return true
	return false

func has_save(slot: int) -> bool:
	return FileAccess.file_exists(SAVE_PREFIX + str(slot) + ".json")

func get_save_timestamp(slot: int) -> String:
	var file_path = SAVE_PREFIX + str(slot) + ".json"
	if not FileAccess.file_exists(file_path):
		return ""
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file:
		var json = JSON.new()
		var error = json.parse(file.get_as_text())
		file.close()
		
		if error == OK:
			return json.data.get("timestamp", "")
	return ""
