extends Node

## Micro-probe for the last few names the settings UI and icon pipeline want to use.

func _ready() -> void:
	var k := InputEventKey.new()
	k.physical_keycode = KEY_ESCAPE
	print("KEY as_text = %s" % k.as_text())
	print("OS get_keycode_string = %s" % ("n/a" if not OS.has_method("get_keycode_string")
		else OS.call("get_keycode_string", KEY_ESCAPE)))
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	print("MOUSE as_text = %s" % mb.as_text())
	print("event is_action_pressed exists = %s" % str(k.has_method("is_action_pressed")))
	print("event matches exists = %s" % str(k.has_method("matches")))

	var win := get_window()
	for p in ["icon", "title", "unresizable"]:
		print("WINDOW prop %s -> %s" % [p, str(win.get(p))])
	for m in ["set_icon", "set_title"]:
		print("WINDOW method %s -> %s" % [m, str(win.has_method(m))])

	print("BUS idx Master=%d BGM=%d SFX=%d" % [AudioServer.get_bus_index("Master"),
		AudioServer.get_bus_index("BGM"), AudioServer.get_bus_index("SFX")])
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("BGM"), linear_to_db(0.25))
	print("BUS BGM db after 0.25 = %.2f" % AudioServer.get_bus_volume_db(1))
	AudioServer.set_bus_volume_db(1, 0.0)

	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 0, 0, 1))
	var saved := img.save_png("user://_probe_icon.png")
	print("IMAGE save_png ok=%s exists=%s" % [str(saved), str(FileAccess.file_exists("user://_probe_icon.png"))])
	var tex := ImageTexture.create_from_image(img)
	print("TEXTURE size = %s" % str(tex.get_size()))

	print("JSON parse = %s" % str(JSON.new().parse("{\"a\":1}") == OK))
	print("DirAccess user:// writable = %s" % str(DirAccess.make_dir_recursive_absolute("user://_probe_dir")))
	DirAccess.remove_absolute("user://_probe_dir")

	print("MICRO DONE")
	get_tree().quit(0)
