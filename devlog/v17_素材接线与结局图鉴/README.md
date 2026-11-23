# v17 · 素材接线与结局图鉴：把仓库里已经存在的东西接进去

> 对应版本：**v2.1**（2026-11-23）
> 工具：Godot 4.4.stable（headless CLI 四平台导出、`--windowed` 真窗口 `window_probe` /
> `render_shot`）、Python 3（pck 条目集 diff、sha256、选择路径穷举、`make_publish.py`，
> 无第三方依赖）、`python3 -m http.server` 本地静态站自测
> AI 平台：Qoder Desktop AI 编程助手（代码、测量、验证、文档均由其完成，人工负责审美判断与账号上传）
>
> 前因见 [v16 · 高分辨率与字体网格](../v16_高分辨率与字体网格/README.md)。
>
> 相关文档：[AGENTS.md](../../AGENTS.md) ·
> [exports/v2.1/CHANGELOG.md](../../exports/v2.1/CHANGELOG.md) ·
> [exports/v2.1/modelscope/上传说明.md](../../exports/v2.1/modelscope/上传说明.md) ·
> [制作流程与审查规范](../制作流程与审查规范.md)

---

## 一、这一版从哪几句话开始

v2.0 发完之后，作者提了四件事，最后收敛成批准过的五步。表里**最后一行是构建切完之后追加的一句**，
因为上一批 v2.1 构建从没上传过，所以没有另开版本号，直接并进 v2.1：

| 作者原话 | 这一版的结果 |
|----------|--------------|
| 「把角色素材接进场景」 | 小白 5 朝向按场景数据的 `pose` 导演，24 个 cat 视角场景全部有她，10 个回照场景一律没有 |
| 「背景先不用画，但字段要真的能用」 | `bg` 从挂了二十个版本的死数据变成真渲染路径；`assets/backgrounds/` 目前是空的，缺图按设计回落纯色 |
| 「主菜单加个结局图鉴」 | 九格图鉴，没解锁的显示「？？？」，随存档解锁；与结局画面共用同一份格子构造代码 |
| 「玩家看不见的承诺不要写」 | 撤下 `counts` 键本身，选项提示（hint）改成只写玩家语言并加门禁 |
| 「代码 MIT + 素材 CC BY-NC-SA」 | `LICENSE` 落地，署名 sujingyi；第三方字体的 OFL 原件继续留在 `assets/fonts/licenses/` |
| 「把这个文字的背景去掉」 | 对白面板不再画那块深色背景板，小白的台词直接压在场景底色上；选项面板保持原样 |

作者同期明确取消的三项**没有**出现在这一版：音频素材、结局 CG、照片类素材。
它们从待完成清单里被标注成「作者已取消」，不是推迟。

---

## 二、素材接线：从「文件在仓库里」到「玩家看得见」

### 小白立绘

模板 `scenes/act1/template_scene.tscn` 新增 `CatSprite` 节点：素材是 64×64，
显示 **192×192（×3）**，脚底锚点 y 440、中心 x 320，站在插画带的左下。
放大交给引擎而不是重出素材——作者定的答案是「不换角色画布、放大交给引擎」，
只有想要 256px 及以上才需要按 128 网格重出（×4 起眼睛糊成黑块，细节天花板到了）。

朝向由场景 JSON 的 `pose` 字段决定，消费路径 `SceneController.cat_sprite_path()`
→ `assets/sprites/xiaobai/xiaobai_<pose>.png`。**这里两个决定是反直觉的，都是故意的**：

- **没有默认朝向。** 漏写 `pose` 不会让小白「自己转过来面对玩家」，而是她不出现。
  默认值会让「导演没想过这一幕她朝哪儿」看起来像正常画面。
- **回照场景不许带 `pose`。** 人类视角、监控画面、回忆里她不在那些画面中，
  给她一个朝向等于替玩家做了一次导演。

三条判据在 `ui_check._test_cat_poses()`：cat 场景必须声明、值必须在 `CAT_POSES` 里、
每个朝向的文件必须真的存在。第三条是因为「未知名字 → 隐藏节点」是一种不报错的消失。

`visual` 字段的 emoji 仍居中作道具占位，两者并存；15 个占位符换成像素图标这件事
留在待完成清单（网页版会显示成写着十六进制的方框，浏览器不给 Godot 彩色 emoji 字体）。

### 对白带撤掉背景板

作者看着 s1_01 的截图说了句「把这个文字的背景去掉」。模板里的 `DialoguePanel` 原来是
一块 `ColorRect(0.05, 0.04, 0.08, 1)`，比场景底色 `Background(0.1, 0.09, 0.13, 1)` 更深一点，
于是画面下方凭空多出一个能看见边界的矩形。现在它改成纯 `Control`：**位置、尺寸、锚点一个字没动，
只是不再画东西**，小白的台词直接压在场景底色上。

- 为什么不选「`ColorRect` 把 `a` 改成 0」：那会正面违反 AGENTS.md §6 的「承载文字的背景必须
  `a == 1.0`」，而那条规则管的是**存在的**背景。节点类型换成 `Control` 是让规则根本不用动。
- 版式那四条几何断言（16px 缝、右半幅、共下沿、底对齐）量的是 `get_global_rect()`，
  容器类型换了照样成立，所以 34 个场景只是重新生成，没有任何一条阈值需要跟着改。
- `SceneController` 里那个从没被读过的 `dialogue_panel: ColorRect` 变量跟着删掉——
  节点已经不是 ColorRect，留着是一行会在 `_ready` 炸的强转。
- 新门禁 `_test_template_scene()` 断言节点类型：`DialoguePanel` 是 ColorRect 就 FAIL。
  这一条是必要而不是装饰——`_test_panel_opacity()` 只拦半透明，谁把深色板子原样加回来它能一声不吭地过。
  反向验证：把 `s1_01.tscn` 临时改回 ColorRect，自检立刻 `checks=3016 failures=1`。
- 右侧选项面板的深色板**保留**：作者圈的是对白文字，而且按钮压在那块板上才有边界感。
- 代价写清楚：以后真做了背景图，台词就直接叠在插画上，可读性要重新评估。
  这是作者看图之后的决定，不是漏了。

### 背景

`SceneController.background_path()` → `assets/backgrounds/<bg>.png`。全剧本 23 个背景名、
34 个场景。图不在就隐藏 `BackgroundImage`、沿用模板纯色 `Background`，
所以**这一版玩家看到的背景仍然是纯色**，但缺素材不会渲染成一块白。

路径校验踩到一个引擎的坑：`String.is_valid_filename()` **接受 `..`**，
拿它挡路径上跳是一次静默失败。现在按 `[a-z0-9_]` 白名单校验。

### 字段消费点门禁（这一节的真正产出）

素材接线顺手补了一条永久门禁：`ui_check._test_field_consumers()` 把
`data/scenes/` 三层（场景根 / choice / variant）出现过的键与
`SceneController.CONSUMED_KEYS` 对账，`data/endings.json` 与
`EndingSceneController.CONSUMED_KEYS` 对账。

**根因是 `bg` 自己**：它带着 23 个值挂了二十个版本没人读，`cg` 指向过九张从没画过的图。
两者同形——数据看起来在、玩家一个字也得不到。所以这一版把 `cg` 一并撤下，
并把规矩写死：未来的「生存钟」要加计数器，必须在同一次改动里连消费它的代码一起加。

---

## 三、结局图鉴

- 九格由 `scripts/ui/EndingGalleryUI.gd` 的 `static build()` 一处生成，
  结局画面与主菜单覆盖层共用同一份代码。
  **一处生成不是洁癖**：两处各画各的，就会有一处显示「已解锁」、另一处显示「？？？」。
  `ui_check._test_ending_gallery()` 因此把两个面板摊平、逐格对账文本。
- 解锁状态来自 `state.ending_gallery`（`GameManager` 里那份跨周目保留的列表）。
- 入口在主菜单，覆盖层是 `add_child` 的 Control，不是换场景、也不是 `CanvasLayer`
  （后者在屏幕坐标系、不继承内容缩放，4.4 已无 `follow_viewport`）。
- Esc 只关最上面那层，判据仍是 `GameManager.is_top_overlay(self)`——
  不然设置面板开着时一次 Esc 会把两层都关掉。
- 回归由 `playtest._exercise_main_menu()` 守住：**真点一次按钮、真按一次 Esc**。

新增 i18n 键 `menu.gallery` / `gallery.hint` / `ending.gallery` / `ending.locked`，
中英两份键集仍然逐键相同（zh 107 / en 107）。`ending.locked` 的中文值是「？？？」。

### 这里踩到的坑：新脚本的类缓存

`EndingGalleryUI.gd` 带 `class_name`。给它写完第一次跑 headless 门禁**全绿**——
因为 `ui_check` 用的是上一次导入留下的类缓存，它测的是一份已经不存在于源码的旧状态。
带 `class_name` 的新脚本必须先来一次

```bash
Godot --headless --path . --import
```

再跑门禁，否则「脚本存在但类不可见」这种半初始化状态会让断言静默通过。
这不是新项目：它和 AGENTS.md 记的「`.import` 写了但没重新导入」是同一类失效，
只是这次坑的是脚本类而不是资源。

---

## 四、撤下玩家看不见的承诺

`counts` 这个键在 v2.0 被判定为「玩家看不见的承诺」，那一版只把文档里的话说清楚；
这一版把它从 schema 与 `GameManager.CHOICE_EFFECT_KEYS` 里**整个删掉**。
判据很硬：34 个场景从没给过、没有任何 `condition` 或结局读过它——与死字段 `cg`、
无人消费的 `bg` 同形。留一个没人消费的键，下一次改动就会有人「顺手填上」。

同期把选项 `hint` 立成一条门禁，因为 `counts` 泄漏出的那句话就是从这里来的：

- **hint 是玩家读到的后果，不是内部字段的复述。** 数字（体力 / 健康 / 信任 / 野性 / 心软）
  与标记必须和 `effects` 双向对上，标记走 `ui_check.FLAG_HINT_LABELS` 这张「玩家语言表」。
- hint 里出现 `[a-z][a-z_]{2,}` 形式的内部标识即失败。
- 判据与豁免都在 `tools/ui_check.gd` 的 `_check_choice_hint()`：
  变体给的 `opened_window` / `called_help` / `ignored` 没有 hint 可写，属于白名单。

实际改掉的一处：`s1_01` 的提示原话在复述内部字段名，现在写的是玩家能懂的那句话。

---

## 五、死代码与包体

- 删掉两个零引用脚本 `scripts/scenes/SceneTransitionManager.gd`、`EchoSceneController.gd`
  及其孤儿 `.uid`。
- 包体核对这次不只数泄漏，还把 v2.0 / v2.1 两个 pck 的**条目集合**做了 diff：
  **新增 3 条**（`scenes/ending_gallery.tscn.remap`、`scripts/ui/EndingGalleryUI.gd` 与其 remap）、
  **移除 13 条**（两个零引用脚本 + 9 条 `assets/cg/ending_*.png` 字符串——那个目录从来没有过文件，
  它们只是 `endings.json` 里的字节，所以这不是打包泄漏，是死数据跟着数据一起走）。
- 四平台 pck **逐字节相同 1,224,144 字节**（v2.0 是 1,209,184，+14,960 = 图鉴面板与新脚本、
  i18n 新键、34 场景再生成带上的 `CatSprite` 节点、剧情文案改动，再扣掉对白带撤掉背景板省下的
  1,200——34 个场景各少一条 `ColorRect` 的 `color` 属性；**没有新图片字节**——
  小白素材与图标 v2.0 就在包里了）。
- 泄漏复查照旧全 0：`exports/v`、`res://publish`、`res://docs`、`/preview/`。
  正片数得出来：场景 34、i18n 2、图标 4、`endings.json` 1、字体条目 5。

---

## 六、许可证

作者定的划分，唯一出处是仓库根的 `LICENSE`：代码与开发工具 **MIT**，素材、剧情文字与文档
**CC BY-NC-SA 4.0**，内置像素字体沿用各自的 **SIL OFL 1.1**（原件已在
`assets/fonts/licenses/`，不在本次划分范围内）。版权署名 **sujingyi**。
`.gitignore` 另补一条 `__pycache__/`——`tools/` 下三个 Python 脚本一旦被 import 就会写出缓存，
那是构建产物不是仓库内容（误提交过一次 `reachability.pyc`，已移出）。

---

## 七、验证

| 门禁 | v2.0 | v2.1 | 结果 |
|------|------|------|------|
| `ui_check` | 2,684 | **3,015** | RESULT PASS，0 失败 |
| `playtest` | 524 | **939** | RESULT PASS，0 失败，ObjectDB 增量 36 / 上限 400 |
| `window_probe`（`--windowed`） | 162 | 162 | RESULT PASS |
| `render_shot`（`--windowed`） | 23 | 23 | RESULT PASS，5 张 1280×720 图肉眼复核 |
| `font_coverage` | 717 | **718** | exit 0，`missing_text=0`、`missing_placeholder=15` |
| `gen_scenes.py --check` | drift 0 | drift 0 | 通过 |
| `reachability.py` | 179,728 条 / 8 可达 | 179,728 条 / **8/9** | 通过基线（`death` 不可达是已知限制，退出码 1 是预期） |
| `make_publish.py --check` | PASS | PASS | 通过 |

项数变化不是「加了更多同样的检查」：静态自检 +331 主要来自字段消费点对账、hint 双向对账、
`pose` 三条、图鉴九格逐格；可玩性 +415 是 `playtest` 现在会真遍历 34 个场景并逐个断言
`CatSprite` 的可见性与朝向。撤掉对白背景板那次改动**总数仍是 3,015**，一增一减刚好抵掉
（新增的节点类型断言 +1，`_test_panel_opacity()` 不再访问这个面板 −1）——项数没动不等于门禁没动，
所以那一减是**有意的**，别把它读成「改了个寂寞」。

导出与包体：

- 四平台 + Web 全部重导，`windows/` `macos/` `linux/` `web/` 四个载荷目录齐。
- pck **1,224,144** 字节，四平台**逐字节相同**（sha256 `5ced92bdd088…`）。
- `publish/` 由 `python3 tools/make_publish.py` 重建，12 个文件 `shasum -a 256 -c` 全 OK；
  `index.html` 因 `GODOT_CONFIG.fileSizes` 里 pck 大小变了而哈希变化（字节数仍 5,421）。
- 导出包冒烟：站在 `exports/v2.1/macos/` 里**不带 `--path .`** 跑引擎二进制
  （带 `--path .` 测的是自己的开发树，是本项目最常见的假绿），
  `--headless --quit-after 120` 无 ERROR/WARNING。

---

## 八、这一版没做什么（避免后来者以为是漏了）

- **音频**：总线（Master / BGM / SFX）与音量设置仍就位，但没有任何音频资源——作者 2026-11-23 取消。
- **背景图、半身立绘、结局 CG、NPC 素材**：同批取消。`assets/backgrounds/` 是空目录，
  所以背景仍是模板纯色；`cg` 字段已随死数据门禁撤下，要做 CG 必须连消费它的代码一起加。
- **小白 5 朝向按 128 网格重出**：不再是接素材的前置（显示 192px 用现有 64×64 ×3 已达标）。
- **场景 `visual` 的 15 个 emoji → 像素图标**：待做，网页版仍显示方框。
- **生存钟**（让 `death` 真能打到）、**场景正文英文**、**场景过渡特效**、
  **Windows `.exe` 文件图标**（4.4 不改写 exe 资源段，属引擎限制）：均未做。
