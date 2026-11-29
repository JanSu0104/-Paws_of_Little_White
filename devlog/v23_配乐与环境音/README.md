# v23 · 配乐与环境音：15 BGM + 5 循环环境声 + 10 音效（全 CC0）

> 版本：v2.7（2026-11-27）。上一版 [v22](../v22_新背景与单锚色文字带/) 是 v2.6。
> 这一版推翻 2026-11-23 的「音频取消」决定，把作者要的三种音乐气质接进 34 个场景与 9 个结局。
> 剧情、画面、字号、版式一字未动。

作者的要求（原话很长，这里只摘判据）：

- 三种风格融合、**随剧情自动切换**：《去月球》式情感钢琴 / 叙事 / 回忆；《猫咪后院》式温暖治愈日常；
  《夜廻》式孤独神秘夜城。悲伤场景克制、温暖场景留希望、重要结局情绪区分，**像素游戏不代表 8-bit**。
- 至少 14 类音乐；优先 8–15 首高质量 BGM，通过复用与淡入淡出形成完整体验；重要剧情可独立主题。
- 音效要猫叫 / 呼噜 / 脚步 / 受惊、雨 / 风 / 城市 / 夜晚 / 车辆，以及 UI 点击 / 确认 / 错误 / 获得物品 / 重要提示；
  **自然、克制、不频繁、不叠放**。
- 授权只认能确认的：CC0 / 公共领域 / 明确允许随开源项目分发；每首记录九项；无法确认就不下载、不接入。

---

## 一、先定「能进包」的门槛，再听曲子

筛选顺序是**先授权、后听感**，不是反过来：

1. 只从作者点名的站点找（OpenGameArt / itch.io / Freesound / Kenney 等），逐页读 License 区；
2. 只收 CC0 1.0 或公共领域。**CC-BY / OGA-BY 一律跳过**——不是不能用，是本项目不想为每首曲子引入
   逐版本维护的署名义务；
3. 页面标着「Free」但授权栏不明、下载页要求登录、或作者身份对不上的，一律不收；
4. **AI 生成来源不清的不收**。这一条在 2026 年尤其重要：标着 CC0 的「AI 音乐包」可能根本不包含
   可再分发的权利；
5. 每条记录九个字段（名称 / 作者 / 原始页面 / 下载文件名 / 格式 / 授权 / 授权证明 / 是否署名 /
   是否允许修改与随游戏分发），再补 SHA-256。

**实际排除的第一名不是 CC-BY，而是一首标着 CC0 的「menu music」**：下载包里的元数据显示它来自
GarageBand / Apple Loops，作者只是把打包上传到素材站。标 CC0 不等于他有权 CC0 它——所以**看页面
不如看素材的来源链**。30 个最终入库文件全部来自 OpenGameArt；UI 音效是 Kenney 的 Interface Sounds
由 MedicineStorm 代投到该站（代投页面写得清代投关系，这种可以用）。

### 15 首 BGM 与三种气质

| 输出 | 曲名 / 作者 | 承担的情绪 |
|------|-------------|------------|
| `menu` | Another August / ogremagisclinkz | 主菜单：克制的钢琴，先把「这不是爽游」说清楚 |
| `city` | EmptyCity / TinyWorlds | 城市白天探索：有空旷感但不恐怖 |
| `town` | Town Theme RPG / Bonsaiheldin | 日常街区：轻、暖、有生活气 |
| `hunger` | November Snow / mold | 饥饿与生存：冷、慢、带一点不安 |
| `sad` | Sadness / zac428 | 孤独与悲伤：不煽情，留白多于旋律 |
| `rain` | School Day Rain + Sun / AntumDeluge | 雨天与夜晚：环境钢琴，可循环 |
| `home` | Children's Game Music 3 (Home) / heartade | 好心人与室内：简单、安全 |
| `warm` | Happy Lullaby (song17) / Bonsaiheldin | 温暖治愈：希望感，不甜腻 |
| `danger` | Insistent Background Loop / qubodup | 危险紧张：低频推进，不盖台词 |
| `decision` | Contemplation / Pro Sensory | 重要抉择：悬停感，不告诉玩家选哪边 |
| `memory` | Remembrance / beardalaxy | 回忆：主题旋律最清楚的一首 |
| `ending_happy` | The Field of Dreams / Banefane | 幸福结局：明亮但不庆祝过头 |
| `ending_regret` | At the End of Hope / Chasersgaming | 遗憾结局：克制收尾 |
| `ending_special` | Moongate / Tsorthan Grove | 特殊结局：神秘、非日常 |
| `ending_dark` | A Detuned Memory / MrAmogus | 黑暗 / 兜底结局：失谐钢琴，不安 |

14 类全部有着落；**主菜单与四种结局情绪各自独立**，没有用一首「万能曲」糊过去。
没有任何一首是 8-bit 芯片音——这是选曲时的硬条件，不是事后解释。

### 5 个环境声 + 10 个一次性音效

- 环境声循环：`amb_rain`（Snabisch）、`amb_wind`（SketchMan3）、`amb_city`（Snabisch）、
  `amb_night`（2DPIXX 蟋蟀）、`amb_purr`（Kerzoven 呼噜段）。
- 一次性音效：UI 五个（`ui_click` / `ui_confirm` / `ui_error` / `ui_coin` / `ui_day`，Kenney + joaquinton）、
  猫三个（`cat_meow_soft` / `cat_meow_food` / `cat_meow_loud`，Kerzoven）、脚步（GboxMikeFozzy）、
  车辆（Yaroslav_Novikov）。
- 克制体现在接线而不是素材数量：环境声只在数据点名时播放；音效不循环、不叠放；
  脚步用同一样本播 3 次、间隔 0.18 s，而不是做一条长脚步音轨。

逐曲九项、处理命令、排除记录与 SHA-256 的唯一出处：
[docs/音频素材与授权.md](../../docs/音频素材与授权.md)。

---

## 二、入库管线：先测量，再编码，最后才谈听感

本机 `ffmpeg 9.0.2` **没有 libvorbis 编码器**，所以流程拆成两段：

1. **测量与解码**：`ffmpeg` 读源文件，量 integrated LUFS 与 true peak（BGM 目标 -18 LUFS、
   TP ≤ -1.5 dB；环境声 -24、TP ≤ -3 dB；呼噜再低 2 dB；一次性音效按峰值归一）。
2. **编码**：`oggenc`（vorbis-tools 1.4.3）——BGM / 环境声 44.1 kHz 立体声 q2，
   一次性音效单声道 q4。

**为什么不用 MP3**：MP3 编码器会在文件首尾加填充，循环点会留一小段静音；这个项目里
BGM 与环境声都要无缝循环，所以只用 OGG Vorbis，并在 `.import` 里写 `loop=true`。
15 BGM + 5 环境声全部循环，10 个音效全部不循环。

成品体积：BGM 20.8 MB + 环境声与音效 1.6 MB ≈ **22.4 MB 源文件**；进 pck 后 30 条
`.oggvorbisstr` 合计 20,015,792 字节（OGG 已压缩，deflate 不再有明显收益）。
这是本版 pck 从 1.37 MB 涨到 21.4 MB 的全部原因。

---

## 三、播放器：第 5 个 autoload，两个播放器一层

`scripts/core/AudioManager.gd` 是第 5 个 autoload，排在 `SettingsManager` 之后——它要读玩家保存的
BGM / SFX 音量，不能比设置系统先启动。

- **BGM 与环境声各两个 `AudioStreamPlayer`**，切曲时旧 player 淡出、新 player 淡入
  （1.2 s / 1.5 s），不会出现「先静音再响」的断点。
- **环境声故意走 BGM 总线**：一个「音乐」滑条同时管配乐与雨声/风声，玩家不用理解两条总线的区别。
- **8 路 SFX 池**：同一音效连续触发不会互相截断，也不会无限叠。
- **全局按钮音**：`get_tree().node_added` 捕获所有 `BaseButton`，自动绑定点击音；
  特殊按钮用 `set_meta("ui_sfx", "ui_confirm")` 覆盖，置空字符串则退出。
- **浏览器自动播放**：首次按键/点击前 AudioContext 是挂起的，`_unhandled_input` 在首次输入后
  重新起播当前曲目。这是浏览器策略，不是 bug，玩家说明里已写。

---

## 四、数据接线：每个场景与结局都必须有 BGM

- 34 个场景 JSON：`bgm` **必填**，`amb` / `sfx` 可选；9 个结局：`bgm` **必填**。
- 换某一场的曲子只改 JSON 的一个值，不碰代码；id 必须命中 `AudioManager` 的三张表。
- 结局曲目至少 5 种不同情绪——九张结局卡如果共用一首曲子，作者要的「重要结局有明显情绪区别」
  就落空了，所以这条写成门禁。

---

## 五、门禁：静态四向 + 动态真跑

### `ui_check._test_audio_assets()`（静态）

1. 三条总线存在（Master / BGM / SFX）；
2. 每个文件都能加载为 `AudioStreamOggVorbis`，15 BGM + 5 环境声的**运行期 `loop` 必须是 true**，
   其余必须 false；
3. 表里每一项都有文件、文件没有孤儿（多出来的 `.ogg` 也算失败）；
4. 34 个场景的 `bgm` 合法、`amb` / `sfx` 合法；9 个结局的 `bgm` 合法且至少 5 种；
5. 每首 BGM 至少被一个场景或结局使用；每个音效要么被数据使用，要么在代码的 `CODE_SFX_IDS` 里；
6. `docs/音频素材与授权.md` 必须逐条包含每个文件的路径。

### `playtest`（动态）

每次进场景后断言 `AudioManager.current_bgm` / `current_amb` 等于 JSON 要求；进结局后断言
BGM 等于该结局的 `bgm` 且环境声已经停。静态门禁只能证明「配置写对了」，
这一层证明「玩家真的听到了」。

### 一个门禁冲突：文件名被当成了翻译键

`ui_check` 的 i18n 扫描会把 `scripts/` 里每个带点的引号字面量当成翻译键。`AudioManager`
最初把文件名写成 `"menu.ogg"`，门禁立刻报 30 条 `uses undefined i18n key 'menu.ogg'`。

修法不是给扫描器加例外，而是**让文件名不再以带点字面量出现**：三张表只存无扩展名的 stem，
加载时统一拼 `AUDIO_EXT := ".ogg"`。门禁语义不变，音频照常加载。

---

## 六、门禁与包体（v2.7 全绿）

| 门禁 | 结果 |
|------|------|
| `ui_check` | **3472 / 0**（新增音频四向对账） |
| `playtest` | **1043 / 0**（scenes=34；新增逐场景与结局的播放断言） |
| `window_probe` | **162 / 0** |
| `render_shot` | **23 / 0**，5 张真窗口图肉眼复核（主菜单显示 v2.7） |
| `bg_band_check` | **23 / 0** |
| `bg_tone_check` | **23 / 0**（最低亮度 72 / 最高暗部 58.7% / 最高单色 58.5% / 最少色数 7） |
| `font_coverage` | `missing_text=0`（718 码点） |
| `gen_scenes --check` | drift 0 |
| `reachability.py` | 179,728 条路径 **8/9** 不变（剧情一字未动） |
| `make_publish --check` | PASS |

四平台 pck **21,408,064 字节**（v2.6 为 1,371,632，**+20,036,432**），条目 **215 → 277（+62）**：

- 30 条 `.oggvorbisstr` **+20,015,792**；
- 30 个 `.ogg.import` + `default_bus_layout.tres.remap` + `AudioManager.gdc` 等 **+7,948**；
- 34 个场景 JSON、`endings.json`、i18n 与控制器脚本（41 条既有条目）**+3,799**；
- 索引区与填充 **+8,893**。

四平台（含 Web）pck 逐字节相同，sha256 `49f4f1dfa889…`。泄漏复查
`tools/` / `docs/` / `exports/` / `publish/` / `vibe_images` / `preview/` / `icons/props` 全 0。

**Web 首次加载明显变长**（wasm 43.7 MB + pck 20.4 MB）。素材全部本地化，不依赖外链；
这是本版接受的代价，玩家的说明里也写明了。

---

## 七、可复用的三条

1. **授权看来源链，不看标签。** 标着 CC0 的 GarageBand 素材包不能收；标着 CC-BY 的好曲子
   也可以为了「不引入署名维护」而放弃。九项记录 + SHA-256 让下一个人能复核每一首。
2. **循环要问运行期，不问配置文件。** `.import` 里写了 `loop=true` 但没重新导入，是本项目
   最熟的静默失效；门禁读 `AudioStreamOggVorbis.loop` 才能证明玩家真的听到循环。
3. **不要为了消一个误报去削弱门禁。** 文件名长得像翻译键，是表示方式的问题，不是扫描器的
   问题；把扩展名从字面量里拿掉，两个门禁都保住了。

---

## 八、留给作者

- **15 首 BGM + 10 个音效与场景映射需要作者亲耳验收**。授权与门禁只能证明「合法且接线正确」，
  三种气质是否贴合三段要求是听感判断。换曲只改场景 JSON 的 `bgm` / `amb` / `sfx` 与结局 `bgm`，
  改完跑 `ui_check` 与 `playtest` 即可。
- 待办 #85（23 张背景 + 24 格站位逐张验收）不受本版影响，仍然欠着。