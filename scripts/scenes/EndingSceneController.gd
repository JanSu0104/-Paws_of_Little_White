class_name EndingSceneController
extends Control

## Every key an endings.json entry may carry, counted across the whole file - `conditions` and
## `priority` are read by EndingJudge, the rest here. tools/ui_check.gd compares the two sets, so a
## field that only exists in the data (the way `cg` did, nine paths to files never drawn) fails
## the build instead of reading as planned work.
const CONSUMED_KEYS := [
	"bgm", "cat_text", "cat_text_en", "conditions", "echo_text", "echo_text_en",
	"epilogue", "id", "priority", "title", "title_en",
]

@onready var ending_title: Label = $EndingPanel/EndingTitle
@onready var cat_text: RichTextLabel = $EndingPanel/CatText
@onready var echo_text: RichTextLabel = $EndingPanel/EchoText
@onready var gallery_label: Label = $GalleryPanel/GalleryBox/GalleryLabel
@onready var gallery_container: GridContainer = $GalleryPanel/GalleryBox/GalleryList
@onready var restart_btn: Button = $RestartButton
@onready var menu_btn: Button = $MainMenuButton

var ending_id: String = ""
var ending_info: Dictionary = {}


func _ready() -> void:
	restart_btn.pressed.connect(_on_restart_pressed)
	menu_btn.pressed.connect(_on_menu_pressed)
	FocusNav.chain([restart_btn, menu_btn], true)
	for button in [restart_btn, menu_btn]:
		SceneController.style_action_button(button)
	SettingsManager.settings_changed.connect(_on_setting_changed)
	_load_ending()
	_play_ending_audio()
	_relabel()
	_setup_gallery()
	restart_btn.grab_focus()


func _on_restart_pressed() -> void:
	GameManager.restart_run()


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


## Nine endings, nine different pieces: the card should land on a mood the epilogue was already
## building, not on whatever was playing when the last scene ended.
func _play_ending_audio() -> void:
	var bgm_id := String(ending_info.get("bgm", ""))
	if bgm_id != "":
		AudioManager.play_bgm(bgm_id)
	AudioManager.play_ambience("")


func _on_setting_changed(key: String) -> void:
	match key:
		"language":
			_relabel()
			_setup_gallery()
		"font_size":
			_relabel()
			_setup_gallery()
		_:
			pass


func _apply_font(node: Control, kind: String) -> void:
	var px: int = SettingsManager.font_px(kind)
	node.add_theme_font_size_override("font_size", px)


func _relabel() -> void:
	_apply_font(ending_title, "title")
	_apply_font(gallery_label, "hud")
	_apply_font(restart_btn, "button")
	_apply_font(menu_btn, "button")
	_apply_rich_font(cat_text, "body")
	_apply_rich_font(echo_text, "body")
	restart_btn.text = SettingsManager.t("ending.restart")
	menu_btn.text = SettingsManager.t("ending.main_menu")
	ending_title.text = "%s · %s" % [SettingsManager.t("ending.title"), EndingJudge.localized_field(ending_info, "title")]
	cat_text.text = "[color=#ffd866]%s[/color]\n%s" % [
		SettingsManager.t("ending.cat_tag"), EndingJudge.localized_field(ending_info, "cat_text")]
	echo_text.text = "[color=#88ccff]%s[/color]\n%s" % [
		SettingsManager.t("ending.echo_tag"), EndingJudge.localized_field(ending_info, "echo_text")]


## A RichTextLabel reads normal_font_size, not font_size: setting the wrong override name is
## silently ignored and the text keeps the size baked into the .tscn.
##
## The card is two fixed-height paragraphs, not a scrolling page, so a font step that does not fit
## does not "get bigger" - it loses its last line. Measured at `large` (48px): 46 characters fit
## the 196px box, and street_bond's echo is 54. Capping the card body at 36px is the same trade the
## in-scene dialogue box makes (SceneController.apply_fonts), and ui_check._test_ending_fit()
## measures every one of the nine cards at every step so a longer ending cannot ship clipped.
const CARD_BODY_MAX_PX := 36


func _apply_rich_font(node: RichTextLabel, kind: String) -> void:
	var px: int = SettingsManager.font_px(kind)
	if kind == "body":
		px = mini(px, CARD_BODY_MAX_PX)
	node.add_theme_font_size_override("normal_font_size", px)
	node.add_theme_font_size_override("bold_font_size", px)


func _load_ending() -> void:
	ending_id = EndingJudge.judge(GameManager.state, GameManager.endings_data)
	ending_info = EndingJudge.get_ending_info(ending_id)

	StateManager.unlock_ending(ending_id)
	GameManager.ending_reached.emit(ending_id)


## The nine tiles are built by EndingGalleryUI, the same code the main menu's 图鉴 button opens,
## so the two can never disagree about what an unlocked ending looks like.
func _setup_gallery() -> void:
	EndingGalleryUI.build(gallery_container, gallery_label)
