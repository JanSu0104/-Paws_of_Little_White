# v1.6 更新日志

**日期：** 2026-11-18
**类型：** 小版本更新（设置系统 + 游玩内暂停菜单与存读档回滚 + 小白游戏图标 + 三项静默 bug 修复）

（工具：Godot 4.4.stable 编辑器与 headless 命令行导出、`--windowed` 真窗口截图自检、Python 3
场景生成与选择路径穷举脚本；AI 平台：Qoder Desktop AI 编程助手——代码、数据、文档、验证脚本
均由其完成，人工负责点检与审美判断）

---

## 一、设置系统（9 类，`SettingsManager` autoload）

入口：主菜单「设置」，或游玩中按 Esc 打开暂停菜单再点「设置」。持久化到
`user://settings.json`，带 `schema` 版本号；读档只接受 `DEFAULTS` 里已知的键，每个值再过
一遍 `_clamp_value()`，非法值回落默认——`settings.json` 是用户可以自己改的文件。

| 类别 | 取值 | 落地方式 |
|------|------|----------|
| 语言 | `zh` / `en` | 运行时 `Translation.new()` + `add_message()` 现场注册，不走 `.translation` 资源 |
| 字号 | `small` / `normal` / `large` | `FONT_TABLE` 三档 × 8 类绝对像素，控件显式 `add_theme_font_size_override()` |
| 画面缩放 | `auto` / 1 / 2 / 3 / 4 / 6 | 映射到 `GameManager.apply_window_size()` 的整数倍策略，上限 `MAX_PIXEL_SCALE = 6` |
| 全屏 | 开 / 关 | `DisplayServer.window_set_mode()` |
| 帧率上限 | 不限 / 30 / 60 / 120 / 144 | `Engine.max_fps` |
| 音量 | Master / BGM / SFX，0–100 步进 5 | 直接映射 `AudioServer.set_bus_volume_db()`（总线来自 `audio/default_bus_layout.tres`） |
| 打字机速度 | `slow` / `normal` / `fast` / `instant` | `instant` 取 0.001s 而非 0——时长为 0 的 Tween 不可靠地触发完成回调 |
| 自动存档 | 开 / 关 | `user://auto_save.json`，`AUTO_SLOT = -1`，与 5 个手动槽分开 |
| 键位重绑 | 4 个可重绑动作 | `bind_event()` 先把同一个物理键从别的动作上摘下来 |

**三个旋钮是有意砍掉的**，别加回来：窗口尺寸预设（与「画面缩放」重复，窗口就是基准 × 倍数）、
`ui_scale`（`content_scale_factor` 只会裁掉固定的 640×360 版式而不是放大）、「拉伸填满」
（直接违反美术硬规则「非整除比例加黑边，绝不拉伸」）。

## 二、游玩内暂停菜单 + 存档 / 读档 / 回滚

`scenes/pause_menu.tscn` + `scripts/ui/PauseMenuUI.gd`，Esc 打开。6 个按钮：
返回游戏 / 存档 / 读档 / 回到上一个选择 / 设置 / 返回主界面。

- **覆盖层是 `add_child` 进来的 `Control`，不是换场景**：换场景会打断当前对白与打字机，
  而设置面板和存读档列表要能压在暂停菜单**上面**。栈由 `GameManager.open_overlay()` /
  `close_top_overlay()` / `ui_overlay_depth` 管；Esc 只关最上面那层，判据是
  `GameManager.is_top_overlay(self)`——否则设置面板开着时一次 Esc 会把两层都关掉。
- **回滚状态与场景一起退**：`StateManager.snapshot_before_choice()` 在选择展示前拍快照，
  `rollback_to_last_choice()` 恢复 `user://choice_snapshot.json`。只回退状态会让玩家站在
  已经做完决定的下一幕里、属性却退回决定之前（playtest 用 s2_03 专门盯这条）。
- **键盘导航**统一走 `scripts/ui/FocusNav.gd`：↑↓ 选择、Enter 确认、Esc 返回，
  主菜单 / 设置 / 存读档 / 暂停菜单共用一套焦点链。

## 三、中英文本地化

`data/i18n/zh.json` + `en.json`（各 104 键，键集必须一致，`ui_check` 逐键比对）。UI 文案全部
覆盖；结局文本的双语走 `data/endings.json` 的 `title_en` / `cat_text_en` / `echo_text_en`
字段（9 个结局全齐）。场景正文仍是中文，JSON 里可写 `beats_en` / `text_en` / `speaker_en` /
`time_en`，缺任一个就回落中文。不走 `.translation` 资源的原因：导出包里少导入一个文件是
**静默**的，UI 会整片变成 `set.tab.display` 这种键名。

## 四、游戏图标换成小白（本版本起）

`assets/icons/icon_128.png`（128×128 RGBA）由 `tools/make_icon.gd` 从小白正面素材生成，
仍在 9 色板内、可复现：

```bash
Godot --headless --path . --script res://tools/make_icon.gd -- \
      res://assets/sprites/xiaobai/xiaobai_front.png res://assets/icons/icon_128.png 128
```

`project.godot` 的 `application/config/icon` 指向它，Godot 默认 `icon.svg` 已删除；
`ui_check` 有断言盯着图标不能退回默认值。macOS 的 `Contents/Resources/icon.icns` 由引擎生成，
已解出 `ic07`（128×128 PNG）与源图逐像素核对（v1.5 是 242 色、平均亮度 60.3 的机器人；
v1.6 是 8 色、132.0 的小白）。

**Windows 的 `.exe` 文件图标仍是 Godot 机器人**：4.4 的 Windows 桌面导出不改写 exe 资源段
（实测 `.rsrc` 与 v1.5 逐字节相同，`embed_pck=false` 时产出的 exe 与导出模板整文件同哈希）。
`application/icon` 对它无效，要换只能借外部 PE 资源工具，本机没有 Windows 可跑，没有做。
已写进「已知限制」而不是假装改好了。

## 五、修复：调整窗口 / 换显示器后画面不重新适配（实测 bug）

**根因**不是 `project.godot` 配错（一直是 `viewport` + `keep` + `integer`），而是倍数只在启动时
算一次。修法是 `GameManager._process()` 轮询 `DisplayServer.screen_get_usable_rect(0).size`，
变化时调 `SettingsManager.on_display_changed()` → `_apply_display()` 重新走一遍整数倍策略。

验证没有看引擎「声称」的值：新增 `tools/window_probe.tscn`（36 项），在真窗口里读
`Window.get_screen_transform()` 的基向量——那是画面实际被放大的倍率。覆盖每个缩放档位、
4 组非整除屏幕尺寸的黑边居中与 `scale.x == scale.y`，以及人为改屏幕尺寸后的重新适配。

## 六、修复：导出包体每发一版就胖一截

`export_filter="all_resources"` 会把 `res://` 下能被导入的文件全部打包，而 `exclude_filter`
原来只写了 `tools/*`——于是 **`exports/` 里历次导出的 macOS `icon.icns` 被一轮轮卷进 pck**。
导出日志直接可见（`savepack: step 45: 保存文件：res://exports/v1.0/macos/…/icon.icns` 等 6 条）。

修法：三个预设的 `exclude_filter` 补 `exports/*,res://exports/*`。pck 从 2,856,304 →
**1,067,792 字节**，包内 `res://exports/` 命中数 0。回归防线是 `ui_check` 新增的
`_test_export_presets()`（11 项：三个预设都在、每个都排除 `tools/` 与 `exports/`、
预设里显式写了的图标路径必须存在）。顺带确认没削掉正片：`data/scenes/act*` 34 条、
`data/i18n` 2 条、`assets/sprites/xiaobai` 14 条、`assets/icons/icon_128.png` 4 条、
`data/endings.json` 1 条，三平台 pck 字节数一致。

`tools/*.gd` 仍会进包（Godot 对脚本无条件打包，`exclude_filter` 只挡资源），12 个文件约 90 KB，
不会被执行——已知取舍。

## 七、数据：让写好的结局真能打到了

改动前 `tools/reachability.py` 穷举 294,912 条选择路径只有 **5/9** 结局可达：四个结局加第七幕
本身根本没有路。三类根因：

1. **心软收支不足**——门槛是 25 / 40 / 55 / 70，但改之前够不到 `>= 55`。重排各幕收支
   （s1_01 +25、s3_04 +15、s4_01 +12、s5_02 +10…）后最高可摸到 77，四档全可达。
2. **标记没有生产点**——`opened_window` / `called_help` 出现在结局条件里，但没有任何
   `flags_add` 生产它们。把生产点钉在 s6_03（人类视角回照）的三个互斥 `variants.effects` 上：
   `heart >= 70` → `called_help`、`55 <= heart < 70` → `opened_window`、`< 55` → `ignored`。
3. **尾声没有路由**——`data/endings.json` 每条补 `epilogue` 字段（s7_01…s7_08），
   `GameManager.epilogue_scene()` 按判定结果跳对应尾声；尾声再遇哨兵 `ending_demo` 时不再
   自跳，直接进结局画面。

现在 **8/9 可达**（`granny_home` 146,464 条、`street_bond` 83,968、`traveler` 23,060、
`cat_leader_end` 22,276、`survivor` 12,680、`missed_window` 3,456、`adopted` 1,984、
`rescue` 1,024）。唯一不可达仍是 `death`：没有随时间掉血/掉体力的生存钟，最低只到
health 60 / stamina 25，保留为「体力耗尽」的兜底失败结局。

## 八、清理与全工作区对账

- 删死代码：`scripts/ui/DialogueUI.gd`、`scripts/ui/ChoiceUI.gd`（v07 草稿的拆分方案，
  除自身 `class_name` 外从未被引用）、Godot 默认 `icon.svg`。
- 修文档漂移：`EventBus` 仍被列为 autoload（v1.3 就删了，实际只有 4 个）、场景级 `unlock`
  字段（实现没有，门槛挂在 `choices[i].condition`）、`beats` 示例写成对象数组、
  `cam: echo / cutaway`（实际 `cat / human_pov / monitor`）、「27 个场景」（实际 34）、
  `determine_ending()` / `_apply_window_size()`（实际 `EndingJudge.judge()` /
  `apply_window_size()`）、坏掉的带空格文件名链接、断言计数。
- 同步更新 `AGENTS.md` / `README.md` / `exports/README.md` / `docs/` / `devlog/`，
  新增 `devlog/v11_设置系统与暂停菜单/`。

## 九、验证层与验收

| 命令 | 结果 |
|------|------|
| `Godot --headless --path . res://tools/ui_check.tscn` | `SUMMARY checks=1855 failures=0` / `RESULT PASS` |
| `Godot --headless --path . res://tools/playtest.tscn` | `checks=277 scenes=34 failures=0`，对象增量 76（上限 400） |
| `Godot --path . --windowed res://tools/window_probe.tscn` | `checks=36 failures=0` |
| `Godot --path . --windowed res://tools/render_shot.tscn` | `checks=18 failures=0` + 4 张图目视确认 |
| `python3 tools/gen_scenes.py --check` | `drift: 0` |
| `python3 tools/reachability.py` | 8/9（`death` 不可达，见第七节） |

静态自检从 v1.5 的 326 项扩到 1855 项；本版新增四个验证层：`playtest`（真按按钮、真换场景、
真存读档回滚 + ObjectDB 泄漏上限）、`window_probe`（真窗口倍率）、`render_shot`（渲染截图）、
`reachability`（穷举选择路径）。

截图层发现过一个自动化查不出的问题：暂停菜单的「第 1 天 · 第 1 幕」被「返回游戏」按钮压掉半行，
而矩形断言当时只查「不出画布」。根因是 `grow_vertical = 2`（both）——文字比声明框高时以中心为
锚点向两边扩。修法是钉住生长方向 + 两两比对 `get_global_rect()`。

## 十、导出产物

| 平台 | 文件 | 校验 |
|------|------|------|
| Windows | `windows/小白流浪猫生存物语.exe` 97,496,576 字节 + `.pck` 1,067,792 | `PE32+ executable` |
| macOS | `macos/小白流浪猫生存物语.app`（`Contents/MacOS/*` universal）+ `Contents/Resources/icon.icns` 389,147 + `.pck` 1,067,792 | `Mach-O universal binary [x86_64 arm64]`，`ic07` 与源图逐像素一致 |
| Linux | `linux/小白流浪猫生存物语.x86_64` 69,659,512 字节 + `.pck` 1,067,792 | `ELF 64-bit` |

三个平台 pck 字节数一致，包内 `res://exports/` 命中 0。

## 十一、已知限制（本版）

| 现象 | 原因 / 处理 |
|------|-------------|
| `death` 结局打不到 | 没有生存钟；保留为兜底失败结局，要真做得重新平衡 34 个场景的收支 |
| Windows `.exe` 文件图标仍是 Godot | 4.4 不改写 exe 资源段，需外部 PE 工具，本机未验证 |
| `fear_human` / `ignored` 只写不读 | 没有任何 `condition` 或结局消费它们；「信任线关闭」没落地，需在后续场景补门槛 |
| s6_04「走向公园」效果为空 | 有意的「无路可选」节拍 |
| s7_07 / s7_08 的 beats 与结局 `cat_text` 文字重复 | 尾声三句就是结局卡文案拆开的句子；改文案涉及剧本，留待作者确认 |
| 场景正文仍是中文 | UI 与结局文本已双语，正文要逐场景补 `beats_en` |
| 全屏切换只能手测 | `--windowed` 自检会抢屏幕，headless 拿不到真实窗口 |
| `tools/*.gd` 在导出 pck 里 | Godot 对 `.gd` 无条件打包（约 90 KB，不会被执行） |

---

## 给创作者的话

这一版绝大部分工作量花在「看起来正常其实是空的」这类静默失效上：一个不存在的 API 名会让
整个脚本编译失败，而游戏照常启动；一个没生产的标记会让一个结局永远打不到，而所有流程测试
都是绿的。所以每条修复都配了一层能把它变红的验证——包括把它故意改坏一次来确认门禁有效。
完整过程见 [devlog/v11_设置系统与暂停菜单/README.md](../../devlog/v11_设置系统与暂停菜单/README.md)。
