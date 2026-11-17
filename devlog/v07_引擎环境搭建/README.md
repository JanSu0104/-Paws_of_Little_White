# v07 — 引擎环境搭建

> 阶段目标：配置 Godot 4 项目，创建核心脚本和场景文件

## 做了什么

1. 初始化 Git 仓库
2. 创建完整的项目文件夹结构
3. 编写 13 个核心 GDScript 脚本
4. 创建 Godot 场景文件（.tscn）
5. 创建 Act 2-7 的占位 JSON 数据
6. 完成初始 Git 提交（54 文件，5940 行）

## AI 工作流

### Prompt 1：初始化 Git
```
帮我在 /Users/sujingyi/Documents/aigame 初始化 Git 仓库：
1. git init
2. 创建 .gitignore（Godot 4 + macOS + IDE）
3. 配置用户信息（使用全局配置）
```

### Prompt 2：创建核心脚本
```
基于之前的架构设计，创建以下 GDScript 脚本：

核心单例（scripts/core/）：
- GameManager.gd：游戏状态管理、场景切换、变量/flag 操作
- StateManager.gd：存档系统（5 槽位 + 自动存档）
- EventBus.gd：全局信号系统
- EndingJudge.gd：结局判定逻辑

数据加载（scripts/data/）：
- DataLoader.gd：JSON 场景数据和结局数据加载

场景控制（scripts/scenes/）：
- SceneController.gd：场景基类，管理对话和选项
- EchoSceneController.gd：回照画面控制器
- SceneTransitionManager.gd：场景过渡效果

UI 控制（scripts/ui/）：
- DialogueUI.gd：对话显示、打字机效果
- ChoiceUI.gd：选项按钮管理
- StatusUI.gd：状态条显示
- MainMenuUI.gd：主菜单
- SaveLoadUI.gd：存档界面

每个脚本包含完整的类型注解、信号定义、方法实现。
```

### Prompt 3：创建场景文件
```
创建 Godot 4 的 .tscn 场景文件：

1. scenes/main_menu.tscn — 主菜单场景
   - 背景 ColorRect
   - 标题 Label
   - 按钮 VBoxContainer（开始/读取/设置/退出）

2. scenes/act1/s1_01.tscn — 第一个游戏场景
   - SceneController 脚本
   - Background TextureRect
   - DialoguePanel（SpeakerName + DialogueText）
   - ChoicePanel（ChoiceList）

使用 Godot 4 的文本场景格式（.tscn）。
```

## Git 提交记录

```bash
commit eda0a2c (初始提交)
Author: sujingyi
Date: 2024-11-17

    初始提交：小白：流浪猫生存物语 游戏项目
    
    - Godot 4 项目配置（320×180 像素风格，GL Compatibility 渲染器）
    - 核心脚本：GameManager / StateManager / EventBus / EndingJudge / DataLoader
    - 场景控制器：SceneController / EchoSceneController / SceneTransitionManager
    - UI 控制器：DialogueUI / ChoiceUI / StatusUI / MainMenuUI / SaveLoadUI
    - Act 1 完整场景数据（s1_01 ~ s1_04）+ Act 2-7 占位数据
    - 结局数据（9 种结局判定条件）
    - 设计文档（游戏档案 / 剧情脚本 / 世界观 / 分支叙事 / 技术实现）
    - Web 演示版（index.html）
    - 项目图标（icon.svg）

54 files changed, 5940 insertions(+)
```

## 核心脚本概览

### GameManager.gd（游戏管理器）
```gdscript
extends Node

# 游戏状态
var current_scene: String = ""
var variables: Dictionary = {}
var flags: Dictionary = {}

# 信号
signal scene_changed(scene_id: String)
signal variable_changed(var_name: String, old_val: int, new_val: int)
signal flag_set(flag_name: String, value: bool)

# 核心方法
func start_new_game() -> void
func apply_choice_effects(effects: Dictionary) -> void
func set_flag(flag_name: String, value: bool) -> void
func has_flag(flag_name: String) -> bool
func get_state_dict() -> Dictionary
```

### StateManager.gd（存档管理器）
```gdscript
extends Node

const MAX_SLOTS = 5
const AUTO_SAVE_SLOT = -1

# 存档方法
func save_game(slot: int = AUTO_SAVE_SLOT) -> bool
func load_game(slot: int = AUTO_SAVE_SLOT) -> bool
func has_any_save() -> bool
func get_slot_info(slot: int) -> Dictionary
func delete_save(slot: int) -> void
```

### EndingJudge.gd（结局判定器）
```gdscript
class_name EndingJudge
extends RefCounted

# 结局ID常量
const ENDING_HEAVEN = "ending_heaven"
const ENDING_HOME = "ending_home"
# ... 9 种结局

# 心软度阈值
const HEART_UMBRELLA = 25
const HEART_SAVED = 40
const HEART_WINDOW = 55
const HEART_HELP = 70

# 判定方法
static func judge(state: Dictionary) -> String
static func get_ending_info(ending_id: String) -> Dictionary
static func check_heart_threshold(heart_value: int) -> Array
```

## 产出物

- `.git/` — Git 仓库
- `scripts/` — 13 个 GDScript 核心脚本
- `scenes/` — 2 个 .tscn 场景文件
- `data/scenes/act2~7/` — 23 个占位 JSON 文件
- `icon.svg` — 项目图标
- 初始 Git 提交完成

## 踩过的坑

1. **Godot 安装失败** — Homebrew 下载超时（GitHub 连接问题），需要手动安装
2. **AutoLoad 顺序** — project.godot 中单例的加载顺序影响初始化
3. **场景文件路径** — .tscn 中的 `res://` 路径必须与实际文件结构一致
4. **中文文件名** — Git 提交时中文文件名显示为转义字符（正常现象）

## 下一步

1. **安装 Godot 4.4+** — 从 godotengine.org 手动下载安装
2. **打开项目** — 在 Godot 中导入 project.godot
3. **补充场景内容** — 为 Act 2-7 的 JSON 文件填充对话数据
4. **创建美术资源** — 像素风格的精灵、背景、UI
5. **测试运行** — 在 Godot 编辑器中运行项目

## 复用建议

1. **先搭框架再填内容** — 核心脚本和场景结构优先，数据可以后补
2. **Git 提交粒度** — 每个功能模块完成后提交一次，不要攒太多
3. **占位文件很重要** — Act 2-7 的 JSON 占位让项目结构完整
4. **核心单例不要改太频繁** — 定好接口后尽量保持稳定

## 时间参考

- AI 交互：约 40 分钟
- 人工调整：约 30 分钟
- 总计：~70 分钟
