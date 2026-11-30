class_name EndingGalleryUI
extends Control

## The nine cells show up twice: under the ending card and behind the main menu's 「结局图鉴」
## button. `build()` is static and shared because those two must not be able to disagree about
## what an unlocked ending looks like - a second copy would drift the first time the palette moved.
## 112 x 68, not x 60: a cell holds two wrapped lines of the 24px dense step, and that is 64px of
## line box. At 60 the second line was clipped away vertically - 「活下来的小白」 drew as
## 「活下来的」 with nothing under it (author 2026-11-30 screenshot). ui_check._test_ending_gallery()
## now measures the line count against the cell, so a longer ending title fails here.
const GALLERY_CELL := Vector2(112, 68)
const GALLERY_COLUMNS := 9

@onready var title_label: Label = $TitleLabel
@onready var hint_label: Label = $HintLabel
@onready var gallery_label: Label = $GalleryPanel/GalleryBox/GalleryLabel
@onready var gallery_container: GridContainer = $GalleryPanel/GalleryBox/GalleryList
@onready var close_button: Button = $CloseButton


func _ready() -> void:
	close_button.pressed.connect(_on_close_pressed)
	SettingsManager.settings_changed.connect(_on_setting_changed)
	_relabel()
	build(gallery_container, gallery_label)
	close_button.grab_focus()


## Gallery cells are nine across a 1040px panel, so each holds about 112px: titles wrap rather
## than clip. tools/ui_check.gd re-measures this at every 字号 step.
static func build(container: GridContainer, header: Label) -> void:
	for child in container.get_children():
		child.queue_free()

	var all_endings: Array = GameManager.endings_data.duplicate()
	all_endings.sort_custom(func(a, b): return int(a.get("priority", 0)) > int(b.get("priority", 0)))

	var px: int = SettingsManager.font_px("dense")
	for ending in all_endings:
		var eid := String(ending.get("id", ""))
		var unlocked: bool = eid in GameManager.state.ending_gallery
		var label := Label.new()
		label.text = EndingJudge.localized_field(ending, "title") if unlocked else SettingsManager.t("ending.locked")
		label.tooltip_text = String(ending.get("title", eid))
		label.add_theme_color_override("font_color",
			Color(0.9, 0.85, 0.7, 1) if unlocked else Color(0.4, 0.35, 0.3, 0.6))
		label.add_theme_font_size_override("font_size", px)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# ARBITRARY, not WORD_SMART: Chinese has no spaces, so a word-smart wrap finds no break
		# point and gives up - with clip_text on, 「活下来的小白」 rendered as 「活下来的」 on the
		# first line and nothing after it (the v2.12 screenshot the author sent back).
		label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		label.clip_text = true
		label.custom_minimum_size = GALLERY_CELL
		container.add_child(label)

	header.text = "%s  %s" % [
		SettingsManager.t("ending.gallery"),
		SettingsManager.t("ending.progress") % [
			GameManager.state.ending_gallery.size(), GameManager.endings_data.size()]]


func _relabel() -> void:
	title_label.text = SettingsManager.t("ending.gallery")
	hint_label.text = SettingsManager.t("gallery.hint")
	close_button.text = SettingsManager.t("menu.back")
	title_label.add_theme_font_size_override("font_size", SettingsManager.font_px("title"))
	hint_label.add_theme_font_size_override("font_size", SettingsManager.font_px("dense"))
	close_button.add_theme_font_size_override("font_size", SettingsManager.font_px("button"))


func _on_setting_changed(key: String) -> void:
	match key:
		"language", "font_size":
			_relabel()
			build(gallery_container, gallery_label)
		_:
			pass


func _on_close_pressed() -> void:
	GameManager.close_top_overlay()


func _input(event: InputEvent) -> void:
	if not GameManager.is_top_overlay(self):
		return
	if event.is_action_pressed("pause_menu"):
		GameManager.close_top_overlay()
		get_viewport().set_input_as_handled()
