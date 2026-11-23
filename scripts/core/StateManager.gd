extends Node

## Save files live in user:// and are plain JSON the player can open (and break), so every
## read here validates what it got before touching GameManager.state.

const MAX_SAVE_SLOTS = 5
const SAVE_PREFIX = "user://save_slot_"
const AUTO_SAVE_PATH = "user://auto_save.json"
const CHOICE_SNAPSHOT_PATH = "user://choice_snapshot.json"

## Slots 1..MAX_SAVE_SLOTS; -1 means the autosave file.
const AUTO_SLOT := -1


func save_game(slot: int) -> bool:
	if slot < 1 or slot > MAX_SAVE_SLOTS:
		return false
	return _write_state(_path(slot))


func load_game(slot: int) -> bool:
	return _read_and_apply(_path(slot))


func auto_save() -> bool:
	return _write_state(AUTO_SAVE_PATH)


func load_auto_save() -> bool:
	return _read_and_apply(AUTO_SAVE_PATH)


func has_auto_save() -> bool:
	return FileAccess.file_exists(AUTO_SAVE_PATH)


func has_save(slot: int) -> bool:
	if slot == AUTO_SLOT:
		return has_auto_save()
	return FileAccess.file_exists(_path(slot))


func has_any_save() -> bool:
	for i in range(1, MAX_SAVE_SLOTS + 1):
		if has_save(i):
			return true
	return has_auto_save()


func delete_save(slot: int) -> void:
	if slot < 1 or slot > MAX_SAVE_SLOTS:
		return
	if FileAccess.file_exists(_path(slot)):
		DirAccess.remove_absolute(_path(slot))


func _path(slot: int) -> String:
	return "%s%d.json" % [SAVE_PREFIX, slot]


func _write_state(file_path: String) -> bool:
	var save_data := {
		"version": GameManager.state.meta.version,
		"timestamp": Time.get_datetime_string_from_system(false, true),
		"state": GameManager.state.duplicate(true)
	}

	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write " + file_path)
		return false
	file.store_string(JSON.stringify(save_data, "\t"))
	file.close()
	return true


func _read_and_apply(file_path: String) -> bool:
	if not FileAccess.file_exists(file_path):
		return false

	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return false
	var text := file.get_as_text()
	file.close()

	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		push_warning("Unreadable save file: " + file_path)
		return false
	var save: Dictionary = json.data

	var loaded: Variant = save.get("state", save)
	if not (loaded is Dictionary):
		push_warning("Save has no state object: " + file_path)
		return false

	# Copy only the keys this build knows about, so an older or hand-edited file cannot leave
	# the game holding a state shape the rest of the code does not understand.
	var from: Dictionary = loaded
	for section in ["meta", "vars", "npc"]:
		if from.has(section) and from[section] is Dictionary:
			for key in (from[section] as Dictionary):
				if (GameManager.state[section] as Dictionary).has(key):
					var raw: Variant = (from[section] as Dictionary)[key]
					# Godot 的 JSON 把所有数字读成 float，不转回 int 的话 HUD 会显示 70.0，
					# clampi/数组下标这类地方也会跟着变味。
					GameManager.state[section][key] = int(raw) if (raw is float or raw is int) else raw

	GameManager.state.flags = _as_array(from.get("flags"))
	GameManager.state.history = _as_array(from.get("history"))
	# The gallery is a collection record, not a snapshot: loading an older save must not
	# un-earn endings the player already saw.
	for ending_id in _as_array(from.get("ending_gallery")):
		if not ending_id in GameManager.state.ending_gallery:
			GameManager.state.ending_gallery.append(ending_id)

	GameManager.state_loaded.emit()
	return true


func _as_array(raw: Variant) -> Array:
	return raw if raw is Array else []


## Fields the save/load list shows. Slot numbers stay 1-based here and in the UI; an earlier
## draft mixed a 0-based loop against these 1-based paths and read the wrong file.
func get_slot_info(slot: int) -> Dictionary:
	var file_path := AUTO_SAVE_PATH if slot == AUTO_SLOT else _path(slot)
	if not FileAccess.file_exists(file_path):
		return {}

	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()

	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		return {}

	var save: Dictionary = json.data
	var state: Dictionary = save.get("state", {})
	var meta: Dictionary = state.get("meta", {})
	return {
		"slot": slot,
		"timestamp": String(save.get("timestamp", "")),
		"act": int(meta.get("act", 0)),
		"day": int(meta.get("day", 0)),
		"scene": String(meta.get("scene", "")),
		"choices": int(meta.get("timestamp", 0))
	}


func get_save_timestamp(slot: int) -> String:
	var info := get_slot_info(slot)
	return String(info.get("timestamp", "")) if not info.is_empty() else ""


func snapshot_before_choice():
	var file := FileAccess.open(CHOICE_SNAPSHOT_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(GameManager.state, "\t"))
		file.close()


func rollback_to_last_choice() -> bool:
	return _read_and_apply(CHOICE_SNAPSHOT_PATH)
