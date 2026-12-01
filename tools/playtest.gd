extends Node

## 全流程试玩：真实场景切换 + 真实输入事件，跑完 34 个场景、每一种选择、三条通关路线、
## 面板与存读档、9 种结局判定。
##
## 与 tools/ui_check.gd 的分工：自检验证「静态一致性」（数据、版式、常量、键位表、剧情图），
## 本工具验证「动态可玩性」——点了会不会到该到的地方、状态会不会按声明变化、结局能不能达成。
##
## 选择按钮用 pressed.emit() 触发，那是鼠标点击最终发出的同一个信号；其余输入一律经
## push_input 走真实输入管线，所以键位设错会在这里暴露。唯一例外是选项列表的键盘导航
## （_exercise_choice_keyboard）：↑↓ 与 Enter 必须由 push_input 走到焦点控件，emit 会绕过它。
##
## 用法：
##   Godot --headless --path . res://tools/playtest.tscn
## 期待末行 RESULT PASS，且日志里 SCRIPT ERROR 为 0。玩家的自动存档与 1-5 号槽会先备份后还原。

const MAX_ADVANCES := 60
const MAX_STEPS := 400
const MAX_POLL := 24
const PROTECTED := ["user://auto_save.json", "user://choice_snapshot.json", StateManager.ENDING_GALLERY_PATH]

const SceneControllerScript := preload("res://scripts/scenes/SceneController.gd")

var _checks := 0
var _failures: Array = []
var _backups := {}
var _protected: Array = []
var _epilogues := {}
## 同帧两次换场景会把前一个实例留在树外，症状就是这里超标 + 一屏 RID 泄漏报告。
const MAX_OBJECT_GROWTH := 400

var _baseline_objects := 0
var _heart_re := RegEx.new()
var _var_re := RegEx.new()


func _ready() -> void:
	_heart_re.compile("npc\\.heart\\s*(>=|<=|>|<)\\s*([0-9]+)")
	_var_re.compile("vars\\.([a-z_]+)\\s*(>=|<=|>|<)\\s*([0-9]+)")
	_protect_player_files()
	for ending in GameManager.endings_data:
		var sid := String((ending as Dictionary).get("epilogue", ""))
		if sid != "":
			_epilogues[sid] = String((ending as Dictionary).get("id", ""))
	await _hand_over_stage()
	_baseline_objects = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	_run()


## current_scene 会被 change_scene_to_file 释放，所以试玩节点必须不再是 current_scene，
## 否则第一次跳转就会把自己删掉。交还给一个一次性的 Stage，之后的跳转只释放 Stage。
func _hand_over_stage() -> void:
	var stage := Node.new()
	stage.name = "PlaytestStage"
	# _ready 里 root 正在装配子节点，直接 add_child 会被拒绝，Stage 进不了树；
	# 之后 current_scene 指向一个不在树里的节点，第一次换场景就把整个试玩踢出场景树。
	get_tree().root.add_child.call_deferred(stage)
	await get_tree().process_frame
	get_tree().current_scene = stage
	await get_tree().process_frame


func _run() -> void:
	var ids: Array = GameManager.scenes_data.keys()
	ids.sort()
	for sid in ids:
		await _walk_scene(String(sid))
	await _exercise_branch_reactions()
	await _flush()
	print("PLAYTEST phase scenes done %s" % _alive_nodes())
	await _exercise_panels()
	await _flush()
	print("PLAYTEST phase panels done %s" % _alive_nodes())
	await _exercise_main_menu()
	await _flush()
	print("PLAYTEST phase menu done %s" % _alive_nodes())
	await _exercise_dialogue_controls()
	await _exercise_choice_keyboard()
	await _flush()
	print("PLAYTEST phase keyboard done %s" % _alive_nodes())
	await _playthroughs()
	await _play_witness_routes()
	await _exercise_ending_menu()
	await _flush()
	print("PLAYTEST phase playthroughs done %s" % _alive_nodes())
	await _sweep_endings()
	await _report()


# --------------------------------------------------------------------- every scene

## 回照场景：推到尽头，验证它自己走到下一场景（或终幕 → 结局画面）。
## 选择场景：每个选项单独进来一次。restart_run 让每次点击都从同一个基线出发，
## 效果应当怎么变是可以算出来的；被 condition 挡住的选项，先把状态摆成条件要求的样子。
func _walk_scene(sid: String) -> void:
	var data: Dictionary = GameManager.scenes_data[sid]
	var scripted: Array = data.get("choices", [])
	print("PLAYTEST scene %s choices=%d" % [sid, scripted.size()])

	if scripted.is_empty():
		var echo := await _enter(sid)
		if echo == null:
			return
		if not await _advance_to_choices(echo):
			_fail("%s: beats never finished advancing" % sid)
			return
		await _verify_navigation(sid, String(data.get("next", "")))
		return

	for i in scripted.size():
		var choice: Dictionary = scripted[i]
		var condition := String(choice.get("condition", ""))
		var scene := await _enter(sid, _satisfy(condition))
		if scene == null:
			return
		if not await _advance_to_choices(scene):
			_fail("%s: 选项 %d「%s」没有出现（condition '%s'）" % [sid, i, String(choice.get("text", "")), condition])
			return
		var index := _index_of(scene.current_choices, choice)
		if index < 0:
			_fail("%s: 数据里的选项 %d 不在引擎给出的选择里" % [sid, i])
			return
		var buttons := _live_buttons(scene)
		if buttons.size() <= index:
			_fail("%s: 选项 %d 没有对应按钮（只建了 %d 个）" % [sid, index, buttons.size()])
			return
		await _click(sid, buttons[index] as Button, choice)


## 同一个 Dictionary 在数据里只有一份，用身份找而不是文本，避免两个同名选项混起来。
func _index_of(choices: Array, wanted: Dictionary) -> int:
	for i in choices.size():
		if choices[i] == wanted:
			return i
	return -1


func _live_buttons(scene: Node) -> Array:
	var out: Array = []
	for child in scene.choice_container.get_children():
		if is_instance_valid(child) and child is Button:
			out.append(child)
	return out


## 点一个按钮：效果必须按 effects 改变状态，history 必须留下一条，跳转必须按 next 落地。
func _click(sid: String, button: Button, choice: Dictionary) -> void:
	var effects: Dictionary = choice.get("effects", {})
	for key in effects:
		_check(String(key) in GameManager.CHOICE_EFFECT_KEYS,
			"%s「%s」写了未知效果键 '%s'" % [sid, String(choice.get("text", "?")), key])

	var history_before: int = GameManager.state.history.size()
	var vars_before := _read_numbers(GameManager.state.vars, effects.get("vars", {}))
	var heart_before := int(GameManager.state.npc.get("heart", 0))
	var flags_before: Array = GameManager.state.flags.duplicate()
	var removed: Array = effects.get("flags_remove", [])

	button.pressed.emit()
	await get_tree().process_frame

	for key in vars_before:
		var want: int = clampi(vars_before[key] + int((effects["vars"] as Dictionary)[key]), 0, 100)
		_check(int(GameManager.state.vars.get(key, 0)) == want,
			"%s: %s 变成了 %d，应为 %d" % [sid, key, int(GameManager.state.vars.get(key, 0)), want])

	if (effects.get("npc", {}) as Dictionary).has("heart"):
		var want_heart: int = clampi(heart_before + int((effects["npc"] as Dictionary)["heart"]), 0, 100)
		_check(int(GameManager.state.npc.get("heart", 0)) == want_heart,
			"%s: 心软是 %d，应为 %d" % [sid, int(GameManager.state.npc.get("heart", 0)), want_heart])

	for added in (effects.get("flags_add", []) as Array):
		_check(String(added) in GameManager.state.flags, "%s: 标记 '%s' 没有写入" % [sid, added])
	for flag in removed:
		_check(not String(flag) in GameManager.state.flags, "%s: 标记 '%s' 没有清除" % [sid, flag])
	for flag in flags_before:
		if not String(flag) in removed:
			_check(String(flag) in GameManager.state.flags, "%s: 选项把已有标记 '%s' 弄丢了" % [sid, flag])

	_check(GameManager.state.history.size() == history_before + 1,
		"%s: 一次选择留下 %d 条历史，应为 %d 条" % [sid, GameManager.state.history.size(), history_before + 1])

	await _verify_navigation(sid, String(choice.get("next", "")))


## next 有三种含义：具体场景、ending_demo（先演终幕再进结局）、空（同上）。
func _verify_navigation(from_sid: String, next_id: String) -> void:
	if next_id != "" and next_id != SceneControllerScript.ENDING_SENTINEL:
		var target := await _await_scene(next_id)
		_check(target != null, "%s: 没有跳到 %s" % [from_sid, next_id])
		return

	for hop in 3:
		var got := await _await_change(from_sid)
		if got == null:
			_fail("%s: 走完之后既不换场景也不进结局" % from_sid)
			return
		if got.get("ending_id") != null:
			return
		var sid := String(got.scene_id)
		_check(_epilogues.has(sid), "%s: 本该进结局却落到 %s，它不是任何结局的终幕" % [from_sid, sid])
		if not await _advance_to_choices(got):
			_fail("%s: 终幕 %s 推不到尽头" % [from_sid, sid])
			return
		from_sid = sid
	_fail("%s: 终幕演完仍没有进入结局画面" % from_sid)


# --------------------------------------------------------------------- driving input

## 按 advance 直到选择出现、场景被换掉（节点被释放）。打字机中途按一次是
## 「跳过动画」，再按一次才真的翻页，所以要留够次数。
func _advance_to_choices(scene: Node) -> bool:
	for guard in MAX_ADVANCES:
		if not is_instance_valid(scene):
			return true
		if scene.is_showing_choices:
			await get_tree().process_frame
			_check_choice_band(scene)
			return true
		if guard == 0:
			_check_cat_sprite(scene)
			_check_item_sprite(scene)
		await _press(SettingsManager.ACTION_ADVANCE)
	return false


## 小白 is directed per scene, and every way she can be misplaced is silent: an unknown pose name
## maps to "" and set_cat_sprite() then hides the node, an unknown stage/depth collapses the box to
## zero, and a rect that ignores the data puts her on the wall instead of the ground. ui_check only
## live-measures s1_01, so this is where all 24 cat scenes get their rect read back from the node.
func _check_cat_sprite(scene: Node) -> void:
	var node := scene.get_node_or_null("CatSprite") as TextureRect
	if node == null:
		_fail("%s: 模板里没有 CatSprite 节点" % scene.scene_id)
		return
	if String(scene.scene_data.get("cam", "cat")) == "cat":
		_check(node.texture != null and node.visible,
			"%s: cat 视角（pose '%s'）小白没出现——素材没绑上，或名字不在 CAT_POSES 里"
			% [scene.scene_id, String(scene.scene_data.get("pose", ""))])
		var rect := node.get_global_rect()
		var want: Rect2 = SceneControllerScript.cat_rect(
			String(scene.scene_data.get("stage", "")), String(scene.scene_data.get("depth", "")),
			SceneControllerScript.cat_offset(scene.scene_data.get("offset")))
		_check(rect.is_equal_approx(want) and rect.size.x > 0.0,
			"%s: stage='%s' depth='%s' 应该是 %s，节点实际是 %s"
			% [scene.scene_id, String(scene.scene_data.get("stage", "")),
				String(scene.scene_data.get("depth", "")), str(want), str(rect)])
		# The bottom is whatever blocks her column first: the dialogue text on the left/centre,
		# the choice panel on the right - same limit SceneController gives both tools.
		var bottom_limit := SceneControllerScript.cat_bottom_limit(rect, (scene.scene_data.get("choices", []) as Array).size())
		_check(rect.position.y >= 200.0 and rect.end.y <= bottom_limit + 0.5,
			"%s: 小白占 y %.1f..%.1f，越过可用带（顶 200，底 %.0f——对白文字或选项板）"
			% [scene.scene_id, rect.position.y, rect.end.y, bottom_limit])
	else:
		_check(not node.visible,
			"%s: 回照视角 cam=%s 里还画着小白，她不参与这些画面" % [scene.scene_id, String(scene.scene_data.get("cam", ""))])


## The prop the prose names. ui_check rejects bad item data, so what is left to prove live is that
## the node actually staged it: texture loaded, visible, and standing on the anchor the data gave.
## The rect is measured through the same item_rect() the view uses, with the used rect read from
## the texture - the 32×32 canvas has transparent padding, and anchoring by the canvas would float
## the art above the ground line.
func _check_item_sprite(scene: Node) -> void:
	var node := scene.get_node_or_null("ItemSprite") as TextureRect
	if node == null:
		_fail("%s: 模板里没有 ItemSprite 节点" % scene.scene_id)
		return
	var item := String(scene.scene_data.get("item", ""))
	if item == "":
		_check(not node.visible and node.texture == null,
			"%s: 没有 item，ItemSprite 却还显示着东西" % scene.scene_id)
		return
	_check(node.texture != null and node.visible,
		"%s: item '%s' 没显示出来——图标没导入，或名字不在 ITEM_SIZES 里" % [scene.scene_id, item])
	if node.texture == null:
		return
	var used := node.texture.get_image().get_used_rect()
	var want: Rect2 = SceneControllerScript.item_rect(
		item, SceneControllerScript.item_anchor(scene.scene_data.get("item_pos")), used)
	var rect := node.get_global_rect()
	_check(rect.is_equal_approx(want) and rect.size.x > 0.0,
		"%s: item '%s' 应在 %s，节点实际在 %s" % [scene.scene_id, item, str(want), str(rect)])
	# Paint order, live: the prop is behind 小白, never in front of her.
	var cat := scene.get_node_or_null("CatSprite") as Control
	if cat != null:
		_check(node.get_index() < cat.get_index(),
			"%s: ItemSprite 排在 CatSprite 后面——道具会挡在小白前面" % scene.scene_id)


## The empty slab the old layout left over is gone only if the panel really shrank: two options
## must produce two buttons' height, and the column has to stand in the canvas' bottom-right
## corner - nothing behind a choice but the button itself.
func _check_choice_band(scene: Node) -> void:
	var panel := scene.get_node_or_null("ChoicePanel") as Control
	var list := scene.get_node_or_null("ChoicePanel/ChoiceList") as VBoxContainer
	if panel == null or list == null:
		_fail("%s: 选项面板结构不全，量不了收缩" % scene.scene_id)
		return
	var count: int = list.get_child_count()
	var separation := float(list.get_theme_constant("separation"))
	var want: float = SceneControllerScript.choice_panel_height(
		count, SettingsManager.font_px("button"), separation)
	var rect := panel.get_global_rect()
	_check(is_equal_approx(rect.size.y, want),
		"%s: %d 个选项的面板高 %.1f，按内容应是 %.1f——空盒又回来了" % [scene.scene_id, count, rect.size.y, want])
	var base: Vector2 = GameManager.BASE_VIEWPORT
	_check(is_equal_approx(rect.end.x, base.x) and is_equal_approx(rect.end.y, base.y),
		"%s: 选项列右下角在 (%.1f, %.1f)，不是画布角 (%.1f, %.1f)——选项要贴最右下角"
		% [scene.scene_id, rect.end.x, rect.end.y, base.x, base.y])
	# The line above only proves the panel matches the formula the same code computed. This asks
	# the layout what it actually got: ChoiceList grows to its content (grow_vertical = both), so
	# a panel sized smaller than that content does not clip the buttons - it lets them stick out
	# of the dark backing, which is exactly what a re-added "-8 for the margins" fudge would do.
	var list_rect := list.get_global_rect()
	_check(list_rect.position.y >= rect.position.y - 0.5
		and list_rect.end.y <= rect.end.y + 0.5,
		"%s: %d 个选项把列表撑到 %.1f..%.1f，面板只有 %.1f..%.1f——按钮画在面板外"
		% [scene.scene_id, count, list_rect.position.y, list_rect.end.y, rect.position.y, rect.end.y])

	# 「白框外面不要多出来黑色的多余的东西」: every option is one framed box, so the frame must be
	# the outermost pixel in every state, and the panel may not cover a single pixel the buttons
	# do not cover. The old build failed both - the default theme framed only the focused button
	# and the ChoicePanel ColorRect showed as a slab around them.
	for child in panel.get_children():
		_check(not (child is ColorRect),
			"%s: ChoicePanel 里还挂着 ColorRect（%s）——白框外面不许有底色" % [scene.scene_id, child.name])
	var union := Rect2()
	for i in list.get_child_count():
		var button := list.get_child(i) as Button
		if button == null:
			_fail("%s: 选项列表里混进了非按钮节点" % scene.scene_id)
			continue
		var style := button.get_theme_stylebox("normal") as StyleBoxFlat
		var framed := style != null \
			and style.border_width_left == SceneControllerScript.CHOICE_BORDER_PX \
			and style.border_width_top == SceneControllerScript.CHOICE_BORDER_PX \
			and style.border_width_right == SceneControllerScript.CHOICE_BORDER_PX \
			and style.border_width_bottom == SceneControllerScript.CHOICE_BORDER_PX
		_check(framed, "%s: 选项 '%s' 的常态没有 %dpx 白框——白框必须是最外层"
			% [scene.scene_id, button.text, SceneControllerScript.CHOICE_BORDER_PX])
		if style != null:
			_check(is_equal_approx(style.bg_color.a, 1.0),
				"%s: 选项 '%s' 的框内底色 alpha=%.2f——盖着文字的底色必须不透明"
				% [scene.scene_id, button.text, style.bg_color.a])
			_check(style.corner_radius_top_left == 0 and style.corner_radius_bottom_right == 0,
				"%s: 选项 '%s' 还带着圆角，不是像素方框" % [scene.scene_id, button.text])
		var focus := button.get_theme_stylebox("focus") as StyleBoxFlat
		_check(focus != null and focus.border_width_left == SceneControllerScript.CHOICE_BORDER_PX,
			"%s: 选项 '%s' 的焦点框不是同尺寸的描边，键盘选中时看不见" % [scene.scene_id, button.text])
		var box := button.get_global_rect()
		union = box if i == 0 else union.merge(box)
	_check(union.is_equal_approx(rect),
		"%s: 按钮合起来占 %s，面板却是 %s——多出来的那一圈就是「多余的黑」" % [scene.scene_id, str(union), str(rect)])


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_tree().root.push_input(event)
	await get_tree().process_frame


## 按一个真实的键：按下与抬起各一帧，和玩家松手一样。
## 两处必须照引擎的规矩来，都会「看起来没反应」而不是报错：
## ① BaseButton 的键盘确认只认真 InputEventKey（它把事件转成 `Ref<InputEventKey>` 再问
##    is_action("ui_accept")），伪造成 InputEventAction 在类型转换那一步就被丢掉——焦点与方向键
##    导航照样有效，唯独确认没反应。
## ② 只发按下不会 emit pressed：键盘激活按钮是「按下标记、抬起触发」，所以抬起必须补上。
## keycode 与 physical_keycode 都填，是因为引擎默认的 ui_accept 绑 keycode，而项目的 advance
## 绑 physical（设置面板重绑写的就是 physical）。
func _press_key(keycode: Key) -> void:
	var down := InputEventKey.new()
	down.keycode = keycode
	down.physical_keycode = keycode
	down.pressed = true
	get_tree().root.push_input(down)
	await get_tree().process_frame
	var up := InputEventKey.new()
	up.keycode = keycode
	up.physical_keycode = keycode
	up.pressed = false
	get_tree().root.push_input(up)
	await get_tree().process_frame


func _click_control(control: Control) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = control.get_global_rect().get_center()
		event.pressed = pressed
		get_tree().root.push_input(event, true)
		await get_tree().process_frame


## 复位 → 预置条件要的状态 → 进场。这里刻意不用 restart_run()：它内部会 goto s1_01，
## 于是同一帧出现两次 change_scene_to_file。Godot 4.4 只处理最后一次待换场景，前一个实例
## 被摘出树却没人释放（实测每个约 12 个 Label、5 个 ProgressBar 挂在 ObjectDB 里）。
func _enter(sid: String, prepared: Dictionary = {}) -> Node:
	GameManager.reset_state()
	var state: Dictionary = GameManager.state
	for flag in prepared.get("flags", []):
		if not String(flag) in state.flags:
			state.flags.append(String(flag))
	for key in prepared.get("vars", {}):
		state.vars[String(key)] = clampi(int(prepared["vars"][key]), 0, 100)
	for key in prepared.get("npc", {}):
		state.npc[String(key)] = clampi(int(prepared["npc"][key]), 0, 100)
	GameManager.goto_scene(sid)
	var landed := await _await_scene(sid)
	if landed == null:
		_fail("%s: 进不去这个场景（current_scene 不是它）" % sid)
	else:
		_check_scene_audio(sid)
	return landed


## The director fields `bgm` / `amb` are only strings until a scene plays them. A typo, or a
## language re-read that restarts the track, shows up here rather than in a silent game.
func _check_scene_audio(sid: String) -> void:
	var data: Dictionary = GameManager.scenes_data.get(sid, {})
	var want_bgm := String(data.get("bgm", ""))
	_check(AudioManager.current_bgm == want_bgm,
		"%s: BGM 是 '%s'，数据要求 '%s'" % [sid, AudioManager.current_bgm, want_bgm])
	var want_amb := String(data.get("amb", ""))
	_check(AudioManager.current_amb == want_amb,
		"%s: 环境声是 '%s'，数据要求 '%s'" % [sid, AudioManager.current_amb, want_amb])


func _await_scene(sid: String) -> Node:
	for _i in MAX_POLL:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene != null and scene.get("scene_id") != null and String(scene.scene_id) == sid:
			return scene
	return null


func _await_change(from_sid: String) -> Node:
	for _i in MAX_POLL:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene == null:
			continue
		if scene.get("ending_id") != null:
			return scene
		if scene.get("scene_id") != null and String(scene.scene_id) != from_sid:
			return scene
	return null


## 把一个 condition 翻成「让它可以成立的最小状态」，交给 _enter 预置。反过来验：预置之后选项
## 必须真的可见，所以这条链写错了会在 _walk_scene 里报出来，而不是悄悄少一个结局。
func _satisfy(condition: String) -> Dictionary:
	var out := {"flags": [], "vars": {}, "npc": {}}
	if condition == "":
		return out
	for part in condition.split("&&"):
		var text := String(part).strip_edges()
		if text.begins_with("flags."):
			if not text.begins_with("flags.!"):
				out.flags.append(text.trim_prefix("flags."))
			continue
		var heart := _heart_re.search(text)
		if heart != null:
			out.npc["heart"] = _satisfying_value(heart.get_string(1), heart.get_string(2).to_int())
			continue
		var variable := _var_re.search(text)
		if variable != null:
			out.vars[variable.get_string(1)] = _satisfying_value(variable.get_string(2), variable.get_string(3).to_int())
	return out


func _satisfying_value(op: String, n: int) -> int:
	match op:
		">":
			return n + 1
		"<":
			return maxi(0, n - 1)
		"<=":
			return n
	return n


func _read_numbers(source: Dictionary, wanted: Dictionary) -> Dictionary:
	var out := {}
	for key in wanted:
		out[String(key)] = int(source.get(key, 0))
	return out


# --------------------------------------------------------------------- panels

func _exercise_branch_reactions() -> void:
	var reactions := {
		"s3_01": {"s3_02": ["met_clerk", "no_clerk"], "s3_03": ["ate", "walked_away"]},
		"s4_03": {"s4_04": ["approached", "ran_away"]},
	}
	for locale in ["zh", "en"]:
		SettingsManager.set_value("language", locale)
		var beat_key := "beats" if locale == "zh" else "beats_en"
		for start in reactions:
			var targets: Dictionary = reactions[start]
			for index in 2:
				var source := await _enter(String(start))
				if source == null or not await _advance_to_choices(source):
					_fail("%s: 无法打开选择以核对后续对白" % start)
					continue
				var buttons := _live_buttons(source)
				if index >= buttons.size():
					_fail("%s: 用于检查后续对白的第 %d 个选择没有出现" % [start, index + 1])
					continue
				(buttons[index] as Button).pressed.emit()
				for target in targets:
					var scene := await _await_scene(String(target))
					if scene == null:
						_fail("%s: 第 %d 个选择没有进入 %s" % [start, index + 1, target])
						break
					var variant: String = targets[target][index]
					var entry: Dictionary = GameManager.scenes_data[target]
					var expected: Array = entry[beat_key] + entry.variants[variant][beat_key]
					_check(scene.beats == expected,
						"%s: 第 %d 个选择在 %s 没有显示 %s 对白（%s）" % [start, index + 1, target, variant, locale])
					if target != targets.keys().back():
						await _advance_to_choices(scene)
	SettingsManager.set_value("language", "zh")


func _exercise_dialogue_controls() -> void:
	var scene := await _enter("s1_01")
	if scene == null:
		return
	var pause := scene.get_node("PauseButton") as Button
	var next := scene.get_node("ContinueButton") as Button
	var first_beat: int = scene.beat_index
	await _click_control(pause)
	_check(GameManager.is_overlay_open() and scene.beat_index == first_beat,
		"点暂停按钮应打开菜单且保持当前对白")
	await _press_key(KEY_ESCAPE)
	_check(not GameManager.is_overlay_open(), "屏幕暂停按钮打开的菜单应可用 Esc 关闭")
	if not scene.is_waiting_input:
		await _click_control(next)
		_check(scene.is_waiting_input and scene.beat_index == first_beat,
			"显示全文只应结束打字，不应推进下一段")
	var beat_before: int = scene.beat_index
	await _click_control(next)
	_check(scene.beat_index == beat_before + 1, "继续按钮应只推进一段")
	if not await _advance_to_choices(scene):
		return
	_check(not next.visible, "选择显示时应隐藏继续按钮")
	var option := scene.get_node("ChoicePanel/ChoiceList").get_child(0) as Button
	var selected := scene.get_node("ChoicePanel/ChoiceList").get_child(1) as Button
	selected.grab_focus()
	await _click_control(pause)
	SettingsManager.set_value("language", "en")
	SettingsManager.set_value("font_size", "large")
	await get_tree().process_frame
	_check(option.text == scene.current_choices[0].text_en and option.tooltip_text == scene.current_choices[0].hint_en,
		"在选项中切换语言后，按钮与提示应立即切换")
	var dialogue := scene.get_node("DialoguePanel/DialogueText") as RichTextLabel
	_check(scene.beat_index == scene.beats.size() and dialogue.text == scene.beats.back(),
		"切换语言应保留最后一段对白及进度")
	_check(dialogue.get_theme_font_size("normal_font_size") == 36,
		"现场切到英文时，大字号对白仍须封顶 36px")
	await _press_key(KEY_ESCAPE)
	_check(selected.has_focus(), "关闭暂停菜单应恢复原来选中的选项")
	SettingsManager.set_value("language", "zh")
	SettingsManager.set_value("font_size", "small")
	await get_tree().process_frame
	_check(option.get_theme_font_size("font_size") == 24 and option.text == scene.current_choices[0].text,
		"现场切换字号和中文后，已有选项应跟随设置")
	SettingsManager.set_value("font_size", "normal")


func _exercise_panels() -> void:
	var scene := await _enter("s1_01")
	if scene == null:
		return

	await _press(SettingsManager.ACTION_PAUSE)
	var panel := GameManager.top_overlay()
	_check(panel != null, "pause_menu 键没有打开任何面板")
	_check(GameManager.is_top_overlay(panel), "刚打开的面板不是最顶层")
	_check(not scene.is_showing_choices, "暂停菜单打开时身后的场景还能被 advance 推走")

	var settings := GameManager.open_overlay("res://scenes/settings.tscn")
	_check(settings != null and GameManager.ui_overlay_depth == 2,
		"设置面板没能叠在暂停菜单之上（深度 %d）" % GameManager.ui_overlay_depth)
	GameManager.close_top_overlay()
	await get_tree().process_frame
	_check(GameManager.ui_overlay_depth == 1, "关掉设置后深度是 %d" % GameManager.ui_overlay_depth)

	# 深度 1（设置已关、暂停菜单还开着）时按一次 Esc 必须归零：按两次的话第二次会把菜单
	# 重新打开，前一次测试就是这么误报「Esc 没能关掉暂停菜单」的。
	_check(GameManager.ui_overlay_depth == 1, "关掉设置后应只剩暂停菜单 1 层，实际 %d" % GameManager.ui_overlay_depth)
	var beat_before: int = scene.beat_index
	await _press(SettingsManager.ACTION_PAUSE)
	_check(GameManager.ui_overlay_depth == 0, "Esc 没能关掉暂停菜单（深度 %d）" % GameManager.ui_overlay_depth)
	_check(scene.beat_index == beat_before, "关菜单的那次 Esc 顺手把身后的对白推进了一段")
	await _press(SettingsManager.ACTION_PAUSE)
	_check(GameManager.ui_overlay_depth == 1, "Esc 再按没有重新打开菜单（深度 %d）" % GameManager.ui_overlay_depth)
	GameManager.close_top_overlay()
	await get_tree().process_frame

	await _exercise_quick_slots()
	await _exercise_settings_changes()


## 主菜单的「结局图鉴」：真的按一次按钮，看九格在不在，再用真的 Esc 关掉这一层。
##
## ui_check 量的是面板自己，这里量的是「菜单按钮 → 面板」那条接线——路径写错、按钮没连上、
## 或者 open_overlay 加载的不是同一个场景，只有走一遍才露出来。按钮用 pressed.emit()，那和
## 鼠标点击最终发出的是同一个信号；Esc 必须走 push_input，因为它测的是覆盖层的输入接管。
func _exercise_main_menu() -> void:
	GameManager.close_all_overlays()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	var menu: Node = null
	for _i in MAX_POLL:
		await get_tree().process_frame
		menu = get_tree().current_scene
		if menu != null and menu.name == "MainMenu":
			break
	if menu == null:
		_fail("点了开始之外的菜单按钮之前，主菜单就没换成 MainMenu")
		return
	_check(menu.get_child_count() > 0, "主菜单是空的")

	var button := menu.get_node_or_null("VBox/GalleryButton") as Button
	if button == null:
		_fail("主菜单没有 VBox/GalleryButton 节点")
		return
	button.pressed.emit()
	await get_tree().process_frame

	var panel := GameManager.top_overlay()
	if panel == null:
		_fail("按「结局图鉴」没有打开任何面板")
		return
	_check(GameManager.ui_overlay_depth == 1, "按「结局图鉴」之后叠了 %d 层，应该是 1" % GameManager.ui_overlay_depth)
	_check(panel.scene_file_path.ends_with("ending_gallery.tscn"),
		"按钮打开的是 %s，不是结局图鉴" % panel.scene_file_path)
	_check(GameManager.is_top_overlay(panel), "图鉴面板不是最顶层")

	var list := panel.get_node_or_null("GalleryPanel/GalleryBox/GalleryList")
	var cells: int = 0 if list == null else list.get_child_count()
	_check(cells == GameManager.endings_data.size(), "图鉴只有 %d 格，结局有 %d 个" % [cells, GameManager.endings_data.size()])
	if list != null and cells > 0:
		var first := list.get_child(0) as Label
		_check(first != null and first.text != "", "图鉴第一格没有文字，玩家看到的是一片空白")

	await _press(SettingsManager.ACTION_PAUSE)
	_check(GameManager.ui_overlay_depth == 0, "Esc 没能关掉图鉴（深度 %d）" % GameManager.ui_overlay_depth)
	_check(get_tree().current_scene == menu, "关掉图鉴把主菜单一起换掉了")

	GameManager.state.meta.scene = "s1_03"
	_check(StateManager.auto_save(), "主菜单读档测试无法创建自动存档")
	menu._refresh_load_state()
	var load_button := menu.get_node("VBox/LoadButton") as Button
	await _click_control(load_button)
	var load_panel := GameManager.top_overlay() as SaveLoadUI
	if load_panel == null or load_panel.mode != "load":
		_fail("主菜单的读取存档没有打开读档模式")
		return
	await _click_control(load_panel.close_button)
	_check(not GameManager.is_overlay_open() and load_button.has_focus(), "存读档返回应关闭面板并归还焦点")
	await _click_control(load_button)
	load_panel = GameManager.top_overlay() as SaveLoadUI
	if load_panel == null:
		_fail("主菜单第二次点击读取存档没有打开面板")
		return
	var autosave := load_panel.row_box.get_child(0).get_child(0) as Button
	await _click_control(autosave)
	_check(await _await_scene("s1_03") != null, "主菜单读取自动存档没有恢复到存档场景")


## 键盘选一次：↑↓ 走焦点、Enter 确认，和主菜单、暂停菜单同一套手感。
##
## 这条只能走真实输入。按钮是代码里 new 出来的，pressed.emit() 那条路证明的是「点了会怎样」，
## 证不了「键盘按得动」——焦点没接上时面板照样能鼠标点，游戏看起来没问题，键盘玩家却卡在
## 第一个选择上动不了。所以这里断言的是焦点位置，以及 Enter 落到了哪一条 history。
##
## 场景不写死：按 id 顺序找第一个真能摆出 2 个以上选项的，数据改了门槛也不用回来改测试。
func _exercise_choice_keyboard() -> void:
	var ids: Array = GameManager.scenes_data.keys()
	ids.sort()
	for entry in ids:
		var sid := String(entry)
		var scene := await _enter(sid)
		if scene == null:
			return
		if not await _advance_to_choices(scene):
			continue
		if not is_instance_valid(scene) or not scene.is_showing_choices:
			continue
		var buttons := _live_buttons(scene)
		if buttons.size() < 2:
			continue
		await _pick_with_keys(sid, scene, buttons)
		return
	_check(false, "没有任何场景摆得出 2 个以上选项，选项键盘导航没法测")


func _pick_with_keys(sid: String, scene: Node, buttons: Array) -> void:
	print("PLAYTEST keyboard %s choices=%d" % [sid, buttons.size()])
	var first := buttons[0] as Control
	var second := buttons[1] as Control
	# 面板一开就该有高亮项：链子接好了但没人 grab_focus，第一次 ↑ 会不知道从哪儿走起。
	_check(first.has_focus(), "%s: 选项面板打开时第一项没有拿到焦点" % sid)

	# 面板开着时 advance 不能把身后的对白推走（SceneController 在这里直接 return）。
	var beat_before: int = scene.beat_index
	await _press(SettingsManager.ACTION_ADVANCE)
	_check(scene.beat_index == beat_before, "%s: 选项面板开着时按 advance，对白被推进了" % sid)
	_check(scene.is_showing_choices, "%s: 按 advance 之后选项面板自己关掉了" % sid)

	await _press("ui_down")
	_check(second.has_focus(), "%s: ui_down 没把焦点移到第二个选项" % sid)
	await _press("ui_up")
	_check(first.has_focus(), "%s: ui_up 没把焦点移回第一个选项" % sid)
	await _press("ui_down")
	if not second.has_focus():
		_check(false, "%s: 第二次 ui_down 没停在第二个选项，Enter 会选错项" % sid)
		return

	var want_text := String((scene.current_choices[1] as Dictionary).get("text", ""))
	var history_before: int = GameManager.state.history.size()
	await _press_key(KEY_ENTER)
	await get_tree().process_frame
	_check(GameManager.state.history.size() == history_before + 1,
		"%s: Enter 之后 history 有 %d 条，应为 %d 条——键盘没有选中任何选项"
		% [sid, GameManager.state.history.size(), history_before + 1])
	if GameManager.state.history.size() > history_before:
		var got_text := String((GameManager.state.history[history_before] as Dictionary).get("choice", ""))
		_check(got_text == want_text,
			"%s: Enter 记下的是「%s」，焦点却在「%s」上" % [sid, got_text, want_text])
	_check(not is_instance_valid(scene) or not scene.is_showing_choices,
		"%s: Enter 之后选项面板还开着" % sid)

	# 空格与 Enter 都是玩家的「下一页」，两者都必须能确认。这里不重新按 ↓，所以它同时证明
	# 面板一打开高亮的就是第一项——键盘玩家什么都不按、直接敲空格，选到的应该是「第一条」。
	var again := await _enter(sid)
	if again == null:
		return
	if not await _advance_to_choices(again):
		return
	var again_buttons := _live_buttons(again)
	if again_buttons.size() < 2 or not (again_buttons[0] as Control).has_focus():
		return
	var want_first := String((again.current_choices[0] as Dictionary).get("text", ""))
	var space_before: int = GameManager.state.history.size()
	await _press_key(KEY_SPACE)
	await get_tree().process_frame
	_check(GameManager.state.history.size() == space_before + 1,
		"%s: 空格没有确认选项（history %d 条）" % [sid, GameManager.state.history.size()])
	if GameManager.state.history.size() > space_before:
		var got_space := String((GameManager.state.history[space_before] as Dictionary).get("choice", ""))
		_check(got_space == want_first,
			"%s: 空格选到的是「%s」，高亮项是「%s」" % [sid, got_space, want_first])


## 快速存/读、槽位存/读、回到上一个选择：状态必须一模一样地回来。
func _exercise_quick_slots() -> void:
	GameManager.state.vars.trust = 33
	_check(StateManager.auto_save(), "快速存档报失败")
	var snapshot := JSON.stringify(GameManager.state.vars)
	GameManager.state.vars.trust = 91
	_check(StateManager.load_auto_save(), "快速读档报失败")
	_check(JSON.stringify(GameManager.state.vars) == snapshot,
		"快速读档恢复成 %s，应为 %s" % [JSON.stringify(GameManager.state.vars), snapshot])

	_check(StateManager.save_game(3), "3 号槽存档失败")
	GameManager.state.vars.trust = 7
	_check(StateManager.load_game(3), "3 号槽读档失败")
	_check(int(GameManager.state.vars.trust) == 33, "3 号槽读回来 trust 是 %d" % int(GameManager.state.vars.trust))
	_check(StateManager.has_save(3), "存过的 3 号槽在列表里读不到")

	# 「回到上一个选择」：快照写在选择出现那一刻，所以基准要在那之后、点选项之前取。
	# 之前拿 _enter 之前的 trust 当基准，而 _enter 里的 restart_run 已经把 trust 清零过，
	# 于是测出来的是「回滚把 trust 改回了 10」——测试自己错了，不是游戏错了。
	var roll := await _enter("s2_03")
	if roll == null:
		return
	if not await _advance_to_choices(roll):
		_fail("s2_03: 推不到选项，回滚测不了")
		return
	var buttons := _live_buttons(roll)
	if buttons.is_empty():
		_fail("s2_03: 没有可点的选择按钮")
		return

	var snap_health: int = int(GameManager.state.vars.health)
	var snap_heart: int = int(GameManager.state.npc.heart)
	(buttons[0] as Button).pressed.emit()
	await get_tree().process_frame
	_check(int(GameManager.state.vars.health) != snap_health or int(GameManager.state.npc.heart) != snap_heart,
		"s2_03 第一个选项点了没改任何数值，回滚测试测不出东西")

	await _press(SettingsManager.ACTION_PAUSE)
	var menu := GameManager.top_overlay()
	if menu == null:
		_fail("回滚之前用 Esc 打不开暂停菜单")
		return
	var rollback := _pause_button(menu, "RollbackButton")
	_check(rollback != null, "暂停菜单里没有「回到上一个选择」按钮")
	if rollback == null:
		return
	rollback.pressed.emit()
	for _i in 4:
		await get_tree().process_frame
	_check(int(GameManager.state.vars.health) == snap_health,
		"回滚后健康是 %d，应回到 %d" % [int(GameManager.state.vars.health), snap_health])
	_check(int(GameManager.state.npc.heart) == snap_heart,
		"回滚后心软是 %d，应回到 %d" % [int(GameManager.state.npc.heart), snap_heart])
	var back := await _await_scene("s2_03")
	_check(back != null, "回滚之后没有回到做决定的那条场景 s2_03")


## 按节点名取暂停菜单里的按钮：走真实 UI 而不是直接调 StateManager，
## 这样按钮没接上、名字写错都会在这里暴露。
func _pause_button(menu: Control, node_name: String) -> Button:
	var rows := menu.get_node_or_null("VBox")
	if rows == null:
		return null
	for child in rows.get_children():
		if String((child as Node).name) == node_name:
			return child as Button
	return null


## 游玩途中改设置：字号、语言、打字机、音量、帧率、缩放都必须立即生效且不报错。
func _exercise_settings_changes() -> void:
	var scene := get_tree().current_scene
	if scene == null or scene.get("scene_id") == null:
		_fail("改设置之前不在场景里，测不了实时生效")
		return

	for step in SettingsManager.FONT_STEPS:
		SettingsManager.set_value("font_size", step)
		await get_tree().process_frame
		var label := scene.get_node_or_null("DialoguePanel/SpeakerName") as Label
		_check(label != null and label.get_theme_font_size("font_size") == SettingsManager.font_px("speaker"),
			"字号 %s 没有作用到 SpeakerName" % step)
	SettingsManager.set_value("font_size", "normal")

	for lc in SettingsManager.LANGUAGES:
		SettingsManager.set_value("language", lc)
		await get_tree().process_frame
		_check(SettingsManager.locale() == lc, "语言没有切成 %s" % lc)
		_check(TranslationServer.get_locale() == lc, "引擎 locale 停在 %s" % TranslationServer.get_locale())
		_check(scene.get_node_or_null("DayTimeLabel") != null, "%s：天数行消失了" % lc)
	SettingsManager.set_value("language", "zh")

	for step in SettingsManager.TYPEWRITER_STEPS:
		SettingsManager.set_value("typewriter", step)
		var delay := SettingsManager.typewriter_delay()
		_check(delay > 0.0, "%s 打字机延迟是 %f，为 0 的话 Tween 会立刻结束" % [step, delay])
	_check(SettingsManager.typewriter_delay() < SettingsManager.TYPEWRITER_DELAY["slow"] * 0.2,
		"最后一档 %s 不比 slow 快" % SettingsManager.TYPEWRITER_STEPS.back())
	SettingsManager.set_value("typewriter", "normal")

	var master := AudioServer.get_bus_index("Master")
	SettingsManager.set_value("master_volume", 100)
	_check(absf(AudioServer.get_bus_volume_db(master)) < 0.1,
		"100%% 音量是 %.1f dB，应为 0 dB" % AudioServer.get_bus_volume_db(master))
	SettingsManager.set_value("master_volume", 0)
	_check(AudioServer.get_bus_volume_db(master) < -60.0,
		"0%% 音量是 %.1f dB，应为静音" % AudioServer.get_bus_volume_db(master))
	SettingsManager.set_value("master_volume", 80)
	for bus in ["BGM", "SFX"]:
		var index := AudioServer.get_bus_index(bus)
		_check(index >= 0, "音频总线 %s 不存在" % bus)
		SettingsManager.set_value("%s_volume" % String(bus).to_lower(), 40)
		_check(absf(AudioServer.get_bus_volume_db(index) - linear_to_db(0.4)) < 0.1,
			"%s 40%% 不是 linear_to_db(0.4)" % bus)

	# 帧率上限直接落在 Engine 上；缩放重设画布策略。headless 没有真窗口，窗口尺寸跟随只能在
	# 真实窗口里验（devlog 的手测清单）。
	for cap in SettingsManager.FPS_CAPS:
		SettingsManager.set_value("fps_cap", cap)
		_check(int(Engine.max_fps) == int(cap), "帧率上限 %d 之后 Engine.max_fps 是 %d" % [cap, Engine.max_fps])
	SettingsManager.set_value("fps_cap", 0)

	var win := get_tree().root
	for step in ["fit", "int", "2", "3"]:
		SettingsManager.set_value("scale_step", step)
		_check(win.content_scale_size == GameManager.BASE_VIEWPORT,
			"缩放 %s 之后 content_scale_size 是 %s" % [step, str(win.content_scale_size)])
		_check(win.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT
			and win.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP,
			"缩放 %s 之后 content scale 策略被改写了" % step)
		# 自适应必须是分数倍，否则任意窗口尺寸根本贴不上去；整数倍档才要求整像素。
		var want_stretch := SettingsManager.STRETCH_FRACTIONAL
		if step != "fit":
			want_stretch = SettingsManager.STRETCH_INTEGER
		_check(int(win.get("content_scale_stretch")) == want_stretch,
			"缩放 %s 之后 content_scale_stretch 是 %d，应为 %d"
			% [step, int(win.get("content_scale_stretch")), want_stretch])
	SettingsManager.set_value("scale_step", SettingsManager.DEFAULTS.scale_step)
	SettingsManager.set_value("fullscreen", true)
	SettingsManager.set_value("fullscreen", false)
	_check(true, "fullscreen 切换在 headless 下没有报错")


# --------------------------------------------------------------------- playthroughs

## 三条路线：永远选第一个 / 永远选最后一个 / 按步数轮转。每条都必须走到结局画面。
func _playthroughs() -> void:
	for policy in ["first", "last", "rotate"]:
		var reached := await _playthrough(policy)
		_check(reached != "", "%s 通关路线没有走到任何结局" % policy)
		print("PLAYTEST %s -> ending '%s'" % [policy, reached])


func _playthrough(policy: String, route: Array = []) -> String:
	GameManager.restart_run()
	var route_index := 0
	for step in MAX_STEPS:
		var scene := get_tree().current_scene
		if scene == null:
			await get_tree().process_frame
			continue
		if scene.get("ending_id") != null:
			_check_ending_audio(String(scene.ending_id))
			if route_index != route.size():
				_fail("%s: 路线还有未执行的选项" % policy)
				return ""
			return String(scene.ending_id)
		if scene.get("scene_id") == null:
			return ""
		if not await _advance_to_choices(scene):
			return ""
		if not is_instance_valid(scene):
			continue
		var buttons := _live_buttons(scene)
		if buttons.is_empty():
			await _press(SettingsManager.ACTION_ADVANCE)
			continue
		var index := 0
		if not route.is_empty():
			if route_index >= route.size() or route[route_index].scene != scene.scene_id:
				_fail("%s: 路线的第 %d 步与当前场景 %s 不符" % [policy, route_index + 1, scene.scene_id])
				return ""
			index = int(route[route_index].choice)
			if index < 0 or index >= buttons.size():
				_fail("%s: %s 选项 %d 实际不可选" % [policy, scene.scene_id, index])
				return ""
			route_index += 1
		elif policy == "last":
			index = buttons.size() - 1
		elif policy == "rotate":
			index = step % buttons.size()
		(buttons[index] as Button).pressed.emit()
		await get_tree().process_frame
	return ""


## python3 tools/reachability.py --routes /tmp/xiaobai-routes.json
## Godot --headless --path . res://tools/playtest.tscn -- /tmp/xiaobai-routes.json
func _play_witness_routes() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		return
	var routes: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not routes is Dictionary or routes.is_empty():
		_fail("可达性路线文件无法读取: %s" % args[0])
		return
	for ending in routes:
		var reached := await _playthrough(String(ending), routes[ending])
		_check(reached == ending, "路线 %s 最终进了 %s" % [ending, reached])
		print("PLAYTEST witness %s -> '%s'" % [ending, reached])


func _exercise_ending_menu() -> void:
	var ending := get_tree().current_scene as EndingSceneController
	if ending == null:
		_fail("完成路线后没有结局卡")
		return
	var id := ending.ending_id
	GameManager.state.ending_gallery.clear()
	StateManager.restore_ending_gallery()
	_check(id in GameManager.state.ending_gallery, "清空内存后应能从磁盘恢复已解锁的结局")
	await _press_key(KEY_RIGHT)
	_check(ending.menu_btn.has_focus(), "结局卡应可用方向键选中返回主界面")
	await _press_key(KEY_ENTER)
	await get_tree().process_frame
	_check(get_tree().current_scene is MainMenuUI, "结局卡应能直接返回主界面")


# --------------------------------------------------------------------- endings

func _check_ending_audio(ending_id: String) -> void:
	var want := ""
	for entry in GameManager.endings_data:
		if String((entry as Dictionary).get("id", "")) == ending_id:
			want = String((entry as Dictionary).get("bgm", ""))
			break
	_check(want != "", "结局 '%s' 没有 bgm" % ending_id)
	_check(AudioManager.current_bgm == want,
		"结局 '%s': BGM 是 '%s'，数据要求 '%s'" % [ending_id, AudioManager.current_bgm, want])
	_check(AudioManager.current_amb == "", "结局画面还留着环境声 '%s'" % AudioManager.current_amb)


## 每个结局用自己的条件喂一次判定：要么正好命中，要么被更高优先级的结局抢先。
## 顺带确认终幕路由：结局定了之后，必须先被送到该结局的终幕。
func _sweep_endings() -> void:
	var sorted_endings: Array = GameManager.endings_data.duplicate()
	sorted_endings.sort_custom(func(a, b): return int((a as Dictionary).get("priority", 0)) > int((b as Dictionary).get("priority", 0)))

	for ending_entry in sorted_endings:
		var ending: Dictionary = ending_entry
		var want := String(ending.get("id", ""))
		GameManager.reset_state()
		var conditions: Dictionary = ending.get("conditions", {})
		var required: Array = conditions.get("flags_required", [])
		var forbidden: Array = conditions.get("flags_forbidden", [])
		for flag in required:
			_check(not String(flag) in forbidden, "结局 '%s' 同时要求又排除 '%s'，永远不可能满足" % [want, flag])
			GameManager.state.flags.append(String(flag))
		for key in (conditions.get("vars", {}) as Dictionary):
			var value := _probe_value(String((conditions["vars"] as Dictionary)[key]))
			if String(key) == "heart":
				GameManager.state.npc["heart"] = value
			else:
				GameManager.state.vars[String(key)] = value

		var got := EndingJudge.judge(GameManager.state, GameManager.endings_data)
		if got == want:
			_checks += 1
		else:
			var got_priority := 0
			for other in sorted_endings:
				if String((other as Dictionary).get("id", "")) == got:
					got_priority = int((other as Dictionary).get("priority", 0))
			_check(got_priority > int(ending.get("priority", 0)),
				"结局 '%s' 被更低优先级的 '%s' 抢先" % [want, got])

		var epilogue := String(ending.get("epilogue", ""))
		if epilogue == "":
			continue
		_check(GameManager.epilogue_scene("s6_04") == epilogue,
			"结局 '%s' 的终幕路由给了 '%s'，应为 %s" % [want, GameManager.epilogue_scene("s6_04"), epilogue])


## ">=60" / "==0" 这类条件串，取一个刚好满足的值。
func _probe_value(condition: String) -> int:
	if condition.begins_with("=="):
		return int(condition.trim_prefix("=="))
	if condition.begins_with("<"):
		return maxi(0, int(condition.trim_prefix("<=").trim_prefix("<")) - 1)
	return int(condition.trim_prefix(">=").trim_prefix(">")) + 1


# --------------------------------------------------------------------- reporting

## 试玩会覆盖自动存档、快照、设置和 1-5 号槽，先备份再还原，免得跑一次测试就丢了进度或偏好。
func _protect_player_files() -> void:
	_protected = PROTECTED.duplicate()
	_protected.append(SettingsManager.SETTINGS_PATH)
	for slot in range(1, StateManager.MAX_SAVE_SLOTS + 1):
		_protected.append("user://save_slot_%d.json" % slot)
	for path in _protected:
		if FileAccess.file_exists(String(path)):
			var file := FileAccess.open(String(path), FileAccess.READ)
			if file != null:
				_backups[String(path)] = file.get_as_text()
				file.close()


func _restore_player_files() -> void:
	for path in _backups:
		var file := FileAccess.open(String(path), FileAccess.WRITE)
		if file != null:
			file.store_string(String(_backups[path]))
			file.close()
	for path in _protected:
		if not _backups.has(String(path)) and FileAccess.file_exists(String(path)):
			DirAccess.remove_absolute(String(path))


## 诊断用：阶段之间残留的 Node 实例数。退出时若还挂着几百个 Label/ProgressBar，
## 这行能直接指出是哪一阶段没把它们释放掉。
func _flush() -> void:
	for _i in 3:
		await get_tree().process_frame


func _alive_nodes() -> String:
	return "nodes=%d objects=%d" % [
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_COUNT))]


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _fail(message: String) -> void:
	_checks += 1
	_failures.append(message)


func _report() -> void:
	GameManager.reset_state()
	SettingsManager.reset_to_defaults()
	# 还原放在最后：reset_to_defaults 会把默认值写回磁盘，先还原就被它盖掉了。
	_restore_player_files()
	print("PLAYTEST checks=%d scenes=%d failures=%d" % [_checks, GameManager.scenes_data.size(), _failures.size()])
	for line in _failures.slice(0, 40):
		print("FAIL  " + String(line))
	print("RESULT  " + ("PASS" if _failures.is_empty() else "FAIL"))
	await _teardown()
	get_tree().quit(0 if _failures.is_empty() else 1)


## 退出前把还挂在树上的场景和面板真的释放掉。直接 quit 会留下一屏 RID / ObjectDB 泄漏
## 报告，把真正值得看的 SCRIPT ERROR 淹死在噪音里。
func _teardown() -> void:
	GameManager.close_all_overlays()
	var scene := get_tree().current_scene
	if scene != null:
		scene.free()
	await _flush()
	var grown := int(Performance.get_monitor(Performance.OBJECT_COUNT)) - _baseline_objects
	_check(grown <= MAX_OBJECT_GROWTH,
		"跑完全部流程后 ObjectDB 比开局多 %d 个对象（上限 %d），有实例没被释放" % [grown, MAX_OBJECT_GROWTH])
	print("PLAYTEST after teardown %s growth=%d" % [_alive_nodes(), grown])
