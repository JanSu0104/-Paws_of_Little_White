# CHANGELOG — v2.12

**发布日期：** 2026-11-30
**类型：** 音频版——15 首 BGM 全部换成舒缓、不沉重的曲目（并统一做无缝循环交叉淡化），
一次性音效统一软化、峰值下调 2–6 dB，补齐剧情点名的 6 个音效；另新增 1 个剧情摆件
（一碟牛奶）。玩家听到的是「同一部戏，换了更亮的空气」。

（工具：Godot 4.4.stable headless 导出 Web + `--windowed` 渲染截图 + `ffmpeg` / `oggenc`
做响度归一、循环交叉淡化、频谱质心测量 + `Pillow` 画摆件图标 + Python 3 无第三方依赖
做发布对账与 sha256；AI 平台：DeepSeek Harness（deepseek-flash）。
素材来源 OpenGameArt（CC0 1.0），逐曲九项记录见 `docs/音频素材与授权.md`。
上传与部署由作者本人在 ModelScope 账号内执行。）

---

## 一、作者的两句话与它们对应的改动

| 作者原话 | 改动 |
|---|---|
| 「背景音乐换为比较舒缓的，不要太沉重」 | 15 首 BGM 全部换新；全部按 −18 LUFS 归一、全部做首尾交叉淡化 |
| 「剧情里的音效，比如咳嗽声天气预报大狗叫声什么的也给补充上」 | `cough` / `tv_weather` / `dog_bark` / `truck_horn` 已接（v2.11 工作区），本版再补 `shutter` / `latch` |
| 「音效换为偏舒缓阳光的」 | 全部一次性音效过 `highshelf −6 dB @3.5 kHz` + 逐条低通，峰值下调 2–6 dB |
| 「剧情里说的东西在素材里也补充上比如火腿肠猫粮等」 | 3 个摆件已接（v2.11 工作区），本版补第 4 个：一碟牛奶 |

## 二、BGM：15 首全换（`audio/bgm/`）

旧曲的问题不是难听，是**低频与线性紧张感把整部戏往下压**：`hunger`（November Snow）
低频占比 0.81、`danger`（Insistent Background Loop）是没有旋律的持续推、`ending_dark`
（A Detuned Memory）是走音的钢琴。新选曲的判据是两条可量的数：**频谱质心**（亮不亮）
与 **低频占比**（沉不沉）。

| id | 新曲 | 作者 | 质心 | 低频占比 |
|---|---|---|---|---|
| `menu` | Morning Sky | Centurion_of_war | 916 Hz | 0.00 |
| `city` | Peaceful Town | ARoachIFoundOnMyPillow | 948 Hz | 0.31 |
| `town` | Bluebonnet | Kistol | 371 Hz | 0.05 |
| `hunger` | Forget Me Not | Kistol | 376 Hz | 0.13 |
| `sad` | Piano Emotional Solo 139 | Tozan | 1029 Hz | 0.00 |
| `rain` | Peaceful Tune 2 | Tozan | 898 Hz | 0.31 |
| `home` | At Home - Orchestral | Wolfgang_ | 1195 Hz | 0.00 |
| `warm` | Sparkling Cosmic Dust | Zane Little Music | 870 Hz | 0.71 |
| `danger` | Forest of Hope | Tarush Singhal | 1268 Hz | 0.15 |
| `decision` | Revelation | Indieteur | 1418 Hz | 0.18 |
| `memory` | Piano Emotional 101 | Tozan | 944 Hz | 0.00 |
| `ending_happy` | return home | Bobjt | 1956 Hz | 0.22 |
| `ending_regret` | Catmint | Kistol | 409 Hz | 0.03 |
| `ending_special` | Tyhosi Garden 3 | Tozan | 1776 Hz | 0.01 |
| `ending_dark` | Softpiano20 | Tozan | 1726 Hz | 0.00 |

`danger` 与 `ending_dark` 是这次最需要解释的两格：前者原来是纯紧张的推子，换成有旋律的
明亮钢琴之后仍有推进感（质心 1268 Hz 不算高），只是不再靠压迫；后者在 `large` 情绪里
要读作「失败但不恐怖」，换成慢速钢琴独奏。

**循环点**：源曲大多不是无缝循环，直接在引擎里 `loop=true` 会在接缝处听见半个音。
本版把每首的尾巴最后 2 s 与开头 2 s 交叉淡化再丢掉尾巴，接缝能量差实测 **≤ 0.054**。

## 三、音效：软化 + 补齐（`audio/sfx/`）

- **软化链路**：全部一次性音效过 `highshelf=f=3500:g=-6`（削掉刺耳的高频边缘）+ 逐条低通
  （1.2–5 kHz）+ 首尾淡入淡出，再按峰值归一。判据是频谱质心：
  `cough` 3231 → **2117 Hz**、`step_soft` 3870 → **1878 Hz**、`ui_error` 4054 → **2037 Hz**、
  `truck_horn` 3128 → **1350 Hz**。
- **峰值统一下调**：`cat_meow_*` −6 → −12 dBFS（原来在安静场景里会盖过对白）、
  `step_soft` −12 → −15、`car_pass` −8 → −12、`ui_coin` −8 → −12、`ui_day` −12 → −14、
  `dog_bark` −8 → −14、`truck_horn` −8 → −15。
- **新增 2 个**（本版）：
  - `shutter`（2.2 s）——s7_06「卷帘门拉起的那几十秒」。CC0 SFX Pack 里三段金属声错开
    0 / 0.55 / 1.15 s 叠成连续的拉起感，质心 888 Hz。
  - `latch`（0.42 s）——s7_03「航空箱的门咔哒一声扣上」。同一素材包的 `door_close_03`，
    质心 851 Hz。
  两者都是**叠合/裁剪后的新素材**，不是原样搬运，来源与处理步骤记在授权文档 §三。

## 四、剧情摆件：第 4 个（`assets/props/`）

`icon_milk_saucer.png`（32×32，×3 = 96 显示）——s7_02「台阶上那双抖过的手，今天端来
一小碟牛奶」。同一 icon 管线（18 色 = PALETTE 9 + PALETTE_ENV 9）、双轴居中；
`item_pos` 落在小白左边 700,606（先试 790,592 时压住了尾巴，看图之后挪开）。

道具表从 3 个变 4 个，`ITEM_SIZES` 与 `ui_check._test_scene_items()` 同步；
摆件场景从 4 个变 5 个（s2_01 / s3_01 / s3_04 / **s7_02** / s7_08）。

**试过又撤掉的**：给 s2_03 加过一把伞，看过渲染图之后撤了——`alley_umbrella` 那张背景里
本来就画着一把大伞，再摆一个就是两把。素材文件与 `ITEM_SIZES` 条目一起删干净，
不留孤儿。

## 五、门禁结果（本版实跑）

| 门禁 | 结果 |
|---|---|
| `ui_check`（静态） | **3,905 / 0** |
| `playtest`（可玩性） | **2,169 / 0**（scenes=34） |
| `render_shot`（渲染截图） | **27 / 0**（5 张图） |
| `window_probe`（真窗口） | **162 / 0** |
| `gen_scenes.py --check` | drift 0 |
| `reachability.py` | 9 个结局全部可达；最低 health 60 / stamina 25 |
| `make_publish.py --check` | **RESULT PASS** |

新增断言：音频表从 19 → 21 个文件（`shutter` / `latch` 进 `SFX_TRACKS`）、摆件表 4 项、
`_test_audio_assets()` 的四向对账把两个新音效也算了进去。

## 六、包体：**变小了**

`index.pck` 21,482,592 → **20,054,880**（**−1,427,712**，sha256
`d22edbcbd7089fbaa2cd6f96e3b7c8dd96ddb6c9ae684f961952f515c6af73cc`）。

减少的原因只有一个：BGM 从 20.8 MB 降到 16.1 MB。新曲目更短、更安静，`oggenc -q 1`
编码后体积明显低于旧曲；音效加了 2 个（+24 KB）、摆件加了 1 个（+1 KB）都抵不过这一项。
网页版首次加载因此比以前快一些。

## 七、已知 / 未做

- **作者试听验收仍然是未完成项**：授权与门禁只能证明「合法、接线正确、接缝干净」，
  15 首新曲是否贴合三幕的气质需要作者亲耳听。改映射只动场景 JSON 的 `bgm` / `amb` / `sfx`，
  不用改代码。
- `shutter` / `latch` 是从金属/关门素材**叠合**出来的近似音，不是真实卷帘门录音；
  仓库里没有更贴的 CC0 源（排除记录见授权文档 §5.3）。
- 本版只导出 Web；桌面三平台未导出。
