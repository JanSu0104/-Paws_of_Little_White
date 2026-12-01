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
	"ContinueButton": "dense",
	"PauseButton": "dense",
	"ToastLabel": "hud",
}

const PAUSE_MENU_PATH := "res://scenes/pause_menu.tscn"

## Every key a scene JSON may carry, at any level. tools/ui_check.gd cross-checks this against the
## keys actually present in data/scenes/, so a field nobody reads fails the build instead of quietly
## surviving twenty versions the way `bg` did. The *_en columns are listed before any scene ships
## them - they are consumed by _beats_of()/_text_of() and are allowed to be absent.
const CONSUMED_KEYS := [
	"act", "amb", "beats", "beats_en", "bg", "bgm", "cam", "choices", "condition", "day",
	"depth", "effects", "hint", "hint_en", "id", "item", "item_pos", "next", "offset",
	"pose", "sfx", "speaker", "speaker_en", "stage", "text", "text_en", "time", "time_en", "variants",
]

## A scene's `bg` names one full-frame image here (1280×720, docs/美术风格规范.md §三). A scene
## whose name has no file still looks deliberate: the TextureRect hides and the flat `Background`
## color shows, so a missing asset never renders as a white square.
const BACKGROUND_DIR := "res://assets/backgrounds/"

## The only characters a `bg` name may be built from. is_valid_filename() is not enough here: it
## accepts "..", which would let a data file walk the res:// path upwards.
const ASSET_NAME_CHARS := "abcdefghijklmnopqrstuvwxyz0123456789_"


## A usable asset name maps to a file under `dir`, anything else maps to "" so the view hides the
## node. tools/ui_check.gd reads this too, so the gate maps exactly the way the view does.
static func _asset_path(dir: String, name: String) -> String:
	for i in name.length():
		if not ASSET_NAME_CHARS.contains(name[i]):
			return ""
	if name == "":
		return ""
	return dir + name + ".png"


## A scene's `bg` names one full-frame image under BACKGROUND_DIR, or "" when the name is unusable.
static func background_path(bg: String) -> String:
	return _asset_path(BACKGROUND_DIR, bg)

## 小白 herself, standing on the illustration band. `pose` is the only way she is turned and
## `stage` / `depth` the only way she is placed: none of the three has a default, because a scene
## that forgot a field would otherwise silently stand her facing the player in a beat where she is
## walking away, or keep her at last version's anchor while the background's ground is elsewhere.
## Echo cameras (human_pov / monitor / memory / bird) never show her - she is not in those shots
## and takes no decisions in them. The pose names are the shipped files, so an unknown value maps
## to "" rather than to a path.
const CAT_SPRITE_DIR := "res://assets/sprites/xiaobai/"
const CAT_POSES := ["front", "three_quarter", "left", "right", "back"]

## Three columns, measured to the column centre.
const CAT_STAGES := {"left": 320.0, "center": 640.0, "right": 960.0}
## Depth is a pair, not a line: shrinking is the only way her feet can rise to meet a background's
## ground plane without the ×3 box climbing out of the illustration band into the HUD row (y ≤ 196).
## Both boxes are whole multiples of the 64×64 art - ×3 is the size the author approved up close,
## ×2 keeps the same pixel hygiene at a distance. The base feet lines stay above the bottom band
## (y 460); a scene's optional `offset` lowers her onto its own ground line when that sits lower
## (the 2026-11-29 「不要在天上飘着」 pass). tools/ui_check.gd is what bounds every shifted box -
## top under the HUD, bottom above that column's dialogue text or choice panel.
const CAT_DEPTHS := {
	"near": {"size": 192.0, "feet": 440.0},
	"far": {"size": 128.0, "feet": 372.0},
}


static func cat_sprite_path(pose: String) -> String:
	if not pose in CAT_POSES:
		return ""
	return CAT_SPRITE_DIR + "xiaobai_" + pose + ".png"


## Where 小白 stands in one call, so the view and tools/ui_check.gd cannot measure two different
## tables. An unknown stage or depth returns an empty Rect2: the node collapses instead of
## standing somewhere plausible, and the gate that requires both fields is what catches it.
## `offset` is the scene's own landing correction in base pixels (dx shifts the column, dy moves
## the feet down); it is the only per-scene escape hatch, and ui_check bounds where it may land.
static func cat_rect(stage: String, depth: String, offset := Vector2i.ZERO) -> Rect2:
	if not CAT_STAGES.has(stage) or not CAT_DEPTHS.has(depth):
		return Rect2()
	var spec: Dictionary = CAT_DEPTHS[depth]
	var size: float = float(spec["size"])
	var center_x: float = CAT_STAGES[stage] + float(offset.x)
	var feet: float = float(spec["feet"]) + float(offset.y)
	return Rect2(center_x - size * 0.5, feet - size, size, size)


## The data side of `offset`: [dx, dy], whole base pixels. Anything else - missing, wrong
## length, fractional or non-numeric - collapses to zero here, and tools/ui_check.gd is what
## rejects that data before it can ship. JSON numbers arrive as floats, so whole floats count.
static func cat_offset(raw: Variant) -> Vector2i:
	if not raw is Array:
		return Vector2i.ZERO
	var arr: Array = raw
	if arr.size() != 2:
		return Vector2i.ZERO
	for v in arr:
		if not (v is int or (v is float and float(v) == floorf(float(v)))):
			return Vector2i.ZERO
	return Vector2i(int(arr[0]), int(arr[1]))


## Story props the prose names (纸箱 / 火腿肠 / 猫粮 …) and the size each is drawn at. The icons
## are 32×32 art from tools/sprite_process.gd (kind=icon, centered), so every size here is a whole
## multiple of 32 - adding one without an icon file is what ui_check rejects.
const ITEM_DIR := "res://assets/props/"
const ITEM_SIZES := {
	"cardboard_box": 192.0,
	"sausage_half": 160.0,
	"cat_food": 128.0,
	"milk_saucer": 96.0,
}
const ITEM_ICON_PX := 32.0


static func item_sprite_path(item: String) -> String:
	if not ITEM_SIZES.has(item):
		return ""
	return ITEM_DIR + "icon_" + item + ".png"


## Where a prop touches the ground: `item_pos` is the bottom-centre of the *drawn* art in canvas
## pixels, not of the 32×32 canvas the icon ships in. Items have no default anchor on purpose -
## a scene that names an item without saying where it lands would otherwise stand it somewhere
## plausible but wrong, the same silent failure stage/depth avoids for the cat.
static func item_anchor(raw: Variant) -> Vector2:
	if not raw is Array:
		return Vector2.ZERO
	var arr: Array = raw
	if arr.size() != 2:
		return Vector2.ZERO
	for v in arr:
		if not (v is int or (v is float and float(v) == floorf(float(v)))):
			return Vector2.ZERO
	return Vector2(float(arr[0]), float(arr[1]))


## Node rect for one item: the used (opaque) rect inside the 32×32 icon is scaled to ITEM_SIZES,
## and its bottom-centre lands on `anchor`. Positioning by the canvas box instead would float the
## art above the ground line by the icon's transparent padding.
static func item_rect(item: String, anchor: Vector2, used: Rect2i) -> Rect2:
	if not ITEM_SIZES.has(item) or used.size.x <= 0 or used.size.y <= 0:
		return Rect2()
	var size: float = float(ITEM_SIZES[item])
	var scale := size / ITEM_ICON_PX
	var centre_x := float(used.position.x) + float(used.size.x) * 0.5
	var bottom := float(used.position.y + used.size.y)
	return Rect2(Vector2(anchor.x - centre_x * scale, anchor.y - bottom * scale), Vector2(size, size))

## A scene's `next` may name this instead of a scene id: it means "the run is over, show the
## ending". tools/gen_scenes.py and tools/ui_check.gd both read the sentinel from here.
const ENDING_SENTINEL := "ending_demo"

## A hit variant can confirm a narrative fact into the state - 「窗开了一条缝」 sets
## opened_window, which is what makes 跳进窗里 offerable one scene later. Flags only, on
## purpose: entry effects re-run whenever the scene reloads (quick load, language switch), so
## an entry effect that moved a number could be farmed by pressing F9 on an echo scene.
const ENTRY_EFFECT_KEYS := ["flags_add"]

## Choice buttons keep the full column width and grow one line plus padding tall with the
## 字号 setting; tools/ui_check.gd measures capacity against these two numbers. The column is
## the bottom-right corner of the canvas: 592px wide, flush against the right edge (1280) and
## the bottom (720), so the only thing the player sees behind a choice is its own button.
const CHOICE_WIDTH := 592.0
const CHOICE_PAD := 20.0

## Every option is drawn as one framed box and nothing else: a 2px white border on the button's
## own rect, the panel's dark fill inside it, square corners. The default theme only showed a
## border on the focused button, so the other option read as a bare black slab - the author's
## 2026-11-29 note is「白框外面不要多出来黑色的多余的东西」, and the frame has to be the outermost
## pixel of a choice for that to be true. Focus is shown by lifting the fill one step (same white
## frame, same rect), never by a coloured ring or an expanded slab. ui_check / playtest measure
## these numbers, so changing them means changing the gates too.
const CHOICE_BORDER_PX := 2
## Opaque, because §6 of AGENTS.md is about text: a fill behind glyphs is a background and has to
## be a == 1.0 (only EchoOverlay is allowed to be translucent, and it covers a picture, not text).
const CHOICE_FILL := Color(0.07, 0.05, 0.1, 1)
const CHOICE_FILL_HOVER := Color(0.13, 0.1, 0.18, 1)
const CHOICE_FILL_PRESSED := Color(0.2, 0.15, 0.26, 1)
const CHOICE_BORDER := Color(0.95, 0.92, 0.88, 1)


## One StyleBoxFlat for every button state, so the frame is always the outermost pixel of the
## button. Content margins are vertical-only on purpose: the button's height budget is
## `font_px + CHOICE_PAD` and choice_panel_height() counts on the box not growing past it.
static func choice_style(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(CHOICE_BORDER_PX)
	box.set_corner_radius_all(0)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	return box


static func style_action_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", choice_style(CHOICE_FILL, CHOICE_BORDER))
	button.add_theme_stylebox_override("hover", choice_style(CHOICE_FILL_HOVER, CHOICE_BORDER))
	button.add_theme_stylebox_override("pressed", choice_style(CHOICE_FILL_PRESSED, CHOICE_BORDER))
	button.add_theme_stylebox_override("focus", choice_style(CHOICE_FILL_HOVER, CHOICE_BORDER))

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

var _tween: Tween

@onready var background_image: TextureRect = $BackgroundImage
@onready var item_sprite: TextureRect = $ItemSprite
@onready var cat_sprite: TextureRect = $CatSprite
@onready var dialogue_label: RichTextLabel = $DialoguePanel/DialogueText
@onready var speaker_label: Label = $DialoguePanel/SpeakerName
@onready var choice_panel: Control = $ChoicePanel
@onready var choice_container: VBoxContainer = $ChoicePanel/ChoiceList
@onready var echo_overlay: ColorRect = $EchoOverlay
@onready var echo_label: Label = $EchoLabel
@onready var day_time_label: Label = $DayTimeLabel
@onready var continue_button: Button = $ContinueButton
@onready var pause_button: Button = $PauseButton


func _ready() -> void:
	scene_finished.connect(_on_scene_finished)
	SettingsManager.settings_changed.connect(_on_setting_changed)
	apply_fonts()
	for button in [continue_button, pause_button]:
		style_action_button(button)
	continue_button.set_meta("ui_sfx", "")
	continue_button.pressed.connect(_advance_dialogue)
	pause_button.pressed.connect(_open_pause_menu)
	pause_button.text = SettingsManager.t("pause.title")

	_load_scene_data()
	if scene_data.is_empty():
		return

	var previous_day := int(GameManager.state.meta.get("day", 0))
	_apply_entry_effects()
	_update_meta()
	_play_scene_audio(previous_day)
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
		var kind := String(FONT_KINDS[path])
		var px: int = SettingsManager.font_px(kind)
		# English prose runs wider per glyph and the dialogue box is sized for 3 lines of CJK;
		# at the `large` step (48px) a three-line English beat clips its last line. Cap the
		# English body at 36px so every shipped beat fits, even under `large`.
		if kind == "body" and SettingsManager.locale() != "zh":
			px = mini(px, 36)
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
			if is_showing_choices:
				_layout_choices()
		"language":
			_load_scene_data()
			_update_meta()
			_setup_echo_visual()
			apply_fonts()
			pause_button.text = SettingsManager.t("pause.title")
			if beat_index > 0 and not beats.is_empty():
				beat_index = mini(beat_index, beats.size())
				_present_beat(String(beats[beat_index - 1]))
				_skip_text_animation()
			if is_showing_choices:
				_layout_choices()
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

	set_background()
	set_item()
	set_cat_sprite()


## BGM ids are the keys of AudioManager.BGM_TRACKS; the gate checks every scene JSON against that
## table. A new day earns a soft bell so the 7-day structure is audible, not only readable in the
## corner label. Re-reads (language change) never call this, so the bell does not replay.
func _play_scene_audio(previous_day: int) -> void:
	var bgm_id := String(scene_data.get("bgm", ""))
	if bgm_id != "":
		AudioManager.play_bgm(bgm_id)
	AudioManager.play_ambience(String(scene_data.get("amb", "")))
	# `sfx` is a single id or a list: s2_04 names a cough and a TV forecast in the same beats.
	var sfx_value: Variant = scene_data.get("sfx", "")
	var sfx_ids: Array = sfx_value if sfx_value is Array else [sfx_value]
	for raw_id in sfx_ids:
		var sfx_id := String(raw_id)
		if sfx_id != "":
			AudioManager.play_sfx(sfx_id)
	if previous_day > 0 and int(scene_data.get("day", previous_day)) > previous_day:
		AudioManager.play_sfx("ui_day")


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
## TextureRect, so the pre-art and mid-art states of a scene both look deliberate. The box moves
## with the data - one fixed anchor put her on empty wall whenever the background's ground was
## drawn elsewhere, which is what the author's 「位置有时候也不对」 was pointing at.
func set_cat_sprite() -> void:
	var is_cat := String(scene_data.get("cam", "cat")) == "cat"
	var pose := String(scene_data.get("pose", "")) if is_cat else ""
	var path := cat_sprite_path(pose)
	var texture: Texture2D = null
	if path != "" and ResourceLoader.exists(path):
		texture = load(path)
	cat_sprite.texture = texture
	cat_sprite.visible = texture != null
	# Control has no settable `rect` in 4.4 - assigning one prints one SCRIPT ERROR line and leaves
	# the node at the .tscn offsets, which is exactly the "she is still on the wall" failure this
	# function exists to fix. position + size are the two properties that actually move it.
	var box := cat_rect(String(scene_data.get("stage", "")), String(scene_data.get("depth", "")),
		cat_offset(scene_data.get("offset")))
	cat_sprite.position = box.position
	cat_sprite.size = box.size


## The prop a scene's prose names, standing on the ground line `item_pos` gives. Same shape as
## set_background(): no field, no file or a malformed anchor hides the node, and ui_check rejects
## that data instead of letting the icon silently sit somewhere the scene never meant.
func set_item() -> void:
	var item := String(scene_data.get("item", ""))
	var path := item_sprite_path(item)
	var texture: Texture2D = null
	if path != "" and ResourceLoader.exists(path):
		texture = load(path)
	var used := Rect2i()
	if texture != null:
		var img := texture.get_image()
		if img != null:
			used = img.get_used_rect()
	var rect := Rect2()
	var raw: Variant = scene_data.get("item_pos")
	if raw is Array and (raw as Array).size() == 2:
		rect = item_rect(item, item_anchor(raw), used)
	item_sprite.texture = texture if rect.size.x > 0.0 else null
	if rect.size.x > 0.0:
		item_sprite.position = rect.position
		item_sprite.size = rect.size
	item_sprite.visible = item_sprite.texture != null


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
	_present_beat(text)


func _present_beat(text: String) -> void:
	var speaker := _text_of(scene_data, "speaker")
	speaker_label.text = speaker
	speaker_label.visible = speaker != ""
	_animate_text(text)


func _animate_text(full_text: String) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	is_waiting_input = false
	dialogue_label.text = full_text
	dialogue_label.visible_characters = 0
	_update_continue_button()

	var char_count := dialogue_label.get_total_character_count()
	var per_char: float = SettingsManager.typewriter_delay()
	var duration := maxf(0.001, char_count * per_char)
	_tween = create_tween()
	_tween.tween_property(dialogue_label, "visible_characters", char_count, duration)
	_tween.tween_callback(_finish_text_animation)


func _skip_text_animation() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_finish_text_animation()


func _finish_text_animation() -> void:
	dialogue_label.visible_characters = -1
	is_waiting_input = not is_showing_choices
	_update_continue_button()


func _update_continue_button() -> void:
	continue_button.visible = not is_showing_choices
	var key := "scene.reveal_text"
	if is_waiting_input:
		key = "scene.show_choices" if beat_index == beats.size() and not current_choices.is_empty() else "scene.continue"
	continue_button.text = SettingsManager.t(key)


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


## Template geometry that bounds a landed cat, read from scenes/act1/template_scene.tscn: the
## dialogue text starts at y 548 (x 44..604) and the choice column hugs x 688..1280.
const CAT_TEXT_X := Vector2(44.0, 604.0)
const CAT_TEXT_TOP := 548.0
const CAT_PANEL_X := Vector2(688.0, 1280.0)


## Lowest y a cat box may end at where it stands - the one limit tools/ui_check.gd (static) and
## tools/playtest.gd (live rect) both enforce. Wherever the box reaches the text column its feet
## stop at the text's top; wherever it reaches the choice column they stop at the column's top,
## which rises with the choice count (720 - height(n), button capped at 36 by FONT_TABLE, so
## 2/3/4 choices top out at 600/528/472). Neither branch applies -> the canvas bottom (720).
static func cat_bottom_limit(rect: Rect2, choice_count: int) -> float:
	var limit := 720.0
	if rect.end.x > CAT_TEXT_X.x and rect.position.x < CAT_TEXT_X.y:
		limit = minf(limit, CAT_TEXT_TOP)
	if choice_count > 0 and rect.end.x > CAT_PANEL_X.x and rect.position.x < CAT_PANEL_X.y:
		limit = minf(limit, 720.0 - choice_panel_height(choice_count, 36, 8.0))
	return limit


func _show_choices(choices: Array) -> void:
	for child in choice_container.get_children():
		child.queue_free()

	var buttons: Array = []

	for i in choices.size():
		var button := Button.new()
		# The frame is part of the button, not a panel behind it: nothing is drawn outside this
		# rect, so every option (focused or not) shows exactly one white box.
		style_action_button(button)
		# Picking an option is a decision, not a menu click; AudioManager's global button hook
		# reads this meta instead of playing ui_click.
		button.set_meta("ui_sfx", "ui_confirm")
		button.pressed.connect(_on_choice_pressed.bind(i))
		choice_container.add_child(button)
		buttons.append(button)

	# ↑/↓ walk the list and Enter/Space picks, the same as the pause and settings panels. Godot
	# only chains Tab order inside a Container, and a player reading top-to-bottom expects the
	# arrow keys to follow the list. chain() must run before the panel is visible: grab_focus()
	# on a hidden Control does nothing and the list then opens with nothing highlighted.
	FocusNav.chain(buttons)
	_layout_choices()
	choice_panel.visible = true
	if not buttons.is_empty():
		(buttons[0] as Control).grab_focus()
	is_showing_choices = true
	is_waiting_input = false
	_update_continue_button()
	StateManager.snapshot_before_choice()


func _layout_choices() -> void:
	var px := SettingsManager.font_px("button")
	for i in current_choices.size():
		var button := choice_container.get_child(i) as Button
		var choice: Dictionary = current_choices[i]
		button.text = _text_of(choice, "text")
		button.tooltip_text = _text_of(choice, "hint")
		button.custom_minimum_size = choice_button_size(px)
		button.add_theme_font_size_override("font_size", px)
	# The box is sized to what actually got built and anchored on the canvas corner, so two
	# options read as two buttons standing on the bottom edge - nothing is drawn behind them.
	var separation := float(choice_container.get_theme_constant("separation"))
	choice_panel.offset_top = choice_panel.offset_bottom - choice_panel_height(
		current_choices.size(), px, separation)


func _on_choice_pressed(index: int) -> void:
	choice_panel.visible = false
	is_showing_choices = false

	if index >= current_choices.size():
		return

	var choice: Dictionary = current_choices[index]
	var effects: Dictionary = choice.get("effects", {})
	GameManager.apply_choice_effects(effects)
	GameManager.record_history(scene_id, _text_of(choice, "text"), effects)
	if not (effects.get("flags_add", []) as Array).is_empty():
		AudioManager.play_sfx("ui_coin")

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
	if event is InputEventMouseButton:
		var position_in_viewport: Vector2 = event.position
		if pause_button.get_global_rect().has_point(position_in_viewport):
			return
		if continue_button.visible and continue_button.get_global_rect().has_point(position_in_viewport):
			return
	get_viewport().set_input_as_handled()
	_advance_dialogue()


func _advance_dialogue() -> void:
	if GameManager.is_overlay_open() or is_showing_choices:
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
	get_viewport().set_input_as_handled()
	if StateManager.auto_save():
		GameManager.toast(SettingsManager.t("save.quick_done"))
	else:
		GameManager.toast(SettingsManager.t("save.failed"))
		AudioManager.play_sfx("ui_error")


func _quick_load() -> void:
	get_viewport().set_input_as_handled()
	if not StateManager.load_auto_save():
		var key := "save.unreadable" if StateManager.has_auto_save() else "save.quick_none"
		GameManager.toast(SettingsManager.t(key))
		AudioManager.play_sfx("ui_error")
		return
	GameManager.goto_scene(String(GameManager.state.meta.scene))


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
