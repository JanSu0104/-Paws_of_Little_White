extends RefCounted

func load_scenes() -> Dictionary:
	var scenes = {}
	var acts = ["act1", "act2", "act3", "act4", "act5", "act6", "act7"]

	for act in acts:
		var dir_path = "res://data/scenes/" + act + "/"
		var dir = DirAccess.open(dir_path)

		if dir:
			dir.list_dir_begin()
			var file_name = dir.get_next()

			while file_name != "":
				if file_name.ends_with(".json"):
					var file_path = dir_path + file_name
					var scene_data = load_json(file_path)
					if scene_data:
						var scene_id = scene_data.get("id", scene_data.get("scene_id", ""))
						if scene_id != "":
							scenes[scene_id] = scene_data
				file_name = dir.get_next()

	return scenes

func load_scene(scene_id: String) -> Dictionary:
	if GameManager.scenes_data.has(scene_id):
		return GameManager.scenes_data[scene_id]
	return {}

func load_endings() -> Array:
	var file_path = "res://data/endings.json"
	var data = load_json(file_path)

	if data and data.has("endings"):
		return data.endings
	return []

func load_json(file_path: String) -> Variant:
	if not FileAccess.file_exists(file_path):
		push_warning("File not found: " + file_path)
		return null

	var file = FileAccess.open(file_path, FileAccess.READ)
	if file:
		var json = JSON.new()
		var error = json.parse(file.get_as_text())
		file.close()

		if error == OK:
			return json.data
		else:
			push_error("JSON parse error: " + file_path)
	return null
