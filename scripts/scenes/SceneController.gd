class_name SceneController
extends Control

signal scene_finished(next_scene_id: String)
signal choice_made(choice_index: int)

## Every text node takes its size from SettingsManager.font_px() so the 字号 setting reaches
## the dialogue box live. The font sizes baked into template_scene.tscn are only an editor
## preview; tools/ui_check.gd asserts the runtime values match this table.
const FONT_KINDS := {
	"DialoguePanel/SpeakerName": "speaker",
	"DialoguePanel/DialogueText": "body",
	"DayTimeLabel": "meta",
	"EchoLabel": "meta",
	"VisualLabel": "visual",
	"ToastLabel": "hud",
}

const PAUSE_MENU_PATH := "res://scenes/pause_menu.tscn"

## Every key a scene JSON may carry, at any level. tools/ui_check.gd cross-checks this against the
## keys actually present in data/scenes/, so a field nobody reads fails the build instead of quietly
## surviving twenty versions the way `bg` did. The *_en columns are listed before any scene ships
## them - they are consumed by _beats_of()/_text_of() and are allowed to be absent.
const CONSUMED_KEYS := [
	"act", "beats", "beats_en", "bg", "cam", "choices", "condition", "day", "effects", "hint",
	"id", "next", "pose", "speaker", "speaker_en", "text", "text_en", "time", "time_en", "variants", "visual",
]

## A scene's `bg` names one full-frame image here (1280×720, docs/美术风格规范.md §三). The directory
## is still empty, which is the normal pre-art state: no texture, so the flat `Background` color
## shows and nothing renders as a white square.
const BACKGROUND_DIR := "res://assets/backgrounds/"

## The only characters a `bg` name may be built from. is_valid_filename() is not enough here: it
## accepts "..", which would let a data file walk the res:// path upwards.
const BG_NAME_CHARS := "abcdefghijklmnopqrstuvwxyz0123456789_"


## A scene's `bg` names one full-frame image under BACKGROUND_DIR, or "" when the name is unusable.
## Shared with tools/ui_check.gd so the gate maps the same way the view does.
static func background_path(bg: String) -> String:
	for i in bg.length():
		if not BG_NAME_CHARS.contains(bg[i]):
			return ""
	if bg == "":
		return ""
	return BACKGROUND_DIR + bg + ".png"

## 小白 herself, in the left half of the illustration band. `pose` is the only way she is directed:
## there is no default, because a scene that forgot the field would otherwise silently stand her
## facing the player in a beat where she is walking away. Echo cameras (human_pov / monitor /
## memory / bird) never show her - she is not in those shots and takes no decisions in them.
## The names are the shipped files, so an unknown value maps to "" rather than to a path.
const CAT_SPRITE_DIR := "res://assets/sprites/xiaobai/"
const CAT_POSES := ["front", "three_quarter", "left", "right", "back"]


static func cat_sprite_path(pose: String) -> String:
	if not pose in CAT_POSES:
		return ""
	return CAT_SPRITE_DIR + "xiaobai_" + pose + ".png"

## A scene's `next` may name this instead of a scene id: it means "the run is over, show the
## ending". tools/gen_scenes.py and tools/ui_check.gd both read the sentinel from here.
const ENDING_SENTINEL := "ending_demo"

## A hit variant can confirm a narrative fact into the state - 「窗开了一条缝」 sets
## opened_window, which is what makes 跳进窗里 offerable one scene later. Flags only, on
## purpose: entry effects re-run whenever the scene reloads (quick load, language switch), so
## an entry effect that moved a number could be farmed by pressing F9 on an echo scene.
const ENTRY_EFFECT_KEYS := ["flags_add"]

## Choice buttons keep the panel's usable width and grow one line plus padding tall with the
## 字号 setting; tools/ui_check.gd measures capacity against these two numbers. The column is
## the right half of the bottom band, so its width is 616 minus the list's 8px side margins
## and the 8px slack the buttons have never used.
const CHOICE_WIDTH := 592.0
const CHOICE_PAD := 20.0

## Tint per 回照 camera. The style is data, not prose, so it stays untranslated.
const ECHO_OVERLAY_COLORS := {
	"human_pov": Color(1.0, 0.95, 0.8, 0.15),
	"monitor": Color(0.0, 1.0, 0.0, 0.1),
	"memory": Color(0.8, 0.7, 0.5, 0.3),
	"bird": Color(0.9, 1.0, 0.95, 0.1),
}

@export var scene_id: String = ""

var scene_data: Dictionary = {}
var beats: Array = []
var current_choices: Array = []
var beat_index: int = 0
var is_waiting_input: bool = false
var is_showing_choices: bool = false

var _full_text: String = ""
var _tween: Tween

@onready var background_image: TextureRect = $BackgroundImage
@onready var cat_sprite: TextureRect = $CatSprite
@onready var dialogue_panel: ColorRect = $DialoguePanel
@onready var dialogue_label: RichTextLabel = $DialoguePanel/DialogueText
@onready var speaker_label: Label = $DialoguePanel/SpeakerName
@onready var choice_panel: ColorRect = $ChoicePanel
@onready var choice_container: VBoxContainer = $ChoicePanel/ChoiceList
@onready var echo_overlay: ColorRect = $EchoOverlay
@onready var echo_label: Label = $EchoLabel
@onready var visual_label: Label = $VisualLabel
@onready var day_time_label: Label = $DayTimeLabel


func _ready() -> void:
	scene_finished.connect(_on_scene_finished)
	SettingsManager.settings_changed.connect(_on_setting_changed)
	apply_fonts()

	_load_scene_data()
	if scene_data.is_empty():
		return

	_apply_entry_effects()
	_update_meta()
	_setup_echo_visual()
	_maybe_autosave()
	_show_next_beat()


## Runs once per scene instance, never from _load_scene_data(): a language change re-reads the
## data while the player is still standing in the same beat.
func _apply_entry_effects() -> void:
	for variant_key in scene_data.get("variants", {}):
		var variant: Dictionary = (scene_data["variants"] as Dictionary)[variant_key]
		if not _check_variant_condition(String(variant.get("condition", ""))):
			continue
		var effects: Dictionary = variant.get("effects", {})
		for key in effects:
			if not key in ENTRY_EFFECT_KEYS:
				push_warning("Scene '%s' variant '%s' has entry effect '%s'; only %s apply on entry"
					% [scene_id, variant_key, key, ", ".join(ENTRY_EFFECT_KEYS)])
		GameManager.apply_choice_effects({"flags_add": effects.get("flags_add", [])})


## Re-runs on settings_changed so 字号 and language take effect without leaving the scene.
func apply_fonts() -> void:
	for path in FONT_KINDS:
		var node := get_node_or_null(path)
		if node == null:
			push_warning("Template is missing node: " + path)
			continue
		var px: int = SettingsManager.font_px(String(FONT_KINDS[path]))
		var rich := node as RichTextLabel
		if rich != null:
			rich.add_theme_font_size_override("normal_font_size", px)
			rich.add_theme_font_size_override("bold_font_size", px)
			continue
		var label := node as Label
		if label != null:
			label.add_theme_font_size_override("font_size", px)


func _on_setting_changed(key: String) -> void:
	match key:
		"font_size":
			apply_fonts()
		"language":
			# Re-read the scene so *_en prose columns, the day/time line and the echo caption
			# switch in place; the beat counter restarts because line lengths differ.
			_load_scene_data()
			_update_meta()
			_setup_echo_visual()
			_show_next_beat()
		_:
			pass


# --------------------------------------------------------------------------- data

func _load_scene_data() -> void:
	scene_data = GameManager.get_scene_data(scene_id)
	if scene_data.is_empty():
		push_error("Failed to load scene: " + scene_id)
		return

	beats = _beats_of(scene_data)
	current_choices = _choices_available_now(scene_data)

	var variants: Dictionary = scene_data.get("variants", {})
	for variant_key in variants:
		var variant: Dictionary = variants[variant_key]
		if _check_variant_condition(String(variant.get("condition", ""))):
			beats.append_array(_beats_of(variant))

	beat_index = 0


## Prose is authored in Chinese. A scene may ship "beats_en" / "text_en" / "speaker_en"
## alongside the Chinese fields; when the English column is absent the Chinese text shows
## rather than a key, so partial translation is a valid state.
func _beats_of(source: Dictionary) -> Array:
	if SettingsManager.locale() != "zh" and source.has("beats_en"):
		return (source["beats_en"] as Array).duplicate(true)
	return (source.get("beats", []) as Array).duplicate(true)


func _text_of(entry: Dictionary, field: String) -> String:
	if SettingsManager.locale() != "zh" and entry.has(field + "_en"):
		return String(entry[field + "_en"])
	return String(entry.get(field, ""))


## A choice may carry its own `condition`, which is how 「跳进窗里」 stays unlisted when the
## window never opened. Whatever is left here is what the buttons are built from and what the
## choice index counts against, so the two can never disagree.
func _choices_available_now(source: Dictionary) -> Array:
	var out: Array = []
	for choice in (source.get("choices", []) as Array).duplicate(true):
		var condition := String((choice as Dictionary).get("condition", ""))
		if condition == "" or _check_variant_condition(condition):
			out.append(choice)
	return out


func _update_meta() -> void:
	GameManager.state.meta.scene = scene_id
	GameManager.state.meta.act = int(scene_data.get("act", 1))
	GameManager.state.meta.cam = String(scene_data.get("cam", "cat"))
	GameManager.state.meta.day = int(scene_data.get("day", GameManager.state.meta.day))

	var day := int(scene_data.get("day", 1))
	var time := GameManager.localised_time(_text_of(scene_data, "time"))
	if time == "":
		day_time_label.text = SettingsManager.t("scene.day") % day
	else:
		day_time_label.text = SettingsManager.t("scene.day_time") % [day, time]

	var visual := String(scene_data.get("visual", ""))
	visual_label.text = visual
	_refresh_visual_visibility()
	set_background()
	set_cat_sprite()


## No file is the expected state until the background pass lands, so this hides the TextureRect
## instead of leaving the engine's "resource not found" to surface as a white rectangle.
func set_background() -> void:
	var path := background_path(String(scene_data.get("bg", "")))
	var texture: Texture2D = null
	if path != "" and ResourceLoader.exists(path):
		texture = load(path)
	background_image.texture = texture
	background_image.visible = texture != null


## Same shape as set_background(): a missing file hides the node instead of rendering an empty
## TextureRect, so the pre-art and mid-art states of a scene both look deliberate.
func set_cat_sprite() -> void:
	var pose := "" if String(scene_data.get("cam", "cat")) != "cat" else String(scene_data.get("pose", ""))
	var path := cat_sprite_path(pose)
	var texture: Texture2D = null
	if path != "" and ResourceLoader.exists(path):
		texture = load(path)
	cat_sprite.texture = texture
	cat_sprite.visible = texture != null


## The placeholder sits in the band y 200..456 and the choice column now starts below it at 460,
## so a decision no longer covers the illustration: until v2.0 the panel was sized for four
## options and floated over this label, which is why it had to step aside. It shows whenever the
## scene has a visual, and the panel is opaque, so nothing ghosts through either way.
func _refresh_visual_visibility() -> void:
	visual_label.visible = String(scene_data.get("visual", "")) != ""


func _check_variant_condition(condition: String) -> bool:
	if " && " in condition:
		for part in condition.split(" && "):
			if not _check_single_condition(part.strip_edges()):
				return false
		return true
	return _check_single_condition(condition)


func _check_single_condition(condition: String) -> bool:
	if condition.begins_with("npc.heart >= "):
		return GameManager.state.npc.get("heart", 0) >= condition.trim_prefix("npc.heart >= ").to_int()
	elif condition.begins_with("npc.heart < "):
		return GameManager.state.npc.get("heart", 0) < condition.trim_prefix("npc.heart < ").to_int()
	elif condition.begins_with("vars.trust >= "):
		return GameManager.state.vars.get("trust", 0) >= condition.trim_prefix("vars.trust >= ").to_int()
	elif condition.begins_with("vars.health < "):
		return GameManager.state.vars.get("health", 100) < condition.trim_prefix("vars.health < ").to_int()
	elif condition.begins_with("flags.!"):
		return not GameManager.has_flag(condition.trim_prefix("flags.!"))
	elif condition.begins_with("flags."):
		return GameManager.has_flag(condition.trim_prefix("flags."))
	return false


func _setup_echo_visual() -> void:
	var cam := String(scene_data.get("cam", "cat"))
	if not ECHO_OVERLAY_COLORS.has(cam):
		echo_overlay.visible = false
		echo_label.visible = false
		return

	echo_overlay.color = ECHO_OVERLAY_COLORS[cam]
	echo_label.text = SettingsManager.t("echo.tag") % SettingsManager.t("cam." + cam)
	echo_overlay.visible = true
	echo_label.visible = true


# --------------------------------------------------------------------------- dialogue

func _show_next_beat() -> void:
	if is_showing_choices:
		return

	if beat_index >= beats.size():
		if current_choices.size() > 0:
			_show_choices(current_choices)
		else:
			_auto_advance()
		return

	var text := String(beats[beat_index])
	beat_index += 1

	var speaker := _text_of(scene_data, "speaker")
	speaker_label.text = speaker
	speaker_label.visible = speaker != ""

	_animate_text(text)


func _animate_text(full_text: String) -> void:
	_full_text = full_text
	is_waiting_input = false
	dialogue_label.text = ""

	var char_count := full_text.length()
	var per_char: float = SettingsManager.typewriter_delay()
	var duration: float = max(0.3, char_count * per_char)
	var reveal := func(progress: float) -> void:
		dialogue_label.text = full_text.substr(0, int(progress * char_count))

	_tween = create_tween()
	_tween.tween_method(reveal, 0.0, 1.0, duration).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void: is_waiting_input = true)


func _skip_text_animation() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	dialogue_label.text = _full_text
	is_waiting_input = true


## Shared with tools/ui_check.gd so the capacity test measures the numbers the panel actually
## builds with instead of a copy that can drift.
static func choice_button_size(button_px: int) -> Vector2:
	return Vector2(CHOICE_WIDTH, float(button_px) + CHOICE_PAD)


## The panel hugs its buttons instead of keeping room for four: 13 of the 16 choice scenes have
## only two options, and a box sized for four showed them as a blank slab over the illustration.
## Shared with tools/ui_check.gd and tools/playtest.gd so the measured height is the built one.
static func choice_panel_height(count: int, button_px: int, separation: float) -> float:
	if count <= 0:
		return 0.0
	return count * (float(button_px) + CHOICE_PAD) + float(count - 1) * separation


func _show_choices(choices: Array) -> void:
	for child in choice_container.get_children():
		child.queue_free()

	var px := SettingsManager.font_px("button")
	var button_size := choice_button_size(px)
	var buttons: Array = []

	for i in choices.size():
		var choice: Dictionary = choices[i]
		var button := Button.new()
		button.text = _text_of(choice, "text")
		button.custom_minimum_size = button_size
		button.add_theme_font_size_override("font_size", px)
		var hint := _text_of(choice, "hint")
		if hint != "":
			button.tooltip_text = hint
		button.pressed.connect(_on_choice_pressed.bind(i))
		choice_container.add_child(button)
		buttons.append(button)

	# ↑/↓ walk the list and Enter/Space picks, the same as the pause and settings panels. Godot
	# only chains Tab order inside a Container, and a player reading top-to-bottom expects the
	# arrow keys to follow the list. chain() must run before the panel is visible: grab_focus()
	# on a hidden Control does nothing and the list then opens with nothing highlighted.
	FocusNav.chain(buttons)
	# The box is sized to what actually got built, bottom-anchored on the dialogue band, so two
	# options read as two buttons and not as two buttons inside a slab sized for four.
	var separation := float(choice_container.get_theme_constant("separation"))
	choice_panel.offset_top = choice_panel.offset_bottom - choice_panel_height(
		choices.size(), px, separation)
	choice_panel.visible = true
	if not buttons.is_empty():
		(buttons[0] as Control).grab_focus()
	is_showing_choices = true
	is_waiting_input = false
	_refresh_visual_visibility()
	# Keeps "读档" from landing in the middle of a decision the player has not made yet.
	StateManager.snapshot_before_choice()


func _on_choice_pressed(index: int) -> void:
	choice_panel.visible = false
	is_showing_choices = false
	_refresh_visual_visibility()

	if index >= current_choices.size():
		return

	var choice: Dictionary = current_choices[index]
	var effects: Dictionary = choice.get("effects", {})
	GameManager.apply_choice_effects(effects)
	GameManager.record_history(scene_id, _text_of(choice, "text"), effects)

	choice_made.emit(index)
	scene_finished.emit(_resolve_next(String(choice.get("next", ""))))


func _auto_advance() -> void:
	var next_id := String(scene_data.get("next", ""))
	if next_id == "":
		is_waiting_input = true
		return
	scene_finished.emit(_resolve_next(next_id))


## The 终幕 step: s6_05 hands the run to whichever 归宿 scene the ending picked, and that scene
## hands it to the ending screen. Resolving the sentinel against the judged ending is what makes
## the answer its own stop - the epilogue asks for itself and gets "" - so no "已经演过了"
## bookkeeping has to be stored anywhere.
func _resolve_next(next_id: String) -> String:
	if next_id != ENDING_SENTINEL:
		return next_id
	var epilogue := GameManager.epilogue_scene(scene_id)
	return epilogue if epilogue != "" else ENDING_SENTINEL


# --------------------------------------------------------------------------- input

func _input(event: InputEvent) -> void:
	if GameManager.is_overlay_open():
		return

	if event.is_action_pressed("pause_menu"):
		_open_pause_menu()
		return
	if event.is_action_pressed("quick_save"):
		_quick_save()
		return
	if event.is_action_pressed("quick_load"):
		_quick_load()
		return

	if is_showing_choices or not event.is_action_pressed("advance"):
		return

	if not is_waiting_input:
		_skip_text_animation()
		return

	_show_next_beat()


func _open_pause_menu() -> void:
	GameManager.open_overlay(PAUSE_MENU_PATH)
	# Swallowing the event stops Esc from also closing the choice list behind the panel.
	get_viewport().set_input_as_handled()


func _quick_save() -> void:
	StateManager.auto_save()
	GameManager.toast(SettingsManager.t("save.quick_done"))
	get_viewport().set_input_as_handled()


func _quick_load() -> void:
	if not StateManager.load_auto_save():
		GameManager.toast(SettingsManager.t("save.quick_none"))
		return
	GameManager.goto_scene(String(GameManager.state.meta.scene))
	get_viewport().set_input_as_handled()


func _maybe_autosave() -> void:
	if SettingsManager.is_autosave_enabled():
		StateManager.auto_save()


# --------------------------------------------------------------------------- flow

func _on_scene_finished(next_scene_id: String) -> void:
	# 体力或健康归零就跑不下去了，不管这一步本来要去哪儿。
	if GameManager.is_run_over() or next_scene_id == "" or next_scene_id == ENDING_SENTINEL:
		get_tree().change_scene_to_file("res://scenes/ending.tscn")
		return
	GameManager.goto_scene(next_scene_id)
