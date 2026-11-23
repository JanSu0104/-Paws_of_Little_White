# v15 · 手感与版式：读起来舒服，比加新功能难

> 对应版本：**v1.9**（2026-11-20）
> 工具：Godot 4.4.stable（headless CLI 四平台导出、`--check-only` 语法闸门、真窗口
> `window_probe` / `render_shot`）、Python 3（pck 字节与 sha256 核对、`make_publish.py`，无第三方依赖）、
> `strings` / `grep` 抽查包内条目
> AI 平台：Qoder Desktop AI 编程助手（代码、验证、文档均由其完成，人工负责审美判断与上传动作）
>
> 前因见 [v14 · 网页版上线与自带像素字体](../v14_网页版上线与自带像素字体/README.md)。
>
> 相关文档：[AGENTS.md](../../AGENTS.md) ·
> [exports/v1.9/CHANGELOG.md](../../exports/v1.9/CHANGELOG.md) ·
> [exports/v1.9/modelscope/上传说明.md](../../exports/v1.9/modelscope/上传说明.md) ·
> [制作流程与审查规范](../制作流程与审查规范.md)

---

## 一、一次八项需求，先做的不是干活

作者一口气提了八件事：

> 「菜单设置等背景做成不透明的，游戏中的选择的选项改为右下方合适的位置。
> 打字机全部的速度都调的再慢一些，字体再清晰一些，但是要保留原本的风格。
> 整理工作区，清除垃圾。文档避免重合和太繁琐。
> 完善选项列表的键盘导航与场景正文英文文本。」

这八条不在同一个层面上：前六条是**工程**，第七条（文档去重）实际上是要修改本项目
一条正在生效的规范（「一项规范变更要同时落到 AGENTS.md、README.md、exports/README.md、
devlog/，不接受只改一处」），第八条（34 场景英文正文）是**剧本工作**，需要作者审校。
混在一起做一定会乱，所以第一件事是拆批并确认顺序：

| 批 | 内容 | 为什么这个顺序 |
|----|------|--------------|
| **B** | 仓库卫生（`.DS_Store`、无引用海报、6 倍审阅图、`.gdignore` 闸门扩到四处） | 它改变**所有后续导出的字节数**，先做才能让后面量得准 |
| **A** | 手感与版式四项 + 选项键盘导航 | 玩家每天摸的东西，收益最高 |
| **C** | 文档去重合去繁琐 | 要先请作者裁决那条规范，不能自作主张 |
| **D** | 34 场景 `beats_en` | 属剧本，AI 写完也得作者逐句过 |

顺序由作者选定「B → A → C → D」。**本版交付 B + A**；C、D 明确留在待办里，
各自写清楚卡在谁的决策上——「没做」和「说不清为什么没做」是两件不同的事。

一个流程上的收获：**B 批先做，才让「包体 −40.1%」这个数字变成可归因的**。
如果先做 A 再清仓库，pck 同时被两批改动，就只能报一个总数，说不清哪一笔是谁省的。

## 二、不透明化的难点不是改颜色，是「什么算背景」

把 `Dim` 的 alpha 从 0.6 改成 1.0 只要一行。真正要想清楚的是判据，否则下一版就会有人
（包括下一个 AI）把回照画面的洗色也「顺手改成不透明」，把设计改掉。

定下来的判据是一句话：**承载文字的背景必须 `a == 1.0`**。

全项目符合「有意半透明」的只有一个节点——模板里的 `EchoOverlay`（回照画面盖在场景上的
暖/绿/旧/白四色洗色，`a` 分别 0.15 / 0.1 / 0.3 / 0.1）。它盖的是**图**不是字，
半透明就是它的功能本身。

于是门禁写成**二选一**，而不是「不许出现半透明」（ui_check.gd:995）：

```gdscript
const WASH_NODES := ["EchoOverlay"]
...
if String(rect.name) in WASH_NODES:
    expect(rect.color.a > 0.0 and rect.color.a < 1.0, ...)   # 必须是半透明
    continue
expect(rect.color.a == 1.0, ...)                              # 其余必须不透明
```

反向断言那一半不是洁癖：白名单机制最常见的失效不是漏放行，而是**白名单里的东西被误改**
而没人发现。同理，`ECHO_OVERLAY_COLORS` 那张运行期查表另外单独断言——它不在场景文件里，
摊平场景的循环抓不到它。

还有一处边界要说清：`font_color` 上 0.8–0.9 的 alpha 是**文字**的弱化，不是背景，
不在这条规则里，保持原样。判据要精确到「哪个属性」，不然会误伤。

## 三、选项列表挪到右下：位置是视线动线决定的，不是审美拍脑袋

原来的列表在画面中央偏上：读完底部对白要往回跳一大段视线，还会把正中间的占位图整块盖住。

新几何（640×360 基准画布）：

```
DialoguePanel  x 8..632   y 250..354
ChoicePanel    x 232..632 y 116..248     右边距与对白框共用，间隙 2px
ChoiceList     separation = 4，alignment = END
```

三个数字各有出处，写进断言而不是写进注释：

| 断言 | 守的是什么决定 |
|------|--------------|
| `choices.end.x == dialogue.end.x` | 「共用一条右边距」——视线从对白末尾自然下滑到按钮 |
| `choices.get_center().x > 320` | 「落在右半幅」——不压正中的场景图 |
| `0 ≤ gap ≤ 8` | 「贴着对白框」——不是飘在半屏高 |
| `alignment == VBoxContainer.ALIGNMENT_END` | 「选项少时留白出现在上沿」——列表永远贴着刚读完的那句话 |

`alignment = END` 有个可见的代价：**2 个选项时面板上方有一块空**。这是有意的——
面板高度按 4 个选项定死，切场景时面板不跳形。截图复核时它确实显眼，
但「按内容收缩」会让面板每场景变形、下沿跟着抖，两害相权选了留白。
这条写进 CHANGELOG 的取舍表，免得下一版被当成 bug「修掉」。

**踩坑：`Container.ALIGNMENT_END` 在 4.4 不存在。** `Alignment` 枚举挂在各个盒容器上，
要写 `VBoxContainer.ALIGNMENT_END`。写错的后果不是这一项失败，而是
`ui_check.gd` 整个 Parse Error → 自检场景没有脚本 → 命令挂住不退出也不报错。
这正是 AGENTS.md「静默失效」表里那一类，这轮又复现了一次，已经补进表里。

顺带一个方法论修正：我第一版断言写的是 `choices.position.x > 320`，跑出来失败——
面板宽 400，起点本来就在 232。**这次是我的测试写错了，不是版式错了**。
判据要描述「为什么这么摆」的意图（中心在右半），而不是我脑子里的第一个近似表达。

## 四、打字机：三个数字 + 一个不能为 0 的数字

`SettingsManager.TYPEWRITER_DELAY` 是每字秒数：

| 档 | v1.8 | v1.9 | 变化 |
|----|------|------|------|
| `slow` | 0.075 | 0.11 | +47% |
| `normal` | 0.04 | 0.06 | +50% |
| `fast` | 0.018 | 0.03 | +67% |
| `instant` | 0.001 | 0.001 | 不动 |

`instant` 仍然不是 0，理由是老那条：**时长为 0 的 Tween 不可靠地触发完成回调**。
这类「看起来更合理的值」恰恰是不能改的，所以它在门禁里是被**顺序断言**保护的
（`slow > normal > fast > instant` 严格递减），而不是被写死成常量。

`fast` 放慢最多，因为它原本是「近似跳过打字机」的档，不是给阅读用的档；
作者的诉求是「全部的速度都调的再慢一些」，所以这一档也进入阅读区间。

## 五、字体「更清晰但不改风格」：先排除那条最容易走错的路

作者这句话里有个约束条件：**「但是要保留原本的风格」**。
最容易的做法是换一款更锐利的字体（仓库里 ArkPixel 的许可证都已经在
`assets/fonts/licenses/` 了），但换字体＝换笔形＝换风格，而且那是**美术决策**，
不归工程侧。所以这条路直接排除，只动**渲染方式**。

Fusion Pixel 12px 按 8×8 网格设计，和本项目「大像素块」规范同源。
它不清晰的唯一原因是引擎把它抗锯齿糊掉了——糊掉的正好是它自己的像素格。

改动全在 `assets/fonts/fusion_pixel_12px_zh_hans.woff2.import`：

| 键 | 原 | 现 | 为什么 |
|----|----|----|--------|
| `antialiasing` | 1（灰度） | **0（None）** | 字形边界就是它的风格 |
| `subpixel_positioning` | 1 | **0（Disabled）** | 亚像素定位让每列落在网格中间，笔划宽度不均 |
| `hinting` | 1（Light） | 不动 | 关掉后部分字号基线会漂，Light 实测最稳 |

A/B 只改这三行、同场景同帧：

```
软光晕像素占比   1.32%  ->  0%
墨迹像素数       2096   ->  2135      （边上散掉的灰像素被收回字形内部）
fontdata 字节    943,703 -> 943,713
```

**门禁读的是运行期，不是文件。** `ui_check._test_font_raster()`（ui_check.gd:1084）
直接问 `ThemeDB.fallback_font` 要 `antialiasing` / `subpixel_positioning` / `hinting` 的实际值。
理由很具体：`.import` 里写了但没重新导入，文件看着对、包里生效的是旧值——
这是本项目最熟的那类静默失效。grep 文件只能证明「我改了配置」，
问引擎才能证明「引擎用了它」。

## 六、键盘导航：三行接线，两条引擎怪癖，一次被证伪的错误修复

接线本身短得几乎不值得写日志——`SceneController._show_choices()` 末尾：

```gdscript
FocusNav.chain(buttons)          # 必须在 visible 之前
choice_panel.visible = true
buttons[0].grab_focus()
is_showing_choices = true
```

配合 `_input()` 在 `is_showing_choices` 为真时**直接 return 且不调
`set_input_as_handled()`**，键盘事件才能继续走到被聚焦的按钮；同时 `advance`
此时不再推进对白，不会出现「一按回车既跳过台词又选中选项」。

花时间的是**怎么让自动化证明它真的有效**，这里挖出两条 4.4 的行为，
都属于「看起来没反应」而不是报错：

1. **`BaseButton` 的键盘确认只认真 `InputEventKey`。** 它把事件转成
   `Ref<InputEventKey>` 再问 `is_action("ui_accept")`；伪造成 `InputEventAction`
   在类型转换那一步就被丢掉。现象极具误导性：**焦点和方向键导航照常有效**
   （那两条走 `Viewport`，用 `is_action`），唯独按回车没反应。
2. **只发按下不会 emit `pressed`。** 键盘激活是「按下标记、**抬起**触发」。
   探针实测对照：
   ```
   PROBE after Enter(no release)  hits=["gui#1 InputEventKey"]
   PROBE after Enter(down+up)     hits=["gui#1 InputEventKey","gui#1 InputEventKey","press#1"]
   ```

外加 `keycode` 与 `physical_keycode` **两个都要填**：引擎默认的 `ui_accept` 绑 keycode，
本项目的 `advance` 绑 physical（设置面板重绑写的就是 physical），只填一个漏一半。

中途我按「按钮焦点模式没开」的猜想改过 `focus_mode` / `enable_focus_mode`，
探针直接证伪——动态新建的按钮本来就能被按下。**是探针省下了这轮错误修复**：
如果当时凭直觉改完再跑测试「碰巧绿了」，就会把一条不存在的因果写进文档。

回归阶段 `_exercise_choice_keyboard()` 真按键盘走完一整条链：
默认高亮第 0 项 → `ui_down` → 第 1 项 → `ui_up` → 回第 0 项 → 再 `ui_down` →
`KEY_ENTER` 确认，断言 `state.history` **恰好多 1 条**且记的是第 1 项文本、面板随后关闭；
重进同一场景用 `KEY_SPACE` 确认，断言选中的是**第 0 项**（证明默认高亮真生效）。
playtest 头部注明这是唯一必须走 `push_input` 的例外——`emit_signal` 会绕过焦点系统，
那样测的是「我能不能触发按钮」，不是「玩家按键盘有没有用」。

## 七、B 批的数字第一次随导出出货

B 批（仓库卫生）当时只做了改动与 A/B 测量，没单独发版。本版是它第一次进导出物：

| | v1.8 | **v1.9** | 差 |
|---|---|---|---|
| 四平台 pck | 2,014,368 | **1,206,752** | **−807,616（−40.1%）** |
| 四平台 pck md5 | 逐字节相同 | 逐字节相同 `78659f1d6eefa6a1ecc8ae5772b0a773` | — |

来源是 `docs/` 里那张 1,026,369 字节的宣传海报和 6 倍审阅图 `preview_6x.png`——
谁都没引用，却因为 `export_filter="all_resources"` 打的是「导入器**认识的**资源」而进了每个包。
闸门是四个 `.gdignore`（`exports/`、`publish/`、`docs/`、`assets/sprites/*/preview/`）
+ 四预设 `exclude_filter` 列全 + `ui_check` 对每个目录成对断言。

本版包内复查（打在导出的 pck 上，不是打在源码上）：

```
strings -a <pck> | grep -c 'exports/v1'    -> 0
strings -a <pck> | grep -c 'res://publish' -> 0
strings -a <pck> | grep -c 'vibe_images'   -> 0
strings -a <pck> | grep -c 'preview_6x'    -> 0
```

实际出货 1,206,752，比 B 批 A/B 预估的 1,206,736 多 16 字节，来自 A 批自己动过的内容
（字体 `fontdata` 943,703 → 943,713，以及 34 个场景里 ChoicePanel 的坐标）。
**预估和出货两个数字都记**，差 16 字节要能解释，不然「量过的数」就退化成「说过的数」。

## 八、探针用完就删，结论留在文档里

本轮写过又删掉的一次性工具：`tools/font_probe.gd`、`tools/font_crisp_probe.{gd,tscn}`、
`tools/_probe_focus.{gd,tscn}`（连同各自的 `.uid`）。另外清掉仓库里的 `.DS_Store`、
`icon.svg` 与它的 `.import`（项目图标早已是 `assets/icons/icon_128.png`）。

规矩是：**探针的结论进文档，探针本身不留仓库**。
第五、六节那两组数字就是出处——需要重做时按那几条命令能复现，
不需要在 `tools/` 里留一堆「看起来是正式自检、其实早没人跑过」的文件。
（`tools/api_probe*.gd` 那批是例外，SettingsManager 的注释引用它们作为 API 出处，保留。）

## 九、版本号提上去之后，门禁要再跑一遍

`GameManager.GAME_VERSION` `1.8` → `1.9` 会让主菜单右下角的标签变字。
所以顺序是：**先提版本号，再跑门禁，再导出**——

```
ui_check.tscn        SUMMARY checks=2062 failures=0   RESULT PASS     # 1924 -> 2062（+138）
playtest.tscn        PLAYTEST checks=526 scenes=34 failures=0  RESULT PASS   # 512 -> 526
window_probe.tscn    WINDOW checks=166 failures=0     RESULT PASS     （真窗口）
render_shot.tscn     RENDER checks=23 failures=0      RESULT PASS     （真窗口 + 5 张图肉眼复核）
font_coverage.gd     exit 0 / missing_text=0 / missing_placeholder=15 / supported=38213
gen_scenes.py --check  drift: 0
reachability.py        exit 1 / 可达 8/9 / ['death'] / 294,912 条路径 / health 60 stamina 25
make_publish.py --check RESULT PASS（publish/ 由 exports/v1.9/web 重建，GAME_VERSION 1.9 对账）
```

`ui_check` 与 `playtest` 在提版本号之后**重跑过一遍**，两轮都是 2062 / 526 全绿。
`reachability.py` 的退出码仍然是 1——这是基线，不是回归：唯一不可达的是 `death`（没有生存钟）。
**看退出码会误判，看「可达集合有没有从 8 个里掉出去」才是对的判据**，这条 AGENTS.md 已经写了。

肉眼层（`/tmp/xiaobai_shots/` 五张）逐张看过：选项列表确实落在右下、默认高亮带白框、
暂停菜单与设置面板背景不再透出底下的东西、HUD 与对白无重叠、设置页如实显示
「当前 4x · 窗口 2560 x 1440」。**自动化只能保证矩形不重叠、颜色数与亮度合理，
构图好不好还得看图**——这条老规矩本轮仍然有效。

## 十、结果

- **v1.9 已导出四平台 + Web**：`exports/v1.9/{windows,macos,linux,web}/`，
  包体 windows 94 MB / macos 170 MB / linux 68 MB / web 43 MB，四平台 pck 逐字节一致。
- **`publish/` 已重建**：12 个文件 + `SHA256SUMS.txt`，`shasum -a 256 -c` 12 项全 OK，
  `make_publish.py --check` PASS。上传由作者本人在魔搭账号内执行，
  成功判据 `curl -sSL <空间>/ | wc -c` == **5421**；本版还多了一条更直接的版本指纹：
  `index.pck` 的 `content-range` 应为 `1206752`，还是 `2014368` 就是传了上一版构建。
- **文档已同步**：AGENTS.md / README.md / exports/README.md / devlog（含审查规范与快速参考卡片）
  全部落到 v1.9 与 2062 / 526 两组数字；玩家向的空间 README 改掉「选项只认鼠标」那句。
- **未 commit**：按项目规矩，未经作者明确要求不提交。

## 十一、这一篇值得带走的六件事

1. **一批混杂需求先分层，再排顺序**：会改变后续度量基线的（仓库卫生）先做，
   需要作者裁决规范的（文档去重）单列，属剧本的（英文正文）单独留给作者审校。
2. **判据要写成「二选一」而不是「一刀切」**：白名单里的半透明必须**仍是**半透明，
   否则下一版会顺手把设计改掉；同时说清 `font_color` 的 alpha 不在「背景」这个词里。
3. **位置类改动要断言意图，不是断言我脑子里的第一个近似**：
   「中心在右半幅」比「起点 x > 320」更能表达为什么这么摆，也不会一写出来就假失败。
4. **门禁读运行期，不读配置文件**：`.import` 写了但没重新导入是本项目最熟的静默失效，
   只有问引擎本身（`ThemeDB.fallback_font`）才能证明设置真的生效。
5. **改交互行为之前先探针，别按直觉修**：`BaseButton` 要真 `InputEventKey` **且**要抬起事件，
   两条都是「没反应但不报错」。探针证伪了我第一个猜想，也就省下一次错误的因果写进文档。
6. **一次性工具不进仓库**：结论与复现命令写进日志，脚本删掉。
   留着没人跑的探针，比没有探针更容易误导后来的人。
