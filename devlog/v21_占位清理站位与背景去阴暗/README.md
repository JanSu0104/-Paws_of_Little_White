# v21 · 占位物一次清干净 + 小白按场景站位 + 把背景从「阴」里捞出来

> 对应版本：**v2.5**（2026-11-26）
> 工具：Godot 4.4.stable（headless CLI 四平台导出、`--windowed` 真窗口 `window_probe` / `render_shot`、
> `--script` 跑 `sprite_process` / `bg_band_check` / `bg_tone_check` / `font_coverage` / `palette_probe`）、
> Python 3（无第三方依赖：**逐条解析 pck 索引**做条目与字节对账、sha256、`reachability.py`、
> `gen_scenes.py`、`make_publish.py`）、browser-use MCP（在真页面里点按钮、读回画面）
> AI 平台：Qoder Desktop AI 编程助手（定位、改代码、重出素材、验证、文档均由其完成；
> 人工负责审美验收与账号内的上传、部署）
>
> 前因见 [v20 · 背景块距落到源图网格](../v20_背景块距落到源图网格/README.md)。
>
> 相关文档：[AGENTS.md](../../AGENTS.md) ·
> [docs/美术风格规范.md](../../docs/美术风格规范.md) ·
> [exports/v2.5/CHANGELOG.md](../../exports/v2.5/CHANGELOG.md) ·
> [exports/v2.5/modelscope/上传说明.md](../../exports/v2.5/modelscope/上传说明.md) ·
> [制作流程与审查规范](../制作流程与审查规范.md)

---

## 一、一条消息里三件事

作者发来 4 张创空间截图和这句话：

> 「这些原来代替用的都没有清理干净，而且主角小白的位置有时候也不对，背景的颜色过于暗，
> 颜色过于阴暗了，可以色彩多一点」

三句话是三件独立的事，而且**第一件是我自己造成的**：

| 原话 | 量到的事实 | 处理 |
|------|-----------|------|
| 「原来代替用的没清理干净」 | v2.2 用 15 张 32×32 像素图标取代场景里的 emoji 占位。背景真上场之后，**这批取代品自己成了新的占位物**——作者截图里浮在墙上的纸箱、雨巷中空的雨伞、夜空里那块方月亮，都是它们 | 整层撤下（§二） |
| 「主角的位置有时候也不对」 | `CatSprite` 的框从 v2.1 起写死在模板里：中心 x 320、脚底 y 440，24 个 cat 场景全是同一处 | 新增 `stage` / `depth` 两个字段（§三） |
| 「过于暗 / 过于阴暗 / 色彩多一点」 | 两半：成品 **26.2%** 像素等于描边墨色，而源图里这个颜色一个像素都没有；源图自身平均亮度只有 **65** | 色板分工 + 抬暗部 + 第七条门禁（§四 / §五） |

三件事先各出一个方案给作者看（作者回「开始」），再动手。**没有一件是「顺手」改掉的**——
每件都要同时改数据、消费它的代码、模板、断言、规范文档，否则就是下一次漂移。

---

## 二、撤一层，不是改数据

最容易的做法是把 23 个场景 JSON 里的 `visual` 值清空——图就不显示了，代码一行不用改。
**没这么做**，因为作者说的是「没清理干净」，而残留的形状有三种：没人读的数据、没人看的节点、
没人引用的文件。清一层要三处同时没。

删掉的东西（v2.5）：

| 层 | 具体 |
|----|------|
| 数据 | 23 个场景 JSON 里的 `visual` 键 |
| 视图 | 模板 `scenes/act1/template_scene.tscn` 的 `VisualIcon` 节点 + `SceneController.icon_path()` / `set_visual_icon()` + 34 个场景再生成 |
| 素材 | `assets/icons/props/` 15 张 32×32 PNG、它们的 `.import`、以及 `preview/` 审阅图目录 |
| 门禁 | `ui_check._test_visual_icons()`（正反向两条一起走）、`SceneController.CONSUMED_KEYS` 里的 `visual` |
| 包体 | 30 条 pck 条目（15 条 `.ctex` + 15 条 `res://assets/icons/props/` 映射），共 −7,887 字节 |

**留下的东西**要单独说清楚，因为它们是那条「零豁免」的字体覆盖率门禁，跟这批图标无关：
2026-11-24 撤 emoji 时顺手删掉的「`visual` 的 emoji 按字段来源放行」豁免桶，
与 `FONT_TABLE` 的第 8 类 `visual`（120px）——它们回不来，**现在数据里出现任何 emoji 都会红**。
`docs/美术风格规范.md` §三 末尾留了一句「将来做道具美术时从 `assets/icons/props/` 这个名字重开，
不要复用 `visual` 这个已经清掉的字段名」，防止下一个人把撤掉的层当成没做过的美术。

---

## 三、24 行站位表：**这张是我判的，等作者改**

位置做成两个枚举而不是一个坐标，理由在
[exports/v2.5/CHANGELOG.md](../../exports/v2.5/CHANGELOG.md) §三，不复述。取值只有六个：

| `stage` | 中心 x | | `depth` | 框边长 | 脚底 y | 倍率 |
|---------|--------|-|---------|--------|---------|------|
| `left` | 320 | | `near` | 192 | 440 | ×3（作者 v2.1 批准的近景尺寸） |
| `center` | 640 | | `far` | 128 | 372 | ×2 |
| `right` | 960 | | | | | |

下面是我按 `docs/review/v2.5/stage_sheet.png`（24 个 cat 场景的真渲染联系表，每格左上角烘了
「场景号 · stage/depth · pose」）逐张判的结果；`stage_check.png` 是那四格的放大对照。
原本不确定的四格（s6_02 / s6_04 / s7_01 / s7_04）**作者 2026-11-26 判：「窗下的地面」**。
量过之后这个取值本来就是地面：三张窗景里**窗扇下沿在 y≈330、墙沿有一段暗带、地面光斑从
y≈368 开始**，而 `near` 的脚底是 **y 440**——落在光斑里 72 格，不在窗台上。她上半身压住窗扇
下沿是前景体的正常透视（192 的框站在镜头前，后面的墙必然被遮一段），不是站进了窗户。
所以四格取值一字未改，被关掉的是这张表里的疑问；`far`（脚底 372、缩到 128）反而是「退到远处
地平线」，不是「窗下」。

| 场景 | 背景 | 时间 | `pose` | `stage` | `depth` | 判它的理由 |
|------|------|------|--------|---------|---------|-----------|
| s1_01 | entrance_dusk | 傍晚 | front | center | near | 正面被看见，她在入口正前方 |
| s1_03 | alley_night | 夜 | three_quarter | right | near | 作者截图里那张空墙在左，她把左边留给巷子纵深 |
| s2_01 | alley_rain | 白天 | front | center | near | 雨正面落下，侧身就看不出是在淋雨 |
| s2_03 | alley_umbrella | 雨中 | right | center | near | 伞在左，她朝左看 |
| s3_01 | convenience_store | 夜 | three_quarter | left | near | 店门在左下 |
| s3_03 | convenience_store | 夜 | front | right | near | 同一张图换到右，接的是「走到街对面」 |
| s3_04 | alley_night | 夜 | right | right | near | 贴右墙走，背对店 |
| s4_01 | street_corner | 白天 | back | center | near | 「被看着」的那一幕，背影居中 |
| s4_03 | park_bench | 白天 | three_quarter | center | near | 长椅在中轴 |
| s4_05 | alley_glass | 夜 | left | left | near | 玻璃幕墙的反光在左 |
| s5_01 | park_cats | 白天 | three_quarter | center | near | 猫群在两侧，她进中间 |
| s5_02 | park_cats | 白天 | front | right | near | 同一张图靠右，留出左边猫群 |
| s5_04 | street_truck | 白天 | back | left | **far** | 卡车逼近，她在远处显得小 = 危险来自体量差 |
| s6_01 | street_truck | 夜 | right | center | near | 十字路口中心 |
| s6_02 | granny_window | 夜 | back | right | near | 作者判「窗下的地面」：背对镜头坐在窗下仰头看那扇亮窗 |
| s6_04 | window_below | 夜 | back | right | near | 「无路可选」那一拍，脚落窗下人行道（作者判，不上窗台） |
| s7_01 | window_warm | 夜 | right | left | near | 暖光在左，她在窗下地面（作者判） |
| s7_02 | granny_home | 夜 | front | center | near | 被收养正面被看见 |
| s7_03 | rescue_station | 白天 | three_quarter | right | near | 站门在右 |
| s7_04 | window_below | 清晨 | back | right | near | 与 s6_04 同图同列同档（作者判「窗下的地面」），清晨的光变了 |
| s7_05 | alley_night | 夜 | front | right | near | 街头那一支的正面 |
| s7_06 | park_cats | 白天 | left | left | near | 猫群结局，她在左边缘 |
| s7_07 | truck_south | 白天 | right | center | **far** | 离开：越小越远 = 走掉的那一步 |
| s7_08 | alley_empty | 白天 | front | right | near | 兜底结局，空巷留白在左 |

分布：`left` 5 / `center` 9 / `right` 10，`near` 22 / `far` 2。
10 个回照场景**禁止**携带这两个字段（小白不在那些画面里），这条和 `pose` 一起在同一条断言里挡。

**作者若要改**：只改 `data/scenes/actX/sX_YY.json` 的这两个值 → `python3 tools/gen_scenes.py`
→ 跑 `ui_check`。不需要改代码，六个取值已经全部有断言覆盖。

---

## 四、「过于暗」有两半，第二半差点让我改错地方

按直觉我先试了「把暗色换成更亮的暗色」：往 `PALETTE_ENV` 里塞 `4E7AA8` / `7FA06B` / `C08A55`
三个更亮的色，重出。**结果成品的平均亮度动了 0**，去噪点负担还涨了。

这一步没白做，它证明了根因不在色板选择器上——**那些暗部本来就没吸到候选色上**。真正的两半是：

1. **描边墨色被当成了背景的「最暗一档」**。9 色角色板是给一只白猫设计的，里面最暗的就是描边色
   `#12102A`；把它留在 `bg` 的候选表里，等于命令每一块暗部去贴那条 1px 轮廓线。
   成品里 **26.2%** 的像素等于这个颜色，而 23 张源图里它**一个像素都没有**。
   修法是**分工**：墨色退出 `bg` 吸附表（角色和已撤下的图标仍用它，它们有轮廓要画），
   暗部交给 `PALETTE_ENV` 新增的四个有彩度的暗色（`#2E2C46` / `#35566B` / `#6B4630` / `#7A4A63`），
   环境板 5 → **9 色**，背景吸附表 14 → **17 色**。
2. **源图自己就暗**（23 张平均 luma **65**，最暗那张 `granny_window` 只有 21）。
   这一步没有源图可换（作者已批准这批图），所以只能给管线加一档：
   `_lift_shadows()` 在吸附**之前**按「离地板线还差多少」做等比增益（`SHADOW_FLOOR` 150、
   `SHADOW_MIX` 0.65），再往色相外侧推一点彩度（`SHADOW_SAT` 1.4）。
   - **必须在吸附之前**：事后抬等于把已经落在板上的颜色推到板外，玩家看到的就不是规范色板。
   - **必须保序**：`MIX = 1.0` 实测把 `park_cats` 的树冠和地面拉成同一块亮，剪影消失。
     0.65 之后最黑的还是最黑，只是不再吸到近黑。

净效果（23 张成品，`tools/bg_tone_check.gd` 逐张量）：平均亮度 76.6 → **97.9**、
暗部占比 66.3% → **17.6%**、描边墨色 26.2% → **0.0%**、色相桶 4.4 → **5.3**。
**对白带 `bg_band_check` 仍 23/23 绿**——带子压暗发生在吸附之后，抬亮不会把它顶回去。

---

## 五、第七条门禁：量那个「门禁全绿但作者说暗」的维度

v1.9 和 v2.3 两次都是同一形状：**所有门禁绿，玩家看到的是坏东西**。
v2.4 给「格距」补了一条断言，这一版给「色调」补一条。

`tools/bg_tone_check.gd`（standalone 可跑，`ui_check._test_bg_tone()` 调**同一份** `failures()`，
所以门禁和诊断不可能各说各话）。五条门槛全部贴着当期构建留余量，是**回归线不是美术目标**，
每条都在源码注释里写了自己来自哪个数：

| 判据 | 门槛 | 本版最差 | 为什么不是别的值 |
|------|------|----------|------------------|
| 描边墨色占比 | 0% | 0.0% | 背景没有轮廓步骤，这个色在背景里没有工作 |
| 平均亮度 | ≥ 60 | 61（`granny_window`） | 同一张不抬暗部是 54 |
| 暗部占比（luma < 60） | ≤ 80% | 75.1% | 不抬是 83–93% |
| 最大单色占比 | ≤ 80% | 73.7% | 不抬是 92.9% |
| 色数 | ≥ 8 | 9 | 见下 |

**第五条单独存在的原因值得记下来**：那次「换更亮暗色」的实验里，平均亮度动了 **0**，
色数却从 9 掉到 **7**。也就是说——**只量亮度证明不了换色有用**。
一条只看亮度的门禁会放过「变亮了但更单调」的构建，而作者那句话是两个维度一起说的
（「过于暗」+「色彩多一点」）。

另外 `bg_band_check` 对这一类回归天生无感：**带子压暗正是它的职责，画面越暗它越绿**。
这就是「同一个素材维度要两条方向不同的门禁」的第二个实例（第一个是 v2.4 的块距）。

---

## 六、顺手拆掉一条写错在很多版本里的事实

做 v2.5 的包体对账时，第一次不再用「在 pck 字节里 grep 路径字符串」，改成**逐条解析索引**：

```
magic GDPC@0 · version=2@4 · rel_pack_offset=uint32@24 · 条目数=uint32@96
条目从 100 起：uint32 路径长(掩 0x7fffffff) + 路径 + 补齐到 4 + uint64 offset + uint64 size + 16B md5 + uint32 flags
```

结果：**`tools/` 从来没进过包**。本文与 AGENTS.md 一直写着「Godot 对 `.gd` 无条件打包、
`tools/` 约 90 KB 进包、是已知取舍」——那是把 `.godot/uid_cache.bin` 路径表里的 12 次
`tools/` 字符串命中数成了资源条目。实测 v1.8 → v2.5 八个版本的索引，`tools/` 条目命中 **0**
（`exclude_filter` 只要把 `tools/*` 与 `res://tools/*` 两种写法都写全，`.tscn` 和 `.gd` 一起挡得住）。

后果只有一个，且正是想要的：导出包里跑不了 `tools/ui_check.tscn`（`Cannot open file` 是预期结果，
不是回归）。两处文档已按实测改掉，方法与数字写在
[exports/README.md](../../exports/README.md)「包体大小」。

**教训**：一条「已知取舍」如果只有结论没有取数方法，它就会在文档里活很多个版本。
v2.2 之前那条「包体 = 字符串命中数」的账在四行版本记录里传了下来，全部要重算。

---

## 七、包体账：本版第一次「条目变少、字节变多」

四平台 + Web 的 pck 逐字节相同，**1,370,416** 字节（v2.4 是 1,358,976，**+11,440**），条目 245 → **215**。

| 项 | Δ | 归因 |
|----|----|------|
| 背景 `.ctex` 23 条（112,570 → 140,266） | **+27,696** | 17 色板 + 抬暗部：每格不再是同一块黑，压缩前字节变多 |
| 道具图标条目（`.ctex` −4,906 + `assets/` 映射 −2,981） | **−7,887** | §二 整层撤下 |
| 34 个场景 `.scn`（144,030 → 138,885） | −5,145 | 每个场景少一个 `VisualIcon` 节点（各 −147） |
| `data/scenes/` + `scripts/` | +233 / +276 | 两个新键、`cat_rect()` |
| `uid_cache.bin` | −722 | 删掉本期 5 个一次性探针 |
| pck 索引区（21,664 → 18,816） | −2,848 | 少 30 条 |
| 16 字节对齐尾部填充 | −163 | 随 30 条一起消失 |

泄漏复查 `res://exports/` / `res://docs` / `res://publish` / `vibe_images` / `preview/` /
**`icons/props`** 全 **0**（`.godot/imported/` 磁盘上还剩 15 个已删图标的旧 `.ctex`，
但索引按 `res://` 源路径重建，源文件没了就不进包）。

---

## 八、门禁与验证（v2.5 全绿）

| 门禁 | 结果 |
|------|------|
| `ui_check` | checks=**3156** failures=0 PASS（v2.4 是 3072：+23 条色调、+站位三件套、−图标层那几条随撤下一起走） |
| `bg_band_check` | files=**23** failures=0 |
| `bg_tone_check` | files=**23** failures=0（**本版新增，导出前门禁六条 → 七条**） |
| `playtest` | checks=**918** scenes=34 failures=0（v2.4 是 939，撤的是每场景一条图标映射；新增每场景 `get_global_rect()` == `cat_rect(stage, depth)`），ObjectDB 增量 30 / 上限 400 |
| `window_probe` | checks=**162** failures=0 |
| `render_shot` | checks=**23** failures=0，5 张 1280×720 图肉眼复核（`docs/review/v2.5/`） |
| `font_coverage` | exit 0，`text_codepoints=718`、`missing_text=0` |
| `gen_scenes.py --check` | drift 0 |
| `reachability.py` | 179,728 条路径，8/9 可达（`death` 仍不可达，本版没碰剧情） |
| `make_publish.py --check` | PASS，`publish/` `shasum -a 256 -c` 12 项 OK |

一次性探针用完即删：`ab_sheet_probe` / `bg_sheet_probe` / `cat_bbox_probe` /
`stage_check_probe` / `bg_tone_probe` / `window_band_probe`（量完窗扇下沿与地面光斑的行号就删，
数字记在 §三）；`bg_tone_check.gd` 作为常驻门禁留下，`tools/stage_sheet.tscn` 也留下——
**站位验收还没做完**，作者改完 `stage` / `depth` 之后一条命令就能重出联系表：
`Godot --path . --windowed res://tools/stage_sheet.tscn` → `docs/review/v2.5/stage_sheet.png`。

---

## 九、可复用的四条

1. **「清理占位物」要清三层**：数据、消费它的代码与节点、磁盘上的文件。只清其中一层，
   下一版它就会从另一个方向长回来（`visual` 从 emoji → 像素图标 → 没人看的浮图，走了三个版本）。
2. **反直觉的实验结果是信息**。换更亮的色而亮度不动，比「改完就变亮」更有价值——
   它把根因从「色板选型」推到「吸附之前」。
3. **门禁要量作者说话的**那个**维度，而且要两条方向相反的**。作者说「暗」和「色彩少」是两个数，
   一条只看亮度的线会放过单调化；`bg_band_check` 甚至会为更暗的画面打绿。
4. **数字要有取数方法**。这条会话里最贵的错，是四行版本记录都在引用一个从没解析过的「pck 里的
   `tools/` 字节数」。

---

## 十、还欠着的

- **作者逐张验收**：23 张背景 + 本版的 **24 行站位表**（§三）都还是我自己判的；四格存疑已判完
  （作者：「窗下的地面」，取值不变）。
  审阅图在 `docs/review/v2.5/`：`bg_sheet_1..4.png`（按幕分组的背景联系表）、`stage_sheet.png`
  （24 格站位联系表，改完数据重跑 `tools/stage_sheet.tscn` 就覆盖）、`stage_check.png`
  （那四格的放大对照）、`tone_ab2.png`（抬暗部前后 A/B）、`s1_01.png` / `s1_01_choices.png` / `main_menu.png`
  （游戏内真截图）。待办 #85 的范围从「38 张素材」改成「23 张背景 + 24 格站位」。
- 小白 5 朝向按 128 画布重出（显示要 256px 以上才需要）、音频素材、生存钟、场景正文英文——均未开工。
- 道具美术若将来重开，从 `assets/icons/props/` 这个名字起，不要复用 `visual` 字段名（§二）。
