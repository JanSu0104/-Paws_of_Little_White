extends Node

## Save files live in user:// and are plain JSON the player can open (and break), so every
## read here validates what it got before touching GameManager.state.

const MAX_SAVE_SLOTS = 5
const SAVE_PREFIX = "user://save_slot_"
const AUTO_SAVE_PATH = "user://auto_save.json"
const CHOICE_SNAPSHOT_PATH = "user://choice_snapshot.json"
const ENDING_GALLERY_PATH := "user://ending_gallery.json"

## Slots 1..MAX_SAVE_SLOTS; -1 means the autosave file.
const AUTO_SLOT := -1


func _ready() -> void:
	restore_ending_gallery()


func save_game(slot: int) -> bool:
	if slot < 1 or slot > MAX_SAVE_SLOTS:
		return false
	return _write_state(_path(slot))


func load_game(slot: int) -> bool:
	return slot >= 1 and slot <= MAX_SAVE_SLOTS and _read_and_apply(_path(slot), true)


func auto_save() -> bool:
	return _write_state(AUTO_SAVE_PATH)


func load_auto_save() -> bool:
	return _read_and_apply(AUTO_SAVE_PATH, true)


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
		"version": GameManager.GAME_VERSION,
		"timestamp": Time.get_datetime_string_from_system(false, true),
		"state": GameManager.state.duplicate(true)
	}
	return _write_json(file_path, save_data)


func _write_json(file_path: String, data: Variant) -> bool:
	var temporary_path := file_path + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write " + file_path)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, file_path)
	if error != OK:
		push_error("Cannot finish writing %s: %s" % [file_path, error_string(error)])
		DirAccess.remove_absolute(temporary_path)
	return error == OK


func _read_json(file_path: String) -> Variant:
	if not FileAccess.file_exists(file_path):
		return null

	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return null
	var text := file.get_as_text()
	file.close()

	var json := JSON.new()
	if json.parse(text) != OK:
		push_warning("Unreadable save file: " + file_path)
		return null
	return json.data


## Old choice snapshots serialize the state directly, without the regular save envelope.
func _saved_state(record: Variant) -> Dictionary:
	if not record is Dictionary:
		return {}
	var loaded: Variant = record.get("state", record)
	return loaded if loaded is Dictionary else {}


func _can_resume(meta: Dictionary) -> bool:
	var sid: Variant = meta.get("scene")
	return sid is String and GameManager.scenes_data.has(sid) and ResourceLoader.exists(GameManager.scene_path(sid))


func _read_and_apply(file_path: String, require_scene: bool = false, same_run: bool = false) -> bool:
	var from := _saved_state(_read_json(file_path))
	var raw_meta: Variant = from.get("meta")
	var meta: Dictionary = raw_meta if raw_meta is Dictionary else {}
	if from.is_empty() or (require_scene and not _can_resume(meta)):
		return false
	if same_run and meta.get("run_id", "") != GameManager.state.meta.run_id:
		return false

	var next_state := GameManager.state.duplicate(true)
	next_state.meta.run_id = ""
	for section in ["meta", "vars", "npc"]:
		var values: Variant = from.get(section)
		if not values is Dictionary:
			continue
		for key in next_state[section]:
			if key == "version":
				continue
			var raw: Variant = values.get(key)
			var expected: Variant = next_state[section][key]
			if (expected is int or expected is float) and (raw is int or raw is float) and is_finite(float(raw)):
				next_state[section][key] = int(raw) if section == "meta" else int(clampf(float(raw), 0.0, 100.0))
			elif expected is String and raw is String:
				next_state[section][key] = raw

	next_state.flags = _as_array(from.get("flags")).filter(func(flag): return flag is String)
	next_state.history = _as_array(from.get("history")).filter(func(entry): return entry is Dictionary)
	GameManager.state = next_state
	if _merge_endings(from.get("ending_gallery")):
		_write_json(ENDING_GALLERY_PATH, GameManager.state.ending_gallery)
	GameManager.state_loaded.emit()
	return true


func _as_array(raw: Variant) -> Array:
	return raw if raw is Array else []


## Fields the save/load list shows. Slot numbers stay 1-based here and in the UI; an earlier
## draft mixed a 0-based loop against these 1-based paths and read the wrong file.
func get_slot_info(slot: int) -> Dictionary:
	var file_path := AUTO_SAVE_PATH if slot == AUTO_SLOT else _path(slot)
	var record: Variant = _read_json(file_path)
	var state := _saved_state(record)
	var raw_meta: Variant = state.get("meta")
	if not raw_meta is Dictionary or not _can_resume(raw_meta):
		return {}

	var meta: Dictionary = raw_meta
	var scene: Dictionary = GameManager.scenes_data[meta.scene]
	var timestamp: Variant = record.get("timestamp")
	var choices: Variant = meta.get("timestamp", 0)
	return {
		"slot": slot,
		"timestamp": timestamp if timestamp is String else "",
		"act": int(scene.get("act", 0)),
		"day": int(scene.get("day", 0)),
		"scene": meta.scene,
		"choices": int(choices) if (choices is int or choices is float) and is_finite(float(choices)) else 0,
	}


func get_save_timestamp(slot: int) -> String:
	var info := get_slot_info(slot)
	return String(info.get("timestamp", "")) if not info.is_empty() else ""


func snapshot_before_choice() -> void:
	_write_state(CHOICE_SNAPSHOT_PATH)


func rollback_to_last_choice() -> bool:
	return _read_and_apply(CHOICE_SNAPSHOT_PATH, true, true)


func restore_ending_gallery() -> void:
	_merge_endings(_read_json(ENDING_GALLERY_PATH))


func unlock_ending(ending_id: String) -> void:
	if _merge_endings([ending_id]):
		_write_json(ENDING_GALLERY_PATH, GameManager.state.ending_gallery)


func _merge_endings(raw: Variant) -> bool:
	var gallery: Array = GameManager.state.ending_gallery
	var previous_size := gallery.size()
	for id in _as_array(raw):
		if id is String and not id in gallery and not EndingJudge.get_ending_info(id).is_empty():
			gallery.append(id)
	return gallery.size() > previous_size
