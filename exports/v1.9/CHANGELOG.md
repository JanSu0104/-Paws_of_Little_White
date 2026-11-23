# v1.9 更新日志

**日期：** 2026-11-20
**类型：** 手感与版式（阅读体验四项 + 选项列表键盘导航 + 包体瘦身首次随导出落地）

（工具：Godot 4.4.stable headless 命令行导出四平台 + `--check-only` 语法闸门 +
真窗口 `window_probe` / `render_shot` 截图肉眼复核 + Python 3 无第三方依赖做 pck 字节与
sha256 核对 + `sips` / `strings` 抽查包内条目；AI 平台：Qoder Desktop AI 编程助手
——代码、验证、文档均由其完成，人工负责审美判断与账号上传）

---

## 一、这一版回答的是哪几句话

作者一次提了八项，拆成四批（B → A → C → D）。**本版是 B + A 两批**：

| 原话 | 落在哪一节 |
|------|-----------|
| 菜单设置等背景做成不透明的 | 第二节 |
| 游戏中的选择的选项改为右下方合适的位置 | 第三节 |
| 打字机全部的速度都调的再慢一些 | 第四节 |
| 字体再清晰一些，但是要保留原本的风格 | 第五节 |
| 完善选项列表的键盘导航 | 第六节 |
| 整理工作区，清除垃圾 | 第七节（pck 瘦身第一次随导出出货） |
| 文档避免重合和太繁琐 | C 批，未开工（需要作者对「同步更新所有相关文件」这条规范先做裁决） |
| 场景正文英文文本 | D 批，未开工（34 场景 93 节拍 / 1,673 汉字，属剧本工作，需作者审校） |

四条改动全部有自动化断言兜着，见第八节。

## 二、背景不透明：只留一个有意的半透明

v1.8 那张「选项面板 0.9 alpha 后面透出场景占位图」的补丁只修了一处，
但同类问题在别的面板上一直存在：暂停菜单、设置、存读档的 `Dim` 是 0.55–0.75 的半透明，
主菜单与结局页的背景也不是 1.0。玩家看到的不是「氛围」，是底下那张占位图的矩形边。

判据定成一句话：**承载文字的背景必须 `a == 1.0`**。全项目现在只有一个是有意半透明的——
场景模板里的 `EchoOverlay`（回照画面的暖/绿/旧/白四色洗色，`a` 分别 0.15 / 0.1 / 0.3 / 0.1），
它盖的是**图**不是字，半透明是它的功能本身。

改后的实际取值：

| 节点 | v1.8 | v1.9 |
|------|------|------|
| `main_menu.tscn` 背景 | 半透明 | `Color(0.09, 0.08, 0.12, 1)` |
| `ending.tscn` 背景 | 半透明 | `Color(0.06, 0.04, 0.08, 1)` |
| `pause_menu` / `settings` / `save_load` 的 `Dim` | 0.55–0.75 | `Color(0.04, 0.03, 0.07, 1)` |
| 模板 `DialoguePanel` | 半透明 | `Color(0.05, 0.04, 0.08, 1)` |
| 模板 `ChoicePanel` | 0.9 | `Color(0.07, 0.05, 0.1, 1)` |
| 模板 `EchoOverlay` | 0.15 | **0.15 不动**（有意的洗色） |

**门禁**：`ui_check._test_panel_opacity()`（ui_check.gd:995）把六个面板场景整个摊平，
每个 `ColorRect` 二选一：名字在 `WASH_NODES = ["EchoOverlay"]` 里就断言 `0 < a < 1`
（半透明**必须是**半透明，被误改成 1.0 同样算失败），否则断言 `a == 1.0`。
`ECHO_OVERLAY_COLORS` 四档另外单独断言，因为那张表是运行期套上去的、不在场景文件里。

留白边界的另一侧也保住了：`font_color` 上 0.8–0.9 的 alpha 是**文字**的弱化，
不是背景，不在这条规则里，保持原样。

## 三、选项列表挪到右下：跟着刚才在读的那句话

原来选项列表在画面中央偏上，玩家读完底部的对白要往回跳一大段视线，
而且列表会把正中间的场景占位图整块盖住。

新位置把它钉在**对白框的正上方、右半幅**，和对白框共用一条右边距：

```
DialoguePanel  x 8..632   y 250..354     （底部对白框）
ChoicePanel    x 232..632 y 116..248     （右半幅，紧贴对白框上方 2px）
ChoiceList     separation = 4，alignment = END（底对齐）
```

三处设计各有理由：

- **共用右边距 632**：视线从对白末尾自然下滑到按钮，不用横穿画面。
- **`alignment = END`（底对齐）**：面板高度按 4 个选项定死，选项少时留白出现在**上沿**而不是下沿，
  列表永远贴着玩家刚读完的那句话。代价是 2 选项时上面有一块空面板——
  这是有意的：面板不随选项数量改变形状，切场景时不会跳。
- **只占右半幅**：场景占位图在正中，选项不再压着它（配合 `_refresh_visual_visibility()`，
  选项出现时占位图整块让位）。

**门禁**：`ui_check._check_layout_boxes()` 新增四条几何断言（ui_check.gd:1189 附近）——
`ChoicePanel.end.x == DialoguePanel.end.x`（共边距）、中心 x 落在画布右半、
两框间隙 `0 ≤ gap ≤ 8`（贴着，不是飘在半屏高）、`ChoiceList.alignment == VBoxContainer.ALIGNMENT_END`。

写这条断言时踩到一个引擎坑，记进速查表：**4.4 没有 `Container.ALIGNMENT_END`**，
`Alignment` 枚举挂在各个盒容器上，正确写法是 `VBoxContainer.ALIGNMENT_END`。
写错不是「这一项失败」，是整个 `ui_check.gd` Parse Error、自检场景没有脚本、
命令挂住不退出也不报错——AGENTS.md 里那条「静默失效」的老症状，这轮又复现了一次。

## 四、打字机三档整体放慢

`SettingsManager.TYPEWRITER_DELAY`（SettingsManager.gd:50），单位是每字秒数：

| 档 | v1.8 | v1.9 | 变化 |
|----|------|------|------|
| `slow` | 0.075 | **0.11** | +47% |
| `normal` | 0.04 | **0.06** | +50% |
| `fast` | 0.018 | **0.03** | +67% |
| `instant` | 0.001 | 0.001 | 不动 |

`instant` 仍然不是 0：**时长为 0 的 Tween 不可靠地触发完成回调**，这条老规矩保留。
`fast` 相对放慢最多，因为它原来是「跳过打字机」的近似档，而不是给阅读用的档。

**门禁**：`ui_check` 逐档断言 `TYPEWRITER_STEPS` 都有值、每档 `> 0`，
并按档位顺序断言严格递减（`slow > normal > fast > instant`），漏一档或写反都会失败。
`playtest` 另外断言默认档确实落在 `slow` 的 20% 以下那条时间轴上（playtest.gd:563）。

## 五、字体更清晰，但一个字没换风格

作者的要求很明确：「再清晰一些，**但是要保留原本的风格**」。所以先排除换字体这条路
（换 16px 原生网格的 ArkPixel 是另一种笔形，属美术决策，留给作者），
只动**渲染方式**：Fusion Pixel 12px 这份字体本身按 8×8 网格设计，
被引擎抗锯齿一糊就把它自己的像素格抹平了。

改动全在 `assets/fonts/fusion_pixel_12px_zh_hans.woff2.import` 三行：

| 键 | 原 | 现 | 为什么 |
|----|----|----|--------|
| `antialiasing` | 1（灰度） | **0（None）** | 像素字体的字形边界就是它的风格，抗锯齿把它糊成软边 |
| `subpixel_positioning` | 1 | **0（Disabled）** | 亚像素定位让每列落在网格中间，笔划宽度不均 |
| `hinting` | 1（Light） | 1（Light）不动 | 关掉后部分字号基线会漂，Light 是实测最稳的一档 |

A/B 实测（同一场景、同一帧，只改这三行）：

```
软光晕像素占比   1.32%  ->  0%
墨迹像素数       2096   ->  2135      （边上的灰像素被收回字形内部）
fontdata 字节    943,703 -> 943,713
```

风格完全没变——同一份 woff2、同一套笔形、同一张 9 色色板，只是不再被拉毛。
桌面版和网页版吃同一条设置，因为字体是打进包里的（v1.8 那条理由仍然成立）。

**门禁**：`ui_check._test_font_raster()`（ui_check.gd:1084）直接读
`ThemeDB.fallback_font` 问引擎要 `antialiasing` / `subpixel_positioning` / `hinting` 的实际值，
而不是去 grep `.import` 文件——`.import` 写了但没重新导入是另一种静默失效，
只有运行期取值能证明设置真的生效了。

## 六、选项列表键盘导航：两条引擎怪癖

主菜单和暂停菜单从 v1.6 起就能 ↑↓ + Enter，唯独游玩中的选项列表只认鼠标。
接线本身很短——`SceneController._show_choices()` 末尾：

```gdscript
FocusNav.chain(buttons)          # 必须在 visible 之前
choice_panel.visible = true
buttons[0].grab_focus()          # 默认高亮第一项
is_showing_choices = true
```

`_input()` 在 `is_showing_choices` 为真时**直接 return 且不调 `set_input_as_handled()`**，
所以键盘事件还能走到被聚焦的按钮；而 `advance`（空格/回车/左键）此时不再推进对白，
不会出现「一按回车既跳过台词又选中选项」。

真正花时间的是**自动化怎么证明它有效**，这里挖出两条 4.4 的行为，都是「看起来没反应」而不是报错：

1. **`BaseButton` 的键盘确认只认真 `InputEventKey`**。它内部把事件转成
   `Ref<InputEventKey>` 再问 `is_action("ui_accept")`；伪造成 `InputEventAction` 在类型转换那步
   就被丢掉。现象很误导人：焦点和方向键导航**照常有效**（那两条走 `Viewport`，用 `is_action`），
   唯独按回车没反应。
2. **只发按下不会 emit `pressed`**。键盘激活按钮是「按下标记、**抬起**触发」。
   实测对照：
   ```
   PROBE after Enter(no release)  hits=["gui#1 InputEventKey"]
   PROBE after Enter(down+up)     hits=["gui#1 InputEventKey","gui#1 InputEventKey","press#1"]
   ```

另外 `keycode` 与 `physical_keycode` **两个都要填**：引擎默认的 `ui_accept` 绑 keycode，
而本项目的 `advance` 绑 physical（设置面板重绑写的就是 physical），只填一个会漏一半。

中途我按「焦点模式没开」的猜想改过 `focus_mode`，探针直接把它证伪了——
动态新建的按钮本来就能被按下。**是探针省下了这轮错误修复**。

**门禁**：`playtest` 新增 `_exercise_choice_keyboard()` 阶段（playtest.gd 头部注明它是
唯一必须走 `push_input` 的例外，`emit_signal` 会绕过焦点系统）。它真按：
默认高亮在第 0 项 → `ui_down` 移到第 1 项 → `ui_up` 回到第 0 项 → 再 `ui_down` →
`KEY_ENTER` 确认，断言 `state.history` **恰好多 1 条**且记的是第 1 项的文本、面板随后关闭；
重进同一场景后用 `KEY_SPACE` 确认，断言选中的是**第 0 项**（证明默认高亮真的生效）。

## 七、包体瘦身第一次随导出出货

B 批（仓库卫生）当时只做了改动与 A/B 测量，没有单独发版。这一版是它第一次进导出物：

| | v1.8 | **v1.9** | 差 |
|---|---|---|---|
| 四平台 pck | 2,014,368 | **1,206,752** | **−807,616（−40.1%）** |
| 四平台 pck md5 | 逐字节相同 | 逐字节相同（`78659f1d6eefa6a1ecc8ae5772b0a773`） | — |

来源是 `docs/` 里那张 1,026,369 字节的宣传海报和 6 倍审阅图 `preview_6x.png`——
谁都没引用，却因为 `export_filter="all_resources"` 打的是「导入器认识的」资源而进了每一个包。
闸门是四个 `.gdignore`（`exports/`、`publish/`、`docs/`、`assets/sprites/*/preview/`）
+ 四预设 `exclude_filter` 列全 + `ui_check` 对每个目录成对断言（`.gdignore` 在位、下面无 `.import`）。

本轮包内命中复查：

```
strings -a <pck> | grep -c 'exports/v1'   -> 0
strings -a <pck> | grep -c 'res://publish' -> 0
strings -a <pck> | grep -c 'vibe_images'   -> 0
strings -a <pck> | grep -c 'preview_6x'    -> 0
```

比 B 批 A/B 预估的 1,206,736 多 16 字节，来自 A 批自己动过的内容
（字体 `fontdata` 943,703 → 943,713，以及 34 个场景里 ChoicePanel 的坐标）。

顺带清掉的垃圾：仓库里的 `.DS_Store`、`icon.svg` 与它的 `.import`（项目图标早已换成
`assets/icons/icon_128.png`）、一次性字体探针 `font_probe.gd` / `font_crisp_probe.{gd,tscn}`
与调试用的 `_probe_focus.*`（连同各自的 `.uid`）。**探针的结论进了文档，探针本身不留仓库**——
出处写在注释里，需要重做时按那几条命令就能复现。

## 八、门禁实测（导出前后各跑一轮）

```
ui_check.tscn        SUMMARY checks=2062 failures=0   RESULT PASS     # 1924 -> 2062（+138）
playtest.tscn        PLAYTEST checks=526 scenes=34 failures=0  RESULT PASS   # 512 -> 526
window_probe.tscn    WINDOW checks=166 failures=0     RESULT PASS     （真窗口）
render_shot.tscn     RENDER checks=23 failures=0      RESULT PASS     （真窗口，5 张图肉眼复核）
font_coverage.gd     exit 0 / missing_text=0 / missing_placeholder=15 / supported=38213
gen_scenes.py --check  drift: 0
reachability.py        exit 1 / 可达 8/9 / 不可达 ['death'] / 294,912 条路径 / health 60 stamina 25
make_publish.py --check RESULT PASS（publish/ 由 exports/v1.9/web 重建，GAME_VERSION 1.9 对账）
```

版本号 `GameManager.GAME_VERSION` 从 `1.8` 提到 `1.9`，主菜单右下角随之显示 v1.9。
`ui_check` 与 `playtest` 在**提版本号之后重跑过一遍**，两轮都是 2062 / 526 全绿。

导出实测：四平台 `--export-release` 全部 exit 0、日志零 `ERROR`；
包体 windows 94 MB / macos 170 MB / linux 68 MB / web 43 MB；
`publish/` 12 个文件 + `SHA256SUMS.txt` 由 `tools/make_publish.py` 重建，
`index.pck` 1,206,752 字节与源目录逐字节一致。

**上传由作者本人在魔搭账号内执行**，开发侧只出 `publish/` 与说明；
成功判据仍是 `curl -sSL <空间>/ | wc -c` == **5421**（Godot Web 入口页），
26,067 就说明还在 serve v05 原型。

## 九、这一版的取舍与已知限制

| 现象 | 原因 | 处理 |
|------|------|------|
| 2 个选项时选项面板上方有一块空白 | 面板高度按 4 个选项定死、列表底对齐，为的是切场景时面板不跳 | 保持。要按内容收缩就得让面板每场景变形，得不偿失 |
| 自适应档下像素不是绝对锐利 | 分数倍缩放换「窗口随便拖」，数学上不可能每像素对齐整数格 | 保持（v1.7 的决定）。要绝对锐利切「整数倍」或钉一档 |
| 打字机变慢后长台词更耗时 | 三档整体放慢是作者的阅读节奏要求，不是回归 | 保持。想快进仍然可以点画面 / 空格直接补全 |
| 场景 `visual` 的 15 个 emoji 在网页版仍是方框 | 浏览器没有彩色 emoji 字体 | 已知占位，等 32×32 像素图标（需作者定风格） |
| `death` 结局仍打不到 | 没有随时间掉血/掉体力的生存钟 | 保留为兜底失败结局 |
| Windows `.exe` 的文件图标仍是 Godot 机器人 | 4.4 桌面导出不改写 exe 的 `.rsrc` | 已知引擎限制，本机无 Windows 未验证 |
| 文档重合、C 批与 D 批未开工 | C 批要先裁决「同步更新所有相关文件」这条规范是否放宽；D 批属剧本 | 待作者决定，不在本版范围 |

上一版：[v1.8](../v1.8/CHANGELOG.md)（真游戏第一次在浏览器里跑起来 + 自带像素字体）

流程记录：[devlog/v15 · 手感与版式](../../devlog/v15_手感与版式/README.md)
（含 `BaseButton` 键盘激活的两条实测证据、字体栅格化的 A/B 数字、面板几何断言与新增的两条静默失效）
