extends SceneTree

func _init() -> void:
	var font: Font = load("res://assets/fonts/fusion_pixel_12px_zh_hans.woff2")
	var files := DirAccess.get_files_at("res://data/scenes")
	var dirs := ["act1","act2","act3","act4","act5","act6","act7"]
	var total := 0
	var worst := []
	for d in dirs:
		for f in DirAccess.get_files_at("res://data/scenes/" + d):
			if not f.ends_with(".json"):
				continue
			var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/scenes/" + d + "/" + f))
			var arr: Array = data.get("beats_en", [])
			for i in arr.size():
				var s: String = arr[i]
				for px in [36, 48]:
					var h := font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, 616, px).y
					var lh := font.get_height(px)
					var lines := int(round(h / lh))
					total += 1
					if lines > 3:
						worst.append("%s #%d px%d lines=%d %s" % [data["id"], i, px, lines, s])
					elif lines == 3 and px == 48:
						worst.append("EDGE %s #%d px48 lines=3 %s" % [data["id"], i, s])
	print("checked ", total)
	for w in worst:
		print(w)
	quit()
