# Godot 4 项目结构与技术实现

> 版本：v1.0
> 引擎：Godot 4.x
> 脚本：GDScript
> 数据：JSON

---

## 一、项目文件夹结构

```
小白流浪猫生存物语/
├── project.godot                    # Godot 项目配置
├── default_env.tres                 # 默认环境资源
├── icon.svg                         # 项目图标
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
│   │   └── EventBus.gd              # 事件总线（信号管理）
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
│       └── pixel_font.ttf           # 像素字体（如 Fusion Pixel）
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
	"counts": {
		"pack_bond": 0,
		"exploration": 0
	},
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
	state.counts.pack_bond = 0
	state.counts.exploration = 0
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
	var judge = EndingJudge.new()
	return judge.judge(state, endings_data)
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
      "echo_text": "窗帘永远留着一角。碗买了，名字起了。城市很大，但这扇窗认得它。",
      "cg": "res://assets/cg/ending_adopted.png"
    },
    {
      "id": "granny_home",
      "priority": 90,
      "title": "奶奶的窗",
      "conditions": {
        "flags_required": ["granny_adopted"]
      },
      "cat_text": "老奶奶的手还是抖，但掌心很稳。它有了名字，叫「小白」——她起的，和你想的一样。",
      "echo_text": "你后来在公园见过它一次，胖了。你忽然明白，善意不止你一种形状。",
      "cg": "res://assets/cg/ending_granny.png"
    },
    {
      "id": "rescue",
      "priority": 80,
      "title": "救助站的春天",
      "conditions": {
        "flags_required": ["called_help"]
      },
      "cat_text": "笼子不冷，有人按时放粮。它不知道要去哪，但第一次不用自己找下一顿。",
      "echo_text": "你打了那个电话，然后在楼下等到车来。你没能给它一个家，但你给了它一个机会。",
      "cg": "res://assets/cg/ending_rescue.png"
    },
    {
      "id": "missed_window",
      "priority": 70,
      "title": "错过的窗",
      "conditions": {
        "flags_required": ["opened_window", "missed"]
      },
      "cat_text": "窗里的暖意闻到了。它在窗下叫了一声，还是走了——不是不想要，是还不敢。",
      "echo_text": "窗开了一夜。清晨你关上它，告诉自己：也许明天。你们都在等对方先勇敢。",
      "cg": "res://assets/cg/ending_missed.png"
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
      "echo_text": "你们谁也没靠近谁。下雨天你会多放一把，它会在你窗下的空调外机上睡。这算什么呢？算两个自由的灵魂，打了个照面。",
      "cg": "res://assets/cg/ending_street.png"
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
      "echo_text": "你再没见过它单独出现。它身后总跟着两三只猫。你放下粮，退后三步——这是你们之间，最体面的距离。",
      "cg": "res://assets/cg/ending_cat_leader.png"
    },
    {
      "id": "traveler",
      "priority": 40,
      "title": "远行的旅人",
      "conditions": {
        "flags_required": ["leave_urge"]
      },
      "cat_text": "货车一路向南。它趴在软布上，城市在窗外变小。远方有什么它不知道，但它不再是被丢下的那只了。",
      "echo_text": "你追到巷口时，只看到尾灯。你忽然笑了——原来不是所有的离开，都是遗弃。",
      "cg": "res://assets/cg/ending_traveler.png"
    },
    {
      "id": "survivor",
      "priority": 0,
      "title": "活下来的小白",
      "conditions": {},
      "cat_text": "没有窗，没有群，没有远方。但它活过了七天。对一只被遗弃的猫来说，活着本身就是了不起的成就。",
      "echo_text": "你偶尔还会看向巷口。纸箱空了。你不知道它去了哪，但你希望它活着。",
      "cg": "res://assets/cg/ending_survivor.png"
    },
    {
      "id": "death",
      "priority": -1,
      "title": "无人知晓的角落",
      "conditions": {
        "vars": {"health": "==0"}
      },
      "cat_text": "城市很大，大到容不下一只小小的猫。",
      "echo_text": "那扇窗后来再没开过。你始终不知道，它曾经离你的手那么近。",
      "cg": "res://assets/cg/ending_death.png"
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

### 4.2 显示设置

```ini
[display]

window/size/viewport_width=320
window/size/viewport_height=180
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
```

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
