# v1.7 更新日志

**日期：** 2026-11-18
**类型：** 规则反转版（把 v1.6.1 的「窗口必须锁死在整数倍」推翻，改成「画面跟着窗口走」）

（工具：Godot 4.4.stable 命令行导出 + `--windowed` 真窗口自检 `tools/window_probe.tscn`
（读 `Window.get_screen_transform()` 拿实际画面倍率与偏移，不用截图量边）、Python 3 无第三方依赖；
AI 平台：Qoder Desktop AI 编程助手——代码、验证、文档均由其完成，人工负责实测点检与审美判断）

---

## 一、v1.6.1 那一版是错的

用户给的六张运行截图里有四种现象，指向的是**同一个设计错误**，不是四个 bug：

| 截图里的现象 | v1.6.1 的规则怎么造成的 |
|-------------|----------------------|
| 窗口里一圈黑边，画面没铺满客户区 | 这是 v1.6.1 要修的那个现象，它选的手段是「把窗口收回到基准整数倍」 |
| 只能用 640×360 / 1280×720 / 1920×1080 / 2560×1440 / 3840×2160 这几种尺寸，拖别的尺寸手就松开后又弹回去 | 吸附逻辑对**每一个**停下来的窗口尺寸生效，玩家拖到什么都会被收回网格 |
| 1× 档小到看不清 | 本机是 Retina，`Window.size` 与 `DisplayServer.screen_get_size()` 同为**物理像素**（实测屏 3024×1964），1 张画布 = 640×360 物理 = 320×180 逻辑点，16px 正文只剩 8pt |
| 选 6× 之后设置面板右半边没了，页脚写着「当前 4× · 窗口 3840 × 1684」 | 代码向系统要 3840×2160，屏幕只有 3024 宽；macOS **只夹高度不夹宽度**，于是窗口横向越界、画布按 1684 算出的倍率居中，面板裁在屏幕外 |

用户的话：「想办法让这个窗口几乎调整成什么比例分辨率都可以正常玩，**不是强迫用户只能用这几个比例**」。

所以这不是「自检没抓住」——v1.6.1 的四条门禁全绿。是**规范本身把玩家能接受的行为写死了**，
门禁忠实地守着一个错误的规则。这一版连规则一起改。

## 二、新规则：窗口归玩家，画面跟着走

设置项 `scale_step` 原来是 `auto` / 1 / 2 / 3 / 4 / 6，现在是三个明确的档：

| 档位 | 谁决定窗口尺寸 | 画面倍率 | 客户区里的黑边 |
|------|--------------|---------|--------------|
| **`fit` 自适应（默认）** | 玩家 | 分数倍，放大到刚好填满窗口一条边 | 窗口不是 16:9 时有，短边居中 |
| `int` 整数倍 | 代码：把窗口收到 ≤ 当前尺寸的最大整倍 | 整像素 | 无（v1.6.1 那一套，降为可选） |
| `1` / `2` / `3` / `4` / `6` 钉死 | 代码：基准 × 倍数，**先按比例夹进工作区** | 放得下 = 整像素；放不下 = 退回分数倍 | 无 |

**代码不再因为「不是整数倍」而动玩家的窗口。**会 `set_size()` 的只剩两种情况：`int` / 钉死档，
以及**窗口比工作区还大**——那种尺寸画面必然有一部分在屏幕外、标题栏也够不着，玩家反而没办法，
所以 `clamp_keep_ratio()` 按比例夹回来（保持形状，只缩不改比例）。

决策全部收进纯函数，headless 也能表格化断言：

| 函数 | 职责 |
|------|------|
| `SettingsManager.window_target_for(current, step, work)` | 唯一出口：这个档位下窗口该是多大 |
| `SettingsManager.uses_grid(step, work)` | 该档在这块屏幕上用整像素还是分数倍 |
| `SettingsManager.pinned_size_for(step, work)` | 钉死档的目标尺寸（已夹） |
| `SettingsManager.clamp_keep_ratio(want, work)` | 超界时按比例缩，绝不越界 |
| `SettingsManager.settle_window_size(size)` | 原 `snap_window_size()`：稳定期之后按上面四条决定动不动窗口 |
| `SettingsManager._apply_display()` | 档位 → `content_scale_size/mode/aspect/stretch` + 目标窗口 |

`snap_window_size()` / `snap_target_for()` 直接删掉，不留兼容壳。旧 `settings.json` 里的
`"scale_step": "auto"` 已不在 `SCALE_STEPS` 里，`_clamp_value()` 自动回落到 `fit`。

## 三、绿灯最大化不该被撤销

v1.6.1 的 `snap_window_size()` 在 maximized 态会先 `set_mode(MODE_WINDOWED)` 再 `set_size()`
——因为它必须把窗口改成整数倍。结果玩家点绿灯，窗口弹回普通尺寸。
`fit` 档下 `settle_window_size()` 对 maximized / minimized 窗口**直接返回 false**，
窗口归系统管；只有 `int` 档（玩家明确要求整像素网格）才退回普通窗口再改尺寸。

## 四、单位这件事是实测出来的，不是推的

`Window.size` 与 `DisplayServer.screen_get_size()` / `screen_get_usable_rect(0).size`
**在本机是同一单位**（物理像素），所以「拿工作区夹一道」可以直接比大小。三组实测：

```
要 (1000, 700)  → size (1000, 700)   | 屏 3024×1964 工作区 3024×1740 | 倍率 (1.5625, 1.5611) | origin (0, 69)
要 (2560, 1440) → size (2560, 1440)  |                                | 倍率 (4.0, 4.0)       | origin (0, 0)
要 (6048, 3480) → size (3024, 842)   | ← macOS 自己夹的，不是代码      | 倍率 (2.3375, 2.3389) | origin (764, 0)
```

第三条顺带回答了「超出屏幕会怎样」：系统夹成 3024×842 这个又扁又宽的窗口之后，画布按
2.3375 倍画成 1496×842、左右各留 764px——**整张画面完整可见、没变形**，这就是 `fit` 该有的表现。

顺带记一个 4.4 的坑：`get_screen_transform()` 的横竖倍率在分数倍下**天然不相等**
（1.5625 vs 1.5611）。原因是引擎先把画布尺寸取整到整像素（1000×562 而不是 1000×562.5）。
所以「有没有被拉伸」不能比两个浮点，要看**画布还是不是 16:9**，容差 1 个基准像素。

## 五、先写失败的断言，再改代码

`tools/window_probe.gd` 的断言整体重写。旧探针的三条不变量（`窗口 - 基准×倍数 == 0`、
`origin == (0,0)`、倍率是整数）保留但**只在 `int` 档调用**；新增通用不变量
`_test_visible()`：画面倍率 > 0、画布仍是 16:9、整张画布落在客户区内、且**恰好填满一条边**
（两条边都没填满 = 倍率没跟着窗口走，就是 v1.6 那个 bug）。

六个用例：`_test_fit_any_window()`（8 种拖拽尺寸，含 2000×500 极扁、900×1200 竖屏、500×300
比一整张画布还小，另加「比屏幕还大必须被夹回来」）、`_test_fit_resists_snap()`（等两轮稳定期
之后窗口还是玩家那一个、倍率还是小数——**这条就是 v1.6.1 的回归线**）、`_test_pinned_steps()`
（越界档必须退回分数倍而不是撑出屏幕）、`_test_int_mode()`、`_test_zoom_button()`、
`_test_display_change()`。

首跑 167 项 / 6 失败，其中 4 条是断言自己写错（上面那个横竖倍率容差），2 条是 v1.6.1 遗留预期：
「换显示器之后整数倍档要放大到铺满新屏幕」。这条判掉了——**那等于替玩家做决定**。现在的判据是
「夹进新工作区 + 落在网格上」，不要求变大。

## 六、其它同步改动

| 位置 | 改动 |
|------|------|
| `project.godot` | `window/stretch/scale_mode`：`integer` → `fractional`（运行时会按档位再改 `content_scale_stretch`，配置值只决定启动那一帧） |
| `scripts/ui/SettingsUI.gd` | 页脚原来 `int(round(scale))` 把 1.56 倍显示成 2 倍；改成小数显示 `%.2f`、整数才显示整数 |
| `data/i18n/zh.json` / `en.json` | 删 `set.scale_auto`，加 `set.scale_fit`（自适应 / Fit window）与 `set.scale_int`（整数倍 / Whole pixels）；`set.display_now` 改成「当前 %s× · 窗口 %d × %d」。键数 104 → 105，两张表键集仍逐键相同 |
| `tools/ui_check.gd` | `_test_project_scaling()` 期望 `fractional`；`_test_pixel_scale_policy()` 重写：默认档必须是 `fit`、7 种拖拽尺寸在 `fit` 下原样保留、越界必须按比例夹、每个钉死档不得超出工作区且 `uses_grid()` 与「放不放得下」一致、旧的 8 条吸附用例改走 `window_target_for(…, SCALE_INT, …)` |
| `tools/playtest.gd` | 档位轮一遍改成 `["fit","int","2","3"]`，并断言 `content_scale_stretch` 跟着档位走（自适应 = 分数倍，其余 = 整像素） |

## 七、验证

| 门禁 | 命令 | 结果 |
|------|------|------|
| 静态自检 | `Godot --headless --path . res://tools/ui_check.tscn` | `SUMMARY checks=1896 failures=0` → `RESULT PASS`（1871 → 1896） |
| 动态可玩性 | `Godot --headless --path . res://tools/playtest.tscn` | `checks=283 failures=0`、ObjectDB growth=65（上限 400）→ `RESULT PASS`（277 → 283） |
| 真窗口 | `Godot --path . --windowed res://tools/window_probe.tscn` | `WINDOW checks=166 failures=0` → `RESULT PASS`（76 → 166） |
| 渲染截图 | `Godot --path . --windowed res://tools/render_shot.tscn` | `RENDER checks=18 failures=0` → `RESULT PASS`，4 张图肉眼复核 |
| 场景漂移 | `python3 tools/gen_scenes.py --check` | `drift: 0` |
| 结局可达性 | `python3 tools/reachability.py` | 8/9 可达（`death` 仍缺生存钟），与本版无关 |

**为什么 4 张截图仍然算数**：`render_shot` 截的是 640×360 画布的 1× 画面。窗口尺寸只改变画布的
缩放与短边留白，**版式与 1× 完全一致**，所以「文字被按钮压住」那一类问题在任何窗口尺寸下都会
同样出现、也同样被这 4 张图抓到。缩放维度本身由 `window_probe` 的 166 项数值断言负责。

## 八、导出与包体核对

三平台 `--export-release` 命令行导出，三份日志 0 条 ERROR：

```
exports/v1.7/windows/小白流浪猫生存物语.exe        97,496,576 字节（与导出模板同，见已知限制）
exports/v1.7/windows/小白流浪猫生存物语.pck         1,069,824 字节
exports/v1.7/macos/小白流浪猫生存物语.app           （pck 1,069,824 字节）
exports/v1.7/linux/小白流浪猫生存物语.x86_64       69,659,512 字节
exports/v1.7/linux/小白流浪猫生存物语.pck           1,069,824 字节
```

pck 核对（三平台同值）：`res://exports/` 命中 **0**、场景 **34**、i18n **2**、小白素材 **14**、
图标 **4**、`endings.json` **1**；比 v1.6.1 多 784 字节，对应这一版的脚本与文案改动，没有新素材。
导出包冒烟：站在 `exports/v1.7/macos/` 里、**不带 `--path`** 跑
`./小白流浪猫生存物语.app/Contents/MacOS/小白：流浪猫生存物语 --headless --quit-after 90`
→ exit 0，日志除引擎版本行外无任何 ERROR。

## 九、这一版的取舍（写清楚，别当 bug 反复查）

| 现象 | 原因 | 处理 |
|------|------|------|
| 自适应档像素不是绝对锐利 | 「窗口随便拖」与「每个素材像素严格对齐整数格」数学上不能同时成立 | v1.7 的选择：玩家需求优先。要绝对锐利切「整数倍」档或钉一档 |
| 非 16:9 窗口短边有黑边 | `aspect=keep` 绝不拉伸，这是美术硬规则 | 保持。判据是「恰好填满一条边」，两条边都没填满才算 bug |
| 窗口比屏幕大时会被改小 | 那种尺寸画面在屏幕外、标题栏够不着 | 保持，且**只**在这一种情况动窗口；按比例夹，不改形状 |
| 全屏切换仍只能手测 | `--windowed` 自检会抢屏幕，headless 拿不到真实窗口 | `window_probe` 覆盖窗口态，全屏靠人工 |
| Windows `.exe` 的文件图标仍是 Godot 机器人 | 4.4 桌面导出不改写 exe 资源段（v1.6 实测：`embed_pck` 两种取值下 exe 与模板逐字节相同） | 已知引擎限制，需外部 PE 资源工具，本机无 Windows 未验证 |

上一版：[v1.6.1](../v1.6.1/CHANGELOG.md)（窗口整数倍吸附——**本版已推翻该规则**）
