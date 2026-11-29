# CHANGELOG — v2.7

**发布日期：** 2026-11-27
**类型：** 音频版——补上 15 首 BGM + 5 个循环环境声 + 10 个一次性音效（全部 CC0 1.0），
新增第 5 个 autoload `AudioManager`，34 个场景与 9 个结局全部按剧情配置音乐；
推翻 2026-11-23 的「音频取消」决定。

（工具：Godot 4.4.stable headless 命令行导出四平台 + `--windowed` 真窗口 / 渲染截图自检 +
`ffmpeg 9.0.2` 测量与解码 + `oggenc`（vorbis-tools 1.4.3）编码 +
Python 3 无第三方依赖做 pck 索引逐条解析与 sha256；
AI 平台：Qoder Desktop AI 编程助手。上传与部署由用户本人在 ModelScope 账号内执行。）

---

## 一、15 首 BGM：三种风格按剧情切换

作者的要求是三种风格融合、随剧情自动切换，不允许全程一首：

| 风格 | 用在哪些情绪 | 曲目 |
|------|--------------|------|
| 《去月球》式：情感钢琴、叙事、回忆 | 主菜单、回忆、孤独、遗憾结局 | `menu` / `memory` / `sad` / `ending_regret` |
| 《猫咪后院》式：温暖、治愈、轻松、日常 | 城市白天、日常、好心人、温暖、幸福结局 | `city` / `town` / `home` / `warm` / `ending_happy` |
| 《夜廻》式：孤独、神秘、夜晚、城市氛围 | 雨夜、饥饿、危险、抉择、特殊/黑暗结局 | `rain` / `hunger` / `danger` / `decision` / `ending_special` / `ending_dark` |

15 首覆盖作者列的 14 类（主菜单 / 城市探索 / 日常 / 饥饿生存 / 孤独悲伤 / 雨夜 / 遇见好心人 /
温暖治愈 / 危险紧张 / 重要抉择 / 回忆 / 幸福结局 / 遗憾结局 / 特殊结局），
重点结局各自有独立曲目：`ending_happy` / `ending_regret` / `ending_special` / `ending_dark` 四种情绪。

**没有任何一首是 8-bit 芯片音**：选曲时把「像素游戏不等于芯片音乐」当成硬条件，
全部是钢琴 / 弦乐 / 环境合成类，悲伤场景克制、温暖场景留希望。

## 二、5 个循环环境声 + 10 个一次性音效

- **环境声（循环，走 BGM 总线）**：`rain` / `wind` / `city` / `night` / `purr`。
  雨夜场景雨声叠在 BGM 上，室内留城市底噪，安全时刻叠呼噜声。
- **一次性音效（SFX 总线）**：UI 五个（`ui_click` / `ui_confirm` / `ui_error` / `ui_coin` / `ui_day`）、
  猫三个（`cat_soft` / `cat_food` / `cat_loud`）、脚步 `steps`、车辆 `car`。
  按钮点击由 `get_tree().node_added` 全局自动绑定，可用 `set_meta("ui_sfx", ...)` 覆盖或置空。
- **克制**：环境声只在数据点名时播放；音效不叠放、不循环，脚步用 3 个样本间隔 0.18s 轻播。

## 三、数据驱动：每个场景与结局都必须有 BGM

- 34 个场景 JSON **必填 `bgm`**，可选 `amb` / `sfx`；9 个结局 **必填 `bgm`**。
- 换曲只改 JSON，不改代码；id 必须在 `AudioManager` 的 `BGM_TRACKS` / `AMBIENCE_TRACKS` /
  `SFX_TRACKS` 三张表里。
- **四向门禁**（`ui_check._test_audio_assets()`）：表 ↔ 文件 ↔ 授权文档 ↔ 数据引用。
  没有孤儿文件、没有无人播放的曲目、9 个结局至少 5 种不同曲目；
  运行期读 `AudioStreamOggVorbis.loop`，不 grep `.import`（丢了 `loop=true` 只会静默播一遍）。
- **playtest 真跑**：每次进场景断言实际 `current_bgm` / `current_amb` 等于数据要求，
  结局画面断言 BGM 等于该结局曲目且环境声已停。

## 四、播放器与格式

- `scripts/core/AudioManager.gd`：第 5 个 autoload（排在 `SettingsManager` 之后，要读玩家音量）。
  BGM 与环境声各两个 `AudioStreamPlayer` 交叉淡入淡出（1.2s / 1.5s），8 路 SFX 池。
- **OGG Vorbis**：MP3 的编码器前后填充会在循环点留静音。15 BGM + 5 环境声 `.import` 全部
  `loop=true`；44.1 kHz，BGM/环境声 q2、音效单声道 q4。
- **响度**：BGM ≈ -18 LUFS、真峰 ≤ -1.5 dB；环境声 ≈ -24（呼噜 -26）、真峰 ≤ -3 dB；
  一次性音效按峰值归一（UI -10 / 金币 -8 / 猫叫 -6 / 脚步 -12 / 车辆 -8 dBFS）。
- **Web 自动播放**：浏览器在首次按键/点击前挂起 AudioContext，`_unhandled_input` 在首次输入后
  重新起播当前曲目；不是 bug。

## 五、授权：30 个文件全部 CC0 1.0

逐曲九项（名称 / 作者 / 原始下载页面 / 下载文件名 / 格式 / 授权 / 授权证明 / 是否署名 /
是否允许修改与随游戏分发）与 SHA-256 的唯一出处是
[docs/音频素材与授权.md](../../docs/音频素材与授权.md)。30 个文件**全部来自 OpenGameArt**
（其中 UI 音效是 Kenney 的 Interface Sounds 由 MedicineStorm 代投到该站），
**没有任何一首来自「Free」标签而授权不明、CC-BY/OGA-BY 或 AI 生成来源不清的素材**；
排除记录也写在那份文档里（含 GarageBand/Apple Loops 的「menu music」——标着 CC0
但实际是 Apple 素材，未采用）。

## 六、一个门禁冲突出在「文件名像翻译键」

`ui_check` 的 i18n 扫描会把 `scripts/` 里每个带点的引号字面量当成翻译键。`AudioManager`
最初把文件名写成 `"menu.ogg"`，门禁立刻报 30 条 `uses undefined i18n key 'menu.ogg'`。
修法不是放宽门禁，而是**让文件名不再以带点字面量出现**：表里只存无扩展名的 stem，
拼接时用 `AUDIO_EXT := ".ogg"`。门禁语义保持不变，音频照常加载。

## 七、门禁与包体

| 门禁 | 结果 |
|------|------|
| `ui_check` | **3472 项 / 0 失败**（新增音频四向对账） |
| `playtest` | **1043 项 / 0 失败**（34 场景；新增逐场景与结局的播放断言） |
| `window_probe` | **162 项 / 0 失败** |
| `render_shot` | **23 项 / 0 失败**，5 张真窗口图肉眼复核（主菜单显示 v2.7） |
| `bg_band_check` | **23 张 / 0 失败** |
| `bg_tone_check` | **23 张 / 0 失败**（最低亮度 72 / 最高暗部 58.7% / 最高单色 58.5% / 最少色数 7） |
| `font_coverage` | `missing_text=0`（718 码点） |
| `gen_scenes --check` | drift 0 |
| `reachability.py` | 179,728 条路径，**8/9** 不变（剧情一字未动） |
| `make_publish --check` | **PASS** |

四平台 pck **21,408,064 字节**（v2.6 为 1,371,632，**+20,036,432**），条目数 **215 → 277（+62）**：

- 30 条 `.oggvorbisstr`（15 BGM + 5 环境声 + 10 音效）**+20,015,792**；
- 30 个 `.ogg.import` + `default_bus_layout.tres.remap` + `AudioManager.gdc` 等 **+7,948**；
- 34 个场景 JSON、`endings.json`、i18n 与脚本改动 **+3,799**（41 条既有条目）；
- 索引区与填充 **+8,893**。

四平台（含 Web）pck 逐字节相同，sha256
`49f4f1dfa8894d358355c66af7cc0dff656b9f7e0f2d37fc3e7db7edf4e0175c`。
泄漏复查 `tools/` / `docs/` / `exports/` / `publish/` / `vibe_images` / `preview/` /
`icons/props` 全 0。**音频让 Web 首次加载明显变长**（wasm 43.7 MB + pck 20.4 MB），
这是本版接受的代价：素材全部本地化，Web 不依赖外链。

## 八、待作者验收

- **15 首 BGM + 10 个音效与场景映射需要作者亲耳听**。授权与门禁只能证明「合法且接线正确」，
  三种风格是否贴合剧情要求是听感判断。改映射只动场景 JSON 的 `bgm` / `amb` / `sfx` 与结局 `bgm`。
- 待办 #85（23 张背景 + 24 格站位逐张验收）不受本版影响，仍然欠着。