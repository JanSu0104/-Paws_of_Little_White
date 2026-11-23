extends Node

## Round two: the members this build really exposes. Each line here is a fact the settings
## system will rely on; anything MISSING must not appear in scripts/core/SettingsManager.gd.

func _ready() -> void:
	# Engine framerate cap
	Engine.max_fps = 120
	print("ENGINE max_fps = %d (asked 120)" % Engine.max_fps)
	print("ENGINE physics_ticks_per_second = %d" % Engine.physics_ticks_per_second)
	Engine.max_fps = 0

	# InputMap event API (action_set_keys/action_get_keys/action_clear do not exist here)
	var act := "probe_action"
	InputMap.add_action(act)
	var k := InputEventKey.new()
	k.physical_keycode = KEY_J
	InputMap.action_add_event(act, k)
	print("INPUTMAP get_events size = %d" % InputMap.action_get_events(act).size())
	InputMap.action_erase_event(act, k)
	print("INPUTMAP after erase_event = %d" % InputMap.action_get_events(act).size())
	print("INPUTMAP has_method erase_action = %s" % str(InputMap.has_method("erase_action")))
	# Dynamic call so a missing name stays a printed error instead of a parse error that
	# hides every fact further down this probe.
	InputMap.call("erase_action", act)
	print("INPUTMAP has_action after erase = %s" % str(InputMap.has_action(act)))
	for p in ["keycode", "physical_keycode", "echo", "pressed", "shift", "ctrl", "alt"]:
		print("INPUTMAP InputEventKey.%s = %s" % [p, str(_has_prop(k, p))])
	var mb := InputEventMouseButton.new()
	for p in ["button_index", "pressed", "factor", "position", "global_position"]:
		print("INPUTMAP InputEventMouseButton.%s = %s" % [p, str(_has_prop(mb, p))])
	var key_names: Array = []
	for pi in k.get_property_list():
		if String(pi.class_name) in ["", "nil"] or String(pi.class_name).begins_with("Key"):
			key_names.append(String(pi.name))
	print("INPUTMAP InputEventKey props = %s" % str(key_names))

	# Audio buses: the layout resource class is not a script-visible identifier, so reach it
	# through ClassDB and let the engine serialise a ground-truth .tres.
	for cls in ["AudioBusLayout", "AudioBus", "AudioStreamBus"]:
		print("AUDIO ClassDB.can_instantiate(%s) = %s" % [cls, str(ClassDB.can_instantiate(cls))])
	var layout: Object = ClassDB.instantiate("AudioBusLayout")
	if layout != null:
		var names: Array = []
		for pi in layout.get_property_list():
			names.append(String(pi.name))
		print("AUDIO AudioBusLayout props = %s" % str(names))
		var err := ResourceSaver.save(layout as Resource, "res://audio/_probe_layout.tres")
		print("AUDIO ResourceSaver err = %d" % err)

	print("AUDIO bus_name 0 = %s" % AudioServer.get_bus_name(0))
	AudioServer.set_bus_volume_db(0, linear_to_db(0.5))
	print("AUDIO master_db after 0.5 = %.2f" % AudioServer.get_bus_volume_db(0))
	AudioServer.set_bus_volume_db(0, 0.0)

	# Translations built at runtime
	var catalogue := Translation.new()
	catalogue.locale = "en"
	print("TRANSLATION has_method add_message = %s   props has %s" % [
		str(catalogue.has_method("add_message")), str(_has_prop(catalogue, "messages"))])
	catalogue.call("add_message", "PROBE_HELLO", "hello")
	TranslationServer.add_translation(catalogue)
	TranslationServer.set_locale("en")
	print("TRANSLATE locale=%s value=%s node_tr=%s" % [TranslationServer.get_locale(),
		TranslationServer.translate("PROBE_HELLO"), tr("PROBE_HELLO")])
	TranslationServer.remove_translation(catalogue)
	TranslationServer.set_locale("zh")

	print("DPI screen0 = %f" % DisplayServer.screen_get_dpi(0))
	print("WINDOW content_scale_size = %s" % str(get_window().content_scale_size))
	print("WINDOW content_scale_mode = %d" % get_window().content_scale_mode)
	print("WINDOW content_scale_aspect = %d" % get_window().content_scale_aspect)
	print("WINDOW size = %s  visible_rect = %s" % [str(get_window().get_size()),
		str(get_window().get_visible_rect())])
	print("WINDOW canvas_transform scale = %s" % str(get_viewport().get_canvas_transform().get_scale()))
	print("OS feature(template) = %s  feature(editor) = %s" % [str(OS.has_feature("template")),
		str(OS.has_feature("editor"))])
	for s in ["internationalization/locale/fallback", "internationalization/locale/translations",
			"gui/theme/custom", "display/window/size/always_on_top",
			"display/window/size/resizable", "audio/settings/buses/default_bus_layout"]:
		print("SETTING %s = %s" % [s, str(ProjectSettings.has_setting(s))])
	print("RES ImageTexture from Image = %s" % str(ImageTexture.create_from_image(
		Image.create(2, 2, false, Image.FORMAT_RGBA8)) != null))
	print("PROBE2 DONE")
	get_tree().quit(0)


func _has_prop(obj: Object, name: String) -> bool:
	for pi in obj.get_property_list():
		if String(pi.name) == name:
			return true
	return false
