# v09 — 逻辑分辨率提到 640×360 + 确立像素素材规格

> 版本对应：游戏 v1.4 → **v1.5**
> 日期：2026-11-17
> （工具：Godot 4.4 headless 命令行 + Python 3 场景生成脚本；AI 平台：Qoder Desktop AI 编程助手）
>
> 本篇延续 v08 的排查方法：**先定基准，再量像素，最后让自检脚本替你记住**。
> v01–v08 的 devlog 保留当时的记录，不回改；以本篇为当前规格的唯一来源。

---

## 一、为什么要改基准分辨率

v08 把像素缩放修对了，但 320×180 这个**逻辑画布本身**成了新的天花板：

| 症状 | 320×180 下的实情 |
|------|-----------------|
| 中文正文只有 8px | 一个汉字能塞进 8×8 栅格，笔画粘连，×3 放大后是**放大的糊**，不是清晰 |
| UI 只能做极简排版 | 按钮 15px 高，4 选项列表会溢出到对白框（v08 的自检没覆盖这个，本次补上了） |
| 素材没有容身之处 | 16×16 角色在 320 宽画布上占 5% 宽，一屏塞不下「背景 + 立绘 + 状态栏 + 对白」 |
| 字号与缩放互相打架 | 想要字号更大只能牺牲行数；想要行数只能牺牲可读性 |

结论：**像素风 ≠ 低分辨率**。泰拉瑞亚的观感来自「大像素素材 + 整数倍放大 + Nearest 不过滤」，
而不是来自小画布；把画布提到 640×360 才能同时拿到「像素感」和「可读性」。

---

## 二、四条决策（本次同时成立才有效果）

1. **逻辑分辨率适中**：640×360（16:9）。它是 1080p 的正好 1/3、2K 的 1/4、4K 的 1/6。
2. **素材画大**：图块/图标 32×32、角色与道具 64×64、半身立绘 128×192、背景 640×360。
   明确**禁止 16×16**——在 640×360 上只占 4.4% 高度，等于把问题藏进「小素材显不出细节」。
3. **整数倍放大**：`scale_mode="integer"` 只允许整数倍；启动时按屏幕挑最大整数倍，
   正好铺满则转无边框全屏，铺不满就窗口 + 黑边，**绝不出现 2.7 倍这种半像素拉伸**。
4. **Nearest 过滤**：`default_texture_filter=0`，素材不做线性插值。

### 缩放策略实测

| 显示分辨率 | 倍数 | 结果 |
|-----------|------|------|
| 1920×1080 | ×3 | 1920×1080 = 屏幕 → 无边框全屏，无黑边 |
| 2560×1440 | ×4 | 正好铺满 → 全屏 |
| 3840×2160 | ×6 | 正好铺满（`MAX_PIXEL_SCALE` 上限） |
| 1366×768 | ×2 | 窗口 1280×720（能被 768 高的工作区容纳） |
| 3440×1440 带鱼屏 | ×4 | 窗口 2560×1440，横向多余部分留白 |

---

## 三、改了哪些代码（✗ → ✓ 对照）

### 1. `project.godot`

```ini
; ✗ v08/v1.4
window/size/viewport_width=320
window/size/viewport_height=180
window/size/window_width_override=1280

; ✓ v1.5 —— override 必须仍是基准的整数倍，否则编辑器运行时就不是整数缩放
window/size/viewport_width=640
window/size/viewport_height=360
window/size/window_width_override=1920
window/size/window_height_override=1080
```

### 2. `scripts/core/GameManager.gd`

```gdscript
# ✗ 之前按经验把高度打 8 折，1080p 上只会得到 2 倍
var factor := int(min(float(screen.x) / 320, float(screen.y) / 180 * 0.8))

# ✓ 现在：屏幕是基准的整数倍就全屏，否则取能装进工作区的最大整数倍
const BASE_VIEWPORT := Vector2i(640, 360)
const MAX_PIXEL_SCALE := 6

func _apply_window_size():
	if DisplayServer.get_name() == "headless":
		return
	var screen := DisplayServer.screen_get_size()
	var exact := _scale_fitting(screen)
	if exact >= 3 and BASE_VIEWPORT * exact == screen:
		get_window().mode = Window.MODE_FULLSCREEN
		return
	var usable: Vector2i = DisplayServer.screen_get_usable_rect(0).size
	...
```

> `Window.MODE_FULLSCREEN` 在 Godot 4 是**无边框全屏**，正好整倍时不会有黑边，
> 也不会因为标题栏把窗口顶出屏幕。

### 3. 版式按 2 倍重排（不是简单乘 2）

| 节点 | v1.4（320×180） | v1.5（640×360） | 说明 |
|------|----------------|----------------|------|
| 状态栏 | 单列 5 行 | **2 列 × 3 行** | 单列 ×2 后高 116px，会把选项列表顶出屏幕 |
| 选项面板 | 188×15 按钮 | 388×26 按钮，面板 400×120 | 按数据里最多 4 选项反推高度 |
| 对白框 | 高 43px | 高 104px（正文 3 行） | 留出 3 行余量给后续长句 |
| 昼夜标签 | 右上 | **左上** | 与右上角的回照标签分占顶部两半，互不重叠 |
| 回照标签 | 顶部居中 | 顶部居中偏右 | 状态栏下移后不再打架 |

垂直预算（640×360）：顶部信息 34 + 状态栏 78 + 选项 120 + 对白 110 = 342，余 18 作间隙。
**这套算法同样适用于 320×180——先算预算再画版式，比在编辑器里拖更省时间。**

### 4. 字号基线整体上调一倍

| 用途 | v1.4 | v1.5 |
|------|------|------|
| 标题 | 12 | 24 |
| 说话人 | 9 | 18 |
| 正文 | 8 | 16 |
| 按钮 | 8–9 | 16–18 |
| HUD | 7 | 14 |
| 密集格（图鉴） | 6 | 12 |
| 视觉占位 emoji | 28 | 56 |

> Godot 默认主题字号 16px 在 320×180 下是「过大」，在 640×360 下恰好等于正文——
> 但这不代表可以不写：**任何没显式设字号的控件仍然会继承 16px**，标题和按钮会立刻失衡。

---

## 四、验证：让自检脚本来保证「两处定义」不打架

基准分辨率写在了两个地方（`project.godot` 与 `GameManager.BASE_VIEWPORT`），
这是典型的漂移点。`tools/ui_check.gd` 新增了三类断言：

```gdscript
expect(GameManager.BASE_VIEWPORT == BASE_SIZE, "…disagrees with the project viewport…")

# 缩放策略直接单测，防止有人手滑加个 *0.8
[[Vector2i(1920,1080),3], [Vector2i(2560,1440),4], [Vector2i(3840,2160),6],
 [Vector2i(1366,768),2], [Vector2i(1280,720),2], [Vector2i(640,360),1]]

# 版式预算：按数据里最多的选项数反推面板高度够不够
var needed: float = most * button_size.y + maxi(most - 1, 0) * separation
expect(needed <= room, "%d choices need %.0fpx but ChoicePanel offers %.0fpx")
# 最长选项字数 × 字号 ≤ 按钮宽度（中日韩字形近似正方形）
```

| 阶段 | 断言 | 失败 |
|------|------|------|
| v1.4 收工时 | 310 | 0 |
| 本次改完第一轮 | 115 | **6**（含脚本编译失败，见第五节） |
| 修正后 | **326** | **0** → `RESULT PASS` |

```bash
Godot --headless --path . res://tools/ui_check.tscn   # SUMMARY checks=326 failures=0 / RESULT PASS
python3 tools/gen_scenes.py --check                  # drift: 0
```

导出后**不靠肉眼**确认设置真的进了包，直接读 pck 里的序列化值：

```
display/window/size/viewport_width  -> 0x280 = 640
display/window/size/viewport_height -> 0x168 = 360
display/window/stretch/scale_mode   -> "integer"
```

---

## 五、本次踩的坑（工具自己也踩了）

1. **`DisplayServer.screen_get_usable_rect_size()` 在 4.4 不存在**，正确写法是
   `DisplayServer.screen_get_usable_rect(0).size`。
   写错的表现和 v08 那两次一模一样：**Parse Error → 整个脚本编译失败 → autoload 变 Nil**，
   游戏「照常启动」但所有依赖它的脚本全线报 Nonexistent function。
   `ui_check` 在第一轮就把 `GameManager.gd does not compile` 和
   `autoload 'GameManager' failed to instantiate` 同时报了出来。
   → 已把「不确定的 API 先查 4.4 文档 / 用 `ClassDB` 或项目内搜同名调用确认」写进规范。
2. **状态栏从单列改双列**是被「算不出来」逼的：×2 之后单列 5 行高 116px，
   而选项面板要 154px，两者相加已经超过 360 的可用高度。
   → 像素预算表必须重算，不能只对旧数值乘 2。
3. **`window_width_override` 也要跟着改**：留在 1280×720（= 320×180 的 4 倍）会让
   编辑器里运行的窗口尺寸与 640×360 基准不成整数倍。已加断言覆盖。
4. `GridContainer` 图鉴格子从 30×10 变 56×18 时，9 列 + 默认 4px 间距 = 536px，
   刚好卡在 560px 的容器内；**再宽一格就会顶出基准分辨率**，所以加了越界断言。

---

## 六、可复用结论

1. **先定逻辑分辨率，再定素材规格，最后定字号**——顺序反了就会「怎么调都糊」。
2. 中文像素字的可读下限在 12px（笔画 8–9 格）；640×360 + 16px 正文是舒适档。
   想要更强的像素感，接**中文像素字体**（缝合像素字体 / 方舟像素字体），只用 12/16/24 整数档。
3. 逻辑分辨率写两处就要**断言两处相等**；缩放策略要**单测输入输出**，不要只靠肉眼。
4. 版式改动先做**垂直预算表**，尤其「最多选项数」这类由数据决定的极值。
5. 导出包可以用二进制读出序列化后的设置值，这是比截图更硬的上线证据。

---

## 七、产出物

| 文件 | 变更 |
|------|------|
| `project.godot` | 640×360 + 1920×1080 override，缩放四设置保持 |
| `scripts/core/GameManager.gd` | `BASE_VIEWPORT` 640×360、整数倍全屏/窗口策略、`_scale_fitting()` |
| `scenes/act1/template_scene.tscn` | 版式按预算重排（状态栏双列、选项区、对白 3 行、顶部左右分栏） |
| `scenes/main_menu.tscn` / `scenes/ending.tscn` | 2 倍版式与字号、版本号 v1.5 |
| `scripts/ui/StatusUI.gd` | 单列 → `GridContainer` 2 列，字号 14、进度条 104×6 |
| `scripts/scenes/SceneController.gd` | 字号 18/16/16、按钮 388×26 |
| `scripts/scenes/EndingSceneController.gd` | 图鉴字号 12、格子 56×18 |
| `scenes/act*/sX_YY.tscn` ×34 | 由 `tools/gen_scenes.py` 重新生成 |
| `tools/ui_check.gd` | 新增基准一致性 / 缩放策略 / 选项容量 / 顶部重叠断言，310 → **326** 项 |
| `exports/v1.5/` | 三平台导出 + CHANGELOG |
| `AGENTS.md` / `README.md` / `exports/README.md` / `docs/` / `devlog/` | 分辨率、字号、素材规格与静默失败速查表同步 |

---

上一版本：[v08 像素缩放与 UI 修复](../v08_像素缩放与UI修复/)
下一版本：[v10 大像素风格与首批角色素材](../v10_大像素风格与首批角色素材/)（素材规格在本版定数值，v10 定风格与色板）
