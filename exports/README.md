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
├── v2.1/                  # 素材接线 + 结局图鉴 + counts 撤下（对白背景板撤掉）
│   ├── CHANGELOG.md       # pose→CatSprite / bg→backgrounds / ending_gallery / hint 门禁 / LICENSE
│   ├── windows/  macos/  linux/
│   ├── web/               # 9 个 index.*（index.pck 1,224,144）
│   └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）
├── v2.2/                  # 38 张素材量产 + emoji 退场 + 对白带门禁
│   ├── CHANGELOG.md       # sprite_process 三条 kind / PALETTE_ENV / bg_band_check / visual→图标 / 版本号一致性
│   ├── windows/  macos/  linux/
│   ├── web/               # 9 个 index.*（index.pck 1,265,248）
│   └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）
├── v2.3/                  # 背景返工第一轮：块距 8 + 块内众数 + 去孤立格（作者判「还是看不出来」）
│   ├── CHANGELOG.md       # 根因是降采样盖掉源图网格，不是渲染；排除假设的清单也在这
│   ├── windows/  macos/  linux/
│   ├── web/               # 9 个 index.*（index.pck 1,292,816）
│   └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）
├── v2.4/                  # 背景块距 8 → 4（160×90 → 320×180 逻辑格）+ 块距门禁
│   ├── CHANGELOG.md       # 隔离试验（同图同板只换分辨率）+ 生成器实测 + 「全绿但玩家看到糊图」的门禁盲区
│   ├── windows/  macos/  linux/
│   ├── web/               # 9 个 index.*（index.pck 1,358,976）
│   └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）
├── v2.5/                  # 占位图标整层撤下 + stage/depth 站位 + 背景去阴暗第三次重出
│   ├── CHANGELOG.md       # 「过于暗」的两半根因（墨色吸附 + 源图本身暗）+ 第七条门禁的由来
│   ├── windows/  macos/  linux/
│   ├── web/               # 9 个 index.*（index.pck 1,370,416）
│   └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）
├── v2.6/                  # 19 张 Qwen-Image-2512 新背景进包 + 文字带单锚色
│   ├── CHANGELOG.md       # 变体 md5 对账 + 单锚色压带（带外逐字节不变）+ 色数门槛 8→6 + 版本号硬编码 bug
│   ├── windows/  macos/  linux/
│   ├── web/               # 9 个 index.*（index.pck 1,371,632）
│   └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）
├── v2.7/                  # 配乐与环境音：15 BGM + 5 环境声 + 10 音效，全 CC0
│   ├── CHANGELOG.md       # AudioManager 第 5 个 autoload + 场景/结局 bgm 必填 + 音频四向门禁
│   ├── windows/  macos/  linux/
│   ├── web/               # 9 个 index.*（index.pck 21,408,064）
│   └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）
├── v2.8/                  # 背景只量化不改色（每图 16 色派生板 + 小白 offset 站位微调）
│   ├── CHANGELOG.md       # 撤共用 17 色板与抬暗部 + 逐色等比压文字带 + offset 字段与 cat_bottom_limit
│   ├── windows/  macos/  linux/
│   ├── web/               # 9 个 index.*（index.pck 21,479,760）
│   └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）
├── v2.9/                  # 选项贴右下角 + 状态栏对齐（只出 Web）
│   ├── CHANGELOG.md       # 底部带撤底板 / 每条选项 2px 白框 / HUD 五条同中心线与列宽 + 门禁同步
│   ├── web/               # 9 个 index.*（index.pck 21,458,432）
│   └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）
├── v2.10/                 # 主菜单像素封面 + 版式重排（只出 Web）
│   ├── CHANGELOG.md       # 封面去水印 / 16 色量化 / 猫重上色 / 标题左上 + 菜单右侧 + 像素框按钮
│   ├── web/               # 9 个 index.*（index.pck 21,470,096）
│   └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）
├── v2.11/                 # 34 个场景英文正文 + 英文正文封顶 36px（只出 Web）
│   ├── CHANGELOG.md       # beats_en / text_en / hint_en / speaker_en 全量 + 英文折行门禁
│   ├── web/               # 9 个 index.*（index.pck 21,482,592）
│   └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）
├── v2.12/                 # 15 首舒缓 BGM + 音效软化 + 2 个剧情音效 + 牛奶碟（只出 Web）
│   ├── CHANGELOG.md       # 换曲判据（质心/低频占比）/ 循环交叉淡化 / 软化链路 / 摆件
│   ├── web/               # 9 个 index.*（index.pck 20,054,880）
│   └── modelscope/        # 上传说明.md（发布物本体仍在仓库根目录 publish/）
├── v2.13/                 # 火腿肠配色、猫比例、结局文字与剧情时钟（仅 Web）
│   ├── CHANGELOG.md
│   ├── web/
│   └── modelscope/
└── v2.14/                 # 本地参赛候选
    ├── CHANGELOG.md
    ├── windows/  macos/  linux/  web/
    └── modelscope/        # 上传说明.md（发布物在仓库根目录 publish/）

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
逐步说明在 [v2.14 创空间上传说明](v2.14/modelscope/上传说明.md)。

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

本文件只保留与导出包直接相关的门禁史实——`ui_check._test_export_presets()` 盯的两道闸门：
四个预设的 `exclude_filter` 都要覆盖 `tools/`、`exports/`、`publish/`、`docs/`；
`exports/`、`publish/`、`docs/`、`assets/sprites/xiaobai/preview/`
四个目录都要有 `.gdignore` 且下面没有 `.import`（2026-11-25 撤下道具图标层时，第五个
`assets/icons/props/preview/` 连目录带登记一起删掉）。最后那个目录名单是手写的，所以门禁反过来
再从磁盘上把 `assets/` 里所有名为 `preview` 的目录扫一遍与名单对账——
「加了一批新审阅图、忘了登记」是四次泄漏教出来的同一个形状，只是这次不必再等导出才发现。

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
`res://assets/**/preview/` 命中必须全 0（v1.8 第一批 `exports/` 命中 3，就是上面
「索引条目」那一课，补 `.gdignore` 重导才归零）。正片资源按 v2.5 的 215 条数得出来：
`.scn` 41（34 个剧情场景 + 模板 + 主菜单 / 结局 / 图鉴 / 暂停 / 设置 / 存读档 6 个手工场景）、
`.json` 37（34 个场景数据 + i18n 2 + `endings.json` 1）、背景 `.ctex` 23、小白 12（5 朝向 + 图集，
各一条 `.import` 与一条 `.ctex`）、`assets/icons/` 只剩 2 条（游戏图标本体与它的 `.import`，
道具图标那 30 条随 v2.5 撤层一起没了）。图标另核两层：macOS 的 `icon.icns` 解出 `ic07`
与 `assets/icons/icon_128.png` 逐像素一致；**Windows 的 `.exe` 文件图标仍是 Godot 机器人**
（4.4 不改写 exe 资源段，见「分发建议」），这不是打包失败。

**验证导出包时不要带 `--path .`**（v1.6.1 踩到的）：在项目根目录下加 `--path .`，导出的
`.app` 会去加载源码工程而不是 pck，`RESULT PASS` 只证明了你自己的开发树。真正跑导出物的命令
要站在包旁边、不带 `--path`：

```bash
cd exports/v1.7/macos
./小白流浪猫生存物语.app/Contents/MacOS/小白：流浪猫生存物语 --headless --quit-after 90   # 冒烟：应无 ERROR
```

**`tools/` 整目录不在包里，脚本也不例外**（v2.5 逐条读 pck 索引实测，判据写在下面「包体大小」的
索引对账段）：`exclude_filter` 只要把 `tools/*` 与 `res://tools/*` 两种写法都写全，`.tscn` 和
`.gd` 一起挡住——215 条目里 `.gdc` 只有 `scripts/` 下那 14 个（配 14 个 `.remap`），
`tools/` 命中 **0**。此前本文与 AGENTS.md 写着「Godot 对 `.gd` 无条件打包、`tools/` 约 90 KB
进包、是已知取舍」，那是**拿字节里的字符串命中当条目数**：包体里那 12 处 `tools/` 字样全部落在
`.godot/uid_cache.bin` 的 `res://` 路径表里，一条资源条目都不是。

后果只有一个，且是想要的：自检场景**不能**在导出包里直接跑——
`Cannot open file 'res://tools/playtest.tscn'` 是预期结果，不是回归。另一个方向也别忘了：
pck 里的脚本是编译后的 `.gdc` 字节码，用字节搜 `window_target_for` 这类标识符一定是 0，
同样不能当成「修复没打进包」的证据。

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

2026-12-01 已在公开创空间以访客身份跑通 v2.14 的开场、第一次选择与自动读档。[网页试玩](https://jansu0104-paws-of-little-white.ms.show)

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

| v2.2 | ✅ 已完成 | **素材量产版：23 张背景 + 15 张道具图标真的进包，emoji 彻底退场**。① `tools/sprite_process.gd` 从只会做 64×64 角色变成 `kind` 三条走法（sprite 64 / icon 32 / bg 1280×720），38 张素材全部过管线、没有一张 AI 原图直接进仓库；`BG_BLOCK = 20` 是量出来的（32 不整除 720、40 把墙面与灌木糊成一片）——但「唯一既整除又留得住细节的取值」这半句只验过「整除」，**细节那半在 v2.3 被推翻，见下行**。② 色板按 `kind` 分两套：角色继续只吸 `PALETTE` 9 色，icon / bg 用 `PALETTE + PALETTE_ENV` 14 色——新增 5 个环境色 `3A3550 / EDDCC8 / A8763F / 5E7A5A / F2D9A0`（作者 2026-11-24 看图批准；同一张背景强行吸 9 色会全图塌成蓝灰、黄昏暖光与灌木消失）。③ 还掉 v2.1 撤掉对白背景板时明写的债：**每张背景的左下对白文字带必须是深色块**，判据只有一份（`tools/bg_band_check.gd`：`BAND = Rect2i(16, 460, 616, 248)`、墨色 `#F2EBE0` / `#FFD94D`、`MIN_MEAN_CONTRAST = 4.5`、`SPOT_CONTRAST = 3.0`、坏点 ≤ 2%、`STRIDE = 4`），`sprite_process.gd` `preload` 同一份常量并在出图阶段压两遍（先逐点 3.0 再均值 4.5），门禁量的是成品；实测 `files=23 failures=0`。④ `visual` 字段从 emoji 变成图标文件名：`SceneController.icon_path()` → `assets/icons/props/icon_<visual>.png`（32×32 素材 ×4 显示在 128×128，光学中心仍是原 emoji 的 (640, 328)，版式断言一字未动），复用同一个 `_asset_path()` 与 `[a-z0-9_]` 白名单，`ui_check._test_visual_icons()` 正反各量一遍；同时撤掉 `FONT_TABLE` 第 8 类 `visual`（120px）与 `font_coverage` 的 emoji 豁免桶——**覆盖率门禁从此一个例外都没有**，网页版「写着十六进制的方框」这个问题类别不存在了。⑤ 新增一条防漂移断言：`GAME_VERSION`（主菜单显示）与 `state.meta.version`（写进每个存档、**读档时不校验**）两个字面量在 `ui_check._test_save_files()` 开头钉在一起，只提前者过去不会产生任何报错、只会得到声称来自上一版的存档；反向验证 `checks=3049 failures=1 RESULT FAIL`。静态自检 3015 → **3049** 项（对白带判据 + `visual` 正反两量 + 五目录闸门与磁盘 `preview/` 对账 + 版本号一致性）、可玩性 **939** 项（ObjectDB 增量 30 / 上限 400）、真窗口 **162** 项、渲染截图 **23** 项且 5 张图肉眼复核（`s1_01` 可见背景 + 小白 + 纸箱图标）、`font_coverage` 718 码点 `missing_text=0`、**`bg_band_check` 为本期新增门禁**、`gen_scenes --check` drift 0、`reachability.py` 179,728 条路径 8/9 不变；四平台 pck **1,265,248** 字节逐字节相同（sha256 `ddbcb5a747ebe7…`，**+41,104**，四个分量对账闭合：
索引区 14,288 → 21,664 即 **+7,376**、新增 76 条的数据 **+31,415**、既有条目尺寸净变 +1,961、
对齐填充 +352；条目 169 → 245，+76 **全部**来自这 38 张新图（每张 `res://…` 与
`.godot/imported/….ctex` 两条：23 张背景 `.ctex` 共 18,896 字节、15 张图标 `.ctex` 共 4,906 字节），
**没有任何条目被移除**（34 个场景各 −9 字节，是 `visual` 换成短文件名）——小白素材与图标从 v2.0 起
就在包里，所以这是 **v2.0 以来第一次真的往包里加图片字节**，而 1280×720 的扁平纯色图 deflate 之后
便宜得超出直觉：38 张图的全部数据只 31,415 字节）；泄漏复查 `exports/v` / `res://docs` / `res://publish` / `/preview/` 全 0，macOS `ic07` 仍是小白，导出包**不带 `--path .`** 冒烟退出码 0；`publish/` 重建后 `shasum -a 256 -c` 12 项 OK、`make_publish --check` PASS，玩家向 `publish/README.md` 删掉「emoji 显示成方框」那句；ModelScope 创空间上传包与逐步说明在 `exports/v2.2/modelscope/`（工具：Godot 4.4.stable headless 命令行四平台导出 + `--windowed` 真窗口 / 渲染截图自检 + Python 3 无第三方依赖做 pck 头部与条目对账、sha256 与选择路径穷举 + AI 出图后经 `tools/sprite_process.gd` 管线加工；AI 平台：Qoder Desktop AI 编程助手） |

| v2.3 | ✅ 已完成 | **背景返工：v2.2 那 23 张图在玩家眼里是一团色块，根因在出图管线而不是渲染**。作者的话是「背景显示有问题，修复背景问题」+ 两张创空间真机截图。**先把渲染侧的嫌疑逐条量掉再改代码**：浏览器 `gl.readPixels` 证明画面块周期 = 基准格距且边缘是硬边（Nearest 生效、分数倍没有二次采样）、`.png.import` 是 `compress/mode=0` 无损（不是 ETC2 噪声）、23 张成品逐张在 14 色板内（不是越界色）、源图 1.750 vs 目标 1.778 只差 1.6%（没被拉扁）——所以玩家看到的就是仓库字节，问题在素材本身。根因三条叠加：① `palette_probe` 量到源图 1792×1024 自带 ≈4px 网格（约 448×256 逻辑像素），而 `BG_BLOCK = 20` 得到 64×36 格 = **一格平均掉 7×7 = 49 个源像素，画面 98% 的信息在降采样就没了**；② 背景那条走法取的是**格内均值**（等于先做一次盒式模糊，墙与地的交界被平均成第三种颜色），当初写的理由「源图带柔和明暗，众数会在相邻桶之间反复跳」只适用于柔光手绘的样张，批量用的 23 张是平涂像素画；③ 吸附色板**逐格独立**，模糊过的边缘再量化一次就塌成 mush，压缩噪声还留下孤立单格。修法三处（`tools/sprite_process.gd`）：`BG_BLOCK` 20 → **8**（160×90 格，两轴仍整除，一格只盖 2.8×2.8 个源像素；小白一个角色像素 = 3 基准像素，所以 8px 格子仍比角色块粗，「大像素块」没破）、背景降采样改成**格内众数**（与角色同源，桶按 `BUCKET_STEP = 24` 归并）、色板吸附后新增 `_despeckle()`——八邻里没有一格同色的**孤立格**按邻域多数色重画（1 格宽的灯柱与窗框线各有两格同色邻居，不会被吃掉；先收集再写回避免同趟互扰）。批量实测 23 张全过 `bg_band_check`、`speckles` 合计 3,319 格（占 331,200 格的 1.0%）、`band_pressed` 合计 697 格。**色板两张表、`BandCheck` 阈值与带几何、`icon` / `sprite` 两条走法、剧情、版式、字号一字未动**。静态自检仍 **3,049** 项（本版没加新断言）、可玩性 **939** 项（增量 30）、真窗口 **162** 项、渲染截图 **23** 项且 5 张图肉眼复核（`s1_01` 现在读得出建筑入口、灯下灌木、台阶与地砖）、`font_coverage` `missing_text=0`、`gen_scenes --check` drift 0、`reachability.py` 179,728 条路径 8/9 不变、`make_publish --check` PASS；四平台 pck **1,292,816** 字节逐字节相同（sha256 `be45849bce94…`，**+27,568** 全部来自 23 张背景的 `.ctex` 18,896 → 46,506，条目仍 245、索引区仍 21,664、图标仍 4,906——**只换字节、不加条目**）；泄漏复查全 0。**这一版最该记住的教训是门禁的盲区**：`bg_band_check` 量对比度、`ui_check` 量色板与文件在不在、`render_shot` 只数几何——**没有任何一条量「这张图读不读得出来」**，那一格只能靠作者的眼睛（待办「逐张验收 38 张素材」本就是干这个的）；所以修法与判据写进 `docs/美术风格规范.md` §三 / §四而不是假装有一条自动门禁能兜住（ModelScope 上传包与逐步说明在 `exports/v2.3/modelscope/`（工具：Godot 4.4.stable headless 命令行四平台导出 + `--windowed` 真窗口 / 渲染截图自检 + `tools/palette_probe.gd` 量源图网格与色桶 + Python 3 无第三方依赖做 pck 条目对账、sha256 与逐字节 `cmp`；AI 出图后经 `tools/sprite_process.gd` 管线加工；AI 平台：Qoder Desktop AI 编程助手） |

| v2.4 | ✅ 已完成 | **背景返工第二轮——作者连看三轮同一句话「现在的背景也有问题，什么也看不出来」，这一轮把格距落到源图自己的网格上，并第一次让「格距」本身有门禁**。先用 `curl` Range 证明线上 serve 的 `index.pck` 与 `exports/v2.3/web/` 逐字节相同（所以不是「改动没上去」，是**改动本身不够**），再做**隔离试验**：同一张源图、同一份 14 色板、同一条管线，只换分辨率——448×256 读得出、**320×180 读得出**、160×90 糊；把描边重新印回 160×90 也救不回来 ⇒ **丢的是几何不是轮廓**，v2.3 那句「8px 仍比角色块粗，所以形体读得出来」是从「比角色粗」推出来的、从没量过。改动只有 `tools/sprite_process.gd` 的 `BG_BLOCK` **8 → 4**（160×90 格 → 320×180 格），23 张背景用**同一批已批准的源图**重出，`logical=320x180` 23/23 `band ok`、色数最高 14、`_despeckle()` 清孤立格 9,696（占 1,324,800 格的 0.73%）、文字带压暗 3,269 格；块距的权威判据仍在 `docs/美术风格规范.md` §三。**顺手改掉两处写错的前提**：`tools/bg_flatness_probe.gd` 量 23 张源图，「批量源图是平涂像素画」**没有一张成立**（色桶 90–478 / 预算 14、前 14 桶覆盖 64.1–96.3%、渐变占比 30.8–64.0%），而「非平涂源图无论格距多小都读不出」也过头了——同一批带渐变的源图在块距 4 下形体全部读得出来；v2.3 正是靠这两个错误前提认为 8 够用。**生成器换过、量了、判它不行**：作者要求用魔搭 ms-ai 技能，同源重出一张（`Qwen/Qwen-Image-2512`，1920×1080）199 个色桶 / 前 14 桶 77.1% / 渐变 63.0%，**还在左下对白文字带里自己写了字**（提示词已写着 no text），内置 ImageGen 两张样张 130 与 213 个色桶——两个生成器都给不出平涂源图，块距是管线里唯一还管用的旋钮（API key 只落本机配置，不进仓库任何文件）。**新增门禁 `ui_check._test_bg_grid()`**：成品色变边界必须**只**落在 `BG_BLOCK` 整数倍处（越界 = 0），且**至少一条**细边界落在 `BG_BLOCK` 而不是 `2×BG_BLOCK`（挡住「其实出得更粗」）——v2.2 出成 20、v2.3 出成 8 两轮都没有人量这个数，所以两轮全绿出货；反向验证塞回一张块距 8 的旧图，只有这一条变红。静态自检 3049 → **3,072**（+23 = 每张背景一条）、可玩性 **939**（scenes=34，增量 30）、真窗口 **162**、渲染截图 **23** 且 5 张图肉眼复核、`bg_band_check` files=23 failures=0、`font_coverage` `missing_text=0`、`gen_scenes --check` drift 0、`reachability.py` 179,728 条路径 8/9 不变、`make_publish --check` PASS；四平台 pck **1,358,976** 字节逐字节相同（sha256 `0c68907ce887…`，**+66,160** 全部来自 23 张背景的 `.ctex` 46,506 → 112,570（+66,064），索引区仍 21,664、包内路径集合与 v2.3 **逐条相同**（253 条，无新增无移除）、图标仍 4,906、角色仍 3,754，差额 +96 是本版脚本编译后的净变）；泄漏复查 `exports/` / `docs/` / `publish/` / `vibe_images` / `preview/` 全 0；**上传物在浏览器里实测**：`publish/` 起静态站，主菜单显示 v2.4，合成指针事件点「开始新游戏」进 s1_01，门框 / 纸箱 / 灌木 / 地砖读得出来。剧情、版式、字号、色板、小白本体、道具图标一字一像素未动。待办「作者逐张验收 38 张素材」仍欠着——23 张背景这轮又换了字节。ModelScope 上传包与逐步说明在 `exports/v2.4/modelscope/`（工具：Godot 4.4.stable headless 命令行四平台导出 + `--windowed` 真窗口 / 渲染截图自检 + `tools/palette_probe.gd` 量源图网格 + `tools/bg_flatness_probe.gd` 量平涂度 + Chrome DevTools（browser-use MCP）在真页面里点按钮与读图 + Python 3 无第三方依赖做 pck 头部、路径集合、sha256 与逐字节 `cmp`；AI 出图后经 `tools/sprite_process.gd` 管线加工，生成侧另测 ModelScope ms-ai（`Qwen/Qwen-Image-2512`）与内置 ImageGen；AI 平台：Qoder Desktop AI 编程助手） |

| v2.5 | ✅ 已完成 | **占位物一次清干净 + 小白按场景站位 + 背景从「阴」里捞出来**（作者一条消息三件事 + 4 张创空间截图：「这些原来代替用的都没有清理干净，而且主角小白的位置有时候也不对，背景的颜色过于暗，颜色过于阴暗了，可以色彩多一点」）。① `visual` 道具图标**整层删除**——字段、`SceneController.icon_path()`、模板的 `VisualIcon` 节点、`assets/icons/props/` 15 张 32×32 图、`_test_visual_icons()` 一起走；v2.2 那批图取代的是 emoji 占位，背景真上场之后它们自己成了新的占位物（作者截图里浮在墙上的纸箱 / 雨伞 / 月亮就是它们）。② 新增两个场景数据字段 `stage`（left/center/right → 中心 x 320/640/960）与 `depth`（near 192 框脚底 y 440 / far 128 框脚底 y 372），`SceneController.cat_rect()` 是视图与门禁**共用**的唯一函数、**没有默认值**（拼错得到空矩形 → 节点隐藏），24 个 cat 场景逐张导演、10 个回照场景禁止携带。③ 「过于暗」量出**两半**：v2.4 成品里 **26.2%** 像素等于描边墨色 `#12102A` 而 23 张源图里这个颜色**一个像素都没有**（9 色角色板最暗的就是描边色，墙/地/夜全塌成同一块黑）→ 墨色退出 bg 吸附表、`PALETTE_ENV` 5 → 9 色补四个有彩度的暗色；源图自己平均亮度只有 65 → 新增 `_lift_shadows()`（保序、在吸附**之前**、`MIX=0.65`），23 张第三次重出，成品平均亮度 76.6 → **97.9**、暗部占比 66.3% → **17.6%**、墨色 → **0.0%**、色相桶 4.4 → 5.3，对白带 `bg_band_check` 仍 23/23 绿。④ **新增第七条门禁 harness `tools/bg_tone_check.gd`**（`ui_check._test_bg_tone()` 调同一份 `failures()`）：墨色 0% / 平均亮度 ≥60 / 暗部 ≤80% / 单色 ≤80% / **色数 ≥8**——最后一条单独存在是因为「直接换更亮暗色」那次实验亮度动了 **0** 而色数 9 → 7，只量亮度证明不了换色有用；`bg_band_check` 看不见这类回归（带子压暗正是它的职责，画面越暗它越绿）。静态自检 3,072 → **3,156** 项（撤图标层、+23 张色调、站位三件套）、可玩性 939 → **918**（每场景的图标映射断言随层删除；小白 `get_global_rect()` == `cat_rect(stage, depth)` 逐场景比）、真窗口 **162**、渲染截图 **23** 且 5 张图肉眼复核、`bg_band_check` 23/0、**`bg_tone_check` 23/0（本期新增）**、`font_coverage` `text_codepoints=718` `missing_text=0`、`gen_scenes --check` drift 0、`reachability.py` 179,728 条路径 8/9 不变、`make_publish --check` PASS；四平台 pck **1,370,416** 字节逐字节相同（sha256 `76bf7bf83ba4b0…`，**+11,440**，本版起改成**逐条解析 pck 索引**对账，七项闭合：背景 `.ctex` +27,696 / 图标条目 −7,887 / 场景 `.scn` −5,145 / `data/scenes` +233 / `scripts` +276 / `uid_cache` −722 / 索引区 −2,848、对齐填充 −163；条目 245 → 215）；**顺带改掉一条本文与 AGENTS.md 都写错了的事实**：`tools/` 的 `.gd` 从来没进过包（旧结论是拿字节里的字符串命中当条目数——那 12 处 `tools/` 全在 `.godot/uid_cache.bin` 的路径表里），`exclude_filter` 写全两种形式时 `.tscn` 与 `.gd` 一起挡得住，v1.8→v2.5 八个版本的索引实测命中 **0**；泄漏复查 `exports/` / `docs/` / `publish/` / `vibe_images` / `preview/` / `icons/props` 全 0；删掉本期用完的 5 个一次性探针（`ab_sheet_probe` / `bg_sheet_probe` / `cat_bbox_probe` / `stage_check_probe` / `bg_tone_probe`，`bg_tone_check.gd` 作为常驻门禁留下）。剧情、字号、版式几何、角色 9 色板、小白本体一字一像素未动。**24 行站位取值是我按联系表自己判的，欠作者逐张验收**（审阅图与表在 `docs/review/v2.5/` 与 [devlog/v21](../devlog/v21_占位清理站位与背景去阴暗/README.md)）。ModelScope 上传包与逐步说明在 `exports/v2.5/modelscope/`（工具：Godot 4.4.stable headless 命令行四平台导出 + `--windowed` 真窗口 / 渲染截图自检 + `tools/bg_tone_check.gd` 逐张量成品色调 + `tools/bg_band_check.gd` 逐张量对白带 + `tools/palette_probe.gd` 量源图网格与色桶 + Python 3 无第三方依赖做 pck 索引逐条解析、sha256 与逐字节 `cmp`；AI 出图经 `tools/sprite_process.gd` 管线加工（本版未重新生成源图，只换管线参数重出成品）；AI 平台：Qoder Desktop AI 编程助手。上传与部署由用户本人在 ModelScope 账号内执行） |

| v2.6 | ✅ 已完成 | **19 张 Qwen-Image-2512 新背景进包 + 文字带单锚色**（作者：「我手动生成了一些全部来自魔搭社区的 qwen img 2512 在 ai素材文件夹，现在再更新一下游戏，寻找寻找 bug，除了音乐，都要高完成度」）。① `ai素材/` 的 38 张源图（19 个背景名 × 2 变体）按 **md5 与上一版入库记录对账**挑图（12 张取 v1 / 5 张取 v2 / 2 张沿用 v2.5 的源图对调），4 个没有新源图的背景沿用 v2.5 成品；踩到 `_out_name()` 会丢掉含数字的分段（`park_cats1.jpg` → `park.png`），批量前先把源图改成干净名字。② **文字带压暗从「逐格找最近暗色」改成「整块一个锚色」**：逐格规则给 park_cats 压出蓝底 + 棕边 + 梅角的拼块，还往带里注入了画面本来没有的颜色（v2.5 那条带 94.8% 是角色眼蓝 `#4A5478`，公园画面一个蓝像素都没有）；单锚色（带内最多的达标色板色）让整块落成画面自己的地面暗棕 `#6B4630`，19 张新成品**带外像素与旧版逐字节相同**。`bg_tone_check` 色数门槛 8 → 6（旧规则的注入色替 park_cats 凑了色，单锚色之后它诚实地只剩 7 色，门槛量的对象从「带子」改回「画」，理由写进 `tools/bg_tone_check.gd` 注释与 docs/美术风格规范.md §四）。③ 两处站位修正（只改 JSON）：s3_01 left → right（店面地面线 y≈500 踩不到左列，改到店门口地砖）、s4_05 left → center（走廊地面从消失点展开在中心列）；24 格联系表重出到 `docs/review/v2.6/stage_sheet.png`。④ **门禁逮住一个真 bug**：`GameManager.state` 默认值里 `meta.version` 是手写 `"2.5"` 的第二个字面量，按发版顺序提 `GAME_VERSION` 之后 `ui_check` 立刻红（存档会安静声称来自上一版），改成引用常量、从此一处权威。⑤ 发现 s4_05 台词「碎玻璃」与新图不符（旧图玻璃碴是出图偶然产物，提示词从没要求过），保留新图不动台词、留给作者决定。门禁：静态自检 **3,156 / 0**、可玩性 **918 / 0**（scenes=34）、真窗口 **162 / 0**、渲染截图 **23 / 0** 且 5 张图肉眼复核（主菜单显示 v2.6）、`bg_band_check` **23/0**、`bg_tone_check` **23/0**（最低亮度 72 / 最高暗部 58.7% / 最高单色 58.5% / 最少色数 7）、`font_coverage` `missing_text=0`、`gen_scenes --check` drift 0、`reachability.py` 179,728 条路径 8/9 不变、`make_publish --check` PASS；四平台 pck **1,371,632** 字节（sha256 `827d38aba29d15e970dde269dd617fa9ca5237b5701e9f9b247d840f8d63d3fd`，**+1,216**，条目仍 215：19 张背景 `.ctex` 净 +1,150 / `GameManager.gdc` +26 / 两个 JSON +3 / `uid_cache` +38 / 填充 −1）；泄漏复查 `exports/` / `docs/` / `publish/` / `vibe_images` / `preview/` / `icons/props` / `tools/` 全 0。剧情、字号、版式几何、角色 9 色板、小白本体一字一像素未动。**待办 #85 仍欠作者逐张验收**（23 张背景 + 24 格站位；v2.5 已判的 4 格维持原值，本版新改的 s3_01 / s4_05 请复核）。ModelScope 上传包与逐步说明在 `exports/v2.6/modelscope/`（工具：Godot 4.4.stable headless 命令行四平台导出 + `--windowed` 真窗口 / 渲染截图 / 站位联系表自检 + `tools/sprite_process.gd` 背景管线 + `tools/bg_band_check.gd` 与 `tools/bg_tone_check.gd` 逐张量成品 + Python 3 无第三方依赖做 md5 变体对账、pck 索引逐条解析、sha256；AI 出图：作者在魔搭社区用 Qwen-Image-2512 手动生成源图；AI 平台：Qoder Desktop AI 编程助手。上传与部署由用户本人在 ModelScope 账号内执行） |

| v2.7 | ✅ 已完成 | **配乐与环境音恢复——15 首 BGM + 5 个循环环境声 + 10 个一次性音效，全部 CC0 1.0**（作者要求三种风格随剧情自动切换：《去月球》式情感钢琴 / 叙事 / 回忆、《猫咪后院》式温暖治愈日常、《夜廻》式孤独神秘夜城；悲伤克制、温暖留希望、重要结局情绪区分；像素游戏不等于 8-bit）。① 推翻 2026-11-23 的「音频取消」；30 个文件逐曲九项 + 授权证明 + SHA-256 的唯一出处是 [docs/音频素材与授权.md](../docs/音频素材与授权.md)；30 个文件全部来自 OpenGameArt（UI 音效是 Kenney Interface Sounds 的代投），CC-BY / 来源不明 / AI 版权不清一律不采用（GarageBand 的 CC0 误标也排除）。② `AudioManager` 第 5 个 autoload：BGM 与环境声各两个 player 交叉淡入淡出（1.2 / 1.5 s）、8 路 SFX 池、全局按钮点击自动绑定（`set_meta("ui_sfx", ...)` 可覆盖或置空）、Web 首次输入后重起播当前曲目。③ 数据驱动：34 个场景 `bgm` 必填、`amb` / `sfx` 可选，9 个结局 `bgm` 必填且至少 5 种不同情绪；换曲只改 JSON。④ 门禁：`ui_check._test_audio_assets()` 表 ↔ 文件 ↔ 授权文档 ↔ 数据引用四向对账，运行期读 `AudioStreamOggVorbis.loop`（不 grep `.import`）、无孤儿文件、无无人播放曲目；`playtest` 进场景后断言实际 `current_bgm` / `current_amb` 等于数据，结局画面断言 BGM 与该结局一致且环境声已停。⑤ 格式 OGG Vorbis（MP3 循环点有编码器填充）：BGM ≈ -18 LUFS / TP ≤ -1.5 dB，环境声 ≈ -24（呼噜 -26），一次性音效按峰值归一。⑥ 踩到 i18n 扫描把 `"menu.ogg"` 当翻译键的冲突，修法是表里只存无扩展名 stem + `AUDIO_EXT` 拼接，不收窄门禁。门禁：静态自检 **3,472 / 0**、可玩性 **1,043 / 0**（scenes=34）、真窗口 **162 / 0**、渲染截图 **23 / 0** 且 5 张图肉眼复核（主菜单显示 v2.7）、`bg_band_check` **23/0**、`bg_tone_check` **23/0**、`font_coverage` 718 码点 `missing_text=0`、`gen_scenes --check` drift 0、`reachability.py` 179,728 条路径 8/9 不变（剧情一字未动）、`make_publish --check` PASS；四平台 pck **21,408,064** 字节（sha256 `49f4f1dfa8894d358355c66af7cc0dff656b9f7e0f2d37fc3e7db7edf4e0175c`，**+20,036,432**，条目 215 → **277**：30 条 `.oggvorbisstr` +20,015,792、`.ogg.import` 与脚本 +7,948、41 条既有数据/脚本 +3,799、索引与填充 +8,893）；泄漏复查全 0。**音频让 Web 首次加载变长**（wasm 43.7 MB + pck 20.4 MB），素材全部本地化、不依赖外链。ModelScope 上传包与逐步说明在 `exports/v2.7/modelscope/`（工具：Godot 4.4.stable headless 命令行四平台导出 + `--windowed` 真窗口 / 渲染截图自检 + `ffmpeg 9.0.2` 测量与解码 + `oggenc`（vorbis-tools 1.4.3）编码 + Python 3 无第三方依赖做 pck 索引逐条解析与 sha256；AI 平台：Qoder Desktop AI 编程助手。上传与部署由用户本人在 ModelScope 账号内执行）。**作者试听验收 15 首 BGM + 10 个音效与场景映射仍欠着。** |

| v2.8 | ✅ 已完成 | **背景管线只量化、不改色 + 小白 offset 站位微调**（作者 2026-11-29 对着 v2.7 线上截图判「色彩显示什么的都有问题」，随后定下「让管线只做量化、不做改色」；另在 2026-11-29 说「现在调整小白到合适位置，不要在天上飘着」）。① 背景「改色」的两处来源全部撤掉：全项目共用的 17 色板（v2.5 起，把每张源图的色相强行拉齐）与暗部保序抬升（v2.5 起，把深色区域整体提亮），改为**每张背景从自己的源图派生 16 色量化板**——色相不动、只把颜色数收进 16；左下对白文字带从「整块一个锚色」改成**逐色等比压暗**（每个颜色乘各自最浅达标倍率，不再在带里造新色），23 张 1280×720 全部重出，审阅图在 `docs/review/v2.8/`。② `bg_tone_check` 门槛按新管线重校：墨色 0%（量化板不含墨色，出现即泄漏）/ 平均亮度 ≥32 / 暗部 ≤88% / 单色 ≤60% / 色数 ≥12；实测极值 最低亮度 35 / 最高暗部 84.1% / 最高单色 45.7% / 最高墨色 0.0% / 最少色数 16。③ 新增可选场景字段 `offset: [dx, dy]`（整数像素，仅 cat 视角）：两张全局深度锚点（near 脚底 440 / far 372）对不上每张背景自己的地面线，`SceneController.cat_rect(stage, depth, offset)` 是唯一出处、`cat_offset()` 负责解析（不是两个整数就静默归零）、回照视角禁止携带；本版落值 5 个场景（s1_01 `[0,100]` / s1_03 `[-60,10]` / s3_01 与 s3_03 `[0,70]` / s7_08 `[0,40]`）。④ 框底上限统一成 `cat_bottom_limit(rect, choice_count)`：左 / 中列被对白文字（y 548）挡住、右列按该场景选项板顶部算，`ui_check` 与 `playtest` 共用同一判据，任意 offset 都不能把小白推进 HUD（顶 200）或压在文字 / 选项板上。门禁：静态自检 3,472 → **3,535 / 0**（新增 offset 形状、越界与回照禁用断言）、可玩性 **1,043 / 0**（scenes=34，`cat_rect(stage, depth, offset)` + `cat_bottom_limit()` 真跑）、真窗口 **162 / 0**、渲染截图 **23 / 0** 且 5 张图肉眼复核（主菜单显示 v2.8）、`bg_band_check` **23/0**、`bg_tone_check` **23/0**（新门槛下极值见上）、`font_coverage` 718 码点 `missing_text=0`、`gen_scenes --check` drift 0、`reachability.py` 179,728 条路径 8/9 不变（剧情一字未动）、`make_publish --check` PASS；四平台 pck **21,479,760** 字节（sha256 `80a825d30ea4391e8be5280f319fb59651df06b2f9d4b87b544608537d9e4c5f`，**+71,696**，条目 277 → **277**：23 张背景 `.ctex` +70,608 / `SceneController.gdc` +932 / 5 个场景 JSON（offset）+108 / 索引与填充 +48）；泄漏复查 `tools/` / `docs/` / `exports/` / `publish/` / `vibe_images` / `preview/` 全 0，macOS 导出包冒烟与 v2.7 同基线。剧情、字号、版式几何、角色 9 色板、小白本体一字一像素未动。**待办 #85（23 张背景 + 24 格站位逐张验收）与 #115（15 BGM + 10 音效试听）仍欠着**；留作者判断两处：`alley_glass` 新图没有碎玻璃而 s4_05 台词写着「碎玻璃划伤肉垫」、s1_02 窗内对白文字带上的褐色块（作者已圈出，暂缓）。ModelScope 上传包与逐步说明在 `exports/v2.8/modelscope/`（工具：Godot 4.4.stable headless 命令行四平台导出 + `--windowed` 真窗口 / 渲染截图自检 + Python 3 无第三方依赖做 pck 索引逐条解析与 sha256 + `tools/sprite_process.gd` 出图管线；AI 平台：Qoder Desktop AI 编程助手。上传与部署由用户本人在 ModelScope 账号内执行） |

| v2.9 | ✅ 已完成 | **选项贴右下角 + 状态栏对齐**（作者 2026-11-29 圈着线上截图说「文字对话框的背景要纯透明。然后这个对话的选项要调整到最右下角，并且白框外面不要多出来黑色的多余的东西。左上角的体力条等，这五根条与文字中间对齐保持规整」）。① 先分清哪块是代码画的：对白文字下面那块深色是**背景图自己的暗部**（`DialoguePanel` 自 v2.1 起就是纯 `Control`，一个像素也不画），选项外面那圈黑是旧版 `ChoicePanel` 的 `ColorRect` 底板（x 648..1264 / y 460..708），另一个选项的裸黑是 Godot 默认主题「只给聚焦按钮描边」。② `ChoicePanel` 从 `ColorRect` 改成纯 `Control`，几何改成 x 688..1280 / y 472..720（右沿、下沿就是画布角），`ChoiceList` 去掉内边距、仍底对齐；每条选项由 `SceneController.choice_style()` 统一给 2px 白框 + 方角 + 框内**不透明** `CHOICE_FILL`，焦点只把框内底色提亮一档（不换颜色、不加底板）。③ 状态栏 `StatusUI._align_captions()`：五条标签量出最宽的那条当共用列宽，标签 `VERTICAL_ALIGNMENT_CENTER` + 条 `SIZE_SHRINK_CENTER`，于是五条与文字同一中心线、同列同起点、五条等宽；新增 `row_rects()` 把实际落位交给门禁。门禁：`ui_check` 断言 `ChoicePanel` 节点类型且其下不许有 `ColorRect`、右沿 / 下沿贴画布角、`row_rects()` 的中心线 / 列起点 / 等宽；`playtest` 真建按钮后断言每条常态 2px 白框、方角、框内不透明、焦点框同尺寸、**按钮并集 == 面板矩形**。静态自检 3,535 → **3,598 / 0**、可玩性 1,043 → **1,969 / 0**（旧数从 v2.7 起一直没回写，本版一并校正）、真窗口 **162 / 0**、渲染截图 **23 / 0** 且 5 张图肉眼复核（主菜单显示 v2.9）、`gen_scenes --check` drift 0、`reachability.py` 179,728 条路径 8/9 不变（剧情一字未动）、`make_publish --check` PASS；**本版只导出 Web**，pck **21,458,432** 字节（sha256 `26b191bda8ebefe00dcf1957e1e4f740b6d23ea446e49e1ac7e1f42f6b5c0a79`，**−21,328** = 撤底板 + 34 个场景 `.tscn` 几何 + 两个 UI 脚本的样式与对齐代码 + 23 张背景按「不再压暗文字带」重出 + 4 个场景 JSON 的站位 + 索引填充）。④ 同轮复查：按作者在联系表上圈出的 15 格与第二张图的红点重排站位（红点先换算回 1280×720 再投影核对），`offset` 场景 5 → **19**，7 格按剧情改朝向，远端 4 格用 `far` 尺寸；`tools/bg_band_check.gd` 已随文字带压暗删除，文档里残留的门禁条目一并清掉（可读性实测：五张图带内偏低，见 CHANGELOG 第七节）。⑤ 门禁补两条：选项文字区宽度要扣框内边距、`CAT_PANEL_X` / `CAT_TEXT_TOP` / `CAT_TEXT_X` 与模板实例对账。剧情、素材、音频、字号、角色 9 色板一字一像素未动。**线上创空间仍是旧包**（上传由作者本人执行）；待办 #85 / #115 仍欠作者。ModelScope 上传包与逐步说明在 `exports/v2.9/modelscope/`（工具：Godot 4.4.stable headless 导出 Web + `--windowed` 真窗口 / 渲染截图自检 + Python 3 无第三方依赖做 `publish/` 逐字节对账与 sha256；AI 平台：DeepSeek Harness（deepseek-flash）。上传与部署由用户本人在 ModelScope 账号内执行） |

| v2.10 | ✅ 已完成 | **主菜单像素封面 + 版式重排**（作者 2026-11-29 贴出线上 v2.9 的纯色主菜单，要求「做个游戏开局的封面，与游戏整体风格相同」，随后补充「可以适当调整开始界面的布局，但是一定要整个游戏整体风格等统一」）。① 封面：源图 `ai素材/game_cover .jpg`（AI 生成，右下角带平台水印）放大 12% 重裁把水印移出画外，再走 `tools/sprite_process.gd` 的 `kind=bg`（每图派生 16 色、块距 4、只量化不改色）得到 `assets/ui/main_menu_cover.png`（1280×720、16 色、约 39KB）；封面猫的紫蓝色胸兜按白毛两级阴影（亮 248,244,238 / 暗 206,198,190）重上色，与游戏内纯白的小白一致。② 布局：标题/副标题从正中（压着封面路灯）挪到左上深色墙面并加 4px / 3px 描边；菜单列移到右侧 x 660..1220；按钮从 Godot 默认半透明灰换成与选项按钮同一份 `choice_style()`（不透明深底 + 2px 白框 + 方角）；版本号挪到左下（菜单右移后 `ui_check` 逮到「退出」按钮压住它）。门禁：静态 **3,600 / 0**（新增封面与版式断言）、可玩性 **1,969 / 0**、渲染截图 **23 / 0**（5 张图含新主菜单）、drift 0、`make_publish --check` PASS；**本版只导出 Web**，pck **21,470,096** 字节（sha256 `addf17e27676eb1e8d3bb5a82ba4438c29b20b46924886910aae3cb4f0e3b40a`，**+11,664** = 封面 `.ctex` + 主菜单场景/脚本 + 封面 `.import` + 索引填充）。剧情、音频、字号、场景版式与角色 9 色板未动。ModelScope 上传包与逐步说明在 `exports/v2.10/modelscope/`（工具：Godot 4.4.stable headless 导出 Web + `--windowed` 渲染截图 + `tools/sprite_process.gd` 素材管线 + Python 3 做发布对账与 sha256；AI 平台：DeepSeek Harness（deepseek-flash）。封面源图由作者提供（AI 生成），上传与部署由用户本人在 ModelScope 账号内执行） |

| v2.11 | ✅ 已完成 | **34 个场景英文正文 + 英文正文封顶 36px**（作者 2026-11-29 在待办里挑「把英文正文补全」）。① 文本：34 个场景 JSON 补 `beats_en`（116 条）/ 变体 `beats_en`（26 条）/ `text_en`（36 条）/ `hint_en`（36 条）/ `speaker_en`（30 条，统一 `Xiaobai`）；时间行不写 `time_en`，`GameManager.localised_time()` 走 i18n 的 `time.*` 六条。文风与结局卡对齐：现在时、`it` 指小白、破折号用 `-`。② 门禁：`_test_field_consumers()` 先拦下 `hint_en` 未登记（视图会读，`CONSUMED_KEYS` 没写），已补；`_test_english_fit()` 用真实字体量每条 `beats_en` 在 560px × 36px 下的折行高度，超过 144px FAIL。③ 版式修复：英文折行比中文宽，`large`（48px）下三行英文会裁掉最后一行（s1_01 的 `is tiny.` 整句消失）——`SceneController.apply_fonts()` 对 `kind == "body"` 且非中文时 `px = mini(px, 36)`；门禁当场抓出 s7_08 第一条 100 字符（折 4 行），改写成 85 字符后通过。门禁：静态 **3,747 / 0**（+143 条英文断言）、可玩性 **1,969 / 0**、渲染 **23 / 0**、drift 0、`make_publish --check` PASS；英文模式另跑两次真机渲染（normal + large）逐张看过。**本版只导出 Web**，pck **21,482,592** 字节（sha256 `062c8ebbb44d6ad31a5a782ead0d5188155d125520cec016038d4ea81f65efb1`，**+12,496** = 场景英文列 + 36px 封顶与消费登记）。**线上创空间仍是 v2.10**，上传由作者本人执行。ModelScope 上传包与逐步说明在 `exports/v2.11/modelscope/`（工具：Godot 4.4.stable headless 导出 Web + `--windowed` 渲染截图 + Python 3 做发布对账与 sha256；AI 平台：DeepSeek Harness（deepseek-flash）。上传与部署由用户本人在 ModelScope 账号内执行） |

| v2.12 | ✅ 已完成 | **15 首舒缓 BGM + 音效软化 + 2 个剧情音效 + 牛奶碟**（作者 2026-11-30：「背景音乐换为比较舒缓的，不要太沉重」「剧情里的音效，比如咳嗽声天气预报大狗叫声什么的也给补充上」「音效换为偏舒缓阳光的」「剧情里说的东西在素材里也补充上比如火腿肠猫粮等」）。① BGM：15 首全部换新（OpenGameArt CC0），选曲判据是频谱质心与低频占比——旧曲里最沉的三首 `hunger`（0.81 低频）/`danger`（无旋律的持续推）/`ending_dark`（走音钢琴）全部换掉；每首做尾巴 2 s × 开头 2 s 交叉淡化，接缝能量差 ≤ 0.054。② 音效：全部一次性音效过 `highshelf −6 dB @3.5 kHz` + 逐条低通 + 首尾淡入淡出，峰值下调 2–6 dB；新增 `shutter`（三段金属声叠合，s7_06 卷帘门）与 `latch`（s7_03 航空箱扣锁）。③ 摆件：新增 `icon_milk_saucer`（s7_02 的一碟牛奶），摆件表 3 → 4、场景 4 → 5；给 s2_03 加过的伞看过渲染图后撤掉（背景本来就有伞），素材与条目一起删。门禁：静态 **3,905 / 0**、可玩性 **2,169 / 0**、渲染 **27 / 0**、窗口 **162 / 0**、drift 0、`make_publish --check` PASS、可达性 8/9（death 基线未变）。**本版只导出 Web**，pck **20,054,880** 字节（sha256 `d22edbcbd7089fbaa2cd6f96e3b7c8dd96ddb6c9ae684f961952f515c6af73cc`，**−1,427,712** = BGM 20.8 → 16.1 MB，音效 +24 KB、摆件 +1 KB 抵不过）。**线上创空间仍是 v2.11**，上传由作者本人执行。ModelScope 上传包与逐步说明在 `exports/v2.12/modelscope/`（工具：Godot 4.4.stable headless 导出 Web + `--windowed` 渲染截图 + `ffmpeg`/`oggenc` 做响度归一与循环交叉淡化 + `Pillow` 画摆件 + Python 3 做发布对账与 sha256；AI 平台：DeepSeek Harness（deepseek-flash）。上传与部署由用户本人在 ModelScope 账号内执行） |

| v2.13 | ✅ 已完成 | **火腿肠配色 + 猫比例 + 结局文字 + 剧情时钟**（作者 2026-11-30 看到线上截图后提三件事：「火腿肠的素材颜色有点问题」「这个猫太小了，加大一点」「再检查一遍游戏顺序与剧情。把这些文字显示问题修复」）。① 火腿肠：半根肠原来错用角色色板的**内耳粉**与**嘴粉**（给小白的肉垫与鼻头用的），新增色板第 10 色 `#B4553F` 重画——肠身红棕、右端竖直切面、粉色只留切面。② 猫比例：`s4_03`（公园长椅）原来是 `far` 档 128px，而那张背景是长椅在前景的近景构图，`depth` 改 `near` 192px，与另外 21 个近景场景一致。③ 文字：结局卡在 `large`（48px）下**九张全部溢出**（实测 196px 框只装 46 字，`street_bond` 回照 54 字），`EndingSceneController.CARD_BODY_MAX_PX = 36` 封顶；结局图鉴格子 112×60 装不下两行 24px（需 64px），且 `autowrap_mode` 是 `WORD_SMART`（中文无空格 → 找不到断点就放弃），改 `ARBITRARY` + 格高 68。④ 剧情复查三条真问题：`s4_05` 标第 5 天夜而 `s5_01` 是第 5 天白天（**时钟倒退**）→ 改回第 4 天夜；`s1_01` 正文先演了「它探出头」再问「探出头/缩回箱底」→ 改为停在箱内；`s3_04` 首拍写死「（巷口…）」但 `s3_03` 的两条分支一条在便利店后门 → 改为不指定地点。⑤ 新增三条门禁：`_test_ending_fit()`（每档字号 × 九张卡量内容高）、`_test_ending_gallery()` 扩写（格子折行高 ≤ 格高 + 必须 `ARBITRARY`）、`_test_story_clock()`（按幕序 `day×10+时段rank` 不许倒退 + 第七幕必须都在第 7 天）。门禁：静态 **4,215 / 0**（+310）、可玩性 **2,169 / 0**、渲染 **27 / 0**、窗口 **162 / 0**、drift 0、`make_publish --check` PASS。**本版只导出 Web**，pck **20,054,992** 字节（sha256 `8cb4dbdb2ba5decb8c8a098e868c30e2433fb7d949e8f46b51f938e725295986`，**+112** = 摆件重编码 + 三处 JSON + 两个脚本）。**线上创空间仍是 v2.12**，上传由作者本人执行。ModelScope 上传包与逐步说明在 `exports/v2.13/modelscope/`（工具：Godot 4.4.stable headless 导出 Web + `--windowed` 渲染截图 + `Pillow` 重绘摆件 + Python 3 做发布对账与 sha256；AI 平台：DeepSeek Harness（deepseek-flash）。上传与部署由用户本人在 ModelScope 账号内执行） |
| v2.14 | 本地参赛候选 | 修正主菜单续玩、图鉴持久化和多语言选项，补齐上手操作并复跑全部可达结局。四平台本地导出，已验证 macOS 独立应用启动及 Edge Web 交互。见 [更新日志](v2.14/CHANGELOG.md)。工具为 Godot 4.4.stable、Python 3、Node.js、Edge Chromium DevTools Protocol 和 macOS 命令行，AI 平台为 OpenAI Codex。 |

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
- 合计约 65 MB（v2.7 起；v1.9–v2.6 约 45 MB，v1.8 约 44 MB），其中 `index.wasm`
  43,682,606 字节；`index.pck` 大小见下方包体记录（v2.12 换曲后音频降到约 18 MB；v2.11 为 21,482,592；
  v1.8 是 2,014,368，pck 瘦身见 v1.9 CHANGELOG）。托管时这两个大文件走 Git LFS（`publish/.gitattributes`）
- `variant/thread_support=false`，所以**不需要** COOP/COEP 跨源隔离头，普通静态托管即可
- 魔搭创空间（`static` SDK，服务仓库根目录 `index.html`）：上传源文件就是仓库根目录的
  **`publish/`** 这一个目录（理由与内容清单见上方「文件夹结构」，不要手抄）。
  逐步上传说明、`shasum` 校验、部署后用 `curl` 分辨线上 serve 哪一份的命令，都在
  [v2.14 上传说明](v2.14/modelscope/上传说明.md)（机制的完整叙述以 `exports/v2.0/` 那份为出处，
  每版只更新变动的字节数与哈希）
- 上传与部署由用户本人在 ModelScope 账号内执行，开发侧只出文件与步骤
- 网页版与桌面版的行为差异以 [AGENTS.md「已知限制」](../AGENTS.md) 为唯一出处，要点：
  Web 上「全屏」与「画面缩放」的窗口尺寸部分不起作用（`GameManager.manages_window()`
  在 `web` 返回 false）、存档落在浏览器 IndexedDB；
  其余（字号 / 音量 / 语言 / 打字机 / 自动存档 / 键位）一致

### 包体大小（v1.6 起）
PCK 当前为 **20,076,192 字节（v2.14，四平台一致）**。v2.13 为 20,054,992 字节；v2.12 是 20,054,880 字节（约 19.1 MB）；v2.11 是 21,482,592 字节（约 20.5 MB）；v2.10 是 21,470,096 字节（约 20.5 MB）；v2.9 是 21,458,432 字节（约 20.5 MB）；v2.8 是
21,479,760 字节（约 20.5 MB，四平台逐字节相同）；v2.7 是
21,408,064 字节（约 20.4 MB）、v2.6 是
1,371,632 字节（约 1.31 MB）、v2.5 是
1,370,416 字节、v2.4 是
1,358,976 字节、v2.3 是
1,292,816 字节、v2.2 是 1,265,248 字节、v2.1 是 1,224,144 字节、v2.0 是 1,209,184 字节、v1.8 是 2,014,368 字节（约 1.92 MB）；v1.7 及以前是
1,069,824 字节（约 1.07 MB）、三平台一致。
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
| v2.2 | **1,265,248** | +41,104 字节（+3.4%）= **v2.0 以来第一次往包里加图片字节**：38 张新素材各贡献两条索引条目（`res://…` + `.godot/imported/….ctex`），条目 169 → 245、索引区 14,288 → 21,664（+7,376）、新增条目数据 +31,415、既有条目净变 +1,961（34 场景各 −9：`visual` 换成短文件名）、对齐填充 +352，四者正好相加闭合。23 张 1280×720 背景的 `.ctex` 共 18,896 字节、15 张图标的 4,906 字节——扁平纯色 + 逐文件 deflate 才让满幅图这么便宜；**没有条目被移除**；四平台 pck 仍逐字节相同 |
| v2.3 | **1,292,816** | +27,568 字节（+2.2%）= **只换字节、不加条目**：条目仍 245、索引区仍 21,664、图标 `.ctex` 仍 4,906，23 张背景的 `.ctex` 18,896 → **46,506**（+27,610，块距 20 → 8 让 64×36 格变成 160×90 格、色块边界多了 6 倍），差额 −42 是 `tools/sprite_process.gd` 编译后条目与对齐填充的净变；四平台 pck 仍逐字节相同 |
| v2.4 | **1,358,976** | +66,160 字节（+5.1%）= **又是只换字节、不加条目**：索引区仍 21,664、图标 `.ctex` 仍 4,906、角色仍 3,754，包内路径字符串集合与 v2.3 **逐条相同**（253 条，无新增无移除），23 张背景的 `.ctex` 46,506 → **112,570**（+66,064，块距 8 → 4 让 160×90 格变成 320×180 格、格子数 ×4、边界再翻一倍），差额 +96 是 `tools/sprite_process.gd` 与 `GameManager.gd`（版本号）编译后条目与对齐填充的净变；磁盘上的 PNG 原件 260,425 → 420,466 字节；四平台 pck 仍逐字节相同 |
| v2.5 | **1,370,416** | +11,440 字节（+0.8%）= **v2.2 以来第一次「条目变少、字节变多」**。本版起改用**逐条解析 pck 索引**对账（`GDPC` v2 布局：偏移 96 是条目数，每条 = 长度前缀路径 + `uint64 offset/size` + 16 字节 md5 + `uint32 flags`，`rel_pack_offset` 在偏移 24），上面几行的「字符串集合」说法是旧法，会把 `.godot/uid_cache.bin` 里的路径表数成资源条目——本文与 AGENTS.md 曾据此写过「`tools/` 约 90 KB 进包」，实测为 **0**。v2.5 的闭合账：条目 245 → **215**（−30 = 道具图标那 15 条 `.ctex` 与 15 条 `assets/icons/props/` 映射，共 −7,887 字节）、23 张背景的 `.ctex` 112,570 → **140,266**（+27,696：17 色板 + 抬暗部让「一整块黑」变成「多种深色」）、34 个场景的 `.scn` 144,030 → **138,885**（−5,145：每个场景少一个 `VisualIcon` 节点）、`data/scenes/` +233（`stage` / `depth` 两个键）、`scripts/` +276（`cat_rect()`）、`uid_cache.bin` −722（删掉 5 个探针）、索引区 21,664 → **18,816**（−2,848，少 30 条；`rel_pack_offset` 就是这个数）+ 16 字节对齐的尾部填充 −163。七项 +14,451 − 2,848 − 163 正好加回 +11,440；四平台 pck 仍逐字节相同（sha256 `76bf7bf83ba4b0…`），包内 `tools/` 与 `icons/props` 命中 **0** |
| v2.6 | **1,371,632** | +1,216 字节（+0.09%）= **只换字节、不加条目**：条目仍 215、索引区不变，19 张背景的 `.ctex` 各自 ±1.5~7 KB、净 +1,150（题材不同、压缩率不同），`GameManager.gdc` +26（版本号默认值改为引用 `GAME_VERSION`）、`s3_01.json` +1 与 `s4_05.json` +2（`stage` 取值长度差）、`uid_cache.bin` +38（本版一次性探针增删后的路径表净变）、尾部对齐填充 −1；四平台 pck 仍逐字节相同（sha256 `827d38aba29d…`），包内 `tools/` 与泄漏目录命中 **0** |
| v2.7 | **21,408,064** | **+20,036,432 字节（约 +20 MB）= 首次装进音频**：条目 215 → **277（+62）**——30 条 `.oggvorbisstr`（15 BGM + 5 环境声 + 10 音效）**+20,015,792**（BGM 20.8 MB 级、环境声与音效 1.6 MB 级，OGG q2/q4 后的包内字节）、30 个 `.ogg.import` + `default_bus_layout.tres.remap` + `AudioManager.gdc` 等 **+7,948**、41 条既有条目 **+3,799**（34 个场景 JSON 加 `bgm` / `amb` / `sfx`、`endings.json` 加 9 条 `bgm`、i18n 与 `SceneController` / `EndingSceneController` / `SettingsUI`）、索引区与填充 **+8,893**；四平台 pck 仍逐字节相同（sha256 `49f4f1dfa889…`），包内 `tools/` 与泄漏目录命中 **0** |
| v2.8 | **21,479,760** | +71,696 字节（+0.33%）= **只换字节与 5 个 JSON、不加条目**：条目仍 277、包内路径集合不变，23 张背景的 `.ctex` **+70,608**（量化管线改为每图 16 色派生板 + 逐色等比压文字带，单张最大 +6,856）、`SceneController.gdc` **+932**（`cat_rect()` 三参 / `cat_offset()` / `cat_bottom_limit()`）、5 个场景 JSON（offset 落值）**+108**、索引与填充 **+48**；`GameManager.gdc` 只有版本号字面量变化、字节数不变。四平台 pck 仍逐字节相同（sha256 `80a825d30ea4…`），包内 `tools/` 与泄漏目录命中 **0** |
| v2.9 | **21,458,432** | **−21,328 字节（−0.10%）**：`ChoicePanel` 的 `ColorRect` 底板撤掉、34 个场景 `.tscn` 的几何与 `ChoiceList` 内边距、`SceneController.gdc` / `StatusUI.gdc` 的样式与对齐与新增断言、23 张背景按「不再压暗文字带」重出、4 个场景 JSON 的站位与背景重出字节、索引与填充；**本版只导出 Web**，桌面三平台未导出 |
| v2.10 | **21,470,096** | **+11,664 字节（+0.05%）**：`assets/ui/main_menu_cover.png` 的 `.ctex`（1280×720、16 色）+ 主菜单场景新增 `CoverImage`、按钮样式与版本号挪位 + 封面 `.import` + 索引与填充；**本版只导出 Web**，桌面三平台未导出 |
| v2.11 | **21,482,592** | **+12,496 字节（+0.06%）**：34 个场景 JSON 的 `beats_en` / 变体英文 / `text_en` / `hint_en` / `speaker_en`（约 1,400 个英文词）+ `SceneController.gdc` 的英文正文 36px 封顶与 `hint_en` 消费登记；**本版只导出 Web**，桌面三平台未导出 |
| v2.12 | **20,054,880** | **−1,427,712 字节（−6.6%）**：15 首 BGM 全部换新（20.8 MB → 16.1 MB，新曲更短更安静，同 `oggenc -q 1` 编码后更小）+ 音效软化重编码 + `shutter`/`latch` 两个新音效（约 +24 KB）+ `icon_milk_saucer` 摆件（约 +1 KB）；**本版只导出 Web**，桌面三平台未导出 |
| v2.13 | **20,054,992** | **+112 字节（+0.0006%）**：`icon_sausage_half.png` 重画后重编码（色数 6、仍是 32×32）+ `s1_01` / `s3_04` / `s4_05` 三个场景 JSON 的文本与 `day` 改动+ `EndingSceneController.gdc` 的字号封顶 + `EndingGalleryUI.gdc` 的格高与折行改动；**本版只导出 Web**，桌面三平台未导出 |
| v2.14 | **20,076,192** | **+21,200 字节**。四平台字节一致。完整散列与索引核对见 [更新日志](v2.14/CHANGELOG.md)。 |

v1.0→v1.6 每版涨约 0.3–0.4 MB 而没有任何新素材，原因是 `export_filter="all_resources"`
会把 `res://` 下能被导入的文件全部打包——包括 `exports/` 里历次导出的 macOS `icon.icns`，
每发一版就多卷进一份。`exclude_filter` 补上 `exports/*` 后回归正常，甚至小于 v1.0。
v1.8 又回来一次，这次是**索引条目**（Web 导出的三个 PNG 被 Godot 导入），所以除了过滤器
还需要 `exports/.gdignore`。`ui_check` 的 `_test_export_presets()` 会断言四个预设都同时
排除 `tools/` 与 `exports/`、`.gdignore` 存在、`res://exports/` 下没有 `.import`，防止两种回归
（这一项的当代计数见 [devlog/制作流程与审查规范.md](../devlog/制作流程与审查规范.md) 第二节）。

Windows / Linux 的 exe、x86_64 是导出模板的副本（分别 97,496,576 与 69,659,512 字节），
macOS 是 .app bundle，体积大头是引擎自身，不是游戏内容。

## 完整发布清单

功能与内容侧的待完成清单以 [AGENTS.md「待完成内容」](../AGENTS.md) 为唯一出处（游戏本体、
9 结局、设置系统、四平台 + 网页导出、发布门禁均已就位）。只有「发布」特有、不在游戏清单里的项：

- [ ] macOS 代码签名和公证
- [ ] Windows 代码签名（可选）
- [ ] 编写面向玩家的完整游戏说明文档（空间玩家向 README 已起草在 `publish/README.md`）
- [ ] 创建发布页面（itch.io / Steam）
