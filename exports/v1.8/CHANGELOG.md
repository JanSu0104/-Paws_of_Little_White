# v1.8 更新日志

**日期：** 2026-11-18
**类型：** 上线版（第一次让**真游戏**在浏览器里跑起来，并把它放到魔搭创空间上）

（工具：Godot 4.4.stable headless 命令行导出（含新的 `Web` 预设）+ Chrome DevTools
（browser-use MCP）在真浏览器里用 `canvas.getContext('webgl2')` + `gl.readPixels` 量画面几何、
用真信任事件点按钮；Python 3 无第三方依赖做 pck 条目核对；AI 平台：Qoder Desktop AI 编程助手
——代码、验证、文档均由其完成，人工负责账号上传与审美判断）

---

## 一、这一版要回答的问题

用户的话：**「主要问题是如何把我们做的那个游戏可以在这上面玩」**。

创空间 `JanSu0104/Paws_of_Little_White` 是 `static` SDK，服务仓库根目录的 `index.html`。
那里一直放着 v05 的**单文件 HTML 原型**（26 KB，只有第一幕几段对白），
和 Godot 里那个 34 场景、9 结局的完整版是两个东西。所以这一版不是「再修一个 bug」，
而是把 v1.4 起就在做的桌面版**真的变成一个能公开访问的网页版**，并且要跑得对。

链路：`Godot --headless --export-release "Web"` → 9 个文件 44 MB → 上传 → 重新部署。
中间踩到的每一个坑都补了自动化断言，见第六、七节。

## 二、Web 没有系统字体，所以字体必须打进包里

桌面版从来没带过字体文件：中文一直靠操作系统的字体回退（macOS 上是系统苹方 + 彩色 emoji 字体）。
浏览器不给 Godot 任何系统字体，**缺字形不报错、不警告，直接画一个写着十六进制的方框**。

- 内置 **缝合像素字体 Fusion Pixel 12px 简体中文版**（TakWolf，SIL OFL 1.1），
  取 12px 这一档是因为它按 8×8 网格设计，和本项目「大像素块」的美术规范同源；
  子集 `zh_hans`，`assets/fonts/fusion_pixel_12px_zh_hans.woff2` 958,664 字节。
- 接线只有一行：`project.godot` 的 `[gui] theme/custom_font`。它设置的是
  `ThemeDB.fallback_font`，所有没显式指定字体的 `Label` / `Button` 自动吃到，
  不需要改 34 个场景。桌面版仍允许系统回退（`allow_system_fallback` 默认开），
  所以 emoji 占位图在桌面版照常显示。
- 许可证原件放在 `assets/fonts/licenses/`（Fusion Pixel / Ark Pixel / Cubic 11 / Galmuri 四份，
  选型时都读过了，最终用的是 Fusion Pixel）。

**门禁**：新增 `tools/font_coverage.gd`（`SceneTree` 脚本，`ui_check` 直接调它的
`collect()` / `missing()`，两边永远同一份判据）。它扫**玩家能读到的一切文字**——
`data/` 全部 JSON（34 场景 + 9 结局 + i18n）加 `scripts/` 里的字符串字面量——
逐个码点问字体有没有这个字形。判据故意用了三条独立路径交叉验证
（`has_char()` / `get_supported_chars()` / `get_char_size()` 返回 0×0 也算缺），
因为量具写错要么是白白卡住导出，要么是把豆腐块放行。
唯一豁免是场景的 `visual` 字段：那是美术占位（emoji），不是文字，
豁免按「字段来自哪」而不是按字符列表写死，所以这段占位一旦挪进 beat / 选项 / i18n 键，
同一版就自动变成必查项。

## 三、画面缩在角落里：Web 上窗口不归我们

第一个 Web 构建上线自测，浏览器里看到的是**一张 640×360 的画面贴在
1242×1326 画布的左上角**，点击没反应。不是浏览器的问题，也不是 harness 的问题：

```
PROBE name=web screen=(3024, 1964) usable=(1242, 1326) win=(1242, 1326)
PROBE after  win=(640, 360)  content=(640, 360)  mode=2  stretch=0
```

根因是桌面版那条规则本身：**启动时把窗口设成「工作区内最大的整数倍」**
（`GameManager.apply_window_size()` → `pixel_scale_for(work_area())`）。
Web 上 `screen_get_size()` 报的是**物理显示器**（3024×1964），
`screen_get_usable_rect()` 报的才是**画布**（1242×1326），两者单位不同名同值地混在一起；
更关键的是 `Window.set_size()` 在 Web 上**不改画布**，只把引擎自己的 viewport 缩小——
于是画布还挂在浏览器给的位置，画面被缩成 1×，指针坐标也跟着错映射。

修法是把「这个平台有没有一个归我们管的窗口」写成一条判据，而不是到处加 `if OS.has_feature("web")`：

```gdscript
static func window_is_ours(name: String) -> bool:
    return name != "headless" and name != "web"

static func manages_window() -> bool:
    return window_is_ours(DisplayServer.get_name())
```

四个调用点各挡一道：`GameManager.apply_window_size()`、`GameManager._process()`
（屏幕 / 窗口两条轮询）、`SettingsManager._apply_display()`、
`SettingsManager.settle_window_size()`。
**内容缩放的四行照旧执行**（`content_scale_size` / `mode` / `aspect` / `stretch`），
Web 上该缩还是缩；只有「改窗口尺寸」这件事在 Web 与 headless 上不再发生。

拆成纯函数 `window_is_ours(name)` 是为了 headless 也能表格化断言五个平台名，
不用真去跑一遍 Web。

修完之后浏览器里量到的是：

```
canvas 1242x1326  boxW 1242  boxH 698  y 314..1011
```

1242 × 360 / 640 = 698.6，上下各留 314 px——**填满一条边、仍是 16:9、短边居中**，
正是 `aspect="keep"` 该有的样子。真点击（trusted PointerEvent）能开游戏、能推对白、
能点选项、Esc 出暂停菜单、点「读档」能看到自动存档行。

## 四、选项面板后面透出占位图

顺带在浏览器里发现一个桌面版也有、只是没人注意到的版式缺陷：
模板里 `VisualLabel`（场景占位 emoji）的 y 带是 116..242，`ChoicePanel` 是 116..248，
而选项面板只有 **0.9 不透明度**——进入选择时刻时占位图还挂着，
那个 emoji 就从半透明面板后面透出来，看着像残影。

`scripts/scenes/SceneController.gd` 加一个可见性判定，节拍推进与选项展开/收起都走它：

```gdscript
func _refresh_visual_visibility() -> void:
    visual_label.visible = String(scene_data.get("visual", "")) != "" and not is_showing_choices
```

这一类问题（矩形重叠 headless 查得出来，「透过去能看见下面的字」查不出来）现在有两道网：

- `tools/playtest.gd`：每次进到一个有选项的场景，断言占位图**必须**已经让位；
  推节拍过程中则断言它**该按数据里的 `visual` 显示**。
- `tools/render_shot.gd` 新增第 5 张图 `s1_01_choices`——真推到选择时刻再截，肉眼复核这一层。

## 五、v1.8 的三处「静默失效」都补了断言

| 现象 | 为什么之前看不见 | 现在的判据 |
|------|----------------|-----------|
| Web 上画面缩在角落、点击无效 | 桌面版一切正常，`--headless` 自检根本不会走到窗口分支 | `ui_check` 表格断言五个平台名 + 浏览器里 `gl.readPixels` 量画面包围盒 |
| 选项面板透出占位图 | 面板 0.9 alpha，两两比矩形判不出「透过去能看见」 | `playtest` 每次选择时刻断言可见性 + `render_shot` 第 5 张图 |
| Web 字体缺字形画方框 | 引擎不报错、不警告，只画空矩形 | `tools/font_coverage.gd` 逐码点扫全部玩家可读文本 |

## 六、打包泄漏又回来了一次（这次是 Web 的 PNG）

`exports/v1.8` 第一批 pck 里 `res://exports/` 命中 **3**：
`index.png`、`index.icon.png`、`index.apple-touch-icon.png`——Web 导出把这三个 PNG 写在
`exports/v1.8/web/`，Godot 把它们当成项目资源**导入**了（旁边生出 `.import`），
而 `exclude_filter` 只挡住了数据、没挡住 pck 索引里的路径条目。
和 v1.6 那次 `.icns` 一轮轮卷进包是同一类问题，只是这次量级小（每版约 160 字节的索引条目），
但它会**每发一版多一组**。

修法是让导入器根本进不去这个目录：新增 `exports/.gdignore`，
删掉已经生成的三个 `.import`，重导四平台。`tools/ui_check.gd` 的
`_test_export_presets()` 现在多三条断言：`.gdignore` 必须存在、
`res://exports/` 下不得有任何 `.import`、`Web` 预设也必须在预设名单里
（之前只断言桌面三平台，等于新平台没人守）。

## 七、验证

| 门禁 | 命令 | 结果 |
|------|------|------|
| 静态自检 | `Godot --headless --path . res://tools/ui_check.tscn` | `SUMMARY checks=1910 failures=0` → `RESULT PASS`（1896 → 1910：字体覆盖率 +5、平台判据 +6、打包门禁 +3） |
| 字体覆盖率 | `Godot --headless --path . --script res://tools/font_coverage.gd` | 玩家可读文本全部字形齐备，仅场景 `visual` 的 emoji 豁免（15 处，等正式像素图标） |
| 动态可玩性 | `Godot --headless --path . res://tools/playtest.tscn` | `PLAYTEST checks=512 scenes=34 failures=0` → `RESULT PASS`（283 → 512，新增的是每个场景的占位图可见性断言） |
| 真窗口 | `Godot --path . --windowed res://tools/window_probe.tscn` | `WINDOW checks=166 failures=0` → `RESULT PASS`（本版未动窗口策略，回归确认） |
| 渲染截图 | `Godot --path . --windowed res://tools/render_shot.tscn` | `RENDER checks=23 failures=0` → `RESULT PASS`，**5 张图**（18 → 23，多出来的 5 项就是 `s1_01_choices` 那张的检查） |
| 场景漂移 | `python3 tools/gen_scenes.py --check` | `drift: 0` |
| 结局可达性 | `python3 tools/reachability.py` | 294,912 条路径，8/9 可达（`death` 仍缺生存钟），退出码 1 = 预期基线 |
| 浏览器实测 | `python3 -m http.server` + Chrome DevTools | 画面几何 1242×698 居中（16:9、填满一条边）；真点击开游戏 / 推对白 / 点选项 / Esc 暂停 / 读档列表可见；中文像素字无豆腐块 |

## 八、导出与包体核对

四平台全部命令行导出，四份日志 0 条 ERROR：

```
exports/v1.8/windows/小白流浪猫生存物语.exe        97,496,576 字节（与导出模板同，见已知限制）
exports/v1.8/linux/小白流浪猫生存物语.x86_64      69,659,512 字节
exports/v1.8/macos/小白流浪猫生存物语.app          （pck 在 Contents/Resources/ 里）
exports/v1.8/web/index.html + 8 个伴生文件          合计 44 MB（index.wasm 43,682,606 占大头）
```

**四平台 pck 逐字节相同**：`2,014,368` 字节，sha256 `53e804f3f6c2…`（windows / linux / macos / web 一致）。
比 v1.7 的 1,069,824 多 **944,544 字节**，本版唯一新增的资源是那枚像素字体：
`assets/fonts/fusion_pixel_12px_zh_hans.woff2`（958,664 字节）导入后是
`.godot/imported/…fontdata` **943,703 字节**，剩下的 841 字节是它的 pck 索引条目与本版改动的
脚本（`tools/font_coverage.gd` 等）。除字体之外没有新素材。`res://exports/` 命中 **0**
（第六节修完之后）。

Web 产物清单与 sha256 逐文件写在 [../v1.8/modelscope/上传说明.md](../v1.8/modelscope/上传说明.md)，
`.gitattributes`（`*.wasm` / `*.pck` 走 LFS）与给玩家看的空间 README 草稿同在
`exports/v1.8/modelscope/`。**上传由用户本人执行**，本次开发没有也不会动用其账号。

### 上传包收成「一个目录」（同日补做）

用户提的「默认要玩最新版」这件事，技术上也只有一句话：static 创空间永远 serve 仓库根目录那个
**叫 `index.html` 的文件**，所以要换的是它的**内容**（v05 26,067 字节 → Godot 入口页 5,421 字节），
不是文件名。原说明让「先 `git mv` 再拷 9 个文件 + 2 个说明文件」，步骤里全是人容易搞混的地方，
于是改成 `exports/v1.8/modelscope/studio/`：这一个目录 = 空间仓库根应有的 12 个文件
（9 个 `index.*` + `v05_demo.html` 留档 + 玩家向 `README.md` + `.gitattributes`），
`cp -R studio/. <空间仓库>/` 一次对齐，改名与顺序坑同时消失。

配套核对（都跑过）：`studio/index.*` 与 `exports/v1.8/web/` 源文件 `cmp` 九个全 same；
`studio/v05_demo.html` 与**线上当时 serve 的那份**同哈希（`curl` 取回 26,067 字节，
sha256 `192d73cfa2cd…`，与项目根 `index.html` 逐字节相同）；`SHA256SUMS.txt` 用
`shasum -a 256 -c` 一次过 12 项。上线判据也写进说明：
`curl -sSL <url>/ | wc -c` 报 `5421` = 新版已 serve，报 `26067` = 还没部署成功；
`index.wasm` 用带 Range 的 GET 问总量（这站点对 `HEAD`/`curl -I` 返回 403，探测写法别照抄成 `-I`）。
上传前的线上状态实测为 `index.html` 26,067 字节 + `README.md` 11,568 字节（早期版本，会被
`studio/` 那份 3,003 字节的玩家向说明覆盖，旧内容在空间 git 历史里可取回），九个 `index.*` 全 404。
**两个覆盖动作已由作者确认**（2026-11-18）。

### 导出载荷退出 git（同日，作者同意加忽略规则）

顺手量了一下这个开发仓库的未跟踪体积：**1,735 MB**。按扩展名 `*.pck` / `*.wasm` 只能挡 133 MB，
大头是 macOS 的引擎二进制 `exports/v*/macos/*.app/Contents/MacOS/小白：流浪猫生存物语`——
**没有扩展名**，单份 176 MB × 9 版 = 1,586 MB。所以 `.gitignore` 改成按目录挡：
`exports/v*/{windows,macos,linux,web}/` 加 `exports/v*/modelscope/studio/`，
未跟踪体积实测降到 **11.9 MB**（剩下 10.3 MB 是 `vibe_images/` 的 AI 出图中间产物）。
文档一类（CHANGELOG / README / 上传说明 / SHA256SUMS）照旧跟踪。

写这条规则时踩了个自己的坑：`#` 在 `.gitignore` 里**只有行首算注释**，
我第一版把说明写在模式同一行（`exports/v*/modelscope/studio/   # 由 web/ 组装…`），
那一行就废了，`git check-ignore` 抽查才暴露。改成立刻生效。

代价讲清楚：**回档从此只认本地 `exports/` 文件夹**，git 里没有导出物；
`studio/` 是可重建副本（`上传说明.md` 第 1 节那六行，跑完 `shasum -a 256 -c` 仍 12 项 OK，已实测）。

### 补做（2026-11-19）：上面那段「studio/ 在忽略目录里」第二天就被证明是错的

发布之后收到的反馈是「创空间打开还是旧版」。线上探测的结果：

| 探测 | 结果 |
|------|------|
| `curl -sSL <空间>/ \| wc -c` | **26,067** = 仓库根目录的 v05 原型（不是 5,421 的 Godot 入口页） |
| 线上 `index.wasm` / `index.pck` / `v05_demo.html` | 全 **404** —— 上传包里一个文件都没进去 |
| 线上 `project.godot` / `scripts/core/GameManager.gd` / `data/endings.json` / `devlog/README.md` | 全 **200** —— 推上去的是**整个源码仓库** |
| 线上桌面二进制（`.exe` / `.x86_64` / 无扩展名的 macOS 引擎） | 全 **404**，只有 2 MB 的散装 pck 能 serve |

两个根因叠在一起：静态空间永远 serve 根目录那个叫 `index.html` 的文件，而源码仓库根的
`index.html` 是 v05 原型；同时**发布物当时恰好住在被 `.gitignore` 按目录挡掉的
`exports/v1.8/modelscope/studio/` 与 `exports/*/web/` 里**——「推整个仓库」这条路在结构上
永远带不上网页版，而仓库里没有任何被跟踪的东西指向真正该传的内容。上面那句
「`studio/` 是可重建副本」正是这次事故的成因：可重建不等于可发现。

处理：

- 上传源文件搬到**仓库根目录 `publish/`**（12 个文件平铺 + `SHA256SUMS.txt` + `.gdignore`，
  44 MB），逐个 `cmp` 证明与删掉的 `studio/` 字节相同；`exports/v1.8/modelscope/` 只留 `上传说明.md`。
- 新增 `tools/make_publish.py`：`publish/` 从此**不手抄**。默认从最新的 `exports/vX.Y/web/`
  组装并重写清单；`--check` 是上传前门禁（源目录版本 == `GAME_VERSION`、9 个导出件齐全、
  wasm/pck 字节 == `GODOT_CONFIG.fileSizes`、publish 与源逐字节相同、`v05_demo.html` ==
  仓库根 `index.html`、无清单之外多余文件、`.gdignore` 在位、无 `*.import`）。
- `.gitignore`：去掉 `exports/v*/modelscope/studio/`，改成只挡 `publish/index.wasm`（43 MB）
  与 `publish/index.pck`（2 MB）——**11 个小文件进 git**，这是「导出载荷不进 git」的唯一例外，
  例外本身连同理由写进了规范。
- `publish/` 落在 Godot 项目根目录，所以第三节那堂课必须在这里也防一道：
  `publish/.gdignore` + 四个预设 `exclude_filter` 补 `publish/*,res://publish/*`。
- `tools/ui_check.gd::_test_export_presets()` 加两条断言（`publish/.gdignore` 存在、
  `res://publish` 下无 `.import`），排除项循环从两个目录变三个：**静态自检 1910 → 1916 项**，
  `SUMMARY checks=1916 failures=0` → `RESULT PASS`。
- 上传写法改成只有一条安全路径：在**空间仓库的 clone** 里 `cp -R publish/. <空间仓库>/`。
  上一节写的 `cp -R studio/. .` 若在 `aigame/` 里执行，就是把 44 MB 发布物倒进源码树。
- `exports/v1.8/modelscope/上传说明.md` 按 `publish/` 重写，排障清单新增「整个源码仓库被推成
  静态空间」这一类（判据就是上面那串 404/200），并写明桌面版下载不要指望静态空间。

补做后的本地实测：`make_publish.py --check` `RESULT PASS`、`gen_scenes.py --check` `drift: 0`、
`find publish exports -name '*.import'` 空、`shasum -a 256 -c SHA256SUMS.txt` 12 项 OK、
`cd publish && python3 -m http.server` 起静态站 12 个文件全 200 且字节数一致。
游戏代码、场景数据与 pck **逐字节未变**，所以不另开版本号，只作本版的发布流程补做。
**上传与「重新部署」仍由作者本人执行**，成功判据 `curl -sSL <url>/ | wc -c` == 5421。
（工具：Python 3 `make_publish.py` 与 `shasum` / `cmp` / `curl` 逐字节核对 +
Godot 4.4.stable headless `ui_check` + 本地 `python3 -m http.server`；
AI 平台：Qoder Desktop AI 编程助手）

## 九、这一版的取舍与已知限制（写清楚，别当 bug 反复查）

| 现象 | 原因 | 处理 |
|------|------|------|
| 网页版设置里「全屏」和「画面缩放」的窗口尺寸部分不起作用 | 网页的窗口归浏览器/页面，引擎 `set_size()` 只会缩小自己的 viewport（第三节实测） | 保持。`manages_window()` 在 `web` 返回 false；字号 / 音量 / 语言 / 打字机 / 清晰度档仍生效。已在空间 README 里对玩家说明 |
| 场景 `visual` 的 15 处 emoji 在网页版显示成带十六进制的方框 | 浏览器没有彩色 emoji 字体，任何 CJK 字体都不画 emoji | 已知占位，等正式 32×32 像素图标替换（`AGENTS.md` 待完成项）。`font_coverage` 对它显式豁免并注明理由 |
| 选项列表只认鼠标，键盘 ↑↓ 不选 | 选项按钮没有接 `FocusNav` / `grab_focus()`；主菜单与暂停菜单是键盘可导航的 | 记为待办，本版未改（改的是交互规范，涉及 34 个场景的统一行为） |
| 网页版存档会丢 | 存在浏览器 IndexedDB，换浏览器 / 换设备 / 清缓存即失效 | Web 固有行为，非 bug；空间 README 已提示 |
| 首次进网页版要等一会儿 | `index.wasm` 43 MB | 保留 splash 与进度条；二次进入走缓存 |
| `death` 结局仍打不到 | 没有随时间掉血/掉体力的生存钟（穷举 294,912 条路径最低 health 60 / stamina 25） | 保留为兜底失败结局，与本版无关 |
| Windows `.exe` 的文件图标仍是 Godot 机器人 | 4.4 桌面导出不改写 exe 的 `.rsrc` | 已知引擎限制，需外部 PE 资源工具，本机无 Windows 未验证 |

上一版：[v1.7](../v1.7/CHANGELOG.md)（窗口归玩家、分数倍自适应）

流程记录：[devlog/v14 · 网页版上线与自带像素字体](../../devlog/v14_网页版上线与自带像素字体/README.md)
（含 Web 窗口判据的实测数据、字体覆盖率门禁、打包泄漏第二课，以及「上传由用户本人执行」的边界）
