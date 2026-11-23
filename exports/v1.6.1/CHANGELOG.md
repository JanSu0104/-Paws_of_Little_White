# v1.6.1 更新日志

**日期：** 2026-11-18
**类型：** 补丁版本（修复「窗口里有一圈黑边」这一处画面问题，无新内容）

（工具：Godot 4.4.stable headless 命令行导出、`--windowed` 真窗口自检 `tools/window_probe.tscn`、
Python 3 纯标准库 PNG 像素测量脚本（未安装第三方库）；AI 平台：Qoder Desktop AI 编程助手——
代码、验证、文档均由其完成，人工负责实测点检）

---

## 一、报告与实测证据

用户给了两张运行截图：同一台机器、同一个 ×2 画面，一张窗口正好 1280×720（画面铺满客户区），
另一张窗口 1512×840 而画面仍是 1280×720，客户区里因此多出一圈黑边。

把两张图逐行逐列按颜色游程量了一遍（纯 Python 解 PNG，不装 PIL）：

| 截图 | 窗口客户区 | 画面 | 左/右黑边 | 上/下黑边 |
|------|-----------|------|----------|----------|
| 图 1 | 1512×841 | 1280×720（×2） | 116 / 115.5 | 61 / 60.5 |
| 图 2 | 1280×720 | 1280×720（×2） | 0 | 0 |

两张图里按钮底色的差异一度被怀疑是第二个 bug，按**内容相对坐标**（而不是屏幕绝对坐标）重测后
排除：两图内容左上角分别在第 89 与第 64 个屏幕像素上，取同一屏幕行采到的是游戏空间的不同行。
**本版只有一处缺陷。**

## 二、根因

`GameManager._process()` 只轮询 `DisplayServer.screen_get_size()`。v1.6 那一轮修的是「换显示器 /
改系统分辨率」，那条路径屏幕尺寸确实变了；但**玩家拖窗口、点绿灯最大化时屏幕尺寸没变，变的
是窗口尺寸**，于是这条轮询永远不会触发重新贴合，`stretch/aspect="keep"` 就把 640×360 的画面
按整数倍居中钉进了玩家拖出来的任意尺寸——多出来的空间成了客户区里的黑边。

复现不需要猜：`tools/window_probe.tscn` 把窗口设成 1512×841 之后，读到的正是截图那一组数：

```
FAIL  (1512, 841) 拖完之后窗口应该收成 (1280, 720)，实际 (1512, 840)
FAIL  (1512, 841) 拖完之后：窗口 (1512, 840) 里还有 (232, 120) 黑边
FAIL  (1512, 841) 拖完之后：画面没有从客户区左上角开始画，偏移 (116.0, 60.0)
```

**注意**：这三条在 v1.6 的规范里是**绿的**——旧断言要求「窗口保持你拖出来的尺寸、黑边居中」。
所以这不是「自检没抓住」，而是规范本身把玩家看到的现象写成了预期行为。本版连同规范一起改。

## 三、修复

| 位置 | 改动 |
|------|------|
| `GameManager._process()` | 除屏幕尺寸外再盯**窗口自身**尺寸；连续 `WINDOW_SNAP_FRAMES = 4` 帧不变才动手，拖拽途中每帧都在变，立刻贴合等于跟鼠标抢窗口 |
| `SettingsManager.snap_window_size()` | 新入口：算出目标尺寸、必要时先退回 `MODE_WINDOWED`、再 `set_size()`；返回是否真的动了窗口，用于让调用方重新计时 |
| `SettingsManager.snap_target_for()` | 贴合策略的纯数学部分，工作区当参数传入，headless 也能表格化断言 |
| `GameManager.pixel_scale_for()` | 新增「向下取整但不低于 ×1」的档位函数 |
| `GameManager.apply_window_size()` | 去掉 `if windowed >= 2`：1024×768 这类小屏以前会留在 `window_width_override=1920` 的默认窗口上（标题栏直接跑到屏幕外），现在收成 640×360 |
| `GameManager.work_area()` | 工作区取不到就退回整屏，窗口与画面共用同一上界 |

三处非显然的坑，都留了注释：

1. **最大化态下 `set_size()` 被系统忽略**，必须先 `set_mode(MODE_WINDOWED)` 再改尺寸。
2. **macOS 绿灯把最大化尺寸报成物理像素**：本机逻辑分辨率 1512×841，`win.size` 却读到
   3024×1684。不拿工作区夹一道就会算出 ×4 = 2560×1440 的窗口，比屏幕还大一圈。
3. **全屏是唯一允许客户区里有黑边的模式**：画面不能比显示器大，`aspect=keep` 居中是对的，
   所以 `snap_window_size()` 在 `MODE_FULLSCREEN` 下直接返回 false。

## 四、规范变更（已同步到全部文件）

- **新硬规则**：窗口客户区必须正好等于 640×360 的整数倍（最小 ×1）。黑边只允许出现在
  **窗口外面**（全屏模式，或屏幕本身不是基准整数倍），绝不允许出现在客户区里面。
- `AGENTS.md` 的缩放策略表里「带鱼屏等非整除 | 向下取整 | 窗口模式，多余部分黑边」改为
  「窗口 = 基准 × 倍数，余量留在窗口外面」，并新增小屏 ×1 一行。
- `window/stretch/aspect="keep"` 的注释从「非整除比例时加黑边」改为「绝不拉伸；黑边只允许留在窗口外面」。
- **代价（记入已知限制，别当 bug 反复查）**：点绿灯 / 最大化不再铺满屏幕。1512×841 的工作区里
  最大整数倍就是 ×2（1280×720），要铺满请用设置里的「全屏」或把画面缩放钉成 ×3。

## 五、验证

先写失败用例再改代码：`tools/window_probe.gd` 的 `_test_odd_sizes()` 重写为 `_test_drag_sizes()`
（6 种拖拽尺寸，含截图那一组）+ `_test_zoom_button()`（真按 `MODE_MAXIMIZED`）+ 共用不变量
`_test_grid()`（`窗口 - 基准×倍数 == 0` 且 `get_screen_transform().origin == (0,0)`）与
`_test_fits_work_area()`（auto 档不得超出工作区）。改代码前 **69 项 / 18 失败**，改后 **76 项 / 0 失败**。

| 门禁 | 命令 | 结果 |
|------|------|------|
| 静态自检 | `Godot --headless --path . res://tools/ui_check.tscn` | `SUMMARY checks=1871 failures=0` → `RESULT PASS`（1855 → 1871，新增贴合档位表 + 稳定期与 `SETTLE_FRAMES` 的先后关系断言） |
| 动态可玩性 | `Godot --headless --path . res://tools/playtest.tscn` | `checks=277 failures=0`，ObjectDB growth=76（上限 400）→ `RESULT PASS` |
| 真窗口 | `Godot --path . --windowed res://tools/window_probe.tscn` | `WINDOW checks=76 failures=0` → `RESULT PASS`（36 → 76） |
| 渲染截图 | `Godot --path . --windowed res://tools/render_shot.tscn` | `RENDER checks=18 failures=0` → `RESULT PASS`，4 张图肉眼复核（主菜单版本号 `v1.6.1` 未溢出） |
| 场景漂移 | `python3 tools/gen_scenes.py --check` | `drift: 0` |
| 结局可达性 | `python3 tools/reachability.py` | 8/9 可达（`death` 仍缺生存钟），与本版无关 |

## 六、导出与包体核对

三平台用 `--export-release` 命令行导出，日志 0 条 ERROR：

```
exports/v1.6.1/windows/小白流浪猫生存物语.exe        97,496,576 字节
exports/v1.6.1/windows/小白流浪猫生存物语.pck         1,069,040 字节
exports/v1.6.1/macos/小白流浪猫生存物语.app           （pck 1,069,040 字节）
exports/v1.6.1/linux/小白流浪猫生存物语.x86_64       69,659,512 字节
exports/v1.6.1/linux/小白流浪猫生存物语.pck           1,069,040 字节
```

pck 核对（三平台同值）：`exports/` 命中 **0**、场景 **34**、i18n **2**、小白素材 **14**、
图标 **4**、`endings.json` **1**；比 v1.6 多 1,248 字节，正好是这一版的代码改动，没有新素材。
`icon.icns` 的 `ic07`（128×128）条目仍在。

**本轮踩到一个「假绿」，值得记下来**：用导出的 `.app` 带 `--path .` 跑 `window_probe` 也会
`RESULT PASS`——但那时加载的是源码树，pck 根本没参与。要验导出物必须站在包旁边、不带 `--path`
跑；此时 `tools/*.tscn` 会报 `Cannot open file`，因为 `exclude_filter` 挡得住资源、挡不住 `.gd`，
这是预期而不是回归。另外 pck 里的 `.gd` 是编译后的字节码，按标识符搜 `snap_window_size` 一定是 0，
不能拿它当「没打进包」的证据。导出包的实际冒烟用的是启动检查：

```bash
cd exports/v1.6.1/macos
./小白流浪猫生存物语.app/Contents/MacOS/小白：流浪猫生存物语 --headless --quit-after 90
# exit=0，日志除引擎版本行外无任何 ERROR
```

## 七、本版改动文件

| 文件 | 改动 |
|------|------|
| `scripts/core/GameManager.gd` | 窗口尺寸轮询 + `WINDOW_SNAP_FRAMES` + `pixel_scale_for()` + `work_area()` + 小屏不再留默认窗口 + `GAME_VERSION` → 1.6.1 |
| `scripts/core/SettingsManager.gd` | `snap_window_size()` / `_snap_target()` / `snap_target_for()` |
| `tools/window_probe.gd` | 断言重写为「窗口必须落在整数倍、客户区零黑边」，36 → 76 项 |
| `tools/ui_check.gd` | 贴合档位表 + 钉死档位不受工作区否决 + 稳定期与探针 `SETTLE_FRAMES` 的大小关系，1855 → 1871 项 |
| `AGENTS.md` / `README.md` / `exports/README.md` | 规范表、门禁数、版本号、FAQ 新增一条、已知限制新增一条 |
| `devlog/v12_窗口贴合与黑边修复/` | 本轮开发日志 |
| `devlog/制作流程与审查规范.md` / `devlog/快速参考卡片.md` / `devlog/README.md` | 门禁数与静默失败速查表 |
| `docs/美术风格规范.md` / `docs/Godot4 项目结构与技术实现.md` | 黑边规则与门禁计数 |

---

上一版：[v1.6](../v1.6/CHANGELOG.md)（设置系统 + 暂停菜单 + 小白图标 + 窗口变化重新适配）
