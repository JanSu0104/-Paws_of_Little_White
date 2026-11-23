extends SceneTree

## One-off generator for res://audio/default_bus_layout.tres.
## Written as a tool instead of by hand because Godot 4.4 serialises buses as flat
## bus/N/name properties, and guessing that format yields a silently empty layout.
## AudioBusLayout is not a GDScript identifier in this build, hence ClassDB.

const OUT_PATH := "res://audio/default_bus_layout.tres"
const BUSES := ["Master", "BGM", "SFX"]


func _initialize() -> void:
	var layout: Resource = ClassDB.instantiate("AudioBusLayout")
	if layout == null:
		print("ERROR: no AudioBusLayout")
		quit(1)
		return

	for i in BUSES.size():
		layout.set("bus/%d/name" % i, BUSES[i])
		layout.set("bus/%d/volume_db" % i, 0.0)
		layout.set("bus/%d/mute" % i, false)
		layout.set("bus/%d/solo" % i, false)
		if i > 0:
			layout.set("bus/%d/send" % i, "Master")

	var err := ResourceSaver.save(layout, OUT_PATH)
	print("save %s -> err=%d" % [OUT_PATH, err])
	quit(err)
