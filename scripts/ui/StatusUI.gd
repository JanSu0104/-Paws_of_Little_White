extends Control

## Five bars, two columns: a third of the 1280px canvas wide, so the choice list under it still
## fits four buttons. Column 1 is 小白's own stats, column 2 the human's.
const ROWS := [
	{"key": "stamina", "label_key": "hud.stamina", "color": Color(1.0, 0.72, 0.28, 1)},
	{"key": "health", "label_key": "hud.health", "color": Color(1.0, 0.36, 0.36, 1)},
	{"key": "trust", "label_key": "hud.trust", "color": Color(0.36, 0.64, 1.0, 1)},
	{"key": "wild", "label_key": "hud.wild", "color": Color(0.36, 0.9, 0.45, 1)},
	{"key": "heart", "label_key": "hud.heart", "color": Color(1.0, 0.55, 0.75, 1)},
]

const PANEL_SIZE := Vector2(724, 132)
const BAR_SIZE := Vector2(208, 12)
const MIN_BAR_WIDTH := 96.0
const GRID_COLUMNS := 2

var _captions: Array = []
var _bars: Array = []
var _grid: GridContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = PANEL_SIZE
	_build_rows()
	GameManager.variable_changed.connect(_refresh_all)
	GameManager.game_started.connect(_refresh_all)
	SettingsManager.settings_changed.connect(_on_setting_changed)
	_refresh_all()


func _on_setting_changed(key: String) -> void:
	if key == "font_size" or key == "language":
		_refresh_all()


func _build_rows() -> void:
	_grid = GridContainer.new()
	_grid.columns = GRID_COLUMNS
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 4)
	add_child(_grid)

	for row in ROWS:
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation", 12)
		_grid.add_child(line)

		var caption := Label.new()
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.add_theme_color_override("font_color", row.color)
		# The caption and its bar sit on one optical centre line: the label centres its text in
		# the row, and the bar shrinks to BAR_SIZE instead of filling the row's full height.
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(caption)
		_captions.append(caption)

		var bar := ProgressBar.new()
		bar.min_value = 0
		bar.max_value = 100
		bar.show_percentage = false
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.custom_minimum_size = BAR_SIZE
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("fill", _fill_style(row.color))
		bar.add_theme_stylebox_override("background", _fill_style(Color(0, 0, 0, 0.45)))
		line.add_child(bar)
		_bars.append(bar)


func _fill_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 0
	style.corner_radius_top_right = 0
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	return style


func _refresh_all(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	var px: int = SettingsManager.font_px("hud")
	for i in ROWS.size():
		var value := _value_of(String(ROWS[i].key))
		var caption: Label = _captions[i]
		caption.text = "%s %d" % [SettingsManager.t(String(ROWS[i].label_key)), value]
		caption.add_theme_font_size_override("font_size", px)
		(_bars[i] as ProgressBar).value = clampf(float(value), 0.0, 100.0)
	# "Stamina 100" is wider than "体力 100", so the bars give up width instead of the panel.
	_align_captions()
	_fit_bars()


## One caption column width for all five rows. 「健康 100」 is a digit wider than 「野性 30」, and
## with auto width the right column's bars started at two different x values - the author asked
## for the five bars to read as one grid (2026-11-29 「这五根条与文字中间对齐保持规整」). Measuring
## the widest rendered caption keeps the English labels handled by the same rule; _fit_bars()
## then gives up bar width, not alignment, when the grid would outgrow the panel.
func _align_captions() -> void:
	var widest := 0.0
	for caption in _captions:
		var label := caption as Label
		var font: Font = label.get_theme_font("font")
		var px: int = label.get_theme_font_size("font_size")
		widest = maxf(widest, font.get_string_size(
			label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x)
	for caption in _captions:
		(caption as Control).custom_minimum_size.x = widest


## The five rows as the layout actually placed them, caption and bar rects together. ui_check and
## playtest assert the one centre line and the column x from these instead of recomputing them.
func row_rects() -> Array:
	var rows: Array = []
	for i in _captions.size():
		rows.append({
			"caption": (_captions[i] as Control).get_global_rect(),
			"bar": (_bars[i] as Control).get_global_rect(),
		})
	return rows


## Latin labels are wider than CJK ones at the same font size, so the bars give up width rather
## than let the grid bleed sideways over the choice list. Height is not negotiable - the 字号
## step fixes it - so a vertical overflow is reported instead of worked around.
func _fit_bars() -> void:
	var bar_width := BAR_SIZE.x
	for attempt in 4:
		if _grid.get_combined_minimum_size().x <= PANEL_SIZE.x:
			break
		bar_width = maxf(MIN_BAR_WIDTH, bar_width - 24.0)
		for bar in _bars:
			(bar as ProgressBar).custom_minimum_size.x = bar_width
	var need := _grid.get_combined_minimum_size()
	if need.x > PANEL_SIZE.x or need.y > PANEL_SIZE.y:
		push_warning("StatusUI needs %s but the panel is %s at hud font %d" % [
			str(need), str(PANEL_SIZE), SettingsManager.font_px("hud")])


func _value_of(key: String) -> int:
	if key == "heart":
		return int(GameManager.state.npc.get("heart", 0))
	return int(GameManager.state.vars.get(key, 0))


## What the grid really needs, not what the panel claims: `custom_minimum_size` is pinned to
## PANEL_SIZE, so asking the panel itself can never report an overflow - the warning above is the
## only thing that notices. ui_check reads this instead.
func grid_minimum_size() -> Vector2:
	return _grid.get_combined_minimum_size() if _grid != null else Vector2.ZERO
