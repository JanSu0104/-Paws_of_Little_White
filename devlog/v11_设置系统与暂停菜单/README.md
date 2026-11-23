# v11 · 设置系统、暂停菜单与「画面不跟窗口」的根因

> 对应版本：**v1.6**（2026-11-18）
> 工具：Godot 4.4.stable（编辑器 + headless CLI + `--windowed` 截图自检）、Python 3（场景生成与路径穷举）
> AI 平台：Qoder Desktop AI 编程助手（代码、文档、验证脚本均由其完成，人工负责点检与审美判断）

---

## 一、这一版要解决什么

玩家侧的四条诉求，加一条工程侧：

1. 设置里要能调：键位、音量、分辨率、帧率、自动保存、打字机速度、语言（中/英）、字号、UI 缩放。
2. 游玩过程中要有一个菜单：存档 / 读档 / 打开设置 / 返回主界面 / 返回游戏。
3. 从这一版起，游戏图标用小白。
4. 实测 bug：拖窗口、改分辨率之后，**画面不跟着变**。
5. 工作区里所有文件互相对得上、不重复、不冲突（这是开源流程本身的要求）。

---

## 二、设置系统：先砍掉三个旋钮

初稿列了 12 个设置项，落地只有 9 类。被砍掉的三个不是「没时间做」，是**做了会打架**：

| 砍掉的旋钮 | 原因 |
|------------|------|
| 窗口尺寸预设（1280×720 / 1920×1080…） | 与「画面缩放」重复：窗口尺寸本来就等于 640×360 × 倍数，两个旋钮调同一个值必然互相覆盖 |
| `ui_scale`（`content_scale_factor`） | 它是在**裁**固定的 640×360 版式，不是放大。放大应该交给整数倍 stretch |
| 「拉伸填满」开关 | 直接违反美术硬规则「非整除比例加黑边，绝不拉伸」 |

保留的 9 类：语言、字号、画面缩放、全屏、帧率上限、三条音量、打字机速度、自动存档、键位。

### 几个实现上的坑（都是踩出来的）

- **`content_scale_stretch` 不是 4.4 的公开属性名**，只能用 `win.set("content_scale_stretch", 1)`
  设置、`win.get("content_scale_stretch")` 读取。写 `win.content_scale_stretch = 1` 在某些
  构建上能过，但探针读回来是 `Nil`，于是「设置生效了吗」根本查不到。
- **打字机的 `instant` 不是 0 秒**：时长 0 的 Tween 不可靠地触发完成回调，取 0.001s。
- **本地化不走 `.translation` 资源**：运行时用 `Translation.new()` + `add_message()` 现场注册。
  导出包里少导入一个 `.translation` 文件是静默的——UI 会整片变成 `set.tab.display` 这种键名。
- **读设置只接受已知键**：`load_settings()` 遍历 `DEFAULTS` 而不是遍历文件，手改的
  `settings.json` 塞不进引擎不认识的设置；每个值再过一遍 `_clamp_value()`。
- **键位重绑要摘掉旧归属**：`bind_event()` 先把同一个物理键从其它动作上删掉，
  否则一个键同时触发「推进对白」和「打开暂停」。
- **4.4 的 `InputMap` 没有 `action_set_keys/action_get_keys/action_clear`**，只有
  `erase_action/add_action/action_add_event`。写错名字 = 整个脚本 Parse Error =
  autoload 变 `Nil` = 游戏照常启动但没有任何设置。

---

## 三、「画面不跟窗口」的根因

**症状**：拖动窗口或切换显示器后，画面仍是旧倍率，黑边位置也不对。

**排查**：不是 `project.godot` 配错——配置一直是 `viewport` + `keep` + `integer`。真正的原因是
**倍数只在启动时算一次**：`GameManager.apply_window_size()` 在 `_ready()` 里跑一次，之后
屏幕尺寸变了没人重新算。

**修法**：`GameManager._process()` 轮询 `DisplayServer.screen_get_usable_rect(0).size`，
与上一帧记录的 `_last_screen_size` 不同就调 `SettingsManager.on_display_changed()` →
`_apply_display()` 重新走一遍策略。策略本身没变，变的是「谁来触发它」。

**怎么证明修好了**（这一步比修更重要）：headless 拿不到真实窗口，`content_scale_*` 只能读到
引擎「声称」的值。所以新增 `tools/window_probe.tscn`，在真窗口里读
**`Window.get_screen_transform()` 的基向量**——那是画面实际被放大的倍率，不是配置值。
它覆盖：

- 每个缩放档位（1/2/3/4/6）下窗口尺寸 = 基准 × 档位；
- 4 组非整除屏幕尺寸（1000×700 / 1366×768 / 2000×500 / 641×361）下 `scale.x == scale.y`、
  是整数、黑边居中；
- 人为把 `_last_screen_size` 改成 `(1,1)` 模拟换显示器，断言会重新适配到
  `BASE_VIEWPORT * _scale_fitting(usable)`。

**一个反向教训**：把 `project.godot` 的 `scale_mode` 改成 `fractional` 去「变异测试」这条门禁，
window_probe **没有变红**——因为运行时 `_apply_display()` 又把整数倍钉回去了。改成把
`SettingsManager.STRETCH_INTEGER` 设为 0 才如期失败。结论：**这个项目里有两处强制整数缩放，
配置文件那处会被运行时覆盖**，验证要打在运行时那处。

---

## 四、暂停菜单：覆盖层而不是换场景

`Esc` 打开的 `scenes/pause_menu.tscn` 是 `add_child` 进来的 `Control`，不是
`change_scene_to_file()`。两个原因：

1. 换场景会打断当前对白与打字机；
2. 设置面板与存读档列表要能压在暂停菜单**上面**，需要一个栈。

栈由 `GameManager` 管：`open_overlay()` / `close_top_overlay()` / `top_overlay()` /
`close_all_overlays()` / `ui_overlay_depth`。每个面板的 `_input()` 第一件事是
`if not GameManager.is_top_overlay(self): return`——否则设置面板开着时按一次 Esc
会把两层一起关掉。

6 个按钮：返回游戏 / 存档 / 读档 / **回到上一个选择** / 设置 / 返回主界面。

「回到上一个选择」是最容易做错的一个：`SceneController` 在展示选项前已经调过
`StateManager.snapshot_before_choice()`，回滚必须**状态和场景 ID 一起退**。只退状态的话，
玩家会站在已经做完决定的下一幕里，属性却退回决定之前——测试里就是靠这个断言抓出来的
（s2_03 选完 → 回滚 → 必须回到 s2_03 且 health/heart 回到快照值）。

键盘导航统一走 `scripts/ui/FocusNav.gd`（↑↓ 选择、Enter 确认、Esc 返回），
主菜单、设置、存读档、暂停菜单共用一套，不用每个面板重写一遍焦点链。

---

## 五、图标：必须和角色素材同源

图标不是单独画一张，而是从小白正面素材生成：

```bash
Godot --headless --path . --script res://tools/make_icon.gd -- \
      res://assets/sprites/xiaobai/xiaobai_front.png res://assets/icons/icon_128.png 128
```

这样改完小白重跑一次就同步，不会留一张来历不明、无法复现的 PNG，配色也仍在 9 色板内。
`export_presets.cfg` 三个平台的 `application/icon` **留空**，让它继承 `project.godot` 的
`application/config/icon`，Windows/macOS 导出时自行生成 .ico/.icns。
`ui_check` 有一条断言专门盯着图标不能退回 Godot 默认的 `res://icon.svg`。

---

## 六、这一版挖出来的五类问题

### 1. 同帧两次 `change_scene_to_file()` 会泄漏

`playtest` 跑完在退出时刷了一屏 RID / ObjectDB 泄漏报告。定位过程没有靠猜：写了个一次性
探针，分别用「一帧换一次」和「一帧换两次」跑同样的场景序列，前者对象数稳定，
后者每漏一个场景就多挂约 **12 个 Label + 5 个 ProgressBar**。

根因：Godot 4.4 只处理最后一次「待换场景」，前一个实例被摘出树却没人 `free()`。
触发点是测试里的 `_enter()` 先 `restart_run()`（内部会跳 s1_01）再跳目标场景。

防线做成两层：

- `tools/playtest.tscn` 在收尾时比较 ObjectDB 增量，上限 400（当前实测 76）；
- `tools/ui_check.gd` 断言每个场景 `beats` 非空——空 beats 的场景一进树就自走，
  等于玩家侧的同帧二次换场景。**数据层也能引发内存泄漏**，这是没预料到的。

### 2. 自动化全绿但画面是坏的

`ui_check`（当时 1846 项）、`playtest` 277 项、`window_probe` 36 项全绿之后，新加的
`tools/render_shot.tscn` 截出 4 张真窗口图，一看就发现暂停菜单的「第 1 天 · 第 1 幕」
被「返回游戏」按钮压掉半行。

根因是 `grow_vertical = 2`（both）：24px 标题的实际行高 35px 超过声明的 32px 框，
Label 就以中心为锚点向两边扩，把上下的邻居顶掉；而断言只查「不出画布」，查不出重叠。

修法：钉住生长方向（标题 `grow_vertical = 0`、列表 `= 1`），并在 `_test_pause_panel` 里
两两比对 `get_global_rect()`。**截图层不是锦上添花，它是唯一能发现这类问题的一层**——
所以它现在既是自动断言（矩形/颜色数/亮度），也强制人工看图。

### 3. pck 每发一版就胖一截

导出后按常规核对包体，发现 v1.6 的 pck 是 2,856,304 字节，而 v1.5 是 2,399,520——
每版涨约 0.4 MB，且没有任何新素材解释它。翻导出日志直接看到原因：

```
savepack: step 45: 保存文件：res://exports/v1.0/macos/…/icon.icns
savepack: step 46: 保存文件：res://exports/v1.1/macos/…/icon.icns
…（v1.3 / v1.4 / v1.5 / v1.6 各一条）
```

`export_filter="all_resources"` 会把 `res://` 下能被导入的文件全部打包，
而 `exclude_filter` 只写了 `tools/*`——于是**历次导出的 macOS `.icns` 被一轮轮卷进包里**，
每发新版就多一份，包体自我放大。字节级核对：v1.5 的 pck 里有 5 个 `exports/v1` 路径，
v1.6 里有 6 个。

修法：`exclude_filter="tools/*,res://tools/*,exports/*,res://exports/*"`（三个预设都改）。
重导后 pck 从 2,856,304 → **1,067,792 字节**，日志里 `res://exports/` 命中数为 0。
回归防线是 `ui_check` 新增的 `_test_export_presets()`：它读 `export_presets.cfg`，
断言三个预设都在、每个的 `exclude_filter` 同时含 `tools/` 与 `exports/`、
`application/icon` 若写了就必须存在（11 项）。

顺手确认「瘦身没削掉正片」：pck 内 `data/scenes/act*` 34 条、`data/i18n` 2 条、
`assets/sprites/xiaobai` 14 条、`assets/icons/icon_128.png` 4 条、`data/endings.json` 1 条，
三个平台的 pck 字节数一致。

### 4. 改了图标设置，exe 图标没变（引擎根本不写）

「从此版本起用小白当游戏图标」这条，macOS 好办：bundle 里的 `icon.icns` 由 Godot 从
`application/config/icon` 生成。验证不是看文件大小猜，而是把 icns 的 `ic07`（128×128 PNG）
解出来和源图比像素：v1.5 是 242 色、平均亮度 60.3（Godot 机器人），
v1.6 是 8 色、平均亮度 132.0，与 `assets/icons/icon_128.png` 的 16×16 灰度剪影逐格一致。

Windows 就麻烦了：`exports/v1.6/windows/*.exe` 的 `.rsrc` 段与 v1.5 **逐字节相同**
（sha1 `26805651de60883a`，144,896 字节）。三步排除法：

1. 把预设的 `application/icon` 从留空改成 `res://assets/icons/icon_128.png` 重导 → `.rsrc` 不变，
   日志里没有任何 icon 相关报错；
2. 换成一个合法的单入口 `.ico`（128×128 PNG 压缩条目）重导 → 产出的 exe 与导出模板
   **整文件相同**（sha1 `bb26d689340f3b0b`，97,496,576 字节）；
3. `binary_format/embed_pck=true` 再导一次 → exe = 模板 + 追加的 pck，`.rsrc` 仍是模板那份。

结论：**Godot 4.4 的 Windows 桌面导出不会改写 exe 的资源段**，`application/icon` 对
「文件管理器里的 .exe 图标」不起作用（它作用于编辑器/安装器路径）。所以 Windows 端的
Explorer 图标仍是模板自带的 Godot 图标；要换只能借外部 PE 资源工具改写，本机无法验证，
没有做。运行时窗口/任务栏图标走的是 pck 里的项目图标，这条在 Windows 上未实测。
把结论写进「已知限制」而不是假装改好了。

### 5. 四个结局写好了却打不到（数据侧）

`tools/reachability.py` 穷举 294,912 条选择路径，改动前只有 **5/9** 结局可达：四个结局加上
第七幕本身是**结构上摸不到的**——不是概率低，而是根本没有路。三类根因，缺一不可：

| 根因 | 表现 | 修法 |
|------|------|------|
| 心软收支不足 | `EndingJudge` 的门槛是 25 / 40 / 55 / 70，但改之前所有正向 `npc.heart` 收支加起来够不到 `>= 55`，那条分支永远为假 | 重排各幕收支（s1_01 +25 让 ≥25 第一幕就能摸到、s3_04 +15、s4_01 +12、s5_02 +10…），最高可摸到 **77**，四个档位全部可达 |
| 标记没人生产 | `opened_window` / `called_help` 出现在结局条件里，但 34 个场景的 `flags_add` 加一遍没有它们；s6_04 读 `flags.opened_window` 于是永远为假 | 把生产点钉在 **s6_03**（人类视角回照）的三个 `variants.effects` 上：`heart >= 70` → `called_help`，`55 <= heart < 70` → `opened_window`，`< 55` → `ignored`。区间互斥，所以一次只叠一段文本 |
| 尾声路由缺失 | 判定出结局后没人决定播哪幕 s7_0x，第七幕 8 个场景全成孤儿 | `data/endings.json` 每条加 `epilogue` 字段（`s7_01`…`s7_08`），`GameManager.epilogue_scene()` 按判定结果路由；尾声再遇 `ending_demo` 时不再自跳，直接进结局画面 |

顺带把 `fear_human` 记进「已知限制」：s4_03 会加这个标记，但没有任何 `condition` 或结局读它，
「信任线关闭」没落地——**这是没做完，不是 bug**，写下来比留个看起来生效的标记更诚实。

改完 `reachability` 报 **8/9**（`granny_home` 146,464 条、`street_bond` 83,968、`cat_leader_end`
22,276、`traveler` 23,060、`survivor` 12,680、`missed_window` 3,456、`adopted` / `rescue` 各 1,024–1,984）。
唯一不可达仍是 `death`：没有随时间掉血/掉体力的生存钟，最低只到 health 60 / stamina 25。

**这一类问题的教训是「工具层要有一层是穷举」**：`ui_check` 查得出引用完整、`playtest` 走得通
主线，两者都无法回答「这条分支有没有路能到」。改 `data/` 的 flag 或门槛之后必须跑
`python3 tools/reachability.py`，它返回码非 0 就是有结局打不到。

---

## 七、文档一致性：把「说过但没做」的清理掉

这一版顺手做了一次全工作区对账，改掉的典型漂移：

| 漂移 | 处理 |
|------|------|
| `AGENTS.md` / 技术文档仍列 `EventBus` 为 autoload | 实际只有 4 个：GameManager / StateManager / DataLoader / SettingsManager；EventBus 在 v1.3 就删了 |
| 设计文档写场景级 `unlock: {flags, vars, 心软}` | 实现没有这个字段，门槛挂在 `choices[i].condition`；在文档里标成「设计稿写法」并给出真实 schema |
| `beats` 示例写成对象数组 | 实际是字符串数组 |
| `cam: echo / cutaway` | 实际值 `cat / human_pov / monitor`（`memory`、`bird` 预留未用） |
| 心软表 s1_01 写 +10 | 实际 +25（为了让 ≥25 阈值第一幕就能摸到），表改成实测口径并注明由自检核对 |
| 「27 个场景」 | 实际 34（26 主线 + 8 尾声） |
| `determine_ending()` / `_apply_window_size()` | 实际 `EndingJudge.judge()`（static）/ `apply_window_size()` |
| 文档链接 `…物语 - 剧情脚本.md` | 真实文件名没有空格，链接是坏的 |
| 「326 项断言」 | v1.6 时 1855 静态 + 277 动态 + 36 真窗口 + 18 截图（v1.6.1 起为 1871 + 277 + 76 + 18，见 [v12](../v12_窗口贴合与黑边修复/README.md)） |
| 技术文档里的 v1.0 设计稿代码 | 不逐段重写，改为加「实现差异（v1.6 校订）」对照表 |

删掉的死代码：`scripts/ui/DialogueUI.gd`、`scripts/ui/ChoiceUI.gd`（v07 草稿的拆分方案，
除自身 `class_name` 外从未被任何场景或脚本引用），以及 Godot 默认 `icon.svg`
（`project.godot` 的 `application/config/icon` 已指向 `assets/icons/icon_128.png`）。
静态自检里有一项会遍历 `scripts/` 下每个 `.gd` 断言其可编译，所以删掉 2 个死脚本会让计数
-2；随后补上的导出打包门禁（见下一节）+11：**1846 → 1844 → 1855**。数字变化是清理与补门禁
的结果，不是回归。

---

## 八、诚实的边界（不要当成 bug 反复查）

| 现象 | 原因 |
|------|------|
| `death` 结局打不到 | 没有随时间掉血/掉体力的生存钟。`tools/reachability.py` 穷举 294,912 条路径，最低只到 health 60 / stamina 25。保留为兜底失败结局 |
| `fear_human` 标记写了但没作用 | s4_03 会加标记，但没有任何 `condition` 或结局读它，「信任线关闭」没落地 |
| `ignored` 标记同样只写不读 | s6_03 心软 < 55 的 variant 加它，作用是把三个 variant 的区间钉成互斥；没有结局消费它 |
| s6_04「走向公园」效果为空 | 有意的「无路可选」节拍 |
| s7_07 / s7_08 的 beats 与结局 `cat_text` 文字重复 | 尾声三句就是结局卡文案拆开的句子，会先演一遍再读一遍；改文案涉及剧本，留待作者确认 |
| 场景正文仍是中文 | UI 文案与结局文本已双语；正文英文要逐场景补 `beats_en` |
| 全屏切换只能手测 | `--windowed` 自检会抢屏幕，headless 拿不到真实窗口 |
| Windows 的 `.exe` 文件图标仍是 Godot 机器人 | 4.4 的 Windows 导出不改写 exe 资源段，`application/icon` 无效（实测见上一节第 4 条）。macOS 的 `.icns` 与包内项目图标都是小白，已像素级核对 |
| `tools/*.gd` 会出现在导出 pck 里 | Godot 对 `.gd` 无条件打包，`exclude_filter` 只挡资源文件（合计约 90 KB，不会被执行） |

---

## 九、产出物

- `scripts/core/SettingsManager.gd`（autoload）· `scripts/ui/SettingsUI.gd` · `scenes/settings.tscn`
- `scripts/ui/PauseMenuUI.gd` · `scenes/pause_menu.tscn`
- `scripts/ui/SaveLoadUI.gd` · `scenes/save_load.tscn` · `scripts/ui/FocusNav.gd`
- `data/i18n/zh.json` · `data/i18n/en.json`
- `assets/icons/icon_128.png` + `tools/make_icon.gd`
- 新验证层：`tools/playtest.gd/.tscn`、`tools/window_probe.gd/.tscn`、`tools/render_shot.gd/.tscn`、
  `tools/reachability.py`
- `ui_check` 从 326 项扩到 1855 项（含新的 `_test_export_presets()` 打包门禁）
- `export_presets.cfg`：`exclude_filter` 补 `exports/*`，Windows/Linux 预设显式写
  `application/icon=res://assets/icons/icon_128.png`
- 数据侧：`data/endings.json` 每条补 `epilogue` 字段 + 中英双语文案；`data/scenes/` 27 个文件
  重排心软收支与标记生产点（s6_03 三个互斥 variant 是 `called_help` / `opened_window` /
  `ignored` 的唯一来源）

**验收**：`ui_check` 1855/0、`playtest` 277/0（对象增量 76/400）、`window_probe` 36/0、
`render_shot` 18/0 + 4 张图目视确认、`gen_scenes.py --check` 无漂移、`reachability` 8/9。

---

## 十、给下一个做设置系统的人

1. **先定「这个旋钮和已有旋钮是不是同一个东西」**，再决定要不要加。三个被砍的旋钮都是
   初稿里看着合理、算过之后发现重复的。
2. **设置项的验证要打在运行时那层**，不是配置文件那层——配置文件会被运行时覆盖。
3. **读档只接受已知键 + 逐键 clamp**，`settings.json` 是用户可以自己改的文件。
4. **覆盖层要有栈和「谁是最上面」的判据**，否则 Esc / 方向键会穿透到身后的面板。
5. **截图层要留**。「自动化全绿 + 画面是坏的」是真实发生过的，而且只有看图能发现。
