extends Node

## 真窗口渲染冒烟测：主菜单、一个正式场景、带摆件的场景、选择时刻、设置与暂停面板各出一张 PNG，
## 并断言画面上真的有东西（颜色够多、亮像素够多）。headless 只跑逻辑，版式对得上不代表像素真画得出来。
##
##   Godot --path . --windowed res://tools/render_shot.tscn
## 图写到 /tmp/xiaobai_shots/，用图片查看器或 Read 直接看。
##
## 这里的每个引擎调用都在当前 4.4 构建上实测过：ViewportTexture.get_image()、
## Image.get_pixel()、Image.save_png()。Viewport 上没有 get_image()，Color 上没有 to_rgba8()，
## 写错一个名字就是整个脚本编译失败——于是场景没有脚本、永远不退出。

const OUT_DIR := "/tmp/xiaobai_shots"
const SAMPLE_STEP := 7
const SETTLE_FRAMES := 24

var checks := 0
var failures: Array = []


var shots := 0


func _ready() -> void:
	# 本工具自己就是 current_scene，直接 change_scene_to_file 会把这个节点连脚本一起释放
	# （实测 get_tree() 当场变 null）。先交还给一个一次性的 Stage，之后的跳转只释放 Stage。
	# 另外 _ready 里 root 正在装配子节点，这时 add_child 会被拒绝，所以必须 deferred。
	var stage := Node.new()
	stage.name = "RenderStage"
	get_tree().root.add_child.call_deferred(stage)
	await get_tree().process_frame
	get_tree().current_scene = stage
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	await _shoot("main_menu", "res://scenes/main_menu.tscn", false)
	await _shoot("s1_01", "res://scenes/act1/s1_01.tscn", false)
	# The prop layer: playtest asserts the rect, this proves the icon actually paints over the art.
	await _shoot("s2_01", "res://scenes/act2/s2_01.tscn", false)
	await _shoot_choices()
	await _shoot("settings", "res://scenes/settings.tscn", true)
	await _shoot("pause", "res://scenes/pause_menu.tscn", true)
	_report()


## 选项面板是唯一和场景占位图共用同一条 y 带的层，而且它只有 0.9 alpha。矩形不重叠在 headless
## 里查得出来，「透过去能看见下面的字」只有看图才发现，所以单独拍一张推到选择时刻的画面。
func _shoot_choices() -> void:
	get_tree().change_scene_to_file("res://scenes/act1/s1_01.tscn")
	for _i in SETTLE_FRAMES:
		await get_tree().process_frame
	var scene := get_tree().current_scene
	for _i in 40:
		if not is_instance_valid(scene) or scene.is_showing_choices:
			break
		var event := InputEventAction.new()
		event.action = SettingsManager.ACTION_ADVANCE
		event.pressed = true
		get_tree().root.push_input(event)
		for _f in 2:
			await get_tree().process_frame
	_check(is_instance_valid(scene) and scene.is_showing_choices, "s1_01 推不到选择时刻，这张图没拍到选项面板")
	if is_instance_valid(scene) and scene.is_showing_choices:
		await _grab("s1_01_choices")
	GameManager.close_all_overlays()
	for _i in 4:
		await get_tree().process_frame


## as_overlay 的面板必须挂在活场景上，所以前面先站进 s1_01 再叠面板。
func _shoot(label: String, path: String, as_overlay: bool) -> void:
	if as_overlay:
		GameManager.open_overlay(path)
	else:
		get_tree().change_scene_to_file(path)
	for _i in SETTLE_FRAMES:
		await get_tree().process_frame

	await _grab(label)
	GameManager.close_all_overlays()
	for _i in 4:
		await get_tree().process_frame


func _grab(label: String) -> void:
	var tex: Variant = get_tree().root.get_texture()
	var image: Image = tex.get_image()
	if image == null:
		_fail("%s: 拿不到渲染结果" % label)
		return
	var width := image.get_width()
	var height := image.get_height()
	var file := "%s/%s.png" % [OUT_DIR, label]
	var err: int = image.save_png(file)
	_check(err == OK, "%s: 存 %s 失败（%d）" % [label, file, err])
	var base := GameManager.BASE_VIEWPORT
	_check(width >= base.x and height >= base.y,
		"%s: 画面只有 %dx%d，比 %s 基准还小" % [label, width, height, str(base)])

	var colors := {}
	var lit := 0
	var sampled := 0
	for y in range(0, height, SAMPLE_STEP):
		for x in range(0, width, SAMPLE_STEP):
			var px: Color = image.get_pixel(x, y)
			# 每通道量化到 4 bit 再计数：直接拿浮点色当键的话，抗锯齿会让每种颜色都算一种。
			var key := (int(px.r * 15.0) << 12) | (int(px.g * 15.0) << 8) | (int(px.b * 15.0) << 4)
			colors[key] = true
			if 0.2126 * px.r + 0.7152 * px.g + 0.0722 * px.b > 0.06:
				lit += 1
			sampled += 1

	_check(colors.size() >= 6, "%s: 整幅画面只有 %d 种颜色，八成是空白" % [label, colors.size()])
	_check(lit * 20 > sampled, "%s: 亮像素只有 %d/%d，画面可能全黑" % [label, lit, sampled])
	print("SHOT %s %dx%d colors=%d lit=%d/%d -> %s" % [
		label, width, height, colors.size(), lit, sampled, file])
	shots += 1
	GameManager.close_all_overlays()
	for _i in 4:
		await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)


func _fail(message: String) -> void:
	_check(false, message)


func _report() -> void:
	# 0 断言或 0 张图的 PASS 是假绿：工具半路断了也必须算失败。
	_check(shots == 6, "只拍了 %d 张图，工具中途断掉了" % shots)
	# 每张图本身要跑 4 条断言（存盘、尺寸、颜色数、亮像素数），少了就是中途没跑完。
	_check(checks >= shots * 4, "%d 张图只跑了 %d 条断言，渲染检查没有真的执行" % [shots, checks])
	for line in failures:
		print("FAIL  " + String(line))
	print("RENDER checks=%d failures=%d" % [checks, failures.size()])
	print("RESULT  " + ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)
