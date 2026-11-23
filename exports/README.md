# 游戏导出包 — 版本管理

本文件夹包含《小白：流浪猫生存物语》的多平台导出版本，按版本号组织。

## 版本命名规则

- **v1.0, v1.1, v1.2...** — 小更新（修复 bug、调整数据、小幅内容更新）
- **v2.0, v3.0, v4.0...** — 大更新（新系统、重大功能、大量新内容）

## 文件夹结构

```
exports/
├── README.md              # 本文件
├── v1.0/                  # 初始版本
│   ├── CHANGELOG.md       # 版本更新日志
│   ├── windows/           # Windows 导出包（.gitignore 挡住，不进版本库）
│   ├── macos/             # macOS 导出包（同上）
│   └── linux/             # Linux 导出包（同上）
├── v1.1/                  # 下一次更新
│   └── ...
├── v1.8/                  # 上线版（v1.8 起多一个目录）
│   ├── CHANGELOG.md
│   ├── windows/  macos/  linux/
│   ├── web/               # Godot Web 导出的 9 个 index.* 文件（约 44 MB）
│   └── modelscope/        # 创空间上传说明.md（**文件本体不在这里**，在仓库根目录 publish/）
├── v1.9/                  # 手感与版式 + pck 瘦身首次出货
│   ├── CHANGELOG.md       # 透明度 / 几何断言 / 打字机 / 字体渲染 / 键盘导航 / pck −40.1%
│   ├── windows/  macos/  linux/
│   ├── web/               # 9 个 index.*（index.pck 1,206,752）
│   └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）
├── v2.0/                  # 基准 1280×720 + 字号上字体网格 + 剧情收束
│   ├── CHANGELOG.md       # 版式重排 / FONT_GRID / 启动窗口 / HUD 容量门禁 / 文档单一权威出处
│   ├── windows/  macos/  linux/
│   ├── web/               # 9 个 index.*（index.pck 1,209,184）
│   └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）
└── v2.1/                  # 当前版本（素材接线 + 结局图鉴 + counts 撤下）
    ├── CHANGELOG.md       # pose→CatSprite / bg→backgrounds / ending_gallery / hint 门禁 / LICENSE
    ├── windows/  macos/  linux/
    ├── web/               # 9 个 index.*（index.pck 1,224,144）
    └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）

# 仓库根目录还有一个 publish/（不在 exports/ 下，因为它是「要公开的东西」不是「历史归档」）：
# 创空间仓库根目录应有的 12 个文件 + SHA256SUMS.txt + .gdignore，
# 由 tools/make_publish.py 从最新的 exports/vX.Y/web/ 生成
```

`windows/` `macos/` `linux/` `web/` 四个载荷目录都在仓库根 `.gitignore` 里，
git 只跟踪 CHANGELOG / README / 上传说明 / 校验和这类文档。规则必须**按目录**写：
只挡 `*.pck` / `*.wasm` 会漏掉 macOS 那个**无扩展名**的引擎二进制（单份 176 MB，9 版 1,586 MB），
加上目录规则之后未跟踪体积 1,735 MB → **11.9 MB**。
所以**回档靠这个本地文件夹，不靠 git**——旧版本文件夹不要删。

**唯一的例外是根目录 `publish/`**：它是网页版的发布物，被 git 忽略就等于没有——2026-11-19
创空间「打开还是旧版」的实际根因就是把整个源码仓库推上空间后，`publish/` 前身
`exports/…/studio/` 与 `exports/*/web/` 一条规则全被挡掉，空间上根本没有 Godot 的入口页。
所以 `publish/` 的 11 个小文件（含 `SHA256SUMS.txt` 与 `.gdignore`）进 git，
只挡 `index.wasm`（43 MB）与 `index.pck`（2 MB）两个大二进制，一条
`python3 tools/make_publish.py` 就能从本地 `exports/vX.Y/web/` 补齐。

`publish/` 永远由 `tools/make_publish.py` 生成，不要手抄：传之前跑
`python3 tools/make_publish.py --check`，它会逐字节比对 `exports/vX.Y/web/`、核对
`GODOT_CONFIG.fileSizes`、确认 `.gdignore` 在位且没有清单之外的多余文件。
逐步说明在 [exports/v2.1/modelscope/上传说明.md](v2.1/modelscope/上传说明.md)。

`exports/.gdignore` 与 `publish/.gdignore` 是给 Godot 导入器看的：导出物是交付品不是项目资源，
没有这个文件时 Web 导出的三个 PNG（`index.png` / `index.icon.png` / `index.apple-touch-icon.png`）
会被导入，pck 索引里就留下 `res://exports/…` 或 `res://publish/…` 条目。
`publish/` 这一份尤其要紧：它就在项目根目录里，`exclude_filter` 只挡得住数据、挡不住索引条目。
（`ui_check._test_export_presets()` 现在两个目录都盯：`.gdignore` 在位 + 下面没有 `.import`。）

## 更新流程

### 1. 修改游戏内容
- 编辑 JSON 场景数据
- 修改 GDScript 脚本
- 添加/更新美术资源

### 2. 创建新版本文件夹
```bash
# 小更新
mkdir -p exports/v1.1/{windows,macos,linux}

# 大更新
mkdir -p exports/v2.0/{windows,macos,linux}
```

### 3. 填写 CHANGELOG.md
记录本次更新的内容：
- 修改了什么
- 新增了什么
- 修复了什么
- **必须写明本次所用的工具与 AI 平台**（见下方「版本记录规范」）

### 4. 自动化自检（导出前必做）

导出前全部门禁（静态 / 可玩性 / 真窗口 / 渲染截图 / 字体覆盖 / 漂移 / 可达性 /
`make_publish.py --check`）的命令、项数与预期输出以
[devlog/制作流程与审查规范.md](../devlog/制作流程与审查规范.md) 第二节为唯一出处，任何一条
`RESULT FAIL` 不许导出。注意顺序：先提 `GameManager.GAME_VERSION` 再跑门禁（版本号显示在
主菜单里，`make_publish.py --check` 也会拿它和 `exports/v*/web` 对账）。

本文件只保留与导出包直接相关的门禁史实——`ui_check._test_export_presets()` 盯的四道闸门：
四个预设的 `exclude_filter` 都要覆盖 `tools/`、`exports/`、`publish/`、`docs/`；
`exports/`、`publish/`、`docs/`、`assets/sprites/xiaobai/preview/` 四个目录都要有 `.gdignore`
且下面没有 `.import`。

这套闸门是被四次泄漏教会（第五次是确认钉死）的，判据形状始终是同一句话：
**`export_filter="all_resources"` 打的是「被导入器认识的」文件，不看有没有代码引用它；
`exclude_filter` 只挡数据，挡不住 pck 索引条目。**
① v1.6 前：历次导出的 macOS `icon.icns` 一轮轮卷进 pck，每版胖 0.3–0.4 MB 且没有任何新素材
（2,856,304 → 补 `exports/*` 后 1,067,792 字节）。
② v1.8：Web 导出把三个 PNG 写进 `exports/` 并被 Godot **导入**，字节没进包、索引条目进了
（第一批命中 3 条）——闸门改成 `exports/.gdignore` 让导入器进不来。
③ 2026-11-19：发布物搬进根目录 `publish/`，带同样三个 PNG、离 `res://` 更近，
`.gdignore` + `exclude_filter` 两道一起补。
④ 2026-11-19：`docs/` 里 1,026,369 字节的宣传海报与 6 倍审阅图谁都没引用照样进包，
A/B 实测四平台 pck **2,014,368 → 1,206,736 字节（−40.1%）**；审阅图挪进
`assets/sprites/xiaobai/preview/` 并给它自己的 `.gdignore`。
⑤ v1.9：无新泄漏，包体钉在 **1,206,752**（比 ④ 的预测多 16 字节 = 本版新增的门禁脚本）。
⑥ v2.0：无新泄漏，**1,209,184**（+2,432 = 剧情文本与本版新增门禁脚本；基准翻倍只改版式与字号，
没有新增任何图片字节）。
⑦ v2.1：无新泄漏，**1,224,144**（+14,960 = 图鉴面板与新脚本、i18n 新键、34 场景再生成带上的
`CatSprite` 节点、剧情文案改动，再扣掉对白带撤掉背景板省下的 1,200 字节；**没有新图片字节**——
小白素材与图标 v2.0 就在包里了）。
条目集对账 +3 / −13，减掉的 9 条 `assets/cg/ending_*.png` 从来没有对应文件、只是
`endings.json` 里的字节，属于死数据随数据一起离开，不是打包泄漏。

### 5. 导出游戏
在 Godot 编辑器中导出到对应版本文件夹：
- Windows → `exports/vX.Y/windows/`
- macOS → `exports/vX.Y/macos/`
- Linux → `exports/vX.Y/linux/`
- Web → `exports/vX.Y/web/`（会写 9 个文件：`index.html` + 8 个 `index.*` 伴生文件）

命令行导出（可脚本化）：
```bash
Godot --headless --export-release "Windows Desktop" exports/vX.Y/windows/小白流浪猫生存物语.exe
Godot --headless --export-release "macOS"            exports/vX.Y/macos/小白流浪猫生存物语.app
Godot --headless --export-release "Linux"            exports/vX.Y/linux/小白流浪猫生存物语.x86_64
Godot --headless --export-release "Web"              exports/vX.Y/web/index.html
```

Web 版导出完必须确认 `exports/vX.Y/web/` 里**没有** `*.import`（有的话说明 Godot 把导出物
当项目资源导入了，下一版 pck 会带上它们的索引条目）；`exports/.gdignore` 就是挡这件事的。

**发网页版接着做两步**（不要手抄文件，也不要直接 `cp exports/…/web/*` 到别处）：

```bash
python3 tools/make_publish.py            # 组装 publish/ 并重写 SHA256SUMS.txt
python3 tools/make_publish.py --check    # 上传前门禁，期待 RESULT PASS
```

本地自测网页版用 `publish/`（它就是空间根目录应有的样子，自测对象与上传对象是同一份）：

```bash
cd publish && python3 -m http.server 8767
# 浏览器打开 http://127.0.0.1:8767/index.html
```

不要用 `file://` 打开——`index.wasm` 要走 HTTP 取，`file://` 下必然失败。

### 6. 测试验证
- 在各平台运行导出的游戏
- 确认修改内容正常工作
- 确认无新 bug

导出后按常规再做一次包体核对（v1.6 就是这样发现打包泄漏的）。路径跟着当前版本改，
`publish/` 里那两个大二进制是 `tools/make_publish.py` 每次重建都会覆盖的生成物，git 只存 11 个小文件：

```bash
# pck 里不该有任何 res://exports/ 条目；正片资源要数得出来
python3 - <<'PY'
import glob, re
for path in sorted(glob.glob("exports/v2.1/**/*.pck", recursive=True)):
    blob = open(path, "rb").read()
    print(path.split("/")[2], len(blob),
          "exports=", len(re.findall(rb"exports/v1", blob)),
          "scenes=", len(re.findall(rb"data/scenes/act", blob)),
          "icon=", len(re.findall(rb"assets/icons/icon_128", blob)))
PY
```

实测结论（数字逐版见下方「包体大小」表）：**v1.8 起四个平台 pck 逐字节相同**——不一致就是
导出顺序或缓存出了问题。`res://exports/`、`res://publish/`、`res://docs/`、
`res://assets/sprites/*/preview/` 命中必须全 0（v1.8 第一批 `exports/` 命中 3，就是上面
「索引条目」那一课，补 `.gdignore` 重导才归零）。正片资源数得出来：场景 34、i18n 2、
小白素材 14、图标 4、`endings.json` 1。图标另核两层：macOS 的 `icon.icns` 解出 `ic07`
与 `assets/icons/icon_128.png` 逐像素一致；**Windows 的 `.exe` 文件图标仍是 Godot 机器人**
（4.4 不改写 exe 资源段，见「分发建议」），这不是打包失败。

**验证导出包时不要带 `--path .`**（v1.6.1 踩到的）：在项目根目录下加 `--path .`，导出的
`.app` 会去加载源码工程而不是 pck，`RESULT PASS` 只证明了你自己的开发树。真正跑导出物的命令
要站在包旁边、不带 `--path`：

```bash
cd exports/v1.7/macos
./小白流浪猫生存物语.app/Contents/MacOS/小白：流浪猫生存物语 --headless --quit-after 90   # 冒烟：应无 ERROR
```

注意 `tools/*.tscn` 被 `exclude_filter` 挡在包外（`.gd` 挡不住），所以自检场景**不能**在导出包里
直接跑——`Cannot open file 'res://tools/playtest.tscn'` 是预期结果，不是回归。pck 里的 `.gd`
是编译后的字节码，用字节搜 `window_target_for` 这类标识符一定是 0，别把它当成「修复没打进包」的证据。

### 7. 如需回档
- 保留旧版本文件夹不动
- 新版本文件夹可删除重建
- 随时可回退到任意历史版本
- **注意**：导出载荷目录（`windows/` `macos/` `linux/` `web/`）不进 git，
  回档依赖的是**本地 `exports/` 文件夹本身**；文件夹删了就只能重新导出，git 里取不回来。
  唯一的例外是根目录 `publish/`：11 个小文件进 git，只有 `index.wasm` 与 `index.pck`
  靠 `python3 tools/make_publish.py` 从本地 `exports/vX.Y/web/` 补齐

## 版本记录规范

**每一条版本记录（本文件「当前版本」表格 + 各 `CHANGELOG.md`）都必须在更新内容后面，
用括号写明本次实际使用的工具与 AI 平台。** 目的是让后来者能复现同样的开发过程，
也便于比赛/开源评审追溯产出方式。

格式：

```
（工具：<编辑器/命令行工具>；AI 平台：<AI 助手名称与形态>）
```

## 当前版本

| 版本 | 状态 | 说明 |
|------|------|------|
| v1.0 | ✅ 已完成 | 初始版本，34 场景完整，框架搭建完成（工具：Godot 4.4 编辑器 + 命令行导出；AI 平台：Qoder Desktop AI 编程助手） |
| v1.1 | ✅ 已完成 | 全场景数据填充，结局场景 UI，版本管理系统（工具：Godot 4.4 命令行导出 + Python 批量生成场景；AI 平台：Qoder Desktop AI 编程助手） |
| v1.3 | ✅ 已完成 | Bug 修复与优化（打字机动画、StatusUI、UID 冲突）（工具：Godot 4.4 命令行导出；AI 平台：Qoder Desktop AI 编程助手） |
| v1.4 | ✅ 已完成 | 像素整数倍缩放 + 修复桌面版 UI 全面失效（工具：Godot 4.4 命令行导出 + Python 场景生成 + headless 自检；AI 平台：Qoder Desktop AI 编程助手） |
| v1.5 | ✅ 已完成 | 逻辑分辨率 320×180 → 640×360，全套 UI 版式与字号重排，确立 32×32 / 64×64 像素素材规格，自检扩至 326 项（工具：Godot 4.4 headless 命令行导出 + Python 3 场景生成脚本；AI 平台：Qoder Desktop AI 编程助手） |
| v1.6 | ✅ 已完成 | 设置系统（语言/字号/画面缩放/全屏/帧率/音量/打字机/自动存档/键位重绑）+ 游玩内暂停菜单与存读档回滚 + 小白游戏图标 + 修复窗口变化画面不重新适配 + 修复 pck 逐版本膨胀（`exclude_filter` 补 `exports/*`，2.86 → 1.07 MB）+ 结局可达性 5/9 → 8/9（心软收支、标记生产点、`epilogue` 尾声路由）；自检 326 → 1855 项，新增 playtest / window_probe / render_shot / reachability 四个验证层（工具：Godot 4.4 编辑器 + headless 命令行导出 + 真窗口截图自检 + Python 3 场景生成与路径穷举脚本；AI 平台：Qoder Desktop AI 编程助手） |
| v1.6.1 | ✅ 已完成 | 修复「窗口里有一圈黑边」：`GameManager._process()` 除屏幕尺寸外再盯**窗口自身**尺寸，连续 4 帧不变就调 `SettingsManager.snap_window_size()` 把窗口收回 640×360 的整数倍（黑边从此只留在窗口外面）；同源的两个问题一起修掉——小屏不再停在 1920×1080 默认窗口、macOS 绿灯最大化报的物理像素先拿工作区夹住；真窗口自检 36 → 76 项、静态自检 1855 → 1871 项，pck 1,067,792 → 1,069,040 字节。**「客户区必须正好等于基准整数倍」这条硬规则已被 v1.7 推翻**（工具：Godot 4.4 headless 命令行导出 + `--windowed` 真窗口自检 + 纯 Python PNG 像素测量；AI 平台：Qoder Desktop AI 编程助手） |
| v1.7 | ✅ 已完成 | **窗口归玩家**：默认档改成「自适应」，画面用分数倍贴住玩家拖出来的任意尺寸与比例，代码不再因为「不是整数倍」去改窗口，只在窗口比工作区还大时按比例夹回来；整数倍吸附降成可选 `int` 档（「零黑边」判据从此只在这一档断言）；`fit` 档不再把绿灯最大化拽回普通窗口；钉死档位先跟工作区取小并保持比例，v1.6.1 那种「6× 要 3840×2160、被 macOS 压成 3840×1684、面板裁掉一半」不再可能；`snap_window_size()` 换成 `settle_window_size()` + 四个纯函数 `window_target_for()` / `uses_grid()` / `pinned_size_for()` / `clamp_keep_ratio()`；`project.godot` 的 `scale_mode` → `fractional`；设置面板如实显示分数倍率，档位文案改成 自适应 / 整数倍 / 2× / 3× / 4× / 6×（i18n 104 → 105 键）；真窗口自检 76 → 166 项、静态 1871 → 1896 项、可玩性 277 → 283 项，pck 1,069,040 → 1,069,824 字节（工具：Godot 4.4 headless 命令行导出 + `--windowed` 真窗口自检（读 `Window.get_screen_transform()` 实测画面倍率与偏移）+ Python 3 pck 包体核对；AI 平台：Qoder Desktop AI 编程助手） |
| v1.8 | ✅ 已完成 | **上线版：第一次让真游戏在浏览器里跑起来**。新增 Godot 4.4 `Web` 预设导出（9 个文件 44 MB，`thread_support=false` 所以不需要 COOP/COEP），四平台 pck **逐字节相同** 2,014,368 字节；内置缝合像素字体 Fusion Pixel 12px 简体中文（浏览器不给 Godot 任何系统字体，缺字形不报错、只画写着十六进制的方框）+ `tools/font_coverage.gd` 逐码点扫「玩家能读到的一切文字」；修掉 Web 上「画面缩在角落、点击无效」的根因——`GameManager.manages_window()` 判定 headless 与 web 都没有归我们管的窗口（`Window.set_size()` 在 Web 上只缩小引擎自己的 viewport），内容缩放四行照旧；修掉选项面板 0.9 alpha 后面透出场景占位图（`SceneController._refresh_visual_visibility()`）；打包泄漏第二课——Web 导出把三个 PNG 写进 `exports/` 并被 Godot 导入，`exclude_filter` 挡不住索引条目，改由 `exports/.gdignore` 挡住导入器；静态自检 1896 → 1910 项（字体覆盖 +5、平台判据 +6、打包门禁 +3）、可玩性 283 → 512 项、渲染截图 18 → 23 项且 4 → 5 张（多出「选择时刻」那张）、真窗口 166 项回归确认；ModelScope 创空间上传包与逐步说明在 `exports/v1.8/modelscope/`（工具：Godot 4.4.stable headless 四平台命令行导出 + Chrome DevTools（browser-use MCP）在真浏览器里用 `gl.readPixels` 量画面几何、用 trusted 事件点按钮 + Python 3 pck 条目与 sha256 核对；AI 平台：Qoder Desktop AI 编程助手） |
| v1.8 补做 | ✅ 已完成（2026-11-19） | **发布目录搬家**（游戏代码与 pck 逐字节未变，所以不另开版本号）。上线后创空间「打开还是旧版」，实测根因是把**整个源码仓库**推成了静态空间：根目录 serve 的 `index.html` 是 v05 原型（26,067 字节），而发布物 `exports/v1.8/web/` 与 `exports/v1.8/modelscope/studio/` 被 `.gitignore` 按目录挡掉、结构上永远带不上。所以把上传源文件从藏在忽略目录里的 `studio/` 迁到仓库根目录 **`publish/`**（12 个文件 + `SHA256SUMS.txt` + `.gdignore`，逐个 `cmp` 证明与 `studio/` 字节相同），新增 `tools/make_publish.py` 负责组装与**上传前逐字节门禁**（`--check` 核对源目录版本号 == `GAME_VERSION`、9 个导出件齐全、wasm/pck 字节 == `GODOT_CONFIG.fileSizes`、与源逐字节相同、`v05_demo.html` == 仓库根 `index.html`、无清单外文件、`.gdignore` 在位、无 `*.import`）；`.gitignore` 改成只挡 `publish/index.wasm`（43 MB）与 `publish/index.pck`（2 MB），其余 11 个小文件进 git；四个预设 `exclude_filter` 补 `publish/*`；静态自检 1910 → **1916** 项（`publish/` 排除项 ×4 + `.gdignore` 在位 + 无 `.import`）。本地实测：`make_publish --check` PASS、`publish/` 起 `http.server` 12 个文件全 200 且字节数正确、`shasum -a 256 -c` 12 项 OK、`gen_scenes --check` drift 0。**上传与重新部署由作者本人在 ModelScope 账号内执行**，成功判据 `curl -sSL <空间>/ | wc -c` == 5421（工具：Python 3 脚本与 `shasum` / `cmp` / `curl` 逐字节核对 + Godot 4.4.stable headless `ui_check` + 本地 `python3 -m http.server`；AI 平台：Qoder Desktop AI 编程助手） |
| v1.9 | ✅ 已完成 | **手感与版式 + pck 瘦身首次出货**。承载文字的面板背景全部不透明（唯一半透明是回照叠层 `EchoOverlay`，`ui_check` 白名单写成双向断言）；选项列表移到右下方，四条几何断言锁住版式（共右边距 / 中心在右半 / 间隙 ≤ 8px / 列表底对齐）；打字机三档整体放慢 47–67%（`instant` 仍不是 0）；像素字体只改渲染不改字体——关抗锯齿与亚像素、软光晕 1.32% → 0%，门禁读 `ThemeDB.fallback_font` 运行期取值；选项列表键盘导航（`BaseButton` 只认真 `InputEventKey`、按下标记、抬起才发 `pressed`）；四平台 pck 2,014,368 → **1,206,752（−807,616，−40.1%）**逐字节相同；静态自检 1924 → **2062** 项、可玩性 512 → **526** 项、真窗口 166、渲染截图 23 不变；ModelScope 创空间上传包与逐步说明在 `exports/v1.9/modelscope/`（工具：Godot 4.4.stable headless 命令行四平台导出 + `--windowed` 真窗口/渲染截图自检 + Python 3 pck 条目与 sha256 核对 + Chrome DevTools browser-use MCP；AI 平台：Qoder Desktop AI 编程助手） |

| v2.0 | ✅ 已完成 | **大升级：基准 640×360 → 1280×720 + 字号全部落到字体的 12px 网格上**。作者要的是「像素风格，不是真的像素少」——640 基准下正文想更清楚只能放大字号，而字号一放大版式就装不下，画布本身成了瓶颈。`project.godot` 与 `BASE_VIEWPORT` 同步翻倍，模板版式重排（对白框 16..1264 / 460..708、选项面板 464..1264 / 200..456、状态栏 16..740 / 64..196），34 场景由 `gen_scenes.py` 再生成；「字糊成一坨」量出根因**不在抗锯齿**（各字号 `soft=0.0%`）而在笔画宽窄不均：`FONT_GRID = 12`，网格上 36px 有 79% 的笔画正好 3px，离开网格 32px 只有 61% 是 3px、17% 是 2px（`tools/font_grid_probe.tscn`），`FONT_TABLE` 三档重定为 24/36/48/60 + `visual` 120，代价是阶梯只剩四级（相邻差 50%）、`button` 被四选面板与 17 字宽度封顶 36、`hud` 恒定 24（36px 要 152 高而状态栏只有 132）；`_check_status_capacity()` 原来问被 `custom_minimum_size` 钉死的面板自身，是**假绿**，改问 `StatusUI.grid_minimum_size()`；启动窗口从「工作区内最大整数倍」改成 `largest_canvas_for()` 的「放得下的最大 16:9 画布」（旧写法在 1280 基准下 1080p 只能挑 1×，游戏开成角落小窗），1080p 的 1.5× 与「引擎没有半整数 stretch」写进已知限制；剧情收束（死标记兑现成门槛、撤下 `counts` 承诺、三个薄场景补厚、尾声与结局卡文案去重、新增标记生命周期与尾声去重门禁），可达性穷举 294,912 → **179,728** 条路径、8/9 不变（`death` 仍不可达）；文档规范换成**单一权威出处表**（一个事实只写一处，别处一句结论 + 链接）。静态自检 2062 → **2684** 项、可玩性 **524** 项（项数随场景数据变）、真窗口 **162** 项、渲染截图 23 项且 5 张图改成 1280×720、字体 `missing_text=0`（`text_codepoints=717`）、`gen_scenes --check` drift 0、`make_publish --check` PASS；四平台 pck **1,209,184** 字节逐字节相同（+2,432 = 剧情文本与新增门禁脚本，无新素材）；ModelScope 创空间上传包与逐步说明在 `exports/v2.0/modelscope/`（工具：Godot 4.4.stable headless 命令行四平台导出 + `--windowed` 真窗口 / 渲染截图自检 + `--check-only` 语法闸门 + Python 3 pck 条目、sha256 与选择路径穷举 + `font_grid_probe` 逐字号笔画宽度测量；AI 平台：Qoder Desktop AI 编程助手） |

| v2.1 | ✅ 已完成 | **素材接线 + 结局图鉴 + `counts` 撤下 + LICENSE + 对白背景板撤掉**（v2.0 之后那一批「作者已批准的五项」的发布版，加上作者最后指着截图说的那句话）。① 小白 5 朝向真正进场景：模板新增 `CatSprite`，`64×64` 素材 ×3 = 192×192，脚底锚点 y 440 / 中心 x 320（作者定的显示尺寸），朝向由场景数据的 `pose` 字段导演，24 个 cat 视角场景全部声明、10 个回照场景一律不带（她不在那些画面里），且**故意没有默认朝向**——漏写 `pose` 不会让小白自己转过来面对玩家，判据是 `ui_check._test_cat_poses()` 三条（必须声明 / 值在 `CAT_POSES` 里 / 文件真的存在，因为「未知名字 → 隐藏节点」是一种不报错的消失）。② `bg` 字段从挂了二十个版本的死数据变成真消费路径：`SceneController.background_path()` → `assets/backgrounds/<bg>.png`，23 个名字 / 34 个场景，图不在就隐藏 `BackgroundImage` 沿用模板纯色（缺素材不渲染成一块白）；名字只允许 `[a-z0-9_]`，因为 `is_valid_filename()` **接受 `..`**，拿它挡路径上跳是一次静默失败。③ 主菜单新增「结局图鉴」：九格由 `EndingGalleryUI.build()` 一处生成、与结局画面共用，未解锁显示「？？？」，`ui_check._test_ending_gallery()` 逐格对账两处文本、`playtest._exercise_main_menu()` 真点一次按钮真按一次 Esc；覆盖层仍是 `add_child` 的 Control 而非换场景或 `CanvasLayer`。④ 撤下玩家看不见的 `counts` 承诺（34 个场景从没给过、没有任何 condition 或结局读过），choice `hint` 改成只写玩家语言：`ui_check.FLAG_HINT_LABELS` 与 `effects` 双向对账，hint 里出现 `[a-z][a-z_]{2,}` 形式的内部标识即失败，s1_01 那句复述内部字段的制作备注跟着改掉。⑤ 删掉两个零引用脚本 `SceneTransitionManager.gd` / `EchoSceneController.gd` 及孤儿 `.uid`。⑥ 新增 `LICENSE`：代码与工具 **MIT**、素材与剧情文字 **CC BY-NC-SA 4.0**、内置字体沿用各自 **SIL OFL 1.1**（划分唯一出处即该文件）。⑦ 对白面板不再画那块深色背景板（作者圈着 s1_01 的文字说「把这个文字的背景去掉」）：模板的 `DialoguePanel` 从 `ColorRect(0.05, 0.04, 0.08, 1)` 改成纯 `Control`——位置、尺寸、锚点一个字没动，只是不再画东西；版式四条几何断言量 `get_global_rect()`，容器换了照样成立，所以 34 场景只重新生成、没有任何阈值跟着改；`SceneController` 里那个从没被读过的 `dialogue_panel: ColorRect` 跟着删掉（留着是一行会在 `_ready` 炸的强转）；「承载文字的背景必须 `a == 1.0`」没有松动——它管的是**存在的**背景，所以门禁换成 `_test_template_scene()` 断言节点类型（是 ColorRect 就 FAIL），反向验证：把 `s1_01.tscn` 临时改回去立刻 `checks=3016 failures=1`；右侧选项板的深色板按作者圈的范围**保留**。代价写清楚：以后真做了背景图，台词直接叠在插画上，可读性要重新评估。静态自检 2684 → **3015** 项、可玩性 524 → **939** 项（对象增量 36 / 上限 400）、真窗口 **162** 项回归、渲染截图 **23** 项且 5 张图肉眼复核、`font_coverage` `text_codepoints=718` `missing_text=0`、`gen_scenes --check` drift 0、`reachability.py` 179,728 条路径 8/9 不变；四平台 pck **1,224,144** 字节逐字节相同（sha256 `5ced92bdd088…`，+14,960 = 图鉴面板与新脚本、i18n 新键、`CatSprite` 节点、文案改动再扣掉对白带撤板的 1,200；**无新图片字节**）；`publish/` 重建后 `shasum -a 256 -c` 12 项 OK、`make_publish --check` PASS；ModelScope 上传包与逐步说明在 `exports/v2.1/modelscope/`（工具：Godot 4.4.stable headless 命令行四平台导出 + `--windowed` 真窗口 / 渲染截图自检 + Python 3 无第三方依赖做 pck 条目集 diff、sha256 与选择路径穷举 + `python3 -m http.server` 本地静态站自测；AI 平台：Qoder Desktop AI 编程助手） |

> v1.0 / v1.1 / v1.3 的工具与 AI 平台信息为按本次规范补记。

## 导出步骤

### 1. 安装导出模板

在 Godot 编辑器中：
- 菜单栏 → `编辑器` → `管理导出模板`
- 点击 `下载并安装`

或手动下载：[godotengine.org/download](https://godotengine.org/download)

### 2. 导出项目

1. 打开 Godot 编辑器，导入项目
2. 菜单栏 → `项目` → `导出`
3. 选择目标平台预设
4. **修改导出路径**到当前版本文件夹（如 `exports/v1.1/windows/`）
5. 点击 `导出项目`

### 3. 运行导出的游戏

**Windows:**
```
双击 小白流浪猫生存物语.exe
```

**macOS:**
```
双击 小白流浪猫生存物语.app
# 如果提示"无法验证开发者"，右键 → 打开
```

**Linux:**
```bash
chmod +x 小白流浪猫生存物语.x86_64
./小白流浪猫生存物语.x86_64
```

## 分发建议

### Windows
- 打包为 `.zip` 文件
- 包含 `.exe` 和 `.pck` 文件（`binary_format/embed_pck=false`，两者分离）
- `.exe` 就是导出模板的逐字节副本（97,496,576 字节），**文件图标仍是 Godot 自带**：
  4.4 的桌面导出不改写 exe 的 `.rsrc`，预设 `application/icon` 对它无效。
  运行时窗口图标理论上取 pck 内的项目图标（小白），但本机没有 Windows 可跑，**未实测**

### macOS
- 打包为 `.dmg` 或 `.zip`
- `Contents/Resources/icon.icns` 由 Godot 从项目图标生成，v1.6 起是小白（已解出 `ic07`
  条目与 `assets/icons/icon_128.png` 逐像素核对）
- 需要代码签名和公证才能在其他 Mac 上运行（未签名只能本地运行）

### Linux
- 打包为 `.tar.gz` 或 `.zip`
- 确保 `.x86_64` 文件有执行权限

### Web（v1.8 起）
- 9 个文件**必须同前缀、同目录**（`index.*`）：`index.html` 里的 `GODOT_CONFIG.executable`
  写死了 `index`，改名字或分子目录就是 404
- 合计约 45 MB（v1.9 起；v1.8 约 44 MB），其中 `index.wasm` 43,682,606 字节；`index.pck` **1,224,144**
  （v1.8 是 2,014,368，pck 瘦身见 v1.9 CHANGELOG）。托管时这两个大文件
  走 Git LFS（`publish/.gitattributes`）
- `variant/thread_support=false`，所以**不需要** COOP/COEP 跨源隔离头，普通静态托管即可
- 魔搭创空间（`static` SDK，服务仓库根目录 `index.html`）：上传源文件就是仓库根目录的
  **`publish/`** 这一个目录（理由与内容清单见上方「文件夹结构」，不要手抄）。
  逐步上传说明、`shasum` 校验、部署后用 `curl` 分辨线上 serve 哪一份的命令，都在
  `exports/v2.1/modelscope/上传说明.md`（机制的完整叙述以 `exports/v2.0/` 那份为出处，
  本版只更新了变动的字节数与哈希）
- 上传与部署由用户本人在 ModelScope 账号内执行，开发侧只出文件与步骤
- 网页版与桌面版的行为差异以 [AGENTS.md「已知限制」](../AGENTS.md) 为唯一出处，要点：
  Web 上「全屏」与「画面缩放」的窗口尺寸部分不起作用（`GameManager.manages_window()`
  在 `web` 返回 false）、存档落在浏览器 IndexedDB、场景 `visual` 的 emoji 显示成方框；
  其余（字号 / 音量 / 语言 / 打字机 / 自动存档 / 键位）一致

### 包体大小（v1.6 起）
pck **1,209,184 字节（约 1.15 MB）**，v1.9 起四平台（含 Web）逐字节相同；v1.8 是
2,014,368 字节（约 1.92 MB）；v1.7 及以前是 1,069,824 字节（约 1.07 MB）、三平台一致。
历次 pck（linux/macos 同值）：

| 版本 | 修复前 pck | 说明 |
|------|-----------|------|
| v1.0 | 1,142,848 | |
| v1.1 | 1,526,000 | |
| v1.3 | 1,807,296 | |
| v1.4 | 2,124,000 | |
| v1.5 | 2,399,520 | |
| v1.6 | 2,856,304 → **1,067,792** | `exclude_filter` 补 `exports/*` |
| v1.6.1 | **1,069,040** | +1,248 字节 = 窗口贴合那一处改动，没有新素材 |
| v1.7 | **1,069,824** | +784 字节 = 缩放策略改写的脚本与 i18n 文案，没有新素材 |
| v1.8 | **2,014,368** | +944,544 字节 = 内置像素字体（woff2 958,664 → `.fontdata` 943,703，余下是索引条目与本版脚本），四平台 pck 逐字节相同 |
| v1.9 | **1,206,752** | −807,616 字节（−40.1%）= `docs/` 海报与 `preview/` 审阅图不再被导入进包（两道 `.gdignore` + `exclude_filter` 四目录闸门），四平台 pck 逐字节相同 |
| v2.0 | **1,209,184** | +2,432 字节（+0.2%）= 剧情文本与本版新增门禁脚本，**没有新素材**（基准翻倍只改版式与字号，不改任何图片字节）；四平台 pck 仍逐字节相同 |
| v2.1 | **1,224,144** | +14,960 字节（+1.2%）= 结局图鉴面板与脚本、i18n 新键、34 场景带上 `CatSprite`、剧情文案，再扣掉对白带撤掉背景板省下的 1,200（每个场景少一条 `ColorRect` 的 `color` 属性）；**同样没有新图片字节**；四平台 pck 仍逐字节相同 |

v1.0→v1.6 每版涨约 0.3–0.4 MB 而没有任何新素材，原因是 `export_filter="all_resources"`
会把 `res://` 下能被导入的文件全部打包——包括 `exports/` 里历次导出的 macOS `icon.icns`，
每发一版就多卷进一份。`exclude_filter` 补上 `exports/*` 后回归正常，甚至小于 v1.0。
v1.8 又回来一次，这次是**索引条目**（Web 导出的三个 PNG 被 Godot 导入），所以除了过滤器
还需要 `exports/.gdignore`。`ui_check` 的 `_test_export_presets()`（16 项）会断言四个预设都同时
排除 `tools/` 与 `exports/`、`.gdignore` 存在、`res://exports/` 下没有 `.import`，防止两种回归。

Windows / Linux 的 exe、x86_64 是导出模板的副本（分别 97,496,576 与 69,659,512 字节），
macOS 是 .app bundle，体积大头是引擎自身，不是游戏内容。

## 完整发布清单

功能与内容侧的待完成清单以 [AGENTS.md「待完成内容」](../AGENTS.md) 为唯一出处（游戏本体、
9 结局、设置系统、四平台 + 网页导出、发布门禁均已就位）。只有「发布」特有、不在游戏清单里的项：

- [ ] macOS 代码签名和公证
- [ ] Windows 代码签名（可选）
- [ ] 编写面向玩家的完整游戏说明文档（空间玩家向 README 已起草在 `publish/README.md`）
- [ ] 创建发布页面（itch.io / Steam）
