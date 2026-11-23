# v14 · 网页版上线：真游戏第一次在浏览器里跑起来

> 对应版本：**v1.8**（2026-11-18）
> 工具：Godot 4.4.stable（headless CLI 四平台导出）、Chrome DevTools（browser-use MCP，在真浏览器里
> 用 `gl.readPixels` 量画面几何、用 trusted 事件点按钮）、Python 3（pck 条目与 sha256 核对，无第三方依赖）
> AI 平台：Qoder Desktop AI 编程助手（代码、验证、文档均由其完成，人工负责实测点检、审美判断与上传动作）
>
> 前因见 [v13 · 窗口归玩家](../v13_窗口归玩家与分数倍自适应/README.md)。
>
> 相关文档：[AGENTS.md](../../AGENTS.md) ·
> [exports/v1.8/CHANGELOG.md](../../exports/v1.8/CHANGELOG.md) ·
> [exports/v1.8/modelscope/上传说明.md](../../exports/v1.8/modelscope/上传说明.md) ·
> [制作流程与审查规范](../制作流程与审查规范.md)

---

## 一、这一版的目标只有一句话

用户的原话：**「主要问题是如何把我们做的那个游戏可以在这上面玩。」**

「这上面」指的是他自己的魔搭创空间 `JanSu0104/Paws_of_Little_White`：`SdkType` 是 `static`，
服务的是**仓库根目录的 `index.html`**，而那个文件当时还是 v05 那一版单文件 HTML 原型
（26,067 字节，见 [v05 · Web 演示原型](../v05_web演示原型/README.md)）。也就是说，
创空间里能玩的从来不是 Godot 那款游戏。

两个决定是在动手前就定下来的，后面没有再改：

| 决定 | 内容 |
|------|------|
| 走哪条路 | **导出真正的 Godot Web 构建**，而不是继续维护 HTML 原型 |
| 谁上传 | **我出文件 + 逐步上传说明，用户本人执行上传**——Agent 不碰他的账号、token、部署按钮 |

参考过别人怎么摆文件（`https://modelscope.cn/studios/GoBoy1/renyang/files`）：
Godot 的 Web 产物**平铺在仓库根目录**、`.gitattributes` 把大文件交给 LFS、空间自带一份玩家向 README。
所以上传包的目标形态照这个来。

## 二、Godot 4.4 的 Web 导出长什么样

```bash
Godot --headless --export-release "Web" exports/v1.8/web/index.html
```

9 个文件，合计约 44 MB，**必须同前缀、同目录**——`index.html` 里的
`GODOT_CONFIG.executable` 写死了 `"index"`，改名或分子目录就是 404：

| 文件 | 字节 |
|------|------|
| `index.html` | 5,421 |
| `index.js` | 317,142 |
| `index.wasm` | 43,682,606 |
| `index.pck` | 2,014,368 |
| `index.png` | 21,443 |
| `index.icon.png` | 1,197 |
| `index.apple-touch-icon.png` | 5,534 |
| `index.audio.worklet.js` | 7,298 |
| `index.audio.position.worklet.js` | 3,149 |

`variant/thread_support=false`，所以**不需要** COOP/COEP 跨源隔离头，普通静态托管就能跑。
代价是单线程，对本作（视觉小说，没有物理与大量寻路）完全够用。
本地自测用 `python3 -m http.server`，**不能用 `file://` 打开**——`index.wasm` 要走 HTTP。

## 三、第一个现象：画面缩在角落一块，点击还点不中

导出完在浏览器里一看，画面只占左上角一小块，鼠标点按钮没反应。
按 [制作流程与审查规范](../制作流程与审查规范.md) 的规矩，先量再改。

探针打出来的两个数（v1.8 修复前）：

```
PROBE name=web screen=(3024, 1964) usable=(1242, 1326) win=(1242, 1326)
PROBE after  win=(640, 360)  content=(640, 360)  mode=2  stretch=0
```

根因不在缩放配置，在**我们的代码替引擎做了一个它管不着的决定**：

1. Web 上 `DisplayServer.screen_get_size()` 返回的是**物理显示器**（3024×1964），
   `screen_get_usable_rect(0).size` 返回的才是 **canvas**（1242×1326）——两个数不同单位含义，
   拿前者算「工作区」必然算错。
2. 更要命的是 `Window.set_size()` 在 Web 上**不会改 canvas 尺寸**，只会缩小引擎自己的 viewport。
   于是 `GameManager` 一片好心把窗口「收到」640×360，画面就真的只有 640×360，
   挂在 1242×1326 的 canvas 左上角，**指针坐标也随之错位**——「点击无效」是同一个根因的第二张脸。

修法是一个纯函数，只有这一处判据：

```gdscript
static func window_is_ours(name: String) -> bool:
    return name != "headless" and name != "web"

static func manages_window() -> bool:
    return window_is_ours(DisplayServer.get_name())
```

判据在 `scripts/core/GameManager.gd:244`。包一层 `manages_window()`，四处会动窗口的调用点都先问它。
**四条 `content_scale_*` 赋值照旧要跑**——那才是让画布贴合 canvas 的东西，Web 上不但不能省，反而是唯一生效的那半。
桌面版「自适应」那一整套（[v13](../v13_窗口归玩家与分数倍自适应/README.md)）在 Web 上没有对应物：
窗口归浏览器，玩家拖的是页面里的 div。

顺带立一条规矩：**别用 `if OS.has_feature("web")` 到处分支**。判据散开之后，
下一次一定有人只改四处中的两处；`ui_check` 现在用平台表格断言这条判据本身。

## 四、第二个现象：整屏写着十六进制的方框

Godot 的桌面构建用系统字体，浏览器**一条系统字体都不给**。
`ThemeDB.fallback_font` 为空时，缺字形不报错、不警告，只画一个方框、框里写着这个码点的十六进制。
本项目几乎每个汉字都会中招——headless 自检里全是绿的，因为 headless 在 macOS 上跑，用的是真系统字体。

v1.8 的处理是**把字体打进包里**：

| 项 | 值 |
|----|----|
| 字体 | 缝合像素字体 **Fusion Pixel 12px 简体中文版**（作者 TakWolf，SIL OFL 1.1） |
| 文件 | `assets/fonts/fusion_pixel_12px_zh_hans.woff2`（958,664 字节） |
| 授权 | `assets/fonts/licenses/`（Fusion Pixel / Ark Pixel / Cubic 11 / Galmuri 四份） |
| 接入 | `project.godot` 的 `[gui] theme/custom_font` → 设 `ThemeDB.fallback_font` |
| 为什么是它 | 8×8 点阵，正好落在本项目「大像素块」的网格上；12px 是它自己的整数档位 |

选 12px 而不是 16px 是**包体与笔画空间折中**：字体整份进包（`.fontdata` 943,703 字节，
是 pck 从 1,069,824 涨到 2,014,368 的全部原因），而正文 16px 的排版在 640×360 下已经够用。

光有字体不够，还得知道**漏了谁**。新增 `tools/font_coverage.gd`：扫 `res://data` 的 JSON
与 `res://scripts` 的字符串字面量，把玩家能读到的每一个码点拿去问 `has_char()` /
`get_supported_chars()` / `get_char_size()`。当前输出：

```
text_codepoints=615 placeholder_codepoints=16
fusion_pixel_12px_zh_hans.woff2 kb=936 supported=38213 missing_text=0 missing_placeholder=15
  MISSING SCENE-VISUAL PLACEHOLDERS (emoji, art pending): 🚛🐱🏠🏥👵🌙🪟📦🗑️📺🏪🐕🩸🌧
```

`missing_text=0` 是门禁；`missing_placeholder=15` 是**有意豁免**的：场景数据里 `visual` 字段那些
emoji 是美术占位，正解是换成 32×32 像素图标（待办），而不是再塞一份彩色 emoji 字体进包。
豁免判据按**字段来源**而不是按字符——这样新加一个 emoji 到 `visual` 会被记为占位，
误写进对白正文则立刻算 `missing_text`。`ui_check._test_font_coverage()` 用的是同一份
`collect()` / `missing()`，所以两边判据不会打架。

## 五、第三个现象：选项面板后面透出场景占位图

`render_shot` 加的第 5 张截图（**选择时刻**那张）抓到的：半透明面板（alpha 0.9）底下能看见
`VisualLabel` 那张巨大的 emoji 占位图。矩形不重叠，所以此前 4 张图和版式断言都是绿的——
这是「矩形对得上但肉眼看得见」这一类，只有看图能发现。

修法是 `SceneController._refresh_visual_visibility()`：选项面板打开时把场景占位图藏掉。
同类的「静默失败」在 AGENTS.md 的速查表里加了一行。

## 六、打包泄漏的第二课：`exclude_filter` 挡不住「已被导入」

v1.6 那一课是 `exports/` 没被排除，历次 macOS `icon.icns` 被一轮轮卷进 pck（2.86 → 1.07 MB）。
这次以为同一个过滤器已经够了，结果第一批 v1.8 的**四个 pck 里各命中 3 条 `res://exports/…`**：

```
windows 2014528 exports= 3   linux 2014528 exports= 3   macos 2014528 exports= 3   web 2014528 exports= 3
```

原因不是过滤器写错，是**机制不同**：`exclude_filter` 挡的是**数据**，而 Web 导出把
`index.png` / `index.icon.png` / `index.apple-touch-icon.png` 写进 `exports/v1.8/web/` 之后，
Godot 的导入器又把它们**当成项目资源导入了**（生成 `.import`），于是每个 pck 的**索引**里
都留下三条路径条目——字节没进去，名字进去了。

修法是一道根本不让导入器进来的门：

```bash
echo "…" > exports/.gdignore      # 一行注释说明为什么需要它
rm exports/v1.8/web/*.import      # 清掉已经生成的
# 重导四平台
```

重导之后命中 **0**、pck 回到 **2,014,368**。`_test_export_presets()`（16 项）现在除了
四个预设的 `exclude_filter` 与图标，还断言两件事：`res://exports/.gdignore` 存在，
以及 `res://exports/` 下**没有任何 `.import` 文件**。

教训写成一句话：**「导出物不是资源」这件事要由导入器知道，不是由打包器知道。**

## 七、在真浏览器里验证，而不是在 headless 里许愿

headless 永远走不进窗口分支，所以缩放与几何这一层必须打到真浏览器。做法（browser-use MCP）：

```js
// canvas.getContext('webgl2') 之后，在 requestAnimationFrame 里读回帧缓冲
const gl = canvas.getContext('webgl2');
const px = new Uint8Array(w * h * 4);
gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, px);
// 扫非黑像素 → 内容包围盒
```

v1.8 实测：`canvas 1242x1326 / boxW 1242 / boxH 698 / y 314..1011 / lit 866916`。
1242×360/640 = 698.6 ✓ ——**填满一条边、上下居中、仍是 16:9**，与 v1.7 的
`window_probe._test_visible()` 判据完全一致。

点击另有一坑：**合成事件不算数**。`dispatchEvent` 造的 untrusted PointerEvent 不会触发
`Button.pressed`，测出来「按钮没反应」其实是我在测一个浏览器自己都不会发给游戏的事件。
换成 browser-use 的 trusted `click`（canvas 的 uid → 中心点，映射到底层基准坐标 320,180）之后，
暂停菜单的「读档」真的打开了存/读档面板，列表里能看到自动存档那一行——
顺带证明了 Web 上的存档走 IndexedDB 是可用的。

## 八、上传包（用户本人执行）

`exports/v1.8/modelscope/` 四件套（**2026-11-19 已改：这三样除 `上传说明.md` 之外都搬到了根目录
`publish/`，下面这张表保留作当天的记录，搬家原因见「八·补」**）：

| 文件 | 内容 |
|------|------|
| `上传说明.md` | 12 个文件的字节数与 sha256 前缀、两种上传方式怎么选、git+LFS 命令序列、网页上传步骤、部署后的 `curl` 判据、5 项验收清单、6 类故障排查 |
| `SHA256SUMS.txt` | `shasum -a 256 -c SHA256SUMS.txt` 一次核完 12 个文件（含 `v05_demo.html`） |
| `studio/` | **创空间仓库根目录应有的 12 个文件**：9 个 `index.*` + `v05_demo.html` + 玩家向 `README.md` + `.gitattributes`，拷这一个目录就完成上线 |
| `README.md` / `.gitattributes` | 上面两份的原件（与 `studio/` 里同一份哈希），便于单独取用 |

上线这件事的**全部**技术含量就一句话：static 创空间永远 serve 根目录那个叫 `index.html` 的文件，
所以「默认玩最新版」不是留一个跳转页，而是**用 Godot 的入口页覆盖它的內容**
（26,067 字节的 v05 → 5,421 字节含 `GODOT_CONFIG` 的入口页），v05 改名 `v05_demo.html` 留档。
上传包成型之后这条路径已经不需要人手改文件名，所以原先写的顺序坑
（「先 `git mv index.html v05_demo.html` 再拷新构建，反了就把旧原型盖掉」）自动消失——
`studio/` 里同时带着新旧两份，`cp -R studio/. .` 一次就对齐。

留档那份 `v05_demo.html` 不是凭记忆拷的：先 `curl` 线上根目录拿到 26,067 字节，
sha256 `192d73cfa2cd…`，与项目根目录的 `index.html` 逐字节相同，确认空间里 serve 的就是它，
才把它放进 `studio/`。同理 `studio/index.*` 九个与 `exports/v1.8/web/` 的源文件 `cmp` 全过。

**为什么上传包放在 `exports/…/studio/` 而不是项目根目录**：根目录没有 `.gdignore`，
把 Web 产物拷进 `res://` 根，Godot 导入器会吃掉 `index.png` / `index.icon.png` /
`index.apple-touch-icon.png`，`export_filter="all_resources"` 就把它们**真字节**打进四平台 pck——
比 v1.8 那条「索引条目」泄漏更实在。放在 `exports/` 下则有 `.gdignore` 兜着，
`find exports -name '*.import'` 至今为 0。

> **这一段第二天就被推翻了**，理由见下面第八·补节：怕导入器不是把发布物藏进忽略目录的理由，
> 加一个 `publish/.gdignore` 就同时解决两件事。

## 八·补、上线之后：上传包搬到根目录 `publish/`（2026-11-19）

上线后收到的反馈是「创空间打开还是旧版」。先量现场再改，别猜：

| 探测 | 结果 | 说明 |
|------|------|------|
| `curl -sSL <空间>/ \| wc -c` | **26,067** | serve 的是 v05 原型，不是 5,421 字节的 Godot 入口页 |
| 根目录 `index.html` 里 `GODOT_CONFIG` | 0 命中 | 同上，反证 |
| `<空间>/index.wasm`、`index.pck`、`v05_demo.html` | 全 **404** | 上传包里一个文件都没进去 |
| `<空间>/project.godot`、`scripts/core/GameManager.gd`、`data/endings.json`、`devlog/README.md` | 全 **200** | 传的是**整个源码仓库** |
| `<空间>/exports/v1.7/linux/…pck` | 206 | 只有 2 MB 的散装 pck 能传上去 |
| 桌面二进制（`.exe` / `.x86_64` / 无扩展名的 macOS 引擎） | 全 **404** | 静态空间承载不了 68–170 MB 那三个，桌面下载不能指望它 |

根因有两层，第二层才是我的责任：

1. **静态创空间永远 serve 仓库根那个叫 `index.html` 的文件**，而源码仓库根的 `index.html`
   是 v05 原型——「传整个仓库」这条路从名字上就对。
2. **发布物当时恰好住在被 `.gitignore` 按目录挡掉的地方**（`exports/v1.8/modelscope/studio/`
   与 `exports/*/web/`）。于是仓库里没有任何一个被跟踪的东西指向真正的上传内容，
   谁都只能靠记忆手抄——上面第八节那套「为什么放 `exports/` 下」的推理，代价就是这个。

所以搬家：**根目录 `publish/`** = 空间仓库根应有的 12 个文件平铺 + `SHA256SUMS.txt` + `.gdignore`，
内容由 `tools/make_publish.py` 从最新的 `exports/vX.Y/web/` 生成（逐个 `cmp` 过与旧 `studio/` 字节相同，
`du` 44 MB）。三道闸门补上，把第八节担心的那件事挡住：

- `publish/.gdignore`：`find publish -name '*.import'` → 0；
- `export_presets.cfg` 四个预设的 `exclude_filter` 各补 `publish/*,res://publish/*`；
- `ui_check._test_export_presets()` 加两条断言（`.gdignore` 在位 + 下面无 `.import`），
  排除项循环从 `tools/`+`exports/` 变成三个 → checks 1910 → **1916**。

git 策略按作者的规范做例外而不是破坏它：`publish/` 的 11 个小文件进 git，
只挡 `index.wasm`（43,682,606）与 `index.pck`（2,014,368）两个大二进制
（`git check-ignore -v` 逐个验证），缺的两个用 `python3 tools/make_publish.py` 一条命令补齐。

**上传这一步仍然由作者本人做**（Agent 不碰账号与 token），而且现在只有一条命令是安全的：
在**空间仓库的 clone** 里 `cp -R publish/. <空间仓库>/`——第八节原来那句
`cp -R studio/. .` 如果在 `aigame/` 里执行，等于把 44 MB 发布物倒进源码树，
这次的失败就是这么发生的。`exports/v1.8/modelscope/` 现在只剩 `上传说明.md` 一份文档，
排障清单里新增的正是上面这一类。

## 九、结果

| 门禁 | 命令 | 结果 |
|------|------|------|
| 静态自检 | `Godot --headless --path . res://tools/ui_check.tscn` | `SUMMARY checks=1910 failures=0` → `RESULT PASS`（1896 → 1910：字体覆盖 +5、平台判据 +6、打包门禁 +3） |
| 字形覆盖率 | `Godot --headless --path . --script res://tools/font_coverage.gd` | 退出码 **0**，`missing_text=0`（615 码点全覆盖） |
| 动态可玩性 | `Godot --headless --path . res://tools/playtest.tscn` | `checks=512 scenes=34 failures=0`、growth=37（上限 400）→ `RESULT PASS`（283 → 512） |
| 真窗口 | `Godot --path . --windowed res://tools/window_probe.tscn` | `WINDOW checks=166 failures=0` → `RESULT PASS`（v1.7 那套判据回归确认） |
| 渲染截图 | `Godot --path . --windowed res://tools/render_shot.tscn` | `RENDER checks=23 failures=0` → `RESULT PASS`，5 张图肉眼复核（18 → 23 项、4 → 5 张） |
| 场景漂移 | `python3 tools/gen_scenes.py --check` | `drift: 0` |
| 结局可达性 | `python3 tools/reachability.py` | 8/9（`death` 仍缺生存钟），退出码 1 为预期基线 |
| 四平台导出 | `--export-release` ×4 | 日志 0 ERROR；四份 pck **逐字节相同** 2,014,368（sha256 `53e804f3f6c2…`），`res://exports/` 命中 0 |
| 浏览器实测 | Chrome DevTools + `gl.readPixels` | 画面 1242×698 居中填满一条边；trusted 点击能激活暂停菜单与存/读档面板 |
| **补做（2026-11-19）** | `python3 tools/make_publish.py --check` | `RESULT PASS`；`publish/` 与 `exports/v1.8/web/` 逐字节相同 |
| **补做（2026-11-19）** | `Godot --headless --path . res://tools/ui_check.tscn` | `SUMMARY checks=1916 failures=0` → `RESULT PASS`（1910 → 1916：`publish/` 排除项 ×4 + `.gdignore` 在位 + 无 `.import`） |
| **补做（2026-11-19）** | `cd publish && python3 -m http.server` | 12 个文件全 **200** 且字节数与本地一致（含 `index.wasm` 43,682,606、`index.pck` 2,014,368），`index.html` 含 `GODOT_CONFIG` |

## 十、这一篇值得带走的五件事

1. **「本地全绿」和「目标环境能玩」是两件事。** 字体那一层最能说明问题：macOS 上有系统字体，
   headless 检查看不到任何异常；浏览器一条都不给，缺字形还**不报错**。
   上线目标环境必须单独量一次，v1.8 起「网页版另有一层」已经写进规范。
2. **平台差异要收成一句判据。** 同一个「谁管窗口」的问题散在四处，就一定会漏掉一处。
   `window_is_ours(ds_name)` + `manages_window()`，判据本身也有断言。
3. **打包闸门要防的不是数据，是索引。** `exclude_filter` 是打包期的事，
   `.gdignore` 才是导入期的事——泄漏可以只表现为三条路径名，字节一个都没多。
4. **看图这一层不可替代。** 第 5 张「选择时刻」截图抓到的透出问题，
   矩形断言永远抓不到：不重叠和看不见是两回事。
5. **发布物必须住在「被跟踪 + 在根目录 + 有名字」的地方。** 把要上传的东西藏进 `.gitignore`
   挡掉的目录，等于让每次上线都依赖某个人记得那条路径——第二天就出事了（见「八·补」）。
   配套的判据也不能只在本地：`publish/` 的字节和 `exports/vX.Y/web/` 的字节不一致时，
   Godot 那五层门禁照样全绿。所以有了 `tools/make_publish.py --check` 与线上
   `curl … | wc -c` 这两个「发布链路自己的断言」。
