# v1.4 更新日志

**日期：** 2026-11-17
**类型：** 小版本更新（渲染规范修正 + 桌面版 UI 全面修复 + 引入自动化自检）

（工具：Godot 4.4 headless 命令行导出 + Python 3 场景生成脚本；AI 平台：Qoder Desktop AI 编程助手）

---

## 一、像素渲染规范

| 设置项 | v1.3 | v1.4 |
|--------|------|------|
| `window/stretch/mode` | `canvas_items` | **`viewport`** |
| `window/stretch/aspect` | `expand` | **`keep`** |
| `window/stretch/scale_mode` | 未设置（默认 `fractional`） | **`integer`** |
| `default_texture_filter` | `0`（Nearest） | `0`（Nearest，保持） |
| `window_width/height_override` | 未设置 | `1280×720` |

320×180 基准可整数放大到 960×540 / 1280×720 / 1920×1080 / 2560×1440，无黑边、无半像素拉伸。
这套取值即 Godot 官方文档「Desktop game → Pixel art」的推荐组合。

新增启动时按屏幕尺寸自动选择 2–6 倍整数缩放（`GameManager._apply_window_size()`），
解决「导出后窗口只有 320×180 物理像素、在 HiDPI 屏上几乎不可见」的问题。

## 二、致命 Bug 修复

这两个 bug 都会让 Godot **静默跳过脚本**，游戏照常启动，因此此前只靠肉眼点按无法发现。

1. **`SceneController.gd` 解析失败 → 34 个场景全部没有控制器**
   `tween_method()` 的实参里直接换行书写多行 lambda，Godot 报
   `Parse Error: Unindent doesn't match the previous indentation level`，
   脚本加载失败。表现为：对白区永远空白、回照遮罩与标签不生效、点击无响应。
   → 改为先把 lambda 赋值给 `reveal` 变量，再单行调用。

2. **`StatusUI` autoload 与 `class_name StatusUI` 同名 → autoload 完全未实例化**
   Godot 4.4 报 `Class "StatusUI" hides an autoload singleton`，
   随后 `Failed to instantiate an autoload`。表现为：状态栏五项数值从不显示。
   → 移除 `class_name`，并顺带完成第 3 项架构调整。

## 三、架构调整：状态栏不再使用 CanvasLayer

`CanvasLayer` 渲染在屏幕坐标系，**不继承 content scale**；Godot 4.4 的 `CanvasLayer`
也已没有 `follow_viewport` 属性可用。因此即使脚本能加载，8px 的状态栏在 2560×1440
窗口里也只有 8 物理像素。

→ `StatusUI.gd` 改为 `extends Control`，由 `template_scene.tscn` 内的 `StatusPanel`
节点承载，随场景一起参与整数缩放与锚点布局；`StatusUI` 从 autoload 中移除
（autoload 由 5 个减为 4 个）。

## 四、UI 排版修复

- **主菜单**：标题/副标题/按钮改用显式字号（12 / 7 / 9）与固定按钮最小尺寸，
  按钮列总高收进 180px 基准内，标题不再与「开始新游戏」重叠；新增 `VersionLabel`。
- **场景模板**：`DialogueText` 移除 `fit_content`（该项会让 RichTextLabel 在文字
  动画期间塌成 0 高度），显式字号 8；`SpeakerName` 字号 9（此前继承默认 16px，
  在 12px 高的框里溢出成巨大「小白」）。
- **场景模板新增节点**：`VisualLabel`（渲染 JSON 已有但此前被忽略的 `visual` 字段）、
  `DayTimeLabel`（渲染 `day` / `time`），与网页版表现对齐。
- **结局页**：`PanelContainer` 直接挂两个子节点会导致两者都撑满同一矩形而重叠；
  改为 `VBoxContainer` + `GridContainer(columns=9)` 的九宫结局图鉴。
- **打字机**：点击 / 空格 / 回车在文字播放中可立即补全（kill tween），再次点击才翻页。
- **状态同步**：进入场景时写入 `meta.scene / act / day / cam`（此前从不更新，影响存档与调试）。

## 五、新增开发工具

| 工具 | 用途 |
|------|------|
| `tools/ui_check.gd` + `tools/ui_check.tscn` | 310 项 headless 断言：项目设置、全部脚本可编译、autoload 实例化、UI 字号与布局矩形不越界不重叠、场景 UID 唯一、JSON 场景引用闭环 |
| `tools/gen_scenes.py` | 由模板再生成 34 个场景 `.tscn`，保留各自 UID；`--check` 模式报告模板漂移与孤儿场景 |

运行方式：

```bash
Godot --headless --path . res://tools/ui_check.tscn   # 期望 RESULT PASS
python3 tools/gen_scenes.py --check                   # 期望 drift: 0
```

本次实测：`SUMMARY checks=310 failures=0` / `RESULT PASS`。

## 六、规范变更

`exports/README.md` 新增「版本记录规范」：**每个版本条目必须在更新内容后用括号写明
实际使用的工具与 AI 平台**，v1.0 / v1.1 / v1.3 已按新规范补记。

---

## 已知限制

- 美术资源仍为占位（纯色背景 + emoji 视觉位），背景图与立绘待补。
- 音频（BGM / 音效）尚未接入。
- macOS 未签名未公证，本机可运行，他机需右键打开。
- 存档/读档 UI 仍为占位（按钮禁用状态依赖 `StateManager.has_any_save()`）。
