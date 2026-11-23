extends Node

## 只有真窗口能测的那一半：窗口尺寸一变，画面必须跟着重新贴合。
##
## v1.7 起的硬要求：**任意窗口尺寸都要能正常玩**。玩家拖成什么样就是什么样，画面跟着缩放，
## 整张画布必须完整落在客户区里、不许被裁、不许拉伸、不许停在旧倍率上。
## v1.6.1 反过来要求「客户区必须正好等于基准整数倍」，结果是把玩家锁死在四档尺寸上：
## 1 倍小到看不清、6 倍被 macOS 夹成 3840x1684 直接把面板裁掉。那一套现在只在「整数倍」档里保留。
##
## 为什么单独成工具：headless 下 DisplayServer 直接返回、根本没有窗口，这些断言在
## tools/ui_check.tscn 里跑不出来；ui_check 能覆盖的是 window_target_for() 的纯数学部分。
##
## 用法（需要接着显示器，会短暂改动窗口大小）：
##   Godot --path . --windowed res://tools/window_probe.tscn
## 期待末行 RESULT PASS。全屏切换不在这里按——它会把正在使用的屏幕抢走，留在手测清单里。
##
## 实测依据（4.4 + macOS）：Window.get_screen_transform() 的基向量就是最终生效的画面倍率，
## origin 是黑边偏移；aspect=keep 下画面恰好填满一条边，另一条边留边。

const BASE := Vector2i(1280, 720)

## 玩家能拖出来的各种尺寸：非 16:9、极扁、竖屏、比一整张画布还小、刚好等于工作区。
## 这些是「画面被裁」「被拉伸」「停在旧倍率」最容易出现的现场。
## v2.0 基准翻倍之后，前两档落在 1 倍画布内、500x300 是缩小到不足 1 倍的最坏情况。
const DRAG_SIZES := [
	Vector2i(1000, 700), Vector2i(1366, 768), Vector2i(2000, 500),
	Vector2i(641, 361), Vector2i(500, 300), Vector2i(900, 1200),
	Vector2i(1280, 720), Vector2i(1921, 1079),
]

## 必须比 GameManager.WINDOW_SNAP_FRAMES 大，否则这里是「还没处理完」而不是「处理错了」。
const SETTLE_FRAMES := 8

var checks := 0
var failures: Array = []


func _ready() -> void:
	await _run()


func _run() -> void:
	var win := get_window()
	var kept_step: Variant = SettingsManager.values.get("scale_step", SettingsManager.SCALE_FIT)

	_test_policy(win)
	await _test_fit_any_window(win)
	await _test_fit_resists_snap(win)
	await _test_pinned_steps(win)
	await _test_int_mode(win)
	await _test_zoom_button(win)
	await _test_display_change(win)

	SettingsManager.set_value("scale_step", kept_step)
	_report()


## 规范里那一组值必须真的落在窗口上，而不是只写在 project.godot 里。
## 倍率模式跟着档位走：自适应是分数倍（否则任意尺寸贴不上去），整数倍档是整像素。
func _test_policy(win: Window) -> void:
	_eq(win.content_scale_size, BASE, "content_scale_size")
	_eq(GameManager.BASE_VIEWPORT, BASE, "GameManager.BASE_VIEWPORT")
	_eq(win.content_scale_mode, Window.CONTENT_SCALE_MODE_VIEWPORT, "content_scale_mode")
	_eq(win.content_scale_aspect, Window.CONTENT_SCALE_ASPECT_KEEP, "content_scale_aspect")
	_eq(int(DisplayServer.get_name() == "headless"), 0,
		"这个工具需要真窗口，请加 --windowed 而不是 --headless")


## 这一版的主张：玩家拖成什么尺寸都能玩。逐个尺寸检查同一条不变量——整张画布完整可见。
func _test_fit_any_window(win: Window) -> void:
	SettingsManager.set_value("scale_step", SettingsManager.SCALE_FIT)
	await _settle()
	_eq(int(win.get("content_scale_stretch")), SettingsManager.STRETCH_FRACTIONAL,
		"自适应档的 content_scale_stretch")
	var work := _work_area()
	for size in DRAG_SIZES:
		if size.x > work.x or size.y > work.y:
			continue
		win.set_size(size)
		await _settle()
		_test_size_kept(win, size, "自适应拖成 %s" % str(size))
		_test_visible(win, "自适应拖成 %s" % str(size))

	# 唯一的例外：窗口比整块屏幕还大。这时候「不动它」帮不了玩家——画面一半在屏幕外，
	# 标题栏也够不着。截图里那条 3840x1684 就是钉 6 倍钉出来的，macOS 只夹了高度。
	var too_big := work * 2
	win.set_size(too_big)
	await _settle()
	_check(win.size.x <= work.x and win.size.y <= work.y,
		"自适应让 %s 比工作区 %s 还大，画面必然被裁掉一半" % [str(win.size), str(work)])
	_test_visible(win, "自适应收到比屏幕还大的 %s 之后" % str(too_big))


## 自适应档里没有任何东西会回头改窗口：稳定期过完尺寸还是玩家那一个。
## 这条就是 v1.6.1 的回归线——那时每个停下来的尺寸都被收回整数倍档位。
func _test_fit_resists_snap(win: Window) -> void:
	SettingsManager.set_value("scale_step", SettingsManager.SCALE_FIT)
	win.set_size(Vector2i(1100, 760))
	for _i in SETTLE_FRAMES * 2:
		await get_tree().process_frame
	_test_size_kept(win, Vector2i(1100, 760), "自适应等了两轮稳定期之后")
	_check(_scale(win).x > 0.0 and fmod(_scale(win).x, 1.0) != 0.0,
		"自适应等了两轮稳定期之后画面倍率变成了整数 %s，说明窗口被收回了整数倍" % str(_scale(win)))


## 钉死档位：要的就是这个尺寸，但绝不允许超出工作区（v1.6.1 的 6 倍把面板裁掉就是这么来的）。
func _test_pinned_steps(win: Window) -> void:
	var work := _work_area()
	for step in ["1", "2", "3", "4", "6"]:
		SettingsManager.set_value("scale_step", step)
		await _settle()
		var exact := BASE * int(step)
		var fits := exact.x <= work.x and exact.y <= work.y
		_check(win.size.x <= work.x and win.size.y <= work.y,
			"scale_step=%s 的窗口 %s 超出了工作区 %s" % [step, str(win.size), str(work)])
		if fits:
			_test_size_kept(win, exact, "scale_step=%s" % step)
			_eq(_scale_int(win), Vector2i(int(step), int(step)), "scale_step=%s 的画面倍数" % step)
			_eq(int(win.get("content_scale_stretch")), SettingsManager.STRETCH_INTEGER,
				"scale_step=%s 放得下，应该是整像素拉伸" % step)
		else:
			_eq(int(win.get("content_scale_stretch")), SettingsManager.STRETCH_FRACTIONAL,
				"scale_step=%s 放不下 %s，必须退回分数倍而不是把窗口撑到屏幕外" % [step, str(exact)])
		_test_visible(win, "scale_step=%s" % step)


## 整数倍档保留 v1.6.1 的那套：窗口落在网格上、客户区里一条黑边都没有。
func _test_int_mode(win: Window) -> void:
	SettingsManager.set_value("scale_step", SettingsManager.SCALE_INT)
	await _settle()
	_eq(int(win.get("content_scale_stretch")), SettingsManager.STRETCH_INTEGER,
		"整数倍档的 content_scale_stretch")
	var work := _work_area()
	for size in DRAG_SIZES:
		if size.x > work.x or size.y > work.y:
			continue
		win.set_size(size)
		await _settle()
		var want := BASE * maxi(1, _integer_fit(_clamp_to_work(size)))
		_test_size_kept(win, want, "整数倍档拖成 %s 之后" % str(size))
		_test_grid(win, "整数倍档拖成 %s 之后" % str(size))
		_test_fits_work_area(win, "整数倍档拖成 %s 之后" % str(size))


## macOS 绿灯 / Windows 最大化按钮：自适应档下窗口就该归系统管，代码不许把它拽回普通窗口。
## v1.6.1 会先 set_mode(MODE_WINDOWED) 再 set_size()，等于把玩家的最大化撤销了。
func _test_zoom_button(win: Window) -> void:
	SettingsManager.set_value("scale_step", SettingsManager.SCALE_FIT)
	win.set_size(BASE * 2)
	await _settle()
	win.set_mode(Window.MODE_MAXIMIZED)
	await _settle()
	var maximized := win.mode == Window.MODE_MAXIMIZED
	_check(maximized or win.size != BASE * 2,
		"set_mode(MODE_MAXIMIZED) 之后窗口毫无变化，这条用例没有测到东西")
	await _settle()
	if maximized:
		_eq(win.mode, Window.MODE_MAXIMIZED, "自适应档不该把玩家的最大化退回去")
	_test_visible(win, "最大化/绿灯之后")


## 换显示器 / 改系统分辨率。Window.size_changed 对程序化改分辨率不发（tools/scale_probe.gd 实测），
## 所以 GameManager 是轮询屏幕尺寸的；这里把记录值改脏，验证轮询真的会重新走一遍策略。
func _test_display_change(win: Window) -> void:
	SettingsManager.set_value("scale_step", SettingsManager.SCALE_FIT)
	await _settle()
	win.set_size(Vector2i(1100, 760))
	await _settle()
	_test_size_kept(win, Vector2i(1100, 760), "自适应拖成 1100x760 之后")

	GameManager._last_screen_size = Vector2i(1, 1)
	await _settle()
	_eq(GameManager._last_screen_size, DisplayServer.screen_get_size(), "轮询之后记录的屏幕尺寸")
	_check(win.size.x <= _work_area().x and win.size.y <= _work_area().y,
		"屏幕变化重新应用策略之后窗口 %s 还超出工作区 %s" % [str(win.size), str(_work_area())])
	_test_visible(win, "屏幕变化重新应用策略之后")

	SettingsManager.set_value("scale_step", SettingsManager.SCALE_INT)
	await _settle()
	# 换显示器之后整数倍档重新贴合的是「玩家那一个窗口」，不是屏幕：夹进新工作区、落到网格上
	# 就够了。把它强行放大到铺满新屏幕等于替玩家做决定，正是 v1.6.1 被投诉的那件事。
	_check(win.size.x <= _work_area().x and win.size.y <= _work_area().y,
		"整数倍档在屏幕变化之后把窗口撑到了 %s，超出工作区 %s" % [str(win.size), str(_work_area())])
	_test_grid(win, "屏幕变化重新贴合之后")
	_test_fits_work_area(win, "屏幕变化重新贴合之后")


# --------------------------------------------------------------------------- 不变量

## v1.7 的通用不变量：整张画布完整落在客户区里，横竖倍率一致，且真的跟着窗口放到了最大。
## 单独成函数是因为六个用例都得查同一件事，写六遍必然有一遍漏。
func _test_visible(win: Window, what: String) -> void:
	var s := _scale(win)
	_check(s.x > 0.0 and s.y > 0.0, "%s：画面倍数是 %s，等于没画" % [what, str(s)])
	var content := Vector2(BASE.x * s.x, BASE.y * s.y)
	var client := Vector2(win.size)
	# 分数倍下引擎先把画布尺寸取整到整像素，两条轴的倍率因此会差 0.1%（1000x700 画的是 1000x562）。
	# 拉伸与否要看画面还贴不贴得住 16:9，容差一个基准像素。
	var skew := absf(content.y - content.x * BASE.y / BASE.x)
	_check(skew <= 1.0, "%s：画面 %s 已经不是 16:9，纵向偏了 %.2f px" % [what, str(content), skew])
	_check(content.x <= client.x + 1.0 and content.y <= client.y + 1.0,
		"%s：画面 %s 比客户区 %s 大，四周会被裁掉" % [what, str(content), str(client)])
	_check(_origin(win).x >= -0.001 and _origin(win).y >= -0.001,
		"%s：画面左上角跑到客户区外面（%s）" % [what, str(_origin(win))])
	# aspect=keep 下画面必须恰好填满一条边；两条边都没填满就是倍率没跟着窗口走。
	var slack := minf(client.x - content.x, client.y - content.y)
	_check(slack <= 2.0, "%s：画面没有跟着窗口放大，最短一边还剩 %.1f 空边" % [what, slack])


## 窗口是不是玩家/策略要的那一个。macOS 会把尺寸报成物理像素并做 1px 取整，所以留 1px 容差。
func _test_size_kept(win: Window, want: Vector2i, what: String) -> void:
	_check(absi(win.size.x - want.x) <= 1 and absi(win.size.y - want.y) <= 1,
		"%s：窗口应该是 %s，实际 %s" % [what, str(want), str(win.size)])


## 整数倍档的另一半：贴合出来的窗口不能比工作区还大，否则标题栏跑到屏幕外面。
func _test_fits_work_area(win: Window, what: String) -> void:
	var usable := _work_area()
	_check(win.size.x <= usable.x and win.size.y <= usable.y,
		"%s：窗口 %s 超出了工作区 %s" % [what, str(win.size), str(usable)])


## 整数倍档：窗口尺寸必须正好是基准的整数倍，且客户区里没有任何黑边。
func _test_grid(win: Window, what: String) -> void:
	var spare := win.size - BASE * _scale_int(win)
	_eq(spare, Vector2i.ZERO, "%s：窗口 %s 里还有 %s 黑边" % [what, str(win.size), str(spare)])
	_eq(_origin(win), Vector2.ZERO, "%s：画面没有从客户区左上角开始画，偏移 %s" % [what, str(_origin(win))])
	_check(fmod(_scale(win).x, 1.0) == 0.0 and fmod(_scale(win).y, 1.0) == 0.0,
		"%s：画面倍数 %s 不是整数倍" % [what, str(_scale(win))])


# --------------------------------------------------------------------------- helpers

## 最终生效的画面倍率（自适应档是 1.56 这样的浮点，整数倍档是 2.0 这样的整数）。
func _scale(win: Window) -> Vector2:
	var tf := win.get_screen_transform()
	return Vector2(tf.x.x, tf.y.y)


## 同一个倍率的整数形式，用于算「窗口减去整数倍画面还剩多少」。
func _scale_int(win: Window) -> Vector2i:
	return Vector2i(int(_scale(win).x), int(_scale(win).y))


func _origin(win: Window) -> Vector2:
	return win.get_screen_transform().origin


## 引擎在 integer 拉伸 + aspect keep 下会选的最大整数倍。
func _integer_fit(area: Vector2i) -> int:
	return GameManager._scale_fitting(area)


## 工作区（去掉菜单栏/Dock）；拿不到就退回整块屏幕，和 GameManager 的处理保持一致。
func _work_area() -> Vector2i:
	var usable: Vector2i = DisplayServer.screen_get_usable_rect(0).size
	if usable.x <= 0 or usable.y <= 0:
		usable = DisplayServer.screen_get_size()
	return usable


## 整数倍档的目标尺寸先拿工作区夹一道：macOS 绿灯报的是物理像素 3024x1684，
## 不夹就会选出比屏幕还大的窗口。
func _clamp_to_work(size: Vector2i) -> Vector2i:
	var work := _work_area()
	return Vector2i(mini(size.x, work.x), mini(size.y, work.y))


## 窗口尺寸由操作系统异步回报，同一帧里读到的还是旧值；策略本身要等几帧稳定期。
func _settle() -> void:
	for _i in SETTLE_FRAMES:
		await get_tree().process_frame


func _eq(got: Variant, want: Variant, what: String) -> void:
	checks += 1
	if got != want:
		failures.append("%s 是 %s，应为 %s" % [what, str(got), str(want)])


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)


func _report() -> void:
	for line in failures:
		print("FAIL  " + String(line))
	print("WINDOW checks=%d failures=%d" % [checks, failures.size()])
	print("RESULT  " + ("PASS" if failures.is_empty() else "FAIL"))
	get_tree().quit(0 if failures.is_empty() else 1)
