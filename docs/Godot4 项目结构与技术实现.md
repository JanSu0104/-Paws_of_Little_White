# Godot 4 项目结构与技术实现

> 版本：v1.0（技术选型阶段的**设计稿**）
> 引擎：Godot 4.x
> 脚本：GDScript
> 数据：JSON

> **这份文档写于 v04 技术选型阶段，是「打算怎么做」，不是「现在长什么样」。**
> 当前实现以 [AGENTS.md](../AGENTS.md) 为准；本文与实现的差异集中在文末
> [「实现差异」](#九实现差异v161-校订)，改代码时请同步那张表，不要让两边各说各话。

---

## 一、项目文件夹结构

```
小白流浪猫生存物语/
├── project.godot                    # Godot 项目配置
├── default_env.tres                 # 默认环境资源（4.x 已不需要，实际项目里没有）
├── assets/icons/icon_128.png        # 项目图标（v1.6 起用小白，由 tools/make_icon.gd 生成）
│
├── scenes/                          # 场景文件（.tscn）
│   ├── Main.tscn                    # 主场景（游戏入口）
│   ├── StartScreen.tscn             # 开始界面
│   ├── GameScene.tscn               # 游戏主场景（场景播放器）
│   ├── EndingScreen.tscn            # 结局界面
│   ├── TransitionCard.tscn          # 转换卡（画面切换）
│   └── components/                  # 可复用组件
│       ├── DialogueBox.tscn         # 对话框组件
│       ├── ChoicePanel.tscn         # 选择点面板
│       ├── VarsDisplay.tscn         # 变量显示组件
│       └── SceneBackground.tscn     # 场景背景组件
│
├── scripts/                         # GDScript 脚本
│   ├── core/                        # 核心系统
│   │   ├── GameManager.gd           # 游戏管理器（单例）
│   │   ├── StateManager.gd          # 状态管理器（存档/读档）
│   │   ├── ScenePlayer.gd           # 场景播放器
│   │   ├── EndingJudge.gd           # 结局判定器
│   │   └── EventBus.gd              # 事件总线（信号管理）— 设计稿，v1.3 已删除，见「实现差异」对照表
│   │
│   ├── data/                        # 数据加载
│   │   ├── DataLoader.gd            # JSON 数据加载器
│   │   ├── SceneData.gd             # 场景数据结构
│   │   └── EndingData.gd            # 结局数据结构
│   │
│   ├── ui/                          # UI 控制
│   │   ├── StartScreenController.gd
│   │   ├── GameSceneController.gd
│   │   ├── EndingScreenController.gd
│   │   ├── DialogueBoxController.gd
│   │   └── ChoicePanelController.gd
│   │
│   └── utils/                       # 工具类
│       ├── TypewriterEffect.gd      # 打字机效果
│       ├── PixelScaler.gd           # 像素缩放工具
│       └── ColorPalette.gd          # 色板管理
│
├── data/                            # JSON 数据文件
│   ├── scenes/                      # 场景数据（按幕分文件夹）
│   │   ├── act1/
│   │   │   ├── s1_01.json
│   │   │   ├── s1_02.json
│   │   │   ├── s1_03.json
│   │   │   └── s1_04.json
│   │   ├── act2/
│   │   ├── act3/
│   │   ├── act4/
│   │   ├── act5/
│   │   ├── act6/
│   │   └── act7/
│   │
│   ├── endings.json                 # 结局判定表
│   ├── variables.json               # 变量配置表
│   ├── flags.json                   # 标记定义表
│   └── heart_thresholds.json        # 心软阈值配置
│
├── assets/                          # 美术资源
│   ├── sprites/                     # 精灵图
│   │   ├── cat/                     # 小白 sprite
│   │   │   ├── idle.png
│   │   │   ├── walk.png
│   │   │   ├── sleep.png
│   │   │   ├── eat.png
│   │   │   ├── shiver.png
│   │   │   └── hurt.png
│   │   ├── human/                   # 窗后的人 sprite
│   │   │   ├── back.png
│   │   │   ├── side.png
│   │   │   └── crouch.png
│   │   ├── npcs/                    # NPC sprite
│   │   │   ├── granny.png
│   │   │   ├── clerk.png
│   │   │   └── cat_group.png
│   │   └── environment/             # 环境 sprite
│   │       ├── dog.png
│   │       ├── truck.png
│   │       └── umbrella.png
│   │
│   ├── backgrounds/                 # 场景背景
│   │   ├── alley_dusk.png           # 后巷·傍晚
│   │   ├── alley_night.png          # 后巷·夜
│   │   ├── entrance_day.png         # 巷口·白天
│   │   ├── entrance_night.png       # 巷口·夜
│   │   ├── park_day.png             # 公园·白天
│   │   ├── park_night.png           # 公园·夜
│   │   ├── building_day.png         # 居民楼·白天
│   │   ├── building_night.png       # 居民楼·夜
│   │   ├── store_day.png            # 便利店·白天
│   │   └── store_night.png          # 便利店·夜
│   │
│   ├── ui/                          # UI 元素
│   │   ├── dialogue_box.png         # 对话框边框
│   │   ├── choice_button.png        # 选项按钮
│   │   ├── paw_icon.png             # 爪印图标
│   │   ├── camera_icon.png          # 镜头图标
│   │   └── var_icons/               # 变量图标
│   │       ├── stamina.png
│   │       ├── health.png
│   │       ├── trust.png
│   │       ├── wild.png
│   │       └── heart.png
│   │
│   ├── cg/                          # 结局 CG（160×90 逻辑像素）
│   │   ├── ending_adopted.png
│   │   ├── ending_granny.png
│   │   ├── ending_rescue.png
│   │   ├── ending_missed.png
│   │   ├── ending_street.png
│   │   ├── ending_cat_leader.png
│   │   ├── ending_traveler.png
│   │   └── ending_survivor.png
│   │
│   └── fonts/                       # 字体
│       ├── fusion_pixel_12px_zh_hans.woff2  # v1.8 已接入：缝合像素字体 12px 简体中文版（SIL OFL 1.1）
│       └── licenses/                # Fusion Pixel / Ark Pixel / Cubic 11 / Galmuri 四份授权
│
├── audio/                           # 音频资源
│   ├── bgm/                         # 背景音乐
│   │   ├── theme_cat.ogg            # 猫主题（暖）
│   │   ├── theme_human.ogg          # 人主题（冷）
│   │   ├── ending_adopted.ogg
│   │   ├── ending_granny.ogg
│   │   ├── ending_rescue.ogg
│   │   ├── ending_missed.ogg
│   │   ├── ending_street.ogg
│   │   ├── ending_cat_leader.ogg
│   │   ├── ending_traveler.ogg
│   │   └── ending_survivor.ogg
│   │
│   ├── sfx/                         # 音效
│   │   ├── typewriter.ogg           # 打字机滴答
│   │   ├── choice_hover.ogg         # 选项悬停
│   │   ├── choice_confirm.ogg       # 抉择确认
│   │   ├── transition.ogg           # 视角切换
│   │   ├── rain.ogg                 # 雨声
│   │   ├── wind.ogg                 # 风声
│   │   ├── traffic.ogg              # 车流
│   │   ├── cat_meow.ogg             # 猫叫（近）
│   │   ├── cat_meow_far.ogg         # 猫叫（远）
│   │   └── store_bell.ogg           # 便利店门铃
│   │
│   └── voice/                       # 语音（可选）
│       └── ...
│
├── shaders/                         # Shader 程序
│   ├── palette_swap.shader          # 色板置换 shader（昼夜）
│   ├── crt_scanline.shader          # CRT 扫描线（可选滤镜）
│   └── pixel_perfect.shader         # 像素完美缩放
│
├── resources/                       # Godot 资源（.tres）
│   ├── color_palettes/              # 色板资源
│   │   ├── day_palette.tres
│   │   ├── night_palette.tres
│   │   ├── dusk_palette.tres
│   │   └── dawn_palette.tres
│   │
│   └── themes/                      # UI 主题
│       ├── cat_theme.tres           # 猫场景 UI 主题（暖色）
│       └── echo_theme.tres          # 回照画面 UI 主题（冷色）
│
└── docs/                            # 文档（本目录）
    ├── 游戏档案.md
    ├── 剧情脚本.md
    ├── 世界观与剧情大纲.md
    ├── 分支叙事与游戏状态设计.md
    └── Godot4 项目结构与技术实现.md（本文件）
```

---

## 二、核心 GDScript 实现

### 2.1 GameManager.gd（游戏管理器 · 单例）

```gdscript
# scripts/core/GameManager.gd
extends Node

# 单例自动加载（Project Settings → AutoLoad → 添加 GameManager.gd）

signal game_started
signal scene_changed(scene_id: String)
signal ending_reached(ending_id: String)
signal health_zero

# 游戏状态
var state: Dictionary = {
	"meta": {
		"version": "2.1",
		"act": 1,
		"scene": "s1_01",
		"cam": "cat",
		"day": 1,
		"timestamp": 0
	},
	"vars": {
		"stamina": 70,
		"health": 100,
		"trust": 10,
		"wild": 30
	},
	"npc": {
		"heart": 0
	},
	"flags": [],
	"history": [],
	"ending_gallery": []
}

# 场景数据缓存
var scenes_data: Dictionary = {}
var endings_data: Array = []

func _ready():
	load_all_data()
	reset_state()

func reset_state():
	state.meta.act = 1
	state.meta.scene = "s1_01"
	state.meta.cam = "cat"
	state.meta.day = 1
	state.meta.timestamp = 0
	
	state.vars.stamina = 70
	state.vars.health = 100
	state.vars.trust = 10
	state.vars.wild = 30
	
	state.npc.heart = 0
	state.flags.clear()
	state.history.clear()

func load_all_data():
	var loader = DataLoader.new()
	scenes_data = loader.load_scenes()
	endings_data = loader.load_endings()

func apply_choice_effects(effects: Dictionary):
	# 应用变量变化
	if effects.has("vars"):
		for key in effects.vars:
			if state.vars.has(key):
				state.vars[key] = clamp(
					state.vars[key] + effects.vars[key],
					0, 100
				)
	
	# 应用 NPC 数值变化
	if effects.has("npc"):
		for key in effects.npc:
			if state.npc.has(key):
				state.npc[key] = clamp(
					state.npc[key] + effects.npc[key],
					0, 100
				)
	
	# 添加标记
	if effects.has("flags_add"):
		for flag in effects.flags_add:
			if not flag in state.flags:
				state.flags.append(flag)
	
	# 移除标记
	if effects.has("flags_remove"):
		for flag in effects.flags_remove:
			if flag in state.flags:
				state.flags.erase(flag)
	
	# 检查即时触发
	check_immediate_triggers()

func check_immediate_triggers():
	# 健康归零 → 强制死亡结局
	if state.vars.health <= 0:
		health_zero.emit()
		ending_reached.emit("death")
	
	# 体力<30 → 虚弱状态（由 UI 层处理选项锁定）
	# 信任<60 → 锁定 trust_granny 线（由场景解锁逻辑处理）

func get_scene_data(scene_id: String) -> Dictionary:
	if scenes_data.has(scene_id):
		return scenes_data[scene_id]
	return {}

# ↓ 设计稿写法。实现里没有场景级 unlock 字段，门槛挂在「选择」上：
#   choices[i].condition = "flags.opened_window && vars.trust >= 60"
#   由 SceneController._check_variant_condition() 求值，不成立就整条不显示。
#   场景级可见性走 variants[name].condition（额外节拍），语义不同。
func check_scene_unlock(scene_data: Dictionary) -> bool:
	if not scene_data.has("unlock"):
		return true
	
	var unlock = scene_data.unlock
	
	# 检查标记
	if unlock.has("flags"):
		for flag in unlock.flags:
			if not flag in state.flags:
				return false
	
	# 检查变量
	if unlock.has("vars"):
		for key in unlock.vars:
			var condition = unlock.vars[key]
			if not check_variable_condition(key, condition):
				return false
	
	# 检查心软
	if unlock.has("心软"):
		var condition = unlock["心软"]
		if not check_heart_condition(condition):
			return false
	
	return true

func check_variable_condition(var_name: String, condition: String) -> bool:
	var value = state.vars.get(var_name, 0)
	return evaluate_condition(value, condition)

func check_heart_condition(condition: String) -> bool:
	var value = state.npc.heart
	return evaluate_condition(value, condition)

func evaluate_condition(value: int, condition: String) -> bool:
	# 解析条件字符串，如 ">=60", "<30", "==0"
	if condition.begins_with(">="):
		return value >= condition.substr(2).to_int()
	elif condition.begins_with("<="):
		return value <= condition.substr(2).to_int()
	elif condition.begins_with(">"):
		return value > condition.substr(1).to_int()
	elif condition.begins_with("<"):
		return value < condition.substr(1).to_int()
	elif condition.begins_with("=="):
		return value == condition.substr(2).to_int()
	elif condition.begins_with("!="):
		return value != condition.substr(2).to_int()
	return false

func record_history(scene_id: String, choice: String, effects: Dictionary):
	var entry = {
		"scene": scene_id,
		"choice": choice,
		"effects": effects,
		"flags_added": effects.get("flags_add", []),
		"timestamp": state.meta.timestamp
	}
	state.history.append(entry)
	state.meta.timestamp += 1

func determine_ending() -> String:
	# 实现里 EndingJudge 全是 static，不需要 new()：
	#   EndingJudge.judge(GameManager.state, DataLoader.load_endings())
	# 且判定顺序是先 is_dead()（health<=0 或 stamina<=0 短路）再按 priority 取第一个满足者。
	return EndingJudge.judge(state, endings_data)
```

---

### 2.2 StateManager.gd（状态管理器 · 存档系统）

```gdscript
# scripts/core/StateManager.gd
extends Node

const MAX_SAVE_SLOTS = 5
const SAVE_PREFIX = "user://save_slot_"
const AUTO_SAVE_PATH = "user://auto_save.json"
const CHOICE_SNAPSHOT_PATH = "user://choice_snapshot.json"

func save_game(slot: int) -> bool:
	if slot < 1 or slot > MAX_SAVE_SLOTS:
		return false
	
	var save_data = {
		"version": GameManager.state.meta.version,
		"timestamp": Time.get_datetime_string_from_system(),
		"state": GameManager.state.duplicate(true)
	}
	
	var file = FileAccess.open(SAVE_PREFIX + str(slot) + ".json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data, "\t"))
		file.close()
		return true
	return false

func load_game(slot: int) -> bool:
	if slot < 1 or slot > MAX_SAVE_SLOTS:
		return false
	
	var file_path = SAVE_PREFIX + str(slot) + ".json"
	if not FileAccess.file_exists(file_path):
		return false
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file:
		var json = JSON.new()
		var error = json.parse(file.get_as_text())
		file.close()
		
		if error == OK:
			GameManager.state = json.data.state.duplicate(true)
			return true
	return false

func auto_save():
	var save_data = {
		"version": GameManager.state.meta.version,
		"timestamp": Time.get_datetime_string_from_system(),
		"state": GameManager.state.duplicate(true)
	}
	
	var file = FileAccess.open(AUTO_SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data, "\t"))
		file.close()

func load_auto_save() -> bool:
	if not FileAccess.file_exists(AUTO_SAVE_PATH):
		return false
	
	var file = FileAccess.open(AUTO_SAVE_PATH, FileAccess.READ)
	if file:
		var json = JSON.new()
		var error = json.parse(file.get_as_text())
		file.close()
		
		if error == OK:
			GameManager.state = json.data.state.duplicate(true)
			return true
	return false

func snapshot_before_choice():
	var file = FileAccess.open(CHOICE_SNAPSHOT_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(GameManager.state, "\t"))
		file.close()

func rollback_to_last_choice() -> bool:
	if not FileAccess.file_exists(CHOICE_SNAPSHOT_PATH):
		return false
	
	var file = FileAccess.open(CHOICE_SNAPSHOT_PATH, FileAccess.READ)
	if file:
		var json = JSON.new()
		var error = json.parse(file.get_as_text())
		file.close()
		
		if error == OK:
			GameManager.state = json.data.duplicate(true)
			return true
	return false

func has_save(slot: int) -> bool:
	return FileAccess.file_exists(SAVE_PREFIX + str(slot) + ".json")

func get_save_timestamp(slot: int) -> String:
	var file_path = SAVE_PREFIX + str(slot) + ".json"
	if not FileAccess.file_exists(file_path):
		return ""
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file:
		var json = JSON.new()
		var error = json.parse(file.get_as_text())
		file.close()
		
		if error == OK:
			return json.data.get("timestamp", "")
	return ""
```

---

### 2.3 DataLoader.gd（JSON 数据加载器）

```gdscript
# scripts/data/DataLoader.gd
extends RefCounted

func load_scenes() -> Dictionary:
	var scenes = {}
	var acts = ["act1", "act2", "act3", "act4", "act5", "act6", "act7"]
	
	for act in acts:
		var dir_path = "res://data/scenes/" + act + "/"
		var dir = DirAccess.open(dir_path)
		
		if dir:
			dir.list_dir_begin()
			var file_name = dir.get_next()
			
			while file_name != "":
				if file_name.ends_with(".json"):
					var file_path = dir_path + file_name
					var scene_data = load_json(file_path)
					if scene_data:
						scenes[scene_data.id] = scene_data
				file_name = dir.get_next()
	
	return scenes

func load_endings() -> Array:
	var file_path = "res://data/endings.json"
	var data = load_json(file_path)
	
	if data and data.has("endings"):
		return data.endings
	return []

func load_json(file_path: String) -> Variant:
	if not FileAccess.file_exists(file_path):
		push_warning("File not found: " + file_path)
		return null
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file:
		var json = JSON.new()
		var error = json.parse(file.get_as_text())
		file.close()
		
		if error == OK:
			return json.data
		else:
			push_error("JSON parse error: " + file_path)
	return null
```

---

### 2.4 EndingJudge.gd（结局判定器）

```gdscript
# scripts/core/EndingJudge.gd
extends RefCounted

func judge(state: Dictionary, endings_data: Array) -> String:
	# 强制结局（最高优先级）
	if state.vars.health <= 0:
		return "death"
	
	# 按优先级排序
	var sorted_endings = endings_data.duplicate()
	sorted_endings.sort_custom(Callable(self, "_sort_by_priority"))
	
	# 自上而下匹配
	for ending in sorted_endings:
		if check_ending_condition(ending, state):
			return ending.id
	
	# 兜底
	return "survivor"

func _sort_by_priority(a: Dictionary, b: Dictionary) -> bool:
	return a.get("priority", 0) > b.get("priority", 0)

func check_ending_condition(ending: Dictionary, state: Dictionary) -> bool:
	var conditions = ending.get("conditions", {})
	
	# 检查标记
	if conditions.has("flags_required"):
		for flag in conditions.flags_required:
			if not flag in state.flags:
				return false
	
	if conditions.has("flags_forbidden"):
		for flag in conditions.flags_forbidden:
			if flag in state.flags:
				return false
	
	# 检查变量
	if conditions.has("vars"):
		for key in conditions.vars:
			var condition = conditions.vars[key]
			var value = state.vars.get(key, 0)
			if not evaluate_condition(value, condition):
				return false
	
	# 检查心软
	if conditions.has("heart"):
		var condition = conditions.heart
		var value = state.npc.heart
		if not evaluate_condition(value, condition):
			return false
	
	return true

func evaluate_condition(value: int, condition: String) -> bool:
	if condition.begins_with(">="):
		return value >= condition.substr(2).to_int()
	elif condition.begins_with("<="):
		return value <= condition.substr(2).to_int()
	elif condition.begins_with(">"):
		return value > condition.substr(1).to_int()
	elif condition.begins_with("<"):
		return value < condition.substr(1).to_int()
	elif condition.begins_with("=="):
		return value == condition.substr(2).to_int()
	elif condition.begins_with("!="):
		return value != condition.substr(2).to_int()
	return false
```

---

## 三、JSON 数据格式示例

### 3.1 场景数据（s1_01.json）

```json
{
  "id": "s1_01",
  "act": 1,
  "cam": "cat",
  "day": 1,
  "time": "傍晚",
  "bg": "entrance_dusk",
  "visual": "📦",
  "speaker": "小白",
  "beats": [
    "（纸箱内部，昏暗）",
    "汽车的声音远去了。",
    "纸箱被放在地上。很大，很空。",
    "它探出头——城市很大，它很小。"
  ],
  "choices": [
    {
      "text": "探出头",
      "hint": "野性−5，心软 +10（被窗后的人看见）",
      "effects": {
        "vars": {"wild": -5},
        "npc": {"heart": 10},
        "flags_add": ["peeked"]
      },
      "next": "s1_02"
    },
    {
      "text": "缩回箱底",
      "hint": "野性 +5",
      "effects": {
        "vars": {"wild": 5}
      },
      "next": "s1_02"
    }
  ]
}
```

### 3.2 回照画面数据（s1_02.json）

```json
{
  "id": "s1_02",
  "act": 1,
  "cam": "echo",
  "day": 1,
  "time": "傍晚",
  "bg": "building_night",
  "visual": "🪟",
  "speaker": "回照",
  "beats": [
    "（窗框构图，画面四边留暗角）",
    "楼上的窗后，有个人恰好看到了这一幕。"
  ],
  "variants": [
    {
      "condition": {"flags": ["peeked"]},
      "text": [
        "他的手搭在窗帘上，停了一会儿。",
        "窗帘没有拉严，留了一条缝。"
      ]
    },
    {
      "condition": {"flags_not": ["peeked"]},
      "text": [
        "他皱了皱眉。",
        "窗帘拉上了。"
      ]
    }
  ],
  "next": "s1_03"
}
```

### 3.3 结局判定表（endings.json）

```json
{
  "endings": [
    {
      "id": "adopted",
      "priority": 100,
      "title": "温暖的归宿",
      "conditions": {
        "flags_required": ["opened_window", "trust_human"]
      },
      "cat_text": "窗里很暖。它第一次在一个不用听风声的地方睡着。",
      "echo_text": "窗帘永远留着一角。碗买了，名字起了。城市很大，但这扇窗认得它。"
    },
    {
      "id": "granny_home",
      "priority": 90,
      "title": "奶奶的窗",
      "conditions": {
        "flags_required": ["granny_adopted"]
      },
      "cat_text": "老奶奶的手还是抖，但掌心很稳。它有了名字，叫「小白」——她起的，和你想的一样。",
      "echo_text": "你后来在公园见过它一次，胖了。你忽然明白，善意不止你一种形状。"
    },
    {
      "id": "rescue",
      "priority": 80,
      "title": "救助站的春天",
      "conditions": {
        "flags_required": ["called_help"]
      },
      "cat_text": "笼子不冷，有人按时放粮。它不知道要去哪，但第一次不用自己找下一顿。",
      "echo_text": "你打了那个电话，然后在楼下等到车来。你没能给它一个家，但你给了它一个机会。"
    },
    {
      "id": "missed_window",
      "priority": 70,
      "title": "错过的窗",
      "conditions": {
        "flags_required": ["opened_window", "missed"]
      },
      "cat_text": "窗里的暖意闻到了。它在窗下叫了一声，还是走了——不是不想要，是还不敢。",
      "echo_text": "窗开了一夜。清晨你关上它，告诉自己：也许明天。你们都在等对方先勇敢。"
    },
    {
      "id": "street_bond",
      "priority": 60,
      "title": "街头的默契",
      "conditions": {
        "flags_required": ["fed", "street_spirit"],
        "flags_forbidden": ["opened_window"]
      },
      "cat_text": "它没有家，但每晚八点，巷口有一小把粮。它从不让人摸，但会等人走远再吃。",
      "echo_text": "你们谁也没靠近谁。下雨天你会多放一把，它会在你窗下的空调外机上睡。这算什么呢？算两个自由的灵魂，打了个照面。"
    },
    {
      "id": "cat_leader_end",
      "priority": 50,
      "title": "猫群领袖",
      "conditions": {
        "flags_required": ["cat_leader"],
        "vars": {"wild": ">=60"}
      },
      "cat_text": "老猫王退位那天，所有猫都看向它。它带着猫群找到最暖的车库、最准时的投喂点。",
      "echo_text": "你再没见过它单独出现。它身后总跟着两三只猫。你放下粮，退后三步——这是你们之间，最体面的距离。"
    },
    {
      "id": "traveler",
      "priority": 40,
      "title": "远行的旅人",
      "conditions": {
        "flags_required": ["leave_urge"]
      },
      "cat_text": "货车一路向南。它趴在软布上，城市在窗外变小。远方有什么它不知道，但它不再是被丢下的那只了。",
      "echo_text": "你追到巷口时，只看到尾灯。你忽然笑了——原来不是所有的离开，都是遗弃。"
    },
    {
      "id": "survivor",
      "priority": 0,
      "title": "活下来的小白",
      "conditions": {},
      "cat_text": "没有窗，没有群，没有远方。但它活过了七天。对一只被遗弃的猫来说，活着本身就是了不起的成就。",
      "echo_text": "你偶尔还会看向巷口。纸箱空了。你不知道它去了哪，但你希望它活着。"
    },
    {
      "id": "death",
      "priority": -1,
      "title": "无人知晓的角落",
      "conditions": {
        "vars": {"health": "==0"}
      },
      "cat_text": "城市很大，大到容不下一只小小的猫。",
      "echo_text": "那扇窗后来再没开过。你始终不知道，它曾经离你的手那么近。"
    }
  ]
}
```

---

## 四、Godot 项目配置

### 4.1 AutoLoad 单例配置

在 `project.godot` 中添加：

```ini
[autoload]

GameManager="*res://scripts/core/GameManager.gd"
StateManager="*res://scripts/core/StateManager.gd"
EventBus="*res://scripts/core/EventBus.gd"
```

> **实际配置只有 4 个，且没有 `EventBus`**（v1.3 删除，它只转发信号没有状态）：
> `GameManager` / `StateManager` / `DataLoader` / `SettingsManager`。

### 4.2 显示设置

```ini
[display]

window/size/viewport_width=640
window/size/viewport_height=360
window/size/window_width_override=1920
window/size/window_height_override=1080
window/stretch/mode="viewport"
window/stretch/aspect="keep"
window/stretch/scale_mode="fractional"
```

> 这四条是像素清晰度的**充要组合**，缺一条就会糊或静默失效：
> `viewport` 让 UI 走基准像素坐标；`keep` 绝不拉伸，多出来的空间留成黑边；
> `window_width_override` 必须是基准的整数倍（它只是**启动**窗口）。
> 另外 `rendering/textures/canvas_textures/default_texture_filter=0`（Nearest）见 4.3。
> 历史版本曾用 `canvas_items` + `expand`，已在 v1.4 废弃、v1.5 把基准从 320×180 提到 640×360。
>
> **v1.6.1 补的第二半 → v1.7 改写**：`keep` 的黑边默认画在**客户区里面**，玩家拖窗口就会看到
> 一圈黑边。v1.6.1 的对策是把窗口锁死在基准整数倍上（`snap_window_size()`），结果玩家只能用四个
> 尺寸、1× 小到看不清、6× 越界被系统压坏——所以 v1.7 反过来：**画面跟着窗口走**。
> `scale_step` 默认 `fit`：分数倍贴任意尺寸，代码只在「窗口比工作区大」时按比例夹
> （`clamp_keep_ratio()`）；整数倍吸附降成可选 `int` 档。两条轮询都还在（`Window.size_changed`
> 对程序化改尺寸不发，实测见 `tools/scale_probe.gd`）：屏幕变化 → `on_display_changed()`，
> 窗口稳定 `WINDOW_SNAP_FRAMES = 4` 帧 → `settle_window_size()`。
> 只改 `project.godot` 的 `scale_mode` 看不出差别：运行时 `_apply_display()` 按档位重写
> `content_scale_stretch`，验证必须跑 `tools/window_probe.tscn`（读 `get_screen_transform()`）。

### 4.3 渲染设置

```ini
[rendering]

textures/canvas_textures/default_texture_filter=0  # NEAREST
```

---

## 五、开发路线图（Godot 4 实现）

| 阶段 | 内容 | 产出 |
| --- | --- | --- |
| **M1 框架搭建** | 创建项目结构、实现 GameManager/StateManager/DataLoader、配置 AutoLoad | 可运行空项目 |
| **M2 场景播放器** | 实现 ScenePlayer、DialogueBox、ChoicePanel、转换卡 | 可播放第一幕 4 个场景 |
| **M3 数据录入** | 将 27 个场景写入 JSON、配置结局判定表 | 完整剧情数据 |
| **M4 美术集成** | 导入 sprite、背景、UI 元素、结局 CG | 像素风视觉 |
| **M5 音频集成** | 导入 BGM、音效、配置播放逻辑 | 完整音频体验 |
| **M6 存档系统** | 实现 save/load/auto_save/rollback | 完整存档功能 |
| **M7 测试调优** | 分支遍历测试、结局可达性验证、平衡性调整 | 可交付 demo |
| **M8 导出部署** | 导出 Web/Windows/macOS、部署到 static 空间 | 可玩版本 |

---

**文档结束**

---

## 九、实现差异（v1.8 校订）

本文档 v1.0 草稿与 v1.8 实际代码的对照。只列**会影响接手者判断**的项，逐条已在代码里验证过。

| 设计稿 | 实际实现 | 出处 |
|--------|----------|------|
| `scenes/Main.tscn` / `StartScreen.tscn` | `scenes/main_menu.tscn` + `scenes/act1/template_scene.tscn` 生成的 34 个场景 | `tools/gen_scenes.py` |
| 场景级 `unlock: {flags, vars, 心软}` | 选择级 `choices[i].condition` 与 `variants[name].condition`（额外节拍）共用同一个求值器 `_check_variant_condition()` | `scripts/scenes/SceneController.gd:196` |
| `EventBus` autoload | 已删除（v1.3）；跨系统通知走 `GameManager` 的信号与 `settings_changed` | `project.godot` |
| `DataLoader` 是 autoload 之一 | 是 autoload，但脚本里**不能**写同名 `class_name` | `scripts/data/DataLoader.gd` |
| `determine_ending()` 实例方法 | `EndingJudge.judge()` / `is_dead()` 全 static | `scripts/core/EndingJudge.gd` |
| 逻辑分辨率 320×180 | **1280×720**（v1.5 定 640×360，v2.0 翻倍）+ Nearest + `aspect=keep` 绝不拉伸；v1.6.1 曾把窗口锁死整数倍，**v1.7 改成画面跟窗口走**（默认 `fit` 分数倍贴任意尺寸，整数倍吸附为可选档） | `project.godot`、`GameManager.BASE_VIEWPORT`、`SettingsManager.window_target_for()` |
| 无设置系统 | `SettingsManager`（autoload）+ `scenes/settings.tscn`，9 类设置存 `user://settings.json` | `scripts/core/SettingsManager.gd` |
| 无游玩内菜单 | `scenes/pause_menu.tscn` 6 个按钮；设置与存读档是覆盖层，不是换场景 | `GameManager.open_overlay()` |
| 图标 `icon.svg` | `assets/icons/icon_128.png`（小白，`tools/make_icon.gd` 生成） | `project.godot` `application/config/icon` |
| 音频：设计稿只有 `health_zero` 等信号 | 三条总线 Master/BGM/SFX（`audio/default_bus_layout.tres`），尚无音频素材 | `tools/make_bus_layout.gd` |
| 验证靠手点 | 五层门禁 harness（`ui_check` / `font_coverage` / `playtest` / `window_probe` / `render_shot`）+ `reachability.py` 穷举 + 上传前 `make_publish.py --check`；**上线网页版还要在真浏览器里另量一层**（headless 走不进窗口分支）。各层命令、项数与预期输出以 [制作流程与审查规范](../devlog/制作流程与审查规范.md) §三 为唯一出处，本文件不复述数字 | `tools/` |
| 只写了「启动时算一次窗口尺寸」 | 两条轮询：屏幕尺寸变化 → `on_display_changed()`（v1.6）；**窗口自身**尺寸稳定 4 帧后 → `settle_window_size()`（v1.6.1 引入，v1.7 改成只在 `int` / 钉死档或窗口越界时才动它）。`Window.size_changed` 对程序化改尺寸不发，所以只能轮询 | `scripts/core/GameManager.gd` |
| 未提导出打包 | `export_filter="all_resources"` 会连 `exports/` 里历次的 `icon.icns` 一起打进 pck，四个预设（含 `Web`）的 `exclude_filter` 必须同时排除 `tools/`、`exports/`、`publish/` 与 `docs/`；`.gd` 挡不住，仍会进包 | `export_presets.cfg`、`ui_check._test_export_presets()` |
| 只提桌面三平台 | **第四平台 `Web`**（v1.8）：9 个同前缀同目录的 `index.*`，`thread_support=false` 所以不需要 COOP/COEP；四平台 pck 逐字节相同 | `export_presets.cfg` 预设 3、`exports/v1.8/web/` |
| 假设平台无关的窗口控制 | Web 与 headless 都**没有**归我们管的窗口：`Window.set_size()` 在 Web 上只缩小引擎自己的 viewport，`screen_get_size()` 给物理显示器而 `screen_get_usable_rect(0).size` 才是 canvas。判据 `window_is_ours()` / `manages_window()` 守住四处调用点，四条 `content_scale_*` 在 Web 上照旧执行 | `scripts/core/GameManager.gd:244` |
| 未提字体 | `[gui] theme/custom_font` 内置 Fusion Pixel 12px zh_hans（浏览器不给 Godot 任何系统字体，缺字形不报错只画方框）；`tools/font_coverage.gd` 逐码点门禁，场景 `visual` 的 emoji 按字段来源豁免 | `project.godot`、`assets/fonts/` |
| 未提「导出物会被导入器当成资源」 | Web 导出写进 `exports/` 的三个 PNG 被 Godot 导入后，**索引条目**进每个 pck（`exclude_filter` 挡不住）；`exports/.gdignore` 才是闸门。根目录 `publish/` 带同样三个 PNG，闸门是 `publish/.gdignore` + `exclude_filter` 里的 `publish/*` | `exports/.gdignore`、`publish/.gdignore`、`ui_check._test_export_presets()` |
| 以为「没人引用的文件就不进包」 | 恰恰相反：`export_filter="all_resources"` 打的是**导入器认识的**资源，不看引用。`docs/` 那张 1,026,369 字节的海报与 `preview_6x.png` 都被转成 ctex 打进四平台每个包。2026-11-19 A/B 实测排除前后 **2,014,368 → 1,206,736 字节（−40.1%）**。判据：非素材目录四个（`exports/`、`publish/`、`docs/`、`assets/sprites/*/preview/`）都要 `.gdignore` | `docs/.gdignore`、`assets/sprites/xiaobai/preview/.gdignore`、`tools/sprite_process.gd` |
| 未提「网页版要传到哪、传什么」 | 魔搭创空间（`static` SDK）永远 serve 仓库根那个叫 `index.html` 的文件，所以「默认玩最新版」= 用 Godot 入口页**覆盖它的内容**（26,067 → 5,421 字节）、v05 改名 `v05_demo.html` 留档；上传内容收在**仓库根目录 `publish/`**（被 git 跟踪，只挡 wasm/pck 两个大二进制），由 `tools/make_publish.py` 从 `exports/vX.Y/web/` 生成、`--check` 做上传前逐字节门禁。2026-11-19 曾因为它藏在被忽略的 `exports/…/studio/` 里而线上一直 serve 旧版 | `publish/`、`tools/make_publish.py`、`exports/v1.8/modelscope/上传说明.md` |

### 已删除的脚本

`scripts/ui/DialogueUI.gd`、`scripts/ui/ChoiceUI.gd`（v07 草稿里的拆分方案）从未被任何场景引用，
对白与选项实际都由 `scripts/scenes/SceneController.gd` 驱动，v1.6 一并删除。
