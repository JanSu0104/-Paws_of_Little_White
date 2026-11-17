# v04 — 技术选型与项目结构

> 阶段目标：确定技术栈，建立标准化的项目文件夹结构

## 做了什么

1. 确定使用 Godot 4 作为游戏引擎
2. 确定 GDScript 作为脚本语言
3. 确定 JSON 作为数据格式
4. 设计完整的项目文件夹结构
5. 编写 project.godot 配置文件
6. 创建 .gitignore 文件

## AI 工作流

### Prompt 1：技术选型讨论
```
我要做一个 2D 像素风叙事游戏，参加 AI 游戏创作大赛。
请帮我对比以下引擎的优劣：
- Godot 4
- Unity
- Unreal Engine
- Ren'Py
- RPG Maker

评估维度：
1. 学习曲线（我是独立开发者）
2. AI 辅助开发友好度（脚本语言是否有 AI 支持）
3. 2D 像素风支持
4. 叙事游戏适配度
5. 导出 Web 版本的便利性
6. 开源/免费程度
```

### Prompt 2：项目结构设计
```
基于 Godot 4 + GDScript + JSON 的技术选型，设计完整的项目结构：
- 文件夹组织（scenes/scripts/assets/data/docs）
- 核心脚本划分（单例模式 vs 场景脚本）
- 数据文件格式（JSON schema）
- 资源管理策略
- 导出配置

要求：
1. 模块化，方便多人协作
2. 数据驱动，场景/对话/选项用 JSON 配置
3. 支持存档/读档
4. 支持 Web 导出
```

### Prompt 3：核心架构设计
```
设计游戏的核心架构：
1. GameManager（单例）— 管理游戏状态、场景切换
2. StateManager（单例）— 管理存档、变量、flag
3. EventBus（单例）— 全局信号系统
4. DataLoader（单例）— JSON 数据加载
5. EndingJudge — 结局判定逻辑

每个组件的职责、接口、信号设计。
用 GDScript 代码示例展示核心实现。
```

## 技术决策

| 决策 | 选择 | 替代方案 | 理由 |
|------|------|----------|------|
| 引擎 | Godot 4 | Unity, Ren'Py | 开源免费，GDScript 对 AI 友好 |
| 语言 | GDScript | C#, C++ | 学习曲线低，AI 生成质量好 |
| 数据格式 | JSON | YAML, CSV | Godot 原生支持，结构化好 |
| 分辨率 | 320×180 | 640×360 | 像素风标准比例，性能好 |
| 渲染器 | GL Compatibility | Forward+ | 兼容更多设备 |
| 存档系统 | 5 槽位 + 自动存档 | 单存档 | 支持多周目 |

## 项目结构

```
aigame/
├── project.godot          # Godot 项目配置
├── icon.svg               # 项目图标
├── index.html             # Web 演示版
├── .gitignore
├── README.md
│
├── scenes/                # Godot 场景文件 (.tscn)
│   ├── main_menu.tscn
│   ├── act1/
│   │   └── s1_01.tscn
│   ├── act2/ ~ act7/
│   └── components/        # 可复用组件场景
│
├── scripts/               # GDScript 脚本
│   ├── core/              # 核心单例
│   │   ├── GameManager.gd
│   │   ├── StateManager.gd
│   │   ├── EventBus.gd
│   │   └── EndingJudge.gd
│   ├── data/              # 数据加载
│   │   └── DataLoader.gd
│   ├── scenes/            # 场景控制器
│   │   ├── SceneController.gd
│   │   ├── EchoSceneController.gd
│   │   └── SceneTransitionManager.gd
│   ├── ui/                # UI 控制器
│   │   ├── DialogueUI.gd
│   │   ├── ChoiceUI.gd
│   │   ├── StatusUI.gd
│   │   ├── MainMenuUI.gd
│   │   └── SaveLoadUI.gd
│   └── utils/             # 工具类
│
├── data/                  # JSON 数据文件
│   ├── scenes/
│   │   ├── act1/
│   │   │   ├── s1_01.json
│   │   │   └── ...
│   │   └── act2/ ~ act7/
│   └── endings.json
│
├── assets/                # 美术资源
│   ├── sprites/
│   │   ├── cat/           # 小白的动画
│   │   ├── human/         # 人类角色
│   │   ├── npcs/          # 动物 NPC
│   │   └── environment/   # 环境物件
│   ├── backgrounds/       # 背景图
│   ├── ui/                # UI 素材
│   │   └── var_icons/     # 变量图标
│   ├── cg/                # 特殊插图
│   └── fonts/             # 字体
│
├── audio/                 # 音频资源
│   ├── bgm/               # 背景音乐
│   ├── sfx/               # 音效
│   └── voice/             # 语音（可选）
│
├── shaders/               # 着色器
├── resources/             # Godot 资源
│   ├── color_palettes/    # 调色板
│   └── themes/            # UI 主题
│
└── docs/                  # 设计文档
    ├── 小白流浪猫生存物语-游戏档案.md
    ├── 小白流浪猫生存物语-剧情脚本.md
    ├── 世界观与剧情大纲.md
    ├── 分支叙事与游戏状态设计.md
    └── Godot4 项目结构与技术实现.md
```

## 产出物

- `project.godot` — Godot 4 项目配置
- `.gitignore` — Git 忽略规则
- `docs/Godot4 项目结构与技术实现.md` — 完整技术文档
- 核心脚本框架（GameManager、StateManager、EventBus、DataLoader、EndingJudge）

## 踩过的坑

1. **Godot 安装问题** — Homebrew 下载失败（网络问题），需要手动从官网下载
2. **AutoLoad 顺序** — 单例的加载顺序很重要，EventBus 应该在最前面
3. **分辨率选择** — 320×180 是像素风标准，但需要在 project.godot 中正确配置 stretch mode

## 复用建议

1. **先定技术栈再写代码** — 不要边做边换引擎
2. **项目结构第一天就定好** — 后期重构成本极高
3. **数据驱动设计** — 场景、对话、选项全部用 JSON，方便 AI 生成
4. **核心单例不要超过 5 个** — 太多单例会导致耦合

## 时间参考

- AI 交互：约 30 分钟
- 人工调整：约 20 分钟
- 总计：~50 分钟
