# v1.5 更新日志

**日期：** 2026-11-17
**类型：** 小版本更新（逻辑分辨率 320×180 → 640×360，全套 UI 版式与字号重排，确立像素素材规格）

（工具：Godot 4.4 headless 命令行导出 + Python 3 场景生成脚本；AI 平台：Qoder Desktop AI 编程助手）

---

## 一、基准分辨率与缩放

| 设置 | v1.4 | v1.5 |
|------|------|------|
| `window/size/viewport_width` | 320 | **640** |
| `window/size/viewport_height` | 180 | **360** |
| `window/size/window_width_override` | 1280 | **1920** |
| `window/size/window_height_override` | 720 | **1080** |
| `window/stretch/mode` | `viewport` | `viewport`（保持） |
| `window/stretch/aspect` | `keep` | `keep`（保持） |
| `window/stretch/scale_mode` | `integer` | `integer`（保持） |
| `default_texture_filter` | `0`（Nearest） | `0`（Nearest，保持） |

启动缩放策略（`GameManager._apply_window_size()`）：屏幕恰为基准整数倍时转**无边框全屏**，
否则取工作区内最大整数倍窗口，多余部分保留黑边，不出现非整数倍拉伸。

| 显示分辨率 | 倍数 | 表现 |
|-----------|------|------|
| 1920×1080 | ×3 | 无边框全屏，无黑边 |
| 2560×1440 | ×4 | 无边框全屏 |
| 3840×2160 | ×6 | 无边框全屏（上限） |
| 1366×768 / 1280×720 | ×2 | 窗口 1280×720 |
| 非 16:9 整除（如带鱼屏） | 向下取整 | 窗口 + 黑边 |

**为什么提高基准**：320×180 下中文正文只有 8px，笔画粘连，放大后是「放大的糊」；
640×360 让 16px 正文有足够笔画空间，同时仍是 1080p 的精确 1/3，可兼顾像素感与可读性。

## 二、像素素材规格基线（本次确立，尚未产出实素材）

- 图块 / 道具 / 图标 **32×32**；角色行走帧、NPC、大件道具 **64×64**；**禁止 16×16**
- 角色半身立绘 **128×192**（下限 96×128），表情差分同尺寸对齐
- 背景整张 **640×360**；视差分层出 **1280×720** 的 2 倍图；CG **640×360** 满幅
- UI 九宫格最小边 32px，描边 1–2px
- 全部按 1× 基准像素绘制，缩放只由引擎整数倍 stretch 完成（不做「小图引擎放大」的伪像素）
- 字体：建议接入中文像素字体（缝合像素字体 / 方舟像素字体），只用 12 / 16 / 24 整数档

## 三、UI 版式重排（640×360 预算）

| 区域 | v1.4 | v1.5 |
|------|------|------|
| 状态栏 | 左上单列 5 行（4,4→78,52） | 左上 **2 列 × 3 行**（8,34→370,112） |
| 昼夜标签 | 右上 | **左上**（10,8→210,30） |
| 回照标签 | 顶部居中（宽 200） | 顶部居中偏右（214,8→630,30） |
| 选项面板 | 188×15 按钮，面板高 54 | 388×26 按钮，面板 400×120（可容纳 4 选项） |
| 对白框 | 高 43，正文 1–2 行 | 高 104，正文 **3 行** |
| 字号 | 标题 12 / 说话人 9 / 正文 8 / 按钮 8–9 / HUD 7 / 图鉴 6 / 占位 emoji 28 | 标题 24 / 说话人 18 / 正文 16 / 按钮 16–18 / HUD 14 / 图鉴 12 / 占位 emoji 56 |

- 34 个场景 `.tscn` 由 `scenes/act1/template_scene.tscn` 重新生成（`drift: 0`）
- 主菜单、结局页、九宫图鉴同步放大；主菜单版本号改为 `v1.5`

## 四、自动化自检扩充（310 → 326 项）

`tools/ui_check.gd` 新增断言：

- `GameManager.BASE_VIEWPORT` 必须等于 `project.godot` 的 viewport（防止两处定义漂移）
- `window_width_override` 必须是基准的同一整数倍
- 缩放策略单测：1920×1080→3、2560×1440→4、3840×2160→6、1366×768→2、1280×720→2、640×360→1，且不超过 `MAX_PIXEL_SCALE`
- 选项容量：按数据里的最多选项数反推 `ChoicePanel` 高度是否够；最长选项字数 × 字号 ≤ 按钮宽度
- 顶部重叠：StatusPanel × ChoicePanel × DayTimeLabel × EchoLabel 两两不重叠
- 对白区高度 ≥ 3 行正文、宽度 ≥ 20 个正文汉字；结局图鉴网格不得超出基准宽度

```
本次实测：SUMMARY checks=326 failures=0 / RESULT PASS
python3 tools/gen_scenes.py --check -> drift: 0
```

改完第一轮自检曾报 `checks=115 failures=6`：`DisplayServer.screen_get_usable_rect_size()`
在 4.4 不存在（正确写法 `screen_get_usable_rect(0).size`），导致 `GameManager.gd` 编译失败、
autoload 为 Nil。已在 devlog v09 记录。

## 五、规范变更（同步落地到文档）

- `AGENTS.md`：美术风格章节改写为「640×360 + 素材规格 + 缩放表 + 字号基线」
- `exports/README.md`：当前版本表新增 v1.5（含工具与 AI 平台标注）
- `docs/小白流浪猫生存物语-游戏档案.md`、`docs/Godot4 项目结构与技术实现.md`：逻辑分辨率同步 640×360
- `devlog/快速参考卡片.md`、`devlog/制作流程与审查规范.md`：基准、字号、静默失败速查表更新
- 新增 `devlog/v09_640x360基准与素材规格/README.md`

## 六、导出验证

| 平台 | 产物 | 类型 |
|------|------|------|
| Windows | `exports/v1.5/windows/小白流浪猫生存物语.exe` + `.pck` | PE32+ x86-64 GUI |
| macOS | `exports/v1.5/macos/小白流浪猫生存物语.app` | Mach-O universal（x86_64 + arm64） |
| Linux | `exports/v1.5/linux/小白流浪猫生存物语.x86_64` + `.pck` | ELF 64-bit LSB |

已直接从 `.pck` 二进制读出序列化后的设置值确认生效：`viewport_width=0x280(640)`、
`viewport_height=0x168(360)`、`scale_mode="integer"`。

## 七、已知限制

- 美术资源仍为纯色 + emoji 占位，素材规格本次只是基线，尚未按规格出图
- 音频（BGM、音效）未接入
- macOS 包未签名/公证，仅本机可运行
- 中文像素字体尚未接入，当前使用系统默认字体（640×360 下可读性已可接受，但缺像素字形一致性）
- `devlog/v01–v08` 与 `exports/v1.4/CHANGELOG.md` 中的 320×180 为当时的历史记录，保留不回改
