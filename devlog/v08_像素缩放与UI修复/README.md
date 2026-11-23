# v08 像素缩放与 UI 修复：一次「看起来全坏了」的系统排查

> 本版记录如何把「桌面版界面一塌糊涂」这个模糊反馈，拆成 4 个可验证的根因并逐一修掉，
> 以及如何把一次性排查沉淀成可以反复运行的自检工具。
>
> （工具：Godot 4.4 headless CLI + Python 3；AI 平台：Qoder Desktop AI 编程助手）
>
> ⚠️ **后继版本**：基准分辨率已在 v09 提到 **640×360**（缩放四设置不变，字号基线整体翻倍，
> 状态栏改双列）。本篇的 320×180 数值是当时的记录，当前规格请看
> [v09_640x360基准与素材规格](../v09_640x360基准与素材规格/README.md)。

---

## 一、问题来源

同时存在两个版本：

| 版本 | 载体 | 表现 |
|------|------|------|
| Web 演示版 | ModelScope 创空间 `Paws_of_Little_White`（静态 `index.html`） | ✅ 排版正常：中央 📦、右上「第 1 天 · 傍晚」、右下属性、底部对白 |
| Godot 桌面版 | `exports/v1.3` 三平台包 | ❌ 窗口只有 320×180；主菜单标题压住按钮；场景里只有一个巨大的「小白」，对白空白、状态栏不见 |

**第一个结论就已经很重要：两者没有任何共享代码。**
Web 版是纯 HTML/CSS/JS 原型，Godot 版是 GDScript + `.tscn`。
「网页版看起来是对的」完全不能证明 Godot 版是对的——它只能当作**目标视觉规格说明书**来用。
后来所有的排版决策，都是拿 Web 版当参照物去对齐 Godot 版的节点结构。

用户提出的具体诉求：

1. 整数倍缩放 + Nearest 过滤，保持像素清晰
2. 修掉截图里的 UI bug
3. 更新小版本、导出、验证
4. 同类改动要同步所有相关文件，并把制作流程、审查流程补全

---

## 二、排查方法：先取证，别急着改

### 第 1 步：让引擎自己说话（成本最低，信息量最大）

不要靠截图猜。直接 headless 启动一次，把 stderr 全读掉：

```bash
Godot --headless --path . res://tools/ui_check.tscn 2>&1 | grep -E "ERROR|SCRIPT ERROR"
```

这一次就掉出两个此前完全没意识到的致命错误：

```
SCRIPT ERROR: Parse Error: Class "StatusUI" hides an autoload singleton.
ERROR: Failed to instantiate an autoload, script 'res://scripts/ui/StatusUI.gd'
       does not inherit from 'Node'.

SCRIPT ERROR: Parse Error: Unindent doesn't match the previous indentation level.
       at: GDScript::reload (res://scripts/scenes/SceneController.gd:148)
ERROR: Failed to load script "res://scripts/scenes/SceneController.gd" with error "Parse error".
```

**Godot 的脚本加载失败是非致命的。** 解析报错后引擎只记录错误并继续启动，
场景照常显示——但节点上没有脚本，于是 `@onready`、`_ready()`、`_input()` 全都不存在。
这完美解释了「对白区永远空白、点击没反应、状态栏根本不出来」：
不是布局算错了，是**控制布局的代码从未运行过**。

### 第 2 步：查官方文档，不要凭记忆写配置

缩放设置一旦写错键名，Godot 会**静默忽略**，看起来像「改了没用」。
所以先用 `ProjectSettings.has_setting()` 验证键名是否真的存在，再对照
[Mutiple resolutions](https://docs.godotengine.org/en/4.4/tutorials/rendering/multiple_resolutions.html)
的「Desktop game → Pixel art」推荐组合确认取值：

```gdscript
# 临时探针，验证键名拼写
print(ProjectSettings.has_setting("display/window/stretch/scale_mode"))  # true
```

文档原文给的答案（4.4）：

- base size 用视口尺寸，`640×360` 这类能整数倍放大到主流分辨率的尺寸更佳
- stretch mode → `viewport`
- stretch aspect → `keep`（黑边）或 `expand`（多比例）
- **stretch scale mode → `integer`**（4.2+，防止半像素拉伸导致像素 art 变形）

本项目基准是 320×180，可整除 960×540 / 1280×720 / 1920×1080 / 2560×1440，直接沿用。

### 第 3 步：用数字量布局，而不是用眼睛看

把「按钮是不是跑出屏幕了」变成可断言的几何问题：

```gdscript
var rect := button.get_global_rect()   # viewport 拉伸模式下，这就是基准像素坐标
expect(rect.end.y <= 180.0, "buttons run past the 180px base height")
```

这一步立刻暴露出主菜单按钮列实际占 100px 高、底边 182px > 180px —— 肉眼在任何一张
截图里都不会读出这个 2px 的溢出。

---

## 三、根因清单

| # | 根因 | 表现 | 为什么之前没发现 |
|---|------|------|------------------|
| 1 | `tween_method()` 的实参里换行写多行 lambda，Godot 解析器拒绝 | 34 个场景全部没有控制器 | 脚本加载失败不弹窗、不中断启动 |
| 2 | `class_name StatusUI` 与同名 autoload 冲突 | 状态栏从不显示 | 同上 |
| 3 | `canvas_items` + `expand` + 默认 `fractional` | 非整数倍拉伸 → 糊；窗口只有基准大小 | 编辑器里运行时被手动拉大了窗口，掩盖了问题 |
| 4 | 所有文字继承 Godot 默认主题 16px 字号，而基准只有 320×180 | 「小白」巨大、对白挤压、按钮互相重叠 | 只在编辑器小窗里看过，没量过 |
| 5 | `CanvasLayer` 不继承 content scale，且 4.4 已无 `follow_viewport` | 即使脚本能加载，8px 状态栏在高屏上仍是 8 物理像素 | 概念性误区：以为 CanvasLayer 会跟着 UI 一起缩放 |
| 6 | `RichTextLabel.fit_content = true` + 锚点 | 打字机动画期间高度塌成 0，文字看不见 | 只在播完之后再点，看不到中间态 |
| 7 | JSON 里的 `visual` / `day` / `time` 字段没有任何节点消费 | 场景空无一物，与 Web 版差距明显 | 数据层与视图层分开提交，中间没做映射核对 |
| 8 | `PanelContainer` 直接挂两个子节点 | 结局页图鉴与标题互相覆盖 | PanelContainer 会把**每个**子节点都撑满自身矩形 |

其中 1、2 是「一个字符级语法问题 → 整个功能静默消失」的典型，价值最高的一条经验是：
**做任何 Godot 改动后，先 headless 跑一遍读 stderr，再谈界面效果。**

---

## 四、修复要点

### 缩放设置

```ini
[display]
window/size/viewport_width=320
window/size/viewport_height=180
window/size/window_width_override=1280
window/size/window_height_override=720
window/stretch/mode="viewport"
window/stretch/aspect="keep"
window/stretch/scale_mode="integer"

[rendering]
textures/canvas_textures/default_texture_filter=0   # 0 = Nearest
```

窗口起始尺寸不能只靠 `*_override`（不同平台/HiDPI 下表现不一致），
因此再按官方建议，在 autoload 里依屏幕选一个整数倍：

```gdscript
const BASE_VIEWPORT := Vector2i(320, 180)
const MAX_PIXEL_SCALE := 6

func _apply_window_size():
	if DisplayServer.get_name() == "headless":
		return
	var screen := DisplayServer.screen_get_size()
	if screen.x < BASE_VIEWPORT.x * 2 or screen.y < BASE_VIEWPORT.y * 2:
		return
	var factor := int(min(float(screen.x) / BASE_VIEWPORT.x, float(screen.y) / BASE_VIEWPORT.y * 0.8))
	factor = clamp(factor, 2, MAX_PIXEL_SCALE)
	get_window().size = BASE_VIEWPORT * factor
```

### lambda 写法（根因 1 的正解）

```gdscript
# ✗ 多行 lambda 直接当换行调用的实参 —— 解析失败
tween.tween_method(
	func(progress: float):
		dialogue_label.text = full_text.substr(0, int(progress * char_count))
	,
	0.0, 1.0, duration
)

# ✓ 先命名，再单行调用
var reveal := func(progress: float) -> void:
	dialogue_label.text = full_text.substr(0, int(progress * char_count))
tween.tween_method(reveal, 0.0, 1.0, duration).set_ease(Tween.EASE_OUT)
```

顺带一条 4.4 的严格模式坑：`var duration := max(0.3, n * 0.04)` 会因为
`max()` 返回 `Variant` 而触发 *inferred from a Variant* 错误。改成显式类型
`var duration: float = max(...)`。

### 状态栏从 CanvasLayer 改为场景内 Control

删掉 autoload 注册，`StatusUI.gd` 改 `extends Control`（并去掉 `class_name`），
由 `template_scene.tscn` 里的 `StatusPanel` 节点承载。这样它天然参与整数缩放和锚点布局，
也和游戏内其它 UI 走同一套渲染路径，不再有「UI 分两套坐标系」的心智负担。

### 字号基线

320×180 基准下的经验值（务必显式指定，别继承默认主题）：

| 用途 | 字号 |
|------|------|
| 标题 | 12 |
| 说话人 | 9 |
| 正文对白 | 8 |
| 按钮 | 8–9 |
| HUD 数值 | 7 |
| 图鉴密集格 | 6 |
| 视觉占位 emoji | 28（唯一豁免项） |

---

## 五、验证

新增 `tools/ui_check.gd`，把上面所有结论变成可重复运行的断言：

```bash
Godot --headless --path . res://tools/ui_check.tscn
```

覆盖范围：项目设置取值 → `res://scripts` 全部脚本可编译 → autoload 是否真的实例化 →
主菜单标题/按钮矩形 → 场景 HUD 节点是否齐全、是否越界、是否互相重叠 → 34 个 `.tscn`
的 UID 唯一性 → JSON 场景引用是否闭环 → 结局页 9 宫图鉴数量。

| 阶段 | 结果 |
|------|------|
| 修复前（基线） | `checks=261 failures=11` |
| 修完游戏代码、工具自身还有 bug 时 | `checks=298 failures=41` |
| 全部修完 | `checks=310 failures=0` → `RESULT PASS` |

导出后再次校验三平台产物格式：PE32+ / Mach-O universal(x86_64+arm64) / ELF 64-bit，
pck 内含 35 个场景资源（34 场景 + 模板）。

顺带踩到一个 Godot 导出机制的事实：虽然加了 `exclude_filter="tools/*"`（也试过
`res://tools/*`），`tools/ui_check.gd` **仍然被打进 pck**。因为 Godot 对 `.gd` 脚本是
无条件收集的，过滤器只作用于资源文件。约 6 KB、无人引用、不会被执行，于是接受现状；
真要包体干净就得把 `tools/` 挪出项目目录 —— 别再浪费时间调过滤器写法。

---

## 六、这次连工具本身都踩的坑（写进检查清单的理由）

自检工具自己也需要被验证——否则它会给你虚假的安全感。本次它自己贡献了 4 个假警报：

1. **正则把 `uid://` 前缀吞掉**：`uid="uid://([^"]+)"` 抓到的 group 不含 scheme，
   回写时拼出非法 UID，34 个文件全中。→ 捕获组应写成 `(uid://[^"]+)`。
2. **`Rect2()` 零矩形污染并集**：`Rect2()` 初值是 `position=(0,0), size=(0,0)`，
   第一次 `merge()` 就会把原点拽进并集，于是「按钮跑出屏幕」。→ 用第一个子元素初始化。
3. **`has_point()` 的边界是开区间**：拿 `(x, end.y)` 这种边界点判断包含必然为 false。
4. **重构后忘了同步测试里的节点路径**：`GalleryPanel/GalleryList` →
   `GalleryPanel/GalleryBox/GalleryList`，导致「图鉴 0/9」的假 bug。

还有一条环境坑：macOS 没有 `timeout` 命令（exit 127），要 `brew install coreutils` 用
`gtimeout`，或者干脆依赖工具自带的 `--quit-after`。

---

## 七、给后来者的三条结论

1. **界面全坏，先怀疑脚本没跑，而不是先怀疑排版。** headless 跑一遍读 stderr，
   五分钟能省掉两小时瞎调锚点。
2. **Godot 的项目设置键名写错不会报错，只会没效果。** 改渲染/窗口设置前先
   `has_setting()` 验证，再对照官方 Pixel Art 推荐组合。
3. **把一次性排查写成断言。** 这一版真正的产出不是「修好了」，而是
   `tools/ui_check.gd` 让同类问题再也藏不住。

---

## 八、产出物

| 文件 | 说明 |
|------|------|
| `project.godot` | viewport + keep + integer 缩放；autoload 由 5 个减为 4 个 |
| `scripts/scenes/SceneController.gd` | 修复解析错误；新增 visual/day/time 渲染、点击补全打字机、meta 同步 |
| `scripts/ui/StatusUI.gd` | CanvasLayer → Control；移除 `class_name` |
| `scripts/core/GameManager.gd` | 启动时按屏幕选整数倍窗口尺寸 |
| `scenes/act1/template_scene.tscn` | 新增 `VisualLabel` / `DayTimeLabel` / `StatusPanel`，显式字号 |
| `scenes/main_menu.tscn` / `scenes/ending.tscn` | 布局重排、字号显式化、九宫图鉴 |
| `scenes/act*/s*_*.tscn` | 由模板再生成 34 个场景 |
| `tools/ui_check.gd` `.tscn` | 310 项 headless 自检 |
| `tools/gen_scenes.py` | 模板 → 场景批量生成，支持 `--check` 漂移检测 |
| `export_presets.cfg` | `exclude_filter="tools/*"` |
| `exports/v1.4/` | 三平台导出包 + CHANGELOG |
| `devlog/制作流程与审查规范.md` | 制作流程与三层审查清单 |

---

上一版本：[v07 引擎环境搭建](../v07_引擎环境搭建/)
下一版本：v09 美术资源接入（计划）
