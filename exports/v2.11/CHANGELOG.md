# CHANGELOG — v2.11

**发布日期：** 2026-11-29
**类型：** 文本版——34 个场景的正文、选项、提示、说话人全部补上英文列（`beats_en` /
`text_en` / `hint_en` / `speaker_en`），英文模式不再是「中文正文 + 英文 UI」的混排；
同时修掉英文长句在 `large` 字号下裁掉最后一行的版式问题。

（工具：Godot 4.4.stable headless 导出 Web + `--windowed` 渲染截图自检 + Python 3 无第三方依赖
做 `publish/` 逐字节对账与 sha256；AI 平台：DeepSeek Harness（deepseek-flash）。
上传与部署由作者本人在 ModelScope 账号内执行。）

---

## 一、补了什么

`data/scenes/` 34 个场景、116 条正文 + 26 条变体正文、36 个选项、36 条提示，全部写入英文列：

| 字段 | 数量 | 位置 |
|------|------|------|
| `beats_en` | 116 | 每个场景的 `beats` 之后 |
| `beats_en`（变体） | 26 | `variants.<key>.beats` 之后，同样由 `_beats_of()` 读 |
| `text_en` | 36 | 每个 choice 的 `text` 之后 |
| `hint_en` | 36 | 每个 choice 的 `hint` 之后 |
| `speaker_en` | 30 | `speaker` 为「小白」的场景，统一 `Xiaobai` |

时间行不写 `time_en`：`GameManager.localised_time()` 走 i18n 的 `time.清晨 / 白天 / 傍晚 / 夜 /
深夜 / 雨中`，本来就已是英文。结局卡英文（`data/endings.json` 的 `title_en` / `cat_text_en` /
`echo_text_en`）自 v2.1 起就有，本版没有改。

文风与结局卡对齐：现在时、`it` 指小白、破折号用 `-`；人名统一 `Xiaobai`。

## 二、门禁与一个真实版式问题

`_test_field_consumers()` 立刻拦下了 `hint_en`：视图会读它（`_text_of(choice, "hint")`），
但 `SceneController.CONSUMED_KEYS` 里没登记，按本项目「每个数据字段都必须有人消费」的规则
必须显式登记——已补。

更实际的问题：英文折行比中文宽。对白框 `DialogueText` 高 144px，按 48px 正文只放得下两行，
而 English beat 在 `large` 字号下会折到三行，最后一行被裁掉（截图里 `is tiny.` 整句消失）。
处理：

1. **英文正文封顶 36px**（`SceneController.apply_fonts()`：`kind == "body"` 且非中文时
   `px = mini(px, 36)`）——36px 下 144px 能放三行，全剧本最长英文句也放得下；
2. **新增门禁 `_test_english_fit()`**：按真实字体逐条量 `beats_en` / 变体英文在 560px 宽、
   36px 下的折行高度，超过 144px 直接 FAIL。它当场抓出 s7_08 第一条（100 字符，折到 4 行），
   改写成 85 字符后通过。

## 三、门禁结果（本版实跑）

`ui_check` **3,747 / 0**（+143 = 英文消费登记与 142 条英文折行断言）、`playtest` **1,969 / 0**
（scenes=34，中文模式）、`render_shot` **23 / 0**（5 张图）、`gen_scenes --check` drift 0、
`make_publish.py --check` **RESULT PASS**。英文模式另跑了两次真机渲染（`normal` + `large`），
逐张看过主菜单、s1_01 与选项面板。

## 四、包体

只导出 Web：`index.pck` 21,470,096 → **21,482,592**（**+12,496**：34 个场景 JSON 的英文列 +
`SceneController.gdc` 的 36px 封顶与消费登记 + 新门禁不打进包），sha256
`062c8ebbb44d6ad31a5a782ead0d5188155d125520cec016038d4ea81f65efb1`。

## 五、已知 / 未做

- 场景正文的 `beats` 中文列仍是母本；英文列缺任一场景会回落中文（`_beats_of()` 的设计），
  本版 34 个场景全部补齐，没有回落项。
- `hint_en` 进入 `CONSUMED_KEYS` 后，玩家在英文按钮上读到的是英文后果提示。
- 英文正文的容量门禁按 560px × 144px × 36px 量；改对白框几何或封顶字号时必须同时改它。
