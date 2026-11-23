extends Node

## Round three: the runtime knobs the settings screen will expose, measured rather than assumed.

var _fired := 0


func _ready() -> void:
	get_window().connect("size_changed", _on_resized)
	print("AUDIO bus_count=%d names=%s" % [AudioServer.get_bus_count(), _bus_names()])
	print("SETTING audio/buses/default_bus_layout = %s"
		% str(ProjectSettings.get_setting("audio/buses/default_bus_layout")))

	var win := get_window()
	for p in ["content_scale_size", "content_scale_mode", "content_scale_aspect",
			"content_scale_stretch", "content_scale_factor", "unresizable", "min_size", "max_size"]:
		print("WINDOW %s = %s (%s)" % [p, str(win.get(p)), _prop_type(win, p)])

	win.set_size(Vector2i(1920, 1080))
	await get_tree().process_frame
	await get_tree().process_frame
	print("--- at 1920x1080 (exact 3x) ---")
	_dump()

	print("--- content_scale_stretch sweep, window held at 1366x768 ---")
	win.set_size(Vector2i(1366, 768))
	await get_tree().process_frame
	await get_tree().process_frame
	for v in [0, 1, 2]:
		win.set("content_scale_stretch", v)
		await get_tree().process_frame
		await get_tree().process_frame
		print("  content_scale_stretch=%d -> %s" % [v, _scale_text()])
	win.set("content_scale_stretch", 1)

	print("--- content_scale_factor sweep, window 1366x768, stretch=AUTO ---")
	win.set("content_scale_stretch", 0)
	for f in [1.0, 1.5, 2.0]:
		win.content_scale_factor = f
		await get_tree().process_frame
		await get_tree().process_frame
		print("  factor=%.1f -> %s" % [f, _scale_text()])
	win.content_scale_factor = 1.0
	win.set("content_scale_stretch", 1)

	print("--- content_scale_aspect sweep (KEEP=1 / IGNORE=0 / EXPAND=4) ---")
	for a in [1, 0, 4]:
		win.content_scale_aspect = a
		await get_tree().process_frame
		await get_tree().process_frame
		print("  aspect=%d -> %s" % [a, _scale_text()])
	win.content_scale_aspect = 1

	print("--- unresizable toggle ---")
	win.set("unresizable", true)
	await get_tree().create_timer(0.3).timeout
	print("  unresizable now = %s" % str(win.get("unresizable")))
	win.set("unresizable", false)

	print("size_changed fired %d times during this probe" % _fired)
	print("=== END ===")
	get_tree().quit(0)


func _on_resized() -> void:
	_fired += 1
	print("  [size_changed] win=%s %s" % [str(get_window().get_size()), _scale_text()])


func _scale_text() -> String:
	var vp := get_viewport()
	return "screen_xform=%s visible=%s factor=%s stretch=%s" % [
		str(vp.get_screen_transform().get_scale()), str(vp.get_visible_rect().size),
		str(get_window().content_scale_factor), str(get_window().get("content_scale_stretch"))]


func _dump() -> void:
	print("  win=%s %s" % [str(get_window().get_size()), _scale_text()])


func _prop_type(obj: Object, name: String) -> String:
	for pi in obj.get_property_list():
		if String(pi.name) == name:
			return "hint=%s usage=%s class=%s" % [str(pi.hint_string), str(pi.usage), str(pi.class_name)]
	return "?"


func _bus_names() -> String:
	var names: Array = []
	for i in AudioServer.get_bus_count():
		names.append(AudioServer.get_bus_name(i))
	return str(names)
