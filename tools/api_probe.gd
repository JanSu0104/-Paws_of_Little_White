extends Node

## Headless probe: does every API the settings system wants to call actually exist in this
## engine build? A wrong name is a parse error, and a parse error is a silent failure.

var lines: Array = []


func _ready() -> void:
	var win := Window.new()
	_props(win, ["content_scale_size", "content_scale_mode", "content_scale_aspect",
		"content_scale_dpi_scale", "content_scale_transform", "size", "mode", "min_size",
		"borderless", "exclusive_fullscreen", "visible", "gui_embed_subwindows",
		"transparent", "no_focus"])
	_methods(win, ["set_size", "get_size", "set_mode", "get_mode", "set_content_scale_size",
		"get_content_scale_size", "set_content_scale_mode", "get_content_scale_mode",
		"set_content_scale_aspect", "get_content_scale_aspect", "set_content_scale_dpi_scale",
		"get_content_scale_dpi_scale", "get_visible_rect", "move_to_rect", "set_borders_opaque"])
	_signals(win, ["size_changed", "mode_changed", "focus_entered", "focus_exited",
		"window_dpi_change", "resized"])
	win.free()

	var eng := Engine.get_main_loop()
	_props(eng, ["max_fps", "physics_ticks_per_second", "time_scale"])
	_methods(eng, ["get_frames_per_second", "get_process_frames"])
	_methods(AudioServer, ["get_bus_count", "get_bus_index", "get_bus_name",
		"set_bus_volume_db", "get_bus_volume_db", "set_bus_mute", "is_bus_mute", "add_bus"])
	_methods(TranslationServer, ["set_locale", "get_locale", "add_translation",
		"remove_translation", "translate"])
	_methods(InputMap, ["has_action", "add_action", "action_set_keys", "action_get_keys",
		"get_actions"])
	_methods(DisplayServer, ["window_get_size", "window_set_size", "window_set_rect",
		"screen_get_size", "screen_get_usable_rect", "window_get_count",
		"window_get_position", "get_primary_screen", "screen_get_dpi"])
	_methods(OS, ["set_windowed", "set_fullscreen", "has_feature", "get_video_driver_name"])

	for e in [["Window", "ContentScaleMode", "VIEWPORT"], ["Window", "ContentScaleMode", "CANVAS_ITEMS"],
			["Window", "ContentScaleAspect", "KEEP"], ["Window", "ContentScaleAspect", "EXPAND"],
			["Window", "Mode", "FULLSCREEN"], ["Window", "Mode", "WINDOWED"],
			["Window", "StretchMode", "VIEWPORT"], ["Window", "StretchScaleMode", "INTEGER"],
			["Window", "StretchScaleMode", "INTEGER_UNIFORM"],
			["Window", "ContentScaleAspect", "IGNORE"]]:
		_enum(String(e[0]), String(e[1]), String(e[2]))

	_setting("display/window/size/viewport_width")
	_setting("display/window/stretch/mode")
	_setting("display/window/stretch/scale_mode")
	_setting("application/config/icon")
	_setting("audio/settings/buses/default_bus_layout")
	_setting("gui/theme/default_font_size")
	_setting("internationalization/locale/translations")
	_setting("input_devices/pointing/emulate_touch_from_mouse")

	for a in ["ui_accept", "ui_cancel", "ui_up", "ui_down", "advance", "pause"]:
		_lines_append("ACTION %s = %s" % [a, "OK" if InputMap.has_action(a) else "MISSING"])
	_lines_append("BUSES = %d" % AudioServer.get_bus_count())
	_lines_append("LOCALES = %s" % str(TranslationServer.get_locale()))

	var icon_path := String(ProjectSettings.get_setting("application/config/icon", ""))
	_lines_append("ICON setting=%s exists=%s" % [icon_path, str(ResourceLoader.exists(icon_path))])
	for p in ["res://icon.svg", "res://assets/icons/icon_xiaobai.png",
			"res://assets/sprites/xiaobai/xiaobai_front.png"]:
		_lines_append("ICONCAND %s = %s" % [p, str(ResourceLoader.exists(p))])

	for l in lines:
		print(l)
	print("PROBE DONE")
	get_tree().quit(0)


func _lines_append(s: String) -> void:
	lines.append(s)


func _props(obj: Object, names: Array) -> void:
	var found := {}
	for pi in obj.get_property_list():
		found[String(pi.name)] = true
	for n in names:
		_lines_append("PROP  %s.%s = %s" % [obj.get_class(), n, "OK" if found.has(n) else "MISSING"])


func _methods(obj: Object, names: Array) -> void:
	for n in names:
		_lines_append("METH  %s.%s = %s" % [obj.get_class(), n,
			"OK" if obj.has_method(n) else "MISSING"])


func _signals(obj: Object, names: Array) -> void:
	var found := {}
	for si in obj.get_signal_list():
		found[String(si.name)] = true
	for n in names:
		_lines_append("SIG   %s.%s = %s" % [obj.get_class(), n, "OK" if found.has(n) else "MISSING"])


func _enum(cls: String, en: String, value: String) -> void:
	if not ClassDB.class_exists(cls):
		_lines_append("ENUM  %s class missing" % cls)
		return
	var names: PackedStringArray = ClassDB.class_get_enum_constants(cls, en)
	_lines_append("ENUM  %s.%s has %s = %s   (all=%s)" % [cls, en, value,
		str(names.has(value)), str(names)])


func _setting(key: String) -> void:
	_lines_append("SET   %s = %s" % [key, "EXISTS" if ProjectSettings.has_setting(key) else "MISSING"])
