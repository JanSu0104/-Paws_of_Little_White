# 小白：流浪猫生存物语 - AI 助手开发指南

> 本文档供 AI 助手/agent 使用，确保任何 AI 都可以无缝接手本项目开发。

---

## 项目概述

**游戏名称：** 小白：流浪猫生存物语  
**游戏类型：** 单主角叙事像素风视觉小说  
**开发引擎：** Godot 4.4 (GDScript)  
**数据存储：** JSON  
**目标平台：** Windows / macOS / Linux  

**核心玩法：** 玩家扮演一只被遗弃的流浪猫「小白」，在城市中生存 7 天，通过选择影响剧情走向，最终达成 9 种不同结局。

---

## 用户核心要求（必须遵守）

### 1. 叙事设计
- **单主角视角**：只有小白一个可操作角色
- **回照画面（Echo Scenes）**：剧情中穿插人类视角、监控画面、回忆等，但小白不参与这些场景的决策
- **剧情优先**：所有系统设计服务于叙事体验
- **分支叙事**：玩家选择影响变量和标记，最终决定结局

### 2. 技术偏好
- **框架优先**：先搭建整体框架和布局，再填充详细内容
- **开源工作流**：开发过程记录在 `devlog/` 文件夹，按版本号组织，方便其他创作者学习
- **版本管理**：每次导出在 `exports/vX.Y/` 文件夹，附带 CHANGELOG.md；导出载荷不进 git
  （`publish/` 是唯一例外）、版本记录必须标注实际使用的工具与 AI 平台——完整规范以
  [exports/README.md](exports/README.md) 为准
- **改动后必须跑自动化自检**：`Godot --headless --path . res://tools/ui_check.tscn`
  要看到 `RESULT PASS` 才允许导出；导出前全部门禁（可玩性 / 真窗口 / 渲染截图 /
  字体覆盖率 / 漂移 / 可达性 / 发布校验）的完整清单、命令与预期值以
  [devlog/制作流程与审查规范.md](devlog/制作流程与审查规范.md) 为准
- **单一权威出处（2026-11-20 起，取代旧的「同步更新所有相关文件」）**：每个事实只在
  下表指定的那一份文档里完整书写，其他文档只允许写**一句结论 + 指向权威文件的链接**，
  不复述数字、叙事和教训。规范变更只改权威出处；发现别处在复述长文，就是在制造下一次漂移。
  devlog 各版本篇（`v01_`…`v15_`）是历史记录，不参与收敛。

  | 主题 | 权威文档 |
  |------|----------|
  | 用户约束、技术决策规则、系统架构、已知限制、FAQ、待完成内容 | 本文件（AGENTS.md） |
  | 美术风格：色板、网格、素材规格、出图管线、字体与字形覆盖 | [docs/美术风格规范.md](docs/美术风格规范.md) |
  | 音频：15 BGM + 21 音效的逐曲授权九项、响度管线、分类与场景映射、排除记录 | [docs/音频素材与授权.md](docs/音频素材与授权.md) |
  | 迭代流程、自检门禁命令与项数、审查清单、Godot 静默失败速查表 | [devlog/制作流程与审查规范.md](devlog/制作流程与审查规范.md) |
  | 版本记录（含工具/AI 平台标注）、pck 包体史、打包泄漏教训、导出与分发 | [exports/README.md](exports/README.md) |
  | 创空间上传步骤与排障 | `exports/vX.Y/modelscope/上传说明.md`（当前版本） |
  | 项目对玩家/访客的概览 | [README.md](README.md) |
  | 许可证（代码 MIT / 美术与文字 CC BY-NC-SA 4.0 / 音频 CC0 1.0）与第三方组件范围划分 | [LICENSE](LICENSE) |
  | 对外创作手记（大赛提交物；**每个版本发布时同步更新**） | [devlog/创作手记.md](devlog/创作手记.md) |

### 3. 美术风格（大像素块 + 粗描边 + 扁平纯色 + 统一色板，全项目一致）

> **出图前必读** [docs/美术风格规范.md](docs/美术风格规范.md)。角色、背景、道具、UI、CG
> 共用同一张色板与同一套网格，不允许各画各的。

- **四条硬规则（速记）**：① 大像素块（角色 64×64 画布内只用 16 的整数网格）② 粗描边固定 1px
  `#12102A`（不用纯黑）③ 扁平纯色，禁止渐变 / 抖动 / 噪点 ④ 只用两级阴影。
  **完整规范以 [docs/美术风格规范.md](docs/美术风格规范.md) 为准**：角色 9 色 + 环境 5 色两张表、
  小白外形基线、全部素材尺寸与锚点、AI 出图管线与验收、字体与字形覆盖。要加新色先改那两张色板表和
  `tools/sprite_process.gd` 的 `PALETTE` / `PALETTE_ENV`，再出图。
  **对白文字带：2026-11-29 起不再由管线压暗**——作者当天要求「文字对话框的背景要纯透明」，
  `sprite_process.gd` 撤掉 `_press_text_band()`、`bg_band_check.gd` 删除；可读性只剩 2px 描边与
  素材自身暗部。实测五张图带内低于 3.0 的采样点超过 2%（`window_interior` 69.3% / `street_truck`
  44.2% / `window_interior_night` 27.1% / `park` 24.0% / `rescue_station` 22.4%），是否恢复见
  [docs/美术风格规范.md](docs/美术风格规范.md) §四。
- **像素艺术**：**1280×720 基准分辨率**（16:9），GL Compatibility 渲染器
  - v2.0 从 640×360 升上来：作者的要求是「追求像素风格，不是真的像素少」。640×360 下 24px 中文
    只有 2 格笔画空间，正文想更清楚只能放大字号，而字号一放大版式就装不下——画布本身是瓶颈。
    1280×720 让正文放到 36–48px 还留得下 4 个选项，代价是 1080p 只有 1.5 倍（见「已知限制」）
    与素材画布要重新对齐（见「待完成内容」；作者 2026-11-22 定的答案是**不换角色画布、放大交给
    引擎**，见 [docs/美术风格规范.md](docs/美术风格规范.md) §三）
- **像素显示规范（这组值改了会糊或静默失效；v1.7 把 `scale_mode` 从 `integer` 改成了 `fractional`，
  理由是「玩家拖成什么尺寸都要能玩」，见下面两节）**：
  ```ini
  window/size/viewport_width=1280
  window/size/viewport_height=720
  window/size/window_width_override=2560   # 启动窗口，基准的整数倍
  window/size/window_height_override=1440
  window/stretch/mode="viewport"
  window/stretch/aspect="keep"              # 绝不拉伸；宁可留黑边也不改画面比例
  window/stretch/scale_mode="fractional"    # 任意窗口尺寸都贴得上去（运行时按档位再改）
  textures/canvas_textures/default_texture_filter=0   # 0 = Nearest
  ```
  基准分辨率同时写在 `project.godot` 和 `scripts/core/GameManager.gd` 的 `BASE_VIEWPORT`，
  **`tools/ui_check.tscn` 会断言两者一致**，改一处必然自检失败（这是有意的）
  **`scale_mode` 只是启动值**：运行时 `SettingsManager._apply_display()` 按档位重写
  `content_scale_stretch`，所以只改 `project.godot` 看不出效果，验证必须打在真窗口上
  （`tools/window_probe.tscn` 读 `Window.get_screen_transform()` 的实际倍率与偏移）。

- **缩放档位（`SettingsManager.SCALE_STEPS`，默认 `fit`）—— 玩家侧唯一的规则：
  窗口拖成什么样都能玩，代码不因为「不是整数倍」而动玩家的窗口**：

  | 档位 | 谁决定窗口尺寸 | 画面倍率 | 客户区里的黑边 |
  |------|--------------|---------|--------------|
  | `fit` 自适应（默认） | 玩家 | 分数倍，放大到刚好填满窗口一条边 | 窗口不是 16:9 时有，左右或上下居中 |
  | `int` 整数倍 | 代码：把窗口收到 ≤ 当前尺寸的最大整倍 | 整像素 | 无（这就是 v1.6.1 那一套，改成可选） |
  | `1` / `2` / `3` / `4` / `6` 钉死 | 代码：基准 × 倍数，超出工作区就**按比例夹** | 放得下 = 整像素；放不下 = 退回分数倍 | 无 |

  决策只有一个纯函数：`SettingsManager.window_target_for(current, step, work)`
  （`ui_check` 表格化断言），加上 `uses_grid()` 决定整像素还是分数倍。会 `set_size()` 的只有两种
  情况：`int` / 钉死档，以及**窗口比工作区还大**——那种尺寸画面必然有一部分在屏幕外、标题栏也
  够不着，`clamp_keep_ratio()` 按比例夹回来、不改形状。
  通用不变量写在 `window_probe._test_visible()`：整张画布完整落在客户区里 + 画面仍是 16:9
  （容差 1 个基准像素，分数倍下引擎先把画布取整到整像素，两轴倍率会差 0.1%）+ 恰好填满一条边
  （没填满就是倍率没跟着窗口走，v1.6 那个 bug）。`_test_grid()`（零黑边）**只在 `int` 档断言**。

  **`GameManager._process()` 的两条轮询都保留**（`Window.size_changed` 对程序化改尺寸不发，
  实测见 `tools/scale_probe.gd`）：① `DisplayServer.screen_get_size()` 变了 →
  `SettingsManager.on_display_changed()`；② 窗口自己连续 `WINDOW_SNAP_FRAMES = 4` 帧不变 →
  `SettingsManager.settle_window_size()`。两个坑：拖拽途中每帧都在变，不等稳定期就是跟鼠标抢窗口
  （所以探针的 `SETTLE_FRAMES = 8` 必须大于它，`ui_check` 盯着这个大小关系）；最大化
  （macOS 绿灯 / Windows 最大化按钮）在 `fit` 档**完全归系统管**，v1.6.1 会先
  `set_mode(MODE_WINDOWED)` 再 `set_size()`，等于把玩家的最大化撤销了，现在只有 `int` 档才动它。

  **单位**（本机 1512×982 逻辑 / 3024×1964 物理实测）：`Window.size` 与
  `DisplayServer.screen_get_size()` / `screen_get_usable_rect(0).size` 是**同一单位**（物理像素），
  所以「拿工作区夹一道」可以直接比。反证：向 macOS 要 6048×3480，它自己回落到 3024×842，
  画面按 2.3375 倍画成 1496×842、左右各留 764px —— 完整可见、没拉伸，这就是 `fit` 该有的样子。
  启动时的默认窗口由 `GameManager.apply_window_size()` 取 `largest_canvas_for(work_area())`——
  **工作区里放得下的最大 16:9 画布，不要求整数倍**。旧写法是 `_scale_fitting()` 挑「最大整数倍」，
  基准升到 1280 后 1080p 只能挑到 1×，游戏会开成大屏幕角落里的一个小窗，v2.0 改掉；
  `_scale_fitting()` / `pixel_scale_for()` 仍在，只服务「整数倍」档。存档里是 `int` 或钉死档时，
  `SettingsManager._apply_display()` 会在启动后再吸附一次。它只是**起点，不是笼子**。
  基准 1280 下 `4` / `6` 两档是 5K / 8K 窗口，普通显示器放不下，会按比例夹成分数倍填满工作区——
  选项留着是给真有大屏的人的，不是 bug。

- **素材规格与像素字体**：尺寸基线、字体选型、字号基线、字形覆盖率门禁——全部见
  [docs/美术风格规范.md](docs/美术风格规范.md) §三 / §五，此处不复述。要点只有三条：
  素材一律按 1× 基准像素绘制、放大交给引擎；**字号必须是 `SettingsManager.FONT_GRID`（12px）的
  整数倍**，离开网格笔画会出两种宽度，玩家读到的就是「字糊成一坨」（测量在
  `tools/font_grid_probe.tscn`）；**数据里不许出现 emoji**——2026-11-24 起覆盖率门禁没有任何豁免，
  当年那条「`visual` 的 emoji 算美术占位、放行」随着 emoji、又随着整个 `visual` 字段（2026-11-25）一起删掉了。
  字体栅格化参数（抗锯齿 / 亚像素）归本文件 §6 的硬规则管。
- **素材现状（v2.13 定稿）**：背景 23 张 + 主角 5 朝向接进场景，另有主菜单封面 1 张
  （`assets/ui/main_menu_cover.png`，与背景同一管线：每图 16 色、块距 4；源图去水印后重采样，
  封面猫重上色为白毛）。背景与主角由场景数据的 `bg` / `pose` / `stage` /
  `depth` / `offset` 点名。道具图标那 15 张连同 `visual` 字段、`VisualIcon` 节点、`assets/icons/props/` 整个目录
  **2026-11-25 撤下**（作者：「这些原来代替用的都没有清理干净」——背景真的上场之后，浮在墙上的纸箱图标
  自己变成了新的占位物）。背景 v2.2 进包、v2.3 / v2.4 两次为**块距**重出（作者三次说同一句话
  「什么也看不出来」），v2.5 一次为**色调**重出（「背景的颜色过于暗，颜色过于阴暗了，可以色彩多一点」），
  **v2.6 换成作者用魔搭 Qwen-Image-2512 手动重出的 19 张源图**（4 张无新源图沿用 v2.5：
  `convenience_store` / `park_bench` / `street_corner` / `building_doorway_night`），文字带压暗改为
  「整块共用一个锚色」，旧图的逐格拼块与色数虚高随之一并消失。
  2026-11-29 作者对着 v2.7 线上截图判「色彩显示什么的都有问题」→「让管线只做量化、不做改色」：
  背景改为**每张从自己的源图派生 16 色**，撤掉共用 17 色板与暗部抬升（两者都算改色），文字带改成
  **逐色等比压暗**（颜色 × 最浅达标倍率，不再造锚色）；23 张已按新管线重出，门禁与验收图见
  `docs/review/v2.8/`。
  判据都在 [docs/美术风格规范.md](docs/美术风格规范.md) §三 / §四：块距、每图 16 色量化（无共用板、
  不抬暗部、色相不变）；文字带压暗与门禁已于 2026-11-29 撤掉（见上一条）。半身立绘与结局 CG 仍是作者 2026-11-23 取消的状态，不在待办里。
  **2026-11-30 新增 4 个剧情摆件**（作者：「剧情里说的东西在素材里也补充上比如火腿肠猫粮等」）：
  `assets/props/icon_cardboard_box.png` / `icon_sausage_half.png` / `icon_cat_food.png` /
  `icon_milk_saucer.png`，32×32、
  同一 icon 管线（19 色 = PALETTE 9 + PALETTE_ENV 10，第 10 色 `B4553F` 是 2026-11-30 为火腿肠补的）、双轴居中；
  由场景数据的 `item` / `item_pos`
  点名，只上正文点名的 5 个场景（§2 有字段判据）。这是与已撤下的 `visual` 图标层**不同的东西**：
  那是浮在墙上代替背景的占位，这是站在地面线上的剧情摆件，随背景一起出现。
  `assets/props/preview/` 是审阅图目录，已登记进 `ui_check` 的 `.gdignore` 门禁名单。

### 4. 音频（v2.7 起重新制作，推翻 2026-11-23 的「取消」决定）

- **总线不变**：`audio/default_bus_layout.tres`（Master / BGM / SFX 三条，由
  `tools/make_bus_layout.gd` 生成——4.4 把总线序列化成扁平的 `bus/N/name` 属性，手写格式
  容易得到一个「看起来正常其实是空的」的布局）。音量设置直接映射到
  `AudioServer.set_bus_volume_db()`。BGM 与环境声都走 BGM 总线（一个音乐滑条同时管两者），
  音效走 SFX 总线。
- **素材与授权**：15 首 BGM（`audio/bgm/`）+ 5 个循环环境声 + 16 个一次性音效（`audio/sfx/`），
  全部 CC0 1.0。逐曲九项记录、处理管线、分类映射、排除记录与 SHA-256 **唯一出处是
  [docs/音频素材与授权.md](docs/音频素材与授权.md)**，此处不复述。
- **播放器**：`scripts/core/AudioManager.gd`（第 5 个 autoload，排在 `SettingsManager` 之后）。
  BGM 与环境声各两个 `AudioStreamPlayer` 交叉淡入淡出（1.2 s / 1.5 s），8 路 SFX 池；
  所有 `BaseButton` 经 `get_tree().node_added` 自动绑定点击音，按钮可用
  `set_meta("ui_sfx", ...)` 覆盖或置空退出。
- **数据驱动**：每个场景 JSON 必须有 `bgm`，可选 `amb` / `sfx`；每个结局必须有 `bgm`。
  id 必须在 AudioManager 的 `BGM_TRACKS` / `AMBIENCE_TRACKS` / `SFX_TRACKS` 里，
  `ui_check._test_audio_assets()` 断言「表 ↔ 文件 ↔ 文档 ↔ 数据引用」四向一致：没有孤儿文件、
  没有无人播放的曲目、每个结局曲目必填且至少 5 种不同情绪。`playtest` 在每次进场景后断言
  实际播放的 BGM / 环境声等于数据要求，结局画面断言 BGM 等于该结局曲目且环境声已停。
- **2026-11-30 换曲（作者两句话定了这一版）**：「背景音乐换为比较舒缓的，不要太沉重」+
  「音效换为偏舒缓阳光的」。15 首 BGM 全部换新并统一做了首尾交叉淡化（接缝能量差 ≤ 0.054），
  全部一次性音效过一道 `highshelf -6 dB @3.5 kHz` + 逐条低通的软化链路、峰值统一下调 2–6 dB；
  另补 `cough` / `tv_weather` / `dog_bark` / `truck_horn` / `shutter` / `latch` 六个剧情点名的音效。
  逐曲来源、软化参数与判据只写在 [docs/音频素材与授权.md](docs/音频素材与授权.md)，此处不复述。
- **格式**：OGG Vorbis（MP3 的编码器前后填充会在循环点留静音）。BGM 归一化 ≈ -18 LUFS、
  真峰 ≤ -1.5 dB；环境声 ≈ -24（呼噜 -26）；一次性音效按峰值归一。循环由 `.import` 的
  `loop=true` 保证（15 BGM + 5 环境声），丢了这条设置只会静默播一遍，所以门禁读运行期
  `AudioStreamOggVorbis.loop`。
- **Web**：浏览器会拦截自动播放，首次按键/点击由 `AudioManager._unhandled_input` 重新起播当前曲目。
  音频使包体增加约 18 MB，网页版首次加载变长（见「已知限制」）。

### 5. 设置系统与暂停菜单（v1.6 起）

- **入口**：主菜单「设置」按钮，或游玩中按 Esc 打开暂停菜单再点「设置」。
- **持久化**：`scripts/core/SettingsManager.gd`（autoload，**不要**给它写同名 `class_name`），
  存 `user://settings.json`，带 `schema` 版本号；读档只接受 `DEFAULTS` 里已知的键，
  手改文件塞不进引擎不认识的设置。每个键都过 `_clamp_value()`，非法值回落默认。
- **可调项**（`DEFAULTS`）：语言 `zh`/`en`、字号 `small`/`normal`/`large`、画面缩放
  `fit`（自适应，默认）/`int`（整数倍）/`1`/`2`/`3`/`4`/`6`、全屏开关、帧率上限 `0`（不限）/30/60/120/144、
  三条音量（Master/BGM/SFX，0–100，步进 5）、打字机速度 `slow`/`normal`/`fast`/`instant`、
  自动存档开关、四个可重绑动作。
- **三个旋钮是有意砍掉的，别加回来**：窗口尺寸预设与「画面缩放」重复，而且 `fit` 档下窗口归玩家，
  预设只会跟鼠标抢（v1.6.1 的整数倍吸附就是因为这个被投诉的）；
  `ui_scale`（`content_scale_factor`）只会裁掉固定的 1280×720 版式而不是放大；
  「拉伸填满」直接违反美术规范「绝不拉伸——窗口形状不合时黑边留在短边，而不是把小白拉扁」。
- **字号是绝对像素，且只在字体网格上取值**：`FONT_TABLE` 三档 × 7 类（title/speaker/body/button/
  hud/dense/meta），每个值都是 `FONT_GRID` 的整数倍，所以可用档位只剩 24 / 36 / 48 / 60、
  相邻两档差 50% 而不是 12%，`button` 还被四选列表封顶在 36。第 8 类 `visual`（120px emoji）
  2026-11-24 随 emoji 占位一起撤了，`visual` 字段本身 2026-11-25 连节点带素材整个删掉（§3 素材现状），
  所以 `ui_check` 的字体断言一个例外都没有。全表与测量依据在
  [docs/美术风格规范.md](docs/美术风格规范.md) §五，此处不复述。
  UI 控件必须显式 `add_theme_font_size_override()`，否则继承主题默认值。
  `tools/ui_check.gd` 会在**每一档**下重新量一遍对白面板与四选列表，并对每个生效字号断言上网格。
- **打字机「instant」不是 0 秒**：时长为 0 的 Tween 不可靠地触发完成回调，所以取 0.001s。
- **打字机每字秒数（v1.9 放慢过一轮，`TYPEWRITER_DELAY`）**：`slow` 0.11 / `normal` 0.06 /
  `fast` 0.03 / `instant` 0.001（v1.8 是 0.075 / 0.04 / 0.018）。作者的要求是「全部再慢一些」，
  `fast` 放慢最多因为它原本是「近似跳过」的档，不是给阅读用的档。
  `ui_check` 按 `TYPEWRITER_STEPS` 顺序断言严格递减，**不写死具体数值**——
  再调节奏时只有「顺序反了 / 漏了一档」才会失败。
- **键位**：动作名写在 `SettingsManager.ACTION_*`——`advance`（左键 / Space / Enter）、
  `pause_menu`（Esc）、`quick_save`（F5）、`quick_load`（F9）。`bind_event()` 会先把同一个键
  从别的动作上摘下来，一个键不会同时触发两条命令。4.4 **没有**
  `InputMap.action_set_keys/action_get_keys/action_clear`，只有 `erase_action` / `add_action` /
  `action_add_event`，写错名字 = 整个脚本编译失败。
- **本地化**：`data/i18n/zh.json` + `en.json`（两份键集必须一致，`ui_check` 逐键比对；键数会随文案变，所以不写死在这里），
  运行时用 `Translation.new()` 现场注册（不走 `.translation` 资源：导出包里少导入一个文件就会
  静默丢掉全部 UI 文案）。i18n 两张表只管 UI；**结局文本的双语在 `data/endings.json` 里**
  （`title_en` / `cat_text_en` / `echo_text_en`，9 个结局全齐）。场景正文仍是中文，JSON 里可写
  `beats_en` / `text_en` / `speaker_en` / `time_en`，缺了就回落中文。
- **暂停菜单** `scenes/pause_menu.tscn` + `scripts/ui/PauseMenuUI.gd`：6 个按钮
  返回游戏 / 存档 / 读档 / 回到上一个选择 / 设置 / 返回主界面；`FocusNav.chain()` 负责 ↑↓ 移动，
  Esc 只关最上面那层（判据是 `GameManager.is_top_overlay(self)`，否则设置面板开着时
  一次 Esc 会把两层都关掉）。
- **覆盖层是 `add_child` 的 Control，不是换场景**：`GameManager.open_overlay()` /
  `close_top_overlay()` / `ui_overlay_depth` / `close_all_overlays()`。用 `CanvasLayer`
  承载会绕过内容缩放（见「GDScript 硬规则」），换场景会打断当前对白。
- **回滚**：`StateManager.snapshot_before_choice()` / `rollback_to_last_choice()`
  （`user://choice_snapshot.json`）。状态与场景 ID 一起回退——只回滚状态会让玩家站在
  已经做完决定的下一幕里，属性却退回决定之前。
  v2.14 起新局有独立 `meta.run_id`，回滚只接受本局快照。旧快照和旧存档的缺省 ID 都为空。
- **自动存档**：`SettingsManager.is_autosave_enabled()` 控制，写 `user://auto_save.json`
  （`AUTO_SLOT = -1`，与 5 个手动槽分开）。
- **存档与图鉴**：v2.14 起写入先落同目录临时文件，再替换原文件。读档先验证场景，再更新内存。
  `user://ending_gallery.json` 单独保存已解锁归宿，旧存档里的归宿记录在读取时合并。
- **对白操作**：画面右下角按钮随对白显示「显示全文」「继续」或「做出选择」，选项出现时隐藏。
  右上角「暂停」与 Esc 共同打开暂停菜单。切换语言保留当前对白位置，覆盖层关闭后恢复原焦点。
- **游戏图标**：`assets/icons/icon_128.png`（128×128 RGBA），由 `tools/make_icon.gd`
  从小白正面素材生成，仍在 9 色色板内、可复现。`project.godot` 的
  `application/config/icon` 指向它，`tools/ui_check.gd` 断言它不等于 Godot 默认的
  `res://icon.svg` 且文件存在。`export_presets.cfg` 里 Windows/Linux 预设显式写同一个路径、
  macOS 预设留空——留空时 Godot 会用项目图标生成 `.icns`（实测 v1.6 的 icns 就是小白）。
  **但 Windows 的 `.exe` 文件图标换不掉**：4.4 不改写 exe 资源段，见「导出流程」的说明。
- **平台差异（v1.8 起，Web 与 headless 都没有归我们管的窗口）**：判据是一个纯函数
  `GameManager.window_is_ours(name)`（`name != "headless" and name != "web"`）+
  `manages_window()`，四个调用点各挡一道——`apply_window_size()`、`_process()` 的两条轮询、
  `SettingsManager._apply_display()`、`settle_window_size()`。
  **内容缩放四行（`content_scale_size` / `mode` / `aspect` / `stretch`）照旧执行**，Web 该缩还是缩，
  只是不再改窗口。根因是实测出来的：Web 上 `Window.set_size()` 不动浏览器里的画布，只缩小引擎
  自己的 viewport，v1.8 第一个网页版构建因此把 1242×1326 的画布画成角落里的 640×360 且点击错位。
  对玩家的后果：网页版「全屏」与「画面缩放」的窗口尺寸部分无效（整数倍 / 分数倍清晰度仍有效），
  存档落在浏览器 IndexedDB。别用 `if OS.has_feature("web")` 到处分支，走这一个函数。

### 6. UI 版式与可读性硬规则（v1.9 起）

> 这三条都是「玩家每天摸得到」的规则，改任何一条都要同时改门禁，不要只改场景文件。

- **承载文字的背景必须 `a == 1.0`**。全项目**唯一**有意半透明的是场景模板里的 `EchoOverlay`
  （回照画面四色洗色，`a` = 0.15 / 0.1 / 0.3 / 0.1）——它盖的是**图**不是字，半透明就是它的功能。
  `ui_check._test_panel_opacity()` 把六个面板场景摊平，按 `WASH_NODES = ["EchoOverlay"]`
  走**二选一**断言：白名单里的必须 `0 < a < 1`（被误改成 1.0 同样失败），其余必须 `a == 1.0`。
  `ECHO_OVERLAY_COLORS` 那张运行期查表另外单独断言（它不在场景文件里，摊平抓不到）。
  **`font_color` 上 0.8–0.9 的 alpha 不在这条规则里**——那是文字的弱化，不是背景。
  **这条规则管的是「存在的背景」**：模板的 `DialoguePanel` 自 2026-11-23 起是纯 `Control`、
  根本不画背景（作者圈着 s1_01 的文字说「把这个文字的背景去掉」），位置 / 尺寸 / 锚点与之前
  一个字没动。它不归这条规则管，归 `_test_template_scene()` 的**节点类型断言**管——
  是 `ColorRect` 就 FAIL，因为 `_test_panel_opacity()` 只拦半透明，把深色板原样加回来它一声不吭。
  当前取值：`main_menu` `Color(0.09,0.08,0.12,1)`、`ending` `(0.06,0.04,0.08,1)`、
  三个覆盖层的 `Dim` `(0.04,0.03,0.07,1)`。`ChoicePanel` 从 2026-11-29 起也**不画背景**
  （纯 `Control`），所以它不在这张表里——见下一条。
- **底部一条带：对白在左、选项贴右下角**（1280×720 基准）：
  `DialoguePanel` x 16..632、y 460..708（616×248，`large` 档 48px 正文留 3 行）；
  `ChoicePanel` x 688..1280、y 472..720——**右沿、下沿就是画布角**（作者 2026-11-29
  「选项要调整到最右下角」），两框中间留 56px 缝。`ChoiceList` `separation = 8` +
  `alignment = VBoxContainer.ALIGNMENT_END`，按钮 `CHOICE_WIDTH = 592` / `CHOICE_PAD = 20`。
  **两个面板都只是排版容器，不画任何背景**：`DialoguePanel` 自 2026-11-23 起是纯 `Control`，
  `ChoicePanel` 2026-11-29 也改成纯 `Control`（同一句「白框外面不要多出来黑色的多余的东西」），
  `_test_template_scene()` 对两者都断言**节点类型，且面板下不许有任何 `ColorRect`**。
  **每个选项是自带 2px 白框的方框**（`SceneController.choice_style()`：框内不透明 `CHOICE_FILL`、
  方角；focus 只把框内底色提亮一档，边框始终是同一条白框），白框就是选项最外层的像素——默认主题只给聚焦
  按钮描边，另一个选项会露出一块裸黑，那正是作者圈出来的形状。`playtest` 断言
  「按钮并集 == 面板矩形」，多出的一圈就是「多余的黑」。
  **面板下沿钉死在 720（画布底）、上沿按实际选项数收缩**（`SceneController.choice_panel_height()`），
  所以 2 个选项就是 2 个按钮高，不再按 4 个选项定死一块空板。
  `ui_check._check_layout_boxes()` 锁：右沿/下沿贴画布角、中心 x 落在右半、4 选项不越出
  对白带上沿、列表**底对齐**；`playtest._check_choice_band()` 真建按钮后再量：面板高 == 内容高、
  列表不出面板、每个按钮常态带 2px 白框、焦点框同尺寸、按钮并集 == 面板。
  **状态栏五条同一套「规整」判据**：标签列宽取五条里最宽的一条（`StatusUI._align_captions()`），
  条与文字共用一条中心线、五条等宽、同列起点一致；`ui_check._check_status_capacity()` 读
  `StatusUI.row_rects()` 量实际落位（作者 2026-11-29「这五根条与文字中间对齐保持规整」）。
  容量判据（分栏后）是 `MIN_LINE_GLYPHS = 10` **加上**「全剧本最长台词 ≤ 每行字数 × 行数」
  （large 档 11 × 3 = 33，实测最长 26 字）。
  改版式只改 `scenes/act1/template_scene.tscn` 再 `python3 tools/gen_scenes.py`，
  34 个场景不手改。
- **像素字体只许改渲染方式，不许换字体**（除非作者批准）。Fusion Pixel 12px 按 8×8 网格设计，
  和「大像素块」规范同源；抗锯齿一糊就把它自己的像素格抹平了。
  `assets/fonts/fusion_pixel_12px_zh_hans.woff2.import` 的三条取值是硬规则：
  `antialiasing=0`（None）、`subpixel_positioning=0`（Disabled）、`hinting=1`（Light，
  关掉会让部分字号基线漂，实测 Light 最稳）。A/B：软光晕像素 1.32% → 0%、墨迹像素 2096 → 2135。
  **门禁读运行期而不是 grep `.import`**：`ui_check._test_font_raster()` 问
  `ThemeDB.fallback_font` 要实际取值——`.import` 写了但没重新导入是本项目最熟的静默失效，
  只有问引擎才能证明设置真的生效了。改完 `.import` 必须强制重新导入再验证。

- **英文正文封顶 36px，且由门禁量折行**：对白框 `DialogueText` 高 144px，48px 正文只放得下两行；
  英文 beat 在 `large` 下会折到三行、第三行被裁掉（v2.11 截图里 s1_01 的 `is tiny.` 整句消失）。
  `SceneController.apply_fonts()` 因此对 `kind == "body"` 且非中文时 `px = mini(px, 36)`；
  `ui_check._test_english_fit()` 用真实字体逐条量 `beats_en` / 变体英文在 560px × 36px 下的折行高度，
  超过 144px 直接 FAIL。改对白框几何或这个封顶值时必须同时改它。

---

## 项目结构

```
aigame/
├── AGENTS.md              # 本文档（AI 助手指南）
├── project.godot          # Godot 项目配置
├── export_presets.cfg     # 导出预设
├── README.md              # 项目说明
├── index.html             # v05 的 Web 可玩原型（单文件，保留作开源流程记录），**不要覆盖它**。
│                          #   创空间根目录的 index.html 是另一个同名文件：当期 Godot Web 入口页
│                          #   （含 GODOT_CONFIG），v05 在那边改名 v05_demo.html。
│                          #   上传用的整套文件在 publish/（下面那个目录），不要拷到别处
├── publish/               # 创空间上传包 = 空间仓库根目录应有的样子：12 个文件平铺 + SHA256SUMS.txt
│   ├── .gdignore          # 必须有：少了它 Godot 会导入 index.png 那三张 PNG 并打进四平台 pck
│   ├── index.html / index.js / index.wasm / index.pck / index.png / index.icon.png
│   │   index.apple-touch-icon.png / index.audio.worklet.js / index.audio.position.worklet.js
│   ├── v05_demo.html      # v05 原型的留档副本（与根 index.html 逐字节相同）
│   ├── README.md          # 玩家向空间 README（与本仓库的 README.md 同名不同内容，别混）
│   ├── .gitattributes     # 声明 *.wasm / *.pck 走 LFS（空间侧需要）
│   └── SHA256SUMS.txt     # 由 tools/make_publish.py 重写；git 只挡 wasm 与 pck 两个大二进制
├── audio/                 # default_bus_layout.tres（Master/BGM/SFX）
│   ├── bgm/               # 15 首 OGG（循环；曲目 id 与授权见 docs/音频素材与授权.md）
│   └── sfx/               # 5 个循环环境声 + 16 个一次性音效（OGG）
│
├── data/                  # 游戏数据（JSON）
│   ├── endings.json       # 9 种结局定义
│   ├── i18n/              # zh.json / en.json，UI 文案与结局文本
│   └── scenes/            # 场景数据
│       ├── act1/          # 第一幕「纸箱」（4 场景）
│       ├── act2/          # 第二幕「雨」（4 场景）
│       ├── act3/          # 第三幕「火腿肠」（4 场景）
│       ├── act4/          # 第四幕「试探」（5 场景）
│       ├── act5/          # 第五幕「猫群」（4 场景）
│       ├── act6/          # 第六幕「十字路口」（5 场景）
│       └── act7/          # 第七幕「归宿」（8 场景）
│
├── scenes/                # Godot 场景文件（.tscn）
│   ├── main_menu.tscn     # 主菜单
│   ├── ending.tscn        # 结局画面
│   ├── ending_gallery.tscn # 结局图鉴（手工维护，主菜单与结局画面共用）
│   ├── pause_menu.tscn    # 暂停菜单（手工维护，不由模板生成）
│   ├── settings.tscn      # 设置面板（手工维护）
│   ├── save_load.tscn     # 存/读档列表（手工维护）
│   ├── act1/              # 第一幕场景
│   │   ├── template_scene.tscn  # 场景模板
│   │   └── s1_01.tscn ...
│   └── act2/ ... act7/
│
├── scripts/               # GDScript 脚本
│   ├── core/              # 核心系统
│   │   ├── GameManager.gd      # 游戏状态 + 窗口缩放（autoload）
│   │   ├── StateManager.gd     # 存档 / 自动存档 / 选择快照（autoload）
│   │   ├── SettingsManager.gd  # 设置持久化与应用（autoload）
│   │   ├── AudioManager.gd     # BGM / 环境声 / 音效（autoload，第 5 个）
│   │   ├── EndingJudge.gd      # 结局判定（static，非 autoload）
│   │   └── ...
│   ├── data/
│   │   └── DataLoader.gd       # 数据加载（autoload）
│   ├── scenes/
│   │   ├── SceneController.gd      # 场景控制器（对话 + 选择 + 回照遮罩）
│   │   ├── EndingSceneController.gd # 结局场景控制器
│   │   └── ...
│   └── ui/                     # 全部是场景内 Control，非 autoload
│       ├── StatusUI.gd         # 状态栏 HUD（挂在模板的 StatusPanel 节点上）
│       ├── MainMenuUI.gd       # 主菜单 UI
│       ├── PauseMenuUI.gd      # 暂停菜单（6 个按钮 + 天数/幕次）
│       ├── SettingsUI.gd       # 设置面板（4 个标签页）
│       ├── SaveLoadUI.gd       # 存/读档列表
│       ├── EndingGalleryUI.gd  # 结局图鉴九格（static build()，主菜单覆盖层与结局画面共用）
│       └── FocusNav.gd         # ↑↓←→ 键盘导航（所有面板共用）
│
├── tools/                 # 开发期工具（不参与运行时，也不进导出包，见「导出流程」）
│   ├── ui_check.gd/.tscn       # headless 静态自检（语法/引用/版式/文案/字体/透明度/音频/导出预设）
│   ├── playtest.gd/.tscn       # 动态可玩性：真按按钮、真换场景、真回滚、真键盘选选项，含 ObjectDB 泄漏上限
│   ├── window_probe.gd/.tscn   # 真窗口验证：任意尺寸可玩、档位吸附、绿灯最大化、显示器变化
│   ├── render_shot.gd/.tscn    # 渲染截图检查，5 张图落 /tmp/xiaobai_shots（各项门禁数量见 devlog/制作流程与审查规范.md）
│   ├── font_coverage.gd        # 字形覆盖率：玩家能读到的每个码点问内置字体有没有（ui_check 共用判据）
│   ├── bg_tone_check.gd        # 每张背景整体亮度/暗部/单色/墨色占比（v2.5 色调门禁，ui_check 共用判据）
│   ├── stage_sheet.gd/.tscn    # 24 格站位联系表（作者逐张验收用，改完 stage/depth/offset 重跑即覆盖）
│   ├── bg_flatness_probe.gd    # 源图平涂度：色桶数、top-14 覆盖、渐变占比（docs §三 那组数字的出处）
│   ├── font_grid_probe.gd/.tscn # 逐字号渲染中文并量笔画宽度（FONT_GRID=12 的实测出处，v2.0）
│   ├── reachability.py         # 穷举 18 万条选择路径，报告 9 个结局的可达性
│   ├── gen_scenes.py           # 模板 → 34 个场景 .tscn 再生成（含 --check 漂移检测）
│   ├── make_publish.py         # 创空间发布目录 publish/ 的重建与上传前门禁（含 --check）
│   ├── sprite_process.gd       # AI 大图 → 真素材，按 kind 三条走法：64 sprite / 32 icon / 1280x720 bg
│   │                           #   （抠底 + 吸附该 kind 的色板 + 对齐锚点；bg 只量化，不烧文字带）
│   ├── palette_probe.gd        # 参考图 → 色板 / 网格间距探测
│   ├── make_icon.gd            # 小白正面素材 → 128×128 游戏图标（同色板，可复现）
│   ├── make_bus_layout.gd      # 生成 audio/default_bus_layout.tres（Master/BGM/SFX）
│   └── api_probe*.gd/.tscn、scale_probe.*  # 一次性 API 探针；SettingsManager 注释引用它们作为出处
│
├── assets/                # 正式素材（Godot 自动导入，会进包）
│   ├── fonts/fusion_pixel_12px_zh_hans.woff2  # 内置像素字体（[gui] theme/custom_font）
│   ├── fonts/licenses/    # 字体许可证原件（Fusion Pixel / Ark Pixel / Cubic 11 / Galmuri）
│   ├── icons/icon_128.png # 游戏图标（tools/make_icon.gd 生成）
│   ├── backgrounds/       # 场景 `bg` 指向的 1280×720 满幅图 23 张（缺图仍回落纯色；色调有门禁）
│   ├── props/             # 剧情摆件 4 张 32×32（场景 `item` 点名，`item_pos` 给落点；preview/ 不进包）
│   └── sprites/xiaobai/   # 小白 5 朝向 64×64 + 图集；preview/ 是审阅图（.gdignore，不进包）
│
├── vibe_images/           # AI 出图中间产物（有 .gdignore，不导入、不打包；也已 .gitignore）
│
├── docs/                  # 设计文档（有 .gdignore：里面有 1 MB 宣传海报，不能被导入器打进 pck）
│   ├── 美术风格规范.md         # 色板 / 网格 / 描边 / 管线（出图前必读）
│   ├── 音频素材与授权.md       # 15 BGM + 21 音效：逐曲九项授权、管线、映射（音频唯一出处）
│   ├── 背景出图提示词.md       # 23 张背景可直接粘贴的源图提示词（作者自出图时按这份的措辞生成）
│   ├── 世界观与剧情大纲.md
│   ├── 分支叙事与游戏状态设计.md
│   ├── 小白流浪猫生存物语-剧情脚本.md    # 完整剧本（文件名里没有空格）
│   ├── 小白流浪猫生存物语-游戏档案.md    # 设计基线：变量、标记、结局条件
│   └── Godot4 项目结构与技术实现.md
│
├── devlog/                # 开发日志（开源工作流记录）
│   ├── README.md
│   ├── 制作流程与审查规范.md    # 迭代链路 + 三层审查清单 + Godot 静默失败速查表
│   ├── AI工作流模板.md      # 文件名里没有空格
│   ├── 快速参考卡片.md
│   ├── 创作手记.md          # 对外创作手记母本，发版时同步更新（见权威出处表）
│   └── v01_概念与世界观/ ... v16_高分辨率与字体网格/
│
└── exports/               # 导出版本管理（有 .gdignore：导出物不是项目资源，见「导出流程」）
    │                      # 载荷目录（windows/macos/linux/web）不进 git，只跟踪文档；
    │                      #   唯一例外是仓库根目录的 publish/（只挡 wasm 与 pck 两个大二进制）
    ├── README.md          # 版本管理说明
    ├── v1.0/              # 初始版本
    │   ├── CHANGELOG.md
    │   ├── windows/
    │   ├── macos/
    │   └── linux/
    ├── v1.1/ ... v1.7/    # 后续版本
    ├── v1.8/              # 上线版：四平台 + web/ + modelscope/（只有上传说明）
    ├── v1.9/              # 手感与版式 + pck 瘦身首次出货
    ├── v2.0/              # 基准 1280×720 + 字号上字体网格 + 剧情收束
    ├── v2.1/              # 素材接线 + 结局图鉴 + counts 撤下 + LICENSE + 对白背景撤掉
    ├── v2.2/              # 23 张背景 + 15 张道具图标进包，emoji 占位退场，
    │                      #   对白文字带门禁 + 存档版本号对账
    ├── v2.3/              # 背景返工第一轮（23 张重出，根因在出图管线不是渲染）
    ├── v2.4/              # 背景块距落到源图自己的网格（23 张第二次重出 + 块距门禁）
    ├── v2.5/              # 占位清理（`visual` 整层撤下）+ `stage` / `depth` 站位
    │                      #   + 背景去阴暗（17 色板 / 保序抬暗部 / `bg_tone_check.gd`，23 张第三次重出）
    ├── v2.6/              # 19 张背景换作者 Qwen-Image-2512 新图 + 文字带单锚色
    │                      #   + 两处站位修正（s3_01 / s4_05）+ 版本号字面量 bug
    ├── v2.7/              # 配乐与环境音恢复（15 BGM + 5 循环环境声 + 10 音效，全 CC0）
    │                      #   + AudioManager 第 5 个 autoload + 场景/结局 `bgm` 必填
    ├── v2.8/              # 背景管线只量化不改色（每图 16 色派生板 + 文字带逐色等比压暗）
    │                      #   + 可选 `offset` 站位微调（5 个场景落值）
    ├── v2.9/              # 选项贴右下角（688..1280 / 472..720）+ 每条选项 2px 白框
    │                      #   + 状态栏五条同中心线与列宽（只出 Web）
    ├── v2.10/             # 主菜单像素封面（1280×720、16 色、块距 4）+ 版式重排
    │                      #   标题左上 / 菜单右侧 / 按钮不透明像素框（只出 Web）
    ├── v2.11/             # 34 个场景英文正文 + 英文正文封顶 36px（只出 Web）
    ├── v2.12/             # 15 首舒缓 BGM + 音效软化 + 2 个剧情音效 + 牛奶碟（只出 Web）
    └── v2.13/             # 当前版本：火腿肠配色 + 猫比例 + 结局文字 + 剧情时钟（只出 Web）
                           #   四平台 + web/ + modelscope/ 每一版都是这一套目录
                           #   （发到创空间时上传用的 12 个文件在仓库根目录的 publish/，不在这里）
```

---

## 核心系统设计

### 1. 游戏状态（GameManager.state）

```gdscript
{
    "meta": {"version": "2.1", "act": 1, "scene": "s1_01", "cam": "cat", "day": 1, "timestamp": 0},
    "vars": {"stamina": 70, "health": 100, "trust": 10, "wild": 30},  # 小白属性
    "npc": {"heart": 0},                                              # 世界心软值
    "flags": [],                                                      # 剧情标记
    "history": [],                                                    # 选择历史
    "ending_gallery": []                                              # 已解锁结局
}
```

### 2. 场景数据格式（JSON）

```json
{
  "id": "s1_01",
  "act": 1,
  "cam": "cat",              // cat / human_pov / monitor / memory / bird
  "pose": "front",           // 仅 cat 视角：front / three_quarter / left / right / back
  "day": 1,
  "time": "傍晚",
  "bg": "entrance_dusk",
  "bgm": "sad",              // 必填：AudioManager.BGM_TRACKS 的 id
  "amb": "wind",             // 可选：AMBIENCE_TRACKS 的 id（环境声随场景淡入淡出）
  "sfx": "car",              // 可选：进场时播一次的音效 id
  "stage": "left",           // 仅 cat 视角：left / center / right（中心 x 320 / 640 / 960）
  "depth": "near",           // 仅 cat 视角：near = 192 框脚底 y 440 / far = 128 框脚底 y 372
  "offset": [0, 100],        // 可选，仅 cat 视角：微调像素 [dx, dy]（把脚底对齐背景的地面线）
  "item": "cardboard_box",   // 可选：剧情点名的摆件 id（SceneController.ITEM_SIZES）
  "item_pos": [470, 535],    // item 必填：绘制部分底边中点的落点（1280×720 画布像素）
  "speaker": "小白",
  "beats": ["节拍 1", "节拍 2"],
  "variants": {              // 可选，根据条件显示不同节拍
    "variant_name": {
      "condition": "npc.heart >= 25",
      "beats": ["额外节拍"]
    }
  },
  "choices": [               // 可选，无 choices 则为回照场景自动推进
    {
      "text": "选择文本",
      "hint": "效果提示",
      "condition": "flags.opened_window && vars.trust >= 60",  // 可选，不成立就整条不显示
      "effects": {
        "vars": {"trust": 10},
        "npc": {"heart": 5},
        "flags_add": ["flag_name"],
        "flags_remove": ["old_flag"]
      },
      "next": "s1_02"
    }
  ],
  "next": "s1_02"            // 回照场景使用，自动推进到下一场景
}
```

> `effects` 只认 `GameManager.CHOICE_EFFECT_KEYS` 里的四个键
> （`vars` / `npc` / `flags_add` / `flags_remove`），写错名字会被忽略而不是报错。
> `counts` 于 2026-11-23 撤下：34 个场景从没给过、没有任何 condition 或结局读过，与死字段
> `cg` / 无人消费的 `bg` 同形。未来的「生存钟」要加计数器，必须在同一次改动里连消费它的代码一起加。
> **`hint` 是玩家读到的后果，不是内部字段的复述**：数字（体力 / 健康 / 信任 / 野性 / 心软）与
> 标记都必须和 `effects` 双向对上，标记走 `ui_check.FLAG_HINT_LABELS` 这张玩家语言表，
> hint 里出现 `[a-z][a-z_]{2,}` 形式的内部标识即失败。判据与豁免（变体给的 `opened_window` /
> `called_help` / `ignored` 没有 hint 可写）在 `tools/ui_check.gd` 的 `_check_choice_hint()`。
> `next` 用哨兵 `ending_demo` 表示「这里交给结局判定」。
> **每个数据字段都必须有人消费**（2026-11-22 起有门禁）：`ui_check._test_field_consumers()`
> 把 `data/scenes/` 三层（场景根 / choice / variant）出现过的键与 `SceneController.CONSUMED_KEYS`
> 对账，`data/endings.json` 与 `EndingSceneController.CONSUMED_KEYS` 对账——`bg` 曾经带着 23 个值
> 挂了二十个版本没人读，`cg` 指向过九张从没画过的图，两者都是这条断言要拦的形状。
> `bg` 现在的消费路径是 `SceneController.background_path()` → `assets/backgrounds/<bg>.png`，
> 名字只允许 `[a-z0-9_]`（`is_valid_filename()` **接受 `..`**，所以不能用它挡路径上跳），
> 图不在就隐藏 `BackgroundImage`、沿用模板纯色 `Background`——缺素材不会渲染成一块白。
> `pose` 的消费路径同理：`SceneController.cat_sprite_path()` → `xiaobai_<pose>.png`，**没有默认朝向**
> （漏写不会让小白自己转过来面对玩家），且回照视角不许带 `pose`——她不在那些画面里。
> 三条判据在 `ui_check._test_cat_poses()`：cat 场景必须声明、值必须在 `CAT_POSES` 里、每个朝向的文件
> 必须真的存在，因为「未知名字 → 隐藏节点」是一种不报错的消失。
> `stage` / `depth` 不是文件名而是**框**（2026-11-25 起，作者判「主角小白的位置有时候也不对」）：
> 唯一出处是 `SceneController.cat_rect(stage, depth, offset)`（`CAT_STAGES` 三列 320/640/960 ×
> `CAT_DEPTHS` 两档 near 192/440、far 128/372），视图与门禁共用它，**没有默认值**——拼错或漏写得到
> 零号框，也就是小白不见，同样一声不响。判据并进 `ui_check._test_cat_poses()`：cat 场景两字段必填、
> 回照视角禁止带、值必须在表里、六组 `cat_rect()` 全部落在插画带内且左列不与中列重叠、非法名字必须
> 返回空矩形。
> `offset` 是**可选**的第三项（2026-11-29 起，作者判「现在调整小白到合适位置，不要在天上飘着」）：
> 两张全局深度锚点对不上每张背景自己的地面线，就按场景微调 `[dx, dy]` 整数像素，比如 s1_01 的
> `[0, 100]` 把脚底从 440 落到巷子地面的 540。回照视角同样禁止带；形状不对（不是两个整数）静默
> 落回零偏移，所以 `ui_check` 与 `playtest` 都断言形状，并按 `SceneController.cat_bottom_limit(rect,
> choice_count)` 断言「框顶不进 HUD（y 200）、框底不压对白文字（y 548）与选项板（顶部按选项数收缩）」——
> 这一列被哪块板先挡住就按哪块算，所以右列的脚底上限随选项数变。
> `item` / `item_pos` 是**剧情点名的摆件**（纸箱 / 半根火腿肠 / 猫粮 / 一碟牛奶，2026-11-30 起）：
> `item` 取自 `SceneController.ITEM_SIZES`（四个道具，绘制尺寸 96–192，全部是 32px 素材的整数倍），
> `item_pos` 是**绘制部分底边中点**的落点——按图标的不透明区域算，不是 32×32 画布，否则透明边距会把
> 道具抬离地面。与 `stage` / `depth` 一样**没有默认落点**：item 有而 item_pos 缺/形状坏，节点静默隐藏，
> 所以 `ui_check._test_scene_items()` 逐场景断言（名字在表里、图标文件存在、落点两个整数、经
> `item_rect()` 算出的框在画布内且不进 HUD y 200），`playtest` 进场景后量运行期矩形与画序（在
> `CatSprite` 之前，小白站在道具前）。只有剧情正文点名道具的 5 个场景上了摆件（s2_01 / s3_01 /
> s3_04 / s7_02 / s7_08），回照视角不带。
> **`beats` 不能为空**：空 beats 的场景一进树就自走，等于同一帧第二次换场景（见「GDScript 硬规则」），
> `tools/ui_check.gd` 会直接拒绝。
> 英文可选字段：`beats_en` / `text_en` / `speaker_en` / `time_en`，缺任一个就回落中文。
> **标记两头都要闭合**（v2.0 起有门禁，两条方向不同的断言一起才算「标记有意义」）：
> `flags_add` 给出的每个标记必须被某个 `condition` 或 `data/endings.json` 读到
> （`ui_check._test_flag_lifecycle()`——没人读就等于玩家按了没按，s4_03 的 `fear_human` 历史上是
> 这么挂了四个版本）；反过来 `condition` 引用的标记必须真的有人给出（`_check_condition_vocabulary()`）。
> **`bgm` 必填、`amb` / `sfx` 可选**（v2.7 起）：id 必须在 AudioManager 三张表里，
> 文件、循环设置、数据引用与授权文档四向对账在 `ui_check._test_audio_assets()`；
> `playtest` 进场景后断言实际播放值等于数据。授权与曲目映射见 [docs/音频素材与授权.md](docs/音频素材与授权.md)。
> **尾声不要重读结局卡**：第七幕尾声的 `beats` 与该结局 `cat_text` / `echo_text` 之间最长公共片段
> 有长度上限（`ui_check._test_epilogue_distinct()`）——尾声欠玩家的是结局卡只能概括的那场戏。

### 3. 结局判定（endings.json）

9 种结局按优先级排序，首个满足条件的结局胜出：

判定在 `scripts/core/EndingJudge.gd`：`judge()` 先查 `is_dead()`，再按 `priority` 从高到低
取第一个满足 `conditions` 的结局，全不满足就是 `survivor`。

| 优先级 | 结局 ID | 条件（`conditions` 原文） | 尾声场景 |
|--------|---------|--------------------------|----------|
| 100 | adopted | flags_required: opened_window + trust_human | s7_01 |
| 90 | granny_home | flags_required: granny_adopted | s7_02 |
| 80 | rescue | flags_required: called_help | s7_03 |
| 70 | missed_window | flags_required: opened_window + missed | s7_04 |
| 60 | street_bond | flags_required: fed + street_spirit；flags_forbidden: opened_window | s7_05 |
| 50 | cat_leader_end | flags_required: cat_leader；vars: wild >= 60 | s7_06 |
| 40 | traveler | flags_required: leave_urge | s7_07 |
| 0 | survivor | 无条件，兜底 | s7_08 |
| -1 | death | `health <= 0` **或** `stamina <= 0`（由 `is_dead()` 判定，不走 `conditions`） | 无 |

> **`death` 目前打不到**（已知限制，不是 bug 泄漏）：全剧本没有随时间掉血/掉体力的生存钟，
> 只有选择带来的增减。它仍占结局图鉴一格，作为「体力耗尽」的兜底失败结局保留。路径数与复跑命令见
> [制作流程与审查规范](devlog/制作流程与审查规范.md)。
> **每个结局必须写 `bgm`**（v2.7 起）：曲目 id 在 `AudioManager.BGM_TRACKS` 里，
> `ui_check` 断言 9 个结局全部有曲目且至少 5 种不同情绪；`death` 用 `ending_dark`。

### 4. 场景流程

```
主菜单 → Act1 (4) → Act2 (4) → Act3 (4) → Act4 (5) → Act5 (4) → Act6 (5)
        → 结局判定 → Act7 尾声 (8 选 1) → 结局画面
```

共 34 个场景（Act1-6 26 个 + Act7 尾声 8 个）+ 结局画面 + 主菜单 + 暂停菜单 + 设置 + 存读档 + 结局图鉴。

`Act6/s6_05` 的 `next` 是哨兵 `ending_demo`：`SceneController` 在此调用
`GameManager.epilogue_scene()`，按 `data/endings.json` 里判中的那条结局的 `epilogue` 字段
（`s7_01`…`s7_08`，`death` 没有）跳到对应尾声；尾声再遇到 `ending_demo` 时不再路由
（否则自己跳自己），直接进结局画面。**新结局必须写 `epilogue`**，漏了就是第七幕多一个孤儿场景。

---

## 开发规范

### 1. 场景文件创建

34 个场景文件**一律由模板生成，不要手改单个 `.tscn`**（手改必然漂移）：

```bash
# 改版式 → 只改 scenes/act1/template_scene.tscn，然后：
python3 tools/gen_scenes.py           # 写回 34 个场景，保留各自 uid
python3 tools/gen_scenes.py --check   # 只报告漂移与孤儿场景
```

生成器只改两处：`uid`（由路径确定性 md5 生成，必须唯一）和 `scene_id`（对应 JSON 数据 ID）。
模板里的 `scene_id = "PLACEHOLDER"` 是生成器识别锚点，不要改名。

### 2. JSON 数据规范

- 使用 `id` 字段（不是 `scene_id`）
- `beats` 数组必须存在且**非空**（空 beats 会让场景自走，见 §2）
- `choices` 数组必须存在（回照场景为空数组 `[]`）
- 回照场景必须包含 `next` 字段指向下一场景
- 选择场景的每个 choice 必须包含 `text`、`effects`、`next`
- `pose` 只在 `cam` 为 `cat` 时出现，取值 `front` / `three_quarter` / `left` / `right` / `back`，
  没有默认值；判据与消费路径见 §2
- `bg` / `pose` 是**素材文件名**，分别由模板的 `BackgroundImage` / `CatSprite` 消费；
  `stage` / `depth` 是**站位枚举**，与 `pose` 一起决定 `CatSprite` 的框；`day` / `time` 由
  `DayTimeLabel` 消费。新增字段时要同时确认视图层有没有对应节点（`visual` 曾是这种字段，
  2026-11-25 连节点一起撤了，字段名不要复用）

### 3. GDScript 硬规则（违反会「静默失效」而非报错崩溃）

- **autoload 脚本禁止写与之同名的 `class_name`**：Godot 4.4 会报
  `Class "X" hides an autoload singleton` 并**完全不实例化该 autoload**，游戏照常启动
- **多行 lambda 不要直接写在换行的函数调用实参里**：解析器报
  `Unindent doesn't match the previous indentation level`，整个脚本编译失败
- **`max()` / `min()` 等返回 `Variant` 的调用不要用 `:=` 推断**：
  写成 `var duration: float = max(0.3, n * 0.04)`
- **UI 一律用场景内 `Control`，不要用 `CanvasLayer` 承载需要缩放的内容**：
  `CanvasLayer` 在屏幕坐标系，不继承 content scale，且 4.4 已无 `follow_viewport`
- **调不存在的 API 名 = 整个脚本编译失败**：4.4 没有 `DisplayServer.screen_get_usable_rect_size()`，
  正确写法是 `screen_get_usable_rect(0).size`；`InputMap` 也没有
  `action_set_keys/action_get_keys/action_clear`，只有 `erase_action/add_action/action_add_event`；
  `String` 没有 `is_valid_integer()`（是 `is_valid_int()`）；`Window` 没有 `content_rect` 属性。
  写错报 Parse Error，autoload 变成 `Nil`，游戏照常启动但所有依赖它的脚本报
  `Nonexistent function`——用 `tools/ui_check.tscn` 抓，别靠肉眼。
  **运行期才炸的那一类**（`Invalid call. Nonexistent function` / `Invalid access to property`）
  只打一行 SCRIPT ERROR 就中断函数，`await` 的调用方永远等不到返回：`window_probe` 访问
  `win.content_rect` 时现象是命令挂住不退出、不打印 `RESULT`，不是崩溃栈
- **同一帧只允许一次 `change_scene_to_file()`**：4.4 只处理最后一次「待换场景」，前一个实例
  被摘出树却没人释放（实测每个约 12 个 Label + 5 个 ProgressBar 留在 ObjectDB 里，退出时刷一屏
  RID 泄漏）。所以「复位 + 跳转」不能和紧随其后的第二次跳转连用；
  `tools/playtest.tscn` 用 ObjectDB 增量上限（400）盯这条，`ui_check` 用「beats 非空」挡数据侧
- **`Label` / `VBoxContainer` 要写死生长方向**：`grow_vertical = 2`（both）在文字比声明框高时
  以中心为锚点向两边扩。v1.6 的暂停菜单就这么把「第 1 天 · 第 1 幕」顶进了按钮里。
  改成 `grow_vertical = 0/1` 钉住一边，`tools/ui_check.gd` 两两比对矩形（只查「不出画布」抓不到重叠）
- **`%` 格式化的数组实参不要跨行嵌套括号**：`"%s" % [a, b,\n c]]` 这类收尾写错会让整个脚本
  Parse Error，而自检场景会「没有脚本」地一直跑——现象是命令挂住不退出，不是报错。
  先 `var ra: Rect2 = ...` 取出来再格式化，可读性也更好
- **`Alignment` 枚举不在 `Container` 上**：4.4 **没有** `Container.ALIGNMENT_END`，它挂在各个盒容器上，
  正确写法是 `VBoxContainer.ALIGNMENT_END` / `HBoxContainer.ALIGNMENT_BEGIN`。
  写错不是「这一项断言失败」，是整个脚本 Parse Error → 自检场景没有脚本 →
  **命令挂住不退出也不报错**（v1.9 写选项面板几何门禁时实测命中，`ui_check` 因此一度完全不跑）。
  诊断纪律：验证命令不要接 `| tail`（管道会把输出缓冲掉，错误一行都看不见），
  先重定向到 `/tmp/*.log` 再 grep `Parse Error` / `SCRIPT ERROR`
- **`BaseButton` 的键盘激活有两条「没反应但不报错」**（v1.9 做选项列表键盘导航时实测）：
  ① 它把事件转成 `Ref<InputEventKey>` 再问 `is_action("ui_accept")`，
  **伪造成 `InputEventAction` 会在类型转换那步被丢掉**——焦点与方向键导航照常有效
  （那两条走 `Viewport`，用 `is_action`），唯独确认没反应，现象极易误判成「焦点没接上」。
  ② 键盘激活是「按下标记、**抬起**才 emit `pressed`」，只发按下能到达 `gui_input` 但永远按不下。
  另外 `keycode` 与 `physical_keycode` **要都填**：引擎默认的 `ui_accept` 绑 keycode，
  本项目的 `advance` 绑 physical（设置面板重绑写的就是 physical），只填一个漏一半。
  自检里要这样发（`tools/playtest.gd` 的 `_press_key()`，它是唯一走 `push_input` 的例外，
  `emit_signal` 会绕过焦点系统）：down 一帧 + up 一帧，两个键字段都设

### 4. Variant 条件语法

```
npc.heart >= 25
npc.heart < 70
vars.trust >= 60
vars.health < 30
flags.flag_name
flags.!flag_name          // 否定
npc.heart >= 55 && npc.heart < 70  // 复合条件（区间必须互斥，否则会叠加两段文本）
```

### 5. 自检与版本管理

门禁清单、每条命令与预期输出以 [devlog/制作流程与审查规范.md](devlog/制作流程与审查规范.md)
第二节为唯一出处，这里只留三条必须记住的约束：

- **改完代码/数据先跑 `Godot --headless --path . res://tools/ui_check.tscn` 看到 `RESULT PASS`**；
  导出前全部门禁（静态 / 可玩性 / 真窗口 / 渲染截图 / 字体覆盖 / 漂移 / 可达性 /
  `make_publish.py --check`）必须全绿。任何一条 `RESULT FAIL` 不许导出。
- **发版顺序**：先提 `GameManager.GAME_VERSION` 再跑门禁与导出——版本号会显示在主菜单，
  后提的话导出物和截图量的是上一版的可见文字。
- **命名**：小更新 v1.x → v1.x+1，大更新 → v2.0；每次导出建 `exports/vX.Y/`
  （`windows/` `macos/` `linux/` `web/` 四个载荷目录 + `CHANGELOG.md`；发网页版再加
  `modelscope/上传说明.md`，上传文件本体在根目录 `publish/`）。目录结构、git 忽略规则、
  CHANGELOG 与工具/AI 平台标注规范以 [exports/README.md](exports/README.md) 为准。

**上传/部署永远在空间仓库的 clone 里做，不在 `aigame/` 里做**（`cp -R publish/. <空间仓库>/`）；
逐步说明与排障以当前版本 `exports/vX.Y/modelscope/上传说明.md` 为准。**上传由用户本人执行**，
Agent 不碰账号与 token。

### 6. 导出流程

导出命令、四平台 pck 体积核对、打包泄漏史（`.gdignore` 目录名单 + `exclude_filter`）与分发建议
以 [exports/README.md](exports/README.md) 为唯一出处，这里只留会被静默坑到的四条结论：

- 四个预设的 `exclude_filter` 必须同时排除 `tools/`、`exports/`、`publish/`、`docs/`，且
  那一份名单里的每个目录（当前四处，含 `assets/sprites/xiaobai/preview/` 那一个审阅图目录）各自的
  `.gdignore` 必须在位、下面没有 `.import`——`export_filter="all_resources"` 打的是**被导入过的**
  图片，不看有没有代码引用它。`ui_check._test_export_presets()` 逐条断言，还会从磁盘上把
  `assets/` 里所有 `preview/` 目录扫出来和名单对账，所以「加了新审阅图目录、名单没跟着加」
  会直接红，别靠人记。
- `publish/` **不要手抄**，只能由 `python3 tools/make_publish.py` 从 `exports/vX.Y/web/` 生成；
  发布物必须「被 git 跟踪 + 在仓库根目录 + 有名字」。
- **Windows 的 `.exe` 文件图标换不掉**：4.4 桌面导出不改写 exe 资源段，预设
  `application/icon` 对它无效（macOS `.icns` 正常，见「已知限制」）。
- `tools/` 整个目录**不进包**：`exclude_filter` 把 `tools/*` 与 `res://tools/*` 两种写法都写全时，
  `.tscn` 与 `.gd` 一起挡得住。判据、v2.6 逐条读 pck 索引的实测数字，以及「包体字节里数到
  `tools/` 字样」为什么不算打包了脚本——都写在
  [exports/README.md](exports/README.md) §6 末，此处不复述。所以导出包里跑不了 `tools/ui_check.tscn`，
  那是预期结果，不是「修复没打进包」。

---

## 待完成内容

### 高优先级
- [x] 主角小白角色素材（64×64，5 朝向，统一色板）— 见 `assets/sprites/xiaobai/`
- [x] 设置界面（语言 / 字号 / 缩放 / 全屏 / 帧率 / 音量 / 打字机 / 自动存档 / 键位）— v1.6
- [x] 游玩内暂停菜单 + 存档/读档/回滚 — v1.6
- [x] 游戏图标换成小白 — v1.6（`assets/icons/icon_128.png`；macOS `.icns` 与包内图标已核为小白，
      Windows `.exe` 的文件图标受引擎限制未换掉，见「已知限制」）
- [x] 窗口尺寸变化画面不跟随的 bug — v1.6（`tools/window_probe.tscn` 守住）
- [x] 拖窗口 / 点绿灯最大化之后客户区里有一圈黑边 — v1.6.1 用「把窗口锁死在整数倍」修，
      代价是玩家只能用四个尺寸，**已被 v1.7 推翻**
- [x] 窗口几乎拖成什么比例 / 分辨率都能正常玩 — v1.7（默认「自适应」：分数倍贴合任意窗口，
      绿灯最大化归系统管，钉死档位拿工作区按比例夹住）
- [x] **真游戏能在浏览器里玩** — v1.8（Godot `Web` 预设导出 9 个文件；`manages_window()`
      修掉「画面缩在角落、点击错位」；浏览器里用 `gl.readPixels` 量过画面几何与真点击）
- [x] 上线魔搭创空间的上传包与逐步说明 — v1.8（上传用的 12 个文件收在仓库根目录 `publish/` 一个
      目录里：9 个 `index.*` + `v05_demo.html` + 玩家向 `README.md` + `.gitattributes`，
      `SHA256SUMS.txt` 可 `shasum -c` 复核，`tools/make_publish.py` 负责重建与上传前对账
      （2026-11-19 从 `exports/v1.8/modelscope/studio/` 迁来，因为发布物藏在被忽略的目录里，
      直接导致「推整个源码仓库」那次误传）；逐步说明在 `exports/v1.8/modelscope/上传说明.md`；
      **实际上传由用户本人执行**，开发侧不碰其账号）
- [x] 内置像素字体 + 字形覆盖率门禁 — v1.8（Fusion Pixel 12px zh_hans + `tools/font_coverage.gd`，
      玩家可读文本全覆盖；基线数字见 docs/美术风格规范.md §五）
- [x] 选项面板半透明后面透出场景占位图 — v1.8（当时的做法是 `SceneController._refresh_visual_visibility()`；
      2026-11-24 起这个函数不再需要——素材自己就是画面，`set_background()` / `set_cat_sprite()`
      各在 setter 里判「映射不到文件就隐藏节点」（`set_visual_icon()` 随图标层一起删了），`playtest`
      断言 + `render_shot` 第 5 张图守住）
- [x] ~~美术资源（背景图、道具图标）~~ — **v2.2 交付**（作者 2026-11-24 让素材重新开工，样张阶段批了
      色板与出图规则）+ **v2.3 背景全部重出**（作者看线上截图说「背景显示有问题」）+
      **v2.4 背景第二次重出**（作者第三次说同一句话；隔离试验量出丢的是几何不是轮廓）+
      **v2.5 背景第三次重出**（作者判「颜色过于暗，可以色彩多一点」：描边墨色退出 bg 吸附表 +
      环境色扩到 9 色 + 吸附前保序抬暗部；抬暗部已于 2026-11-29 随「只量化不改色」撤掉）+
      **2026-11-29 管线改为只量化不改色**（每图 16 色派生板，作者原话见 §3 素材现状）。
      块距与降采样的判据只写在 docs/美术风格规范.md §三 / §四，此处不复述：
      23 张 1280×720 背景（每图 16 色派生板）全部走 `tools/sprite_process.gd` 管线；文字带压暗已撤（见 §3）。
      **15 张道具图标连同 `visual` 字段、`VisualIcon` 节点在 v2.5 撤下**（作者：「这些原来代替用的
      都没有清理干净」），剩下的素材层只有背景与小白。
      「这一版是不是又出粗了」由 `ui_check._test_bg_grid()` 逐张量，「是不是又暗了」由
      `tools/bg_tone_check.gd` 逐张量（导出前是六条 harness）；文字带那条门禁已于 2026-11-29
      随压暗一起撤掉，留下的是可读性实测与五张超线名单，见 §3 与 docs/美术风格规范.md §四。
      **角色立绘与结局 CG 仍是作者 2026-11-23 取消的状态**，`cg` 字段已随死字段清理撤下
- [ ] **作者逐张验收这 23 张背景 + 24 个 cat 场景的站位** — 样张只批过风格与色板，整批没一张张看过；
      v2.5 新增的 `stage` / `depth` 取值是我先按联系表判的，剩下 20 行需要作者改。
      作者 2026-11-26 已判我拿不准的四格（s6_02 / s6_04 / s7_01 / s7_04）=「**窗下的地面**」，
      量过行剖面（窗扇下沿 y≈330、地面光斑从 y≈368 起、`near` 脚底 440）之后**取值一字未改**。
      v2.6 换了 19 张背景（作者 Qwen-Image-2512 源图过管线），其中两张的地面线变化让小白悬空，
      已按 `cat_rect()` 脚底 440 改了两格：s3_01 left → **right**、s4_05 left → **center**（请复核）；
      另有一处留作者判断：`alley_glass` 新图没有碎玻璃，而 s4_05 的节拍写着「碎玻璃划伤肉垫」。
      2026-11-29 作者判「现在调整小白到合适位置，不要在天上飘着」：全局两张深度锚点对不上各背景的
      地面线，新增可选 `offset` 字段；2026-11-29 作者又在 24 格联系表上圈出 15 格、用红点标出目标点，
      按红点换算后重排（`offset` 场景 5 → **19**，远端 s4_03 / s5_04 / s7_04 / s7_07 改用 `far` 尺寸，
      7 格按剧情改朝向；两张被板压低的脚底是 s4_01 536 / s6_02 548）；判据见「核心系统设计 §2」的 offset 一条。
      交付物是背景联系表（按幕分组）+ 24 格站位联系表 + 游戏内真截图，最新一份审阅图在
      `docs/review/v2.8/`（`bg_sheet_1..4.png` + `game_s1_01.png` + `stage_sheet.png`，均为
      2026-11-29 新管线后重出；v2.6 的旧审阅图仍在 `docs/review/v2.6/`）；
      改背景就从 `docs/美术风格规范.md` §四 的管线重出那一张，改站位就只改那一份 JSON 的
      `stage` / `depth` / `offset` 三个值，两者都不需要改代码。改完跑
      `Godot --path . --windowed res://tools/stage_sheet.tscn` 重出联系表（常驻工具，覆盖同一张图）
- [x] 把角色素材接进场景 — v2.1（模板新增 `CatSprite`（192×192 = 64×64 素材 ×3，脚底 y 440、中心 x 320，
      插画带左下），朝向由场景数据的 `pose` 导演）
- [x] **剧情点名的道具做成场景摆件** — 2026-11-30（作者：「剧情里说的东西在素材里也补充上比如火腿肠猫粮等」）。
      3 张 32×32 `kind=icon` 素材在 `assets/props/`，模板 `ItemSprite`（画在小白之前），场景数据
      `item` + `item_pos`；目前只上点名的 4 个场景（s2_01 湿纸箱 / s3_01 半根火腿肠 / s3_04 猫粮 /
      s7_08 纸箱旁），s4_03「掌心的猫粮」与 s6_05「监控里的空纸箱」有意不上。
      判据：`ui_check._test_scene_items()` + `playtest._check_item_sprite()` + `render_shot` 第 3 张图。
      规格见 docs/美术风格规范.md §三 的「剧情摆件」一段，**待作者逐张验收这三张图标**
- [ ] **小白 5 朝向按 2× 网格重出（128 画布）** — 作者 2026-11-22 定了显示 192px、先用现有 64×64 素材
      ×3 接入，所以这一项**不再是接素材的前置**；只有想要 256px 及以上（实测 ×4 起眼睛糊成黑块、
      描边断成粗 dashes，细节天花板到了）才需要重出。管线已支持 `canvas=128`
      （`tools/sprite_process.gd` 的 `BASELINE_RATIO` 与放大上限都按画布比例推导），要一起改的是
      `tools/make_icon.gd` 的图标与 docs/美术风格规范.md §三 的标注，风格需作者逐张验收
- [x] ~~场景 `visual` 的 15 个 emoji 换成像素图标~~ — 2026-11-24 做过（32×32 素材 ×4 显示在 128×128
      的 `VisualIcon` 上），**v2.5 整个 `visual` 层撤下**（§3 素材现状）。留下的是那条零豁免的
      覆盖率门禁：emoji 桶与 `FONT_TABLE` 的 `visual` 档一起删掉，所以现在数据里出现任何 emoji 都会红，
      网页版「写着十六进制的方框」这个问题类别不存在了
- [x] 选项列表的键盘导航 — v1.9（`FocusNav.chain()` + `buttons[0].grab_focus()`，↑↓ 移动、
      Enter / 空格确认；`playtest._exercise_choice_keyboard()` 真按键盘守住整条链）
- [x] **所有承载文字的面板背景不透明** — v1.9（`ui_check._test_panel_opacity()`，
      唯一有意半透明的是 `EchoOverlay` 回照洗色）；v2.1 起对白面板干脆**不画背景**（作者要求），
      改由 `_test_template_scene()` 断言节点类型
- [x] 选项列表移到对白框上方右半幅 — v1.9（四条几何断言锁住共边距 / 右半 / 贴边 / 底对齐）
- [x] 打字机三档整体放慢 + 像素字体关掉抗锯齿 — v1.9
- [x] **基准分辨率 640×360 → 1280×720** — v2.0（模板版式重排 + `gen_scenes.py` 再生成 34 个场景；
      启动窗口改成「工作区内放得下的最大 16:9 画布」`largest_canvas_for()`，
      旧的「最大整数倍」在 1280 基准下会让 1080p 开成角落小窗）
- [x] **字号全部落到内置像素字体的 12px 网格上** — v2.0（`SettingsManager.FONT_GRID = 12` +
      `FONT_TABLE` 三档重定；`ui_check` 读实例化后**实际生效**的字号断言 `% FONT_GRID == 0`，
      不 grep 场景文件。根因是笔画宽窄不均而不是抗锯齿，测量留在 `tools/font_grid_probe.tscn`）
- [x] 死标记兑现成真的门槛 + 尾声不再重读结局卡 — v2.0（`_test_flag_lifecycle()` 与
      `_test_epilogue_distinct()` 两道新门禁，判据见「核心系统设计 §2」）
- [x] 撤下玩家看不见的 `counts` 承诺 + 制作备注不再泄漏进玩家可见文本 — v2.0；2026-11-23 连
      `counts` 键本身一起从 schema 与 `CHOICE_EFFECT_KEYS` 撤掉，choice hint 改为只写玩家语言
      （`ui_check.FLAG_HINT_LABELS` 双向对账 + 裸内部标识禁令）
- [x] 主菜单「结局图鉴」入口 — v2.1。九格由 `EndingGalleryUI.build()` 一处生成，
      结局画面与图鉴覆盖层共用，两处的格子文本逐格对账（`ui_check._test_ending_gallery()`）；
      真点一次按钮 + 真按一次 Esc 由 `playtest._exercise_main_menu()` 守住
- [x] **音频素材（BGM、环境声、音效）** — v2.7 交付，推翻 2026-11-23 的取消决定。15 首 BGM +
      5 个循环环境声 + 16 个一次性音效（2026-11-30 补了咳嗽 / 狗叫 / 电视天气预报 / 货车喇叭
      这 4 个剧情音效），全部 CC0 1.0；`AudioManager` 第 5 个 autoload；
      场景必须有 `bgm`，结局必须有 `bgm`；`ui_check._test_audio_assets()` 与 `playtest` 各守一道。
      逐曲授权、管线与映射见 [docs/音频素材与授权.md](docs/音频素材与授权.md)
- [ ] **作者试听验收 15 首 BGM + 19 个音效与场景映射** — 授权与门禁只能证明「合法且接线正确」，
      风格是否贴合三段要求（去月球式 / 猫咪后院式 / 夜廻式）需要作者亲耳听；
      改映射只动场景 JSON 的 `bgm` / `amb` / `sfx` 与结局 `bgm`，不用改代码
- [ ] Windows `.exe` 的文件图标（4.4 的 Windows 导出不改写 exe 资源段，需外部 PE 资源工具；本机无 Windows 未验证）
- [ ] 场景过渡特效

### 中优先级
- [ ] ~~结局 CG 图片~~ — **作者 2026-11-23 取消**。原 `endings.json` 里的 `cg` 是「路径写好了但没有任何视图读它」的死数据，
      2026-11-22 随字段消费点门禁一起撤下；要做 CG 就同时加回字段与消费它的代码，别只写路径
- [x] 场景正文的英文文本 — **v2.11 交付**：34 个场景补 `beats_en`（116）/ 变体英文（26）/ `text_en`（36）/ `hint_en`（36）/ `speaker_en`（30），时间行走 i18n 的 `time.*`；`hint_en` 已登记进 `CONSUMED_KEYS`。英文折行比中文宽，`apply_fonts()` 把英文正文封顶 36px（`large` 档也是），`_test_english_fit()` 按 560px × 144px 逐条量折行高度
- [ ] 生存钟（让 `death` 结局真能打到，需要重新平衡 34 个场景的体力/健康收支）

### 低优先级
- [ ] 更多语言（框架已支持，加一份 `data/i18n/<locale>.json` 即可）
- [ ] 成就系统
- [ ] Steam 集成

---

## 已知限制（v2.9，别当成 bug 反复查）

| 现象 | 原因 | 处理 |
|------|------|------|
| 自适应档下像素不是绝对锐利 | 「窗口随便拖」和「每个素材像素严格对齐整数格」在数学上不能同时成立：画面按 1.5625 这样的倍率放大，像素宽窄会差 1 px | 这是 v1.7 的选择（玩家的需求优先）。要绝对锐利就在设置里切「整数倍」档，或钉 2×/3×/4×/6×；`render_shot` 截的 5 张图始终是 1280×720 的 1× 画面，版式与真机一致 |
| 1080p 上 1280×720 只有 1.5 倍，不是整数倍 | 基准从 640×360 升上来换来的：640 基准在 1080p 恰好 ×3，1280 基准只能 ×1.5。引擎的 `content_scale_stretch` 只有 INTEGER / FRACTIONAL 两档，**没有「吸附到 1.5」这种写法** | 保持。1.5 倍是最近邻复制的像素排布不均（笔画有的 2px 有的 3px），不是抗锯齿糊：字号已经全部在 12px 网格上，栅格化本身是均匀的。要绝对整倍只能 2560×1440 及以上，或把窗口钉 1×/2× 用「整数倍」档 |
| 选项面板的高度每个场景不一样（2 个选项 120、4 个 248） | 作者 2026-11-22 定的：16 个选项场景里 13 个只有 2 个选项，按 4 个钉死就是在插画上盖一块空板 | 保持。下沿钉在 720（画布底）、只往上收缩，所以选择时刻面板不会下移；`playtest._check_choice_band()` 盯「面板高 == 内容高」与「按钮并集 == 面板矩形」，空板或外圈黑底回来必红 |
| 对白文字下面没有背景板，直接压在插画上 | 作者 2026-11-23 圈着 s1_01 的截图说「把这个文字的背景去掉」；模板 `DialoguePanel` 因此是纯 `Control`，位置 / 尺寸 / 锚点一字未动，只是不再画东西 | 保持。右侧**选项**板的深色板不在圈内，仍然保留。不要「顺手补一块背景」——`_test_template_scene()` 断言节点类型，ColorRect 会 FAIL。可读性现在靠 2px 描边；背景文字带的压暗与门禁已于 2026-11-29 撤掉，五张图带内偏亮（名单与数值见 §3） |
| 非 16:9 窗口里画面两侧（或上下）有黑边 | `stretch/aspect="keep"` 绝不拉伸，这是美术硬规则 | 保持。黑边是窗口形状的问题，不是倍率算错；`window_probe._test_visible()` 断言「画面恰好填满一条边」，两条边都没填满才算 bug |
| 窗口比工作区大时会被代码改小 | 那种尺寸画面必然有一部分在屏幕外、标题栏够不着，玩家什么也做不了 | 保持，且**只**在这一种情况动窗口；`clamp_keep_ratio()` 按比例夹，不改形状 |
| `death` 结局打不到 | 当前剧本没有随时间消耗健康或体力的机制 | 保留为兜底失败结局，见「结局判定」 |
| s6_04「走向公园」效果为空 | 有意的「无路可选」节拍，只推进剧情 | 保持 |
| 全屏切换只能手测 | `--windowed` 自检会抢屏幕，headless 拿不到真实窗口 | `window_probe` 覆盖窗口态，全屏靠人工 |
| 桌面版下载不要指望魔搭创空间 | 静态空间承载不了 68–176 MB 那个量级的文件：实测线上 `小白流浪猫生存物语.exe`（95 MB）、`linux/…x86_64`（68 MB）、`macos/….app/Contents/MacOS/小白：流浪猫生存物语`（170 MB，**无扩展名**）全 **404**，只有 2 MB 的散装 `.pck` 能 serve（206） | 保持：空间只放网页版（作者 2026-11-19 确认「只是网页版每次用最新版」）。桌面包留在本地 `exports/vX.Y/`，要分发走 itch.io / Steam 或单独的文件托管 |
| Windows `.exe` 的文件图标还是 Godot 机器人 | 4.4 桌面导出不改写 exe 的 `.rsrc`：`embed_pck` 两种取值下产出的 exe 都与导出模板逐字节相同，预设 `application/icon` 填 PNG/`.ico` 都不生效 | 已知引擎限制；macOS `.icns` 与 pck 内项目图标都是小白。要换需外部 PE 资源工具，本机无法验证，未做 |
| 网页版「全屏」与「画面缩放」的窗口尺寸部分不起作用 | 网页的窗口归浏览器/页面：`Window.set_size()` 只缩小引擎自己的 viewport，画布仍挂在浏览器给的位置（v1.8 实测：要 640×360 之后 `win=(640,360)` 而画布还是 1242×1326） | 保持。`manages_window()` 在 `web` 返回 false；字号 / 音量 / 语言 / 打字机 / 整数倍清晰度仍生效。已在空间 README 对玩家说明 |
| 网页版存档会随浏览器/缓存清掉 | Web 的 `user://` 落在 IndexedDB，换浏览器、换设备即不通用 | Web 固有行为，不是 bug；空间 README 已提示 |
| 网页版刚进去没有声音，按一下键才响 | 浏览器自动播放策略：AudioContext 在首次用户手势前是挂起的 | `AudioManager._unhandled_input` 在首次按键/点击后重新起播当前曲目，不是 bug |
| 网页版首次加载比 v2.6 慢一截 | 音频让 pck 增加约 18 MB（15 BGM 16.1 MB + 21 音效 1.6 MB） | 保持。素材全部本地化（Web 不依赖外链）；ModelScope 空间仍只放网页版 |
| 某首 BGM 只播一遍就停 | `.import` 的 `loop=true` 丢了，引擎不会报错 | `ui_check._test_audio_assets()` 读运行期 `AudioStreamOggVorbis.loop` 断言；重新导入即可 |
| 选项列表按回车「没反应」，但方向键有效 | 4.4 `BaseButton` 的键盘确认只认真 `InputEventKey`（伪造 `InputEventAction` 在类型转换那步被丢掉），且按下只标记、**抬起**才 emit `pressed` | v1.9 已修（`FocusNav.chain()` + `grab_focus()`）。写自检时必须 down+up 各发一帧、`keycode` 与 `physical_keycode` 都填，见「GDScript 硬规则」 |

---

## 常见问题

### Q: 如何添加新场景？
1. 在 `data/scenes/actX/` 创建 JSON 文件
2. 运行 `python3 tools/gen_scenes.py`（从 `scenes/act1/template_scene.tscn` 重新生成全部 `.tscn`）
3. 在上一场景的 choice 或 next 中引用新场景 ID
4. 跑 `Godot --headless --path . res://tools/ui_check.tscn` 确认引用链完整

不要手改单个场景 `.tscn`——所有布局问题都应改模板后再生成，否则 34 个文件会各自漂移。

### Q: 界面全是空的 / 点击没反应，但引擎不报错？
这是 Godot 的「静默失效」：GDScript 解析失败只打印一行错误，节点会正常存在但没有脚本。
按 [devlog/制作流程与审查规范.md](devlog/制作流程与审查规范.md) 的「Godot 静默失败速查表」排查，
最小动作是跑一次 `tools/ui_check.tscn`——它会检查每个脚本能否 `can_instantiate()`、每个 autoload 是否存在。

### Q: 音乐不响 / 只播一遍 / 想换某场的曲子？
- **不响**：先看音量设置（BGM 滑条）与场景 JSON 的 `bgm` 是否为空；网页版首次进入被浏览器拦截属正常，
  按一下键即可。`ui_check` 会检查 id ↔ 文件 ↔ 授权文档，`playtest` 会检查「进场景后实际播放值」。
- **只播一遍**：`.import` 的 `loop=true` 丢了。跑 `ui_check` 看是哪首，重新导入即可；
  15 首 BGM 与 5 个环境声都必须循环，其余音效必须不循环。
- **换曲子 / 换音效**：只改场景 JSON 的 `bgm` / `amb` / `sfx` 或结局的 `bgm`，id 取自
  `AudioManager` 的三张表；**没有现成 id 就要先加文件、改表、补授权文档**（`ui_check` 四向对账）。
  风格取向与排除理由见 [docs/音频素材与授权.md](docs/音频素材与授权.md)。

### Q: 像素显示模糊 / 窗口尺寸不对？
先分清是**缩放**糊还是**字形**糊，修法完全不同：

- 缩放：核对「用户核心要求 §3 → 像素显示规范」那组 `project.godot` 取值与缩放档位表；
  改基准必须同时改 `GameManager.BASE_VIEWPORT`（`ui_check` 断言两者一致）。**分数倍下像素
  不可能绝对锐利**是 v1.7 的取舍，不是 bug——要绝对锐利就切「整数倍」档或钉一档。
- 字形：看「UI 版式与可读性硬规则 §6」的字体栅格化一条。**想「更清晰」不要换字体**——
  换字体＝换笔形＝换风格，那是美术决策，只动渲染方式就能把 Fusion Pixel 自己的 8×8 网格还回来。
- 回归验证：`Godot --path . --windowed res://tools/window_probe.tscn`（读
  `Window.get_screen_transform()` 的实际画面倍率与偏移，不看引擎声称的值）。

### Q: 窗口里有一圈黑边（画面没铺满客户区）？
两种黑边处理完全相反，判据都在「缩放档位」一节与「已知限制」表里：**窗口不是 16:9 时短边留黑边
是设计**（绝不拉伸；画面恰好填满一条边即正常，两条边都没填满才是倍率没跟上）；**窗口比工作区大**
则 `clamp_keep_ratio()` 按比例夹回。「客户区零黑边」只在 `int` 档断言。
v1.6.1 曾把第一种当 bug 修、把玩家锁死在四个尺寸上，已被 v1.7 推翻——不要走回头路。
**别用 `--path .` 去测导出包**——那样跑的是源码树，pck 根本没参与。

### Q: 暂停菜单 / 设置面板里文字被按钮压住？
`tools/render_shot.tscn` 截 5 张真窗口图（`/tmp/xiaobai_shots/`），先看图再改版式。
矩形重叠由 `ui_check` 的 `_test_pause_panel` 两两比对 `get_global_rect()` 抓；
根因通常是 `grow_vertical = 2`：文字比声明框高时它会以中心为锚点向两边扩，把邻居顶掉。

### Q: 面板后面透出底下的场景图 / 该不该做成不透明？
判据是一句话：**承载文字的背景必须 `a == 1.0`**（v1.9 起）。全项目唯一有意半透明的是
场景模板的 `EchoOverlay`（回照画面洗色，`a` 0.15 / 0.1 / 0.3 / 0.1），它盖的是图不是字。
`ui_check._test_panel_opacity()` 按 `WASH_NODES = ["EchoOverlay"]` 走**二选一**断言：
白名单里的必须 `0 < a < 1`（被顺手改成 1.0 同样失败），其余必须 `a == 1.0`；
`SceneController.ECHO_OVERLAY_COLORS` 那张运行期查表另外单独断言。
两类容易误伤的要分清：`font_color` 上 0.8–0.9 的 alpha 是**文字**的弱化，不是背景，不归这条管；
「素材映射不到文件就隐藏节点」是可见性逻辑（`set_background()` / `set_cat_sprite()` 两个 setter
各写一遍，2026-11-24 起不再有 `_refresh_visual_visibility()` 这个集中函数；`set_visual_icon()`
随道具图标层一起在 2026-11-25 删掉），不是透明度逻辑——2026-11-22 选项列搬进底部带之后，它已经不需要为选项让位了。
第三种情况是**根本没有背景**：v2.1 起模板的 `DialoguePanel` 是纯 `Control`（作者要求去掉对白
文字下面那块深色板），位置与尺寸一字未动，`_test_panel_opacity()` 摊平时看不到它。别为了让它
「过透明度检查」把 `ColorRect` 加回来——加回来正是这条要拦的形状，所以门禁改成断言**节点类型**
（`_test_template_scene()`：是 ColorRect 就 FAIL）。反向验证做过：临时改回 ColorRect → 这一条变红、
其余不动（当期计数见 [devlog/制作流程与审查规范.md](devlog/制作流程与审查规范.md) 第二节）。

### Q: 选项列表按回车没反应，但 ↑↓ 有效？
两件事，都是「没反应但不报错」，v1.9 实测：

1. `BaseButton` 的键盘确认只认真 `InputEventKey`——它把事件转成 `Ref<InputEventKey>`
   再问 `is_action("ui_accept")`，伪造成 `InputEventAction` 在类型转换那步就被丢掉。
   方向键与焦点导航走 `Viewport`（用 `is_action`），所以**照常有效**，现象特别容易误判成
   「焦点没接上」。
2. 键盘激活是「按下标记、**抬起**才 emit `pressed`」，只发按下能到达 `gui_input` 但按不下。
   另外 `keycode` 与 `physical_keycode` 要都填（`ui_accept` 绑 keycode，本项目 `advance` 绑 physical）。

游戏侧接线只有三行（`SceneController._show_choices()` 末尾）：`FocusNav.chain(buttons)`
（必须在 `visible = true` 之前）→ `choice_panel.visible = true` → `buttons[0].grab_focus()`。
`_input()` 在 `is_showing_choices` 为真时直接 return 且**不**调 `set_input_as_handled()`，
所以键盘事件还能走到被聚焦的按钮，同时 `advance` 不会既跳台词又选中选项。
回归由 `playtest._exercise_choice_keyboard()` 真按键盘走一遍（它是唯一必须 `push_input` 的阶段，
`emit_signal` 会绕过焦点系统，那样测的是「我能不能触发按钮」而不是「玩家按键盘有没有用」）。
**别按直觉去改 `focus_mode`**——探针证明动态新建的按钮本来就能被按下。

### Q: 自检命令挂住不退出、也不报错？
九成是 `tools/ui_check.gd`（或某个 autoload）**编译失败**了——场景节点还在但没有脚本，
于是永远不会 `quit()`。看日志里有没有 `SCRIPT ERROR: Parse Error`，别加超时硬扛。
**第二种成因**：自检脚本跑到一行**运行期**才炸的 API（`Invalid access to property 'content_rect'`
这类），日志里有一行 SCRIPT ERROR，但协程已经停在 `await` 上，`quit()` 再也不会执行——
现象是「挂住」而不是崩溃，`--quit-after` 治不了它。`ui_check` 会打印 `SUMMARY checks=<n>`，
`checks=0` 就是假绿。

### Q: 怎么改键位 / 加一个可重绑动作？
键位存在 `user://settings.json` 的 `keybinds` 里，由 `SettingsManager.bind_event()` 写入，
`_apply_keybinds()` 每次重建 `InputMap`。加新动作要同时改 `ACTION_*` 常量、
`REBINDABLE_ACTIONS`、`DEFAULT_KEYBINDS` 三处，并在 `data/i18n/*.json` 补标签，
否则设置面板的「按键」页会显示键名而不是译文。

### Q: AI 直接生成的图片能当素材用吗？
不能。1024 出图网格不对齐、背景抠不干净、配色每张不一样，**必须过
`tools/sprite_process.gd` 管线**（块距探测 → 众数降采样 → 抠底 → 吸附色板 → 整数放大 +
脚底基线），命令与验收标准（尺寸按 kind 的画布、色数上限也按 kind 分两套）以
[docs/美术风格规范.md](docs/美术风格规范.md) §四为准。

### Q: 如何修改结局条件？
编辑 `data/endings.json` 的 `conditions`（`flags_required` / `flags_forbidden` / `vars`），
判定按 `priority` 从高到低取第一个满足者；`death` 不看 `conditions`，由
`EndingJudge.is_dead()`（`health <= 0` 或 `stamina <= 0`）短路。
改完必须跑 `python3 tools/reachability.py`，报告中只允许预留的 `death` 不可达。
真实引擎复跑命令见 [制作流程与审查规范](devlog/制作流程与审查规范.md)。

### Q: 如何测试单个场景？
在 Godot 编辑器中打开对应 .tscn 文件，点击运行按钮。
需要脚本级断言时用 `Godot --headless --path . res://tools/ui_check.tscn`。

### Q: 导出失败怎么办？
1. 检查 `project.godot` 中 `textures/vram_compression/import_etc2_astc=true`
2. 确认已安装导出模板（编辑器 → 管理导出模板）
3. 检查场景文件 uid 是否唯一（`tools/ui_check.gd` 的 `_test_scene_uids` 会报重复）

### Q: pck 为什么一版比一版大？
判据一句话：**只要 `export_filter="all_resources"` 在，任何被导入过的图片都会进每个平台的包**，
不管有没有代码引用它。闸门是「四目录 `.gdignore` + 四预设 `exclude_filter` 列全 `tools/*`、
`exports/*`、`publish/*`、`docs/*`」，`ui_check._test_export_presets()` 成对断言，并且还会拿磁盘上
真实存在的 `preview/` 目录跟名单对账（名单是手写的，漏登记=审阅图进包）。
诊断：导出日志 `grep -c "res://exports/"`，或在 pck 字节里数 `exports/v1` / `res://docs` 出现次数。
历次泄漏（icns 数据、Web PNG 索引条目、`publish/`、`docs/` 海报 −40.1%）的完整数字与叙事见
[exports/README.md](exports/README.md)「包体大小」一节。

### Q: 网页版怎么导出、怎么传？
`Godot --headless --export-release "Web" exports/vX.Y/web/index.html` 产出 9 个**同前缀同目录**
的 `index.*`（改名/分子目录就 404；`thread_support=false` 不需要 COOP/COEP）。之后
`python3 tools/make_publish.py` 生成根目录 `publish/`、`--check` 做上传前门禁；上传只需把
`publish/` 一个目录拷进**空间仓库的 clone**。完整步骤、`curl` 字节指纹判据与排障
以当前版本 `exports/vX.Y/modelscope/上传说明.md` 为准；
**上传由用户本人执行，Agent 不碰账号与 token。**

### Q: 创空间打开还是旧版？
先量线上 serve 的是哪一份再改代码：`curl -sSL <空间>/ | wc -c` 按字节数区分
Godot 入口页与 v05 原型（判据数字见上一条指向的上传说明；这站点 `HEAD` 返 403，
必须用带 Range 的 GET）。判出来是旧版 = 发布物根本没进去。
根因与修法（静态空间永远 serve 根 `index.html` 的**内容**；发布物必须「被 git 跟踪 +
在根目录 + 有名字」）见上一条与 [exports/README.md](exports/README.md)「文件夹结构」。

### Q: 网页版画面只占角落一块、点击还点不中？
v1.8 已修，根因与判据见「设置系统 → 平台差异」：`Window.set_size()` 在 Web 上只缩小引擎
自己的 viewport，判据只有 `GameManager.window_is_ours()` 一处。若再出现，先查是不是有人绕过了
`manages_window()`；回归只能在真浏览器里做（`gl.readPixels` 量包围盒，填满一条边、居中、仍 16:9）。

### Q: 网页版中文变成写着十六进制的方框？
浏览器不给 Godot 任何系统字体，缺字形不报错只画方框——v1.8 起已内置像素字体，机制与
覆盖率门禁见 [docs/美术风格规范.md](docs/美术风格规范.md) §五。2026-11-24 起门禁没有豁免，
所以方框只可能意味着**真的缺字**：跑 `tools/font_coverage.gd`，它会按码点报出在哪个文件。
（曾经的「场景 `visual` 的 emoji 算美术占位、显式放行」已随 emoji 一起撤下；那个字段本身也在
2026-11-25 随道具图标层一起删了，但放行没有跟着回来——删掉的是一个字段，不是一条豁免。）

### Q: 改了图标设置，Windows 的 exe 图标还是 Godot？
引擎限制不是配置问题：4.4 桌面导出不改写 exe 资源段（实测 exe 与导出模板逐字节相同）。
macOS `.icns` 正常，可解 `ic07` 与源图比像素核对。详见「已知限制」表。

### Q: 命令行验证命令在 macOS 上跑不了？
- macOS 没有 `timeout`，需要 `brew install coreutils` 后用 `gtimeout`，或直接用 Godot 自身的 `--quit-after`。
- 有 Godot 编辑器打开着本项目时，headless 渲染/导出可能互相争抢 `.godot/imported` 缓存而卡死；先关掉编辑器再跑验证。

---

## 关键文件路径

| 功能 | 文件路径 |
|------|----------|
| 游戏状态 | `scripts/core/GameManager.gd` |
| 场景控制器 | `scripts/scenes/SceneController.gd` |
| 结局判定 | `scripts/core/EndingJudge.gd` |
| 结局画面 | `scripts/scenes/EndingSceneController.gd` |
| 状态栏 UI | `scripts/ui/StatusUI.gd`（挂在模板里的 `StatusPanel`，不是 autoload） |
| 数据加载 | `scripts/data/DataLoader.gd` |
| 存档管理 | `scripts/core/StateManager.gd` |
| 场景模板 | `scenes/act1/template_scene.tscn`（所有场景的唯一布局来源） |
| 设置系统 | `scripts/core/SettingsManager.gd`（autoload）+ `scripts/ui/SettingsUI.gd` + `scenes/settings.tscn` |
| 暂停菜单 | `scripts/ui/PauseMenuUI.gd` + `scenes/pause_menu.tscn` |
| 存/读档 | `scripts/ui/SaveLoadUI.gd` + `scenes/save_load.tscn` + `StateManager.gd` |
| 结局图鉴 | `scripts/ui/EndingGalleryUI.gd`（`static build()`）+ `scenes/ending_gallery.tscn`；九格由 `state.ending_gallery` 决定解锁 |
| 键盘导航 | `scripts/ui/FocusNav.gd` |
| 文案表 | `data/i18n/zh.json` + `data/i18n/en.json` |
| 游戏图标 | `assets/icons/icon_128.png`（`tools/make_icon.gd` 生成） |
| 音频总线 | `audio/default_bus_layout.tres`（`tools/make_bus_layout.gd` 生成） |
| 音频播放器 | `scripts/core/AudioManager.gd`（autoload：BGM / 环境声 / 音效 + 按钮自动绑定） |
| 音频素材与授权 | `docs/音频素材与授权.md`（逐曲九项、管线、映射、SHA-256；`ui_check` 读它） |
| 音频素材文件 | `audio/bgm/`（15 首 OGG）+ `audio/sfx/`（5 循环环境声 + 14 一次性音效） |
| 静态自检 | `tools/ui_check.gd` + `tools/ui_check.tscn` |
| 可玩性测试 | `tools/playtest.gd` + `tools/playtest.tscn` |
| 真窗口缩放验证 | `tools/window_probe.gd` + `tools/window_probe.tscn` |
| 渲染截图 | `tools/render_shot.gd` + `tools/render_shot.tscn`（5 张图） |
| 各门禁项数与预期输出 | devlog/制作流程与审查规范.md（唯一出处） |
| 字形覆盖率 | `tools/font_coverage.gd`（`ui_check._test_font_coverage()` 共用同一份判据） |
| 笔画宽度测量（字号为何上网格） | `tools/font_grid_probe.gd/.tscn`（`FONT_GRID = 12` 的实测出处） |
| 内置像素字体 | `assets/fonts/fusion_pixel_12px_zh_hans.woff2`（`project.godot` 的 `[gui] theme/custom_font`） |
| 结局可达性 | `tools/reachability.py` |
| 场景生成器 | `tools/gen_scenes.py` |
| 网页版产物 | `exports/vX.Y/web/`（9 个同前缀 `index.*`；包体数字见 exports/README.md） |
| 创空间上传包 | `publish/`（**空间根目录应有的整套 12 个文件**：9 个 `index.*` + `v05_demo.html` + 玩家向 `README.md` + `.gitattributes`，另加 `SHA256SUMS.txt` 与 `.gdignore`） |
| 上传包生成器 | `tools/make_publish.py`（从最新 `exports/vX.Y/web/` 拷齐 + 重写清单；`--check` 是传之前的门禁） |
| 上传说明 | `exports/vX.Y/modelscope/上传说明.md`（只有这一份文档，文件本体在 `publish/`） |
| 美术风格规范 | `docs/美术风格规范.md`（色板 / 网格 / 描边 / 管线） |
| 素材管线 | `tools/sprite_process.gd` + `tools/palette_probe.gd`（色板按 kind 走：sprite 9 色、icon 19 色、bg 每图 16 色派生、无固定表） |
| 角色素材 | `assets/sprites/xiaobai/`（5 朝向 64×64 + `xiaobai_sheet.png`） |
| 背景素材 | `assets/backgrounds/`（23 张 1280×720，由场景数据的 `bg` 点名） |
| 剧情摆件素材 | `assets/props/`（3 张 32×32，由场景数据的 `item` 点名；落点 `item_pos`） |
| 摆件定位 | `SceneController.ITEM_SIZES` / `item_sprite_path()` / `item_anchor()` / `item_rect()` |
| 小白站位 | `SceneController.CAT_STAGES` / `CAT_DEPTHS` / `cat_rect()` / `cat_offset()` / `cat_bottom_limit()`（数据字段 `stage` / `depth` / `offset`） |
| 站位验收联系表 | `tools/stage_sheet.tscn` → `docs/review/v2.8/stage_sheet.png`（24 格，改完数据重跑即覆盖） |
| 背景色调门禁 | `tools/bg_tone_check.gd`（墨色占比 / 平均亮度 / 暗部占比 / 单色占比 / 色数五条门槛的定义处） |
| 流程与审查规范 | `devlog/制作流程与审查规范.md` |
| 开发日志索引 | `devlog/README.md`（v01–v25 一览） |
| 网页版上线记录 | `devlog/v14_网页版上线与自带像素字体/README.md` |
| 本版（v2.8）记录 | `devlog/v24_背景只量化与站位微调/README.md` |
| 剧情脚本 | `docs/小白流浪猫生存物语-剧情脚本.md`（文件名里没有空格） |
| 结局数据 | `data/endings.json` |
| 场景数据 | `data/scenes/act1-7/` |

**autoload 只有 5 个**：`GameManager`、`StateManager`、`DataLoader`、`SettingsManager`、`AudioManager`
（顺序即启动顺序，`SettingsManager` 排在 `AudioManager` 前：后者要读玩家保存的 BGM/SFX 音量；
`SettingsManager` 又要用 `DataLoader` 读 i18n）。
`EventBus` 在 v1.3「修复全部 28 个 Bug」那一轮删除（提交 bc66937）——它只转发信号、没有状态，
留着就多一个「看起来存在其实是 Nil」的坑。给 autoload 脚本写同名 `class_name` 会让单例被"遮蔽"而永不实例化。

---

## 版本历史

版本记录的**唯一权威出处是 [exports/README.md](exports/README.md) 的「当前版本」表**
（含每版内容、门禁计数与工具/AI 平台标注），本文件不再复述。速览：
v2.13（2026-11-30，当前）= 修复版：火腿肠换红棕（原错用角色色板的内耳粉 / 嘴粉，新增第 10 色 `B4553F`）+ `s4_03` 从 `far` 改 `near`（那张背景是长椅在前景的近景构图）+ 结局卡正文封顶 36px（`large` 下九张全溢出）+ 图鉴格 `WORD_SMART` → `ARBITRARY` 且格高 60 → 68；剧情复查修 `s4_05` 时钟倒退、`s1_01` 选项被提前演、`s3_04` 地点跳；新增三条门禁；门禁 4215 / 2169；pck **20,054,992**；
v2.12 = 15 首 BGM 全部换新（舒缓、不沉重；判据是频谱质心与低频占比）+ 全部一次性音效软化（`highshelf −6 dB @3.5 kHz` + 逐条低通，峰值 −2…−6 dB）+ `shutter` / `latch` 两个剧情音效 + 一碟牛奶摆件；门禁 3905 / 2169；pck **20,054,880**；
v2.11 = 34 个场景英文正文补齐（`beats_en` 116 / 变体 26 / `text_en` 36 / `hint_en` 36 / `speaker_en` 30）+ 英文正文封顶 36px（`large` 档也按 36）+ `_test_english_fit()` 守折行高度；门禁 3747 / 1969；
v2.10 = 主菜单像素封面（作者 AI 源图去水印 → 每图 16 色 / 块距 4 量化，封面猫重上色为白毛）+ 标题左上 / 菜单右侧 / 按钮不透明像素框；门禁 3600 / 1969；
v2.9 = 底部带两块底板都撤掉（对白区与选项区都不画背景）、选项贴画布右下角
（688..1280 / 472..720）且每条统一 2px 白框、状态栏五条与文字同中心线同列宽；小白站位复查
（s6_02 / s6_04 / s7_03 / s7_04 落到地面，`offset` 共 9 个场景；s6_04 因 4 选项板占右列改站左列）；
文字带压暗与其门禁撤掉；小白站位按作者红点重排（15 格、`offset` 19 个场景）；门禁 3598 / 1969；
v2.8 = 背景管线只量化、不改色：每图 16 色派生板（撤掉共用 17 色板与暗部
抬升）+ 文字带逐色等比压暗，23 张按新管线重出 + 可选 `offset` 站位微调（5 个场景落值）+
`bg_tone_check` 门槛按「只拦事故」重校（墨色 0% / 亮度 ≥32 / 暗部 ≤88% / 单色 ≤60% / 色数 ≥12）；
v2.7（2026-11-27）= 配乐与环境音恢复：15 BGM + 5 循环环境声 + 10 音效（全 CC0）+
`AudioManager` 第 5 个 autoload + 场景/结局 `bgm` 必填 + 按钮/剧情音效接线 + 音频四向门禁；
v2.6（2026-11-27）= 19 张背景换作者 Qwen-Image-2512 手动重出的源图（4 张沿用 v2.5）+
文字带单锚色压暗 + 色数门槛 8 → 6 + 两处站位修正（s3_01 / s4_05）+ 版本号字面量 bug；
v2.5（2026-11-26）= 占位物清干净 + 小白按场景站位 + 背景去阴暗：`visual` 图标整层撤下、
`stage` / `depth` 两个新字段 + `cat_rect()`、描边墨色退出 bg 吸附表 + 环境 9 色 + 保序抬暗部 +
`bg_tone_check.gd`（导出前门禁升到七条），23 张背景第三次重出；
v2.4（2026-11-25）= 背景第二次返工：块距落到源图自己的网格 + `_test_bg_grid()` 门禁，23 张重出（块距的权威出处是 docs/美术风格规范.md §三，不复述）；
v2.3（2026-11-25）= 背景返工第一轮（`BG_BLOCK` 20 → 8 + 块内众数 + `_despeckle()`），作者判「还是看不出来」；
v2.2（2026-11-25）= 23 张背景 + 15 张道具图标进包 + emoji 占位退场 + 对白文字带门禁 + 存档版本号对账；
v2.1（2026-11-23）= 素材接线 + 结局图鉴 + counts 撤下 + LICENSE + 对白背景撤掉；
v2.0（2026-11-20）= 基准 1280×720 + 字号上字体网格 + 剧情收束；
v1.9 = 手感与版式 + pck 瘦身首次出货；
v1.8 = 网页版上线 + 内置像素字体；
v1.7 = 窗口归玩家与分数倍自适应；v1.6 = 设置系统与暂停菜单。完整 v1.0→v2.8 见上述表格。

---

**最后更新：** 2026-11-29  
**维护者：** 任何 AI 助手/agent 均可接手
