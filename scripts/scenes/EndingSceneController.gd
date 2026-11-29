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

var ending_id: String = ""
var ending_info: Dictionary = {}


func _ready() -> void:
	restart_btn.pressed.connect(_on_restart_pressed)
	SettingsManager.settings_changed.connect(_on_setting_changed)
	_load_ending()
	_play_ending_audio()
	_relabel()
	_setup_gallery()
	restart_btn.grab_focus()


func _on_restart_pressed() -> void:
	GameManager.restart_run()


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
	_apply_rich_font(cat_text, "body")
	_apply_rich_font(echo_text, "body")
	restart_btn.text = SettingsManager.t("ending.restart")
	ending_title.text = "%s · %s" % [SettingsManager.t("ending.title"), EndingJudge.localized_field(ending_info, "title")]
	cat_text.text = "[color=#ffd866]%s[/color]\n%s" % [
		SettingsManager.t("ending.cat_tag"), EndingJudge.localized_field(ending_info, "cat_text")]
	echo_text.text = "[color=#88ccff]%s[/color]\n%s" % [
		SettingsManager.t("ending.echo_tag"), EndingJudge.localized_field(ending_info, "echo_text")]


## A RichTextLabel reads normal_font_size, not font_size: setting the wrong override name is
## silently ignored and the text keeps the size baked into the .tscn.
func _apply_rich_font(node: RichTextLabel, kind: String) -> void:
	var px: int = SettingsManager.font_px(kind)
	node.add_theme_font_size_override("normal_font_size", px)
	node.add_theme_font_size_override("bold_font_size", px)


func _load_ending() -> void:
	ending_id = EndingJudge.judge(GameManager.state, GameManager.endings_data)
	ending_info = EndingJudge.get_ending_info(ending_id)

	if ending_id != "" and not ending_id in GameManager.state.ending_gallery:
		GameManager.state.ending_gallery.append(ending_id)
	GameManager.ending_reached.emit(ending_id)


## The nine tiles are built by EndingGalleryUI, the same code the main menu's 图鉴 button opens,
## so the two can never disagree about what an unlocked ending looks like.
func _setup_gallery() -> void:
	EndingGalleryUI.build(gallery_container, gallery_label)
