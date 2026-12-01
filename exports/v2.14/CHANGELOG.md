# v2.14 参赛版

2026-12-01。Web 版已在魔搭创空间上线，macOS、Windows、Linux 构建留在本地导出目录。

## 玩家体验

| 优先级 | v2.13 的问题 | v2.14 的改动 |
|---|---|---|
| P1 | 主菜单「读取存档」打开写档面板，无法从这个入口续玩 | 主菜单打开读档模式，可读取自动存档或手动槽，存读档面板可点击返回 |
| P1 | 已解锁图鉴只在本次运行或保存过的状态里，上一局快照可能被新局读取 | 图鉴单独持久化。读档先验证场景，存档写完临时文件再替换。新局回滚只接受本局快照 |
| P1 | 已出现的选项在语言或字号切换后沿用旧显示，四条英文选项超出按钮 | 保留对白进度并更新现有选项，恢复覆盖层打开前的焦点，四条英文标题压缩到按钮宽度 |
| P1 | 绕开食物后仍被写成吃饱，跑开后仍被写成亲近老奶奶 | 用已有选择标记呈现不同的回照与对白，核对中英文两种显示 |
| P2 | 开场没有进度控件，鼠标或触屏玩家难以判断下一步 | 屏幕显示「显示全文」「继续」「做出选择」和「暂停」。结局页可以直接回主菜单 |
| P2 | 可达性统计包含条件不成立的选项，发布校验遗漏部分附带文件 | 按可用选项枚举并输出每种结局的代表路线。发布检查核对允许的文件集合和所有清单哈希 |

完整结局仍由原有选择、标记和状态决定。第九格 `death` 保留为体力或健康耗尽的失败结局，当前普通流程只能到达其余八格。见 [项目指南](../../AGENTS.md)。

## 验证与文件

- [当前门禁与复跑命令](../../devlog/制作流程与审查规范.md)。Godot 复跑全部八条代表路线，退出时仍有基线版本已有的资源释放诊断，试玩的 ObjectDB 增量为 215。
- macOS 导出的独立应用在 Apple M1 Pro 上用真窗口启动。Edge 在本地 HTTP 加载实际 Web 包，验证 v2.13 自动存档迁移、进入第一个回照、手动存档刷新后续玩，以及 430 × 844 下的触控暂停。Windows 与 Linux 已核对导出产物和 PCK，等待各自平台运行。
- 在公开创空间用无痕 Edge 实测了主菜单启动、第一个选择后的回照、暂停和从主菜单读取自动存档。
- 四平台 PCK 都为 **20,076,192 字节**，共 299 个条目，包内开发工具、文档、审阅素材和历史导出条目均为零。SHA-256 为 `f9c519442aa6d68caf1c7b76bab909f9161100ee2ca5106fb7a87d55e68e068f`。Web 组装与上线核对见 [上传说明](modelscope/上传说明.md)。

### 修改范围

- 游戏逻辑与 UI 在 `scripts/core/{GameManager,StateManager}.gd`、`scripts/scenes/{SceneController,EndingSceneController}.gd`、`scripts/ui/{MainMenuUI,SaveLoadUI,EndingGalleryUI}.gd`。
- 场景在 `scenes/act1/template_scene.tscn`、由模板生成的 34 个剧本场景、`scenes/ending.tscn` 和 `scenes/save_load.tscn`。
- 文案在 `data/i18n/{zh,en}.json`、英文选项所在的 `s2_03`、`s4_01`、`s5_02`、`s6_04`，以及修补分支对白的 `s3_02`、`s3_03`、`s4_04`。便利店后门共用夜声，已吃或绕开的两条路径各自保留对白。
- 检查在 `tools/{ui_check,playtest}.gd`、`tools/{reachability,make_publish}.py`。上手说明、证据与发布记录在 `README.md`、`AGENTS.md`、`devlog/`、`docs/`、`exports/`、`publish/`。

源码对照基线为工作区已有的 `7285c64`。此前的 v2.13 构建仍在 `exports/v2.13/web/`。参赛材料与线上部署由作者在账号内处理。

实际工具为 Godot 4.4.stable、Python 3、Edge Chromium DevTools Protocol、Node.js 和 macOS 命令行。AI 平台为 OpenAI Codex。
